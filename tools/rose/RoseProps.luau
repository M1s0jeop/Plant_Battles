-- RoseProps: the shapes the rose's abilities are made of. Built with the map's MeshKit like the other plants, so they share one low-poly look.
-- Petals, blade and thorn start at the origin and point along +Y; grey ones take any colour.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local sin, cos, pi, max, min = math.sin, math.cos, math.pi, math.max, math.min
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local WINE, DEEP, RED, HOT, BLUSH = rgb(62, 8, 24), rgb(116, 10, 34), rgb(186, 20, 52), rgb(232, 56, 88), rgb(255, 150, 170)
	local STEM, STEM2, LEAF, GOLD, GOLD2 = rgb(44, 84, 42), rgb(28, 54, 32), rgb(72, 130, 58), rgb(255, 212, 120), rgb(206, 148, 62)

	-- one petal: its foot at the origin, up along +Y, hollow towards -Z, the lip curls back. shape: how wide it is at each height, and how far it bends
	local ROWS = { { 0, 0.07, 0 }, { 0.2, 0.25, 0.055 }, { 0.46, 0.42, 0.075 }, { 0.72, 0.46, 0.03 }, { 0.9, 0.36, -0.045 }, { 1, 0.15, -0.115 } }
	local function petal(b, col, s)
		s = s or 1
		local function p(k, x) -- x -1..1
			local r = ROWS[k]
			local dip = k == #ROWS and x == 0 and -0.05 or 0 -- a notch in the lip
			return V(x * r[2], r[1] + dip, r[3] * -1 - (x * x) * 0.17 * sin(min(1, r[1] * 1.3) * pi / 2)) * s
		end
		for k = 1, #ROWS - 1 do
			for i = 0, 3 do
				local a, c = -1 + i * 0.5, -0.5 + i * 0.5
				b:quad(p(k, a), p(k, c), p(k + 1, c), p(k + 1, a), function(q, n) return col(q.Y / s, i, k) end)
			end
		end
	end
	-- grey, so that it takes any colour
	D.roPetal = { 81, function(b) b.jit = 0.035 petal(b, function(_, i, k) return 0.5 + k * 0.095 + (i % 3 == 0 and 0.03 or 0) end) end }

	-- the tight spiral in the middle of a rose: 1 high (grey)
	local function heart(b, col, s)
		for ring = 0, 2 do
			local n = 5 - ring
			for i = 0, n - 1 do
				local a = i / n * 2 * pi + ring * 0.7
				local r, h, w = (0.3 - ring * 0.085) * s, (0.8 + ring * 0.1) * s, 2 * pi / n * 0.72
				local function p(u, y, rr) return V(cos(u) * rr, y, sin(u) * rr) end
				local a1, a2, a3 = a - w, a, a + w
				b:quad(p(a1, 0, r * 0.45), p(a2, 0, r * 0.5), p(a2, h * 0.55, r * 1.12), p(a1, h * 0.5, r), col(ring, 0), V(0, h * 0.4, 0))
				b:quad(p(a2, 0, r * 0.5), p(a3, 0, r * 0.6), p(a3, h * 0.5, r * 1.24), p(a2, h * 0.55, r * 1.12), col(ring, 0.1), V(0, h * 0.4, 0))
				b:quad(p(a1, h * 0.5, r), p(a2, h * 0.55, r * 1.12), p(a2, h, r * 0.72), p(a1, h * 0.9, r * 0.62), col(ring, 0.4), V(0, h * 0.4, 0))
				b:quad(p(a2, h * 0.55, r * 1.12), p(a3, h * 0.5, r * 1.24), p(a3, h * 0.94, r * 0.9), p(a2, h, r * 0.72), col(ring, 0.5), V(0, h * 0.4, 0))
			end
		end
	end
	D.roHeart = { 82, function(b) b.jit = 0.035 heart(b, function(ring, y) return 0.55 + y * 0.5 + ring * 0.07 end, 1) end }

	-- the green under it: a cup and five pointed leaves, lying flat; 1 = from the middle to a tip
	local function sepal(b, y, s)
		b:lathe(V(0, y - 0.24 * s, 0), { { 0, 0.05 * s, 0, STEM2 }, { 0.1 * s, 0.16 * s, 0, STEM }, { 0.24 * s, 0.2 * s, 0, STEM } }, 6, { bottom = true })
		for i = 0, 4 do
			local a = i / 5 * 2 * pi
			b:leaf(V(cos(a) * 0.1 * s, y, sin(a) * 0.1 * s), V(cos(a), 0.14, sin(a)), 0.86 * s, 0.26 * s, 0.16 * s, STEM, LEAF, 0.2)
		end
	end
	D.roSepal = { 83, function(b) b.jit = 0.05 sepal(b, 0, 1) end }

	-- a whole rose, about 1 wide, looks up along +Y; its middle is the origin
	D.roRose = { 84, function(b)
		b.jit = 0.04
		local function ring(n, off, lean, s, y, c1, c2)
			for i = 0, n - 1 do
				b.cf = CFrame.new(0, y, 0) * CFrame.Angles(0, (i + off) / n * 2 * pi, 0) * CFrame.new(0, 0, 0.05) * CFrame.Angles(math.rad(lean), 0, 0)
				petal(b, function(h) return mix(c1, c2, h * 1.1 - 0.1) end, s)
			end
		end
		ring(5, 0, 74, 0.52, -0.12, DEEP, HOT)
		ring(5, 0.5, 50, 0.47, -0.12, DEEP, RED)
		ring(4, 0.2, 27, 0.42, -0.12, WINE, RED)
		b.cf = CFrame.new(0, -0.1, 0)
		heart(b, function(r, y) return mix(WINE, RED, y * 1.1 + r * 0.12) end, 0.4)
		b.cf = nil
		sepal(b, -0.15, 0.5)
	end }

	-- the rose blade, along +Y, 1 long, held at the origin: a thorny stem as the grip, a ring of petals as the guard, a long dark edge
	D.roBlade = { 85, function(b)
		b.jit = 0.04
		local function bark(p, n) return mix(STEM2, STEM, 0.5 + n.Y * 0.3 + n.X * 0.4) end
		b:lathe(V(0, -0.13, 0), { { 0, 0.012, 0, GOLD2 }, { 0.02, 0.026, 0, GOLD }, { 0.045, 0.014, 0, bark }, { 0.12, 0.018, 0.1, bark }, { 0.2, 0.015, 0.1, bark }, { 0.27, 0.02, 0, bark } }, 6, { bottom = true })
		for i, t in ipairs({ { -0.05, 0.4 }, { 0.03, 2.6 }, { 0.09, 4.6 } }) do
			local d = V(cos(t[2]), 0.45, sin(t[2]))
			local o = V(0, t[1], 0) + V(cos(t[2]), 0, sin(t[2])) * 0.012
			local s = d:Cross(V(0, 1, 0)).Unit * 0.009
			b:tri(o - s, o + s, o + d * 0.04, GOLD2) b:tri(o - s, o + V(0, 0.02, 0), o + d * 0.04, GOLD2) b:tri(o + s, o + V(0, 0.02, 0), o + d * 0.04, GOLD2)
		end
		for i = 0, 4 do -- the guard
			b.cf = CFrame.new(0, 0.13, 0) * CFrame.Angles(0, i / 5 * 2 * pi, 0) * CFrame.new(0, 0, 0.012) * CFrame.Angles(math.rad(82), 0, 0)
			petal(b, function(h) return mix(DEEP, HOT, h) end, 0.115)
			b.cf = CFrame.new(0, 0.14, 0) * CFrame.Angles(0, (i + 0.5) / 5 * 2 * pi, 0) * CFrame.new(0, 0, 0.006) * CFrame.Angles(math.rad(48), 0, 0)
			petal(b, function(h) return mix(WINE, RED, h) end, 0.085)
		end
		b.cf = nil
		-- the blade: a slim leaf shape, slightly swept, dark in the middle, light on the edge
		local N = 9
		local function at(k) -- middle, half width
			local t = k / N
			local w = (0.026 + 0.03 * sin(min(1, t * 1.35) * pi) ^ 0.8) * (t < 1 and 1 or 0)
			if t > 0.72 then w = 0.047 * (1 - (t - 0.72) / 0.28) ^ 0.8 end
			return V(0, 0.15 + t * 0.85, -0.05 * t * t), w
		end
		for k = 0, N - 1 do
			local m1, w1 = at(k)
			local m2, w2 = at(k + 1)
			for sx = -1, 1, 2 do
				for sz = -1, 1, 2 do
					local r1, r2 = m1 + V(0.012 * sx, 0, 0), m2 + V(0.012 * sx * (1 - (k + 1) / N), 0, 0)
					local i1, i2 = m1 + V(0.006 * sx, 0, w1 * 0.62 * sz), m2 + V(0.006 * sx, 0, w2 * 0.62 * sz)
					local e1, e2 = m1 + V(0, 0, w1 * sz), m2 + V(0, 0, w2 * sz)
					local mid = (m1 + m2) / 2
					b:quad(r1, r2, i2, i1, k % 2 == 0 and WINE or mix(WINE, DEEP, 0.5), mid)
					b:quad(i1, i2, e2, e1, mix(RED, BLUSH, 0.25 + k / N * 0.6), mid)
				end
			end
		end
	end }

	-- the thorn dagger, along +Y, 1 long, held at the origin: a big hooked rose thorn with a leaf at the grip
	D.roThorn = { 86, function(b)
		b.jit = 0.05
		local function bark(p, n) return mix(STEM2, STEM, 0.5 + n.Y * 0.4 + n.X * 0.4) end
		b:lathe(V(0, -0.24, 0), { { 0, 0.035, 0, GOLD2 }, { 0.03, 0.055, 0, GOLD }, { 0.07, 0.038, 0, bark }, { 0.17, 0.044, 0.08, bark }, { 0.26, 0.04, 0.08, bark }, { 0.32, 0.075, 0, bark } }, 7, { bottom = true })
		local n, N = 7, 7
		local rings = {}
		for k = 0, N do
			local t = k / N
			rings[k + 1] = { t * 0.9, (0.125 * (1 - t) ^ 0.8) * (k == 0 and 1.15 or 1) + 0.002, 0, function(p) return mix(mix(STEM, DEEP, t * 3), mix(RED, BLUSH, t * 1.2 - 0.4), t * 1.5 - 0.2) end, 0, -0.17 * t ^ 1.9 }
		end
		b:lathe(V(0, 0.07, 0), rings, n, { sx = 0.6, bottom = true, straight = true })
		b:leaf(V(0.03, 0.05, 0.03), V(0.7, 0.35, 0.6), 0.26, 0.14, 0.04, LEAF, LEAF, 0.2)
		b:leaf(V(-0.03, 0.04, 0.03), V(-0.75, 0.1, 0.6), 0.2, 0.11, 0.05, STEM, LEAF, 0.2)
	end }

	-- what a cut leaves in the air: a flat sickle around the origin, open towards the front (-Z), radius 1 (grey)
	local function sickle(b, half, inner, bright, thin)
		local n = 26
		local function w(i) return max(0, cos((i / n * 2 - 1) * pi / 2)) ^ 0.75 end
		local function p(i, r) local a = (i / n * 2 - 1) * half return V(sin(a) * r, 0, -cos(a) * r) end
		for i = 0, n - 1 do
			local w1, w2 = w(i), w(i + 1)
			local function lay(f1, f2, y1, y2, c)
				local a, d, e, f = p(i, 1 - inner * w1 * f1), p(i + 1, 1 - inner * w2 * f1), p(i + 1, 1 - inner * w2 * f2), p(i, 1 - inner * w1 * f2)
				for s = -1, 1, 2 do local u1, u2 = V(0, y1 * s, 0), V(0, y2 * s, 0) b:quad(a + u1 * w1, d + u1 * w2, e + u2 * w2, f + u2 * w1, c, V(0, -5 * s, 0)) end
			end
			if thin then lay(0, 1, 0, 0.004, bright) else
				lay(0, 0.3, 0, 0.014, 1) lay(0.3, 0.65, 0.014, 0.01, 0.78) lay(0.65, 1, 0.01, 0, 0.55)
			end
		end
	end
	D.roArc = { 87, function(b) b.jit = 0.05 sickle(b, math.rad(82), 0.36, 1) end }
	D.roEdge = { 88, function(b) b.jit = 0 sickle(b, math.rad(80), 0.055, 1, true) end }
	return D
end
