-- RoseMoves: what the rose's abilities look like: Thorn Slash, Rose Thorn (with the veil) and Crimson Waltz. Only used on the player's own screen.
-- Quiet and dark on purpose, an assassin's plant: wine-red blades, falling petals, a little gold. Only the full bloom is big.
-- The rules live in ThornSlashHandler, RoseThornHandler and PetalWaltzHandler (numbers in RoseRules); they announce what happens through RoseFX (RoseFXClient).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local bits = require(RS:WaitForChild("VineMoves")).bits
local plant = require(RS:WaitForChild("TrapMoves")).bits
local mouse = require(RS:WaitForChild("BananaMoves"))
local sound = require(RS:WaitForChild("MelonMoves")).bits.sound
local Rules = require(RS:WaitForChild("RoseRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local V3, rgb, C, A = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles
local sin, cos, pi, rand, rad = math.sin, math.cos, math.pi, math.random, math.rad
local clamp, min, max = math.clamp, math.min, math.max
local UP, FLAT, ONE = V3(0, 1, 0), V3(1, 0, 1), V3(1, 1, 1)
local lp = Players.LocalPlayer
local M = {}

local Fresh = {
	tint = rgb(255, 255, 255), petal = rgb(206, 26, 60), petal2 = rgb(168, 16, 48), petal3 = rgb(126, 10, 36), blush = rgb(255, 156, 176), green = rgb(255, 255, 255),
	arc = rgb(128, 10, 36), edge = rgb(226, 44, 80), wine = rgb(58, 8, 22), smoke = rgb(70, 14, 32), gold = rgb(255, 214, 130), bright = rgb(255, 166, 184), ink = rgb(58, 6, 20),
	vine = { deep = rgb(26, 50, 30), mid = rgb(44, 84, 42), tip = rgb(116, 30, 46), leaf = rgb(66, 120, 54), leaf2 = rgb(40, 80, 42), glow = rgb(255, 84, 116), petal = rgb(206, 26, 60), dead = rgb(70, 46, 40) },
}
local Shade = { -- the pomegranate's shadow clone
	tint = rgb(150, 70, 116), petal = rgb(150, 24, 74), petal2 = rgb(112, 16, 58), petal3 = rgb(74, 10, 42), blush = rgb(255, 130, 170), green = rgb(150, 90, 130),
	arc = rgb(80, 10, 44), edge = rgb(206, 52, 110), wine = rgb(36, 6, 22), smoke = rgb(52, 12, 34), gold = rgb(255, 150, 186), bright = rgb(255, 130, 160), ink = rgb(48, 8, 28), vine = V.Look.Shadow,
}
local function lookOf(shadow) return shadow and Shade or Fresh end
local function rootOf(m) return m and m.Parent and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) end
local function own(char) return char ~= nil and char == lp.Character end
local function inEyes(char) return own(char) and mouse.firstPerson() end
local function camera() return workspace.CurrentCamera.CFrame end
local flat = Rules.flat
local function feetOf(char)
	local r, h = rootOf(char), char:FindFirstChildOfClass("Humanoid")
	return r.Position - UP * ((h and h.HipHeight > 0 and h.HipHeight or 2) + r.Size.Y / 2)
end

------------------------------------------------------------ poses (degrees, then studs)
local REST = { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 0, 0, 0 }, LeftShoulder = { 0, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } }
local CUT1 = { dur = 0.62, keys = { -- from the right across to the left, low
	{ 0, { Waist = { -6, -52, 0 }, Neck = { 6, 40, 0 }, RightShoulder = { 78, 0, 70 }, RightElbow = { 40, 0, 0 }, LeftShoulder = { 52, 0, -26 }, LeftElbow = { 50, 0, 0 }, Root = { 0, 0, 0, 0, -0.3, 0 }, LeftHip = { 48, 0, -8 }, LeftKnee = { -56, 0, 0 }, RightHip = { -20, 0, 10 }, RightKnee = { -34, 0, 0 } } },
	{ 0.04, {} },
	{ 0.13, { Waist = { -16, 50, 0 }, Neck = { 10, -38, 0 }, RightShoulder = { 84, 0, -46 }, RightElbow = { 6, 0, 0 }, LeftShoulder = { -36, 0, -34 }, LeftElbow = { 34, 0, 0 }, Root = { 0, 0, 0, 0, -0.45, -0.3 }, LeftHip = { 62, 0, -8 }, LeftKnee = { -70, 0, 0 }, RightHip = { -30, 0, 10 }, RightKnee = { -24, 0, 0 } }, true },
	{ 0.36, { Waist = { -14, 56, 0 } } },
	{ 0.62, REST },
} }
local CUT2 = { dur = 0.66, keys = { -- and back again, upwards
	{ 0, { Waist = { -14, 56, 0 }, Neck = { 8, -42, 0 }, RightShoulder = { 72, 0, -54 }, RightElbow = { 56, 0, 0 }, LeftShoulder = { -30, 0, -34 }, LeftElbow = { 40, 0, 0 }, Root = { 0, 0, 0, 0, -0.45, 0 }, RightHip = { 50, 0, 8 }, RightKnee = { -62, 0, 0 }, LeftHip = { -16, 0, -10 }, LeftKnee = { -38, 0, 0 } } },
	{ 0.04, {} },
	{ 0.13, { Waist = { 8, -46, 0 }, Neck = { 0, 36, 0 }, RightShoulder = { 118, 0, 64 }, RightElbow = { 4, 0, 0 }, LeftShoulder = { 40, 0, -20 }, LeftElbow = { 66, 0, 0 }, Root = { 0, 0, 0, 0, -0.2, -0.3 }, RightHip = { 60, 0, 8 }, RightKnee = { -62, 0, 0 }, LeftHip = { -30, 0, -8 }, LeftKnee = { -16, 0, 0 } }, true },
	{ 0.38, { Waist = { 10, -52, 0 } } },
	{ 0.66, REST },
} }
local FINISH = { dur = 0.98, fly = true, keys = { -- a spin, the dash with the blade behind him, the second spin (the turning itself: see whirl)
	{ 0, { Waist = { -10, -20, 0 }, Neck = { 4, 10, 0 }, RightShoulder = { 88, 0, 84 }, RightElbow = { 4, 0, 0 }, LeftShoulder = { 46, 0, -56 }, LeftElbow = { 50, 0, 0 }, Root = { 0, 0, 0, 0, -0.35, 0 }, LeftHip = { 40, 0, -10 }, LeftKnee = { -60, 0, 0 }, RightHip = { -12, 0, 12 }, RightKnee = { -30, 0, 0 } } },
	{ 0.16, {} },
	{ 0.24, { Waist = { -40, -24, 0 }, Neck = { 38, 16, 0 }, RightShoulder = { -52, 0, 34 }, RightElbow = { 6, 0, 0 }, LeftShoulder = { 60, 0, 16 }, LeftElbow = { 84, 0, 0 }, Root = { -14, 0, 0, 0, -0.55, 0 }, LeftHip = { 88, 0, -4 }, LeftKnee = { -84, 0, 0 }, RightHip = { -42, 0, 6 }, RightKnee = { -30, 0, 0 } } },
	{ 0.4, {} },
	{ 0.46, { Waist = { -4, -16, 0 }, Neck = { 0, 8, 0 }, RightShoulder = { 96, 0, 86 }, RightElbow = { 2, 0, 0 }, LeftShoulder = { 66, 0, -78 }, LeftElbow = { 14, 0, 0 }, Root = { 0, 0, 0, 0, -0.2, 0 }, LeftHip = { 24, 0, -14 }, LeftKnee = { -44, 0, 0 }, RightHip = { -20, 0, 14 }, RightKnee = { -40, 0, 0 } } },
	{ 0.68, { Waist = { -22, -30, 0 }, Neck = { 14, 24, 0 }, RightShoulder = { 60, 0, 78 }, Root = { 0, 0, 0, 0, -0.85, 0 }, LeftHip = { 74, 0, -12 }, LeftKnee = { -88, 0, 0 }, RightHip = { -8, 0, 14 }, RightKnee = { -76, 0, 0 } } },
	{ 0.8, {} },
	{ 0.98, REST },
} }
local function whirl(name, c, t) -- one turn at the start and one where the dash ends
	if name ~= "Root" then return nil end
	local turn = t < 0.24 and FX.out(t / 0.24) or t < Rules.SLASH.land - 0.02 and 0 or FX.out(min(1, (t - Rules.SLASH.land + 0.02) / 0.3))
	return c * A(0, turn * 2 * pi, 0)
