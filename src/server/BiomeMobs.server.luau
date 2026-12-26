-- BiomeMobs: the brains of the creatures in Critters. Every biome has one with its own trick, and every trick can be turned against it:
--   Dandy Thief   grabs a third of your pollen and runs. It gets out of breath, and everything in its sack drops when you beat it
--   Lurkshroom    pretends to be a mushroom, then bursts into slowing spores
--   Frostcone     rolls at you in a straight line. If it hits a wall it is dizzy
--   Sandsnap      follows you under the sand (nothing can hit it there) and erupts where you stand. Afterwards it is stuck for a while
--   Lily Gulper   a lily pad that pulls you in with its tongue. When the river floods it reaches much further
--   Fuseling      lights its fuse next to you. Hit it while it burns and it flies away from you, into whoever is there
--   Shy Violet    only moves while nobody looks at it. Stare for too long and it blushes and pops up behind you
--   Barkhound     jumps at your leg and hangs on. A dash or a hit shakes it off; if it misses it lies on its back
--   Grumpstump    lobs plums from far away. Come close and it lifts its skirt and runs until it is out of breath
--   Pengourd      three in a line, they slide at you one after another and bowl each other over
--   Pricklepuff   fires all its needles at once. Behind a rock you are safe, and afterwards it is naked and takes double damage
--   Burbler       blows bubbles that lift you up. They catch other creatures too
--   Hothead       breathes fire. After three times it is too hot for itself, runs in circles and then has to cool down (double damage)
-- They only exist while a player is near their home.
-- A mob rush (MobRush) borrows them through _G.SpawnCritter: small ones that swarm you (THINK.Swarm) and a giant that keeps its own trick.
-- m.s is how big one is (1 = normal) and m.power how hard it hits; every distance of a trick a giant uses has to be multiplied by m.s

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local PhysicsService = game:GetService("PhysicsService")

local Bloom = require(RS:WaitForChild("Bloom"))
local Critters = require(RS:WaitForChild("Critters"))
local BossMoves = require(RS:WaitForChild("BossMoves"))
local map = workspace:WaitForChild("Map")
local world = map:WaitForChild("WorldGeometry")
local active = map:WaitForChild("ActiveMobs")
while not _G.Bloom do task.wait() end
local B = _G.Bloom
local protos = ServerStorage.BasinKit.Protos
local V3 = Vector3.new
local FLAT = V3(1, 0, 1)
local rng = Random.new()

local FX = Instance.new("RemoteEvent")
FX.Name = "CritterFX"
FX.Parent = RS:WaitForChild("Abilities")

local function known(name) return PhysicsService:IsCollisionGroupRegistered(name) and name or "Default" end
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Include
sight.FilterDescendantsInstances = { world, map:WaitForChild("Hives") }

local function unit(v) v *= FLAT return v.Magnitude > 0.05 and v.Unit or V3(0, 0, -1) end
local function gap(a, b) return ((a - b) * FLAT).Magnitude end

------------------------------------------------------------ things every creature can do
local mobs = {}
local function act(m, name)
	m.act, m.since = name, os.clock()
	m.model:SetAttribute("ActAt", workspace:GetServerTimeNow())
	m.model:SetAttribute("Act", name)
end
local function pace(m, speed) -- let slowing abilities work for a moment before walking on
	local now = os.clock()
	if m.hum.WalkSpeed ~= m.pace then m.slowed = m.slowed or now + 2.5 else m.slowed = nil end
	if m.slowed and now < m.slowed then return end
	if m.model:GetAttribute("VineThicketSlowed") then speed *= 0.5 end
	m.slowed, m.pace, m.hum.WalkSpeed = nil, speed, speed
end
local function walk(m, to, speed)
	pace(m, speed)
	local now, me = os.clock(), m.root.Position
	if now - (m.walkedAt or 0) > 0.3 then m.checkAt, m.checkPos = now + 0.6, me end
	m.walkedAt = now
	if now > m.checkAt then -- a tree or a rock in the way: hop and go around it
		if gap(me, m.checkPos) < 1.2 and gap(me, to) > 4 then
			m.stuck = (m.stuck or 0) + 1
			m.around, m.side = now + 0.5 + m.stuck * 0.15, (m.side or 1) * -1
			m.hum.Jump = true
			if m.stuck > 8 then m.stuck = 0 m.root.CFrame = CFrame.new(m.home.pos + V3(0, m.def.foot + 0.5, 0)) end
		elseif now > (m.around or 0) + 1 then
			m.stuck = 0
		end
		m.checkAt, m.checkPos = now + 0.6, me
	end
	if now < (m.around or 0) then to = me + unit(to - me):Cross(Vector3.yAxis) * m.side * 8 + unit(to - me) * 2 end
	m.hum:MoveTo(V3(to.X, me.Y, to.Z))
end
local function stay(m) m.hum:MoveTo(m.root.Position) end
local function face(m, to) m.root.CFrame = CFrame.lookAt(m.root.Position, m.root.Position + unit(to - m.root.Position)) end
local function wander(m, reach, speed)
	if gap(m.root.Position, m.home.pos) > reach + 8 then
		walk(m, m.home.pos, speed * 1.3)
	elseif os.clock() > (m.strollAt or 0) then
		m.strollAt = os.clock() + rng:NextNumber(2.5, 5)
		local a, r = rng:NextNumber() * 6.28, rng:NextNumber(3, reach)
		m.stroll = m.home.pos + V3(math.cos(a) * r, 0, math.sin(a) * r)
	end
	if m.stroll and gap(m.root.Position, m.home.pos) <= reach + 8 then walk(m, m.stroll, speed) end
end
local function hide(m, on) -- under sand or water nothing can hit it
	if m.hidden == on then return end
	m.hidden = on
	m.model:SetAttribute("PvPSafe", on or nil)
	m.root.CollisionGroup = known(on and "Digging" or "Characters")
	m.bar.Enabled = not on
end
local function daze(m, seconds)
	act(m, "Dizzy")
	m.wake = os.clock() + seconds
	stay(m)
end
local function sees(m, root) return not workspace:Raycast(m.root.Position + V3(0, 1, 0), root.Position - m.root.Position - V3(0, 1, 0), sight) end

local function prey(m, range, test) -- the closest player it can notice
	local plr, dist, root
	local rush = not m.model:GetAttribute("Rush") and _G.RushAt -- everybody else keeps out of a mob rush
	for _, p in ipairs(Players:GetPlayers()) do
		local r = B.rootOf(p)
		if r and not (rush and gap(r.Position, rush) < 38) and not Bloom.inHome(r.Position) and gap(r.Position, BossMoves.Ice.centre) > 36 and gap(r.Position, BossMoves.Void.centre) > 36 then -- the boss arenas belong to the bosses
			local d = (r.Position - m.root.Position).Magnitude
			local hiding = r.Parent:GetAttribute("RoseVeil") or r.Parent:GetAttribute("InBrush") and d > 12 and (r.Parent:GetAttribute("RevealUntil") or 0) < workspace:GetServerTimeNow()
			if d < range and (not dist or d < dist) and not hiding and (not test or test(p)) then plr, dist, root = p, d, r end
		end
	end
	return plr, dist or 999, root
end

local function shove(f, root, v, hold) -- players move themselves, so their own screen has to do it
	if f:IsA("Player") then FX:FireClient(f, "Shove", v, hold or 0.25) else root.AssemblyLinearVelocity = v end
