-- PomMoves: what the pomegranate's abilities look like: the grenade, the Pomegranate Shadow and Ruby Rip. Only used on the player's own screen.
-- The rules (who is hit, how hard, how long) live in PomegranateHandler, PomegranateCloneHandler and RubyRipHandler; they announce what happens
-- through the PomFX remote (PomClient). Speeds and times marked "as in" must stay the same as over there.
local RS = game:GetService("ReplicatedStorage")
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Players = game:GetService("Players")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local UI = require(RS:WaitForChild("PlantUIKit"))
local bits = require(RS:WaitForChild("VineMoves")).bits
local V3, rgb, A = Vector3.new, Color3.fromRGB, CFrame.Angles
local sin, cos, pi, rand, rad = math.sin, math.cos, math.pi, math.random, math.rad
local clamp = math.clamp
local UP, FLAT = V3(0, 1, 0), V3(1, 0, 1)
local lp = Players.LocalPlayer
local M = {}
for k, n in pairs({ splat = "9114520455", squish = "9114631768", tear = "9119707480", knock = "9113929167", nutcrack = "9113581599" }) do FX.Snd[k] = "rbxassetid://" .. n end

local Ruby = { skin = rgb(255, 255, 255), juice = rgb(206, 22, 58), aril = rgb(236, 36, 82), bright = rgb(255, 98, 134), glow = rgb(255, 128, 152), leaf = rgb(206, 30, 66), leaf2 = rgb(150, 18, 48), petal = rgb(255, 178, 190), root = V.Look.Shadow }
-- everything the shadow clone does is a cold rose instead of red
local Shade = { skin = rgb(176, 120, 168), juice = rgb(134, 20, 92), aril = rgb(200, 48, 150), bright = rgb(250, 110, 205), glow = rgb(255, 130, 215), leaf = rgb(150, 28, 106), leaf2 = rgb(88, 14, 66), petal = rgb(240, 160, 220), root = V.Look.Shadow }
local function lookOf(shadow) return shadow and Shade or Ruby end
local function flat(d, other)
	d *= FLAT
	return d.Magnitude > 0.05 and d.Unit or other or V3(0, 0, -1)
end
local function rootOf(m) return m and m.Parent and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) end
local function along(pos, dir) -- a piece at pos whose tip looks along dir
	return CFrame.lookAt(pos, pos + dir, math.abs(dir.Y) > 0.98 and V3(1, 0, 0) or UP) * A(-pi / 2, 0, 0)
end

