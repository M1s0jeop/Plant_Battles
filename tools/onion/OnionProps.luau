-- OnionProps: the shapes the onion's abilities are made of. Built with the map's MeshKit like the vines, so they share one low-poly look.
-- Long pieces start at the origin and point along +Y. Grey pieces get their colour from the part.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local sin, cos, pi = math.sin, math.cos, math.pi
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local function grey(v) v = math.clamp(v, 0, 1) return Color3.new(v, v, v) end
	local function ramp(list, y) -- { { y, colour } ... }
		for i = 1, #list - 1 do if y <= list[i + 1][1] then return mix(list[i][2], list[i + 1][2], (y - list[i][1]) / (list[i + 1][1] - list[i][1])) end end
		return list[#list][2]
	end
	-- a body with ridges running from pole to pole; rings = { y, radius }
	local function ridged(b, rings, n, amp, col, close)
		local p = {}
		for k, r in ipairs(rings) do
			p[k] = {}
			for i = 1, n do
				local a = i / n * 2 * pi
				local rr = r[2] * (1 + (i % 2 == 0 and amp or -amp))
				p[k][i] = V(cos(a) * rr, r[1], sin(a) * rr)
			end
		end
		for k = 1, #rings - 1 do
			local mid = V(0, (rings[k][1] + rings[k + 1][1]) / 2, 0)
			for i = 1, n do
				local j = i % n + 1
				b:quad(p[k][i], p[k][j], p[k + 1][j], p[k + 1][i], function(c, nn) return col(c, nn, i) end, mid)
			end
		end
		for i = 1, n do
			local j = i % n + 1
			b:tri(p[1][i], p[1][j], V(0, rings[1][1], 0), function(c, nn) return col(c, nn, i) end, V(0, 5, 0))
			if close then b:tri(p[#rings][i], p[#rings][j], V(0, rings[#rings][1], 0), function(c, nn) return col(c, nn, i) end, V(0, -5, 0)) end
		end
	end
	local function roots(b, y, r, n, len, col)
		for i = 1, n do
			local a = i * 2.4
			local out = V(cos(a), 0, sin(a))
			local p = out * r * (0.35 + (i % 3) * 0.3) + V(0, y, 0)
			local side = V(-out.Z, 0, out.X) * 0.022
			b:tri(p - side, p + side, p + out * len * 0.55 - V(0, len * (0.6 + (i % 4) * 0.16), 0), col)
		end
	end
	local GOLD = { { -0.46, rgb(250, 226, 164) }, { -0.2, rgb(240, 178, 84) }, { 0.12, rgb(222, 136, 50) }, { 0.36, rgb(186, 98, 38) }, { 0.6, rgb(222, 180, 108) } }

	-- a whole golden onion, radius 0.5, with a tuft of green
	D.onBulb = { 3, function(b)
		ridged(b, { { -0.47, 0.13 }, { -0.4, 0.31 }, { -0.2, 0.47 }, { 0.02, 0.5 }, { 0.2, 0.42 }, { 0.34, 0.24 }, { 0.44, 0.12 }, { 0.58, 0.085 } }, 14, 0.035, function(c, n, i)
			return mix(ramp(GOLD, c.Y), i % 4 < 2 and rgb(120, 56, 24) or rgb(255, 214, 130), 0.16 + 0.1 * n.Y)
		end, true)
		roots(b, -0.45, 0.13, 9, 0.2, rgb(214, 190, 140))
		for i = 0, 3 do
			local a = i / 4 * 2 * pi + 0.4
			local out = V(cos(a), 0, sin(a))
			b:leaf(V(0, 0.52, 0) + out * 0.03, out * (0.34 + (i % 2) * 0.24) + V(0, 1, 0), 0.62 - (i % 2) * 0.14, 0.15, 0.06, rgb(150, 212, 84), rgb(74, 168, 58), 0.3)
		end
	end }

	-- the same onion bitten in half: rings upon rings
	D.onHalf = { 4, function(b)
		ridged(b, { { -0.47, 0.13 }, { -0.4, 0.31 }, { -0.2, 0.47 }, { 0.0, 0.5 } }, 14, 0.035, function(c, n, i)
			return mix(ramp(GOLD, c.Y), i % 4 < 2 and rgb(120, 56, 24) or rgb(255, 214, 130), 0.16)
		end)
		roots(b, -0.45, 0.13, 7, 0.18, rgb(214, 190, 140))
		local R = { 0.5, 0.44, 0.42, 0.32, 0.3, 0.2, 0.18, 0.08 }
		local Y = { 0, 0.05, 0.0, 0.07, 0.02, 0.1, 0.05, 0.12 }
		local function pt(k, i) local a = i / 14 * 2 * pi return V(cos(a) * R[k], Y[k] + math.noise(cos(a) * 2 + k * 3, sin(a) * 2) * 0.1, sin(a) * R[k]) end
		for k = 1, #R - 1 do
			for i = 1, 14 do b:quad(pt(k, i), pt(k, i % 14 + 1), pt(k + 1, i % 14 + 1), pt(k + 1, i), k % 2 == 1 and rgb(252, 252, 236) or rgb(186, 220, 128), V(0, -5, 0)) end
		end
		for i = 1, 14 do b:tri(pt(#R, i), pt(#R, i % 14 + 1), V(0, 0.13, 0), rgb(210, 232, 150), V(0, -5, 0)) end
	end }

	-- the white bulb of a spring onion, radius 0.5; the stalk goes on at y = 0.86
	D.onWhite = { 5, function(b)
		local W = { { -0.46, rgb(244, 236, 214) }, { -0.1, rgb(255, 255, 248) }, { 0.45, rgb(240, 250, 214) }, { 0.9, rgb(176, 224, 116) } }
		ridged(b, { { -0.45, 0.14 }, { -0.38, 0.33 }, { -0.18, 0.48 }, { 0.04, 0.5 }, { 0.24, 0.42 }, { 0.44, 0.31 }, { 0.68, 0.25 }, { 0.9, 0.24 } }, 12, 0.03, function(c, n, i)
			return mix(ramp(W, c.Y), rgb(150, 190, 110), (i % 4 < 2 and 0.14 or 0) + 0.06 * (1 - n.Y))
		end, true)
		roots(b, -0.43, 0.14, 14, 0.42, rgb(228, 208, 164))
	end }

	-- one link of a stalk, 1 long, radius 1, runs a little into its neighbours
	D.onTube = { 6, function(b)
		ridged(b, { { -0.1, 0.9 }, { 0.12, 1 }, { 0.88, 1 }, { 1.1, 0.88 } }, 8, 0.05, function(_, n, i) return grey(0.9 + 0.08 * n.X + (i % 2 == 0 and 0.04 or -0.05)) end, true)
	end }

	-- an onion ring lying flat, outer radius 1
	D.onRing = { 7, function(b)
		local n = 18
		local function pt(i, r, y) local a = i / n * 2 * pi local w = 1 + 0.025 * sin(a * 3 + 1) return V(cos(a) * r * w, y, sin(a) * r * w) end
		local prof = { { 0.86, -0.07 }, { 0.98, -0.08 }, { 1, 0.03 }, { 0.95, 0.09 }, { 0.87, 0.07 } }
		local col = { rgb(214, 232, 170), rgb(150, 212, 84), rgb(214, 240, 160), rgb(255, 255, 244), rgb(236, 246, 212) }
		for i = 1, n do
			for k = 1, #prof do
				local p, q = prof[k], prof[k % #prof + 1]
				b:quad(pt(i, p[1], p[2]), pt(i + 1, p[1], p[2]), pt(i + 1, q[1], q[2]), pt(i, q[1], q[2]), col[k], pt(i + 0.5, 0.93, 0))
			end
		end
	end }

	-- one layer of an onion opened like a petal: hinge at the origin, 1.1 high, bulging towards +Z
	D.onShell = { 8, function(b)
		local P = { { 0, 0.1 }, { 0.1, 0.3 }, { 0.26, 0.45 }, { 0.44, 0.5 }, { 0.62, 0.43 }, { 0.8, 0.27 }, { 0.96, 0.12 }, { 1.12, 0.045 } }
		local S = { { 0, rgb(255, 252, 236) }, { 0.4, rgb(248, 252, 226) }, { 0.75, rgb(206, 236, 150) }, { 1.1, rgb(122, 194, 76) } }
		local n = 6
		local function pt(k, i, d)
			local a = (i / n - 0.5) * 1.24
			local r = P[k][2] * (1 + (i % 2 == 0 and 0.02 or -0.025)) - d
			return V(sin(a) * r, P[k][1] + d * 0.3, cos(a) * r)
		end
		for k = 1, #P - 1 do
			for i = 0, n - 1 do
				local c = ramp(S, (P[k][1] + P[k + 1][1]) / 2)
				local line = i % 2 == 0 and 0.03 or 0.16
				b:quad(pt(k, i, 0), pt(k, i + 1, 0), pt(k + 1, i + 1, 0), pt(k + 1, i, 0), mix(c, rgb(140, 196, 92), line), V(0, P[k][1], -0.3))
				b:quad(pt(k, i, 0.03), pt(k, i + 1, 0.03), pt(k + 1, i + 1, 0.03), pt(k + 1, i, 0.03), mix(c, rgb(255, 255, 240), 0.35), V(0, P[k][1], 3))
			end
			for _, i in ipairs({ 0, n }) do b:quad(pt(k, i, 0), pt(k + 1, i, 0), pt(k + 1, i, 0.03), pt(k, i, 0.03), rgb(255, 255, 246)) end
		end
	end }

	-- a lump of stink, radius about 0.5, flat underneath: the outline of several balls in one skin, so nothing shows inside when it is see-through
	D.onPuff = { 9, function(b)
		b.jit = 0.02
		local balls = { { V(0, 0.05, 0), 0.36 } }
		for i = 1, 6 do
			local a = i / 6 * 2 * pi + 0.3
			balls[#balls + 1] = { V(cos(a) * 0.27, -0.06 + (i % 3) * 0.07, sin(a) * 0.27), 0.21 + (i % 2) * 0.03 }
		end
		local function skin(d)
			local far = 0
			for _, q in ipairs(balls) do
				local h = d:Dot(q[1])
				local w = h * h - q[1]:Dot(q[1]) + q[2] * q[2]
				if w > 0 then far = math.max(far, h + math.sqrt(w)) end
			end
			local p = d * far
			return V(p.X, math.max(p.Y, -0.2), p.Z)
		end
		local col = function(p, n) return grey(0.74 + 0.22 * math.clamp(p.Y * 1.6 + 0.3, 0, 1) + 0.06 * n.Y) end
		local t = b.t
		b.t = {}
		b:blob(V(0, 0, 0), V(1, 1, 1), 0, 2, 1) -- a plain ball first, then every corner is pushed onto that outline
		local round = b.t
		b.t = t
		for _, f in ipairs(round) do b:tri(skin(f[1].Unit), skin(f[2].Unit), skin(f[3].Unit), col, V(0, 0, 0)) end
	end }

	-- a bitten-off bit: a piece of two layers
	D.onChunk = { 10, function(b)
		for l = 0, 1 do
			local r = 0.5 - l * 0.17
			local n = 3
			local function pt(i, d, y) local a = (i / n - 0.5) * 1.5 return V(sin(a) * (r - d), y * (1 - l * 0.15), cos(a) * (r - d) - 0.4) end
			for i = 0, n - 1 do
				b:quad(pt(i, 0, -0.3), pt(i + 1, 0, -0.3), pt(i + 1, 0, 0.3), pt(i, 0, 0.3), rgb(196, 228, 132), V(0, 0, -0.6))
				b:quad(pt(i, 0.13, -0.3), pt(i + 1, 0.13, -0.3), pt(i + 1, 0.13, 0.3), pt(i, 0.13, 0.3), rgb(252, 253, 238), V(0, 0, 2))
				for _, y in ipairs({ -0.3, 0.3 }) do b:quad(pt(i, 0, y), pt(i + 1, 0, y), pt(i + 1, 0.13, y), pt(i, 0.13, y), rgb(255, 255, 246), V(0, 0, 0)) end
			end
			for _, i in ipairs({ 0, n }) do b:quad(pt(i, 0, -0.3), pt(i, 0, 0.3), pt(i, 0.13, 0.3), pt(i, 0.13, -0.3), rgb(240, 246, 214)) end
		end
	end }

	-- a flake of dry skin
	D.onSkin = { 11, function(b)
		local function pt(u, v) return V((u - 0.5) * (0.9 - math.abs(v - 0.5)), (v - 0.5) * 1.1, 0.16 * sin(u * pi) - 0.1 * v) end
		for i = 0, 2 do for k = 0, 2 do b:quad(pt(i / 3, k / 3), pt((i + 1) / 3, k / 3), pt((i + 1) / 3, (k + 1) / 3), pt(i / 3, (k + 1) / 3), i % 2 == 0 and rgb(232, 158, 72) or rgb(204, 122, 50)) end end
	end }
	return D
end