end
local function hit(m, f, amount, push, hold)
	local root, hum = B.rootOf(f)
	if not root or Bloom.inHome(root.Position) then return false end
	local char = root.Parent
	if char:GetAttribute("CombatInvuln") then return false end
	if char:GetAttribute("CombatParryWindow") then
		daze(m, 1.8)
		if f:IsA("Player") and _G.QuestEvent then _G.QuestEvent(f, "parry") end
		return false
	end
	for _, c in ipairs(char:GetChildren()) do if c:IsA("ForceField") and c.Name ~= "PvPShield" then return false end end
	local block = char:GetAttribute("CombatBlocking")
	char:SetAttribute("NoCredit", os.clock()) -- so no player gets paid for it
	hum.Health = math.max(0, hum.Health - amount * (m.power or 1) * (block and 0.4 or 1) * (f:GetAttribute("Newcomer") and 0.5 or 1)) -- Newcomer: still in the first chapter (QuestService)
	if push and not block then shove(f, root, push, hold) end
	return true
end
local function around(pos, radius) -- players and rivals in a circle
	local list = {}
	for _, f in ipairs(B.fighters()) do
		local root = B.rootOf(f)
		if root and gap(root.Position, pos) < radius and math.abs(root.Position.Y - pos.Y) < 9 then list[#list + 1] = { f, root } end
	end
	return list
end

------------------------------------------------------------ the tricks
local THINK = {}

local function sack(m, n)
	m.carry = math.min(m.carry + n, 60)
	m.model:SetAttribute("Carry", m.carry)
	m.name.Text = m.def.title .. "  (" .. m.carry .. ")"
end
function THINK.Thief(m, now)
	local me = m.root.Position
	local plr, d, root = prey(m, m.carry > 0 and 36 or 50, m.carry == 0 and function(p) return B.pollenOf(p) >= 4 end)
	if m.act == "Grab" then
		stay(m)
		if now - m.since < 0.28 then return end
		local n = plr and B.pollenOf(plr) or 0
		if d < 8 and n > 0 and hit(m, plr, 4) then
			n = math.clamp(math.ceil(n * 0.35), 1, 20)
			B.setPollen(plr, B.pollenOf(plr) - n)
			sack(m, n)
			B.event:FireClient(plr, "Stolen", n)
		end
		if m.act == "Grab" then act(m, "Run") end
		m.breath, m.restUntil = now + 3.4, now + 1.5
	elseif m.carry > 0 and root then -- run away, but it has to catch its breath
		if now > (m.breath or 0) then
			m.breath, m.panting = now + 4.6, now + 1.2
			act(m, "Pant")
		end
		if now < (m.panting or 0) then walk(m, me + unit(me - root.Position) * 6, 5) return end
		if m.act ~= "Run" then act(m, "Run") end
		if now > (m.turnAt or 0) then
			m.turnAt = now + 0.4
			local away, best, score = unit(me - root.Position), nil, nil
			for i = 0, 11 do
				local a = i / 12 * math.pi * 2
				local dir = V3(math.cos(a), 0, math.sin(a))
				local to = me + dir * 16
				local s = dir:Dot(away) + rng:NextNumber() * 0.25 - gap(to, m.home.pos) / 130
				if workspace:Raycast(me, dir * 15, sight) then s -= 3 end
				if to.Z > 128 then s -= 4 end
				if not score or s > score then best, score = to, s end
			end
			m.flee = best
		end
		walk(m, m.flee, 21)
	elseif root and now > (m.restUntil or 0) then -- sneak up on somebody with pollen
		if m.act ~= "Run" then act(m, "Run") end
		walk(m, root.Position, 19)
		if d < 5.5 then act(m, "Grab") end
	else
		if m.act ~= "Walk" then act(m, "Walk") end
		local best, bd -- picks up whatever is lying around
		for p, o in pairs(B.orbs) do
			local q = (o.pos - me).Magnitude
			if q < 34 and gap(o.pos, m.home.pos) < 60 and (not bd or q < bd) then best, bd = p, q end
		end
		if best and bd < 5 then
			local o = B.orbs[best]
			B.orbs[best] = nil
			B.event:FireAllClients("Pick", o.pos, m.model, o.amount)
			best:Destroy()
			sack(m, o.amount)
		elseif best then
			walk(m, B.orbs[best].pos, 13)
		else
			wander(m, 16, 9)
		end
	end
end

function THINK.Lurker(m, now)
	local plr, d, root = prey(m, m.act == "Hide" and 10.5 or 36)
	if m.act == "Hide" then
		stay(m)
		if not root and not m.hurt then return end
		m.bar.Enabled = true
		act(m, "Pop")
	elseif m.act == "Pop" or m.act == "Puff" then
		stay(m)
		if now - m.since < (m.act == "Pop" and 0.4 or 0.8) then return end
		FX:FireAllClients("Spores", m.root.Position - V3(0, 1, 0), 11 * m.s)
		for _, t in ipairs(around(m.root.Position, 11 * m.s)) do
			if hit(m, t[1], 9) then
				if t[1]:IsA("Player") then FX:FireClient(t[1], "Slow", 2.4) else t[2].Parent.Humanoid.WalkSpeed *= 0.55 end
			end
		end
		if m.act ~= "Dizzy" then act(m, "Walk") end
		m.puffAt, m.seen = now + 6.5, now
	elseif m.act == "Bite" then
		stay(m)
		if now - m.since < 0.36 then return end
		act(m, "Walk")
		m.biteAt = now + 1.2
		if d < 7.5 * m.s then hit(m, plr, 11, unit(root.Position - m.root.Position) * 26 + V3(0, 14, 0)) end
	elseif root and gap(m.root.Position, m.home.pos) < 58 and not m.back then
		m.seen = now
		if d < 10 * m.s and now > (m.puffAt or 0) then act(m, "Puff")
		elseif d < 6.5 * m.s and now > (m.biteAt or 0) then face(m, root.Position) act(m, "Bite")
		else walk(m, root.Position, 11.5) end
	elseif now - (m.seen or 0) > 3 or m.back then
		m.back = gap(m.root.Position, m.home.pos) > 7
		walk(m, m.home.pos, 11)
		if not m.back then
			m.hurt, m.bar.Enabled = false, false
			act(m, "Hide")
		end
	end
end

function THINK.Roller(m, now)
	local me = m.root.Position
	if m.act == "Aim" then
		stay(m)
		local t = now - m.since
		local _, _, root = prey(m, 60)
		if t < 0.5 and root then m.dir = unit(root.Position - me) m.model:SetAttribute("Dir", m.dir) end
		face(m, me + m.dir)
		if t > 0.9 then act(m, "Roll") m.struck = {} end
	elseif m.act == "Roll" then
		m.pace, m.hum.WalkSpeed = 58, 58
		m.hum:MoveTo(me + m.dir * 40)
		m.root.AssemblyLinearVelocity = m.dir * 58 + V3(0, m.root.AssemblyLinearVelocity.Y, 0)
		for _, t in ipairs(around(me, 5.4 * m.s)) do
			if not m.struck[t[1]] then
				m.struck[t[1]] = true
				hit(m, t[1], 17, m.dir * 58 + V3(0, 36, 0), 0.3)
				if m.act ~= "Roll" then return end
			end
		end
		local wall = workspace:Raycast(me, m.dir * 6 * m.s, sight)
		if wall and wall.Normal.Y < 0.6 then
			FX:FireAllClients("Crash", wall.Position)
			m.root.AssemblyLinearVelocity = m.dir * -16 + V3(0, 20, 0)
			daze(m, 3.4)
		elseif now - m.since > (m.s > 1 and 0.9 or 1.25) then
			act(m, "Skid")
		end
		m.rollAt = now + 3
	elseif m.act == "Skid" then
		stay(m)
		if now - m.since > 0.7 then act(m, "Walk") end
	elseif m.act == "Bonk" then
		stay(m)
		if now - m.since < 0.32 then return end
		act(m, "Walk")
		m.bonkAt = now + 1.6
		local plr, d, root = prey(m, 8 * m.s)
		if plr then hit(m, plr, 8, unit(root.Position - me) * 30 + V3(0, 14, 0)) end
	else
		local _, d, root = prey(m, 48)
		if m.back or not root or gap(me, m.home.pos) > 75 then
			m.back = gap(me, m.home.pos) > 22
			wander(m, 14, 9)
		elseif d > (m.s > 1 and 4 or 9) and now > (m.rollAt or 0) and sees(m, root) then
			m.dir = unit(root.Position - me)
			m.model:SetAttribute("Dir", m.dir)
			act(m, "Aim")
		elseif d < 6 * m.s and now > (m.bonkAt or 0) then
			face(m, root.Position)
			act(m, "Bonk")
		else
			walk(m, root.Position, 10)
		end
	end
end

function THINK.Snapper(m, now)
	local me = m.root.Position
	if m.act == "Under" then
		hide(m, true)
		local _, _, root = prey(m, 44)
		if m.back or not root or gap(root.Position, m.home.pos) > 46 then
			m.back = gap(me, m.home.pos) > 16
			wander(m, 16, 9)
		else
			walk(m, root.Position, now > (m.nextAt or 0) and 20 or 8)
			if gap(me, root.Position) < 3.6 and now > (m.nextAt or 0) then act(m, "Rumble") end
		end
	elseif m.act == "Rumble" then
		stay(m)
		if now - m.since < 0.8 then return end
		hide(m, false)
		act(m, "Up")
		m.snapAt, m.upSince = now + 1.3, now
		FX:FireAllClients("Sand", me - V3(0, m.def.foot, 0))
		for _, t in ipairs(around(me, 7)) do hit(m, t[1], 17, unit(t[2].Position - me) * 16 + V3(0, 66, 0), 0.3) end
	elseif m.act == "Up" or m.act == "Snap" then
		stay(m)
		local plr, d, root = prey(m, 14)
		if root then face(m, root.Position) end
		if m.act == "Snap" then
			if now - m.since < 0.34 then return end
			act(m, "Up")
			m.snapAt = now + 1.4
			if d < 9.5 then hit(m, plr, 11, unit(root.Position - me) * 24 + V3(0, 14, 0)) end
		elseif root and d < 9.5 and now > m.snapAt then
			act(m, "Snap")
		end
		if now - m.upSince > 5 and m.act == "Up" then act(m, "Dig") end
	else -- Dig
		stay(m)
		if now - m.since < 0.55 then return end
		m.nextAt = now + 2.2
		act(m, "Under")
	end
end

function THINK.Bog(m, now)
	local me = m.root.Position
	local level = B.waterLevel()
	local reach = 31 + math.max(0, level - 19.5) * 5
	local plr, d, root = prey(m, reach)
	if map:GetAttribute("Frozen") then root = nil end -- asleep under the ice
	if m.act == "Float" then
		hide(m, true)
		if root then hide(m, false) act(m, "Rise") else wander(m, 7, 5) end
	elseif m.act == "Rise" then
		stay(m)
		if now - m.since > 0.5 then act(m, "Sit") m.lickAt, m.seen = now + 0.3, now end
	elseif m.act == "Aim" then
		stay(m)
		if root then face(m, root.Position) end
		if now - m.since < 0.55 then return end
		act(m, "Lick")
		m.lickAt = now + 3.6
		if not root or not sees(m, root) then FX:FireAllClients("Lick", m.model, nil, me + m.root.CFrame.LookVector * reach) return end
		FX:FireAllClients("Lick", m.model, root)
		if hit(m, plr, 6, unit(me - root.Position) * math.clamp(d * 2.1, 26, 78) + V3(0, 24, 0), 0.38) then m.pulled = true end
	elseif m.act == "Lick" then
		stay(m)
		if now - m.since < 0.6 then return end
		act(m, m.pulled and "Bite" or "Sit")
		m.pulled = nil
	elseif m.act == "Bite" then
		if root then face(m, root.Position) end
		if now - m.since < 0.3 then return end
		act(m, "Sit")
		if d < 10 then hit(m, plr, 14, unit(root.Position - me) * 22 + V3(0, 16, 0)) end
	elseif root then -- Sit
		m.seen = now
		face(m, root.Position)
		local ahead = me + unit(root.Position - me) * 5
		local y = B.ground(ahead.X, ahead.Z, me.Y + 12)
		if d > 8 and y and y < level - 0.7 and gap(ahead, m.home.pos) < 40 then walk(m, ahead, 9) else stay(m) end -- never leaves the water
		if now > m.lickAt then
			if d < 9 then act(m, "Bite") m.lickAt = now + 1.5 elseif sees(m, root) then act(m, "Aim") end
		end
	elseif now - m.seen > 3.5 then
		act(m, "Float")
	end
end

local function boom(m)
	local at = m.root.Position
	m.boomed = true
	m.model:SetAttribute("Boomed", true)
	FX:FireAllClients("Boom", at, m.s)
	for _, t in ipairs(around(at, 10.5 * m.s)) do
		local d = gap(t[2].Position, at)
		hit(m, t[1], 23 * (1 - d / 24), unit(t[2].Position - at) * 52 + V3(0, 32, 0), 0.25)
	end
	for _, o in ipairs(active:GetChildren()) do
		local root, hum = o:FindFirstChild("HumanoidRootPart"), o:FindFirstChildOfClass("Humanoid")
		if o ~= m.model and root and hum and hum.Health > 0 and not o:GetAttribute("PvPSafe") and gap(root.Position, at) < 11.5 * m.s then
			local other = mobs[o]
			if other and other.kind == "Fuse" then -- one sets off the next
				if other.act ~= "Lit" then act(other, "Lit") end
				other.boomAt = math.min(other.boomAt or math.huge, os.clock() + 0.35)
			else
				hum:TakeDamage(60)
			end
		end
	end
	act(m, "Gone")
	m.hum.Health = 0
end
function THINK.Fuse(m, now)
	local me = m.root.Position
	local _, d, root = prey(m, 42)
	if m.act == "Lit" then
		if now > m.boomAt then boom(m) return end
		if now > (m.flying or 0) and root then walk(m, root.Position, 9) end
	elseif m.back or not root or gap(me, m.home.pos) > 50 then
		m.back = gap(me, m.home.pos) > 18
		wander(m, 11, 9)
	else
		walk(m, root.Position, 17.5)
		if d < 7.5 then act(m, "Lit") m.boomAt = now + 1.3 end
	end
end
-- away from somebody, but never far from home
local function flee(m, from, speed, reach)
	local me = m.root.Position
	local dir = unit(me - from)
	if gap(me + dir * 8, m.home.pos) > reach then -- turn along the edge instead of running out of the biome
		local home = unit(m.home.pos - me)
		local side = dir:Cross(Vector3.yAxis)
		dir = unit(home + side * (side:Dot(home) >= 0 and 1 or -1) * 0.8)
	end
	walk(m, me + dir * 8, speed)
end
local function wall(m, reach) -- something solid right in front of a creature that shoots along m.dir
	local w = workspace:Raycast(m.root.Position, m.dir * reach, sight)
	return w and w.Normal.Y < 0.6 and w or nil
end

function THINK.Violet(m, now)
	local me = m.root.Position
	local plr, d, root = prey(m, 46)
	local watched = false
	for p, till in pairs(m.looks) do if till > now and p.Parent then watched = true else m.looks[p] = nil end end
	if m.act == "Slap" then
		stay(m)
		if watched then act(m, "Shy") return end -- turned around just in time
		if now - m.since < 0.3 then return end
		act(m, "Giggle")
		m.restUntil = now + 1.7
		if d < 8 then hit(m, plr, 14, unit(root.Position - me) * 34 + V3(0, 18, 0)) end
	elseif m.act == "Giggle" then
		if root then flee(m, root.Position, 16, 42) else stay(m) end
		if now > m.restUntil then act(m, "Walk") end
	elseif m.act == "Poof" then
		stay(m)
		if now - m.since < 0.35 then return end
		m.blush = 0
		act(m, "Rush")
		if not root then return end
		local look = root.CFrame.LookVector
		for _, dir in ipairs({ -look, look:Cross(Vector3.yAxis), -look:Cross(Vector3.yAxis) }) do
			dir = unit(dir)
			local to = root.Position + dir * 8
			local y = B.ground(to.X, to.Z, root.Position.Y + 8)
			if y and math.abs(y + 3 - root.Position.Y) < 6 and not workspace:Raycast(root.Position, dir * 9, sight) then
				FX:FireAllClients("Petals", me)
				m.root.CFrame = CFrame.lookAt(V3(to.X, y + m.def.foot, to.Z), V3(root.Position.X, y + m.def.foot, root.Position.Z))
				FX:FireAllClients("Petals", m.root.Position)
				return
			end
		end
	elseif not root or m.back or gap(me, m.home.pos) > 62 then
		m.back = gap(me, m.home.pos) > 18
		m.blush = math.max(0, m.blush - 0.05)
		if m.act ~= "Walk" then act(m, "Walk") end
		wander(m, 14, 9)
	elseif watched then
		stay(m)
		face(m, root.Position)
		if m.act ~= "Shy" then m.model:SetAttribute("Blush", m.blush) act(m, "Shy") m.blushAt = now end
		m.blush += now - m.blushAt
		m.blushAt = now
		if m.blush > 3.2 then act(m, "Poof") end
	else
		if m.act ~= "Rush" then act(m, "Rush") end
		m.blush = math.max(0, m.blush - 0.03)
		walk(m, root.Position, 23)
		if d < 6.5 then face(m, root.Position) act(m, "Slap") end
	end
end

local gripped = {} -- player -> the hound that hangs on their leg
local function letGo(m, name)
	local g = m.grip
	m.grip = nil
	m.model:SetAttribute("Prey", nil)
	m.root.CollisionGroup = known("Characters")
	if g and gripped[g] == m then gripped[g] = nil end
	if name then act(m, name) end
end
function THINK.Hound(m, now)
	local me = m.root.Position
	if m.act == "Aim" then
		stay(m)
		local t = now - m.since
		local _, _, root = prey(m, 40)
		if t < 0.36 and root then m.dir = unit(root.Position - me) m.model:SetAttribute("Dir", m.dir) end
		face(m, me + m.dir)
		if t > 0.6 then
			act(m, "Leap")
			m.hum:ChangeState(Enum.HumanoidStateType.Freefall)
			m.root.AssemblyLinearVelocity = m.dir * 50 + V3(0, 27, 0)
		end
	elseif m.act == "Leap" then
		m.root.AssemblyLinearVelocity = m.dir * 50 + V3(0, m.root.AssemblyLinearVelocity.Y, 0)
		m.leapAt = now + 3
		for _, t in ipairs(around(me, 4.6)) do
			local f = t[1]
			if hit(m, f, 7) and m.act == "Leap" then
				if f:IsA("Player") and not gripped[f] and not t[2].Parent:GetAttribute("CombatBlocking") then
					gripped[f], m.grip, m.chewAt = m, f, now + 0.6
					m.root.CollisionGroup = known("Digging")
					m.model:SetAttribute("Prey", f.UserId)
					act(m, "Latch")
				else
					act(m, "Flop")
				end
				return
			elseif m.act ~= "Leap" then
				return
			end
		end
		if wall(m, 4) then
			m.root.AssemblyLinearVelocity = m.dir * -14 + V3(0, 14, 0)
			daze(m, 2.6)
		elseif now - m.since > 0.72 then
			act(m, "Flop")
		end
	elseif m.act == "Latch" then
		local root = B.rootOf(m.grip)
		if not root or Bloom.inHome(root.Position) then letGo(m, "Walk") return end
		m.root.CFrame = root.CFrame * CFrame.new(1, -1.1, 1.3)
		m.root.AssemblyLinearVelocity = root.AssemblyLinearVelocity
		local thrown = root.Parent:GetAttribute("CombatInvuln") or (m.hurtAt or 0) > m.since
		if thrown or now - m.since > 3.4 then
			m.root.AssemblyLinearVelocity = -root.CFrame.LookVector * 24 + V3(0, 26, 0)
			letGo(m, "Flop")
		elseif now > m.chewAt then
			m.chewAt = now + 0.65
			FX:FireClient(m.grip, "Slow", 0.85)
			hit(m, m.grip, 4)
			if m.act ~= "Latch" then letGo(m) end -- parried
		end
	elseif m.act == "Flop" then
		stay(m)
		if now - m.since > 2 then act(m, "Walk") end
	else
		local plr, d, root = prey(m, 44)
		if m.back or not root or gap(me, m.home.pos) > 66 then
			m.back = gap(me, m.home.pos) > 20
			wander(m, 14, 10)
		elseif gripped[plr] then -- somebody is already chewing: run around them and wait
			walk(m, root.Position + unit(me - root.Position):Cross(Vector3.yAxis) * 6 + unit(me - root.Position) * 11, 17)
		elseif d > 8 and d < 24 and now > (m.leapAt or 0) and sees(m, root) then
			m.dir = unit(root.Position - me)
			m.model:SetAttribute("Dir", m.dir)
			act(m, "Aim")
		elseif d <= 8 then -- too close to jump
			flee(m, root.Position, 17, 60)
		else
			walk(m, root.Position, 17)
		end
	end
end

local function lob(m, to) -- a plum in the air: everybody sees where it comes down
	if m.hum.Health <= 0 then return end
	local y = B.ground(to.X, to.Z, to.Y + 2) or to.Y - 3
	to = V3(to.X, y, to.Z)
	local time = 1.15
	FX:FireAllClients("Plum", m.root.Position + V3(0, 2.2, 0), to, time)
	task.delay(time, function()
		for _, t in ipairs(around(to + V3(0, 3, 0), 5.6)) do hit(m, t[1], 12, unit(t[2].Position - to) * 24 + V3(0, 30, 0)) end
	end)
end
function THINK.Stump(m, now)
	local me = m.root.Position
	local plr, d, root = prey(m, 58)
	if m.act == "Load" then
		stay(m)
		if root then face(m, root.Position) end
		if now - m.since > 0.6 then act(m, "Lob") m.shots = 0 end
	elseif m.act == "Lob" then
		stay(m)
		if root and m.shots < 3 and now - m.since > m.shots * 0.3 then
			m.shots += 1
			local v = root.AssemblyLinearVelocity * FLAT
			lob(m, root.Position + v * (0.25 + m.shots * 0.25) + V3(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3)))
		end
		if now - m.since > 1.05 then act(m, "Sit") m.lobAt = now + 3.2 end
	elseif m.act == "Scoot" then
		if root then flee(m, root.Position, 18, 40) else walk(m, m.home.pos, 14) end
		if now - m.since > 2.6 then act(m, "Pant") end
	elseif m.act == "Pant" then
		stay(m)
		if now - m.since > 2.4 then act(m, "Sit") m.scootAt, m.lobAt = now + 4, now + 0.4 end
	elseif m.act == "Stomp" then
		stay(m)
		if now - m.since < 0.6 then return end
		act(m, "Sit")
		m.stompAt = now + 1.6
		FX:FireAllClients("Thud", me - V3(0, m.def.foot, 0), 8)
		for _, t in ipairs(around(me, 8)) do hit(m, t[1], 12, unit(t[2].Position - me) * 40 + V3(0, 22, 0)) end
	elseif m.act == "Home" then
		walk(m, m.home.pos, 11)
		if root or gap(me, m.home.pos) < 6 then act(m, "Sit") end
	else -- Sit
		stay(m)
		if not root then
			if gap(me, m.home.pos) > 14 then act(m, "Home") end
			return
		end
		face(m, root.Position)
		if d < 13 and now > (m.scootAt or 0) then act(m, "Scoot")
		elseif d < 7.5 and now > (m.stompAt or 0) then act(m, "Stomp")
		elseif d > 9 and now > (m.lobAt or 0) then act(m, "Load") end
	end
