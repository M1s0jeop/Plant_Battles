-- PomegranateCloneHandler: Stage 2 of Pomegranate Tree ("pomegranate_clone").
-- Zed-W (Living Shadow) inspired ability:
-- - Projects a Roblox Dummy shadow clone at the aimed spot within 55 studs for 10 seconds.
-- - The clone is invulnerable/untargetable and mimics all abilities cast by the owner.
-- - Recasting swaps positions cleanly between the owner and the clone (with shadow swap VFX).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local TweenService = game:GetService("TweenService")

local Abilities = RS:WaitForChild("Abilities")
local PomegranateClone = Abilities:FindFirstChild("PomegranateClone")
if not PomegranateClone then
	PomegranateClone = Instance.new("RemoteEvent")
	PomegranateClone.Name = "PomegranateClone"
	PomegranateClone.Parent = Abilities
end

local PomFX = Abilities:WaitForChild("PomFX") -- every player's screen draws the scenes (PomMoves)

local shadowClonesFolder = workspace:FindFirstChild("ShadowClones")
if not shadowClonesFolder then
	shadowClonesFolder = Instance.new("Folder")
	shadowClonesFolder.Name = "ShadowClones"
	shadowClonesFolder.Parent = workspace
end

local Mimic = require(script.Parent:WaitForChild("PomegranateCloneMimic"))

-- Config
local COOLDOWN = 14.0
local CLONE_DURATION = 10.0
local MAX_RANGE = 55.0

local CRIMSON = Color3.fromRGB(195, 30, 65)
local CRIMSON_BRIGHT = Color3.fromRGB(255, 70, 105)
local SHADOW_BODY = Color3.fromRGB(36, 18, 26)
local SHADOW_TORSO = Color3.fromRGB(72, 20, 34)

local lastUsed = {}     -- [player] = tick()
local activeClones = {} -- [player] = cloneState
local cloneTokenCounter = 0

local function destroyClone(player, fireExpired)
	local st = activeClones[player]
	if not st then return end
	activeClones[player] = nil

	if st.diedConn then
		st.diedConn:Disconnect()
		st.diedConn = nil
	end

	Mimic.cleanupChannels(st)

	if _G.RubyRipAPI and _G.RubyRipAPI.onCloneExpired and st.root then
		_G.RubyRipAPI.onCloneExpired(player, st.root)
	end

	if st.model and st.model.Parent then
		st.model:Destroy()
	end

	if fireExpired and player.Parent then
		PomegranateClone:FireClient(player, "Expired")
	end
end