end
local STAB = { dur = 0.55, keys = {
	{ 0, { Waist = { 4, -46, 0 }, Neck = { 0, 38, 0 }, RightShoulder = { 16, 0, 26 }, RightElbow = { 112, 0, 0 }, LeftShoulder = { 70, 0, -10 }, LeftElbow = { 40, 0, 0 }, Root = { 0, 0, 0, 0, -0.35, 0.1 }, LeftHip = { 46, 0, -6 }, LeftKnee = { -56, 0, 0 }, RightHip = { -10, 0, 8 }, RightKnee = { -44, 0, 0 } } },
	{ 0.05, {} },
	{ 0.12, { Waist = { -20, 38, 0 }, Neck = { 14, -30, 0 }, RightShoulder = { 90, 0, -18 }, RightElbow = { 0, 0, 0 }, LeftShoulder = { -40, 0, -22 }, LeftElbow = { 50, 0, 0 }, Root = { 0, 0, 0, 0, -0.6, -0.5 }, LeftHip = { 78, 0, -6 }, LeftKnee = { -76, 0, 0 }, RightHip = { -40, 0, 8 }, RightKnee = { -22, 0, 0 } }, true },
	{ 0.3, {} },
	{ 0.55, REST },
} }
local BACKSTAB = { dur = 0.85, keys = { -- one arm around the neck, the thorn from below, a twist, and away
	{ 0, { Waist = { 2, -40, 0 }, Neck = { 0, 34, 0 }, RightShoulder = { -30, 0, 22 }, RightElbow = { 100, 0, 0 }, LeftShoulder = { 96, 0, -26 }, LeftElbow = { 10, 0, 0 }, Root = { 0, 0, 0, 0, -0.5, 0 }, LeftHip = { 56, 0, -6 }, LeftKnee = { -70, 0, 0 }, RightHip = { -10, 0, 8 }, RightKnee = { -54, 0, 0 } } },
	{ 0.05, {} },
	{ 0.12, { Waist = { 6, 30, 0 }, Neck = { 4, -22, 0 }, RightShoulder = { 76, 0, -20 }, RightElbow = { 14, 0, 0 }, LeftShoulder = { 116, 0, 24 }, LeftElbow = { 66, 0, 0 }, Root = { 0, 0, 0, 0, 0.05, -0.4 }, LeftHip = { 34, 0, -8 }, LeftKnee = { -30, 0, 0 }, RightHip = { -24, 0, 8 }, RightKnee = { -10, 0, 0 } }, true },
	{ 0.26, { Waist = { 10, 40, 8 }, RightShoulder = { 88, 0, -26 } } },
	{ 0.42, { Waist = { -24, -44, 0 }, Neck = { 10, 40, 0 }, RightShoulder = { 30, 0, 66 }, RightElbow = { 10, 0, 0 }, LeftShoulder = { 30, 0, -30 }, LeftElbow = { 60, 0, 0 }, Root = { 0, 0, 0, 0, -0.8, 0.3 }, LeftHip = { 70, 0, -12 }, LeftKnee = { -88, 0, 0 }, RightHip = { 4, 0, 14 }, RightKnee = { -76, 0, 0 } } },
	{ 0.6, {} },
	{ 0.85, REST },
} }
local THROW = { dur = 0.62, fly = true, keys = { -- the rose leaves the hand while he leaps back
	{ 0, { Waist = { 8, -44, 0 }, Neck = { 0, 34, 0 }, RightShoulder = { 130, 0, 44 }, RightElbow = { 88, 0, 0 }, LeftShoulder = { 78, 0, -16 }, LeftElbow = { 16, 0, 0 }, Root = { 6, 0, 0 }, LeftHip = { 52, 0, -6 }, LeftKnee = { -60, 0, 0 }, RightHip = { -14, 0, 8 }, RightKnee = { -46, 0, 0 } } },
	{ 0.09, { Waist = { -16, 38, 0 }, Neck = { 10, -30, 0 }, RightShoulder = { 94, 0, -22 }, RightElbow = { 0, 0, 0 }, LeftShoulder = { -44, 0, -34 }, LeftElbow = { 30, 0, 0 }, Root = { 10, 0, 0 }, LeftHip = { 66, 0, -8 }, LeftKnee = { -30, 0, 0 }, RightHip = { 14, 0, 8 }, RightKnee = { -80, 0, 0 } }, true },
	{ 0.3, {} },
	{ 0.62, REST },
} }
local ARRIVE = { dur = 0.7, fly = true, keys = { -- out of the petals, low, the arm still swinging
	{ 0, { Waist = { -34, 40, 0 }, Neck = { 24, -30, 0 }, RightShoulder = { 60, 0, -40 }, RightElbow = { 40, 0, 0 }, LeftShoulder = { -20, 0, -40 }, LeftElbow = { 20, 0, 0 }, Root = { 0, 0, 0, 0, -1.1, 0 }, LeftHip = { 92, 0, -14 }, LeftKnee = { -112, 0, 0 }, RightHip = { 14, 0, 16 }, RightKnee = { -104, 0, 0 } } },
	{ 0.16, { Waist = { -26, -40, 0 }, Neck = { 20, 32, 0 }, RightShoulder = { 72, 0, 78 }, RightElbow = { 4, 0, 0 }, LeftShoulder = { 34, 0, -30 }, LeftElbow = { 60, 0, 0 } }, true },
	{ 0.4, {} },
	{ 0.7, REST },
} }

