-- BananaClient: Banana Surf. Your own screen moves your character, so the ride is smooth; the server only looks who you ram.
-- It goes mostly straight; the movement keys (or the stick) only nudge it left or right. Hop with jump, press the key again to flip off and kick the banana away: it shoots on and bursts.

local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local char = script.Parent
local root = char:WaitForChild("HumanoidRootPart")
local hum = char:WaitForChild("Humanoid")

local Abilities = RS:WaitForChild("Abilities")
local BananaSpawn = Abilities:WaitForChild("BananaSpawn")
local BananaKick = Abilities:WaitForChild("BananaKick")
local Moves = require(RS:WaitForChild("BananaMoves"))
local Path = require(RS:WaitForChild("BananaPath"))

local COOLDOWN = Path.RIDE_COOLDOWN
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("banana_surf")):Connect(Up.live(myself, "banana_surf", COOLDOWN, function(v) COOLDOWN = v end))
local HOVER = 2.25             -- the feet are this high above the ground (the banana is in between)
local MAX_STEP_CLIMB = 6       -- smooth glide up stairs/slopes without climbing vertical walls
local GLIDE_GRAVITY, MAX_FALL = 30, 46
local HOP, HOP_GRAVITY = 44, 84
local TURN_SLOW, TURN_FAST = math.rad(26), math.rad(12) -- it wants to go straight: this is all you can turn it in a second, at the start and at full speed
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis

local readyAt, lastUsed = 0, -COOLDOWN
local ride

local SLOT_KEYCODES = {
	[1] = Enum.KeyCode.Q,
	[2] = Enum.KeyCode.E,
	[3] = Enum.KeyCode.R,
	[4] = Enum.KeyCode.F
}
local function getMyKey()
	if _G.EquippedAbilities then
		for s, id in pairs(_G.EquippedAbilities) do
			if id == "banana_surf" then return SLOT_KEYCODES[s], s end
		end
	end
	return nil, nil
end

RunService.Heartbeat:Connect(function()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	_G.AbilityCooldowns["banana_surf"] = ride and { lastUsed = 0, cd = 0, stackText = "KICK" } or { lastUsed = lastUsed, cd = COOLDOWN }
end)

local function finish()
	local R = ride
	ride = nil
	R.move:Destroy()
	R.conn:Disconnect()
	R.jump:Disconnect()
	-- the cooldown counts from the start of the ride, but there is always a short pause after it
	local now = tick()
	readyAt = math.max(readyAt, now + Path.RIDE_PAUSE)
	lastUsed = readyAt - COOLDOWN
	return R
end
local function walk(R) -- back to normal
	R.level:Destroy()
	R.at:Destroy()
	if not ride and hum.Health > 0 and hum:GetState() == Enum.HumanoidStateType.Physics then hum:ChangeState(Enum.HumanoidStateType.Freefall) end
end
local function throwRider(R, velocity) -- level again, and off; for a moment nothing slows the flight
	task.delay(0.42, walk, R)
	if hum.Health <= 0 or not root.Parent then return end
	R.level.CFrame = CFrame.lookAt(Vector3.zero, R.dir)
	local look = root.CFrame.LookVector * FLAT
	if look.Magnitude > 0.05 then root.CFrame = CFrame.lookAt(root.Position, root.Position + look) end
	root.AssemblyAngularVelocity = Vector3.zero
	root.AssemblyLinearVelocity = velocity
end
local function kick()
	local R = finish()
	Moves.kick(nil, char, root.Position - UP * 3, R.dir, Path.kickSpeed(R.power))
	BananaKick:FireServer(R.dir)
	throwRider(R, R.dir * (12 + 26 * R.power) + UP * 52)
end
local function crash()
	local R = finish()
	BananaKick:FireServer(R.dir, true)
	Moves.burst(nil, root.Position - UP * 2 + R.dir * 4, R.power, nil, char)
	throwRider(R, R.dir * -26 + UP * 38)
end
local function fall()
	walk(finish())
	BananaKick:FireServer()
	Moves.fall(char)
end

