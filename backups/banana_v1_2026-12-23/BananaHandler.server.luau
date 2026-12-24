local rs = game:GetService("ReplicatedStorage")
local ds = game:GetService("Debris")
local RunService = game:GetService("RunService")
local abilities = rs:WaitForChild("Abilities")
local BananaSpawn = abilities:WaitForChild("BananaSpawn")

local BANANA_DAMAGE = 45
local BANANA_LIFETIME = 10
local START_SPEED = 10
local MAX_SPEED = 120
local ACCEL_TIME = 3.5

local HOVER_HEIGHT = 3.4   -- center of 2-stud-tall mainPart (~2.4 studs bottom clearance over ground/bumps)
local MAX_STEP_CLIMB = 6.0 -- smooth glide up stairs/slopes without climbing vertical walls
local GLIDE_GRAVITY = 22
local MAX_FALL_SPEED = 36

local function sampleGroundY(originPos, baseExclude)
	local filter = table.clone(baseExclude)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.IgnoreWater = true

	for _ = 1, 5 do
		rp.FilterDescendantsInstances = filter
		local hit = workspace:Raycast(originPos, Vector3.new(0, -30, 0), rp)
		if not hit then return nil end

		local inst = hit.Instance
		local hitModel = inst:FindFirstAncestorOfClass("Model")
		local isActor = hitModel and hitModel:FindFirstChildOfClass("Humanoid") ~= nil
		if (inst.CanCollide or inst.Name == "Sea") and not isActor then -- bananas surf on the sea
			return hit.Position.Y
		end
		table.insert(filter, isActor and hitModel or inst)
	end
	return nil
end