end

function THINK.Peng(m, now)
	local me, home = m.root.Position, m.home
	if m.act == "Aim" then
		stay(m)
		local t = now - m.since
		local _, _, root = prey(m, 50)
		if t < 0.36 and root then m.dir = unit(root.Position - me) m.model:SetAttribute("Dir", m.dir) end
		face(m, me + m.dir)
		if t > 0.62 then act(m, "Slide") m.struck = {} end
	elseif m.act == "Slide" then
		m.pace, m.hum.WalkSpeed = 50, 50
		m.hum:MoveTo(me + m.dir * 40)
		m.root.AssemblyLinearVelocity = m.dir * 50 + V3(0, m.root.AssemblyLinearVelocity.Y, 0)
		m.slideAt = now + 3.4
		for _, t in ipairs(around(me, 3.8)) do
			if not m.struck[t[1]] then
				m.struck[t[1]] = true
				hit(m, t[1], 10, m.dir * 36 + V3(0, 34, 0))
				if m.act ~= "Slide" then return end
			end
		end
		for _, o in pairs(mobs) do -- strike: the next one falls over
			if o ~= m and o.kind == "Peng" and o.act ~= "Slide" and o.act ~= "Dizzy" and o.hum.Health > 0 and gap(o.root.Position, me) < 3.4 then
				daze(o, 2.2)
				o.root.AssemblyLinearVelocity = m.dir * 26 + V3(0, 26, 0)
				FX:FireAllClients("Crash", o.root.Position)
			end
		end
		local w = wall(m, 4.5)
		if w then
			FX:FireAllClients("Crash", w.Position)
			m.root.AssemblyLinearVelocity = m.dir * -14 + V3(0, 16, 0)
			daze(m, 2.8)
		elseif now - m.since > 0.95 then
			act(m, "Flail")
		end
	elseif m.act == "Flail" then
		stay(m)
		if now - m.since > 1.5 then act(m, "Walk") end
	else
		local _, d, root = prey(m, 46)
		if m.back or not root or gap(me, home.pos) > 62 then
			m.back = gap(me, home.pos) > 26
			local ahead -- everybody follows the one that was there before
			for _, o in pairs(mobs) do if o.home == home and o.born < m.born and o.hum.Health > 0 and (not ahead or o.born > ahead.born) then ahead = o end end
			if ahead and not m.back then
				local to = ahead.root.Position - ahead.root.CFrame.LookVector * 3.4
				if gap(me, to) > 1.4 then walk(m, to, gap(me, to) > 8 and 14 or 9.5) else stay(m) end
			else
				wander(m, 15, 8)
			end
		elseif d < 34 and now > (home.turnAt or 0) and now > (m.slideAt or 0) and sees(m, root) then
			home.turnAt = now + 0.8
			m.dir = unit(root.Position - me)
			m.model:SetAttribute("Dir", m.dir)
			act(m, "Aim")
		elseif d > 20 then
			walk(m, root.Position, 13)
		else -- waddles around you until it is its turn
			local off = unit(me - root.Position)
			walk(m, root.Position + off * 15 + off:Cross(Vector3.yAxis) * (m.born % 2 == 0 and 7 or -7), 12)
		end
	end
