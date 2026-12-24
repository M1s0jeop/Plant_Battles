-- WatermelonMachinegunHandler: Equip a watermelon-style heavy machinegun for 5 seconds.
-- Heavily slows the player down while firing.
-- Starts off firing at a steady pace and rapidly ramps up into a ferocious barrage.
-- Fires high-velocity watermelon seeds dealing 5 damage each.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Abilities = RS:WaitForChild("Abilities")

local function getOrCreateRemote(name)
	local rem = Abilities:FindFirstChild(name)
	if not rem then
		rem = Instance.new("RemoteEvent")
		rem.Name = name
		rem.Parent = Abilities
	end
	return rem
end

local WatermelonMachinegunStart = getOrCreateRemote("WatermelonMachinegunStart")
local WatermelonMachinegunAim = getOrCreateRemote("WatermelonMachinegunAim")
local WatermelonMachinegunStop = getOrCreateRemote("WatermelonMachinegunStop")

-- ===== Tuning & Config =====
local DURATION         = 5.0    -- total shooting duration in seconds
local COOLDOWN         = 14     -- ability cooldown in seconds
local DAMAGE_PER_SEED  = 5      -- damage per watermelon seed
local SEED_SPEED       = 145    -- high travel velocity
local SEED_GRAVITY     = 18     -- slight ballistic drop over long distances
local SEED_LIFETIME    = 1.3    -- max flight time
local SLOW_WALKSPEED   = 5      -- heavily slows player down while firing
local START_INTERVAL   = 0.22   -- starting shot interval (steady cadence)
local MIN_INTERVAL     = 0.065  -- max ramped shot interval (~15.4 seeds/sec)
local RAMP_TIME        = 1.6    -- seconds to reach max firing speed
local SPREAD_ANGLE     = math.rad(2.0) -- slight authentic minigun spread

local lastUsed = {}
local activeSessions = {} -- [player] = session

