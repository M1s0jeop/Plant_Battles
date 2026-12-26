-- PlantProps: the shapes the plants in the garden are made of. Built with the map's MeshKit like the ability models, so they share one low-poly look.
-- Long pieces start at the origin and point along +Y, leaves point along +Z with their upper side to +Y. `tone` pieces are nearly grey and take the part's colour.
-- The fruits and flowers are mostly the ones from the abilities (see Recolour), so a plant wears what it throws. PlantProps2 has the bigger half.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D, H = {}, {}
	local sin, cos, pi, rad, max, min = math.sin, math.cos, math.pi, math.rad, math.max, math.min
	local O, UP = V(0, 0, 0), V(0, 1, 0)
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local function tone(v) v = math.clamp(v, 0, 1) return Color3.new(v * (0.84 + 0.16 * v), v, v * (1 - 0.24 * v)) end -- cool in the dark, warm in the light
	local function ring(a, r, y) return V(cos(a) * r, y or 0, sin(a) * r) end
	local function curve(p0, p1, p2, n) local t = {} for i = 0, n do local k = i / n t[i + 1] = p0:Lerp(p1, k):Lerp(p1:Lerp(p2, k), k) end return t end

	-- a tube through points. r(k), col(k) with k from 0 to 1; col may give back a colour or a function(p, n)
	local function tube(b, pts, r, n, col, closed)
		local rings, s = {}, nil
		for i, p in ipairs(pts) do
			local d = ((pts[i + 1] or p) - (pts[i - 1] or p)).Unit
			if s then s = (s - d * s:Dot(d)).Unit else s = d:Cross(math.abs(d.Z) > 0.9 and UP or V(0, 0, 1)).Unit end
			local u = s:Cross(d)
			local rr = type(r) == "function" and r((i - 1) / (#pts - 1)) or r
			rings[i] = {}
			for j = 1, n do local a = (j + (i % 2) * 0.5) / n * 2 * pi rings[i][j] = p + (s * cos(a) + u * sin(a)) * rr end
		end
		for i = 1, #pts - 1 do
			local mid = (pts[i] + pts[i + 1]) / 2
			local c = type(col) == "function" and col((i - 0.5) / (#pts - 1)) or col
			for j = 1, n do
				local q = j % n + 1
				local a, d, e, f = rings[i][j], rings[i][q], rings[i + 1][j], rings[i + 1][q]
				if i % 2 == 1 then b:tri(a, d, f, c, mid) b:tri(a, f, e, c, mid) else b:tri(a, d, e, c, mid) b:tri(d, f, e, c, mid) end
			end
		end
		if closed ~= false then
			local c = type(col) == "function" and col(1) or col
			for j = 1, n do b:tri(rings[#pts][j], rings[#pts][j % n + 1], pts[#pts], c, pts[#pts - 1]) end
		end
	end
	-- a leaf along a line of points: w(k) half its width, lift how far the edges stand up. c(k, side, i) its colour
	local function blade(b, sp, side, w, lift, c, thick)
		local n = #sp
		local function at(i, s)
			local k = (i - 1) / (n - 1)
			local d = ((sp[i + 1] or sp[i]) - (sp[i - 1] or sp[i])).Unit
			local sd = (side - d * side:Dot(d)).Unit
			return sp[i] + sd * s * w(k) + d:Cross(sd) * math.abs(s) * lift * w(k)
		end
		for i = 1, n - 1 do
			local k = (i - 0.5) / (n - 1)
			for s = -1, 1, 2 do b:quad(at(i, 0), at(i, s), at(i + 1, s), at(i + 1, 0), c(k, s, i)) end
		end
		if thick then tube(b, sp, function(k) return thick * (1 - 0.75 * k) end, 4, function(k) return c(k, 0, 0) end) end
	end
	local function barkOf(c1, c2) return function(p, n) return mix(c1, c2, 0.42 + n.X * 0.3 + n.Y * 0.35 + n.Z * 0.12 + math.noise(p.X * 3, p.Y * 2.2, p.Z * 3) * 0.7) end end
	local function wood() return barkOf(rgb(112, 70, 40), rgb(196, 140, 84)) end
	H.mix, H.tone, H.ring, H.curve, H.tube, H.blade, H.barkOf, H.wood = mix, tone, ring, curve, tube, blade, barkOf, wood

	------------------------------------------------------------ the ground they stand in, radius 1
	local function ground(b, c1, c2, extra)
		local function earth(p, n) return mix(c1, c2, 0.3 + n.Y * 0.35 + n.X * 0.2 + math.noise(p.X * 4, p.Y * 4, p.Z * 4)) end
		b:lathe(O, { { -0.14, 1.0, 0.03 }, { 0.03, 1.0, 0.05 }, { 0.15, 0.8, 0.07 }, { 0.22, 0.45, 0.08 } }, 11, { peak = 0.03, col = earth })
		for i = 0, 7 do
			local a = i / 8 * 2 * pi + b.rng:NextNumber() * 0.5
			local s = 0.13 + b.rng:NextNumber() * 0.11
			b:blob(ring(a, 0.86 + b.rng:NextNumber() * 0.12, 0.06), V(s * 1.25, s * 0.8, s), 0.18, 0, earth)
		end
		extra(b)
	end
	local function tuft(b, at, s, c1, c2)
		for i = 0, 4 do
			local a = i / 5 * 2 * pi + at.X * 9
			local out = ring(a, 1)
			blade(b, curve(at + out * 0.02 * s, at + out * 0.07 * s + UP * 0.2 * s, at + out * (0.17 + i % 2 * 0.05) * s + UP * (0.27 + i % 3 * 0.05) * s, 2), V(-out.Z, 0, out.X), function(k) return 0.034 * s * (1 - k) end, 0.2, function(k) return mix(c1, c2, k) end)
		end
	end
	D.ptSoil = { 301, function(b)
		ground(b, rgb(72, 44, 28), rgb(146, 96, 58), function()
			for i, q in ipairs({ { 0.5, 0.95 }, { 2.7, 1.0 }, { 4.6, 0.92 } }) do b:blob(ring(q[1], q[2], 0.06), V(0.09, 0.07, 0.075) * (0.8 + i * 0.15), 0.1, 0, rgb(170, 164, 156)) end
			for _, q in ipairs({ { 1.3, 0.93 }, { 3.4, 0.97 }, { 5.5, 0.9 } }) do tuft(b, ring(q[1], q[2], 0.05), 1, rgb(52, 126, 38), rgb(150, 220, 80)) end
		end)
	end }
	D.ptSand = { 302, function(b)
		ground(b, rgb(214, 178, 116), rgb(255, 234, 178), function()
			for i = 0, 4 do -- a starfish
				b.cf = CFrame.new(0.72, 0.2, 0.42) * CFrame.Angles(0.1, i / 5 * 2 * pi, -0.35)
				b:leaf(O, V(0, 0, 1), 0.21, 0.12, 0.03, rgb(255, 132, 92), rgb(255, 170, 110), 0.5)
			end
			b.cf = CFrame.new(-0.62, 0.17, 0.62) * CFrame.Angles(0.5, 0.6, 0)
			for i = -2, 2 do b:leaf(O, V(i * 0.3, 0.1, 1), 0.2, 0.09, 0, rgb(255, 214, 224), rgb(255, 242, 240), 0.5) end -- a shell
			b.cf = nil
			for _, q in ipairs({ { 2.6, 0.9 }, { 4.9, 0.94 } }) do tuft(b, ring(q[1], q[2], 0.05), 1.15, rgb(96, 142, 60), rgb(186, 216, 110)) end
		end)
	end }

	------------------------------------------------------------ leaves for everybody (tone)
	-- a puff of a treetop, radius about 1: a round heart with leaves all over it
	local function puff(b, n, leafLen, wide)
		b.jit = 0.035
		b:blob(O, V(0.84, 0.72, 0.84), 0.1, 1, function(p, nn) return tone(0.6 + 0.24 * nn.Y + 0.1 * nn.X + 0.1 * p.Y) end)
		for i = 0, n - 1 do
			local y = 1 - (i + 0.5) / n * 1.72
			local w, a = math.sqrt(max(0, 1 - y * y)), i * 2.39996
			local d = V(cos(a) * w, y, sin(a) * w)
			local t = V(-d.Z, 0.25 - max(0, -y), d.X) * (i % 2 == 0 and 0.55 or -0.55)
			local v = 0.7 + 0.2 * y + b.rng:NextNumber() * 0.12
			b:leaf(V(d.X * 0.8, d.Y * 0.68, d.Z * 0.8), d * 0.5 + t * 1.5 + UP * 0.12, leafLen * (0.85 + b.rng:NextNumber() * 0.3), leafLen * wide, 0.07, tone(v), tone(v + 0.14), 0.24)
		end
	end
	D.ptPuff = { 303, function(b) puff(b, 64, 0.46, 0.74) end }
	D.ptPuffFine = { 304, function(b) puff(b, 84, 0.36, 0.66) end }
	-- a heart-shaped leaf on a short stalk, 1 long
	D.ptHeart = { 305, function(b)
		b.jit = 0.03
		tube(b, curve(O, V(0, 0.06, 0.1), V(0, 0.06, 0.24), 3), 0.022, 4, tone(0.72))
		local P = { { 0.24, 0 }, { 0.14, 0.2 }, { 0.2, 0.38 }, { 0.42, 0.44 }, { 0.68, 0.28 }, { 1, 0 } } -- outline: along, across
		local function at(q, s) return V(q[2] * s, 0.06 + 0.1 * sin(q[1] * 2.6) - q[1] * q[1] * 0.12 + q[2] * 0.22, q[1]) end
		for s = -1, 1, 2 do
			for i = 1, #P - 1 do
				local q, r = P[i], P[i + 1]
				local m1, m2 = { max(0.24, q[1]), 0 }, { max(0.24, r[1]), 0 }
				local v = (s > 0 and 0.95 or 0.78) - i % 2 * 0.06
				b:tri(at(m1, 0), at(q, s), at(r, s), tone(v)) b:tri(at(m1, 0), at(r, s), at(m2, 0), tone(v))
			end
		end
	end }
	-- a feather of small leaves (tomato, rose, walnut): 1 long
	D.ptFeather = { 306, function(b)
		b.jit = 0.03
		local sp = curve(O, V(0, 0.26, 0.45), V(0, 0.04, 0.82), 6)
		tube(b, sp, function(k) return 0.022 * (1 - k * 0.6) end, 4, tone(0.66))
		for i = 1, 3 do
			local p = sp[i * 2]
			for s = -1, 1, 2 do b:leaf(p, V(s, 0.12, 0.55 + i * 0.12), 0.4 - math.abs(i - 1.6) * 0.06, 0.21, 0.08, tone(0.72 + i * 0.05), tone(0.86 + (s > 0 and 0.12 or 0)), 0.24) end
		end
		b:leaf(sp[7], V(0, -0.05, 1), 0.36, 0.24, 0.08, tone(0.86), tone(1), 0.24)
	end }
	-- a curly tendril, 1 high (tone)
	D.ptCurl = { 307, function(b)
		local pts = {}
		for i = 0, 16 do local k = i / 16 local a = k * 5 * pi pts[i + 1] = V(cos(a) * 0.13 * (0.3 + k), k, sin(a) * 0.13 * (0.3 + k)) end
		tube(b, pts, function(k) return 0.034 * (1 - k * 0.75) end, 4, function(k) return tone(0.8 + k * 0.2) end)
	end }

	------------------------------------------------------------ Spring Onion
	D.ptOnionTop = { 311, function(b) -- the green tubes, 1 high, their foot at the origin
		b.jit = 0.03
		for i = 0, 5 do
			local a = i / 6 * 2 * pi + 0.3
			local h, lean = i == 0 and 1 or 0.72 + (i * 5 % 7) * 0.035, i == 0 and 0.06 or 0.24 + i % 3 * 0.07
			local out = ring(a, 1)
			local pts = curve(out * 0.05, out * 0.07 + UP * h * 0.62, out * lean + UP * h, 6)
			if i % 3 == 2 then pts[6], pts[7] = pts[5] + out * 0.11 + UP * 0.03, pts[5] + out * 0.22 - UP * 0.09 end -- some hang over at the top
			tube(b, pts, function(k) return 0.056 * (1 - k ^ 2.6 * 0.94) + 0.002 end, 6, function(k)
				local c = k < 0.3 and mix(rgb(238, 246, 206), rgb(138, 214, 84), k * 3.4) or mix(rgb(92, 190, 66), rgb(24, 116, 70), (k - 0.3) * 1.4)
				return function(_, n) return mix(c, rgb(14, 70, 50), 0.16 - n.X * 0.2 - n.Y * 0.1) end
			end)
		end
	end }
	D.ptPom1 = { 312, function(b) -- the round flower of an onion, about 1 wide
		local c1, c2, c3 = rgb(150, 92, 178), rgb(204, 146, 240), rgb(238, 204, 255)
		b.jit = 0.03
		b:blob(O, V(0.3, 0.3, 0.3), 0, 1, c1)
		for i = 0, 53 do
			local y = 1 - (i + 0.5) / 54 * 2
			local w, a = math.sqrt(1 - y * y), i * 2.39996
			local d = V(cos(a) * w, y, sin(a) * w)
			local s = d:Cross(math.abs(d.Y) > 0.9 and V(1, 0, 0) or UP).Unit
			local u = s:Cross(d)
			for k = 0, 2 do -- a tiny star
				local q = k / 3 * 2 * pi + i
				local e = s * cos(q) + u * sin(q)
				local f = s * -sin(q) + u * cos(q)
				b:tri(d * 0.28, d * 0.42 + e * 0.1 + f * 0.035, d * 0.42 + e * 0.1 - f * 0.035, k == 0 and c3 or c2)
				b:tri(d * 0.42 + e * 0.1 + f * 0.035, d * 0.42 + e * 0.1 - f * 0.035, d * 0.47 + e * 0.15, c3)
			end
		end
	end }

	------------------------------------------------------------ Watermelon
	D.ptMelonLeaf = { 321, function(b) -- a big lobed leaf on its own stalk; the leaf is about 1.2 wide and sits 0.62 high
		b.jit = 0.035
		tube(b, curve(O, V(0, 0.5, 0.02), V(0, 0.62, 0.26), 4), function(k) return 0.045 - k * 0.015 end, 5, rgb(130, 190, 90))
		local c = V(0, 0.62, 0.26)
		for _, q in ipairs({ { -118, 0.46, 0.19 }, { -58, 0.58, 0.21 }, { 0, 0.78, 0.25 }, { 58, 0.58, 0.21 }, { 118, 0.46, 0.19 } }) do
			local a = rad(q[1])
			local d = V(sin(a), 0, cos(a))
			local side = V(d.Z, 0, -d.X)
			blade(b, curve(c, c + d * q[2] * 0.55 + UP * 0.12, c + d * q[2] - UP * 0.1, 5), side, function(k) return q[3] * (0.35 + 0.75 * sin(min(1, k * 1.12) * pi) - (math.floor(k * 5 + 0.5) % 2) * 0.12) * (k > 0.99 and 0 or 1) end, 0.3,
				function(k, s) return mix(mix(rgb(34, 112, 62), rgb(96, 190, 86), k * 0.75 + (s > 0 and 0.22 or 0)), rgb(190, 232, 140), k < 0.22 and 0.3 or 0) end)
			b:tri(c, c + d * 0.2 + side * 0.09 + UP * 0.05, c + d * 0.2 - side * 0.09 + UP * 0.05, rgb(168, 220, 128))
		end
	end }
	D.ptMelonVine = { 322, function(b) -- a creeping vine once around, radius 1, with curls
		b.jit = 0.04
		local pts = {}
		for i = 0, 22 do local a = i / 22 * 2 * pi * 1.08 pts[i + 1] = ring(a, 0.86 + 0.14 * sin(a * 3 + 1), 0.16 + 0.07 * sin(a * 5)) end
		tube(b, pts, function(k) return 0.065 * (1 - k * 0.55) end, 6, function(k) return mix(rgb(70, 140, 60), rgb(150, 208, 92), k) end)
		for _, i in ipairs({ 4, 10, 16, 21 }) do
			local p, t = pts[i], {}
			local out = (p * V(1, 0, 1)).Unit
			for j = 0, 12 do local k = j / 12 t[j + 1] = p + out * (0.1 + k * 0.26) + V(cos(k * 13) * 0.055, 0.04 + k * 0.3 + sin(k * 13) * 0.055, sin(k * 13 + 1) * 0.055) end
			tube(b, t, function(k) return 0.016 * (1 - k * 0.6) end, 4, rgb(176, 224, 110))
		end
	end }
	D.ptMelonBloom = { 323, function(b) -- a yellow flower that looks up, 1 wide
		b.jit = 0.03
		for i = 0, 4 do
			b.cf = CFrame.Angles(0, i / 5 * 2 * pi, 0)
			blade(b, curve(V(0, 0, 0.06), V(0, 0.2, 0.26), V(0, 0.12, 0.52), 3), V(1, 0, 0), function(k) return ({ 0.08, 0.2, 0.2, 0.04 })[math.floor(k * 3 + 1.5)] end, 0.25, function(k, s) return mix(rgb(255, 178, 28), rgb(255, 236, 92), k + (s > 0 and 0.2 or 0)) end)
		end
		b.cf = nil
		b:blob(V(0, 0.09, 0), V(0.12, 0.11, 0.12), 0.05, 1, rgb(240, 142, 20))
	end }

	------------------------------------------------------------ Mushroom
	D.ptShroomStem = { 331, function(b) -- 1 high, fat at the foot, with a skirt
		b.jit = 0.03
		b:lathe(O, { { -0.08, 0.27 }, { 0.06, 0.36, 0.04 }, { 0.22, 0.33, 0.04 }, { 0.48, 0.225, 0.03 }, { 0.76, 0.19, 0.03 }, { 1, 0.23 } }, 10, { col = function(p, n) return mix(rgb(206, 184, 150), rgb(255, 248, 228), 0.45 + n.X * 0.25 + n.Y * 0.2 + p.Y * 0.35) end })
		local n = 14
		for i = 0, n - 1 do
			local a0, a1 = i / n * 2 * pi, (i + 1) / n * 2 * pi
			local d0, d1 = i % 2 == 0 and 0.05 or 0, i % 2 == 1 and 0.05 or 0
			b:quad(ring(a0, 0.2, 0.8), ring(a1, 0.2, 0.8), ring(a1, 0.31, 0.72), ring(a0, 0.31, 0.72), rgb(255, 246, 222), O)
			b:quad(ring(a0, 0.31, 0.72), ring(a1, 0.31, 0.72), ring(a1, 0.4 + d1, 0.6 - d1), ring(a0, 0.4 + d0, 0.6 - d0), i % 2 == 0 and rgb(250, 232, 198) or rgb(236, 214, 176), O)
		end
	end }
	local function cap(b, dark, mid, lit, spot) -- 1 wide, the rim at y 0
		b.jit = 0.025
		local prof = { { -0.035, 0.47 }, { 0.03, 0.515 }, { 0.14, 0.49 }, { 0.27, 0.4 }, { 0.375, 0.25 }, { 0.425, 0.1 } }
		b:lathe(O, prof, 16, { peak = 0.012, col = function(_, n) return mix(mix(dark, mid, 0.5 + n.Y * 0.6 + n.X * 0.2), lit, n.Y * 0.55 - 0.12 + n.X * 0.18) end })
		local n = 32
		for i = 0, n - 1 do -- the gills
			local a0, a1, am = i / n * 2 * pi, (i + 1) / n * 2 * pi, (i + 0.5) / n * 2 * pi
			b:tri(ring(a0, 0.47, -0.035), ring(am, 0.47, 0.03), ring(am, 0.1, 0.07), rgb(255, 238, 206)) b:tri(ring(am, 0.47, 0.03), ring(a1, 0.47, -0.035), ring(am, 0.1, 0.07), rgb(214, 182, 146))
		end
		for _, q in ipairs({ { 0.2, 0.06, 0.1 }, { 1.2, 0.27, 0.075 }, { 2.7, 0.3, 0.09 }, { 4.1, 0.26, 0.07 }, { 5.4, 0.31, 0.085 }, { 0.55, 0.42, 0.062 }, { 1.85, 0.45, 0.07 }, { 3.35, 0.44, 0.055 }, { 4.7, 0.44, 0.068 }, { 5.95, 0.47, 0.05 } }) do
			local y, slope = 0.42, 0
			for i = 2, #prof - 1 do local h, l = prof[i + 1], prof[i] if q[2] >= h[2] and q[2] <= l[2] then local k = (q[2] - h[2]) / (l[2] - h[2]) y, slope = h[1] + (l[1] - h[1]) * k, math.atan2(h[1] - l[1], l[2] - h[2]) end end
			b.cf = CFrame.new(ring(q[1], q[2], y)) * CFrame.Angles(0, pi / 2 - q[1], 0) * CFrame.Angles(slope, 0, 0)
			b:blob(O, V(q[3], 0.035, q[3] * 0.9), 0.08, 1, function(_, nn) return mix(mix(spot, dark, 0.25), spot, 0.5 + nn.Y) end)
		end
		b.cf = nil
	end
	local CREAM = rgb(255, 250, 232)
	D.ptCap1 = { 332, function(b) cap(b, rgb(140, 14, 24), rgb(214, 34, 40), rgb(255, 96, 70), CREAM) end }
	D.ptCap2 = { 332, function(b) cap(b, rgb(70, 26, 132), rgb(132, 62, 214), rgb(196, 134, 255), rgb(226, 255, 226)) end }
	D.ptCap3 = { 332, function(b) cap(b, rgb(168, 72, 10), rgb(240, 136, 26), rgb(255, 204, 92), CREAM) end }

	------------------------------------------------------------ Rose Bush
	D.ptCane = { 341, function(b) -- a thorny stem that leans towards +Z, 1 high; its end is at (0, 1, 0.34)
		b.jit = 0.04
		local pts = curve(O, V(0, 0.55, 0.02), V(0, 1, 0.34), 7)
		tube(b, pts, function(k) return 0.042 * (1 - k * 0.45) end, 6, function(k) local c = mix(rgb(94, 58, 40), rgb(66, 142, 56), k * 1.9) return function(_, n) return mix(c, rgb(30, 60, 30), 0.2 - n.X * 0.3) end end)
		for i = 1, 5 do
			local p, a = pts[i + 1], i * 2.4
			local d = ring(a, 1)
			local s = V(-d.Z, 0, d.X) * 0.02
			b:tri(p + d * 0.02 + s, p + d * 0.02 - s, p + d * 0.12 + UP * 0.025, rgb(224, 120, 110)) b:tri(p + d * 0.02 + UP * 0.03, p + d * 0.02 - UP * 0.03, p + d * 0.12 + UP * 0.025, rgb(180, 70, 80))
		end
	end }

	------------------------------------------------------------ Tomato Plant
	D.ptStake = { 351, function(b) -- a stick with a pointed foot, 1 high, two strings around it
		b.jit = 0.05
		b:lathe(O, { { -0.03, 0.02 }, { 0.5, 0.0215, 0.1 }, { 0.985, 0.02, 0.05 }, { 1, 0.015 } }, 6, { straight = true, col = wood() })
		for _, y in ipairs({ 0.36, 0.7 }) do b:lathe(V(0.014, y, 0.02), { { -0.008, 0.045 }, { 0.008, 0.045 } }, 8, { straight = true, col = rgb(246, 226, 170) }) end
	end }
	D.ptTomatoStem = { 352, function(b) -- a wavy stalk, 1 high, with six short arms: nr i at height 0.3 + i * 0.125, turned by i * 2.4
		b.jit = 0.035
		local function p(k) return V(sin(k * 7) * 0.022, k, cos(k * 6) * 0.02 - 0.02) end
		local pts = {} for i = 0, 12 do pts[i + 1] = p(i / 12) end
		local function green(k) local c = mix(rgb(52, 122, 46), rgb(136, 204, 78), k) return function(_, n) return mix(c, rgb(30, 84, 40), 0.15 - n.X * 0.25) end end
		tube(b, pts, function(k) return 0.03 * (1 - k * 0.55) end, 7, green)
		for i = 0, 5 do
			local q, d = p(0.3 + i * 0.125), ring(i * 2.4, 1)
			tube(b, curve(q, q + d * 0.08 + UP * 0.05, q + d * 0.17 + UP * 0.01, 4), function(t) return 0.0135 * (1 - t * 0.5) end, 5, green)
		end
	end }
	return D, H
end
