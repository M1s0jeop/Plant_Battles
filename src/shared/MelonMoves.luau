-- MelonMoves: what the watermelon's abilities look like: Watermelon Slam, Melon Rodeo and Watermelon Minigun. Only used on the player's own screen.
-- The rules live in WatermelonHandler, RollingMelonHandler and WatermelonMachinegunHandler (numbers in MelonRules); they announce what
-- happens through the MelonFX remote (MelonClient). What you do yourself starts at once with the key.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local bits = require(RS:WaitForChild("VineMoves")).bits
local plant = require(RS:WaitForChild("TrapMoves")).bits
local mouse = require(RS:WaitForChild("BananaMoves"))
local Rules = require(RS:WaitForChild("MelonRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Ball = require(RS:WaitForChild("KiwiRules")) -- how a big ball rolls and bounces
local V3, rgb, C, A = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles
local sin, cos, pi, rand, rad, exp = math.sin, math.cos, math.pi, math.random, math.rad, math.exp
local clamp, min, max = math.clamp, math.min, math.max
local UP, FLAT, ONE = V3(0, 1, 0), V3(1, 0, 1), V3(1, 1, 1)
local lp = Players.LocalPlayer
local M = {}

local Fresh = {
	tint = rgb(255, 255, 255), juice = rgb(255, 74, 96), juice2 = rgb(255, 140, 140), glow = rgb(255, 110, 120), foam = rgb(255, 214, 206), seed = rgb(255, 255, 255),
	bright = rgb(255, 236, 120), ink = rgb(120, 14, 40), vine = V.Look.Garden, dust = rgb(214, 190, 150),
}
local Shade = { -- the pomegranate's shadow clone
	tint = rgb(214, 88, 124), juice = rgb(150, 16, 58), juice2 = rgb(232, 62, 98), glow = rgb(255, 92, 128), foam = rgb(255, 150, 176), seed = rgb(214, 88, 124),
	bright = rgb(255, 130, 160), ink = rgb(58, 12, 30), vine = V.Look.Shadow, dust = rgb(116, 40, 62),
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
local function high(char, root) -- from the hero's middle down to the soles
	local h = char:FindFirstChildOfClass("Humanoid")
	return (h and h.HipHeight or 2) + root.Size.Y / 2
end

------------------------------------------------------------ sound: wet and dull, the sharp highs taken away
for k, n in pairs({ knock = "9113929167", roll = "9119198140" }) do FX.Snd[k] = "rbxassetid://" .. n end
local soft = Instance.new("SoundGroup")
soft.Name = "MelonSounds"
local dull = Instance.new("EqualizerSoundEffect")
dull.HighGain, dull.MidGain, dull.LowGain = -16, -2, 3
dull.Parent = soft
soft.Parent = game:GetService("SoundService")
local PART = { squish = NumberRange.new(0.72, 2.05), whoosh = NumberRange.new(0.42, 3), rustle = NumberRange.new(0.72, 4.7) } -- these recordings start with silence
local function begin(s, name)
	s.SoundGroup = soft
	if PART[name] then s.PlaybackRegionsEnabled, s.PlaybackRegion, s.LoopRegion = true, PART[name], PART[name] end
	s:Play()
	return s
end
local function sound(name, at, volume, speed, seconds) return begin(FX.sound(name, at, volume, speed, seconds), name) end
local function loop(name, part, volume, speed)
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed, s.Looped, s.RollOffMinDistance, s.RollOffMaxDistance = FX.Snd[name], volume, speed, true, 20, 150
	s.Parent = part
	return begin(s, name)
end

------------------------------------------------------------ poses (degrees, then studs)
local REST = { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 0, 0, 0 }, LeftShoulder = { 0, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } }
local DIVE = { dur = 9, fly = true, keys = { -- the melon goes up over the head, then down with it, legs in the air
	{ 0, {} },
	{ 0.1, { Waist = { 26, 0, 0 }, Neck = { 22, 0, 0 }, RightShoulder = { 176, 0, 16 }, LeftShoulder = { 176, 0, -16 }, RightElbow = { 10, 0, 0 }, LeftElbow = { 10, 0, 0 }, RightHip = { -24, 0, 10 }, LeftHip = { 30, 0, -10 }, RightKnee = { -50, 0, 0 }, LeftKnee = { -70, 0, 0 } } },
	{ 0.2, { Waist = { -34, 0, 0 }, Neck = { 26, 0, 0 }, RightShoulder = { 74, 0, 34 }, LeftShoulder = { 74, 0, -34 }, RightElbow = { 16, 0, 0 }, LeftElbow = { 16, 0, 0 }, Root = { -24, 0, 0 }, RightHip = { -44, 0, 20 }, LeftHip = { -44, 0, -20 }, RightKnee = { -58, 0, 0 }, LeftKnee = { -58, 0, 0 } }, true },
} }
local LAND = { dur = 0.8, fly = true, keys = {
	{ 0, { Waist = { -40, 0, 0 }, Neck = { 14, 0, 0 }, RightShoulder = { 44, 0, -10 }, LeftShoulder = { -60, 0, -50 }, RightElbow = { 6, 0, 0 }, LeftElbow = { 14, 0, 0 }, Root = { 0, 0, 0, 0, -1.4, 0 }, RightHip = { 30, 0, 24 }, LeftHip = { 96, 0, -14 }, RightKnee = { -118, 0, 0 }, LeftKnee = { -112, 0, 0 } } },
	{ 0.4, { Root = { 0, 0, 0, 0, -1.35, 0 } } },
	{ 0.8, REST },
} }
local RODEO = { dur = 99, fly = true, keys = { -- arms out for balance, the feet run (see M.ride)
	{ 0, {} },
	{ 0.18, { Waist = { -10, 0, 0 }, Neck = { 10, 0, 0 }, RightShoulder = { 16, 0, 78 }, LeftShoulder = { 16, 0, -78 }, RightElbow = { 14, 0, 0 }, LeftElbow = { 14, 0, 0 }, Root = { 0, 0, 0, 0, -0.35, 0 }, RightHip = { 20, 0, 10 }, LeftHip = { 20, 0, -10 }, RightKnee = { -40, 0, 0 }, LeftKnee = { -40, 0, 0 } } },
} }
local LEAP = { dur = 0.95, fly = true, keys = {
	{ 0, { Waist = { -26, 0, 0 }, Neck = { 10, 0, 0 }, RightShoulder = { 50, 0, 30 }, LeftShoulder = { 50, 0, -30 }, RightElbow = { 90, 0, 0 }, LeftElbow = { 90, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 100, 0, 6 }, LeftHip = { 100, 0, -6 }, RightKnee = { -120, 0, 0 }, LeftKnee = { -120, 0, 0 } } },
	{ 0.55, { Root = { 0, 0, 0 } } },
	{ 0.75, { Waist = { 12, 0, 0 }, Neck = { 8, 0, 0 }, RightShoulder = { 150, 0, 50 }, LeftShoulder = { 150, 0, -50 }, RightElbow = { 10, 0, 0 }, LeftElbow = { 10, 0, 0 }, RightHip = { -10, 0, 18 }, LeftHip = { 20, 0, -18 }, RightKnee = { -20, 0, 0 }, LeftKnee = { -30, 0, 0 } } },
	{ 0.95, REST },
} }
local HOLD = { dur = 99, keys = { -- the gun on the hip, wide stance
	{ 0, {} },
	{ 0.12, { Waist = { -4, -14, 0 }, Neck = { 2, 12, 0 }, RightShoulder = { 20, 0, 0 }, LeftShoulder = { 60, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, Root = { 0, 0, 0, 0, -0.35, 0 }, RightHip = { 0, 0, 16 }, LeftHip = { 34, 0, -12 }, RightKnee = { -34, 0, 0 }, LeftKnee = { -44, 0, 0 } } },
} }

------------------------------------------------------------ small things
local function fling(name, look, pos, n, o) V.fling(name, look.tint, pos, n, o) end
local function mess(pos, look, n, power, size) -- flesh, rind, seeds and juice
	fling("wmChunk", look, pos, n, { size = size * 0.8, power = power, life = 0.9, up = 0.55 })
	fling("wmRind", look, pos, math.ceil(n * 0.6), { size = size, power = power * 0.95, life = 1, up = 0.7 })
	fling("wmSeed", look, pos, n, { size = size * 0.42, power = power * 1.2, life = 0.9, up = 0.6 })
	V.fling("ccDrop", look.juice, pos, n, { size = size * 0.5, power = power, life = 0.6, up = 0.5 })
end
local function splat(pos, color, size, life) -- a puddle that dries up
	local g, n = V.ground(pos, 3, 12)
	if not g then return end
	n = n or UP
	local q = V.piece("pmSplat", color)
	local cf = CFrame.fromMatrix(g + n * (0.04 + rand() * 0.05), n:Cross(V3(0.31, 0.1, 0.94)).Unit, n) * A(0, rand() * 6, 0)
	FX.run(life, function(_, t)
		local out = 0.2 + 0.8 * FX.out(min(1, t / 0.2))
		local dry = 1 - FX.smooth((t - life + 0.6) / 0.6)
		V.put(q, cf, V3(size * out * (0.55 + 0.45 * dry), min(size * 0.3, 2) * dry + 0.01, size * out * (0.55 + 0.45 * dry)))
	end, function() V.drop(q) end)
end
local function crown(pos, color, size, tall, dur, wait) -- juice that shoots up and falls back
	local q = V.piece("pmSplash", color)
	local cf = C(pos) * A(0, rand() * 6, 0)
	FX.run(dur + (wait or 0), function(_, t)
		local k = clamp((t - (wait or 0)) / dur, 0, 1)
		local up = k < 0.3 and FX.out(k / 0.3) or 1 - FX.inn((k - 0.3) / 0.7)
		local wide = size * (0.3 + 0.8 * FX.out(k))
		V.put(q, cf, k <= 0 and 0.01 or V3(wide, tall * up + 0.02, wide))
	end, function() V.drop(q) end)
end
local function spray(pos, look, n, power, size)
	FX.burst(pos, n, { tex = "glow", color = { look.juice2, look.juice }, size = { { 0, size }, { 0.7, size * 0.7 }, { 1, 0 } }, fade = { { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }, life = { 0.5, 1.1 }, speed = { power * 0.5, power }, spread = Vector2.new(50, 180), face = Enum.NormalId.Top, accel = V3(0, -60, 0), add = 0.15, glow = 1.7 })
end
local function mist(pos, look, n, size, speed)
	FX.burst(pos, n, { tex = "smoke", color = { look.foam, look.juice2 }, size = { { 0, size * 0.35 }, { 0.4, size }, { 1, size * 1.4 } }, fade = { { 0, 0.45 }, { 0.5, 0.7 }, { 1, 1 } }, life = { 0.5, 1 }, speed = { speed * 0.4, speed }, spread = Vector2.new(75, 180), drag = 3, spin = { -60, 60 }, add = 0.1, lit = 0.8, glow = 1.6 })
end
-- a melon that falls open into eight slices like a flower. size: how thick it was, open: how far they lean out (degrees)
local function bloom(g, size, look, life, open)
	local W = {}
	local off = rand() * 6
	for i = 1, 8 do W[i] = { q = V.piece("wmWedge", look.tint), a = off + i / 8 * 2 * pi, lean = rad((open or 74) * (0.85 + rand() * 0.25)), ph = rand() * 0.05 } end
	FX.run(life, function(_, t)
		local gone = FX.smooth((t - life + 0.4) / 0.4)
		for _, w in ipairs(W) do
			local k = max(0, t - 0.04 - w.ph)
			local lean = w.lean * (1 - exp(-9 * k) * cos(k * 17))
			local flatten = t < 0.05 and 1 - 5 * t or 1
			V.put(w.q, C(g - UP * (gone * size * 0.35)) * A(0, w.a, 0) * C(0, 0, size * 0.06 * min(1, k * 8)) * A(lean, 0, 0), V3(size, size * flatten, size) * (1 - 0.55 * gone) + ONE * 0.01)
		end
	end, function() for _, w in ipairs(W) do V.drop(w.q) end end)
end
-- slices of melon shoot out of the ground, ring after ring, right to the edge of the reach
local function slices(g, reach, n, size, look, speed)
	local list, rings = {}, max(1, math.floor(n / 8 + 0.5))
	for i = 1, n do
		local ring = (i - 1) % rings + 1
		local r = reach * (0.32 + 0.6 * ring / rings)
		local a = i * 2.39996
		local out = V3(cos(a), 0, sin(a))
		local at = V.ground(g + out * r, 6, 14)
		if at then list[#list + 1] = { q = V.piece("wmSlice", look.tint), at = at, a = math.atan2(out.X, out.Z), t = r / speed, s = size * (0.75 + 0.4 * r / reach) * (0.85 + rand() * 0.3), tilt = rad(14 + rand() * 16), roll = (rand() - 0.5) * 0.5 } end
	end
	local life = reach / speed + 0.95
	FX.run(life, function(_, t)
		for _, s in ipairs(list) do
			local k = t - s.t
			local up = k > 0 and FX.back(min(1, k / 0.16)) * (1 - FX.smooth((k - 0.5) / 0.3)) or 0
			if k > 0 and once(s, "out") then V.fling("ccDrop", look.juice, s.at + UP * 0.4, 2, { size = 0.3 * size ^ 0.5, power = 16, up = 0.9, life = 0.5 }) end
			V.put(s.q, C(s.at - UP * s.s * 0.62 * (1 - up)) * A(0, s.a, 0) * A(s.tilt, 0, s.roll), up > 0.01 and s.s * (0.5 + 0.5 * min(up, 1)) or 0.01)
		end
	end, function() for _, s in ipairs(list) do V.drop(s.q) end end)
end
local function leaves(pos, look, n, power) V.leaves(pos, n, { look = look.vine, power = power, up = 0.7 }) end

------------------------------------------------------------ 1. WATERMELON SLAM
local dives = {} -- [character] = the melon it is falling with
function M.dive(char, shadow)
	local root = rootOf(char)
	if not root or dives[char] then return end
	local look = lookOf(shadow)
	local D = { t = 0, from = root.Position.Y, q = V.piece("wmMelon", look.tint) }
	dives[char] = D
	V.pose(char, DIVE)
	sound("whoosh", root, 0.7, 0.7)
	local a = FX.anchor(root.Position)
	a.Size = V3(4, 0.5, 4)
	local rush = FX.emitter(a, { tex = "streak", color = { look.foam, look.juice2 }, size = { 2.6, 0.6 }, fade = { { 0, 1 }, { 0.15, 0.45 }, { 1, 1 } }, life = { 0.25, 0.4 }, speed = { 10, 20 }, spread = 3, straight = true, orient = "VelocityParallel", face = Enum.NormalId.Top, rate = 0, shape = "Box" })
	for s = -1, 1, 2 do
		FX.ribbon(function() local r = D.r or 2 return D.mid and D.mid + V3(cos(D.t * 22 + s) * s * r * 0.8, r * 0.4, sin(D.t * 22 + s) * s * r * 0.8) or root.Position end, 4, { look.juice, look.foam }, 1, 0.22, { glow = 1.8, fade = 0.15 })
	end
	local rings = 0
	D.job = FX.run(4.2, function(_, t)
		D.t = t
		if D.over or not root.Parent then D.job.stop = true return end
		local eyes = inEyes(char)
		local drop = max(0, D.from - root.Position.Y)
		local s = 3.4 + 5 * clamp(drop / 260, 0, 1) -- the further it falls the bigger it gets
		local up, down = root.Position + UP * (2.6 + s * 0.5), root.Position - UP * (1.6 + s * 0.5)
		local k = FX.smooth((t - 0.09) / 0.09)
		local side = flat(root.CFrame.LookVector)
		D.mid, D.r = up:Lerp(down, k) + side * sin(k * pi) * 2.6, s / 2
		s *= FX.back(clamp(t / 0.1, 0.02, 1)) * (eyes and 0.6 or 1)
		V.put(D.q, C(D.mid) * A(t * 3, t * 13, 0), V3(s, s * (1 + 0.14 * k), s))
		a.CFrame = C(D.mid)
		rush.Rate = k > 0.9 and 60 or 0
		if drop > 60 + rings * 45 and not eyes then
			rings += 1
			local w = FX.disc("ring", C(D.mid), 2, look.foam, { glow = 2.6, both = true })
			local big = 12 + rings * 3
			FX.run(0.45, function(q) w.set(2 + big * FX.out(q), 0.25 + 0.75 * q) end, w.kill)
		end
	end, function()
		V.drop(D.q)
		FX.stopEmit(a, 0.6)
		if dives[char] == D then dives[char] = nil end
	end)
end
function M.diveEnd(char)
	local D = dives[char]
	if D then D.over = true end
	if own(char) then M.landedAt = os.clock() end
end

local SIZE, STAY = { 6.5, 9.5, 15, 24 }, { 0.9, 1.2, 1.6, 2.2 }
local COUNT, SLICE = { 8, 16, 24, 40 }, { 2, 2.8, 4.4, 7 }
function M.slam(char, pos, tier, shadow) -- tier 1 to 4 (MelonRules.TIERS)
	local look = lookOf(shadow)
	M.diveEnd(char)
	local g = V.ground(pos, 4, 14) or pos
	local reach = Rules.TIERS[tier].radius * Up.sp(char, "watermelon_slam")
	local eyes = char and inEyes(char)
	if char and not shadow then V.pose(char, LAND) end
	if bits.far(g, 420) then return end
	local s = SIZE[tier]
	if not eyes then bloom(g, s, look, STAY[tier], 76) end
	crown(g, look.juice, s * 0.9, s * (eyes and 0.35 or 0.95), 0.6)
	if tier >= 2 then crown(g, look.juice2, s * 1.5, s * (eyes and 0.3 or 0.6), 0.7, 0.05) end
	if tier >= 3 then
		crown(g, look.juice, s * 0.55, s * 2.4, 1, 0.04)
		crown(g, look.foam, s * 0.3, s * 3.2, 1.05, 0.02)
	end
	slices(g, reach, COUNT[tier], SLICE[tier], look, 85 + reach)
	bits.wave(g, look.glow, 3, reach * 2.29, 0.3 + reach / 150, 2.6)
	if tier >= 2 then bits.wave(g + UP * 0.2, look.foam, 2, reach * 1.6, 0.4 + reach / 130, 2.2) end
	splat(g, look.juice, s * 0.95, 1.4 + tier * 0.4)
	for i = 1, tier + 2 do
		local a = i * 2.4
		splat(g + V3(cos(a), 0, sin(a)) * s * (0.75 + rand() * 0.8), look.juice, s * (0.12 + rand() * 0.16), 1.2 + tier * 0.4)
	end
	mess(g + UP * s * 0.25, look, 5 + tier * 3, 26 + tier * 13, 0.8 + tier * 0.32)
	spray(g + UP, look, 14 + tier * 10, 34 + tier * 16, 0.8 + tier * 0.25)
	mist(g + UP * s * 0.2, look, 5 + tier * 3, s * 0.7, 10 + tier * 7)
	leaves(g + UP * 2, look, 4 + tier * 2, 18 + tier * 7)
	V.dirt(g, 1 + tier * 0.5, 4 + tier * 2)
	bits.mound(g, s * 0.62, STAY[tier] + 0.3, look.vine)
	FX.light(g + UP * 4, look.glow, min(16 + reach, 46), 0.8 + tier * 0.25, 0.4)
	sound("splat", g, 0.9, 1.05 - tier * 0.13)
	sound("thud", g, 1, 0.95 - tier * 0.1)
	if tier >= 2 then sound("boom2", g, 0.3 + tier * 0.12, 1.25 - tier * 0.13, 1 + tier * 0.3) end
	sound("squish", g, 0.7, 0.8)
	FX.shake((char and own(char) and 0.25 or 0.1) + tier * 0.2, g)
	if tier >= 3 then plant.shout(tier == 4 and "MELONGEDDON!" or "MEGA SPLAT!", g, s * 0.9, look, tier == 4 and 460 or 320) end
end

------------------------------------------------------------ flat as a pancake
local pressed = {}
local function press(doll, base, foot, wide, thin) -- the copy, squeezed towards the ground
	local S = V3(wide, thin, wide)
	local new = not doll.S or (doll.S - S).Magnitude > 0.015
	for i, e in ipairs(doll.list) do
		local rel = e.rel
		if new then
			local f = V3((rel.RightVector * S).Magnitude, (rel.UpVector * S).Magnitude, (rel.LookVector * S).Magnitude)
			e.p.Size = e.size * f
			if e.mesh then e.mesh.Scale = e.scale * f end
		end
		local p = rel.Position
		doll.cfs[i] = base * C(p.X * wide, (p.Y + foot) * thin + 0.06 + i * 0.004, p.Z * wide) * rel.Rotation
	end
	if new then doll.S = S end
	workspace:BulkMoveTo(doll.parts, doll.cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
function M.flat(model, secs, shadow)
	local root = rootOf(model)
	if not root or bits.far(root.Position, 220) then return end
	local look = lookOf(shadow)
	local P = pressed[model]
	if P then P.ends = P.t + secs return end
	P = { t = 0, ends = secs, doll = plant.newDoll(model, 99) }
	if not P.doll then return end
	pressed[model] = P
	local foot = high(model, root)
	plant.hide(model)
	local g0 = V.ground(root.Position, 2, 14) or root.Position - UP * foot
	sound("squish", root, 0.9, 0.75)
	sound("mush", root, 0.8, 0.7)
	mist(g0 + UP * 0.4, look, 5, 2.4, 12)
	bits.wave(g0, look.foam, 1.5, 12, 0.35, 2)
	mess(g0 + UP, look, 3, 18, 0.6)
	plant.shout("SPLAT!", g0, 3.4, look, 170, true)
	local job
	job = FX.run(30, function(_, t)
		P.t = t
		if not root.Parent then job.stop = true return end
		local k = t - P.ends
		if k > 0.42 then job.stop = true return end
		local base = C((V.ground(root.Position, 2, 14) or root.Position - UP * foot)) * root.CFrame.Rotation
		local thin, wide
		if t < 0.09 then thin = 1 - 0.92 * t / 0.09
		elseif k < 0 then thin = 0.08 + 0.05 * sin(t * 15) * exp(-3 * t) + 0.018 * (1 + sin(t * 8)) + (k > -0.4 and 0.05 * sin(t * 50) or 0)
		else thin = 1 - 0.92 * exp(-11 * k) * cos(k * 24) end -- pops up again and wobbles
		wide = 1 + 0.5 * (1 - min(1, thin)) - 0.12 * max(0, thin - 1)
		press(P.doll, base, foot, wide, max(thin, 0.05))
		if k > 0 and once(P, "up") then
			sound("mush", root, 0.6, 1.2)
			V.sparkle(base.Position + UP, V.Look.Garden, 5, 0.5)
		end
	end, function()
		P.doll:kill()
		plant.show(model)
		pressed[model] = nil
	end)
end

------------------------------------------------------------ 2. MELON RODEO
local rides, loose = {}, {} -- [character] = the melon under its feet; [melon] = one that rolls by itself
local function newBall(look)
	local B = { q = V.piece("wmMelon", look.tint), rot = A(0.4, rand() * 6, 0.3), look = look, leaf = {}, sq = 0, juicy = 0 }
	for i = 1, 3 do B.leaf[i] = V.piece("vnLeaf", i == 2 and look.vine.leaf2 or look.vine.leaf) end
	B.a = FX.anchor(V3(0, -300, 0))
	B.dust = FX.emitter(B.a, { tex = "smoke", color = look.dust, size = { { 0, 0.8 }, { 0.4, 2.2 }, { 1, 3 } }, fade = { { 0, 0.55 }, { 0.5, 0.78 }, { 1, 1 } }, life = { 0.5, 0.9 }, speed = { 2, 7 }, spread = 60, drag = 2, accel = V3(0, 3, 0), spin = { -60, 60 }, add = 0, lit = 1, glow = 1.6, face = Enum.NormalId.Top })
	B.dust.Rate, B.dust.Enabled = 0, true
	B.wet = FX.emitter(B.a, { tex = "glow", color = { look.juice2, look.juice }, size = { 0.7, 0.1 }, fade = { { 0, 0.1 }, { 1, 0.6 } }, life = { 0.4, 0.7 }, speed = { 8, 18 }, spread = 40, accel = V3(0, -50, 0), add = 0.1, glow = 1.6, face = Enum.NormalId.Top })
	B.wet.Rate, B.wet.Enabled = 0, true
	B.sound = loop("roll", B.a, 0, 0.7)
	return B
end
local function drawBall(B, mid, r, dt) -- turns as far as it has moved
	local d = B.last and (mid - B.last) * FLAT or Vector3.zero
	B.last = mid
	local way = d.Magnitude
	if way > 1e-3 and way < 20 then B.rot = CFrame.fromAxisAngle(UP:Cross(d.Unit), way / r) * B.rot end
	local v = dt > 0 and min(way / dt, 90) or 0
	B.v = (B.v or 0) + (v - (B.v or 0)) * min(1, dt * 8)
	B.sq *= exp(-5 * dt)
	B.sqT = (B.sqT or 0) + dt
	B.juicy = max(0, B.juicy - dt)
	local y = 1 + B.sq * cos(B.sqT * 20) -- squashed along the world's up, not along the turning melon
	local s = B.rot:VectorToObjectSpace(UP)
	local f = ONE + V3(math.abs(s.X), math.abs(s.Y), math.abs(s.Z)) * (y - 1)
	local at = mid - UP * r * (1 - y)
	V.put(B.q, C(at) * B.rot, f * 2 * r + ONE * 0.01)
	for i, l in ipairs(B.leaf) do V.put(l, C(at) * B.rot * C(0, r * 0.97 * f.Y, 0) * A(0, i * 2.1, 0) * A(rad(70), 0, 0), r * 0.5) end
	B.a.CFrame = C(mid - UP * (r - 0.2))
	B.dust.Rate, B.wet.Rate = clamp(B.v - 6, 0, 40) * 0.7, B.juicy > 0 and 50 or 0
	B.sound.Volume, B.sound.PlaybackSpeed = clamp(B.v / 40, 0, 1) * 0.55, 0.45 + B.v / 90
end
local function squeeze(B, k) B.sq, B.sqT = -k, 0 end
local function killBall(B)
	V.drop(B.q)
	for _, l in ipairs(B.leaf) do V.drop(l) end
	FX.tween(B.sound, 0.2, { Volume = 0 })
	FX.stopEmit(B.a, 1)
end

function M.ride(char, shadow)
	local root = rootOf(char)
	if not root or rides[char] then return end
	local look = lookOf(shadow)
	local B = newBall(look)
	rides[char] = B
	local foot = high(char, root)
	local g = V.ground(root.Position, 2, 14) or root.Position - UP * foot
	V.dirt(g, 1.6, 7)
	bits.mound(g, 3.4, 1.2, look.vine)
	bits.wave(g, look.glow, 2, 22, 0.4, 2.2)
	leaves(g + UP, look, 7, 20)
	sound("dirt", g, 0.8, 0.8)
	sound("mush", g, 0.7, 0.6)
	if own(char) then FX.shake(0.4) end
	local ph = 0
	V.pose(char, RODEO, function(name, c, t)
		local run = clamp((B.v or 0) / 16, 0.12, 1)
		local w = sin(t * 3.1) * 0.16 + sin(t * 5.3) * 0.08 -- never quite steady
		if name == "RightHip" or name == "LeftHip" then return c * A(sin(ph + (name == "RightHip" and 0 or pi)) * 0.85 * run, 0, 0)
		elseif name == "RightKnee" or name == "LeftKnee" then return c * A(-max(0, cos(ph + (name == "RightKnee" and 0 or pi))) * 1.1 * run, 0, 0)
		elseif name == "Root" then return c * A(0, 0, w * 0.5)
		elseif name == "RightShoulder" then return c * A(0, 0, w * 2 + sin(t * 11) * 0.1 * run)
		elseif name == "LeftShoulder" then return c * A(0, 0, w * 2 - sin(t * 11) * 0.1 * run) end
	end)
	B.job = FX.run(30, function(_, t, dt)
		if B.off then return end
		if not root.Parent then M.rideEnd(char, "gone") return end
		ph -= dt * (5 + (B.v or 0) * 0.62) -- the feet run backwards on it
		local r = Rules.radius(t)
		B.r = r
		drawBall(B, root.Position - UP * (foot + r - 0.12), r, dt)
		if B.v > 24 and t > (B.leafAt or 0) then
			B.leafAt = t + 0.35
			leaves(B.last - UP * r * 0.6, look, 1, 9)
		end
	end)
end
local STILL = { dur = 0.01, keys = { { 0, {} } } }
function M.rideEnd(char, kind, pos, vel, size) -- kind: "jump" and "fall" (it stays), "kick" (rolls away), "burst", "gone"
	local B = rides[char]
	if not B then return end
	rides[char] = nil
	B.off, B.job.stop = true, true
	V.pose(char, (kind == "jump" or kind == "burst" or kind == "kick") and LEAP or STILL, kind == "jump" and function(name, c, t)
		if name == "Root" and t < 0.6 then return c * A(-4 * pi * FX.smooth(t / 0.6), 0, 0) end -- two somersaults
	end or nil)
	if kind == "gone" or not pos then killBall(B) return end
	if kind == "burst" then
		killBall(B)
		M.burst(nil, pos, B.r or 3, size or 1, false, B.look == Shade)
		return
	end
	if kind == "jump" then
		squeeze(B, 0.42)
		sound("mush", pos, 0.9, 0.8)
		sound("whoosh", pos, 0.6, 0.8)
		bits.wave(pos + UP * (B.r or 3), B.look.foam, 2, 20, 0.4, 2.4)
		leaves(pos + UP * (B.r or 3), B.look, 6, 18)
	elseif kind == "kick" then
		squeeze(B, 0.3)
		sound("thud", pos, 0.9, 0.8)
		sound("whoosh", pos, 0.6, 0.6)
		mist(pos - vel.Unit * (B.r or 3), B.look, 6, 3, 16)
		FX.shake(0.35, pos)
	end
	M.roll(nil, char, pos, vel, B.r or 3, kind, B.look == Shade, B)
end
-- a melon that rolls or lies there by itself, until M.burst. The one who rode it has it at once, its number (id) comes from the server
function M.roll(id, char, pos, vel, r, kind, shadow, B)
	for L in pairs(loose) do if L.char == char and not L.id and not B then L.id = id return end end -- already there
	if rides[char] and not B then M.rideEnd(char, kind, pos, vel) for L in pairs(loose) do if L.char == char and not L.id then L.id = id end end return end
	if not B then B = newBall(lookOf(shadow)) end
	local L = { id = id, char = char, kind = kind, B = B, S = { pos = pos, vel = vel, r = r }, t = 0 }
	local fuse = kind == "kick" and Rules.KICK_TIME or kind == "fall" and Rules.DROP_TIME or Rules.WAIT_TIME
	loose[L] = true
	L.job = FX.run(fuse + 1.5, function(_, t, dt)
		L.t = t
		local left = min(dt, 0.05)
		while left > 0 do
			local at, n, power = Ball.step(L.S, min(left, 1 / 60))
			left -= 1 / 60
			if at and power > 22 then squeeze(B, 0.2) sound("knock", at, 0.6, 0.5) end
		end
		local near = clamp((t - fuse + 1.3) / 1.3, 0, 1) -- about to burst: it swells and trembles
		local s = r * (1 + 0.12 * near * (0.5 + 0.5 * sin(t * 26)))
		drawBall(B, L.S.pos + UP * (s - r), s, dt)
		if kind ~= "kick" then
			local hot = math.floor(near * (0.5 + 0.5 * sin(t * 26)) * 6 + 0.5) / 6
			if hot ~= L.hot then L.hot = hot B.q.p.Color = B.look.tint:Lerp(B.look.glow, hot * 0.6) end
		end
	end, function() if loose[L] then loose[L] = nil killBall(B) end end)
end
function M.waiting(char) -- your own melon that lies there: its place and size
	for L in pairs(loose) do if L.char == char and L.kind ~= "kick" then return L.S.pos, L.S.r, L end end
	return nil
end
function M.boing(char)
	local pos, r, L = M.waiting(char)
	if not pos then return end
	squeeze(L.B, 0.45)
	sound("mush", pos, 0.8, 0.9)
	bits.wave(pos + UP * r, L.B.look.foam, 2, 14, 0.35, 2)
	V.pose(char, LEAP)
end
function M.burst(id, pos, r, size, smash, shadow) -- size 0 to 1, smash: somebody slammed onto it
	for L in pairs(loose) do
		if id and L.id == id then
			loose[L] = nil
			L.job.stop = true
			killBall(L.B)
		end
	end
	if bits.far(pos, 320) then return end
	local look = lookOf(shadow)
	local g = V.ground(pos, 1, 14)
	local reach = smash and Rules.SMASH_RADIUS or Rules.burstRadius(size)
	local at = g and (g.Y > pos.Y - r - 3) and g or pos - UP * r
	bloom(at, r * (smash and 3 or 2.2), look, smash and 1.5 or 1, 80)
	crown(at, look.juice, r * 2.2, r * (smash and 4.6 or 2.6), 0.7)
	crown(at, look.juice2, r * 3.2, r * 1.6, 0.75, 0.05)
	bits.wave(at, look.glow, 3, reach * 2.29, 0.42, 2.8)
	slices(at, reach, smash and 24 or 10, smash and 4 or 2.6, look, 110)
	splat(at, look.juice, r * 1.6, 2.2)
	mess(pos, look, smash and 18 or 9, smash and 62 or 40, smash and 1.6 or 1.1)
	spray(pos, look, smash and 50 or 24, smash and 80 or 52, 1.1)
	mist(pos, look, smash and 14 or 7, r * 1.2, 22)
	leaves(pos, look, 8, 30)
	FX.light(pos, look.glow, 26, 1.1, 0.35)
	sound("splat", pos, 1, smash and 0.6 or 0.8)
	sound("thud", pos, 0.9, 0.7)
	sound("boom2", pos, smash and 0.7 or 0.4, smash and 0.85 or 1.1, 1)
	FX.shake(smash and 0.95 or 0.5, pos)
	if smash then plant.shout("MELON SMASH!", at, r * 2.6, look, 380) end
end
function M.juicy(char) -- somebody has just been rolled over: the melon drips for a moment
	local B = rides[char]
	if B then B.juicy = 0.7 squeeze(B, 0.14) if own(char) then FX.shake(0.3) end end
end
function M.bump(char, at, n) -- against a wall
	local B = rides[char]
	if B then squeeze(B, 0.25) end
	sound("knock", at, 0.8, 0.5)
	sound("thud", at, 0.6, 0.8)
	FX.shake(0.4, at)
	V.dirt(at + n * 0.5, 0.7, 3)
end

------------------------------------------------------------ 3. WATERMELON MINIGUN
local guns = {}
local look1 = V3(0, 0, -1)
-- aim(): the direction, for your own gun; the others' comes with the attribute MelonAim
function M.gun(char, shadow, aim)
	local root = rootOf(char)
	if not root or guns[char] then return end
	local look = lookOf(shadow)
	local G = { t = 0, dir = root.CFrame.LookVector, kick = 0, spin = 0, turn = 0, next = Rules.GUN_OPEN, n = 0 }
	guns[char] = G
	local body, barrel, bowl = V.piece("wmMelon", look.tint), V.piece("wmBarrel", look.tint), V.piece("wmHalf", look.tint)
	local collar, seeds = {}, {}
	for i = 1, 6 do collar[i] = V.piece("vnLeaf", i % 2 == 0 and look.vine.leaf or look.vine.leaf2) end
	for i = 1, 4 do seeds[i] = V.piece("wmSeed", look.tint) end
	local grips = { V.vine({ n = 7, r = 0.13, tip = 0.9, look = look.vine, bare = true }), V.vine({ n = 7, r = 0.13, tip = 0.9, look = look.vine, bare = true }) }
	local muzzle, hit = FX.anchor(root.Position), FX.anchor(root.Position)
	local flash = FX.emitter(muzzle, { tex = "flare", color = { look.foam, look.juice2 }, size = { 1.7, 0.4 }, life = { 0.05, 0.08 }, glow = 2.4, add = 0.7 })
	local juice = FX.emitter(muzzle, { tex = "glow", color = { look.juice2, look.juice }, size = { 0.45, 0.05 }, life = { 0.2, 0.4 }, speed = { 10, 26 }, spread = 16, accel = V3(0, -40, 0), add = 0.1, glow = 1.6, face = Enum.NormalId.Front })
	local spit = FX.emitter(hit, { tex = "glow", color = { look.juice2, look.juice }, size = { 0.6, 0.05 }, life = { 0.2, 0.45 }, speed = { 6, 18 }, spread = 180, accel = V3(0, -50, 0), add = 0.1, glow = 1.6 })
	local shots = {}
	for i = 1, 3 do
		local s = Instance.new("Sound")
		s.SoundId, s.Volume, s.RollOffMinDistance, s.RollOffMaxDistance, s.SoundGroup, s.Parent = FX.Snd.knock, 0.34, 20, 150, soft, muzzle
		shots[i] = s
	end
	sound("creak2", root, 0.6, 1.1, 0.4)
	sound("rustle", root, 0.6, 1, 0.4)
	leaves(root.Position + UP, look, 5, 14)
	local right, left = root.Position, root.Position
	V.pose(char, HOLD, function(name, c)
		if name == "RightShoulder" then return V.aim(char, "Right", right) elseif name == "LeftShoulder" then return V.aim(char, "Left", left) end
	end)
	local function shoot()
		local from = muzzle.Position
		local d = (G.dir + V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 2 * Rules.SEED_SPREAD).Unit
		G.n += 1
		G.kick = 1
		flash:Emit(1)
		juice:Emit(3)
		local s = shots[G.n % 3 + 1]
		s.PlaybackSpeed = 0.95 + 0.35 * Rules.ramp(G.t) + rand() * 0.08
		s:Play()
		if G.n % 3 == 0 then fling("wmRind", look, G.eject, 1, { size = 0.4, power = 13, up = 0.9, life = 0.7, push = G.side * 9 }) end
		if own(char) then FX.shake(0.1 + 0.12 * Rules.ramp(G.t)) end
		if bits.far(from, 200) then return end
		local ray = RaycastParams.new()
		ray.FilterDescendantsInstances = { char, V.folder, FX.folder }
		local far = workspace:Raycast(from, d * Rules.SEED_RANGE, ray)
		local len = far and far.Distance or Rules.SEED_RANGE
		local q = V.piece("wmSeed", look.tint)
		local face = CFrame.lookAt(Vector3.zero, d) * A(-pi / 2, 0, 0)
		FX.run(len / Rules.SEED_SPEED, function(k, t) V.put(q, C(from + d * len * k) * face * A(0, t * 30, 0), V3(0.5, 1.35, 0.5)) end, function()
			V.drop(q)
			if not far or not hit.Parent then return end
			hit.Position = far.Position + far.Normal * 0.2
			spit:Emit(5)
			if G.n % 4 == 0 then fling("wmChunk", look, far.Position, 1, { size = 0.35, power = 12, life = 0.5 }) end
		end)
	end
	local long = Rules.GUN_TIME * Up.sp(char, "watermelon_machinegun")
	G.job = FX.run(long + 1, function(_, t, dt)
		G.t = t
		if G.over or not root.Parent then G.job.stop = true return end
		local want = aim and aim() or char:GetAttribute("MelonAim") or root.CFrame.LookVector
		G.dir = aim and want or G.dir:Lerp(want, min(1, dt * 14))
		G.dir = G.dir.Magnitude > 0.05 and G.dir.Unit or look1
		local ramp = Rules.ramp(t)
		G.kick *= exp(-16 * dt)
		G.turn += dt * (4 + 30 * ramp)
		local open = FX.back(clamp(t / 0.22, 0.02, 1))
		local eyes = inEyes(char)
		local cam = workspace.CurrentCamera.CFrame
		local size = eyes and 0.62 or 1.3
		local yaw = CFrame.lookAt(Vector3.zero, flat(G.dir, flat(root.CFrame.LookVector)))
		local mid = eyes and cam * V3(1.35, -1.3, -1.5) or root.Position + yaw * V3(1.55, -0.2, -1.1)
		local cf = CFrame.lookAt(mid, mid + G.dir, math.abs(G.dir.Y) > 0.98 and yaw.LookVector or UP) * C(0, 0, (0.35 * G.kick) * size) * A(0.05 * G.kick, 0, sin(t * 40) * 0.02 * ramp)
		local s = size * open
		V.put(body, cf * A(-pi / 2, 0, 0) * A(0, 0.4, 0), V3(1.75, 2.3, 1.75) * s)
		V.put(barrel, cf * C(0, 0, -0.85 * s) * A(-pi / 2, 0, 0) * A(0, G.turn, 0), V3(1.25, 2.3, 1.25) * s)
		local full = 1 - 0.75 * clamp(t / long, 0, 1) -- the melon it shoots from gets emptier
		V.put(bowl, cf * C(0, 0.78 * s, 0.3 * s) * A(-0.2, 0, 0.12), V3(1.5, 1.5 * full, 1.5) * s)
		for i, l in ipairs(collar) do V.put(l, cf * C(0, 0, -0.95 * s) * A(-pi / 2, 0, 0) * A(0, i / 6 * 2 * pi, 0) * C(0, 0, 0.5 * s) * A(rad(38) + 0.16 * G.kick, 0, 0), 0.95 * s) end
		for i, q in ipairs(seeds) do -- seeds hop into the gun
			local k = (t * (1.5 + 3 * ramp) + i / 4) % 1
			V.put(q, cf * C((0.5 - k) * 0.7 * s, (1 + sin(k * pi) * 0.8) * s, 0.3 * s) * A(k * 9, 0, k * 5), 0.42 * s)
		end
		local a, b = cf * V3(0, -0.75, 0.75), cf * V3(-0.75, 0.35, -0.75)
		right, left = a, b
		grips[1]:draw(function(u) return cf * (V3(0, -0.75 * sin(u * pi) - 0.35, 0.35 + 0.8 * u) * s) end, 1, function() return size end)
		grips[2]:draw(function(u) return cf * (V3(-0.6 - 0.45 * sin(u * pi), 0.35, -0.35 - 0.85 * u) * s) end, 1, function() return size end)
		muzzle.CFrame = cf * C(0, 0, -3.1 * s)
		G.eject, G.side = cf * V3(0.7, 0.2, 0), cf.RightVector
		if t >= G.next and t < long + (aim and 0 or 0.2) then
			G.next = max(G.next + Rules.interval(t), t - 0.05)
			shoot()
		end
	end, function()
		if guns[char] == G then guns[char] = nil end
		V.pose(char, STILL)
		if root.Parent and not inEyes(char) then -- it falls apart
			mess(body.p.Position, look, 3, 16, 0.7)
			leaves(body.p.Position, look, 5, 14)
			sound("mush", root, 0.5, 1)
		end
		for _, q in ipairs({ body, barrel, bowl }) do V.drop(q) end
		for _, l in ipairs(collar) do V.drop(l) end
		for _, q in ipairs(seeds) do V.drop(q) end
		for _, v in ipairs(grips) do v:kill() end
		FX.gone(muzzle, 0.6)
		FX.gone(hit, 1.5)
	end)
end
function M.gunEnd(char) local G = guns[char] if G then G.over = true end end

------------------------------------------------------------ the melon that grows on somebody's head
local ripe = {}
function M.grow(model, n, shadow)
	local root = rootOf(model)
	if not root or bits.far(root.Position, 240) then return end
	local Q = ripe[model]
	if Q then
		if n > Q.n then Q.hit = Q.t end
		Q.n = n
		return
	end
	local look = lookOf(shadow)
	local _, tall = bits.sizeOf(model, root)
	local head = model:FindFirstChild("Head")
	local w = head and clamp(head.Size.X / 1.2, 0.8, 3) or 1.4
	Q = { n = n, t = 0, hit = 0, s = 0, q = V.piece("wmMelon", look.tint), curl = V.vine({ n = 10, r = 0.1 * w, tip = 0.35, look = look.vine, leaves = 2, leaf = 0.7 * w }), leaf = {}, sway = Vector3.zero, sv = Vector3.zero, last = root.Position }
	for i = 1, 4 do Q.leaf[i] = V.piece("vnLeaf", i % 2 == 0 and look.vine.leaf or look.vine.leaf2) end
	ripe[model] = Q
	local job
	job = FX.run(30, function(_, t, dt)
		Q.t = t
		if Q.over or not root.Parent then job.stop = true return end
		local k = Q.n / Rules.SEEDS
		local want = (0.55 + 2.5 * k ^ 0.8) * w
		Q.s += (want - Q.s) * min(1, dt * 14)
		local pulse = exp(-9 * (t - Q.hit)) * 0.3
		local hot = k > 0.7 and (0.5 + 0.5 * sin(t * 30)) * (k - 0.7) / 0.3 or 0
		-- it is heavy: it lags behind and wobbles
		local v = (root.Position - Q.last) / max(dt, 1e-3)
		Q.last = root.Position
		Q.sv += (-Q.sway * 130 - Q.sv * 9 - (v.Magnitude < 90 and v or Vector3.zero) * FLAT * 1.1) * min(dt, 0.04)
		Q.sway += Q.sv * min(dt, 0.04)
		local lean = Q.sway.Magnitude > 0.7 and Q.sway.Unit * 0.7 or Q.sway
		local top = head and head.Parent and (head.CFrame * C(0, head.Size.Y * 0.42, 0)) or root.CFrame * C(0, tall * 0.42, 0)
		local up = (UP + lean).Unit
		local s = inEyes(model) and 0.01 or Q.s * (1 + pulse + 0.1 * hot)
		local cf = CFrame.fromMatrix(top.Position, up:Cross(V3(0.1, 0, 1)).Unit, up)
		local h = s * (1 - pulse * 0.8)
		V.put(Q.q, cf * C(0, h * 0.46, 0) * A(0, t * 0.6, 0.12), V3(s, h, s))
		for i, l in ipairs(Q.leaf) do V.put(l, cf * A(0, i * pi / 2, 0) * C(0, 0.05, s * 0.12) * A(rad(80), 0, 0), min(s * 0.55, w)) end
		Q.curl:draw(function(u) local a = u * 8 return cf * V3(cos(a) * s * 0.17 * u, h * 0.94 + u * s * 0.42, sin(a) * s * 0.17 * u) end, max(0.001, min(1, k * 1.6)), function() return inEyes(model) and 0.02 or 1 end)
		local c = math.floor(hot * 6 + 0.5) / 6
		if c ~= Q.c then Q.c = c Q.q.p.Color = look.tint:Lerp(look.glow, c * 0.75) end
	end, function()
		V.drop(Q.q)
		Q.curl:kill()
		for _, l in ipairs(Q.leaf) do V.drop(l) end
		if ripe[model] == Q then ripe[model] = nil end
	end)
end
function M.pop(model, pos, n, shadow) -- ripe (n = all the seeds) or early
	local Q = model and ripe[model]
	if Q then
		Q.over = true
		ripe[model] = nil
		if Q.q.p.Parent then pos = Q.q.p.Position end
	end
	if not pos or bits.far(pos, 260) then return end
	local look = lookOf(shadow)
	local k = n / Rules.SEEDS
	local full = k >= 1
	mess(pos, look, full and 8 or 3, full and 34 or 16, full and 0.95 or 0.5)
	spray(pos, look, full and 18 or 6, full and 40 or 18, 0.8)
	mist(pos, look, full and 6 or 2, full and 3.6 or 1.6, full and 16 or 8)
	sound("splat", pos, full and 0.8 or 0.4, full and 0.95 or 1.2)
	if not full then return end
	local r = V.piece("wmHalf", look.tint) -- the halves fly apart
	V.drop(r)
	for i = -1, 1, 2 do
		local q = V.piece("wmHalf", look.tint)
		local a = rand() * 6
		local v, at = V3(cos(a) * i * 13, 22, sin(a) * i * 13), pos
		FX.run(0.9, function(u, t, dt)
			v -= UP * 70 * dt
			at += v * dt
			V.put(q, C(at) * A(t * 7 * i, a, t * 5), 2.3 * (1 - FX.smooth((u - 0.6) / 0.4)) + 0.01)
		end, function() V.drop(q) end)
	end
	local g = V.ground(pos, 1, 24)
	bits.wave(g or pos, look.glow, 2, Rules.POP_RADIUS * 2.29, 0.38, 2.8)
	if g then
		splat(g, look.juice, 5, 2)
		crown(g, look.juice, 4.4, 3.4, 0.5)
	end
	sound("boom2", pos, 0.3, 1.3, 0.6)
	FX.shake(0.4, pos)
	plant.shout("POP!", pos, 1.5, look, 190)
	if model and model:FindFirstChild("UpperTorso") then plant.flinch(model) end
end
M.bits = { splat = splat, crown = crown, spray = spray, mist = mist, sound = sound } -- also used by TomatoMoves
M.rides, M.loose, M.guns, M.ripe = rides, loose, guns, ripe
return M
