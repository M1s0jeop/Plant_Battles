-- BossBrain: how the Colossus and Malakor fight. MobSpawnerHandler builds them and hands them over with BossBrain.run.
-- This side only decides, moves and hurts. What it looks like is sent to every screen through the BossFX remote (BossClient).
-- A stun during an ordinary move stops it, a parried swing leaves the boss dazed. The ultimates can not be stopped.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local RunService = game:GetService("RunService")
local Bloom = require(RS:WaitForChild("Bloom"))
local Moves = require(RS:WaitForChild("BossMoves"))
local V3 = Vector3.new
local FLAT = V3(1, 0, 1)
local rng = Random.new()

local FX = Instance.new("RemoteEvent")
FX.Name = "BossFX"
FX.Parent = RS:WaitForChild("Abilities")
local props = Instance.new("Folder")
props.Name = "BossProps"
props.Parent = workspace

local function clock() return workspace:GetServerTimeNow() end
local function unit(v) v *= FLAT return v.Magnitude > 0.05 and v.Unit or V3(0, 0, -1) end
local function gap(a, b) return ((a - b) * FLAT).Magnitude end
local solid = RaycastParams.new()
solid.FilterType = Enum.RaycastFilterType.Include
local function ground(pos, y)
	solid.FilterDescendantsInstances = { workspace.Map.WorldGeometry }
	local r = workspace:Raycast(V3(pos.X, (y or pos.Y) + 9, pos.Z), V3(0, -40, 0), solid)
	return r and r.Position or V3(pos.X, y or pos.Y, pos.Z)
end

local Brain = {}
function Brain.kind(def) return def.isIceBoss and "Ice" or "Void" end

-- the new body: meshes on the old joints. The old blocks stay as invisible hit boxes
local BODY = {
	Ice = { Torso = { "coBody", "coIce", "*coCore" }, Head = { "coHead", "*coEyes" }, ["Left Arm"] = { "coArm" }, ["Right Arm"] = { "coArm" }, ["Left Leg"] = { "coLeg" }, ["Right Leg"] = { "coLeg" } },
	Void = { Torso = { "mkBody", "*mkCore" }, Head = { "mkHead", "*mkEyes" }, ["Left Arm"] = { "mkArm", "mkPauldron" }, ["Right Arm"] = { "mkArm", "mkPauldron" } },
}
function Brain.dress(model, def)
	local kind = Brain.kind(def)
	local assets = RS.BossAssets
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then p.Transparency = 1 p.CastShadow = false end
	end
	local function piece(name, to, turn)
		local glow = name:sub(1, 1) == "*"
		local p = assets[glow and name:sub(2) or name]:Clone()
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, false, true, not glow
		if glow then p.Material, p.Color = Enum.Material.Neon, kind == "Ice" and Color3.fromRGB(64, 176, 255) or def.accentColor end
		p.CFrame = to.CFrame * (turn or CFrame.identity) * CFrame.new(p:GetAttribute("Offset"))
		p.Parent = model
		return p
	end
	local function join(class, p, to, name, at)
		local w = Instance.new(class)
		w.Name = name or "BodyWeld"
		w.Part0, w.Part1 = to, p
		w.C0 = at or to.CFrame:ToObjectSpace(p.CFrame)
		if at then w.C1 = p.CFrame:ToObjectSpace(to.CFrame * at) end
		w.Parent = to
	end
	for partName, list in pairs(BODY[kind]) do
		for _, name in ipairs(list) do
			local to = model[partName]
			join("Weld", piece(name, to, partName == "Left Arm" and CFrame.Angles(0, math.pi, 0) * (name == "mkPauldron" and CFrame.identity or CFrame.Angles(0, math.pi, 0)) or nil), to)
		end
	end
	if kind == "Void" then -- these two move on their own
		join("Motor6D", piece("mkHalo", model.Torso, CFrame.new(0, 4.2, 2.3)), model.Torso, "HaloJoint", CFrame.new(0, 4.2, 2.3))
		join("Motor6D", piece("mkCape", model.Torso), model.Torso, "CapeJoint", CFrame.new(0, 2.6, 1.6))
	end
	for _, j in ipairs(model:GetDescendants()) do if j:IsA("Motor6D") then j:SetAttribute("Base", j.C0) end end -- the death scene poses a copy
	model:SetAttribute("BossKind", kind)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- arrives in one piece
