local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local RS = game.ReplicatedStorage.Abilities
local FireGrapple = RS:WaitForChild("FireGrapple")
local GrappleDecision = RS:WaitForChild("GrappleDecision")
local GrappleHit = RS:WaitForChild("GrappleHit")
local VineFX = RS:WaitForChild("VineFX") -- tells the other players' screens what to draw (VineClient)

local function show(caster, ...)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= caster then VineFX:FireClient(plr, ...) end
	end
end
-- a vine that only hooks the ground: nothing to decide here, the others just get to see it
local lastGround = {}
VineFX.OnServerEvent:Connect(function(caster, kind, point, normal)
	if kind ~= "ground" or typeof(point) ~= "Vector3" or typeof(normal) ~= "Vector3" then return end
	local char = caster.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or not ((point - root.Position).Magnitude < 230) then return end
	if lastGround[caster] and tick() - lastGround[caster] < 2 then return end
	lastGround[caster] = tick()
	show(caster, "grapple", char, nil, point, normal)
end)

local rootedTargets = {} -- [caster] = { char, root, human, isNPC, token, diedConn }
local activeRoots = {}   -- [human] = { count, origWS, origJP, char, root }
local activePulls = {}   -- [victimRoot] = { bv, conn }
local rootTokenCounter = 0

-- Cancel any pull already running on this victim and clear stray velocity
-- movers, so repeated pulls can never stack their forces.
local function cancelPull(victimRoot)
	local p = activePulls[victimRoot]
	if p then
		if p.conn then p.conn:Disconnect() end
		if p.bv and p.bv.Parent then p.bv:Destroy() end
		activePulls[victimRoot] = nil
	end
	for _, c in ipairs(victimRoot:GetChildren()) do
		if c:IsA("BodyVelocity") then c:Destroy() end
	end
end

local function unrootCasterTarget(caster)
	local data = rootedTargets[caster]
	if not data then return nil end
	rootedTargets[caster] = nil

	if data.diedConn then
		data.diedConn:Disconnect()
		data.diedConn = nil
	end

	local hum = data.human
	local root = data.root
	local char = data.char
	local entry = hum and activeRoots[hum]
	if entry then
		entry.count -= 1
		if entry.count <= 0 then
			activeRoots[hum] = nil
			if char and char.Parent then
				char:SetAttribute("VineRooted", nil)
			end
			if data.isNPC and root and root.Parent then
				root.Anchored = false
			end
			if hum and hum.Parent then
				local slowed = char and char.Parent and char:GetAttribute("VineThicketSlowed") == true
				hum.WalkSpeed = slowed and (entry.origWS / 2) or entry.origWS
				hum.JumpPower = slowed and 5 or entry.origJP
			end
		end
	end

	return data
end