-- ===== Watermelon Machinegun 3D Model =====
local function createWatermelonGunModel(char)
	local model = Instance.new("Model")
	model.Name = "WatermelonMinigun"

	local rightArm = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	if not rightArm then
		for _, part in ipairs(char:GetChildren()) do
			if part:IsA("BasePart") and part.Name:lower():find("right") then
				rightArm = part
				break
			end
		end
	end
	if not rightArm then
		rightArm = char:FindFirstChild("HumanoidRootPart")
	end

	-- Main gun body (striped watermelon casing)
	local body = Instance.new("Part")
	body.Name = "GunBody"
	body.Size = Vector3.new(1.3, 1.4, 2.6)
	body.Color = Color3.fromRGB(45, 115, 50)
	body.Material = Enum.Material.SmoothPlastic
	body.CanCollide = false
	body.CanQuery = false
	body.Massless = true
	body.Parent = model

	-- Light green stripe accent
	local stripe = Instance.new("Part")
	stripe.Name = "RindStripe"
	stripe.Size = Vector3.new(1.35, 0.35, 2.65)
	stripe.Color = Color3.fromRGB(115, 195, 85)
	stripe.Material = Enum.Material.SmoothPlastic
	stripe.CanCollide = false
	stripe.CanQuery = false
	stripe.Massless = true
	stripe.Parent = model

	local stripeWeld = Instance.new("WeldConstraint")
	stripeWeld.Part0 = body
	stripeWeld.Part1 = stripe
	stripeWeld.Parent = body

	-- Melon Seed Drum Magazine on side
	local drum = Instance.new("Part")
	drum.Name = "SeedDrum"
	drum.Shape = Enum.PartType.Cylinder
	drum.Size = Vector3.new(0.8, 1.6, 1.6)
	drum.Color = Color3.fromRGB(40, 100, 45)
	drum.Material = Enum.Material.SmoothPlastic
	drum.CanCollide = false
	drum.CanQuery = false
	drum.Massless = true
	drum.Parent = model

	local drumWeld = Instance.new("WeldConstraint")
	drumWeld.Part0 = body
	drumWeld.Part1 = drum
	drumWeld.Parent = body

	-- Pink watermelon core cap on drum
	local drumCap = Instance.new("Part")
	drumCap.Name = "DrumCap"
	drumCap.Shape = Enum.PartType.Cylinder
	drumCap.Size = Vector3.new(0.85, 1.3, 1.3)
	drumCap.Color = Color3.fromRGB(235, 65, 80)
	drumCap.Material = Enum.Material.SmoothPlastic
	drumCap.CanCollide = false
	drumCap.CanQuery = false
	drumCap.Massless = true
	drumCap.Parent = model

	local drumCapWeld = Instance.new("WeldConstraint")
	drumCapWeld.Part0 = body
	drumCapWeld.Part1 = drumCap
	drumCapWeld.Parent = body

	-- Revolving Barrel Assembly
	local barrelCore = Instance.new("Part")
	barrelCore.Name = "BarrelCore"
	barrelCore.Shape = Enum.PartType.Cylinder
	barrelCore.Size = Vector3.new(2.4, 0.7, 0.7)
	barrelCore.Color = Color3.fromRGB(225, 55, 70)
	barrelCore.Material = Enum.Material.SmoothPlastic
	barrelCore.CanCollide = false
	barrelCore.CanQuery = false
	barrelCore.Massless = true
	barrelCore.Parent = model

	-- 4 Seed Barrels around core
	local barrelPipes = {}
	local pipeOffsets = {
		Vector3.new(0.35, 0.35, 0),
		Vector3.new(-0.35, 0.35, 0),
		Vector3.new(0.35, -0.35, 0),
		Vector3.new(-0.35, -0.35, 0),
	}
	for i, off in ipairs(pipeOffsets) do
		local pipe = Instance.new("Part")
		pipe.Name = "SeedPipe_" .. i
		pipe.Shape = Enum.PartType.Cylinder
		pipe.Size = Vector3.new(2.5, 0.28, 0.28)
		pipe.Color = Color3.fromRGB(35, 25, 20)
		pipe.Material = Enum.Material.Metal
		pipe.CanCollide = false
		pipe.CanQuery = false
		pipe.Massless = true
		pipe.Parent = model
		table.insert(barrelPipes, { part = pipe, offset = off })

		local pWeld = Instance.new("WeldConstraint")
		pWeld.Part0 = barrelCore
		pWeld.Part1 = pipe
		pWeld.Parent = barrelCore
	end

	-- Muzzle emission point
	local muzzle = Instance.new("Part")
	muzzle.Name = "Muzzle"
	muzzle.Size = Vector3.new(0.2, 0.2, 0.2)
	muzzle.Transparency = 1
	muzzle.CanCollide = false
	muzzle.CanQuery = false
	muzzle.Massless = true
	muzzle.Parent = model

	local muzzleWeld = Instance.new("WeldConstraint")
	muzzleWeld.Part0 = body
	muzzleWeld.Part1 = muzzle
	muzzleWeld.Parent = body

	-- Muzzle splash emitter
	local muzzleSplash = Instance.new("ParticleEmitter")
	muzzleSplash.Texture = "rbxasset://textures/particles/smoke_main.dds"
	muzzleSplash.Color = ColorSequence.new(Color3.fromRGB(245, 60, 75), Color3.fromRGB(190, 35, 50))
	muzzleSplash.Size = NumberSequence.new(0.5, 1.4)
	muzzleSplash.Transparency = NumberSequence.new(0.2, 1)
	muzzleSplash.Lifetime = NumberRange.new(0.12, 0.25)
	muzzleSplash.Speed = NumberRange.new(4, 10)
	muzzleSplash.SpreadAngle = Vector2.new(30, 30)
	muzzleSplash.Rate = 0
	muzzleSplash.Parent = muzzle

	-- Weld gun to arm / character
	local mainWeld = Instance.new("Motor6D")
	mainWeld.Name = "GunGrip"
	mainWeld.Part0 = rightArm
	mainWeld.Part1 = body
	mainWeld.C0 = CFrame.new(0.2, -0.6, -1.2) * CFrame.Angles(0, math.pi / 2, 0)
	mainWeld.Parent = rightArm

	-- Align drum and barrels relative to body
	stripe.CFrame = body.CFrame
	drum.CFrame = body.CFrame * CFrame.new(0.8, -0.2, 0.2) * CFrame.Angles(0, 0, math.pi / 2)
	drumCap.CFrame = drum.CFrame * CFrame.new(0.05, 0, 0)
	barrelCore.CFrame = body.CFrame * CFrame.new(0, 0, -2.1) * CFrame.Angles(0, math.pi / 2, 0)
	muzzle.CFrame = body.CFrame * CFrame.new(0, 0, -3.4)

	for _, pData in ipairs(barrelPipes) do
		pData.part.CFrame = barrelCore.CFrame * CFrame.new(0, pData.offset.X, pData.offset.Y)
	end

	model.PrimaryPart = body
	model.Parent = char

	return model, muzzle, barrelCore, muzzleSplash
