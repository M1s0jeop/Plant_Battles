-- CocoMoves: what Coconut Slam looks like. A palm drops a coconut, it is smashed into two gloves, and while they last every basic hit
-- makes a palm shoot out of the ground under the enemy. The rules (how long, who flies, how high) live in CoconutHandler and CombatCoreHandler.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local bits = require(RS:WaitForChild("VineMoves")).bits
local V3, rgb, A = Vector3.new, Color3.fromRGB, CFrame.Angles
local sin, cos, pi, rand, rad = math.sin, math.cos, math.pi, math.random, math.rad
local clamp = math.clamp
local UP, FLAT = V3(0, 1, 0), V3(1, 0, 1)
local lp = Players.LocalPlayer
local M = {}
for k, n in pairs({ knock = "9113929167", nutcrack = "9113581599" }) do FX.Snd[k] = "rbxassetid://" .. n end

M.SMASH = 0.36 -- the coconut breaks this long after the key press
local Palm = { deep = rgb(112, 74, 42), mid = rgb(152, 108, 62), tip = rgb(190, 146, 88), leaf = rgb(104, 204, 58), leaf2 = rgb(58, 150, 52), glow = rgb(255, 214, 110), petal = rgb(255, 250, 232), dead = rgb(122, 98, 56), milk = rgb(255, 252, 240), shell = rgb(255, 255, 255) }
local Dark = { deep = rgb(58, 12, 30), mid = rgb(126, 20, 48), tip = rgb(196, 44, 78), leaf = rgb(196, 34, 72), leaf2 = rgb(116, 18, 46), glow = rgb(255, 92, 128), petal = rgb(255, 150, 176), dead = rgb(40, 22, 28), milk = rgb(255, 170, 190), shell = rgb(255, 120, 150) }
local function flat(d, other)
	d *= FLAT
	return d.Magnitude > 0.05 and d.Unit or other or V3(0, 0, -1)
end

------------------------------------------------------------ poses (degrees, then studs)
local function mirror(def) -- the same move with the other arm
	local out = { dur = def.dur, fly = def.fly, keys = {} }
	for i, k in ipairs(def.keys) do
		local c = {}
		for j, v in pairs(k[2]) do
			local name = j:find("Right") and j:gsub("Right", "Left") or j:gsub("Left", "Right")
			c[name] = { v[1], -v[2], -v[3], v[4] and -v[4], v[5], v[6] }
		end
		out.keys[i] = { k[1], c, k[3] }
	end
	return out