------------------------------------------------------------ petals, gold dust, shade
local function color(look, i) return i % 5 == 0 and look.blush or i % 3 == 0 and look.petal3 or i % 2 == 0 and look.petal2 or look.petal end
-- petals that burst out and sail down. o: size, power, life, up, push, from, ring (flat all around), swirl (turns around the middle), rise
local function petals(pos, n, look, o)
	o = o or {}
	local off = rand() * 6
	for i = 1, n do
		local q = V.piece("roPetal", color(look, i))
		q.p.CastShadow = false
		local s = (o.size or 0.75) * (0.65 + rand() * 0.6)
		local a = off + i / n * 2 * pi + (rand() - 0.5) * 0.5
		local d = o.ring and V3(cos(a), (o.up or 0.1) + rand() * 0.15, sin(a)) or V3(rand() - 0.5, (o.up or 0.25) + rand() * 0.6, rand() - 0.5).Unit
		local v = d * (o.power or 15) * (0.55 + rand() * 0.7) + (o.push or Vector3.zero)
		local at, ph = pos + d * (o.from or 0.5), rand() * 6
		local turn, spin = A(rand() * 6, rand() * 6, rand() * 6), V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 11
		local swirl = o.swirl or 0
		FX.run((o.life or 1.2) * (0.7 + rand() * 0.6), function(k, t, dt)
			local drag = 1 - min(1, dt * 3.2)
			v = V3(v.X * drag, max(v.Y * drag - (o.fall or 12) * dt, -4.5), v.Z * drag)
			at += (v + V3(sin(t * 4 + ph), 0, cos(t * 3.4 + ph)) * 2.4 * k) * dt
			if swirl ~= 0 then
				local r = (at - pos) * FLAT
				at += V3(-r.Z, 0, r.X) * (swirl * (1 - k) ^ 1.5 * dt) + UP * (o.rise or 0) * (1 - k) * dt
			end
			turn *= A(spin.X * dt, spin.Y * dt, spin.Z * dt)
			V.put(q, C(at) * turn, s * min(1, k * 14) * (1 - max(0, k - 0.65) / 0.35) + 0.01)
		end, function() V.drop(q) end)
	end
end
local function gold(pos, look, n, speed, size) -- pollen, just a pinch
	FX.burst(pos, n, { tex = "glow", color = look.gold, size = { { 0, size or 0.32 }, { 0.7, (size or 0.32) * 0.7 }, { 1, 0 } }, life = { 0.4, 0.95 }, speed = { speed * 0.3, speed }, spread = 180, drag = 3, accel = V3(0, -3, 0), glow = 2.6 })
end
local function shade(pos, look, n, size, speed) -- dark wisps instead of light
	FX.burst(pos, n, { tex = "smoke", color = { look.smoke, look.wine }, size = { { 0, size * 0.3 }, { 0.4, size * 0.7 }, { 1, size * 0.9 } }, fade = { { 0, 0.62 }, { 0.5, 0.78 }, { 1, 1 } }, life = { 0.35, 0.75 }, speed = { speed * 0.3, speed }, spread = Vector2.new(80, 180), drag = 4, accel = V3(0, 2, 0), spin = { -80, 80 }, add = 0, lit = 0.7, glow = 1.5 })
end

------------------------------------------------------------ the cut in the air: a wine-red sickle with a thin light edge
-- at(): its -Z is the middle of the cut. o: radius, dir (1 from right to left), tilt, turn, sweep (seconds), dur, around (how far it turns, radians), thin
local function arc(at, look, o)
	local a, e = V.piece("roArc", o.color or look.arc), V.piece("roEdge", look.edge)
	a.p.CastShadow, e.p.CastShadow, e.p.Material = false, false, Enum.Material.Neon
	local R, dir, sweep = o.radius, o.dir or 1, o.sweep or 0.13
	FX.run(o.dur or 0.32, function(k, t)
		local go = FX.out(min(1, t / sweep))
		local fade = FX.smooth((k - 0.38) / 0.62)
		local cf = at() * A(0, 0, rad(o.tilt or 0)) * A(0, dir * ((go - 1) * (o.around or 2) + fade * 0.16) + (o.turn or 0), 0)
		local r = R * (0.66 + 0.34 * go) * (1 + 0.05 * fade)
		V.put(a, cf, V3(r, r * 2.2 * (1 - 0.8 * fade), r))
		V.put(e, cf, V3(r * 1.004, r, r * 1.004))
		local clear = o.clear or 0.25
		a.p.Transparency, e.p.Transparency = clear + (1 - clear) * fade, 0.12 + 0.88 * fade
	end, function() V.drop(a) V.drop(e) end)
end
local function rings(at, look, radius, dur, high) -- two of them chase each other around, a small one inside
	for i = 0, 1 do arc(at, look, { radius = radius * (0.9 - i * 0.08), dir = 1, turn = i * pi, tilt = (i - 0.5) * 9 + (high or 0), sweep = dur * 0.62, dur = dur, around = 4.6, clear = 0.42 }) end
	arc(at, look, { radius = radius * 0.5, dir = 1, turn = 1.4, tilt = -8 + (high or 0), sweep = dur * 0.7, dur = dur * 0.9, around = 5.4, clear = 0.5, color = look.petal3 })
end

------------------------------------------------------------ what he holds: the blade or the thorn
local held = {} -- [character]
local function grip(char, H)
	if inEyes(char) then -- light and to the side
		local k = clamp((os.clock() - H.from) / 0.13, 0, 1)
		if H.kind == "roThorn" then return camera() * C(1.15 - 0.55 * k, -0.95 + 0.15 * k, -1.2 - 1.3 * k) * A(rad(-78), 0, rad(14)) end
		local w = H.dir == 0 and 0.15 or H.dir * (FX.out(k) * 2 - 1)
		return camera() * C(0.95 - 0.75 * w, -1.3, -1.7) * A(0, w * 0.95 - 0.1, 0) * A(rad(-62), 0, 0)
	end
	local h = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	if not h then return rootOf(char).CFrame end
	return h.CFrame * C(0, -h.Size.Y * (h.Name == "RightHand" and 0.2 or 0.42), 0) * A(rad(H.kind == "roThorn" and -172 or -152), 0, 0)
end
local function draw(char, kind, size, secs, look)
	local H, now = held[char], os.clock()
	if H and H.kind == kind and not H.over then
		H.till, H.from = now + secs, now
		return H
	end
	if H then H.till, H.quick = 0, true end
	H = { kind = kind, till = now + secs, from = now, dir = 0, size = size, wide = kind == "roBlade" and 1.5 or 1, next = 0 }
	held[char] = H
	local q = V.piece(kind, look.tint)
	local grow, job = 0, nil
	job = FX.run(9999, function(_, _, dt)
		local root = rootOf(char)
		if not root then job.stop = true return end
		H.over = os.clock() > H.till
		grow = clamp(grow + dt / (H.over and -0.14 or 0.09), 0, 1)
		if H.over and grow <= 0 then job.stop = true return end
		local s = max(0.02, (H.over and grow or FX.back(grow)) * H.size * (inEyes(char) and 0.54 or 1))
		local cf = grip(char, H)
		V.put(q, cf, V3(s, s, s * H.wide))
		if H.primed and os.clock() > H.next and not H.over then -- the finisher is ready: it sheds petals and gold
			H.next = os.clock() + 0.16
			local tip = (cf * C(0, s * (0.35 + rand() * 0.6), 0)).Position
			petals(tip, 1, look, { size = inEyes(char) and 0.16 or 0.42, power = 2, life = 0.9, from = 0 })
			gold(tip, look, 1, 1.5, inEyes(char) and 0.1 or 0.26)
		end
	end, function()
		if held[char] == H then held[char] = nil end
		if not H.quick and rootOf(char) then petals(q.p.Position, inEyes(char) and 2 or 5, look, { size = inEyes(char) and 0.18 or 0.45, power = 4, life = 0.8 }) end
		V.drop(q)
	end)
	return H
