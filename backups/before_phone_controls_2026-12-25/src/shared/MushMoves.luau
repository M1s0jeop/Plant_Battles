-- MushMoves: what the mushroom's abilities look like: Mushroom Cloud, Spore Guillotine and Puff Mine. Only used on the player's own screen.
-- The rules live in MushroomHandler, SporeGuillotineHandler and PuffMineHandler (numbers in MushRules); they announce what happens through the
-- MushFX remote (MushFXClient). A mine is a tagged model the server only gives a body for hits; it gets its face here.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local bits = require(RS:WaitForChild("VineMoves")).bits
local plant = require(RS:WaitForChild("TrapMoves")).bits
local mouse = require(RS:WaitForChild("BananaMoves"))
local wet = require(RS:WaitForChild("MelonMoves")).bits
local Rules = require(RS:WaitForChild("MushRules"))
local V3, rgb, C, A = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles
local sin, cos, pi, rand, rad = math.sin, math.cos, math.pi, math.random, math.rad
local clamp, min, max, exp = math.clamp, math.min, math.max, math.exp
local UP, FLAT, ONE = V3(0, 1, 0), V3(1, 0, 1), V3(1, 1, 1)
local lp = Players.LocalPlayer
local sound = wet.sound
local M = {}

local Fresh = { tint = rgb(255, 255, 255), fog = rgb(176, 104, 226), fog2 = rgb(116, 58, 176), juice = rgb(120, 52, 184), juice2 = rgb(196, 118, 244), foam = rgb(214, 170, 255), glow = rgb(182, 255, 112), spore = rgb(220, 255, 170), soil = rgb(150, 98, 178), post = rgb(222, 200, 244), dead = rgb(150, 116, 120), bright = rgb(214, 255, 130), ink = rgb(56, 18, 88) }
local Shade = { tint = rgb(214, 96, 132), fog = rgb(170, 34, 78), fog2 = rgb(84, 14, 40), juice = rgb(134, 14, 52), juice2 = rgb(232, 62, 98), foam = rgb(255, 150, 176), glow = rgb(255, 92, 128), spore = rgb(255, 160, 186), soil = rgb(110, 34, 62), post = rgb(214, 96, 132), dead = rgb(70, 36, 46), bright = rgb(255, 130, 160), ink = rgb(58, 12, 30) } -- the pomegranate's shadow clone
local function lookOf(shadow) return shadow and Shade or Fresh end
local function rootOf(m) return m and m.Parent and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) end
local function own(char) return char ~= nil and char == lp.Character end
local function inEyes(char) return own(char) and mouse.firstPerson() end
local function camera() return workspace.CurrentCamera.CFrame end
local function flat(d, other)
	d *= FLAT
	return d.Magnitude > 0.05 and d.Unit or other or V3(0, 0, -1)
end
local function upright(pos, d) return CFrame.lookAt(pos, pos - d) end -- stands, its face (+Z) looks along d
local acted = setmetatable({}, { __mode = "k" })
local function fresh(char, what) -- your own move starts with the key; when the server announces it a moment later it is not started again
	local a = acted[char]
	if a and a[1] == what and os.clock() - a[2] < 1 then return false end
	acted[char] = { what, os.clock() }
	return true
end

------------------------------------------------------------ poses (degrees, then studs)
local REST = { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 0, 0, 0 }, LeftShoulder = { 0, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } }
local HACK = { dur = 0.62, keys = { -- the mushroom axe goes up behind the head and comes down
	{ 0, {} },
	{ 0.09, { Waist = { 24, -14, 0 }, Neck = { -8, 8, 0 }, RightShoulder = { 186, 0, -6 }, LeftShoulder = { 176, 0, 16 }, RightElbow = { 62, 0, 0 }, LeftElbow = { 70, 0, 0 }, Root = { 0, 0, 0, 0, 0.3, 0.2 }, LeftHip = { 40, 0, -6 }, LeftKnee = { -50, 0, 0 }, RightHip = { -10, 0, 6 }, RightKnee = { -14, 0, 0 } } },
	{ 0.18, { Waist = { -42, 8, 0 }, Neck = { 24, 0, 0 }, RightShoulder = { 52, 0, -12 }, LeftShoulder = { 50, 0, 14 }, RightElbow = { 8, 0, 0 }, LeftElbow = { 12, 0, 0 }, Root = { 0, 0, 0, 0, -0.7, -0.5 }, LeftHip = { 66, 0, -8 }, LeftKnee = { -78, 0, 0 }, RightHip = { -30, 0, 8 }, RightKnee = { -42, 0, 0 } }, true },
	{ 0.4, { Waist = { -44, 8, 0 } } },
	{ 0.62, REST },
} }
local SIGN = { dur = 0.95, keys = { -- the hand goes up... and down with it
	{ 0, {} },
	{ 0.12, { Waist = { 12, -10, 0 }, Neck = { 12, 8, 0 }, RightShoulder = { 176, 0, 10 }, RightElbow = { 6, 0, 0 }, LeftShoulder = { -12, 0, -34 }, LeftElbow = { 70, 0, 0 }, Root = { 0, 0, 0, 0, 0.1, 0 }, LeftHip = { 6, 0, -8 }, LeftKnee = { -6, 0, 0 }, RightHip = { 0, 0, 8 }, RightKnee = { -4, 0, 0 } } },
	{ 0.36, { RightShoulder = { 184, 0, 6 } } },
	{ 0.48, { Waist = { -30, 26, 0 }, Neck = { 14, -14, 0 }, RightShoulder = { 34, 0, -26 }, RightElbow = { 2, 0, 0 }, LeftShoulder = { -40, 0, -30 }, Root = { 0, 0, 0, 0, -0.5, -0.2 }, LeftHip = { 50, 0, -10 }, LeftKnee = { -60, 0, 0 }, RightHip = { 0, 0, 12 }, RightKnee = { -44, 0, 0 } }, true },
	{ 0.72, { RightShoulder = { 26, 0, -30 } } },
	{ 0.95, REST },
} }
local STOMP = { dur = 0.85, keys = { -- curls up, then everything sprouts
	{ 0, {} },
	{ 0.12, { Waist = { -46, 0, 0 }, Neck = { -18, 0, 0 }, RightShoulder = { 60, 0, -40 }, LeftShoulder = { 60, 0, 40 }, RightElbow = { 110, 0, 0 }, LeftElbow = { 110, 0, 0 }, Root = { 0, 0, 0, 0, -1.25, 0 }, RightHip = { 92, 0, 10 }, LeftHip = { 92, 0, -10 }, RightKnee = { -118, 0, 0 }, LeftKnee = { -118, 0, 0 } } },
	{ 0.24, { Waist = { 18, 0, 0 }, Neck = { 18, 0, 0 }, RightShoulder = { 150, 0, 56 }, LeftShoulder = { 150, 0, -56 }, RightElbow = { 6, 0, 0 }, LeftElbow = { 6, 0, 0 }, Root = { 0, 0, 0, 0, 0.35, 0 }, RightHip = { 4, 0, 18 }, LeftHip = { 4, 0, -18 }, RightKnee = { -6, 0, 0 }, LeftKnee = { -6, 0, 0 } }, true },
	{ 0.6, {} },
	{ 0.85, REST },
} }
local BOWL = { dur = 0.5, keys = { -- a spore bowled out from below
	{ 0, {} },
	{ 0.08, { Waist = { -16, -34, 0 }, Neck = { 10, 26, 0 }, RightShoulder = { -64, 0, 12 }, RightElbow = { 10, 0, 0 }, LeftShoulder = { 60, 0, -20 }, LeftElbow = { 20, 0, 0 }, Root = { 0, 0, 0, 0, -0.5, 0 }, LeftHip = { 56, 0, -6 }, LeftKnee = { -64, 0, 0 }, RightHip = { -14, 0, 8 }, RightKnee = { -40, 0, 0 } } },
	{ 0.17, { Waist = { -20, 30, 0 }, Neck = { 14, -22, 0 }, RightShoulder = { 118, 0, -10 }, RightElbow = { 14, 0, 0 }, LeftShoulder = { -30, 0, -30 } }, true },
	{ 0.5, REST },
} }
local SQUASH = { dur = 0.55, fly = true, keys = { -- hammered down like a peg
	{ 0, { Waist = { -20, 0, 0 }, Neck = { -34, 0, 0 }, RightShoulder = { 24, 0, 40 }, LeftShoulder = { 24, 0, -40 }, RightElbow = { 40, 0, 0 }, LeftElbow = { 40, 0, 0 }, Root = { 0, 0, 0, 0, -1.3, 0 }, RightHip = { 84, 0, 26 }, LeftHip = { 84, 0, -26 }, RightKnee = { -120, 0, 0 }, LeftKnee = { -120, 0, 0 } } },
	{ 0.2, {} },
	{ 0.32, { Root = { 0, 0, 0, 0, 0.3, 0 }, Waist = { 14, 0, 0 }, Neck = { 12, 0, 0 }, RightHip = { 0, 0, 6 }, LeftHip = { 0, 0, -6 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } } },
	{ 0.55, REST },
} }

