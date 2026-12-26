-- EggClient: what the weapon eggs out in the world look like (EggDrops): lying in their nest, on somebody's back, and the big one
-- that floats down below a flower in the middle of the map. The words and the markers are in BloomHUD.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("WeaponRules"))
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local Perf = require(RS:WaitForChild("Perf"))
local V3, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, pi, rad, rand = math.sin, math.cos, math.pi, math.rad, math.random
local clamp, min = math.clamp, math.min
local UP, AWAY = V3(0, 1, 0), C(0, -400, 0)
local WHITE, LEAF, STEM = rgb(255, 255, 255), rgb(92, 190, 62), rgb(74, 150, 52)
local player = Players.LocalPlayer
local folder = workspace:WaitForChild("Map"):WaitForChild("WeaponEggs")
local PETALS = 9
local SIZE, BIG, BACK = 3.1, 5, 1.7 -- on the ground, below the flower, on a back

local function now() return workspace:GetServerTimeNow() end
local function drop(m, list) for _, q in ipairs(m[list] or {}) do V.drop(q) end m[list] = nil end

------------------------------------------------------------ the pieces
local function make(conf)
	local E = Rules.Eggs[conf:GetAttribute("Kind")]
	local m = { conf = conf, E = E, gold = conf:GetAttribute("Kind") == "Golden", size = SIZE, turn = rand() * 6 }
	m.egg = { V.piece("wpEggBot", E.shell), V.piece("wpEggTop", E.shell), V.piece("wpSpotBot", E.spots), V.piece("wpSpotTop", E.spots) }
	for i = 1, m.gold and 2 or 0 do m.egg[i].p.Material, m.egg[i].p.Reflectance = Enum.Material.SmoothPlastic, 0.14 end
	m.nest = { V.piece("wpNest") }
	-- the glitter comes from a point that follows the egg
	m.spark = FX.part(V3(2.4, 2.4, 2.4), AWAY, WHITE, false, nil, 1)
	m.glitter = FX.emitter(m.spark, { tex = "glow", color = { WHITE, E.face }, size = { { 0, 0 }, { 0.25, m.gold and 0.62 or 0.45 }, { 1, 0 } }, life = { 0.8, 1.6 }, speed = { 1, 3 }, spread = 180, rate = m.gold and 20 or 11, accel = V3(0, 1.5, 0), glow = 3, shape = "Box" })
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows, l.Enabled = E.face, 15, m.gold and 0.55 or 0.45, false, Perf.level < 3
	l.Parent = m.spark
	return m
end
local function putEgg(m, cf, size)
	for _, q in ipairs(m.egg) do V.put(q, cf, size) end
	m.spark.CFrame = cf * C(0, (typeof(size) == "Vector3" and size.Y or size) * 0.55, 0)
end

------------------------------------------------------------ on the ground: a ring and a pillar of light, so you find it
local function pillar(m, at, tall, wide)
	m.ring = FX.disc("ring", C(at + UP * 0.18), 9, m.E.face, { glow = 2.4 })
	m.pillar = FX.beam(at, at + UP * tall, "ribbon", m.E.face, wide, wide, { glow = m.gold and 3 or 2.4, fade = { { 0, 0.2 }, { 0.3, 0.45 }, { 1, 1 } } })
end
local function noPillar(m)
	if m.ring then m.ring.kill() m.pillar.kill() m.ring, m.pillar = nil, nil end
end
local function lying(m, t, at)
	local age, left = now() - m.conf:GetAttribute("Since"), (m.conf:GetAttribute("Ends") or 0) - now()
	local from = m.conf:GetAttribute("From")
	if not m.ring then pillar(m, at, 46, 4) end
	m.size += ((SIZE + (m.conf:GetAttribute("Big") and 0.7 or 0)) - m.size) * 0.1
	local s = m.size
	V.put(m.nest[1], C(at + UP * 0.05), 3.1)
	if from and age < 0.8 then -- it jumps out and rolls over in the air
		local k = clamp(age / 0.8, 0, 1)
		local p = from:Lerp(at + UP * 0.4, k) + UP * sin(k * pi) * 7
		putEgg(m, C(p + UP * s * 0.5) * A((1 - k) * 9, 0, (1 - k) * 5) * C(0, -s * 0.5, 0), s * min(1, 0.3 + k * 1.4))
	else
		if from and not m.thud then V.dirt(at, 0.8, 4) V.leaves(at + UP, 6, { power = 13 }) FX.sound("thud", at, 0.5, 1.1) end
		m.thud = true
		-- every now and then something in there moves
		local w = (t * 0.55 + m.turn) % 1.6
		local hop = w < 0.5 and sin(w / 0.5 * pi) or 0
		local wild = left < 15 and 1 or 0 -- soon it is gone
		local lean = hop * sin(t * 34) * 0.09 + wild * sin(t * 26) * 0.07
		local squash = 1 + 0.05 * sin(t * 3)
		putEgg(m, C(at + UP * (0.42 + hop * 0.75 + 0.12 * sin(t * 2.2))) * A(lean, t * 0.7, lean * 0.7), V3(s * (2 - squash), s * squash, s * (2 - squash)))
	end
	local beat = 0.5 + 0.5 * sin(t * (left < 15 and 14 or 3.4))
	m.ring.set(9 + beat * 1.6, 0.15 + beat * 0.35, t * 30 % 360)
