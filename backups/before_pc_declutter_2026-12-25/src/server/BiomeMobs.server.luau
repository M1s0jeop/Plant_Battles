-- BiomeMobs: the brains of the creatures in Critters. Every biome has one with its own trick, and every trick can be turned against it:
--   Dandy Thief   grabs a third of your pollen and runs. It gets out of breath, and everything in its sack drops when you beat it
--   Lurkshroom    pretends to be a mushroom, then bursts into slowing spores
--   Frostcone     rolls at you in a straight line. If it hits a wall it is dizzy
--   Sandsnap      follows you under the sand (nothing can hit it there) and erupts where you stand. Afterwards it is stuck for a while
--   Lily Gulper   a lily pad that pulls you in with its tongue. When the river floods it reaches much further
--   Fuseling      lights its fuse next to you. Hit it while it burns and it flies away from you, into whoever is there
-- They only exist while a player is near their home.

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
	for _, p in ipairs(Players:GetPlayers()) do
		local r = B.rootOf(p)
		if r and not Bloom.inHome(r.Position) and gap(r.Position, BossMoves.Ice.centre) > 36 and gap(r.Position, BossMoves.Void.centre) > 36 then -- the boss arenas belong to the bosses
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
	hum.Health = math.max(0, hum.Health - amount * (block and 0.4 or 1) * (f:GetAttribute("Newcomer") and 0.5 or 1)) -- Newcomer: still in the first chapter (QuestService)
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
		FX:FireAllClients("Spores", m.root.Position - V3(0, 1, 0), 11)
		for _, t in ipairs(around(m.root.Position, 11)) do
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
		if d < 7.5 then hit(m, plr, 11, unit(root.Position - m.root.Position) * 26 + V3(0, 14, 0)) end
	elseif root and gap(m.root.Position, m.home.pos) < 58 and not m.back then
		m.seen = now
		if d < 10 and now > (m.puffAt or 0) then act(m, "Puff")
		elseif d < 6.5 and now > (m.biteAt or 0) then face(m, root.Position) act(m, "Bite")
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
		for _, t in ipairs(around(me, 5.4)) do
			if not m.struck[t[1]] then
				m.struck[t[1]] = true
				hit(m, t[1], 17, m.dir * 58 + V3(0, 36, 0), 0.3)
				if m.act ~= "Roll" then return end
			end
		end
		local wall = workspace:Raycast(me, m.dir * 6, sight)
		if wall and wall.Normal.Y < 0.6 then
			FX:FireAllClients("Crash", wall.Position)
			m.root.AssemblyLinearVelocity = m.dir * -16 + V3(0, 20, 0)
			daze(m, 3.4)
		elseif now - m.since > 1.25 then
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
		local plr, d, root = prey(m, 8)
		if plr then hit(m, plr, 8, unit(root.Position - me) * 30 + V3(0, 14, 0)) end
	else
		local _, d, root = prey(m, 48)
		if m.back or not root or gap(me, m.home.pos) > 75 then
			m.back = gap(me, m.home.pos) > 22
			wander(m, 14, 9)
		elseif d > 9 and now > (m.rollAt or 0) and sees(m, root) then
			m.dir = unit(root.Position - me)
			m.model:SetAttribute("Dir", m.dir)
			act(m, "Aim")
		elseif d < 6 and now > (m.bonkAt or 0) then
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
	FX:FireAllClients("Boom", at)
	for _, t in ipairs(around(at, 10.5)) do
		local d = gap(t[2].Position, at)
		hit(m, t[1], 23 * (1 - d / 24), unit(t[2].Position - at) * 52 + V3(0, 32, 0), 0.25)
	end
	for _, o in ipairs(active:GetChildren()) do
		local root, hum = o:FindFirstChild("HumanoidRootPart"), o:FindFirstChildOfClass("Humanoid")
		if o ~= m.model and root and hum and hum.Health > 0 and not o:GetAttribute("PvPSafe") and gap(root.Position, at) < 11.5 then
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
local START = { Thief = "Walk", Lurker = "Hide", Roller = "Walk", Snapper = "Under", Bog = "Float", Fuse = "Walk" }
local REST = { Thief = "Walk", Lurker = "Walk", Roller = "Walk", Snapper = "Dig", Bog = "Sit", Fuse = "Walk" }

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

