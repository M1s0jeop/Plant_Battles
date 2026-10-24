-- RollingMelonClient: transforms player into a giant rolling watermelon, accelerating
-- over time with responsive steering and active lateral carving (A/D keys).
-- On hitting an enemy or obstacle, splashes juicy red chunks & seeds, launches enemies
-- into the air scaling with speed, and gives the caster a constant rebound jump up & back.
-- Jumping (Spacebar) immediately exits the melon with a pop and rebound jump.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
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
local localOrigTrans = {}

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

	for _, obj in ipairs(workspace:GetChildren()) do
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

	-- Initial roll direction from camera look vector flat on the ground
	local look = camera.CFrame.LookVector
	local currentHeading = Vector3.new(look.X, 0, look.Z).Unit
	if currentHeading.Magnitude < 0.1 then
		currentHeading = humanoidRoot.CFrame.LookVector
		currentHeading = Vector3.new(currentHeading.X, 0, currentHeading.Z).Unit
	end
	if currentHeading.Magnitude < 0.1 then
		currentHeading = Vector3.new(0, 0, -1)
	end

	-- Movement velocity control
	for _, c in ipairs(humanoidRoot:GetChildren()) do
		if c.Name == "MelonVelocity" or c.Name == "MelonReboundJump" or c:IsA("BodyVelocity") then
			c:Destroy()
		end
	end

	local bv = Instance.new("BodyVelocity")
	bv.Name = "MelonVelocity"
	bv.MaxForce = Vector3.new(1e5, 0, 1e5) -- Let gravity keep character grounded on slopes
	bv.Velocity = currentHeading * START_SPEED
	bv.Parent = humanoidRoot

	local startTime = tick()
	local rollAngle = 0
	local rollConn
	local jumpConn

	local function stopRoll(hitPos, hitModel, speed, heading, wasJumpExit)
		if not isRolling then return end
		isRolling = false

		if rollConn then rollConn:Disconnect() end
		if jumpConn then jumpConn:Disconnect() end
		if bv and bv.Parent then bv:Destroy() end

		-- Immediately restore character visibility locally
		setLocalCharVisible(true)

		if hitPos then
			RollingMelonHit:FireServer(hitPos, hitModel, speed, heading)
		else
			RollingMelonStop:FireServer(heading, wasJumpExit)
		end

		-- Constant client rebound jump up & back (fixed height and back)
		local flatBack = -Vector3.new(heading.X, 0, heading.Z)
		if flatBack.Magnitude < 0.1 then
			flatBack = -humanoidRoot.CFrame.LookVector
			flatBack = Vector3.new(flatBack.X, 0, flatBack.Z)
		end
		flatBack = flatBack.Magnitude > 0.1 and flatBack.Unit or Vector3.new(0, 0, 1)

		local rebound = Instance.new("BodyVelocity")
		rebound.Name = "MelonReboundJump"
		rebound.Velocity = flatBack * 20 + Vector3.new(0, 32, 0)
		rebound.MaxForce = Vector3.new(1e5, 1e5, 1e5)
		rebound.Parent = humanoidRoot
		Debris:AddItem(rebound, 0.24)
	end

	-- Spacebar / Jump exit: jumping from the melon pops it and does the rebound jump cleanly
	jumpConn = UIS.JumpRequest:Connect(function()
		if isRolling then
			stopRoll(nil, nil, 0, currentHeading, true)
		end
	end)

	rollConn = RunService.Heartbeat:Connect(function(dt)
		if not isRolling or humanoid.Health <= 0 or not char.Parent then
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
			local camRight = camera.CFrame.RightVector
			local camFlatRight = Vector3.new(camRight.X, 0, camRight.Z).Unit
			local dotRight = moveDir:Dot(camFlatRight)
			if math.abs(dotRight) > 0.25 then
				steerInput = math.clamp(steerInput + dotRight * 1.5, -1, 1)
			end
		end

		-- Apply lateral carving aggressively so player can carve left and right easily
		if steerInput ~= 0 then
			local carveAngle = -steerInput * (4.2 - speedRatio * 1.0) * dt
			local rotated = (CFrame.Angles(0, carveAngle, 0) * Vector3.new(currentHeading.X, 0, currentHeading.Z)).Unit
			if rotated.Magnitude > 0.1 then
				currentHeading = rotated
			end
		end

		-- Camera tracking: smoothly steer toward camera forward direction
		local camLook = camera.CFrame.LookVector
		local camHeading = Vector3.new(camLook.X, 0, camLook.Z).Unit
		if camHeading.Magnitude > 0.1 then
			local currentCFrame = CFrame.lookAt(Vector3.zero, currentHeading)
			local targetCFrame = CFrame.lookAt(Vector3.zero, camHeading)
			local angleDiff = math.acos(math.clamp(currentHeading:Dot(camHeading), -1, 1))
			local maxStep = maxTurnSpeed * dt
			local stepRatio = (angleDiff > 0.001) and math.min(1, maxStep / angleDiff) or 1
			local newCFrame = currentCFrame:Lerp(targetCFrame, stepRatio)
			currentHeading = newCFrame.LookVector.Unit
		end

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

-- Ability input: pressing key starts roll, pressing key again cancels roll cleanly
UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	local myKey = getMyKey()

	if input.KeyCode == Enum.KeyCode.Space and isRolling then
		-- Spacebar also exits melon cleanly
		isRolling = false
		return
	end

	if myKey and input.KeyCode == myKey then
		if isRolling then
			isRolling = false
		else
			startRolling()
		end
	end
end)

print("RollingMelonClient loaded!")