end

------------------------------------------------------------ a shadow of himself that falls apart into petals
local function ghost(char, look, life, shift, clear)
	if inEyes(char) and not shift then return end
	local parts = {}
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.9 and p.Name ~= "HumanoidRootPart" and (p.Parent == char or p.Parent:IsA("Accessory")) then
			local c = p:Clone()
			for _, d in ipairs(c:GetChildren()) do if d:IsA("SpecialMesh") then d.TextureId = "" else d:Destroy() end end
			if c:IsA("MeshPart") then c.TextureID = "" end
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
			c.Material, c.Color, c.Transparency, c.LocalTransparencyModifier = Enum.Material.SmoothPlastic, look.arc, clear or 0.35, 0
			if shift then c.CFrame += shift end
			c.Parent = V.folder
			parts[#parts + 1] = c
		end
	end
	FX.run(life, function(k) for _, c in ipairs(parts) do c.Transparency = (clear or 0.35) + (1 - (clear or 0.35)) * k end end, function() for _, c in ipairs(parts) do c:Destroy() end end)
end

------------------------------------------------------------ a rose that opens and closes: two kinds of petals around a tight heart
local LAYERS = { { 5, 1, 80, "petal" }, { 5, 0.84, 54, "petal2" }, { 4, 0.66, 28, "petal3" } }
local function newRose(look)
	local R = { petals = {}, heart = V.piece("roHeart", look.petal3), cup = V.piece("roSepal", look.green), look = look }
	for l, r in ipairs(LAYERS) do
		for i = 1, r[1] do R.petals[#R.petals + 1] = { q = V.piece("roPetal", look[r[4]]), a = (i + r[1] * 0.13 + r[2]) / r[1] * 2 * pi, s = r[2], lean = r[3], late = (l - 1) * 0.14 } end
	end
	return R
end
local function drawRose(R, cf, size, open)
	R.at, R.size = cf, size
	for _, w in ipairs(R.petals) do
		local o = clamp(open * 1.28 - w.late, 0, 1.08)
		local s = max(0.01, size * w.s)
		V.put(w.q, cf * A(0, w.a, 0) * C(0, 0, s * 0.1) * A(rad(-4 + w.lean * o), 0, 0), V3(s * 1.05, s, s))
	end
	V.put(R.heart, cf, max(0.01, size * 0.8))
	V.put(R.cup, cf, max(0.01, size * 0.8))
end
local function clearRose(R, clear) for _, w in ipairs(R.petals) do w.q.p.LocalTransparencyModifier = clear end R.heart.p.LocalTransparencyModifier, R.cup.p.LocalTransparencyModifier = clear, clear end
local function killRose(R, power) -- power: its petals fly off
	if R.dead then return end
	R.dead = true
	if power and R.at then petals(R.at.Position + UP * R.size * 0.4, 9, R.look, { size = clamp(R.size * 0.5, 0.35, 1.6), power = power, from = R.size * 0.3 }) end
	for _, w in ipairs(R.petals) do V.drop(w.q) end
	V.drop(R.heart) V.drop(R.cup)
end

------------------------------------------------------------ 1. THORN SLASH
function M.slash(char, step, dir, shadow)
	local root = rootOf(char)
	if not root or bits.far(root.Position, 260) then return end
	local look = lookOf(shadow)
	local H = draw(char, "roBlade", 5.4, step < 3 and Rules.SLASH.window or 1, look)
	H.primed = step == 2
	local face = CFrame.lookAt(Vector3.zero, dir).Rotation
	local low = inEyes(char) and -0.9 or 0.1
	local function at() return C((rootOf(char) or root).Position + UP * low) * face end
	if step < 3 then
		local s = step == 1 and 1 or -1
		H.dir = s
		V.pose(char, step == 1 and CUT1 or CUT2)
		FX.after(0.035, function()
			arc(function() return at() * C(0, 0, 0.8) end, look, { radius = Rules.SLASH.reach * 0.94, dir = s, tilt = step == 1 and 11 or -15 })
			petals((at() * C(0, 0, -7)).Position, 5, look, { size = 0.6, power = 5, push = at().RightVector * -s * 15 + dir * 5, life = 0.95 })
		end)
		sound("whoosh", root, 0.42, step == 1 and 1.12 or 0.98)
		sound("rustle", root, 0.22, step == 1 and 1.05 or 0.95, 0.35)
		return
	end
	local S = Rules.SLASH
	H.dir = 0
	V.pose(char, FINISH, whirl)
	rings(at, look, S.radius * 0.86, 0.32)
	petals(root.Position, 7, look, { size = 0.6, ring = true, power = 16, swirl = 5, life = 0.9 })
	sound("whoosh", root, 0.5, 0.92)
	if not shadow then
		for i = 0, 2 do FX.after(S.wind + i * 0.085, function() if rootOf(char) then ghost(char, look, 0.42, nil, 0.45) end end) end
		FX.after(S.wind, function() local r = rootOf(char) if r then shade(feetOf(char) + UP * 0.6, look, 5, 1.8, 7) sound("whoosh", r, 0.34, 0.72) end end)
	end
	FX.after(S.land, function()
		local r = rootOf(char)
		if not r then return end
		rings(at, look, S.radius, 0.42, 3)
		petals(r.Position, 16, look, { size = 0.85, ring = true, power = 24, swirl = 6, life = 1.35, up = 0.2 })
		gold(r.Position, look, 12, 15, 0.36)
		bits.wave(feetOf(char), look.edge, 5, S.radius * 2, 0.36, 1.5)
		sound("whoosh", r, 0.6, 0.8)
		sound("rustle", r, 0.45, 0.85, 0.7)
		sound("thud", r, 0.35, 0.8)
		if own(char) then FX.shake(0.16) end
	end)
end
function M.struck(models, kind, shadow) -- who was hit
	local look = lookOf(shadow)
	for i, model in ipairs(models) do
		local root = rootOf(model)
		if not root or i > 7 or bits.far(root.Position, 200) then continue end
		local _, tall = bits.sizeOf(model, root)
		local big = kind == "spin2" or kind == "step"
		if own(model) and inEyes(model) then
			FX.edge("veil", look.arc, 0.45, 0.45)
		else
			local turn = C(root.Position) * A(0, rand() * 6, 0) * A(0, 0, rad(kind == 1 and 24 or kind == 2 and -30 or 55 - rand() * 110)) * C(0, 0, tall * 0.3)
			arc(function() return turn end, look, { radius = tall * (big and 0.72 or 0.56), color = look.petal, dur = 0.26, sweep = 0.08 })
			petals(root.Position, big and 6 or 4, look, { size = 0.55, power = big and 17 or 12 })
			gold(root.Position, look, big and 6 or 3, 12, 0.3)
		end
		plant.flinch(model)
		sound("squish", root, 0.24, 0.8, 0.3)
		sound("thud", root, big and 0.42 or 0.3, 1.05)
	end
end
function M.gift(char) -- a charge comes back
	local root = rootOf(char)
	if not root then return end
	if not inEyes(char) then
		local q = V.piece("roPetal", Fresh.petal)
		FX.run(0.55, function(k)
			local r = rootOf(char)
			if not r then return end
			local a = k * 5
			V.put(q, C(r.Position + V3(cos(a), 0, sin(a)) * 2.6 * (1 - k) + UP * (-1.6 + 2 * k)) * A(k * 6, a, 0), 0.8 * min(1, k * 6) * (1 - FX.smooth((k - 0.8) / 0.2)) + 0.01)
		end, function() V.drop(q) end)
	end
	gold(root.Position - UP * (inEyes(char) and 1.6 or 0.5), Fresh, 5, 6, 0.26)
	sound("rustle", root, 0.25, 1.1, 0.25)
end

------------------------------------------------------------ 2. ROSE THORN
function M.stab(char, dir, model, back, shadow)
	local root = rootOf(char)
	if not root or bits.far(root.Position, 200) then return end
	local look = lookOf(shadow)
	V.pose(char, back and BACKSTAB or STAB)
	draw(char, "roThorn", 2.9, back and 0.2 or 0.42, look)
	sound("whoosh", root, 0.34, 1.05)
	local from = root.Position + UP * (inEyes(char) and -0.8 or 0.35)
	local to = from + dir * 6.5
	if model and rootOf(model) then to = V3(rootOf(model).Position.X, from.Y, rootOf(model).Position.Z) end
	FX.ribbon(function(t) return from:Lerp(to, clamp(t / 0.1, 0, 1)) end, 0.12, { look.edge, look.arc }, inEyes(char) and 0.2 or 0.42, 0.16, { glow = 1.8 })
end
local stuck = {} -- [model] = the thorn in its back
function M.stabbed(char, model, back, killed, shadow)
	local root = rootOf(model)
	if not root or bits.far(root.Position, 200) then return end
	local look = lookOf(shadow)
	if not back then
		if not (own(model) and inEyes(model)) then petals(root.Position, 4, look, { size = 0.45, power = 10 }) end
		plant.flinch(model)
		sound("thud", root, 0.32, 1.1)
		sound("squish", root, 0.24, 0.9, 0.3)
		return
	end
	local _, tall = bits.sizeOf(model, root)
	local size = clamp(tall * 0.55, 2.6, 6)
	plant.flinch(model)
	sound("thud", root, 0.62, 0.78)
	sound("squish", root, 0.42, 0.68, 0.5)
	local away = root.CFrame.LookVector
	if own(model) and inEyes(model) then
		FX.edge("veil", look.arc, 0.8, 0.65)
	else
		petals(root.Position, killed and 20 or 12, look, { size = 0.75, power = killed and 22 or 15, push = away * 7, life = 1.4 })
		gold(root.Position, look, killed and 18 or 10, 14, 0.36)
		shade(root.Position, look, 4, tall * 0.4, 5)
		local cf = C(root.Position) * root.CFrame.Rotation
		for i = -1, 1, 2 do arc(function() return cf * A(0, 0, rad(58 * i)) * C(0, 0, tall * 0.34) end, look, { radius = tall * 0.68, color = look.petal, dur = 0.34, sweep = 0.09 }) end
		plant.shout("BACKSTAB!", root, tall * 0.5 + 2.4, look, 190, true)
	end
	if own(char) then FX.shake(0.24) end
	if killed then
		if own(char) and not shadow then FX.after(0.25, function() M.gift(char) end) end
		return
	end
	-- the thorn stays in the wound, and petals fall from it as long as it bleeds
	local before = stuck[model]
	if before then before.till = os.clock() + Rules.THORN.bleedTime return end
	local S = { till = os.clock() + Rules.THORN.bleedTime }
	stuck[model] = S
	local q = V.piece("roThorn", look.tint)
	local next, job = 0, nil
	job = FX.run(60, function(_, t)
		local r = rootOf(model)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not r or not hum or hum.Health <= 0 or os.clock() > S.till then job.stop = true return end
		local body = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso") or r
		local cf = body.CFrame * C(0, body == r and tall * 0.08 or 0.1, min(body.Size.Z, 8) / 2 + size * 0.5) * A(rad(-96), rad(12), 0)
		V.put(q, cf, size * (1 + 0.5 * max(0, 1 - t / 0.12)))
		q.p.LocalTransparencyModifier = own(model) and inEyes(model) and 1 or 0
		if os.clock() > next then
			next = os.clock() + 0.17
			petals(cf.Position, 1, look, { size = 0.42, power = 2.5, up = 0, life = 1, push = body.CFrame.LookVector * -3 })
		end
	end, function()
		stuck[model] = nil
		petals(q.p.Position, 5, look, { size = 0.45, power = 6 })
		V.drop(q)
	end)
end

-- the veil: hardly to be seen, only a few petals drift where he goes
local veiled = {}
function M.veil(char)
	if veiled[char] or not char:GetAttribute("RoseVeil") then return end
	local mine, parts, guis, x = own(char), {}, {}, 0
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	veiled[char] = true
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then parts[#parts + 1] = d
		elseif not mine and d:IsA("BillboardGui") and d.Enabled then guis[#guis + 1] = d d.Enabled = false end
	end
	local names = hum.DisplayDistanceType
	if not mine then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
	local root = rootOf(char)
	shade(root.Position, Fresh, 7, 2.6, 6)
	petals(root.Position, 12, Fresh, { size = 0.6, power = 7, swirl = 7, rise = 3, from = 1.4, life = 1.2 })
	sound("whoosh", root, 0.3, 0.62)
	if mine then FX.edge("veil", Fresh.wine, Rules.THORN.veil * Up.sp(char, "rose_thorn"), 0.3) end
	local next, job = 0, nil
	job = FX.run(30, function(_, _, dt)
		local r = rootOf(char)
		local on = r ~= nil and char:GetAttribute("RoseVeil") ~= nil
		x = clamp(x + dt / (on and 0.18 or -0.22), 0, 1)
		if not r or not on and x <= 0 then job.stop = true return end
		if not inEyes(char) then for _, p in ipairs(parts) do p.LocalTransparencyModifier = x * (mine and 0.66 or 0.93) end end
		if on and os.clock() > next then
			next = os.clock() + (mine and 0.12 or 0.3)
			petals(r.Position + V3(rand() - 0.5, rand() * 1.5 - 1.6, rand() - 0.5) * 2, 1, Fresh, { size = 0.34, power = 1.5, life = 0.9, from = 0 })
		end
	end, function()
		veiled[char] = nil
		if rootOf(char) and not inEyes(char) then for _, p in ipairs(parts) do p.LocalTransparencyModifier = 0 end end
		for _, g in ipairs(guis) do g.Enabled = true end
		if not mine and hum.Parent then hum.DisplayDistanceType = names end
	end)
end

-- the glint: right behind an enemy, within reach, you see where the thorn would go in
local glint
function M.glint(model)
	if glint and glint.model == model then return end
	if glint then glint.job.stop = true glint = nil end
	local root = rootOf(model)
	if not root then return end
	local G = { model = model }
	glint = G
	local _, tall, _, deep = bits.sizeOf(model, root)
	local q = V.piece("roThorn", Fresh.tint)
	q.p.CastShadow = false
	local size, next = clamp(tall * 0.3, 1.5, 3.4), 0
	G.job = FX.run(9999, function(_, t)
		local r = rootOf(model)
		if not r then G.job.stop = true return end
		local beat = (t * 1.6) % 1
		local cf = r.CFrame * C(0, tall * 0.1, deep + size * (0.95 + 0.28 * (1 - FX.out(beat)))) * A(rad(-90), t * 2.2, 0)
		V.put(q, cf, size * FX.back(min(1, t / 0.14)))
		if beat < 0.2 and t > next then
			next = t + 0.3
			gold((cf * C(0, size * 0.8, 0)).Position, Fresh, 2, 2.5, 0.3)
		end
	end, function() V.drop(q) end)
	sound("knock", root, 0.12, 1.1, 0.1)
end

------------------------------------------------------------ 3. CRIMSON WALTZ
-- while the key is held: a trail of petals to where the rose will go
function M.newLine()
	local L = { list = {} }
	for i = 1, 11 do
		local q = V.piece("roPetal", i == 11 and Fresh.blush or Fresh.petal)
		q.p.CastShadow, q.p.Material = false, Enum.Material.Neon
		L.list[i] = q
	end
	L.rose = V.piece("roRose", Fresh.tint)
	L.rose.p.CastShadow = false
	function L.draw(from, to, locked, faint)
		local d, now = to - from, os.clock()
		local far = max(d.Magnitude, 0.1)
		local face = CFrame.lookAt(from, to)
		for i, q in ipairs(L.list) do
			local k = ((i - 1) / 11 + now * 0.35) % 1
			local s = (faint and 0.42 or 0.72) * min(1, k * 6, (1 - k) * 6) * clamp((far * k - 2.5) / 5, 0, 1) + 0.01
			V.put(q, face * C(sin(k * 9 + now * 3) * 0.22, -0.5 * (1 - k), -far * k) * A(rad(-90), now * 4 + i, 0), s)
			q.p.Transparency = 0.3
		end
		local s = (locked and 2.5 or 1.7) * (1 + sin(now * 7) * 0.06)
		V.put(L.rose, C(to - d.Unit * (locked and 2.4 or 0)) * CFrame.lookAt(Vector3.zero, -d.Unit).Rotation * A(rad(-90), now * 1.4, 0), s)
		L.rose.p.LocalTransparencyModifier = locked and 0.05 or 0.35
	end
	function L.kill() for _, q in ipairs(L.list) do V.drop(q) end V.drop(L.rose) end
	return L
end

local flights = {} -- [who threw it]
function M.throw(char, from, dir, shadow)
	local root = rootOf(char)
	if flights[char] then flights[char].job.stop = true end
	if bits.far(from, 260) then return end
	local look, W = lookOf(shadow), Rules.WALTZ
	if root then
		if not shadow then
			V.pose(char, THROW)
			if not inEyes(char) then petals(feetOf(char) + UP * 0.6, 5, look, { size = 0.5, ring = true, power = 9, life = 0.8 }) end
			shade(feetOf(char) + UP * 0.5, look, 4, 1.7, 6)
		end
		sound("whoosh", root, 0.45, 0.95)
	end
	local F = { pos = from, gone = 0 }
	flights[char] = F
	local q = V.piece("roRose", look.tint)
	local first, next = from, 0
	if inEyes(char) then F.pos = from - UP * 0.7 end
	F.job = FX.run(1.6, function(_, t, dt)
		if F.goal then -- the server knows where it ended
			local d = F.goal - F.pos
			local far = 230 * dt
			if d.Magnitude <= far then F.pos = F.goal F.job.stop = true else F.pos += d.Unit * far end
		elseif F.gone < W.range then
			local far = min(W.speed * dt, W.range - F.gone)
			F.pos, F.gone = F.pos + dir * far, F.gone + far
		end
		V.put(q, C(F.pos) * CFrame.lookAt(Vector3.zero, dir).Rotation * A(rad(-90), t * 15, 0), 2.1 * min(1, 0.35 + t * 8))
		q.p.LocalTransparencyModifier = own(char) and clamp(1 - (F.pos - camera().Position).Magnitude / 6, 0, 0.8) or 0
		if t > next then
			next = t + 0.035
			petals(F.pos, 1, look, { size = 0.42, power = 3, from = 0.3, life = 0.75, push = dir * 14 })
		end
	end, function()
		if flights[char] == F then flights[char] = nil end
		V.drop(q)
		if F.goal then
			petals(F.goal, F.hit and 9 or 5, look, { size = 0.6, power = 13 })
			if F.hit then
				gold(F.goal, look, 7, 11, 0.32)
				sound("thud", F.goal, 0.4, 0.95)
				sound("squish", F.goal, 0.3, 0.8, 0.3)
			else
				sound("rustle", F.goal, 0.3, 0.9, 0.4)
			end
		end
	end)
	FX.ribbon(function() return F.pos end, 0.5, { look.arc, look.wine }, 0.7, 0.18, { glow = 1, fade = 0.3 })
end
function M.land(char, pos, model)
	local F = flights[char]
	if F then F.goal, F.hit = pos, model ~= nil end
	if model then plant.flinch(model) end
end

local marks = {} -- [model]: a rosebud over the head. It loses a petal every second
function M.mark(char, model, time)
	local root = rootOf(model)
	if not root then return end
	if marks[model] then marks[model].job.stop = true end
	local look = Fresh
	local K = { rose = newRose(look) }
	marks[model] = K
	local _, tall = bits.sizeOf(model, root)
	local size = clamp(tall * 0.26, 1.4, 2.8)
	local line = own(char) and FX.beam(root.Position, root.Position, "ribbon", { look.edge, look.petal }, 0.05, 0.16, { glow = 1.3, fade = 0.55, seg = 14 }) or nil
	local drop = 1
	K.job = FX.run(time + 0.4, function(_, t)
		local r = rootOf(model)
		if not r then K.job.stop = true return end
		local at = r.Position + UP * (tall * 0.5 + 2.5 + sin(t * 2.6) * 0.16)
		drawRose(K.rose, C(at) * A(rad(8), t * 1.5, 0), size * FX.back(min(1, t / 0.2)), 0.5 - 0.4 * clamp(t / time, 0, 1) + 0.25 * max(0, 1 - t / 0.35))
		clearRose(K.rose, own(model) and inEyes(model) and 1 or 0)
		if t > drop then
			drop += 1
			petals(at, 1, look, { size = size * 0.7, power = 2, life = 1.8, fall = 7 })
		end
		if line then
			local me = rootOf(char)
			if me then
				local from = me.Position - UP * (inEyes(char) and 1.8 or 0.4)
				line.a.CFrame, line.b.CFrame = C(from), C(at)
				local far = (at - from).Magnitude > Rules.WALTZ.far
				line.beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, far and 0.9 or 0.62), NumberSequenceKeypoint.new(1, far and 0.85 or 0.4) })
			end
		end
	end, function()
		if marks[model] == K then marks[model] = nil end
		if line then line.kill() end
		killRose(K.rose, K.used and 15 or 4)
	end)
end
function M.unmark(model, how)
	local K = marks[model]
	if K then K.used = how == "used" K.job.stop = true end
end

local grown = {} -- [character]: the rose that has taken root
function M.blossom(char, pos, time)
	if grown[char] then grown[char].job.stop = true end
	if bits.far(pos, 260) then return end
	local look = Fresh
	local B = { rose = newRose(look), vines = {} }
	grown[char] = B
	local off = rand() * 6
	for i = 1, 3 do
		local a = off + i / 3 * 2 * pi
		local out = V3(cos(a), 0, sin(a))
		local side = V3(-out.Z, 0, out.X)
		B.vines[i] = { a = a, v = V.vine({ n = 9, r = 0.17, tip = 0.3, look = look.vine, thorns = 5, thorn = 0.42, leaves = 3, leaf = 0.75 }), path = function(u) return pos + out * (0.35 + 2.7 * u) + side * sin(u * 4.4) * 0.8 + UP * (sin(min(1, u * 1.15) * pi) * 1.05 - 0.12) end }
	end
	local stem = V.vine({ n = 5, r = 0.24, tip = 0.8, look = look.vine, thorns = 4, thorn = 0.4, bare = true })
	bits.mound(pos - UP * 0.15, 1.1, 1.2, look.vine)
	sound("creak", pos, 0.28, 1, 0.5)
	sound("rustle", pos, 0.4, 0.9, 0.6)
	petals(pos + UP, 5, look, { size = 0.5, power = 9 })
	local next, gone = 0.5, nil
	B.job = FX.run(time + 1.2, function(_, t)
		if B.ending and not gone then gone = t end
		local k = gone and 1 - clamp((t - gone) / 0.3, 0, 1) or 1
		if k <= 0 then B.job.stop = true return end
		local g = FX.out(min(1, t / 0.4)) * k
		for _, w in ipairs(B.vines) do w.v:draw(w.path, g) end
		stem:draw(function(u) return pos + V3(sin(t * 1.4) * 0.12 * u, u * 1.25, 0) end, g)
		local open = FX.back(clamp((t - 0.12) / 0.34, 0.01, 1)) * (1 - 0.62 * clamp(t / time, 0, 1) ^ 2) -- it closes again: so much time is left
		drawRose(B.rose, C(pos + V3(sin(t * 1.4) * 0.12, 1.3, 0)) * A(sin(t * 1.4) * 0.06, off + t * 0.35, sin(t * 1.1) * 0.06), 2.7 * g, open)
		if t > next and not gone then
			next = t + 0.42
			gold(pos + UP * 2, look, 2, 2.5, 0.32)
			petals(pos + UP * 2, 1, look, { size = 0.45, power = 3, life = 1.2 })
		end
	end, function()
		if grown[char] == B then grown[char] = nil end
		for _, w in ipairs(B.vines) do w.v:kill() end
		stem:kill()
		killRose(B.rose, B.used and 22 or 5)
	end)
end
function M.wilt(char, how)
	local B = grown[char]
	if not B then return end
	B.used, B.ending = how == "used", true
	if B.used then B.job.stop = true end
end

function M.storm(char, shadow, at) -- petals that rise in a spiral all around, with the cuts inside
	local root = rootOf(char)
	at = at or root and root.Position
	if not at or bits.far(at, 260) then return end
	local look, R = lookOf(shadow), Rules.WALTZ.stormRadius
	local eyes = inEyes(char)
	local function mid() return C(at + UP * (eyes and -1 or 0)) end
	rings(mid, look, R * 0.95, 0.46, 4)
	FX.after(0.1, function() rings(function() return mid() * C(0, eyes and -0.6 or 1.9, 0) * A(0, 1, 0) end, look, R * 0.62, 0.4, -6) end)
	petals(at - UP * 1.4, 14, look, { size = 0.8, ring = true, power = 25, swirl = 7, rise = 13, life = 1.4 })
	petals(at - UP * 0.4, 10, look, { size = 0.65, ring = true, power = 13, swirl = 9, rise = 17, life = 1.5 })
	gold(at, look, 12, 15, 0.36)
	bits.wave(at - UP * 2.4, look.edge, 5, R * 2, 0.4, 1.5)
	sound("whoosh", at, 0.55, 0.72)
	sound("rustle", at, 0.55, 0.85, 0.8)
end
function M.step(char, from, dest, model) -- gone in petals, and there
	local root = rootOf(char)
	if not root or bits.far(dest.Position, 320) and bits.far(from, 320) then return end
	local look, eyes = Fresh, inEyes(char)
	local to = dest.Position
	ghost(char, look, 0.55, from - root.Position, 0.3)
	petals(from, 10, look, { size = 0.6, power = 9, swirl = 4, life = 1.2 })
	shade(from, look, 6, 2.4, 6)
	if not eyes then
		plant.hide(char)
		FX.after(0.11, function() plant.show(char) end)
	end
	-- two dark ribbons and a line of petals show which way he went
	local way = to - from
	local side = flat(way):Cross(UP)
	for i = -1, 1, 2 do
		FX.ribbon(function(t)
			local k = FX.out(clamp(t / 0.16, 0, 1))
			return from + way * k + (side * i * 1.6 + UP * 0.8 * i) * sin(k * pi) - UP * (eyes and 1.6 or 0.2)
		end, 0.18, { look.arc, look.wine }, 0.7, 0.24, { glow = 1, fade = 0.25 })
	end
	for i = 1, clamp(math.floor(way.Magnitude / 5), 2, 9) do petals(from + way * (i / 10) - UP * 0.6, 1, look, { size = 0.5, power = 4, push = flat(way) * 9, life = 1 }) end
	sound("whoosh", from, 0.3, 0.85)
	FX.after(0.06, function()
		if not rootOf(char) then return end
		V.pose(char, ARRIVE)
		if not model then return M.storm(char, false, to) end
		draw(char, "roBlade", 5.4, 0.45, look).dir = -1
		rings(function() return C(to - UP * (eyes and 1.5 or 0.9)) * dest.Rotation end, look, Rules.WALTZ.stepRadius * 0.92, 0.34)
		petals(to, 12, look, { size = 0.65, ring = true, power = 19, swirl = 5, life = 1.1 })
		shade(to - UP * 1.6, look, 5, 2.2, 8)
		sound("whoosh", to, 0.5, 0.78)
		sound("rustle", to, 0.36, 0.95, 0.5)
	end)
end

local clinging = {} -- [model]: three petals circle around it and wait for the next hit
function M.petals(model, time)
	M.petalsOff(model)
	local root = rootOf(model)
	if not root then return end
	local look, list = Fresh, {}
	local _, tall, x, z = bits.sizeOf(model, root)
	local far = (x + z) / 2 + 1.1
	for i = 1, 3 do list[i] = V.piece("roPetal", i == 1 and look.blush or look.petal) end
	local job
	job = FX.run(time + 0.5, function(_, t)
		local r = rootOf(model)
		if not r then job.stop = true return end
		local s = clamp(tall * 0.26, 1.2, 2.8) * FX.back(min(1, t / 0.22))
		local quick = 3.2 + 2.4 * clamp(t / time, 0, 1)
		for i, q in ipairs(list) do
			local a = t * quick + i / 3 * 2 * pi
			V.put(q, C(r.Position + V3(cos(a) * far, sin(t * 2.4 + i * 2) * tall * 0.13, sin(a) * far)) * A(0, -a, 0) * A(rad(14), 0, rad(62)), s)
			q.p.LocalTransparencyModifier = own(model) and inEyes(model) and 0.7 or 0
		end
	end, function()
		if clinging[model] == job then clinging[model] = nil end
		for _, q in ipairs(list) do petals(q.p.Position, 1, look, { size = 0.6, power = 3 }) V.drop(q) end
	end)
	clinging[model] = job
end
function M.petalsOff(model) if clinging[model] then clinging[model].stop = true end end

function M.bloom(pos) -- the reward: a rose as big as a house opens under the target and lets go of all its petals
	if bits.far(pos, 320) then return end
	local look = Fresh
	local g = V.ground(pos, 3, 14) or pos - UP * 3
	local eyes = mouse.firstPerson() and (camera().Position - g).Magnitude < 16
	local size, R = eyes and 4.6 or 7.6, newRose(look)
	local turn, T = rand() * 6, 0.62
	sound("rustle", g, 0.7, 0.72, 1)
	sound("squish", g, 0.4, 0.6, 0.6)
	bits.mound(g - UP * 0.2, 2.4, 1.3, look.vine)
	FX.run(T, function(k, t)
		local up = FX.back(min(1, t / 0.24))
		local shut = FX.smooth((t - T + 0.1) / 0.1)
		drawRose(R, C(g - UP * 0.5) * A(0, turn + t * 1.3, 0), size * up * (1 + shut * 0.12), FX.back(clamp((t - 0.08) / 0.32, 0.01, 1)))
		clearRose(R, eyes and 0.35 + 0.4 * k or 0)
	end, function()
		killRose(R)
		petals(g + UP * 2.4, 24, look, { size = eyes and 0.9 or 1.5, ring = true, power = 33, up = 0.32, swirl = 2.5, from = 2.6, life = 1.9 })
		petals(g + UP * 3, 8, look, { size = eyes and 0.6 or 1.1, power = 24, up = 1.1, life = 2.1 })
	end)
	FX.after(0.1, function()
		gold(g + UP * 3, look, 26, 26, 0.55)
		bits.wave(g, look.edge, 5, Rules.WALTZ.bloomRadius * 2, 0.5, 2)
		shade(g + UP, look, 8, 4, 16)
		sound("boom2", g, 0.24, 0.85, 1)
		sound("thud", g, 0.6, 0.65)
		FX.shake(0.3, g)
	end)
	plant.shout("FULL BLOOM!", pos, 6.5, look, 270)
end

------------------------------------------------------------ moving the own hero
function M.lunge(char, dir, speed, time) -- a short push over the ground
	local root, hum = rootOf(char), char:FindFirstChildOfClass("Humanoid")
	if not root or root.Anchored or not hum or hum.WalkSpeed < 1 then return nil end
	local bv = Instance.new("BodyVelocity")
	bv.Name, bv.MaxForce, bv.P, bv.Velocity = "RoseLunge", V3(1e5, 0, 1e5), 12500, dir * speed
	bv.Parent = root
	task.delay(time, function() bv:Destroy() end)
	return bv
end
function M.slip(char, list, time) -- for a moment he passes through these enemies (not through the giants: he would end up inside)
	local root, off = rootOf(char), Instance.new("Folder")
	local mine = {}
	for _, p in ipairs(char:GetChildren()) do if p:IsA("BasePart") and (p.CanCollide or p == root) then mine[#mine + 1] = p end end
	for _, e in ipairs(list) do
		local _, tall = bits.sizeOf(e.model, e.root)
		if tall < 13 and (e.root.Position - root.Position).Magnitude < 32 then
			for _, p in ipairs(e.model:GetDescendants()) do
				if p:IsA("BasePart") and p.CanCollide then
					for _, q in ipairs(mine) do
						local n = Instance.new("NoCollisionConstraint")
						n.Part0, n.Part1, n.Parent = q, p, off
					end
				end
			end
		end
	end
	off.Name, off.Parent = "RoseSlip", char
	task.delay(time, function() off:Destroy() end)
end
function M.steady(char, dir, time) -- keeps him on his feet when the dash catches on something
	local root, hum = rootOf(char), char:FindFirstChildOfClass("Humanoid")
	local at, hold = Instance.new("Attachment"), Instance.new("AlignOrientation")
	hold.Mode, hold.Attachment0, hold.RigidityEnabled, hold.CFrame = Enum.OrientationAlignmentMode.OneAttachment, at, true, CFrame.lookAt(Vector3.zero, dir)
	at.Name, hold.Name, at.Parent, hold.Parent = "RoseSteady", "RoseSteady", root, root
	local states = { Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll }
	for _, s in ipairs(states) do hum:SetStateEnabled(s, false) end
	task.delay(time, function()
		at:Destroy() hold:Destroy()
		for _, s in ipairs(states) do hum:SetStateEnabled(s, true) end
	end)
end
function M.busy(char) -- caught, or in another shape
	local root, hum = rootOf(char), char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or root.Anchored then return true end
	for _, a in ipairs({ "FlytrapForm", "SunForm", "CannonForm", "CombatStunned", "WalnutStunned", "VineRooted", "RubyRooted" }) do if char:GetAttribute(a) then return true end end
	return false
end
function M.facing(char) -- where he wants to strike: at what the mouse points at
	local root = rootOf(char)
	local d = (mouse.aim(char) - root.Position) * FLAT
	return d.Magnitude > 2.5 and d.Unit or flat(root.CFrame.LookVector)
end
M.bits = { newRose = newRose, drawRose = drawRose, Fresh = Fresh } -- for AbilityExhibits
return M
