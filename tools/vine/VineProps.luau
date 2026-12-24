-- VineProps: the shapes the three vine abilities are made of. Built with the map's MeshKit, so they share its low-poly look.
-- Long pieces start at the origin and point along +Y. Grey pieces get their colour from the part.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local function grey(v) return Color3.new(v, v, v) end
	local function facet(lo, hi) -- light on one side, dark on the other, whatever the light in the world
		return function(_, n) return grey(lo + (hi - lo) * (0.5 + 0.35 * n.X + 0.15 * n.Z)) end
	end
	local function horn(b, pts, r0, tip, n, col) -- a tapering tube through points, col(k)
		local rings = {}
		for i, p in ipairs(pts) do
			local d = ((pts[i + 1] or p) - (pts[i - 1] or p)).Unit
			local s = d:Cross(math.abs(d.Z) > 0.92 and V(0, 1, 0) or V(0, 0, 1)).Unit
			local u = s:Cross(d)
			local r = r0 * (1 - ((i - 1) / (#pts - 1)) ^ 1.15 * (1 - tip))
			rings[i] = {}
			for k = 1, n do local a = k / n * math.pi * 2 rings[i][k] = p + (s * math.cos(a) + u * math.sin(a)) * r end
		end
		for i = 1, #pts - 1 do
			local mid = (pts[i] + pts[i + 1]) / 2
			for k = 1, n do local j = k % n + 1 b:quad(rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k], col((i - 0.5) / (#pts - 1)), mid) end
		end
	end
	local function curve(p0, p1, p2, n) local t = {} for i = 0, n do local k = i / n t[i + 1] = p0:Lerp(p1, k):Lerp(p1:Lerp(p2, k), k) end return t end

	D.vnSeg = { 2, function(b) -- one link of a vine, 1 long and 1 thick; the round ends hide in the next link
		b:lathe(V(0, 0, 0), { { -0.16, 0.5 }, { 0, 0.98, 0.02 }, { 0.5, 0.9, 0.05 }, { 1, 0.97, 0.02 }, { 1.16, 0.5 } }, 7, { straight = true, col = facet(0.66, 1), bottom = true })
	end }
	D.vnSpike = { 4, function(b) b:lathe(V(0, 0, 0), { { -0.2, 0.9 }, { 0.6, 0.72, 0.04 }, { 1.7, 0.36, 0.04 }, { 2.8, 0.02 } }, 6, { straight = true, col = facet(0.7, 1), bottom = true }) end }
	D.vnThorn = { 5, function(b)
		horn(b, curve(V(0, -0.1, 0), V(0, 0.55, 0), V(0.34, 1, 0), 5), 0.3, 0.03, 5, function(k) return mix(rgb(96, 150, 58), rgb(255, 246, 206), k * 1.5) end)
	end }
	D.vnLeaf = { 6, function(b) -- 1 long, the upper side looks at -Z
		local prof = { { 0, 0.03 }, { 0.16, 0.3 }, { 0.42, 0.44 }, { 0.72, 0.29 }, { 1, 0 } }
		for i = 1, #prof - 1 do
			local a, c = prof[i], prof[i + 1]
			local function at(p, s) return V(s * p[2], p[1], (s == 0 and 0.1 or -0.05) * math.sin(math.pi * math.min(p[1] + 0.05, 1)) + p[1] * p[1] * 0.22) end
			b:quad(at(a, 0), at(a, 1), at(c, 1), at(c, 0), grey(i % 2 == 0 and 1 or 0.93))
			b:quad(at(a, 0), at(a, -1), at(c, -1), at(c, 0), grey(i % 2 == 0 and 0.76 or 0.7))
		end
	end }
	D.vnClaw = { 7, function(b) -- one finger of the grapple, bends towards +X
		horn(b, curve(V(0, -0.1, 0), V(-0.75, 0.95, 0), V(0.62, 1.9, 0), 8), 0.27, 0.04, 6, function(k) return k < 0.5 and mix(rgb(52, 126, 38), rgb(118, 200, 62), k * 2) or mix(rgb(214, 224, 130), rgb(255, 250, 224), k * 2 - 1) end)
		horn(b, { V(-0.33, 0.9, 0), V(-0.62, 1.12, 0), V(-0.72, 1.42, 0) }, 0.13, 0.05, 5, function() return rgb(255, 246, 206) end)
	end }
	D.vnBud = { 8, function(b) -- the knuckle behind the claw
		b:lathe(V(0, 0, 0), { { -0.75, 0.25 }, { -0.35, 0.62, 0.04 }, { 0.15, 0.72, 0.04 }, { 0.5, 0.45, 0.04 }, { 0.68, 0.1 } }, 8, { bottom = true, col = function(p, n) return p.Y > 0.2 and rgb(218, 182, 255) or mix(rgb(52, 126, 38), rgb(118, 200, 62), 0.5 + n.X * 0.5) end })
	end }
	D.vnPetal = { 9, function(b) -- 1 long, hinge at the origin, the inside looks at -Z
		local prof = { { 0, 0.06, 0 }, { 0.18, 0.2, 0.1 }, { 0.45, 0.36, 0.2 }, { 0.75, 0.34, 0.17 }, { 0.94, 0.17, 0.02 }, { 1.04, 0, -0.08 } }
		local ramp = { rgb(150, 84, 214), rgb(186, 128, 244), rgb(214, 170, 255), rgb(236, 210, 255), rgb(252, 240, 255) }
		for i = 1, #prof - 1 do
			local a, c = prof[i], prof[i + 1]
			local function at(p, s) return V(s * p[2], p[1], p[3] - math.abs(s) * p[2] * 0.42) end
			b:quad(at(a, 0), at(a, 1), at(c, 1), at(c, 0), ramp[i])
			b:quad(at(a, 0), at(a, -1), at(c, -1), at(c, 0), mix(ramp[i], rgb(120, 60, 190), 0.16))
		end
	end }
	D.vnCore = { 10, function(b)
		b:blob(V(0, 0.2, 0), V(0.5, 0.42, 0.5), 0.06, 1, function(p) return mix(rgb(255, 178, 40), rgb(255, 236, 120), p.Y * 1.6) end)
		for i = 0, 6 do local a = i / 7 * 6.283 b:box(CFrame.new(math.cos(a) * 0.3, 0.62, math.sin(a) * 0.3), V(0.09, 0.5, 0.09), rgb(255, 240, 150), 0.6) b:blob(V(math.cos(a) * 0.3, 0.9, math.sin(a) * 0.3), V(0.1, 0.1, 0.1), 0, 0, rgb(255, 214, 70)) end
	end }
	D.vnFlower = { 11, function(b) -- a small open flower looking up
		for i = 0, 4 do
			local M = CFrame.Angles(0, i / 5 * 6.283, 0)
			local function p(x, y, z) return M * V(x, y, z) end
			b:quad(p(0, 0.05, 0), p(0.3, 0.26, -0.42), p(0, 0.3, -0.92), p(0, 0.13, -0.42), rgb(222, 188, 255))
			b:quad(p(0, 0.05, 0), p(-0.3, 0.26, -0.42), p(0, 0.3, -0.92), p(0, 0.13, -0.42), rgb(246, 230, 255))
		end
		b:blob(V(0, 0.16, 0), V(0.2, 0.16, 0.2), 0.05, 0, rgb(255, 214, 80))
	end }
	D.vnMound = { 12, function(b) -- earth pushed aside, radius 1
		local r = Random.new(5)
		for i = 0, 8 do
			local a = i / 9 * 6.283 + r:NextNumber() * 0.3
			local s = 0.24 + r:NextNumber() * 0.2
			local dir = V(math.cos(a), 0, math.sin(a))
			b:box(CFrame.lookAt(dir * (0.72 + r:NextNumber() * 0.2), dir * 3) * CFrame.Angles(math.rad(38 + r:NextNumber() * 25), 0, r:NextNumber() - 0.5), V(s * 1.5, s * 0.9, s * 1.7), mix(rgb(92, 60, 38), rgb(140, 96, 58), r:NextNumber()), 0.65)
		end
		b:lathe(V(0, 0, 0), { { -0.2, 0.86 }, { 0.12, 0.5, 0.1 }, { 0.16, 0.2 } }, 8, { col = rgb(74, 48, 32) })
	end }
	return D
end
