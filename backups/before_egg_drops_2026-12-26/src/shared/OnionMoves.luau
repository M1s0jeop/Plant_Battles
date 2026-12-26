-- OnionMoves: what the spring onion's abilities look like: Spring Onion Bounce, Onion Breath and Onion Meditation. Only used on the player's own screen.
-- The rules live in SpringOnionClient (the jump), OnionBreathHandler and OnionMeditationHandler; they announce what happens through the OnionFX
-- remote (OnionClient). What you do yourself starts at once with the key. What the stink does to your own eyes is in OnionClient.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local bits = require(RS:WaitForChild("VineMoves")).bits
local plant = require(RS:WaitForChild("TrapMoves")).bits
local mouse = require(RS:WaitForChild("BananaMoves"))
local V3, rgb, C, A = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles
local sin, cos, pi, rand, rad, exp = math.sin, math.cos, math.pi, math.random, math.rad, math.exp
local clamp, min, max = math.clamp, math.min, math.max
local UP, FLAT = V3(0, 1, 0), V3(1, 0, 1)
local lp = Players.LocalPlayer
local M = {}

M.LAUNCH = 0.35 -- the bounce lets go this long after the key

local Fresh = {
	tint = rgb(255, 255, 255), juice = rgb(236, 250, 200), glow = rgb(206, 255, 120), bright = rgb(214, 255, 110), ink = rgb(44, 74, 18), tear = rgb(170, 226, 255),
	stink = rgb(202, 224, 104), stink2 = rgb(150, 180, 74), storm = rgb(212, 224, 142), storm2 = rgb(150, 172, 96),
	stalk = { deep = rgb(240, 250, 214), mid = rgb(146, 212, 80), tip = rgb(48, 146, 56), leaf = rgb(104, 204, 58), leaf2 = rgb(58, 150, 52), glow = rgb(206, 255, 120), petal = rgb(255, 255, 240), dead = rgb(172, 150, 84) },
	root = { deep = rgb(250, 244, 222), mid = rgb(236, 220, 178), tip = rgb(206, 180, 128), leaf = rgb(104, 204, 58), leaf2 = rgb(58, 150, 52), glow = rgb(206, 255, 120), petal = rgb(255, 255, 240), dead = rgb(172, 150, 84) },
	fume = { deep = rgb(182, 204, 92), mid = rgb(212, 230, 122), tip = rgb(246, 252, 190), leaf = rgb(104, 204, 58), leaf2 = rgb(58, 150, 52), glow = rgb(206, 255, 120), petal = rgb(255, 255, 240), dead = rgb(172, 150, 84) },
}
local DARK = V.Look.Shadow
local Shade = { -- the pomegranate's shadow clone
	tint = rgb(214, 88, 124), juice = rgb(255, 160, 184), glow = rgb(255, 92, 128), bright = rgb(255, 130, 160), ink = rgb(58, 12, 30), tear = rgb(255, 150, 176),
	stink = rgb(196, 44, 92), stink2 = rgb(116, 18, 52), storm = rgb(112, 26, 56), storm2 = rgb(60, 14, 34), stalk = DARK, root = DARK, fume = DARK,
}
local function lookOf(shadow) return shadow and Shade or Fresh end

local function flat(d, other)
	d *= FLAT
	return d.Magnitude > 0.05 and d.Unit or other or V3(0, 0, -1)
end
local function rootOf(m) return m and m.Parent and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) end
local function own(char) return char == lp.Character end
local function inEyes(char) return own(char) and mouse.firstPerson() end -- you look out of this body
local function once(t, key)
	if t[key] then return false end
	t[key] = true
	return true
end

