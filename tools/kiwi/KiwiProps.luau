-- KiwiProps: the shapes the kiwi's abilities are made of. Built with the map's MeshKit like the other plants' props.
-- Whole kiwi: 1.12 long along Y, radius 0.5. Halves and slices: radius 0.5, the cut face looks along +Y. Ball: radius 0.5, six skin patches around a juicy core.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local sin, cos, pi = math.sin, math.cos, math.pi
	local O = V(0, 0, 0)
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local function grey(v) v = math.clamp(v, 0, 1) return Color3.new(v, v, v) end
	local BARK, FUZZ, TAN, STRAW = rgb(88, 56, 28), rgb(130, 86, 42), rgb(164, 114, 58), rgb(208, 162, 92)
	local RIND, LEAF, LIME, MINT, CREAM, SEED = rgb(74, 136, 26), rgb(100, 186, 34), rgb(138, 220, 52), rgb(190, 242, 104), rgb(244, 248, 206), rgb(36, 28, 32)
	local function fib(i, n) -- points spread evenly over a ball
		local y = 1 - 2 * (i - 0.5) / n
		local r, a = math.sqrt(1 - y * y), i * 2.39996
		return V(cos(a) * r, y, sin(a) * r)
	end
	local function hair(b, p, out, len, i) -- a short stiff hair, leaning a little
		local t = out:Cross(math.abs(out.Y) > 0.9 and V(1, 0, 0) or V(0, 1, 0)).Unit
		local lean = t:Cross(out) * ((i % 3) - 1) * 0.5 + t * ((i % 5) - 2) * 0.2
		b:blade(p - t * len * 0.22, p + t * len * 0.22, p + (out + lean).Unit * len, TAN, TAN, STRAW, out)
	end

	-- the whole fruit
	D.kwFuzz = { 71, function(b)
		b.jit = 0.07
		b:lathe(O, { { -0.56, 0.1 }, { -0.49, 0.25 }, { -0.27, 0.435 }, { 0, 0.5 }, { 0.27, 0.435 }, { 0.49, 0.25 }, { 0.56, 0.1 } }, 11, { bottom = true, peak = -0.02, col = function(p, n)
			return mix(mix(FUZZ, TAN, 0.35 + n.Y * 0.5), BARK, math.abs(p.Y) * 1.5 - 0.35)
		end })
		for i = 1, 46 do
			local d = fib(i, 46)
			hair(b, V(d.X * 0.485, d.Y * 0.54, d.Z * 0.485), V(d.X, d.Y * 0.85, d.Z).Unit, 0.085, i)
		end
		for i = 0, 4 do -- the dried blossom at one end, the stalk at the other
			local a = i / 5 * 2 * pi
			local d, s = V(cos(a), 0, sin(a)), V(-sin(a), 0, cos(a))
			b:tri(V(0, 0.55, 0) + s * 0.05, V(0, 0.55, 0) - s * 0.05, V(0, 0.66, 0) + d * 0.13, BARK) b:tri(V(0, 0.55, 0) - s * 0.05, V(0, 0.55, 0) + s * 0.05, V(0, 0.66, 0) + d * 0.13, FUZZ)
		end
		b:lathe(V(0, -0.6, 0), { { -0.05, 0.05 }, { 0.06, 0.075 } }, 5, { bottom = true, col = BARK })
	end }

	-- the cut face: pale heart, light rays, a ring of seeds. up: 1 looks along +Y, -1 along -Y
	local function face(b, y, up)
		local n = 18
		local R = { 0.13, 0.225, 0.41, 0.465, 0.5 }
		local H = { 0.028, 0.012, 0.02, 0.006, -0.012 }
		local function p(k, i) local a = i / n * 2 * pi return V(cos(a) * R[k], y + H[k] * up, sin(a) * R[k]) end
		local under = V(0, y - up * 3, 0)
		for i = 0, n - 1 do
			local ray = i % 2 == 0
			b:tri(p(1, i), p(1, i + 1), V(0, y + 0.04 * up, 0), mix(CREAM, MINT, ray and 0.1 or 0.3), under)
			b:quad(p(1, i), p(1, i + 1), p(2, i + 1), p(2, i), ray and mix(MINT, CREAM, 0.45) or mix(LIME, MINT, 0.35), under)
			b:quad(p(2, i), p(2, i + 1), p(3, i + 1), p(3, i), ray and mix(LIME, MINT, 0.42) or LEAF, under)
			b:quad(p(3, i), p(3, i + 1), p(4, i + 1), p(4, i), ray and LIME or mix(LEAF, LIME, 0.4), under)
			b:quad(p(4, i), p(4, i + 1), p(5, i + 1), p(5, i), mix(RIND, FUZZ, 0.45), under)
			if not ray then -- a seed lies in every dark field
				local a = (i + 0.5) / n * 2 * pi
				local d, s = V(cos(a), 0, sin(a)), V(-sin(a), 0, cos(a))
				local c = V(0, y + up * 0.016, 0)
				local tip, tail, l, r, top = c + d * 0.2, c + d * 0.31, c + d * 0.268 + s * 0.026, c + d * 0.268 - s * 0.026, c + d * 0.262 + V(0, up * 0.035, 0)
				b:tri(tip, l, top, SEED, under) b:tri(tip, r, top, SEED, under)
				b:tri(tail, l, top, mix(SEED, CREAM, 0.22), under) b:tri(tail, r, top, SEED, under)
			end
		end
	end
	D.kwHalf = { 72, function(b)
		face(b, 0, 1)
		b:lathe(O, { { -0.55, 0.1 }, { -0.47, 0.26 }, { -0.25, 0.44 }, { -0.012, 0.5 } }, 11, { bottom = true, top = false, col = function(p, n) return mix(mix(FUZZ, TAN, 0.5 + n.Y * 0.5), BARK, -p.Y * 1.5 - 0.35) end })
		for i = 24, 46 do
			local d = fib(i, 46)
			hair(b, V(d.X * 0.485, d.Y * 0.54, d.Z * 0.485), V(d.X, d.Y * 0.85, d.Z).Unit, 0.08, i)
		end
	end }
	D.kwSlice = { 73, function(b)
		face(b, 0.05, 1) face(b, -0.05, -1)
		b:lathe(O, { { -0.045, 0.5 }, { 0, 0.525 }, { 0.045, 0.5 } }, 18, { straight = true, top = false, col = function(_, n) return mix(FUZZ, TAN, 0.4 + n.Y) end })
	end }

	-- a bitten-off piece with skin on its back. The point is at the origin, it grows along +Z
	D.kwChunk = { 74, function(b)
		local function row(z, w, h) return { V(-w, -h, z), V(w, -h, z), V(w, h, z), V(-w, h, z) } end
		local a, m, e, k = row(0.06, 0.05, 0.13), row(0.3, 0.18, 0.21), row(0.52, 0.27, 0.23), row(0.58, 0.22, 0.17)
		local mid = V(0, 0, 0.3)
		for i = 1, 4 do
			local j = i % 4 + 1
			b:quad(a[i], a[j], m[j], m[i], mix(CREAM, MINT, 0.5), mid)
			b:quad(m[i], m[j], e[j], e[i], i % 2 == 0 and LIME or LEAF, mid)
			b:quad(e[i], e[j], k[j], k[i], FUZZ, mid)
		end
		b:quad(a[1], a[2], a[3], a[4], CREAM, mid) b:quad(k[1], k[2], k[3], k[4], TAN, mid)
		for s = -1, 1, 2 do for i = -1, 1, 2 do
			local c = V(i * 0.08, s * 0.2, 0.31)
			b:tri(c + V(-0.028, 0, 0.02), c + V(0.028, 0, 0.02), c + V(0, s * 0.035, -0.06), SEED, O) b:tri(c + V(-0.028, 0, 0.02), c + V(0, s * 0.035, 0.05), c + V(0.028, 0, 0.02), SEED, O)
		end end
	end }
	-- a seed, 1 long along Y
	D.kwSeed = { 75, function(b)
		b.jit = 0.12
		b:lathe(O, { { -0.5, 0.05 }, { -0.28, 0.24 }, { 0.02, 0.25 }, { 0.36, 0.1 } }, 6, { bottom = true, peak = 0.16, sz = 0.7, col = function(p, n) return mix(SEED, CREAM, n.X > 0.6 and n.Y > 0 and 0.4 or n.Y * 0.12) end })
	end }

	-- the big ball: the core is grey and takes the colour of the juice
	D.kwFlesh = { 76, function(b)
		b.jit = 0.03
		b:blob(O, V(0.463, 0.463, 0.463), 0.012, 2, function(p) -- light rays run from pole to pole
			local a = math.atan2(p.Z, p.X) / pi * 9
			return mix(grey(0.8), grey(1), (cos(a * 2) + 1) * 0.35 + math.abs(p.Y) * 0.7)
		end)
		for i = 1, 34 do
			local d = fib(i, 34)
			local t = d:Cross(math.abs(d.Y) > 0.9 and V(1, 0, 0) or V(0, 1, 0)).Unit
			local u = t:Cross(d)
			local c = d * 0.452
			local tip, tail, l, r, top = c + u * 0.055, c - u * 0.05, c + t * 0.03 - u * 0.012, c - t * 0.03 - u * 0.012, d * 0.492
			b:tri(tip, l, top, SEED, O) b:tri(tip, r, top, SEED, O) b:tri(tail, l, top, mix(SEED, CREAM, 0.25), O) b:tri(tail, r, top, SEED, O)
		end
	end }
	-- one sixth of its skin, over +Y, with torn edges: the juice shines through the cracks
	D.kwSkin = { 77, function(b)
		b.jit = 0.07
		local n = 5
		local pts = {}
		for i = 0, n do
			pts[i] = {}
			for j = 0, n do
				local x, z = i / n * 2 - 1, j / n * 2 - 1
				local ex, ez = i == 0 or i == n, j == 0 or j == n
				if ex then x *= 0.86 + b.rng:NextNumber() * 0.11 end
				if ez then z *= 0.86 + b.rng:NextNumber() * 0.11 end
				pts[i][j] = V(math.tan(x * pi / 4), 1, math.tan(z * pi / 4)).Unit
			end
		end
		local function out(i, j) return pts[i][j] * ((i == 0 or i == n or j == 0 or j == n) and 0.488 or 0.503) end
		local function inn(i, j) return pts[i][j] * 0.455 end
		for i = 0, n - 1 do
			for j = 0, n - 1 do
				local c = mix(FUZZ, TAN, b.rng:NextNumber() * 0.6)
				local rim = i == 0 or j == 0 or i == n - 1 or j == n - 1
				b:quad(out(i, j), out(i + 1, j), out(i + 1, j + 1), out(i, j + 1), rim and mix(c, BARK, 0.35) or c, O)
				b:quad(inn(i, j), inn(i + 1, j), inn(i + 1, j + 1), inn(i, j + 1), mix(RIND, LIME, 0.35), V(0, 3, 0))
			end
			for _, e in ipairs({ { i, 0, i + 1, 0 }, { i, n, i + 1, n }, { 0, i, 0, i + 1 }, { n, i, n, i + 1 } }) do
				b:quad(out(e[1], e[2]), out(e[3], e[4]), inn(e[3], e[4]), inn(e[1], e[2]), RIND, V(0, 0.46, 0))
			end
		end
		for i = 1, 14 do
			local d = V(math.tan((b.rng:NextNumber() - 0.5) * 1.3), 1, math.tan((b.rng:NextNumber() - 0.5) * 1.3)).Unit
			hair(b, d * 0.49, d, 0.05, i)
		end
	end }
	-- the star of a cut kiwi, lying flat, radius 1. Grey: takes the part's colour
	D.kwRays = { 78, function(b)
		b.jit = 0.02
		local n = 16
		for i = 0, n - 1 do
			local a = i / n * 2 * pi
			local d, s = V(cos(a), 0, sin(a)), V(-sin(a), 0, cos(a))
			local far, w = i % 2 == 0 and 1 or 0.8, i % 2 == 0 and 0.085 or 0.06
			for u = -1, 1, 2 do
				local y = V(0, u * 0.02, 0)
				for e = -1, 1, 2 do
					b:tri(d * 0.2, d * 0.52 + s * w * e, d * 0.5 + y, grey(0.96), V(0, -u, 0)) b:tri(d * far, d * 0.52 + s * w * e, d * 0.5 + y, grey(e > 0 and 0.86 or 0.98), V(0, -u, 0))
				end
				local a2 = (i + 1) / n * 2 * pi
				b:tri(d * 0.16, V(cos(a2), 0, sin(a2)) * 0.16, V(0, u * 0.03, 0), grey(0.9 + i % 2 * 0.1), V(0, -u, 0))
			end
		end
	end }
	return D
end
