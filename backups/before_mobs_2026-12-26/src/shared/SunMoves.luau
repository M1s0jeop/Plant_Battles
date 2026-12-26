-- SunMoves: what the sunflower's abilities look like: the sun tower with its beam, the petal slash and the shining sunflower. Only used on the player's own screen.
-- The rules (who is hit, how hard, how long) live in SunflowerHandler, SunflowerSpinHandler and SunflareHandler; they announce what happens through
-- the SunFX remote (SunClient). The numbers both sides need are in SunRules. What you do yourself starts at once with the key.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local UI = require(RS:WaitForChild("PlantUIKit"))
local Rules = require(RS:WaitForChild("SunRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Path = require(RS:WaitForChild("BananaPath"))
local Targets = require(RS:WaitForChild("CombatTargets"))
local mouse = require(RS:WaitForChild("BananaMoves")) -- what the mouse points at
local bits = require(RS:WaitForChild("VineMoves")).bits
local plant = require(RS:WaitForChild("TrapMoves")).bits -- hiding the hero, the camera that steps back, drops and words
local V3, rgb, C, A = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles
local sin, cos, pi, rand, rad, exp = math.sin, math.cos, math.pi, math.random, math.rad, math.exp
local clamp, min, max = math.clamp, math.min, math.max
local UP, FLAT, ONE = V3(0, 1, 0), V3(1, 0, 1), V3(1, 1, 1)
local AWAY = C(0, -400, 0)
local lp = Players.LocalPlayer
local M = {}
for k, n in pairs({ hum = "9119845261", glow = "9125674114", burn = "9119414082", mush = "9113520310", knock = "9113929167", spin = "9118720518", splat = "9114520455", squish = "9114631768" }) do FX.Snd[k] = "rbxassetid://" .. n end

local Sun = { tint = rgb(255, 255, 255), vine = V.Look.Garden, leaf = rgb(255, 255, 255), gold = rgb(255, 204, 56), ring = rgb(255, 158, 34), hot = rgb(255, 112, 26), white = rgb(255, 248, 214), glow = rgb(255, 206, 84), bright = rgb(255, 226, 84), ink = rgb(92, 40, 6), heal = rgb(214, 255, 120), healInk = rgb(36, 74, 16), dead = rgb(120, 86, 48) }
local Shade = { tint = rgb(206, 78, 150), vine = V.Look.Shadow, leaf = rgb(190, 90, 130), gold = rgb(255, 96, 176), ring = rgb(236, 60, 150), hot = rgb(190, 20, 110), white = rgb(255, 214, 240), glow = rgb(255, 110, 190), bright = rgb(255, 130, 205), ink = rgb(70, 8, 44), heal = rgb(255, 170, 220), healInk = rgb(80, 10, 50), dead = rgb(50, 24, 40) }
local function lookOf(shadow) return shadow and Shade or Sun end
local function flat(d, other)
	d *= FLAT
	return d.Magnitude > 0.05 and d.Unit or other or V3(0, 0, -1)
end
local function rootOf(m) return m and m.Parent and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) end
local curve, ease, once = plant.curve, plant.ease, plant.once
local function turnTo(a, b, most) -- from direction a towards b, at most that far
	local angle = math.acos(clamp(a:Dot(b), -1, 1))
	if angle <= most or angle < 1e-3 then return b end
	local axis = a:Cross(b)
	if axis.Magnitude < 1e-4 then axis = UP end
	return (CFrame.fromAxisAngle(axis.Unit, most) * a).Unit
end
local function firstPerson()
	local head, cam = lp.Character and lp.Character:FindFirstChild("Head"), workspace.CurrentCamera
	if not head then return false end
	if (cam.CFrame.Position - head.Position).Magnitude < 1.5 then return true end
	return cam.CameraType == Enum.CameraType.Custom and (cam.CFrame.Position - cam.Focus.Position).Magnitude < 0.8 and (cam.CFrame.Position - head.Position).Magnitude < 7 -- also when he ducks, or is a giant
end

------------------------------------------------------------ poses (degrees, then studs)
local REST = { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 0, 0, 0 }, LeftShoulder = { 0, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } }
local TWIRL = { dur = Rules.SPIN_OPEN + Rules.SPIN_TIME + 0.5, fly = true, keys = { -- curled up like a bud, then a pirouette with the arms out
	{ 0, { Waist = { -34, 0, 0 }, Neck = { -18, 0, 0 }, RightShoulder = { 70, 0, -44 }, LeftShoulder = { 70, 0, 44 }, RightElbow = { 84, 0, 0 }, LeftElbow = { 84, 0, 0 }, Root = { 0, 0, 0, 0, -0.8, 0 }, RightHip = { 60, 0, 6 }, LeftHip = { 60, 0, -6 }, RightKnee = { -92, 0, 0 }, LeftKnee = { -92, 0, 0 } } },
	{ Rules.SPIN_OPEN, { Waist = { 10, 0, 0 }, Neck = { 8, 0, 0 }, RightShoulder = { 14, 0, 96 }, LeftShoulder = { 14, 0, -96 }, RightElbow = { 6, 0, 0 }, LeftElbow = { 6, 0, 0 }, Root = { 0, 0, 0, 0, 0.35, 0 }, RightHip = { -6, 0, 6 }, LeftHip = { 74, 0, -6 }, RightKnee = { 0, 0, 0 }, LeftKnee = { -104, 0, 0 } }, true },
	{ Rules.SPIN_OPEN + Rules.SPIN_TIME * 0.8, { RightShoulder = { 20, 0, 106 }, LeftShoulder = { 20, 0, -106 } } },
	{ Rules.SPIN_OPEN + Rules.SPIN_TIME + 0.12, { Waist = { -16, 0, 0 }, Neck = { 4, 0, 0 }, RightShoulder = { 30, 0, 70 }, LeftShoulder = { 30, 0, -70 }, Root = { 0, 0, 0, 0, -0.5, 0 }, RightHip = { 40, 0, 12 }, LeftHip = { 34, 0, -14 }, RightKnee = { -58, 0, 0 }, LeftKnee = { -52, 0, 0 } } },
	{ Rules.SPIN_OPEN + Rules.SPIN_TIME + 0.5, REST },
} }
local DAZZLED = { dur = 30, keys = { -- a hand over the eyes, the other one feels the way
	{ 0, {} },
	{ 0.14, { Waist = { 14, 0, 0 }, Neck = { -24, 16, 0 }, RightShoulder = { 148, 0, -34 }, RightElbow = { 96, 0, 0 }, LeftShoulder = { 66, 0, -24 }, LeftElbow = { 22, 0, 0 } } },
} }