end

function THINK.Prickle(m, now)
	local me = m.root.Position
	local plr, d, root = prey(m, 44)
	if m.act == "Puff" then
		if root then walk(m, root.Position, 5) else stay(m) end
		if now - m.since < 0.95 then return end
		act(m, "Spray")
		FX:FireAllClients("Needles", me, 14 * m.s)
		for _, t in ipairs(around(me, 14.5 * m.s)) do
			if sees(m, t[2]) then hit(m, t[1], 17, unit(t[2].Position - me) * 42 + V3(0, 20, 0)) end
		end
	elseif m.act == "Spray" then
		stay(m)
		if now - m.since > 0.45 then act(m, "Bald") end
	elseif m.act == "Bald" then
		if root then flee(m, root.Position, 18.5, 40) else wander(m, 14, 12) end
		if now - m.since > 4.2 then act(m, "Grow") end
	elseif m.act == "Grow" then
		stay(m)
		if now - m.since > 0.6 then act(m, "Walk") m.puffAt = now + 1.6 end
	elseif m.back or not root or gap(me, m.home.pos) > 60 then
		m.back = gap(me, m.home.pos) > 18
		wander(m, 14, 9)
	else
		walk(m, root.Position, 15)
		if d < 9.5 * m.s and now > (m.puffAt or 0) then act(m, "Puff") end
	end