local function step(dt)
	local R = ride
	if hum.Health <= 0 or not char.Parent or not root.Parent then
		fall()
		return
	end
	-- caught, grabbed or knocked away by somebody: no more riding
	if root.Anchored or root:FindFirstChildWhichIsA("BodyMover") then fall() return end
	R.t += dt
	if R.t >= Path.RIDE_TIME then kick() return end
	local speed = Path.rideSpeed(R.t) * Up.sp(myself, "banana_surf")
	R.power = math.clamp(R.t / Path.RIDE_ACCEL, 0, 1)

	-- steering
	local want = hum.MoveDirection * FLAT
	local pull = want.Magnitude > 0.15 and R.dir:Cross(want.Unit).Y or 0 -- only what points sideways counts: 1 left, -1 right
	R.steer += (pull - R.steer) * math.min(1, dt * 6)
	R.dir = (CFrame.Angles(0, R.steer * (TURN_SLOW + (TURN_FAST - TURN_SLOW) * R.power) * dt, 0) * R.dir * FLAT).Unit

	-- walls: head-on it is over, otherwise it slides along
	local skip = { char }
	local pos = root.Position
	local wall = Path.cast(pos - UP * 0.6, R.dir * (5.2 + speed * dt * 2), skip)
	if wall and wall.Normal.Y < 0.55 then
		local n = (wall.Normal * FLAT).Unit
		local into = -R.dir:Dot(n)
		if into > 0.72 and speed > 50 then crash() return end
		if into > 0 then
			local along = R.dir + n * into
			if along.Magnitude < 0.05 then along = n:Cross(UP) end
			R.dir = (along.Unit + n * 0.12).Unit
			if R.t - R.clang > 0.35 and speed > 25 then
				R.clang = R.t
				Moves.clang(char, wall.Position, n)
			end
		end
	end

	-- height: over the ground right here, or already up the next step
	local function groundAt(p)
		local g = Path.cast(p + UP * 4, UP * -34, skip)
		return g and g.Position.Y
	end
	local under, ahead = groundAt(pos), groundAt(pos + R.dir * math.clamp(4.5 + speed * 0.06, 4.5, 11))
	local feet = pos.Y - R.high
	local ground
	if under and ahead and ahead > under and ahead - under <= MAX_STEP_CLIMB then ground = ahead
	elseif under then ground = under
	elseif ahead and ahead - feet <= MAX_STEP_CLIMB then ground = ahead end
	local goal = ground and ground + R.high
	if R.air then
		R.vy = math.max(R.vy - HOP_GRAVITY * dt, -70)
		if goal and R.vy <= 0 and pos.Y + R.vy * dt <= goal + 0.2 then R.air = false end
	end
	if not R.air then
		if goal and pos.Y - goal < 3 then
			R.vy = math.clamp((goal - pos.Y) * 14, -40, 60)
		else -- over an edge: it glides
			R.vy = math.max(math.min(R.vy, 24) - GLIDE_GRAVITY * dt, -MAX_FALL)
		end
	end
	R.move.VectorVelocity = R.dir * speed + UP * R.vy

	-- it leans into the turn and follows the slope
	R.tilt += (math.clamp(R.vy / math.max(speed, 30), -0.45, 0.45) - R.tilt) * math.min(1, dt * 9)
	local turned = R.last:Cross(R.dir).Y / math.max(dt, 1 / 240)
	R.last = R.dir
	R.lean += (math.clamp(turned / 0.36, -1, 1) * 0.2 - R.lean) * math.min(1, dt * 8)
	R.level.CFrame = CFrame.lookAt(Vector3.zero, R.dir) * CFrame.Angles(R.tilt, 0, R.lean)
	if hum:GetState() ~= Enum.HumanoidStateType.Physics then hum:ChangeState(Enum.HumanoidStateType.Physics) end
end

local function start()
	local look = root.CFrame.LookVector * FLAT
	look = look.Magnitude > 0.05 and look.Unit or Vector3.new(0, 0, -1)
	local R = { t = 0, dir = look, last = look, steer = 0, power = 0, vy = 0, tilt = 0, lean = 0, clang = -9, air = false, high = hum.HipHeight + root.Size.Y / 2 + HOVER }
	ride = R
	lastUsed = tick()
	readyAt = lastUsed + COOLDOWN
	R.at = Instance.new("Attachment")
	R.at.Name = "BananaRide"
	R.at.Parent = root
	R.move = Instance.new("LinearVelocity")
	R.move.Attachment0, R.move.RelativeTo, R.move.ForceLimitsEnabled = R.at, Enum.ActuatorRelativeTo.World, false
	R.move.VectorVelocity = look * Path.RIDE_MIN
	R.move.Parent = root
	R.level = Instance.new("AlignOrientation")
	R.level.Mode, R.level.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, R.at
	R.level.MaxTorque, R.level.Responsiveness, R.level.CFrame = math.huge, 60, CFrame.lookAt(Vector3.zero, look)
	R.level.Parent = root
	hum:ChangeState(Enum.HumanoidStateType.Physics)
	R.conn = RunService.PreSimulation:Connect(step)
	R.jump = UIS.JumpRequest:Connect(function()
		if ride == R and not R.air and R.t > 0.25 and R.vy > -14 then R.air, R.vy = true, HOP end
	end)
	Moves.ride(char, true)
	BananaSpawn:FireServer()
end

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	local myKey = getMyKey()
	if not myKey or input.KeyCode ~= myKey then return end
	if ride then
		if ride.t > 0.35 then kick() end
	elseif tick() >= readyAt and hum.Health > 0 and not root.Anchored and not hum.PlatformStand then
		start()
	end
end)