------------------------------------------------------------ poses (degrees, then studs)
local REST = { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 0, 0, 0 }, LeftShoulder = { 0, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } }
local PLANT = { dur = 0.4, fly = true, keys = { -- the spring onion goes up over the head and is rammed into the ground
	{ 0, {} },
	{ 0.15, { Waist = { 22, 0, 0 }, Neck = { 12, 0, 0 }, RightShoulder = { 172, 0, -10 }, LeftShoulder = { 172, 0, 10 }, RightElbow = { 34, 0, 0 }, LeftElbow = { 34, 0, 0 }, Root = { 0, 0, 0, 0, 0.15, 0 }, RightHip = { -10, 0, 8 }, LeftHip = { 14, 0, -8 }, RightKnee = { -18, 0, 0 }, LeftKnee = { -20, 0, 0 } } },
	{ 0.27, { Waist = { -52, 0, 0 }, Neck = { 30, 0, 0 }, RightShoulder = { 66, 0, -14 }, LeftShoulder = { 66, 0, 14 }, RightElbow = { 8, 0, 0 }, LeftElbow = { 8, 0, 0 }, Root = { 0, 0, 0, 0, -1.15, 0 }, RightHip = { 74, 0, 16 }, LeftHip = { 74, 0, -16 }, RightKnee = { -104, 0, 0 }, LeftKnee = { -104, 0, 0 } }, true },
	{ 0.35, { Root = { 0, 0, 0, 0, -1.35, 0 } } },
	{ 0.4, { Waist = { 10, 0, 0 }, RightShoulder = { 120, 0, 10 }, LeftShoulder = { 120, 0, -10 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 4 }, LeftHip = { 0, 0, -4 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } } },
} }
local SOAR = { dur = 9, fly = true, keys = { -- stretched out like an arrow
	{ 0, { Waist = { 12, 0, 0 }, Neck = { 24, 0, 0 }, RightShoulder = { 176, 0, -4 }, LeftShoulder = { -16, 0, -14 }, RightElbow = { 4, 0, 0 }, LeftElbow = { 18, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { -10, 0, 2 }, LeftHip = { 48, 0, -2 }, RightKnee = { -12, 0, 0 }, LeftKnee = { -78, 0, 0 } } },
	{ 0.3, { RightHip = { -14, 0, 2 } } },
} }
local FALL = { dur = 9, fly = true, keys = { -- looking down, arms and legs wide
	{ 0, {} },
	{ 0.35, { Waist = { -14, 0, 0 }, Neck = { -18, 0, 0 }, RightShoulder = { 60, 0, 84 }, LeftShoulder = { 60, 0, -84 }, RightElbow = { 24, 0, 0 }, LeftElbow = { 24, 0, 0 }, Root = { -16, 0, 0 }, RightHip = { 22, 0, 22 }, LeftHip = { 22, 0, -22 }, RightKnee = { -44, 0, 0 }, LeftKnee = { -44, 0, 0 } } },
} }
local LAND = { dur = 0.55, fly = true, keys = {
	{ 0, { Waist = { -34, 0, 0 }, Neck = { 20, 0, 0 }, RightShoulder = { 40, 0, -8 }, LeftShoulder = { -50, 0, -40 }, RightElbow = { 6, 0, 0 }, LeftElbow = { 14, 0, 0 }, Root = { 0, 0, 0, 0, -1.4, 0 }, RightHip = { 30, 0, 22 }, LeftHip = { 96, 0, -14 }, RightKnee = { -118, 0, 0 }, LeftKnee = { -112, 0, 0 } } },
	{ 0.2, { Root = { 0, 0, 0, 0, -1.3, 0 } } },
	{ 0.55, REST },
} }
local BITE = { dur = 1.05, keys = { -- two big bites, the rest flies over the shoulder, then the breath
	{ 0, {} },
	{ 0.1, { Waist = { 10, 0, 0 }, Neck = { 16, 0, 0 }, RightShoulder = { 78, 0, -14 }, RightElbow = { 96, 0, 0 }, LeftShoulder = { 78, 0, 14 }, LeftElbow = { 96, 0, 0 } } },
	{ 0.17, { Waist = { -12, 0, 0 }, Neck = { -12, 0, 0 }, RightElbow = { 116, 0, 0 }, LeftElbow = { 116, 0, 0 } }, true },
	{ 0.26, { Waist = { 8, 0, 0 }, Neck = { 14, 10, 0 }, RightElbow = { 100, 0, 0 }, LeftElbow = { 100, 0, 0 } } },
	{ 0.35, { Waist = { -14, 0, 0 }, Neck = { -14, -4, 0 }, RightElbow = { 118, 0, 0 }, LeftElbow = { 118, 0, 0 } }, true },
	{ 0.5, { Waist = { 24, 22, 0 }, Neck = { 26, -8, 0 }, RightShoulder = { 164, 0, 30 }, RightElbow = { 40, 0, 0 }, LeftShoulder = { 20, 0, -30 }, LeftElbow = { 50, 0, 0 } } },
	{ 0.6, { Waist = { -26, 0, 0 }, Neck = { 24, 0, 0 }, RightShoulder = { -34, 0, 34 }, LeftShoulder = { -34, 0, -34 }, RightElbow = { 34, 0, 0 }, LeftElbow = { 34, 0, 0 } }, true },
	{ 0.86, { Waist = { -22, 0, 0 } } },
	{ 1.05, { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 0, 0, 0 }, LeftShoulder = { 0, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 } } },
} }
local COUGH = { dur = 0.62, keys = {
	{ 0, {} },
	{ 0.12, { Waist = { -30, 0, 0 }, Neck = { -14, 0, 0 }, RightShoulder = { 74, 0, -26 }, RightElbow = { 118, 0, 0 }, LeftShoulder = { 26, 0, 8 }, LeftElbow = { 80, 0, 0 } }, true },
	{ 0.24, { Waist = { -18, 0, 0 }, Neck = { -4, 0, 0 } } },
	{ 0.36, { Waist = { -36, 0, 0 }, Neck = { -18, 0, 0 } }, true },
	{ 0.62, { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 0, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftShoulder = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 } } },
} }
local LOTUS = { dur = 9, fly = true, keys = { -- legs crossed, hands on the knees, floating
	{ 0, {} },
	{ 0.16, { Waist = { -24, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 60, 0, 50 }, LeftShoulder = { 60, 0, -50 }, Root = { 0, 0, 0, 0, 0.4, 0 }, RightHip = { 60, 0, 10 }, LeftHip = { 60, 0, -10 }, RightKnee = { -90, 0, 0 }, LeftKnee = { -90, 0, 0 } } },
	{ 0.4, { Waist = { 2, 0, 0 }, Neck = { -10, 0, 0 }, RightShoulder = { 36, 0, 30 }, LeftShoulder = { 36, 0, -30 }, RightElbow = { 32, 0, 0 }, LeftElbow = { 32, 0, 0 }, Root = { 0, 0, 0, 0, -1.05, 0 }, RightHip = { 78, 0, 44 }, LeftHip = { 78, 0, -44 }, RightKnee = { -122, 0, -34 }, LeftKnee = { -122, 0, 34 } } },
} }

------------------------------------------------------------ small things
local function ringOut(pos, turn, from, to, dur, o) -- a real onion ring that widens. o: look, high (how far it drifts up), thick
	o = o or {}
	local q = V.piece("onRing", (o.look or Fresh).tint)
	local spin = (rand() - 0.5) * 3
	FX.run(dur, function(k)
		local r = from + (to - from) * FX.out(k)
		V.put(q, C(pos + UP * (o.high or 0) * FX.out(k)) * turn * A(0, spin * k, 0), V3(r, min(r * 0.8, o.thick or 3) * (1 - k * k * 0.7) + 0.02, r))
		if k > 0.5 then q.p.Transparency = FX.smooth((k - 0.5) / 0.5) end
	end, function() V.drop(q) end)
end
local function chunks(pos, look, n, power, size) -- wet white bits and juice
	V.fling("onChunk", look.tint, pos, n, { size = size or 0.8, power = power, life = 0.8, up = 0.5 })
	V.fling("ccDrop", look.juice, pos, n, { size = 0.42, power = power * 0.9, life = 0.55, up = 0.4 })