BananaSpawn.OnServerEvent:Connect(function(player)
	local char = player.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then return end

	-- Flatten horizontal launch direction
	local rawLook = root.CFrame.LookVector
	local flatLook = Vector3.new(rawLook.X, 0, rawLook.Z)
	local direction = (flatLook.Magnitude > 0.01) and flatLook.Unit or Vector3.new(0, 0, -1)

	-- Create the Banana Model
	local banana = Instance.new("Model")
	banana.Name = "BananaSurf_" .. player.Name

	local spawnXZ = root.Position + direction * 4.5
	local initialGroundY = sampleGroundY(Vector3.new(spawnXZ.X, root.Position.Y + 6, spawnXZ.Z), { char })
	local spawnY = initialGroundY and math.max(root.Position.Y + 0.8, initialGroundY + HOVER_HEIGHT) or (root.Position.Y + 1.2)
	local spawnPos = Vector3.new(spawnXZ.X, spawnY, spawnXZ.Z)

	local mainPart = Instance.new("Part")
	mainPart.Name = "MainPart"
	mainPart.Size = Vector3.new(3, 2, 8)
	mainPart.BrickColor = BrickColor.new("Bright yellow")
	mainPart.Material = Enum.Material.SmoothPlastic
	mainPart.CFrame = CFrame.lookAt(spawnPos, spawnPos + direction)
	mainPart.CustomPhysicalProperties = PhysicalProperties.new(5, 0.05, 0.2, 1, 1)

	-- Make it look like a banana
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = mainPart

	-- Seat for the player
	local seat = Instance.new("Seat")
	seat.Name = "BananaSeat"
	seat.Size = Vector3.new(2, 0.5, 2)
	seat.Transparency = 1
	seat.CFrame = mainPart.CFrame * CFrame.new(0, 1.5, 0)

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = mainPart
	weld.Part1 = seat
	weld.Parent = mainPart

	mainPart.Parent = banana
	seat.Parent = banana
	banana.PrimaryPart = mainPart
	banana.Parent = workspace

	mainPart:SetNetworkOwner(nil)

	-- Prevent falling over using BodyGyro
	local gyro = Instance.new("BodyGyro")
	gyro.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
	gyro.CFrame = CFrame.lookAt(mainPart.Position, mainPart.Position + direction)
	gyro.Parent = mainPart

	-- 3-axis hover movement using BodyVelocity
	local bv = Instance.new("BodyVelocity")
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.Velocity = direction * START_SPEED
	bv.Parent = mainPart

	local startTime = tick()

	-- Acceleration & Hover Loop
	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		if not banana.Parent or not mainPart.Parent then
			connection:Disconnect()
			return
		end

		local elapsed = tick() - startTime
		local progress = math.clamp(elapsed / ACCEL_TIME, 0, 1)
		local currentSpeed = START_SPEED + (MAX_SPEED - START_SPEED) * progress

		-- Exclude banana, caster, and rider so we never raycast the rider's legs
		local exclude = { banana, char }
		if seat.Occupant and seat.Occupant.Parent and seat.Occupant.Parent ~= char then
			table.insert(exclude, seat.Occupant.Parent)
		end

		local underY = sampleGroundY(mainPart.Position + Vector3.new(0, 6, 0), exclude)
		local lookAhead = math.clamp(4.5 + currentSpeed * 0.06, 4.5, 10.0)
		local aheadY = sampleGroundY(mainPart.Position + direction * lookAhead + Vector3.new(0, 6, 0), exclude)

		local groundY = nil
		if underY and aheadY and aheadY > underY and (aheadY - underY) <= MAX_STEP_CLIMB then
			groundY = aheadY
		elseif underY then
			groundY = underY
		elseif aheadY and (aheadY - (mainPart.Position.Y - HOVER_HEIGHT)) <= MAX_STEP_CLIMB then
			groundY = aheadY
		end

		local vy
		if groundY then
			vy = math.clamp(((groundY + HOVER_HEIGHT) - mainPart.Position.Y) * 14, -40, 60)
		else
			vy = math.max(mainPart.AssemblyLinearVelocity.Y - GLIDE_GRAVITY * dt, -MAX_FALL_SPEED)
		end

		bv.Velocity = Vector3.new(direction.X * currentSpeed, vy, direction.Z * currentSpeed)
		gyro.CFrame = CFrame.lookAt(mainPart.Position, mainPart.Position + direction)
			* CFrame.Angles(math.clamp(vy * 0.008, -0.22, 0.28), 0, 0)
	end)

	-- Hit Detection
	local hitDebounce = {}
	mainPart.Touched:Connect(function(hit)
		local model = hit:FindFirstAncestorOfClass("Model")
		if model and model ~= char and not hitDebounce[model] then
			local th = model:FindFirstChildOfClass("Humanoid")
			local tr = model:FindFirstChild("HumanoidRootPart")
			if th and tr and th.Health > 0 then
				hitDebounce[model] = true

				-- Damage
				th:TakeDamage(BANANA_DAMAGE)

				-- Knockback (Sideways and slightly Up)
				local toTarget = (tr.Position - mainPart.Position).Unit
				local rightVec = mainPart.CFrame.RightVector
				local dot = toTarget:Dot(rightVec)
				local sideDir = rightVec
				if dot < 0 then sideDir = -rightVec end

				local kbDir = (sideDir * 1.5 + Vector3.new(0, 1.2, 0)).Unit

				local kb = Instance.new("BodyVelocity")
				kb.Velocity = kbDir * 80
				kb.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				kb.Parent = tr
				ds:AddItem(kb, 0.2)

				task.delay(1, function() hitDebounce[model] = nil end)
			end
		end
	end)

	-- Despawn Logic
	task.delay(BANANA_LIFETIME, function()
		if banana and banana.Parent then
			local exp = Instance.new("Explosion")
			exp.Position = mainPart.Position
			exp.BlastRadius = 0
			exp.BlastPressure = 0
			exp.Parent = workspace

			banana:Destroy()
		end
		if connection and connection.Connected then
			connection:Disconnect()
		end
	end)
end)

print("BananaHandler loaded!")