------------------------------------------------------------ poses (degrees, then studs)
local REST = { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 0, 0, 0 }, LeftShoulder = { 0, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } }
local TOSS = { dur = 0.55, keys = { -- winds up behind the head and hurls it over the shoulder
	{ 0, {} },
	{ 0.08, { Waist = { 16, -42, 0 }, Neck = { 4, 32, 0 }, RightShoulder = { 168, 0, 34 }, RightElbow = { 104, 0, 0 }, LeftShoulder = { 86, 0, -12 }, LeftElbow = { 8, 0, 0 }, Root = { 0, 0, 0, 0, -0.15, 0.25 }, LeftHip = { 48, 0, -6 }, LeftKnee = { -46, 0, 0 }, RightHip = { -10, 0, 8 }, RightKnee = { -26, 0, 0 } } },
	{ 0.18, { Waist = { -30, 40, 0 }, Neck = { 14, -28, 0 }, RightShoulder = { 66, 0, -18 }, RightElbow = { 6, 0, 0 }, LeftShoulder = { -36, 0, -34 }, LeftElbow = { 46, 0, 0 }, Root = { 0, 0, 0, 0, -0.35, -0.35 }, LeftHip = { 44, 0, -6 }, LeftKnee = { -46, 0, 0 }, RightHip = { -34, 0, 6 }, RightKnee = { -14, 0, 0 } }, true },
	{ 0.32, { RightShoulder = { 26, 0, -30 }, Waist = { -34, 46, 0 } } },
	{ 0.55, REST },
} }
local SUMMON = { dur = 0.72, keys = { -- drives the shadow into the ground
	{ 0, {} },
	{ 0.09, { Waist = { 18, -30, 0 }, Neck = { 0, 22, 0 }, RightShoulder = { 150, 0, 26 }, RightElbow = { 76, 0, 0 }, LeftShoulder = { 40, 0, -46 }, LeftElbow = { 60, 0, 0 }, Root = { 0, 0, 0, 0, 0.25, 0 }, RightHip = { 6, 0, 8 }, LeftHip = { 40, 0, -8 }, RightKnee = { -8, 0, 0 }, LeftKnee = { -60, 0, 0 } } },
	{ 0.19, { Waist = { -44, 22, 0 }, Neck = { 36, -14, 0 }, RightShoulder = { 56, 0, -6 }, RightElbow = { 0, 0, 0 }, LeftShoulder = { -54, 0, -38 }, LeftElbow = { 24, 0, 0 }, Root = { 0, 0, 0, 0, -1.15, -0.2 }, RightHip = { 0, 0, 12 }, RightKnee = { -92, 0, 0 }, LeftHip = { 86, 0, -10 }, LeftKnee = { -88, 0, 0 } }, true },
	{ 0.42, { Waist = { -40, 20, 0 } } },
	{ 0.72, REST },
} }
local ARRIVE = { dur = 0.6, keys = { -- out of the shadow again: curled up, then thrown open
	{ 0, { Waist = { -34, 0, 0 }, Neck = { -14, 0, 0 }, RightShoulder = { 66, 0, -48 }, LeftShoulder = { 66, 0, 48 }, RightElbow = { 96, 0, 0 }, LeftElbow = { 96, 0, 0 }, Root = { 0, 0, 0, 0, -0.9, 0 }, RightHip = { 70, 0, 6 }, LeftHip = { 70, 0, -6 }, RightKnee = { -100, 0, 0 }, LeftKnee = { -100, 0, 0 } } },
	{ 0.1, {} },
	{ 0.24, { Waist = { 20, 0, 0 }, Neck = { 12, 0, 0 }, RightShoulder = { 34, 0, 84 }, LeftShoulder = { 34, 0, -84 }, RightElbow = { 14, 0, 0 }, LeftElbow = { 14, 0, 0 }, Root = { 0, 0, 0, 0, 0.15, 0 }, RightHip = { -8, 0, 14 }, LeftHip = { 26, 0, -14 }, RightKnee = { -12, 0, 0 }, LeftKnee = { -34, 0, 0 } }, true },
	{ 0.36, { Waist = { 18, 0, 0 } } },
	{ 0.6, REST },
} }
local VOLLEY = { dur = 0.6, keys = { -- arms crossed, then the seeds fly out from between the fingers
	{ 0, {} },
	{ 0.07, { Waist = { -16, -34, 0 }, Neck = { 6, 26, 0 }, RightShoulder = { 78, 0, -52 }, LeftShoulder = { 72, 0, 44 }, RightElbow = { 84, 0, 0 }, LeftElbow = { 84, 0, 0 }, Root = { 0, 0, 0, 0, -0.45, 0 }, RightHip = { 30, 0, 10 }, LeftHip = { 38, 0, -10 }, RightKnee = { -56, 0, 0 }, LeftKnee = { -56, 0, 0 } } },
	{ 0.16, { Waist = { 8, 26, 0 }, Neck = { 6, -20, 0 }, RightShoulder = { 88, 0, 58 }, LeftShoulder = { 84, 0, -62 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, Root = { 0, 0, 0, 0, -0.1, -0.3 }, RightHip = { -26, 0, 10 }, LeftHip = { 44, 0, -10 }, RightKnee = { -10, 0, 0 }, LeftKnee = { -50, 0, 0 } }, true },
	{ 0.34, { Waist = { 10, 30, 0 } } },
	{ 0.6, REST },
} }
local YANK = { dur = 0.78, keys = { -- grabs all the threads and rips them back
	{ 0, {} },
	{ 0.07, { Waist = { -26, 14, 0 }, Neck = { 14, -10, 0 }, RightShoulder = { 98, 0, 8 }, LeftShoulder = { 98, 0, -8 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, Root = { 0, 0, 0, 0, -0.2, -0.35 }, LeftHip = { 46, 0, -6 }, LeftKnee = { -50, 0, 0 }, RightHip = { -24, 0, 6 }, RightKnee = { -14, 0, 0 } } },
	{ 0.2, { Waist = { 30, -40, 0 }, Neck = { -8, 32, 0 }, RightShoulder = { -34, 0, 36 }, LeftShoulder = { 34, 0, -22 }, RightElbow = { 112, 0, 0 }, LeftElbow = { 116, 0, 0 }, Root = { 0, 0, 0, 0, -0.75, 0.55 }, LeftHip = { 62, 0, -8 }, LeftKnee = { -26, 0, 0 }, RightHip = { 34, 0, 14 }, RightKnee = { -84, 0, 0 } }, true },
	{ 0.48, { Waist = { 34, -46, 0 } } },
	{ 0.78, REST },
} }
local CAUGHT = { dur = 9, keys = { -- the enemy between the crystals
	{ 0, { Waist = { 20, 0, 0 }, Neck = { 26, 0, 0 }, RightShoulder = { 104, 0, 66 }, LeftShoulder = { 66, 0, -78 }, RightElbow = { 52, 0, 0 }, LeftElbow = { 40, 0, 0 }, RightHip = { 30, 0, 10 }, LeftHip = { -8, 0, -12 }, RightKnee = { -44, 0, 0 }, LeftKnee = { -30, 0, 0 } } },
} }
local FLINCH = { dur = 0.26, keys = {
	{ 0, {} },
	{ 0.05, { Waist = { 22, 24, 0 }, Neck = { 20, 0, 0 }, RightShoulder = { 20, 0, 50 }, LeftShoulder = { 20, 0, -40 } }, true },
	{ 0.26, REST },
} }
M.Ruby = Ruby
M.Pose = { TOSS = TOSS, SUMMON = SUMMON, VOLLEY = VOLLEY, YANK = YANK, ARRIVE = ARRIVE }
local acted = setmetatable({}, { __mode = "k" })
function M.act(char, def, extra) -- your own pose starts with the key; when the server announces it a moment later it is not started again
	if not char then return end
	local a = acted[char]
	if a and a[1] == def and os.clock() - a[2] < 0.7 then return end
	acted[char] = { def, os.clock() }
	V.pose(char, def, extra)
end

------------------------------------------------------------ juice
local function splat(pos, look, size, life)
	local g, n = V.ground(pos, 3, 9)
	if not g then return end
	n = n or UP
	local q = V.piece("pmSplat", look.juice)
	local cf = CFrame.fromMatrix(g + n * (0.03 + rand() * 0.05), n:Cross(V3(0.31, 0.1, 0.94)).Unit, n) * A(0, rand() * 6, 0)
	life = life or 2
	FX.run(life, function(_, t)
		local out = 0.2 + 0.8 * FX.out(math.min(1, t / 0.24))
		local dry = 1 - FX.smooth((t - life + 0.6) / 0.6)
		V.put(q, cf, V3(size * out * (0.55 + 0.45 * dry), size * 0.55 * dry + 0.01, size * out * (0.55 + 0.45 * dry)))
	end, function() V.drop(q) end)
end
local function splash(pos, look, size) -- a crown of juice that jumps up and falls back
	local q = V.piece("pmSplash", look.juice)
	local cf = CFrame.new(pos) * A(0, rand() * 6, 0)
	FX.run(0.44, function(k)
		local up = k < 0.32 and FX.out(k / 0.32) or 1 - FX.inn((k - 0.32) / 0.68)
		local wide = size * (0.35 + 0.75 * FX.out(k))
		V.put(q, cf, V3(wide, size * 1.25 * up + 0.02, wide))
	end, function() V.drop(q) end)
end
local function drops(pos, look, n, size, power, up)
	V.fling("ccDrop", look.juice, pos, n, { size = size, power = power, life = 0.6, up = up or 0.5, fall = 84 })
end
local function peel(pos, look, size, power, life) -- the skin breaks into its five pieces
	for i = 1, 5 do
		local a = i / 5 * 2 * pi + rand() * 0.5
		V.fling("pmHusk", look.skin, pos, 1, { size = size, power = power, life = life or 0.9, up = 0.55, push = V3(cos(a), 0, sin(a)) * power * 0.5, fall = 74 })
	end
end

------------------------------------------------------------ 1. THE GRENADE
local G = V3(0, -70, 0) -- as in PomegranateHandler
local SEED_G = 85
local held, fruits, splits = {}, {}, {}
function M.toss(char) -- the throw itself; on your own screen it starts with the key
	M.act(char, TOSS)
	if held[char] then held[char].over = true end
	local H = { q = V.piece("pmFruit", Ruby.skin) }
	held[char] = H
	FX.sound("whoosh", rootOf(char), 0.35, 1.5)
	H.job = FX.run(1.2, function(_, t)
		if H.taken or H.over or not char.Parent then H.job.stop = true return end
		H.pos = V.hand(char, "Right") + UP * 0.35
		V.put(H.q, CFrame.new(H.pos) * A(t * 5, 0, t * 3), 1.6 * FX.back(math.min(1, t / 0.12)))
	end, function()
		if not H.taken then V.drop(H.q) end
		if held[char] == H then held[char] = nil end
	end)
end
function M.fly(char, id, from, v, shadow) -- the arc: the same as the one the server calculates
	local look = lookOf(shadow)
	local H = char and held[char]
	if char and not H then M.act(char, TOSS) end
	local F = { q = H and H.q or V.piece("pmFruit", look.skin), pos = H and H.pos or char and V.hand(char, "Right") or from }
	if H then H.taken = true end
	fruits[id] = F
	local gap = F.pos - from
	local drip = 0
	F.job = FX.run(4.2, function(_, t)
		if F.over then F.job.stop = true return end
		F.pos = from + v * t + G * (t * t / 2) + gap * (1 - FX.smooth(t / 0.16))
		V.put(F.q, CFrame.new(F.pos) * A(-t * 11, t * 4, 0), 1.75)
		if t > drip then
			drip = t + 0.06
			if not bits.far(F.pos, 150) then
				V.fling("ccDrop", look.juice, F.pos, 1, { size = 0.34, power = 3, life = 0.45, fall = 40 })
				V.sparkle(F.pos, look, 1, 0.6)
			end
		end
	end, function()
		V.drop(F.q)
		fruits[id] = nil
	end)
	F.trail = FX.ribbon(function() return F.pos end, 4.2, { look.bright, look.juice }, 1.3, 0.26, { glow = 2.4, fade = 0.15 })
	FX.sound("whoosh", from, 0.5, 1.1)
end
-- the fruit bursts; vs: how fast each seed flies off, fuses: when it pops, skip: the thrower
function M.split(id, pos, normal, vs, fuses, skip, shadow)
	local look = lookOf(shadow)
	local F = fruits[id]
	if F then F.over = true F.trail.stop = true end
	if bits.far(pos, 260) then return end
	peel(pos, look, 1.75, 20)
	splash(pos - normal * 0.5, look, 1.9)
	splat(pos, look, 2.3, 1.7)
	drops(pos, look, 8, 0.55, 20)
	FX.flare(pos, look.glow, 6, 0.2)
	FX.sound("nutcrack", pos, 0.8, 0.95, 0.5)
	FX.sound("splat", pos, 0.8, 1.1, 0.6)
	FX.shake(0.25, pos)
	local S = { left = #vs, wide = Up.sp(skip, "pomegranate") }
	splits[id] = S
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = { V.folder, FX.folder, skip }
	for i, v in ipairs(vs) do
		local s = { pos = pos, v = v, q = V.piece("pmAril", look.aril) }
		S[i] = s
		s.q.p.Reflectance = 0.12
		local trail = FX.ribbon(function() return s.pos end, 0.6, { look.bright, look.juice }, 0.6, 0.18, { glow = 2.4, fade = 0.2 })
		local spin, tilt = V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 30, A(rand() * 6, rand() * 6, 0)
		local fuse = fuses[i]
		s.job = FX.run(fuse + 0.8, function(_, t, dt)
			if s.over then s.job.stop = true return end
			if not s.rest then
				local step = s.v * dt
				local hit = workspace:Raycast(s.pos, step, ray)
				if hit then
					s.pos, s.rest = hit.Position + hit.Normal * 0.25, t
					tilt = along(Vector3.zero, (hit.Normal + V3(rand() - 0.5, 0, rand() - 0.5) * 0.7).Unit)
					trail.stop = true
				else
					s.pos += step
					s.v += V3(0, -SEED_G * dt, 0)
					tilt *= A(spin.X * dt, spin.Y * dt, spin.Z * dt)
				end
			end
			-- it swells and throbs, faster and faster, until it bursts
			local k = clamp(t / fuse, 0, 1)
			local beat = math.max(0, sin(t * (14 + 30 * k * k)))
			local size = 0.85 + 0.75 * k * k + beat * 0.28 * k
			s.q.p.Color = look.aril:Lerp(rgb(255, 214, 220), beat * k * 0.85)
			s.q.p.Material = k > 0.72 and beat > 0.5 and Enum.Material.Neon or Enum.Material.SmoothPlastic
			V.put(s.q, CFrame.new(s.pos + (s.rest and UP * size * 0.28 or Vector3.zero)) * tilt, V3(size, size * (1.15 - 0.2 * beat), size))
		end, function()
			V.drop(s.q)
			trail.stop = true
			S.left -= 1
			if S.left <= 0 then splits[id] = nil end
		end)
	end
end
function M.pop(id, i, pos, shadow) -- one seed goes off; 7 studs around it get hurt
	local look = lookOf(shadow)
	local S = splits[id]
	if S and S[i] then S[i].over = true end
	local wide = S and S.wide or 1
	if bits.far(pos, 220) then return end
	local g = V.ground(pos, 1, 5)
	local low = g or pos
	splash(low, look, 3.3 * wide)
	splash(low, look, 1.8)
	if g then
		splat(pos, look, 3.4 * wide, 1.9)
		bits.wave(g, look.bright, 2, 14 * wide, 0.36, 3)
	end
	drops(pos, look, 7, 0.62, 27, 0.55)
	V.fling("pmAril", look.bright, pos, 3, { size = 0.4, power = 24, life = 0.55, up = 0.6 })
	FX.burst(pos, 7, { tex = "glow", color = { rgb(255, 240, 240), look.glow, look.juice }, size = { { 0, 1.6 }, { 0.25, 3 }, { 1, 0 } }, life = { 0.25, 0.5 }, speed = { 8, 24 }, drag = 5, glow = 2.6 })
	FX.flare(pos, look.glow, 8, 0.2)
	FX.light(pos, look.bright, 16, 2.4, 0.3)
	FX.sound("splat", pos, 0.75, 0.92 + i * 0.09, 0.45) -- every pop a little higher than the one before
	FX.sound("thud", pos, 0.45, 1.25)
	FX.shake(0.34, pos)
end

------------------------------------------------------------ 2. POMEGRANATE SHADOW
local function bud(look, tint) -- the peel standing up like a closed flower
	local B = {}
	for i = 1, 5 do B[i] = V.piece("pmHusk", tint or look.skin) end
	function B.draw(cf, size, open, turn) -- open in degrees: 0 a whole fruit, 78 lying flat
		for i = 1, 5 do
			local o = rad(open + (open > 4 and sin(os.clock() * 1.6 + i * 1.7) * 1.5 or 0))
			V.put(B[i], cf * CFrame.new(0, size * 0.33 * sin(math.min(o, pi / 2)), 0) * A(0, i / 5 * 2 * pi + (turn or 0), 0) * A(o, 0, 0), size)
		end
	end
	function B.kill() for i = 1, 5 do V.drop(B[i]) end end
	return B
end
local function snap(pos, look) -- a fruit closes around somebody and bursts
	local g = V.ground(pos, 2, 12) or pos - UP * 3
	local B = bud(look)
	local turn = rand() * 6
	FX.run(0.2, function(k)
		B.draw(CFrame.new(g - UP * 0.4), 5.6 * (0.75 + 0.25 * FX.out(k)), 58 * (1 - FX.out(math.min(1, k * 1.5))), turn + k)
	end, function()
		B.kill()
		peel(g + UP * 2.6, look, 3, 24, 0.75)
		splash(g, look, 3.2)
		splat(g + UP, look, 3.6, 1.6)
		drops(g + UP * 2.5, look, 9, 0.6, 25)
		V.leaves(g + UP * 2.5, 7, { look = look, power = 20 })
		V.sparkle(g + UP * 2.5, look, 12, 0.9)
		FX.flare(g + UP * 2.8, look.glow, 9, 0.22)
		bits.wave(g, look.bright, 3, 17, 0.4, 3)
		FX.sound("splat", g, 0.7, 0.85, 0.7)
		FX.shake(0.4, g)
	end)
end
local JOINTS = { root = "RootJoint", neck = "Neck", right = "Right Shoulder", left = "Left Shoulder", rhip = "Right Hip", lhip = "Left Hip" }
local shadows = {} -- [clone model] = scene
-- char: whose shadow; from, spot: on the ground; dur: how long it stays
function M.shadow(char, model, from, spot, dur)
	if not model or bits.far(spot, 320) then return end
	if char then M.act(char, SUMMON) end
	local look, away = Shade, flat(spot - from)
	local start = V.ground(from, 2, 12) or from - UP * 3
	local base = V.ground(spot, 3, 14) or spot - UP * 3
	-- a dark root runs through the grass to the spot
	local len = (base - start).Magnitude
	local ground = {}
	for i = 0, 8 do
		local p = start:Lerp(base, i / 8)
		ground[i] = (V.ground(p, 8, 24) or p) + UP * 0.12
	end
	local side = V3(-away.Z, 0, away.X)
	local root = V.vine({ n = clamp(math.floor(len / 1.7), 8, 24), r = 0.42, tip = 0.5, look = V.Look.Shadow, thorns = clamp(math.floor(len / 5), 3, 9), leaves = clamp(math.floor(len / 6), 2, 7), leaf = 1.1 })
	local function path(u)
		local x = clamp(u, 0, 1) * 8
		local i = math.min(7, math.floor(x))
		return ground[i]:Lerp(ground[i + 1], x - i) + side * sin(u * len * 0.42) * 0.9 * sin(u * pi) + UP * 0.35 * math.abs(sin(u * len * 0.8))
	end
	local tick = 0
	FX.run(1.1, function(_, t)
		local g = clamp(t / 0.15, 0, 1)
		local sink = FX.smooth((t - 0.5) / 0.6)
		root:draw(function(u) return path(u) - UP * sink * 1.4 end, g)
		if g < 1 and t > tick then tick = t + 0.03 V.dirt(path(g), 0.7, 2) end
	end, function() root:kill() end)
	FX.sound("dirt", start, 0.6, 1.2)
	FX.sound("rustle", base, 0.6, 0.9, 0.5)

	-- out of a pomegranate that opens like a flower the shadow stands up
	local S = { model = model }
	shadows[model] = S
	local mroot = rootOf(model)
	local parts, joints = {}, {}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then parts[#parts + 1] = p end
		if p:IsA("Motor6D") then for k, n in pairs(JOINTS) do if p.Name == n then joints[k] = p end end end
	end
	local head, glow, embers = model:FindFirstChild("Head"), model:FindFirstChildOfClass("Highlight"), model:FindFirstChild("ShadowEmbers", true)
	if glow then glow.Enabled = false end
	if embers then embers.Enabled = false end
	local B = bud(look)
	local crown = V.piece("pmCrown", rgb(214, 150, 200))
	local seeds = {}
	local many = math.max(1, math.floor(dur + 0.5)) -- one seed for every second it has left
	for i = 1, many do
		seeds[i] = V.piece("pmAril", look.bright)
		seeds[i].p.Reflectance = 0.1
	end
	local turn, was, moved = rand() * 6, mroot and mroot.Position or spot, 0
	local OPEN = 0.3
	local opened = false
	S.job = FX.run(dur + 1, function(_, t)
		if not model.Parent or not mroot.Parent then S.job.stop = true return end
		local pos = mroot.Position
		if t > 0.3 and (pos - was).Magnitude > 1.5 then -- it has changed places or was pushed: the flower comes with it
			was, moved = pos, t
			base = V.ground(pos, 2, 14) or pos - UP * 3
			spot = pos
		elseif t <= 0.3 then was = pos end
		local grow = FX.back(clamp((t - 0.07) / 0.14, 0, 1))
		local open = FX.back(clamp((t - OPEN) / 0.26, 0, 1))
		local size = (6.3 * grow) * (1 - 0.56 * FX.smooth((t - OPEN) / 0.24)) + 0.02
		if moved > 0 then size *= 0.3 + 0.7 * FX.back(clamp((t - moved) / 0.3, 0, 1)) end
		B.draw(CFrame.new(base - UP * 0.35 * (1 - open)), size, 76 * open, turn)
		if t >= OPEN and not opened then
			opened = true
			if glow then glow.Enabled = true end
			if embers then embers.Enabled = true end
			splash(base, look, 3)
			splat(base + UP, look, 4, 2)
			drops(base + UP * 3, look, 10, 0.6, 24)
			V.leaves(base + UP * 3, 7, { look = look, power = 19 })
			V.sparkle(base + UP * 3, look, 12, 0.9)
			FX.flare(base + UP * 3, look.glow, 9, 0.24)
			bits.wave(base, look.bright, 3, 16, 0.4, 3)
			FX.sound("squish", base, 0.7, 1.15, 0.5)
			FX.sound("splat", base, 0.55, 0.9, 0.5)
			FX.shake(0.3, base)
		end
		for _, p in ipairs(parts) do p.LocalTransparencyModifier = opened and 0 or 1 end
		-- it breathes and hangs in the air a little; its casting poses lie on top of this
		local up = opened and FX.back(clamp((t - OPEN) / 0.3, 0, 1)) or 0
		local b = sin(t * 2.3)
		if joints.root then joints.root.Transform = CFrame.new(0, 0, (up - 1) * 2.6 + 0.12 + b * 0.12) * A(rad(5) * b * 0.4, 0, 0) end
		if joints.neck then joints.neck.Transform = A(rad(-7 + 5 * b), 0, rad(9) * sin(t * 0.9)) end
		local arm = 0.16 + 0.07 * b + (1 - up) * 1.3
		if joints.right then joints.right.Transform = A(-arm, 0, -0.12) end
		if joints.left then joints.left.Transform = A(-arm, 0, 0.12) end
		if joints.rhip then joints.rhip.Transform = A(0, 0, 0.12 + 0.05 * b) end
		if joints.lhip then joints.lhip.Transform = A(0, 0, 0.2 - 0.05 * b) end
		if head then V.put(crown, head.CFrame * CFrame.new(0, head.Size.Y * 0.46, 0) * A(0, 0, rad(6)), 1.15 * FX.back(clamp((t - OPEN - 0.24) / 0.16, 0, 1)) + 0.01) end -- the crown comes last
		-- the seeds around it are its clock
		local left = clamp(math.ceil(dur - t), 0, many)
		for i = 1, many do
			local q = seeds[i]
			if not q then continue end
			local a = i / many * 2 * pi + t * 0.9
			local r = 2.9 * FX.out(clamp((t - OPEN) / 0.35, 0, 1))
			local at = spot * FLAT + V3(cos(a) * r, base.Y + 2.5 + sin(t * 2.6 + i * 1.3) * 0.3, sin(a) * r)
			if i > left then
				V.drop(q)
				seeds[i] = false
				drops(at, look, 2, 0.35, 9)
				FX.flare(at, look.glow, 2, 0.16)
			else
				V.put(q, CFrame.new(at) * A(t * 1.4 + i, t * 2 + i, 0.3), opened and 0.62 * up * (i == left and 1 + 0.25 * sin(t * 13) or 1) + 0.01 or 0.01)
			end
		end
	end, function()
		if shadows[model] == S then shadows[model] = nil end
		V.drop(crown)
		for _, q in ipairs(seeds) do if q then V.drop(q) end end
		-- the peel closes over an empty place and bursts
		local at = CFrame.new(base)
		FX.run(0.16, function(k) B.draw(at, 2.8 + 2.4 * FX.out(k), 76 * (1 - FX.out(k)), turn + k * 1.4) end, function()
			B.kill()
			peel(base + UP * 2.4, look, 2.6, 21, 0.8)
			splash(base, look, 2.6)
			drops(base + UP * 2.4, look, 7, 0.55, 22)
			V.leaves(base + UP * 2.6, 8, { look = look, power = 17 })
			V.sparkle(base + UP * 2.6, look, 10, 0.8)
			FX.flare(base + UP * 2.6, look.glow, 7, 0.2)
			FX.sound("splat", base, 0.55, 1.05, 0.5)
		end)
	end)
end
function M.swap(char, model, a, b) -- the hero was at a and is now at b, the shadow the other way round
	snap(a, Shade)
	snap(b, Ruby)
	if char then M.act(char, ARRIVE, function(name, c, t) if name == "Root" then return c * A(0, 2 * pi * FX.smooth(t / 0.3), 0) end end) end
	-- two streams that twist around each other
	local d = b - a
	if d.Magnitude < 1 then return end
	local side = flat(V3(-d.Z, 0, d.X))
	for s = -1, 1, 2 do
		local from, to, look = s > 0 and a or b, s > 0 and b or a, s > 0 and Ruby or Shade
		local function at(t)
			local k = FX.smooth(t / 0.2)
			local w = k * pi * 3 + (s > 0 and 0 or pi)
			return from:Lerp(to, k) + (side * cos(w) + UP * sin(w)) * 2 * sin(k * pi)
		end
		FX.ribbon(at, 0.24, { look.bright, look.juice }, 2.2, 0.4, { glow = 3, fade = 0.05 })
		FX.run(0.2, function(_, t) if rand() < 0.8 then V.leaves(at(t), 1, { look = look, power = 5, size = 0.7, life = 0.7 }) end end)
	end
	FX.sound("tear", b, 0.7, 1.25, 0.8)
	if char == lp.Character then FX.shake(0.4) end
end
function M.shadowAim(range) -- while you choose the spot
	local P = { t = 0 }
	local look = Shade
	local B = bud(look, rgb(255, 120, 190))
	for i = 1, 5 do B[i].p.Material, B[i].p.Transparency = Enum.Material.Neon, 0.72 end
	local spot = FX.disc("sigil", CFrame.new(0, -400, 0), 8, look.bright, { glow = 3 })
	local ring = FX.disc("ring", CFrame.new(0, -400, 0), range * 2.12, look.bright, { glow = 1.6, fade = 0.45 })
	local dots = {}
	for i = 1, 9 do dots[i] = V.piece("pmAril", look.bright) dots[i].p.Material = Enum.Material.Neon end
	function P.move(at, from, dt) -- both on the ground
		P.t += dt
		local t = P.t
		local grow = FX.back(math.min(1, t / 0.18))
		B.draw(CFrame.new(at), 3.4 * grow + 0.01, 50 + 6 * sin(t * 4), t * 0.7)
		spot.part.CFrame = CFrame.new(at + UP * 0.22)
		spot.set(8 * grow + 0.3 * sin(t * 5), nil, t * 60)
		ring.part.CFrame = CFrame.new(from + UP * 0.3)
		for i, q in ipairs(dots) do -- seeds that run along to the spot
			local k = (i / #dots + t * 0.8) % 1
			local p = from:Lerp(at, k) + UP * (0.5 + 1.5 * sin(k * pi))
			V.put(q, along(p, (at - from).Magnitude > 0.5 and flat(at - from) or UP), 0.6 * sin(k * pi) + 0.01)
		end
	end
	function P.kill()
		B.kill() spot.kill() ring.kill()
		for _, q in ipairs(dots) do V.drop(q) end
	end
	return P
end

------------------------------------------------------------ 3. RUBY RIP
local OUT_SPEED, HOME_SPEED, RANGE, LIFT = 115, 165, 54, 0.08 -- as in RubyRipHandler
local rips = {}
local function crystals(pos, normal, look, n, size, spread) -- a little cluster that shoots out of the ground
	local list = {}
	local side = normal:Cross(V3(0.31, 0.1, 0.94)).Unit
	local base = CFrame.fromMatrix(pos, side, normal)
	for i = 1, n do
		local q = V.piece("pmCrystal", i % 2 == 0 and look.aril or look.bright)
		q.p.Reflectance = 0.1
		list[i] = { q = q, cf = base * A(0, i / n * 2 * pi + rand() * 0.6, 0) * CFrame.new(0, 0, spread) * A(rad(26 + rand() * 14), 0, 0), s = size * (0.7 + rand() * 0.6), at = (i - 1) * 0.03 }
	end
	return list
end
local function drawCrystals(list, t, k)
	for _, c in ipairs(list) do
		local g = FX.back(clamp((t - c.at) / 0.16, 0, 1)) * (k or 1)
		V.put(c.q, c.cf, V3(c.s * 0.75, c.s * g + 0.01, c.s * 0.75))
	end
end
local function breakCrystals(list, look, power)
	for _, c in ipairs(list) do
		V.fling("pmCrystal", look.bright, c.q.p.Position, 2, { size = c.s * 0.45, power = power or 15, life = 0.6, up = 0.5 })
		V.drop(c.q)
	end
	table.clear(list)
end
local function ripOf(id)
	local R = rips[id]
	if R then return R end
	R = { arils = {}, live = 0, t = 0, home = 0 }
	rips[id] = R
	R.job = FX.run(12, function(_, t, dt)
		R.t = t
		for i, a in pairs(R.arils) do M.aril(R, i, a, dt) end
		if R.live <= 0 and t > 1 then R.job.stop = true end
	end, function()
		for i, a in pairs(R.arils) do a.kill() end
		if rips[id] == R then rips[id] = nil end
	end)
	return R
end
local function newAril(R, i, from, dir, root, look)
	if R.arils[i] then R.arils[i].kill() end
	local a = { i = i, look = look, pos = from, dir = dir, root = root, t = 0, state = "fly", went = 0, ph = rand() * 6, stones = {}, q = V.piece("pmAril", look.aril) }
	a.q.p.Reflectance = 0.15
	a.thread = FX.beam(from, root.Position, "ribbon", { look.bright, look.juice }, 0.3, 0.42, { glow = 2.6, fade = 0.35, seg = 4 })
	a.pulse = FX.beam(from, root.Position, "streak", { rgb(255, 230, 235), look.bright }, 0.7, 0.9, { glow = 3, fade = 0.3, speed = 1.6, seg = 4 })
	a.trail = FX.ribbon(function() return a.pos end, 1.2, { look.bright, look.juice }, 0.9, 0.2, { glow = 2.6, fade = 0.1 })
	R.arils[i] = a
	R.live += 1
	function a.kill()
		if R.arils[i] ~= a then return end
		R.arils[i] = nil
		R.live -= 1
		V.drop(a.q)
		a.thread.kill() a.pulse.kill()
		a.trail.stop = true
		for _, c in ipairs(a.stones) do V.drop(c.q) end
	end
	return a
end
function M.aril(R, i, a, dt) -- one seed, every frame
	a.t += dt
	local root = a.root
	if not root or not root.Parent then a.kill() return end
	local size, cf = V3(1.05, 2.1, 1.05), nil
	if a.state == "fly" then
		local step = math.min(OUT_SPEED * dt, RANGE - a.went)
		a.went += step
		a.pos += a.dir * step
		cf = along(a.pos, a.dir) * A(0, a.t * 10, 0)
	elseif a.state == "stuck" then -- it sits in the ground, throbbing, on its thread
		local beat = math.max(0, sin(a.t * 5 + a.ph)) ^ 4
		local soon = FX.smooth((R.t - 5.2) / 1.2) -- the time to rip runs out
		cf = along(a.pos, a.dir) * A(0, a.t * 1.5, 0)
		size *= FX.back(math.min(1, a.t / 0.12)) * (1 + 0.1 * beat)
		a.q.p.Color = a.look.aril:Lerp(rgb(255, 205, 215), beat * 0.6 + soon * 0.4 * math.max(0, sin(a.t * 26)))
		drawCrystals(a.stones, a.t)
	elseif a.state == "rise" then
		a.pos = a.up + UP * 1.35 * FX.out(math.min(1, a.t / LIFT))
		cf = along(a.pos, (root.Position - a.pos).Unit) * A(0, a.t * 30, 0)
		a.q.p.Color = rgb(255, 205, 215)
		if a.t >= LIFT then
			a.state, a.t = "home", 0
			a.trail = FX.ribbon(function() return a.pos end, 1.4, { rgb(255, 235, 238), a.look.bright, a.look.juice }, 1.5, 0.24, { glow = 3.2, fade = 0 })
		end
	else
		local d = root.Position - a.pos
		local step = HOME_SPEED * dt
		if d.Magnitude <= step + 2.2 or a.t > 1.4 then -- back in the hand
			R.home += 1
			FX.flare(root.Position, a.look.glow, 4.5, 0.16)
			drops(root.Position, a.look, 2, 0.4, 14)
			FX.sound("knock", root, 0.4, 1.2 + R.home * 0.07)
			a.kill()
			return
		end
		a.pos += d.Unit * step
		size = V3(1.1, 2.7, 1.1)
		cf = along(a.pos, d.Unit) * A(0, a.t * 34, 0)
	end
	V.put(a.q, cf, size)
	local tight = a.state == "rise" or a.state == "home"
	for _, b in ipairs({ a.thread, a.pulse }) do
		b.a.CFrame, b.b.CFrame = CFrame.new(a.pos), CFrame.new(root.Position)
		if tight and not b.tight then b.tight = true b.beam.Width0 *= 1.8 b.beam.Width1 *= 1.8 b.beam.Transparency = NumberSequence.new(0.05) end
	end
end
-- body: who throws (the hero or the shadow), root: where the threads end, first: number of the first seed
function M.volley(id, body, root, from, dirs, first, shadow)
	if not root or bits.far(from, 300) then return end
	local look = lookOf(shadow)
	if body and not shadow then M.act(body, VOLLEY) end
	local R = ripOf(id)
	for n, d in ipairs(dirs) do newAril(R, first + n - 1, from, d, root, look) end
	FX.flare(from + dirs[1] * 0.5, look.glow, 6, 0.18)
	drops(from, look, 5, 0.4, 18, 0.2)
	FX.sound("whoosh", root, 0.7, 1.35)
	FX.sound("tear", root, 0.35, 1.7, 0.4)
end
function M.plant(id, i, pos, normal, root, shadow) -- it has hit the ground (or a wall)
	local look = lookOf(shadow)
	local R = rips[id]
	if not R and (not root or bits.far(pos, 300)) then return end
	R = R or ripOf(id)
	local a = R.arils[i]
	if not a then
		if not root then return end
		a = newAril(R, i, pos, -normal, root, look) -- the grenade leaves two extra ones behind
	end
	if a.state ~= "fly" then return end
	a.state, a.t = "stuck", 0
	a.dir = (a.dir * 0.55 - normal).Unit
	a.pos = pos - a.dir * 0.75
	a.trail.stop = true
	a.stones = crystals(pos, normal, look, 3, 1.25, 0.42)
	splat(pos, look, 1.2, 5)
	FX.flare(pos + normal * 0.6, look.glow, 3.5, 0.16)
	V.fling("pmCrystal", look.bright, pos, 3, { size = 0.35, power = 14, life = 0.45, up = 0.6 })
	FX.sound("knock", pos, 0.45, 1.5 + rand() * 0.2)
end
function M.lost(id, i, pos) -- a circling kiwi was in the way
	local R = rips[id]
	local a = R and R.arils[i]
	if not a then return end
	V.fling("pmCrystal", a.look.bright, pos, 5, { size = 0.45, power = 18, life = 0.55, up = 0.5 })
	a.kill()
end
function M.anchor(id, from, to) -- the shadow is gone: its threads go to the hero
	local R = rips[id]
	if R then for _, a in pairs(R.arils) do if a.root == from or not a.root or not a.root.Parent then a.root = to end end end
end
function M.recall(id, body) -- all of them are torn out and fly home
	if body then M.act(body, YANK) end
	local R = rips[id]
	if not R then return end
	for _, a in pairs(R.arils) do
		if a.state == "stuck" or a.state == "fly" then
			if a.state == "stuck" then
				V.dirt(a.pos, 0.7, 3)
				breakCrystals(a.stones, a.look, 13)
			end
			a.trail.stop = true
			a.up, a.state, a.t = a.pos, "rise", 0
		end
	end
	local root = rootOf(body)
	if root then
		FX.sound("tear", root, 0.9, 1.15, 0.9)
		FX.sound("crackWhip", root, 0.45, 1.2)
		if body == lp.Character then FX.shake(0.3) end
	end
end
function M.wither(id) -- nobody pulled: they crack
	local R = rips[id]
	if not R then return end
	for _, a in pairs(R.arils) do
		breakCrystals(a.stones, a.look, 9)
		V.fling("pmAril", a.look.aril, a.pos, 3, { size = 0.5, power = 9, life = 0.6 })
		a.kill()
	end
	FX.sound("shatter", lp.Character and rootOf(lp.Character), 0.2, 1.7, 0.4)
end
function M.ripHit(model, n, shadow, from) -- the nth seed that goes through this enemy; n nil: on the way out
	local root = rootOf(model)
	if not root or bits.far(root.Position, 200) then return end
	local look = lookOf(shadow)
	local big = n and n >= 3
	local at = root.Position + V3(rand() - 0.5, rand() - 0.3, rand() - 0.5) * 1.6
	local d = from and flat(root.Position - from) or V3(1, 0, 0)
	local cut = (d + V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 0.9).Unit * (big and 6 or 4)
	FX.ribbon(function(t) return at + cut * (clamp(t / 0.07, 0, 1) - 0.5) end, 0.09, { rgb(255, 240, 242), look.bright }, big and 1.7 or 1.1, 0.16, { glow = 3.6, fade = 0 })
	FX.flare(at, look.glow, n and math.min(4 + n, 9) or 3.5, 0.17)
	drops(at, look, n and math.min(3 + n, 8) or 3, 0.42, 19)
	V.fling("pmCrystal", look.bright, at, big and 4 or 2, { size = 0.4, power = 20, life = 0.5, up = 0.5 })
	FX.sound("impact", root, n and 0.35 or 0.2, 1 + (n or 0) * 0.09, 0.3)
	FX.sound("splat", root, 0.4, 1.35 + (n or 0) * 0.06, 0.25)
	if n and not model:GetAttribute("IsBoss") and model:FindFirstChild("UpperTorso") and not model:GetAttribute("RubyRooted") then V.pose(model, FLINCH) end
	if from and (model == lp.Character or n) then FX.shake(big and 0.34 or 0.2, at) end
end
function M.prison(model, n, dur) -- rubies grow around the enemy and hold it
	local root = rootOf(model)
	if not root or bits.far(root.Position, 260) then return end
	local look = Ruby
	local thick, tall = bits.sizeOf(model, root)
	local g = V.ground(root.Position, 2, 40) or root.Position - UP * tall * 0.5
	local list = {}
	local function ring(count, r, lean, size, wide, start)
		for i = 1, count do
			local a = i / count * 2 * pi + rand() * 0.3 + start
			local q = V.piece("pmCrystal", ({ look.aril, look.bright, look.juice })[i % 3 + 1])
			q.p.Reflectance, q.p.Transparency = 0.14, 0.08
			list[#list + 1] = { q = q, cf = CFrame.new(g - UP * 0.2) * A(0, a, 0) * CFrame.new(0, 0, r) * A(rad(lean + (rand() - 0.5) * 10), 0, 0), h = size * (0.78 + rand() * 0.44), w = wide, at = #list * 0.014, ph = rand() * 6 }
		end
	end
	ring(7, thick + 0.95, -19, tall * 0.92, 2.1 + thick * 0.35, 0)
	ring(8, thick + 1.9, 28, tall * 0.4, 1.5 + thick * 0.2, 0.4)
	bits.wave(g, look.bright, 3, 9 + thick * 5, 0.4, 3.4)
	V.dirt(g, 1.3, 7)
	splash(g, look, thick + 1.8)
	splat(g + UP, look, thick + 2.2, dur + 0.5)
	V.sparkle(g + UP * tall * 0.5, look, 16, 1)
	FX.flare(root.Position, look.glow, 12, 0.26)
	FX.light(root.Position, look.bright, 20, 2, 0.5)
	FX.sound("shatter", root, 0.65, 0.8, 0.7)
	FX.sound("thud", root, 0.8, 0.8)
	FX.shake(0.6, root.Position)
	local pose = not model:GetAttribute("IsBoss") and V.pose(model, CAUGHT, function(name, c, t)
		return c * A(sin(t * 21 + #name) * 0.06, 0, sin(t * 17 + #name * 2) * 0.05)
	end, true)
	-- the count, in the game's own letters
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Size, gui.AlwaysOnTop, gui.Adornee, gui.StudsOffsetWorldSpace = "RubyRipCount", UDim2.fromOffset(230, 54), true, root, V3(0, tall * 0.5 + 2.4, 0)
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency, text.AnchorPoint, text.Position, text.Size = 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	text.Font, text.TextScaled, text.Text, text.TextColor3 = UI.FontDisplay, true, n .. "x RUBY RIP!", rgb(255, 236, 240)
	local line = Instance.new("UIStroke")
	line.Thickness, line.Color = 4, rgb(150, 14, 48)
	line.Parent = text
	text.Parent = gui
	gui.Parent = FX.gui
	FX.run(1.1, function(k, t)
		local s = t < 0.16 and FX.back(t / 0.16) or 1
		text.Size, text.Rotation = UDim2.fromScale(s, s), -6 + 6 * FX.out(math.min(1, t / 0.3))
		gui.StudsOffsetWorldSpace = V3(0, tall * 0.5 + 2.4 + 1.6 * k, 0)
		local fade = FX.smooth((k - 0.75) / 0.25)
		text.TextTransparency, line.Transparency = fade, fade
	end, function() gui:Destroy() end)

	local P = {}
	P.job = FX.run(dur + 1, function(_, t)
		if t >= dur or not model.Parent or (t > 0.4 and not model:GetAttribute("RubyRooted")) then P.job.stop = true return end
		local shaky = FX.smooth((t - dur + 0.45) / 0.45)
		for _, c in ipairs(list) do
			local up = FX.back(clamp((t - c.at) / 0.15, 0, 1))
			V.put(c.q, c.cf * CFrame.new(sin(t * 60 + c.ph) * 0.09 * shaky, 0, 0), V3(c.w, c.h * up + 0.01, c.w))
			if shaky > 0 then c.q.p.Color = c.q.color:Lerp(rgb(255, 214, 222), shaky * (0.5 + 0.5 * sin(t * 40 + c.ph)) * 0.7) end
		end
	end, function()
		if pose then pose.stop() end
		for i, c in ipairs(list) do
			V.fling("pmCrystal", c.q.color, c.q.p.Position, i <= 7 and 2 or 1, { size = i <= 7 and 1.1 or 0.7, power = 22, life = 0.8, up = 0.45 })
			V.drop(c.q)
		end
		FX.flare(g + UP * tall * 0.45, look.glow, 8, 0.2)
		FX.sound("shatter", g, 0.55, 1.15, 0.6)
	end)
end
function M.rush(char, dur) -- Crimson Rush: the hero runs faster for a moment
	local root = rootOf(char)
	if not root or bits.far(root.Position, 200) then return end
	FX.flare(root.Position, Ruby.glow, 9, 0.25)
	V.sparkle(root.Position, Ruby, 14, 0.9)
	local seeds, nextBit = {}, 0
	for i = 1, 4 do seeds[i] = V.piece("pmAril", Ruby.bright) end
	for s = 0, 1 do
		FX.ribbon(function(t)
			if not root.Parent then return V3(0, -400, 0) end
			local a = t * 11 + s * pi
			return root.Position + V3(cos(a) * 2, sin(t * 5 + s * 2) * 1.6, sin(a) * 2)
		end, dur, { Ruby.bright, Ruby.juice }, 0.8, 0.3, { glow = 2.6, fade = 0.15 })
	end
	local job job = FX.run(dur, function(k, t)
		if not root.Parent then job.stop = true return end
		for i, q in ipairs(seeds) do
			local a = i / 4 * 2 * pi + t * 7
			V.put(q, CFrame.new(root.Position + V3(cos(a) * 2.3, 0.4 + sin(t * 6 + i) * 0.6, sin(a) * 2.3)) * A(t * 5, i, 0), 0.6 * math.min(1, (1 - k) * 5) + 0.01)
		end
		if t > nextBit then
			nextBit = t + 0.1
			V.leaves(root.Position - UP * 1.5, 1, { look = Ruby, power = 7, size = 0.7, life = 0.7 })
			splat(root.Position, Ruby, 0.8, 0.9)
		end
	end, function() for _, q in ipairs(seeds) do V.drop(q) end end)
end
function M.ripAim(count, shadow) -- the lines while you aim
	local P = { rays = {} }
	local look = lookOf(shadow)
	for i = 1, count do
		local q = V.piece("pmAril", look.bright)
		q.p.Material = Enum.Material.Neon
		P.rays[i] = { q = q, line = FX.beam(Vector3.zero, UP, "streak", { look.juice, look.bright }, 0.5, 1.1, { glow = 3.2, fade = { { 0, 0.7 }, { 0.3, 0.2 }, { 1, 0 } } }) }
	end
	function P.set(i, from, to)
		local r = P.rays[i]
		local d = to - from
		r.line.a.CFrame, r.line.b.CFrame = CFrame.new(from), CFrame.new(to)
		V.put(r.q, along(to, d.Magnitude > 0.1 and d.Unit or UP) * A(0, os.clock() * 4 + i, 0), V3(0.9, 1.7, 0.9) * (1 + 0.1 * sin(os.clock() * 8 + i)))
	end
	function P.hide()
		for i, r in ipairs(P.rays) do
			r.line.a.CFrame, r.line.b.CFrame = CFrame.new(0, -400, 0), CFrame.new(0, -401, 0)
			r.q.p.CFrame = CFrame.new(0, -400, 0)
		end
	end
	function P.kill()
		for _, r in ipairs(P.rays) do r.line.kill() V.drop(r.q) end
	end
	return P
end
return M
