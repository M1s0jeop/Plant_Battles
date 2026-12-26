-- KiwiMoves: what the kiwi's abilities look like: the burst that pushes everybody away, the three circling kiwis and the big kiwi ball.
-- Only used on the player's own screen. The rules live in KiwiHandler, KiwiOrbitHandler and KiwiTossHandler; they announce what happens through
-- the KiwiFX remote (KiwiFXClient). Where the kiwis are and how the ball flies, KiwiRules tells both sides. What you do yourself starts at once with the key.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local Rules = require(RS:WaitForChild("KiwiRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local bits = require(RS:WaitForChild("VineMoves")).bits
local mouse = require(RS:WaitForChild("BananaMoves")) -- what the mouse points at
local plant = require(RS:WaitForChild("TrapMoves")).bits -- words, puffs, flinching
local V3, rgb, C, A = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles
local sin, cos, pi, rand, rad, exp = math.sin, math.cos, math.pi, math.random, math.rad, math.exp
local clamp, min, max = math.clamp, math.min, math.max
local UP, FLAT, ONE = V3(0, 1, 0), V3(1, 0, 1), V3(1, 1, 1)
local NEON = Enum.Material.Neon
local lp = Players.LocalPlayer
local M = {}
for k, n in pairs({ mush = "9113520310", knock = "9113929167", splat = "9114520455", squish = "9114631768", nutcrack = "9113581599", chomp = "9125466770" }) do FX.Snd[k] = "rbxassetid://" .. n end

local Kiwi = { tint = rgb(255, 255, 255), juice = rgb(122, 210, 40), deep = rgb(66, 146, 24), bright = rgb(198, 250, 112), glow = rgb(190, 255, 104), ink = rgb(30, 54, 14), leaf = rgb(122, 206, 50), leaf2 = rgb(76, 156, 34), petal = rgb(240, 250, 214) }
-- everything the shadow clone does is a cold rose
local Shade = { tint = rgb(196, 120, 176), juice = rgb(188, 44, 140), deep = rgb(104, 18, 74), bright = rgb(255, 136, 214), glow = rgb(255, 128, 214), ink = rgb(50, 8, 36), leaf = rgb(150, 28, 106), leaf2 = rgb(88, 14, 66), petal = rgb(240, 160, 220) }
-- the juices the ball can soak up: colour, and what grows out of it
local JUICE = {
	Blast = { juice = rgb(255, 172, 30), deep = rgb(214, 96, 10), bright = rgb(255, 232, 120), glow = rgb(255, 214, 90), ink = rgb(92, 40, 4), word = "BLAST!", grow = "snPetal", size = V3(0.8, 0.62, 0.8), paint = rgb(255, 255, 255) },
	Thorn = { juice = rgb(255, 70, 112), deep = rgb(170, 18, 62), bright = rgb(255, 172, 192), glow = rgb(255, 120, 154), ink = rgb(86, 6, 30), word = "THORNS!", grow = "vnThorn", size = V3(0.85, 0.75, 0.85), paint = rgb(255, 160, 176) },
	Snare = { juice = rgb(22, 184, 118), deep = rgb(8, 106, 72), bright = rgb(136, 255, 190), glow = rgb(92, 255, 164), ink = rgb(4, 52, 34), word = "SNARE!", grow = "vnLeaf", size = V3(0.8, 0.7, 0.8), paint = rgb(70, 200, 90) },
	Heavy = { juice = rgb(196, 122, 62), deep = rgb(118, 64, 28), bright = rgb(250, 214, 158), glow = rgb(255, 204, 130), ink = rgb(66, 32, 10), word = "HEAVY!", grow = "ccShell", size = V3(0.62, 0.42, 0.62), paint = rgb(214, 160, 110) },
	Stink = { juice = rgb(160, 104, 224), deep = rgb(92, 48, 150), bright = rgb(222, 188, 255), glow = rgb(196, 146, 255), ink = rgb(46, 18, 84), word = "STINK!", grow = "ftBubble", size = V3(0.62, 0.62, 0.62), paint = rgb(206, 160, 255) },
	Slick = { juice = rgb(240, 52, 34), deep = rgb(160, 18, 12), bright = rgb(255, 160, 116), glow = rgb(255, 118, 84), ink = rgb(84, 8, 4), word = "SLICK!", grow = "ccDrop", size = V3(0.55, 0.5, 0.55), paint = rgb(255, 92, 64) },
}
for _, j in pairs(JUICE) do j.tint, j.leaf, j.leaf2, j.petal = Kiwi.tint, j.juice, j.deep, j.bright end
local function lookOf(shadow) return shadow and Shade or Kiwi end

local function flat(d, other)
	d *= FLAT
	return d.Magnitude > 0.05 and d.Unit or other or V3(0, 0, -1)
end
local function rootOf(m) return m and m.Parent and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) end
local function mineFirst(char) return char ~= nil and char == lp.Character and mouse.firstPerson() end
local function atEyes(pos, reach) return mouse.firstPerson() and (workspace.CurrentCamera.CFrame.Position - pos).Magnitude < reach end -- nothing big may jump up right in front of your own eyes
local function lying(p, n) -- flat on the ground
	n = n and n.Y > 0.4 and n or UP
	return CFrame.fromMatrix(p + n * 0.05, n:Cross(V3(0.31, 0.1, 0.94)).Unit, n)
end
local function fib(i, n)
	local y = 1 - 2 * (i - 0.5) / n
	local r, a = math.sqrt(1 - y * y), i * 2.39996
	return V3(cos(a) * r, y, sin(a) * r)
end

------------------------------------------------------------ poses (degrees, then studs)
local REST = { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 0, 0, 0 }, LeftShoulder = { 0, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } }
local BITE = { dur = 0.66, fly = true, keys = { -- both hands at the mouth, then everything is thrown open
	{ 0, { Waist = { -26, 0, 0 }, Neck = { -18, 0, 0 }, RightShoulder = { 88, 0, -34 }, LeftShoulder = { 88, 0, 34 }, RightElbow = { 112, 0, 0 }, LeftElbow = { 112, 0, 0 }, Root = { 0, 0, 0, 0, -0.75, 0 }, RightHip = { 52, 0, 8 }, LeftHip = { 52, 0, -8 }, RightKnee = { -84, 0, 0 }, LeftKnee = { -84, 0, 0 } } },
	{ 0.07, {} },
	{ 0.17, { Waist = { 30, 0, 0 }, Neck = { 30, 0, 0 }, RightShoulder = { 20, 0, 108 }, LeftShoulder = { 20, 0, -108 }, RightElbow = { 4, 0, 0 }, LeftElbow = { 4, 0, 0 }, Root = { 0, 0, 0, 0, 0.75, 0 }, RightHip = { -14, 0, 26 }, LeftHip = { -14, 0, -26 }, RightKnee = { -20, 0, 0 }, LeftKnee = { -20, 0, 0 } }, true },
	{ 0.34, { Waist = { 24, 0, 0 }, RightShoulder = { 12, 0, 92 }, LeftShoulder = { 12, 0, -92 }, Root = { 0, 0, 0, 0, 0.35, 0 } } },
	{ 0.46, { Waist = { -14, 0, 0 }, Neck = { 4, 0, 0 }, RightShoulder = { 26, 0, 40 }, LeftShoulder = { 26, 0, -40 }, Root = { 0, 0, 0, 0, -0.45, 0 }, RightHip = { 38, 0, 12 }, LeftHip = { 38, 0, -12 }, RightKnee = { -58, 0, 0 }, LeftKnee = { -58, 0, 0 } } },
	{ 0.66, REST },
} }
local HURLED = { dur = 0.62, fly = true, keys = { -- folded in the middle, arms and legs trail behind
	{ 0, { Waist = { -46, 0, 0 }, Neck = { -20, 0, 0 }, RightShoulder = { 104, 0, 22 }, LeftShoulder = { 104, 0, -22 }, RightElbow = { 8, 0, 0 }, LeftElbow = { 8, 0, 0 }, Root = { 20, 0, 0 }, RightHip = { 84, 0, 10 }, LeftHip = { 66, 0, -10 }, RightKnee = { -14, 0, 0 }, LeftKnee = { -30, 0, 0 } } },
	{ 0.3, { Root = { 34, 0, 0 }, RightShoulder = { 128, 0, 40 }, LeftShoulder = { 118, 0, -44 } } },
	{ 0.62, REST },
} }
local LOFT = { dur = 0.7, keys = { -- scoops them up from the ground and sends them round
	{ 0, {} },
	{ 0.08, { Waist = { -38, 0, 0 }, Neck = { 22, 0, 0 }, RightShoulder = { 26, 0, 22 }, LeftShoulder = { 26, 0, -22 }, RightElbow = { 20, 0, 0 }, LeftElbow = { 20, 0, 0 }, Root = { 0, 0, 0, 0, -0.8, 0 }, RightHip = { 66, 0, 10 }, LeftHip = { 66, 0, -10 }, RightKnee = { -92, 0, 0 }, LeftKnee = { -92, 0, 0 } } },
	{ 0.22, { Waist = { 16, 28, 0 }, Neck = { 24, -10, 0 }, RightShoulder = { 158, 0, 38 }, LeftShoulder = { 150, 0, -50 }, RightElbow = { 10, 0, 0 }, LeftElbow = { 10, 0, 0 }, Root = { 0, 0, 0, 0, 0.3, 0 }, RightHip = { -8, 0, 10 }, LeftHip = { 20, 0, -10 }, RightKnee = { -10, 0, 0 }, LeftKnee = { -34, 0, 0 } }, true },
	{ 0.42, { Waist = { 8, -34, 0 }, Neck = { 6, 20, 0 }, RightShoulder = { 96, 0, 66 }, LeftShoulder = { 60, 0, -84 }, Root = { 0, 0, 0 } } },
	{ 0.7, REST },
} }
local PITCH = { dur = 0.6, keys = { -- like a pitcher: the knee comes up, a long step, over the shoulder
	{ 0, { Waist = { 12, -46, 0 }, Neck = { 2, 38, 0 }, RightShoulder = { 150, 0, 58 }, RightElbow = { 96, 0, 0 }, LeftShoulder = { 92, 0, -10 }, LeftElbow = { 8, 0, 0 }, Root = { 0, 0, 0, 0, -0.1, 0.35 }, LeftHip = { 88, 0, -4 }, LeftKnee = { -82, 0, 0 }, RightHip = { -6, 0, 8 }, RightKnee = { -18, 0, 0 } } },
	{ 0.07, {} },
	{ 0.17, { Waist = { -34, 44, 0 }, Neck = { 18, -30, 0 }, RightShoulder = { 58, 0, -22 }, RightElbow = { 4, 0, 0 }, LeftShoulder = { -40, 0, -36 }, LeftElbow = { 50, 0, 0 }, Root = { 0, 0, 0, 0, -0.5, -0.5 }, LeftHip = { 56, 0, -6 }, LeftKnee = { -56, 0, 0 }, RightHip = { -44, 0, 8 }, RightKnee = { -18, 0, 0 } }, true },
	{ 0.34, { Waist = { -38, 52, 0 }, RightShoulder = { 20, 0, -34 } } },
	{ 0.6, REST },
} }
local CRUSH = { dur = 0.5, keys = { -- a fist that squeezes from far away
	{ 0, { Waist = { 4, 20, 0 }, Neck = { 0, -14, 0 }, RightShoulder = { 96, 0, 6 }, RightElbow = { 0, 0, 0 }, LeftShoulder = { -20, 0, -26 }, LeftElbow = { 40, 0, 0 } } },
	{ 0.1, { Waist = { -8, -14, 0 }, Neck = { 6, 12, 0 }, RightShoulder = { 70, 0, 14 }, RightElbow = { 86, 0, 0 }, Root = { 0, 0, 0, 0, -0.25, 0 }, RightHip = { 14, 0, 8 }, LeftHip = { 26, 0, -8 }, RightKnee = { -28, 0, 0 }, LeftKnee = { -38, 0, 0 } }, true },
	{ 0.26, {} },
	{ 0.5, REST },
} }