end

local bubbles, serial = {}, 0
local function blow(m, dir)
	local from = m.root.Position + dir * 3 + V3(0, 0.6, 0)
	local w = workspace:Raycast(from, dir * 60, sight)
	serial += 1
	local life = math.min(4, (w and w.Distance or 60) / 15)
	bubbles[serial] = { from = from, v = dir * 15, t = os.clock(), life = life, by = m }
	FX:FireAllClients("Bubble", serial, from, dir * 15, life)
end
local function float(now) -- the bubbles, moved in the same way as on the screens
	for id, b in pairs(bubbles) do
		local t = now - b.t
		if t > b.life then bubbles[id] = nil continue end
		local at = b.from + b.v * t
		for _, f in ipairs(around(at, 3.3)) do
			local char = f[2].Parent
			if (char:GetAttribute("Bubbled") or 0) < now then
				bubbles[id] = nil
				FX:FireAllClients("Pop", id)
				if not hit(b.by, f[1], 4) or char:GetAttribute("CombatBlocking") then break end
				char:SetAttribute("Bubbled", now + 3.5)
				FX:FireAllClients("Wrap", f[2], 1.6)
				if f[1]:IsA("Player") then FX:FireClient(f[1], "Lift", 1.6) else f[2].AssemblyLinearVelocity = V3(0, 34, 0) end
				task.delay(1.6, function() if f[2].Parent then hit(b.by, f[1], 8) end end)
				break
			end
		end
		if not bubbles[id] then continue end
		for _, o in pairs(mobs) do
			if o.kind ~= "Burble" and not o.hidden and not o.grip and o.act ~= "Dizzy" and o.hum.Health > 0 and gap(o.root.Position, at) < 3.4 and math.abs(o.root.Position.Y - at.Y) < 5 then
				bubbles[id] = nil
				FX:FireAllClients("Pop", id)
				FX:FireAllClients("Wrap", o.root, 2)
				o.root.AssemblyLinearVelocity = V3(0, 30, 0)
				daze(o, 2.4)
				break
			end
		end
	end