local function createDummyClone(owner, startPos, targetPos, facingLook)
	local model = Instance.new("Model")
	model.Name = owner.Name .. "_ShadowClone"
	model:SetAttribute("IsShadowClone", true)
	model:SetAttribute("OwnerUserId", owner.UserId)

	local startCF = CFrame.lookAt(startPos, startPos + facingLook)
	local targetCF = CFrame.lookAt(targetPos, targetPos + facingLook)

	local function makeLimb(name, size, col)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = col
		p.Material = Enum.Material.SmoothPlastic
		p.Transparency = 0.2
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.Massless = true
		p.CastShadow = false
		p.CFrame = startCF
		p.Parent = model
		return p
	end

	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = Vector3.new(2, 2, 1)
	hrp.Transparency = 1
	hrp.Anchored = true
	hrp.CanCollide = false
	hrp.CanQuery = false
	hrp.CFrame = startCF
	hrp.Parent = model

	local torso = makeLimb("Torso", Vector3.new(2, 2, 1), SHADOW_TORSO)
	local head = makeLimb("Head", Vector3.new(2, 1, 1), SHADOW_BODY)
	local lArm = makeLimb("Left Arm", Vector3.new(1, 2, 1), SHADOW_BODY)
	local rArm = makeLimb("Right Arm", Vector3.new(1, 2, 1), SHADOW_BODY)
	local lLeg = makeLimb("Left Leg", Vector3.new(1, 2, 1), SHADOW_BODY)
	local rLeg = makeLimb("Right Leg", Vector3.new(1, 2, 1), SHADOW_BODY)

	local headMesh = Instance.new("SpecialMesh")
	headMesh.MeshType = Enum.MeshType.Head
	headMesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	headMesh.Parent = head

	-- Glowing crimson shadow eyes
	for _, sideX in ipairs({ -0.22, 0.22 }) do
		local eye = Instance.new("Part")
		eye.Name = "ShadowEye"
		eye.Size = Vector3.new(0.18, 0.14, 0.12)
		eye.Color = CRIMSON_BRIGHT
		eye.Material = Enum.Material.Neon
		eye.Anchored = false
		eye.CanCollide = false
		eye.CanQuery = false
		eye.Massless = true
		eye.CFrame = head.CFrame * CFrame.new(sideX, 0.12, -0.58)
		eye.Parent = model
		local wc = Instance.new("WeldConstraint")
		wc.Part0 = head
		wc.Part1 = eye
		wc.Parent = eye
	end

	-- Standard R6 Motor6D rig so animations & 360 spins play cleanly
	local function addMotor(name, p0, p1, c0, c1)
		local m = Instance.new("Motor6D")
		m.Name = name
		m.Part0 = p0
		m.Part1 = p1
		m.C0 = c0
		m.C1 = c1
		m.Parent = p0
		return m
	end

	addMotor("RootJoint", hrp, torso,
		CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(-90), math.rad(180), 0),
		CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(-90), math.rad(180), 0))
	addMotor("Neck", torso, head,
		CFrame.new(0, 1, 0) * CFrame.Angles(math.rad(-90), math.rad(180), 0),
		CFrame.new(0, -0.5, 0) * CFrame.Angles(math.rad(-90), math.rad(180), 0))
	addMotor("Right Shoulder", torso, rArm,
		CFrame.new(1, 0.5, 0) * CFrame.Angles(0, math.rad(90), 0),
		CFrame.new(-0.5, 0.5, 0) * CFrame.Angles(0, math.rad(90), 0))
	addMotor("Left Shoulder", torso, lArm,
		CFrame.new(-1, 0.5, 0) * CFrame.Angles(0, math.rad(-90), 0),
		CFrame.new(0.5, 0.5, 0) * CFrame.Angles(0, math.rad(-90), 0))
	addMotor("Right Hip", torso, rLeg,
		CFrame.new(1, -1, 0) * CFrame.Angles(0, math.rad(90), 0),
		CFrame.new(0.5, 1, 0) * CFrame.Angles(0, math.rad(90), 0))
	addMotor("Left Hip", torso, lLeg,
		CFrame.new(-1, -1, 0) * CFrame.Angles(0, math.rad(-90), 0),
		CFrame.new(-0.5, 1, 0) * CFrame.Angles(0, math.rad(-90), 0))

	local highlight = Instance.new("Highlight")
	highlight.Adornee = model
	highlight.FillColor = CRIMSON
	highlight.FillTransparency = 0.72
	highlight.OutlineColor = CRIMSON_BRIGHT
	highlight.OutlineTransparency = 0.1
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = model

	local pe = Instance.new("ParticleEmitter")
	pe.Name = "ShadowEmbers"
	pe.Color = ColorSequence.new(CRIMSON_BRIGHT, SHADOW_BODY)
	pe.LightEmission = 0.8
	pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 0),
	})
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	pe.Lifetime = NumberRange.new(0.5, 0.9)
	pe.Rate = 14
	pe.Speed = NumberRange.new(1.5, 3.5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Parent = torso

	model.PrimaryPart = hrp
	model.Parent = shadowClonesFolder

	-- Zed-W shadow dash tween from player to target position
	TweenService:Create(hrp, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = targetCF,
	}):Play()

	return model, hrp
end