------------------------------------------------------------ sound: wet and dull, the sharp highs taken away
local soft = Instance.new("SoundGroup")
soft.Name = "KiwiSounds"
local dull = Instance.new("EqualizerSoundEffect")
dull.HighGain, dull.MidGain, dull.LowGain = -18, -2, 3
dull.Parent = soft
soft.Parent = game:GetService("SoundService")
task.spawn(function()
	local bank = {}
	for _, n in ipairs({ "mush", "knock", "splat", "squish", "whoosh", "pass", "boom2", "thud", "swell", "chomp", "rustle" }) do
		local s = Instance.new("Sound")
		s.Name, s.SoundId, s.Parent = n, FX.Snd[n], soft
		bank[#bank + 1] = s
	end
	game:GetService("ContentProvider"):PreloadAsync(bank)
end)
local PART = { squish = NumberRange.new(0.72, 2.05), whoosh = NumberRange.new(0.42, 3), pass = NumberRange.new(0.95, 2.7), rustle = NumberRange.new(0.72, 4.7) } -- these recordings start with silence
local function sound(name, at, volume, speed, seconds)
	local s = FX.sound(name, at, volume, speed, seconds)
	s.SoundGroup = soft
	if PART[name] then s.PlaybackRegionsEnabled, s.PlaybackRegion = true, PART[name] end
	s:Play()
	return s
end

------------------------------------------------------------ small things
local function drops(pos, look, n, size, power, push) V.fling("ccDrop", look.juice, pos, n, { size = size, power = power, life = 0.65, up = 0.45, fall = 84, push = push }) end
local function pips(pos, n, power, push) V.fling("kwSeed", nil, pos, n, { size = 0.55, power = power, life = 0.8, up = 0.35, fall = 70, push = push }) end
local function chunks(pos, look, n, size, power, push) V.fling("kwChunk", look.tint, pos, n, { size = size, power = power, life = 0.95, up = 0.55, fall = 78, push = push }) end
local function slices(pos, look, n, size, power, push) V.fling("kwSlice", look.tint, pos, n, { size = size, power = power, life = 1, up = 0.6, fall = 66, push = push }) end
local function splash(pos, look, size, normal) -- a crown of juice that jumps up and falls back
	if atEyes(pos, size * 1.5 + 4) then return end
	local q = V.piece("pmSplash", look.juice)
	local cf = normal and CFrame.fromMatrix(pos, normal:Cross(V3(0.31, 0.2, 0.94)).Unit, normal) or C(pos) * A(0, rand() * 6, 0)
	FX.run(0.44, function(k)
		local up = k < 0.32 and FX.out(k / 0.32) or 1 - FX.inn((k - 0.32) / 0.68)
		local wide = size * (0.35 + 0.75 * FX.out(k))
		V.put(q, cf, V3(wide, size * 1.25 * up + 0.02, wide))
	end, function() V.drop(q) end)
end
local function splat(pos, look, size, life) -- a puddle that dries up
	local g, n = V.ground(pos, 3, 14)
	if not g then return end
	local q = V.piece("pmSplat", look.juice)
	local cf = lying(g, n) * A(0, rand() * 6, 0)
	FX.run(life, function(_, t)
		local out = 0.2 + 0.8 * FX.out(min(1, t / 0.2))
		local dry = 1 - FX.smooth((t - life + 0.6) / 0.6)
		V.put(q, cf, V3(size * out * (0.55 + 0.45 * dry), size * 0.5 * dry + 0.01, size * out * (0.55 + 0.45 * dry)))
	end, function() V.drop(q) end)
end
local function halves(pos, look, size, dir, power) -- the fruit splits in two, the cut faces show
	dir = dir and dir.Magnitude > 0.05 and dir.Unit or V3(rand() - 0.5, 0.2, rand() - 0.5).Unit
	for s = -1, 1, 2 do
		local q = V.piece("kwHalf", look.tint)
		local v, at = dir * s * power + UP * (12 + rand() * 6), pos
		local turn = CFrame.fromMatrix(Vector3.zero, dir:Cross(V3(0.2, 0.97, 0.1)).Unit, dir * -s)
		local spin = V3(rand() - 0.5, s * 0.8, rand() - 0.5) * 9
		FX.run(0.95, function(k, _, dt)
			v += UP * -58 * dt
			at += v * dt
			turn = A(spin.X * dt, spin.Y * dt, spin.Z * dt) * turn
			V.put(q, C(at) * turn, size * (1 - FX.smooth((k - 0.65) / 0.35)) + 0.01)
		end, function() V.drop(q) end)
	end
end
local function star(pos, look, radius, dur) -- the cut face of a giant kiwi flashes up on the ground
	local g, n = V.ground(pos, 4, 16)
	if not g then return end
	local cf = lying(g, n)
	local face, rays = V.piece("kwSlice", look.tint), V.piece("kwRays", look.bright)
	rays.p.Material = NEON
	local turn = rand() * 6
	local tall, thin = 1, 0
	if atEyes(g, radius + 5) then tall, thin = 0.15, 0.3 end
	FX.run(dur, function(k)
		local w = radius * (0.12 + 0.88 * FX.out(min(1, k * 1.7)))
		V.put(face, cf * C(0, 0.12, 0) * A(0, turn + k * 0.7, 0), V3(w * 1.9, 2.2 * tall * (1 - k) + 0.1, w * 1.9))
		face.p.Transparency = 0.12 + thin + (0.88 - thin) * FX.smooth((k - 0.18) / 0.82)
		V.put(rays, cf * C(0, 0.5, 0) * A(0, turn - k * 0.5, 0), V3(w * 1.05, 4 * tall * (1 - k) + 0.1, w * 1.05))
		rays.p.Transparency = 0.1 + thin + (0.9 - thin) * k ^ 0.8
	end, function() V.drop(face) V.drop(rays) end)
end
local function wheels(pos, look, n, from, to, size, dur) -- slices that roll away in all directions
	local turn = rand() * 6
	for i = 1, n do
		local a = i / n * 2 * pi + turn
		local d = V3(cos(a), 0, sin(a))
		local near, far = V.ground(pos + d * from, 5, 16), V.ground(pos + d * to, 8, 20)
		local y0 = near and near.Y or pos.Y - 3
		local y1 = far and far.Y or y0
		local s = size * (0.8 + rand() * 0.4)
		local q = V.piece("kwSlice", look.tint)
		local axis, lean = UP:Cross(d), (rand() - 0.5) * 0.5
		FX.run(dur * (0.9 + rand() * 0.25), function(k)
			local r = from + (to - from) * FX.out(k)
			local shrink = 1 - FX.smooth((k - 0.7) / 0.3)
			local hop = math.abs(sin(k * pi * 2.5)) * 1.4 * (1 - k)
			V.put(q, CFrame.fromMatrix(V3(pos.X + d.X * r, y0 + (y1 - y0) * FX.out(k) + s * 0.5 * shrink + hop, pos.Z + d.Z * r), d, axis) * A(0, -(r - from) / (s * 0.5), 0) * A(lean * k, 0, 0), s * shrink * min(1, k * 9) + 0.01)
		end, function() V.drop(q) end)
	end
end
local function smack(model, dir, look, hard) -- somebody is hit: the body gives way, juice on the other side
	local root = rootOf(model)
	if not root then return end
	if model:FindFirstChild("UpperTorso") and not model:GetAttribute("IsBoss") and not model:GetAttribute("VineRooted") then
		if hard then V.pose(model, HURLED) else plant.flinch(model) end
	end
	if bits.far(root.Position, 200) then return end
	splash(root.Position + dir * 0.8, look, hard and 2.6 or 1.8, dir)
	drops(root.Position, look, hard and 9 or 5, 0.6, 20, dir * 16)
	pips(root.Position, hard and 5 or 3, 20, dir * 14)
	if model == lp.Character then FX.shake(hard and 0.5 or 0.28) FX.edge("ink", look.juice, 0.55, 0.55) end
end
M.aim = mouse.aim

------------------------------------------------------------ 1. KIWI DISENGAGE
local startedAt = { push = -9, orbit = -9 }
function M.push(body, pushed, shadow, now) -- now: your own, started with the key
	local root = rootOf(body)
	if not root then return end
	local own = body == lp.Character
	if own and now then startedAt.push = os.clock() end
	local look = lookOf(shadow)
	local wide = Rules.PUSH_RADIUS * Up.sp(body, "kiwi_disengage")
	if now or not own or os.clock() - startedAt.push > 1.5 then -- your own is already on its way
		V.pose(body, BITE)
		if not bits.far(root.Position, 220) then
			local hide = mineFirst(body)
			sound("chomp", root, 0.5, 0.85, 0.3)
			if not hide then -- the kiwi between the hands is squeezed until it bursts
				local q = V.piece("kwFuzz", look.tint)
				FX.run(0.08, function(k)
					if not root.Parent then return end
					V.put(q, root.CFrame * C(0, 0.9, -1.5) * A(0, 0, pi / 2), V3(1.5 + k * 0.7, 1.6 - k * 0.7, 1.5 + k * 0.7))
				end, function() V.drop(q) end)
			end
			FX.after(0.08, function()
				if not root.Parent then return end
				local at = root.Position
				if not hide then
					halves(at + UP * 0.9, look, 2.6, root.CFrame.RightVector, 20)
					splash(at - UP * 2.6, look, 5)
				end
				star(at, look, 11, 0.62)
				wheels(at, look, 9, 2.5, wide - 1, 3, 0.62)
				bits.wave(at - UP * 2.7, look.glow, 4, wide * 2.1, 0.42, 3)
				FX.after(0.07, function() bits.wave(at - UP * 2.5, look.juice, 3, wide * 1.7, 0.42, 2) end)
				if hide then -- from your own eyes only what flies away in front of you, small
					drops(at + root.CFrame.LookVector * 4 - UP * 2, look, 9, 0.4, 24, root.CFrame.LookVector * 16)
				else
					drops(at, look, 14, 0.75, 34)
					pips(at, 12, 36)
					V.leaves(at, 5, { look = look, power = 26, size = 0.9 })
				end
				plant.puff(at - UP * 2, look.bright, 5, 4, { speed = 24 })
				FX.light(at, look.glow, 24, hide and 0.5 or 1.5, 0.45)
				FX.shake(0.32, at)
				sound("splat", at, 0.75, 0.8, 0.6)
				sound("whoosh", at, 0.55, 0.75, 0.5)
				sound("mush", at, 0.6, 0.6)
			end)
		end
	end
	for _, m in ipairs(pushed or {}) do
		local r = rootOf(m)
		if r then
			local dir = flat(r.Position - root.Position)
			smack(m, dir, look, true)
			if not bits.far(r.Position, 200) then
				FX.ribbon(function() return r.Parent and r.Position or V3(0, -400, 0) end, 0.4, { look.bright, look.juice }, 2.4, 0.3, { glow = 2.4, fade = 0.1 })
				splat(r.Position, look, 2.4, 1.8)
			end
		end
	end
end

------------------------------------------------------------ 2. KIWI ORBIT
local orbits = {}
M.bits = { Kiwi = Kiwi } -- for AbilityExhibits
local function opened(look) -- a kiwi cut in the middle: two halves with a slice between them, so you see at once what it is
	local K = { a = V.piece("kwHalf", look.tint), b = V.piece("kwHalf", look.tint), s = V.piece("kwSlice", look.tint) }
	function K.put(cf, size, gap) -- size: Vector3, gap: how far it stands open
		local y = gap * size.Y
		V.put(K.a, cf * C(0, -y, 0), size)
		V.put(K.b, cf * C(0, y, 0) * A(pi, 0, 0), size)
		V.put(K.s, cf, size)
	end
	function K.clear(v) for _, q in ipairs({ K.a, K.b, K.s }) do q.p.Transparency = v end end
	function K.kill() for _, q in ipairs({ K.a, K.b, K.s }) do V.drop(q) end end
	return K
end
M.bits.opened = opened
function M.loft(char) -- your own arms start with the key
	startedAt.orbit = os.clock()
	V.pose(char, LOFT)
	local root = rootOf(char)
	if root then sound("whoosh", root, 0.45, 0.8, 0.6) sound("squish", root, 0.4, 0.75, 0.4) end
end
function M.orbit(id, body, phase, start, time, shadow)
	local root = rootOf(body)
	if not root then return end
	local look = lookOf(shadow)
	local O = { id = id, body = body, root = root, look = look, kiwis = {} }
	orbits[id] = O
	if not (body == lp.Character and os.clock() - startedAt.orbit < 1.5) then
		V.pose(body, LOFT)
		sound("whoosh", root, 0.4, 0.8, 0.6)
	end
	local g = V.ground(root.Position, 2, 12)
	if g and not bits.far(g, 200) then
		V.dirt(g, 1, 4)
		bits.wave(g, look.glow, 3, Rules.ORBIT_RADIUS * 2.3, 0.5, 2.6)
	end
	for i = 1, Rules.ORBIT_COUNT do
		local k = { q = opened(look), pos = root.Position, bump = -9, lean = rand() * 6 }
		O.kiwis[i] = k
		k.trail = FX.ribbon(function() return k.pos end, time + 1, { look.bright, look.juice }, 1.9, 0.3, { glow = 1.9, fade = 0.3 })
	end
	local path = FX.disc("ring", C(0, -400, 0), 15, look.glow, { glow = 1.6, fade = 1 })
	local nextBit = 0
	O.job = FX.run(time + 1, function(_, u, dt)
		if O.over or not root.Parent then O.job.stop = true return end
		local t = V.now() - start
		local low = mineFirst(body)
		local late = FX.smooth((t - time + 1.6) / 1.6)
		for i, k in pairs(O.kiwis) do
			local s = os.clock() - k.bump
			local pop = 0.34 * exp(-9 * s) * sin(s * 34)
			k.pos = Rules.orbitPoint(root.Position, i, phase, t) + (low and V3(0, -1.5, 0) or Vector3.zero) -- in first person they pass below the eyes
			if late > 0 then k.pos += V3(sin(u * 40 + i), cos(u * 47), 0) * 0.12 * late end
			-- it leans outwards, sways and spins like a top; a hit claps the halves together
			local round = Rules.orbitAngle(i, phase, t)
			k.turn = A(0, -round, 0) * A(0.4 * sin(u * 3.1 + k.lean), 0, -1.05 + 0.3 * sin(u * 2.3 + k.lean)) * A(0, u * 5, 0)
			k.size = V3(1 - pop, 1 + pop, 1 - pop) * Rules.ORBIT_SIZE * 0.93 * FX.back(clamp(t / 0.32, 0, 1)) * (1 - 0.25 * late)
			k.q.put(C(k.pos) * k.turn, k.size, 0.17 + 0.03 * sin(u * 6 + i) - 0.13 * exp(-7 * s) + 0.3 * exp(-9 * t))
			if low ~= k.low then k.low = low k.q.clear(low and 0.42 or 0) end
		end
		path.part.CFrame = C(root.Position - UP * 2.75)
		path.set(Rules.ORBIT_RADIUS * 2.55, 0.72 + 0.1 * sin(u * 4) + 0.28 * late, u * 60)
		if u > nextBit and next(O.kiwis) then
			nextBit = u + 0.3
			local _, k = next(O.kiwis)
			if not bits.far(k.pos, 120) then V.leaves(k.pos, 1, { look = look, power = 5, size = 0.6, life = 0.7 }) end
		end
	end, function()
		path.kill()
		for i, k in pairs(O.kiwis) do -- those that are left drop to the ground
			k.trail.stop = true
			O.kiwis[i] = nil
			local v, at, gr = Vector3.zero, k.pos, V.ground(k.pos, 1, 30)
			k.q.clear(0)
			FX.run(0.7, function(n, _, dt)
				v += UP * -80 * dt
				at += v * dt
				if gr and at.Y < gr.Y + 1.4 then at = V3(at.X, gr.Y + 1.4, at.Z) v = V3(0, math.abs(v.Y) * 0.4, 0) end
				k.q.put(C(at) * (k.turn or C()), V3(1, 1, 1) * (Rules.ORBIT_SIZE * 0.7 * (1 - FX.inn(n)) + 0.01), 0.1 * (1 - n))
			end, function() k.q.kill() plant.puff(at, look.bright, 2, 1.6) end)
		end
		if orbits[id] == O then orbits[id] = nil end
	end)
end
function M.unorbit(id) if orbits[id] then orbits[id].over = true end end
function M.rush(body, dur) -- the run after a kiwi was lost
	local root, hum = rootOf(body), body:FindFirstChildOfClass("Humanoid")
	if not root or not hum or bits.far(root.Position, 200) then return end
	sound("pass", root, 0.45, 0.9, 0.7)
	if body == lp.Character then FX.edge("rush", Kiwi.glow, dur * 0.6, 0.5) end
	for s = -1, 1, 2 do
		FX.ribbon(function(t)
			if not root.Parent then return V3(0, -400, 0) end
			return (root.CFrame * C(s * 0.9, -2 + 0.5 * sin(t * 16 + s), 0.6)).Position
		end, dur, { Kiwi.bright, Kiwi.juice }, 1.1, 0.35, { glow = 2.4, fade = 0.1 })
	end
	local nextBit = 0
	local job job = FX.run(dur, function(_, t)
		if not root.Parent or hum.Health <= 0 then job.stop = true return end
		if t > nextBit then
			nextBit = t + 0.13
			local at = root.Position - UP * 2.4
			splat(at, Kiwi, 0.9 + rand() * 0.5, 0.9)
			drops(at, Kiwi, 1, 0.45, 9, root.CFrame.LookVector * -8)
			V.leaves(at, 1, { look = Kiwi, power = 7, size = 0.7, life = 0.6, push = root.CFrame.LookVector * -9 })
		end
	end)
end
function M.pop(id, i, at, body, boost) -- it took the hit for you
	local O = orbits[id]
	local k = O and O.kiwis[i]
	local look = O and O.look or Kiwi
	local pos = k and k.pos or at
	if k then
		k.q.kill()
		k.trail.stop = true
		O.kiwis[i] = nil
	end
	if not bits.far(pos, 220) then
		local out = flat(at - (rootOf(body) and rootOf(body).Position or pos))
		halves(pos, look, 3.3, out:Cross(UP), 17)
		splash(pos, look, 4.2, out)
		drops(pos, look, 12, 0.8, 26, out * 8)
		pips(pos, 9, 30, out * 8)
		chunks(pos, look, 3, 1.5, 22, out * 8)
		slices(pos, look, 1, 3.2, 20, out * 8)
		splat(pos, look, 3.4, 2.4)
		FX.flare(pos, look.glow, 9, 0.22)
		bits.wave(pos, look.glow, 2, 13, 0.34, 3)
		FX.light(pos, look.glow, 18, 1.3, 0.35)
		FX.shake(0.2, pos)
		sound("splat", pos, 0.8, 0.9, 0.6)
		sound("mush", pos, 0.6, 0.75)
		sound("knock", pos, 0.4, 0.7)
		plant.shout("BLOCKED!", pos, 2.5, look, 200, true)
	end
	if boost and body then M.rush(body, Rules.RUSH_TIME) end
end
function M.chip(id, i, at) -- something small: it takes a few of those
	local O = orbits[id]
	local k = O and O.kiwis[i]
	if not k then return end
	k.bump = os.clock()
	if bits.far(at, 150) then return end
	drops(at, O.look, 4, 0.5, 14)
	pips(at, 1, 14)
	sound("mush", at, 0.3, 1.15)
end
function M.knock(model, dir, shadow) -- one of them ran into somebody
	local root = rootOf(model)
	if not root then return end
	local look = lookOf(shadow)
	local best, near
	for _, O in pairs(orbits) do for _, k in pairs(O.kiwis) do
		local d = (k.pos - root.Position).Magnitude
		if d < (near or 9) then best, near = k, d end
	end end
	if best then best.bump = os.clock() end
	smack(model, dir, look)
	if not bits.far(root.Position, 200) then
		sound("knock", root, 0.45, 0.62)
		sound("mush", root, 0.5, 0.9)
		FX.flare(root.Position - dir, look.glow, 4, 0.16)
	end
end

------------------------------------------------------------ 3. THE KIWI BALL
local FACES = { C(), A(pi, 0, 0), A(pi / 2, 0, 0), A(-pi / 2, 0, 0), A(0, 0, pi / 2), A(0, 0, -pi / 2) } -- where the six pieces of skin sit
local balls, handful = {}, {}
local RED = rgb(255, 70, 60)
function M.pitch(char) -- the throw itself starts with the key
	V.pose(char, PITCH)
	if handful[char] then handful[char].over = true end
	local H = { q = V.piece("kwFuzz") }
	handful[char] = H
	local root = rootOf(char)
	if root then sound("whoosh", root, 0.4, 1, 0.5) end
	H.job = FX.run(0.7, function(_, t)
		if H.over or not char.Parent then H.job.stop = true return end
		H.pos = V.hand(char, "Right") or H.pos
		if H.pos then V.put(H.q, C(H.pos) * A(t * 6, 0, t * 4), mineFirst(char) and 0.01 or 1.5 * FX.back(min(1, t / 0.1))) end
	end, function() V.drop(H.q) if handful[char] == H then handful[char] = nil end end)
end
function M.crush(char, id) -- the key again: your fist closes, the ball swells up at once
	V.pose(char, CRUSH)
	for _, B in pairs(balls) do if B.mine then B.prime = B.prime or os.clock() end end
end
function M.myBall() for _, B in pairs(balls) do if B.mine and B.live then return B end end return nil end

local function trail(B) -- a new one after every hit, wider and brighter
	if B.ribbon then B.ribbon.stop = true end
	B.ribbon = FX.ribbon(function() return B.pos end, 4, { B.look.bright, B.look.juice }, B.S.r * (B.live and 1.5 or 1.2), 0.22 + 0.05 * B.charges, { glow = 2 + 0.25 * B.charges, fade = B.live and 0.12 or 0.3 })
end
local function shed(B, dir, power) -- the piece of skin that was hit comes off
	local best, near
	for i, q in pairs(B.skins) do
		local d = (B.spin * FACES[i]).UpVector:Dot(dir)
		if d > (near or -2) then best, near = i, d end
	end
	if not best then return end
	local q = B.skins[best]
	B.skins[best] = nil
	local cf = B.spin * FACES[best]
	local v, at, size = (cf.UpVector + UP * 0.5) * power + B.S.vel * 0.15, B.pos, B.S.r * 2
	local spin = V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 16
	FX.run(0.9, function(k, _, dt)
		v += UP * -62 * dt
		at += v * dt
		cf *= A(spin.X * dt, spin.Y * dt, spin.Z * dt)
		V.put(q, C(at) * cf, size * (1 - FX.smooth((k - 0.55) / 0.45)) + 0.01)
	end, function() V.drop(q) end)
end
local function dress(B, juice) -- what grows out of it when it soaks up another plant's juice
	for _, d in ipairs(B.decor) do V.drop(d.q) end
	B.decor, B.dressed = {}, os.clock()
	local j = JUICE[juice]
	if not j or B.shadow then return end
	for i = 1, 11 do B.decor[i] = { q = V.piece(j.grow, j.paint), d = fib(i, 11), size = j.size, turn = i * 2.4 } end
end
local function paint(B)
	local k = clamp((os.clock() - (B.painted or -9)) / 0.35, 0, 1)
	local flash = exp(-9 * (os.clock() - (B.flash or -9)))
	B.flesh.p.Color = (B.was or B.look.juice):Lerp(B.look.juice, k):Lerp(rgb(255, 255, 255), clamp(flash, 0, 1) * 0.85)
end
local function clear(B)
	if B.cleared then return end
	B.cleared, B.over = true, true
	if balls[B.id] == B then balls[B.id] = nil end
	if B.ribbon then B.ribbon.stop = true end
	if B.small then V.drop(B.small) end
	if B.flesh then V.drop(B.flesh) end
	for _, q in pairs(B.skins) do V.drop(q) end
	for _, d in ipairs(B.decor) do V.drop(d.q) end
	if B.mark then B.mark.kill() end
end
local function thump(B, at, normal, power) -- it bounced off something
	if power < 14 or os.clock() - (B.thumped or -9) < 0.12 then return end
	B.thumped = os.clock()
	local p = clamp(power / 60, 0.2, 1)
	B.bump = B.thumped
	if bits.far(at, 170) then return end
	if normal.Y > 0.6 then splat(at + UP, B.look, 1.4 + 2 * p, 1.4) else splash(at, B.look, 1.5 + 2 * p, normal) end
	drops(at + normal, B.look, math.ceil(4 * p), 0.5, 14)
	if p > 0.5 then bits.wave(at + normal * 0.2, B.look.glow, 1.5, 8, 0.26, 2) end
	sound("mush", at, 0.25 + 0.4 * p, 0.95 - 0.3 * p)
	FX.shake(0.14 * p, at)
end

function M.toss(id, body, from, vel, owner, shadow)
	local look = lookOf(shadow)
	local B = { id = id, look = look, shadow = shadow, S = { pos = from, vel = vel, r = Rules.BALL_SMALL }, pos = from, err = Vector3.zero, spin = A(rand() * 6, rand() * 6, 0), charges = 0, skins = {}, decor = {}, thrower = owner, owner = owner, mine = owner == lp.UserId and not shadow, bump = -9, left = 0 }
	balls[id] = B
	local char = body
	local own = body == lp.Character
	if body and not own then V.pose(body, PITCH) end
	local H = body and handful[body]
	if H then
		if H.pos then B.err = H.pos - from end
		H.over = true
	end
	B.small = V.piece("kwFuzz", look.tint)
	if not own then sound("whoosh", from, 0.35, 1, 0.5) end
	trail(B)
	local groundAt, nextBit = -9, 0
	B.job = FX.run(30, function(_, t, dt)
		if B.over then B.job.stop = true return end
		local S, now = B.S, os.clock()
		dt = min(dt, 0.1)
		if B.live then S.r += (Rules.ballRadius(B.charges) - S.r) * min(1, dt * 9) end
		if not B.hold or now > B.hold then
			local n = math.ceil(dt / 0.02)
			for _ = 1, n do
				local at, normal, power = Rules.step(S, dt / n)
				if at then thump(B, at, normal, power) end
				if at and not B.live and not B.landed then B.landed = true S.vel *= V3(0.4, 0.4, 0.4) end -- the server says when it swells
			end
			B.err *= exp(-11 * dt)
		end
		B.pos = S.pos + B.err
		local moved = S.vel * FLAT
		if moved.Magnitude > 0.3 then B.spin = CFrame.fromAxisAngle(UP:Cross(moved.Unit), moved.Magnitude * dt / max(S.r, 0.6) * (B.live and 1 or 0.7)) * B.spin end
		if not B.live then
			V.put(B.small, C(B.pos) * B.spin, 1.75 * FX.back(min(1, 0.5 + t * 4)))
			return
		end

		local s, held = now - B.bump, B.hold and now < B.hold
		local size = S.r * 2 * (1 + 0.2 * exp(-7 * s) * sin(s * 32)) * FX.back(clamp((now - B.live) / 0.34, 0.2, 1))
		if B.prime then size *= 1 + 0.35 * min(1, (now - B.prime) / 0.15) end
		local shake = (held or B.prime) and 0.16 or 0
		local left = B.ends - now
		if left < 2 then shake = 0.1 * (1 - left / 2) size *= 1 + 0.05 * sin(now * 22) * (1 - left / 2) end
		local cf = C(B.pos + V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * shake * S.r) * B.spin
		V.put(B.flesh, cf, size)
		for i, q in pairs(B.skins) do V.put(q, cf * FACES[i], size) end
		local out = FX.back(clamp((now - (B.dressed or now)) / 0.3, 0, 1))
		for _, d in ipairs(B.decor) do
			V.put(d.q, cf * CFrame.fromMatrix(d.d * size * 0.44, d.d:Cross(V3(0.31, 0.2, 0.94)).Unit, d.d) * A(0, d.turn, 0), d.size * (0.55 * size * 0.5 * out + 0.01))
		end
		paint(B)
		if B.lamp then B.lamp.Brightness = 0.5 + 0.35 * B.charges end

		-- a ring under it: green is yours, red is somebody else's
		if now - groundAt > 0.05 then
			groundAt = now
			local g, n = V.ground(B.pos, 0, 60)
			B.mark.part.CFrame = g and lying(g, n) or C(0, -400, 0)
		end
		B.mark.set(S.r * 3.3 * (1 + 0.05 * sin(now * 6)), 0.25, now * 50 % 360)
		if B.look.word == "STINK!" and now > nextBit and S.vel.Magnitude > 8 then
			nextBit = now + 0.2
			if not bits.far(B.pos, 170) then FX.burst(B.pos, 2, { tex = "smoke", color = { B.look.bright, B.look.juice }, size = { { 0, 2 }, { 0.3, 5 }, { 1, 7 } }, fade = { { 0, 0.5 }, { 0.6, 0.7 }, { 1, 1 } }, life = { 1.8, 2.8 }, speed = { 0.5, 2 }, drag = 2, spin = { -30, 30 }, add = 0.2, lit = 0.7, glow = 1.4 }) end
		elseif B.charges > 1 and now > nextBit and S.vel.Magnitude > 22 then
			nextBit = now + 0.24 - 0.03 * B.charges
			if not bits.far(B.pos, 150) then drops(B.pos, B.look, 1, 0.55, 7, S.vel * 0.1) end
		end
	end, function() clear(B) end)
end
local function correct(B, pos, vel) -- what the server says; the picture slides over
	local S = B.S
	B.err += S.pos - pos
	if B.err.Magnitude > 14 then B.err = Vector3.zero end
	S.pos, S.vel = pos, vel
end
function M.swell(id, model, pos, vel)
	local B = balls[id]
	if not B then return end
	local now = os.clock()
	correct(B, pos, vel)
	B.long = Up.sp(game:GetService("Players"):GetPlayerByUserId(B.thrower or 0), "kiwi_toss")
	B.live, B.model, B.ends = now, model, now + B.long * (B.shadow and Rules.BALL_LIFE * 0.6 or Rules.BALL_LIFE)
	V.drop(B.small)
	B.small = nil
	B.flesh = V.piece("kwFlesh", B.look.juice)
	for i = 1, 6 do B.skins[i] = V.piece("kwSkin", B.look.tint) end
	B.mark = FX.disc("ring", C(0, -400, 0), 4, B.owner == lp.UserId and Kiwi.glow or RED, { glow = 2, fade = 0.3 })
	B.lamp = Instance.new("PointLight")
	B.lamp.Color, B.lamp.Range, B.lamp.Brightness, B.lamp.Parent = B.look.glow, 14, 0.5, B.flesh.p
	if bits.far(pos, 220) then return end
	splat(pos, B.look, 3, 2)
	splash(pos - UP * 0.6, B.look, 2.6)
	drops(pos, B.look, 7, 0.6, 20)
	V.dirt(pos - UP * 0.6, 0.8, 3)
	bits.wave(pos - UP * 0.4, B.look.glow, 2, 10, 0.34, 2.6)
	sound("squish", pos, 0.6, 0.65, 0.5)
	sound("mush", pos, 0.55, 0.55)
	sound("rustle", pos, 0.3, 0.7, 0.4)
end
function M.hit(id, pos, vel, charges, juice, owner, char, cannon)
	local B = balls[id]
	if not B or not B.live then return end
	local now = os.clock()
	correct(B, pos, vel)
	local dir = flat(vel)
	local new = juice and JUICE[juice] and not B.shadow and JUICE[juice] or lookOf(B.shadow)
	local changed = B.juice ~= juice
	B.was, B.painted, B.flash, B.bump, B.hold = B.flesh.p.Color, now, now, now, now + (cannon and 0.09 or 0.05)
	B.look, B.juice, B.owner = new, juice, owner
	B.S.slick = juice == "Slick"
	B.ends = min(B.live + Rules.BALL_MAX_LIFE * (B.long or 1), B.ends + Rules.BALL_HIT_LIFE)
	if changed then dress(B, juice) end
	for _ = B.charges + 1, charges do shed(B, -dir, 22) end
	local full = charges >= Rules.BALL_CHARGES and B.charges < Rules.BALL_CHARGES
	B.charges = charges
	B.lamp.Color, B.lamp.Range = new.glow, 14 + 3 * charges
	for _, i in ipairs(B.mark.img) do i.ImageColor3 = owner == lp.UserId and Kiwi.glow or RED end
	trail(B)
	local from = B.pos - dir * B.S.r
	if bits.far(from, 230) then return end
	local p = 0.5 + 0.1 * charges
	local close = atEyes(from, 9)
	splash(from, new, 2.4 + 0.5 * charges, -dir)
	drops(from, new, 6 + charges * 2, close and 0.35 or 0.7, 22, dir * (close and 14 or -6))
	if not close then pips(from, 4 + charges, 24, -dir * 6) end
	if not close then FX.flare(from, new.glow, 5 + charges * 1.4, 0.18) end
	bits.wave(pos - UP * B.S.r * 0.8, new.glow, 3, 10 + 2 * charges, 0.32, 3)
	FX.light(pos, new.glow, 15 + 2 * charges, (0.9 + 0.12 * charges) * (close and 0.35 or 1), 0.3)
	FX.shake(0.12 + 0.05 * charges + (cannon and 0.2 or 0), pos)
	sound("knock", pos, 0.5 + 0.06 * charges, 0.85 - 0.06 * charges)
	sound("mush", pos, 0.6 * p + 0.2, 1.05 - 0.08 * charges)
	if charges >= 3 or cannon then sound("whoosh", pos, 0.5, 0.95 - 0.06 * charges, 0.6) end
	if cannon then
		star(pos, new, 8, 0.45)
		chunks(pos, new, 4, close and 0.7 or 1.3, 26, dir * (close and 14 or -10))
		sound("boom2", pos, 0.45, 1.1, 0.8)
		plant.shout("CANNONBALL!", pos, 4, new, 250, true)
	elseif full then
		slices(pos, new, 4, 1.8, 24)
		FX.flare(pos, new.bright, 16, 0.3)
		sound("boom2", pos, 0.35, 1.25, 0.6)
		plant.shout("RIPE!", pos, 4.5, new, 200)
	elseif changed and new.word then
		plant.shout(new.word, pos, 3.5 + 0.3 * charges, new, 200, true)
	end
end
function M.roll(id, pos, vel)
	local B = balls[id]
	if B and B.live and not (B.hold and os.clock() < B.hold) then correct(B, pos, vel) end
end
function M.bonk(id, model, pos, vel, dir) -- it ran into an enemy
	local B = balls[id]
	if not B then return end
	correct(B, pos, vel)
	B.bump, B.flash = os.clock(), os.clock()
	local root, look, hard = rootOf(model), B.look, B.charges >= 2
	smack(model, dir, look, hard or B.juice == "Heavy")
	if not root or bits.far(root.Position, 220) then return end
	local at = root.Position
	FX.flare(at, look.glow, 6 + B.charges * 1.5, 0.2)
	FX.shake(0.16 + 0.05 * B.charges, at)
	sound("knock", at, 0.6, 0.7 - 0.04 * B.charges)
	sound("splat", at, 0.55, 0.95, 0.5)
	splat(at, look, 2 + 0.4 * B.charges, 2)
	if B.juice == "Blast" then
		star(at, look, Rules.BLAST_RADIUS * 0.8, 0.5)
		bits.wave(at - UP * 2.4, look.glow, 3, Rules.BLAST_RADIUS * 2.1, 0.36, 3)
		V.fling("snPetal", nil, at, 8, { size = 1.7, power = 30, life = 0.8, up = 0.4, fall = 40 })
		sound("boom2", at, 0.4, 1.2, 0.7)
	elseif B.juice == "Thorn" then
		V.fling("vnThorn", look.juice, at, 8, { size = 1.1, power = 30, life = 0.7, up = 0.3, push = dir * 20 })
		local cut = FX.beam(at - dir * 6, at + dir * 6, "streak", { look.bright, look.juice }, 2.4, 0.4, { glow = 3 })
		FX.run(0.2, function(k) cut.beam.Transparency = NumberSequence.new(k) end, cut.kill)
	elseif B.juice == "Snare" then
		V.leaves(at, 9, { power = 18, size = 1.2 })
		for i = 0, 2 do bits.wave(at + UP * (i - 1.6), look.glow, 7 - i, 3, 0.35, 2) end
		sound("rustle", at, 0.5, 0.8, 0.5)
	elseif B.juice == "Heavy" then
		V.dirt(at - UP * 2.5, 1.6, 7)
		bits.wave(at - UP * 2.5, look.glow, 3, 14, 0.36, 2.6)
		sound("thud", at, 0.7, 0.7)
	elseif B.juice == "Stink" then
		plant.puff(at, look.juice, 7, 4)
	elseif B.juice == "Slick" then
		drops(at, look, 14, 0.8, 26, dir * 14)
	end
end
local function finish(id, pos) -- the picture of the ball ends here
	local B = balls[id]
	if B then
		B.pos = pos
		clear(B)
	end
	return B
end
function M.burst(id, pos, radius, charges, juice, stolen)
	local B = balls[id]
	local look = B and B.look or Kiwi
	if B and stolen then look = lookOf(B.shadow) end
	local r = B and B.S.r or 2
	if B then for _ = 1, 6 do shed(B, V3(rand() - 0.5, rand() - 0.2, rand() - 0.5).Unit, 30) end end
	finish(id, pos)
	if bits.far(pos, 280) then return end
	local big = radius / 17 -- 1 with all five charges
	halves(pos, look, r * 1.7, nil, 24)
	chunks(pos, look, math.ceil(5 + 6 * big), r * 0.85, 34)
	slices(pos, look, math.ceil(3 + 3 * big), r * 0.9, 30)
	drops(pos, look, math.ceil(12 + 12 * big), 0.7 + 0.5 * big, 40)
	pips(pos, math.ceil(10 + 10 * big), 44)
	splash(pos - UP * r * 0.8, look, radius * 0.62)
	FX.after(0.05, function() splash(pos - UP * r * 0.8, { juice = look.bright }, radius * 0.36) end)
	star(pos, look, radius, 0.7)
	wheels(pos, look, math.ceil(5 + 4 * big), 2, radius, 2.4 + big, 0.7)
	bits.wave(pos - UP * r * 0.7, look.glow, 4, radius * 2.15, 0.46, 3.4)
	for i = 1, 5 do
		local a = i / 5 * 2 * pi + rand()
		splat(pos + V3(cos(a), 0, sin(a)) * radius * (0.3 + rand() * 0.4), look, 2 + 2 * big, 2.6)
	end
	splat(pos, look, 4 + 3 * big, 3)
	plant.puff(pos, look.bright, 6, 5, { speed = 18 })
	if juice == "Thorn" then V.fling("vnThorn", look.juice, pos, 14, { size = 1.3, power = 44, life = 0.8, up = 0.2 })
	elseif juice == "Snare" then V.leaves(pos, 16, { power = 34, size = 1.4 })
	elseif juice == "Heavy" then V.dirt(pos - UP * r * 0.8, 2.4, 10)
	elseif juice == "Blast" then V.fling("snPetal", nil, pos, 14, { size = 2.2, power = 42, life = 0.9, up = 0.4, fall = 40 })
	elseif juice == "Stink" then FX.burst(pos, 14, { tex = "smoke", color = { look.bright, look.juice }, size = { { 0, 3 }, { 0.3, 8 }, { 1, 11 } }, fade = { { 0, 0.45 }, { 0.6, 0.65 }, { 1, 1 } }, life = { 2, 3 }, speed = { 3, 9 }, drag = 2.4, spin = { -30, 30 }, add = 0.2, lit = 0.7, glow = 1.4 }) end
	FX.flare(pos, look.bright, (14 + 12 * big) * (atEyes(pos, 16) and 0.35 or 1), 0.3)
	FX.light(pos, look.glow, 32, 2 * (0.5 + big), 0.6)
	FX.shake(0.3 + 0.4 * big, pos)
	sound("splat", pos, 0.9, 0.7, 0.9)
	sound("boom2", pos, 0.4 + 0.35 * big, 1.05 - 0.2 * big, 1.4)
	sound("mush", pos, 0.8, 0.5)
	sound("squish", pos, 0.6, 0.6, 0.6)
	if stolen and B and B.mine then plant.shout("STOLEN...", pos, 3, look, 200, true) end
end
function M.limp(id, pos) -- nobody burst it: the air goes out
	local B = finish(id, pos)
	local look = B and B.look or Kiwi
	if not B or bits.far(pos, 220) then return end
	local q, r, cf = V.piece("kwFuzz", look.tint), B.S.r, B.spin
	local g = V.ground(pos, 0, 20)
	local y = g and g.Y or pos.Y - r
	sound("squish", pos, 0.45, 0.6, 0.7)
	FX.run(0.8, function(k, t)
		local s = r * 1.9 * (1 - FX.smooth(k) * 0.95)
		V.put(q, C(pos.X + sin(t * 40) * 0.12 * (1 - k), y + s * 0.5, pos.Z) * cf, V3(s, s, s))
	end, function() V.drop(q) plant.puff(V3(pos.X, y + 0.5, pos.Z), look.bright, 4, 2) end)
	drops(pos, look, 5, 0.5, 12)
	splat(pos, look, 3, 2)
end
function M.gone(id, pos) -- stopped in the air
	local B = finish(id, pos)
	local look = B and B.look or Kiwi
	if bits.far(pos, 200) then return end
	halves(pos, look, 1.7, nil, 14)
	drops(pos, look, 7, 0.55, 20)
	pips(pos, 5, 20)
	sound("splat", pos, 0.5, 1, 0.5)
end
return M
