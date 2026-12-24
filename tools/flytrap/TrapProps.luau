-- TrapProps: the shapes the flytrap's abilities are made of. Built with the map's MeshKit like the vines, the pomegranate and the banana.
-- Jaws: the hinge lies on the X axis at the origin, the mouth opens towards -Z, the outside is +Y, the teeth point to -Y. About 1 long.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local sin, cos, pi, rad = math.sin, math.cos, math.pi, math.rad
	local UP, O = V(0, 1, 0), V(0, 0, 0)
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local function grey(v) v = math.clamp(v, 0, 1) return Color3.new(v, v, v) end
	local DEEP, MID, LIME = rgb(38, 104, 44), rgb(82, 170, 54), rgb(176, 226, 82)
	local LIP, IVORY = rgb(222, 240, 128), rgb(255, 250, 222)
	local ROSE, RED, WINE = rgb(255, 120, 122), rgb(222, 44, 66), rgb(120, 14, 44)
	local function skin(n, k) return mix(mix(DEEP, MID, 0.5 + n.Y * 0.5 + n.X * 0.12), LIME, k) end -- lit from above; k: how close to the rim

	-- one half of the mouth. shift: where the teeth sit, so that both halves lock into each other
	local function jaw(b, first, last, shift)
		local n = 18
		local function p(i, s, y) -- a rounded trap: broad at the front, straight at the hinge
			local a = i / n * 2 * pi
			local c = cos(a)
			local crease = i % 2 == 0 and 1 or 0.965
			return V(sin(a) * 0.58 * s * crease * (1 - 0.1 * math.max(0, -c)), y * (i % 2 == 0 and 1 or 0.88), -0.5 - c * (c > 0 and 0.52 or 0.5) * s * crease)
		end
		local out = { { 1, 0.02 }, { 0.94, 0.13 }, { 0.74, 0.25 }, { 0.4, 0.34 } }
		local inn = { { 0.85, 0.035 }, { 0.74, 0.12 }, { 0.5, 0.2 }, { 0.24, 0.235 } }
		for i = 0, n - 1 do
			for k = 1, #out - 1 do
				local q, w = out[k], out[k + 1]
				b:quad(p(i, q[1], q[2]), p(i + 1, q[1], q[2]), p(i + 1, w[1], w[2]), p(i, w[1], w[2]), function(_, nn) return mix(skin(nn, k == 1 and 0.75 or k == 2 and 0.28 or 0), DEEP, i % 2 * 0.16) end, V(0, -0.4, -0.5))
			end
			b:tri(p(i, 0.4, 0.34), p(i + 1, 0.4, 0.34), V(0, 0.37, -0.46), function(_, nn) return mix(skin(nn, 0), DEEP, i % 2 * 0.16) end, V(0, -0.4, -0.5))
			b:quad(p(i, 1, 0.02), p(i + 1, 1, 0.02), p(i + 1, 0.85, 0.035), p(i, 0.85, 0.035), i % 2 == 0 and LIP or mix(LIP, LIME, 0.35), V(0, 3, -0.5)) -- the lip
			for k = 1, #inn - 1 do
				local q, w = inn[k], inn[k + 1]
				b:quad(p(i, q[1], q[2]), p(i + 1, q[1], q[2]), p(i + 1, w[1], w[2]), p(i, w[1], w[2]), mix(k == 1 and mix(ROSE, LIP, 0.25) or k == 2 and mix(RED, ROSE, 0.3) or RED, WINE, i % 2 * 0.18), V(0, 3, -0.5))
			end
			b:tri(p(i, 0.24, 0.235), p(i + 1, 0.24, 0.235), V(0, 0.25, -0.48), mix(WINE, RED, i % 2 * 0.3), V(0, 3, -0.5))
		end
		for _, q in ipairs({ { 0.2, -0.62 }, { -0.2, -0.62 }, { 0, -0.36 } }) do -- the three hairs it feels with
			local at = V(q[1], 0.2, q[2])
			for k = 1, 3 do
				local a0, a1 = k / 3 * 2 * pi, (k + 1) / 3 * 2 * pi
				b:tri(at + V(cos(a0), 0, sin(a0)) * 0.018, at + V(cos(a1), 0, sin(a1)) * 0.018, at + V(q[1] * 0.2, -0.17, -0.03), k == 1 and rgb(255, 214, 120) or rgb(240, 160, 90), at)
			end
		end
		-- long curved teeth all around the front
		for i = first, last do
			local a = rad((i + shift) * 25)
			local w = cos(a / 2.6)
			local r = V(sin(a), 0, -cos(a)) -- outwards
			local t = V(cos(a), 0, sin(a)) -- along the rim
			local c = cos(a)
			local base = V(sin(a) * 0.55 * (1 - 0.1 * math.max(0, -c)), 0.03, -0.5 - c * (c > 0 and 0.495 or 0.475))
			local len = 0.36 * w * w
			local rows = { { base, 0.05, 0.036 }, { base + r * len * 0.24 - UP * len * 0.4, 0.036, 0.026 }, { base + r * len * 0.23 - UP * len * 0.8, 0.019, 0.014 } }
			local tip = base + r * len * 0.06 - UP * len * 1.12
			local function ring(q) return { q[1] + t * q[2], q[1] + r * q[3], q[1] - t * q[2], q[1] - r * q[3] } end
			for k = 1, 3 do
				local x = ring(rows[k])
				local y = rows[k + 1] and ring(rows[k + 1])
				for e = 1, 4 do
					local f = e % 4 + 1
					local col = mix(mix(LIP, IVORY, k * 0.4 - 0.1), LIME, e % 2 * 0.14)
					if y then b:quad(x[e], x[f], y[f], y[e], col, (rows[k][1] + rows[k + 1][1]) / 2) else b:tri(x[e], x[f], tip, IVORY, rows[k][1]) end
				end
			end
		end
	end
	D.ftJawTop = { 31, function(b) jaw(b, -4, 4, 0) end }
	D.ftJawLow = { 32, function(b) jaw(b, -4, 3, 0.5) end }

	-- the pointed collar where the neck meets the head: opens along +Y
	D.ftCollar = { 33, function(b)
		local n = 7
		for i = 1, n do
			local a0, a1 = (i - 0.5) / n * 2 * pi, (i + 0.5) / n * 2 * pi
			local am = (a0 + a1) / 2
			local function p(a, r, y) return V(cos(a) * r, y, sin(a) * r) end
			b:quad(p(a0, 0.3, 0), p(a1, 0.3, 0), p(a1, 0.44, 0.3), p(a0, 0.44, 0.3), function(_, nn) return mix(skin(nn, 0.1), DEEP, i % 2 * 0.2) end, V(0, 0.1, 0))
			b:tri(p(a0, 0.44, 0.3), p(a1, 0.44, 0.3), p(am, 0.78, 0.46), i % 2 == 0 and LIME or mix(LIME, MID, 0.4), V(0, 0.5, 0))
		end
	end }
	-- the fat body it all grows from, 1 high, standing on its lower end
	D.ftBulb = { 34, function(b)
		b:lathe(O, { { 0, 0.2 }, { 0.14, 0.44, 0.03 }, { 0.38, 0.56, 0.04 }, { 0.62, 0.47, 0.04 }, { 0.84, 0.28, 0.03 }, { 1, 0.17 } }, 11, { bottom = true, col = function(p, n)
			local c = mix(mix(DEEP, MID, 0.45 + n.Y * 0.6 + n.X * 0.15), LIME, (p.Y - 0.72) * 2)
			return mix(c, rgb(170, 62, 70), (0.36 - p.Y) * 1.5)
		end })
	end }
	-- a broad folded leaf: from the origin outwards along +Z, 1 long
	D.ftLeaf = { 35, function(b)
		local line = { { 0, 0, 0.07 }, { 0.2, 0.09, 0.13 }, { 0.42, 0.15, 0.25 }, { 0.68, 0.13, 0.27 }, { 0.88, 0.05, 0.16 } } -- out, height, half the width
		local tip = V(0, -0.05, 1.04)
		local function at(i, s, low) local q = line[i] return V(s * q[3], q[2] + math.abs(s) * q[3] * 0.42 - (low and 0.03 or 0), q[1]) end
		for _, s in ipairs({ -1, 1 }) do
			for i = 1, #line - 1 do
				local function col(_, n) return mix(mix(DEEP, MID, 0.3 + n.Y * 0.55 + s * 0.14), LIME, i % 2 * 0.16 + (i >= 4 and 0.2 or 0)) end
				b:quad(at(i, 0), at(i, s), at(i + 1, s), at(i + 1, 0), col, V(0, -2, 0.5))
				b:quad(at(i, 0, true), at(i, s, true), at(i + 1, s, true), at(i + 1, 0, true), mix(DEEP, MID, 0.3), V(0, 2, 0.5))
				b:quad(at(i, s), at(i + 1, s), at(i + 1, s, true), at(i, s, true), LIME, V(0, 0, 0.5))
			end
			b:tri(at(#line, 0), at(#line, s), tip, LIME, V(0, -2, 0.5))
			b:tri(at(#line, 0, true), at(#line, s, true), tip, MID, V(0, 2, 0.5))
		end
	end }
	-- the acid: a flat pool, radius about 1, with a raised edge and facets, so you see it turn. Grey: takes the part's colour
	D.ftPool = { 36, function(b)
		b.jit = 0.03
		local n, r = 28, {}
		for i = 1, n do r[i] = 0.97 + math.sin(i * 0.9) * 0.06 + math.sin(i * 1.57 + 1) * 0.045 end
		local function p(i, s, y) i = (i - 1) % n + 1 local a = i / n * 2 * pi return V(cos(a) * r[i] * s, y, sin(a) * r[i] * s) end
		local below = V(0, -4, 0)
		for i = 1, n do
			b:quad(p(i, 1, 0), p(i + 1, 1, 0), p(i + 1, 0.95, 0.06), p(i, 0.95, 0.06), grey(0.66), below)
			b:quad(p(i, 0.95, 0.06), p(i + 1, 0.95, 0.06), p(i + 1, 0.87, 0.03), p(i, 0.87, 0.03), grey(0.98), below)
			b:quad(p(i, 0.87, 0.03), p(i + 1, 0.87, 0.03), p(i + 1, 0.55, 0.035), p(i, 0.55, 0.035), grey(0.7 + (i * 7 % 5) * 0.05), below)
			b:tri(p(i, 0.55, 0.035), p(i + 1, 0.55, 0.035), V(0, 0.045, 0), grey(0.76 + (i * 3 % 4) * 0.055), below)
		end
	end }
	-- a bubble: the upper half of a ball, radius 0.5, standing on the pool
	D.ftBubble = { 37, function(b)
		b.jit = 0.03
		b:lathe(O, { { 0, 0.5 }, { 0.24, 0.43 }, { 0.42, 0.25 } }, 8, { peak = 0.08, col = function(_, n) return grey(0.72 + n.Y * 0.16 + n.X * 0.14) end })
		b:blob(V(0.2, 0.36, -0.16), V(0.07, 0.05, 0.07), 0, 0, grey(1)) -- a glint
	end }
	-- what is left over: a cartoon bone, 1 long along X
	D.ftBone = { 38, function(b)
		b.jit = 0.02
		b.cf = CFrame.Angles(0, 0, pi / 2)
		b:lathe(O, { { -0.4, 0.1 }, { 0, 0.075 }, { 0.4, 0.1 } }, 6, { col = rgb(244, 236, 212) })
		for _, y in ipairs({ -0.42, 0.42 }) do for _, z in ipairs({ -0.1, 0.1 }) do b:blob(V(0, y, z), V(0.12, 0.13, 0.13), 0, 0, rgb(255, 250, 232)) end end
		b.cf = nil
	end }
	return D
end
