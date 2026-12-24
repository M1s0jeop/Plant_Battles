-- RollingMelonClient: transforms player into a giant rolling watermelon, accelerating
-- over time with responsive steering and active lateral carving (A/D keys).
-- On hitting an enemy or obstacle, splashes juicy red chunks & seeds, launches enemies
-- into the air scaling with speed, and gives the caster a constant rebound jump up & back.
-- Jumping (Spacebar) immediately exits the melon with a pop and rebound jump.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local char = script.Parent
local humanoidRoot = char:WaitForChild("HumanoidRootPart")
local humanoid = char:WaitForChild("Humanoid")
local camera = workspace.CurrentCamera

local Abilities = RS:WaitForChild("Abilities")
local RollingMelonStart = Abilities:WaitForChild("RollingMelonStart")
local RollingMelonHit = Abilities:WaitForChild("RollingMelonHit")
local RollingMelonStop = Abilities:WaitForChild("RollingMelonStop")

local ABILITY_ID = "rolling_melon"
local COOLDOWN = 9
local lastUsed = -COOLDOWN

local START_SPEED = 28
local MAX_SPEED = 78
local ACCEL_RATE = 15.0 -- reaches max speed in ~3.3 seconds
local MAX_ROLL_TIME = 8.0

local isRolling = false
local activeStopRoll = nil
local localOrigTrans = {}

local function safeFlatUnit(vec, fallback)
	if typeof(vec) == "Vector3" then
		local flat = Vector3.new(vec.X, 0, vec.Z)
		if flat.Magnitude > 0.001 then
			return flat.Unit
		end
	end
	return fallback or Vector3.new(0, 0, -1)
end

local function clearAllMelonForces()
	if not humanoidRoot or not humanoidRoot.Parent then return end
	for _, c in ipairs(humanoidRoot:GetChildren()) do
		if c.Name == "MelonVelocity" or c.Name == "MelonReboundJump" then
			c:Destroy()
		end
	end
end

local SLOT_KEYCODES = {
	[1] = Enum.KeyCode.Q,
	[2] = Enum.KeyCode.E,
	[3] = Enum.KeyCode.R,
	[4] = Enum.KeyCode.F,
}

local function getMyKey()
	if _G.EquippedAbilities then
		for s, id in pairs(_G.EquippedAbilities) do
			if id == ABILITY_ID then return SLOT_KEYCODES[s], s end
		end
	end
	return nil, nil
end

RunService.Heartbeat:Connect(function()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	_G.AbilityCooldowns[ABILITY_ID] = { lastUsed = lastUsed, cd = COOLDOWN }
end)

-- Set character transparency locally so there's zero flicker or visibility
local function setLocalCharVisible(visible)
	if not char then return end
	if not visible then
		table.clear(localOrigTrans)
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
				localOrigTrans[d] = d.Transparency
				d.Transparency = 1
			elseif d:IsA("Decal") or d:IsA("Texture") then
				localOrigTrans[d] = d.Transparency
				d.Transparency = 1
			end
		end
	else
		for d, orig in pairs(localOrigTrans) do
			if d and d.Parent then
				d.Transparency = orig
			end
		end
		table.clear(localOrigTrans)
	end
end

-- Find any enemy model within direct contact range (5.8 studs) or forward impact cone
local function findNearbyEnemy(melonPos, heading, speed, dt)
	local melonRadius = 3.1
	local forwardCenter = melonPos + heading * 2.0

	for _, obj in ipairs(CombatTargets.getModels()) do
		if obj:IsA("Model") and obj ~= char then
			local eHum = obj:FindFirstChildOfClass("Humanoid")
			local eRoot = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Torso")
			if eHum and eRoot and eHum.Health > 0 then
				local directDist = (eRoot.Position - melonPos).Magnitude
				if directDist <= 5.8 then
					return obj, eRoot.Position
				end

				-- Forward center check
				local forwardDist = (eRoot.Position - forwardCenter).Magnitude
				if forwardDist <= 5.0 then
					return obj, eRoot.Position
				end

				-- Forward swept projection to prevent tunneling at high speed
				local toEnemy = (eRoot.Position - melonPos)
				local dotForward = toEnemy:Dot(heading)
				local maxReach = 5.2 + speed * dt * 2.5
				if dotForward > 0 and dotForward <= maxReach then
					local sideDist = (toEnemy - heading * dotForward).Magnitude
					if sideDist <= 4.2 then
						return obj, eRoot.Position
					end
				end
			end
		end
	end
	return nil, nil
end