------------------------------------------------------------ spores and puffs
local function spores(pos, look, n, speed, size, lift) -- glowing dust
	FX.burst(pos, n, { tex = "glow", color = { look.spore, look.glow }, size = { { 0, size }, { 0.6, size * 0.8 }, { 1, 0 } }, fade = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }, life = { 0.6, 1.4 }, speed = { speed * 0.3, speed }, spread = 180, drag = 3.5, accel = V3(0, lift or 3, 0), glow = 2.6, add = 0.7 })
end
local function haze(pos, look, n, size, speed)
	FX.burst(pos, n, { tex = "smoke", color = { look.fog, look.fog2 }, size = { { 0, size * 0.4 }, { 0.4, size }, { 1, size * 1.4 } }, fade = { { 0, 0.4 }, { 0.5, 0.66 }, { 1, 1 } }, life = { 0.6, 1.2 }, speed = { speed * 0.3, speed }, spread = Vector2.new(80, 180), drag = 3, accel = V3(0, 3, 0), spin = { -60, 60 }, add = 0.1, lit = 0.7, glow = 1.6 })
end
local function lump(look, clear) -- one piece of low-poly cloud
	local q = V.piece("onPuff", look.fog:Lerp(look.fog2, rand() * 0.6))
	q.p.Transparency, q.p.CastShadow = clear or 0.3, false
	return q
end
local function billow(pos, look, n, size, reach, life, rise) -- clouds that roll outwards and shrink away
	local off = rand() * 6
	for i = 1, n do
		local q = lump(look, 0.12)
		local a, far, w = off + i / n * 2 * pi, reach * (0.75 + rand() * 0.35), size * (0.75 + rand() * 0.5)
		local turn = A(rand() * 6, rand() * 6, 0)
		FX.run(life * (0.8 + rand() * 0.3), function(k, t)
			local go = FX.out(min(1, k * 1.25))
			local s = w * FX.back(clamp(k / 0.22, 0.02, 1)) * (1 - FX.smooth((k - 0.45) / 0.55)) + 0.01
			V.put(q, C(pos + V3(cos(a) * far * go, s * 0.25 + (rise or 0) * go, sin(a) * far * go)) * turn * A(t * 1.4, 0, 0), s)
			q.p.Transparency = 1 - (0.88 - 0.6 * k * k) * clamp(((q.p.Position - camera().Position).Magnitude - s * 0.6) / 9, 0.08, 1) -- never right in front of your eyes
		end, function() V.drop(q) end)
	end
end

------------------------------------------------------------ a mushroom: a stalk and a cap that can bend, squash and swell
local function newShroom(look, tint)
	return { stem = V.piece("muStem", tint or look.tint), cap = V.piece("muCap", tint or look.tint) }
end
local function drawShroom(S, base, tall, wide, sq) -- sq: the cap pressed flat (positive) or stretched
	sq = sq or 0
	local w = wide * (0.62 + 0.38 * min(1, tall / wide))
	V.put(S.stem, base, V3(w, tall, w))
	S.at = base * C(0, tall * 0.9, 0)
	V.put(S.cap, S.at, V3(wide * (1 + sq * 0.5), wide * (1 - sq), wide * (1 + sq * 0.5)))
end
local function killShroom(S) V.drop(S.stem) V.drop(S.cap) end
-- a face on it: eyes with lids. open 0 asleep, 1 wide awake
local function newFace(look)
	local F = { eyes = {}, lids = {} }
	for i = 1, 2 do F.eyes[i], F.lids[i] = V.piece("tmEye", look.tint), V.piece("muLid", look.tint) end
	return F
end
local function drawFace(F, cf, apart, size, open, t)
	for i = 1, 2 do
		local s = i == 1 and -1 or 1
		local at = cf * C(apart * s, 0, 0) * A(0, s * 0.18, 0)
		if open < 0.2 then -- fast asleep: two dark lines
			F.eyes[i].p.Color = rgb(70, 34, 84)
			V.put(F.eyes[i], at * A(0, 0, -s * 0.14), V3(size * 1.05, size * 0.16, size))
			V.put(F.lids[i], at, 0.01)
		else
			F.eyes[i].p.Color = rgb(255, 255, 255)
			V.put(F.eyes[i], at * A(sin(t * 3.1) * 0.12 * open, sin(t * 2.3) * 0.2 * open, 0), size)
			V.put(F.lids[i], at * A(rad(34 - 70 * open), 0, 0), size)
		end
	end
end
M.bits = { newShroom = newShroom, drawShroom = drawShroom, newFace = newFace, drawFace = drawFace, Fresh = Fresh } -- for AbilityExhibits
local function killFace(F) for i = 1, 2 do V.drop(F.eyes[i]) V.drop(F.lids[i]) end end

------------------------------------------------------------ 1. MUSHROOM CLOUD: a fairy ring shoots up and breathes spores
local clouds = {}
local function stain(look) -- threads of the mushroom in the ground, hardly more than a shade
	local q = V.piece("pmSplat", look.soil)
	q.p.Transparency, q.p.CastShadow = 0.5, false
	return q
end
function M.stomp(char)
	if not fresh(char, "stomp") then return end
	V.pose(char, STOMP)
	sound("rustle", rootOf(char), 0.4, 0.7, 0.5)