end
function THINK.Burble(m, now)
	local me = m.root.Position
	local plr, d, root = prey(m, 46)
	if m.act == "Blow" then
		stay(m)
		if root then face(m, root.Position) end
		if root and m.shots < 3 and now - m.since > 0.45 + m.shots * 0.32 then
			m.shots += 1
			local aim = root.Position + root.AssemblyLinearVelocity * FLAT * 0.35 - me
			blow(m, unit((CFrame.Angles(0, (m.shots - 2) * 0.2, 0) * unit(aim))))
		end
		if now - m.since > 1.5 then act(m, "Walk") m.blowAt = now + 3.2 end
	elseif m.act == "Bonk" then
		stay(m)
		if now - m.since < 0.34 then return end
		act(m, "Walk")
		m.bonkAt = now + 1.5
		if d < 8 then hit(m, plr, 10, unit(root.Position - me) * 34 + V3(0, 16, 0)) end
	elseif m.back or not root or gap(me, m.home.pos) > 52 then
		m.back = gap(me, m.home.pos) > 16
		wander(m, 12, 8)
	elseif d < 6.5 and now > (m.bonkAt or 0) then
		face(m, root.Position)
		act(m, "Bonk")
	elseif d < 34 and d > 7 and now > (m.blowAt or 0) and sees(m, root) then
		act(m, "Blow")
		m.shots = 0
	elseif d < 12 then
		flee(m, root.Position, 11, 44)
	elseif d > 24 then
		walk(m, root.Position, 11)
	else
		stay(m)
		face(m, root.Position)
	end
end

local fires, burnt = {}, {} -- what a running Hothead leaves behind
local function burn(now)
	for i = #fires, 1, -1 do
		local f = fires[i]
		if now > f.till then table.remove(fires, i) continue end
		for _, t in ipairs(around(f.at, 2.8)) do
			if t[2].Position.Y - f.at.Y < 5 and (burnt[t[1]] or 0) < now then
				burnt[t[1]] = now + 0.5
				hit(f.by, t[1], 5)
			end
		end
	end
