-- BossProps: the shapes of both bosses and of their attacks. Built with the same MeshKit as the map, so they share its low-poly look.
-- Body pieces are drawn around the centre of the block they are fastened to; -Z is the front.
local V, rgb = Vector3.new, Color3.fromRGB
local A = CFrame.Angles
return function(K)
	local D = {}
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local function crystal(b, p, dir, len, r, c1, c2) -- six sided, grows from p along dir
		dir = dir.Unit
		local side = dir:Cross(math.abs(dir.Y) > 0.9 and V(1, 0, 0) or V(0, 1, 0)).Unit
		local M = CFrame.fromMatrix(p, side, dir)
		local old = b.cf
		b.cf = old and old * M or M
		local inv = b.cf:Inverse()
		local function shaded(q, n) return mix(c1, c2, (inv * q).Y / len + math.abs(n.X + n.Z * 0.6) * 0.18) end
		b:lathe(V(0, 0, 0), { { 0, r * 0.72, 0.05 }, { len * 0.66, r, 0.08 }, { len, 0.02 } }, 6, { straight = true, col = shaded, top = false, bottom = true })
		b.cf = old
	end
	local function horn(b, pts, r0, c1, c2, n, tip) -- a tapering tube through points
		n = n or 6
		local rings = {}
		for i, p in ipairs(pts) do
			local d = ((pts[i + 1] or p) - (pts[i - 1] or p)).Unit
			local s = d:Cross(math.abs(d.Y) > 0.92 and V(0, 0, 1) or V(0, 1, 0)).Unit
			local u = s:Cross(d)
			local r = r0 * (1 - ((i - 1) / (#pts - 1)) ^ 1.3 * (1 - (tip or 0.03)))
			rings[i] = {}
			for k = 1, n do local a = k / n * math.pi * 2 rings[i][k] = p + (s * math.cos(a) + u * math.sin(a)) * r end
		end
		for i = 1, #pts - 1 do
			local mid = (pts[i] + pts[i + 1]) / 2
			for k = 1, n do local j = k % n + 1 b:quad(rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k], mix(c1, c2, i / #pts), mid) end
		end
	end
	local function curve(p0, p1, p2, n) local t = {} for i = 0, n do local k = i / n t[i + 1] = p0:Lerp(p1, k):Lerp(p1:Lerp(p2, k), k) end return t end
	local function tatter(b, y1, y2, r1, r2, n, c1, c2, sz, from, to, deep) -- folded cloth hanging down, torn at the edge
		from, to = from or 0, to or 2 * math.pi
		local full = to - from > 6.2
		local rows, cols = 5, n
		local g = {}
		for i = 0, rows do
			g[i] = {}
			local k = i / rows
			for j = 0, cols do
				local jj = full and j % cols or j
				local a = from + jj / cols * (to - from)
				local fold = (jj % 2 == 0 and 1.07 or 0.9)
				local rr = (r1 + (r2 - r1) * k ^ 1.25) * (1 + (fold - 1) * (0.35 + k))
				local y = y1 + (y2 - y1) * k
				if i == rows then y += (math.noise(jj * 1.7, 3.3) * 1.6 + (jj % 2 == 0 and -0.5 or 0.55)) * (deep or 1) end
				g[i][j] = V(math.sin(a) * rr, y, math.cos(a) * rr * (sz or 1))
			end
		end
		for i = 0, rows - 1 do
			for j = 0, cols - 1 do b:quad(g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j], mix(c1, c2, (i + (j % 2) * 0.7) / rows), V(0, (g[i][j].Y + g[i + 1][j].Y) / 2, 0)) end
		end
	end

	------------------------------------------------------------ Malakor
	local DARK, CLOTH, FOLD, VIO, PALE, METAL = rgb(20, 14, 32), rgb(40, 25, 66), rgb(74, 44, 118), rgb(150, 78, 220), rgb(206, 182, 236), rgb(62, 54, 84)
	D.mkBody = { 3, function(b)
		b:lathe(V(0, 0, 0), { { -3.1, 1.9, 0.02, FOLD }, { -2.3, 1.75, 0.02, DARK }, { -0.4, 2.35, 0.04, CLOTH }, { 1.7, 2.75, 0.04, CLOTH }, { 2.8, 2.2, 0.04, FOLD }, { 3.2, 1.2 } }, 10, { sz = 0.78, col = CLOTH })
		tatter(b, -2.6, -8.3, 1.85, 4.3, 22, CLOTH, DARK, 0.92)
		tatter(b, -2.4, -6.6, 2.0, 3.3, 9, FOLD, CLOTH, 0.95, math.pi - 0.75, math.pi + 0.75, 1.3) -- front panel
		b:lathe(V(0, -2.45, 0), { { -0.32, 2.12, 0, METAL }, { 0.32, 2.12, 0, PALE } }, 12, { sz = 0.82, straight = true, col = METAL, bottom = true })
		for s = -1, 1, 2 do -- crossed bands and the high collar
			b:quad(V(s * 2.2, 2.5, -1.45), V(s * 1.55, 2.75, -1.55), V(-s * 0.7, -2.2, -1.72), V(-s * 1.35, -2.2, -1.62), VIO)
			for i = 0, 3 do
				local a, c = math.rad(28 + i * 34) * s, math.rad(28 + (i + 1) * 34) * s
				local lo, hi = 1.55, 2.6 + i * 0.12
				b:quad(V(math.sin(a) * lo, 2.5, math.cos(a) * lo), V(math.sin(c) * lo, 2.5, math.cos(c) * lo), V(math.sin(c) * hi, 4.5 - i * 0.55, math.cos(c) * hi), V(math.sin(a) * hi, 5.4 - i * 0.6, math.cos(a) * hi), i % 2 == 0 and FOLD or CLOTH, V(0, 9, -9))
			end
		end
	end }
	D.mkHead = { 5, function(b)
		local prof = { { -1.75, 1.75, 0.05 }, { -0.9, 2.05, 0.2 }, { 0.5, 2.0, 0.25 }, { 1.6, 1.35, 0.1 }, { 2.7, 0.35, -0.55 } } -- z, radius, lift
		local g, n = {}, 10
		for i, p in ipairs(prof) do
			g[i] = {}
			for j = 0, n do
				local a = math.rad(-138 + 276 * j / n)
				g[i][j] = V(math.sin(a) * p[2] * 0.92, math.cos(a) * p[2] * 1.12 + p[3] + (i == 1 and j == n / 2 and -0.55 or 0), p[1] - (i == 1 and math.abs(math.cos(a)) * 0.35 or 0))
			end
		end
		for i = 1, #prof - 1 do for j = 0, n - 1 do b:quad(g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j], i == 1 and FOLD or mix(CLOTH, DARK, i / 6), V(0, 0, 0)) end end
		b:blob(V(0, 0, 0.1), V(1.45, 1.75, 1.35), 0.05, 1, rgb(7, 4, 14))
		for s = -1, 1, 2 do
			horn(b, curve(V(s * 1.45, 0.9, -0.3), V(s * 4.3, 1.4, -0.4), V(s * 3.1, 5.6, 0.7), 8), 0.62, rgb(52, 38, 78), PALE, 6)
			horn(b, curve(V(s * 1.5, 0.1, 0), V(s * 2.9, 0.1, -0.4), V(s * 3.0, 1.9, -1.0), 5), 0.32, rgb(52, 38, 78), PALE, 5)
		end
	end }
	D.mkEyes = { 1, function(b)
		for s = -1, 1, 2 do b:quad(V(s * 0.28, 0.0, -1.42), V(s * 0.72, 0.42, -1.34), V(s * 1.12, 0.62, -1.12), V(s * 0.72, 0.02, -1.36), rgb(255, 255, 255)) end
	end }
	D.mkCore = { 1, function(b)
		b:lathe(V(0, 0.9, -1.95), { { -0.95, 0.03 }, { 0, 0.62, 0 }, { 0.95, 0.03 } }, 6, { straight = true, sz = 0.6, col = rgb(255, 255, 255) })
		b:lathe(V(0, -2.45, -1.75), { { -0.45, 0.03 }, { 0, 0.42, 0 }, { 0.45, 0.03 } }, 4, { straight = true, sz = 0.6, col = rgb(230, 200, 255) })
	end }
	D.mkArm = { 7, function(b)
		tatter(b, 2.7, -2.1, 0.85, 1.9, 12, FOLD, DARK, 1, nil, nil, 0.7)
		b:blob(V(0, 2.4, 0), V(1.15, 1, 1.15), 0.08, 1, CLOTH)
		b:lathe(V(0, -2.7, 0), { { -0.9, 0.62, 0.05 }, { 0.4, 0.55, 0.05 }, { 1.6, 0.5, 0.05 } }, 6, { col = PALE, bottom = true })
		for i = 0, 3 do local x = -0.55 + i * 0.37 horn(b, curve(V(x, -3.4, -0.2), V(x * 1.7, -4.4, -0.75), V(x * 1.4, -5.2, 0.1), 4), 0.2, PALE, rgb(92, 40, 150), 5) end
		horn(b, curve(V(0.1, -3.0, 0.4), V(0.2, -3.9, 1.1), V(0.1, -4.5, 0.6), 4), 0.2, PALE, rgb(92, 40, 150), 5)
	end }
	D.mkPauldron = { 9, function(b) -- drawn for the +X shoulder, turned round for the other
		for i = 0, 2 do b:lathe(V(0.3 + i * 0.28, 2.75 - i * 0.62, 0), { { -0.5, 1.75 - i * 0.12, 0.03, METAL }, { 0.1, 1.5 - i * 0.12, 0.03, i == 0 and VIO or METAL }, { 0.75, 0.5 } }, 8, { col = METAL, peak = 0.1 }) end
		for i = -1, 1 do horn(b, curve(V(0.7, 3.1, i * 0.8), V(2.1, 3.9, i * 1.3), V(2.0 - math.abs(i) * 0.3, 5.6 - math.abs(i) * 0.9, i * 1.6), 5), 0.4, METAL, PALE, 5) end
	end }
	D.mkCape = { 11, function(b)
		tatter(b, 2.7, -8.6, 2.6, 4.9, 15, FOLD, DARK, 1, -1.15, 1.15, 1.8)
	end }
	D.mkHalo = { 13, function(b) -- broken ring with rays, lies in the XY plane
		for i = 0, 8 do
			local a0, a1 = (i + 0.09) / 9 * 2 * math.pi, (i + 0.8) / 9 * 2 * math.pi
			for k = 0, 2 do
				local p, q = a0 + (a1 - a0) * k / 3, a0 + (a1 - a0) * (k + 1) / 3
				local function at(a, r, z) return V(math.cos(a) * r, math.sin(a) * r, z) end
				for _, z in ipairs({ -0.12, 0.12 }) do b:quad(at(p, 4.1, z), at(q, 4.1, z), at(q, 4.5, z), at(p, 4.5, z), rgb(255, 255, 255), V(0, 0, 0)) end
			end
			local m = (a0 + a1) / 2
			local d, s = V(math.cos(m), math.sin(m), 0), V(-math.sin(m), math.cos(m), 0)
			local l = i % 3 == 0 and 2.1 or 1.0
			b:tri(d * 4.7 + s * 0.3, d * 4.7 - s * 0.3, d * (4.7 + l), rgb(235, 215, 255))
			b:tri(d * 4.7 + s * 0.2, d * 4.7 - s * 0.2, d * 4.3, rgb(235, 215, 255))
		end
	end }

	------------------------------------------------------------ the Colossus
	local ROCK, ROCK2, ICE1, ICE2, SNOW = rgb(72, 100, 138), rgb(48, 70, 104), rgb(70, 150, 214), rgb(214, 244, 255), rgb(238, 247, 255)
	local function stone(q, n) return n.Y > 0.55 and SNOW or mix(ROCK2, ROCK, 0.5 + n.Y * 0.5 + n.X * 0.2) end
	D.coBody = { 21, function(b)
		b:lathe(V(0, 0, 0), { { -3.0, 1.75, 0.06 }, { -1.5, 2.05, 0.07 }, { 0.6, 3.25, 0.08 }, { 2.3, 3.5, 0.08 }, { 3.3, 1.9, 0.06 } }, 9, { sz = 0.8, col = stone, peak = 0.35, bottom = true, shape = 0.07 })
		for s = -1, 1, 2 do
			b:blob(V(s * 1.45, 1.35, -2.05), V(1.45, 1.25, 0.9), 0.1, 1, stone)
			b:blob(V(s * 2.6, 2.9, 0.2), V(1.7, 1.25, 1.7), 0.12, 1, stone)
			b:blob(V(s * 0.75, -1.0, -1.6), V(0.8, 0.6, 0.5), 0.1, 1, stone)
		end
		b:lathe(V(0, -2.9, 0), { { -0.8, 2.0, 0.08 }, { 0.5, 2.3, 0.08 } }, 8, { sz = 0.85, col = ROCK2, bottom = true })
	end }
	D.coIce = { 23, function(b) -- crystals that break out of the back
		for _, q in ipairs({ { 0, 2.4, 1.6, 0, 1, 0.75, 6.4, 0.95 }, { -1.5, 2.2, 1.5, -0.45, 1, 0.75, 5.0, 0.8 }, { 1.5, 2.2, 1.5, 0.45, 1, 0.75, 5.2, 0.8 }, { -2.8, 2.6, 0.9, -0.9, 1, 0.4, 3.9, 0.7 }, { 2.8, 2.6, 0.9, 0.9, 1, 0.4, 3.7, 0.7 }, { 0.7, 0.6, 1.9, 0.2, 0.75, 1, 3.6, 0.7 }, { -0.8, 0.2, 1.9, -0.3, 0.6, 1, 3.2, 0.65 }, { 0, -1.3, 1.7, 0, 0.35, 1, 2.3, 0.55 }, { -3.4, 2.7, -0.4, -1, 0.9, -0.2, 2.6, 0.5 }, { 3.4, 2.7, -0.4, 1, 0.9, -0.2, 2.8, 0.5 } }) do crystal(b, V(q[1], q[2], q[3]), V(q[4], q[5], q[6]), q[7], q[8], ICE1, ICE2) end
	end }
	D.coHead = { 25, function(b)
		b:lathe(V(0, 0, 0), { { -1.5, 0.95, 0.06 }, { -0.5, 1.5, 0.06 }, { 0.7, 1.65, 0.07 }, { 1.4, 1.0, 0.06 } }, 8, { col = stone, peak = 0.2, bottom = true })
		b:box(CFrame.new(0, 0.62, -1.35) * A(math.rad(-14), 0, 0), V(2.6, 0.42, 0.7), ROCK2, 0.8)
		b:box(CFrame.new(0, -0.95, -1.1) * A(math.rad(10), 0, 0), V(1.7, 0.6, 0.8), ROCK, 1.15)
		for i = -2, 2 do crystal(b, V(i * 0.42, -0.95, -1.5), V(i * 0.09, -1, -0.45), 2.3 - math.abs(i) * 0.45, 0.3, ICE2, ICE1) end -- beard
		for i = -2, 2 do crystal(b, V(i * 0.68, 1.0, -0.35 + math.abs(i) * 0.2), V(i * 0.28, 1, 0.05), 2.7 - math.abs(i) * 0.55, 0.4, ICE1, ICE2) end -- crown
	end }
	D.coEyes = { 1, function(b)
		for s = -1, 1, 2 do b:quad(V(s * 0.3, 0.02, -1.62), V(s * 0.42, 0.34, -1.68), V(s * 1.12, 0.42, -1.42), V(s * 1.0, 0.08, -1.46), rgb(255, 255, 255)) end
	end }
	D.coCore = { 1, function(b) -- light in the chest and in the cracks around it
		b:lathe(V(0, 0.75, -2.72), { { -1.25, 0.03 }, { -0.1, 0.72, 0 }, { 1.25, 0.03 } }, 6, { straight = true, sz = 0.7, col = rgb(255, 255, 255) })
		local r = Random.new(4)
		for i = 0, 6 do
			local a = i / 7 * 6.283 + 0.4
			local p, w = V(math.cos(a) * 0.8, 0.75 + math.sin(a) * 1.0, -2.9), 0.13
			for k = 1, 3 do
				local a2 = a + (r:NextNumber() - 0.5) * 1.3
				local q = p + V(math.cos(a2) * 0.62, math.sin(a2) * 0.62, 0.1 * k)
				local s = V(-math.sin(a2), math.cos(a2), 0) * w
				b:quad(p - s, p + s, q + s * 0.6, q - s * 0.6, rgb(225, 248, 255))
				p, w = q, w * 0.6
			end
		end
	end }
	D.coArm = { 27, function(b)
		b:blob(V(0, 2.1, 0), V(1.35, 1.35, 1.35), 0.12, 1, stone)
		b:lathe(V(0, 0, 0), { { -0.2, 1.0, 0.06 }, { 1.6, 0.95, 0.06 } }, 7, { col = ROCK2, bottom = true })
		b:lathe(V(0, 0, 0), { { -3.6, 1.55, 0.08 }, { -2.0, 1.85, 0.08 }, { -0.4, 1.3, 0.08 }, { 0.2, 0.9, 0.05 } }, 8, { col = stone, bottom = true })
		b:blob(V(0, -4.0, -0.15), V(1.65, 1.35, 1.75), 0.1, 1, stone)
		for i = -1, 1 do crystal(b, V(i * 0.85, -4.2, -1.1), V(i * 0.25, -0.45, -1), 1.5, 0.42, ICE1, ICE2) end
		crystal(b, V(0, -1.3, 1.1), V(0, 0.85, 1), 2.7, 0.55, ICE1, ICE2)
		crystal(b, V(0.4, -2.6, 1.3), V(0.2, 0.55, 1), 2.1, 0.45, ICE1, ICE2)
	end }
	D.coLeg = { 29, function(b)
		b:lathe(V(0, 0, 0), { { -1.5, 1.25, 0.08 }, { 0.2, 1.05, 0.08 }, { 2.4, 1.2, 0.08 } }, 7, { col = stone, bottom = true })
		b:lathe(V(0, 0, -0.3), { { -2.3, 1.65, 0.06 }, { -1.4, 1.45, 0.08 }, { -0.9, 0.9, 0.08 } }, 8, { sz = 1.15, col = stone, bottom = true })
		crystal(b, V(0, 0.1, -0.9), V(0, 1, -0.5), 1.7, 0.42, ICE1, ICE2)
	end }

	------------------------------------------------------------ pieces of the attacks
	D.iceSpike = { 31, function(b) -- stands on y = 0
		crystal(b, V(0, -1, 0), V(0.05, 1, 0.03), 11.5, 1.35, ICE1, ICE2)
		for i = 0, 4 do local a = i / 5 * 6.283 + 0.3 crystal(b, V(math.cos(a) * 0.8, -0.8, math.sin(a) * 0.8), V(math.cos(a) * (0.55 + i % 2 * 0.25), 1, math.sin(a) * (0.55 + i % 2 * 0.25)), 5 + (i * 7 % 4), 0.75, ICE1, ICE2) end
	end }
	D.iceShard = { 33, function(b) -- 6 long, points down
		b:lathe(V(0, 0, 0), { { -3.4, 0.02 }, { 1.2, 0.95, 0.08, ICE2 }, { 2.4, 0.03 } }, 6, { straight = true, col = function(q, n) return mix(ICE1, ICE2, 0.4 + n.X * 0.5 + q.Y * 0.08) end })
		b:lathe(V(0.55, 0.5, 0.2), { { -1.6, 0.02 }, { 0.9, 0.5, 0.08 }, { 1.9, 0.03 } }, 5, { straight = true, col = ICE1 })
	end }
	D.icePillar = { 35, function(b) -- the cover you hide behind
		b:lathe(V(0, 0, 0), { { -1, 3.4, 0.1 }, { 2.4, 2.9, 0.1 }, { 6.4, 2.6, 0.1 }, { 8.6, 1.5, 0.1 } }, 8, { col = function(q, n) return n.Y > 0.6 and SNOW or mix(ICE1, ICE2, q.Y / 14 + 0.12 + n.X * 0.25) end, peak = 0.5, shape = 0.08 })
		for i = 0, 5 do local a = i / 6 * 6.283 crystal(b, V(math.cos(a) * 2.2, -0.6, math.sin(a) * 2.2), V(math.cos(a) * 0.45, 1, math.sin(a) * 0.45), 3.5 + (i * 5 % 3) * 1.4, 0.8, ICE1, ICE2) end
	end }
	D.iceTomb = { 37, function(b) -- closes around a player
		b:lathe(V(0, 0, 0), { { -3.6, 2.7, 0.08 }, { -1.5, 2.4, 0.08 }, { 1.8, 2.2, 0.1 }, { 3.6, 1.3, 0.1 } }, 7, { col = function(q, n) return mix(ICE1, ICE2, 0.5 + n.X * 0.4 + n.Y * 0.3) end, peak = 1.1, shape = 0.1, bottom = true })
	end }
	D.tendril = { 39, function(b) -- a claw of the void, stands on y = 0
		horn(b, curve(V(0, -1, 0), V(3.4, 5.5, 0), V(-1.6, 10, 0), 10), 1.15, rgb(12, 6, 24), rgb(120, 52, 196), 7)
		for i = 1, 4 do local k = i / 5 local p = V(0, -1, 0):Lerp(V(3.4, 5.5, 0), k):Lerp(V(3.4, 5.5, 0):Lerp(V(-1.6, 10, 0), k), k) horn(b, { p, p + V(0.9, 0.35, 0) * (1.4 - k), p + V(1.3, 1.1, 0) * (1.4 - k) }, 0.34 * (1.3 - k), rgb(40, 20, 70), rgb(190, 120, 255), 5) end
	end }
	D.debris = { 41, function(b) b:blob(V(0, 0, 0), V(1, 0.8, 0.9), 0.24, 1, function(q, n) return mix(rgb(46, 34, 66), rgb(96, 78, 126), 0.5 + n.Y * 0.5) end) end }
	D.chip = { 43, function(b) b:lathe(V(0, 0, 0), { { -1, 0.02 }, { -0.1, 0.45, 0.15 }, { 0.8, 0.02 } }, 4, { straight = true, sz = 0.45, col = rgb(235, 248, 255) }) end }
	D.crack = { 45, function(b) -- glowing cracks, flat, 10 wide each way
		local r = Random.new(12)
		local function branch(p, a, w, len, n)
			for k = 1, n do
				local a2 = a + (r:NextNumber() - 0.5) * 1.15
				local q = p + V(math.cos(a2), 0, math.sin(a2)) * len * (0.7 + r:NextNumber() * 0.6)
				if q.Magnitude > 10 then return end
				local s, s2 = V(-math.sin(a2), 0, math.cos(a2)) * w, V(-math.sin(a2), 0, math.cos(a2)) * w * 0.72
				b:quad(p - s, p + s, q + s2, q - s2, rgb(255, 255, 255), V(0, -9, 0))
				if n > 3 and r:NextNumber() < 0.5 then branch(q, a2 + (r:NextNumber() < 0.5 and 0.9 or -0.9), w * 0.5, len * 0.7, 3) end
				p, w = q, w * 0.72
			end
		end
		for i = 0, 8 do branch(V(0, 0, 0), i / 9 * 6.283 + r:NextNumber() * 0.4, 0.42, 1.6, 7) end
	end }
	D.slash = { 47, function(b) -- crescent, flat, outer edge at 10, opens towards -Z
		local n = 18
		local function at(i, k) local a = math.rad(-84 + 168 * i / n) local t = math.sin(math.pi * i / n) ^ 0.7 local rr = 10 - (0.05 + 2.9 * t) * k return V(math.sin(a) * rr, 0, -math.cos(a) * rr) end
		for i = 0, n - 1 do
			b:quad(at(i, 0), at(i + 1, 0), at(i + 1, 0.3), at(i, 0.3), rgb(255, 255, 255), V(0, -9, 0))
			b:quad(at(i, 0.3), at(i + 1, 0.3), at(i + 1, 1), at(i, 1), rgb(150, 150, 150), V(0, -9, 0))
		end
	end }
	------------------------------------------------------------ for the films (BossFilms)
	-- one petal of the giant ice lotus, 1 high: its foot at the origin, up along +Y, its back towards +Z, the tip bends in again
	local function petalAt(h, x) -- h 0..1, x -1..1
		local w = 0.035 + 0.205 * math.sin(math.pi * math.min(1, h * 1.02) ^ 0.82) ^ 0.85
		if h > 0.985 then w = 0 end
		return V(x * w, h, 0.25 * math.sin(math.pi * h ^ 0.86) - 0.05 * h ^ 3 - (x * x) * w * 0.62 + (1 - math.abs(x)) * 0.016)
	end
	D.icePetal = { 51, function(b)
		b.jit = 0
		local foot, mid, tip = rgb(240, 253, 255), rgb(112, 208, 255), rgb(38, 104, 232)
		local function col(h, x) return mix(h < 0.42 and mix(foot, mid, h / 0.42) or mix(mid, tip, (h - 0.42) / 0.58), rgb(214, 244, 255), math.abs(x) ^ 4 * 0.45) end
		local rows, cols = 11, 6
		for i = 0, rows - 1 do
			for j = 0, cols - 1 do
				local h0, h1, x0, x1 = i / rows, (i + 1) / rows, j / cols * 2 - 1, (j + 1) / cols * 2 - 1
				local p, q, r, s = petalAt(h0, x0), petalAt(h0, x1), petalAt(h1, x1), petalAt(h1, x0)
				local function lit(a, c, d) return (c - a):Cross(d - a).Unit end
				if (q - p):Cross(r - p).Magnitude > 1e-5 then b:blade(p, q, r, col(h0, x0), col(h0, x1), col(h1, x1), lit(p, q, r)) end
				if (r - p):Cross(s - p).Magnitude > 1e-5 then b:blade(p, r, s, col(h0, x0), col(h1, x1), col(h1, x0), lit(p, r, s)) end
			end
		end
	end }
	D.icePetalEdge = { 52, function(b) -- the shining rim and the veins
		b.jit = 0
		local W = rgb(255, 255, 255)
		local function line(f, n, w0, w1)
			for i = 0, n - 1 do
				local a, c = f(i / n), f((i + 1) / n)
				local side = (c - a):Cross(V(0, 0, 1)).Unit
				local u, v = side * (w0 + (w1 - w0) * i / n), side * (w0 + (w1 - w0) * (i + 1) / n)
				local up = V(0, 0, 0.004)
				b:blade(a - u + up, a + u + up, c + v + up, W, W, W, V(0, 0, 1)) b:blade(a - u + up, c + v + up, c - v + up, W, W, W, V(0, 0, 1))
			end
		end
		for s = -1, 1, 2 do line(function(k) return petalAt(k * 0.99, s) end, 16, 0.005, 0.0035) end
		line(function(k) return petalAt(k * 0.93, 0) end, 12, 0.0045, 0.001)
		for s = -1, 1, 2 do for i = 1, 4 do line(function(k) return petalAt(0.1 + i * 0.13 + k * 0.2, s * k * 0.8) end, 5, 0.0025, 0.0008) end end
	end }
	D.floorCracks = { 53, function(b) -- glowing lines between the plates of a floor, flat, 10 wide each way
		b.jit = 0
		local r, s = Random.new(8), 1.25
		local memo = {}
		local function knot(x, z) -- the corners of a grid of hexagons, pushed about
			local key = math.round(x * 100) .. "," .. math.round(z * 100)
			memo[key] = memo[key] or V(x + (r:NextNumber() - 0.5) * s * 0.75, 0, z + (r:NextNumber() - 0.5) * s * 0.75)
			return memo[key]
		end
		local done = {}
		for q = -8, 8 do
			for w = -8, 8 do
				local cx, cz = s * 1.5 * q, s * math.sqrt(3) * (w + q / 2)
				if cx * cx + cz * cz < 100 then
					for k = 0, 5 do
						local a, c = math.pi / 3 * k, math.pi / 3 * (k + 1)
						local p, t = knot(cx + math.cos(a) * s, cz + math.sin(a) * s), knot(cx + math.cos(c) * s, cz + math.sin(c) * s)
						local m = (p + t) / 2
						local key = math.round(m.X * 100) .. "," .. math.round(m.Z * 100)
						if not done[key] then
							done[key] = true
							local far = m.Magnitude / 10
							if far < 1 and r:NextNumber() > 0.1 + far * 0.3 then
								local side = (t - p):Cross(V(0, 1, 0)).Unit * (0.05 - 0.034 * far) * (0.6 + r:NextNumber() * 0.7)
								local g = 1 - far ^ 2 * 0.85
								b:quad(p - side, p + side, t + side * 0.7, t - side * 0.7, Color3.new(g, g, g), V(0, -9, 0))
							end
						end
					end
				end
			end
		end
	end }
	local HEX = { { 0.1, 1.05 }, { 1.0, 0.92 }, { 2.2, 1.1 }, { 3.2, 0.88 }, { 4.1, 1.04 }, { 5.3, 0.96 } }
	local function hexAt(i, k, y) local h = HEX[(i - 1) % 6 + 1] return V(math.cos(h[1]) * h[2] * k, y, math.sin(h[1]) * h[2] * k) end
	D.plate = { 54, function(b) -- a broken piece of the floor
		for i = 1, 6 do
			b:tri(V(0, 0.14, 0), hexAt(i, 0.95, 0.14), hexAt(i + 1, 0.95, 0.14), rgb(40, 34, 62), V(0, 0, 0))
			b:quad(hexAt(i, 0.95, 0.14), hexAt(i + 1, 0.95, 0.14), hexAt(i + 1, 1, 0.02), hexAt(i, 1, 0.02), rgb(70, 60, 104), V(0, 0, 0))
			b:quad(hexAt(i, 1, 0.02), hexAt(i + 1, 1, 0.02), hexAt(i + 1, 0.55, -0.3), hexAt(i, 0.55, -0.3), rgb(24, 19, 38), V(0, 0, 0))
			b:tri(V(0, -0.42, 0), hexAt(i, 0.55, -0.3), hexAt(i + 1, 0.55, -0.3), rgb(16, 12, 28), V(0, 0, 0))
		end
	end }
	D.plateGlow = { 55, function(b)
		b.jit = 0
		for i = 1, 6 do b:quad(hexAt(i, 0.955, 0.145), hexAt(i + 1, 0.955, 0.145), hexAt(i + 1, 1.0, 0.03), hexAt(i, 1.0, 0.03), rgb(255, 255, 255), V(0, 0, 0)) end
	end }
	local function dome(b, sky) -- a sky of our own, seen from the inside, radius 100
		local rows, cols = { -90, -40, -12, -3, -1.2, -0.45, 0, 0.45, 1.3, 3, 7, 14, 26, 45, 90 }, 40
		local function at(i, j) local e, a = math.rad(rows[i]), j / cols * 2 * math.pi return V(math.cos(e) * math.cos(a), math.sin(e), math.cos(e) * math.sin(a)) * 100 end
		for i = 1, #rows - 1 do
			for j = 0, cols - 1 do
				local p, q, r, s = at(i, j), at(i, j + 1), at(i + 1, j + 1), at(i + 1, j)
				local c, d = sky(rows[i]), sky(rows[i + 1])
				local n = -(p + r).Unit
				local function add(x, y, z, cx, cy, cz)
					if (y - x):Cross(z - x):Dot(n) < 0 then y, z, cy, cz = z, y, cz, cy end
					if (y - x):Cross(z - x).Magnitude > 1e-3 then b.t[#b.t + 1] = { x, y, z, { cx, cy, cz }, n } end
				end
				add(p, q, r, c, c, d)
				add(p, r, s, c, d, d)
			end
		end
	end
	local function sky(line, glow, mid)
		return function(e)
			if e <= -1.2 then return rgb(1, 1, 4) elseif e < 0 then return mix(rgb(1, 1, 4), line, 1 + e / 1.2) elseif e < 1.3 then return mix(line, glow, e / 1.3) elseif e < 14 then return mix(glow, mid, (e - 1.3) / 12.7) end
			return mix(mid, rgb(1, 1, 5), (e - 14) / 32)
		end
	end
	D.skyVoid = { 1, function(b) dome(b, sky(rgb(150, 112, 104), rgb(26, 14, 44), rgb(6, 4, 20))) end }
	D.skyIce = { 1, function(b) dome(b, sky(rgb(120, 190, 235), rgb(18, 44, 84), rgb(6, 18, 48))) end }
	return D
end
