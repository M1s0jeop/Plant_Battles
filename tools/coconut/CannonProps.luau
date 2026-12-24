-- CannonProps: the shapes of the Coconut Cannon. Built with the map's MeshKit like the other plants' props.
-- Barrel: 1 long along +Y, breech at 0, it looks surprised (eyes on the -Z side). Wheel: a slice of coconut, radius 0.5, axle along Y. Cart: 1 long, drives towards -Z.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local sin, cos, pi = math.sin, math.cos, math.pi
	local O = V(0, 0, 0)
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local BARK, WOOD, TAN, STRAW = rgb(92, 56, 30), rgb(158, 106, 58), rgb(196, 144, 84), rgb(240, 206, 132)
	local MILK, CREAM, INK = rgb(255, 250, 236), rgb(232, 220, 196), rgb(40, 24, 18)
	local N = 10
	local function ring(y, r) local t = {} for i = 1, N do local a = i / N * 2 * pi t[i] = V(cos(a) * r, y, sin(a) * r) end return t end
	D.ccBarrel = { 81, function(b)
		b.jit = 0.04
		local prof = { { -0.07, 0.05 }, { -0.05, 0.11 }, { 0, 0.13 }, { 0.02, 0.24 }, { 0.12, 0.265 }, { 0.5, 0.24 }, { 0.82, 0.215 }, { 0.87, 0.27 }, { 0.97, 0.3 }, { 1, 0.275 } }
		for k = 1, #prof - 1 do
			local lo, up = ring(prof[k][1], prof[k][2]), ring(prof[k + 1][1], prof[k + 1][2])
			for i = 1, N do
				local j = i % N + 1
				local c = k >= 7 and mix(STRAW, TAN, i % 2 * 0.45) or k <= 3 and mix(BARK, WOOD, i % 2 * 0.3) or mix(i % 2 == 0 and WOOD or TAN, BARK, k == 4 and 0.25 or 0.06 * (i % 3))
				b:quad(lo[i], lo[j], up[j], up[i], c, V(0, (prof[k][1] + prof[k + 1][1]) / 2, 0))
			end
		end
		local o, i1, i2 = ring(1, 0.275), ring(0.985, 0.205), ring(0.45, 0.19)
		for i = 1, N do
			local j = i % N + 1
			b:quad(o[i], o[j], i1[j], i1[i], MILK, V(0, -5, 0))
			b:quad(i1[i], i1[j], i2[j], i2[i], BARK, (i1[i] + i1[j]) * 2)
			b:tri(i2[i], i2[j], V(0, 0.45, 0), INK, V(0, -5, 0))
		end
		for _, y in ipairs({ 0.2, 0.52 }) do -- rope around the staves
			for s = 0, 1 do
				local lo, mid, up = ring(y + s * 0.045, 0.255), ring(y + 0.022 + s * 0.045, 0.283), ring(y + 0.045 + s * 0.045, 0.255)
				for i = 1, N do
					local j = i % N + 1
					local c = mix(STRAW, TAN, (i + s) % 2 * 0.5)
					b:quad(lo[i], lo[j], mid[j], mid[i], c, V(0, y, 0)) b:quad(mid[i], mid[j], up[j], up[i], c, V(0, y, 0))
				end
			end
		end
		for s = -1, 1, 2 do -- the eyes
			local e = V(s * 0.095, 0.7, -0.235)
			b:blob(e, V(0.078, 0.095, 0.045), 0, 1, MILK)
			b:blob(e + V(-s * 0.012, 0.018, -0.035), V(0.036, 0.046, 0.022), 0, 1, INK)
			b:box(CFrame.new(e + V(s * 0.005, -0.115, -0.02)) * CFrame.Angles(0, 0, s * 0.35), V(0.13, 0.03, 0.05), BARK, 0.9)
		end
	end }
	D.ccWheel = { 82, function(b)
		b.jit = 0.03
		local n = 12
		local function rim(y, r) local t = {} for i = 1, n do local a = i / n * 2 * pi t[i] = V(cos(a) * r, y, sin(a) * r) end return t end
		local hub = {}
		for u = -1, 1, 2 do
			local a0, a1, a2, a3 = rim(u * 0.13, 0.46), rim(u * 0.135, 0.38), rim(u * 0.1, 0.22), rim(u * 0.15, 0.13)
			local mid = rim(0, 0.52)
			for i = 1, n do
				local j = i % n + 1
				local away = V(0, -u * 5, 0)
				b:quad(mid[i], mid[j], a0[j], a0[i], mix(BARK, WOOD, i % 2 * 0.5), O)
				b:quad(a0[i], a0[j], a1[j], a1[i], TAN, away)
				b:quad(a1[i], a1[j], a2[j], a2[i], i % 3 == 0 and CREAM or MILK, away)
				b:quad(a2[i], a2[j], a3[j], a3[i], WOOD, away)
				b:tri(a3[i], a3[j], V(0, u * 0.2, 0), i % 2 == 0 and BARK or WOOD, away)
			end
		end
	end }
	D.ccCart = { 83, function(b)
		b.jit = 0.05
		for s = -1, 1, 2 do
			b:box(CFrame.new(s * 0.27, 0.08, -0.05), V(0.1, 0.26, 0.6), s > 0 and WOOD or TAN, 0.86)
			b:box(CFrame.new(s * 0.27, -0.06, 0.42) * CFrame.Angles(-0.32, 0, 0), V(0.095, 0.16, 0.62), TAN, 0.9)
			b:box(CFrame.new(s * 0.27, 0.23, -0.05), V(0.13, 0.05, 0.3), STRAW, 0.9)
		end
		b:box(CFrame.new(0, -0.05, -0.05), V(0.95, 0.09, 0.09), BARK, 1)
		b:box(CFrame.new(0, -0.1, 0.62), V(0.6, 0.09, 0.1), BARK, 1)
		b:box(CFrame.new(0, 0.02, -0.3), V(0.5, 0.1, 0.09), WOOD, 1)
	end }
	return D
end