local function startRolling()
	if isRolling then return end
	if tick() - lastUsed < COOLDOWN then return end
	if humanoid.Health <= 0 then return end

	isRolling = true
	lastUsed = tick()

	-- Hide local character instantly so player never sees their own body
	setLocalCharVisible(false)

	-- Tell server to start roll & create visual melon
	RollingMelonStart:FireServer()

	-- Initial roll direction from camera look vector flat on the ground (NaN-safe)
	local fallbackHeading = safeFlatUnit(humanoidRoot.CFrame.LookVector, Vector3.new(0, 0, -1))
	local currentHeading = safeFlatUnit(camera.CFrame.LookVector, fallbackHeading)

	-- Clear any previous melon velocity movers
	clearAllMelonForces()

	local bv = Instance.new("BodyVelocity")
	bv.Name = "MelonVelocity"
	bv.MaxForce = Vector3.new(1e5, 0, 1e5) -- Let gravity keep character grounded on slopes
	bv.Velocity = currentHeading * START_SPEED
	bv.Parent = humanoidRoot

	local startTime = tick()
	local rollAngle = 0
	local ended = false
	local rollConn
	local jumpConn
	local diedConn

	local function stopRoll(hitPos, hitModel, speed, heading, wasJumpExit)
		if ended then return end
		ended = true
		isRolling = false
		if activeStopRoll == stopRoll then
			activeStopRoll = nil
		end

		if rollConn then rollConn:Disconnect(); rollConn = nil end
		if jumpConn then jumpConn:Disconnect(); jumpConn = nil end
		if diedConn then diedConn:Disconnect(); diedConn = nil end
		if bv and bv.Parent then bv:Destroy() end
		clearAllMelonForces()

		-- Immediately restore character visibility locally
		setLocalCharVisible(true)

		local safeHeading = safeFlatUnit(heading or currentHeading, fallbackHeading)

		if hitPos then
			RollingMelonHit:FireServer(hitPos, hitModel, speed, safeHeading)
		else
			RollingMelonStop:FireServer(safeHeading, wasJumpExit)
		end

		-- Constant client rebound jump up & back (only if alive)
		if humanoid and humanoid.Health > 0 and humanoidRoot and humanoidRoot.Parent then
			local flatBack = -safeHeading
			local rebound = Instance.new("BodyVelocity")
			rebound.Name = "MelonReboundJump"
			rebound.Velocity = flatBack * 20 + Vector3.new(0, 32, 0)
			rebound.MaxForce = Vector3.new(1e5, 1e5, 1e5)
			rebound.Parent = humanoidRoot
			Debris:AddItem(rebound, 0.24)
		end
	end

	activeStopRoll = stopRoll

	-- Clean up immediately on death
	diedConn = humanoid.Died:Connect(function()
		stopRoll(nil, nil, 0, currentHeading, false)
	end)

	-- Spacebar / Jump exit: jumping from the melon pops it and does the rebound jump cleanly
	jumpConn = UIS.JumpRequest:Connect(function()
		if not ended then
			stopRoll(nil, nil, 0, currentHeading, true)
		end
	end)

	rollConn = RunService.Heartbeat:Connect(function(dt)
		if ended or not isRolling or humanoid.Health <= 0 or not char.Parent then
			stopRoll(nil, nil, 0, currentHeading, false)
			return
		end

		local elapsed = tick() - startTime
		if elapsed >= MAX_ROLL_TIME then
			stopRoll(humanoidRoot.Position, nil, MAX_SPEED, currentHeading, false)
			return
		end

		-- Speed increases over time
		local currentSpeed = math.clamp(START_SPEED + elapsed * ACCEL_RATE, START_SPEED, MAX_SPEED)
		local speedRatio = (currentSpeed - START_SPEED) / (MAX_SPEED - START_SPEED)

		-- STEERING & MOVABILITY:
		-- Base turn rate is much more agile (6.8 rad/s down to 4.2 rad/s at max speed)
		local maxTurnSpeed = math.clamp(6.8 - speedRatio * 2.6, 4.2, 6.8)

		-- ACTIVE LATERAL CARVING (A / D keys and thumbstick)
		local steerInput = 0
		if UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.Left) then
			steerInput = steerInput - 1
		end
		if UIS:IsKeyDown(Enum.KeyCode.D) or UIS:IsKeyDown(Enum.KeyCode.Right) then
			steerInput = steerInput + 1
		end

		-- Also support gamepad / mobile MoveDirection relative to camera
		local moveDir = humanoid.MoveDirection
		if moveDir.Magnitude > 0.1 then
			local camFlatRight = safeFlatUnit(camera.CFrame.RightVector, Vector3.new(1, 0, 0))
			local dotRight = moveDir:Dot(camFlatRight)
			if math.abs(dotRight) > 0.25 then
				steerInput = math.clamp(steerInput + dotRight * 1.5, -1, 1)
			end
		end

		-- Apply lateral carving aggressively so player can carve left and right easily
		if steerInput ~= 0 then
			local carveAngle = -steerInput * (4.2 - speedRatio * 1.0) * dt
			local rotated = safeFlatUnit(CFrame.Angles(0, carveAngle, 0) * currentHeading, currentHeading)
			currentHeading = rotated
		end

		-- Camera tracking: smoothly steer toward camera forward direction
		local camHeading = safeFlatUnit(camera.CFrame.LookVector, currentHeading)
		local currentCFrame = CFrame.lookAt(Vector3.zero, currentHeading)
		local targetCFrame = CFrame.lookAt(Vector3.zero, camHeading)
		local angleDiff = math.acos(math.clamp(currentHeading:Dot(camHeading), -1, 1))
		local maxStep = maxTurnSpeed * dt
		local stepRatio = (angleDiff > 0.001) and math.min(1, maxStep / angleDiff) or 1
		local newCFrame = currentCFrame:Lerp(targetCFrame, stepRatio)
		currentHeading = safeFlatUnit(newCFrame.LookVector, currentHeading)

		-- Apply velocity & orient character
		bv.Velocity = currentHeading * currentSpeed
		humanoidRoot.CFrame = CFrame.lookAt(humanoidRoot.Position, humanoidRoot.Position + currentHeading)

		-- Spin the watermelon ball forward matching speed
		rollAngle = rollAngle + (currentSpeed / 3.0) * dt
		local melonVisual = char:FindFirstChild("RollingMelonVisual")
		if melonVisual then
			local joint = melonVisual:FindFirstChild("MelonBall") and melonVisual.MelonBall:FindFirstChild("MelonRollJoint")
			if joint and joint:IsA("Motor6D") then
				joint.C0 = CFrame.Angles(-rollAngle, 0, 0)
			end
		end

		-- HIT DETECTION PASS 1: Direct Humanoid Proximity Check
		local enemyHit, enemyPos = findNearbyEnemy(humanoidRoot.Position, currentHeading, currentSpeed, dt)
		if enemyHit then
			stopRoll(enemyPos or humanoidRoot.Position, enemyHit, currentSpeed, currentHeading, false)
			return
		end

		-- HIT DETECTION PASS 2: Forward Raycast for Solid Walls & Obstacles
		local rayOrigin = humanoidRoot.Position + Vector3.new(0, 0.5, 0)
		local checkDist = 4.2 + currentSpeed * dt * 1.5
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = {char}

		local rayHit = workspace:Raycast(rayOrigin, currentHeading * checkDist, rp)
		if rayHit and rayHit.Instance then
			local hitModel = rayHit.Instance:FindFirstAncestorOfClass("Model")
			local isEnemy = hitModel and hitModel ~= char and hitModel:FindFirstChildOfClass("Humanoid")
			local isSolidWall = rayHit.Instance.CanCollide and rayHit.Normal:Dot(currentHeading) < -0.25

			if isEnemy or isSolidWall then
				stopRoll(rayHit.Position, isEnemy and hitModel or nil, currentSpeed, currentHeading, false)
				return
			end
		end

		-- HIT DETECTION PASS 3: Spatial overlap sphere for obstacles and enemies
		local overlap = OverlapParams.new()
		overlap.FilterType = Enum.RaycastFilterType.Exclude
		overlap.FilterDescendantsInstances = {char}
		for _, part in ipairs(workspace:GetPartBoundsInRadius(humanoidRoot.Position + currentHeading * 2.2, 3.8, overlap)) do
			local model = part:FindFirstAncestorOfClass("Model")
			if model and model ~= char then
				local h = model:FindFirstChildOfClass("Humanoid")
				if h and h.Health > 0 then
					stopRoll(part.Position, model, currentSpeed, currentHeading, false)
					return
				end
			end
		end
	end)
end

-- Server-forced stop / timeout failsafe
RollingMelonStop.OnClientEvent:Connect(function()
	if activeStopRoll then
		activeStopRoll(nil, nil, 0, nil, false)
	else
		isRolling = false
		clearAllMelonForces()
		setLocalCharVisible(true)
	end
end)

-- Ability input: pressing key starts roll, pressing key again or Space cancels cleanly via stopRoll()
UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	local myKey = getMyKey()

	if input.KeyCode == Enum.KeyCode.Space and isRolling then
		if activeStopRoll then
			activeStopRoll(nil, nil, 0, nil, true)
		end
		return
	end

	if myKey and input.KeyCode == myKey then
		if isRolling then
			if activeStopRoll then
				activeStopRoll(nil, nil, 0, nil, false)
			end
		else
			startRolling()
		end
	end
end)

print("RollingMelonClient loaded!")
