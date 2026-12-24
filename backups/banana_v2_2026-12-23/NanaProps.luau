-- NanaProps: the shapes the banana's abilities are made of. Built with the map's MeshKit like the vines, the coconut and the pomegranate.
-- Sizes are about 1 long; forward is -Z.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local sin, cos, pi = math.sin, math.cos, math.pi
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local YOLK, GOLD, SUN = rgb(246, 196, 36), rgb(214, 142, 22), rgb(255, 232, 92)
	local BROWN, GREEN, CREAM = rgb(92, 58, 28), rgb(150, 190, 60), rgb(255, 244, 206)
	local function skin(p, n, up) -- lit from above, amber underneath, a few ripe freckles
		local c = mix(GOLD, YOLK, 0.62 + n:Dot(up) * 0.55 + n.X * 0.12)
		c = mix(c, SUN, n:Dot(up) * 0.9 - 0.25)
		return math.noise(p.X * 23, p.Y * 23, p.Z * 17 + 3.3) > 0.42 and mix(c, BROWN, 0.45) or c
	end
	-- a tube with corners along a line of points { position, radius, colour or nil }
	local function tube(b, line, n, wide, up, col)
		local rings = {}
		for i, q in ipairs(line) do
			local d = (line[math.min(i + 1, #line)][1] - line[math.max(i - 1, 1)][1]).Unit
			local side = up:Cross(d).Unit
			local top = d:Cross(side)
			rings[i] = {}
			for k = 1, n do local a = (k + 0.5) / n * 2 * pi rings[i][k] = q[1] + side * cos(a) * q[2] * wide + top * sin(a) * q[2] end
		end
		for i = 1, #line - 1 do
			local mid = (line[i][1] + line[i + 1][1]) / 2
			for k = 1, n do local j = k % n + 1 b:quad(rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k], function(p, nn) return col(p, nn, i) end, mid) end
		end
		for _, e in ipairs({ { 1, 2 }, { #line, #line - 1 } }) do
			for k = 1, n do b:tri(rings[e[1]][k], rings[e[1]][k % n + 1], line[e[1]][1], function(p, nn) return col(p, nn, e[1] == 1 and 0 or #line) end, line[e[2]][1]) end
		end
	end

	-- the big one you ride: lies like a boat, both ends up, the stem in front
	D.bnBoard = { 21, function(b)
		local up, line = V(0, 1, 0), {}
		local r = { 0.022, 0.05, 0.084, 0.102, 0.108, 0.106, 0.096, 0.07, 0.036 }
		for i = 1, 9 do local z = 0.5 - (i - 1) / 8 line[i] = { V(0, z * z * 0.78 + (z < 0 and -z * 0.05 or 0), z), r[i] } end
		line[10] = { V(0, 0.29, -0.545), 0.026 }
		line[11] = { V(0, 0.345, -0.56), 0.032 }
		tube(b, line, 6, 1.22, up, function(p, n, i)
			if i <= 0 then return BROWN elseif i == 1 then return mix(BROWN, GOLD, 0.25) end
			if i >= 10 then return BROWN elseif i == 9 then return mix(GREEN, BROWN, 0.3) elseif i == 8 then return mix(skin(p, n, up), GREEN, 0.55) end
			return skin(p, n, up)
		end)
	end }
	-- the one that comes back: bent in the middle, lies flat
	D.bnRang = { 22, function(b)
		local up, line = V(0, 1, 0), {}
		local a, c, e = V(-0.5, 0, 0.3), V(0, 0, -0.44), V(0.5, 0, 0.3)
		local r = { 0.03, 0.062, 0.088, 0.106, 0.116, 0.106, 0.088, 0.062, 0.034 }
		for i = 1, 9 do local k = (i - 1) / 8 line[i] = { a:Lerp(c, k):Lerp(c:Lerp(e, k), k), r[i] } end
		tube(b, line, 6, 1.05, up, function(p, n, i)
			if i <= 1 or i >= 8 then return i == 8 and mix(GREEN, BROWN, 0.45) or BROWN end
			return skin(p, n, up)
		end)
	end }
	-- one strip of the peel: starts at the stem, falls outwards (+Z), its tip curls up again. The pale side is underneath
	D.bnStrip = { 23, function(b)
		local line = { { 0, 0, 0.13 }, { 0.16, 0.035, 0.2 }, { 0.36, -0.06, 0.25 }, { 0.58, -0.22, 0.235 }, { 0.78, -0.33, 0.18 }, { 0.93, -0.33, 0.105 }, { 1.03, -0.24, 0.03 } }
		local function at(i, s, low) -- the middle is a ridge
			local q = line[i]
			return V(s * q[3], q[2] - math.abs(s) * q[3] * 0.42 - (low and 0.05 or 0), q[1] - (low and i == #line and 0.03 or 0))
		end
		for i = 1, #line - 1 do
			for _, s in ipairs({ -1, 1 }) do
				local mid = (at(i, s * 0.5) + at(i + 1, s * 0.5)) / 2
				local out = function(p, n) return i == #line - 1 and mix(BROWN, GOLD, 0.35) or mix(skin(p, n, V(0, 1, 0)), GREEN, i == 1 and 0.4 or 0) end
				b:quad(at(i, 0), at(i, s), at(i + 1, s), at(i + 1, 0), out, mid - V(0, 1, 0))
				b:quad(at(i, 0, true), at(i, s, true), at(i + 1, s, true), at(i + 1, 0, true), mix(CREAM, rgb(236, 206, 130), (i % 2) * 0.3), mid + V(0, 1, 0))
				b:quad(at(i, s), at(i + 1, s), at(i + 1, s, true), at(i, s, true), rgb(250, 222, 130), V(0, mid.Y, mid.Z))
			end
		end
	end }
	-- the stem the strips hang from, 1 high
	D.bnStem = { 24, function(b)
		b:lathe(V(0, 0, 0), { { -0.16, 0.3 }, { 0.02, 0.36, 0.04 }, { 0.2, 0.24, 0.05 }, { 0.42, 0.13 }, { 0.8, 0.105, 0.05 }, { 0.86, 0.17 }, { 1, 0.15 } }, 6, { bottom = true, col = function(p, n)
			if p.Y > 0.78 then return BROWN end
			return mix(mix(skin(p, n, V(0, 1, 0)), GREEN, p.Y * 1.6), BROWN, p.Y * 1.3 - 0.6)
		end })
	end }
	-- a slice, 1 wide
	D.bnSlice = { 25, function(b)
		local n, r = 8, 0.5
		local function p(a, rr, y) return V(cos(a) * rr, y, sin(a) * rr) end
		for i = 1, n do
			local a0, a1 = i / n * 2 * pi, (i + 1) / n * 2 * pi
			b:quad(p(a0, r, -0.12), p(a1, r, -0.12), p(a1, r, 0.12), p(a0, r, 0.12), i % 2 == 0 and YOLK or SUN, V(0, 0, 0))
			for _, y in ipairs({ -0.12, 0.12 }) do
				b:quad(p(a0, r, y), p(a1, r, y), p(a1, r * 0.8, y), p(a0, r * 0.8, y), SUN, V(0, 0, 0))
				b:tri(p(a0, r * 0.8, y), p(a1, r * 0.8, y), V(0, y, 0), mix(CREAM, rgb(250, 226, 160), (i % 2) * 0.5), V(0, 0, 0))
				if i <= 3 then -- the three little seeds
					local a = i / 3 * 2 * pi
					b:tri(p(a - 0.35, 0.13, y * 1.12), p(a + 0.35, 0.13, y * 1.12), p(a, 0.27, y * 1.12), rgb(150, 104, 58), V(0, 0, 0))
				end
			end
		end
	end }
	return D
end
