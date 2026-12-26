-- PlantProps2: the other half of PlantProps (vines, flytrap, sunflower and the trees). H: the building helpers from there.
local V, rgb = Vector3.new, Color3.fromRGB
return function(H)
	local D = {}
	local mix, tone, ring, curve, tube, blade, barkOf, wood = H.mix, H.tone, H.ring, H.curve, H.tube, H.blade, H.barkOf, H.wood
	local sin, cos, pi, max, min = math.sin, math.cos, math.pi, math.max, math.min
	local O, UP = V(0, 0, 0), V(0, 1, 0)

	------------------------------------------------------------ Kiwi Vine
	D.ptPergola = { 361, function(b) -- a wooden T with braces, 1 high; the beams end at x and z = 0.45
		b.jit = 0.05
		local W = wood()
		b:lathe(O, { { -0.02, 0.05 }, { 0.5, 0.044, 0.06 }, { 1.02, 0.042 } }, 6, { straight = true, col = W })
		for i = 0, 1 do
			b.cf = CFrame.Angles(0, i * pi / 2, 0)
			b:box(CFrame.new(0, 0.95 - i * 0.055, 0), V(0.9, 0.055, 0.055), W)
			for s = -1, 1, 2 do b:box(CFrame.new(s * 0.12, 0.8 - i * 0.055, 0) * CFrame.Angles(0, 0, -s * 0.8), V(0.032, 0.34, 0.036), W) end
		end
		b.cf = nil
	end }
	D.ptWinder = { 362, function(b) -- a woody vine that climbs around a post, 1 high
		b.jit = 0.04
		for j = 0, 1 do
			local pts = {}
			for i = 0, 18 do local k = i / 18 local a = k * 3.2 * pi + j * pi local r = 0.085 - 0.02 * k + (k > 0.93 and 0.05 or 0) pts[i + 1] = ring(a, r, k * (1 - j * 0.14)) end
			tube(b, pts, function(k) return (0.026 - j * 0.007) * (1 - k * 0.45) end, 6, function(k) local c = mix(rgb(108, 74, 46), rgb(112, 168, 70), k * 1.2 + j * 0.2) return function(_, n) return mix(c, rgb(50, 40, 26), 0.2 - n.X * 0.25 - n.Y * 0.2) end end)
		end
	end }
	D.ptRoof = { 363, function(b) -- a flat round roof of leaves, radius 1 (tone)
		b.jit = 0.035
		for lay = 0, 2 do
			local n = ({ 9, 7, 4 })[lay + 1]
			for i = 0, n - 1 do
				local d = ring((i + lay * 0.5) / n * 2 * pi, 1)
				local p = d * ({ 0.42, 0.18, 0 })[lay + 1] + UP * (lay * 0.13 + b.rng:NextNumber() * 0.04)
				local len = ({ 0.62, 0.6, 0.44 })[lay + 1]
				local v = 0.66 + lay * 0.13 + b.rng:NextNumber() * 0.08
				blade(b, curve(p, p + d * len * 0.5 + UP * 0.1, p + d * len - UP * (0.16 - lay * 0.04), 5), V(-d.Z, 0, d.X), function(k) return ({ 0.12, 0.3, 0.32, 0.25, 0.13, 0 })[math.floor(k * 5 + 1.5)] * (len / 0.6) end, 0.22, function(k, s) return tone(v + (s > 0 and 0.09 or 0) + k * 0.05) end)
			end
		end
	end }

	------------------------------------------------------------ Vine Plant
	D.ptTrellis = { 371, function(b) -- a ladder with a round top, 1 high and 0.42 wide
		b.jit = 0.05
		local W = wood()
		for s = -1, 1, 2 do b:box(CFrame.new(s * 0.18, 0.39, 0), V(0.034, 0.84, 0.034), W) end
		local pts = {}
		for i = 0, 8 do local a = i / 8 * pi pts[i + 1] = V(cos(a) * 0.18, 0.8 + sin(a) * 0.19, 0) end
		tube(b, pts, 0.021, 5, function() return W end)
		for i, y in ipairs({ 0.2, 0.4, 0.6, 0.8 }) do b:box(CFrame.new(0, y, 0.012) * CFrame.Angles(0, 0, (i % 2 - 0.5) * 0.07), V(0.44, 0.028, 0.028), W) end
		b:box(CFrame.new(0, 0.9, 0), V(0.024, 0.17, 0.024), W)
	end }
	local function snake(b, way, off) -- a leafy vine winding up the trellis, 1 high
		b.jit = 0.035
		local pts = {}
		local function p(k) local a = way * (k * 3.6 * pi) + off return V(cos(a) * (0.235 - k * 0.09), k * 0.98, sin(a) * 0.075) end
		for i = 0, 30 do pts[i + 1] = p(i / 30) end
		tube(b, pts, function(k) return 0.024 * (1 - k * 0.6) end, 6, function(k) local c = mix(rgb(44, 112, 40), rgb(128, 206, 72), k) return function(_, n) return mix(c, rgb(22, 74, 36), 0.18 - n.X * 0.2 - n.Y * 0.2) end end)
		for i = 1, 15 do
			local q = p(i / 15.5)
			local out = (V(q.X * 1.3, 0, q.Z * 4) + V(0.001, 0, 0)).Unit
			local v = b.rng:NextNumber()
			b:leaf(q, out + UP * (0.5 - v * 0.7) + V(0, 0, (i % 2 - 0.5) * 0.9), 0.13 + v * 0.04, 0.09, 0.02, mix(rgb(46, 138, 48), rgb(96, 192, 62), v), mix(rgb(96, 190, 62), rgb(176, 230, 92), v), 0.24)
		end
	end
	D.ptSnake1 = { 372, function(b) snake(b, 1, 0.4) end }
	D.ptSnake2 = { 373, function(b) snake(b, -1, 2.4) end }

	------------------------------------------------------------ Venus Flytrap
	D.ptNeck = { 381, function(b) -- an S-shaped neck, 1 high; it ends at (0, 1, 0.3), leaning towards +Z
		b.jit = 0.035
		local pts = {}
		for i = 0, 12 do local k = i / 12 pts[i + 1] = V(0, k, -0.24 * sin(k * pi) + 0.3 * k * k) end
		tube(b, pts, function(k) return 0.085 * (1 - k * 0.42) end, 8, function(k) local c = mix(rgb(38, 104, 44), rgb(130, 202, 66), k * 0.9) return function(_, n) return mix(c, rgb(24, 76, 40), 0.12 - n.Y * 0.3 - n.X * 0.2) end end)
		for i = 2, 10, 2 do -- little thorns on the back
			local p = pts[i] - V(0, 0, 0.07)
			b:tri(p + V(0.02, 0, 0), p - V(0.02, 0, 0), p + V(0, 0.05, -0.07), rgb(214, 236, 126)) b:tri(p + UP * 0.03, p - UP * 0.02, p + V(0, 0.05, -0.07), rgb(166, 214, 88))
		end
	end }

	------------------------------------------------------------ Sunflower
	D.ptSunStem = { 391, function(b) -- 1 high, ends at (0, 1, 0.06)
		b.jit = 0.035
		local pts = {}
		for i = 0, 14 do local k = i / 14 pts[i + 1] = V(sin(k * 5) * 0.018, k, -0.03 * sin(k * pi) + 0.06 * k ^ 5) end
		tube(b, pts, function(k) return 0.037 - k * 0.013 + (k > 0.95 and 0.012 or 0) end, 8, function(k) local c = mix(rgb(56, 124, 44), rgb(146, 206, 80), k) return function(_, n) return mix(c, rgb(30, 86, 40), 0.16 - n.X * 0.28) end end)
	end }
	local function sunHead(b, rust, amber, gold, lemon) -- the petals: 1 wide, looks along +Z, the middle is open for the seeds
		b.jit = 0.03
		local function lay(n, off, len, w, z, lean, c1, c2)
			for i = 0, n - 1 do
				local a = (i + off) / n * 2 * pi
				local d = V(cos(a), sin(a), 0)
				local l = len * (0.93 + (i * 5 % 4) * 0.035)
				blade(b, curve(d * 0.2 + V(0, 0, z), d * (0.2 + l * 0.55) + V(0, 0, z + lean), d * (0.2 + l) + V(0, 0, z + lean * 0.3 - 0.02), 4), V(d.Y, -d.X, 0), function(k) return w * ({ 0.55, 1, 0.95, 0.55, 0 })[math.floor(k * 4 + 1.5)] end, -0.35, function(k, s) return mix(c1, c2, k * 1.1 + (s > 0 and 0.18 or 0)) end)
			end
		end
		lay(16, 0, 0.3, 0.062, -0.015, 0.03, rust, gold)
		lay(16, 0.5, 0.25, 0.055, 0.02, 0.075, amber, lemon)
	end
	D.ptSun1 = { 392, function(b) sunHead(b, rgb(214, 104, 14), rgb(255, 156, 20), rgb(255, 196, 28), rgb(255, 230, 84)) end }
	D.ptSun2 = { 392, function(b) sunHead(b, rgb(108, 18, 20), rgb(168, 36, 24), rgb(230, 96, 34), rgb(255, 178, 60)) end }
	D.ptSun3 = { 392, function(b) sunHead(b, rgb(226, 178, 90), rgb(250, 214, 120), rgb(255, 238, 180), rgb(255, 252, 230)) end }
	D.ptSunBack = { 393, function(b) -- the green cup behind the head, 1 = as wide as the seeds, looks along +Z
		b.jit = 0.04
		b.cf = CFrame.Angles(pi / 2, 0, 0)
		b:lathe(O, { { -0.42, 0.1 }, { -0.26, 0.36, 0.03 }, { -0.06, 0.53, 0.03 } }, 12, { bottom = true, col = function(_, n) return mix(rgb(40, 104, 44), rgb(110, 184, 70), 0.5 + n.Y * 0.4) end })
		b.cf = nil
		for i = 0, 13 do local a = i / 14 * 2 * pi local d = V(cos(a), sin(a), 0) b:leaf(d * 0.46 - V(0, 0, 0.08), d + V(0, 0, 0.1), 0.36, 0.2, 0, rgb(66, 146, 54), rgb(126, 200, 74), 0.3) end
	end }

	------------------------------------------------------------ Pomegranate and Walnut: the trunks, 1 = as high as the whole tree. PlantVisuals puts the leaves where the limbs end
	local function trunk(b, r, c1, c2, fork, limbs, roots)
		b.jit = 0.045
		local bark = barkOf(c1, c2)
		local pts = {}
		for i = 0, 6 do local k = i / 6 pts[i + 1] = V(sin(k * 3) * 0.03, k * fork, cos(k * 4) * 0.02 - 0.02) end
		tube(b, pts, function(k) return r * (1.35 - 0.6 * k + 0.5 * (1 - k) ^ 6) end, 9, function() return bark end)
		local top = pts[7]
		for _, l in ipairs(limbs) do
			local e = V(l[1], l[2], l[3])
			tube(b, curve(top - UP * 0.05, top + (e - top) * V(0.35, 0.25, 0.35) + UP * 0.08, e, 5), function(k) return r * (0.7 - 0.42 * k) end, 7, function() return bark end)
		end
		for i = 0, roots - 1 do
			local d = ring(i / roots * 2 * pi + 0.4, 1)
			tube(b, curve(d * r * 0.7 + UP * r * 1.3, d * r * 1.9 + UP * r * 0.5, d * r * 3 - UP * 0.03, 4), function(k) return r * (0.55 - 0.42 * k) end, 6, function() return bark end)
		end
	end
	D.ptPomTrunk = { 401, function(b) trunk(b, 0.05, rgb(86, 48, 34), rgb(178, 116, 78), 0.36, { { -0.2, 0.62, 0.05 }, { 0.19, 0.6, 0.1 }, { 0.02, 0.6, -0.2 }, { 0.02, 0.76, 0.02 } }, 4) end }
	D.ptNutTrunk = { 402, function(b)
		trunk(b, 0.062, rgb(74, 56, 46), rgb(166, 134, 104), 0.4, { { -0.23, 0.6, 0.08 }, { 0.22, 0.56, 0.13 }, { 0.08, 0.62, -0.23 }, { -0.02, 0.78, 0 } }, 6)
		b.cf = CFrame.new(0.012, 0.25, 0.062) * CFrame.Angles(-0.05, 0, 0) -- a hollow
		for i = 0, 7 do
			local a0, a1 = i / 8 * 2 * pi, (i + 1) / 8 * 2 * pi
			local function p(a, x, y, z) return V(cos(a) * x, sin(a) * y, z) end
			b:tri(p(a0, 0.027, 0.038, 0.004), p(a1, 0.027, 0.038, 0.004), V(0, 0, 0.004), rgb(38, 24, 20))
			b:quad(p(a0, 0.027, 0.038, 0.006), p(a1, 0.027, 0.038, 0.006), p(a1, 0.039, 0.052, -0.006), p(a0, 0.039, 0.052, -0.006), rgb(188, 152, 118))
		end
		b.cf = nil
	end }
	D.ptHusk1 = { 403, function(b) -- a walnut in its green husk that has begun to open, 1 wide, hangs from its stalk (+Y)
		b.jit = 0.035
		tube(b, { V(0, 0.42, 0), V(0.02, 0.62, 0), V(0, 0.8, 0) }, 0.045, 5, rgb(110, 90, 56))
		b:blob(O, V(0.4, 0.42, 0.4), 0.05, 1, function(p, n) return mix(rgb(142, 92, 48), rgb(224, 176, 112), 0.5 + n.Y * 0.3 + n.X * 0.2 - (math.floor(math.atan2(p.Z, p.X) * 4) % 2) * 0.25) end)
		for i = 0, 3 do -- four thick shells of husk, open at the bottom
			local a0 = i / 4 * 2 * pi
			local function p(k, u, r) local lat = pi / 2 - k * 2.25 local a = a0 + (0.7 - max(0, k - 0.45) * 0.75) * u return V(cos(a) * cos(lat), sin(lat), sin(a) * cos(lat)) * r end
			for k = 0, 4 do for u = -1, 0 do
				local c = function(_, n) return mix(rgb(74, 128, 40), rgb(176, 216, 92), 0.45 + n.Y * 0.4 + n.X * 0.2) end
				b:quad(p(k / 5, u, 0.5), p(k / 5, u + 1, 0.5), p((k + 1) / 5, u + 1, 0.5 + k * 0.012), p((k + 1) / 5, u, 0.5 + k * 0.012), c, O)
				b:quad(p(k / 5, u, 0.43), p(k / 5, u + 1, 0.43), p((k + 1) / 5, u + 1, 0.44), p((k + 1) / 5, u, 0.44), rgb(226, 226, 160))
			end end
		end
	end }

	------------------------------------------------------------ Banana Tree
	D.ptBanTrunk = { 411, function(b) -- 1 high, wrapped in old leaf sheaths; ends at (0.02, 1, 0)
		b.jit = 0.035
		local rings = {}
		for i = 0, 6 do
			local k = i / 6.4
			local r = 0.085 * (1.15 - k * 0.55)
			rings[#rings + 1] = { k, r * 0.92, 0.02, nil, sin(k * 2.4) * 0.03 }
			rings[#rings + 1] = { k + 0.135, r * 1.1, 0.05, nil, sin((k + 0.135) * 2.4) * 0.03 }
		end
		b:lathe(O, rings, 9, { straight = true, col = function(p, nn)
			local k = (p.Y * 6.4) % 1
			local a = math.floor(math.atan2(p.Z, p.X) * 1.6 + math.floor(p.Y * 6.4) * 1.7)
			return mix(mix(rgb(104, 158, 62), rgb(196, 218, 112), 0.4 + nn.X * 0.35 + k * 0.3), rgb(150, 98, 52), (a % 3 == 0 and 0.55 or 0) + (1 - p.Y) * 0.22 + (k > 0.9 and 0.3 or 0))
		end })
		for i = 0, 3 do local a = i * 1.7 + 0.5 blade(b, curve(ring(a, 0.08, 0.14 + i * 0.16), ring(a, 0.16, 0.2 + i * 0.16), ring(a + 0.1, 0.17, 0.05 + i * 0.16), 3), V(-sin(a), 0, cos(a)), function(k) return 0.035 * (1 - k * 0.8) end, 0.2, function(k) return mix(rgb(150, 110, 60), rgb(206, 170, 100), k) end) end
	end }
	D.ptBanLeaf = { 412, function(b) -- a paddle with tears in it, 1 long, bows over (tone)
		b.jit = 0.03
		local n = 13
		local function sp(k) return V(0, sin(k * 2.0) * 0.3 - k * k * 0.12, sin(k * 1.45) * 0.86) end
		local pts = {} for i = 0, n do pts[i + 1] = sp(i / n) end
		tube(b, pts, function(k) return 0.02 * (1 - k * 0.8) end, 5, tone(1))
		local function w(k) return k < 0.14 and 0.012 or 0.165 * math.sqrt(max(0, sin(min(1, (k - 0.1) / 0.92) * pi))) + 0.01 end
		for i = 1, n - 1 do
			local k0, k1 = i / n, (i + 1) / n
			for s = -1, 1, 2 do
				local torn = (i * 7 + s * 3) % 5 == 0 and 0.35 or 0
				local a, c = sp(k0), sp(k1)
				local e0 = a + V(s * w(k0), -w(k0) * 0.28, w(k0) * 0.32)
				local e1 = c + V(s * w(k1), -w(k1) * 0.28 - torn * 0.05, w(k1) * 0.32) + (a - c) * torn
				b:quad(a, e0, e1, c, tone((s > 0 and 0.95 or 0.79) - i % 2 * 0.08))
			end
		end
	end }
	D.ptBunch1 = { 413, function(b) -- a hanging bunch, 1 long, from the origin downwards, with the red bud at its end
		b.jit = 0.03
		tube(b, curve(O, V(0.03, -0.3, 0.02), V(0, -0.78, 0), 6), 0.032, 6, rgb(120, 168, 64))
		local Y1, Y2, T = rgb(226, 150, 20), rgb(255, 226, 66), rgb(90, 62, 36)
		for r = 0, 3 do
			local n = 8 - r
			local y, s = -0.15 - r * 0.15, 1 - r * 0.13
			for i = 0, n - 1 do
				local d = ring((i + r * 0.5) / n * 2 * pi, 1)
				local p0 = V(0, y, 0) + d * 0.03
				tube(b, curve(p0, p0 + d * 0.32 * s - UP * 0.16 * s, p0 + d * 0.31 * s + UP * 0.17 * s, 7), function(k) return 0.066 * s * ({ 0.4, 0.8, 1, 1.05, 1.02, 0.9, 0.6, 0.3 })[math.floor(k * 7 + 1.5)] end, 5, function(k) local c = k > 0.86 and T or k < 0.12 and rgb(170, 190, 70) or Y2 return function(_, nn) return mix(c, k > 0.86 and T or Y1, 0.42 - nn.Y * 0.55 - nn.X * 0.15) end end)
			end
		end
		local h = V(0, -0.8, 0)
		b:lathe(h, { { -0.19, 0.012 }, { -0.12, 0.06 }, { -0.02, 0.078 }, { 0.05, 0.04 } }, 7, { col = function(_, nn) return mix(rgb(96, 16, 52), rgb(196, 56, 92), 0.5 + nn.X * 0.4 + nn.Y * 0.3) end })
		b:leaf(h + V(0.05, 0.02, 0), V(1, 0.5, 0.1), 0.15, 0.12, 0.02, rgb(196, 56, 92), rgb(236, 120, 130), 0.3)
	end }

	------------------------------------------------------------ Coconut Palm
	D.ptPalmTrunk = { 421, function(b) -- 1 high, bends towards +X, ends at (0.16, 1, 0.02)
		b.jit = 0.04
		local N = 15
		for i = 0, N - 1 do
			local k0, k1 = i / N, (i + 1.12) / N
			local function at(k) return V(0.16 * k ^ 1.7, k, 0.02 * k) end
			local r = 0.041 * (1.05 - k0 * 0.42) + (i == 0 and 0.014 or 0)
			local c = i % 2 == 0 and rgb(170, 122, 78) or rgb(140, 96, 60)
			tube(b, { at(k0), at((k0 + k1) / 2), at(k1) }, function(k) return r * (0.86 + 0.32 * k) end, 8, function() return function(_, n) return mix(c, rgb(78, 48, 34), 0.25 - n.X * 0.35 - n.Y * 0.3) end end)
		end
	end }
	D.ptPalmLeaf = { 422, function(b) -- 1 long, rises and bows over, long fingers on both sides (tone)
		b.jit = 0.03
		local function sp(k) return V(0, sin(k * 2.15) * 0.3 - k ^ 2.6 * 0.42, sin(k * 1.35) * 0.9) end
		local pts = {} for i = 0, 12 do pts[i + 1] = sp(i / 12) end
		tube(b, pts, function(k) return 0.02 * (1 - k * 0.8) end, 5, tone(0.98))
		local n = 15
		for i = 1, n do
			local k = 0.13 + i / n * 0.85
			local p, q = sp(k - 0.022), sp(k + 0.026)
			local d = (q - p).Unit
			local len = 0.27 * sin(pi * (0.12 + 0.8 * k)) + 0.06
			for s = -1, 1, 2 do
				local m = (p + q) / 2 + V(s * len * 0.55, len * 0.06, 0) + d * len * 0.34
				local tip = (p + q) / 2 + V(s * len * 0.95, -len * 0.42, 0) + d * len * 0.72
				local v = (s > 0 and 0.96 or 0.78) - i % 2 * 0.09
				b:tri(p, q, m, tone(v)) b:tri(q, m, tip, tone(v + 0.05)) b:tri(p, m, tip, tone(v - 0.08))
			end
		end
		b:leaf(sp(0.97), sp(1) - sp(0.9), 0.17, 0.07, 0.03, tone(0.9), tone(1), 0.2)
	end }
	D.ptCoco1 = { 423, function(b) -- a coconut, 1 wide, the three spots look along +Z
		b.jit = 0.04
		b:blob(O, V(0.5, 0.54, 0.5), 0.04, 1, function(p, n) return mix(rgb(82, 50, 30), rgb(168, 112, 64), 0.42 + n.X * 0.25 + n.Y * 0.35 + math.noise(p.X * 6, p.Y * 3, p.Z * 6) * 0.6) end)
		for i = 0, 2 do local a = pi / 2 + i / 3 * 2 * pi b:blob(V(cos(a) * 0.15, sin(a) * 0.15 + 0.03, 0.44), V(0.07, 0.07, 0.05), 0, 0, rgb(36, 20, 14)) end
		b:lathe(V(0, 0.44, 0), { { 0, 0.2 }, { 0.1, 0.12 }, { 0.2, 0.05 } }, 6, { col = rgb(126, 160, 66) })
		for i = 0, 3 do local a = i / 4 * 2 * pi b:leaf(V(cos(a) * 0.08, 0.5, sin(a) * 0.08), V(cos(a), -0.12, sin(a)), 0.25, 0.17, 0.06, rgb(108, 146, 58), rgb(166, 196, 92), 0.2) end
	end }

	------------------------------------------------------------ the first little plants, about 1 high
	local function sprout(b, stem, leaf1, leaf2, h, pairsOf, len, wide)
		b.jit = 0.035
		tube(b, curve(O, V(0.05, h * 0.5, 0), V(0, h, 0.02), 5), function(k) return 0.05 * (1 - k * 0.4) end, 6, function(k) return mix(stem, leaf2, k * 0.5) end)
		for i = 1, pairsOf do
			local y = h * (0.45 + (i - 1) / max(1, pairsOf - 1) * 0.5)
			for s = -1, 1, 2 do
				local d = ring(i * 1.5 + (s > 0 and 0 or pi), 1)
				local l = len * (0.75 + 0.25 * i / pairsOf)
				local p = V(0.03 * (1 - i / pairsOf), y, 0)
				blade(b, curve(p, p + d * l * 0.5 + UP * l * 0.42, p + d * l + UP * l * 0.1, 4), V(-d.Z, 0, d.X), function(k) return l * wide * ({ 0.15, 0.85, 1, 0.6, 0 })[math.floor(k * 4 + 1.5)] end, 0.28, function(k, side) return mix(leaf1, leaf2, k * 0.7 + (side > 0 and 0.3 or 0)) end)
			end
		end
	end
	D.ptSprout = { 431, function(b) sprout(b, rgb(120, 180, 80), rgb(62, 158, 54), rgb(158, 224, 86), 0.62, 2, 0.42, 0.3) end }
	D.ptSproutWood = { 432, function(b) sprout(b, rgb(128, 84, 52), rgb(48, 134, 50), rgb(134, 206, 78), 0.8, 3, 0.36, 0.3) end }
	return D
end
