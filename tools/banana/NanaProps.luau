-- NanaProps: the shapes the banana's abilities are made of. Built with the map's MeshKit like the vines, the coconut and the pomegranate.
-- Folded like origami: flat faces, sharp creases, every second face a little darker.
-- Sizes are about 1 long; forward is -Z.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local sin, cos, pi = math.sin, math.cos, math.pi
	local UP, O = V(0, 1, 0), V(0, 0, 0)
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local YOLK, GOLD, SUN = rgb(246, 196, 36), rgb(214, 142, 22), rgb(255, 232, 92)
	local BROWN, GREEN, CREAM = rgb(92, 58, 28), rgb(150, 190, 60), rgb(255, 244, 206)
	local function skin(n) -- lit from above, amber underneath
		return mix(mix(GOLD, YOLK, 0.62 + n.Y * 0.55 + n.X * 0.12), SUN, n.Y * 0.9 - 0.25)
	end
	local function fold(c, odd) return odd and mix(c, GOLD, 0.42) or mix(c, SUN, 0.25) end -- the two sides of a crease
	-- a tube with ridges along a line of points { position, radius }: every second corner is a crease that lies deeper
	local function tube(b, line, ridges, deep, wide, up, col)
		local n, rings = ridges * 2, {}
		for i, q in ipairs(line) do
			local d = (line[math.min(i + 1, #line)][1] - line[math.max(i - 1, 1)][1]).Unit
			local side = up:Cross(d).Unit
			local top = d:Cross(side)
			rings[i] = {}
			for k = 1, n do
				local a = pi / 2 + (k - 1) / n * 2 * pi -- a ridge on top
				local r = q[2] * (k % 2 == 1 and 1 or deep)
				rings[i][k] = q[1] + side * cos(a) * r * wide + top * sin(a) * r
			end
		end
		for i = 1, #line - 1 do
			local mid = (line[i][1] + line[i + 1][1]) / 2
			for k = 1, n do
				local j = k % n + 1
				b:quad(rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k], function(_, nn) return col(nn, i, k % 2 == 0) end, mid)
			end
		end
		for _, e in ipairs({ { 1, 2 }, { #line, #line - 1 } }) do
			for k = 1, n do b:tri(rings[e[1]][k], rings[e[1]][k % n + 1], line[e[1]][1], function(_, nn) return col(nn, e[1] == 1 and 0 or #line, k % 2 == 0) end, line[e[2]][1]) end
		end
	end

	-- the big one you ride: lies like a boat, both ends up, the stem in front
	D.bnBoard = { 21, function(b)
		local line = {}
		local r = { 0.022, 0.056, 0.086, 0.108, 0.106, 0.11, 0.094, 0.072, 0.036 }
		for i = 1, 9 do local z = 0.5 - (i - 1) / 8 line[i] = { V(0, z * z * 0.78 + (z < 0 and -z * 0.05 or 0), z), r[i] } end
		line[10] = { V(0, 0.29, -0.545), 0.026 }
		line[11] = { V(0, 0.345, -0.56), 0.034 }
		tube(b, line, 5, 0.72, 1.25, UP, function(n, i, odd)
			if i <= 0 or i >= 10 then return BROWN elseif i == 1 then return mix(BROWN, GOLD, 0.25) elseif i == 9 then return mix(GREEN, BROWN, 0.3) end
			local c = fold(skin(n), odd)
			return i == 8 and mix(c, GREEN, 0.55) or c
		end)
	end }
	-- the one that comes back: bent in the middle, lies flat
	D.bnRang = { 22, function(b)
		local line = {}
		local a, c, e = V(-0.5, 0, 0.3), V(0, 0, -0.44), V(0.5, 0, 0.3)
		local r = { 0.03, 0.066, 0.09, 0.112, 0.118, 0.112, 0.09, 0.066, 0.034 }
		for i = 1, 9 do local k = (i - 1) / 8 line[i] = { a:Lerp(c, k):Lerp(c:Lerp(e, k), k), r[i] } end
		tube(b, line, 5, 0.72, 1.05, UP, function(n, i, odd)
			if i <= 1 or i >= 8 then return i == 8 and mix(GREEN, BROWN, 0.45) or BROWN end
			return fold(skin(n), odd)
		end)
	end }
	-- one strip of the peel: starts at the stem, falls outwards (+Z) in sharp folds, its tip stands up again. The pale side is underneath
	D.bnStrip = { 23, function(b)
		local THICK, PALE = 0.035, rgb(236, 206, 130)
		local line = { { 0, 0, 0.12 }, { 0.2, 0.08, 0.23 }, { 0.42, -0.09, 0.28 }, { 0.62, -0.17, 0.21 }, { 0.84, -0.33, 0.17 }, { 0.93, -0.23, 0.1 } } -- out, height, half the width
		local crest = { [0] = 0.055, -0.012, 0.02 } -- across: a ridge in the middle, a crease on both sides, the rim up again
		local tip = V(0, -0.1, 1.03)
		local function at(i, s, low)
			local q, k = line[i], math.abs(s)
			return V(s / 2 * q[3], q[2] + crest[k] * math.min(1, q[3] / 0.2) - k / 2 * q[3] * 0.32 - (low and THICK or 0), q[1])
		end
		for s = -2, 1 do
			local odd = s % 2 == 0
			local pale = odd and mix(CREAM, PALE, 0.5) or CREAM
			for i = 1, #line - 1 do
				local mid = (at(i, s) + at(i + 1, s + 1)) / 2
				b:quad(at(i, s), at(i, s + 1), at(i + 1, s + 1), at(i + 1, s), function(_, n)
					local c = fold(skin(n), odd)
					return i == 1 and mix(c, GREEN, 0.4) or i == #line - 1 and mix(c, BROWN, 0.25) or c
				end, mid - UP)
				b:quad(at(i, s, true), at(i, s + 1, true), at(i + 1, s + 1, true), at(i + 1, s, true), pale, mid + UP)
			end
			b:tri(at(#line, s), at(#line, s + 1), tip, odd and BROWN or mix(BROWN, GOLD, 0.25), V(0, -1.2, 0.8))
			b:tri(at(#line, s, true), at(#line, s + 1, true), tip, mix(BROWN, GOLD, 0.4), V(0, 0.8, 0.8))
		end
		for i = 1, #line - 1 do
			for _, s in ipairs({ -2, 2 }) do b:quad(at(i, s), at(i + 1, s), at(i + 1, s, true), at(i, s, true), rgb(255, 238, 170), V(0, at(i, s).Y, line[i][1])) end
		end
	end }
	-- the stem the strips hang from, 1 high: five ridges, one for each strip
	D.bnStem = { 24, function(b)
		tube(b, { { V(0, -0.16, 0), 0.3 }, { V(0, 0.04, 0), 0.4 }, { V(0, 0.22, 0), 0.24 }, { V(0, 0.45, 0), 0.15 }, { V(0, 0.78, 0), 0.115 }, { V(0, 0.84, 0), 0.19 }, { V(0, 1, 0), 0.16 } }, 5, 0.68, 1, V(0, 0, 1), function(n, i, odd)
			if i >= 5 then return odd and BROWN or mix(BROWN, GOLD, 0.22) end
			local c = fold(skin(n), odd)
			return i <= 1 and c or mix(mix(c, GREEN, i * 0.22), BROWN, i * 0.24 - 0.55)
		end)
	end }
	-- a slice, 1 wide: a folded fan
	D.bnSlice = { 25, function(b)
		local n, r = 8, 0.5
		local function p(a, rr, y) return V(cos(a) * rr, y, sin(a) * rr) end
		for i = 1, n do
			local a0, a1 = i / n * 2 * pi, (i + 1) / n * 2 * pi
			b:quad(p(a0, r, -0.12), p(a1, r, -0.12), p(a1, r, 0.12), p(a0, r, 0.12), i % 2 == 0 and YOLK or SUN, O)
			for _, y in ipairs({ -0.12, 0.12 }) do
				b:quad(p(a0, r, y), p(a1, r, y), p(a1, r * 0.8, y), p(a0, r * 0.8, y), SUN, O)
				local y0, y1 = i % 2 == 0 and y or y * 0.45, i % 2 == 0 and y * 0.45 or y
				b:quad(p(a0, r * 0.8, y), p(a1, r * 0.8, y), p(a1, r * 0.42, y1), p(a0, r * 0.42, y0), i % 2 == 0 and CREAM or mix(CREAM, rgb(244, 212, 136), 0.6), O)
				b:tri(p(a0, r * 0.42, y0), p(a1, r * 0.42, y1), V(0, y * 0.7, 0), i % 2 == 0 and mix(CREAM, rgb(244, 212, 136), 0.45) or CREAM, O)
				if i <= 3 then -- the three little seeds
					local a = i / 3 * 2 * pi
					b:tri(p(a - 0.35, 0.13, y * 1.16), p(a + 0.35, 0.13, y * 1.16), p(a, 0.27, y * 1.16), rgb(150, 104, 58), O)
				end
			end
		end
	end }
	return D
end
