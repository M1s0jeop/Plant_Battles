-- RivalBots: potted-flower fighters that fill the server up to TARGET fighters, so there is always someone to fight.
-- They walk the lanes, pick up pollen, contest the Heartbloom, fight players and each other, and run to an awake hive when loaded or hurt.
-- They carry pollen like players do: beat one and it all falls out.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local PhysicsService = game:GetService("PhysicsService")

local TARGET = 5 -- players + rivals
local MAX_ON_ONE = 2 -- how many rivals may gang up on the same fighter

local Bloom = require(RS:WaitForChild("Bloom"))
local map = workspace:WaitForChild("Map")
local world = map:WaitForChild("WorldGeometry")
while not _G.Bloom do task.wait() end
local B = _G.Bloom
local assets = RS:WaitForChild("BasinAssets")
local rgb, V3, V2 = Color3.fromRGB, Vector3.new, Vector2.new
local rng = Random.new()

local KINDS = {
	{ name = "Thistle", petals = rgb(176, 96, 226), pot = rgb(196, 110, 74), hp = 100, speed = 17, range = 5, brave = 0.25, bank = 40, melee = 9, shot = 8 },
	{ name = "Posy", petals = rgb(255, 128, 168), pot = rgb(120, 160, 200), hp = 85, speed = 18, range = 26, brave = 0.45, bank = 28, melee = 6, shot = 11 },
	{ name = "Bramble", petals = rgb(214, 58, 62), pot = rgb(104, 92, 104), hp = 135, speed = 15, range = 5, brave = 0.12, bank = 60, melee = 11, shot = 7 },
	{ name = "Marigold", petals = rgb(255, 178, 48), pot = rgb(92, 150, 96), hp = 100, speed = 17, range = 18, brave = 0.3, bank = 34, melee = 8, shot = 9 },
}

