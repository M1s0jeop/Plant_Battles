-- TomProps: the shapes the tomato's abilities are made of. Built with the map's MeshKit like the other plants, so they share one low-poly look.
-- Faces look along +Z, long pieces start at the origin and point along +Y.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local sin, cos, pi = math.sin, math.cos, math.pi
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local DEEP, RED, HOT = rgb(176, 22, 26), rgb(232, 44, 36), rgb(255, 104, 66)
	local FLESH, JELLY, SEED, CORE = rgb(246, 84, 66), rgb(255, 158, 72), rgb(255, 232, 150), rgb(255, 176, 146)
	local GREEN, LIME, WHITE, INK = rgb(62, 148, 48), rgb(122, 200, 66), rgb(255, 255, 255), rgb(42, 14, 22)
	local function skin(p, n) return mix(mix(DEEP, RED, 0.62 + n.Y * 0.3 + n.X * 0.14), HOT, (n.Y - 0.35) * 0.55 + n.X * 0.18) end
	local function ball(a, y, r) local w = math.sqrt(math.max(0, 1 - y * y)) return V(cos(a) * w * r, y * r, sin(a) * w * r) end
	local function star(b, y, n, out, drop, s) -- the green leaves on top
		for i = 1, n do
			local a, h = i / n * 2 * pi, pi / n * 0.8
			local tip = V(cos(a) * out, y - drop, sin(a) * out)
			local l, r = V(cos(a - h) * out * 0.42, y + 0.012, sin(a - h) * out * 0.42), V(cos(a + h) * out * 0.42, y + 0.012, sin(a + h) * out * 0.42)
			local m = V(cos(a) * out * 0.5, y + 0.045, sin(a) * out * 0.5)
			local c = V(0, y, 0)
			b:tri(c, l, m, GREEN, V(0, -5, 0)) b:tri(c, m, r, LIME, V(0, -5, 0)) b:tri(l, tip, m, GREEN, V(0, -5, 0)) b:tri(m, tip, r, LIME, V(0, -5, 0))
		end
		b:box(CFrame.new(0.01, y + 0.07 * s, 0) * CFrame.Angles(0, 0.5, 0.2), V(0.06, 0.17, 0.06) * s, rgb(96, 160, 58), 0.8)
	end

	-- the whole tomato, 1 wide: six soft ribs and a dent on top
	D.tmTomato = { 21, function(b)
		b.jit = 0.025
		local LAT = { -1, -0.9, -0.66, -0.34, 0, 0.34, 0.64, 0.86, 0.97 }
		local n = 18
		local function pt(k, i)
			local a = i / n * 2 * pi
			local y = LAT[k]
			local rib = (i % 3 == 0) and 0.93 or 1.01
			local p = ball(a, y, 0.5 * (math.abs(y) < 0.95 and rib or 1))
			return V(p.X, p.Y * 0.88 - (y > 0.9 and 0.045 or 0), p.Z)
		end
		for k = 1, #LAT - 1 do for i = 1, n do b:quad(pt(k, i), pt(k, i + 1), pt(k + 1, i + 1), pt(k + 1, i), skin, V(0, 0, 0)) end end
		for i = 1, n do b:tri(pt(#LAT, i), pt(#LAT, i + 1), V(0, 0.36, 0), DEEP, V(0, 0, 0)) end
		star(b, 0.385, 6, 0.36, 0.07, 1.2)
	end }

	-- an eye, 1 wide, looking along +Z
	D.tmEye = { 22, function(b)
		b.jit = 0.01
		local n = 10
		local A = { 0, 0.27, 0.6, 1.0, 1.5, 2.1, pi }
		local function pt(k, i) local a = i / n * 2 * pi return V(cos(a) * sin(A[k]), sin(a) * sin(A[k]), cos(A[k])) * 0.5 end
		for k = 1, #A - 1 do for i = 1, n do b:quad(pt(k, i), pt(k, i + 1), pt(k + 1, i + 1), pt(k + 1, i), k <= 2 and INK or k == #A - 1 and rgb(236, 226, 226) or WHITE, V(0, 0, 0)) end end
		b:blob(V(0.09, 0.12, 0.49), V(0.055, 0.055, 0.02), 0, 0, WHITE)
	end }

	-- a mouth that screams, 1 wide and 0.8 high, looking along +Z
	D.tmMouth = { 23, function(b)
		b.jit = 0.01
		local n = 14
		local function oval(cx, cy, rx, ry, z, col, flatTop)
			local function pt(i) local a = i / n * 2 * pi local y = sin(a) * ry if flatTop and y > flatTop then y = flatTop end return V(cx + cos(a) * rx, cy + y, z) end
			for i = 1, n do b:tri(pt(i), pt(i + 1), V(cx, cy, z), col, V(cx, cy, z - 1)) end
		end
		oval(0, 0, 0.5, 0.4, 0, rgb(128, 12, 20))
		oval(0, 0, 0.43, 0.33, 0.02, INK)
		oval(0.02, -0.2, 0.27, 0.13, 0.04, rgb(255, 120, 124))
		b:box(CFrame.new(0, 0.24, 0.04), V(0.34, 0.12, 0.04), WHITE, 1.15)
	end }

	-- a quarter of a tomato
	D.tmChunk = { 24, function(b)
		b.jit = 0.03
		local half, n = 0.62, 3
		local LAT = { -1, -0.7, 0, 0.7, 1 }
		local mid = V(0, 0, 0.26)
		local function pt(k, i) local a = pi / 2 - half + 2 * half * i / n local p = ball(a, LAT[k], 0.5) return V(p.X, p.Y * 0.88, p.Z) end
		for k = 1, #LAT - 1 do for i = 0, n - 1 do b:quad(pt(k, i), pt(k, i + 1), pt(k + 1, i + 1), pt(k + 1, i), skin, V(0, 0, 0)) end end
		for _, i in ipairs({ 0, n }) do
			local function q(k, s) return pt(k, i) * s end
			for k = 1, #LAT - 1 do
				b:quad(q(k, 1), q(k + 1, 1), q(k + 1, 0.78), q(k, 0.78), FLESH, mid)
				b:quad(q(k, 0.78), q(k + 1, 0.78), q(k + 1, 0.36), q(k, 0.36), JELLY, mid)
				b:tri(q(k, 0.36), q(k + 1, 0.36), V(0, 0, 0), CORE, mid)
			end
			local out = (pt(3, i) - mid).Unit
			for s = -1, 1 do b:blob(pt(3, i) * 0.55 + V(out.X * 0.015, s * 0.12, out.Z * 0.015), V(0.03, 0.045, 0.03), 0, 0, SEED) end
		end
	end }

	-- a slice, 1 wide, lying flat (its axis is Y)
	D.tmSlice = { 25, function(b)
		b.jit = 0.02
		local n, h = 20, 0.065
		local function pt(i, r, y) local a = i / n * 2 * pi return V(cos(a) * r, y, sin(a) * r) end
		for i = 1, n do
			b:quad(pt(i, 0.5, -h), pt(i + 1, 0.5, -h), pt(i + 1, 0.5, h), pt(i, 0.5, h), i % 2 == 0 and RED or DEEP, V(0, 0, 0))
			for s = -1, 1, 2 do
				local y = h * s
				local from = V(0, -y * 9, 0)
				b:quad(pt(i, 0.5, y), pt(i + 1, 0.5, y), pt(i + 1, 0.42, y), pt(i, 0.42, y), RED, from)
				b:quad(pt(i, 0.42, y), pt(i + 1, 0.42, y), pt(i + 1, 0.15, y), pt(i, 0.15, y), i % 4 == 0 and FLESH or JELLY, from)
				b:tri(pt(i, 0.15, y), pt(i + 1, 0.15, y), V(0, y, 0), CORE, from)
				if i % 4 ~= 0 and i % 4 ~= 3 then b:blob(pt(i + 0.6, i % 2 == 0 and 0.33 or 0.25, y), V(0.022, 0.012, 0.022), 0, 0, SEED) end
			end
		end
	end }

	-- the ketchup bottle, 1 long, its tip at the top
	D.tmBottle = { 26, function(b)
		b.jit = 0.015
		local R, L = RED, rgb(255, 246, 226)
		local function red(p, n) return mix(DEEP, HOT, 0.45 + n.X * 0.3 + n.Y * 0.2) end
		b:lathe(V(0, 0, 0), { { 0, 0.15, 0, red }, { 0.04, 0.185, 0, red }, { 0.17, 0.185, 0, L }, { 0.171, 0.193, 0, L }, { 0.49, 0.193, 0, L }, { 0.491, 0.185, 0, red }, { 0.58, 0.175, 0, red }, { 0.67, 0.1, 0, WHITE }, { 0.671, 0.12, 0, WHITE }, { 0.76, 0.105, 0, rgb(236, 230, 224) }, { 0.77, 0.05, 0, WHITE }, { 1, 0.022, 0, R } }, 10, { bottom = true, straight = true })
		for s = -1, 1, 2 do -- the tomato on the label
			b:blob(V(0, 0.32, 0.185 * s), V(0.085, 0.08, 0.022), 0, 1, R)
			for i = -1, 1 do b:box(CFrame.new(i * 0.032, 0.405, 0.198 * s) * CFrame.Angles(0, 0, -i * 0.6), V(0.026, 0.05, 0.012), GREEN, 0.4) end
		end
	end }

	-- a cherry tomato in a bad mood, 1 wide, looking along +Z
	D.tmCherry = { 27, function(b)
		b.jit = 0.025
		b:blob(V(0, 0, 0), V(0.5, 0.5, 0.5), 0, 1, skin)
		star(b, 0.47, 5, 0.27, 0.05, 1.3)
		for s = -1, 1, 2 do
			b:blob(V(0.17 * s, 0.1, 0.4), V(0.125, 0.14, 0.07), 0, 0, WHITE)
			b:blob(V(0.14 * s, 0.08, 0.455), V(0.055, 0.07, 0.035), 0, 0, INK)
			b:box(CFrame.new(0.17 * s, 0.245, 0.43) * CFrame.Angles(-0.4, 0, 0.45 * s), V(0.26, 0.07, 0.08), rgb(104, 8, 18))
		end
		b:box(CFrame.new(0, -0.17, 0.455) * CFrame.Angles(0.35, 0, 0), V(0.22, 0.07, 0.05), INK, 0.6)
	end }

	-- the stalk the cherries hang on, 1 long; a place for one every 0.13, left and right in turn
	D.tmTruss = { 28, function(b)
		local p = V(0, 0, 0)
		for i = 1, 7 do
			local q = V(sin(i * 2.2) * 0.012, i / 7, 0)
			b:box(CFrame.lookAt((p + q) / 2, q, V(1, 0, 0)), V(0.05, 0.05, (q - p).Magnitude + 0.02), i % 2 == 0 and GREEN or LIME)
			p = q
		end
		for i = 1, 6 do
			local s = i % 2 == 0 and 1 or -1
			local y = 0.2 + (i - 1) * 0.145
			b:box(CFrame.lookAt(V(0.045 * s, y - 0.01, 0), V(0.12 * s, y + 0.02, 0)), V(0.032, 0.032, 0.11), LIME)
		end
		b:leaf(V(0, 0.08, 0), V(0.7, 0.3, 0.5), 0.3, 0.15, 0.05, LIME, GREEN)
		b:leaf(V(0, 0.1, 0), V(-0.8, 0.2, -0.3), 0.26, 0.14, 0.05, GREEN, LIME)
	end }
	return D
end
