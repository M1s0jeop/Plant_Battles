-- Props: every prop mesh of the basin. Grey ones get tinted when placed; coloured ones are ready as they are.
local V, rgb, A = Vector3.new, Color3.fromRGB, CFrame.Angles
return function(K)
	local D = {} -- name -> builder function
	local function grad(y0, y1, lo, hi) return function(p, n) return math.clamp(lo + (hi - lo) * math.clamp((p.Y - y0) / (y1 - y0), 0, 1) + n.Y * 0.07, 0.35, 1) end end
	local function tone(c, y0, y1, lo) return function(p, n) return K.shade(c, math.clamp(lo + (1 - lo) * math.clamp((p.Y - y0) / (y1 - y0), 0, 1) + n.Y * 0.06, 0.35, 1.05)) end end

	-- trees
	function D.canopyA(b) for _, q in ipairs({ { V(0, 4.6, 0), V(4, 3.3, 4) }, { V(3, 3.2, 1), V(2.8, 2.3, 2.8) }, { V(-2.6, 3, 1.8), V(3, 2.4, 3) }, { V(-0.8, 2.8, -2.9), V(3, 2.3, 2.9) } }) do b:blob(q[1], q[2], 0.12, 1, grad(0.5, 7.5, 0.62, 0.96)) end end
	function D.canopyB(b) for _, q in ipairs({ { V(0, 3, 0), V(5, 2.5, 4.6) }, { V(2.2, 4.8, -0.6), V(3.2, 2, 3) }, { V(-2.6, 4.2, 1), V(2.6, 1.7, 2.6) } }) do b:blob(q[1], q[2], 0.12, 1, grad(0.8, 6.6, 0.62, 0.96)) end end
	function D.canopyC(b) for _, q in ipairs({ { V(0, 4.4, 0), V(3.1, 4.4, 3.1) }, { V(1.5, 2.2, 1.2), V(2.2, 2, 2.2) }, { V(-1.6, 2.4, -0.8), V(2.1, 2.1, 2.1) } }) do b:blob(q[1], q[2], 0.1, 1, grad(0.4, 8.4, 0.6, 0.96)) end end
	function D.trunk(b)
		b:lathe(V(0, 0, 0), { { -0.6, 1.5, 0.1 }, { 0.8, 0.95, 0.08 }, { 3.4, 0.72, 0.08 }, { 6.6, 0.62, 0.05 } }, 6, { col = grad(-0.5, 6, 0.7, 0.98) })
		for i = 0, 2 do b.cf = CFrame.new(0, 0.5, 0) * A(0, i * 2.1 + 0.4, 0) * A(0, 0, -1.15) b:lathe(V(0, 0, 0), { { 0.2, 0.5 }, { 2.2, 0.12 } }, 4, { col = 0.74 }) end
		b.cf = CFrame.new(0, 4.4, 0) * A(0, 1, 0) * A(0, 0, -0.9) b:lathe(V(0, 0, 0), { { 0, 0.36 }, { 2.6, 0.2 } }, 5, { col = 0.9 })
	end
	function D.trunkTwist(b)
		b:lathe(V(0, 0, 0), { { -0.6, 1.9, 0.12 }, { 0.9, 1.1, 0.1, nil, 0.2, 0.1 }, { 3, 0.85, 0.1, nil, 0.9, -0.3 }, { 5.2, 0.75, 0.08, nil, 0.4, -0.9 }, { 7.6, 0.55, 0.06, nil, -0.4, -0.3 } }, 6, { col = grad(-0.5, 7, 0.66, 0.98) })
		for i = 0, 3 do b.cf = CFrame.new(0, 0.6, 0) * A(0, i * 1.6, 0) * A(0, 0, -1.2) b:lathe(V(0, 0, 0), { { 0.4, 0.55 }, { 3, 0.12 } }, 4, { col = 0.72 }) end
		b.cf = CFrame.new(0.8, 4, -0.5) * A(0, 0.4, 0) * A(0, 0, -0.95) b:lathe(V(0, 0, 0), { { 0, 0.4 }, { 3.2, 0.2 } }, 5, { col = 0.9 })
		b.cf = CFrame.new(0.4, 5.2, -0.9) * A(0, 2.8, 0) * A(0, 0, -0.8) b:lathe(V(0, 0, 0), { { 0, 0.36 }, { 2.8, 0.18 } }, 5, { col = 0.9 })
	end
	local skirts = { { 1.6, 4.6, 3.6 }, { 4, 3.8, 3.4 }, { 6.3, 2.9, 3.1 }, { 8.4, 1.9, 3.2 } }
	function D.pine(b) for i, s in ipairs(skirts) do b:lathe(V(0, 0, 0), { { s[1], s[2], 0.09, grad(s[1], s[1] + s[3], 0.62, 0.95), 0, 0, 0.5 }, { s[1] + s[3], i == 4 and 0.12 or s[2] * 0.3, 0 } }, 9, { bottom = true, turn = i, topCol = 0.95 }) end end
	function D.pineSnow(b) for i, s in ipairs(skirts) do b:lathe(V(0, 0.14, 0), { { s[1] + s[3] * 0.42, s[2] * 0.74, 0.16, grad(s[1], s[1] + s[3], 0.86, 1), 0, 0, 0.8 }, { s[1] + s[3] * 1.03, i == 4 and 0.14 or s[2] * 0.3, 0 } }, 9, { turn = i, topCol = 1 }) end end
	function D.palmTrunk(b)
		local r = {}
		for i = 0, 7 do local t = i / 7 r[#r + 1] = { t * 12 - 0.6, (0.95 - t * 0.35) * (i % 2 == 0 and 1.12 or 0.9), 0.03, i % 2 == 0 and 0.8 or 0.96, 3 * t * t, 0.5 * t } end
		b:lathe(V(0, 0, 0), r, 7, {})
	end
	function D.palmLeaves(b)
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2 + 0.2
			local d, y = V(math.cos(a), 0, math.sin(a)), i % 2 == 0 and 0.5 or 0
			local m = d * 4.2 + V(0, 1.5 + y, 0)
			b:leaf(V(0, 0.3 + y, 0), m - V(0, 0.3 + y, 0), 5, 1.9, 0, 0.8, 0.94, 0.2)
			b:leaf(m - d * 0.6, d * 4 - V(0, 2.4, 0), 5, 2.3, 0.6, 0.94, 0.84, 0.2)
		end
		b:blob(V(0, 0.2, 0), V(0.9, 0.7, 0.9), 0.1, 0, 0.7)
	end
	function D.cactus(b)
		local c = grad(0, 7, 0.68, 0.98)
		b:lathe(V(0, 0, 0), { { -0.3, 1 }, { 1, 1.15, 0.04 }, { 4.6, 1.05, 0.04 }, { 6, 0.7 } }, 7, { col = c, peak = 0.4 })
		for s = -1, 1, 2 do
			b.cf = CFrame.new(0, 2.6 + s * 0.5, 0) * A(0, 0, -s * math.pi / 2) b:lathe(V(0, 0, 0), { { 0.6, 0.55 }, { 2, 0.6 } }, 6, { col = c, peak = 0.2 })
			b.cf = CFrame.new(1.9 * s, 2.4 + s * 0.5, 0) b:lathe(V(0, 0, 0), { { 0, 0.62 }, { 1.9, 0.6 }, { 2.4, 0.4 } }, 6, { col = c, peak = 0.2, bottom = true })
		end
	end

	-- low plants
	function D.bush(b) for _, q in ipairs({ { V(0, 1, 0), V(2.1, 1.7, 1.9) }, { V(1.6, 0.7, 0.6), V(1.4, 1.1, 1.4) }, { V(-1.5, 0.75, -0.4), V(1.5, 1.2, 1.4) } }) do b:blob(q[1], q[2], 0.12, 1, grad(0, 2.7, 0.6, 0.97), -0.45) end end
	function D.grass(b) for i = 1, 7 do local a = i * 2.4 local d = V(math.cos(a), 0, math.sin(a)) b:leaf(d * (0.2 + i % 3 * 0.25), d * 0.55 + V(0, 1, 0), 1.3 + i % 3 * 0.45, 0.42, 0.15, 0.68, 0.98, 0) end end
	function D.brush(b)
		for i = 1, 13 do
			local a, r = i * 2.4, math.sqrt(i / 13) * 2.4
			local d = V(math.cos(a), 0, math.sin(a))
			b:leaf(d * r - V(0, 0.3, 0), d * (0.12 + (i % 4) * 0.07) + V(0, 1, 0), 5.4 + (i * 7 % 5) * 0.55, 1.5, 0.5, 0.56, 0.98, 0.15)
		end
	end
	function D.fern(b) for i = 0, 8 do local a = i / 9 * math.pi * 2 local d = V(math.cos(a), 0, math.sin(a)) b:leaf(V(0, 0.1, 0), d + V(0, 1 + (i % 2) * 0.5, 0), 3 - (i % 2) * 0.4, 0.95, 1.1, 0.66, 0.97, 0.2) end end
	function D.flowers(b)
		for i = 1, 5 do
			local a, r = i * 2.4, 0.5 + i * 0.32
			local c = V(math.cos(a) * r, 0.75 + (i * 3 % 4) * 0.22, math.sin(a) * r)
			for k = 0, 2 do local q, w = k / 3 * math.pi * 2, (k + 1) / 3 * math.pi * 2 b:tri(V(c.X + math.cos(q) * 0.07, -0.2, c.Z + math.sin(q) * 0.07), V(c.X + math.cos(w) * 0.07, -0.2, c.Z + math.sin(w) * 0.07), c, rgb(86, 158, 70), V(c.X, 0.2, c.Z)) end
			b:leaf(V(c.X, 0, c.Z), V(math.sin(i * 2), 0.7, math.cos(i * 2)), 0.9, 0.34, 0.1, rgb(80, 156, 66), rgb(104, 184, 86), 0)
			for k = 0, 4 do -- five kite petals around a little heart
				local q = k / 5 * math.pi * 2 + i
				local function rim(a, r, y) return c + V(math.cos(a) * r, y, math.sin(a) * r) end
				b:tri(c, rim(q - 0.5, 0.34, 0.12), rim(q, 0.62, 0.2), 0.9, c - V(0, 5, 0)) b:tri(c, rim(q, 0.62, 0.2), rim(q + 0.5, 0.34, 0.12), 1, c - V(0, 5, 0))
				b:tri(c + V(0, 0.16, 0), rim(q, 0.15, 0.08), rim(q + 1.257, 0.15, 0.08), rgb(250, 206, 90), c - V(0, 5, 0))
			end
		end
	end
	function D.reeds(b)
		for i = 1, 6 do
			local a, h = i * 2.4, 3.4 + (i * 5 % 4) * 0.5
			local x, z = math.cos(a) * i * 0.22, math.sin(a) * i * 0.22
			b:box(CFrame.new(x, h / 2 - 0.3, z), V(0.16, h, 0.16), tone(rgb(112, 160, 84), 0, 4, 0.7), 0.7)
			b:lathe(V(x, h - 1.1, z), { { 0, 0.2 }, { 0.15, 0.3 }, { 1, 0.3 } }, 5, { col = rgb(128, 82, 52), peak = 0.2 })
			b:leaf(V(x, 0, z), V(math.cos(a) * 0.4, 1, math.sin(a) * 0.4), 2.6, 0.4, 0.3, rgb(92, 146, 76), rgb(140, 190, 98), 0)
		end
	end
	function D.lilyPad(b)
		local n, R = 13, 4
		local function p(i, r, y) local a = i / n * math.pi * 2 return V(math.cos(a) * r, y, math.sin(a) * r) end
		for i = 1, n - 1 do
			local c = i % 2 == 0 and rgb(92, 182, 92) or rgb(80, 168, 86)
			b:tri(V(0, 0, 0), p(i, R * 0.86, 0), p(i + 1, R * 0.86, 0), c, V(0, -9, 0))
			b:quad(p(i, R * 0.86, 0), p(i + 1, R * 0.86, 0), p(i + 1, R, 0.32), p(i, R, 0.32), rgb(142, 214, 108), V(0, -9, 0))
			b:quad(p(i, R, 0.32), p(i + 1, R, 0.32), p(i + 1, R * 0.9, -0.35), p(i, R * 0.9, -0.35), rgb(56, 128, 76), V(0, 0, 0))
		end
	end
	function D.lotus(b)
		for r = 0, 1 do for i = 0, 6 do local a = (i + r * 0.5) / 7 * math.pi * 2 b:leaf(V(0, 0.1, 0), V(math.cos(a), 0.45 + r * 1.1, math.sin(a)), 1.8 - r * 0.3, 0.95, 0.1, 0.84, 1, 0.1) end end
		b:blob(V(0, 0.6, 0), V(0.5, 0.4, 0.5), 0, 0, 0.95)
	end
	function D.mushStem(b) b:lathe(V(0, 0, 0), { { -0.3, 1.15, 0.06 }, { 1.4, 0.8, 0.05 }, { 4.6, 0.62, 0.04, nil, 0.2 } }, 7, { col = grad(0, 4.5, 0.74, 1) }) end
	function D.mushCap(b) b:lathe(V(0.2, 0, 0), { { 4.1, 1.4, 0, 0.62 }, { 3.9, 3.3, 0.05, grad(3.6, 6.8, 0.74, 0.94) }, { 5.1, 3, 0.04 }, { 6.3, 1.7, 0.04, 0.96 } }, 10, { bottom = true, peak = 0.55, col = grad(3.6, 6.8, 0.74, 0.96) }) end
	function D.mushSpots(b) for _, q in ipairs({ { 0.3, 6.75, 0.1, 0.75 }, { 2.1, 5.75, 0.8, 0.62 }, { -1.5, 5.8, -1, 0.66 }, { 0.2, 5.7, -2.2, 0.5 }, { -0.9, 5.65, 2, 0.56 }, { 2.6, 4.9, -1.5, 0.45 }, { -2.6, 4.8, 0.7, 0.46 } }) do b:blob(V(q[1], q[2], q[3]), V(q[4], q[4] * 0.42, q[4]), 0.06, 0, 0.98) end end

	-- stone
	function D.rockA(b) b:blob(V(0, 0.8, 0), V(3, 2.4, 2.5), 0.24, 1, grad(-0.6, 3, 0.66, 0.98), -0.55) end
	function D.rockB(b) b:blob(V(0, 1.4, 0), V(1.9, 3.4, 1.8), 0.24, 1, grad(-1, 4.6, 0.64, 0.98), -0.6) b:blob(V(1.7, 0.4, 0.9), V(1.4, 1.3, 1.3), 0.2, 0, 0.78, -0.5) end
	function D.stone(b) b:lathe(V(0, 0, 0), { { -0.3, 2, 0.12 }, { 0.22, 1.95, 0.1 }, { 0.38, 1.7, 0.06, 0.94 } }, 7, { col = 0.74, topCol = 0.96 }) end
	for i, q in ipairs({ { 11, 0.2 }, { 9, 0.24 }, { 12, 0.17 } }) do
		local seed = 40 + i
		D["mesa" .. i] = { seed, function(b) b:lathe(V(0, 0, 0), { { -3, 11.6, 0.03 }, { 0, 11, 0.05 }, { 3.4, 10, 0.07 }, { 6.6, 8.9, 0.07 }, { 8.9, 8.4, 0.03 } }, q[1], { shape = q[2], col = grad(-2, 9, 0.62, 0.97), top = false }) end }
		D["mesaTop" .. i] = { seed, function(b) b:lathe(V(0, 0, 0), { { 8.1, 9.7, 0.04, 0.72 }, { 9.3, 10.4, 0.05, 0.86 }, { 10.3, 9.7, 0.05, 0.95 }, { 10.7, 6, 0.1, 1 } }, q[1], { shape = q[2], peak = 0.35, bottom = true }) end }
		D["mount" .. i] = { seed + 10, function(b) b:lathe(V(0, 0, 0), { { -3, 11, 0.04 }, { 2, 8.6, 0.1 }, { 5, 5.6, 0.03 }, { 7.6, 3, 0.03 } }, q[1] - 3, { shape = q[2], col = grad(-2, 9, 0.6, 0.98), peak = 2.6 }) end }
		D["mountSnow" .. i] = { seed + 10, function(b) b:lathe(V(0, 0, 0), { { 5.3, 5.62, 0.02, 0.9, 0, 0, 1.5 }, { 7.6, 3.16, 0.02, 1 } }, q[1] - 3, { shape = q[2], peak = 2.78 }) end }
	end
	function D.crystal(b)
		for i, q in ipairs({ { 0, 0, 0, 0, 6.4, 0.95 }, { 1.2, 0.4, 0.35, 0, 4.4, 0.7 }, { -1.1, 0.5, -0.4, 0.2, 4.8, 0.72 }, { 0.2, -1.2, 0.1, -0.5, 3.6, 0.6 }, { -0.4, 1.4, -0.1, 0.55, 3, 0.55 } }) do
			b.cf = CFrame.new(q[1], -0.4, q[2]) * A(q[4], i, -q[3])
			b:lathe(V(0, 0, 0), { { 0, q[6] * 0.75 }, { q[5] * 0.7, q[6] } }, 5, { straight = true, peak = q[5] * 0.3, col = function(p, n) return math.clamp(0.7 + p.Y * 0.045 + n.X * 0.1, 0.55, 1) end })
		end
	end
	function D.icicles(b) for i = 1, 6 do b:lathe(V((i - 3.5) * 1.3, 0, math.sin(i * 2) * 0.4), { { -(1.8 + (i * 5 % 4) * 0.9), 0.05 }, { 0, 0.55, 0.1 } }, 5, { col = 0.94 }) end end
	function D.pillar(b)
		local c = grad(0, 11, 0.74, 0.98)
		b:box(CFrame.new(0, 0.6, 0), V(4, 1.8, 4), 0.8, 0.94)
		b:lathe(V(0, 0, 0), { { 1.4, 1.45, 0.02 }, { 2, 1.25, 0.02 }, { 6, 1.18, 0.03 }, { 9.6, 1.1, 0.02 }, { 10.2, 1.4 } }, 8, { col = c, straight = true })
		b:box(CFrame.new(0, 10.8, 0), V(3.6, 1.2, 3.6), 0.95, 1.06)
	end
	function D.pillarBroken(b)
		b:box(CFrame.new(0, 0.6, 0), V(4, 1.8, 4), 0.8, 0.94)
		b:lathe(V(0, 0, 0), { { 1.4, 1.45, 0.02 }, { 2, 1.25, 0.02 }, { 4.6, 1.2, 0.05, nil, 0, 0, 1.8 } }, 8, { col = grad(0, 6, 0.74, 0.98), straight = true, topCol = 0.98 })
		b.cf = CFrame.new(3.2, 0.7, 1) * A(0.1, 0.6, 1.45) b:lathe(V(0, -1.6, 0), { { 0, 1.15, 0.03 }, { 3.2, 1.1, 0.06, nil, 0, 0, 0.8 } }, 8, { col = 0.86, straight = true, bottom = true })
	end
	function D.block(b) b:box(CFrame.new(0, 0.9, 0) * A(0, 0.1, 0.02), V(3.4, 2.2, 2.2), grad(0, 2, 0.76, 0.98), 0.93) end
	function D.arch(b)
		local c = grad(0, 15, 0.72, 0.98)
		for s = -1, 1, 2 do
			b:box(CFrame.new(8 * s, 0.8, 0), V(5, 2.4, 5), 0.78, 0.94)
			for i = 0, 2 do b:box(CFrame.new(8 * s + (i % 2) * 0.15 * s, 3.6 + i * 3.3, 0) * A(0, (i - 1) * 0.05, 0), V(3.6, 3.2, 3.6), c, 0.95) end
			b:box(CFrame.new(5.6 * s, 13, 0) * A(0, 0, -s * 0.6), V(4.4, 2.6, 3.2), c)
		end
		b:box(CFrame.new(0, 14.6, 0), V(9, 2.8, 3.6), c, 0.92)
		b:box(CFrame.new(0, 13, -0.2), V(3, 3.6, 4.2), 0.99, 1.14)
	end
	function D.bridge(b) -- 34 long along z, 12 wide, deck top at y 0 in the middle
		local pts = {}
		for i = 0, 8 do local t = i / 8 * 2 - 1 pts[i] = V(0, -2.6 * math.abs(t) ^ 2.6, t * 17) end
		for i = 0, 7 do
			local a, c = pts[i], pts[i + 1]
			local cf = CFrame.lookAt((a + c) / 2, c)
			local L = (c - a).Magnitude
			for s = -1, 1 do b:box(cf * CFrame.new(s * 4, -0.6, 0), V(3.9, 1.2, L * 0.97), 0.84 + ((i + s) % 2) * 0.1) end
			for s = -1, 1, 2 do b:box(cf * CFrame.new(6.3 * s, 0.4, 0), V(1.1, 2.6, L * 0.98), 0.78 + (i % 2) * 0.1, 0.94) end
		end
		for s = -1, 1, 2 do for e = -1, 1, 2 do b:box(CFrame.new(6.4 * s, -1, 16.6 * e), V(2.2, 5.6, 2.2), 0.9, 0.9) b:blob(V(6.4 * s, 2.5, 16.6 * e), V(1.1, 1, 1.1), 0.05, 0, 0.98) end end
	end

	-- wood and garden
	function D.fence(b)
		for s = -1, 1 do b:box(CFrame.new(s * 4, 1.5, 0), V(0.75, 4, 0.75), 0.86, 0.85) end
		for i, y in ipairs({ 1.3, 2.7 }) do b:box(CFrame.new(0, y, 0) * A(0, 0, i == 1 and 0.02 or -0.03), V(9, 0.6, 0.36), 0.95) end
	end
	function D.hedge(b)
		local c = grad(0, 4.4, 0.6, 0.96)
		for i = -1, 1 do b:blob(V(i * 2.7, 2, 0), V(2.1, 2.5, 1.7), 0.08, 1, c, -0.8) end
	end
	function D.log(b) b.cf = CFrame.new(0, 0.9, 0) * A(0, 0, math.pi / 2) b:lathe(V(0, -4, 0), { { 0, 1.05, 0.05 }, { 4, 0.98, 0.05 }, { 8, 0.9, 0.05 } }, 8, { col = grad(-0.2, 1.9, 0.66, 0.92), bottom = true, topCol = 1 }) end
	function D.stump(b) b:lathe(V(0, 0, 0), { { -0.4, 1.9, 0.12 }, { 0.6, 1.3, 0.06 }, { 1.7, 1.2, 0.05, nil, 0, 0, 0.3 } }, 8, { col = grad(-0.4, 1.6, 0.66, 0.9), topCol = 1 }) end
	function D.lampPost(b)
		b:box(CFrame.new(0, 0.3, 0), V(1.8, 1, 1.8), 0.7, 0.9)
		b:box(CFrame.new(0, 4.2, 0), V(0.7, 7.6, 0.7), 0.86, 0.85)
		b:box(CFrame.new(1, 7.5, 0), V(2.8, 0.5, 0.5), 0.92)
		b:box(CFrame.new(2, 5.2, 0), V(1.5, 0.3, 1.5), 0.7) b:box(CFrame.new(2, 6.9, 0), V(1.7, 0.6, 1.7), 0.8, 0.4)
	end
	function D.lampGlow(b) b:lathe(V(2, 0, 0), { { 5.35, 0.5 }, { 6.6, 0.62 } }, 6, { col = 1, straight = true, bottom = true }) end
	function D.pot(b)
		b:lathe(V(0, 0, 0), { { 0, 1.7, 0.01 }, { 2.9, 2.5, 0.01 }, { 2.9, 2.95 }, { 4, 3.05 } }, 10, { col = tone(rgb(218, 122, 82), 0, 4, 0.74), straight = true, top = false, bottom = true })
		b:lathe(V(0, 0, 0), { { 3.45, 2.8 } , { 3.5, 2.6 } }, 10, { col = rgb(104, 70, 50), straight = true, peak = 0.4 })
	end

	-- the big flowers: one petal, hinged at its base (origin), leaning along +z
	function D.petal(b)
		local L = { { 0, 1, 0 }, { 2.6, 3.2, 1.3 }, { 6, 4.2, 2.2 }, { 9, 3, 2 }, { 11.2, 0, 1.2 } }
		for i = 1, #L - 1 do
			local a, c = L[i], L[i + 1]
			local k0, k1 = 0.72 + i * 0.05, 0.74 + i * 0.06
			for s = -1, 1, 2 do
				local m0, m1 = V(0, a[3] - a[2] * 0.22, a[1]), V(0, c[3] - c[2] * 0.22, c[1])
				local e0, e1 = V(a[2] * s, a[3], a[1]), V(c[2] * s, c[3], c[1])
				b:tri(m0, e0, e1, k0) b:tri(m0, e1, m1, k1)
			end
		end
	end
	function D.heartCore(b)
		b:lathe(V(0, 0, 0), { { 0, 2.6, 0.03, rgb(96, 170, 84) }, { 1.6, 4, 0.03, rgb(236, 170, 52) }, { 2.8, 3.4, 0.05, rgb(255, 204, 72) } }, 12, { peak = 0.9, topCol = rgb(255, 224, 110) })
		for i = 1, 18 do local a, r = i * 2.4, math.sqrt(i / 18) * 3 b:lathe(V(math.cos(a) * r, 2.6, math.sin(a) * r), { { 0, 0.28 }, { 1.1, 0.12 } }, 4, { col = rgb(255, 236, 150), peak = 0.3 }) end
	end
	function D.sepals(b) for i = 0, 7 do local a = i / 8 * math.pi * 2 b:leaf(V(0, 0, 0), V(math.cos(a), 0.16, math.sin(a)), 9.5, 4.2, 1, rgb(74, 158, 72), rgb(118, 206, 92), 0.14) end end

	-- plants you use: boom cone (launch) and honeyfruit (heal)
	function D.boomCone(b)
		for i = 0, 6 do local a = i / 7 * math.pi * 2 b:leaf(V(0, 0, 0), V(math.cos(a), 0.5, math.sin(a)), 3.4, 1.5, 0.5, rgb(74, 150, 70), rgb(124, 206, 92), 0.15) end
		for k = 0, 4 do b:lathe(V(0, 0.8 + k * 0.85, 0), { { 0, 1.75 - k * 0.3, 0.06, k % 2 == 0 and rgb(240, 120, 52) or rgb(255, 172, 66) }, { 0.95, 1.15 - k * 0.24 } }, 8, { bottom = true, turn = k * 0.4, topCol = rgb(255, 214, 110), peak = k == 4 and 0.7 or 0 }) end
	end
	function D.honeyBush(b)
		for _, q in ipairs({ { V(0, 1.1, 0), V(2.3, 1.8, 2.2) }, { V(1.7, 0.8, 0.7), V(1.5, 1.2, 1.5) }, { V(-1.5, 0.8, -0.7), V(1.6, 1.3, 1.5) } }) do b:blob(q[1], q[2], 0.12, 1, tone(rgb(72, 172, 110), 0, 3, 0.62), -0.4) end
	end
	function D.honeyFruit(b)
		for _, q in ipairs({ { 0.3, 2.7, 0.9 }, { 1.9, 1.7, 1.3 }, { -1.6, 1.9, 0.5 }, { -0.4, 2.1, -1.8 }, { 1.4, 2.2, -1 } }) do b:blob(V(q[1], q[2], q[3]), V(0.72, 0.82, 0.72), 0.04, 0, function(p, n) return K.shade(rgb(255, 158, 58), 0.86 + n.Y * 0.16) end) end
	end

	-- portal swirl, standing up in the xy plane
	function D.swirl(b)
		local n = 16
		local rs = { 0, 0.22, 0.42, 0.62, 0.82, 1 }
		local function p(i, j) local a = (i + j * 1.3) / n * math.pi * 2 return V(math.cos(a) * rs[j] * 8, math.sin(a) * rs[j] * 8, (j - 6) * 0.35) end
		for j = 1, 5 do for i = 0, n - 1 do
			local c = i % 4 < 2 and rgb(190, 84, 255) or rgb(112, 40, 196)
			if j == 1 then c = rgb(255, 190, 255) end
			b:quad(p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1), c, V(0, 0, -30))
		end end
	end

	-- pieces for the fighting loop
	function D.pollen(b) b:blob(V(0, 0, 0), V(0.5, 0.5, 0.5), 0.12, 0, function(p, n) return 0.86 + n.Y * 0.14 end) for i = 0, 5 do local a = i / 6 * math.pi * 2 b:leaf(V(0, 0, 0), V(math.cos(a), 0.25, math.sin(a)), 0.85, 0.34, 0.05, 0.9, 1, 0.1) end end
	function D.zoneRing(b)
		local n = 60
		local function p(i, r, y) local a = i / n * math.pi * 2 return V(math.cos(a) * r, y, math.sin(a) * r) end
		for i = 0, n - 1 do if i % 5 ~= 4 then b:quad(p(i, 9.6, 0), p(i + 1, 9.6, 0), p(i + 1, 10, 0), p(i, 10, 0), 1, V(0, -9, 0)) b:quad(p(i, 10, 0), p(i + 1, 10, 0), p(i + 1, 10, -0.3), p(i, 10, -0.3), 0.7, V(0, 0, 0)) end end
	end
	function D.crownLeaves(b) for i = 0, 11 do local a = i / 12 * math.pi * 2 b:leaf(V(math.cos(a) * 0.72, 0, math.sin(a) * 0.72), V(math.cos(a + 1.2), 0.3 + (i % 2) * 0.5, math.sin(a + 1.2)), 0.85, 0.36, 0.05, rgb(70, 146, 64), rgb(112, 190, 84), 0.1) end end
	function D.crownFlowers(b)
		for i = 0, 6 do
			local a = i / 7 * math.pi * 2
			local c = V(math.cos(a) * 0.82, 0.18, math.sin(a) * 0.82)
			for k = 0, 4 do local q = k / 5 * math.pi * 2 local d = (V(math.cos(a), 0.5, math.sin(a)) * 0.35 + V(-math.sin(a), 0, math.cos(a)) * math.cos(q) + V(0, 1, 0) * math.sin(q)) b:leaf(c, d, 0.4, 0.3, 0, 0.88, 1, 0) end
		end
	end
	function D.wings(b) for s = -1, 1, 2 do for i = 0, 2 do b:leaf(V(0.15 * s, i * 0.1, 0.1), V(s, 0.95 - i * 0.62, 0.35), 3.7 - i * 0.6, 1.5, 0.35, 0.8, 1, 0.12) end end end
	function D.sproutHead(b) b:blob(V(0, 0, 0), V(1.05, 0.95, 0.95), 0.03, 1, function(p, n) return 0.9 + n.Y * 0.1 end) end
	function D.sproutPetals(b) for i = 0, 8 do local a = i / 9 * math.pi * 2 b:leaf(V(math.cos(a) * 0.6, math.sin(a) * 0.6, 0.15), V(math.cos(a), math.sin(a), 0.25 + (i % 2) * 0.15), 1.5, 1.05, 0, 0.84, 1, 0.12) end end
	function D.sproutBody(b)
		b:lathe(V(0, 0, 0), { { -1, 0.72, 0.01 }, { 0.62, 1.05, 0.01 }, { 0.62, 1.24 }, { 1, 1.26 } }, 9, { col = tone(rgb(226, 214, 206), -1, 1, 0.76), straight = true, bottom = true, topCol = rgb(120, 84, 62) })
		for i = 0, 5 do local a = i / 6 * math.pi * 2 b:leaf(V(0, 1, 0), V(math.cos(a), 0.5, math.sin(a)), 1.15, 0.6, 0.2, rgb(70, 146, 64), rgb(112, 190, 84), 0.1) end
	end

	-- honey hive: the place to bring pollen to
	function D.hive(b)
		b:lathe(V(0, 0, 0), { { -0.6, 3.9, 0.12, rgb(112, 78, 52) }, { 0.5, 2.8, 0.06, rgb(132, 92, 60) }, { 2.1, 2.6, 0.04 } }, 9, { col = rgb(140, 100, 66), topCol = rgb(206, 164, 112) })
		for i, r in ipairs({ 3.1, 3.5, 3.45, 3.05, 2.35, 1.35 }) do
			b:lathe(V(0, 0.8 + i * 1.25, 0), { { 0, r * 0.88, 0.01 }, { 0.62, r, 0.01 }, { 1.25, r * 0.88, 0.01 } }, 12, { col = i % 2 == 0 and rgb(224, 164, 66) or rgb(246, 194, 92), straight = true, bottom = true, peak = i == 6 and 0.6 or 0 })
		end
		b.cf = CFrame.new(0, 4, -3) * A(-math.pi / 2, 0, 0)
		b:lathe(V(0, 0, 0), { { 0, 1.3 }, { 0.75, 1.2 } }, 8, { col = rgb(150, 104, 64), topCol = rgb(176, 126, 80), straight = true })
		b:lathe(V(0, 0.72, 0), { { 0, 0.86 }, { 0.08, 0.84 } }, 8, { col = rgb(58, 36, 32), straight = true })
		b.cf = nil
		for i = 0, 6 do local a = i / 7 * math.pi * 2 b:leaf(V(0, 9.2, 0), V(math.cos(a), 0.12 + (i % 2) * 0.3, math.sin(a)), 3, 1.5, 0.9, rgb(84, 158, 74), rgb(126, 204, 94), 0.15) end
		for f = 0, 1 do
			local c = V(1.6 - f * 3.4, 9.1 - f * 3.4, -1.5 - f * 0.9)
			for k = 0, 4 do local q = k / 5 * math.pi * 2 b:leaf(c, V(math.cos(q), math.sin(q), -0.5), 1.1, 0.9, 0, f == 0 and rgb(240, 140, 170) or rgb(236, 230, 240), nil, 0.1) end
			b:blob(c + V(0, 0, -0.15), V(0.32, 0.32, 0.26), 0, 0, rgb(255, 210, 90))
		end
	end
	function D.hiveGlow(b) -- honeycomb windows, they shine while the hive is awake
		for i, q in ipairs({ { 0.95, 5.2, 0.8 }, { 1.35, 6.8, 0.62 }, { -0.95, 5.6, 0.72 }, { -1.3, 4.1, 0.6 }, { 2.4, 5.4, 0.8 }, { -2.5, 6.2, 0.75 }, { 3.14, 4.6, 0.7 }, { 0.1, 7.6, 0.5 } }) do
			b.cf = CFrame.new(0, q[2], 0) * A(0, q[1], 0) * CFrame.new(0, 0, q[2] > 7 and -2.35 or q[2] > 6 and -2.95 or -3.3) * A(-math.pi / 2, 0, 0)
			b:lathe(V(0, 0, 0), { { 0, q[3] }, { 0.42, q[3] * 0.82 } }, 6, { col = 0.92, topCol = 1, straight = true })
		end
	end
	function D.bee(b)
		b:blob(V(0, 0, 0), V(0.42, 0.4, 0.62), 0.02, 1, function(p) return math.floor((p.Z + 1) * 4.2) % 2 == 0 and rgb(255, 200, 60) or rgb(62, 44, 44) end)
		for s = -1, 1, 2 do b:leaf(V(0.1 * s, 0.3, 0), V(s, 0.75, 0.25), 0.95, 0.5, 0, rgb(232, 240, 250), nil, 0.05) end
	end

	-- creatures: every biome has its own. Front is -z, the origin is where the piece hangs on the body
	function D.mobEyes(b)
		for s = -1, 1, 2 do
			b:blob(V(0.44 * s, 0, 0), V(0.32, 0.42, 0.2), 0, 1, 1)
			b:blob(V(0.4 * s, -0.04, -0.15), V(0.17, 0.25, 0.1), 0, 0, rgb(34, 24, 36))
			b:box(CFrame.new(0.46 * s, 0.4, -0.12) * A(0, 0, 0.42 * s), V(0.72, 0.2, 0.2), rgb(52, 38, 50))
		end
	end
	function D.dandyHead(b) -- dandelion clock with a bandit mask
		b:blob(V(0, 0, -0.3), V(1.05, 0.98, 0.95), 0.02, 1, function(_, n) return K.shade(rgb(238, 226, 176), 0.9 + n.Y * 0.1) end)
		b:lathe(V(0, 0, -0.32), { { -0.14, 1.09 }, { 0.42, 1.04 } }, 12, { col = rgb(74, 62, 96), straight = true, top = false })
		for i = 1, 64 do
			local y = 1 - (i - 0.5) / 64 * 2
			local a, r = i * 2.39996, math.sqrt(1 - y * y)
			local d = V(math.cos(a) * r, y, math.sin(a) * r)
			if d.Z > -0.5 then
				local tip = d * (1.95 + (i % 3) * 0.12)
				b:leaf(d * 0.7, d, 1.3, 0.09, 0, rgb(214, 214, 190), nil, 0.3)
				local s = d:Cross(V(0.3, 1, 0.2)).Unit * 0.34
				local u = d:Cross(s).Unit * 0.34
				for k = 0, 2 do local q, w = k * 2.094, (k + 1) * 2.094 b:tri(tip, tip + d * 0.3 + s * math.cos(q) + u * math.sin(q), tip + d * 0.3 + s * math.cos(w) + u * math.sin(w), k == 0 and 0.92 or 1, d * 9) end
			end
		end
	end
	function D.dandyBody(b)
		b:blob(V(0, 0, 0), V(0.72, 0.9, 0.66), 0.04, 1, tone(rgb(122, 186, 88), -0.9, 0.9, 0.7))
		for i = 0, 5 do local a = i / 6 * math.pi * 2 b:leaf(V(0, -0.35, 0), V(math.cos(a), -0.2, math.sin(a)), 1.35, 0.62, 0.3, rgb(74, 140, 66), rgb(110, 180, 82), 0.12) end
		for s = -1, 1, 2 do b:leaf(V(0.5 * s, 0.3, 0), V(s, -0.35, -0.5), 1.25, 0.42, 0.1, rgb(84, 150, 70), rgb(120, 190, 88), 0.1) end
	end
	function D.dandySack(b)
		b:blob(V(0, 0, 0), V(0.95, 1, 0.85), 0.07, 1, tone(rgb(186, 138, 88), -1, 1, 0.72))
		b:lathe(V(0, 0.8, 0), { { 0, 0.42 }, { 0.22, 0.3 }, { 0.62, 0.56 } }, 7, { col = rgb(206, 160, 106), straight = true })
		b:blob(V(0, 0.05, 0.72), V(0.45, 0.45, 0.25), 0, 0, rgb(255, 206, 80))
	end
	function D.lurkCap(b)
		b:lathe(V(0, 0, 0), { { 0.3, 1.2, 0, rgb(196, 150, 186) }, { -0.3, 3.1, 0.05 }, { 1, 2.9, 0.04 }, { 2.3, 1.6, 0.05 } }, 10, { bottom = true, peak = 0.7, col = tone(rgb(168, 44, 104), -0.4, 2.8, 0.62) })
		for _, q in ipairs({ { 0.3, 2.75, -0.5, 0.62 }, { 1.9, 1.75, -0.9, 0.5 }, { -1.7, 1.8, -1, 0.56 }, { 0.5, 1.45, -2.45, 0.4 }, { -0.6, 1.9, 1.8, 0.55 }, { 2.3, 0.9, 1.2, 0.42 }, { -2.6, 0.7, 0.5, 0.42 } }) do b:blob(V(q[1], q[2], q[3]), V(q[4], q[4] * 0.45, q[4]), 0.05, 0, rgb(250, 232, 180)) end
	end
	function D.lurkBody(b)
		b:lathe(V(0, 0, 0), { { 0, 1.3, 0.05 }, { 1.1, 1.55, 0.04 }, { 2.4, 1.2, 0.04 }, { 3.1, 1.05, 0.03 } }, 9, { bottom = true, col = tone(rgb(226, 206, 214), 0, 3, 0.72) })
		b:box(CFrame.new(0, 1.05, -1.38), V(1.5, 0.62, 0.3), rgb(62, 26, 48))
		for i = -2, 2 do local up = i % 2 == 0 local y = up and 1.36 or 0.76 local d = up and -0.42 or 0.42 b:tri(V(i * 0.3 - 0.15, y, -1.56), V(i * 0.3 + 0.15, y, -1.56), V(i * 0.3, y + d, -1.56), 1, V(0, 1, 5)) end
		for i = 0, 5 do local a = i / 6 * math.pi * 2 + 0.5 b:leaf(V(0, 0.35, 0), V(math.cos(a), -0.12, math.sin(a)), 2.3, 0.7, 0.25, rgb(150, 122, 142), rgb(188, 160, 178), 0.25) end
	end
	function D.coneBody(b) -- a pine cone that curls up and rolls
		b:blob(V(0, 0, 0), V(1.45, 1.75, 1.45), 0, 1, rgb(82, 58, 54))
		for row = 0, 6 do
			local t = row / 6
			local y, r = -1.45 + t * 2.75, math.sin(math.clamp(0.16 + t * 0.78, 0, 1) * math.pi) * 1.4
			local n = row > 4 and 6 or 9
			for i = 0, n - 1 do
				local a = (i + (row % 2) * 0.5) / n * math.pi * 2
				local d = V(math.cos(a), 0, math.sin(a))
				b:leaf(V(d.X * r * 0.62, y, d.Z * r * 0.62), d + V(0, 0.75 + t * 0.5, 0), 1.35 - t * 0.35, 0.95 - t * 0.2, 0, rgb(146, 100, 72), rgb(214, 232, 246), 0.22)
			end
		end
		b:blob(V(0, 1.75, 0.1), V(0.85, 0.42, 0.85), 0.1, 1, rgb(236, 244, 252))
	end
	function D.snowball(b) b:blob(V(0, 0, 0), V(1, 1, 1), 0.07, 1, function(_, n) return K.shade(rgb(228, 240, 252), 0.9 + n.Y * 0.1) end) end
	function D.snapJaw(b) -- one half of a flytrap: hinge at the origin, opens along -z, bowl side up
		local function p(u, v, lift) local w = 1.75 * math.sin(math.clamp(0.14 + v * 0.8, 0, 1) * math.pi) ^ 0.7 return V(u * w, u * u * 0.75 - math.sin(v * math.pi) * 0.55 + v * 0.35 + lift, -v * 3.5) end
		for i = 0, 3 do for k = 0, 4 do
			local u0, u1, v0, v1 = i / 2 - 1, (i + 1) / 2 - 1, k / 5, (k + 1) / 5
			b:quad(p(u0, v0, 0), p(u1, v0, 0), p(u1, v1, 0), p(u0, v1, 0), (i + k) % 2 == 0 and rgb(214, 70, 96) or rgb(232, 96, 116), V(0, -20, -1.7))
			b:quad(p(u0, v0, -0.22), p(u1, v0, -0.22), p(u1, v1, -0.22), p(u0, v1, -0.22), k > 3 and rgb(214, 186, 96) or rgb(150, 170, 80), V(0, 20, -1.7))
		end end
		for s = -1, 1, 2 do for k = 1, 5 do b:leaf(p(s, k / 5.4, -0.1), V(s * 0.35, 1, -0.1), 0.95, 0.34, 0, rgb(250, 240, 206), nil, 0.3) end end
		for i = -1, 1 do b:leaf(p(i * 0.6, 1, -0.1), V(i * 0.2, 1, -0.35), 1, 0.34, 0, rgb(250, 240, 206), nil, 0.3) end
	end
	function D.snapStalk(b)
		b:lathe(V(0, 0, 0), { { 0, 0.72, 0.03 }, { 0.8, 0.92, 0.03 }, { 1.7, 0.66, 0.03 } }, 8, { col = tone(rgb(158, 172, 84), 0, 1.7, 0.74), bottom = true })
		for i = 0, 4 do local a = i / 5 * math.pi * 2 b:leaf(V(math.cos(a) * 0.7, 0.8, math.sin(a) * 0.7), V(math.cos(a), 0.6, math.sin(a)), 0.75, 0.32, 0, rgb(206, 178, 92), nil, 0.3) end
	end
	function D.duneMound(b) b:lathe(V(0, 0, 0), { { -0.6, 3.6, 0.12 }, { 0.45, 2.5, 0.12 }, { 1.05, 1.3, 0.12 } }, 11, { col = grad(-0.4, 1.1, 0.8, 1), peak = 0.25 }) end
	function D.bogBody(b)
		b:blob(V(0, 0, 0), V(2.25, 1.55, 2), 0.05, 1, function(p, n) return K.shade(p.Y < -0.35 and rgb(196, 214, 140) or rgb(70, 146, 108), 0.86 + n.Y * 0.14) end, -0.72)
		b:box(CFrame.new(0, -0.05, -1.78) * A(0.08, 0, 0), V(2.5, 0.62, 0.55), rgb(66, 28, 46))
		for i = -3, 3 do local up = i % 2 == 0 local y = up and 0.28 or -0.38 b:tri(V(i * 0.34 - 0.17, y, -2.08), V(i * 0.34 + 0.17, y, -2.08), V(i * 0.34, y + (up and -0.42 or 0.42), -2.1), 1, V(0, 0, 5)) end
		for s = -1, 1, 2 do for z = -1, 1, 2 do b:blob(V(1.75 * s, -1, 0.95 * z), V(0.62, 0.45, 0.72), 0.05, 0, rgb(58, 122, 92)) end end
	end
	function D.bogStalk(b) b:lathe(V(0, 0, 0), { { 0, 0.2 }, { 1.3, 0.15, 0, nil, 0, -0.35 }, { 2.2, 0.12, 0, nil, 0, -1.2 }, { 2.35, 0.1, 0, nil, 0, -2.1 } }, 5, { col = rgb(96, 168, 96), straight = true }) end
	function D.fuseBody(b) -- a coal bulb with embers in the cracks
		b:lathe(V(0, 0, 0), { { -1.15, 0.6 }, { -0.65, 1.3, 0.03 }, { 0.25, 1.5, 0.03 }, { 0.95, 0.95, 0.03 }, { 1.4, 0.35 } }, 9, { bottom = true, peak = 0.25, col = function(_, n) return b.rng:NextNumber() < 0.24 and rgb(255, 138, 48) or K.shade(rgb(78, 62, 74), 0.85 + n.Y * 0.15) end })
	end
	function D.fuseWick(b)
		for i = 0, 3 do local a = i / 4 * math.pi * 2 b:leaf(V(0, 0, 0), V(math.cos(a) * 0.5, 1, math.sin(a) * 0.5), 1.3 + (i % 2) * 0.5, 0.62, 0, i % 2 == 0 and rgb(255, 176, 60) or rgb(255, 120, 44), rgb(255, 226, 120), 0.2) end
	end

	-- water: one wide faceted sheet that can be raised as a whole
	function D.waterSheet(b)
		local X, Z, C = 324, 184, 13.5
		local nx, nz = math.floor(2 * X / C), math.floor(2 * Z / C)
		local P = {}
		for i = 0, nx do P[i] = {} for k = 0, nz do
			local e = i > 0 and i < nx and k > 0 and k < nz
			P[i][k] = V(-X + i * 2 * X / nx + (e and (b.rng:NextNumber() - 0.5) * 7 or 0), (b.rng:NextNumber() - 0.5) * 0.34, -Z + k * 2 * Z / nz + (e and (b.rng:NextNumber() - 0.5) * 7 or 0))
		end end
		local function c() return rgb(62, 142, 186):Lerp(rgb(112, 186, 212), b.rng:NextNumber() ^ 2) end
		for i = 0, nx - 1 do for k = 0, nz - 1 do b:tri(P[i][k], P[i + 1][k], P[i + 1][k + 1], c(), V(0, -99, 0)) b:tri(P[i][k], P[i + 1][k + 1], P[i][k + 1], c(), V(0, -99, 0)) end end
	end
	function D.fallSheet(b)
		for i = -4, 3 do for k = 0, 7 do
			local function p(u, v) return V(u * 3, v * 4 + math.sin(u * 2.1) * 0.4, math.sin(u * 1.3 + v) * 0.7 + v * 0.35) end
			local c = (i + k) % 3 == 0 and rgb(236, 244, 248) or rgb(196, 222, 236)
			b:quad(p(i, k), p(i + 1, k), p(i + 1, k + 1), p(i, k + 1), c, V(0, 14, -99))
		end end
	end
	function D.lavaPool(b)
		local n = 14
		local function p(i, r) local a = i / n * math.pi * 2 return V(math.cos(a), 0, math.sin(a)) * r * (1 + 0.09 * math.sin(i * 2.6)) end
		for i = 0, n - 1 do
			b:tri(V(0, 0.25, 0), p(i, 4) + V(0, 0.18, 0), p(i + 1, 4) + V(0, 0.18, 0), i % 2 == 0 and rgb(255, 196, 72) or rgb(255, 170, 56), V(0, -9, 0))
			b:quad(p(i, 4) + V(0, 0.18, 0), p(i + 1, 4) + V(0, 0.18, 0), p(i + 1, 8), p(i, 8), i % 3 == 0 and rgb(255, 120, 40) or rgb(240, 92, 34), V(0, -9, 0))
		end
	end

	-- mosaic floors: a polar grid coloured like a flower
	local function mosaic(R, inner, colours)
		return function(b)
			local N = 48
			local rs = { 0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.78, 0.86, 0.93, 1 }
			local function pt(i, r) local a = i / N * math.pi * 2 return V(math.cos(a) * r * R, 0, math.sin(a) * r * R) end
			for j = 1, #rs - 1 do
				for i = 0, N - 1 do
					local m = (rs[j] + rs[j + 1]) / 2
					local s = ((i + 0.5) / N * 8) % 1 - 0.5
					local w = 0.5 * math.sin(math.clamp((m - 0.24) / 0.52, 0, 1) * math.pi) ^ 0.7
					local col
					if m < inner then col = colours[5] elseif m > 0.78 and m < 0.86 then col = colours[4]
					elseif math.abs(s) < w then col = math.abs(s) < w * 0.45 and colours[3] or colours[2]
					else col = (i // 3 + j) % 2 == 0 and colours[1] or K.shade(colours[1], 0.93) end
					local a, c, d, e = pt(i, rs[j]), pt(i + 1, rs[j]), pt(i + 1, rs[j + 1]), pt(i, rs[j + 1])
					b:quad(a, c, d, e, col, V(0, -20, 0))
				end
			end
			for i = 0, N - 1 do b:quad(pt(i, 1), pt(i + 1, 1), pt(i + 1, 1) * 1.015 - V(0, 3, 0), pt(i, 1) * 1.015 - V(0, 3, 0), K.shade(colours[1], 0.72), V(0, -1, 0)) end
		end
	end
	D.floorHeart = mosaic(43, 0.24, { rgb(226, 218, 202), rgb(232, 148, 158), rgb(250, 190, 190), rgb(150, 186, 132), rgb(120, 172, 104) })
	D.floorForge = mosaic(30, 0.14, { rgb(92, 80, 98), rgb(196, 72, 48), rgb(255, 138, 58), rgb(58, 48, 66), rgb(255, 176, 72) })
	D.floorHome = mosaic(15, 0.14, { rgb(230, 222, 206), rgb(250, 196, 84), rgb(255, 222, 132), rgb(162, 200, 140), rgb(130, 190, 112) })
	D.floorFrost = mosaic(30, 0.14, { rgb(196, 218, 238), rgb(112, 178, 232), rgb(164, 214, 250), rgb(238, 246, 255), rgb(140, 200, 246) })
	return D
end