end

------------------------------------------------------------ on a back: the nest is the basket, with two straps of vine
local function carried(m, t)
	local plr = Players:GetPlayerByUserId(m.conf:GetAttribute("Holder") or 0)
	local char = plr and plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local body = root and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or root)
	if not m.straps then
		m.straps, m.leaves = {}, {}
		for i = 1, 4 do m.straps[i] = FX.part(V3(0.18, 1, 0.12), AWAY, STEM) end
		for i = 1, 5 do m.leaves[i] = V.piece("vnLeaf", i % 2 == 0 and LEAF or STEM) end
	end
	local eye = workspace.CurrentCamera.CFrame.Position
	local own = plr == player and char and char:FindFirstChild("Head") and (char.Head.Position - eye).Magnitude < 1.6 -- nothing in front of your own eyes
	if not body or own then
		putEgg(m, AWAY, 0.1)
		V.put(m.nest[1], AWAY, 0.1)
		for _, q in ipairs(m.leaves) do V.put(q, AWAY, 0.1) end
		for _, p in ipairs(m.straps) do p.CFrame = AWAY end
		return
	end
	local b, s = body.CFrame, body.Size
	local go = root.AssemblyLinearVelocity
	local sway = min(go.Magnitude / 16, 1.5)
	local bounce = math.abs(sin(t * 9)) * 0.09 * sway
	m.lean = (m.lean or 0) + (clamp(-go.Y / 60, -0.3, 0.3) - (m.lean or 0)) * 0.15
	local back = b * C(0, -s.Y * 0.44 + bounce, s.Z / 2 + 0.68) * A(rad(-9) + m.lean, 0, sin(t * 9) * 0.05 * sway)
	V.put(m.nest[1], back * C(0, -0.12, 0), 1.5)
	putEgg(m, back * C(0, 0.1, 0), BACK)
	for i, q in ipairs(m.leaves) do
		V.put(q, back * A(0, (i - 1) / 4 * pi + pi / 2, 0) * C(0, 0.02, 0.72) * A(rad(58 + sin(t * 3 + i) * 6), 0, 0), 0.75)
	end
	for i, side in ipairs({ -1, 1 }) do
		local x = side * s.X * 0.3
		m.straps[i].Size, m.straps[i].CFrame = V3(0.2, s.Y * 0.82, 0.12), b * C(x, s.Y * 0.1, -s.Z / 2 - 0.04)
		m.straps[i + 2].Size, m.straps[i + 2].CFrame = V3(0.2, 0.12, s.Z + 0.3), b * C(x, s.Y / 2 + 0.04, 0.05)
	end
end
local function putDown(m)
	drop(m, "leaves")
	for _, p in ipairs(m.straps or {}) do p:Destroy() end
	m.straps = nil
end

------------------------------------------------------------ out of the sky: below a huge flower that carries it down
local function openFlower(m, at)
	m.petals, m.cords, m.hub = {}, {}, { V.piece("vnFlower", WHITE), V.piece("vnCore", rgb(255, 214, 84)) }
	for i = 1, PETALS * 2 do
		local q = V.piece("vnPetal", i % 2 == 0 and m.E.face or m.E.face:Lerp(WHITE, 0.55))
		q.p.CastShadow = false
		m.petals[i] = q
	end
	for i = 1, 6 do m.cords[i] = FX.part(V3(0.16, 1, 0.16), AWAY, STEM) end
	m.target = FX.disc("ring", C(at + UP * 0.2), 20, m.E.face, { glow = 2.2 })
	m.shaft = FX.beam(at, at + UP * 170, "ribbon", { m.E.face, WHITE }, 14, 34, { glow = 1.8, fade = { { 0, 0.45 }, { 0.6, 0.7 }, { 1, 1 } } })
	m.aura = FX.part(V3(18, 1, 18), AWAY, WHITE, false, nil, 1)
	FX.emitter(m.aura, { tex = "glow", color = { WHITE, m.E.face }, size = { { 0, 0 }, { 0.2, 1 }, { 1, 0 } }, life = { 2, 3.5 }, speed = { 0.5, 2 }, spread = 180, rate = 16, accel = V3(0, -2, 0), glow = 3, shape = "Box" })
	FX.sound("swell", at, 0.5, 0.9, 7)