end
local function skins(pos, look, n, power) V.fling("onSkin", look.tint, pos, n, { size = 0.75, power = power, life = 1.3, up = 0.9, fall = 24 }) end
local function sprouts(at, n, radius, size, look, life) -- young spring onions shoot up in a circle and go again
	local list = {}
	local off = rand() * 6
	for i = 1, n do
		local a = off + i / n * 2 * pi + (rand() - 0.5) * 0.3
		local out = V3(cos(a), 0, sin(a))
		local g = V.ground(at + out * radius, 4, 10)
		if g then list[#list + 1] = { g = g, out = out, ph = rand() * 6, h = size * (3 + rand() * 1.4), at = rand() * 0.07, v = V.vine({ n = 6, r = 0.3 * size, tip = 0.12, look = look.stalk, seg = "onTube" }) } end
	end
	FX.run(life, function(_, t)
		for _, s in ipairs(list) do
			local k = t - s.at
			local grown = FX.back(clamp(k / 0.16, 0, 1)) * (1 - FX.smooth((t - life + 0.35) / 0.35))
			local sway = sin(k * 17 + s.ph) * exp(-3.4 * max(k, 0)) * 0.8 + sin(t * 2.4 + s.ph) * 0.1
			s.v:draw(function(u) return s.g + UP * (u * s.h - 0.3) + s.out * (u * u * s.h * (0.32 + sway * 0.4)) end, max(grown, 0.001))
		end
	end, function() for _, s in ipairs(list) do s.v:kill() end end)
end
M.Look = { Fresh = Fresh, Shade = Shade }

------------------------------------------------------------ a cloud of stink on the ground
-- soft fumes that fill it up to its real edge, a few see-through lumps rolling along the rim, one curl on top
local kept = {} -- [key] = a cloud that stays as long as it is announced again
function M.cloud(pos, radius, life, shadow, key)
	if key and kept[key] then return kept[key](life) end
	if bits.far(pos, 260) then return end
	local look = lookOf(shadow)
	local near = not bits.far(pos, 120)
	local base = V.ground(pos, 3, 12) or pos
	local lumps, off = {}, rand() * 6
	local n = near and 5 or 3
	local CLEAR = 0.48
	for i = 1, n do
		local q = V.piece("onPuff", look.stink:Lerp(look.juice, rand() * 0.25))
		q.p.Transparency = CLEAR
		local s = radius * (0.34 + rand() * 0.24)
		lumps[i] = { q = q, a = off + (i + rand() * 0.4) / n * 2 * pi, r = radius - s * 0.5, s = s, ph = rand() * 6, at = 0.04 + rand() * 0.12, turn = rand() * 6 }
	end
	local curl
	if near then
		curl = V.vine({ n = 15, r = 0.2, tip = 0.35, look = look.fume, seg = "onTube" })
		for _, p in ipairs(curl.parts) do p.Transparency = 0.3 end
	end
	local a0 = FX.anchor(base + UP * 1)
	a0.Size = V3(radius * 1.35, 0.6, radius * 1.35)
	local smoke = FX.emitter(a0, { tex = "smoke", color = { look.stink:Lerp(look.juice, 0.35), look.stink, look.stink2 }, size = { { 0, radius * 0.35 }, { 0.4, radius * 0.75 }, { 1, radius * 0.95 } }, fade = { { 0, 1 }, { 0.18, 0.6 }, { 0.6, 0.74 }, { 1, 1 } }, life = { 1.1, 1.8 }, speed = { 0.3, 1.4 }, spread = 50, accel = V3(0, 0.9, 0), spin = { -35, 35 }, rate = near and 10 or 5, add = 0, glow = 1.35, shape = "Box" })
	local inside = (workspace.CurrentCamera.CFrame.Position - base - UP * 1.5).Magnitude < radius + 1.5
	smoke:Emit(inside and 2 or near and 7 or 4)
	if near then FX.emitter(a0, { tex = "glow", color = { look.juice, look.glow }, size = { { 0, 0 }, { 0.3, 0.45 }, { 1, 0 } }, life = { 0.9, 1.6 }, speed = { 1, 3 }, spread = 40, accel = V3(0, 2, 0), rate = 4, glow = 2, shape = "Box" }) end
	local cu, lean, faint = rand() * 6, rand() * 6, nil
	local bend = V3(cos(lean), 0, sin(lean))
	local stem = base + V3(cos(lean + 1.8), 0, sin(lean + 1.8)) * radius * 0.45
	local shy = 0 -- the curl draws back when the camera comes close
	local OUT = 0.75 -- fades within the last moments
	local job, now = nil, 0
	if key then kept[key] = function(more) life = max(life, now + more) end end
	job = FX.run(60, function(_, t, dt)
		now = t
		if t > life + 0.25 then job.stop = true return end
		if key and t > life - 0.5 then kept[key] = nil end
		local gone = FX.smooth((t - life + OUT - 0.25) / OUT)
		local eye = workspace.CurrentCamera.CFrame.Position
		local close = (eye - base - UP * 1.5).Magnitude < radius + 1.5 -- never a wall right before the eyes
		local clear = max(CLEAR + (1 - CLEAR) * gone, close and 0.88 or 0)
		if clear ~= faint then
			faint = clear
			for _, l in ipairs(lumps) do l.q.p.Transparency = clear end
		end
		if close ~= inside then inside = close smoke.Rate = close and 1.5 or near and 10 or 5 end -- thinner around your own eyes
		for _, l in ipairs(lumps) do
			local k = clamp((t - l.at) / 0.4, 0, 1)
			local open = k > 0 and FX.back(k) or 0
			local a = l.a + t * 0.22
			local r = l.r * (FX.out(k) + gone * 0.25)
			local s = l.s * open * (1 + 0.07 * sin(t * 2.3 + l.ph)) * (1 - 0.45 * gone) + 0.01
			V.put(l.q, C(base + V3(cos(a) * r, s * (0.27 + 0.05 * sin(t * 1.7 + l.ph)) + gone * 1.6, sin(a) * r)) * A(sin(t * 1.1 + l.ph) * 0.12, l.turn - t * 0.5, 0), V3(s, s * 0.86, s))
		end
		if curl then
			local h = radius * 0.95
			local grow = FX.smooth((t - 0.25) / 0.8)
			shy = clamp(shy + (((eye - stem) * V3(1, 0.7, 1)).Magnitude < radius * 1.35 and dt or -dt) * 6, 0, 1)
			if t < 0.25 and ((eye - stem) * V3(1, 0.7, 1)).Magnitude < radius * 1.35 then shy = 1 end
			curl:draw(function(u) -- rises in waves and rolls up at the end like in a cartoon
				local rise = min(u, 0.45) / 0.45
				local w = max(0, u - 0.45) / 0.55
				local p = stem + bend * (sin(rise * 5 - t * 2.6 + cu) * 0.75 * rise) + UP * (1 + rise * h)
				if w > 0 then
					local c = w * 5.4
					local cr = 0.95 * (1 - w * 0.62)
					p += bend * (0.95 - cos(c) * cr) + UP * (sin(c) * cr)
				end
				return p
			end, clamp(grow * (1 - shy), 0.001, 1), function() return 1 - max(gone, shy) * 0.98 end)
		end
		if t > life - 0.6 and once(lumps, "off") then for _, e in ipairs(a0:GetChildren()) do e.Enabled = false end end
	end, function()
		for _, l in ipairs(lumps) do V.drop(l.q) end
		if curl then curl:kill() end
		FX.gone(a0, 1.8)
	end)
end

------------------------------------------------------------ somebody standing in it: fumes curl around the head, the eyes run
local choking = {}
function M.choke(models)
	for _, m in ipairs(models) do
		local root = rootOf(m)
		if not root or bits.far(root.Position, 150) then continue end
		local Q = choking[m]
		if Q then
			Q.ends = Q.t + 0.85
			Q.ticks += 1
		else
			Q = { t = 0, ends = 0.85, ticks = 1, drip = 0 }
			choking[m] = Q
			local thick, tall = bits.sizeOf(m, root)
			local head = m:FindFirstChild("Head")
			local w = head and clamp(head.Size.X, 0.9, 4) or thick * 0.7
			local coils = {}
			for i = 1, 2 do
				coils[i] = V.vine({ n = 17, r = 0.05 * w + 0.04, tip = 0.3, look = Fresh.fume, seg = "onTube" })
				for _, p in ipairs(coils[i].parts) do p.Transparency = 0.25 end
			end
			local function face()
				if head and head.Parent then return head.CFrame end
				return root.CFrame * C(0, tall * 0.3, -thick * 0.3)
			end
			Q.job = FX.run(60, function(_, t)
				Q.t = t
				if t > Q.ends + 0.3 or not root.Parent then Q.job.stop = true return end
				local cf = face()
				local mine = inEyes(m)
				local on = FX.smooth(t / 0.3) * (1 - FX.smooth((t - Q.ends) / 0.3)) * (mine and 0 or 1)
				for i, c in ipairs(coils) do
					c:draw(function(u)
						local a = t * 2.6 + i * pi + u * 7.5
						local r = w * (0.82 + 0.1 * sin(u * 5 + t * 3 + i)) * (1 - 0.35 * u * u)
						return cf.Position + V3(cos(a) * r, w * (-0.75 + u * 1.7 + 0.06 * sin(t * 5 + u * 9)), sin(a) * r)
					end, max(on, 0.001), function() return 0.2 + 0.8 * on end)
				end
				if t > Q.drip and t < Q.ends and not mine then
					Q.drip = t + 0.13
					for s = -1, 1, 2 do V.fling("ccDrop", Fresh.tear, (cf * C(s * w * 0.2, w * 0.1, -w * 0.5)).Position, 1, { size = 0.2 * w + 0.06, power = 8, up = 0.7, life = 0.55, from = 0.05, push = cf.LookVector * 5 + cf.RightVector * s * 4 }) end
				end
				if m:FindFirstChild("UpperTorso") and not m:GetAttribute("IsBoss") and Q.ticks % 3 == 1 and Q.did ~= Q.ticks then
					Q.did = Q.ticks
					V.pose(m, COUGH)
					plant.puff(cf.Position + cf.LookVector * w, Fresh.stink, 2, 1.4, { speed = 5 })
				end
			end, function()
				for _, c in ipairs(coils) do c:kill() end
				if choking[m] == Q then choking[m] = nil end
			end)
		end
	end
end

------------------------------------------------------------ 1. SPRING ONION BOUNCE
-- the giant that throws you: a white bulb pops out of the ground, its stalk shoots up under the feet, the leaves fall open like a fountain
local function giant(g, look, size, height)
	local G = { bulb = V.piece("onWhite", look.tint), leaves = {}, stalk = V.vine({ n = 10, r = 0.86 * size, tip = 0.62, look = look.stalk, seg = "onTube", bare = true }) }
	local green = table.clone(look.stalk) -- the leaves start where the stalk has become green
	green.deep = look.stalk.mid
	for i = 1, 6 do G.leaves[i] = { a = i / 6 * 2 * pi + rand() * 0.4, len = size * (7.6 + rand() * 2.6), ph = rand() * 6, v = V.vine({ n = 9, r = 0.62 * size, tip = 0.08, look = green, seg = "onTube" }) } end
	local side = rand() * 6
	local bow = V3(cos(side), 0, sin(side))
	-- t: seconds since it lets go (below 0 it is still pressed together), sink: 0 to 1, away again
	function G.draw(t, sink)
		local up = t < 0 and 0.12 * FX.smooth(1 + t / 0.12) or 0.12 + 0.88 * FX.back(clamp(t / 0.15, 0, 1))
		local wob = t > 0 and sin(t * 22) * exp(-2.3 * t) + sin(t * 4.4) * 0.12 or 0
		local b = 3.5 * size * (t < 0 and FX.back(clamp(1 + t / 0.12, 0, 1)) or 1)
		local down = sink * (height * 0.3 + b)
		local flatten = 1 + (t < 0 and -0.3 or wob * 0.2) -- pressed together before the jump, wobbling after it
		local at = g + UP * (b * 0.16 - down)
		V.put(G.bulb, C(at) * A(0, side, 0), V3(b / flatten ^ 0.5, b * flatten, b / flatten ^ 0.5) + V3(0.01, 0.01, 0.01))
		local foot = at + UP * b * 0.8 * flatten
		local h = height * up * (1 - 0.75 * sink)
		local top = foot + UP * h + bow * wob * 3
		local mid = foot + UP * h * 0.5 - bow * wob * 2
		G.stalk:draw(function(u) return foot:Lerp(mid, u):Lerp(mid:Lerp(top, u), u) end, 1, function() return 1 - sink * 0.5 end)
		local open = t > 0.05 and 1 - exp(-7 * (t - 0.05)) * cos((t - 0.05) * 13) or 0 -- swept up while it shoots out, then they fall open and swing
		local grown = max(0.001, FX.smooth((t + 0.05) / 0.12) * (1 - sink * 0.6))
		for _, l in ipairs(G.leaves) do
			local out = V3(cos(l.a), 0, sin(l.a))
			local sway = sin(t * 5 + l.ph) * 0.06
			l.v:draw(function(u)
				local r = u * l.len
				return top + UP * (r * (0.94 - 0.14 * open) - r * u * u * (0.95 + sway * 2) * open) + out * (r * u ^ 0.5 * (0.16 + 0.6 * open) + u * 0.4)
			end, grown)
		end
		return top
	end
	function G.kill()
		V.drop(G.bulb)
		G.stalk:kill()
		for _, l in ipairs(G.leaves) do l.v:kill() end
	end
	return G
end

local function burstOut(g, look, size) -- the moment it lets go
	V.dirt(g, 1.9 * size, 8)
	bits.mound(g, 2.9 * size, 1.9, look == Shade and V.Look.Shadow or V.Look.Garden)
	bits.wave(g, look.glow, 3, 30 * size, 0.45, 2.6)
	ringOut(g + UP * 0.6, CFrame.identity, 2, 10 * size, 0.55, { look = look, high = 0.8, thick = 6 })
	ringOut(g + UP * 1, CFrame.identity, 1.5, 6 * size, 0.7, { look = look, high = 3, thick = 5 })
	chunks(g + UP, look, 6, 26 * size)
	V.leaves(g + UP * 2, 8, { look = look.stalk, power = 24 * size, up = 0.9 })
	V.sparkle(g + UP * 2, look, 12, 0.9)
end

local function landed(char, root, look, k) -- k: how hard, 0 to 1
	local g = V.ground(root.Position, 2, 12)
	if not g then return end
	V.pose(char, LAND)
	bits.wave(g, look.glow, 2, 14 + 24 * k, 0.45, 2.4)
	ringOut(g + UP * 0.4, CFrame.identity, 1.5, 5 + 6 * k, 0.5, { look = look, high = 0.4, thick = 3 + 3 * k })
	V.dirt(g, 0.8 + k, 4 + math.floor(4 * k))
	if not inEyes(char) then sprouts(g, 7, 3.6 + 2.4 * k, 0.8 + 0.4 * k, look, 0.95) end
	V.leaves(g + UP, 5, { look = look.stalk, power = 14 + 8 * k, up = 0.5 })
	FX.sound("thud", root, 0.8, 0.85)
	FX.sound("mush", root, 0.5, 0.8)
	FX.shake((own(char) and 0.3 or 0.15) + 0.3 * k, g)
end

-- o = { shadow, still = nobody flies }
function M.bounce(char, o)
	o = o or {}
	local root, hum = rootOf(char), char:FindFirstChildOfClass("Humanoid")
	if not root then return end
	local look = lookOf(o.shadow)
	local start = root.Position
	local g = V.ground(start, 2, 14) or start - UP * 3
	local mine = own(char)
	if not o.still then V.pose(char, PLANT) end
	FX.sound("rustle", root, 0.6, 1.1, 0.4)

	-- the one in the hands
	local held = { V.piece("onWhite", look.tint) }
	for i = 1, 3 do held[i + 1] = V.vine({ n = 5, r = 0.15, tip = 0.15, look = look.stalk, seg = "onTube" }) end
	FX.run(0.29, function(_, t)
		local a, b = V.hand(char, "Right"), V.hand(char, "Left")
		if not a or not b then return end
		local at = (a + b) / 2
		local fwd = flat(root.CFrame.LookVector)
		local s = 1.5 * FX.back(min(1, t / 0.1)) * (inEyes(char) and 0.01 or 1) + 0.01
		local down = (-UP + fwd * (t < 0.15 and 0.9 or 0.25)).Unit -- the roots point where it will go
		local side = fwd:Cross(UP)
		V.put(held[1], CFrame.fromMatrix(at, side, -down), s)
		for i = 1, 3 do
			local lean = (side * (i - 2) * 0.4 + fwd * (i % 2) * 0.25)
			held[i + 1]:draw(function(u) return at - down * (s * 0.7 + u * s * 1.7) + lean * (u * u * s * 1.4) end, 1, function() return s / 1.5 end)
		end
	end, function()
		V.drop(held[1])
		for i = 2, 4 do held[i]:kill() end
	end)

	local size = o.still and 0.7 or 1
	local G, done
	local tall = o.still and 7 or 13
	local STAY = 1.25
	FX.after(0.23, function()
		if not root.Parent then return end
		g = V.ground(root.Position, 2, 14) or g -- where the feet are now
		V.dirt(g, 1, 4)
		FX.sound("dirt", g, 0.7, 1)
		FX.sound("creak2", g, 0.6, 0.9, 0.5)
		G = giant(g, look, size, tall)
		FX.run(0.12 + STAY + 0.5, function(_, t)
			local k = t - (M.LAUNCH - 0.23)
			if k > 0 and once(G, "go") then
				burstOut(g, look, size)
				FX.sound("whoosh", g, 0.9, 0.7)
				FX.sound("boom2", g, 0.45, 1.25, 0.6)
				FX.sound("squish", g, 0.7, 0.8)
				FX.shake(mine and 0.6 or 0.35, g)
			end
			G.draw(k, FX.smooth((k - STAY) / 0.45))
		end, function() G.kill() end)
	end)
	if o.still or not hum then return end

	-- the flight
	FX.after(M.LAUNCH, function()
		if not root.Parent or hum.Health <= 0 then return end
		local from = root.Position.Y
		local rings, falling, fastest, was = { 10, 26, 46, 70, 98, 130, 166 }, false, 0, 0
		V.pose(char, SOAR, function(name, c, t)
			if name == "Root" and t < 0.7 then return c * A(0, 4 * pi * FX.out(t / 0.7), 0) end -- two turns on the way up
		end)
		local go = os.clock()
		for s = -1, 1, 2 do
			FX.ribbon(function() return root.Parent and root.Position + V3(cos((os.clock() - go) * 15 + s) * s * 1.7, -2.4, sin((os.clock() - go) * 15 + s) * s * 1.7) or g end, 1.5, { look.juice, look.stalk.mid }, 1.1, 0.4, { glow = 2.2, fade = 0.1 })
		end
		local kick
		if mine and not FX.cam then -- the view opens up for a moment
			local t0 = os.clock()
			kick = function(real, fov) return real, fov + 16 * exp(-2.6 * (os.clock() - t0)) * min(1, (os.clock() - t0) / 0.06) end
			FX.cam = kick
			FX.after(1.6, function() if FX.cam == kick then FX.cam = nil end end)
		end
		local job
		job = FX.run(12, function(_, t)
			if not root.Parent or hum.Health <= 0 then job.stop = true return end
			local vy, high = root.AssemblyLinearVelocity.Y, root.Position.Y - from
			if rings[1] and high > rings[1] then
				table.remove(rings, 1)
				ringOut(root.Position - UP * 2.5, A((rand() - 0.5) * 0.3, 0, (rand() - 0.5) * 0.3), 1.2, 5.6, 0.75, { look = look, thick = 4 })
				V.leaves(root.Position - UP * 3, 2, { look = look.stalk, power = 9 })
			end
			if t > 0.35 and vy < 0 and not falling then
				falling = true
				V.pose(char, FALL, function(name, c, s)
					if name:find("Shoulder") then return c * A(sin(s * 15 + #name) * 0.16, 0, 0) end
				end)
			end
			if falling then
				fastest = max(fastest, -vy)
				if (was < -35 and vy > -12) or hum.FloorMaterial ~= Enum.Material.Air then
					job.stop = true
					done = true
					landed(char, root, look, clamp(fastest / 300, 0.15, 1))
				end
			elseif t > 1 and hum.FloorMaterial ~= Enum.Material.Air then job.stop = true end -- held down by something
			was = vy
		end, function()
			if not done and char.Parent then V.pose(char, { dur = 0.1, keys = { { 0, {} }, { 0.1, REST } } }) end
		end)
	end)
end

------------------------------------------------------------ 2. ONION BREATH
local breathing = {}
function M.breath(char, secs, shadow)
	local root, hum = rootOf(char), char:FindFirstChildOfClass("Humanoid")
	if not root then return end
	local look = lookOf(shadow)
	local head = char:FindFirstChild("Head")
	local B = { t = 0 }
	if breathing[char] then breathing[char].over = true end
	breathing[char] = B
	if hum then V.pose(char, BITE) end
	local function mouth() return (head and head.Parent and head.CFrame or root.CFrame * C(0, 1.6, 0)) * C(0, -0.35, -0.75) end
	local whole, half = V.piece("onBulb", look.tint), nil
	local lines = {}
	for i = 1, 3 do
		lines[i] = { a = (i - 2) * 1.5 + pi / 2, ph = rand() * 6, h = 3 + rand() * 1.2, v = V.vine({ n = 9, r = 0.15, tip = 0.3, look = look.fume, seg = "onTube" }) }
		for _, p in ipairs(lines[i].v.parts) do p.Transparency = 0.1 end
	end
	local puffs, nextPuff = {}, 0.62
	local vel = Vector3.zero
	local function puff(cf, first, big)
		if #puffs > 14 then return end
		local q = V.piece("onPuff", look.stink:Lerp(look.juice, rand() * 0.5))
		q.p.Transparency = 0.35
		local d = (cf.LookVector + V3(rand() - 0.5, rand() * 0.5 - 0.1, rand() - 0.5) * (big and 0.9 or 0.5)).Unit
		puffs[#puffs + 1] = { q = q, p = cf.Position, v = d * (big and 17 or 8) * (0.7 + rand() * 0.6) + root.AssemblyLinearVelocity * FLAT * 0.6, t = 0, s = (big and 2.3 or 1.35) * (0.7 + rand() * 0.6) * (first and 0.45 or 1), r = rand() * 6, life = 0.75 + rand() * 0.4 }
	end
	local function bite(cf, first)
		chunks(cf.Position, look, first and 3 or 6, 15, 0.55)
		skins(cf.Position, look, 2, 9)
	end
	B.job = FX.run(secs + 1.2, function(_, t, dt)
		B.t = t
		if B.over or not root.Parent or (hum and hum.Health <= 0) then B.job.stop = true return end
		local first = inEyes(char)
		local cam = workspace.CurrentCamera.CFrame
		-- the onion: two bites, then it goes over the shoulder
		if t < 0.52 then
			local cf
			if first then cf = cam * C(0.9, -1.35, -2.6) * A(0.5, 0, 0)
			else
				local m = mouth()
				local a, b = V.hand(char, "Right") or m.Position, V.hand(char, "Left") or m.Position
				cf = CFrame.lookAt((a + b) / 2 * 0.55 + (m.Position + m.LookVector * 0.55) * 0.45, m.Position) * A(-0.5, 0, 0)
			end
			local s = 1.5 * FX.back(min(1, t / 0.1)) * (first and 0.55 or 1)
			if t > 0.17 and once(B, "b1") then
				bite(cf, first)
				V.drop(whole)
				half = V.piece("onHalf", look.tint)
				FX.sound("chomp2", root, 0.8, 0.95)
			end
			if t > 0.35 and once(B, "b2") then
				bite(cf, first)
				FX.sound("munch", root, 0.8, 0.9, 0.5)
			end
			if half then V.put(half, cf * A(-0.9, 0, 0), s * (t > 0.35 and 0.8 or 1)) else V.put(whole, cf, s) end
		elseif once(B, "away") then
			if half then V.drop(half) end
			if not first then V.fling("onHalf", look.tint, root.Position + UP * 2.5 - root.CFrame.LookVector * 1.5, 1, { size = 1.2, power = 12, life = 1, up = 1.2, push = -root.CFrame.LookVector * 14 }) end
		end
		-- the breath
		if t > 0.6 and once(B, "burp") then
			local cf = first and cam * C(0, -1.7, -3) or mouth()
			for _ = 1, first and 5 or 8 do puff(cf, first, true) end
			FX.sound("burp", root, 0.75, 0.85)
			if not first and not shadow then plant.shout("BUUURP!", root, 4.6, look, 210, true) end
			FX.shake(own(char) and 0.2 or 0.1, root.Position)
			local g = V.ground(root.Position, 2, 10)
			if g then bits.wave(g, look.glow, 3, 24, 0.5, 1.8) end
		end
		if t > nextPuff and t < secs then
			nextPuff = t + (first and 0.3 or 0.17)
			puff(first and cam * C(rand() - 0.5, -2.2, -4) or mouth(), first)
		end
		for i = #puffs, 1, -1 do
			local p = puffs[i]
			p.t += dt
			local k = p.t / p.life
			if k >= 1 then
				V.drop(p.q)
				table.remove(puffs, i)
			else
				p.v = p.v * (1 - min(1, 2.4 * dt)) + UP * 3 * dt
				p.p += p.v * dt
				V.put(p.q, C(p.p) * A(0, p.r + p.t * 2, 0), p.s * (0.12 + 0.88 * FX.out(min(1, k * 1.6))) * (1 - 0.6 * FX.smooth((k - 0.6) / 0.4)) + 0.01)
				if k > 0.4 then p.q.p.Transparency = 0.35 + 0.65 * (k - 0.4) / 0.6 end
			end
		end
		-- you can see it: three wavy lines over the shoulders
		vel = vel:Lerp(root.AssemblyLinearVelocity * FLAT, min(1, dt * 6))
		local on = first and 0.001 or max(0.001, FX.smooth((t - 0.6) / 0.5) * (1 - FX.smooth((t - secs + 0.2) / 0.5)))
		local top = root.CFrame * C(0, 1, 0.7)
		for i, l in ipairs(lines) do
			local out = top:VectorToWorldSpace(V3(cos(l.a), 0, sin(l.a)))
			local side = V3(-out.Z, 0, out.X)
			l.v:draw(function(u)
				return top.Position + out * (0.7 + u * 0.8) + side * (sin(u * 8 - t * 6 + l.ph) * 0.38 * (0.3 + u)) + UP * (u * l.h) - vel * (u * u * 0.09)
			end, on, function(u) return (0.4 + 0.6 * sin(min(1, u * 1.1) * pi)) * on ^ 0.5 end)
		end
	end, function()
		if breathing[char] == B then breathing[char] = nil end
		if whole.p.Parent then V.drop(whole) end
		if half then V.drop(half) end
		for _, l in ipairs(lines) do l.v:kill() end
		for _, p in ipairs(puffs) do V.drop(p.q) end
	end)
end
function M.breathEnd(char) if breathing[char] then breathing[char].over = true end end

------------------------------------------------------------ 3. ONION MEDITATION
local storms = {} -- [character]
function M.storm(char, center, secs, radius, height, shadow, sure)
	local root, hum = rootOf(char), char:FindFirstChildOfClass("Humanoid")
	if not root then return end
	if storms[char] and not storms[char].ending then -- the server says yes to what you have started yourself
		storms[char].sure = true
		return
	end
	local look = lookOf(shadow)
	local S = { t = 0, sure = sure, hit = -9, center = center }
	storms[char] = S
	if own(char) and hum and not mouse.firstPerson() then -- step back, so that you see your own storm
		S.cam = true
		plant.camOut(hum, 27, 6)
	end
	local g = V.ground(center, 2, 14) or center - UP * 3
	local face = flat(root.CFrame.LookVector)
	local yaw = math.atan2(face.X, face.Z)
	if hum then S.pose = V.pose(char, LOTUS, function(name, c, t)
		if name == "Waist" then return c * A(sin(t * 3) * 0.03, 0, 0) end
	end, true) end

	-- the lotus of onion layers
	local outer, inner = {}, {}
	for i = 1, 7 do outer[i] = { q = V.piece("onShell", look.tint), a = yaw + i / 7 * 2 * pi } end
	for i = 1, 6 do
		inner[i] = { q = V.piece("onShell", look.tint), a = yaw + (i + 0.5) / 6 * 2 * pi, clear = 0 }
	end
	local roots = {}
	for i = 1, 8 do
		local a = i / 8 * 2 * pi + rand() * 0.4
		roots[i] = { out = V3(cos(a), 0, sin(a)), len = 6 + rand() * 4, ph = rand() * 6, v = V.vine({ n = 8, r = 0.42, tip = 0.12, look = look.root, seg = "onTube" }) }
	end
	local rings = {}
	for i = 1, 3 do rings[i] = V.piece("onRing", look.tint) end
	local edge = FX.disc("ring", C(g + UP * 0.25), radius * 2.29, look.glow, { glow = 2.2, fade = 1 })
	local fumes = {}
	for i = 1, 4 do
		fumes[i] = V.vine({ n = 22, r = 0.3, tip = 0.5, look = look.fume, seg = "onTube", lazy = true }) -- made one after the other, just before they climb
	end
	-- the cloud
	local top = g + UP * height
	local sky, far = {}, bits.far(center, 200)
	for i = 1, far and 9 or 15 do
		local ring = i == 1 and 0 or i <= 6 and 1 or 2
		local n = ring == 1 and 5 or far and 3 or 9
		local a = i / n * 2 * pi + ring
		local dark = rand()
		local color = look.storm:Lerp(look.storm2, dark)
		sky[i] = { color = color, a = a, r = radius * (ring == 0 and 0 or ring == 1 and 0.36 or 0.7) + (rand() - 0.5) * 2, s = radius * (ring == 2 and 0.55 or 0.68) * (0.85 + rand() * 0.35), y = (ring == 2 and -0.6 or 1.2) + rand() * 1.5, ph = rand() * 6, at = 0.42 + ring * 0.08 + rand() * 0.1, flash = -9 }
	end
	local cloudy = FX.anchor(top - UP * 1.5)
	cloudy.Size = V3(radius * 1.8, 3, radius * 1.8)
	local rain = FX.emitter(cloudy, { tex = "glow", color = { look.juice, look.stink }, size = 0.5, squash = -2.2, rot = { 0, 0 }, orient = "VelocityParallel", fade = { { 0, 0.35 }, { 0.8, 0.45 }, { 1, 1 } }, life = { 0.5, 0.6 }, speed = { 34, 42 }, spread = 2, face = Enum.NormalId.Bottom, rate = 60, shape = "Box" })
	local mist = FX.emitter(cloudy, { tex = "smoke", color = { look.storm, look.storm2 }, size = { { 0, 6 }, { 1, 13 } }, fade = { { 0, 1 }, { 0.3, 0.5 }, { 0.6, 0.62 }, { 1, 1 } }, life = { 1.4, 2.2 }, speed = { 1, 3 }, spread = 180, spin = { -30, 30 }, rate = 14, add = 0, glow = 1.3, shape = "Box" })
	rain.Enabled, mist.Enabled = false, false

	bits.mound(g, 3.4, 1.2, shadow and V.Look.Shadow or V.Look.Garden)
	V.dirt(g, 1.3, 6)
	FX.sound("rustle", root, 0.5, 0.8, 0.8)
	FX.sound("dirt", g, 0.5, 0.9)
	local nextFlash = 1.1
	S.job = FX.run(secs + 3, function(_, t)
		S.t = t
		if not S.ending and (not root.Parent or (hum and hum.Health <= 0) or t > secs + 0.5 or (not S.sure and t > 1)) then M.stormEnd(char) end
		local e = S.ending and t - S.ending or 0
		if e > 0.9 then S.job.stop = true return end
		local away = FX.smooth(e / 0.7)
		local first = inEyes(char)
		local breath = sin(t * 3)
		local hit = exp(-7 * (t - S.hit))

		-- layers: a bud shuts around the hero, then blooms; it draws together when it is hit
		local bud = FX.back(clamp((t - 0.05) / 0.3, 0, 1))
		local bloom = t > 0.62 and 1 - exp(-6 * (t - 0.62)) * cos((t - 0.62) * 11) or 0
		for i, p in ipairs(outer) do
			local lean = rad(-4 + 62 * (first and 1 or bloom) + 3 * breath - (first and 0 or 12) * hit) + away * 0.5
			local s = 6.4 * bud * (1 - 0.55 * away) + 0.01
			V.put(p.q, C(g + UP * (0.1 - away * 2.2)) * A(0, p.a, 0) * C(0, 0, 0.5) * A(lean, 0, 0), V3(s * 1.05, s, s))
		end
		for i, p in ipairs(inner) do
			local lean = rad(first and 72 + 3 * breath or -2 + 36 * bloom + 4 * breath - 30 * hit) + away * 1.6
			local s = 7.4 * bud * (1 - 0.2 * away) + 0.01
			V.put(p.q, C(g + UP * (0.35 + 0.12 * breath + away * 1.5)) * A(0, p.a + t * 0.12, 0) * C(0, 0, 0.35 + away * 3) * A(lean, 0, 0), s)
			local clear = max(0.48 * FX.smooth((t - 0.6) / 0.5) - 0.44 * hit, away)
			if math.abs(clear - p.clear) > 0.02 or (away == 1 and p.clear ~= 1) then p.clear, p.q.p.Transparency = clear, clear end
		end
		-- roots hold it to the ground
		local dig = clamp(FX.out(clamp((t - 0.12) / 0.45, 0, 1)) * (1 - away), 0.001, 1)
		for _, r in ipairs(roots) do
			local side = V3(-r.out.Z, 0, r.out.X)
			r.v:draw(function(u) return g + r.out * (1 + u * r.len) + side * (sin(u * 6 + r.ph + sin(t * 1.3) * 0.3) * 0.7 * u) + UP * (0.95 * sin(min(1, u * 1.06) * pi) * (0.6 + 0.4 * sin(u * 9 + r.ph)) + 0.1 - u * 0.35) end, dig)
		end
		-- three onion rings turn around him
		local spin = FX.smooth((t - 0.55) / 0.5)
		for i, q in ipairs(rings) do
			local r = (4.6 + i * 1.15) * spin * (1 + away * 1.6) + 0.01
			local tilt = first and 0.03 or 0.12 + i * 0.05 -- low when you look out of it yourself
			V.put(q, C(g + UP * (first and 0.3 + i * 0.2 or 1 + i * 0.75 + 0.2 * sin(t * 2 + i))) * A(sin(t * 1.4 + i * 2.1) * tilt, t * (i % 2 == 0 and -0.8 or 0.9), cos(t * 1.4 + i * 2.1) * tilt), V3(r, 1.5 * spin * (1 - away) + 0.01, r))
			if away > 0 then q.p.Transparency = away end
		end
		edge.set(nil, 1 - 0.55 * FX.smooth((t - 0.6) / 0.4) * (0.8 + 0.2 * breath) * (1 - away), t * 14)
		-- the stink climbs up and becomes a cloud
		if not S.risen then
			local up = FX.out(clamp((t - 0.2) / 0.5, 0, 1))
			local thin = 1 - FX.smooth((t - 0.95) / 0.6)
			for i, f in ipairs(fumes) do
				if not f.built then
					if t < 0.02 + i * 0.035 then continue end
					f:build()
					for _, p in ipairs(f.parts) do p.Transparency = 0.1 end
				end
				f:draw(function(u)
					local a = i / 4 * 2 * pi + u * 6.5 + t * 2.4
					local r = 3.4 + sin(u * pi) * 2.6 + u * 2
					return g + V3(cos(a) * r, 0.4 + u * (height - 1), sin(a) * r)
				end, max(up, 0.001), function() return max(0.02, thin) end)
			end
			if t > 1.55 or S.ending then
				S.risen = true
				for _, f in ipairs(fumes) do f:kill() end
			end
		end
		if t > 0.55 and once(S, "cloud") then
			rain.Enabled, mist.Enabled = true, true
			FX.sound("boom2", cloudy, 0.3, 0.6, 1.2)
		end
		for _, p in ipairs(sky) do
			if not p.q then
				if t < p.at - 0.03 then continue end
				p.q = V.piece("onPuff", p.color)
			end
			local open = t > p.at and FX.back(clamp((t - p.at) / 0.5, 0, 1)) or 0
			local a = p.a + t * 0.3
			local s = p.s * open * (1 + 0.05 * sin(t * 2 + p.ph)) * (1 + 0.15 * away) + 0.01
			if away > 0 or not p.soft then p.soft, p.q.p.Transparency = true, 0.2 + 0.8 * away end
			V.put(p.q, C(top + V3(cos(a) * p.r, p.y + 0.4 * sin(t * 1.4 + p.ph) + away * 3, sin(a) * p.r)) * A(0, p.ph - t * 0.4, 0), V3(s, s * 0.8, s))
			local fl = exp(-9 * (t - p.flash))
			if fl > 0.02 or p.lit then
				p.lit = fl > 0.02
				p.q.p.Color = p.color:Lerp(look.glow, p.lit and fl * 0.8 or 0)
			end
		end
		if t > nextFlash and not S.ending then -- lightning inside the cloud
			nextFlash = t + 0.45 + rand() * 0.6
			local one, two = sky[rand(1, #sky)], sky[rand(1, #sky)]
			one.flash, two.flash = t, t
			if not far and one.q and two.q then
				local a, b = one.q.p.Position - UP * 3.4, two.q.p.Position - UP * 3.4
				if (a - b).Magnitude > 4 then FX.bolt(a, b, look.glow, 2.2, 0.2) end
				FX.light(a, look.glow, 40, 0.6, 0.25)
			end
		end
	end, function()
		for _, p in ipairs(outer) do V.drop(p.q) end
		for _, p in ipairs(inner) do V.drop(p.q) end
		for _, r in ipairs(roots) do r.v:kill() end
		for _, q in ipairs(rings) do V.drop(q) end
		for _, f in ipairs(fumes) do f:kill() end
		for _, p in ipairs(sky) do if p.q then V.drop(p.q) end end
		edge.kill()
		FX.gone(cloudy, 1.5)
		if S.pose then S.pose.stop() end
		if storms[char] == S then storms[char] = nil end
	end)
end
function M.stormEnd(char)
	local S = storms[char]
	if not S or S.ending then return end
	S.ending = S.t
	if S.pose then S.pose.stop() end
	S.pose = nil
	if S.cam then plant.camBack() end
	local root = rootOf(char)
	if root and S.sure then
		local g = V.ground(S.center, 2, 14) or S.center - UP * 3
		local look = Fresh
		if char:GetAttribute("IsShadowClone") then look = Shade end
		ringOut(g + UP * (inEyes(char) and 0.3 or 1.6), CFrame.identity, 3, 12, 0.55, { look = look, thick = inEyes(char) and 2 or 4 })
		V.leaves(g + UP * 3, 8, { look = look.stalk, power = 20, up = 0.6 })
		skins(g + UP * 3, look, 5, 18)
		FX.sound("rustle", root, 0.5, 1.1, 0.4)
	end
end
function M.stormHit(char) -- the layers took most of a blow
	local S = storms[char]
	local root = rootOf(char)
	if not S or not root or S.t - S.hit < 0.12 then return end
	S.hit = S.t
	skins(root.Position + UP, Fresh, 3, 16)
	V.fling("onChunk", Fresh.tint, root.Position + UP, 2, { size = 0.7, power = 18, life = 0.7 })
	FX.sound("mush", root, 0.5, 1)
end

-- one onion out of the cloud
local dropping = {}
function M.drop(id, from, speed, shadow)
	if bits.far(from, 260) then return end
	local look = lookOf(shadow)
	local q = V.piece("onBulb", look.tint)
	local D = { q = q, look = look }
	dropping[id] = D
	local g = V.ground(from, 0, 60)
	local a, b = rand() * 6, rand() * 6
	local mark = g and FX.disc("glow", C(g + UP * 0.12), 2, rgb(20, 34, 8), { glow = 1, fade = 0.4 })
	FX.ribbon(function() return q.p.Parent and q.p.Position + UP * 0.8 or D.last or from end, 0.6, { look.stink, look.stink2 }, 1.9, 0.28, { glow = 1.4, fade = 0.25 })
	D.job = FX.run(1.4, function(_, t)
		local p = from - UP * speed * t
		if g and p.Y < g.Y + 1 then p = V3(p.X, g.Y + 1, p.Z) end
		D.last = p
		local s = 3 * min(1, 0.4 + t / 0.1)
		V.put(q, C(p) * A(sin(t * 9 + a) * 0.5, b + t * 7, cos(t * 8 + a) * 0.4), V3(s * 0.92, s * 1.12, s * 0.92)) -- pulled long by the speed
		if mark then mark.set(2 + 5 * min(1, t / 0.35), 0.75 - 0.45 * min(1, t / 0.35)) end
	end, function()
		dropping[id] = nil
		V.drop(q)
		if mark then mark.kill() end
	end)
end
function M.splat(id, pos, direct, model, shadow)
	local D = dropping[id]
	if D then D.job.stop = true end
	if bits.far(pos, 220) then return end
	local look = lookOf(shadow)
	local q = V.piece("onBulb", look.tint) -- squashed flat for a blink
	local yaw = rand() * 6
	FX.run(0.11, function(k) V.put(q, C(pos + UP * 0.5) * A(0, yaw, 0), V3(3 + 2.6 * k, 3 - 2.6 * k, 3 + 2.6 * k)) end, function() V.drop(q) end)
	for i = 1, 3 do -- it falls apart into its rings
		local d = V3(rand() - 0.5, 0, rand() - 0.5)
		ringOut(pos + UP * (0.3 + i * 0.35), A(d.X * 0.9, 0, d.Z * 0.9), 0.8, (direct and 2.6 or 2) + i * 0.75, 0.42 + i * 0.09, { look = look, high = 1 + i * 0.8, thick = 3 })
	end
	chunks(pos + UP * 0.5, look, direct and 7 or 4, direct and 24 or 18, 0.75)
	skins(pos + UP * 0.5, look, 3, 14)
	bits.wave(pos, look.glow, 1, direct and 13 or 9, 0.32, 1.8)
	FX.sound("splat", pos, direct and 0.7 or 0.4, 0.8 + rand() * 0.2)
	if direct then
		FX.sound("mush", pos, 0.7, 0.75)
		FX.flare(pos + UP, look.glow, 6, 0.2)
		plant.flinch(model)
		if model == lp.Character then FX.shake(0.5, pos) end
	end
	FX.shake(0.12, pos)
end
return M