end

-- ===== Watermelon Seed Impact Particles =====
local function seedImpact(pos)
	local part = Instance.new("Part")
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.Position = pos
	part.Parent = workspace

	local splash = Instance.new("ParticleEmitter")
	splash.Texture = "rbxasset://textures/particles/smoke_main.dds"
	splash.Color = ColorSequence.new(Color3.fromRGB(240, 55, 70), Color3.fromRGB(180, 30, 45))
	splash.Size = NumberSequence.new(0.4, 1.2)
	splash.Transparency = NumberSequence.new(0.2, 1)
	splash.Lifetime = NumberRange.new(0.15, 0.35)
	splash.Speed = NumberRange.new(3, 8)
	splash.SpreadAngle = Vector2.new(180, 180)
	splash.Rate = 0
	splash.Parent = part
	splash:Emit(8)

	Debris:AddItem(part, 0.5)
end

-- ===== Create Fast Watermelon Seed Projectile =====
local function fireSeed(startPos, direction, casterChar)
	-- Sleek dark watermelon seed
	local seed = Instance.new("Part")
	seed.Name = "WatermelonSeed"
	seed.Size = Vector3.new(0.35, 0.35, 0.85)
	seed.Color = Color3.fromRGB(35, 25, 20)
	seed.Material = Enum.Material.SmoothPlastic
	seed.CanCollide = false
	seed.CanQuery = false
	seed.CastShadow = false
	seed.Anchored = true
	seed.CFrame = CFrame.new(startPos, startPos + direction)
	seed.Parent = workspace

	-- Slight juice spark trail
	local trail = Instance.new("ParticleEmitter")
	trail.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 80, 95), Color3.fromRGB(210, 40, 55))
	trail.Size = NumberSequence.new(0.25, 0.05)
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.Lifetime = NumberRange.new(0.1, 0.22)
	trail.Rate = 25
	trail.Speed = NumberRange.new(0.5, 2)
	trail.SpreadAngle = Vector2.new(10, 10)
	trail.Parent = seed

	local currentPos = startPos
	local velocity = direction * SEED_SPEED
	local hasHit = false

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { casterChar, seed }

	task.spawn(function()
		local startTime = tick()
		while not hasHit and (tick() - startTime < SEED_LIFETIME) do
			local dt = task.wait(0.02)
			velocity = velocity - Vector3.new(0, SEED_GRAVITY * dt, 0)
			local stepVec = velocity * dt
			local nextPos = currentPos + stepVec

			if KiwiGuard.block(currentPos, nextPos, 0.2, casterChar, 0.125) then
				hasHit = true
				seedImpact(nextPos)
				seed:Destroy()
				return
			end
			local hit = workspace:Raycast(currentPos, stepVec, rayParams)
			if hit then
				hasHit = true
				local hitPos = hit.Position

				local hitModel = hit.Instance:FindFirstAncestorOfClass("Model")
				local hitHum = hitModel and hitModel:FindFirstChildOfClass("Humanoid")
				if hitHum and hitHum.Health > 0 and hitModel ~= casterChar then
					hitHum:TakeDamage(DAMAGE_PER_SEED)
				end

				seedImpact(hitPos)
				seed:Destroy()
				return
			else
				currentPos = nextPos
				seed.CFrame = CFrame.new(currentPos, currentPos + velocity)
			end
		end

		if not hasHit and seed.Parent then
			seedImpact(currentPos)
			seed:Destroy()
		end
	end)
end

