-- PomProps: the shapes the pomegranate's abilities are made of. Built with the map's MeshKit like the vines and the coconut, so they share one low-poly look.
-- Long pieces start at the origin and point along +Y. Grey pieces get their colour from the part.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local sin, cos, pi = math.sin, math.cos, math.pi
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local function grey(v) v = math.clamp(v, 0, 1) return Color3.new(v, v, v) end
	local PITH, SEED = rgb(255, 226, 190), rgb(236, 34, 76)
	local function skin(p, n, top) -- deep crimson, lighter where the light falls, a warm blush towards the crown
		local c = mix(rgb(132, 14, 38), rgb(222, 44, 62), 0.42 + n.X * 0.22 + n.Y * 0.32 + math.noise(p.X * 7, p.Y * 6, p.Z * 7) * 0.5)
		return mix(c, rgb(244, 138, 84), (p.Y - top) * 2.4)
	end

	-- the whole fruit, radius 0.5, its crown upwards
	D.pmFruit = { 11, function(b)
		b:lathe(V(0, 0, 0), { { -0.5, 0.1 }, { -0.41, 0.29, 0.03 }, { -0.19, 0.46, 0.03 }, { 0.09, 0.5, 0.03 }, { 0.33, 0.39, 0.03 }, { 0.46, 0.19 } }, 9, { bottom = true, col = function(p, n) return skin(p, n, 0.26) end })
		for i = 1, 6 do
			local a0, a1 = (i - 0.5) / 6 * 2 * pi, (i + 0.5) / 6 * 2 * pi
			local am = (a0 + a1) / 2
			local p0, p1 = V(cos(a0) * 0.15, 0.44, sin(a0) * 0.15), V(cos(a1) * 0.15, 0.44, sin(a1) * 0.15)
			b:tri(p0, p1, V(cos(am) * 0.29, 0.74, sin(am) * 0.29), i % 2 == 0 and rgb(214, 58, 56) or rgb(238, 112, 74), V(0, 0.4, 0))
		end
	end }
	-- a fifth of the peel: it stands on its lower end and bulges towards +Z. Five of them close to a fruit 1 high, tilted outwards they open like a flower
	D.pmHusk = { 12, function(b)
		local mid = V(0, 0.5, 0)
		local rows, cols = 6, 3
		local function at(k, c, s)
			local th = 0.02 + k / rows * 2.7
			local ph = (c / cols - 0.5) * 2 * pi / 5
			local r = 0.5 * sin(th)
			local p = V(sin(ph) * r, 0.5 - 0.5 * cos(th), cos(ph) * r)
			return mid + (p - mid) * (s or 1)
		end
		for k = 0, rows - 1 do
			for c = 0, cols - 1 do
				b:quad(at(k, c), at(k, c + 1), at(k + 1, c + 1), at(k + 1, c), function(p, n) return skin(p, n, 0.78) end, mid)
				local i = at(k, c + 0.5, 0.86)
				b:quad(at(k, c, 0.86), at(k, c + 1, 0.86), at(k + 1, c + 1, 0.86), at(k + 1, c, 0.86), PITH, mid + (i - mid) * 3)
			end
			b:quad(at(k, 0), at(k + 1, 0), at(k + 1, 0, 0.86), at(k, 0, 0.86), PITH, V(5, 0.5, 0))
			b:quad(at(k, cols), at(k + 1, cols), at(k + 1, cols, 0.86), at(k, cols, 0.86), PITH, V(-5, 0.5, 0))
		end
		b:quad(at(rows, 0), at(rows, cols), at(rows, cols, 0.86), at(rows, 0, 0.86), PITH, mid)
		b:tri(at(rows, 0), at(rows, cols), V(0, 1.24, 0.34), rgb(240, 116, 74), V(0, 0.9, 0))
		for i, q in ipairs({ { 2.2, 1 }, { 2.1, 2.1 }, { 3.1, 1.5 }, { 4, 0.8 }, { 4.1, 2.2 } }) do -- the seeds that sit in it
			b:blob(at(q[1], q[2], 0.8), V(0.075, 0.085, 0.075), 0, 0, i % 2 == 0 and SEED or rgb(255, 78, 112))
		end
	end }
	-- a ruby seed: a cut stone with its tip along +Y, 1 long
	D.pmAril = { 13, function(b)
		b.jit = 0.12
		b:lathe(V(0, 0, 0), { { -0.5, 0.1 }, { -0.3, 0.33 }, { -0.04, 0.38 }, { 0.5, 0.012 } }, 6, { bottom = true, col = function(_, n) return grey(0.76 + n.X * 0.2 + n.Y * 0.12 + n.Z * 0.1) end })
	end }
	-- a ruby crystal, 1 high
	D.pmCrystal = { 14, function(b)
		b.jit = 0.1
		b:lathe(V(0, 0, 0), { { -0.12, 0.2 }, { 0.12, 0.23, 0.05 }, { 0.7, 0.27, 0.06 } }, 6, { bottom = false, top = false, col = function(_, n) return grey(0.72 + n.X * 0.24 + n.Z * 0.12) end })
		local tip, c = V(0.05, 1, 0.03), {}
		for i = 1, 6 do local a = i / 6 * 2 * pi c[i] = V(cos(a) * 0.27, 0.7, sin(a) * 0.27) end
		for i = 1, 6 do b:tri(c[i], c[i % 6 + 1], tip, function(_, n) return grey(0.86 + n.X * 0.16 + n.Y * 0.1) end, V(0, 0.5, 0)) end
	end }
	-- juice jumping up in a crown, 1 high and about 1 wide at the foot
	D.pmSplash = { 15, function(b)
		local n = 9
		for i = 1, n do
			local a0, a1 = (i - 0.5) / n * 2 * pi, (i + 0.5) / n * 2 * pi
			local am = (a0 + a1) / 2
			local h = i % 2 == 0 and 1 or 0.68
			local function p(a, r, y) return V(cos(a) * r, y, sin(a) * r) end
			local g = i % 2 == 0 and 0.95 or 0.8
			b:quad(p(a0, 0.42, 0), p(a1, 0.42, 0), p(a1, 0.6, 0.4), p(a0, 0.6, 0.4), grey(g - 0.12), V(0, 0.2, 0))
			b:tri(p(a0, 0.6, 0.4), p(a1, 0.6, 0.4), p(am, 0.66 + h * 0.3, h), grey(g + 0.05), V(0, 0.2, 0))
		end
	end }
	-- a puddle, radius about 1, a little raised in the middle
	D.pmSplat = { 16, function(b)
		local n, r = 14, { 1, 0.8, 0.95, 0.78, 1.04, 0.82, 0.9, 0.76, 1, 0.84, 0.96, 0.78, 0.92, 0.8 }
		local function p(i, s, y) i = (i - 1) % n + 1 local a = i / n * 2 * pi return V(cos(a) * r[i] * s, y, sin(a) * r[i] * s) end
		for i = 1, n do
			b:quad(p(i, 1, 0), p(i + 1, 1, 0), p(i + 1, 0.78, 0.1), p(i, 0.78, 0.1), grey(0.78), V(0, -3, 0))
			b:tri(p(i, 0.78, 0.1), p(i + 1, 0.78, 0.1), V(0, 0.13, 0), grey(0.92 + (i % 3) * 0.04), V(0, -3, 0))
		end
	end }
	-- the crown the shadow wears, radius 0.5
	D.pmCrown = { 17, function(b)
		for i = 1, 6 do
			local a0, a1 = (i - 0.5) / 6 * 2 * pi, (i + 0.5) / 6 * 2 * pi
			local am = (a0 + a1) / 2
			local function p(a, r, y) return V(cos(a) * r, y, sin(a) * r) end
			b:quad(p(a0, 0.46, 0), p(a1, 0.46, 0), p(a1, 0.5, 0.24), p(a0, 0.5, 0.24), rgb(150, 22, 46), V(0, 0.1, 0))
			b:tri(p(a0, 0.5, 0.24), p(a1, 0.5, 0.24), p(am, 0.68, 0.8), i % 2 == 0 and rgb(222, 52, 70) or rgb(246, 128, 84), V(0, 0.1, 0))
		end
	end }
	return D
end