------------------------------------------------------------ sound: warm and dull, the sharp highs taken away
local soft = Instance.new("SoundGroup")
soft.Name = "SunSounds"
local dull = Instance.new("EqualizerSoundEffect")
dull.HighGain, dull.MidGain, dull.LowGain = -18, -2, 2
dull.Parent = soft
soft.Parent = game:GetService("SoundService")
task.spawn(function()
	local bank = {}
	for _, n in ipairs({ "hum", "glow", "burn", "mush", "knock", "spin", "splat", "squish", "whoosh", "pass", "rustle", "creak", "creak2", "dirt", "boom2", "thud", "swell" }) do
		local s = Instance.new("Sound")
		s.Name, s.SoundId, s.Parent = n, FX.Snd[n], soft
		bank[#bank + 1] = s
	end
	game:GetService("ContentProvider"):PreloadAsync(bank)
end)
local PART = { squish = NumberRange.new(0.72, 2.05), whoosh = NumberRange.new(0.42, 3), rustle = NumberRange.new(0.72, 4.7), spin = NumberRange.new(0.66, 2.5), pass = NumberRange.new(0.95, 2.7) } -- these recordings start with silence
local function begin(s, name)
	s.SoundGroup = soft
	if PART[name] then s.PlaybackRegionsEnabled, s.PlaybackRegion, s.LoopRegion = true, PART[name], PART[name] end
	s:Play()
	return s
end
local function sound(name, at, volume, speed, seconds) return begin(FX.sound(name, at, volume, speed, seconds), name) end
local function loop(name, part, volume, speed, reach)
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed, s.Looped, s.RollOffMinDistance, s.RollOffMaxDistance = FX.Snd[name], volume, speed, true, 24, reach or 170
	s.Parent = part
	return begin(s, name)
end
local hush = plant.hush

------------------------------------------------------------ small things
local function halo(tex, color, size, z) -- a picture that always looks at you, size in studs
	local a = FX.anchor(V3(0, -400, 0))
	local g = Instance.new("BillboardGui")
	g.Name, g.Size, g.LightInfluence, g.Brightness, g.MaxDistance, g.ClipsDescendants = "SunHalo", UDim2.fromScale(size, size), 0, 1.4, 0, false
	g.StudsOffset = V3(0, 0, z or 0)
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency, i.Size, i.Image, i.ImageColor3 = 1, UDim2.fromScale(1, 1), FX.Tex[tex], color
	i.Parent = g
	g.Adornee = a
	g.Parent = FX.gui
	local h = { gui = g, img = i, part = a }
	function h.set(pos, s, fade, turn)
		a.CFrame = C(pos)
		if s then g.Size = UDim2.fromScale(s, s) end
		if fade then i.ImageTransparency = fade g.Enabled = fade < 0.99 end
		if turn then i.Rotation = turn end
	end
	function h.kill() g:Destroy() a:Destroy() end
	return h
end
local function ringOut(pos, normal, look, from, to, dur, neon) -- a ring of petal points that flies open
	local q = V.piece("snRing", neon or look.ring)
	q.p.Material = Enum.Material.Neon
	local side = normal:Cross(V3(0.31, 0.1, 0.94)).Unit
	local cf = CFrame.fromMatrix(pos, side, normal)
	FX.run(dur, function(k)
		local s = from + (to - from) * FX.out(k)
		V.put(q, cf * A(0, k * 2.4, 0), V3(s, max(0.3, s * 0.5) * (1 - k) + 0.02, s))
		q.p.Transparency = k ^ 1.6
	end, function() V.drop(q) end)
end
local function shed(list, power) -- petals come off and sail down
	for _, w in ipairs(list) do
		local p, at = w.q.p, w.q.p.CFrame
		local v = (w.out or at.UpVector) * power * (0.5 + rand() * 0.8) + UP * (3 + rand() * 6)
		local pos, turn, ph = at.Position, at.Rotation, rand() * 6
		local size = p.Size
		if p.Material == Enum.Material.Neon then p.Material = Enum.Material.SmoothPlastic end
		FX.run(1.5 + rand() * 0.8, function(k, t, dt)
			local drag = 1 - min(1, dt * 2)
			v = V3(v.X * drag, max(v.Y - 15 * dt, -5.5), v.Z * drag)
			pos += (v + V3(sin(t * 4 + ph), 0, cos(t * 3.4 + ph)) * 2.6) * dt
			turn *= A(dt * 2.6 * cos(ph), dt * 1.3, dt * 1.9)
			p.CFrame = C(pos) * turn
			if k > 0.7 then p.Size = (size * (1 - (k - 0.7) / 0.3)):Max(V3(0.05, 0.05, 0.05)) end
		end, function() V.drop(w.q) end)
	end
end
local function scatter(pos, look, n, size, power) -- loose petals thrown about
	V.fling("snPetal", look.tint, pos, n, { size = size, power = power, life = 0.9, up = 0.4, fall = 40 })
end

------------------------------------------------------------ the sunflower itself
local Flower = {}
Flower.__index = Flower
-- s: length of a petal (the whole flower is 1.4 times that from the middle). o: links and stem (thickness), arms (leaves halfway up), rosette (leaves on the ground), legs
local function newFlower(look, s, o)
	local T = setmetatable({ look = look, s = s, petals = {}, leaves = {}, legs = {}, was = -1 }, Flower)
	for ring = 1, 2 do
		for i = 1, 13 do T.petals[#T.petals + 1] = { q = V.piece("snPetal", look.tint), ring = ring, a = (i + ring * 0.5) / 13 * 2 * pi, ph = rand() * 6, len = 0.94 + rand() * 0.12 } end
	end
	T.disc, T.collar = V.piece("snDisc", look.tint), V.piece("ftCollar", look.leaf)
	T.stem = V.vine({ n = o.links or 10, r = o.stem, tip = 0.78, look = look.vine, bare = true, thorns = 0 })
	for i = 1, o.rosette or 0 do T.leaves[#T.leaves + 1] = { q = V.piece("ftLeaf", look.leaf), at = 0, a = i / o.rosette * 2 * pi + rand() * 0.4, len = (o.leaf or s) * (0.85 + rand() * 0.3), ph = rand() * 6 } end
	for i = 1, o.arms or 0 do T.leaves[#T.leaves + 1] = { q = V.piece("ftLeaf", look.leaf), at = 0.36 + 0.16 * (i % 2), a = (i - 0.5) * pi + 0.35 * (i % 2), len = (o.leaf or s) * 0.95, ph = i * 2 } end
	for i = 1, o.legs or 0 do T.legs[i] = { a = (i - 0.5) / o.legs * 2 * pi, v = V.vine({ n = 6, r = s * 0.13, tip = 0.42, look = look.vine, thorns = 0 }) } end
	T.eye = FX.part(0.1, V3(0, -400, 0), look.white, true, Enum.PartType.Ball)
	return T
end
-- base: the ground it stands on. head: the middle of the seed head, looks along -Z.
-- o: open (0 a bud, 1 wide open), size (of the head), grow (of the stem), turn (of the petals), heat (0 to 1), shake, lift (stem starts that high), droop
function Flower:draw(base, head, o)
	if self.dead then return end
	local look, t = self.look, os.clock()
	local s, open, heat, turn, shake = self.s * (o.size or 1), o.open or 1, o.heat or 0, o.turn or 0, o.shake or 0
	for _, w in ipairs(self.petals) do
		local first = w.ring == 1
		local k = clamp(open * 1.2 - (first and 0 or 0.2), 0, 1.12)
		local lean = -(1 - k) * 1.45 - (first and 0 or 0.2) + sin(t * 2.3 + w.ph) * 0.035 + (shake > 0 and sin(t * 53 + w.ph * 5) * shake or 0)
		local L = s * (first and 1 or 0.8) * w.len
		V.put(w.q, head * C(0, 0, (first and 0.06 or -0.02) * s) * A(0, 0, w.a + turn * (first and 1 or -0.8)) * C(0, s * 0.42, 0) * A(lean, 0, 0), V3(L * 1.05, L, L))
	end
	V.put(self.disc, head * C(0, 0, -0.02 * s) * A(-pi / 2, 0, 0) * A(0, -turn * 0.6, 0), s * 1.12)
	V.put(self.collar, head * C(0, 0, 0.5 * s) * A(-pi / 2, 0, 0), s * 1.05)
	local e = s * (0.12 + 0.62 * heat) * (heat > 0.01 and 1 or 0) + 0.05
	self.eye.Size = V3(e, e, e)
	self.eye.CFrame = head * C(0, 0, -0.2 * s)
	local p0, p3 = (base * C(0, o.lift or 0, 0)).Position, (head * C(0, 0, 0.54 * s)).Position
	local high = max(0.5, (p3 - p0).Magnitude)
	local p1, p2 = p0 + UP * high * 0.45, p3 - head.LookVector * high * 0.24 - UP * high * 0.16
	local grow = o.grow or 1
	self.stem:draw(function(u) return curve(p0, p1, p2, p3, u) end, max(0.02, min(1, grow)))
	for _, l in ipairs(self.leaves) do
		local g = clamp((grow - l.at * 0.8) * 3, 0.01, 1)
		local at = l.at == 0 and p0 or curve(p0, p1, p2, p3, l.at)
		V.put(l.q, C(at) * base.Rotation * A(0, l.a, 0) * C(0, 0.1, self.stem.r * 0.5) * A(rad(l.at == 0 and -20 or -34) + (o.droop or 0) * 0.9 + sin(t * 1.9 + l.ph) * 0.09, 0, 0), l.len * FX.back(g))
	end
	local step = math.floor(heat * 10 + 0.5) / 10
	if step ~= self.was then -- glows from the inside out
		self.was = step
		for _, w in ipairs(self.petals) do
			w.q.p.Color = look.tint:Lerp(look.gold:Lerp(look.hot, w.ring == 1 and 0.55 or 0.1), step * 0.75)
			w.q.p.Material = w.ring == 2 and step >= 0.7 and Enum.Material.Neon or Enum.Material.SmoothPlastic
		end
		self.eye.Color = look.gold:Lerp(look.white, step)
	end
end
function Flower:kill(power) -- power: the petals sail away, otherwise it is simply gone
	if self.dead then return end
	self.dead = true
	if power then shed(self.petals, power) else for _, w in ipairs(self.petals) do V.drop(w.q) end end
	V.drop(self.disc) V.drop(self.collar) self.eye:Destroy()
	self.stem:kill()
	for _, l in ipairs(self.leaves) do V.drop(l.q) end
	for _, l in ipairs(self.legs) do l.v:kill() end
end

------------------------------------------------------------ the beam: a white core in a glowing mantle, petals and rings running along it
local Beam = {}
Beam.__index = Beam
local RINGS, FLOCK = 6, 9
local function newBeam(look)
	local B = setmetatable({ look = look, rings = {}, flock = {}, rays = {}, kick = 0 }, Beam)
	B.core = FX.part(0.1, V3(0, -400, 0), look.white, true, Enum.PartType.Cylinder)
	B.mantle = FX.part(0.1, V3(0, -400, 0), look.gold, true, Enum.PartType.Cylinder, 0.5)
	B.halo = FX.beam(Vector3.zero, UP, "ribbon", { look.gold, look.hot }, 1, 1, { glow = 2.4, fade = 0.35 })
	B.flow = FX.beam(Vector3.zero, UP, "rush", { look.white, look.gold }, 1, 1, { glow = 3, fade = 0.45 })
	B.flow.beam.TextureMode, B.flow.beam.TextureLength, B.flow.beam.TextureSpeed = Enum.TextureMode.Wrap, 26, 2.4
	for i = 1, RINGS do
		B.rings[i] = V.piece("snRing", look.ring)
		B.rings[i].p.Material = Enum.Material.Neon
		B.rings[i].p.Transparency = 0.3
	end
	for i = 1, FLOCK do B.flock[i] = V.piece("snPetal", look.tint) end
	-- where it hits
	for i = 1, 7 do
		B.rays[i] = { q = V.piece("snRay", look.white), a = A(rand() * 6, rand() * 6, 0), at = 0 }
		B.rays[i].q.p.Material = Enum.Material.Neon
	end
	B.star, B.blot = halo("flare", look.glow, 4, 1), halo("glow", look.hot, 5, 0.5)
	B.spot = FX.anchor(V3(0, -400, 0))
	B.sparks = FX.emitter(B.spot, { tex = "streak", color = { look.white, look.hot }, size = { 0.9, 0 }, life = { 0.25, 0.5 }, speed = { 12, 34 }, spread = 70, accel = V3(0, -50, 0), drag = 1, orient = "VelocityParallel", rate = 1, glow = 4 })
	B.smoke = FX.emitter(B.spot, { tex = "smoke", color = { look.hot, rgb(90, 74, 66) }, size = { { 0, 0.6 }, { 1, 3.4 } }, fade = { { 0, 0.5 }, { 0.6, 0.75 }, { 1, 1 } }, life = { 0.5, 1 }, speed = { 2, 6 }, spread = 40, accel = V3(0, 7, 0), spin = { -50, 50 }, rate = 1, add = 0.3, lit = 0.6, glow = 1.6 })
	B.light = Instance.new("PointLight")
	B.light.Color, B.light.Range, B.light.Shadows, B.light.Brightness = look.glow, 16, false, 0
	B.light.Parent = B.spot
	B.hum, B.burn = nil, loop("burn", B.spot, 0, 0.8, 110)
	return B
end
function Beam:draw(from, to, heat, dt, struck, mine) -- struck: there is somebody in it. mine: seen from right behind it (0) or above it (1), so it must not cover the target
	if self.dead then return end
	local look, t = self.look, os.clock()
	local len = max(0.5, (to - from).Magnitude)
	local dir = (to - from).Magnitude > 0.01 and (to - from).Unit or UP
	local cf = CFrame.lookAt(from, from + dir)
	self.kick = max(0, self.kick - dt * 3.2)
	local w = (0.2 + 0.85 * heat ^ 1.3 + self.kick * 0.7) * (mine and 0.62 or 1) * (1 + 0.1 * sin(t * 47) + 0.06 * sin(t * 31))
	self.core.Size = V3(len, w, w)
	self.core.CFrame = cf * C(0, 0, -len / 2) * A(0, pi / 2, 0)
	local m = w * (2 + 0.25 * sin(t * 23)) + 0.12
	self.mantle.Size = V3(len, m, m)
	self.mantle.CFrame = self.core.CFrame
	self.mantle.Color = look.gold:Lerp(look.hot, FX.smooth(heat))
	self.mantle.Transparency = 0.66 - 0.22 * heat
	for _, b in ipairs({ self.halo, self.flow }) do
		b.a.CFrame, b.b.CFrame = C(from), C(to)
		local wide = b == self.halo and w * 6 + 0.8 or w * 3.4 + 0.3
		b.beam.Width0, b.beam.Width1 = mine and wide * (0.55 - 0.35 * mine) or wide, wide
	end
	local gap = min(13, len / RINGS)
	self.run = ((self.run or 0) + dt * (34 + 90 * heat)) % (gap * RINGS)
	local far = (from - workspace.CurrentCamera.CFrame.Position).Magnitude > 260
	for i, q in ipairs(self.rings) do
		local d = (i * gap + self.run) % (gap * RINGS) -- the ones near the flower are the ones you see best
		local s = (w * 1.35 + 0.35) * (1 - (mine or 0)) * min(1, d / (mine and 44 or 3), (len - d) / 3) * FX.smooth((heat - 0.12) / 0.3)
		V.put(q, s > 0.05 and not far and cf * C(0, 0, -d) * A(pi / 2, 0, 0) * A(0, t * 5 + i, 0) or AWAY, max(0.05, s))
	end
	local gap2 = min(9, len / FLOCK)
	for i, q in ipairs(self.flock) do -- petals carried along in a spiral
		local d = (i * gap2 + self.run * 1.3) % (gap2 * FLOCK)
		local a = d * 0.42 + i * 2.4 + t * 3
		local r = w * 1.25 + 0.55
		local s = (0.75 + 0.7 * heat) * (1 - 0.6 * (mine or 0)) * min(1, d / (mine and 14 or 4), (len - d) / 3)
		V.put(q, s > 0.05 and not far and cf * C(0, 0, -d) * A(0, 0, a) * C(0, r, 0) * A(-pi / 2 - 0.35, 0, 0) or AWAY, max(0.05, s))
	end
	-- the far end
	self.spot.CFrame = CFrame.lookAt(to, to - dir) * A(-pi / 2, 0, 0)
	self.star.set(to, (2.2 + 3.6 * heat + self.kick * 4) * (1 + 0.2 * sin(t * 37)), struck and 0.05 or 0.35, t * 70)
	self.blot.set(to, 3 + 5 * heat, struck and 0.4 or 0.6)
	self.sparks.Rate, self.smoke.Rate = (struck and 26 or 10) + 60 * heat, 3 + 9 * heat
	self.light.Brightness, self.light.Range = 0.4 + 0.9 * heat, 9 + 9 * heat
	for i, r in ipairs(self.rays) do
		if t > r.at then r.at, r.a, r.len = t + 0.05 + rand() * 0.07, A(rand() * 6, rand() * 6, 0), 0.5 + rand() end
		local s = struck and (0.6 + 2.4 * heat) * r.len or 0.05
		V.put(r.q, C(to) * r.a, V3(s * 0.9 + 0.05, s, s * 0.9 + 0.05))
	end
	self.burn.Volume, self.burn.PlaybackSpeed = (struck and 0.18 or 0.07) + 0.4 * heat, 0.75 + 0.35 * heat
end
function Beam:kill()
	if self.dead then return end
	self.dead = true
	self.core:Destroy() self.mantle:Destroy()
	self.halo.kill() self.flow.kill() self.star.kill() self.blot.kill()
	for _, q in ipairs(self.rings) do V.drop(q) end
	shed((function() local l = {} for i, q in ipairs(self.flock) do l[i] = { q = q } end return l end)(), 3)
	for _, r in ipairs(self.rays) do V.drop(r.q) end
	hush(self.burn, 0.25)
	FX.stopEmit(self.spot, 1.2)
	self.light:Destroy()
end

------------------------------------------------------------ 1. THE SUN TOWER
local PETAL = 2.7 -- length of its petals
local live = {} -- [body] = state: a tower or a shining sunflower
local function footOf(S)
	if S.still then
		if (S.root.Position - S.stillAt).Magnitude > 1 then S.stillAt, S.still = S.root.Position, V.ground(S.root.Position, 2, 12) or S.root.Position - UP * 3 end -- a shadow clone changes places with its hero
		return S.still
	end
	local r, h = S.root, S.hum
	return r.Position - UP * (r.Size.Y / 2 + (h and h.RigType == Enum.HumanoidRigType.R15 and h.HipHeight or 2))
end

-- the crosshair: a ring of petals that light up one after the other while the beam heats up
local function newSight()
	local box = Instance.new("Frame")
	box.Name, box.BackgroundTransparency, box.Size, box.ZIndex = "SunSight", 1, UDim2.new(), 20
	box.Parent = FX.gui
	local function pill(w, h, z)
		local f, line = Instance.new("Frame"), Instance.new("UIStroke")
		f.AnchorPoint, f.Size, f.BorderSizePixel, f.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromOffset(w, h), 0, z
		UI.addCorner(f, 20)
		line.Color, line.Thickness, line.Parent = rgb(44, 24, 6), 2.4, f
		f.Parent = box
		return f, line
	end
	local Z = { box = box, petals = {}, lit = 0 }
	for i = 1, 12 do
		local f, line = pill(10, 21, 21)
		Z.petals[i] = { f = f, line = line, a = (i - 1) / 12 * 2 * pi, pop = 0 }
	end
	Z.dot = pill(6, 6, 22)
	Z.dot.BackgroundColor3 = rgb(255, 250, 226)
	local function words(size, y)
		local l, line = Instance.new("TextLabel"), Instance.new("UIStroke")
		l.BackgroundTransparency, l.AnchorPoint, l.Size, l.ZIndex, l.Font, l.TextSize, l.Text = 1, Vector2.new(0.5, 0), UDim2.fromOffset(320, size + 6), 22, UI.FontDisplay, size, ""
		line.Color, line.Thickness, line.Parent = rgb(44, 24, 6), 3, l
		l.Parent = box
		return l, line
	end
	Z.word, Z.wordLine = words(24)
	Z.far, Z.farLine = words(17)
	Z.veil = FX.overlay("veil", rgb(48, 22, 0), 1, 3)
	function Z.set(at, ring, heat, word, color, far, show, dt)
		local n = math.floor(heat * 12 + 0.02)
		if n > Z.lit then for i = Z.lit + 1, n do if Z.petals[i] then Z.petals[i].pop = 1 end end end
		Z.lit = n
		local r, t = ring + 17, os.clock()
		for i, p in ipairs(Z.petals) do
			p.pop = max(0, p.pop - dt * 5)
			local on = i <= n
			local big = (on and 1.12 or 0.86) + 0.6 * p.pop + (heat > 0.97 and 0.12 * sin(t * 26 + i) or 0)
			p.f.Size = UDim2.fromOffset(10 * big, 21 * big)
			p.f.Position = UDim2.fromOffset(at.X + sin(p.a) * (r + 5 * p.pop), at.Y - cos(p.a) * (r + 5 * p.pop))
			p.f.Rotation = math.deg(p.a)
			p.f.BackgroundColor3 = on and rgb(255, 222, 74):Lerp(rgb(255, 92, 30), heat * (i / 12)):Lerp(rgb(255, 255, 255), p.pop * 0.8) or rgb(70, 48, 22)
			p.f.BackgroundTransparency = 1 - show * (on and 1 or 0.5)
			p.line.Transparency = 1 - show * (on and 1 or 0.6)
		end
		local vp = workspace.CurrentCamera.ViewportSize
		Z.dot.Position = UDim2.fromOffset(vp.X / 2, vp.Y / 2)
		Z.dot.BackgroundTransparency = 1 - show
		Z.word.Text, Z.word.TextColor3, Z.far.Text, Z.far.TextColor3 = word, color, far, rgb(255, 244, 214)
		Z.word.Position, Z.far.Position = UDim2.fromOffset(at.X, at.Y + r + 18), UDim2.fromOffset(at.X, at.Y + r + (word ~= "" and 46 or 18))
		for _, l in ipairs({ { Z.word, Z.wordLine }, { Z.far, Z.farLine } }) do l[1].TextTransparency, l[2].Transparency = 1 - show, 1 - show end
		Z.veil.ImageTransparency = 1 - 0.55 * show
	end
	function Z.kill() box:Destroy() Z.veil:Destroy() end
	return Z
end

-- looking through it: over the flower's shoulder, closer the further away the target is. You turn the flower's head, and the middle of the screen is
-- what the flower itself can hit; if something hides that from the shoulder, the camera slides forward above the beam.
-- The own camera goes on underneath and is where it was afterwards
local scope
local function shutScope() -- at once
	local Z = scope
	if not Z then return end
	scope = nil
	if FX.cam == Z.view then FX.cam = nil end
	UIS.MouseDeltaSensitivity, UIS.MouseBehavior = Z.sens, Enum.MouseBehavior.Default
	lp:SetAttribute("Scoped", nil)
	Z.sight.kill()
end
local function closeScope()
	if scope then scope.to = 0 end
	if scope and FX.cam ~= scope.view then shutScope() end -- a boss film has taken over the camera
end
local function openScope(S)
	if scope or FX.cam then return end
	local Z = { k = 0, to = 1, fov = 44, depth = 120, inv = 1 / 60, tight = 0, tightTill = 0, scanAt = 0, sendAt = 0, last = os.clock(), sight = newSight(), sens = UIS.MouseDeltaSensitivity, ringAt = nil, ring = 30 }
	scope = Z
	lp:SetAttribute("Scoped", true)
	local char = S.char
	local eyes = workspace.CurrentCamera
	local p, _, body = mouse.aim(char) -- you already look at what the mouse pointed at
	local first = (body and rootOf(body) and rootOf(body).Position or p) - Rules.muzzle(S.root)
	if first.Magnitude > 12 then
		eyes.CFrame = CFrame.lookAt(eyes.CFrame.Position, eyes.CFrame.Position + first)
		S.aim, S.want = first.Unit, first.Unit
	end
	local function cam(real, fov)
		local now = os.clock()
		local dt = min(0.1, now - Z.last)
		Z.last = now
		Z.k = clamp(Z.k + (Z.to == 1 and dt / 0.4 or -dt / 0.3), 0, 1)
		if Z.k <= 0 and Z.to == 0 then
			shutScope()
			return real, fov
		end
		if Z.to == 1 and UIS.MouseEnabled then UIS.MouseBehavior = Enum.MouseBehavior.LockCenter end
		local show = FX.smooth(Z.k)
		local over = S.gone and Z.over or Rules.muzzle(S.root)
		Z.over = over
		local look = real.LookVector
		Z.inv += (1 / clamp(Z.depth, 14, 400) - Z.inv) * ease(0, 9, dt)
		local point = over + look / Z.inv
		local way = real:VectorToWorldSpace(V3(3.1, 5, 9))
		if now > (Z.wallAt or 0) then
			Z.wallAt = now + 0.1
			local hit = Path.cast(over, way * 1.05, { char }) -- something behind the flower
			Z.near = hit and max(0.2, (hit.Position - over).Magnitude / way.Magnitude - 0.1) or 1
			local back = over + way * Z.near
			if Path.cast(back, (point - back) * 0.95, { char }) then Z.tightTill = now + 0.9 end -- something in front of it
		end
		Z.pull = (Z.pull or 1) + ((Z.near or 1) - (Z.pull or 1)) * ease(0, 12, dt)
		Z.tight += ((now < Z.tightTill and 1 or 0) - Z.tight) * ease(0, 8, dt)
		local eye = over + (way * Z.pull):Lerp(real:VectorToWorldSpace(V3(0.8, 1.8, -3.4)), Z.tight)
		local cf = real:Lerp(CFrame.lookAt(eye, point, real.UpVector), show)
		local target = S.target
		local troot = target and rootOf(target)
		local d = troot and (troot.Position - S.root.Position).Magnitude
		local goal = 42
		if d then goal = 42 - 18 * FX.smooth((d - 40) / 130) - 2 * S.heat end
		Z.fov += (goal - Z.fov) * ease(0, 2.4, dt)
		local f = fov + (Z.fov - fov) * show
		UIS.MouseDeltaSensitivity = Z.sens * (1 + (math.tan(rad(f / 2)) / math.tan(rad(35)) - 1) * show)
		if Z.to == 1 and not S.gone then
			if now > Z.scanAt then -- how far away is what you look at?
				Z.scanAt = now + 0.08
				local best, least, at
				for _, e in ipairs(Targets.getAll(char, true)) do
					local v = e.root.Position - over
					local far = v.Magnitude
					if far < Rules.RANGE + 20 and v:Dot(look) > 3 then
						local off = math.acos(clamp(v.Unit:Dot(look), -1, 1)) - math.atan(max(e.root.Size.X, e.root.Size.Y) * 0.6 / far)
						if e.model == target then off -= rad(0.8) end
						if off < Rules.cone(far) * 1.7 and (not least or off < least) then best, least, at = v:Dot(look), off, v end
					end
				end
				if not best or Path.cast(over, at, { char }) then
					local hit = Path.cast(over, look * 400, { char })
					best = hit and (hit.Position - over).Magnitude or 400
				end
				Z.depth = best
			end
			S.want = look
			S.aim = turnTo(S.aim, look, Rules.TURN * dt)
			if S.send and now > Z.sendAt then
				Z.sendAt = now + 0.05
				S.send(S.aim)
			end
		end
		-- the ring sits where the flower really looks, and holds on to what it has caught
		local vp = workspace.CurrentCamera.ViewportSize
		local px = vp.Y / 2 / math.tan(rad(f / 2))
		local function onScreen(p)
			local r = cf:PointToObjectSpace(p)
			local z = max(1, -r.Z)
			return Vector2.new(vp.X / 2 + r.X / z * px, vp.Y / 2 - r.Y / z * px)
		end
		local at = onScreen(troot and troot.Position or over + S.aim * Z.depth)
		Z.ringAt = Z.ringAt and Z.ringAt:Lerp(at, ease(0, 26, dt)) or at
		Z.ring += (math.tan(Rules.cone(d or Z.depth)) * px - Z.ring) * ease(0, 10, dt)
		local word, color = "", rgb(255, 230, 110)
		if S.t < Rules.GROW then word = "" elseif d then
			if Rules.focusRate(d) * Rules.FOCUS < 0.3 then word, color = "TOO CLOSE", rgb(255, 104, 92)
			elseif S.heat > 0.97 then word, color = "MELTING!", rgb(255, 150, 50):Lerp(rgb(255, 255, 220), 0.5 + 0.5 * sin(now * 20))
			else word = "FOCUSING" end
		end
		Z.sight.set(Z.ringAt, Z.ring, S.heat, word, color, d and string.format("%d", d) or "", show, dt)
		return cf, f
	end
	FX.cam = function(real, fov)
		local ok, cf, f = pcall(cam, real, fov)
		if ok then return cf, f end
		warn("SunMoves: " .. tostring(cf))
		shutScope()
		return real, fov
	end
	Z.view = FX.cam
end

local function unmark(S)
	if S.mark then S.mark:Destroy() S.mark = nil end
	if S.scorch then S.scorch:Destroy() S.scorch = nil end
end
local function drop(S)
	if live[S.char] == S then live[S.char] = nil end
	if S.gone then return end
	S.gone = true
	if S.job then S.job.stop = true end
	if S.flower then S.flower:kill() end
	if S.beam then S.beam:kill() end
	unmark(S)
	hush(S.hush, 0.2)
	for _, h in ipairs(S.halos or {}) do h.kill() end
	for _, r in ipairs(S.rays or {}) do V.drop(r.q) end
	if S.lamp then S.lamp:Destroy() end
	plant.show(S.char)
	if S.mine then
		closeScope()
		if S.stepped then plant.camBack() end
	end
end
local function comeBack(S) -- the hero jumps out of what is left
	local g = footOf(S)
	if S.char.Parent and (not S.hum or S.hum.Health > 0) and S.char:FindFirstChild("UpperTorso") then V.pose(S.char, plant.POP) end
	V.leaves(g + UP * 2, 9, { look = S.look.vine, power = 18, up = 0.5 })
	sound("rustle", g + UP * 2, 0.8, 1, 1)
	drop(S)
end

local function hitPoint(root, from) -- on the side of the body that faces the beam
	local v = root.Position - from
	return root.Position - v.Unit * min(v.Magnitude * 0.5, max(root.Size.X, root.Size.Z) * 0.4)
end
local function stepTower(S, dt)
	S.t += dt
	local t, look, Fl = S.t, S.look, S.flower
	if not S.char.Parent or not S.root.Parent then drop(S) return end
	local g = footOf(S)
	if not S.mine or not scope then S.aim = S.aim:Lerp(S.want, ease(0, 13, dt)).Unit end
	if S.mine and scope and FX.cam ~= scope.view then shutScope() end
	S.heat += clamp(S.heatTo - S.heat, -1.4 * dt, 0.9 * dt) -- the server says how hot it is, about twelve times a second
	local heat = S.heat
	local rise = FX.back(clamp(t / 0.42, 0, 1))
	local size, open, droop, sink = FX.back(clamp((t - 0.16) / 0.3, 0.01, 1)), 0, 0, 0
	local target = S.target
	local troot = target and rootOf(target)

	open = t < 0.3 and 0 or 0.3 + 0.24 * FX.smooth((t - 0.3) / 0.3) + 0.44 * FX.smooth(heat * 1.1) -- a funnel at first, wide open when it is hot
	S.turn += dt * (0.5 + 7 * heat * heat)
	local top = g + UP * ((Rules.muzzle(S.root).Y - g.Y) * rise)
	local aim = S.aim
	if t < 0.4 then aim = (UP * 1.4):Lerp(S.aim, FX.smooth((t - 0.12) / 0.28)).Unit end
	if S.ending then
		S.ending += dt
		local k = min(1, S.ending / 0.42)
		droop = FX.smooth(k * 1.6)
		aim = (aim - UP * 1.6 * droop).Unit
		top = g + UP * ((Rules.muzzle(S.root).Y - g.Y) * (1 - 0.82 * FX.inn(k)))
		open, size = open * (1 - k), 1 - 0.5 * k
		if k >= 1 then comeBack(S) return end
	end
	S.recoil = max(0, (S.recoil or 0) - dt * 3)
	local jitter = heat * heat * 0.09
	local head = top + V3(sin(t * 1.3) * 0.16, sin(t * 1.9) * 0.1, cos(t * 1.1) * 0.16) - S.aim * (0.5 * heat + 0.9 * S.recoil) * (S.ending and 0 or 1) + V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * jitter
	local hcf = CFrame.lookAt(head, head + aim, math.abs(aim.Y) > 0.97 and V3(0, 0, 1) or UP)
	S.head = hcf
	Fl:draw(CFrame.lookAt(g, g + flat(S.aim)), hcf, { open = open, size = size, grow = min(1, rise * 1.02), turn = S.turn, heat = S.ending and 0 or max(heat, S.beam and 0.08 or 0), shake = heat > 0.6 and (heat - 0.6) * 0.12 or 0, droop = droop })

	-- the beam
	if t >= Rules.GROW and not S.ending then
		if not S.beam then
			S.beam = newBeam(look)
			S.hush = loop("hum", Fl.eye, 0, 0.8, 260)
			S.beam.kick = 0.7
			S.recoil = 0.6
			if not S.mine then ringOut(head + S.aim * 1.6, S.aim, look, 1, 4.5, 0.35) end
			sound("boom2", head, 0.35, 1.25) sound("pass", head, 0.5, 0.8)
		end
		local from = (hcf * C(0, 0, -0.34 * PETAL)).Position
		local to
		if troot and target:FindFirstChildOfClass("Humanoid") then
			to = hitPoint(troot, from)
			S.far = (to - from).Magnitude
		else
			if t > (S.castAt or 0) then
				S.castAt = t + 0.05
				local hit = Path.cast(from, S.aim * Rules.RANGE, { S.char })
				S.far = hit and (hit.Position - from).Magnitude or Rules.RANGE
			end
			to = from + S.aim * S.far
		end
		if S.end0 and troot then S.end0 = S.end0:Lerp(to, ease(0, 22, dt)) to = S.end0 else S.end0 = to end -- slides over to a new target
		local reach = min(1, (t - Rules.GROW) / 0.12)
		S.beam:draw(from, from:Lerp(to, reach), heat, dt, troot ~= nil, S.mine and scope and scope.tight or nil)
		S.hush.Volume, S.hush.PlaybackSpeed = 0.22 + 0.5 * heat, 0.72 + 0.5 * heat * heat
		for i, step in ipairs({ 0.34, 0.67, 0.98 }) do -- three times it jumps to a higher gear
			if heat >= step and (S.gear or 0) < i then
				S.gear = i
				S.beam.kick, S.recoil = 0.5 + 0.35 * i, 0.4 + 0.25 * i
				if not S.mine then ringOut(head + S.aim * 1.8, S.aim, look, 1.5, 5 + 2 * i, 0.4) end
				ringOut(to, -S.aim, look, 0.6, 2.5 + 1.6 * i, 0.35, i == 3 and look.white or nil)
				FX.flare(to, look.glow, 5 + 4 * i, 0.3)
				sound("boom2", head, 0.3 + 0.15 * i, 0.95 + 0.12 * i)
				if i == 3 then sound("boom2", to, 0.7, 0.7) FX.shake(0.4, to) end
				if S.mine then FX.shake(0.2 + 0.14 * i) end
			elseif heat < step - 0.12 and (S.gear or 0) >= i then
				S.gear = i - 1
			end
		end
		-- the target glows from the heat and drips
		if target ~= S.marked then
			unmark(S)
			S.marked = target
			if troot then
				local h = Instance.new("Highlight")
				h.Name, h.FillColor, h.OutlineColor, h.FillTransparency, h.OutlineTransparency, h.DepthMode = "SunHeat", look.hot, look.white, 1, 1, Enum.HighlightDepthMode.Occluded
				h.Adornee = target
				h.Parent = FX.folder
				S.mark = h
				if target == lp.Character then S.scorch = FX.overlay("veil", look.hot, 1, 4) end
			end
		end
		if S.mark then
			local beat = 0.5 + 0.5 * sin(t * (6 + 16 * heat))
			S.mark.FillColor = look.hot:Lerp(look.white, heat * heat * 0.6 * beat)
			S.mark.FillTransparency = 0.94 - 0.6 * heat - 0.1 * beat * heat
			S.mark.OutlineTransparency = 0.9 - 0.7 * heat
			if S.scorch then S.scorch.ImageTransparency = 0.75 - 0.6 * heat - 0.12 * beat if heat > 0.5 then FX.shake(0.12 + 0.2 * heat) end end
			if t > (S.dripAt or 0) and heat > 0.3 then
				S.dripAt = t + 0.16 - 0.1 * heat
				plant.drops(to, look.gold:Lerp(look.hot, rand()), 1 + math.floor(heat * 2), 0.3 + 0.25 * heat, 14 + 10 * heat)
			end
		end
	elseif S.beam then
		S.beam:kill()
		S.beam = nil
		unmark(S)
		hush(S.hush, 0.3)
		S.hush = nil
	end
end

-- somebody becomes a tower. o: mine (your own, with the crosshair), send (tells the server where you look)
function M.tower(char, shadow, aim, o)
	o = o or {}
	if live[char] then
		if char == lp.Character and not o.mine and not live[char].ending then return end -- already there
		drop(live[char])
	end
	local root = rootOf(char)
	if not root then return end
	local look = lookOf(shadow)
	local dir = aim or root.CFrame.LookVector
	local S = { kind = "tower", char = char, root = root, hum = char:FindFirstChildOfClass("Humanoid"), look = look, mine = o.mine, send = o.send, t = 0, aim = dir, want = dir, heat = 0, heatTo = 0, turn = 0, far = 60 }
	if shadow then S.stillAt, S.still = root.Position, V.ground(root.Position, 2, 12) or root.Position - UP * 3 end
	live[char] = S
	S.flower = newFlower(look, PETAL, { links = 12, stem = 0.62, rosette = 6, arms = 2, leaf = 3.4 })
	plant.hide(char)
	local g = footOf(S)
	V.dirt(g, 2, 10)
	bits.mound(g - UP * 0.15, 2, Rules.GROW + 1.4, look.vine)
	bits.wave(g, look.glow, 2, 12, 0.4)
	V.leaves(g + UP * 2, 10, { look = look.vine, power = 24, up = 0.6 })
	sound("dirt", g + UP, 0.8, 0.95) sound("creak2", g + UP, 0.45, 0.9) sound("rustle", g + UP * 5, 0.9, 1, 0.8)
	if S.mine then openScope(S) FX.shake(0.35) end
	S.job = FX.run(60, function(_, _, dt) stepTower(S, dt) end, function() drop(S) end)
	return S
end
function M.aim(char, dir, heat, target) -- from the server, about twelve times a second
	local S = live[char]
	if not S or S.kind ~= "tower" or S.ending then return end
	if not S.mine then S.want = dir end
	S.heatTo, S.target = heat, target
end
function M.fall(char)
	local S = live[char]
	if not S or S.kind ~= "tower" or S.ending then return end
	if S.hum and S.hum.Health <= 0 then S.flower:kill(8) drop(S) return end
	S.ending = 0
	if S.mine then closeScope() end
	local head = S.head and S.head.Position or S.root.Position + UP * Rules.HEAD
	scatter(head, S.look, 9, 1.7, 15)
	sound("creak", head, 0.45, 0.95) sound("mush", head, 0.4, 0.7)
end
function M.melt(char, model) -- the beam has finished somebody off
	local root = model and rootOf(model)
	local S = live[char]
	if not root then return end
	local look = S and S.look or Sun
	local p = root.Position
	FX.flare(p, look.glow, 16, 0.4)
	FX.light(p, look.glow, 24, 2, 0.5)
	ringOut(p, UP, look, 1, 9, 0.5, look.white)
	bits.wave(p - UP * 2.6, look.glow, 2, 18, 0.5)
	scatter(p, look, 9, 1.3, 26)
	V.fling("snSeed", look.tint, p, 8, { size = 0.6, power = 28, life = 0.9, up = 0.6 })
	plant.drops(p, look.hot, 9, 0.6, 26)
	plant.shout("MELTED!", p, 3.5, look, 230)
	sound("boom2", p, 0.9, 0.85) sound("splat", p, 0.6, 0.7)
	FX.shake(0.5, p)
	if S and S.mine then FX.shake(0.3) end
end

------------------------------------------------------------ 2. THE PETAL SLASH
local turning = {} -- [body] = state
local INNER = 1.5 -- where the petals start
function M.spin(char, start, shadow, o)
	o = o or {}
	local own = char == lp.Character
	if own and not o.mine and turning[char] and turning[char].t < 1.2 then return end -- already turning
	local root = rootOf(char)
	if not root then return end
	local look = lookOf(shadow)
	local S = { t = 0, gold = {}, over = {}, look = look }
	turning[char] = S
	local L = (Rules.SPIN_RADIUS - INNER) / 1.05
	local list = {}
	for i = 0, 11 do -- every fourth one is special
		local special = i % 4 == 0
		local w = { q = V.piece(special and "snBlade" or "snPetal", look.tint), a = Rules.SPIN_LEAD + i / 12 * 2 * pi, len = special and L or L * (0.86 + (i % 2) * 0.05), special = special, ph = rand() * 6, flash = 0 }
		list[#list + 1] = w
		if special then
			S.gold[i / 4 + 1] = w
			local a0, a1 = Instance.new("Attachment", w.q.p), Instance.new("Attachment", w.q.p)
			a0.Position, a1.Position = V3(-0.08 * L, 0.45 * L, 0), V3(0, -0.12 * L, 0)
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1, trail.Lifetime, trail.MinLength, trail.FaceCamera = a0, a1, 0.2, 0.05, false
			trail.Color, trail.Transparency, trail.LightEmission, trail.LightInfluence = FX.cseq({ look.white, look.gold, look.hot }), FX.seq({ { 0, 0.25 }, { 0.5, 0.6 }, { 1, 1 } }), 0.7, 0
			trail.Enabled = false
			trail.Parent = w.q.p
			w.trail = trail
		end
	end
	for i = 1, 12 do list[#list + 1] = { q = V.piece("snPetal", look.tint), a = (i + 0.5) / 12 * 2 * pi, len = L * 0.5, low = true, ph = rand() * 6 } end
	local disc = V.piece("snDisc", look.tint)
	local eyes = own and firstPerson() -- nothing may stand up in front of the eyes
	if char:FindFirstChild("UpperTorso") and not (live[char] and not live[char].ending) then
		V.pose(char, TWIRL, function(name, c, t)
			if name == "Root" then return c * A(0, -4 * pi * FX.smooth((t - Rules.SPIN_OPEN * 0.6) / (Rules.SPIN_TIME + 0.1)), 0) end
		end)
	end
	local function level() return root.Position - UP * (eyes and 2 or 0.7) end
	bits.wave(root.Position - UP * 2.7, look.glow, 3, 21, 0.4)
	V.leaves(root.Position - UP * 1.5, 6, { look = look.vine, power = 24, up = 0.1 })
	sound("rustle", root, 0.8, 1.1, 0.5) sound("mush", root, 0.45, 1.05)
	local hiss = loop("spin", root, 0, 0.8, 120)
	local span = Rules.SPIN_OPEN + Rules.SPIN_TIME
	S.job = FX.run(span + 0.22, function(_, t)
		if not char.Parent or not root.Parent then S.job.stop = true return end
		S.t = t
		local out = FX.back(clamp(t / Rules.SPIN_OPEN, 0.02, 1))
		local turn = Rules.spinTurn(t) + (t > span and 0.75 * (1 - exp(-7 * (t - span))) or 0)
		local up = eyes and 0 or 1.25 * (1 - FX.smooth(t / Rules.SPIN_OPEN))
		local wob = A(sin(t * 7) * 0.05, 0, cos(t * 7) * 0.05)
		local mid = C(level()) * wob
		hiss.Volume = 0.35 * min(1, t / 0.2, (span + 0.2 - t) / 0.2)
		for _, w in ipairs(list) do
			local a = start + w.a - (w.low and turn * 0.55 or turn)
			w.flash = max(0, (w.flash or 0) - 0.06)
			local len = w.len * out * (1 + 0.1 * w.flash)
			local r0 = w.low and 1.2 or INNER
			local bank = w.low and 0.1 or 0.24 -- leaning into the turn like a sail
			local cf = mid * A(0, a, 0) * C(0, w.low and -0.25 or 0, -r0) * A(-pi / 2 + up + (w.low and 0.12 or -0.05) + sin(t * 9 + w.ph) * 0.03, 0, 0) * A(0, pi + bank, 0)
			V.put(w.q, cf, V3(len * (w.special and 1.05 or 0.92), len, len))
			if w.special then
				w.trail.Enabled = t > Rules.SPIN_OPEN * 0.8 and t < span + 0.05
				w.q.p.Material = w.flash > 0.25 and Enum.Material.Neon or Enum.Material.SmoothPlastic
			end
		end
		V.put(disc, mid * C(0, -0.35, 0) * A(0, -turn, 0), 3.6 * out)
		for i = 1, 3 do -- a dull whoosh for each special petal that comes by
			if t > Rules.SPIN_OPEN + (i - 1) * Rules.SPIN_TIME / 3 and plant.once(S.over, i) then sound("whoosh", root, 0.55, 0.72 + i * 0.07, 0.5) sound("pass", root, 0.3, 0.75 + i * 0.05, 0.5) end
		end
	end, function()
		if turning[char] == S then turning[char] = nil end
		hush(hiss, 0.1)
		V.drop(disc)
		for _, w in ipairs(list) do
			if w.trail then w.trail.Enabled = false end
			local d = w.q.p.CFrame.UpVector
			w.out = (d + V3(d.Z, 0, -d.X) * -0.8) * V3(1, 0.4, 1) -- thrown on in the direction they were going
		end
		shed(list, 9)
	end)
end
function M.petal(char, model, i) -- a special petal has cut somebody
	local S, root = turning[char], rootOf(model)
	if not root then return end
	local look = S and S.look or Sun
	local p = root.Position
	if S and S.gold[i] then S.gold[i].flash = 1 end
	local hero = rootOf(char)
	local side = hero and flat(p - hero.Position) or V3(1, 0, 0)
	FX.flare(p, look.glow, 7, 0.22)
	ringOut(p, side, look, 0.5, 3.6, 0.28)
	scatter(p, look, 3, 0.9, 18)
	plant.drops(p, look.hot, 3, 0.3, 18, side * 6)
	sound("knock", p, 0.45, 0.8 + i * 0.08) sound("squish", p, 0.4, 0.9 + rand() * 0.15)
	if char == lp.Character or model == lp.Character then FX.shake(0.24) end
	if model:FindFirstChild("UpperTorso") and not model:GetAttribute("IsBoss") then plant.flinch(model) end
end
function M.sip(char, model, got) -- what it took from them flies home and does you good
	local hero, root = rootOf(char), model and rootOf(model)
	if not hero then return end
	local from = root and root.Position or hero.Position + UP * 3
	for i = 1, 4 do
		local q = V.piece("snPetal", rgb(255, 255, 255))
		q.p.Material, q.p.Color = Enum.Material.Neon, i % 2 == 0 and Sun.gold or Sun.heal
		local bow = V3(rand() - 0.5, 0.5 + rand() * 0.7, rand() - 0.5) * 7
		FX.run(0.32 + i * 0.05, function(k)
			if not hero.Parent then return end
			local e = FX.smooth(k)
			local to = hero.Position
			local at = curve(from, from + bow, to + bow * 0.6, to, e)
			local on = curve(from, from + bow, to + bow * 0.6, to, min(1, e + 0.03))
			V.put(q, (on - at).Magnitude > 0.01 and CFrame.lookAt(at, on) * A(-pi / 2, k * 7, 0) or C(at), 1.1 * (1 - 0.6 * k) + 0.02)
		end, function() V.drop(q) end)
	end
	FX.after(0.4, function()
		if not hero.Parent then return end
		V.sparkle(hero.Position, { glow = Sun.heal }, 9, 0.7)
		FX.light(hero.Position, Sun.heal, 12, 2.5, 0.35)
		plant.shout("+" .. got, hero, 2.6 + rand() * 0.8, { bright = Sun.heal, ink = Sun.healInk }, 90, true)
		sound("mush", hero, 0.3, 1.15)
	end)
end

------------------------------------------------------------ 3. THE SHINING SUNFLOWER
local eyes = { k = 0 } -- how full of light your own eyes are
local glare = Instance.new("ColorCorrectionEffect")
glare.Name, glare.Enabled = "SunGlare", false
glare.Parent = Lighting
local function eyeGui()
	if eyes.white then return end
	local f = Instance.new("Frame")
	f.Name, f.Size, f.BackgroundColor3, f.BorderSizePixel, f.BackgroundTransparency, f.ZIndex = "SunGlare", UDim2.fromScale(1, 1), rgb(255, 252, 236), 0, 1, 46
	f.Parent = FX.gui
	eyes.white = f
	eyes.sun = FX.overlay("glow", rgb(255, 246, 206), 1, 45)
	eyes.ghost = Instance.new("ImageLabel") -- what stays in the eye afterwards
	eyes.ghost.BackgroundTransparency, eyes.ghost.AnchorPoint, eyes.ghost.Image, eyes.ghost.ImageColor3, eyes.ghost.ImageTransparency, eyes.ghost.ZIndex = 1, Vector2.new(0.5, 0.5), UI.Icons.plant_sunflower, rgb(96, 58, 170), 1, 47
	eyes.ghost.Parent = FX.gui
end
local function blind(S, at, size)
	eyes.blindAt, eyes.k = os.clock(), 1
	eyes.hold = (0.9 + 1.1 * clamp(1 - S.dist / Rules.SHINE_RANGE, 0, 1)) * Up.sp(game:GetService("Players"):GetPlayerByUserId(S.owner or 0), "sunflower_flash")
	eyes.ghostAt, eyes.ghostSize = at, size
	S.burnt = true
	sound("boom2", nil, 0.7, 0.6) sound("swell", nil, 0.35, 0.7, 1.4)
	if M.onBlind then M.onBlind(S.char) end
	if lp.Character then V.pose(lp.Character, DAZZLED, nil, true) end
end
RunService.RenderStepped:Connect(function(dt)
	local most, from
	local cam = workspace.CurrentCamera
	for _, S in pairs(live) do
		if S.kind == "shine" and S.shining and not S.burnt and S.owner ~= lp.UserId then
			local v = S.at - cam.CFrame.Position
			S.dist = v.Magnitude
			local angle = math.acos(clamp(v.Unit:Dot(cam.CFrame.LookVector), -1, 1))
			local rate = Rules.glare(angle, S.dist)
			local now = os.clock()
			if rate > 0 and now > (S.lookAt or 0) then
				S.lookAt = now + 0.1
				S.clear = Path.cast(cam.CFrame.Position, v, { S.char, lp.Character }) == nil
			end
			S.stare = clamp((S.stare or 0) + (rate > 0 and S.clear and rate or -1.3) * dt, 0, 1)
			if S.stare > (most or 0) then most, from = S.stare, S end
		end
	end
	if eyes.blindAt then
		local t = os.clock() - eyes.blindAt
		local k = t < eyes.hold and 0 or FX.smooth((t - eyes.hold) / 1.8)
		local ghost = FX.smooth((t - eyes.hold * 0.8) / 0.5) * (1 - FX.smooth((t - eyes.hold - 1.6) / 1.8))
		eyes.white.BackgroundTransparency = k
		glare.Enabled, glare.Brightness, glare.Contrast = true, 0.45 * (1 - k), 0
		eyes.sun.ImageTransparency = 1
		eyes.ghost.Position, eyes.ghost.Size = UDim2.fromOffset(eyes.ghostAt.X + sin(t * 1.4) * 14, eyes.ghostAt.Y + t * 9), UDim2.fromOffset(eyes.ghostSize, eyes.ghostSize)
		eyes.ghost.ImageTransparency = 1 - 0.34 * ghost
		if t > eyes.hold + 3.4 then
			eyes.blindAt, eyes.k = nil, 0
			eyes.ghost.ImageTransparency, glare.Enabled = 1, false
			eyes.white.BackgroundTransparency = 1
		elseif t > eyes.hold + 1 and lp.Character and not eyes.posed then
			eyes.posed = true
			V.pose(lp.Character, { dur = 0.3, keys = { { 0, {} }, { 0.3, REST } } })
		end
		return
	end
	eyes.posed = nil
	if not most and eyes.k <= 0.005 then
		if eyes.k > 0 then
			eyes.k, glare.Enabled = 0, false
			if eyes.white then eyes.white.BackgroundTransparency, eyes.sun.ImageTransparency = 1, 1 end
		end
		return
	end
	eyeGui()
	eyes.k += ((most or 0) - eyes.k) * ease(0, most and 20 or 5, dt)
	local k = eyes.k
	glare.Enabled, glare.Brightness, glare.Contrast = true, 0.4 * k ^ 1.6, 0.25 * k
	eyes.white.BackgroundTransparency = 1 - 0.72 * k ^ 2.4
	local vp = cam.ViewportSize
	if from then
		local p, on = cam:WorldToViewportPoint(from.at)
		if on then eyes.at = Vector2.new(p.X, p.Y) end
	end
	local at = eyes.at or vp / 2
	local size = vp.Y * (0.5 + 3 * k * k)
	eyes.sun.Position, eyes.sun.Size, eyes.sun.ImageTransparency = UDim2.fromOffset(at.X, at.Y), UDim2.fromOffset(size, size), 1 - 0.95 * k
	if most and most >= 1 then blind(from, at, clamp(vp.Y * 7 / max(8, from.dist), 60, vp.Y * 0.5)) end
end)

local BLOOM = 2.2 -- length of its petals
local function stepShine(S, dt)
	S.t += dt
	local t, look = S.t, S.look
	if not S.char.Parent or not S.root.Parent then drop(S) return end
	local g = footOf(S)
	local vel = (g - S.last) / max(dt, 1e-3)
	S.last = g
	S.vel = S.vel:Lerp(vel.Magnitude < 70 and vel * FLAT or Vector3.zero, ease(0, 12, dt))
	local speed = S.vel.Magnitude
	S.walk += speed * dt * 0.7
	local stride = min(1, speed / 8)
	local grow = FX.back(clamp(t / 0.3, 0.02, 1))
	local power = FX.smooth((t - Rules.SHINE_OPEN) / 0.35) -- how bright
	local open, droop, size = FX.smooth((t - 0.12) / 0.3), 0, grow
	if S.ending then
		S.ending += dt
		local k = min(1, S.ending / 0.34)
		power *= 1 - k
		grow, size, droop = grow * (1 - 0.8 * FX.inn(k)), 1 - 0.6 * k, k
		if k >= 1 then
			S.flower:kill(9)
			comeBack(S)
			return
		end
	end
	S.shining = power > 0.5 and not S.ending
	local breath = 0.5 + 0.5 * sin(t * 5.2)
	local high = Rules.SHINE_HEAD + S.root.Position.Y - g.Y
	local bob = math.abs(sin(S.walk * 1.6)) * 0.45 * stride + sin(t * 2.1) * 0.12
	local head = g + UP * (high * grow + bob) + S.vel * -0.03
	S.at = head
	-- it looks everybody in the eyes: on each screen it faces that screen
	local cam = workspace.CurrentCamera.CFrame.Position
	local to = cam - head
	local see = to.Magnitude > 1 and (flat(to) * 1 + UP * clamp(to.Unit.Y, -0.45, 0.5)).Unit or S.face
	S.face = S.face:Lerp(see, ease(0, 9, dt)).Unit
	local hcf = CFrame.lookAt(head, head + S.face) * A(0, 0, sin(S.walk * 1.6) * 0.14 * stride + sin(t * 1.7) * 0.06)
	S.turn += dt * (0.4 + 1.6 * power)
	S.lift = 0.5 + math.abs(sin(S.walk * 1.6)) * 0.3 * stride
	local base = CFrame.lookAt(g, g + flat(S.root.CFrame.LookVector))
	S.flower:draw(base, hcf, { open = open, size = size * (1 + 0.05 * breath * power), grow = min(1, grow), turn = S.turn, heat = 0.62 * power * (0.85 + 0.15 * breath), lift = S.lift, droop = droop, shake = power * 0.012 })
	S.trap = S.flower
	plant.stepLegs(S, base, dt, clamp(grow, 0, 1.05), S.hum and not S.still and S.hum.FloorMaterial == Enum.Material.Air and t > 0.5)
	-- the light
	local R = BLOOM * 1.45
	for i, r in ipairs(S.rays) do
		local a = r.a + S.turn * (r.long and 0.8 or -0.5)
		local len = (r.long and 5.4 or 3.2) * power * (0.7 + 0.3 * sin(t * 6 + i * 1.9)) + 0.05
		V.put(r.q, hcf * C(0, 0, 0.5) * A(0, 0, a) * C(0, R * 0.92, 0), V3(max(0.05, 3 * power), len, max(0.05, 1.4 * power)))
	end
	local glow, star, ring = S.halos[1], S.halos[2], S.halos[3]
	glow.set(head, (13 + 3 * breath) * power + 0.5, 1 - 0.72 * power)
	star.set(head, (19 + 5 * breath) * power + 0.5, 1 - 0.8 * power, t * 24)
	local k = (t * 0.9) % 1
	ring.set(head, 7 + 22 * FX.out(k), 1 - 0.6 * power * (1 - k))
	S.lamp.CFrame = C(head + S.face * 2)
	S.bulb.Brightness = (0.75 + 0.35 * breath) * power
	S.hush.Volume, S.hush.PlaybackSpeed = 0.45 * power, 0.95 + 0.1 * breath
	if t > Rules.SHINE_OPEN and plant.once(S, "burst") then
		ringOut(head, S.face, look, 2, 11, 0.45, look.white)
		bits.wave(g, look.glow, 3, 26, 0.5)
		FX.flare(head, look.glow, 26, 0.4)
		sound("boom2", head, 0.5, 1.1) sound("swell", head, 0.4, 0.9, 1)
		if S.mine then FX.shake(0.25) end
	end
	if t > (S.moteAt or 0.5) and not S.ending then -- warm dust drifting off it
		S.moteAt = t + 0.1
		if not bits.far(head, 120) then V.sparkle(head + V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 5, look, 1, 0.8) end
	end
end
function M.shine(char, shadow, owner, o)
	o = o or {}
	if live[char] then
		if char == lp.Character and not o.mine and not live[char].ending then return end -- already there
		drop(live[char])
	end
	local root = rootOf(char)
	if not root then return end
	local look = lookOf(shadow)
	local S = { kind = "shine", char = char, root = root, hum = char:FindFirstChildOfClass("Humanoid"), look = look, mine = o.mine, owner = owner or (o.mine and lp.UserId), t = 0, turn = 0, walk = 0, vel = Vector3.zero, at = root.Position + UP * 3, face = flat(root.CFrame.LookVector), rays = {} }
	if shadow then S.stillAt, S.still = root.Position, V.ground(root.Position, 2, 12) or root.Position - UP * 3 end
	S.last = footOf(S)
	live[char] = S
	S.flower = newFlower(look, BLOOM, { links = 8, stem = 0.42, arms = 2, leaf = 2.5, legs = 4 })
	for i = 1, 14 do
		local q = V.piece("snRay", i % 2 == 0 and look.white or look.gold)
		q.p.Material, q.p.Transparency = Enum.Material.Neon, 0.25
		S.rays[i] = { q = q, a = i / 14 * 2 * pi, long = i % 2 == 0 }
	end
	S.halos = { halo("glow", look.glow, 1, -1), halo("flare", look.white, 1, -2), halo("ring", look.glow, 1, -1) }
	S.lamp = FX.anchor(root.Position)
	S.bulb = Instance.new("PointLight")
	S.bulb.Color, S.bulb.Range, S.bulb.Shadows, S.bulb.Brightness, S.bulb.Parent = look.glow, 34, false, 0, S.lamp
	S.hush = loop("glow", S.lamp, 0, 1, 150)
	plant.hide(char)
	if S.mine and S.hum then S.stepped = true plant.camOut(S.hum) end
	V.dirt(S.last, 1.2, 6)
	V.leaves(S.last + UP * 2, 8, { look = look.vine, power = 20, up = 0.5 })
	sound("rustle", root, 0.9, 1.05, 0.8) sound("creak2", root, 0.35, 1.1)
	S.job = FX.run(60, function(_, _, dt) stepShine(S, dt) end, function() drop(S) end)
	return S
end
function M.dim(char)
	local S = live[char]
	if not S or S.kind ~= "shine" or S.ending then return end
	if S.hum and S.hum.Health <= 0 then S.flower:kill(8) drop(S) return end
	S.ending = 0
	sound("creak", S.root, 0.35, 1.05)
end
function M.drop(char) if live[char] then drop(live[char]) end end

-- somebody cannot see: little sunflowers go round the head
function M.dazed(model, seconds)
	local root = rootOf(model)
	if not root then return end
	local wide, tall = bits.sizeOf(model, root)
	local top = model:FindFirstChild("Head") and model.Head.Position.Y - root.Position.Y + 1.7 or tall * 0.5 + 0.8
	local list = {}
	for i = 1, 5 do list[i] = V.piece(i % 2 == 0 and "snSeed" or "vnFlower", i % 2 == 0 and rgb(255, 255, 255) or Sun.gold) end
	FX.flare(root.Position + UP * top, Sun.glow, 9, 0.3)
	sound("knock", root, 0.3, 0.7)
	plant.shout("BLINDED!", root, top + 2, Sun, 190)
	local mine = model == lp.Character
	local human = model:FindFirstChild("UpperTorso") and not mine and not model:GetAttribute("IsBoss")
	local pose = human and V.pose(model, DAZZLED, function(name, c, t)
		if name == "Waist" then return c * A(rad(6 * sin(t * 2.6)), rad(10 * sin(t * 1.7)), rad(11 * sin(t * 2.1))) end
	end, true)
	local r = clamp(wide * 0.9, 1.3, 5)
	local s = clamp(wide * 0.42, 0.65, 2)
	FX.run(seconds, function(k, t)
		if not root.Parent then return end
		local on = min(1, t / 0.2, (seconds - t) / 0.3)
		local at = root.Position + UP * (top + 0.15 * sin(t * 3))
		for i, q in ipairs(list) do
			local a = t * 4.6 + i / #list * 2 * pi
			local flower = i % 2 == 1
			local tilt = V3(cos(a) * r, sin(a * 1 + 1) * 0.35 * r, sin(a) * r)
			V.put(q, mine and firstPerson() and AWAY or C(at + tilt) * A(flower and 0.5 or 0, -a + t * 5, flower and 0.2 or 0.7), max(0.05, (flower and s or s * 0.55) * on))
		end
	end, function()
		for _, q in ipairs(list) do V.drop(q) end
		if pose then pose.stop() end
	end)
end
M.live, M.turning = live, turning
M.bits = { newFlower = newFlower, Sun = Sun } -- for AbilityExhibits
return M
