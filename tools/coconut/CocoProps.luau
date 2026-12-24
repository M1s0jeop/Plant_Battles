-- CocoProps: the shapes Coconut Slam is made of. Built with the map's MeshKit like the vines, so they share one low-poly look.
-- Long pieces start at the origin and point along +Y. Grey pieces get their colour from the part.
local V, rgb = Vector3.new, Color3.fromRGB
return function()
	local D = {}
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local function grey(v) return Color3.new(v, v, v) end
	local HUSK = { rgb(84, 52, 30), rgb(150, 100, 56) }

	-- half a coconut, radius 0.5: the round end looks down (-Y), the white hollow opens upwards. Two of them face to face are a whole nut
	D.ccShell = { 3, function(b)
		b:lathe(V(0, 0, 0), { { -0.5, 0.1 }, { -0.44, 0.27, 0.05 }, { -0.28, 0.42, 0.05 }, { -0.06, 0.5, 0.04 }, { 0.06, 0.505 } }, 9, { straight = true, bottom = true, top = false, col = function(p, n) return mix(HUSK[1], HUSK[2], 0.45 + n.X * 0.3 + n.Y * 0.35 + math.noise(p.X * 9, p.Y * 5, p.Z * 9) * 0.5) end })
		local milk, shade = rgb(255, 250, 236), rgb(226, 214, 190)
		local function ring(y, r) local t = {} for i = 1, 9 do local a = i / 9 * 2 * math.pi t[i] = V(math.cos(a) * r, y, math.sin(a) * r) end return t end
		local o, i1, i2 = ring(0.06, 0.505), ring(0.09, 0.4), ring(-0.2, 0.3)
		for i = 1, 9 do
			local j = i % 9 + 1
			b:quad(o[i], o[j], i1[j], i1[i], milk, V(0, -5, 0))
			b:quad(i1[i], i1[j], i2[j], i2[i], shade, (i1[i] + i1[j]) * 1.5)
			b:tri(i2[i], i2[j], V(0, -0.3, 0), rgb(240, 232, 212), V(0, -5, 0))
		end
		for i = 0, 2 do -- the three dark spots: a surprised little face
			local a = math.pi / 2 + i / 3 * 2 * math.pi
			b:blob(V(math.cos(a) * 0.19, -0.455, math.sin(a) * 0.19), V(0.085, 0.05, 0.085), 0, 0, rgb(38, 22, 14))
		end
		for i = 0, 6 do -- loose husk hair
			local a = i * 2.4
			local out = V(math.cos(a), 0, math.sin(a))
			local p = out * 0.47 + V(0, -0.12 + (i % 3) * 0.06, 0)
			local side = V(-out.Z, 0, out.X) * 0.045
			b:tri(p - side, p + side, p + out * 0.13 + V(0, 0.17, 0), rgb(186, 134, 78))
		end
	end }
	-- one ring of a palm trunk, 1 long and 1 thick, wider at the upper end
	D.ccRing = { 4, function(b)
		b:lathe(V(0, 0, 0), { { -0.1, 0.74 }, { 0.62, 0.86, 0.03 }, { 0.98, 1.1, 0.03 }, { 1.06, 0.72 } }, 7, { straight = true, bottom = true, col = function(p, n) return grey((p.Y > 0.6 and 1 or 0.8) - 0.17 + 0.17 * (0.7 * n.X + 0.3 * n.Z)) end })
	end }
	-- a palm frond, 1 long, bows over towards +Z, the upper side looks at -Z
	D.ccFrond = { 5, function(b)
		local function rib(k) return V(0, math.sin(k * 1.35) / 1.35 * 1.02, (1 - math.cos(k * 1.35)) * 0.62) end
		local n = 7
		for i = 0, n - 1 do
			local k0, k1 = i / n, (i + 1) / n
			local a, c = rib(k0), rib(k1)
			local w = 0.27 * math.sin(math.pi * (0.16 + 0.8 * (k0 + k1) / 2)) + 0.03
			for _, s in ipairs({ 1, -1 }) do -- a leaflet on both sides, pointing forward and hanging a little
				local tip = rib(math.min(1, k1 + 0.13)) + V(s * w, 0, w * 0.42)
				b:tri(a, c, tip, grey((s > 0 and 0.98 or 0.76) - (i % 2) * 0.07))
			end
			local r = V(0.018, 0, 0)
			b:quad(a - r, a + r, c + r, c - r, grey(1))
		end
		b:tri(rib(0.86) - V(0.05, 0, 0), rib(0.86) + V(0.05, 0, 0), rib(1.1), grey(0.96))
	end }
	-- a broken piece of shell
	D.ccChip = { 6, function(b)
		b:box(CFrame.new(0, -0.08, 0), V(1, 0.2, 0.8), rgb(112, 72, 40), 0.86)
		b:box(CFrame.new(0, 0.09, 0) * CFrame.Angles(0, 0.2, 0), V(0.8, 0.16, 0.62), rgb(255, 248, 230), 0.8)
	end }
	-- a drop of coconut milk, its tail along +Y
	D.ccDrop = { 7, function(b)
		b:lathe(V(0, 0, 0), { { -0.42, 0.14 }, { -0.2, 0.36 }, { 0.08, 0.33 }, { 0.5, 0.12 }, { 0.8, 0.01 } }, 6, { bottom = true, col = function(_, n) return grey(0.93 + 0.07 * n.Y) end })
	end }
	return D
end
