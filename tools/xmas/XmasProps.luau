-- XmasProps: the shapes of the Christmas skins (Vine Plant and Coconut Palm). Built with the map's MeshKit like the other plants' props.
-- Every piece that stands in for an ordinary one has the same origin, size and direction, so the abilities can simply swap the names (V.Look.Christmas).
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local sin, cos, pi = math.sin, math.cos, math.pi
	local O = V(0, 0, 0)
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local function grey(v) return Color3.new(v, v, v) end
	local RED, RED2, WHITE, WHITE2 = rgb(226, 36, 50), rgb(176, 18, 40), rgb(255, 252, 246), rgb(222, 228, 240)
	local SNOW, SNOW2 = rgb(255, 255, 255), rgb(206, 226, 246)
	local GOLD, GOLD2 = rgb(255, 214, 82), rgb(222, 150, 34)
	local FIR, FIR2, FIR3 = rgb(24, 96, 58), rgb(44, 142, 74), rgb(92, 184, 96)
	local INK = rgb(30, 26, 34)
	local function lit(a, b) return function(_, n) return mix(b, a, 0.5 + 0.4 * n.X + 0.25 * n.Y) end end
	local function snowy(_, n) return mix(SNOW2, SNOW, 0.45 + n.Y * 0.6 + n.X * 0.2) end
	local function ring(y, r, n, turn) local t = {} for i = 1, n do local a = i / n * 2 * pi + (turn or 0) t[i] = V(cos(a) * r, y, sin(a) * r) end return t end
	local function band(b, lo, up, col, core) for i = 1, #lo do local j = i % #lo + 1 b:quad(lo[i], lo[j], up[j], up[i], type(col) == "table" and col[i % #col + 1] or col, core) end end
	local function tube(b, pts, r, n, col) -- r(k), col(i, k): around and along
		local rings = {}
		for i, p in ipairs(pts) do
			local d = ((pts[i + 1] or p) - (pts[i - 1] or p)).Unit
			local s = d:Cross(math.abs(d.Z) > 0.92 and V(0, 1, 0) or V(0, 0, 1)).Unit
			local u = s:Cross(d)
			rings[i] = {}
			for k = 1, n do local a = (k / n + (i - 1) * 0.5 / n) * 2 * pi rings[i][k] = p + (s * cos(a) + u * sin(a)) * r((i - 1) / (#pts - 1)) end
		end
		for i = 1, #pts - 1 do
			local mid = (pts[i] + pts[i + 1]) / 2
			for k = 1, n do local j = k % n + 1 b:quad(rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k], col(k, (i - 0.5) / (#pts - 1)), mid) end
		end
		local a, z = rings[1], rings[#pts]
		for k = 1, n do local j = k % n + 1 b:tri(a[k], a[j], pts[1], col(k, 0), pts[2]) b:tri(z[k], z[j], pts[#pts], col(k, 1), pts[#pts - 1]) end
	end
	local function curve(p0, p1, p2, n) local t = {} for i = 0, n do local k = i / n t[i + 1] = p0:Lerp(p1, k):Lerp(p1:Lerp(p2, k), k) end return t end
	local function candy(k) return (k - 1) % 4 < 2 and RED or WHITE end
	local function star(b, c, r, thick, n, inner, up, flat) -- a fat star in the XY plane
		n = n or 5
		local t = {}
		for i = 0, n * 2 - 1 do
			local a = i / (n * 2) * 2 * pi + pi / 2
			local q = i % 2 == 0 and r or r * (inner or 0.45)
			t[i] = c + V(cos(a) * q, sin(a) * q, 0)
		end
		for i = 0, n * 2 - 1 do
			local p, q = t[i], t[(i + 1) % (n * 2)]
			for s = -1, 1, 2 do b:tri(p, q, c + V(0, 0, s * thick), (i + (s > 0 and 1 or 0)) % 2 == 0 and (up or GOLD) or (flat or GOLD2), c) end
		end
	end

	-------------------------------------------------------- vines
	-- one link of candy cane, 1 long and 1 thick. Its stripes make exactly half a turn, so a chain of them has one endless stripe
	D.xmCane = { 11, function(b)
		b.jit = 0.015
		local n, rows = 8, 3
		for r = 0, rows - 1 do
			local lo, up = ring(r / rows - (r == 0 and 0.03 or 0), 0.97, n, r / rows * pi), ring((r + 1) / rows + (r == rows - 1 and 0.03 or 0), 0.97, n, (r + 1) / rows * pi)
			for i = 1, n do
				local j = i % n + 1
				local red = (i - 1) % 4 < 2
				local a, c = (i + 0.5) / n * 2 * pi + r / rows * pi, red and RED or WHITE
				b:quad(lo[i], lo[j], up[j], up[i], mix(c, red and RED2 or WHITE2, 0.45 - cos(a) * 0.45), V(0, (r + 0.5) / rows, 0))
			end
		end
		for s = 0, 1 do local e = ring(s == 0 and -0.03 or 1.03, 0.97, n, s * pi) for i = 1, n do b:tri(e[i], e[i % n + 1], V(0, s == 0 and -0.24 or 1.24, 0), candy(i), V(0, 0.5, 0)) end end
	end }
	-- the round end of a candy cane
	D.xmTip = { 12, function(b)
		b.jit = 0.015
		local n = 8
		local a, c = ring(-0.1, 0.96, n), ring(0.35, 0.86, n, pi * 0.2)
		local d = ring(0.68, 0.5, n, pi * 0.35)
		for i = 1, n do
			local j = i % n + 1
			b:quad(a[i], a[j], c[j], c[i], candy(i), O) b:quad(c[i], c[j], d[j], d[i], candy(i), O) b:tri(d[i], d[j], V(0, 0.82, 0), candy(i), O)
		end
	end }
	-- one link of fir garland, 1 long, about 1 thick: a skirt of needles with snow on some of them
	D.xmFir = { 13, function(b)
		b.jit = 0.06
		for t = 0, 1 do
			local n, y = 7, t * 0.5
			for i = 1, n do
				local a, w = (i + t * 0.5) / n * 2 * pi, 0.62 * pi / n
				local function at(q, r, h) return V(cos(q) * r, h, sin(q) * r) end
				local len = 1.06 + (i * 3 + t) % 3 * 0.14
				local p1, p2, top, tip = at(a - w * 1.5, 0.52, y + 0.12), at(a + w * 1.5, 0.52, y + 0.12), at(a, 0.42, y + 0.72), at(a, len, y - 0.12)
				local white = (i + t * 2) % 3 == 0
				b:tri(p1, top, tip, white and SNOW or mix(FIR2, FIR3, i % 2 * 0.6), V(0, y, 0)) b:tri(top, p2, tip, white and SNOW2 or FIR2, V(0, y, 0)) b:tri(p1, p2, tip, FIR, V(0, 3, 0))
			end
		end
		b:lathe(O, { { -0.1, 0.42 }, { 0.5, 0.5 }, { 1.1, 0.42 } }, 6, { straight = true, col = lit(FIR2, FIR) })
	end }
	-- holly: 1 long, the upper side looks at -Z
	D.xmHolly = { 14, function(b)
		local prof = { { 0, 0.04 }, { 0.14, 0.3 }, { 0.3, 0.2 }, { 0.46, 0.42 }, { 0.62, 0.22 }, { 0.78, 0.3 }, { 1.04, 0 } }
		for i = 1, #prof - 1 do
			local a, c = prof[i], prof[i + 1]
			local function at(p, s) return V(s * p[2], p[1], (s == 0 and 0.12 or -0.06) * sin(pi * math.min(p[1] + 0.05, 1)) + p[1] * p[1] * 0.2) end
			b:quad(at(a, 0), at(a, 1), at(c, 1), at(c, 0), grey(i % 2 == 0 and 1 or 0.92))
			b:quad(at(a, 0), at(a, -1), at(c, -1), at(c, 0), grey(i % 2 == 0 and 0.74 or 0.68))
		end
	end }
	-- a fairy light: socket and bulb, along +Y. White, so it takes any colour
	D.xmBulb = { 15, function(b)
		b.jit = 0
		b:lathe(V(0, 0.42, 0), { { -0.32, 0.18 }, { -0.1, 0.4 }, { 0.2, 0.36 }, { 0.62, 0.06 } }, 6, { bottom = true, col = function(_, n) return grey(0.86 + 0.14 * n.X) end })
	end }
	-- baubles hanging out along +Y: 1 across, with a shine and a golden cap. Red, gold, blue, green
	for k, c in ipairs({ rgb(236, 44, 58), rgb(255, 202, 62), rgb(66, 150, 244), rgb(52, 176, 92) }) do
		D["xmBauble" .. k] = { 16, function(b)
			b.jit = 0.02
			b:blob(V(0, 0.62, 0), V(0.5, 0.5, 0.5), 0, 1, function(_, n) local s = n:Dot(V(0.45, 0.35, -0.82)) return s > 0.86 and mix(c, WHITE, 0.75) or mix(mix(c, rgb(30, 8, 40), 0.3), c, 0.5 + s * 0.7) end)
			b:lathe(O, { { -0.02, 0.13 }, { 0.16, 0.16 } }, 6, { bottom = true, col = k == 2 and WHITE or GOLD })
		end }
	end
	-- a poinsettia petal, hinge at the origin, the inside looks at -Z (red, or green for the lower ring through the part's colour)
	D.xmPetal = { 17, function(b)
		local prof = { { 0, 0.05, 0 }, { 0.2, 0.2, 0.09 }, { 0.42, 0.38, 0.16 }, { 0.6, 0.27, 0.14 }, { 1.08, 0, -0.06 } }
		for i = 1, #prof - 1 do
			local a, c = prof[i], prof[i + 1]
			local function at(p, s) return V(s * p[2], p[1], p[3] - math.abs(s) * p[2] * 0.35) end
			b:quad(at(a, 0), at(a, 1), at(c, 1), at(c, 0), grey(0.9 + i * 0.025)) b:quad(at(a, 0), at(a, -1), at(c, -1), at(c, 0), grey(0.7 + i * 0.03))
		end
	end }
	-- a small open poinsettia looking up, with golden pearls
	D.xmFlower = { 18, function(b)
		for r = 0, 1 do
			for i = 0, 4 do
				local M = CFrame.Angles(0, (i + r * 0.5) / 5 * 2 * pi, 0)
				local s, y = r == 0 and 1 or 0.72, r * 0.1
				local function p(x, h, z) return M * V(x * s, h * s + y, z * s) end
				local c, d = r == 0 and rgb(204, 22, 44) or rgb(244, 58, 66), r == 0 and rgb(160, 14, 38) or rgb(214, 34, 52)
				b:quad(p(0, 0.05, 0), p(0.26, 0.2, -0.42), p(0, 0.24, -0.98), p(0, 0.12, -0.42), c) b:quad(p(0, 0.05, 0), p(-0.26, 0.2, -0.42), p(0, 0.24, -0.98), p(0, 0.12, -0.42), d)
			end
		end
		for i = 0, 3 do local a = i * 1.571 b:blob(V(cos(a) * 0.1, 0.26, sin(a) * 0.1), V(0.09, 0.09, 0.09), 0, 0, i % 2 == 0 and GOLD or GOLD2) end
	end }
	-- the star on the tree, standing up, centre 0.6 above the origin
	D.xmStar = { 19, function(b) b.jit = 0.02 star(b, V(0, 0.62, 0), 0.72, 0.24) b:lathe(O, { { -0.2, 0.12 }, { 0.22, 0.16 } }, 5, { bottom = true, col = GOLD2 }) end }
	-- one hook of the grapple: a candy cane that bends towards +X
	D.xmHook = { 20, function(b)
		b.jit = 0.015
		tube(b, curve(V(0, -0.1, 0), V(-0.85, 1.05, 0), V(0.62, 1.9, 0), 9), function(k) return 0.24 - 0.05 * k end, 8, function(i) return candy(i) end)
	end }
	-- the golden bell behind the hooks, opening looks forward (+Y)
	D.xmBell = { 21, function(b)
		b.jit = 0.03
		b:lathe(O, { { -0.8, 0.12 }, { -0.62, 0.34 }, { -0.2, 0.46 }, { 0.25, 0.56 }, { 0.42, 0.74 }, { 0.54, 0.74 } }, 9, { straight = true, bottom = true, top = false, col = lit(GOLD, GOLD2) })
		band(b, ring(0.54, 0.74, 9), ring(0.2, 0.42, 9), GOLD2, V(0, 5, 0))
		b:blob(V(0, 0.52, 0), V(0.22, 0.22, 0.22), 0, 0, RED)
	end }
	-- snow pushed aside, radius 1
	D.xmMound = { 22, function(b)
		b:lathe(O, { { -0.2, 1.08, 0.08 }, { 0.12, 0.96, 0.1 }, { 0.36, 0.62, 0.12 }, { 0.46, 0.24, 0.1 } }, 10, { peak = 0.03, col = snowy })
		for i = 0, 5 do local a = i * 1.05 + 0.4 b:blob(V(cos(a) * 0.95, 0.04, sin(a) * 0.95), V(0.24, 0.2, 0.24) * (0.8 + i % 3 * 0.25), 0.12, 0, snowy) end
	end }
	-- a clump of snow, about 1 across
	D.xmSnow = { 23, function(b) b:blob(O, V(0.46, 0.4, 0.46), 0.18, 1, snowy) end }
	-- a snowflake lying in the XY plane, 1 across
	D.xmFlake = { 24, function(b)
		b.jit = 0
		for i = 0, 5 do
			local M = CFrame.Angles(0, 0, i / 6 * 2 * pi)
			b:box(M * CFrame.new(0, 0.25, 0), V(0.075, 0.5, 0.07), SNOW, 0.8)
			for s = -1, 1, 2 do b:box(M * CFrame.new(s * 0.075, 0.33, 0) * CFrame.Angles(0, 0, -s * 0.85), V(0.055, 0.2, 0.06), SNOW2, 0.8) end
		end
	end }
	-- a big ribbon bow: sits on the origin, 1 wide each side, looks at -Z
	D.xmBow = { 25, function(b)
		for s = -1, 1, 2 do
			local function p(x, y, z) return V(s * x, y, z) end
			local knot, lo, hi, mid = p(0.08, 0.16, 0), p(0.98, 0.08, 0), p(0.86, 0.78, 0), p(1.08, 0.44, 0)
			local core = p(0.55, 0.4, 0)
			for z = -1, 1, 2 do -- a puffed loop
				local belly = p(0.62, 0.42, z * 0.3)
				local c1, c2 = z < 0 and RED or RED2, z < 0 and rgb(250, 84, 90) or RED2
				b:tri(knot, hi, belly, c2, core) b:tri(knot, lo, belly, RED2, core) b:tri(hi, mid, belly, c1, core) b:tri(mid, lo, belly, c1, core)
			end
			b:quad(p(0.02, 0.12, -0.03), p(0.24, 0.1, -0.03), p(0.86, -0.7, -0.12), p(0.42, -0.92, -0.12), s > 0 and RED or RED2)
			b:tri(p(0.86, -0.7, -0.12), p(0.42, -0.92, -0.12), p(0.56, -0.62, -0.13), RED2)
		end
		b:blob(V(0, 0.16, -0.06), V(0.24, 0.24, 0.24), 0.05, 1, lit(GOLD, GOLD2))
	end }

	-------------------------------------------------------- coconut
	-- half a big bauble, radius 0.5: the round end looks down (-Y) and wears a golden star, a fluffy white rim, hollow inside. Fits ccShell
	D.xmShell = { 26, function(b)
		b.jit = 0.02
		b:lathe(O, { { -0.5, 0.1 }, { -0.44, 0.27 }, { -0.28, 0.42 }, { -0.05, 0.49 } }, 10, { straight = true, bottom = true, top = false, col = function(_, n) return mix(RED2, rgb(246, 58, 66), 0.4 + n.X * 0.4 - n.Z * 0.2) end })
		for i = 1, 10 do local a = i / 10 * 2 * pi b:blob(V(cos(a) * 0.485, 0.02, sin(a) * 0.485), V(0.125, 0.115, 0.125), 0.12, 0, snowy) end
		local i1, i2 = ring(0.05, 0.42, 10), ring(-0.2, 0.3, 10)
		band(b, i1, i2, rgb(240, 214, 214), V(0, 5, 0))
		for i = 1, 10 do b:tri(i2[i], i2[i % 10 + 1], V(0, -0.28, 0), rgb(255, 236, 232), V(0, -5, 0)) end
		b.cf = CFrame.new(0, -0.475, 0) * CFrame.Angles(pi / 2, 0, 0)
		star(b, O, 0.25, 0.09)
		b.cf = nil
		for i = 0, 4 do local a = i / 5 * 2 * pi + 0.3 b:blob(V(cos(a) * 0.41, -0.29, sin(a) * 0.41), V(0.05, 0.05, 0.05), 0, 0, i % 2 == 0 and WHITE or GOLD) end
	end }
	-- half a snowball of the snowman, the same way round. The front one has the face: eyes and carrot; +X is up when it is shut
	local function snowHalf(b)
		b:lathe(O, { { -0.5, 0.1 }, { -0.44, 0.27, 0.03 }, { -0.28, 0.42, 0.03 }, { -0.06, 0.5, 0.02 }, { 0.06, 0.505 } }, 10, { straight = true, bottom = true, top = false, col = function(_, n) return mix(rgb(196, 218, 242), SNOW, 0.55 + n.X * 0.3 + n.Z * 0.3) end })
		local o, i2 = ring(0.06, 0.505, 10), ring(-0.2, 0.3, 10)
		band(b, o, i2, SNOW2, V(0, 5, 0))
		for i = 1, 10 do b:tri(i2[i], i2[i % 10 + 1], V(0, -0.26, 0), SNOW, V(0, -5, 0)) end
	end
	D.xmFace = { 27, function(b) -- up is -Z here (the shield turns it by a quarter so the round end looks forward)
		b.jit = 0.02
		snowHalf(b)
		for s = -1, 1, 2 do
			b:blob(V(s * 0.16, -0.44, -0.13), V(0.062, 0.05, 0.075), 0, 1, INK)
			b:blob(V(s * 0.16 + 0.02, -0.485, -0.155), V(0.02, 0.012, 0.02), 0, 0, WHITE)
			b:blob(V(s * 0.28, -0.4, 0.06), V(0.07, 0.03, 0.05), 0, 0, rgb(255, 168, 178))
		end
		b:lathe(O, { { 0, 0 } , { 0, 0 } }, 3, { top = false })
		tube(b, { V(0, -0.44, 0), V(0.01, -0.62, 0.01), V(0.03, -0.86, 0.03) }, function(k) return 0.075 * (1 - k) + 0.008 end, 6, function(i) return i % 2 == 0 and rgb(255, 140, 38) or rgb(232, 108, 24) end)
		for i = -2, 2 do b:blob(V(i * 0.085, -0.435 + math.abs(i) * 0.012, 0.19 - math.abs(i) * 0.035), V(0.03, 0.026, 0.03), 0, 0, INK) end
	end }
	D.xmBall = { 28, function(b) b.jit = 0.02 snowHalf(b) end }
	-- a Santa hat: opening at the origin, 1 across, the tip falls towards +X
	D.xmHat = { 29, function(b)
		b.jit = 0.03
		local prof = { { 0.05, 0.47, 0 }, { 0.3, 0.42, 0.01 }, { 0.58, 0.3, 0.07 }, { 0.78, 0.2, 0.2 }, { 0.84, 0.12, 0.4 }, { 0.72, 0.07, 0.58 } }
		local rings = {}
		for i, p in ipairs(prof) do
			local lean = i >= 4 and (i - 3) * 0.5 or 0
			rings[i] = {}
			for k = 1, 9 do local a = k / 9 * 2 * pi rings[i][k] = V(p[3], p[1], 0) + CFrame.Angles(0, 0, -lean) * V(cos(a) * p[2], 0, sin(a) * p[2]) end
		end
		for i = 1, #prof - 1 do local mid = V((prof[i][3] + prof[i + 1][3]) / 2, (prof[i][1] + prof[i + 1][1]) / 2, 0) for k = 1, 9 do local j = k % 9 + 1 b:quad(rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k], lit(RED, RED2), mid) end end
		for i = 1, 9 do local a = i / 9 * 2 * pi b:blob(V(cos(a) * 0.46, 0.05, sin(a) * 0.46), V(0.16, 0.12, 0.16), 0.1, 0, snowy) end
		b:blob(V(0.63, 0.63, 0), V(0.15, 0.15, 0.15), 0.12, 1, snowy)
	end }
	-- a frond like ccFrond (1 long, bows towards +Z) made of fir twigs with a strip of snow on top
	D.xmFrond = { 30, function(b)
		b.jit = 0.05
		local function rib(k) return V(0, sin(k * 1.35) / 1.35 * 1.02, (1 - cos(k * 1.35)) * 0.62) end
		local n = 7
		for i = 0, n - 1 do
			local k0, k1 = i / n, (i + 1) / n
			local a, c = rib(k0), rib(k1)
			local w = 0.27 * sin(pi * (0.16 + 0.8 * (k0 + k1) / 2)) + 0.03
			for _, s in ipairs({ 1, -1 }) do b:tri(a, c, rib(math.min(1, k1 + 0.13)) + V(s * w, 0, w * 0.42), mix(s > 0 and FIR3 or FIR2, FIR, i % 2 * 0.35)) end
			local up = V(0, 0.012, -0.03)
			local r0, r1 = V(0.075 * (1 - k0 * 0.6), 0, 0), V(0.075 * (1 - k1 * 0.6), 0, 0)
			b:quad(a - r0, a + up, c + up, c - r1, SNOW) b:quad(a + r0, a + up, c + up, c + r1, SNOW2)
		end
		b:tri(rib(0.86) - V(0.05, 0, 0), rib(0.86) + V(0.05, 0, 0), rib(1.1), SNOW)
	end }
	-- a splinter of a glass bauble / a striped sweet
	D.xmShard = { 31, function(b) b:quad(V(-0.45, 0, -0.3), V(0.35, 0.08, -0.42), V(0.5, 0, 0.32), V(-0.2, 0.1, 0.4), rgb(240, 52, 62)) b:quad(V(-0.45, -0.06, -0.3), V(0.35, 0.02, -0.42), V(0.5, -0.06, 0.32), V(-0.2, 0.04, 0.4), rgb(255, 220, 220)) b:quad(V(-0.45, 0, -0.3), V(-0.45, -0.06, -0.3), V(0.35, 0.02, -0.42), V(0.35, 0.08, -0.42), WHITE) end }
	D.xmSweet = { 32, function(b) -- a round peppermint
		b.jit = 0.02
		local n = 10
		local mid = ring(0, 0.5, n)
		for u = -1, 1, 2 do
			local r1 = ring(u * 0.13, 0.4, n, 0.12)
			for i = 1, n do local j = i % n + 1 local c = i % 2 == 0 and RED or WHITE b:quad(mid[i], mid[j], r1[j], r1[i], c, O) b:tri(r1[i], r1[j], V(0, u * 0.17, 0), c, O) end
		end
	end }
	-- presents, 1 across, with a ribbon and a bow
	for k, c in ipairs({ { rgb(222, 40, 54), rgb(255, 214, 82) }, { rgb(36, 150, 84), rgb(255, 250, 244) }, { rgb(70, 140, 236), rgb(255, 246, 250) } }) do
		D["xmGift" .. k] = { 33 + k, function(b)
			b.jit = 0.03
			local dark, tie, tie2 = mix(c[1], rgb(20, 10, 40), 0.28), c[2], mix(c[2], rgb(120, 60, 20), 0.22)
			b:box(CFrame.new(0, -0.1, 0), V(0.86, 0.72, 0.86), function(_, n) return mix(dark, c[1], 0.5 + n.X * 0.4 + n.Y * 0.4) end, 1.02)
			b:box(CFrame.new(0, 0.32, 0), V(0.98, 0.2, 0.98), function(_, n) return mix(dark, mix(c[1], WHITE, 0.12), 0.5 + n.X * 0.4 + n.Y * 0.5) end, 0.98)
			b:box(CFrame.new(0, -0.01, 0), V(0.22, 0.92, 1.02), function(_, n) return n.Y > 0.5 and tie or tie2 end)
			b:box(CFrame.new(0, -0.01, 0), V(1.02, 0.92, 0.22), function(_, n) return n.Y > 0.5 and tie or tie2 end)
			for s = -1, 1, 2 do local a, p, q, m = V(0, 0.44, 0), V(s * 0.38, 0.72, -0.14), V(s * 0.38, 0.66, 0.16), V(s * 0.3, 0.5, 0) b:tri(a, p, q, tie, V(s * 0.3, 0, 0)) b:tri(a, p, m, tie2, V(s * 0.3, 0.6, 0.3)) b:tri(a, q, m, tie2, V(s * 0.3, 0.6, -0.3)) b:tri(p, q, m, tie2, O) end
			b:blob(V(0, 0.5, 0), V(0.1, 0.09, 0.1), 0, 0, tie)
		end }
	end
	-- the cannon: a fat candy cane with golden hoops, a snowy muzzle and the same surprised eyes. Fits ccBarrel
	D.xmBarrel = { 40, function(b)
		b.jit = 0.02
		local n = 12
		local prof = { { -0.05, 0.11, 0 }, { 0, 0.16, 0.2 }, { 0.03, 0.245, 0.3 }, { 0.14, 0.262, 0.6 }, { 0.32, 0.25, 1.1 }, { 0.5, 0.238, 1.6 }, { 0.68, 0.225, 2.1 }, { 0.86, 0.215, 2.6 } }
		for k = 1, #prof - 1 do
			local p, q = prof[k], prof[k + 1]
			local lo, up, mid = ring(p[1], p[2], n, p[3] * 0.7), ring(q[1], q[2], n, q[3] * 0.7), V(0, (p[1] + q[1]) / 2, 0)
			for i = 1, n do local j = i % n + 1 local red = (i - 1) % 4 < 2 b:quad(lo[i], lo[j], up[j], up[i], k <= 2 and (i % 2 == 0 and GOLD or GOLD2) or red and mix(RED, RED2, i / n * 0.6) or mix(WHITE, WHITE2, i / n * 0.8), mid) end
		end
		b:blob(V(0, -0.1, 0), V(0.08, 0.08, 0.08), 0, 1, lit(GOLD, GOLD2))
		for i = 1, 10 do local a = i / 10 * 2 * pi b:blob(V(cos(a) * 0.235, 0.93, sin(a) * 0.235), V(0.1, 0.095, 0.1), 0.12, 0, snowy) end
		local i1, i2 = ring(0.96, 0.2, n), ring(0.45, 0.18, n)
		band(b, i1, i2, rgb(120, 20, 40), V(0, 5, 0))
		band(b, ring(0.86, 0.215, n), i1, WHITE, V(0, -5, 0))
		for i = 1, n do b:tri(i2[i], i2[i % n + 1], V(0, 0.45, 0), INK, V(0, -5, 0)) end
		for _, y in ipairs({ 0.17, 0.52 }) do
			local lo, mid, up = ring(y, 0.25, n), ring(y + 0.035, 0.29, n), ring(y + 0.07, 0.25, n)
			band(b, lo, mid, { GOLD, GOLD2 }, V(0, y + 0.035, 0)) band(b, mid, up, { GOLD, GOLD2 }, V(0, y + 0.035, 0))
		end
		for s = -1, 1, 2 do
			local e = V(s * 0.095, 0.72, -0.225)
			b:blob(e, V(0.078, 0.095, 0.045), 0, 1, SNOW) b:blob(e + V(-s * 0.012, 0.018, -0.035), V(0.036, 0.046, 0.022), 0, 1, INK)
			b:box(CFrame.new(e + V(s * 0.005, -0.115, -0.02)) * CFrame.Angles(0, 0, s * 0.35), V(0.13, 0.03, 0.05), RED2, 0.9)
		end
		b:blob(V(0, 0.8, -0.25), V(0.045, 0.045, 0.045), 0, 1, RED) -- a red nose
	end }
	D.xmWheel = { 41, function(b) -- a peppermint, radius 0.5, axle along Y
		b.jit = 0.02
		local n = 12
		local mid = ring(0, 0.52, n)
		for u = -1, 1, 2 do
			local a0, a1, a2 = ring(u * 0.13, 0.46, n), ring(u * 0.14, 0.3, n, 0.3), ring(u * 0.15, 0.13, n, 0.62)
			for i = 1, n do
				local j = i % n + 1
				local c, away = i % 2 == 0 and RED or WHITE, V(0, -u * 5, 0)
				b:quad(mid[i], mid[j], a0[j], a0[i], c, O) b:quad(a0[i], a0[j], a1[j], a1[i], c, away) b:quad(a1[i], a1[j], a2[j], a2[i], c, away) b:tri(a2[i], a2[j], V(0, u * 0.21, 0), i % 2 == 0 and GOLD or GOLD2, away)
			end
		end
	end }
	D.xmCart = { 42, function(b) -- a sleigh, 1 long, drives towards -Z
		b.jit = 0.03
		for s = -1, 1, 2 do
			b:box(CFrame.new(s * 0.27, 0.1, -0.05), V(0.1, 0.26, 0.6), lit(RED, RED2), 0.9)
			b:box(CFrame.new(s * 0.27, 0.04, 0.4) * CFrame.Angles(-0.32, 0, 0), V(0.095, 0.2, 0.5), lit(RED, RED2), 0.9)
			b:box(CFrame.new(s * 0.27, 0.25, -0.05), V(0.13, 0.05, 0.62), GOLD, 0.95)
			tube(b, { V(s * 0.27, 0.12, -0.72), V(s * 0.27, 0.2, -0.6), V(s * 0.27, 0.12, -0.46), V(s * 0.27, -0.13, -0.36), V(s * 0.27, -0.19, 0), V(s * 0.27, -0.19, 0.5), V(s * 0.27, -0.14, 0.74) }, function() return 0.036 end, 5, function(i) return i % 2 == 0 and GOLD or GOLD2 end) -- the runner
			for z = -1, 1 do b:blob(V(s * 0.27, 0.29, -0.05 + z * 0.24), V(0.085, 0.05, 0.12), 0.1, 0, snowy) end
			b:blob(V(s * 0.335, 0.1, -0.05), V(0.03, 0.07, 0.07), 0, 0, GOLD)
		end
		b:box(CFrame.new(0, -0.05, -0.05), V(0.95, 0.08, 0.08), GOLD2, 1)
		b:box(CFrame.new(0, -0.04, 0.6), V(0.56, 0.09, 0.1), RED2, 1)
		b:box(CFrame.new(0, 0.04, -0.3), V(0.5, 0.12, 0.09), RED, 1)
	end }
	return D
end