-- ===== Ability Start =====
WatermelonMachinegunStart.OnServerEvent:Connect(function(caster)
	local now = tick()
	if lastUsed[caster] and now - lastUsed[caster] < COOLDOWN - 0.1 then return end
	if activeSessions[caster] then return end

	local char = caster.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end

	lastUsed[caster] = now

	-- Store original state & apply heavy slowdown
	local origWS = hum.WalkSpeed
	hum.WalkSpeed = SLOW_WALKSPEED
	char:SetAttribute("WatermelonMachinegunActive", true)

	-- Create gun model
	local gunModel, muzzle, barrelCore, muzzleSplash = createWatermelonGunModel(char)

	local session = {
		startTime = tick(),
		aimDir = root.CFrame.LookVector,
		cleanedUp = false,
	}
	activeSessions[caster] = session

	local function cleanup()
		if session.cleanedUp then return end
		session.cleanedUp = true
		activeSessions[caster] = nil

		local c = caster.Character
		if c then
			c:SetAttribute("WatermelonMachinegunActive", nil)
		end

		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 then
			h.WalkSpeed = (origWS and origWS > 0) and origWS or 16
		end

		if gunModel and gunModel.Parent then
			gunModel:Destroy()
		end

		lastUsed[caster] = tick()
	end

	local diedConn
	diedConn = hum.Died:Connect(function()
		diedConn:Disconnect()
		cleanup()
	end)

	-- Continuous firing loop: starts steady, rapidly ramps up to machinegun cadence
	task.spawn(function()
		local nextShotTime = tick()

		while not session.cleanedUp and (tick() - session.startTime < DURATION) do
			local elapsed = tick() - session.startTime

			-- Verify caster is still alive
			local c = caster.Character
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if not c or not h or h.Health <= 0 then
				break
			end

			-- Calculate ramping shot interval
			local rampFrac = math.clamp(elapsed / RAMP_TIME, 0, 1)
			local currentInterval = START_INTERVAL + (MIN_INTERVAL - START_INTERVAL) * (rampFrac ^ 1.6)

			-- Spin revolving barrels (spins faster as ramp increases)
			if barrelCore and barrelCore.Parent then
				local spinRate = 8 + (rampFrac * 26)
				barrelCore.CFrame = barrelCore.CFrame * CFrame.Angles(spinRate * 0.03, 0, 0)
			end

			-- Fire watermelon seed
			if tick() >= nextShotTime then
				nextShotTime = tick() + currentInterval

				-- Spread calculation
				local dir = session.aimDir or root.CFrame.LookVector
				local spreadVec = Vector3.new(
					(math.random() - 0.5) * SPREAD_ANGLE * 2,
					(math.random() - 0.5) * SPREAD_ANGLE * 2,
					(math.random() - 0.5) * SPREAD_ANGLE * 2
				)
				local shotDir = (dir + spreadVec).Unit
				local muzzlePos = muzzle and muzzle.Position or (root.Position + dir * 3.5)

				fireSeed(muzzlePos, shotDir, char)

				-- Muzzle particle burst
				if muzzleSplash and muzzleSplash.Parent then
					muzzleSplash:Emit(3)
				end
			end

			task.wait(0.02)
		end

		cleanup()
	end)
end)

-- ===== Aim Stream =====
WatermelonMachinegunAim.OnServerEvent:Connect(function(caster, aimDir)
	local session = activeSessions[caster]
	if session and typeof(aimDir) == "Vector3" and aimDir.Magnitude > 0.01 then
		session.aimDir = aimDir.Unit

		-- Smoothly orient character root toward aim direction horizontally
		local char = caster.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			local flatAim = Vector3.new(aimDir.X, 0, aimDir.Z)
			if flatAim.Magnitude > 0.1 then
				local lookPos = root.Position + flatAim.Unit * 10
				root.CFrame = CFrame.new(root.Position, lookPos)
			end
		end
	end
end)

-- ===== Early Cancel / Stop =====
WatermelonMachinegunStop.OnServerEvent:Connect(function(caster)
	local session = activeSessions[caster]
	if session then
		session.cleanedUp = true
		activeSessions[caster] = nil

		local c = caster.Character
		if c then c:SetAttribute("WatermelonMachinegunActive", nil) end
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 then h.WalkSpeed = 16 end

		local gun = c and c:FindFirstChild("WatermelonMinigun")
		if gun then gun:Destroy() end

		lastUsed[caster] = tick()
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastUsed[player] = nil
	if activeSessions[player] then
		activeSessions[player].cleanedUp = true
		activeSessions[player] = nil
	end
end)

print("WatermelonMachinegunHandler loaded!")
