-- BananaHandler: Banana Surf. You stand on a big banana that gets faster and faster (BananaClient moves your own character, so it is smooth),
-- steer it, hop with it and ram whoever is in the way. Press the key again and you flip off while the banana shoots on and bursts:
-- the faster you were, the harder. Here are only the rules; BananaMoves draws it on every screen.

local RS = game:GetService("ReplicatedStorage")
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Path = require(RS:WaitForChild("BananaPath"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))

local Abilities = RS:WaitForChild("Abilities")
local BananaSpawn = Abilities:WaitForChild("BananaSpawn")
local BananaKick = Abilities:WaitForChild("BananaKick")
local BananaFX = Abilities:WaitForChild("BananaFX")

local RAM_DAMAGE = 45
local RAM_AGAIN = 1            -- seconds until the same enemy can be rammed again
local BURST_MIN, BURST_MAX = 12, 30 -- the kicked banana, by how fast you were
local BURST_RADIUS = 10

local rides = {}   -- [player] = ride
local readyAt = {} -- [player] = when the next one may start
local lastId = 0

local function knock(root, velocity)
	if root.Anchored then return end
	local kb = Instance.new("BodyVelocity")
	kb.Velocity = velocity
	kb.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	kb.Parent = root
	Debris:AddItem(kb, 0.2)
end

local function hurt(pos, power, char)
	for _, e in ipairs(CombatTargets.getAll(char)) do
		local d = e.root.Position - pos
		if d.Magnitude <= BURST_RADIUS + (e.model:GetAttribute("IsBoss") and 3 or 0) then
			e.hum:TakeDamage(math.floor(BURST_MIN + (BURST_MAX - BURST_MIN) * power + 0.5) * Up.dmg(char, "banana_surf"))
			local out = d * Vector3.new(1, 0, 1)
			knock(e.root, ((out.Magnitude > 0.1 and out.Unit or Vector3.xAxis) + Vector3.new(0, 1.4, 0)).Unit * 55)
		end
	end
end
-- the banana without a rider: slides on along the ground until it meets something or its time is up, then bursts
local function kick(char, from, dir, power)
	lastId += 1
	local id, speed = lastId, Path.kickSpeed(power)
	BananaFX:FireAllClients("kick", id, char, from, dir, speed)
	local pos, t = from, 0
	local skip = { char }
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		t += dt
		local step = dir * speed * dt
		local wall = Path.cast(pos, step + dir * 3, skip)
		local hit = wall and wall.Normal.Y < 0.6
		if not hit and KiwiGuard.block(pos, pos + step, 1.5, char) then -- it bursts on the kiwi, nobody gets hurt
			conn:Disconnect()
			BananaFX:FireAllClients("burst", id, pos, power)
			return
		end
		if not hit then
			pos += step
			local g = Path.cast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), skip)
			if g then pos = Vector3.new(pos.X, g.Position.Y + 1.4, pos.Z) end
			for _, e in ipairs(CombatTargets.getAll(char)) do
				if (e.root.Position - pos).Magnitude <= 5.5 then hit = true break end
			end
		end
		if hit or t >= Path.KICK_TIME then
			conn:Disconnect()
			BananaFX:FireAllClients("burst", id, pos, power)
			hurt(pos, power, char)
		end
	end)
end

BananaSpawn.OnServerEvent:Connect(function(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or rides[player] then return end
	local now = os.clock()
	if now < (readyAt[player] or 0) - 0.3 then return end
	readyAt[player] = now + Path.RIDE_COOLDOWN * Up.cd(player, "banana_surf")
	rides[player] = { char = char, root = root, hum = hum, start = now, last = root.Position, hit = {} }
	BananaFX:FireAllClients("ride", char)
end)

local function finish(player, R)
	rides[player] = nil
	local now = os.clock()
	readyAt[player] = math.max(readyAt[player] or 0, now + Path.RIDE_PAUSE)
	return math.clamp((now - R.start) / Path.RIDE_ACCEL, 0, 1)
end
-- dir: where the banana goes on; crash: it hit a wall right there; no dir: the rider was knocked off
BananaKick.OnServerEvent:Connect(function(player, dir, crash)
	local R = rides[player]
	if not R or R.char ~= player.Character or not R.root.Parent then return end
	local power = finish(player, R)
	dir = typeof(dir) == "Vector3" and dir * Vector3.new(1, 0, 1)
	if not dir or dir ~= dir or dir.Magnitude < 0.05 then
		BananaFX:FireAllClients("fall", R.char)
		return
	end
	dir = dir.Unit
	local from = R.root.Position - Vector3.new(0, 3, 0)
	if crash then
		BananaFX:FireAllClients("burst", nil, from + dir * 4 + Vector3.new(0, 1, 0), power, nil, R.char)
		hurt(from + dir * 4, power, R.char)
	else
		kick(R.char, from, dir, power)
	end
end)

RunService.Heartbeat:Connect(function()
	if not next(rides) then return end
	local now = os.clock()
	local targets = CombatTargets.getAll(nil)
	for player, R in pairs(rides) do
		local root = R.root
		if not root.Parent or R.hum.Health <= 0 or now - R.start > Path.RIDE_TIME + 1.5 then
			finish(player, R)
			BananaFX:FireAllClients("fall", R.char)
			continue
		end
		-- RAM: everybody between where the banana was and where its front is now
		local pos = root.Position
		local a = (pos - R.last).Magnitude < 45 and R.last or pos
		R.last = pos
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		look = look.Magnitude > 0.05 and look.Unit or Vector3.zAxis
		local way = (pos + look * 4 - a) * Vector3.new(1, 0, 1)
		for _, e in ipairs(targets) do
			if e.model == R.char or e.hum.Health <= 0 or now < (R.hit[e.model] or 0) then continue end
			local d = e.root.Position - a
			if math.abs(e.root.Position.Y - (pos.Y - 2)) > 6 then continue end
			d *= Vector3.new(1, 0, 1)
			local k = math.clamp(d:Dot(way) / math.max(way:Dot(way), 0.01), 0, 1)
			if (d - way * k).Magnitude > 3.6 + (e.model:GetAttribute("IsBoss") and 3 or 0) then continue end
			R.hit[e.model] = now + RAM_AGAIN
			e.hum:TakeDamage(RAM_DAMAGE * Up.dmg(player, "banana_surf"))
			-- knocked to the side and slightly up
			local right = Vector3.new(-look.Z, 0, look.X)
			local side = d:Dot(right) < 0 and -right or right
			knock(e.root, (side * 1.5 + Vector3.new(0, 1.2, 0)).Unit * 80)
			BananaFX:FireAllClients("ram", e.model, look, R.char)
		end
	end
end)

Players.PlayerRemoving:Connect(function(p) rides[p], readyAt[p] = nil, nil end)

print("BananaHandler loaded!")