end
local function petal(hub, i, t, open) -- where a petal of the canopy is: an inner and an outer ring, drooping like an umbrella
	local outer = i <= PETALS
	local a = (i + (outer and 0 or 0.5)) / PETALS * 2 * pi
	local breath = sin(t * 1.7 + i) * 3
	return hub * A(0, a, 0) * C(0, outer and -0.4 or 0.3, 0) * A(rad((outer and 100 or 74) * open + breath), 0, 0), outer and V3(7.4, 9.6, 5) or V3(5.6, 6.4, 4)
end
local function falling(m, t, at)
	local c = m.conf
	local len = c:GetAttribute("Ends") - c:GetAttribute("Since")
	local k = clamp((now() - c:GetAttribute("Since")) / len, 0, 1)
	if not m.petals then openFlower(m, at) end
	local high = Rules.World.sky.high * (1 - k) ^ 1.15
	local free = 1 - k ^ 3 -- near the ground it swings less
	local swing, swing2 = sin(t * 0.8), cos(t * 0.63)
	local base = C(at + V3(swing * 5 * free, high + 0.5, swing2 * 5 * free)) * A(-swing2 * 0.1 * free, t * 0.22, swing * 0.13 * free)
	local hub = base * C(0, 13.5, 0)
	m.where = base.Position
	putEgg(m, base, BIG)
	V.put(m.nest[1], base * C(0, -0.35, 0), 4.6)
	local open = clamp(k * len / 1.6, 0.15, 1)
	V.put(m.hub[1], hub * C(0, 0.6, 0), 3.4)
	V.put(m.hub[2], hub * C(0, 1, 0), 2)
	for i, q in ipairs(m.petals) do V.put(q, petal(hub, i, t, open)) end
	for i, p in ipairs(m.cords) do
		local a = i / 6 * 2 * pi
		local from, to = (base * C(cos(a) * 2, 0.6, sin(a) * 2)).Position, (hub * C(cos(a) * 5.6, -1.4, sin(a) * 5.6)).Position
		p.Size = V3(0.16, 0.16, (to - from).Magnitude)
		p.CFrame = CFrame.lookAt((from + to) / 2, to)
	end
	m.aura.CFrame = hub * C(0, -3, 0)
	local eye = workspace.CurrentCamera.CFrame.Position
	m.shaft.beam.Enabled = (V3(eye.X, 0, eye.Z) - V3(at.X, 0, at.Z)).Magnitude > 20 -- not when you stand in it
	m.target.set(20 - 9 * k + sin(t * 4) * 0.8, 0.25 + 0.2 * sin(t * 4), t * 24 % 360)
	if t > (m.nextLeaf or 0) then -- it loses a petal now and then
		m.nextLeaf = t + 0.7
		local q = (hub * C((rand() - 0.5) * 14, -2, (rand() - 0.5) * 14)).Position
		V.fling("vnPetal", m.E.face:Lerp(WHITE, rand() * 0.6), q, 1, { size = 1.6, power = 3, up = 0, fall = 5, life = 4 })
	end