PomegranateClone.OnServerEvent:Connect(function(caster, action, targetPoint)
	local char = caster.Character
	if not char then return end
	local casterRoot = char:FindFirstChild("HumanoidRootPart")
	local casterHum = char:FindFirstChildOfClass("Humanoid")
	if not casterRoot or not casterHum or casterHum.Health <= 0 then return end

	if action == "Spawn" then
		local now = tick()
		if lastUsed[caster] and (now - lastUsed[caster]) < (COOLDOWN * Up.cd(caster, "pomegranate_clone") - 0.15) then
			return
		end
		if typeof(targetPoint) ~= "Vector3" then
			targetPoint = casterRoot.Position + casterRoot.CFrame.LookVector * 28
		end

		lastUsed[caster] = now
		destroyClone(caster, false)
		local long = CLONE_DURATION * Up.sp(caster, "pomegranate_clone")

		local startPos = casterRoot.Position
		local flatDelta = Vector3.new(targetPoint.X - startPos.X, 0, targetPoint.Z - startPos.Z)
		local facingLook
		if flatDelta.Magnitude < 0.1 then
			local look = casterRoot.CFrame.LookVector
			facingLook = Vector3.new(look.X, 0, look.Z)
			if facingLook.Magnitude < 0.01 then facingLook = Vector3.new(0, 0, -1) end
			facingLook = facingLook.Unit
			flatDelta = facingLook * 24
		else
			facingLook = flatDelta.Unit
		end

		local desiredDist = math.min(flatDelta.Magnitude, MAX_RANGE * Up.dmg(caster, "pomegranate_clone"))
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = Mimic.buildExclude(char, nil)
		local wallHit = workspace:Raycast(startPos, facingLook * (desiredDist + 2), rp)
		if wallHit then
			desiredDist = math.max(2, wallHit.Distance - 2.5)
		end

		local destXZ = startPos + facingLook * desiredDist
		local gy = Mimic.groundY(destXZ, { char })
		local finalPos = Vector3.new(destXZ.X, gy + 3.0, destXZ.Z)

		local cloneModel, cloneRoot = createDummyClone(caster, startPos, finalPos, facingLook)

		cloneTokenCounter += 1
		local myToken = cloneTokenCounter
		local st = {
			model = cloneModel,
			root = cloneRoot,
			swapped = false,
			expiresAt = now + long,
			channels = {},
			mimicDebounce = {},
			thornStep = 1,
			thornExpires = 0,
			token = myToken,
		}
		st.diedConn = casterHum.Died:Connect(function()
			if activeClones[caster] and activeClones[caster].token == myToken then
				destroyClone(caster, true)
			end
		end)

		activeClones[caster] = st
		PomegranateClone:FireClient(caster, "Spawned", long)
		PomFX:FireAllClients("shadow", char, cloneModel, startPos, finalPos, long)

		task.delay(long, function()
			if activeClones[caster] and activeClones[caster].token == myToken then
				destroyClone(caster, true)
			end
		end)
	elseif action == "Swap" then
		local st = activeClones[caster]
		if not st or not Mimic.isAliveClone(st) or st.swapped then
			return
		end
		st.swapped = true

		local clonePos = st.root.Position
		local oldPlayerPos = casterRoot.Position
		local newPlayerCF = CFrame.new(clonePos) * casterRoot.CFrame.Rotation
		local newCloneCF = CFrame.new(oldPlayerPos) * st.root.CFrame.Rotation

		casterRoot.AssemblyLinearVelocity = Vector3.zero
		casterRoot.CFrame = newPlayerCF
		st.root.CFrame = newCloneCF

		PomegranateClone:FireClient(caster, "Swapped", newPlayerCF)
		PomFX:FireAllClients("swap", char, st.model, oldPlayerPos, clonePos)
	end
end)

-- Hook all ability RemoteEvents so casting any ability also triggers it on the player's active Shadow Clone
local SKIP_REMOTES = {
	PomegranateClone = true,
	GrappleDecision = true,
	PullDummy = true,
	RollingMelonStop = true,
	MelonFX = true,
	BoomerangReturn = true,
	TomatoSplat = true,
	TomatoFX = true,
	MushFX = true,
	NutFX = true,
	RoseFX = true,
	KiwiFX = true,
	SunFX = true,
	SunflareSeen = true,
	PuffMineDistort = true,
	OnionStink = true,
	OnionFX = true,
	GrappleHit = true,
	TrapFX = true,
	CombatAction = true,
	CombatEvent = true,
}

local NO_DEBOUNCE_REMOTES = {
	WatermelonMachinegunAim = true,
	WatermelonMachinegunStop = true,
	SunflowerAim = true,
	SunflowerStop = true,
	SunflareShine = true,
	CannonAim = true,
	CannonFire = true,
	CannonStop = true,
	ThornSlash = true,
	RubyRip = true,
	PetalWaltz = true,
	WalnutRam = true,
}

local hookedRemotes = {}
local function hookAbilityRemote(remote)
	if not remote:IsA("RemoteEvent") or SKIP_REMOTES[remote.Name] or hookedRemotes[remote] then
		return
	end
	hookedRemotes[remote] = true

	remote.OnServerEvent:Connect(function(caster, ...)
		local st = activeClones[caster]
		if not st or not Mimic.isAliveClone(st) then return end

		if not NO_DEBOUNCE_REMOTES[remote.Name] then
			local now = tick()
			local lastMimic = st.mimicDebounce[remote.Name]
			if lastMimic and (now - lastMimic) < 0.25 then
				return
			end
			st.mimicDebounce[remote.Name] = now
		end

		Mimic.dispatch(remote.Name, caster, st, ...)
	end)
end

for _, child in ipairs(Abilities:GetChildren()) do
	hookAbilityRemote(child)
end
Abilities.ChildAdded:Connect(hookAbilityRemote)

Players.PlayerRemoving:Connect(function(plr)
	destroyClone(plr, false)
	lastUsed[plr] = nil
end)

print("PomegranateCloneHandler loaded!")
