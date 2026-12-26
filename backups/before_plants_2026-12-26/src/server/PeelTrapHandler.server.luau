-- PeelTrapHandler: throw a giant banana peel that lands and waits as a trap. You have three of them; every 7 seconds one comes back.
-- When an enemy steps on it, they ragdoll, slide forward in the direction they were moving, and take minor damage. The peel is consumed on trigger.
-- Here are only the rules; BananaMoves draws the peels on every screen.

local RS = game:GetService("ReplicatedStorage")
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Path = require(RS:WaitForChild("BananaPath"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))

local Abilities = RS:WaitForChild("Abilities")
local PeelThrow = Abilities:WaitForChild("PeelThrow")
local PeelSlip = Abilities:WaitForChild("PeelSlip")
local BananaFX = Abilities:WaitForChild("BananaFX")

-- Config
local CHARGES, RECHARGE = Path.PEEL_CHARGES, Path.PEEL_RECHARGE
local THROW_GRAVITY = 80
local PEEL_LIFETIME = 18        -- how long the trap sits armed
local TRIGGER_RADIUS = 5.5      -- step-on detection
local DAMAGE = 12               -- minor
local SLIDE_SPEED = 55          -- how fast they skid forward
local SLIDE_TIME = 0.9          -- ragdoll/slide duration
local FLIGHT_TIME = 0.85        -- fixed arc time -> we solve velocity to land on target
local MAX_RANGE = 90            -- clamp how far the peel can be thrown

local stock = {}    -- [player] = { n = peels left, at = when the last one came back }
local slipping = {} -- [humanoid] = true (debounce)
local armed = {}    -- [id] = a peel on the ground
local lastId = 0

local function ragdollSlide(hum, root, dir, secs)
	slipping[hum] = true
	local origAutoRotate = hum.AutoRotate
	local origPlatform = hum.PlatformStand

	hum.PlatformStand = true     -- limp ragdoll
	hum.AutoRotate = false

	-- spin the character as they skid (funny tumble)
	local tumble = Instance.new("BodyAngularVelocity")
	tumble.AngularVelocity = Vector3.new(math.random(-6, 6), math.random(-3, 3), math.random(8, 14))
	tumble.MaxTorque = Vector3.new(1, 1, 1) * 4e4
	tumble.P = 3000
	tumble.Parent = root

	-- slide forward in their movement direction
	local slide = Instance.new("BodyVelocity")
	slide.Velocity = dir * SLIDE_SPEED + Vector3.new(0, 8, 0)
	slide.MaxForce = Vector3.new(1, 1, 1) * 5e4
	slide.P = 2500
	slide.Parent = root
	Debris:AddItem(slide, secs * 0.55)
	Debris:AddItem(tumble, secs)

	task.delay(secs, function()
		if hum and hum.Parent then
			hum.PlatformStand = origPlatform
			hum.AutoRotate = origAutoRotate
		end
		slipping[hum] = nil
	end)
end

-- one loop watches all the peels that lie around
local watching
local function watch()
	if watching then return end
	watching = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local targets = CombatTargets.getAll(nil)
		for id, p in pairs(armed) do
			if now > p.ends then
				armed[id] = nil
				BananaFX:FireAllClients("wilt", id)
				continue
			end
			for _, e in ipairs(targets) do
				if e.model == p.char or slipping[e.hum] or e.hum.Health <= 0 then continue end
				local d = e.root.Position - p.pos
				if math.abs(d.Y) < 5 and Vector3.new(d.X, 0, d.Z).Magnitude <= p.radius then
					armed[id] = nil
					-- direction they were moving (fallback to facing)
					local dir = e.root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
					if dir.Magnitude < 3 then dir = e.root.CFrame.LookVector * Vector3.new(1, 0, 1) end
					if dir.Magnitude < 0.01 then dir = p.dir end
					dir = dir.Unit
					e.hum:TakeDamage(p.damage * Up.dmg(p.char, "peel_trap"))
					if p.slip then p.slip(e) else ragdollSlide(e.hum, e.root, dir, SLIDE_TIME * Up.sp(p.char, "peel_trap")) end
					PeelSlip:FireAllClients(id, e.model, dir, p.pos)
					break
				end
			end
		end
		if not next(armed) then
			watching:Disconnect()
			watching = nil
		end
	end)