end
function THINK.Chili(m, now)
	local me = m.root.Position
	local plr, d, root = prey(m, 46)
	if m.act == "Inhale" then
		stay(m)
		if root and now - m.since < 0.5 then face(m, root.Position) end
		if now - m.since > 0.75 then act(m, "Fire") m.tickAt = 0 end
	elseif m.act == "Fire" then
		stay(m)
		local look = m.root.CFrame.LookVector
		if root then -- turns after you, but slowly
			local want = unit(root.Position - me)
			local turn = math.clamp(math.atan2(look:Cross(want).Y, look:Dot(want)), -0.075, 0.075)
			look = unit(CFrame.Angles(0, turn, 0) * look)
			face(m, me + look)
		end
		if now > m.tickAt then
			m.tickAt = now + 0.24
			for _, t in ipairs(around(me, 17 * m.s)) do
				local to = unit(t[2].Position - me)
				if (to:Dot(look) > 0.9 or gap(t[2].Position, me) < 4 * m.s) and sees(m, t[2]) then hit(m, t[1], 5) end
				if m.act ~= "Fire" then return end
			end
		end
		if now - m.since > 1.25 then
			m.heat += 1
			m.model:SetAttribute("Heat", m.heat)
			m.fireAt = now + 1.7
			act(m, m.heat >= 3 and "Panic" or "Walk")
		end
	elseif m.act == "Panic" then
		if now > (m.zigAt or 0) then
			m.zigAt = now + rng:NextNumber(0.45, 0.8)
			local a = rng:NextNumber() * 6.28
			m.zig = m.home.pos + V3(math.cos(a), 0, math.sin(a)) * rng:NextNumber(8, 22)
		end
		walk(m, m.zig, 25)
		if now > (m.dripAt or 0) then
			m.dripAt = now + 0.3
			local at = V3(me.X, me.Y - m.def.foot, me.Z)
			fires[#fires + 1] = { at = at, till = now + 3, by = m }
			FX:FireAllClients("Burn", at, 3)
		end
		if now - m.since > 4 then act(m, "Steam") end
	elseif m.act == "Steam" then
		stay(m)
		if now - m.since < 2.8 then return end
		m.heat = 0
		m.model:SetAttribute("Heat", 0)
		act(m, "Walk")
		m.fireAt = now + 1
	elseif m.back or not root or gap(me, m.home.pos) > 56 then
		m.back = gap(me, m.home.pos) > 16
		wander(m, 10, 8)
	else
		if d < 14 * m.s and now > (m.fireAt or 0) and sees(m, root) then face(m, root.Position) act(m, "Inhale") else walk(m, root.Position, d < 7 * m.s and 4 or 13) end
	end
end
------------------------------------------------------------ mob rush
-- a small one: runs at you with all the others, wiggles, jumps and bites. Only a few of them may start a bite at the same time,
-- the rest hops around you and waits, so it is always possible to get out
local SPEED = { Thief = 17, Peng = 15.5, Hound = 19, Prickle = 16, Chili = 16.5 }
function THINK.Swarm(m, now)
	local me = m.root.Position
	local plr, d, root = prey(m, 95)
	if m.act == "Nip" then
		local t = now - m.since
		if t < 0.4 then
			stay(m)
			if root and t < 0.25 then m.dir = unit(root.Position - me) end
			face(m, me + (m.dir or m.root.CFrame.LookVector))
			return
		end
		if not m.leapt then
			m.leapt, m.bit = true, false
			m.hum:ChangeState(Enum.HumanoidStateType.Freefall)
			m.root.AssemblyLinearVelocity = m.dir * 30 + V3(0, 26, 0)
		elseif not m.bit then
			for _, f in ipairs(around(me, 3.3)) do
				m.bit = true
				hit(m, f[1], 6) -- no push: with so many of them you could not walk any more
				if m.act ~= "Nip" then return end
				break
			end
		end
		if t > 0.8 then
			act(m, "Walk")
			m.nipAt = now + rng:NextNumber(0.9, 1.7)
		end
	elseif not root then
		wander(m, 14, 9)
	elseif d < 7 and now > (m.nipAt or 0) and now > (m.home.turn[plr] or 0) then
		m.home.turn[plr] = now + 0.2
		m.leapt, m.dir = false, unit(root.Position - me)
		act(m, "Nip")
	elseif d < 9 and now < (m.nipAt or 0) + 0.2 then -- hops around you until it dares again
		local off = unit(me - root.Position)
		walk(m, root.Position + off * 7.5 + off:Cross(Vector3.yAxis) * (m.born % 2 == 0 and 6 or -6), 12)
	else
		walk(m, root.Position + V3(math.cos(m.born * 2.4), 0, math.sin(m.born * 2.4)) * math.min(d * 0.25, 5), (SPEED[m.kind] or 16) * m.hurry)
	end
end

-- the giant from the meadow: jumps on you. Where it comes down everybody else gets thrown about as well, and then it is out of breath
function THINK.Jumper(m, now)
	local me = m.root.Position
	local plr, d, root = prey(m, 80)
	if m.act == "Crouch" then
		stay(m)
		if root then face(m, root.Position) end
		if now - m.since < 0.65 then return end
		local to = root and root.Position + root.AssemblyLinearVelocity * FLAT * 0.45 or me
		if gap(to, me) > 44 then to = me + unit(to - me) * 44 end
		if gap(to, m.home.pos) > 60 then to = m.home.pos end
		local y = B.ground(to.X, to.Z, me.Y + 12) or me.Y - m.def.foot
		m.to = V3(to.X, y, to.Z)
		act(m, "Jump")
		FX:FireAllClients("Mark", m.to, 12, 1)
		m.hum:ChangeState(Enum.HumanoidStateType.Freefall)
		m.root.AssemblyLinearVelocity = V3(0, workspace.Gravity * 0.5 + (y + m.def.foot - me.Y), 0)
	elseif m.act == "Jump" then
		local left = 1 - (now - m.since)
		local v = (m.to - me) * FLAT / math.max(left, 0.12)
		if v.Magnitude > 70 then v = v.Unit * 70 end
		m.pace, m.hum.WalkSpeed = 1, 1
		m.root.AssemblyLinearVelocity = V3(v.X, m.root.AssemblyLinearVelocity.Y, v.Z)
		if left > 0.04 and not (left < 0.6 and me.Y - m.def.foot < m.to.Y + 0.6) then return end
		m.root.AssemblyLinearVelocity = Vector3.zero
		act(m, "Slam")
		local at = V3(me.X, m.to.Y, me.Z)
		FX:FireAllClients("Slam", at, 12, m.def.accent)
		for _, t in ipairs(around(at, 12)) do
			if t[2].Position.Y < at.Y + 7 then hit(m, t[1], 16, unit(t[2].Position - at) * 44 + V3(0, 34, 0), 0.25) end -- jump over it
		end
		for _, o in pairs(mobs) do
			if o ~= m and o.brain == "Swarm" and o.hum.Health > 0 and gap(o.root.Position, at) < 12 then
				daze(o, 1.6)
				o.root.AssemblyLinearVelocity = unit(o.root.Position - at) * 30 + V3(0, 40, 0)
			end
		end
	elseif m.act == "Slam" then
		stay(m)
		if now - m.since > 0.5 then act(m, "Pant") end
	elseif m.act == "Pant" then
		stay(m)
		if now - m.since > 1.9 then act(m, "Walk") m.jumpAt = now + 1.1 end
	elseif not root then
		wander(m, 14, 9)
	else
		walk(m, root.Position, 12)
		if d < 42 and now > (m.jumpAt or 0) then act(m, "Crouch") end
	end
end
local SOFT = { Bald = true, Steam = true } -- double damage

local function batted(m) -- hit while burning: it flies away from you
	if m.kind ~= "Fuse" or m.act ~= "Lit" or os.clock() < (m.flying or 0) then return end
	local _, _, root = prey(m, 30)
	if not root then return end
	m.flying = os.clock() + 0.45
	m.boomAt = math.max(m.boomAt, os.clock() + 0.5)
	m.hum:ChangeState(Enum.HumanoidStateType.Freefall)
	m.root.AssemblyLinearVelocity = unit(m.root.Position - root.Position) * 62 + V3(0, 30, 0)
end

------------------------------------------------------------ being born and dying
local START = { Thief = "Walk", Lurker = "Hide", Roller = "Walk", Snapper = "Under", Bog = "Float", Fuse = "Walk", Stump = "Sit" }
local REST = { Thief = "Walk", Lurker = "Walk", Roller = "Walk", Snapper = "Dig", Bog = "Sit", Fuse = "Walk", Stump = "Sit" }

local function bar(m) -- the same look as the other mobs
	local def = m.def
	local bg = Instance.new("BillboardGui")
	bg.Name, bg.Adornee, bg.Size, bg.StudsOffset, bg.MaxDistance = "HealthBarGui", m.root, UDim2.fromOffset(118, 28), V3(0, def.bar, 0), 65
	local name = Instance.new("TextLabel", bg)
	name.Size, name.BackgroundTransparency, name.Font, name.TextSize = UDim2.new(1, 0, 0, 15), 1, Enum.Font.GothamBold, 11
	name.TextColor3, name.TextStrokeTransparency, name.Text = Color3.fromRGB(235, 235, 245), 0.3, def.title
	local back = Instance.new("Frame", bg)
	back.Size, back.Position, back.BackgroundColor3, back.BorderSizePixel = UDim2.new(1, 0, 0, 8), UDim2.fromOffset(0, 17), Color3.fromRGB(24, 20, 32), 0
	Instance.new("UICorner", back).CornerRadius = UDim.new(0, 4)
	local fill = Instance.new("Frame", back)
	fill.Name, fill.Size, fill.BackgroundColor3, fill.BorderSizePixel = "Fill", UDim2.fromScale(1, 1), def.accent, 0
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 4)
	local text = Instance.new("TextLabel", back)
	text.Size, text.BackgroundTransparency, text.Font, text.TextSize = UDim2.fromScale(1, 1), 1, Enum.Font.GothamBold, 9
	text.TextColor3, text.TextStrokeTransparency, text.Text = Color3.new(1, 1, 1), 0.4, def.hp .. " / " .. def.hp
	if m.s < 1 then bg.Size, bg.MaxDistance, bg.Enabled, name.Visible, text.Visible = UDim2.fromOffset(52, 25), 45, false, false, false -- a small one: only once it is hurt, or the screen is full of them
	elseif m.s > 1 then bg.Size, bg.MaxDistance, bg.AlwaysOnTop, name.TextSize = UDim2.fromOffset(190, 28), 160, true, 14 end
	bg.Parent = m.root
	m.bar, m.name = bg, name
	return function(hp)
		fill.Size = UDim2.fromScale(math.clamp(hp / def.hp, 0, 1), 1)
		text.Text = math.max(0, math.floor(hp)) .. " / " .. def.hp
	end
end

local function reward(m)
	local at = m.root.Position
	local ground = at - V3(0, m.def.foot, 0)
	if m.quiet then return end
	if m.boomed then _G.DropPollen(ground, 1) return end
	_G.DropPollen(ground, m.def.pollen + m.carry)
	local killer, best
	for _, plr in ipairs(Players:GetPlayers()) do
		local root = B.rootOf(plr)
		local d = root and (root.Position - at).Magnitude
		if d and d < 115 and (not best or d < best) then killer, best = plr, d end
	end
	if not killer then return end
	local nectarMult, growthMult = 1, 1
	if _G.GetWeatherBiomeMultiplier then nectarMult, growthMult = _G.GetWeatherBiomeMultiplier(at) end
	local nectar = killer:FindFirstChild("leaderstats") and killer.leaderstats:FindFirstChild("Gold")
	if nectar then nectar.Value += math.max(1, math.floor(m.def.nectar * 0.45 * nectarMult + 0.5)) end
	if _G.AddCombatGrowth then _G.AddCombatGrowth(killer, m.def.growth * 0.5, false, false, growthMult) end
end

