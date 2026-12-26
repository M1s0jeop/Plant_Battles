-- RollingMelonClient: Melon Rodeo, riding on top of a giant melon. Your own screen moves you, so it is smooth; the server looks who gets under it.
-- Move with the keys or the stick: the melon is heavy and answers slowly. Jump: high up into the air, the melon stays (land on it and it throws you
-- up again, slam onto it and it bursts). The key again: kick it away. The rules are in RollingMelonHandler, the look in MelonMoves.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("MelonRules"))
local Ball = require(RS:WaitForChild("KiwiRules"))
local Moves = require(RS:WaitForChild("MelonMoves"))
local Mouse = require(RS:WaitForChild("BananaMoves"))
local Abilities = RS:WaitForChild("Abilities")
local Start, Stop = Abilities:WaitForChild("RollingMelonStart"), Abilities:WaitForChild("RollingMelonStop")

local char = script.Parent
local root, hum = char:WaitForChild("HumanoidRootPart"), char:WaitForChild("Humanoid")
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local GRAVITY, MAX_FALL = 110, 90
local COOLDOWN = Rules.RIDE_COOLDOWN
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("rolling_melon")):Connect(Up.live(myself, "rolling_melon", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed, ride, stays = -COOLDOWN, nil, 0

local function myKey()
	for s, id in pairs(_G.EquippedAbilities or {}) do if id == "rolling_melon" then return KEYS[s] end end
	return nil
end
RunService.Heartbeat:Connect(function()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	_G.AbilityCooldowns.rolling_melon = ride and { lastUsed = 0, cd = 0, stackText = "KICK" } or { lastUsed = lastUsed, cd = COOLDOWN }
end)
local function caught()
	if root.Anchored or root:FindFirstChild("SwallowWeld") then return true end
	for _, a in ipairs({ "FlytrapForm", "SunForm", "CannonForm", "CombatStunned", "WalnutStunned", "VineRooted", "RubyRooted" }) do if char:GetAttribute(a) then return true end end
	return false
end

-- off the melon. kind: "jump", "kick", "burst", "fall"; keep: already flying (a spring onion)
local function off(kind, dir, keep)
	local R = ride
	if not R then return end
	ride = nil
	lastUsed = tick()
	R.conn:Disconnect()
	R.jump:Disconnect()
	R.move:Destroy()
	R.level:Destroy()
	R.at:Destroy()
	local r = Rules.radius(R.t)
	local pos = R.mid or root.Position - UP * (R.foot + r)
	local vel = R.vel * 0.25
	if kind == "kick" then vel = dir * Rules.KICK_SPEED end
	if hum.Health > 0 and root.Parent then
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
		if keep then root.AssemblyLinearVelocity = keep
		elseif kind == "jump" then root.AssemblyLinearVelocity = R.vel * 0.25 + UP * Rules.LEAP
		elseif kind == "kick" then root.AssemblyLinearVelocity = dir * -14 + UP * 52
		elseif kind == "burst" then root.AssemblyLinearVelocity = R.vel * 0.3 + UP * 80 end
	end
	Moves.rideEnd(char, kind, pos, vel, Rules.size(R.t))
	stays = tick() + 0.4
	if not R.told then Stop:FireServer(kind, pos, vel) end
end

local cast = RaycastParams.new()
local function step(dt)
	local R = ride
	if hum.Health <= 0 or not root.Parent or caught() then off("fall") return end
	if R.t > 0.05 and root.AssemblyLinearVelocity.Y > 130 then off("jump", nil, root.AssemblyLinearVelocity) return end -- the spring onion bounces off it
	R.t += dt
	if R.t > Rules.RIDE_TIME then off("burst") return end
	local r = Rules.radius(R.t)
	local pos = root.Position
	local up = R.foot + r - 0.12 -- from the middle of the melon to the rider's middle
	local mid = pos - UP * up
	R.mid = mid

	-- heavy: it only slowly does what you want
	local want = hum.MoveDirection * FLAT
	local goal = want * Rules.topSpeed(R.t)
	local change = goal - R.vel
	local most = (want.Magnitude > 0.1 and Rules.ACCEL or Rules.COAST) * Up.sp(myself, "rolling_melon") * dt
	R.vel += change.Magnitude > most and change.Unit * most or change

	-- walls: the melon bumps back; the rider can hit something too
	local world = Ball.world()
	local speed = R.vel.Magnitude
	if speed > 1 then
		local dir = R.vel / speed
		local way = dir * (speed * dt + 0.6)
		local hit = workspace:Spherecast(mid + UP * r * 0.3 - dir * 0.3, r * 0.72, way + dir * (r * 0.28 + 0.3), world)
		if not hit or hit.Normal.Y > 0.55 then hit = workspace:Spherecast(pos - dir * 0.3, 1.2, way + dir * 0.6, world) end
		if hit and hit.Normal.Y < 0.55 then
			local n = hit.Normal * FLAT
			if n.Magnitude > 0.05 then
				n = n.Unit
				local into = -R.vel:Dot(n)
				if into > 0 then
					R.vel += n * into * (into > 12 and 1.55 or 1.05)
					if into > 12 and R.t - R.bump > 0.4 then R.bump = R.t Moves.bump(char, hit.Position, n) end
				end
			end
		end
	end

	-- height: a wide ball rolls over small steps
	local q = r * 0.6
	local from = Vector3.new(pos.X, math.max(pos.Y, mid.Y + r), pos.Z)
	local floor = workspace:Spherecast(from, q, UP * -(2 * r + 34), world) or workspace:Raycast(from, UP * -(2 * r + 34), world)
	local ground = floor and floor.Position.Y
	local goalY = ground and ground + r + up
	if goalY then -- a ceiling
		local roof = workspace:Raycast(pos, UP * math.max(goalY - pos.Y + 4, 4), world)
		if roof then goalY = math.min(goalY, roof.Position.Y - 3.2) end
	end
	if goalY and pos.Y - goalY < 0.8 + R.drop then
		R.vy = math.clamp((goalY - pos.Y) * 18, -50, 70)
		if R.air > 0.35 then Moves.bump(char, mid - UP * r, UP) end -- landed
		R.air, R.drop = 0, 0.6
	else
		R.air += dt
		R.drop = 0
		R.vy = math.max(math.min(R.vy, 10) - GRAVITY * dt, -MAX_FALL)
	end
	R.move.VectorVelocity = R.vel + UP * R.vy
	local face = speed > 3 and R.vel or want
	if face.Magnitude > 0.1 then R.face = face.Unit end
	R.level.CFrame = CFrame.lookAt(Vector3.zero, R.face)
	if hum:GetState() ~= Enum.HumanoidStateType.Physics then hum:ChangeState(Enum.HumanoidStateType.Physics) end
end

local function start()
	local look = root.CFrame.LookVector * FLAT
	look = look.Magnitude > 0.05 and look.Unit or Vector3.new(0, 0, -1)
	local R = { t = 0, vel = root.AssemblyLinearVelocity * FLAT, vy = 0, face = look, foot = hum.HipHeight + root.Size.Y / 2, bump = -9, air = 0, drop = 0.6 }
	if R.vel.Magnitude > 20 then R.vel = R.vel.Unit * 20 end
	ride = R
	R.at = Instance.new("Attachment")
	R.at.Name = "MelonRideAt"
	R.at.Parent = root
	R.move = Instance.new("LinearVelocity")
	R.move.Name = "MelonVelocity" -- BloomWorld lets the river carry you while it is there
	R.move.Attachment0, R.move.RelativeTo, R.move.ForceLimitsEnabled = R.at, Enum.ActuatorRelativeTo.World, false
	R.move.VectorVelocity = R.vel
	R.move.Parent = root
	R.level = Instance.new("AlignOrientation")
	R.level.Mode, R.level.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, R.at
	R.level.MaxTorque, R.level.Responsiveness, R.level.CFrame = math.huge, 40, CFrame.lookAt(Vector3.zero, look)
	R.level.Parent = root
	hum:ChangeState(Enum.HumanoidStateType.Physics)
	Moves.ride(char)
	R.conn = RunService.PreSimulation:Connect(step)
	R.jump = UIS.JumpRequest:Connect(function() if ride == R and R.t > 0.45 then off("jump") end end)
	Start:FireServer()
end
Stop.OnClientEvent:Connect(function() -- the server says no, or it was late
	if ride then ride.told = true off("fall") end
end)
script.Destroying:Connect(function() if ride then ride.told = true off("fall") end end)

-- coming down on your own melon: it is a trampoline
RunService.Heartbeat:Connect(function()
	if ride or tick() < stays or os.clock() - (Moves.landedAt or 0) < 0.8 or hum.Health <= 0 or root:FindFirstChild("MelonSlam") then return end
	local pos, r = Moves.waiting(char)
	if not pos or root.AssemblyLinearVelocity.Y > -8 or caught() then return end
	local d = root.Position - pos
	local feet = d.Y - hum.HipHeight - root.Size.Y / 2
	if (d * FLAT).Magnitude < r * 0.95 and feet < r + 0.4 and feet > -r * 0.6 then
		stays = tick() + 0.3
		root.AssemblyLinearVelocity = root.AssemblyLinearVelocity * FLAT + UP * Rules.TRAMPOLINE
		Moves.boing(char)
	end
end)

UIS.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= myKey() then return end
	if ride then
		if ride.t > 0.4 then
			local d = (Mouse.aim(char) - root.Position) * FLAT
			off("kick", d.Magnitude > 2 and d.Unit or ride.face)
		end
	elseif tick() - lastUsed >= COOLDOWN and hum.Health > 0 and not caught() and not hum.PlatformStand and hum:GetState() ~= Enum.HumanoidStateType.Physics and not root:FindFirstChild("MelonSlam") then
		start()
	end
end)