end
local CAST = { dur = 0.95, keys = {
	{ 0, {} },
	{ 0.1, { Waist = { 10, 0, 0 }, Neck = { 22, 0, 0 }, RightShoulder = { 34, 0, 52 }, LeftShoulder = { 34, 0, -52 }, RightElbow = { 56, 0, 0 }, LeftElbow = { 56, 0, 0 }, Root = { 0, 0, 0, 0, -0.45, 0 }, RightHip = { 34, 0, 8 }, LeftHip = { 34, 0, -8 }, RightKnee = { -58, 0, 0 }, LeftKnee = { -58, 0, 0 } } },
	{ 0.27, { Waist = { 16, 0, 0 }, Neck = { 16, 0, 0 }, RightShoulder = { 92, 0, 78 }, LeftShoulder = { 92, 0, -78 }, RightElbow = { 26, 0, 0 }, LeftElbow = { 26, 0, 0 }, Root = { 0, 0, 0, 0, 0.1, 0 }, RightHip = { 4, 0, 10 }, LeftHip = { 12, 0, -10 }, RightKnee = { -10, 0, 0 }, LeftKnee = { -14, 0, 0 } } },
	{ 0.36, { Waist = { -20, 0, 0 }, Neck = { 6, 0, 0 }, RightShoulder = { 86, 0, -20 }, LeftShoulder = { 86, 0, 20 }, RightElbow = { 16, 0, 0 }, LeftElbow = { 16, 0, 0 }, Root = { 0, 0, 0, 0, -0.4, 0 }, LeftHip = { 40, 0, -10 }, LeftKnee = { -46, 0, 0 }, RightHip = { 0, 0, 12 }, RightKnee = { -40, 0, 0 } }, true },
	{ 0.44, { Waist = { -16, 0, 0 } } },
	{ 0.6, { Waist = { 14, 0, 0 }, Neck = { 8, 0, 0 }, RightShoulder = { 74, 0, 62 }, LeftShoulder = { 74, 0, -62 }, RightElbow = { 112, 0, 0 }, LeftElbow = { 112, 0, 0 }, Root = { 0, 0, 0, 0, -0.15, 0 }, LeftHip = { 14, 0, -14 }, LeftKnee = { -16, 0, 0 }, RightHip = { 4, 0, 14 }, RightKnee = { -14, 0, 0 } }, true },
	{ 0.78, { Waist = { 12, 0, 0 } } },
	{ 0.95, { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 26, 0, 14 }, LeftShoulder = { 26, 0, -14 }, RightElbow = { 40, 0, 0 }, LeftElbow = { 40, 0, 0 }, Root = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 } } },
} }
local UPPER = { dur = 0.4, keys = { -- right uppercut
	{ 0, {} },
	{ 0.045, { Waist = { -20, -36, 0 }, Neck = { 10, 26, 0 }, RightShoulder = { -24, 0, 22 }, RightElbow = { 96, 0, 0 }, LeftShoulder = { 58, 0, -8 }, LeftElbow = { 104, 0, 0 }, Root = { 0, 0, 0, 0, -0.5, 0 }, RightHip = { 30, 0, 8 }, RightKnee = { -66, 0, 0 }, LeftHip = { 46, 0, -8 }, LeftKnee = { -66, 0, 0 } } },
	{ 0.12, { Waist = { 16, 38, 0 }, Neck = { 14, -26, 0 }, RightShoulder = { 164, 0, -10 }, RightElbow = { 30, 0, 0 }, LeftShoulder = { 12, 0, -30 }, LeftElbow = { 96, 0, 0 }, Root = { 4, 0, 0, 0, 0.4, -0.25 }, RightHip = { -20, 0, 6 }, RightKnee = { -10, 0, 0 }, LeftHip = { 26, 0, -8 }, LeftKnee = { -26, 0, 0 } }, true },
	{ 0.23, { Waist = { 18, 42, 0 }, RightShoulder = { 170, 0, -6 } } },
	{ 0.4, { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 26, 0, 12 }, RightElbow = { 44, 0, 0 }, LeftShoulder = { 26, 0, -12 }, LeftElbow = { 44, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } } },
} }
local SCOOP = { dur = 0.42, keys = { -- both gloves from the ground to the sky
	{ 0, {} },
	{ 0.05, { Waist = { -44, 0, 0 }, Neck = { 28, 0, 0 }, RightShoulder = { -30, 0, 18 }, LeftShoulder = { -30, 0, -18 }, RightElbow = { 30, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { 0, 0, 0, 0, -0.65, 0 }, RightHip = { 44, 0, 10 }, RightKnee = { -76, 0, 0 }, LeftHip = { 44, 0, -10 }, LeftKnee = { -76, 0, 0 } } },
	{ 0.13, { Waist = { 24, 0, 0 }, Neck = { 12, 0, 0 }, RightShoulder = { 158, 0, 10 }, LeftShoulder = { 158, 0, -10 }, RightElbow = { 24, 0, 0 }, LeftElbow = { 24, 0, 0 }, Root = { 6, 0, 0, 0, 0.7, 0 }, RightHip = { -12, 0, 8 }, RightKnee = { -12, 0, 0 }, LeftHip = { -12, 0, -8 }, LeftKnee = { -12, 0, 0 } }, true },
	{ 0.25, { Waist = { 26, 0, 0 } } },
	{ 0.42, { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 26, 0, 12 }, LeftShoulder = { 26, 0, -12 }, RightElbow = { 44, 0, 0 }, LeftElbow = { 44, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } } },
} }
local ROCKET = { dur = 0.68, fly = true, keys = { -- the finisher: a spinning jump uppercut
	{ 0, {} },
	{ 0.05, { Waist = { -30, -44, 0 }, Neck = { 16, 30, 0 }, RightShoulder = { -36, 0, 28 }, RightElbow = { 100, 0, 0 }, LeftShoulder = { 64, 0, -6 }, LeftElbow = { 100, 0, 0 }, Root = { 0, 0, 0, 0, -0.95, 0 }, RightHip = { 58, 0, 10 }, RightKnee = { -96, 0, 0 }, LeftHip = { 64, 0, -10 }, LeftKnee = { -96, 0, 0 } } },
	{ 0.14, { Waist = { 12, 30, 0 }, Neck = { 22, -18, 0 }, RightShoulder = { 180, 0, -4 }, RightElbow = { 6, 0, 0 }, LeftShoulder = { -26, 0, -26 }, LeftElbow = { 40, 0, 0 }, Root = { 0, 0, 0, 0, 2.1, 0 }, RightHip = { -14, 0, 4 }, RightKnee = { -30, 0, 0 }, LeftHip = { 72, 0, -4 }, LeftKnee = { -92, 0, 0 } }, true },
	{ 0.34, { Root = { 0, 0, 0, 0, 2.5, 0 } } },
	{ 0.52, { Waist = { -14, 10, 0 }, Neck = { 6, 0, 0 }, RightShoulder = { 70, 0, 30 }, RightElbow = { 60, 0, 0 }, LeftShoulder = { 30, 0, -30 }, Root = { 0, 0, 0, 0, -0.55, 0 }, RightHip = { 34, 0, 8 }, RightKnee = { -66, 0, 0 }, LeftHip = { 40, 0, -8 }, LeftKnee = { -66, 0, 0 } } },
	{ 0.68, { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 26, 0, 12 }, RightElbow = { 44, 0, 0 }, LeftShoulder = { 26, 0, -12 }, LeftElbow = { 44, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } } },
} }
local SWING = { UPPER, mirror(UPPER), SCOOP, ROCKET }
local TUMBLE = { dur = 0.6, fly = true, keys = { -- the enemy, helpless in the air
	{ 0, { Waist = { 26, 0, 0 }, Neck = { 30, 0, 0 }, RightShoulder = { 60, 0, 70 }, LeftShoulder = { 60, 0, -70 }, RightElbow = { 30, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { 24, 0, 0 }, RightHip = { 40, 0, 14 }, LeftHip = { 16, 0, -14 }, RightKnee = { -50, 0, 0 }, LeftKnee = { -30, 0, 0 } } },
	{ 0.42, { Root = { 34, 0, 0 }, RightShoulder = { 120, 0, 60 }, LeftShoulder = { 120, 0, -60 } } },
	{ 0.6, { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 20, 0, 20 }, LeftShoulder = { 20, 0, -20 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } } },
} }