end

------------------------------------------------------------ hurting
local function hit(b, f, amount, o)
	local B = _G.Bloom
	local root, hum = B.rootOf(f)
	if not root or Bloom.inHome(root.Position) then return false end
	local char = root.Parent
	if char:GetAttribute("CombatInvuln") then return false end
	if char:GetAttribute("CombatParryWindow") then
		if o.melee then
			b.dazed = os.clock() + 1.5
			FX:FireAllClients("Parried", b.model, clock())
			if f:IsA("Player") and _G.QuestEvent then _G.QuestEvent(f, "parry") end
		end
		return false
	end
	for _, c in ipairs(char:GetChildren()) do if c:IsA("ForceField") and c.Name ~= "PvPShield" then return false end end
	local block = char:GetAttribute("CombatBlocking")
	amount *= block and 0.4 or 1
	char:SetAttribute("NoCredit", os.clock()) -- so no player gets paid for it
	local plr = f:IsA("Player")
	if plr then
		local last = hum.Health - amount <= 0
		if last and not o.melee then FX:FireClient(f, "Finisher", b.model, clock(), b.kind) end
		FX:FireClient(f, "Hurt", b.model, clock(), { heavy = amount >= 24, chill = o.chill })
	end
	hum.Health = math.max(0, hum.Health - amount)
	if o.push and not block then
		if plr then RS.Abilities.CritterFX:FireClient(f, "Shove", o.push, 0.22) else root.AssemblyLinearVelocity = o.push end
	end
	return true
end
local function strike(b, pos, radius, amount, o) -- everybody in a circle, once
	o = o or {}
	for _, f in ipairs(_G.Bloom.fighters()) do
		local root = _G.Bloom.rootOf(f)
		if root and gap(root.Position, pos) < radius + 0.6 and math.abs(root.Position.Y - pos.Y) < (o.high or 10) and not (o.once and o.once[f]) and not (o.test and not o.test(root)) then
			if o.once then o.once[f] = true end
			o.push = o.power and unit(root.Position - pos) * o.power + V3(0, o.lift or 26, 0) or nil
			hit(b, f, amount, o)
		end
	end
end

------------------------------------------------------------ small things
local function stunned(b)
	local m = b.model
	return m:GetAttribute("VineRooted") or m:GetAttribute("RubyRooted") or m:GetAttribute("WalnutStunned") or m:GetAttribute("CombatStunned") or m:GetAttribute("Dazed")
end
local function alive(b) return b.model.Parent ~= nil and b.hum.Health > 0 end
local function act(b, name, len)
	b.model:SetAttribute("ActLen", len or 1)
	b.model:SetAttribute("ActAt", clock())
	b.model:SetAttribute("Act", name)
end
local function cast(b, name, data) FX:FireAllClients(name, b.model, clock(), data) end
local function pause(b, seconds, firm) -- false when the boss died or was stopped. firm: nothing stops it
	local till = os.clock() + seconds
	repeat
		if not alive(b) then return false end
		if not firm and (stunned(b) or os.clock() < b.dazed) then
			act(b, "", 0)
			cast(b, "Stop")
			return false
		end
		task.wait()
	until os.clock() >= till
	return true
end
local function pace(b, speed) -- let slowing abilities work for a moment before walking on
	local now = os.clock()
	if b.pace and b.hum.WalkSpeed ~= b.pace then b.slowed = b.slowed or now + 2 else b.slowed = nil end
	if b.slowed and now < b.slowed then return end
	if b.model:GetAttribute("VineThicketSlowed") then speed *= 0.5 end
	b.slowed, b.pace, b.hum.WalkSpeed = nil, speed, speed
end
local function stay(b) b.hum:MoveTo(b.root.Position) end
local function face(b, to) b.root.CFrame = CFrame.lookAt(b.root.Position, b.root.Position + unit(to - b.root.Position)) end
local function prey(b, range)
	local best, dist
	for _, p in ipairs(Players:GetPlayers()) do
		local r = _G.Bloom.rootOf(p)
		if r and not Bloom.inHome(r.Position) then
			local d = gap(r.Position, b.root.Position)
			if d < range and math.abs(r.Position.Y - b.root.Position.Y) < 40 and gap(r.Position, b.M.centre) < 62 and (not dist or d < dist) then best, dist = r, d end
		end
	end
	return best, dist