local function spawn(home, i)
	local a = i / home.count * math.pi * 2 + rng:NextNumber()
	local r = home.count > 1 and 6 or 0
	local x, z = home.pos.X + math.cos(a) * r, home.pos.Z + math.sin(a) * r
	local y = B.ground(x, z, home.pos.Y + 10) or home.pos.Y
	local def = Critters.KINDS[home.kind]
	local model, root = Critters.build(home.kind, protos, CFrame.new(x, y + def.foot, z) * CFrame.Angles(0, rng:NextNumber() * 6.28, 0))
	for _, p in ipairs(model:GetDescendants()) do if p:IsA("BasePart") then p.CollisionGroup = known("Characters") end end
	local hum = Instance.new("Humanoid")
	hum.RequiresNeck, hum.BreakJointsOnDeath = false, false
	hum.HipHeight = def.foot - def.size.Y / 2
	hum.MaxHealth, hum.Health, hum.WalkSpeed = def.hp, def.hp, 9
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	hum.Parent = model
	for k, v in pairs({ Critter = home.kind, BaseWalkSpeed = 9, KillRewardScale = 1, MobArchetype = "Critter", MobScale = 1, MobAccent = def.accent, IsBoss = false, FootDrop = def.foot }) do model:SetAttribute(k, v) end

	local m = { kind = home.kind, def = def, model = model, root = root, hum = hum, home = home, carry = 0, pace = 9, seen = os.clock(), nextAt = 0 }
	local show = bar(m)
	act(m, START[home.kind])
	if home.kind == "Lurker" then m.bar.Enabled = false end
	mobs[model], home.alive = m, home.alive + 1
	local last = def.hp
	hum.HealthChanged:Connect(function(hp)
		show(hp)
		if hp < last - 0.5 and hp > 0 then m.hurt = true batted(m) end
		last = hp
	end)
	hum.Died:Once(function()
		mobs[model] = nil
		home.alive -= 1
		home.nextAt = os.clock() + def.respawn
		m.bar.Enabled = false
		model:SetAttribute("PvPSafe", nil)
		if m.act ~= "Gone" then act(m, "Dead") end
		reward(m)
		task.delay(0.9, function() model:Destroy() end)
	end)
	model.Parent = active
	root:SetNetworkOwner(nil)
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
				for model, m in pairs(mobs) do if m.home == h then mobs[model] = nil h.alive -= 1 model:Destroy() end end
			end
		end
	end
end)

local function step(m, now)
	if not m.model.Parent or m.hum.Health <= 0 then return end
	if m.root.Position.Y < 0 then m.hum.Health = 0 return end
	local a = m.model
	if a:GetAttribute("VineRooted") or a:GetAttribute("RubyRooted") or a:GetAttribute("WalnutStunned") or a:GetAttribute("CombatStunned") or a:GetAttribute("VineCaged") then
		if m.act == "Roll" or m.act == "Aim" then act(m, "Walk") end
		return
	end
	if a:GetAttribute("Dazed") then -- blinded by a sunflower: SunflareHandler lets it stagger about
		if m.act ~= "Dizzy" then act(m, "Dizzy") end
		m.wake = now
		return
	end
	if m.act == "Dizzy" then
		if now > m.wake then act(m, REST[m.kind]) end
		return
	end
	THINK[m.kind](m, now)
end
while true do
	task.wait(0.08)
	local now = os.clock()
	for _, m in pairs(mobs) do
		local ok, err = pcall(step, m, now)
		if not ok and not m.warned then m.warned = true warn("[BiomeMobs] " .. m.kind .. ": " .. tostring(err)) end
	end
end