local born = 0
-- opt, only for a mob rush: at, scale, hp, power, brain, title, act (how it arrives), arrive (seconds), and pollen, nectar, growth instead of its own
local function spawn(home, i, opt)
	born += 1
	local a = i / home.count * math.pi * 2 + rng:NextNumber()
	local r = home.count > 1 and 6 or 0
	local x, z = home.pos.X + math.cos(a) * r, home.pos.Z + math.sin(a) * r
	if opt then x, z = opt.at.X, opt.at.Z end
	local y = B.ground(x, z, home.pos.Y + 10) or home.pos.Y
	local def = Critters.KINDS[home.kind]
	local s = opt and opt.scale or 1
	if opt then
		def = table.clone(def)
		def.foot, def.bar, def.size = def.foot * s, def.bar * s, def.size * s
		for _, k in ipairs({ "hp", "title", "pollen", "nectar", "growth" }) do def[k] = opt[k] or def[k] end
	end
	local model, root = Critters.build(home.kind, protos, CFrame.new(x, y + def.foot, z) * CFrame.Angles(0, rng:NextNumber() * 6.28, 0))
	model.Name = def.title
	if s ~= 1 then
		model:ScaleTo(s)
		model:PivotTo(CFrame.new(x, y + def.foot, z) * root.CFrame.Rotation)
	end
	for _, p in ipairs(model:GetDescendants()) do if p:IsA("BasePart") then p.CollisionGroup = known("Characters") end end
	local hum = Instance.new("Humanoid")
	hum.RequiresNeck, hum.BreakJointsOnDeath = false, false
	hum.HipHeight = def.foot - def.size.Y / 2
	hum.MaxHealth, hum.Health, hum.WalkSpeed = def.hp, def.hp, 9
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	hum.Parent = model
	for k, v in pairs({ Critter = home.kind, BaseWalkSpeed = 9, KillRewardScale = s < 1 and 0.3 or s > 1 and 4 or 1, MobArchetype = "Critter", MobScale = s, MobAccent = def.accent, IsBoss = s > 1, Rush = opt and (s > 1 and "Giant" or "Small") or nil, FootDrop = def.foot }) do model:SetAttribute(k, v) end

	local m = { kind = home.kind, def = def, model = model, root = root, hum = hum, home = home, carry = 0, pace = 9, seen = os.clock(), nextAt = 0, looks = {}, blush = 0, heat = 0, born = born, s = s, power = opt and opt.power or 1, brain = opt and opt.brain, hurry = rng:NextNumber(0.9, 1.15) }
	local show = bar(m)
	act(m, opt and opt.act or START[home.kind] or "Walk")
	if opt and opt.act then m.arrive = os.clock() + (opt.arrive or 0.7) end
	if home.kind == "Lurker" then m.bar.Enabled = false end
	mobs[model], home.alive = m, home.alive + 1
	local last = def.hp
	hum.HealthChanged:Connect(function(hp)
		show(hp)
		local lost = last - hp
		last = hp
		if lost < 0.5 or hp <= 0 then return end
		m.hurt, m.hurtAt = true, os.clock()
		if m.s < 1 then m.bar.Enabled = true end
		batted(m)
		if m.second and math.abs(hp - m.second) < 0.01 then m.second = nil -- that was the second half of a double hit
		elseif SOFT[m.act] then
			m.second = math.max(0, hp - lost)
			hum.Health = m.second
		end
	end)
	hum.Died:Once(function()
		mobs[model] = nil
		if m.grip then letGo(m) end
		home.alive -= 1
		home.nextAt = os.clock() + def.respawn
		m.bar.Enabled = false
		model:SetAttribute("PvPSafe", nil)
		if m.act ~= "Gone" then act(m, "Dead") end
		reward(m)
		if opt and opt.gone then opt.gone(m) end
		task.delay(0.9, function() model:Destroy() end)
	end)
	model.Parent = active
	root:SetNetworkOwner(nil)
	return m
end
_G.SpawnCritter = function(home, opt) return spawn(home, 1, opt) end -- home: { kind, pos, count = 1, alive = 0, turn = {} }
_G.ScareCritter = function(m) -- the rush is over: it runs for it and is gone
	if m.hum.Health <= 0 or m.fled then return end
	m.fled = os.clock() + rng:NextNumber(1.2, 2.6)
	hide(m, true)
	m.bar.Enabled = false
	act(m, "Scared")
end

local homes = {}
task.wait(2) -- the other mobs clear the folder when they start
for i, h in ipairs(Critters.HOMES) do
	homes[i] = { kind = h[1], pos = V3(h[2], B.ground(h[2], h[3], 60) or 26, h[3]), count = h[4], alive = 0, nextAt = 0 }
end
task.spawn(function()
	while true do
		task.wait(0.8)
		for _, h in ipairs(homes) do
			local near = 999
			for _, plr in ipairs(Players:GetPlayers()) do
				local root = B.rootOf(plr)
				if root then near = math.min(near, gap(root.Position, h.pos)) end
			end
			if near < 190 and h.alive < h.count and os.clock() > h.nextAt then
				spawn(h, h.alive + 1)
			elseif near > 250 and h.alive > 0 then
				for model, m in pairs(mobs) do if m.home == h then mobs[model] = nil if m.grip then letGo(m) end h.alive -= 1 model:Destroy() end end
			end
		end
	end
end)

local CUT = {} -- what a stun breaks off
for _, n in ipairs({ "Roll", "Aim", "Slide", "Leap", "Latch", "Slap", "Load", "Lob", "Stomp", "Puff", "Blow", "Bonk", "Inhale", "Fire" }) do CUT[n] = true end
local function step(m, now)
	if not m.model.Parent or m.hum.Health <= 0 then return end
	if m.root.Position.Y < 0 then m.hum.Health = 0 return end
	local a = m.model
	if m.arrive then -- still coming out of the ground, or down from the sky
		stay(m)
		if now > m.arrive then m.arrive = nil act(m, "Walk") end
		return
	end
	if m.fled then
		local _, _, root = prey(m, 200)
		walk(m, m.root.Position + unit(root and m.root.Position - root.Position or m.root.CFrame.LookVector) * 8, 26)
		if now > m.fled then
			m.quiet = true
			a:SetAttribute("NoCredit", os.clock())
			a:SetAttribute("Fled", true)
			act(m, "Gone")
			FX:FireAllClients("Poof", m.root.Position, m.def.accent, m.s)
			m.hum.Health = 0
		end
		return
	end
	if a:GetAttribute("VineRooted") or a:GetAttribute("RubyRooted") or a:GetAttribute("WalnutStunned") or a:GetAttribute("CombatStunned") or a:GetAttribute("VineCaged") then
		if m.grip then letGo(m) end
		if CUT[m.act] then act(m, REST[m.kind] or "Walk") end
		if m.act == "Nip" then act(m, "Walk") end
		return
	end
	if a:GetAttribute("Dazed") then -- blinded by a sunflower: SunflareHandler lets it stagger about
		if m.grip then letGo(m) end
		if m.act ~= "Dizzy" then act(m, "Dizzy") end
		m.wake = now
		return
	end
	if m.act == "Dizzy" then
		if now > m.wake then act(m, REST[m.kind] or "Walk") end
		return
	end
	THINK[m.brain or m.kind](m, now)
end
FX.OnServerEvent:Connect(function(plr, what, model, on) -- every screen tells which Shy Violets are on it
	local m = what == "Look" and typeof(model) == "Instance" and mobs[model]
	local root = m and m.kind == "Violet" and B.rootOf(plr)
	if root and gap(root.Position, m.root.Position) < 80 then m.looks[plr] = on == true and os.clock() + 1.3 or nil end
end)
Players.PlayerRemoving:Connect(function(plr) burnt[plr] = nil if gripped[plr] then letGo(gripped[plr], "Walk") end end)

while true do
	task.wait(0.08)
	local now = os.clock()
	float(now)
	burn(now)
	for _, m in pairs(mobs) do
		local ok, err = pcall(step, m, now)
		if not ok and not m.warned then m.warned = true warn("[BiomeMobs] " .. m.kind .. ": " .. tostring(err)) end
	end
end