------------------------------------------------------------ walking routes: points on the lanes, linked where lanes meet
local nodes = {}
do
	local function add(p)
		for i, n in ipairs(nodes) do if (n.p - p).Magnitude < 9 then return i end end
		nodes[#nodes + 1] = { p = p, to = {} }
		return #nodes
	end
	for _, l in ipairs(Bloom.LANES) do
		local last
		for i = 1, #l do
			local steps = i == 1 and 1 or math.max(1, math.ceil((l[i] - l[i - 1]).Magnitude / 26))
			for k = 1, steps do
				local id = add(i == 1 and l[1] or l[i - 1]:Lerp(l[i], k / steps))
				if last and last ~= id then
					local d = (nodes[id].p - nodes[last].p).Magnitude
					nodes[id].to[last], nodes[last].to[id] = d, d
				end
				last = id
			end
		end
	end
end
local function nearestNode(p)
	local best, bd
	for i, n in ipairs(nodes) do local d = (n.p - p).Magnitude if not bd or d < bd then best, bd = i, d end end
	return best
end
local function route(from, to) -- plain Dijkstra, about a hundred points
	local a, b = nearestNode(from), nearestNode(to)
	local dist, prev, done = { [a] = 0 }, {}, {}
	while true do
		local u, ud
		for i, d in pairs(dist) do if not done[i] and (not ud or d < ud) then u, ud = i, d end end
		if not u or u == b then break end
		done[u] = true
		for v, w in pairs(nodes[u].to) do if not dist[v] or ud + w < dist[v] then dist[v], prev[v] = ud + w, u end end
	end
	local path, u = {}, b
	while u do table.insert(path, 1, nodes[u].p) u = prev[u] end
	-- do not walk back to a first point that is already behind us
	if #path > 1 and (path[2] - from).Magnitude < (path[2] - path[1]).Magnitude then table.remove(path, 1) end
	return path
end

local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Include
sight.FilterDescendantsInstances = { world }
local function clear(a, b) -- nothing solid between two spots, wide enough to walk
	local d = b - a
	local flat = V3(d.X, 0, d.Z)
	if flat.Magnitude < 1 then return true end
	local side = flat.Unit:Cross(V3(0, 1, 0)) * 1.6
	return not workspace:Raycast(a + side, d, sight) and not workspace:Raycast(a - side, d, sight)
end
local function flat(v) return V2(v.X, v.Z) end

------------------------------------------------------------ the body
local group = pcall(function() return PhysicsService:IsCollisionGroupRegistered("Characters") end) and "Characters" or "Default"
local function build(kind, id, at)
	local m = Instance.new("Model")
	m.Name = "Rival_" .. kind.name
	m:SetAttribute("Title", kind.name)
	m:SetAttribute("RivalId", id)
	m:SetAttribute("Pollen", 0)
	m:SetAttribute("KillRewardScale", 2.5)
	local function finish(p)
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true, true
		p.CollisionGroup = group
		p.Parent = m
		return p
	end
	local root = Instance.new("Part")
	root.Name, root.Size, root.Transparency = "HumanoidRootPart", V3(2.2, 2.4, 1.8), 1
	finish(root)
	root.CanCollide, root.Massless = true, false
	local function mesh(name, asset, scale, color)
		local p = assets[asset]:Clone()
		p.Name = name
		p.Size *= scale
		p.Color = color
		return finish(p)
	end
	local function ball(name, size, color)
		local p = Instance.new("Part")
		p.Name, p.Shape, p.Size, p.Color, p.Material = name, Enum.PartType.Ball, V3(size, size, size), color, Enum.Material.SmoothPlastic
		return finish(p)
	end
	local function joint(name, a, b, c0, c1)
		local j = Instance.new("Motor6D")
		j.Name, j.Part0, j.Part1, j.C0, j.C1, j.Parent = name, a, b, c0, c1 or CFrame.identity, a
	end
	local body = mesh("Body", "sproutBody", 1.1, kind.pot)
	joint("Waist", root, body, CFrame.new(0, -0.5, 0))
	local head = mesh("Head", "sproutHead", 1.12, rgb(236, 214, 150))
	joint("Neck", body, head, CFrame.new(0, 1.95, 0))
	local petals = mesh("Petals", "sproutPetals", 1.45, kind.petals)
	petals.CanQuery = false
	joint("Petals", head, petals, CFrame.new(0, 0, 0.35))
	for s = -1, 1, 2 do
		joint("Eye", head, ball("Eye", 0.34, rgb(38, 28, 40)), CFrame.new(0.38 * s, 0.16, -0.95))
		joint("Foot" .. (s < 0 and "L" or "R"), root, ball("Foot", 0.95, rgb(86, 60, 48)), CFrame.new(0.5 * s, -1.95, 0))
	end
	local hum = Instance.new("Humanoid")
	hum.RequiresNeck, hum.BreakJointsOnDeath = false, false
	hum.HipHeight = 1.2
	hum.MaxHealth, hum.Health = kind.hp, kind.hp
	hum.WalkSpeed, hum.JumpPower, hum.UseJumpPower = kind.speed, 48, true
	hum.DisplayName = kind.name
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	hum.NameDisplayDistance, hum.HealthDisplayDistance = 90, 70
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	hum.Parent = m
	m.PrimaryPart = root
	m:PivotTo(CFrame.new(at))
	m.Parent = workspace
	root:SetNetworkOwner(nil)
	return m, root, hum
end

------------------------------------------------------------ fighting
local live = {} -- id -> bot
local function stunned(m)
	return m:GetAttribute("VineRooted") or m:GetAttribute("RubyRooted") or m:GetAttribute("WalnutStunned") or m:GetAttribute("CombatStunned") or m:GetAttribute("VineCaged") or m:GetAttribute("Dazed")
end
local function hurt(b, f, amount)
	local root, hum = B.rootOf(f)
	if not root or Bloom.inHome(root.Position) then return end
	root.Parent:SetAttribute("RivalHitBy", b.id)
	root.Parent:SetAttribute("RivalHitAt", os.clock())
	hum:TakeDamage(amount) -- respects the garden shield and spawn shields
end
local function slap(b, f)
	b.slapAt = os.clock() + 1.05
	B.event:FireAllClients("RivalSlap", b.model)
	task.delay(0.18, function()
		local r = B.rootOf(f)
		if b.model.Parent and b.hum.Health > 0 and r and (r.Position - b.root.Position).Magnitude < 8.5 then hurt(b, f, b.kind.melee) end
	end)
end
local function shoot(b, f, root)
	b.shotAt = os.clock() + rng:NextNumber(2, 3)
	local from = b.root.Position + V3(0, 1.5, 0)
	local t = (root.Position - from).Magnitude / 72
	local aim = root.Position + root.AssemblyLinearVelocity * V3(1, 0, 1) * t * rng:NextNumber(0.1, 0.8)
	t = math.max(0.12, (aim - from).Magnitude / 72)
	B.event:FireAllClients("RivalShot", b.model, from, aim, t, b.kind.petals)
	task.spawn(function()
		local u = 0
		while u < t do
			local was = u
			u = math.min(t, u + game:GetService("RunService").Heartbeat:Wait())
			if KiwiGuard.block(from:Lerp(aim, was / t), from:Lerp(aim, u / t), 0.6, b.model) then return end
		end
		for _, o in ipairs(B.fighters()) do
			local r = o ~= b.model and B.rootOf(o)
			if r and (r.Position - aim).Magnitude < 4.2 then hurt(b, o, b.kind.shot) end
		end
	end)
end
local function slam(b, at)
	b.slamAt = os.clock() + rng:NextNumber(7, 10)
	b.busy = os.clock() + 0.95
	local hit = workspace:Raycast(at + V3(0, 3, 0), V3(0, -20, 0), sight)
	local spot = hit and hit.Position or at - V3(0, 2.5, 0)
	B.event:FireAllClients("RivalSlam", b.model, spot, 0.75, b.kind.petals)
	local d = (spot - b.root.Position) * V3(1, 0, 1)
	b.hum.Jump = true
	b.root.AssemblyLinearVelocity = V3(d.X / 0.75, 62, d.Z / 0.75)
	task.delay(0.75, function()
		if not b.model.Parent or b.hum.Health <= 0 then return end
		for _, o in ipairs(B.fighters()) do
			local r = o ~= b.model and B.rootOf(o)
			if r and ((r.Position - spot) * V3(1, 0, 1)).Magnitude < 8 and r.Position.Y - spot.Y < 6 then hurt(b, o, b.kind.melee * 1.8) end
		end
	end)
end

local function visible(b, f, root)
	local char = root.Parent
	if f:IsA("Player") and char:GetAttribute("PvPSafe") then return false end
	if f:IsA("Player") and _G.RushAt and ((root.Position - _G.RushAt) * V3(1, 0, 1)).Magnitude < 45 then return false end -- busy with a mob rush, that is enough
	if char:FindFirstChildOfClass("ForceField") or char:GetAttribute("RoseVeil") then return false end
	local grass = char:GetAttribute("InBrush")
	if grass and grass ~= b.model:GetAttribute("InBrush") and (root.Position - b.root.Position).Magnitude > 12
		and (char:GetAttribute("RevealUntil") or 0) < workspace:GetServerTimeNow() then return false end
	return not Bloom.inHome(root.Position)
end

local function chooseTarget(b)
	local chasing = {}
	for _, o in pairs(live) do if o ~= b and o.target then chasing[o.target] = (chasing[o.target] or 0) + 1 end end
	local best, score
	for _, f in ipairs(B.fighters()) do
		local root, hum = B.rootOf(f)
		if f ~= b.model and root and visible(b, f, root) then
			local d = (root.Position - b.root.Position).Magnitude
			local n = B.pollenOf(f)
			local isPlayer = f:IsA("Player")
			local limit = (isPlayer and n < 5 and hum.Health < 60) and 0 or MAX_ON_ONE -- leave a struggling newcomer alone
			local egg = isPlayer and f:GetAttribute("CarryEgg") and 1 or 0 -- they want it too, they just cannot carry it
			local reach = 48 + math.min(n, 60) * 0.7 + egg * 35
			if d < reach and (chasing[f] or 0) < limit then
				local s = d - n * 0.5 + hum.Health * 0.1 - (isPlayer and 10 or 0) - (b.target == f and 14 or 0) - egg * 25
				if not score or s < score then best, score = f, s end
			end
		end
	end
	b.target = best
end

local function chooseGoal(b)
	local n = B.pollenOf(b.model)
	local low = b.hum.Health < b.hum.MaxHealth * b.kind.brave
	if n >= b.kind.bank or (low and n >= Bloom.POUR_MIN) then
		local best, bd -- looked up every time: hives fall asleep and wake up
		for _, h in ipairs(B.hives) do
			local d = (h.pos - b.root.Position).Magnitude
			if h.awake and (not bd or d < bd) then best, bd = h, d end
		end
		b.homing = best.pos + best.door * 5.5 + V3(0, 2, 0)
		b.target = nil
		if not low then chooseTarget(b) end -- hits whoever is in the way, but keeps walking
		b.goal = b.homing
		return
	end
	b.homing = nil
	chooseTarget(b)
	-- an open Heartbloom comes first: go there, and only fight people who are in the way or on the island
	if b.likesHeart and not low and B.state:GetAttribute("Heart") ~= "Closed" then
		local tr = b.target and B.rootOf(b.target)
		if tr and (tr.Position - b.root.Position).Magnitude > 14
			and ((b.root.Position - Bloom.HEART).Magnitude > 34 or (tr.Position - Bloom.HEART).Magnitude > 28) then b.target = nil end
		local a = os.clock() * 0.35 + b.id * 1.6 -- keep walking around inside the ring
		b.goal = not b.target and Bloom.HEART + V3(math.cos(a) * 12, 0, math.sin(a) * 12) or nil
		return
	end
	if b.id % 2 == 0 and B.skyEgg and not low and not b.target and (B.skyEgg - b.root.Position).Magnitude < 220 then -- some of them wait below the egg from the sky
		local a = os.clock() * 0.3 + b.id * 1.6
		b.goal = B.skyEgg + V3(math.cos(a) * 11, 0, math.sin(a) * 11)
		return
	end
	-- pollen lying close by
	local best, bd
	for _, o in pairs(B.orbs) do
		local d = (o.pos - b.root.Position).Magnitude
		if not o.nectar and d < (b.target and 16 or 44) and (not bd or d < bd) then best, bd = o.pos, d end
	end
	if best then b.goal = best return end
	if b.target then b.goal = nil return end
	if not b.spot or (flat(b.root.Position) - b.spot).Magnitude < 9 then
		if b.spot then B.setPollen(b.model, n + rng:NextInteger(1, 4)) end -- it did some farming there
		b.spot = Bloom.ROAM[rng:NextInteger(1, #Bloom.ROAM)]
	end
	b.goal = V3(b.spot.X, 26, b.spot.Y)
end

local function walkTo(b, goal)
	local pos = b.root.Position
	local eye = pos + V3(0, 0.6, 0)
	local gd = (flat(goal) - flat(pos)).Magnitude
	if gd < 70 and clear(eye, V3(goal.X, math.max(goal.Y, eye.Y - 6) + 1, goal.Z)) then
		b.path = nil
		b.hum:MoveTo(goal)
	else
		if not b.path or not b.pathGoal or (b.pathGoal - goal).Magnitude > 24 then
			b.path, b.pathGoal = route(flat(pos), flat(goal)), goal
		end
		while #b.path > 1 and (b.path[1] - flat(pos)).Magnitude < 7 do table.remove(b.path, 1) end
		local p = b.path[1]
		if #b.path == 1 and (p - flat(pos)).Magnitude < 7 then p = flat(goal) end -- the lane ends here, the last bit is straight ahead
		if p then b.hum:MoveTo(V3(p.X, pos.Y, p.Y)) end
	end
	-- unstick: jump, then sidestep, then a fresh route
	local now = os.clock()
	if now - (b.checkAt or 0) > 0.8 then
		if b.checkPos and gd > 6 and (pos - b.checkPos).Magnitude < 2 then
			b.stuck = (b.stuck or 0) + 1
			b.hum.Jump = true
			if b.stuck >= 2 then b.path = nil b.dodge = now + 0.5 b.dodgeDir = rng:NextInteger(0, 1) * 2 - 1 end
			if b.stuck >= 6 then b.spot, b.homing, b.stuck = nil, nil, 0 end
		else
			b.stuck = 0
		end
		b.checkAt, b.checkPos = now, pos
	end
end

local function remove(b, how)
	live[b.id] = nil
	B.bots[b.model] = nil
	if how then B.event:FireAllClients(how, b.model, b.root.Position, b.kind.petals) end
	task.delay(how == "RivalDown" and 1.1 or 0.1, function() b.model:Destroy() end)
end

local function step(b)
	local now = os.clock()
	local m, hum, root = b.model, b.hum, b.root
	if not m.Parent or hum.Health <= 0 then return end
	if root.Position.Y < 0 then remove(b) return end
	if stunned(m) or now < (b.busy or 0) then return end
	if hum.WalkSpeed ~= b.setSpeed then b.slowUntil = b.slowUntil or now + 2.5 else b.slowUntil = nil end -- let slows from abilities work for a moment
	if not b.slowUntil or now > b.slowUntil then
		b.setSpeed = b.kind.speed + (b.homing and 1 or 0)
		hum.WalkSpeed, b.slowUntil = b.setSpeed, nil
	end
	if now > (b.thinkAt or 0) then
		b.thinkAt = now + 0.45
		chooseGoal(b)
	end
	local tr = b.target and B.rootOf(b.target)
	if tr then
		local d = (tr.Position - root.Position).Magnitude
		local see = clear(root.Position + V3(0, 1, 0), tr.Position + V3(0, 1, 0))
		if d < 7.5 and now > (b.slapAt or 0) then slap(b, b.target)
		elseif d < 24 and d > 8 and see and now > (b.slamAt or 0) and rng:NextNumber() < 0.12 then slam(b, tr.Position) return
		elseif d < 58 and d > 7 and see and now > (b.shotAt or 0) then shoot(b, b.target, tr) end
		if not b.goal then
			if see and d < b.kind.range + 9 then -- circle around, change direction now and then
				if now > (b.turnAt or 0) then b.turnAt, b.dir = now + rng:NextNumber(0.6, 1.7), rng:NextInteger(0, 1) * 2 - 1 end
				local away = (root.Position - tr.Position) * V3(1, 0, 1)
				away = away.Magnitude > 0.1 and away.Unit or V3(1, 0, 0)
				local want = tr.Position + away * b.kind.range + away:Cross(V3(0, 1, 0)) * b.dir * 8
				hum:MoveTo(want)
				if rng:NextNumber() < 0.035 then hum.Jump = true end
			else
				walkTo(b, tr.Position)
			end
			return
		end
	end
	if now < (b.dodge or 0) then
		local side = root.CFrame.RightVector * b.dodgeDir * 8
		hum:MoveTo(root.Position + side)
	elseif b.goal then
		walkTo(b, b.goal)
	end
end

------------------------------------------------------------ keep the map populated
local function spawnBot(id)
	local kind = KINDS[(id - 1) % #KINDS + 1]
	local best, far
	for _ = 1, 5 do
		local p = Bloom.ROAM[rng:NextInteger(1, #Bloom.ROAM)]
		local near = 999
		for _, f in ipairs(B.fighters()) do local r = B.rootOf(f) if r then near = math.min(near, (flat(r.Position) - p).Magnitude) end end
		if not far or near > far then best, far = p, near end
	end
	local hit = workspace:Raycast(V3(best.X, 60, best.Y), V3(0, -60, 0), sight)
	local at = V3(best.X, (hit and hit.Position.Y or 26) + 3.2, best.Y)
	local m, root, hum = build(kind, id, at)
	local b = { id = id, kind = kind, model = m, root = root, hum = hum, setSpeed = kind.speed, likesHeart = rng:NextNumber() < 0.85 }
	live[id] = b
	B.bots[m] = true
	B.watch(m, hum)
	B.setPollen(m, rng:NextInteger(2, 9))
	B.event:FireAllClients("RivalSpawn", m, at, kind.petals)
	hum.Died:Once(function()
		if live[id] ~= b then return end
		B.died(m, root.Position)
		remove(b, "RivalDown")
	end)
end

local nextSpawn = {}
task.spawn(function()
	task.wait(3)
	while true do
		task.wait(0.5)
		local want = #Players:GetPlayers() == 0 and 0 or math.clamp(TARGET - #Players:GetPlayers(), 0, #KINDS)
		for id = 1, #KINDS do
			local b = live[id]
			if b then
				nextSpawn[id] = os.clock() + 6
				if id > want and not b.target then remove(b, "RivalHome") end
			elseif id <= want and os.clock() > (nextSpawn[id] or 0) then
				spawnBot(id)
			end
		end
	end
end)
while true do
	task.wait(0.12)
	for _, b in pairs(live) do
		local ok, err = pcall(step, b)
		if not ok and not b.warned then b.warned = true warn("[RivalBots] " .. tostring(err)) end
	end
end
