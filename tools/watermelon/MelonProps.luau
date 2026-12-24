-- MelonProps: the shapes the watermelon's abilities are made of. Built with the map's MeshKit like the vines, so they share one low-poly look.
-- Long pieces start at the origin and point along +Y.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local DARK, LIGHT, PALE = rgb(28, 98, 46), rgb(122, 196, 74), rgb(186, 226, 120)
	local WHITE, PINK, RED, SEED = rgb(236, 248, 206), rgb(255, 122, 126), rgb(244, 58, 82), rgb(38, 24, 26)
	-- the skin: light stripes from pole to pole, their edges zigzag because every ring of points is turned a little. a: angle, y: -1 to 1
	local STRIPES = 8
	local function skin(a, y)
		local u = (a / (2 * pi) * STRIPES) % 1
		return mix(u < 0.25 and LIGHT or u < 0.5 and PALE or DARK, rgb(255, 255, 255), 0.05 + 0.1 * y)
	end
	local TWIST = { 0, 0.1, -0.35, 0.35, -0.3, 0, 0.3, -0.35, 0.35, -0.1, 0 }
	local function turn(k) return TWIST[k] * 2 * pi / (STRIPES * 4) end
	local function ball(a, y, r) local w = math.sqrt(math.max(0, 1 - y * y)) return V(cos(a) * w * r, y * r, sin(a) * w * r) end
	local LAT = { -1, -0.93, -0.76, -0.52, -0.26, 0, 0.26, 0.52, 0.76, 0.93, 1 }

	-- the whole melon, radius 0.5, lightly ridged, with a dried curl on top
	D.wmMelon = { 3, function(b)
		b.jit = 0.03
		local n = STRIPES * 4
		local function pt(k, i) local r = 0.5 * (1 + (i % 4 == 0 and -0.022 or 0.008)) return ball(i / n * 2 * pi + turn(k), LAT[k], r) end
		for k = 1, #LAT - 1 do
			for i = 1, n do
				b:quad(pt(k, i), pt(k, i + 1), pt(k + 1, i + 1), pt(k + 1, i), skin((i + 0.5) / n * 2 * pi, (LAT[k] + LAT[k + 1]) / 2), V(0, 0, 0))
			end
		end
		local p = V(0, 0.48, 0)
		for i = 1, 5 do
			local a = i * 1.3
			local q = V(cos(a) * 0.022 * i, 0.48 + 0.03 * i, sin(a) * 0.022 * i)
			b:box(CFrame.lookAt((p + q) / 2, q), V(0.045 - i * 0.005, 0.045 - i * 0.005, (q - p).Magnitude + 0.02), i % 2 == 0 and rgb(150, 170, 74) or rgb(118, 138, 58))
			p = q
		end
	end }

	-- flesh of a flat cut: rings from the white rind to the middle, seeds in between. at(r, a) gives the point
	local function cut(b, at, n, from, to, away)
		local R = { { 0.5, WHITE }, { 0.462, PINK }, { 0.41, RED }, { 0.2, RED }, { 0.0, PINK } }
		for k = 1, #R - 1 do
			for i = 0, n - 1 do
				local a0, a1 = from + (to - from) * i / n, from + (to - from) * (i + 1) / n
				b:quad(at(R[k][1], a0), at(R[k][1], a1), at(R[k + 1][1], a1), at(R[k + 1][1], a0), k == 3 and mix(RED, PINK, (i % 2) * 0.18) or R[k][2], away)
			end
		end
	end
	local function seed(b, p, along, out, s) -- one that sits in the flesh
		local side = along:Cross(out).Unit
		local top = p + out * 0.02 * s
		local q = { p + along * 0.055 * s, p + side * 0.024 * s - along * 0.012 * s, p - along * 0.034 * s, p - side * 0.024 * s - along * 0.012 * s }
		for i = 1, 4 do b:tri(q[i], q[i % 4 + 1], top, i < 3 and SEED or rgb(70, 46, 44), p - out) end
	end

	-- half a melon, cut open upwards: rind below, flesh on top at y = 0, radius 0.5
	D.wmHalf = { 4, function(b)
		b.jit = 0.03
		local n = STRIPES * 4
		for k = 1, 5 do
			for i = 1, n do
				local a0, a1 = i / n * 2 * pi, (i + 1) / n * 2 * pi
				b:quad(ball(a0 + turn(k), LAT[k], 0.5), ball(a1 + turn(k), LAT[k], 0.5), ball(a1 + turn(k + 1), LAT[k + 1], 0.5), ball(a0 + turn(k + 1), LAT[k + 1], 0.5), skin((a0 + a1) / 2, (LAT[k] + LAT[k + 1]) / 2), V(0, 0, 0))
			end
		end
		cut(b, function(r, a) return V(cos(a) * r, (0.5 - r) * 0.1 * (1 + 0.4 * sin(a * 5)), sin(a) * r) end, n, 0, 2 * pi, V(0, -5, 0))
		for i = 1, 14 do
			local a, r = i * 2.4, i % 2 == 0 and 0.33 or 0.2
			local out = V(cos(a), 0, sin(a))
			seed(b, out * r + V(0, (0.5 - r) * 0.1, 0), -out, V(0, 1, 0), 1.25)
		end
	end }

	-- one eighth of a melon, like a wedge of an orange. It stands on its lower tip at the origin, 1 high, the rind towards +Z
	D.wmWedge = { 5, function(b)
		b.jit = 0.03
		local half = pi / 8
		local mid = V(0, 0.5, 0)
		local n = 4
		local function rim(k, i) return mid + ball(pi / 2 - half + 2 * half * i / n + (i > 0 and i < n and turn(k) or 0), LAT[k], 0.5) end
		for k = 1, #LAT - 1 do
			for i = 0, n - 1 do
				local a0, a1 = 2 * pi / STRIPES * (i + 0.25) / n, 2 * pi / STRIPES * (i + 0.75) / n
				b:quad(rim(k, i), rim(k, i + 1), rim(k + 1, i + 1), rim(k + 1, i), skin((a0 + a1) / 2, (LAT[k] + LAT[k + 1]) / 2), mid)
			end
		end
		for s = -1, 1, 2 do
			local out = V(sin(half) * s, 0, cos(half)) -- along the cut face, away from the middle
			local face = V(cos(half) * s, 0, -sin(half))
			cut(b, function(r, a) return mid + out * cos(a) * r + V(0, sin(a) * r, 0) + face * 0.012 * (0.5 - r) end, 10, -pi / 2, pi / 2, mid - face * 5)
			for i = 1, 6 do
				local a = -1.15 + (i - 1) * 0.46
				local r = i % 2 == 0 and 0.34 or 0.25
				local d = out * cos(a) + V(0, sin(a), 0)
				seed(b, mid + d * r + face * 0.006, -d, face, 1.3)
			end
		end
	end }

	-- a slice as everybody draws it: standing on its rind, 1 wide, the tip up at y = 0.62, thin along Z
	D.wmSlice = { 6, function(b)
		local n, th = 6, 0.085
		local tip = V(0, 0.62, 0)
		local function rim(i, r) local a = (i / n - 0.5) * 1.75 return V(sin(a) * r, 0.62 - cos(a) * r, 0) end
		local R = { { 0.64, DARK }, { 0.585, WHITE }, { 0.545, PINK }, { 0.48, RED } }
		for i = 0, n - 1 do
			b:quad(rim(i, 0.64) + V(0, 0, -th), rim(i + 1, 0.64) + V(0, 0, -th), rim(i + 1, 0.64) + V(0, 0, th), rim(i, 0.64) + V(0, 0, th), i % 2 == 0 and DARK or LIGHT, tip)
			for s = -1, 1, 2 do
				local z, back = V(0, 0, th * s), V(0, 0.3, -5 * s)
				for k = 1, 3 do b:quad(rim(i, R[k][1]) + z, rim(i + 1, R[k][1]) + z, rim(i + 1, R[k + 1][1]) + z, rim(i, R[k + 1][1]) + z, R[k][2], back) end
				b:tri(rim(i, 0.48) + z, rim(i + 1, 0.48) + z, tip + z, mix(RED, PINK, (i % 2) * 0.16), back)
			end
		end
		for _, i in ipairs({ 0, n }) do b:quad(rim(i, 0.64) + V(0, 0, -th), rim(i, 0.64) + V(0, 0, th), tip + V(0, 0, th), tip + V(0, 0, -th), PINK, V(0, 0.2, 0)) end
		for s = -1, 1, 2 do
			for _, q in ipairs({ { -0.2, 0.16 }, { 0, 0.13 }, { 0.2, 0.16 }, { -0.1, 0.27 }, { 0.1, 0.27 }, { 0, 0.4 } }) do seed(b, V(q[1], q[2], th * s), (tip - V(q[1], q[2], 0)).Unit, V(0, 0, s), 1.25) end
		end
	end }

	-- a seed: 1 long, the point at +Y, flat along Z
	D.wmSeed = { 7, function(b)
		local P = { { -0.5, 0.1 }, { -0.36, 0.26 }, { -0.12, 0.33 }, { 0.16, 0.22 }, { 0.5, 0 } }
		local n = 8
		local function pt(k, i) local a = i / n * 2 * pi return V(cos(a) * P[k][2], P[k][1], sin(a) * P[k][2] * 0.5) end
		for k = 1, #P - 1 do for i = 1, n do b:quad(pt(k, i), pt(k, i + 1), pt(k + 1, i + 1), pt(k + 1, i), i % n < 2 and rgb(96, 68, 60) or SEED, V(0, (P[k][1] + P[k + 1][1]) / 2, 0)) end end
		for i = 1, n do b:tri(pt(1, i), pt(1, i + 1), V(0, -0.52, 0), rgb(170, 140, 104), V(0, 1, 0)) end
	end }

	-- a torn lump of flesh
	D.wmChunk = { 8, function(b)
		b:blob(V(0, 0, 0), V(0.5, 0.4, 0.44), 0.22, 1, function(p, n) return n.Y > 0.6 and PINK or p.Y < -0.2 and rgb(212, 36, 64) or RED end)
		seed(b, V(0.05, 0.37, 0.1), V(0, 0, 1), V(0, 1, 0), 2.4)
		seed(b, V(-0.2, 0.3, -0.14), V(1, 0, 0), V(0, 1, 0), 2.4)
	end }

	-- a broken bit of rind, curved
	D.wmRind = { 9, function(b)
		local n = 4
		local function pt(i, k, d) local a, e = (i / n - 0.5) * 1.5, (k / 2 - 0.5) * (1 - 0.18 * abs(i - 2)) return V(sin(a) * (0.6 - d), e, cos(a) * (0.6 - d) - 0.45) end
		for i = 0, n - 1 do
			for k = 0, 1 do
				b:quad(pt(i, k, 0), pt(i + 1, k, 0), pt(i + 1, k + 1, 0), pt(i, k + 1, 0), (i + k) % 3 == 0 and LIGHT or DARK, V(0, 0, -0.8))
				b:quad(pt(i, k, 0.09), pt(i + 1, k, 0.09), pt(i + 1, k + 1, 0.09), pt(i, k + 1, 0.09), (i + k) % 2 == 0 and WHITE or PINK, V(0, 0, 3))
			end
			for _, k in ipairs({ 0, 2 }) do b:quad(pt(i, k, 0), pt(i + 1, k, 0), pt(i + 1, k, 0.09), pt(i, k, 0.09), WHITE) end
		end
		for _, i in ipairs({ 0, n }) do for k = 0, 1 do b:quad(pt(i, k, 0), pt(i, k + 1, 0), pt(i, k + 1, 0.09), pt(i, k, 0.09), WHITE) end end
	end }

	-- the barrels of the minigun: six hollow stalks around a middle one, 1 long from the origin, radius 0.5
	D.wmBarrel = { 10, function(b)
		local function tube(x, z, r, y0, y1, c1, c2, turn)
			local n = 7
			local o = V(x, 0, z)
			local function pt(i, y, k) local a = i / n * 2 * pi + turn return o + V(cos(a) * r * k, y, sin(a) * r * k) end
			local rings = { { y0, 1 }, { y1 * 0.3, 1 }, { y1 * 0.32, 1.18 }, { y1 * 0.37, 1 }, { y1 * 0.66, 1 }, { y1 * 0.68, 1.18 }, { y1 * 0.73, 1 }, { y1 - 0.07, 1 }, { y1 - 0.05, 1.28 }, { y1, 1.24 }, { y1, 0.72 }, { y1 - 0.14, 0.62 } }
			for k = 1, #rings - 1 do
				local c = k >= 10 and (k == 10 and rgb(255, 246, 214) or rgb(34, 20, 22)) or k == 8 or k == 9 and c2 or (k == 2 or k == 3 or k == 5 or k == 6) and c2 or c1
				if type(c) == "boolean" then c = c2 end
				for i = 1, n do b:quad(pt(i, rings[k][1], rings[k][2]), pt(i + 1, rings[k][1], rings[k][2]), pt(i + 1, rings[k + 1][1], rings[k + 1][2]), pt(i, rings[k + 1][1], rings[k + 1][2]), mix(c, rgb(255, 255, 255), i % 2 * 0.07), k >= 11 and o + V(0, y1, 0) + V(cos(i / n * 6.28), 0, sin(i / n * 6.28)) or o + V(0, (rings[k][1] + rings[k + 1][1]) / 2 - (k == 10 and 1 or 0), 0)) end
			end
		end
		for i = 1, 6 do
			local a = i / 6 * 2 * pi
			tube(cos(a) * 0.34, sin(a) * 0.34, 0.135, 0, 1, i % 2 == 0 and rgb(88, 172, 62) or rgb(60, 142, 56), rgb(170, 220, 96), a)
		end
		tube(0, 0, 0.17, 0, 0.86, RED, PINK, 0)
	end }
	return D
end