end
local function letGo(m, at) -- it has landed: the flower comes apart and blows away
	local hub = C(m.where or at) * C(0, 13.5, 0)
	for i, q in ipairs(m.petals) do
		local cf, s = petal(hub, i, os.clock(), 1)
		local v, spin = V3(cf.UpVector.X, 0, cf.UpVector.Z) * (6 + rand() * 8) + UP * (9 + rand() * 9), V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 3
		local p, r = cf.Position, cf.Rotation
		FX.run(2.4 + rand() * 1.4, function(k, _, dt)
			v += V3(3, -9, 1) * dt
			p += v * dt
			r *= A(spin.X * dt, spin.Y * dt, spin.Z * dt)
			V.put(q, C(p) * r, s * (1 - k ^ 3) + V3(0.02, 0.02, 0.02))
		end, function() V.drop(q) end)
	end
	m.petals = nil
	drop(m, "hub")
	for _, p in ipairs(m.cords) do p:Destroy() end
	m.target.kill()
	m.shaft.kill()
	FX.stopEmit(m.aura, 3)
	m.cords, m.target, m.shaft, m.aura = nil, nil, nil, nil
	local mid = at + UP * 3
	FX.flare(mid, m.E.face, 22, 0.5)
	FX.light(mid, m.E.face, 45, 4, 1.2)
	FX.burst(mid, 40, { tex = "glow", color = { WHITE, m.E.face }, size = { { 0, 1.1 }, { 1, 0 } }, life = { 0.6, 1.5 }, speed = { 10, 34 }, drag = 3, glow = 3 })
	local d = FX.disc("ring", C(at + UP * 0.25), 2, m.E.face, { glow = 3 })
	FX.run(0.7, function(k) d.set(4 + 40 * FX.out(k), k ^ 1.4) end, d.kill)
	V.leaves(at + UP, 18, { power = 26, size = 1.3 })
	V.dirt(at, 1.3, 7)
	FX.sound("thud", at, 0.8, 0.85)
	FX.sound("rustle", at, 0.7, 0.9)
	FX.shake(0.35, at)
end

------------------------------------------------------------ every frame
local eggs = {}
local function gone(conf)
	local m = eggs[conf]
	if not m then return end
	eggs[conf] = nil
	if m.petals then letGo(m, conf:GetAttribute("At")) end
	noPillar(m)
	putDown(m)
	drop(m, "egg")
	drop(m, "nest")
	FX.stopEmit(m.spark, 2)
end
folder.ChildRemoved:Connect(gone)
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for _, conf in ipairs(folder:GetChildren()) do
		local how, at = conf:GetAttribute("State"), conf:GetAttribute("At")
		if not how or not at or not Rules.Eggs[conf:GetAttribute("Kind")] then continue end
		local m = eggs[conf]
		if not m then m = make(conf) eggs[conf] = m end
		if how ~= m.how then
			if m.how == "Sky" then m.size = BIG if m.petals then letGo(m, at) end end
			if m.how == "Carried" then putDown(m) end
			noPillar(m)
			m.how, m.thud = how, nil
			m.glitter.Rate = (how == "Carried" and 7 or m.gold and 20 or 11) * Perf.f
			m.glitter.Size = FX.seq({ { 0, 0 }, { 0.25, how == "Carried" and 0.28 or m.gold and 0.62 or 0.45 }, { 1, 0 } })
		end
		if how == "Sky" then
			if conf:GetAttribute("Ends") then falling(m, t, at) end
		elseif how == "Ground" then lying(m, t, at)
		else carried(m, t) end
	end
end)

------------------------------------------------------------ taken, and brought home
RS:WaitForChild("Abilities"):WaitForChild("BloomEvent").OnClientEvent:Connect(function(what, how, kind, _, _, at)
	local E = what == "Egg" and Rules.Eggs[kind]
	if not E or not at or (at - workspace.CurrentCamera.CFrame.Position).Magnitude > 220 then return end
	if how == "taken" then
		FX.burst(at + UP * 2, 14, { tex = "glow", color = { WHITE, E.face }, size = { { 0, 0.8 }, { 1, 0 } }, life = { 0.3, 0.7 }, speed = { 6, 18 }, drag = 3, glow = 3 })
		V.leaves(at + UP, 8, { power = 16 })
		FX.sound("rustle", at, 0.7, 1.1)
	elseif how == "home" then
		FX.flare(at + UP * 2, E.face, 16, 0.5)
		FX.light(at + UP * 2, E.face, 32, 3, 0.9)
		FX.burst(at + UP * 2, 30, { tex = "glow", color = { WHITE, E.face }, size = { { 0, 1 }, { 1, 0 } }, life = { 0.6, 1.4 }, speed = { 8, 26 }, drag = 3, accel = V3(0, 6, 0), glow = 3 })
		local d = FX.disc("ring", C(at - UP * 2.6), 2, E.face, { glow = 3 })
		FX.run(0.6, function(k) d.set(3 + 24 * FX.out(k), k ^ 1.4) end, d.kill)
		V.leaves(at, 16, { power = 22 })
	elseif how == "gone" then
		V.leaves(at + UP, 10, { power = 12 })
		FX.burst(at + UP * 2, 10, { tex = "glow", color = E.spots, size = { { 0, 0.7 }, { 1, 0 } }, life = { 0.4, 0.9 }, speed = { 4, 12 }, drag = 3, glow = 2 })
	end
end)
print("EggClient loaded")