FireGrapple.OnServerEvent:Connect(function(caster, target)
	if typeof(target) ~= "Instance" then return end

	local victimChar
	if target:IsA("Player") then
		victimChar = target.Character
	elseif target:IsA("Model") then
		victimChar = target
	end

	if not victimChar or victimChar == caster.Character or victimChar.Name == "Gardener" then return end
	local victimRoot = victimChar:FindFirstChild("HumanoidRootPart")
	local victimHuman = victimChar:FindFirstChildOfClass("Humanoid")
	if not victimRoot or not victimHuman or victimHuman.Health <= 0 then return end

	-- Clean up any existing root held by this caster
	unrootCasterTarget(caster)

	local existingRoot = activeRoots[victimHuman]
	if existingRoot then
		existingRoot.count += 1
	else
		local baseWS = victimChar:GetAttribute("BaseWalkSpeed")
			or victimChar:GetAttribute("ThicketOrigWS")
			or victimHuman.WalkSpeed
		activeRoots[victimHuman] = {
			count = 1,
			origWS = baseWS,
			origJP = victimHuman.JumpPower,
			char = victimChar,
			root = victimRoot,
		}
	end

	local isNPC = (Players:GetPlayerFromCharacter(victimChar) == nil)
	victimHuman.WalkSpeed = 0
	victimHuman.JumpPower = 0
	victimChar:SetAttribute("VineRooted", true)

	if isNPC then
		victimHuman:MoveTo(victimRoot.Position)
		victimRoot.AssemblyLinearVelocity = Vector3.zero
		victimRoot.Anchored = true
	end

	rootTokenCounter += 1
	local myToken = rootTokenCounter

	local data = {
		char = victimChar,
		root = victimRoot,
		human = victimHuman,
		isNPC = isNPC,
		token = myToken,
	}
	data.diedConn = victimHuman.Died:Connect(function()
		if rootedTargets[caster] and rootedTargets[caster].token == myToken then
			unrootCasterTarget(caster)
		end
	end)
	rootedTargets[caster] = data

	GrappleHit:FireClient(caster, target)
	show(caster, "grapple", caster.Character, victimChar)

	task.delay(3 * Up.sp(caster, "vine_grapple"), function()
		if rootedTargets[caster] and rootedTargets[caster].token == myToken then
			unrootCasterTarget(caster)
			show(caster, "release", caster.Character)
		end
	end)
end)

GrappleDecision.OnServerEvent:Connect(function(caster, decision)
	local data = unrootCasterTarget(caster)
	if not data then return end

	local casterChar = caster.Character
	if not casterChar then return end
	show(caster, "release", casterChar, (decision == "LEFT" or decision == "RIGHT") and decision or nil)
	local casterRoot = casterChar:FindFirstChild("HumanoidRootPart")
	local victimRoot = data.root
	local victimHuman = data.human

	if not casterRoot or not victimRoot or not victimRoot.Parent then return end

	if decision == "RIGHT" then
		-- Pull the victim to a spot directly in front of the caster (LookVector),
		-- never behind. Only one pull per victim at a time.
		cancelPull(victimRoot)
		victimRoot.AssemblyLinearVelocity = Vector3.new(0, 0, 0)

		local bv = Instance.new("BodyVelocity")
		bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
		bv.P = 1e5
		bv.Velocity = Vector3.new(0, 0, 0)
		bv.Parent = victimRoot

		local conn
		conn = RunService.Heartbeat:Connect(function()
			if not victimRoot or not victimRoot.Parent or not casterRoot.Parent or (victimHuman and victimHuman.Health <= 0) then
				conn:Disconnect()
				if bv and bv.Parent then bv:Destroy() end
				activePulls[victimRoot] = nil
				return
			end
			-- dest tracks the caster's facing: always right in front of them
			local dest = casterRoot.Position + casterRoot.CFrame.LookVector * 4 + Vector3.new(0, 2, 0)
			local remaining = dest - victimRoot.Position
			local remDist = remaining.Magnitude
			if remDist < 1.5 then
				conn:Disconnect()
				if bv and bv.Parent then bv:Destroy() end
				activePulls[victimRoot] = nil
				-- Gravity kick so target lands cleanly without overshooting horizontally
				victimRoot.AssemblyLinearVelocity = Vector3.new(0, -5, 0)
				return
			end
			bv.Velocity = remaining.Unit * math.min(remDist * 12, 140)
		end)

		activePulls[victimRoot] = { bv = bv, conn = conn }

		-- Safety timeout in case the victim never reaches the destination
		task.delay(1.5, function()
			if bv and bv.Parent then
				bv:Destroy()
				conn:Disconnect()
				activePulls[victimRoot] = nil
				if victimRoot and victimRoot.Parent then
					victimRoot.AssemblyLinearVelocity = Vector3.new(0, -5, 0)
				end
			end
		end)
	end
end)

Players.PlayerRemoving:Connect(function(plr)
	lastGround[plr] = nil
	unrootCasterTarget(plr)
end)

print("GrappleHandler loaded!")
