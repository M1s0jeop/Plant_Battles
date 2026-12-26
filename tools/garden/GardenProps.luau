-- GardenProps: the shapes the gardens are made of, in real studs. +X across the garden, +Z towards its back, the ground at 0.
-- Built with the map's MeshKit (BasinKit) like everything else. Uploaded by Build into ReplicatedStorage.GardenAssets, put together by GardenPlots.
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
return function(H)
	local D = {}
	local sin, cos, pi, max, min = math.sin, math.cos, math.pi, math.max, math.min
	local O, UP = V(0, 0, 0), V(0, 1, 0)
	local mix, curve, blade = H.mix, H.curve, H.blade
	local function tube(b, pts, r, n, c) H.tube(b, pts, r, n, type(c) == "function" and function() return c end or c) end
	local function wood(c1, c2) return function(p, n) return mix(c1, c2, 0.42 + n.Y * 0.4 + n.X * 0.12 + n.Z * -0.1 + math.noise(p.X * 1.7, p.Y * 1.3, p.Z * 1.7) * 0.6) end end
	local HONEY, DARK, PALE = wood(rgb(142, 88, 50), rgb(214, 152, 92)), wood(rgb(96, 58, 36), rgb(156, 102, 62)), wood(rgb(190, 136, 84), rgb(244, 200, 138))
	local STONE = function(p, n) return mix(rgb(142, 138, 134), rgb(218, 212, 200), 0.35 + n.Y * 0.45 + n.X * 0.12 + math.noise(p.X * 0.7, p.Y, p.Z * 0.7) * 0.6) end
	local GREEN1, GREEN2 = rgb(58, 138, 44), rgb(158, 222, 84)
	local function earth(p, n) return mix(rgb(78, 47, 30), rgb(142, 92, 56), 0.3 + n.Y * 0.2 + n.Z * 0.45 + n.X * 0.1 + math.noise(p.X * 0.9, p.Y, p.Z * 0.9) * 0.45) end
	local function r(b, a, c) return a + b.rng:NextNumber() * (c - a) end

	local function tuft(b, at, s, n, c1, c2)
		for i = 0, n - 1 do
			local a = i / n * 2 * pi + at.X * 3
			local out = V(cos(a), 0, sin(a))
			local h = s * r(b, 0.75, 1.15)
			blade(b, curve(at + out * 0.06 * s, at + out * 0.16 * s + UP * 0.6 * h, at + out * r(b, 0.3, 0.55) * s + UP * h, 2), V(-out.Z, 0, out.X), function(k) return 0.09 * s * (1 - k) end, 0.2, function(k) return mix(c1 or GREEN1, c2 or GREEN2, k) end)
		end
	end
	local function flower(b, at, s, col, heart, dir) -- five petals around a button
		dir = dir or UP
		local cf = CFrame.lookAlong(at, dir, math.abs(dir.Y) > 0.9 and V(0, 0, 1) or UP)
		for i = 0, 4 do
			local a = i / 5 * 2 * pi
			b:leaf(at, cf:VectorToWorldSpace(V(cos(a), sin(a), -0.35)), s, s * 0.8, 0, col, mix(col, rgb(255, 255, 255), 0.25), 0.15)
		end
		b:blob(at + dir * 0.08 * s, V(0.28, 0.28, 0.28) * s, 0, 0, heart or rgb(255, 214, 70))
	end
	local function stem(b, at, h, s, col) -- a flower on a stalk
		local top = at + V(r(b, -0.12, 0.12), h, r(b, -0.12, 0.12))
		tube(b, { at, top }, 0.05, 3, GREEN1)
		flower(b, top, s, col)
	end

	------------------------------------------------------------ a bed: 14 across, 11.5 deep, soil at 0.8
	D.gdBed = { 501, function(b)
		b.jit = 0.03
		for s = -1, 1, 2 do
			b:box(C(0, 0.42, s * 5.5), V(13.4, 0.84, 0.55), HONEY, 0.985)
			b:box(C(0, 0.93, s * 5.5), V(13.9, 0.2, 0.8), PALE)
			b:box(C(s * 6.75, 0.42, 0), V(0.55, 0.84, 10.6), HONEY, 0.985)
			b:box(C(s * 6.75, 0.93, 0), V(0.8, 0.2, 10.4), PALE)
			for q = -1, 1, 2 do
				b:box(C(s * 6.75, 0.6, q * 5.5), V(1.05, 1.2, 1.05), DARK)
				b:box(C(s * 6.75, 1.28, q * 5.5), V(1.25, 0.18, 1.25), PALE, 0.8)
			end
		end
		local nz, nx = 14, 8
		local pts = {}
		for i = 0, nz do
			pts[i] = {}
			for j = 0, nx do
				local edge = i == 0 or i == nz
				pts[i][j] = V(-6.55 + j / nx * 13.1, edge and 0.74 or 0.8 + (i % 2 == 0 and 0.1 or -0.1) + r(b, -0.03, 0.03), -5.3 + i / nz * 10.6 + (edge and 0 or r(b, -0.07, 0.07)))
			end
		end
		for i = 0, nz - 1 do for j = 0, nx - 1 do
			b:quad(pts[i][j], pts[i][j + 1], pts[i + 1][j + 1], pts[i + 1][j], earth, V(0, -50, 0))
		end end
		for _ = 1, 12 do b:blob(V(r(b, -6, 6), 0.84, r(b, -4.8, 4.8)), V(1, 0.7, 1) * r(b, 0.13, 0.26), 0.15, 0, earth) end
	end }

	------------------------------------------------------------ what is there before: weeds, stones, an old stump
	local function wild(b, seed)
		b.jit = 0.06
		local n = 14
		local function edge(i) local a = i / n * 2 * pi return V(cos(a) * 6.6 * (1 + math.noise(i % n * 0.9, seed) * 0.35), 0, sin(a) * 5.2 * (1 + math.noise(i % n * 0.9, seed + 7) * 0.35)) end
		local function ground(p) return mix(rgb(104, 88, 48), rgb(134, 154, 66), 0.5 + math.noise(p.X * 0.35, p.Z * 0.35, seed) * 1.4) end
		for i = 0, n - 1 do
			local p, q = edge(i), edge(i + 1)
			local h1, h2 = V(0, 0.3 + (i % 3) * 0.06, 0), V(0, 0.3 + ((i + 1) % n % 3) * 0.06, 0)
			b:quad(p - UP * 0.1, q - UP * 0.1, q * 0.72 + h2, p * 0.72 + h1, ground, V(0, -9, 0))
			b:tri(p * 0.72 + h1, q * 0.72 + h2, V(0, 0.42, 0), ground, V(0, -9, 0))
		end
		for i = 1, 19 do
			local a, d = i * 2.4 + seed, math.sqrt(i / 19)
			tuft(b, V(cos(a) * d * 5.7, 0.15, sin(a) * d * 4.4), r(b, 1.0, 2.1), 5, rgb(64, 120, 44), i % 3 == 0 and rgb(214, 210, 104) or rgb(148, 196, 76))
		end
		for i, q in ipairs({ { 3.6, 1.6, 1.15 }, { -4.4, -2.2, 0.8 }, { 4.6, 0.5, 0.55 }, { -1.2, 3.4, 0.62 } }) do
			b:blob(V(q[1] * (seed % 2 == 0 and 1 or -1), 0.25, q[2]), V(1.15, 0.85, 1) * q[3], 0.2, 0, STONE, -0.4)
		end
		for i = 1, 5 do
			local a = i * 1.7 + seed
			stem(b, V(cos(a) * 3.4, 0.3, sin(a) * 2.9), r(b, 1.1, 1.7), 0.34, i % 2 == 0 and rgb(255, 212, 60) or rgb(244, 240, 226))
		end
	end
	D.gdWild1 = { 502, function(b) -- with a stump
		wild(b, 2)
		b:lathe(V(-0.4, 0.2, -0.4), { { 0, 1.5, 0.12 }, { 0.5, 1.05, 0.06 }, { 1.5, 0.95, 0.04 } }, 9, { col = DARK, topCol = rgb(222, 178, 120), peak = 0 })
		for i = 0, 2 do local a = i * 2.1 + 0.5 tube(b, curve(V(-0.4, 0.5, -0.4), V(-0.4 + cos(a) * 1.4, 0.6, -0.4 + sin(a) * 1.4), V(-0.4 + cos(a) * 2.3, 0.15, -0.4 + sin(a) * 2.3), 3), function(k) return 0.34 * (1 - k * 0.8) end, 5, DARK) end
	end }
	D.gdWild2 = { 503, function(b) -- with a fallen branch
		wild(b, 5)
		tube(b, curve(V(-3.6, 0.7, 1.2), V(0, 1.15, -0.2), V(3.4, 0.6, -1.6), 5), function(k) return 0.42 * (1 - k * 0.6) end, 6, DARK)
		tube(b, curve(V(0.2, 0.95, -0.3), V(0.7, 1.9, 0.4), V(1.6, 2.5, 0.9), 3), function(k) return 0.2 * (1 - k * 0.8) end, 5, DARK)
	end }

	------------------------------------------------------------ the path: 6 across, 13 long
	D.gdPath = { 504, function(b)
		b.jit = 0.04
		b:box(C(0, 0.02, 0), V(6, 0.1, 13), function(p) return mix(rgb(150, 122, 84), rgb(186, 158, 112), 0.5 + math.noise(p.X, p.Z, 3)) end)
		local rows, zs = 7, {}
		for i = 0, rows do zs[i] = -6.5 + i * 13 / rows end
		for i = 0, rows - 1 do
			local cut = { -2.95, i % 2 == 0 and r(b, -1.2, -0.7) or r(b, 0.5, 1.1), 2.95 }
			if i % 3 == 1 then cut = { -2.95, r(b, -1.3, -0.9), r(b, 0.7, 1.2), 2.95 } end
			for k = 1, #cut - 1 do
				local x0, x1, z0, z1, h = cut[k] + 0.13, cut[k + 1] - 0.13, zs[i] + 0.13, zs[i + 1] - 0.13, r(b, 0.15, 0.23)
				local c = r(b, 0.2, 0.42) -- cut corners
				local base = { V(x0 + c, 0, z0), V(x1 - c * 0.7, 0, z0), V(x1, 0, z0 + c), V(x1, 0, z1 - c), V(x1 - c, 0, z1), V(x0 + c * 0.7, 0, z1), V(x0, 0, z1 - c), V(x0, 0, z0 + c * 0.8) }
				local mid = V((x0 + x1) / 2, 0, (z0 + z1) / 2)
				local shade = r(b, -0.16, 0.16)
				local function col(p, n) return mix(rgb(158, 150, 140), rgb(230, 222, 204), 0.5 + shade + (n.Y > 0.9 and 0.12 or -0.35)) end
				for q = 1, 8 do
					local p1, p2 = base[q], base[q % 8 + 1]
					local t1, t2 = mid:Lerp(p1, 0.93) + V(0, h, 0), mid:Lerp(p2, 0.93) + V(0, h, 0)
					b:quad(p1, p2, t2, t1, col, mid - UP)
					b:tri(t1, t2, mid + V(0, h + 0.02, 0), col, mid - UP * 5)
				end
			end
		end
	end }
	D.gdLane = { 505, function(b) -- stepping stones in the grass, 10 long
		b.jit = 0.04
		for i = 0, 2 do
			local x, w = (i % 2 == 0 and -0.45 or 0.5), r(b, 1.35, 1.6)
			b:lathe(V(x, -0.1, -3.4 + i * 3.4), { { 0, w, 0.08 }, { 0.2, w * 0.97, 0.05 }, { 0.28, w * 0.82, 0.05 } }, 8, { col = STONE, sz = 0.82, shape = 0.1 })
		end
	end }

	------------------------------------------------------------ the fence: a panel 6.5 long, and its post
	D.gdFence = { 506, function(b)
		b.jit = 0.05
		for _, y in ipairs({ 0.95, 2.05 }) do b:box(C(0, y, 0.18) * A(0, 0, y > 1 and 0.012 or -0.01), V(6.5, 0.36, 0.2), DARK) end
		for i = 0, 4 do
			local x, h = -2.6 + i * 1.3, 2.35 + (i * 3 % 5) * 0.07
			local cf = C(x, 0.25, -0.02) * A(0, 0, ((i * 7 % 5) - 2) * 0.014)
			b:box(cf * C(0, h / 2, 0), V(0.72, h, 0.24), HONEY)
			b:box(cf * C(0, h + 0.2, 0), V(0.72, 0.4, 0.24), PALE, 0.32)
		end
	end }
	D.gdPost = { 507, function(b)
		b.jit = 0.04
		b:box(C(0, 1.7, 0), V(0.92, 3.4, 0.92), HONEY, 0.94)
		b:box(C(0, 3.5, 0), V(1.2, 0.24, 1.2), DARK)
		b:box(C(0, 3.84, 0), V(1.0, 0.46, 1.0), PALE, 0.3)
	end }

	------------------------------------------------------------ the gate: an arbour with ivy, 8 wide inside
	D.gdGate = { 508, function(b)
		b.jit = 0.04
		local tops = {}
		for z = -1, 1, 2 do
			for s = -1, 1, 2 do
				b:box(C(s * 4.55, 3.7, z * 0.95), V(0.8, 7.4, 0.8), HONEY, 0.96)
				b:blob(V(s * 4.55, 0.15, z * 0.95), V(0.85, 0.5, 0.85), 0.12, 0, STONE, -0.3)
			end
			local arc = curve(V(-4.95, 7.2, z * 0.95), V(0, 12.2, z * 0.95), V(4.95, 7.2, z * 0.95), 8)
			tube(b, arc, 0.42, 6, HONEY)
			tops = arc
		end
		for i, p in ipairs(tops) do if i > 1 and i < #tops then b:box(C(p.X, p.Y + 0.42, 0) * A(0, 0, -(p.X) * 0.16), V(0.55, 0.22, 3.1), PALE) end end
		for s = -1, 1, 2 do for _, y in ipairs({ 1.6, 3.2, 4.8, 6.4 }) do b:box(C(s * 4.55, y, 0), V(0.24, 0.24, 1.6), DARK) end end
		-- ivy: up one post and over the top, a little on the other side
		local function ivy(p, n) for _ = 1, n do
			local d = V(r(b, -1, 1), r(b, -0.7, 0.6), r(b, -1, 1)).Unit
			local v = r(b, 0, 1)
			b:leaf(p + d * 0.35, d + V(0, -0.35, 0), r(b, 0.75, 1.15), r(b, 0.6, 0.85), 0.15, mix(GREEN1, GREEN2, v * 0.7), mix(GREEN1, GREEN2, 0.2 + v * 0.8), 0.2)
		end end
		for i = 0, 7 do ivy(V(-4.55, 0.9 + i * 0.85, i % 2 == 0 and -0.95 or 0.95), 5) end
		for i, p in ipairs(tops) do ivy(p + V(0, 0.45, i % 2 == 0 and -0.3 or -1.6), i < 6 and 8 or 4) end
		for i = 0, 2 do ivy(V(4.55, 5 + i * 0.9, i % 2 == 0 and -0.95 or 0.95), 4) end
		local cols = { rgb(255, 150, 190), rgb(255, 214, 92), rgb(255, 246, 236), rgb(255, 122, 122) }
		for i, p in ipairs(tops) do flower(b, p + V(r(b, -0.3, 0.3), 0.75, i % 2 == 0 and -2.35 or -1.9), 0.55, cols[i % 4 + 1], nil, V(0, 0.55, -1).Unit) end
		for i = 0, 3 do flower(b, V(-4.6 + (i % 2) * 0.3, 1.8 + i * 1.6, -1.6), 0.46, cols[(i + 1) % 4 + 1], nil, V(-0.2, 0.2, -1).Unit) end
		for s = -1, 1, 2 do -- lantern frames, the light is a piece of its own
			local at = V(s * 3.3, 6.75, -0.95)
			tube(b, { at + V(0, 1.75, 0), at + V(0, 0.7, 0) }, 0.06, 4, rgb(70, 66, 74))
			b:box(C(at + V(0, 0.62, 0)), V(1.1, 0.22, 1.1), rgb(78, 72, 82), 0.45)
			b:box(C(at + V(0, -0.52, 0)), V(0.95, 0.16, 0.95), rgb(78, 72, 82))
			for q = 0, 3 do local a = q * pi / 2 + pi / 4 b:box(C(at + V(cos(a) * 0.54, 0.02, sin(a) * 0.54)), V(0.12, 1.05, 0.12), rgb(70, 66, 74)) end
		end
	end }
	D.gdGlow = { 509, function(b) for s = -1, 1, 2 do b:box(C(s * 3.3, 6.77, -0.95), V(0.62, 0.92, 0.62), rgb(255, 255, 255)) end end }
	D.gdBunting = { 510, function(b) -- little flags across the gate
		b.jit = 0.03
		local line = curve(V(-4.2, 7.6, -1.45), V(0, 5.9, -1.45), V(4.2, 7.6, -1.45), 8)
		tube(b, line, 0.05, 3, rgb(250, 240, 214))
		local cols = { rgb(255, 98, 92), rgb(255, 204, 64), rgb(98, 206, 100), rgb(92, 176, 255) }
		for i = 1, #line - 1 do
			local p, q = line[i]:Lerp(line[i + 1], 0.1), line[i]:Lerp(line[i + 1], 0.9)
			b:tri(p, q, (p + q) / 2 - V(0, 0.95, 0.08), cols[i % 4 + 1])
		end
	end }
	D.gdPlanter = { 511, function(b) -- 4.4 across
		b.jit = 0.04
		b:box(C(0, 0.55, 0), V(4.2, 1.1, 1.3), HONEY, 1.04)
		b:box(C(0, 1.12, 0), V(4.6, 0.2, 1.65), PALE)
		b:box(C(0, 1.2, 0), V(4, 0.14, 1.1), earth)
		for s = -1, 1, 2 do b:box(C(s * 1.7, 0.08, 0), V(0.4, 0.2, 1.5), DARK) end
		local cols = { rgb(255, 132, 160), rgb(255, 208, 72), rgb(255, 250, 240), rgb(255, 146, 82), rgb(190, 140, 255) }
		for i = 0, 6 do
			local x = -1.75 + i * 0.58
			tuft(b, V(x, 1.2, (i % 2 - 0.5) * 0.4), 0.75, 5)
			stem(b, V(x + 0.1, 1.2, (i % 2 - 0.5) * 0.5), r(b, 0.75, 1.2), 0.38, cols[i % 5 + 1])
		end
	end }

	------------------------------------------------------------ the sign that opens the next bed
	D.gdSign = { 512, function(b)
		b.jit = 0.04
		b:box(C(0, 1.9, 0.1) * A(0, 0, 0.02), V(0.55, 3.8, 0.45), DARK)
		b:box(C(0, 3.35, -0.2) * A(0, 0, -0.03), V(4.4, 1.05, 0.3), HONEY)
		b:box(C(0.05, 2.3, -0.2) * A(0, 0, 0.025), V(4.1, 0.95, 0.3), PALE)
		tuft(b, V(-0.5, 0, 0.2), 0.8, 5) tuft(b, V(0.6, 0, -0.1), 0.6, 5)
		-- a spade leans on it
		local cf = C(2.35, 0.1, -0.35) * A(-0.12, 0, 0.16)
		tube(b, { cf * V(0, 0.9, 0), cf * V(0, 3.4, 0) }, 0.1, 5, PALE)
		b:box(cf * C(0, 3.5, 0), V(0.75, 0.2, 0.24), DARK)
		b:box(cf * C(0, 0.45, 0) * A(pi, 0, 0), V(0.85, 1.15, 0.12), rgb(172, 184, 200), 0.72)
	end }

	------------------------------------------------------------ what a bigger garden brings along
	D.gdBarrel = { 513, function(b) -- rain barrel and watering can
		b.jit = 0.04
		b:lathe(O, { { 0, 1.0, 0.01 }, { 0.75, 1.2, 0.01 }, { 1.65, 1.2, 0.01 }, { 2.45, 1.02, 0.01 } }, 12, { col = HONEY, straight = true, top = false })
		for _, y in ipairs({ 0.55, 1.85 }) do b:lathe(V(0, y, 0), { { 0, 1.21, 0 }, { 0.22, 1.21, 0 } }, 12, { col = rgb(88, 92, 108), straight = true, top = false }) end
		b:lathe(V(0, 2.15, 0), { { 0, 0.98, 0 }, { 0.03, 0.9, 0 } }, 12, { col = rgb(92, 190, 236), topCol = rgb(150, 226, 250), straight = true })
		local at = V(1.9, 0, -0.5)
		local tin = function(p, n) return mix(rgb(72, 150, 88), rgb(140, 220, 132), 0.4 + n.Y * 0.4 + n.X * 0.2) end
		b:lathe(at, { { 0, 0.55, 0 }, { 0.95, 0.48, 0 } }, 9, { col = tin, topCol = rgb(110, 196, 236), straight = true })
		tube(b, { at + V(0.4, 0.3, 0), at + V(1.1, 1.05, 0) }, 0.11, 5, tin)
		b:lathe(at + V(1.12, 1.0, 0), { { 0, 0.12, 0 }, { 0.16, 0.26, 0 } }, 7, { col = rgb(255, 208, 84), straight = true })
		tube(b, curve(at + V(-0.45, 0.25, 0), at + V(-1.3, 1.0, 0), at + V(-0.2, 1.25, 0), 5), 0.08, 5, tin)
	end }
	D.gdBarrow = { 514, function(b) -- a wheelbarrow with the harvest
		b.jit = 0.04
		local tub = function(p, n) return mix(rgb(182, 58, 52), rgb(255, 122, 92), 0.45 + n.Y * 0.3 + n.X * 0.2 - n.Z * 0.1) end
		b:box(C(0, 1.35, 0), V(1.7, 0.95, 2.4), tub, 1.32)
		b:box(C(0, 1.86, 0), V(2.35, 0.14, 3.3), rgb(255, 214, 120))
		b:box(C(0, 1.9, 0), V(2.0, 0.12, 2.9), earth)
		for s = -1, 1, 2 do
			tube(b, { V(s * 0.45, 0.75, -2.1), V(s * 0.95, 1.35, 1.6), V(s * 1.0, 1.75, 3.1) }, 0.11, 5, HONEY)
			tube(b, { V(s * 0.85, 1.2, 1.2), V(s * 0.95, 0, 1.35) }, 0.11, 5, DARK)
		end
		b.cf = C(-0.17, 0.68, -2.1) * A(0, 0, -pi / 2)
		b:lathe(O, { { 0, 0.68, 0 }, { 0.34, 0.68, 0 } }, 10, { col = rgb(72, 66, 78), topCol = rgb(214, 180, 120), straight = true, bottom = true })
		b.cf = nil
		b:blob(V(-0.45, 2.35, 0.6), V(0.72, 0.6, 0.72), 0.04, 1, function(p, n) return math.floor(math.atan2(p.X + 0.45, p.Z - 0.6) * 3.2) % 2 == 0 and rgb(66, 158, 70) or rgb(132, 214, 96) end)
		for i, q in ipairs({ { 0.5, 2.25, 0.9 }, { 0.55, 2.2, 0.1 }, { -0.4, 2.15, -0.6 }, { 0.3, 2.15, -0.9 } }) do
			b:blob(V(q[1], q[2], q[3]), V(0.42, 0.36, 0.42), 0.05, 0, i % 2 == 0 and rgb(255, 166, 60) or rgb(240, 74, 62))
			b:leaf(V(q[1], q[2] + 0.3, q[3]), V(0.4, 1, 0.2), 0.4, 0.2, 0, GREEN1, GREEN2, 0.2)
		end
	end }
	D.gdScare = { 515, function(b) -- a cheerful scarecrow, looks to -Z
		b.jit = 0.05
		tube(b, { V(0, 0, 0.1), V(0, 4.6, 0) }, 0.2, 6, DARK)
		tube(b, { V(-2.2, 3.75, 0), V(0, 3.9, 0), V(2.2, 3.6, 0) }, 0.16, 6, DARK)
		local shirt = function(p, n) return mix(rgb(48, 104, 178), rgb(112, 178, 244), 0.4 + n.Y * 0.35 + n.X * 0.2) end
		b:lathe(V(0, 2.0, 0), { { 0, 0.85, 0.05 }, { 1.0, 0.72, 0.04 }, { 2.05, 0.6, 0.04 }, { 2.3, 0.25, 0 } }, 8, { col = shirt, sz = 0.7 })
		for s = -1, 1, 2 do
			tube(b, { V(s * 0.4, 3.95, 0), V(s * 1.75, 3.72, 0) }, function(k) return 0.42 + k * 0.08 end, 7, shirt)
			for i = 0, 5 do local a = i / 6 * 2 * pi b:leaf(V(s * 1.75, 3.7, 0), V(s * 1.2, cos(a) * 0.5, sin(a) * 0.5), 0.75, 0.2, 0.15, rgb(226, 178, 76), rgb(255, 224, 130), 0.1) end
			b:box(C(s * 0.42, 2.35, -0.62), V(0.5, 0.5, 0.08), s > 0 and rgb(255, 206, 84) or rgb(240, 104, 92))
		end
		for i = 0, 8 do local a = i / 9 * 2 * pi b:leaf(V(cos(a) * 0.6, 2.05, sin(a) * 0.42), V(cos(a) * 0.4, -1, sin(a) * 0.4), 0.8, 0.24, 0, rgb(226, 178, 76), rgb(255, 224, 130), 0.1) end
		b:blob(V(0, 5.05, 0), V(0.98, 0.82, 0.92), 0.02, 1, function(p, n) return mix(rgb(226, 112, 34), rgb(255, 176, 72), 0.5 + n.Y * 0.3 + (math.floor(math.atan2(p.X, p.Z) * 2.6) % 2 == 0 and 0.2 or -0.2)) end)
		for s = -1, 1, 2 do b:tri(V(s * 0.2, 5.1, -0.97), V(s * 0.58, 5.12, -0.85), V(s * 0.4, 5.45, -0.9), rgb(70, 34, 24)) end
		for i = -2, 2 do b:box(C(i * 0.2, 4.72 + math.abs(i) * 0.09, -0.93 + math.abs(i) * 0.03), V(0.22, 0.16, 0.08), rgb(70, 34, 24)) end
		b:lathe(V(0, 5.62, 0), { { 0, 1.55, 0.05 }, { 0.14, 1.45, 0.05 }, { 0.2, 0.78, 0.03 }, { 1.0, 0.55, 0.05 }, { 1.25, 0.2, 0 } }, 9, { col = function(p, n) return mix(rgb(206, 156, 72), rgb(255, 226, 140), 0.45 + n.Y * 0.4) end, bottom = true })
		b:lathe(V(0, 5.8, 0), { { 0, 0.82, 0 }, { 0.26, 0.74, 0 } }, 9, { col = rgb(214, 66, 62), top = false })
	end }
	D.gdMill = { 516, function(b) -- a little windmill
		b.jit = 0.04
		b:lathe(O, { { 0, 1.95, 0.05 }, { 0.5, 1.8, 0.04 } }, 9, { col = STONE })
		b:lathe(V(0, 0.45, 0), { { 0, 1.55, 0, HONEY }, { 2.2, 1.3, 0, PALE }, { 2.45, 1.36, 0, HONEY }, { 4.9, 1.0, 0 } }, 8, { straight = true, col = HONEY })
		b:lathe(V(0, 5.2, 0), { { 0, 1.42, 0 }, { 0.2, 1.42, 0 }, { 1.7, 0.12, 0 } }, 8, { straight = true, col = function(p, n) return mix(rgb(176, 52, 56), rgb(255, 118, 96), 0.4 + n.Y * 0.4 + n.X * 0.2) end, bottom = true })
		b:box(C(0, 1.45, -1.42) * A(-0.11, 0, 0), V(1.05, 1.9, 0.14), DARK)
		b:box(C(0, 3.6, -1.12) * A(-0.11, 0, 0), V(0.7, 0.7, 0.14), rgb(255, 232, 150))
		tube(b, { V(0, 5.0, -0.6), V(0, 5.0, -1.6) }, 0.2, 6, DARK)
	end }
	D.gdSails = { 517, function(b) -- turns around Z, 3.4 long
		b.jit = 0.03
		b:blob(V(0, 0, -0.1), V(0.34, 0.34, 0.26), 0, 0, rgb(255, 206, 84))
		for i = 0, 3 do
			b.cf = A(0, 0, i * pi / 2)
			b:box(C(0, 1.7, 0), V(0.16, 3.4, 0.14), DARK)
			b:box(C(0.42, 2.0, -0.02) * A(0, 0.25, 0), V(0.8, 2.5, 0.08), i % 2 == 0 and rgb(255, 248, 232) or rgb(255, 212, 122))
		end
		b.cf = nil
	end }
	return D
end