end
function M.cloud(id, char, center, secs, shadow)
	if char and not shadow then M.stomp(char) end
	if bits.far(center, 420) then return end
	local look, rule = lookOf(shadow), Rules.CLOUD
	local L = { list = {}, fog = {}, stains = {}, center = center }
	clouds[id] = L
	local mid = V.ground(center, 4, 30) or center - UP * 3
	local function grow(a, r, tall, wide, big)
		local g = V.ground(mid + V3(cos(a) * r, 0, sin(a) * r), 9, 24)
		if not g then return end
		local S = {} -- its pieces are made when it comes out of the ground
		S.g, S.a, S.tall, S.wide, S.big, S.wait, S.lean, S.ph = g - UP * 0.15, a, tall, wide, big, 0.16 + r / 62 + rand() * 0.07, A(0, rand() * 6, 0) * A((rand() - 0.5) * (big and 0.2 or 0.4), 0, (rand() - 0.5) * (big and 0.2 or 0.4)), rand()
		L.list[#L.list + 1] = S
	end
	local function comeOut(S)
		local q = newShroom(look)
		S.stem, S.cap = q.stem, q.cap
		if S.big then
			local a0 = FX.anchor(S.g + UP * (S.tall + 0.15))
			S.air = a0
			S.dust = FX.emitter(a0, { tex = "glow", color = { look.spore, look.glow }, size = { { 0, 0.55 }, { 0.6, 0.4 }, { 1, 0 } }, fade = { { 0, 0 }, { 0.7, 0.25 }, { 1, 1 } }, life = { 1.2, 2.4 }, speed = { 3, 11 }, spread = 180, drag = 2.2, accel = V3(0, -1.5, 0), glow = 2.4, add = 0.7 })
			S.smoke = FX.emitter(a0, { tex = "smoke", color = { look.fog, look.fog2 }, size = { { 0, 3 }, { 0.4, 7.5 }, { 1, 11 } }, fade = { { 0, 0.5 }, { 0.5, 0.68 }, { 1, 1 } }, life = { 1.6, 2.6 }, speed = { 3, 8 }, spread = 180, drag = 1.5, accel = V3(0, -2.5, 0), spin = { -40, 40 }, add = 0.05, lit = 0.7, glow = 1.5 })
		end
	end
	local off = rand() * 6
	for i = 1, 12 do grow(off + i / 12 * 2 * pi, (i % 2 == 0 and 13.2 or 19.6) + rand() * 1.4, 3 + rand() * 1.3 + (i % 3) * 1.3, 4 + rand() * 0.8 + (i % 3) * 0.7, true) end
	for i = 1, 34 do grow(off + i / 34 * 2 * pi, rule.outer + (rand() - 0.5) * 0.8, 0.8 + rand() * 0.9, 1.1 + rand() * 0.8) end -- the rim, outside
	for i = 1, 14 do grow(off + i / 14 * 2 * pi, rule.inner + (rand() - 0.5) * 0.5, 0.6 + rand() * 0.6, 0.9 + rand() * 0.6) end -- and inside
	for i = 1, 18 do
		local a, r = off + i * 2.4, rule.inner + 2 + (i / 18) ^ 0.6 * 11
		local g, n = V.ground(mid + V3(cos(a) * r, 0, sin(a) * r), 9, 24)
		if g then L.stains[#L.stains + 1] = { cf = CFrame.fromMatrix(g + n * (0.03 + i * 0.004), n:Cross(V3(0.31, 0.1, 0.94)).Unit, n) * A(0, rand() * 6, 0), s = 2.4 + rand() * 1.8, wait = r / 62 } end
	end
	for i = 1, 16 do L.fog[i] = { a = i / 16 * 2 * pi, r = (i % 2 == 0 and 13 or 20) + rand() * 1.5, s = 6.5 + rand() * 3.5, y = rand() * 1.2, ph = rand() * 6, turn = A(0, rand() * 6, 0) } end
	-- a breath of spores runs outwards from the stomp
	task.delay(0.16, function()
		bits.wave(mid, look.glow, 3, rule.outer * 2.3, 0.6, 2.4)
		haze(mid + UP, look, 10, 5, 26)
		spores(mid + UP * 1.5, look, 26, 30, 0.7)
		V.dirt(mid, 1.2, 6)
		FX.shake(0.25, mid)
		sound("thud", mid, 0.6, 0.8)
		sound("mush", mid, 0.7, 0.6)
	end)
	L.job = FX.run(secs + 1.2, function(_, t)
		if L.over and not L.ends then L.ends = t end
		if not L.ends and t >= secs then L.ends = t end
		local e = L.ends and t - L.ends or 0
		if e > 1 then L.job.stop = true return end
		local cam = camera().Position
		for _, S in ipairs(L.list) do
			local k = clamp((t - S.wait) / 0.34, 0, 1)
			if k > 0 and (k < 1 or S.big or e > 0 or not S.still) then
				if not S.out then
					S.out = true
					comeOut(S)
					if S.big then V.dirt(S.g, 0.7, 2) sound("squish", S.g, 0.22, 0.8 + rand() * 0.5, 0.4) end
				end
				S.still = k >= 1
				local up = FX.back(k) * (1 - FX.smooth((e - S.ph * 0.25) / 0.6))
				local sq, bend = 0, CFrame.identity
				if S.big then -- breathes in, and blows its spores out
					local d = cam - S.g -- hardly there while you look out from right beside it
					local clear = d.Y < S.tall + S.wide * 0.6 + 1.5 and clamp((V3(d.X, 0, d.Z).Magnitude - S.wide * 0.45) / 2.6, 0.1, 1) or 1
					if clear ~= S.clear then
						S.clear = clear
						S.stem.p.Transparency, S.cap.p.Transparency = 1 - clear, 1 - clear
					end
					local p = (t * 0.62 + S.a / pi) % 1
					sq = p < 0.5 and -0.13 * FX.smooth(p / 0.5) or p < 0.58 and -0.13 + 0.41 * (p - 0.5) / 0.08 or 0.28 * exp(-(p - 0.58) * 11) * cos((p - 0.58) * 30)
					if p >= 0.54 and not S.blown and e == 0 and k >= 1 then
						S.blown = true
						S.dust:Emit(9)
						if S.clear > 0.9 then S.smoke:Emit(4) end
						if rand() < 0.2 then sound("mush", S.g, 0.16, 0.7 + rand() * 0.3, 0.4) end
					elseif p < 0.5 then S.blown = false end
					bend = A(sin(t * 1.3 + S.ph * 6) * 0.05, 0, cos(t * 1.1 + S.ph * 6) * 0.05)
				end
				if e > 0 then bend *= A(0.9 * FX.smooth(e / 0.6), 0, 0) end
				drawShroom(S, C(S.g) * bend * S.lean, max(0.02, S.tall * up), max(0.02, S.wide * min(up, 1.12)), sq)
			end
		end
		for _, s in ipairs(L.stains) do
			local k = FX.out(clamp((t - s.wait) / 0.3, 0, 1)) * (1 - FX.smooth(e / 0.8))
			if t > s.wait and not s.q and k > 0 then s.q = stain(look) end
			if s.q and (k < 1 or not s.still) then s.still = k >= 1 V.put(s.q, s.cf, V3(s.s * k + 0.01, 0.35, s.s * k + 0.01)) end
		end
		local show = FX.smooth((t - 0.35) / 0.8) * (1 - FX.smooth(e / 0.7))
		for i, f in ipairs(L.fog) do -- rolls slowly around the ring; clears where you look from
			if not f.q then
				if t < 0.18 + i * 0.01 then continue end -- one after the other; they cannot be seen before 0.35
				f.q = lump(look, 1)
			end
			local a = f.a + t * 0.11
			local pos = mid + V3(cos(a) * f.r, f.y + 0.7 + sin(t * 0.9 + f.ph) * 0.5, sin(a) * f.r)
			V.put(f.q, C(pos) * f.turn * A(0, t * 0.2, 0), V3(f.s, f.s * 0.42, f.s) * (0.3 + 0.7 * show))
			local near = clamp(((pos - cam).Magnitude - f.s * 0.6) / 9, 0, 1)
			f.q.p.Transparency = 1 - 0.26 * show * near
		end
	end, function()
		for _, S in ipairs(L.list) do if S.stem then killShroom(S) end if S.air then FX.stopEmit(S.air, 2.5) end end
		for _, s in ipairs(L.stains) do if s.q then V.drop(s.q) end end
		for _, f in ipairs(L.fog) do if f.q then V.drop(f.q) end end
		if clouds[id] == L then clouds[id] = nil end
	end)
end
function M.cloudEnd(id) if clouds[id] then clouds[id].over = true end end
-- An outline is not drawn around somebody who is completely invisible: on this screen alone they become a trace of themselves.
local traces = {} -- [character] = how much is left to see, until when
local function trace(char, clear, secs)
	local T = traces[char]
	if T then T.clear, T.till = min(T.clear, clear), max(T.till, os.clock() + secs) return T end
	T = { clear = clear, till = os.clock() + secs, parts = {} }
	traces[char] = T
	T.job = FX.run(60, function()
		if T.over or os.clock() > T.till or not char.Parent then T.job.stop = true return end
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") and d.Transparency == 1 and d.Name ~= "HumanoidRootPart" and not T.parts[d] and char:GetAttribute("SporeHidden") then
				T.parts[d] = clear
				d.Transparency = clear
			end
		end
	end, function()
		traces[char] = nil
		if char:GetAttribute("SporeHidden") then for d, v in pairs(T.parts) do if d.Parent and math.abs(d.Transparency - v) < 0.001 then d.Transparency = 1 end end end
	end)
	return T
end
function M.marked(char) -- the red outline of a Puff Mine finds hidden ones too
	if char and not own(char) then trace(char, 0.97, Rules.MINE.mark) end
end
local ghost, veil
function M.veil(char, on, shadow) -- the hero crumbles into spores, or comes together again
	local root = rootOf(char)
	if not root then return end
	local look = lookOf(shadow)
	if not own(char) or not mouse.firstPerson() then
		spores(root.Position, look, 22, 13, 0.6)
		haze(root.Position, look, 5, 2.6, 7)
		V.fling("muSpore", look.tint, root.Position, 5, { size = 0.5, power = 15, life = 0.7, up = 0.5 })
	end
	sound("mush", root, 0.5, on and 1.15 or 0.8, 0.5)
	if own(char) then -- only you still see where you are
		if ghost then ghost:Destroy() ghost = nil if traces[char] then traces[char].over = true end end
		if veil then local v = veil veil = nil FX.tween(v, 0.35, { ImageTransparency = 1 }) FX.gone(v, 0.4) end
		if on then
			trace(char, 0.75, 60)
			ghost = Instance.new("Highlight")
			ghost.Name, ghost.FillColor, ghost.FillTransparency, ghost.OutlineColor, ghost.OutlineTransparency, ghost.DepthMode = "SporeGhost", look.fog, 0.7, look.bright, 0.15, Enum.HighlightDepthMode.Occluded
			ghost.Adornee, ghost.Parent = char, FX.gui
			veil = FX.overlay("veil", look.fog, 1, 3)
			FX.tween(veil, 0.35, { ImageTransparency = 0.8 })
		end
	end
end
function M.cough(models, shadow) -- they breathe it in
	local look = lookOf(shadow)
	for _, m in ipairs(models) do
		local root = rootOf(m)
		if root and not bits.far(root.Position, 160) then
			local h = m:FindFirstChild("Head") or root
			if own(m) then FX.edge("veil", look.fog2, 0.8, 0.55) else
				spores(h.Position, look, 5, 6, 0.45, 5)
				haze(h.Position + root.CFrame.LookVector, look, 1, 1.5, 3)
			end
			if rand() < 0.3 then sound("mush", h, 0.25, 1 + rand() * 0.3, 0.3) end
		end
	end
end

------------------------------------------------------------ 2. SPORE GUILLOTINE, the slash: an axe that is half a mushroom
function M.slash(char, shadow)
	if not fresh(char, "slash") then return end
	local root = rootOf(char)
	if not root then return end
	local look = lookOf(shadow)
	V.pose(char, HACK)
	local q = V.piece("muAxe", look.tint)
	local tip = root.Position + UP * 3
	sound("whoosh", root, 0.55, 0.85)
	local struck = false
	FX.run(0.6, function(_, t)
		if not root.Parent then return end
		local eyes = inEyes(char)
		local base = eyes and camera() or root.CFrame
		local d, up = base.LookVector, base.UpVector
		local turn = t < 0.09 and -0.75 * FX.smooth(t / 0.09) or t < 0.19 and -0.75 + 2.75 * ((t - 0.09) / 0.1) ^ 1.4 or 2 + 0.06 * sin((t - 0.19) * 50) * exp(-(t - 0.19) * 12)
		local y, x = up * cos(turn) + d * sin(turn), d * cos(turn) - up * sin(turn)
		local at = eyes and (base * C(1.15, -1.25, -2.3)).Position or V.hand(char, "Right")
		local s = (eyes and 2 or 5) * FX.back(clamp(t / 0.07, 0.02, 1)) * (1 - FX.smooth((t - 0.46) / 0.13)) + 0.01
		V.put(q, CFrame.fromMatrix(at - y * s * 0.12, x, y), s)
		tip = at + y * s * 0.68 + x * s * 0.22
		if t > 0.18 and not struck then
			struck = true
			local g = V.ground(root.Position + flat(root.CFrame.LookVector) * 5, 3, 9)
			if g then
				haze(g + UP * 0.3, look, 3, 1.8, 8)
				spores(g + UP * 0.6, look, 9, 14, 0.5)
				bits.wave(g, look.glow, 1, 7, 0.25, 1.6)
			end
			sound("thud", root, 0.3, 1.1)
			if own(char) then FX.shake(0.12) end
		end
	end, function() V.drop(q) end)
	FX.ribbon(function() return tip end, 0.3, { look.foam, look.juice2 }, inEyes(char) and 0.5 or 1.9, 0.2, { glow = 1.1, fade = 0.05 })
end

------------------------------------------------------------ what grows on the head
local caps = {} -- [id]
local SIZE = { 1.2, 2.1, 3.3 }
local function headOf(model, root) -- the top of the head, and how big a mushroom fits there
	local _, tall = bits.sizeOf(model, root)
	local h = model:FindFirstChild("Head")
	return h and h:IsA("BasePart") and h.Position + UP * (h.Size.Y * 0.42) or root.Position + UP * tall * 0.46, clamp(tall / 5.4, 0.85, 2.3)
end
function M.sprout(id, model, owner, from, shadow, second)
	local root = rootOf(model)
	if not root then return end
	local look = lookOf(shadow)
	local K = { id = id, model = model, root = root, look = look, mine = owner == lp.UserId and not shadow, clones = owner == lp.UserId and shadow, second = second, stage = 1, was = 0, since = 0, S = newShroom(look), face = newFace(look), ph = rand() * 6, look2 = V3(0, 0, 1) }
	caps[id] = K
	local wait = from and 0.34 or 0
	if from then -- a spore that jumps over from the last one
		local q = V.piece("muSpore", look.tint)
		FX.run(wait, function(k)
			local top = rootOf(model) and headOf(model, root) or from
			V.put(q, C(from:Lerp(top, k) + UP * sin(k * pi) * 5) * A(k * 9, k * 7, 0), 1.1)
		end, function() V.drop(q) end)
		FX.ribbon(function() return q.p.Position end, wait, { look.bright, look.glow }, 0.6, 0.2, { glow = 1.6, fade = 0.2 })
	end
	local spot = FX.anchor(root.Position)
	local dust = FX.emitter(spot, { tex = "glow", color = { look.spore, look.glow }, size = { { 0, 0.5 }, { 1, 0 } }, life = { 0.8, 1.5 }, speed = { 1, 4 }, spread = 180, accel = V3(0, 3, 0), glow = 2.6, add = 0.7 })
	K.job = FX.run(60, function(_, t)
		if not root.Parent or K.gone then K.job.stop = true return end
		t -= wait
		if t < 0 then return end
		if not K.born then
			K.born, K.since = true, 0
			local top = headOf(model, root)
			spores(top, look, 10, 11, 0.5)
			sound("squish", root, 0.6, 1.1)
			plant.flinch(model)
		end
		if K.next then
			K.was, K.stage, K.since, K.next = SIZE[K.stage], K.next, t, nil
			sound("squish", root, 0.4, 1.15 - 0.15 * K.stage, 0.5)
			local top = headOf(model, root)
			spores(top + UP * K.stage, look, K.stage == 3 and 26 or 10, K.stage == 3 and 16 or 9, 0.55)
			if K.stage == 3 then
				bits.wave(top + UP, look.glow, 1, 8, 0.3, 2)
				if K.mine then plant.shout("RIPE!", root, (top.Y - root.Position.Y) + 4.6, look, 130, true) sound("knock", nil, 0.35, 0.7) end
				if own(model) then FX.edge("veil", look.glow, 1.2, 0.6) end
			end
		end
		local top, fit = headOf(model, root)
		local w = K.was + (SIZE[K.stage] - K.was) * FX.back(clamp((t - K.since) / 0.3, 0, 1))
		local bye = 0
		if K.wilt then
			K.wiltAt = K.wiltAt or t
			bye = (t - K.wiltAt) / 0.7
			if bye >= 1 then K.job.stop = true return end
		end
		w *= fit * (1 - FX.smooth((bye - 0.4) / 0.6))
		local ripe = K.stage == 3 and bye == 0
		K.look2 = K.look2:Lerp(flat(camera().Position - top), 0.2)
		local jig = ripe and 0.13 * sin(t * 13 + K.ph) or 0.05 * sin(t * 2.4 + K.ph)
		local cf = upright(top - UP * 0.12 * fit, flat(K.look2)) * A(1.3 * FX.smooth(bye / 0.6), 0, jig)
		if inEyes(model) then cf = C(0, -400, 0) end
		drawShroom(K.S, cf, max(0.02, w * 0.62), max(0.02, w), ripe and 0.1 * sin(t * 13 + K.ph + 1.2) or 0.03 * sin(t * 2.4))
		local open = ripe and 1 or K.stage == 2 and 0.42 + 0.1 * sin(t * 1.7) or 0.06
		if bye > 0 then open = 0 end
		drawFace(K.face, cf * C(0, w * 0.3, w * 0.13), w * 0.115, max(0.01, w * 0.2), open, t + K.ph)
		if ripe then
			local g = 0.5 + 0.5 * sin(t * 13)
			K.S.cap.p.Color = look.tint:Lerp(look.glow, 0.34 * g)
		end
		if bye > 0 then K.S.cap.p.Color, K.S.stem.p.Color = look.tint:Lerp(look.dead, min(1, bye * 2)), look.tint:Lerp(look.dead, min(1, bye * 2)) end
		spot.Position = top + UP * w * 0.8
		dust.Rate = ripe and 16 or K.stage == 2 and 5 or 2
		dust.Enabled = bye == 0
		K.top, K.w = top, w
	end, function()
		killShroom(K.S) killFace(K.face)
		FX.stopEmit(spot, 1.6)
		if caps[id] == K then caps[id] = nil end
	end)
end
function M.ripen(id, stage) if caps[id] then caps[id].next = stage end end
function M.wilt(id) if caps[id] then caps[id].wilt = true end end
function M.crop() -- your own ones: what the button says, and whether the cooldown still has to wait for them
	local root = rootOf(lp.Character)
	if not root then return nil end
	local word, first
	for _, K in pairs(caps) do
		if (K.mine or K.clones) and not K.wilt and not K.cut and K.root.Parent then -- your shadow clone chops with your key, too
			first = first or K.mine and not K.second
			if (K.root.Position - root.Position).Magnitude <= Rules.CHOP.reach then
				if K.stage == 3 then word = "RIPE!" elseif word ~= "RIPE!" then word = "CHOP" end
			else word = word or "FAR" end
		end
	end
	return word, first
end

------------------------------------------------------------ the guillotine itself
local function halves(pos, right, front, size, look) -- the mushroom falls in two
	for s = -1, 1, 2 do
		local q = V.piece("muHalf", look.tint)
		local at, v, turn = pos + right * s * size * 0.15, right * s * (11 + rand() * 5) + UP * (17 + rand() * 6) + front * (rand() - 0.5) * 6, 0
		local g = V.ground(pos, 1, 30)
		local base = CFrame.fromMatrix(Vector3.zero, UP:Cross(right * s), UP, right * s)
		FX.run(1.25, function(k, _, dt)
			dt = min(dt, 0.05)
			v -= UP * 62 * dt
			at += v * dt
			turn += dt * 9 * (v.Magnitude > 4 and 1 or 0)
			if g and at.Y < g.Y + size * 0.25 and v.Y < 0 then at = V3(at.X, g.Y + size * 0.25, at.Z) v = V3(v.X * 0.5, -v.Y * 0.35, v.Z * 0.5) end
			V.put(q, C(at) * CFrame.fromAxisAngle(front, -s * turn) * base, size * (1 - FX.smooth((k - 0.7) / 0.3)) + 0.01)
		end, function() V.drop(q) end)
	end
end
local function guillotine(K, from)
	local model, root, look = K.model, K.root, K.look
	if not root.Parent then return end
	local stage, fall = K.stage, Rules.CHOP.fall
	local _, tall, wide = bits.sizeOf(model, root)
	local front = flat(root.Position - from)
	local right = front:Cross(UP)
	local big = stage == 3 and 1.16 or stage == 2 and 1.05 or 0.95
	local w = (wide * 2 + 3) * big
	local top, fit = headOf(model, root)
	local g = V.ground(root.Position, 1, tall * 0.5 + 5) or root.Position - UP * tall * 0.5
	local head = top.Y - g.Y -- the blade stops there
	local cap = SIZE[stage] * fit
	local bladeS = V3(w * 0.8, (2.9 + 0.5 * stage) * fit ^ 0.5, 5)
	local H = head + cap * 1.15 + bladeS.Y + 0.6
	local posts, hats = {}, {}
	for i = 1, 2 do posts[i], hats[i] = V.piece("muStem", look.post), V.piece("muCap", look.tint) end
	local beam, blade = V.piece("muBeam", look.post), V.piece("muBlade", look.tint)
	local base, cutAt, hung = g, nil, H * 0.95 - bladeS.Y * 0.9
	for s = -1, 1, 2 do V.dirt(g + right * s * w / 2, 0.8, 3) end
	sound("creak", root, 0.55, 1.25, 0.4)
	sound("squish", root, 0.4, 0.7, 0.4)
	local fell = false
	FX.run(1.35, function(_, t)
		if t < fall and root.Parent then base = V3(root.Position.X, base.Y, root.Position.Z) end -- it goes where the victim goes
		local up = FX.back(clamp(t / 0.2, 0.02, 1))
		local bye = FX.smooth((t - 1) / 0.3)
		local quiver = cutAt and exp(-(t - cutAt) * 11) * sin((t - cutAt) * 70) or 0
		local h = H * up * (1 - bye)
		local frame = CFrame.fromMatrix(base, right, UP) * A(quiver * 0.02, 0, quiver * 0.025)
		for i, s in ipairs({ -1, 1 }) do
			V.put(posts[i], frame * C(s * w / 2, -0.2, 0), V3(3.3, max(0.02, h), 3.3) * V3(1 - bye * 0.7, 1, 1 - bye * 0.7))
			V.put(hats[i], frame * C(s * w / 2, h * 0.97 - 0.2, 0) * A(0, i * 2, 0), 2.7 * big * min(1, up) * (1 - bye) + 0.01)
		end
		V.put(beam, frame * C(0, h * 0.9, 0), V3(w, 4.6, 4.6) * max(0.01, min(1, up) * (1 - bye)))
		local y
		if t < fall - 0.17 then y = hung * up + 0.12 * sin(t * 90) * clamp((t - 0.2) / 0.1, 0, 1) -- shivers, then drops
		elseif t < fall then y = hung + (head - hung) * FX.inn((t - fall + 0.17) / 0.17)
		else y = head * (1 - bye) end
		V.put(blade, frame * C(0, y, 0), bladeS * max(0.01, min(1, up) * (1 - bye)))
		if t > fall - 0.17 and not fell then fell = true sound("whoosh", root, 0.5, 1.15, 0.3) end
		if t >= fall and not cutAt then
			cutAt = t
			local at = base + UP * head
			K.cut, K.gone = true, true
			halves(at + UP * cap * 0.45, right, front, cap, look)
			V.fling("muSpore", look.tint, at + UP * cap * 0.4, 3 + stage * 3, { size = 0.35 + 0.16 * stage, power = 14 + 5 * stage, life = 0.9, up = 0.5 })
			spores(at + UP * cap * 0.5, look, 10 + 14 * stage, 14 + 8 * stage, 0.6)
			haze(at + UP * cap * 0.4, look, 2 + stage * 2, 1.6 + stage * 0.8, 9)
			sound("thud", root, 0.7 + 0.1 * stage, 0.75)
			sound("splat", root, 0.6, 0.8)
			sound("knock", root, 0.4, 0.6)
			FX.shake(0.16 + 0.12 * stage, at)
			if model:FindFirstChild("UpperTorso") and not model:GetAttribute("IsBoss") then V.pose(model, SQUASH) end
			if stage == 3 then -- ripe: it goes off
				local low = V.ground(base, 2, 20) or base
				bits.wave(low, look.glow, 2, Rules.CHOP.spread * 2, 0.45, 2.6)
				billow(low, look, 9, 3, Rules.CHOP.spread * 0.6, 0.75)
				FX.light(at + UP * 2, look.glow, 26, 3, 0.4)
				if own(model) then FX.flash(look.glow, 0.35, 0.55) end
			end
		end
	end, function()
		for i = 1, 2 do V.drop(posts[i]) V.drop(hats[i]) end
		V.drop(beam) V.drop(blade)
	end)
end
function M.call(char) -- the sign for it, with the key
	if fresh(char, "call") then V.pose(char, SIGN) end
end
function M.chop(char, ids, shadow)
	local root = rootOf(char)
	if root then M.call(char) end
	for _, id in ipairs(ids) do
		local K = caps[id]
		if K and not K.cut and not bits.far(K.root.Position, 300) then
			K.cut = true
			guillotine(K, root and root.Position or K.root.Position + V3(0, 0, 5))
		end
	end
end
function M.cut(id, model, stage, killed, owner, shadow) -- what came of it
	local K = caps[id]
	if K then K.gone = true end
	local root = rootOf(model)
	if not root or bits.far(root.Position, 200) then return end
	local look = lookOf(shadow)
	local _, tall = bits.sizeOf(model, root)
	if killed then
		plant.shout("HEAD OFF!", root, tall * 0.5 + 3, look, 230)
		if owner == lp.UserId and lp.Character and not shadow then -- the next one is ready at once
			local r = rootOf(lp.Character)
			if r and not inEyes(lp.Character) then bits.wave(r.Position - UP * 2.4, look.glow, 1, 9, 0.35, 2) spores(r.Position, look, 16, 12, 0.5, 6) end
		end
	elseif not own(model) then
		plant.shout(stage == 3 and "HARVEST!" or "CHOP!", root, tall * 0.5 + 2.6, look, stage == 3 and 210 or 130, stage ~= 3)
	end
end

------------------------------------------------------------ 3. PUFF MINE: a fat little mushroom that sleeps until you come near
function M.sow(char, at, shadow)
	if not fresh(char, "sow") then return end
	local root = rootOf(char)
	if not root then return end
	V.pose(char, BOWL)
	sound("whoosh", root, 0.3, 1.2)
	local look = lookOf(shadow)
	local q = V.piece("muSpore", look.tint)
	local from = inEyes(char) and (camera() * C(1.2, -1.2, -3)).Position or V.hand(char, "Right")
	local high = 2 + (at - from).Magnitude * 0.12
	FX.run(0.32, function(k)
		V.put(q, C(from:Lerp(at, k) + UP * sin(k * pi) * high) * A(k * 9, k * 5, 0), 0.6 + 0.3 * k)
	end, function() V.drop(q) end)
	FX.ribbon(function() return q.p.Position end, 0.32, { look.bright, look.glow }, 0.5, 0.16, { glow = 1.5, fade = 0.2 })
end
function M.mine(model) -- tag PuffMine
	local look = lookOf(model:GetAttribute("Shadow"))
	local at, born = model:GetAttribute("At"), model:GetAttribute("Born")
	if not at or not born then return end
	local mineOwn = model:GetAttribute("MineOwner") == lp.UserId
	local body, cap, mouth, bubble = V.piece("muBody", look.tint), V.piece("muCap", look.tint), V.piece("tmMouth", look.tint), V.piece("ftBubble", rgb(200, 236, 255))
	bubble.p.Transparency = 0.45
	local face = newFace(look)
	local yaw, open, out = flat(camera().Position - at), 0, false
	local ring = mineOwn and FX.disc("ring", C(at + UP * 0.12), 8, look.glow, { glow = 1.4, fade = 0.55 }) or nil
	local job
	job = FX.run(3600, function(_, t, dt)
		if not model.Parent then job.stop = true return end
		if bits.far(at, 260) then return end
		local age = V.now() - born
		local up = FX.back(clamp((age - 0.28) / 0.32, 0, 1))
		if age > 0.3 and not out then
			out = true
			if age < 1 then
				V.dirt(at, 0.8, 4)
				spores(at + UP, look, 10, 10, 0.45)
				sound("squish", at, 0.6, 0.85)
			end
		end
		local k = Rules.swell(age)
		-- it wakes up when somebody who should be afraid of it comes close
		local me = rootOf(lp.Character)
		local d = me and (me.Position - at) or V3(999, 0, 0)
		local awake = not mineOwn and d.Magnitude < Rules.trigger(k) + 9
		open += ((awake and 1 or k >= 1 and 0.3 or 0) - open) * min(1, dt * 9)
		if awake then yaw = yaw:Lerp(flat(d), min(1, dt * 7)) end
		local s = (1 + 1.5 * k) * max(up, 0.01)
		local breath = sin(t * 2.1)
		local shake = (k >= 1 and 0.018 or 0) + open * 0.03
		local sq = 0.045 * breath + open * 0.05 * sin(t * 31)
		local cf = upright(at - UP * 0.08, flat(yaw)) * A(sin(t * 47) * shake, 0, cos(t * 41) * shake + 0.05 * sin(t * 1.05) * (1 - open))
		V.put(body, cf, V3(1.5 * (1 - sq * 0.5), 1.25 * (1 + sq), 1.5 * (1 - sq * 0.5)) * s)
		V.put(cap, cf * C(0, 1.08 * s * (1 + sq), 0) * A(-0.06, 0, 0), V3(2.35, 1.9 + 0.5 * k, 2.35) * s * (1 + 0.05 * breath * (0.4 + k)))
		drawFace(face, cf * C(0, 0.72 * s, 0.6 * s) * A(-0.12, 0, 0), 0.24 * s, max(0.01, (0.34 + 0.12 * open) * s), open, t)
		V.put(mouth, cf * C(0, 0.38 * s, 0.735 * s), V3(0.2 + 0.24 * open, 0.1 + 0.36 * open, 0.4) * s)
		local b = (1 - open) * (0.5 + 0.5 * breath) ^ 1.5 * clamp(age - 0.8, 0, 1)
		V.put(bubble, cf * C(0.16 * s, 0.46 * s, (0.78 + 0.2 * b) * s), max(0.01, 0.42 * s * b))
		cap.p.Color = look.tint:Lerp(look.glow, (k >= 1 and 0.16 + 0.12 * sin(t * 7) or 0) + open * 0.12)
		if ring then ring.set(Rules.trigger(k) * 2 * min(1, up), 0.62 + 0.1 * breath, t * 14) end
	end, function()
		for _, q in ipairs({ body, cap, mouth, bubble }) do V.drop(q) end
		killFace(face)
		if ring then ring.kill() end
	end)
end
function M.boom(pos, radius, k, shadow)
	if bits.far(pos, 420) then return end
	local look = lookOf(shadow)
	local g = V.ground(pos, 3, 14) or pos
	local s = 1 + 1.5 * k
	-- the cap goes up like a cork
	local q = V.piece("muCap", look.tint)
	local at, v, rot, spin = g + UP * 1.6 * s, V3(rand() - 0.5, 0, rand() - 0.5) * 16 + UP * (44 + 12 * k), CFrame.identity, V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 22
	FX.run(1.5, function(j, _, dt)
		v -= UP * 70 * dt
		at += v * dt
		rot *= A(spin.X * dt, spin.Y * dt, spin.Z * dt)
		V.put(q, C(at) * rot, 2.4 * s * (1 - FX.smooth((j - 0.75) / 0.25)) + 0.01)
	end, function() V.drop(q) end)
	-- a little mushroom cloud, and a wall of spores that rolls out to where it reaches
	billow(g, look, 20, radius * 0.19, radius * 0.86, 0.95)
	billow(g, look, 9, radius * 0.17, radius * 0.45, 0.8)
	for i = 1, 3 do billow(g + UP * radius * 0.13 * i, look, 3, radius * 0.17, radius * 0.05, 1.15, radius * 0.08 * i) end
	task.delay(0.08, billow, g + UP * radius * 0.26, look, 9, radius * 0.22, radius * 0.27, 1.3, radius * 0.3)
	task.delay(0.08, billow, g + UP * radius * 0.36, look, 5, radius * 0.24, radius * 0.1, 1.3, radius * 0.32)
	bits.wave(g, look.glow, 3, radius * 2, 0.45, 3)
	bits.wave(g + UP * 0.5, look.juice2, 2, radius * 1.4, 0.6, 2)
	spores(g + UP * 2, look, 46, radius * 2.4, 0.85)
	V.fling("muSpore", look.tint, g + UP * 1.5, 12, { size = 0.75, power = 34, life = 1, up = 0.6 })
	V.dirt(g, 1.6, 7)
	FX.light(g + UP * 4, look.glow, 34, 4, 0.45)
	FX.shake(0.45 + 0.25 * k, pos)
	sound("thud", pos, 1, 0.6)
	sound("boom2", pos, 0.45, 1.2, 0.9)
	sound("splat", pos, 0.8, 0.65)
	sound("mush", pos, 0.8, 0.5)
end
function M.mist(from, to, radius, secs, shadow) -- what is left of it drifts away with the wind
	if bits.far(from, 420) then return end
	local look = lookOf(shadow)
	local list = {}
	for i = 1, 16 do list[i] = { q = lump(look, 1), a = i * 2.4, r = radius * (0.1 + 0.85 * (i / 16) ^ 0.6), s = radius * (0.26 + rand() * 0.2), y = rand() * 2.6, ph = rand() * 6, turn = A(rand() * 6, rand() * 6, 0) } end
	local a = FX.anchor(from)
	a.Size = V3(radius, 3, radius)
	FX.emitter(a, { tex = "glow", color = { look.spore, look.glow }, size = { { 0, 0.6 }, { 0.6, 0.45 }, { 1, 0 } }, fade = { { 0, 0 }, { 0.7, 0.25 }, { 1, 1 } }, life = { 1, 1.8 }, speed = { 2, 6 }, spread = 180, accel = V3(0, 2, 0), rate = 26, shape = "Box", glow = 2.4, add = 0.7 })
	sound("whoosh", a, 0.25, 0.55, secs * 0.6)
	local y, floor = from.Y, from.Y
	FX.run(secs + 0.7, function(_, t, dt)
		local p = from:Lerp(to, min(1, t / secs))
		if floor then floor = nil local g = V.ground(p, 8, 24) if g then y = g.Y end else floor = rand() < dt * 8 and 0 or nil end -- follows the ground
		p = V3(p.X, p.Y + (y - p.Y) * 0.9 + 1, p.Z)
		a.Position = p + UP * 1.5
		local show = FX.smooth(t / 0.4) * (1 - FX.smooth((t - secs) / 0.7))
		local cam = camera().Position
		for _, l in ipairs(list) do -- turns like a lazy whirl
			local w = l.a + t * (2.2 - l.r / radius)
			local pos = p + V3(cos(w) * l.r, l.y + sin(t * 1.7 + l.ph) * 0.4, sin(w) * l.r)
			V.put(l.q, C(pos) * l.turn * A(0, t * 0.9, 0), V3(l.s, l.s * 0.72, l.s) * (0.35 + 0.65 * show))
			l.q.p.Transparency = 1 - 0.52 * show * clamp(((pos - cam).Magnitude - l.s * 0.6) / 10, 0.05, 1)
		end
	end, function()
		for _, l in ipairs(list) do V.drop(l.q) end
		FX.stopEmit(a, 1.9)
	end)
end

------------------------------------------------------------ breathed in yourself: the world turns, and mushrooms grow into the picture
local dizzy
function M.dizzy(secs)
	secs = tonumber(secs) or Rules.MINE.dizzy
	if dizzy then dizzy.ends = max(dizzy.ends, dizzy.t + secs) return end -- a new breath of it only makes it last longer
	local D = { ends = secs, t = 0, list = {} }
	dizzy = D
	local cam = workspace.CurrentCamera
	local fov = cam.FieldOfView
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "PuffDizzyScreen", true, false, 105
	local tint = Instance.new("Frame")
	tint.Size, tint.BorderSizePixel, tint.BackgroundTransparency, tint.Parent = UDim2.fromScale(1, 1), 0, 1, gui
	local swirl = Instance.new("ImageLabel")
	swirl.BackgroundTransparency, swirl.AnchorPoint, swirl.Position, swirl.Size, swirl.SizeConstraint = 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.5, 1.5), Enum.SizeConstraint.RelativeXX
	swirl.Image, swirl.ImageTransparency, swirl.Parent = FX.Tex.galaxy, 1, gui
	local view = Instance.new("ViewportFrame")
	view.Size, view.BackgroundTransparency, view.Ambient, view.LightColor, view.LightDirection = UDim2.fromScale(1, 1), 1, rgb(176, 160, 190), rgb(255, 250, 240), V3(-0.4, -0.7, -1)
	view.Parent = gui
	local eye = Instance.new("Camera")
	eye.FieldOfView, eye.CFrame = 10, C(0, 0, 5 / math.tan(rad(5))) -- the screen is 10 high there
	eye.Parent, view.CurrentCamera = view, eye
	gui.Parent = lp:WaitForChild("PlayerGui")
	local size = cam.ViewportSize
	local w = 5 * size.X / size.Y
	local assets = RS:WaitForChild("AbilityAssets")
	local function part(name)
		local src = assets:WaitForChild(name)
		local p = src:Clone()
		p.Parent = view
		return { p = p, size = src.Size, off = src:GetAttribute("Offset") or Vector3.zero }
	end
	local function put(q, cf, s) q.p.Size = (q.size * s):Max(ONE * 0.05) q.p.CFrame = cf * C(q.off * s) end
	-- x and y in halves of the screen, turn: which way it grows in
	for i, m in ipairs({ { -0.86, -1, -0.35, 3 }, { -0.55, -1.02, -0.12, 1.9 }, { 0.6, -1.02, 0.1, 2.1 }, { 0.9, -1, 0.4, 3.1 }, { -1.02, 0.1, -1.4, 2.2 }, { 1.02, 0.25, 1.45, 2 }, { -0.8, 1.02, -2.7, 2.3 }, { 0.75, 1.02, 2.8, 2.5 } }) do
		D.list[i] = { stem = part("muStem"), cap = part("muCap"), x = m[1] * w, y = m[2] * 5, a = m[3], s = m[4], wait = (i % 4) * 0.09, ph = rand() * 6, hue = i / 8 }
	end
	local cc, blur = Instance.new("ColorCorrectionEffect"), Instance.new("BlurEffect")
	cc.Name, blur.Name, blur.Size = "PuffMineCC", "PuffMineBlur", 0
	cc.Parent, blur.Parent = Lighting, Lighting
	sound("mush", nil, 0.5, 0.6)
	D.job = FX.run(120, function(_, t)
		D.t = t
		if t >= D.ends then D.job.stop = true return end
		local on = FX.smooth(t / 0.25) * FX.smooth((D.ends - t) / 1)
		local color = Color3.fromHSV((t * 0.4) % 1, 0.7, 0.9)
		tint.BackgroundColor3, tint.BackgroundTransparency = color, 1 - 0.17 * on
		swirl.ImageColor3, swirl.ImageTransparency, swirl.Rotation = color:Lerp(rgb(255, 255, 255), 0.4), 1 - 0.3 * on, t * 34
		cc.Saturation, cc.Contrast, cc.TintColor = 0.75 * on, 0.2 * on, rgb(255, 255, 255):Lerp(rgb(240, 195, 255), on)
		blur.Size = 4 * on
		cam.CFrame *= A(0, 0, rad(sin(t * 3.2) * 2.8 * on)) * C(sin(t * 2.5) * 0.35 * on, cos(t * 2.8) * 0.25 * on, 0)
		cam.FieldOfView = clamp(fov + sin(t * 3.6) * 5.5 * on, 50, 100)
		for _, m in ipairs(D.list) do
			local k = FX.back(clamp((t - m.wait) / 0.35, 0.02, 1)) * FX.smooth((D.ends - t) / 0.5)
			local cf = C(m.x, m.y, -2) * A(0, 0, -m.a + sin(t * 2.6 + m.ph) * 0.22) * A(0.25, t * 0.7 + m.ph, 0)
			local tall, sq = m.s * 0.85 * k, 0.14 * sin(t * 5.2 + m.ph)
			put(m.stem, cf, V3(m.s * 0.9 * k, tall, m.s * 0.9 * k))
			put(m.cap, cf * C(0, tall * 0.9, 0), V3(1 + sq * 0.5, 1 - sq, 1 + sq * 0.5) * m.s * k)
			m.cap.p.Color = Color3.fromHSV((t * 0.35 + m.hue) % 1, 0.45, 1)
		end
	end, function()
		dizzy = nil
		cam.FieldOfView = fov
		gui:Destroy() cc:Destroy() blur:Destroy()
	end)
end
return M