------------------------------------------------------------ small things
local function fling(name, color, pos, n, o) -- drops of milk and bits of shell
	for _ = 1, n do
		local q = V.piece(name, color)
		local s = o.size * (0.55 + rand() * 0.8)
		local v = V3(rand() - 0.5, (o.up or 0.4) + rand() * 0.6, rand() - 0.5).Unit * o.power * (0.55 + rand() * 0.7) + (o.push or Vector3.zero)
		local at, turn = pos + v.Unit * (o.from or 0.5), A(rand() * 6, rand() * 6, 0)
		local spin = V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 26
		FX.run((o.life or 0.6) * (0.75 + rand() * 0.5), function(k, _, dt)
			v += V3(0, -(o.fall or 78) * dt, 0)
			at += v * dt
			if name == "ccDrop" then turn = CFrame.lookAt(Vector3.zero, -v, V3(1, 0.1, 0)) * A(-pi / 2, 0, 0) else turn *= A(spin.X * dt, spin.Y * dt, spin.Z * dt) end
			V.put(q, CFrame.new(at) * turn, s * (1 - FX.smooth((k - 0.6) / 0.4)) + 0.01)
		end, function() q.p:Destroy() end)
	end
end

local function palm(look, size, nuts)
	local P = { fronds = {}, nuts = {}, trunk = V.vine({ n = 7, r = 0.4 * size, tip = 0.6, look = look, seg = "ccRing", bare = true }) }
	for i = 1, 8 do P.fronds[i] = { q = V.piece("ccFrond", i % 2 == 0 and look.leaf or look.leaf2), a = i / 8 * 2 * pi + rand() * 0.25, len = (2.9 + rand() * 0.8) * size, hang = (i % 2) * 0.3 + rand() * 0.15, ph = rand() * 6 } end
	for i = 1, nuts or 0 do P.nuts[i] = V.piece("ccShell", look.shell) end
	function P.draw(path, g, open, t) -- open: 0 the crown is swept together, 1 spread out
		P.trunk:draw(path, g)
		local top = path(math.max(g, 0.001))
		local up = top - path(math.max(g, 0.001) * 0.9)
		up = up.Magnitude > 1e-3 and up.Unit or UP
		local side = up:Cross(V3(0.31, 0.1, 0.94)).Unit
		local cf = CFrame.fromMatrix(top, side, up)
		local s = math.min(1, g * 2.2)
		for _, f in ipairs(P.fronds) do
			V.put(f.q, cf * A(0, f.a, 0) * CFrame.new(0, -0.05, 0.12 * size) * A(rad(6) + (rad(58) + f.hang) * open + sin(t * 9 + f.ph) * 0.07, 0, 0), f.len * s + 0.01)
		end
		for i, q in ipairs(P.nuts) do V.put(q, cf * A(0, i / #P.nuts * 2 * pi, 0) * CFrame.new(0, -0.3 * size, 0.5 * size), 0.85 * size * s + 0.01) end
	end
	function P.kill()
		P.trunk:kill()
		for _, f in ipairs(P.fronds) do f.q.p:Destroy() end
		for _, q in ipairs(P.nuts) do q.p:Destroy() end
	end
	return P
end

------------------------------------------------------------ the gloves
local worn = {} -- [character] = gloves
M.worn = worn
local SIDES = { "Right", "Left" }
local function hold(char, side) -- where the glove sits, how big, and the arm for the cuff
	local h = char:FindFirstChild(side .. "Hand")
	if h then return h.CFrame * CFrame.new(0, h.Size.Y * 0.1, 0), clamp(h.Size.X * 1.95, 1.4, 4), char:FindFirstChild(side .. "LowerArm") or h end
	local a = char:FindFirstChild(side .. " Arm")
	if a then return a.CFrame * CFrame.new(0, -a.Size.Y * 0.4, 0), clamp(a.Size.X * 1.95, 1.4, 4), a end
end
-- secs: how long they last; from: where the two halves come from
function M.wear(char, secs, look, from)
	local root, hum = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end
	look = look or Palm
	if worn[char] then worn[char].over = true end
	local W = { ends = secs, hit = {}, t = 0, look = look }
	worn[char] = W
	local set = {}
	for i, side in ipairs(SIDES) do
		local g = { side = side, i = i, shell = V.piece("ccShell", look.shell), cuff = V.vine({ n = 11, r = 0.11, tip = 0.5, look = look, seg = "ccRing", bare = true }), leaves = {} }
		for n = 1, 4 do g.leaves[n] = V.piece("ccFrond", n % 2 == 0 and look.leaf or look.leaf2) end
		set[i] = g
	end
	local nextBit = 0.3
	W.job = FX.run(secs + 1, function(_, t)
		W.t = t
		if W.over or not char.Parent or not root.Parent or hum.Health <= 0 or t >= W.ends then W.job.stop = true return end
		local left = W.ends - t
		local shaky = left < 1.1 and 1 - left / 1.1 or 0
		for _, g in ipairs(set) do
			local cf, size, arm = hold(char, g.side)
			if not cf then continue end
			local p = W.hit[g.side] and t - W.hit[g.side] or 9
			local punch = p >= 0 and p < 2 and math.exp(-9 * p) or 0
			if shaky > 0 then cf *= CFrame.new(sin(t * 47 + g.i) * 0.07 * shaky, 0, cos(t * 53) * 0.07 * shaky) * A(0, 0, sin(t * 41) * 0.12 * shaky) end
			local at = cf
			if from and t < 0.16 then -- the halves fly apart, turn over and snap onto the fists
				local k = t / 0.16
				at = from[g.i]:Lerp(cf, FX.smooth(k)) - from[g.i].UpVector * sin(k * pi) * 1.1
			end
			local s = size * (1 + 0.42 * punch) * (1 + 0.16 * math.exp(-14 * math.max(0, t - 0.16)))
			V.put(g.shell, at, V3(s, s * (1 - 0.12 * punch), s))
			if shaky > 0 then g.shell.p.Color = look.shell:Lerp(rgb(255, 116, 84), (0.5 + 0.5 * sin(t * (16 + 16 * shaky))) * shaky * 0.8) end
			local on = FX.out(clamp((t - 0.12) / 0.25, 0, 1))
			local h, w = arm.Size.Y, arm.Size.X * 0.64
			local acf = arm.CFrame
			if arm.Name:find(" Arm") then acf *= CFrame.new(0, -h * 0.12, 0) h *= 0.5 end
			g.cuff:draw(function(u)
				local a = u * 12 * (g.i == 1 and 1 or -1)
				return acf * V3(cos(a) * w, h * (-0.45 + 1.0 * u), sin(a) * w)
			end, on)
			for n, q in ipairs(g.leaves) do -- a collar of palm leaves at the wrist
				V.put(q, cf * CFrame.new(0, size * 0.05, 0) * A(0, n / 4 * 2 * pi + g.i, 0) * CFrame.new(0, 0, size * 0.4) * A(rad(34 + 40 * punch) + sin(t * 7 + n) * 0.1, 0, 0), size * 0.66 * FX.back(on) + 0.01)
			end
		end
		if t > nextBit then
			nextBit = t + (shaky > 0 and 0.14 or 0.42)
			local g = set[rand(1, 2)]
			local cf = hold(char, g.side)
			if cf and not bits.far(cf.Position, 90) then
				if shaky > 0 then fling("ccChip", look.shell, cf.Position, 1, { size = 0.26, power = 9, life = 0.5 }) else V.sparkle(cf.Position, look, 2, 0.45) end
			end
		end
	end, function()
		if worn[char] == W then worn[char] = nil end
		local calm = char.Parent and not W.over
		for _, g in ipairs(set) do
			g.cuff:kill()
			for _, q in ipairs(g.leaves) do q.p:Destroy() end
			local at = g.shell.p.Position
			g.shell.p:Destroy()
			if calm then -- used up: they burst
				fling("ccChip", look.shell, at, 5, { size = 0.5, power = 16, life = 0.75 })
				fling("ccDrop", look.milk, at, 3, { size = 0.4, power = 13, life = 0.5 })
				V.leaves(at, 3, { look = look, power = 11, size = 0.7 })
			end
		end
		if calm then FX.sound("nutcrack", root, 0.5, 1.5, 0.4) end
	end)
	return W
end

------------------------------------------------------------ 1. the cast
-- o = { shadow, still = no pose, secs = how long the gloves last }
function M.cast(char, o)
	o = o or {}
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local look = o.shadow and Dark or Palm
	local dir = flat(root.CFrame.LookVector)
	local side = V3(-dir.Z, 0, dir.X)
	local spot = root.Position + side * 4.4 - dir * 0.3 -- beside the hero, not between the hero and the camera
	local base = V.ground(spot, 3, 14) or spot - V3(0, 3, 0)
	if not o.still then V.pose(char, CAST) end
	FX.sound("rustle", root, 0.7, 1.2, 0.5)
	FX.sound("dirt", base, 0.6, 1.2)
	V.dirt(base, 0.9, 4)
	bits.mound(base, 0.9, 1.1, o.shadow and V.Look.Shadow or V.Look.Garden)
	local P = palm(look, 0.95)
	local nut = { V.piece("ccShell", look.shell), V.piece("ccShell", look.shell) }
	local broke, crown
	local function smash(at, frame, size)
		broke = true
		for _, q in ipairs(nut) do q.p:Destroy() end
		M.wear(char, (o.secs or 5) + 0.02, look, { frame * A(0, 0, pi / 2), frame * A(0, 0, -pi / 2) })
		FX.sound("nutcrack", root, 0.9, 1.1, 0.7)
		FX.sound("knock", root, 1, 0.8)
		FX.sound("thud", root, 0.6, 1.2)
		FX.flare(at, look.glow, 6, 0.22)
		fling("ccDrop", look.milk, at, 13, { size = 0.62, power = 24, life = 0.65, up = 0.25 })
		fling("ccChip", look.shell, at, 8, { size = 0.5, power = 26, life = 0.8 })
		V.leaves(at, 5, { look = look, power = 17 })
		V.sparkle(at, look, 10, 0.8)
		local g = V.ground(root.Position, 2, 10)
		if g then bits.wave(g, look.glow, 2, 13, 0.4, 2.4) end
		FX.shake(char == lp.Character and 0.42 or 0.25, at)
	end
	FX.run(1.05, function(k, t)
		if not char.Parent or not root.Parent then return end
		local pos = root.Position
		dir = flat(root.CFrame.LookVector, dir)
		-- the palm leans over the hero, lets go of the coconut and springs back
		local over = pos + dir * 1.7 + V3(0, 5.6, 0)
		over = base + (over - base).Unit * math.min((over - base).Magnitude, 11)
		local back = FX.smooth((t - 0.2) / 0.16)
		local rest = base + UP * 7.4 + side * 0.9
		local swing = back > 0 and sin((t - 0.2) * 21) * math.exp(-4 * (t - 0.2)) or 0
		local top = over:Lerp(rest, back) - side * swing * 1.6
		local bend = base:Lerp(rest, 0.62) + side * (1.2 * (1 - back))
		local grow = t < 0.62 and FX.back(math.min(1, t / 0.17)) or 1 - FX.smooth((t - 0.62) / 0.4)
		local function path(u) return (base - UP * 0.5):Lerp(bend, u):Lerp(bend:Lerp(top, u), u) end
		P.draw(path, clamp(grow, 0.001, 1), clamp((t - 0.08) / 0.16, 0, 1), t)
		crown = path(clamp(grow, 0.001, 1))
		if broke then return end
		local s = select(2, hold(char, "Right")) or 1.9
		local chest = pos + dir * 1.95 + V3(0, 0.55, 0)
		local fall = clamp((t - 0.2) / 0.13, 0, 1)
		local at = (crown - V3(0, 0.9, 0)):Lerp(chest, fall * fall)
		local frame = CFrame.lookAt(at, at + dir) * A((1 - fall) * 5, 0, 0)
		local z = s * 1.12 * math.min(1, t / 0.18) + 0.01
		if fall >= 1 then z *= 1 - 0.14 * clamp((t - 0.33) / 0.03, 0, 1) end
		V.put(nut[1], frame * A(0, 0, pi / 2), z)
		V.put(nut[2], frame * A(0, 0, -pi / 2), z)
		if t >= M.SMASH then smash(at, frame, z) end
	end, function()
		P.kill()
		if not broke then for _, q in ipairs(nut) do q.p:Destroy() end end
	end)
end

------------------------------------------------------------ 2. a basic hit with the gloves on
function M.swing(char, dir, step)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local W = worn[char]
	local look = W and W.look or Palm
	V.pose(char, SWING[step] or UPPER, step == 4 and function(name, c, t)
		if name == "Root" then return c * A(0, 2 * pi * FX.smooth((t - 0.06) / 0.36), 0) end -- one full turn on the way up
	end or nil)
	local sides = step == 3 and SIDES or { step == 2 and "Left" or "Right" }
	for i, side in ipairs(sides) do
		if W then W.hit[side] = W.t + 0.06 end
		if not bits.far(root.Position, 130) then
			FX.ribbon(function() return (hold(char, side) or root.CFrame).Position end, step == 4 and 0.4 or 0.2, { look.milk, look.glow }, step == 4 and 1.7 or 1.25, step == 4 and 0.3 or 0.2, { glow = 2.4, fade = 0.1 })
		end
	end
	FX.sound("whoosh", root, 0.55, step == 4 and 1 or 1.45)
	if step == 4 then
		local g = V.ground(root.Position, 2, 8)
		if g then bits.wave(g, look.glow, 1, 12, 0.35, 2) V.dirt(g, 0.8, 3) end
	end
end

local springs = {} -- [root of the enemy] = the palm that threw it last
function M.spring(model, root, big, look) -- a palm shoots out of the ground and throws the enemy up
	look = look or Palm
	local thick, tall = bits.sizeOf(model, root)
	local g = V.ground(root.Position, 2, 40)
	if not g then return end
	if springs[root] then springs[root].quick = true end
	local S = {}
	springs[root] = S
	local size = clamp(thick * 0.62, 0.8, 2) * (big and 1.25 or 0.95)
	local high = big and 9.5 or 5
	local P = palm(look, size, big and 3 or 0)
	local a = rand() * 6
	local bow, sway = V3(cos(a), 0, sin(a)), rand() * 6
	V.dirt(g, big and 1.5 or 0.9, big and 7 or 4)
	bits.mound(g, 0.8 * size, 0.95, look == Dark and V.Look.Shadow or V.Look.Garden)
	bits.wave(g, look.glow, 1, big and 15 or 9, 0.36, 2.2)
	FX.sound("dirt", g, 0.6, 1.25)
	if big then FX.sound("creak2", g, 0.6, 1.3) end
	local top, threw, h = g, false, 0
	local out = big and 0.62 or 0.46 -- when it goes back into the ground
	S.job = FX.run(out + 0.34, function(_, t)
		if S.quick and not S.cut then S.cut = t end
		local feet = root.Parent and root.Position.Y - tall * 0.5 - g.Y or high
		local rise = high * FX.back(math.min(1, t / 0.17))
		if t < 0.34 then h = math.max(h, math.min(rise, high, math.max(feet, 1) + 0.4)) end -- stays under the feet while it pushes
		local sink = FX.smooth((t - (S.cut or out)) / (S.cut and 0.14 or 0.32))
		if S.cut and sink >= 1 then S.job.stop = true end
		local over = root.Parent and (root.Position - g) * FLAT or Vector3.zero
		if t < 0.2 then top = over.Magnitude > 3 and over.Unit * 3 or over end
		local wob = threw and sin((t - 0.18) * 30) * math.exp(-6 * (t - 0.18)) or 0
		local tip = g + top * 0.8 + UP * h + bow * wob * 1.3
		local bend = g + UP * h * 0.55 + bow * (0.9 * size + wob * 0.5)
		local grown = math.max(0.001, 1 - sink)
		P.draw(function(u) return (g - UP * 0.5):Lerp(bend, u):Lerp(bend:Lerp(tip, u), u) + V3(-bow.Z, 0, bow.X) * sin(u * 6 + sway) * 0.12 end, grown, threw and 1 or clamp(t / 0.17, 0, 1) * 0.55, t)
		if not threw and t > 0.17 then
			threw = true
			V.leaves(tip, big and 7 or 3, { look = look, power = big and 20 or 14, size = 0.8 })
			V.sparkle(tip, look, big and 12 or 6, 0.7)
		end
	end, function()
		P.kill()
		if springs[root] == S then springs[root] = nil end
	end)
end

-- models: everybody this hit has reached
function M.hits(char, models, step, shadow)
	local W = worn[char]
	local look = shadow and Dark or W and W.look or Palm
	local big = step == 4
	local me = lp.Character
	local from = char and char:FindFirstChild("HumanoidRootPart")
	for i, m in ipairs(models) do
		local root = typeof(m) == "Instance" and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart)
		if i > 6 or not root or bits.far(root.Position, 170) then continue end
		local toMe = from and flat(from.Position - root.Position) or V3(0, 0, 1)
		local thick, tall = bits.sizeOf(m, root)
		local at = root.Position + toMe * math.min(thick, 2.5) * 0.8 + V3(0, tall * 0.05, 0)
		M.spring(m, root, big, look)
		FX.flare(at, look.glow, big and 6.5 or 4, 0.18)
		fling("ccDrop", look.milk, at, big and 10 or 5, { size = 0.5, power = big and 24 or 18, life = 0.5, up = 0.7, push = -toMe * 5 })
		fling("ccChip", look.shell, at, big and 6 or 2, { size = 0.38, power = 21, life = 0.65, push = -toMe * 5 })
		FX.sound("knock", root, 0.95, (big and 0.72 or 0.95) + (step or 1) * 0.06)
		FX.sound("thud", root, big and 0.8 or 0.4, big and 0.95 or 1.3)
		if char == me or m == me then FX.shake(big and 0.5 or 0.26, at) end
		if m:FindFirstChild("UpperTorso") and not m:GetAttribute("IsBoss") then
			local ph = rand() * 6
			V.pose(m, TUMBLE, function(name, c, t)
				if name:find("Shoulder") or name:find("Hip") then return c * A(sin(t * 19 + ph + #name) * 0.4, 0, 0) end
			end)
		end
	end
end

-- the pomegranate's shadow clone cannot do basic hits: it smashes its coconut into the ground once
function M.clone(model)
	M.cast(model, { shadow = true, still = true, secs = 0.9 })
end
return M
