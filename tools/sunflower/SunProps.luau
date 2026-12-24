-- SunProps: the shapes the sunflower's abilities are made of. Built with the map's MeshKit like the vines, the pomegranate, the banana and the flytrap.
-- Petals: from the origin along +Y, 1 long, the face looks to -Z. Seed head: radius 0.5, looks along +Y.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local sin, cos, pi = math.sin, math.cos, math.pi
	local O = V(0, 0, 0)
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local function grey(v) v = math.clamp(v, 0, 1) return Color3.new(v, v, v) end
	local RUST, AMBER, GOLD, LEMON = rgb(196, 78, 12), rgb(250, 132, 16), rgb(255, 172, 18), rgb(255, 208, 52)
	local BARK, COCOA, TOFFEE, HONEY = rgb(58, 32, 22), rgb(104, 58, 34), rgb(168, 98, 46), rgb(255, 178, 60)

	-- a folded petal: a groove in the middle, a ridge on each side of it. rows: { y, half the width, z, x }; the tip is the last one
	local function petal(b, rows, tip, col, back, ridge)
		local function at(r, s, low) -- s: -2 edge, -1 ridge, 0 groove, 1 ridge, 2 edge
			local z = r[3] + (s == 0 and 0.01 or math.abs(s) == 1 and -ridge * r[2] or ridge * 0.55 * r[2])
			return V((r[4] or 0) + s / 2 * r[2], r[1], z + (low and 0.03 + ridge * 0.25 * r[2] or 0))
		end
		local behind, front = V(0, 0.5, 3), V(0, 0.5, -3)
		for i = 1, #rows do
			local r, q = rows[i], rows[i + 1]
			for s = -2, 1 do
				local c = col(i, s)
				if q then b:quad(at(r, s), at(r, s + 1), at(q, s + 1), at(q, s), c, behind) else b:tri(at(r, s), at(r, s + 1), tip, c, behind) end
			end
			for s = -2, 0, 2 do -- the back is plainer
				local c = back(i, s)
				if q then b:quad(at(r, s, true), at(r, s + 2, true), at(q, s + 2, true), at(q, s, true), c, front) else b:tri(at(r, s, true), at(r, s + 2, true), tip, c, front) end
			end
			for s = -2, 2, 4 do -- the thin edge
				local mid = V(r[4] or 0, r[1], r[3])
				if q then b:quad(at(r, s), at(q, s), at(q, s, true), at(r, s, true), back(i, 0), mid) else b:tri(at(r, s), tip, at(r, s, true), back(i, 0), mid) end
			end
		end
	end
	D.snPetal = { 61, function(b)
		local rows = { { 0, 0.07, 0 }, { 0.17, 0.15, -0.02 }, { 0.44, 0.2, -0.055 }, { 0.72, 0.165, -0.045 }, { 0.9, 0.085, 0.005 } }
		petal(b, rows, V(0, 1.03, 0.05), function(i, s)
			local c = mix(mix(RUST, AMBER, i * 0.55 - 0.4), mix(GOLD, LEMON, (i - 2.4) * 0.5), (i - 1) * 0.5)
			return mix(c, (s == -1 or s == 1) and LEMON or RUST, (s == -1 or s == 1) and 0.18 or s == 0 and 0.14 or 0.02)
		end, function(i, s) return mix(mix(RUST, AMBER, i * 0.26), RUST, s == 0 and 0.22 or 0) end, 0.34)
	end }
	-- the special petal: a curved blade, hot at the rim, with a white vein
	D.snBlade = { 62, function(b)
		local CRIM, FIRE, WHITE = rgb(206, 28, 36), rgb(255, 92, 28), rgb(255, 238, 158)
		local rows = { { 0, 0.07, 0, 0 }, { 0.14, 0.15, -0.02, 0.01 }, { 0.34, 0.215, -0.05, 0.02 }, { 0.56, 0.22, -0.055, 0.01 }, { 0.76, 0.165, -0.035, -0.035 }, { 0.91, 0.085, 0, -0.105 } }
		petal(b, rows, V(-0.2, 1.05, 0.03), function(i, s)
			if s == -2 or s == 1 then return mix(CRIM, FIRE, i * 0.2 - 0.1 + (s == 1 and 0.15 or 0)) end
			return mix(mix(HONEY, WHITE, 0.1 + i * 0.16), AMBER, s == 0 and 0.35 or 0)
		end, function(i, s) return mix(CRIM, FIRE, i * 0.12 + (s == 0 and 0.12 or 0)) end, 0.42)
		for i, y in ipairs({ 0.24, 0.42, 0.6 }) do -- teeth on the outer edge, like on a saw
			local w = 0.105 + ({ 0.075, 0.108, 0.085 })[i]
			b:tri(V(w, y - 0.05, 0.02), V(w - 0.01, y + 0.07, 0.02), V(w + 0.075, y + 0.075, 0.01), FIRE, V(0, y, 3))
			b:tri(V(w, y - 0.05, 0.05), V(w - 0.01, y + 0.07, 0.05), V(w + 0.075, y + 0.075, 0.03), CRIM, V(0, y, -3))
		end
	end }
	-- the seed head: a dome of little pyramids in the sunflower's own spiral
	D.snDisc = { 63, function(b)
		b.jit = 0.06
		local function dome(r) return 0.2 * (1 - (r / 0.5) ^ 2) + 0.03 * cos(r * 9) end
		b:lathe(O, { { -0.1, 0.34 }, { -0.03, 0.5 }, { 0.045, 0.49 }, { 0.06, 0.41 }, { 0.13, 0.27 } }, 14, { bottom = true, peak = 0.07, col = function(p, n)
			local r = math.sqrt(p.X ^ 2 + p.Z ^ 2)
			return r > 0.4 and mix(HONEY, TOFFEE, 0.3 - n.Y * 0.4) or BARK
		end })
		local n = 46
		for i = 1, n do
			local r, a = 0.43 * math.sqrt((i - 0.4) / n), i * 2.39996
			local s = 0.032 + 0.02 * r / 0.43
			local p = V(cos(a) * r, dome(r) - 0.012, sin(a) * r)
			local out = V(cos(a) * r * 0.9, 1, sin(a) * r * 0.9).Unit
			local t = V(-sin(a), 0, cos(a))
			local w = t:Cross(out)
			local top = p + out * (0.055 + 0.03 * r)
			local k = r / 0.43
			local c = k < 0.42 and mix(rgb(150, 126, 44), COCOA, k * 1.6) or mix(COCOA, HONEY, (k - 0.42) * 1.1)
			local q = { p + t * s, p + w * s, p - t * s, p - w * s }
			for e = 1, 4 do b:tri(q[e], q[e % 4 + 1], top, mix(c, e < 3 and HONEY or BARK, e % 2 == 0 and 0.12 or 0.26), p - out) end
		end
	end }
	-- a ray of light: a long thin crystal, along +Y. Grey: takes the part's colour
	D.snRay = { 64, function(b)
		b.jit = 0.02
		local w = { V(0.085, 0.24, 0), V(0, 0.24, 0.045), V(-0.085, 0.24, 0), V(0, 0.24, -0.045) }
		for e = 1, 4 do
			b:tri(w[e], w[e % 4 + 1], O, grey(0.86 + e % 2 * 0.1), V(0, 0.24, 0))
			b:tri(w[e], w[e % 4 + 1], V(0, 1, 0), grey(0.9 + e % 2 * 0.1), V(0, 0.24, 0))
		end
	end }
	-- a ring with petal points, lying flat, radius about 1
	D.snRing = { 65, function(b)
		b.jit = 0.02
		local n = 24
		local function p(i, r, y) local a = i / n * 2 * pi return V(cos(a) * r, y, sin(a) * r) end
		for i = 0, n - 1 do
			local a, c = i % 2 == 0 and 1.2 or 0.98, i % 2 == 0 and 0.98 or 1.2
			for s = -1, 1, 2 do
				b:quad(p(i, 0.84, 0), p(i + 1, 0.84, 0), p(i + 1, 0.93, s * 0.05), p(i, 0.93, s * 0.05), grey(0.82), V(0, -s * 4, 0))
				b:quad(p(i, 0.93, s * 0.05), p(i + 1, 0.93, s * 0.05), p(i + 1, c, 0), p(i, a, 0), grey(0.98 - i % 2 * 0.08), V(0, -s * 4, 0))
			end
		end
	end }
	-- a striped seed, 1 long along Y, the point is up
	D.snSeed = { 66, function(b)
		local WHITE, INK = rgb(250, 240, 214), rgb(52, 44, 48)
		local rows = { { -0.5, 0.08 }, { -0.36, 0.23 }, { -0.1, 0.27 }, { 0.2, 0.17 } }
		local n = 8
		local function p(r, i) local a = i / n * 2 * pi return V(cos(a) * r[2], r[1], sin(a) * r[2] * 0.6) end
		for i = 0, n - 1 do
			local c = i % 2 == 0 and INK or WHITE
			for k = 1, #rows - 1 do b:quad(p(rows[k], i), p(rows[k], i + 1), p(rows[k + 1], i + 1), p(rows[k + 1], i), c, V(0, (rows[k][1] + rows[k + 1][1]) / 2, 0)) end
			b:tri(p(rows[4], i), p(rows[4], i + 1), V(0, 0.52, 0), c, O)
			b:tri(p(rows[1], i), p(rows[1], i + 1), V(0, -0.53, 0), INK, O)
		end
	end }
	return D
end
