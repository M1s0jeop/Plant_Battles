-- MushProps: the shapes the mushroom's abilities are made of. Built with the map's MeshKit like the other plants, so they share one low-poly look.
-- Long pieces start at the origin and point along +Y, faces look along +Z.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local sin, cos, pi = math.sin, math.cos, math.pi
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local DEEP, CAP, HOT = rgb(96, 36, 156), rgb(152, 64, 214), rgb(214, 122, 246)
	local SPOT, SPOT2 = rgb(226, 255, 170), rgb(178, 246, 120)
	local CREAM, CREAM2, SHADE = rgb(255, 242, 222), rgb(240, 220, 200), rgb(206, 176, 178)
	local GILL, GILL2, INK = rgb(236, 190, 216), rgb(196, 136, 186), rgb(44, 18, 62)
	local LIME, STEEL, STEEL2 = rgb(190, 255, 120), rgb(206, 196, 232), rgb(150, 132, 196)
	local function skin(p, n) return mix(mix(DEEP, CAP, 0.55 + n.Y * 0.4), HOT, (n.Y - 0.3) * 0.7 + n.X * 0.2) end

	-- profile of the cap from the rim to the top: height, radius
	local PROF = { { 0.0, 0.45 }, { 0.07, 0.5 }, { 0.2, 0.475 }, { 0.34, 0.375 }, { 0.44, 0.22 }, { 0.475, 0.08 } }
	local function rim(a, k) return V(cos(a) * PROF[k][2], PROF[k][1], sin(a) * PROF[k][2]) end
	-- the dome between two angles, the gills under it, and the spots
	local function dome(b, from, to, n)
		local core = V(0, 0.12, 0)
		local step = (to - from) / n
		for i = 0, n - 1 do
			local a, c = from + i * step, from + (i + 1) * step
			for k = 1, #PROF - 1 do b:quad(rim(a, k), rim(c, k), rim(c, k + 1), rim(a, k + 1), skin, core) end
			b:tri(rim(a, #PROF), rim(c, #PROF), V(0, 0.5, 0), HOT, core)
			-- gills: folds that run to the stalk
			local m = (a + c) / 2
			local up = V(0, 4, 0)
			local inA, inC, inM = V(cos(a) * 0.13, 0.09, sin(a) * 0.13), V(cos(c) * 0.13, 0.09, sin(c) * 0.13), V(cos(m) * 0.13, 0.05, sin(m) * 0.13)
			local outM = V(cos(m) * 0.42, -0.012, sin(m) * 0.42)
			b:quad(rim(a, 1), outM, inM, inA, GILL, up) b:quad(outM, rim(c, 1), inC, inM, GILL2, up)
			b:tri(rim(a, 1), rim(c, 1), outM, GILL, up)
			b:tri(inA, inM, V(0, 0.09, 0), GILL2, up) b:tri(inM, inC, V(0, 0.09, 0), GILL2, up)
		end
	end
	local function spot(b, a, y, r) -- a wart that sits on the dome
		local w = math.sqrt(math.max(0, 1 - (y / 0.5) ^ 2)) * 0.485
		b:blob(V(cos(a) * w, y, sin(a) * w), V(r, r * 0.72, r), 0.06, 1, function(_, n) return mix(SPOT2, SPOT, 0.5 + n.Y * 0.6) end)
	end

	-- the whole cap, 1 wide, its rim at the origin
	D.muCap = { 41, function(b)
		b.jit = 0.03
		dome(b, 0, 2 * pi, 14)
		for i, s in ipairs({ { 0.3, 0.13, 0.075 }, { 1.55, 0.2, 0.09 }, { 2.6, 0.1, 0.06 }, { 3.5, 0.22, 0.085 }, { 4.55, 0.12, 0.08 }, { 5.55, 0.24, 0.07 }, { 0.9, 0.36, 0.085 }, { 3.0, 0.4, 0.07 }, { 5.0, 0.38, 0.06 } }) do spot(b, s[1], s[2], s[3]) end
	end }

	-- the stalk, 1 high, with its skirt
	D.muStem = { 42, function(b)
		b.jit = 0.03
		local function c(p, n) return mix(SHADE, CREAM, 0.55 + n.X * 0.25 + p.Y * 0.35) end
		b:lathe(V(0, 0, 0), { { 0, 0.25, 0.05, c }, { 0.1, 0.23, 0.04, c }, { 0.32, 0.165, 0.03, c }, { 0.66, 0.14, 0.03, c }, { 1, 0.155, 0, c } }, 9, { bottom = true })
		local n = 11
		for i = 0, n - 1 do
			local a, e = i / n * 2 * pi, (i + 1) / n * 2 * pi
			local m = (a + e) / 2
			local t1, t2 = V(cos(a) * 0.14, 0.76, sin(a) * 0.14), V(cos(e) * 0.14, 0.76, sin(e) * 0.14)
			local l1, l2, lm = V(cos(a) * 0.25, 0.655, sin(a) * 0.25), V(cos(e) * 0.25, 0.655, sin(e) * 0.25), V(cos(m) * 0.29, 0.6, sin(m) * 0.29)
			b:quad(t1, t2, l2, l1, CREAM, V(0, 0, 0)) b:tri(l1, l2, lm, CREAM2, V(0, 0, 0))
			b:quad(t1, t2, l2, l1, SHADE, V(0, 5, 0)) b:tri(l1, l2, lm, SHADE, V(0, 5, 0))
		end
	end }

	-- the body of the mine: a fat stalk with cheeks, 1 wide, on the ground
	D.muBody = { 43, function(b)
		b.jit = 0.03
		local function c(p, n) return mix(SHADE, CREAM, 0.6 + n.Y * 0.2 + n.Z * 0.15 + p.Y * 0.3) end
		b:lathe(V(0, 0, 0), { { 0, 0.34, 0.03, c }, { 0.12, 0.47, 0.03, c }, { 0.34, 0.5, 0.02, c }, { 0.6, 0.42, 0.02, c }, { 0.82, 0.31, 0.02, c }, { 0.95, 0.27, 0, c } }, 12, { bottom = true })
		for s = -1, 1, 2 do
			b:blob(V(0.275 * s, 0.33, 0.345), V(0.1, 0.075, 0.06), 0, 1, rgb(255, 156, 176)) -- cheeks
			b:blob(V(0.4 * s, 0.04, 0.2), V(0.13, 0.08, 0.16), 0.05, 1, CREAM2, -0.4) -- feet
		end
	end }

	-- an eyelid: half a shell around an eye that is 1 wide; turned about X it opens and closes
	D.muLid = { 44, function(b)
		b.jit = 0.015
		local n, R = 10, 0.565
		local A = { 0, 0.4, 0.85, pi / 2 }
		local function pt(k, i, r) local a = i / n * 2 * pi return V(cos(a) * sin(A[k]) * r, cos(A[k]) * r, sin(a) * sin(A[k]) * r) end
		for k = 1, #A - 1 do for i = 1, n do b:quad(pt(k, i, R), pt(k, i + 1, R), pt(k + 1, i + 1, R), pt(k + 1, i, R), skin, V(0, 0, 0)) end end
		for i = 1, n do b:quad(pt(4, i, R), pt(4, i + 1, R), pt(4, i + 1, 0.47), pt(4, i, 0.47), DEEP, V(0, 5, 0)) end
	end }

	-- the blade of the guillotine, 1 wide, its lowest point at the origin; slanted, and sharp with glowing spores
	D.muBlade = { 45, function(b)
		b.jit = 0.02
		local z = 0.05
		local L, R, EL, ER = V(-0.5, 0, 0), V(0.5, 0.24, 0), V(-0.5, 0.11, 0), V(0.5, 0.35, 0)
		local TL, TR = V(-0.5, 0.74, 0), V(0.5, 0.74, 0)
		for s = -1, 1, 2 do
			local o, d = V(0, 0, z * s), V(0, 0, -5 * s)
			b:quad(L, R, ER + o, EL + o, LIME, V(0, 0.4, 0) + d) -- the edge
			local ML, MR = V(-0.5, 0.44, 0), V(0.5, 0.56, 0)
			b:quad(EL + o, ER + o, MR + o, ML + o, STEEL, d) b:quad(ML + o, MR + o, TR + o, TL + o, STEEL2, d)
			for i = -1, 1 do b:blob(V(i * 0.3, 0.6 + i * 0.01, z * s), V(0.045, 0.045, 0.025), 0, 0, LIME) end
		end
		for _, q in ipairs({ { EL, TL, -1 }, { ER, TR, 1 } }) do b:quad(q[1] + V(0, 0, z), q[1] - V(0, 0, z), q[2] - V(0, 0, z), q[2] + V(0, 0, z), STEEL2, V(-9 * q[3], 0.4, 0)) end
		b:tri(L, EL + V(0, 0, z), EL - V(0, 0, z), LIME, V(5, 0, 0)) b:tri(R, ER + V(0, 0, z), ER - V(0, 0, z), LIME, V(-5, 0, 0))
		b:box(CFrame.new(0, 0.79, 0), V(1.04, 0.14, 0.2), DEEP) -- the weight on top
		for i = -2, 2 do b:blob(V(i * 0.21, 0.87, 0), V(0.07, 0.045, 0.08), 0.05, 1, i % 2 == 0 and SPOT or CAP) end
	end }

	-- the beam on top of the frame, 1 wide, its middle at the origin
	D.muBeam = { 46, function(b)
		b.jit = 0.04
		local p = V(-0.5, 0, 0)
		for i = 1, 5 do
			local q = V(-0.5 + i / 5, sin(i * 1.9) * 0.012 * (i < 5 and 1 or 0), 0)
			b:box(CFrame.lookAt((p + q) / 2, q), V(0.13, 0.13, 0.215), i % 2 == 0 and CREAM or CREAM2)
			p = q
		end
		for i, x in ipairs({ -0.27, -0.02, 0.25 }) do -- little ones that grow on it
			local h = 0.1 + (i % 2) * 0.05
			b:box(CFrame.new(x, 0.06 + h / 2, 0), V(0.04, h, 0.04), CREAM)
			b:blob(V(x, 0.07 + h, 0), V(0.085, 0.075, 0.085), 0.04, 1, i == 2 and SPOT2 or skin, -0.25)
		end
	end }

	-- half a mushroom on a stalk: the axe. 1 long from the end of the handle; the blade looks along +X
	D.muAxe = { 47, function(b)
		b.jit = 0.025
		local function c(p, n) return mix(SHADE, CREAM, 0.5 + n.X * 0.3 + p.Y * 0.2) end
		b:lathe(V(0, 0, 0), { { 0, 0.045, 0, c }, { 0.04, 0.052, 0, c }, { 0.08, 0.034, 0, c }, { 0.55, 0.03, 0, c }, { 0.97, 0.04, 0, c }, { 1, 0.02, 0, c } }, 7, { bottom = true, top = true })
		for i = 0, 2 do b:box(CFrame.new(0, 0.1 + i * 0.055, 0) * CFrame.Angles(0, 0, 0.35), V(0.075, 0.022, 0.075), DEEP) end
		-- the cap as a blade: a flat half disc
		local n, z, mid = 9, 0.045, V(0.02, 0.79, 0)
		local function pt(i, r) local a = -pi / 2 + i / n * pi return V(0.02 + cos(a) * r * 0.95, 0.79 + sin(a) * r, 0) end
		for i = 0, n - 1 do
			for s = -1, 1, 2 do
				local o, d = V(0, 0, z * s), V(0, 0, -5 * s)
				b:tri(mid + o * 1.5, pt(i, 0.15) + o * 1.4, pt(i + 1, 0.15) + o * 1.4, i % 2 == 0 and GILL or GILL2, d)
				b:quad(pt(i, 0.15) + o * 1.4, pt(i + 1, 0.15) + o * 1.4, pt(i + 1, 0.25) + o, pt(i, 0.25) + o, i % 2 == 0 and CAP or HOT, d)
				b:quad(pt(i, 0.25) + o, pt(i + 1, 0.25) + o, pt(i + 1, 0.31), pt(i, 0.31), LIME, mid + d)
			end
		end
		b:box(CFrame.new(-0.075, 0.79, 0), V(0.13, 0.15, 0.1), DEEP, 0.8)
		b:blob(V(-0.15, 0.79, 0), V(0.05, 0.05, 0.05), 0.05, 1, SPOT)
	end }

	-- half a chopped mushroom, 1 wide; the cut looks along -Z
	D.muHalf = { 48, function(b)
		b.jit = 0.03
		dome(b, 0, pi, 7)
		for _, s in ipairs({ { 0.5, 0.15, 0.075 }, { 1.5, 0.2, 0.09 }, { 2.6, 0.13, 0.07 }, { 1.0, 0.36, 0.07 } }) do spot(b, s[1], s[2], s[3]) end
		local back = V(0, 0.2, 5)
		for s = -1, 1, 2 do -- the pale flesh inside
			for k = 1, #PROF - 1 do
				local p, q = PROF[k], PROF[k + 1]
				b:quad(V(p[2] * s, p[1], 0), V(q[2] * s, q[1], 0), V(q[2] * 0.86 * s, q[1] * 0.92, -0.002), V(p[2] * 0.86 * s, math.max(p[1] * 0.92, 0.03), -0.002), CAP, back)
				b:tri(V(p[2] * 0.86 * s, math.max(p[1] * 0.92, 0.03), -0.002), V(q[2] * 0.86 * s, q[1] * 0.92, -0.002), V(0, 0.06, -0.002), CREAM, back)
			end
		end
		-- the middle, up to the very top
		local t = PROF[#PROF]
		b:tri(V(-t[2] * 0.86, t[1] * 0.92, -0.002), V(t[2] * 0.86, t[1] * 0.92, -0.002), V(0, 0.06, -0.002), CREAM, back)
		b:quad(V(-t[2], t[1], 0), V(t[2], t[1], 0), V(t[2] * 0.86, t[1] * 0.92, -0.002), V(-t[2] * 0.86, t[1] * 0.92, -0.002), CAP, back)
		b:tri(V(-t[2], t[1], 0), V(t[2], t[1], 0), V(0, 0.5, 0), CAP, back)
		b:lathe(V(0, -0.42, 0.03), { { 0, 0.15, 0.05, CREAM2 }, { 0.2, 0.12, 0.03, CREAM }, { 0.5, 0.13, 0, CREAM } }, 7, { sz = 0.6, bottom = true })
	end }

	-- a spore, 1 wide: a bobbly little ball
	D.muSpore = { 49, function(b)
		b.jit = 0.04
		b:blob(V(0, 0, 0), V(0.36, 0.36, 0.36), 0, 1, function(_, n) return mix(SPOT2, SPOT, 0.5 + n.Y * 0.6) end)
		for i = 0, 11 do
			local y = 1 - 2 * (i + 0.5) / 12
			local w, a = math.sqrt(1 - y * y), i * 2.4
			b:blob(V(cos(a) * w, y, sin(a) * w) * 0.38, V(0.1, 0.1, 0.1), 0, 0, i % 2 == 0 and SPOT or LIME)
		end
	end }
	return D
end