end
local function inside(b, pos) -- keep a spot inside the arena
	local d = (pos - b.M.centre) * FLAT
	if d.Magnitude > b.M.arena then pos = b.M.centre + d.Unit * b.M.arena end
	return ground(pos, b.M.centre.Y)
end

------------------------------------------------------------ the moves: return when the boss may think again
local MOVE = {}

local function swing(b, target)
	b.n += 1
	local name = b.n % 3 == 0 and "Slam" or b.n % 3 == 1 and "SwingR" or "SwingL"
	local m = b.M[name]
	face(b, target.Position)
	pace(b, 3)
	act(b, name, m.len)
	cast(b, name)
	if not pause(b, m.wind) then return end
	local me, look = b.root.Position, b.root.CFrame.LookVector
	if name == "Slam" then
		strike(b, me + look * 6.5 - V3(0, b.foot, 0), m.radius, m.damage, { melee = true, power = 34, lift = 24 })
	else
		strike(b, me, b.M.reach + 3.5, b.M.damage, { melee = true, power = 30, lift = 12, high = 14, test = function(r) return unit(r.Position - me):Dot(look) > -0.1 end })
	end
	pause(b, m.len - m.wind - 0.25)
end

function MOVE.Glacier(b, target)
	local m = b.M.Glacier
	face(b, target.Position)
	stay(b)
	local from = b.root.Position - V3(0, b.foot, 0)
	local aim, dirs = unit(target.Position - from), {}
	for _, a in ipairs(b.hum.Health < b.hum.MaxHealth * 0.6 and { 0, -24, 24 } or { 0 }) do dirs[#dirs + 1] = CFrame.Angles(0, math.rad(a), 0) * aim end
	act(b, "Glacier", m.len)
	cast(b, "Glacier", { from = from, dirs = dirs })
	if not pause(b, m.wind) then return end
	for _, d in ipairs(dirs) do
		task.spawn(function()
			local once = {}
			for i = 1, m.count do
				strike(b, from + d * (4 + i * m.step), m.width, m.damage, { once = once, chill = true, power = 8, lift = 44 })
				task.wait(m.gap)
			end
		end)
	end
	pause(b, m.len - m.wind)
end

function MOVE.Hail(b, target)
	local m = b.M.Hail
	face(b, target.Position)
	stay(b)
	local spots = {}
	for i = 1, m.count do
		local pos
		if i % 3 == 1 then -- where you are and where you are running to
			pos = target.Position + target.AssemblyLinearVelocity * FLAT * (i == 1 and 0 or 0.45)
		else
			local a, r = rng:NextNumber() * 6.28, rng:NextNumber(6, 17)
			pos = target.Position + V3(math.cos(a) * r, 0, math.sin(a) * r)
		end
		spots[i] = { inside(b, pos), m.wind + (i - 1) * m.gap }
	end
	act(b, "Hail", m.len)
	cast(b, "Hail", spots)
	if not pause(b, m.wind) then return end
	for i, s in ipairs(spots) do
		task.delay(s[2] - m.wind + m.fall, function() if alive(b) then strike(b, s[1], m.radius, m.damage, { chill = true, power = 16, lift = 24 }) end end)
	end
	pause(b, m.len - m.wind)
end

function MOVE.Leap(b, target, firmTo)
	local m = b.M.Leap
	local to = firmTo or inside(b, target.Position)
	if not firmTo then face(b, to) end
	stay(b)
	act(b, "Leap", m.len)
	cast(b, "Leap", { to = to, from = b.root.Position - V3(0, b.foot, 0), soft = firmTo ~= nil })
	if not pause(b, m.wind, firmTo) then return end
	local start = b.root.Position
	local goal = to + V3(0, b.foot, 0)
	local turn = b.root.CFrame.Rotation
	b.root.Anchored = true -- it flies a drawn curve
	local t = 0
	while t < m.air and alive(b) do
		t += RunService.Heartbeat:Wait()
		local k = math.min(t / m.air, 1)
		b.root.CFrame = CFrame.new(start:Lerp(goal, k) + V3(0, math.sin(k * math.pi) * 20, 0)) * turn
	end
	b.root.Anchored = false
	if not alive(b) then return end
	if not firmTo then strike(b, to, m.radius, m.damage, { chill = true, power = 40, lift = 34 }) end
	pause(b, firmTo and 0.35 or m.len - m.wind - m.air, firmTo)
end

function MOVE.Wave(b, target) -- one or two flying crescents
	local m = b.M.Wave
	face(b, target.Position)
	stay(b)
	act(b, "Wave", m.len)
	cast(b, "WaveCast")
	for i = 1, 2 do
		if not pause(b, i == 1 and m.wind or m.second) then return end
		if target.Parent then face(b, target.Position + target.AssemblyLinearVelocity * FLAT * 0.2) end
		local from, dir = b.root.Position - V3(0, b.foot, 0), b.root.CFrame.LookVector
		cast(b, "Wave", { from = from, dir = dir, tilt = i == 1 and 12 or -12 })
		task.spawn(function()
			local once, far = {}, 3
			while far < m.range and alive(b) do
				far += task.wait() * m.speed
				strike(b, from + dir * far, m.width, m.damage, { once = once, power = 26, lift = 16 })
			end
		end)
	end
	pause(b, 0.6)
end

function MOVE.Rifts(b, target)
	local m = b.M.Rifts
	stay(b)
	act(b, "Rifts", m.len)
	cast(b, "RiftCast")
	if not pause(b, m.wind) then return end
	for i = 1, m.count do
		if target.Parent then
			face(b, target.Position)
			local lead = target.AssemblyLinearVelocity * FLAT * (i % 2 == 0 and 0.7 or 0.15)
			local pos = inside(b, target.Position + lead)
			cast(b, "Rift", pos)
			task.delay(m.fuse, function() if alive(b) then strike(b, pos, m.radius, m.damage, { power = 6, lift = 48 }) end end)
		end
		if not pause(b, m.gap) then return end
	end
	pause(b, 0.35)
end

function MOVE.Stars(b, target)
	local m = b.M.Stars
	face(b, target.Position)
	stay(b)
	act(b, "Stars", m.len)
	b.volley = (b.volley or 0) + 1
	local id = b.volley
	cast(b, "Stars", { target = target, id = id })
	if not pause(b, m.wind) then return end
	for i = 1, m.count do
		if target.Parent then face(b, target.Position) end
		task.spawn(function()
			local a = (i - 0.5) / m.count * math.pi
			local cf = b.root.CFrame
			local pos = (cf * CFrame.new(math.cos(a) * 7, 5 + math.sin(a) * 6, 2.5)).Position
			local vel = (cf:VectorToWorldSpace(V3(math.cos(a) * 0.7, math.sin(a) * 0.5 + 0.15, -1))).Unit
			local t = 0
			solid.FilterDescendantsInstances = { workspace.Map.WorldGeometry }
			while t < m.life and alive(b) do
				local dt = task.wait()
				t += dt
				if target.Parent and t < 1.7 then
					local want = (target.Position - pos).Unit
					vel = vel:Lerp(want, math.min(1, m.turn * dt * (1 + t * 1.6))).Unit
				end
				local r = workspace:Raycast(pos, vel * m.speed * dt, solid)
				pos += vel * m.speed * dt
				local got = r ~= nil or KiwiGuard.block(pos - vel * m.speed * dt, pos, 1, b.root.Parent)
				if not got then
					for _, f in ipairs(_G.Bloom.fighters()) do
						local root = _G.Bloom.rootOf(f)
						if root and (root.Position - pos).Magnitude < 3.3 then
							hit(b, f, m.damage, { push = vel * FLAT * 14 + V3(0, 8, 0) })
							got = true
							break
						end
					end
				end
				if got then cast(b, "StarHit", { id = id, i = i, at = pos }) return end
			end
		end)
		if not pause(b, m.gap) then return end
	end
	pause(b, 0.35)
end

function MOVE.Blink(b, target, firmTo)
	local m = b.M.Blink
	stay(b)
	act(b, "BlinkOut", m.out + m.gone)
	cast(b, "BlinkOut")
	if not pause(b, m.out, firmTo) then return end
	local spot = firmTo
	if not spot then
		if not target.Parent then target = b.root end
		local side = target.CFrame.RightVector * (b.n % 2 == 0 and 1 or -1) -- from the side: behind you is where your camera is
		spot = inside(b, target.Position + (side * 7 + target.CFrame.LookVector * 5) * FLAT + target.AssemblyLinearVelocity * FLAT * 0.3)
	end
	b.root.Anchored = true
	local look = target and target.Position or spot + V3(0, 0, 1)
	local at = spot + V3(0, b.foot, 0)
	b.root.CFrame = CFrame.lookAt(at, at + unit(look - spot))
	cast(b, "BlinkIn", { at = spot, soft = firmTo ~= nil })
	pause(b, m.gone, true)
	b.root.Anchored = false
	if firmTo then return end
	act(b, "BlinkSlam", m.len - m.out - m.gone)
	if not pause(b, m.slam) then return end
	strike(b, spot, m.radius, m.damage, { power = 38, lift = 28 })
	pause(b, m.len - m.out - m.gone - m.slam)
end

------------------------------------------------------------ the ultimates
local ULT = {}
local function tired(b, seconds) -- your chance
	b.root.Anchored = false
	act(b, "Tired", seconds)
	cast(b, "Tired", seconds)
	pause(b, seconds, true)
end

function ULT.AbsoluteZero(b)
	local m = b.M.AbsoluteZero
	MOVE.Leap(b, nil, inside(b, b.M.centre))
	if not alive(b) then return end
	b.root.Anchored = true
	local centre = ground(b.M.centre, b.M.centre.Y)
	local who = prey(b, 70) -- keep a gap where the film camera of the closest player will be (BossCinema.lock)
	local open = CFrame.Angles(0, math.rad(22), 0) * (who and unit(who.Position - centre) or V3(0, 0, 1))
	local spots, turn = {}, math.atan2(open.Z, open.X) - math.pi / m.pillars
	for i = 1, m.pillars do
		local a = turn + i / m.pillars * 6.283
		spots[i] = ground(centre + V3(math.cos(a) * m.ring, 0, math.sin(a) * m.ring), centre.Y)
	end
	act(b, "AbsoluteZero", m.len)
	cast(b, "AbsoluteZero", { centre = centre, spots = spots, lock = b.ults == 1 })
	if not pause(b, m.rise, true) then return end
	local walls = {}
	for i, s in ipairs(spots) do
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Transparency, p.Size = "IceWall", true, 1, V3(5.4, 9, 5.4)
		p.CFrame = CFrame.lookAt(s, V3(centre.X, s.Y, centre.Z)) + V3(0, 4, 0)
		p.Parent = props
		walls[i] = p
	end
	b.trash = walls
	if not pause(b, m.blast - m.rise, true) then return end
	local rp = RaycastParams.new()
	rp.FilterType, rp.FilterDescendantsInstances = Enum.RaycastFilterType.Include, walls
	strike(b, centre, m.radius, m.damage, { chill = true, power = 46, lift = 30, high = 30, test = function(r)
		local eye = centre + V3(0, 3, 0)
		return not workspace:Raycast(eye, V3(r.Position.X, eye.Y, r.Position.Z) - eye, rp)
	end })
	for _, w in ipairs(walls) do w:Destroy() end
	if not pause(b, m.len - m.blast, true) then return end
	tired(b, m.tired)
end

function ULT.EventHorizon(b)
	local m = b.M.EventHorizon
	MOVE.Blink(b, nil, ground(b.M.centre, b.M.centre.Y))
	if not alive(b) then return end
	b.root.Anchored = true
	local centre = ground(b.M.centre, b.M.centre.Y)
	act(b, "EventHorizon", m.len)
	cast(b, "EventHorizon", { centre = centre, lock = b.ults == 1 }) -- the pull itself happens on the player's side, they move themselves
	if not pause(b, m.lock, true) then return end
	local t = m.lock
	while t < m.blast - 0.4 do
		if not pause(b, 0.5, true) then return end
		t += 0.5
		strike(b, centre, m.core, 7, { high = 20 })
	end
	if not pause(b, m.blast - t, true) then return end
	strike(b, centre, m.radius, m.damage, { power = 60, lift = 40, high = 30 })
	if not pause(b, m.len - m.blast, true) then return end
	tired(b, m.tired)
end

------------------------------------------------------------ who kills a boss sees a film about it (BossCinema.slay)
-- until it is over nothing can hurt them, and what the boss drops waits for them. after() is called once, in any case
local watching = {}
FX.OnServerEvent:Connect(function(plr) if watching[plr] then watching[plr]() end end)
Players.PlayerRemoving:Connect(function(plr) if watching[plr] then watching[plr]() end end)
function Brain.slain(plr, model, after)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if watching[plr] or not hum or hum.Health <= 0 or not model:GetAttribute("BossKind") then after() return end
	local shield = Instance.new("ForceField")
	shield.Name, shield.Visible = "BossFilm", false
	shield.Parent = char
	char:SetAttribute("CombatInvuln", true)
	local over = false
	local function stop()
		if over then return end
		over = true
		watching[plr] = nil
		after()
		task.delay(1.5, function() -- a moment to look around
			shield:Destroy()
			if char.Parent and not watching[plr] then char:SetAttribute("CombatInvuln", nil) end
		end)
	end
	watching[plr] = stop
	FX:FireClient(plr, "Slain", model, clock(), model:GetAttribute("BossKind"))
	task.delay(17, stop)
end

------------------------------------------------------------ thinking
function Brain.run(model, hum, root, def, home)
	local kind = Brain.kind(def)
	local b = { model = model, hum = hum, root = root, kind = kind, M = Moves[kind], foot = model:GetAttribute("FootDrop"), n = 0, ults = 0, dazed = 0, trash = {} }
	while not _G.Bloom do task.wait() end
	hum.Died:Once(function()
		root.Anchored = false
		for _, p in ipairs(b.trash) do p:Destroy() end
		FX:FireAllClients("Fall", model, clock())
	end)
	local swingAt, specialAt, ultAt, last, fighting, lonely = 0, 0, 0, nil, false, 0
	while alive(b) do
		local now = os.clock()
		if now < b.dazed then
			act(b, "Tired", b.dazed - now)
			stay(b)
			pause(b, b.dazed - now, true)
		end
		if stunned(b) then task.wait(0.15) continue end
		local target, dist = prey(b, fighting and 60 or def.aggroRange or 50)
		local hp = hum.Health / hum.MaxHealth
		local forced = model:GetAttribute("Force") -- for testing: set the name of a move
		if model:GetAttribute("Fight") ~= fighting then model:SetAttribute("Fight", fighting) end
		if gap(root.Position, home) > (def.leashRange or 60) then
			fighting = false
			pace(b, b.M.speed * 1.5)
			hum:MoveTo(home)
			hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * 0.05)
			task.wait(0.5)
		elseif target then
			lonely = now
			if not fighting then
				fighting, specialAt = true, now + 3
				face(b, target.Position)
				stay(b)
				act(b, "Roar", 1.7)
				cast(b, "Roar")
				pause(b, 1.7, true)
			elseif forced or (hp < (b.ults == 0 and 0.6 or 0.28) and b.ults < 2 and now > ultAt) or now > specialAt then
				local m = b.M
				local name = forced
				if not name then
					if hp < (b.ults == 0 and 0.6 or 0.28) and b.ults < 2 and now > ultAt then
						name = m.ult
					else
						local list = {}
						for _, s in ipairs(m.specials) do if s ~= last and dist >= m[s].min and dist <= m[s].max then list[#list + 1] = s end end
						name = list[rng:NextInteger(1, math.max(1, #list))]
					end
				end
				model:SetAttribute("Force", nil)
				if name == m.ult then
					b.ults += 1
					ULT[name](b)
					root.Anchored = false
					ultAt = os.clock() + 14
				elseif name then
					last = name
					MOVE[name](b, target)
				end
				specialAt = os.clock() + rng:NextNumber(2.4, 3.8) * (hp < 0.35 and 0.75 or 1)
			elseif dist < b.M.reach and now > swingAt then
				swing(b, target)
				swingAt = os.clock() + b.M.swingEvery - 1
			else
				pace(b, b.M.speed)
				if dist > 7.5 then hum:MoveTo(target.Position) else face(b, target.Position) stay(b) end
				task.wait(0.12)
			end
		else
			if fighting and now - lonely > 5 then fighting = false end
			if not fighting then
				if now - lonely > 12 and hp < 1 then hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * 0.04) b.ults = hp > 0.9 and 0 or b.ults end
				if now > (b.strollAt or 0) then
					b.strollAt = now + rng:NextNumber(4, 7)
					local a, r = rng:NextNumber() * 6.28, rng:NextNumber(2, 9)
					pace(b, 6)
					hum:MoveTo(home + V3(math.cos(a) * r, 0, math.sin(a) * r))
				end
			end
			task.wait(0.4)
		end
	end
end
return Brain