end

-- o = { char, thrower, from, target, skip, shadow, radius, life, damage, gravity, flight, slip }; the shadow clone uses it too (_G.BananaAPI)
local function throw(o)
	lastId += 1
	local id, from = lastId, o.from
	local g = Vector3.new(0, -(o.gravity or THROW_GRAVITY), 0)
	local flight = o.flight or FLIGHT_TIME
	-- the speed that brings it to the target in exactly that time
	local v = (o.target - from - 0.5 * g * flight * flight) / flight
	BananaFX:FireAllClients("peel", id, o.thrower or o.char, from, v, g, flight, o.shadow)
	task.spawn(function()
		local pos, t = from, 0
		while t < flight do
			t = math.min(t + RunService.Heartbeat:Wait(), flight)
			local new = from + v * t + 0.5 * g * t * t
			if KiwiGuard.block(pos, new, 0.8, o.thrower or o.char) then
				BananaFX:FireAllClients("wilt", id)
				return
			end
			local r = workspace:Raycast(pos, new - pos, o.params)
			if r and (r.Instance.CanCollide or r.Instance.Name == "Sea" or Path.actor(r.Instance)) then pos = r.Position break end -- something solid on the way
			pos = new
		end
		local r = Path.cast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -60, 0), o.skip)
		if r then pos = r.Position end
		BananaFX:FireAllClients("land", id, pos, r and r.Normal or Vector3.yAxis, o.shadow, o.life or PEEL_LIFETIME)
		local dir = v * Vector3.new(1, 0, 1)
		armed[id] = { char = o.char, pos = pos, ends = os.clock() + (o.life or PEEL_LIFETIME), radius = o.radius or TRIGGER_RADIUS, damage = o.damage or DAMAGE, slip = o.slip, dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.zAxis }
		watch()
	end)
end

local function peelsOf(player)
	local s, now = stock[player], os.clock()
	local RECHARGE = RECHARGE * Up.cd(player, "peel_trap")
	if not s then
		s = { n = CHARGES, at = now }
		stock[player] = s
	end
	while s.n < CHARGES and now - s.at >= RECHARGE - 0.1 do
		s.n += 1
		s.at += RECHARGE
	end
	if s.n >= CHARGES then s.at = now end
	return s
end

PeelThrow.OnServerEvent:Connect(function(caster, targetPos)
	if typeof(targetPos) ~= "Vector3" or targetPos ~= targetPos then return end
	local char = caster.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end
	local s = peelsOf(caster)
	if s.n <= 0 then return end
	s.n -= 1

	-- clamp the landing target to MAX_RANGE from the thrower
	local flatOff = Vector3.new(targetPos.X - root.Position.X, 0, targetPos.Z - root.Position.Z)
	if flatOff.Magnitude > MAX_RANGE then
		local clamped = root.Position + flatOff.Unit * MAX_RANGE
		targetPos = Vector3.new(clamped.X, targetPos.Y, clamped.Z)
	end
	local flatDir = flatOff.Magnitude > 0.01 and flatOff.Unit or root.CFrame.LookVector
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { char }
	params.FilterType = Enum.RaycastFilterType.Exclude
	throw({ char = char, from = root.Position + flatDir * 3 + Vector3.new(0, 3, 0), target = targetPos, skip = { char }, params = params })
end)

Players.PlayerRemoving:Connect(function(p) stock[p] = nil end)
_G.BananaAPI = _G.BananaAPI or {}
_G.BananaAPI.peel = throw

print("PeelTrapHandler loaded!")
