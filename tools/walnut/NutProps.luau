-- NutProps: the shapes the walnut's abilities are made of. Built with the map's MeshKit like the other plants, so they share one low-poly look.
-- A nut stands upright (tip up), its seam runs down the front (+Z) and splits it into two halves; a half lies on the +X side.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local sin, cos, pi, abs, max, min = math.sin, math.cos, math.pi, math.abs, math.max, math.min
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local PALE, SHELL, GROOVE, DARK = rgb(226, 178, 116), rgb(190, 136, 80), rgb(122, 78, 42), rgb(70, 42, 24)
	local CUT, INSIDE, INSIDE2 = rgb(238, 206, 150), rgb(168, 120, 76), rgb(120, 78, 48)
	local MEAT, MEAT2, MEAT3 = rgb(250, 218, 156), rgb(226, 176, 106), rgb(168, 112, 60)

	-- how deep the wormy grooves are at a direction, 0 on the ridges and 1 in the groove
	local function groove(d, o)
		local n = math.noise(d.X * 2.5 + o, d.Y * 1.7 + o * 0.5, d.Z * 2.5)
		return 1 - min(1, abs(n) * 5.5)
	end
	local function skin(u, v, o, deep) -- a point on the shell; u from the front seam over the side to the back one, v from bottom to top
		local d = V(cos(v) * sin(u), sin(v), cos(v) * cos(u))
		local g = groove(d, o) * min(1, sin(u) * 2.4) * min(1, cos(v) * 2)
		local r = 0.5 * (1 - deep * g)
		return V(d.X * r, d.Y * r + 0.07 * max(0, sin(v)) ^ 9, d.Z * r), g
	end
	local function shell(b, o, low, nu, nv, holes) -- the outside of a half, the thick edge and the hollow inside
		local top = pi / 2
		local P, G = {}, {}
		for i = 0, nu do
			P[i], G[i] = {}, {}
			for k = 0, nv do P[i][k], G[i][k] = skin(i / nu * pi, low + (top - low) * k / nv, o, 0.13) end
		end
		local mid = V(0, 0, 0)
		for i = 0, nu - 1 do
			for k = 0, nv - 1 do
				if not (holes and holes(i, k)) then
					local g = (G[i][k] + G[i + 1][k] + G[i][k + 1] + G[i + 1][k + 1]) / 4
					local function col(p, n) return mix(mix(SHELL, PALE, 0.25 + n.Y * 0.5 + p.Y * 0.35), GROOVE, g * 1.5) end
					b:quad(P[i][k], P[i + 1][k], P[i + 1][k + 1], P[i][k + 1], col, mid)
				end
			end
		end
		-- the seam: a raised lip all the way round
		local n = 2 * nv
		local function ring(j, r, x) -- j 0..n from the bottom at the front over the top to the back
			local v = j <= nv and low + (top - low) * j / nv or top - (top - low) * (j - nv) / nv
			local s = j <= nv and 1 or -1
			return V(x, sin(v) * r + 0.07 * max(0, sin(v)) ^ 9, cos(v) * r * s)
		end
		for j = 0, n - 1 do
			local function q(r1, x1, r2, x2, c, away) b:quad(ring(j, r1, x1), ring(j + 1, r1, x1), ring(j + 1, r2, x2), ring(j, r2, x2), c, away) end
			q(0.545, 0, 0.53, 0.05, PALE, mid)
			q(0.53, 0.05, 0.47, 0.07, SHELL, V(-3, 0, 0))
			q(0.545, 0, 0.42, 0, CUT, V(3, 0, 0))
		end
		local iu, iv = 8, 6
		local function inner(i, k)
			local u, v = i / iu * pi, low + (top - low) * k / iv
			return V(cos(v) * sin(u), sin(v), cos(v) * cos(u)) * 0.42
		end
		for i = 0, iu - 1 do for k = 0, iv - 1 do
			b:quad(inner(i, k), inner(i + 1, k), inner(i + 1, k + 1), inner(i, k + 1), (i + k) % 2 == 0 and INSIDE or INSIDE2, inner(i, k) * 3)
		end end
		return P
	end

	D.ntHalf = { 61, function(b) b.jit = 0.03 shell(b, 3.1, -pi / 2, 13, 15) end }
	-- the same half after a beating: pieces are missing and dark cracks run over it
	D.ntHalfB = { 62, function(b)
		b.jit = 0.03
		local gone = { ["4,9"] = 1, ["4,10"] = 1, ["5,9"] = 1, ["5,10"] = 1, ["5,8"] = 1, ["3,10"] = 1, ["9,5"] = 1, ["9,6"] = 1, ["10,6"] = 1, ["8,12"] = 1, ["2,4"] = 1, ["2,5"] = 1, ["3,5"] = 1 }
		local P = shell(b, 3.1, -pi / 2, 13, 15, function(i, k) return gone[i .. "," .. k] end)
		for _, path in ipairs({ { { 5, 8 }, { 6, 7 }, { 6, 5 }, { 7, 4 }, { 7, 2 } }, { { 4, 11 }, { 5, 12 }, { 5, 13 }, { 6, 14 } }, { { 9, 7 }, { 8, 9 }, { 9, 10 }, { 8, 12 } }, { { 3, 5 }, { 4, 4 }, { 4, 2 } }, { { 2, 6 }, { 1, 8 }, { 2, 10 } } }) do
			for s = 1, #path - 1 do
				local a, c = P[path[s][1]][path[s][2]] * 1.02, P[path[s + 1][1]][path[s + 1][2]] * 1.02
				local w = a:Cross(c - a).Unit * 0.018 * (1.3 - s * 0.18)
				b:quad(a - w, a + w, c + w * 0.7, c - w * 0.7, DARK, V(0, 0, 0))
			end
		end
	end }

	-- the kernel: two brainy lobes
	D.ntKernel = { 63, function(b)
		b.jit = 0.03
		for _, s in ipairs({ -1, 1 }) do
			local nu, nv = 9, 10
			local P, G = {}, {}
			for i = 0, nu do
				P[i], G[i] = {}, {}
				for k = 0, nv do
					local u, v = i / nu * pi, -pi / 2 + pi * k / nv
					local d = V(cos(v) * sin(u), sin(v), cos(v) * cos(u))
					local g = groove(d * 1.35, 8.4 + s)
					local r = 0.5 * (1 - 0.24 * g)
					P[i][k], G[i][k] = V((d.X * r + 0.012) * s, d.Y * r, d.Z * r), g
				end
			end
			for i = 0, nu - 1 do for k = 0, nv - 1 do
				local g = (G[i][k] + G[i + 1][k] + G[i][k + 1] + G[i + 1][k + 1]) / 4
				b:quad(P[i][k], P[i + 1][k], P[i + 1][k + 1], P[i][k + 1], function(_, n) return mix(mix(MEAT2, MEAT, 0.5 + n.Y * 0.6), MEAT3, g * 1.2) end, V(0, 0, 0))
			end end
		end
	end }

	-- half of the helmet: a shell cap, 1 wide, its brim at the origin. Turned round it is the other half
	D.ntHelm = { 64, function(b)
		b.jit = 0.03
		shell(b, 5.7, 0.02, 11, 8)
		local n = 11
		for i = 0, n - 1 do
			local a, c = i / n * pi, (i + 1) / n * pi
			local function p(u, r, y) return V(sin(u) * r, y, cos(u) * r) end
			b:quad(p(a, 0.56, -0.045), p(c, 0.56, -0.045), p(c, 0.555, 0.055), p(a, 0.555, 0.055), PALE, V(0, 0, 0))
			b:quad(p(a, 0.555, 0.055), p(c, 0.555, 0.055), p(c, 0.48, 0.09), p(a, 0.48, 0.09), SHELL, V(0, -3, 0))
			b:quad(p(a, 0.56, -0.045), p(c, 0.56, -0.045), p(c, 0.42, -0.02), p(a, 0.42, -0.02), GROOVE, V(0, 3, 0))
		end
	end }

	-- a piece of shell
	D.ntChip = { 65, function(b)
		b.jit = 0.06
		local r = { V(0.5, 0, 0.1), V(0.16, 0.06, 0.46), V(-0.34, 0, 0.34), V(-0.48, 0.04, -0.12), V(-0.05, 0, -0.44), V(0.36, 0.05, -0.32) }
		local t, u = V(0, 0.2, 0), V(0, 0.07, 0)
		for i = 1, 6 do local a, c = r[i], r[i % 6 + 1] b:tri(a, c, t, i % 2 == 0 and SHELL or PALE, V(0, -1, 0)) b:tri(a, c, u, INSIDE, V(0, 1, 0)) end
	end }

	-- the iron on the siege shield (grey, takes any colour): goes round and over a half shell that points along +Z, with a blunt ram's head
	D.ntRam = { 66, function(b)
		b.jit = 0.04
		local L, M, K = 0.95, 0.76, 0.5
		local n = 18
		local function p(a, r, z) return V(cos(a) * r, sin(a) * r, z) end
		for i = 0, n - 1 do
			local a, c = i / n * 2 * pi, (i + 1) / n * 2 * pi
			b:quad(p(a, 0.58, -0.05), p(c, 0.58, -0.05), p(c, 0.57, 0.1), p(a, 0.57, 0.1), i % 2 == 0 and M or 0.7, V(0, 0, 0))
			b:quad(p(a, 0.57, 0.1), p(c, 0.57, 0.1), p(c, 0.47, 0.13), p(a, 0.47, 0.13), L, V(0, 0, -3))
			b:quad(p(a, 0.58, -0.05), p(c, 0.58, -0.05), p(c, 0.44, -0.05), p(a, 0.44, -0.05), K, V(0, 0, 3))
			if i % 3 == 0 then b:blob(p((a + c) / 2, 0.53, 0.14), V(0.032, 0.032, 0.032), 0, 0, L) end
		end
		for k = 0, 3 do -- four bands from the rim to the middle
			local a = pi / 4 + k * pi / 2
			local dir, side = V(cos(a), sin(a), 0), V(-sin(a), cos(a), 0)
			for j = 0, 4 do
				local function at(t, w) local v = t * pi / 2 return dir * cos(v) * 0.53 + V(0, 0, sin(v) * 0.53) + side * w end
				local t1, t2 = j / 5 * 0.86, (j + 1) / 5 * 0.86
				b:quad(at(t1, -0.045), at(t2, -0.045), at(t2, 0.045), at(t1, 0.045), j % 2 == 0 and M or 0.84, V(0, 0, 0))
			end
		end
		b.cf = CFrame.Angles(pi / 2, 0, 0)
		b:lathe(V(0, 0.47, 0), { { 0, 0.21, 0, K }, { 0.05, 0.215, 0, M }, { 0.1, 0.16, 0, 0.62 }, { 0.17, 0.155, 0, M }, { 0.2, 0.185, 0, 0.84 }, { 0.29, 0.17, 0, L }, { 0.34, 0.1, 0, 1 } }, 8, { peak = 0.02 })
		b.cf = nil
	end }

	-- what is left of the landscape: a piece of trunk, a lump (grey, takes any colour) and a crystal
	D.ntLog = { 67, function(b)
		b.jit = 0.06
		local B1, B2, R1, R2 = rgb(134, 90, 56), rgb(104, 68, 42), rgb(236, 200, 144), rgb(206, 158, 102)
		local function bark(_, n) return mix(B2, B1, 0.5 + n.Y * 0.4 + n.X * 0.3) end
		b:lathe(V(0, -0.5, 0), { { 0, 0.27, 0.05, bark }, { 0.3, 0.25, 0.06, bark }, { 0.7, 0.245, 0.06, bark }, { 1, 0.27, 0.05, bark } }, 9, { top = false })
		for _, y in ipairs({ -1, 1 }) do
			for i = 0, 8 do
				local a, c = i / 9 * 2 * pi, (i + 1) / 9 * 2 * pi
				local function p(u, r, h) return V(cos(u) * r, y * (0.5 + h), sin(u) * r) end
				b:quad(p(a, 0.27, 0), p(c, 0.27, 0), p(c, 0.17, 0.02), p(a, 0.17, 0.02), R1, V(0, 0, 0))
				b:quad(p(a, 0.17, 0.02), p(c, 0.17, 0.02), p(c, 0.09, 0.02), p(a, 0.09, 0.02), R2, V(0, 0, 0))
				b:tri(p(a, 0.09, 0.02), p(c, 0.09, 0.02), V(0, y * 0.53, 0), R1, V(0, 0, 0))
				if i % 2 == 0 then b:tri(p(a, 0.27, 0), p(c, 0.26, 0), p((a + c) / 2, 0.24, 0.1 + (i % 4) * 0.03), R2) end
			end
		end
		b:lathe(V(0.2, 0.05, 0), { { 0, 0.09, 0, bark, 0, 0 }, { 0.22, 0.06, 0, bark, 0.2, 0 } }, 5, { topCol = R1 })
	end }
	D.ntLump = { 68, function(b)
		b.jit = 0.07
		b:blob(V(0, 0, 0), V(0.5, 0.46, 0.5), 0.16, 1, function(p, n) return 0.72 + n.Y * 0.2 + p.Y * 0.14 end)
	end }
	D.ntShard = { 69, function(b)
		b.jit = 0.05
		local function c(p, n) return 0.8 + n.Y * 0.12 + n.X * 0.1 end
		b:lathe(V(0, -0.5, 0), { { 0, 0.05, 0, c }, { 0.22, 0.22, 0.04, c }, { 0.68, 0.2, 0.04, c }, { 1, 0.03, 0, c } }, 6, { straight = true, bottom = true })
	end }
	return D
end
