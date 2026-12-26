-- WeaponProps: the shapes of the main weapons and their eggs (WeaponMoves, WeaponClient). Built with tools/map/basin/MeshKit.luau, baked into ReplicatedStorage.AbilityAssets.
-- A weapon stands along +Y in studs, the hand is at the origin, the cutting edge looks to -Z.
return function()
	local V, rgb = Vector3.new, Color3.fromRGB
	local pi, sin, cos, max, min = math.pi, math.sin, math.cos, math.max, math.min
	local D = {}
	local function mix(a, b, t) return a:Lerp(b, math.clamp(t, 0, 1)) end
	local WHITE, INK = rgb(255, 255, 255), rgb(44, 38, 54)
	local STEEL, STEEL2, SHINE = rgb(176, 194, 214), rgb(118, 138, 168), rgb(240, 248, 255)
	local WOOD, WOOD2, WOOD3 = rgb(176, 112, 62), rgb(124, 74, 42), rgb(218, 158, 96)
	local GOLD, GOLD2 = rgb(255, 204, 72), rgb(206, 138, 32)
	local LEAF, LEAF2, LIME = rgb(84, 180, 62), rgb(42, 118, 54), rgb(156, 222, 74)

	-- a blade out of stations { y, front z (the edge), back z, thickness, x }. col = { edge, body, dark, back }: edge light, flat side, its shaded half, back
	local function blade(b, st, col, bevel, both)
		local function pts(s)
			local y, f, k, t, x = s[1], s[2], s[3], s[4], s[5] or 0
			local w = k - f
			local e = min(bevel, w * 0.4)
			return { F = V(x, y, f), K = V(x, y, k), a1 = V(x + t, y, f + e), b1 = V(x + t, y, both and k - e or k - w * 0.12), a2 = V(x - t, y, f + e), b2 = V(x - t, y, both and k - e or k - w * 0.12) }
		end
		for i = 1, #st - 1 do
			local p, q = pts(st[i]), pts(st[i + 1])
			local mid = (p.F + p.K + q.F + q.K) / 4
			for s = 1, 2 do
				local a, c = s == 1 and "a1" or "a2", s == 1 and "b1" or "b2"
				b:quad(p.F, q.F, q[a], p[a], col[1], mid)
				b:quad(p[a], q[a], q[c], p[c], s == 1 and col[2] or col[3], mid)
				b:quad(p[c], q[c], q.K, p.K, both and mix(col[1], col[2], 0.35) or col[4], mid)
			end
		end
		local p = pts(st[1])
		b:quad(p.F, p.a1, p.K, p.a2, col[4], V(0, st[1][1] + 5, 0))
	end
	local function grip(b, from, to, r, c1, c2, n) -- wrapped: light and dark turns
		local rings, k = {}, n or 7
		for i = 0, k do rings[i + 1] = { from + (to - from) * i / k, r * (i % 2 == 0 and 1 or 1.13), 0, i % 2 == 0 and c1 or c2 } end
		b:lathe(V(), rings, 7, { bottom = true, sx = 0.86 })
	end
	local function ball(b, at, r, col, sub) b:blob(at, typeof(r) == "Vector3" and r or V(r, r, r), 0, sub or 1, col) end
	local function lit(c1, c2, y0, y1) return function(p, n) return mix(c2, c1, 0.45 + n.Y * 0.35 + n.X * 0.25) end end

	------------------------------------------------------------ 1. the Garden Sword: a plain blade, two leaves as a guard, an acorn at the end
	D.wpSword = { 201, function(b)
		b.jit = 0.03
		grip(b, -0.62, 0.34, 0.115, WOOD, WOOD2)
		b:lathe(V(0, -0.92, 0), { { 0, 0.03, 0, WOOD3 }, { 0.08, 0.13, 0, WOOD3 }, { 0.2, 0.17, 0, WOOD3 }, { 0.21, 0.2, 0, WOOD2 }, { 0.31, 0.17, 0, WOOD2 }, { 0.36, 0.08, 0, WOOD2 } }, 8, { bottom = true })
		b:lathe(V(0, 0.3, 0), { { 0, 0.15, 0, GOLD2 }, { 0.07, 0.22, 0, GOLD }, { 0.17, 0.22, 0, GOLD }, { 0.24, 0.15, 0, GOLD2 } }, 8, { bottom = true })
		for s = -1, 1, 2 do
			b:leaf(V(0, 0.4, s * 0.12), V(0, 0.34, s), 0.78, 0.4, 0.02, LEAF, LIME, 0.3)
			b:leaf(V(0, 0.38, s * 0.12), V(0.1, -0.12, s), 0.5, 0.28, 0.02, LEAF2, LEAF, 0.3)
		end
		blade(b, { { 0.5, -0.3, 0.3, 0.08 }, { 0.8, -0.37, 0.37, 0.09 }, { 2.3, -0.34, 0.34, 0.085 }, { 3.1, -0.38, 0.38, 0.08 }, { 3.5, -0.26, 0.26, 0.06 }, { 3.9, -0.01, 0.01, 0.01 } }, { SHINE, STEEL, STEEL2, STEEL2 }, 0.12, true)
		-- a groove down the middle
		for s = -1, 1, 2 do b:quad(V(s * 0.097, 0.62, -0.06), V(s * 0.097, 0.62, 0.06), V(s * 0.09, 2.75, 0.04), V(s * 0.09, 2.75, -0.04), STEEL2:Lerp(INK, 0.2), V()) end
	end }

	------------------------------------------------------------ 2. Thornsteel: broad, with thorns at the guard, a green groove and a rose bud
	D.wpThornsteel = { 202, function(b)
		b.jit = 0.03
		local S1, S2 = rgb(196, 214, 226), rgb(120, 146, 172)
		grip(b, -0.68, 0.36, 0.125, rgb(150, 44, 62), rgb(98, 24, 48))
		ball(b, V(0, -0.84, 0), V(0.21, 0.23, 0.21), lit(rgb(255, 92, 120), rgb(176, 20, 62)))
		for i = 1, 3 do local a = i / 3 * 2 * pi b:leaf(V(0, -0.64, 0), V(cos(a), -0.7, sin(a)), 0.34, 0.2, 0, LEAF, LEAF2, 0.2) end
		b:lathe(V(0, 0.32, 0), { { 0, 0.17, 0, GOLD2 }, { 0.08, 0.27, 0, GOLD }, { 0.22, 0.27, 0, GOLD }, { 0.32, 0.17, 0, GOLD2 } }, 8, { bottom = true })
		for s = -1, 1, 2 do -- two hooked thorns
			local o = {}
			for k = 0, 5 do local t = k / 5 o[k + 1] = { V(0, 0.46 + 0.36 * t ^ 2.2, s * (0.18 + 0.72 * t)), 0.13 * (1 - t) ^ 0.7 + 0.004 } end
			for k = 1, 5 do
				local p, q = o[k], o[k + 1]
				for i = 0, 4 do
					local a, c = i / 5 * 2 * pi, (i + 1) / 5 * 2 * pi
					local function at(r, x) return r[1] + V(cos(x) * r[2], sin(x) * r[2], 0) end
					b:quad(at(p, a), at(p, c), at(q, c), at(q, a), function(_, n) return mix(GOLD2, GOLD, 0.5 + n.Y * 0.6) end, (p[1] + q[1]) / 2)
				end
			end
		end
		for s = -1, 1, 2 do ball(b, V(s * 0.2, 0.47, 0), V(0.1, 0.13, 0.13), lit(rgb(255, 92, 120), rgb(176, 20, 62)), 0) end
		blade(b, { { 0.6, -0.27, 0.27, 0.09 }, { 0.95, -0.38, 0.38, 0.1 }, { 1.2, -0.33, 0.33, 0.1 }, { 2.7, -0.34, 0.34, 0.09 }, { 3.35, -0.4, 0.4, 0.08 }, { 3.85, -0.25, 0.25, 0.06 }, { 4.3, -0.01, 0.01, 0.01 } }, { WHITE, S1, S2, S2 }, 0.15, true)
		for s = -1, 1, 2 do
			local x = s * 0.108
			b:quad(V(x, 0.72, -0.08), V(x, 0.72, 0.08), V(s * 0.1, 2.9, 0.05), V(s * 0.1, 2.9, -0.05), rgb(66, 176, 84), V())
			b:tri(V(s * 0.1, 2.9, -0.05), V(s * 0.1, 2.9, 0.05), V(s * 0.095, 3.2, 0), rgb(120, 226, 110), V())
			for i = 0, 2 do local y = 1.15 + i * 0.6 for e = -1, 1, 2 do b:tri(V(x * 0.995, y, 0.06 * e), V(x * 0.995, y + 0.16, 0.06 * e), V(x * 0.97, y + 0.2, 0.19 * e), rgb(66, 176, 84), V()) end end
		end
	end }

	------------------------------------------------------------ 3. the Bamboo Katana: long and slightly bent, a grip of bamboo
	D.wpKatana = { 203, function(b)
		b.jit = 0.025
		local B1, B2, B3 = rgb(158, 206, 84), rgb(104, 160, 58), rgb(206, 232, 130)
		local rings = {}
		for i = 0, 3 do
			local y = -1.15 + i * 0.4
			rings[#rings + 1] = { y, 0.135, 0, B3 } rings[#rings + 1] = { y + 0.05, 0.115, 0, B1 } rings[#rings + 1] = { y + 0.34, 0.112, 0, B2 }
		end
		rings[#rings + 1] = { 0.45, 0.13, 0, B3 }
		b:lathe(V(), rings, 7, { bottom = true, straight = true })
		b:leaf(V(0, -1.05, 0.1), V(0.2, -0.5, 1), 0.6, 0.2, 0.1, LEAF, LIME, 0.2)
		b:leaf(V(0, -1.0, 0.1), V(-0.3, -1, 0.7), 0.46, 0.17, 0.05, LEAF2, LEAF, 0.2)
		b:lathe(V(0, 0.42, 0), { { 0, 0.3, 0, rgb(86, 60, 48) }, { 0.05, 0.36, 0, rgb(86, 60, 48) }, { 0.11, 0.36, 0, rgb(60, 40, 38) }, { 0.15, 0.3, 0, rgb(60, 40, 38) } }, 8, { bottom = true, sx = 0.8 })
		b:lathe(V(0, 0.55, 0), { { 0, 0.16, 0, GOLD }, { 0.2, 0.14, 0, GOLD2 } }, 6, { bottom = true, sx = 0.6 })
		local st, n = {}, 9
		for i = 0, n do
			local t = i / n
			local y = 0.62 + 4.9 * t
			local bend = 0.42 * t * t - 0.05
			local w = 0.17 * (1 - 0.18 * t)
			st[i + 1] = { y, bend - w, bend + w * 0.8, 0.052 * (1 - 0.3 * t) }
		end
		st[#st + 1] = { 5.86, 0.42 + 0.05, 0.42 + 0.09, 0.008 }
		blade(b, st, { rgb(236, 255, 240), rgb(150, 188, 178), rgb(98, 136, 136), rgb(64, 92, 100) }, 0.13)
	end }

	------------------------------------------------------------ 4. one of the Twin Trowels (held twice)
	D.wpTrowel = { 204, function(b)
		b.jit = 0.03
		local R1, R2 = rgb(240, 84, 66), rgb(176, 40, 52)
		b:lathe(V(0, -0.58, 0), { { 0, 0.07, 0, R2 }, { 0.05, 0.13, 0, R1 }, { 0.25, 0.145, 0, R1 }, { 0.5, 0.1, 0, R1 }, { 0.72, 0.13, 0, R1 }, { 0.8, 0.1, 0, R2 } }, 8, { bottom = true })
		b:lathe(V(0, 0.2, 0), { { 0, 0.115, 0, GOLD }, { 0.12, 0.115, 0, GOLD2 } }, 8, { bottom = true })
		b:lathe(V(0, 0.3, 0), { { 0, 0.06, 0, STEEL2 }, { 0.2, 0.055, 0, STEEL }, { 0.36, 0.07, 0, STEEL2 } }, 6, { bottom = true })
		blade(b, { { 0.56, -0.12, 0.12, 0.05 }, { 0.78, -0.33, 0.33, 0.07 }, { 1.05, -0.37, 0.37, 0.075 }, { 1.65, -0.27, 0.27, 0.06 }, { 2.3, -0.01, 0.01, 0.01 } }, { SHINE, STEEL, STEEL2, STEEL2 }, 0.11, true)
		for s = -1, 1, 2 do for i = 0, 2 do local y = 0.95 + i * 0.26 b:quad(V(s * 0.082, y, -0.08), V(s * 0.082, y, 0.08), V(s * 0.08, y + 0.05, 0.08), V(s * 0.08, y + 0.05, -0.08), STEEL2:Lerp(INK, 0.25), V()) end end
	end }

	------------------------------------------------------------ 5. the Pumpkin Maul
	D.wpMaul = { 205, function(b)
		b.jit = 0.04
		local O1, O2, O3 = rgb(255, 148, 40), rgb(222, 92, 24), rgb(255, 190, 84)
		local stick = {}
		for i = 0, 8 do stick[i + 1] = { -1.9 + i * 0.62, 0.13 + 0.02 * sin(i * 2.2), 0.06, i % 2 == 0 and WOOD or WOOD2, 0.04 * sin(i * 1.4), 0.04 * cos(i * 1.7) } end
		b:lathe(V(), stick, 7, { bottom = true })
		b:lathe(V(0, -2.05, 0), { { 0, 0.1, 0, WOOD2 }, { 0.08, 0.19, 0, WOOD3 }, { 0.22, 0.17, 0, WOOD2 } }, 7, { bottom = true })
		grip(b, -0.5, 0.5, 0.155, rgb(92, 150, 66), rgb(62, 112, 54), 6)
		-- the pumpkin lies across the stick: its axis is Z
		b.cf = CFrame.new(0, 3.35, 0) * CFrame.Angles(pi / 2, 0, 0)
		local n, ribs = 24, 8
		local rows = { { -0.95, 0.3 }, { -1.02, 0.62 }, { -0.8, 0.98 }, { -0.35, 1.2 }, { 0.15, 1.23 }, { 0.6, 1.05 }, { 0.9, 0.7 }, { 0.93, 0.3 } }
		local function at(k, i)
			local a = i / n * 2 * pi
			local rib = 0.84 + 0.16 * math.abs(cos(a * ribs / 2)) ^ 0.6
			return V(cos(a) * rows[k][2] * rib, rows[k][1], sin(a) * rows[k][2] * rib)
		end
		for k = 1, #rows - 1 do for i = 0, n - 1 do
			local mid = V(0, (rows[k][1] + rows[k + 1][1]) / 2, 0)
			local deep = (i % 3 == 0) and O2 or (i % 3 == 1) and O1 or O3:Lerp(O1, 0.4)
			b:quad(at(k, i), at(k, i + 1), at(k + 1, i + 1), at(k + 1, i), mix(deep, O2, (0.2 - rows[k][1]) * 0.35), mid)
		end end
		for _, k in ipairs({ 1, #rows }) do for i = 0, n - 1 do b:tri(at(k, i), at(k, i + 1), V(0, rows[k][1] * 0.86, 0), O2, V(0, 0, 0)) end end
		b:lathe(V(0, 0.76, 0), { { 0, 0.22, 0.1, LEAF2 }, { 0.22, 0.15, 0.1, LEAF2 }, { 0.5, 0.13, 0.1, LEAF }, { 0.62, 0.17, 0.05, LIME } }, 6, {})
		for i = 1, 4 do local a = i / 4 * 2 * pi + 0.4 b:leaf(V(cos(a) * 0.12, 0.9, sin(a) * 0.12), V(cos(a), 0.1, sin(a)), 0.7, 0.42, 0.25, LEAF, LEAF2, 0.2) end
		b.cf = nil
		-- two iron bands hold it to the stick, a vine goes up the stick
		b:lathe(V(0, 2.0, 0), { { 0, 0.18, 0, INK }, { 0.05, 0.24, 0, rgb(96, 92, 116) }, { 0.24, 0.24, 0, rgb(96, 92, 116) }, { 0.3, 0.18, 0, INK } }, 8, { bottom = true })
		b:lathe(V(0, 4.5, 0), { { 0, 0.2, 0, INK }, { 0.05, 0.26, 0, rgb(96, 92, 116) }, { 0.18, 0.22, 0, rgb(96, 92, 116) }, { 0.34, 0.03, 0, rgb(150, 146, 170) } }, 8, { bottom = true })
		for i = 0, 3 do local a = i * 1.9 b:leaf(V(cos(a) * 0.14, 0.7 + i * 0.32, sin(a) * 0.14), V(cos(a), 0.6, sin(a)), 0.36, 0.22, 0.03, LEAF, LIME, 0.2) end
	end }

	------------------------------------------------------------ 6. the Thornbow: points along +Y, the string side at the back, its top is -Z
	D.wpBow = { 206, function(b)
		b.jit = 0.04
		b:box(CFrame.new(0, 0.15, 0.06), V(0.24, 2.5, 0.3), WOOD, 0.9)
		b:box(CFrame.new(0, 0.2, -0.1), V(0.13, 2.3, 0.06), WOOD3)
		b:box(CFrame.new(0, -1.2, 0.22) * CFrame.Angles(-0.32, 0, 0), V(0.27, 0.95, 0.5), WOOD2, 1.1)
		b:box(CFrame.new(0, -0.42, 0.42) * CFrame.Angles(0.5, 0, 0), V(0.19, 0.24, 0.66), WOOD2, 0.85)
		b:box(CFrame.new(0, 1.2, 0), V(0.42, 0.3, 0.42), rgb(96, 92, 116))
		b:box(CFrame.new(0, 1.42, 0), V(0.3, 0.14, 0.3), GOLD)
		for s = -1, 1, 2 do -- two bent rose stems with thorns
			local o = {}
			for k = 0, 7 do local t = k / 7 o[k + 1] = { V(s * (0.12 + 1.5 * t), 1.25 + 0.34 * sin(t * 2.2) - 0.75 * t * t, -0.02), 0.125 * (1 - 0.6 * t) } end
			for k = 1, 7 do
				local p, q = o[k], o[k + 1]
				for i = 0, 5 do
					local a, c = i / 6 * 2 * pi, (i + 1) / 6 * 2 * pi
					local function at(r, x) return r[1] + V(0, cos(x) * r[2], sin(x) * r[2]) end
					b:quad(at(p, a), at(p, c), at(q, c), at(q, a), function(_, nn) return mix(LEAF2, LEAF, 0.5 + nn.Y * 0.5 - nn.Z * 0.3) end, (p[1] + q[1]) / 2)
				end
				if k % 2 == 0 then local m = o[k][1] local r = o[k][2] b:tri(m + V(-0.09, r * 0.8, 0), m + V(0.09, r * 0.8, 0), m + V(s * 0.05, r + 0.24, 0), rgb(230, 80, 104)) b:tri(m + V(-0.09, r * 0.8, 0.02), m + V(0.09, r * 0.8, 0.02), m + V(s * 0.05, r + 0.24, 0), rgb(186, 40, 76)) end
			end
			ball(b, o[8][1], 0.1, lit(rgb(255, 110, 134), rgb(190, 30, 70)), 0)
		end
		b:leaf(V(0.12, 0.95, -0.1), V(1, -0.3, -0.7), 0.5, 0.26, 0.05, LEAF, LIME, 0.2)
		b:leaf(V(-0.12, 0.9, -0.1), V(-1, -0.5, -0.6), 0.42, 0.24, 0.05, LEAF2, LEAF, 0.2)
	end }
	-- what it shoots: a long thorn with leaf feathers, tip at +Y, 2 long, middle at the origin
	D.wpThorn = { 207, function(b)
		b.jit = 0.03
		b:lathe(V(0, -0.8, 0), { { 0, 0.045, 0, WOOD2 }, { 1.05, 0.045, 0, WOOD } }, 5, { bottom = true })
		b:lathe(V(0, 0.2, 0), { { 0, 0.05, 0, rgb(150, 24, 60) }, { 0.06, 0.16, 0, rgb(214, 44, 84) }, { 0.5, 0.075, 0, rgb(255, 104, 130) }, { 0.8, 0.004, 0, rgb(255, 220, 226) } }, 6, { bottom = true })
		for i = 0, 2 do local a = i / 3 * 2 * pi local o = V(cos(a), 0, sin(a)) b:tri(V(0, -0.35, 0), V(0, -0.82, 0), o * 0.26 + V(0, -0.95, 0), LEAF) b:tri(V(0, -0.35, 0), o * 0.26 + V(0, -0.95, 0), o * 0.2 + V(0, -0.6, 0), LIME) end
	end }

	------------------------------------------------------------ 7. the Firefly Wand: a twisted twig that holds a lantern flower
	local function twig(b, path, n, sides, c1, c2)
		local pts = {}
		for i = 0, n do pts[i] = { path(i / n) } end
		for i = 0, n - 1 do
			local p, q = pts[i], pts[i + 1]
			local d = (q[1] - p[1]).Unit
			local x = d:Cross(V(0.3, 0.1, 0.9)).Unit
			local z = d:Cross(x)
			for k = 0, sides - 1 do
				local a, c = k / sides * 2 * pi, (k + 1) / sides * 2 * pi
				local function at(r, w) return r[1] + (x * cos(w) + z * sin(w)) * r[2] end
				b:quad(at(p, a), at(p, c), at(q, c), at(q, a), function(_, nn) return mix(c2, c1, 0.5 + nn.Y * 0.4 + nn.X * 0.3) end, (p[1] + q[1]) / 2)
			end
		end
	end
	D.wpWand = { 208, function(b)
		b.jit = 0.05
		for s = 0, 1 do twig(b, function(u) local a = u * 9 + s * pi local r = 0.07 + 0.02 * sin(u * 5) return V(cos(a) * r, -1.0 + u * 2.9, sin(a) * r), 0.1 * (1 - 0.25 * u) end, 15, 5, WOOD, WOOD2) end
		-- the hook it hangs in
		twig(b, function(u) local a = -0.5 + u * 3.9 return V(0, 1.85 + 0.62 - cos(a) * 0.62 + 0.25 * u, sin(a) * 0.62 - 0.05), 0.105 * (1 - 0.72 * u) end, 12, 5, WOOD, WOOD2)
		b:lathe(V(0, -1.12, 0), { { 0, 0.06, 0, GOLD2 }, { 0.06, 0.15, 0, GOLD }, { 0.16, 0.14, 0, GOLD2 } }, 7, { bottom = true })
		for i = 0, 4 do local a = i * 2.3 b:leaf(V(cos(a) * 0.12, 0.6 + i * 0.3, sin(a) * 0.12), V(cos(a), 0.7, sin(a)), 0.42, 0.24, 0.05, i % 2 == 0 and LEAF or LEAF2, LIME, 0.2) end
		-- the cap of the lantern
		b:lathe(V(0, 2.86, 0.12), { { 0, 0.34, 0, rgb(210, 122, 255) }, { 0.12, 0.27, 0, rgb(164, 82, 226) }, { 0.26, 0.09, 0, LEAF2 }, { 0.4, 0.05, 0, LEAF2 } }, 6, {})
		for i = 0, 5 do local a = (i + 0.5) / 6 * 2 * pi b:leaf(V(cos(a) * 0.3, 2.88, 0.12 + sin(a) * 0.3), V(cos(a), -0.9, sin(a)), 0.36, 0.3, 0, rgb(210, 122, 255), rgb(236, 176, 255), 0.15) end
	end }
	D.wpLamp = { 209, function(b) b.jit = 0.02 b:blob(V(0, 0, 0), V(0.25, 0.33, 0.25), 0, 1, function(p) return mix(rgb(255, 240, 150), WHITE, 0.4 + p.Y) end) end }

	------------------------------------------------------------ 8. the Wasp Stinger: a bent sabre, striped, with room for five cells
	D.wpStinger = { 210, function(b)
		b.jit = 0.03
		local Y1, Y2, K1, K2 = rgb(255, 196, 40), rgb(226, 138, 16), rgb(62, 46, 52), rgb(34, 26, 36)
		grip(b, -0.66, 0.34, 0.12, K1, K2)
		b:lathe(V(0, -1.28, 0), { { 0, 0.004, 0, K2 }, { 0.3, 0.09, 0, K1 }, { 0.42, 0.19, 0, Y2 }, { 0.54, 0.2, 0, Y1 }, { 0.62, 0.17, 0, K1 }, { 0.7, 0.09, 0, K1 } }, 7, { bottom = true })
		b:lathe(V(0, 0.3, 0), { { 0, 0.16, 0, K2 }, { 0.08, 0.27, 0, Y2 }, { 0.2, 0.27, 0, Y1 }, { 0.28, 0.17, 0, K1 } }, 8, { bottom = true })
		for s = -1, 1, 2 do -- wings as a guard
			b:leaf(V(s * 0.08, 0.44, 0.1), V(s * 0.5, 0.25, 1), 1.0, 0.44, 0.02, rgb(226, 246, 255), rgb(178, 220, 246), 0.1)
			b:leaf(V(s * 0.08, 0.4, 0.1), V(s * 0.4, -0.35, 1), 0.68, 0.32, 0.02, rgb(200, 232, 250), rgb(160, 206, 238), 0.1)
		end
		local st, n = {}, 11
		for i = 0, n do
			local t = i / n
			local bend = 0.62 * t ^ 1.8 - 0.06
			local w = i == n and 0.004 or 0.34 * (1 - t ^ 3) + 0.05
			st[i + 1] = { 0.55 + 3.75 * t, bend - w * 0.9, bend + w * 0.72, 0.085 * (1 - 0.6 * t) }
		end
		for i = 1, n do
			local dark = i == 1 or i == 3 or i == 6 or i >= 10
			blade(b, { st[i], st[i + 1] }, dark and { rgb(120, 96, 92), K1, K2, K2 } or { rgb(255, 244, 178), Y1, Y2, Y2 }, 0.13)
		end
	end }
	D.wpCell = { 211, function(b) b.jit = 0 b:lathe(V(0, -0.06, 0), { { 0, 0.42, 0, 1 }, { 0.03, 0.5, 0, 0.85 }, { 0.09, 0.5, 0, 0.85 }, { 0.12, 0.42, 0, 1 } }, 6, { bottom = true, straight = true }) end } -- lies flat, 1 across (grey)

	------------------------------------------------------------ the eggs: 1 high, foot at the origin. Two halves with a jagged seam (grey), spots, cracks
	local function er(y) y = math.clamp(y, 0, 1) return 0.385 * math.sqrt(max(0, 1 - (y * 2 - 1) ^ 2)) * (1.12 - 0.3 * y) end
	local N = 14
	local function seam(i) return 0.54 + ((i % 2 == 0) and 0.055 or -0.045) + 0.02 * sin(i * 2.3) end
	local function eggAt(y, i, k) local a = i / N * 2 * pi local r = er(y) * (k or 1) return V(cos(a) * r, y, sin(a) * r) end
	local function skin(p) return mix(Color3.new(0.8, 0.78, 0.8), Color3.new(1, 1, 1), 0.15 + p.Y * 1.15) end
	local function half(b, top)
		local lv = top and { 0, 0.3, 0.55, 0.78, 0.93, 1 } or { 0, 0.3, 0.55, 0.78, 0.93, 1 }
		for i = 0, N - 1 do
			for k = 1, #lv - 1 do
				local function y(j, q) local s = seam(j % N) return top and s + (1 - s) * lv[q] or s * (1 - lv[q]) end
				local a, c, d, e = eggAt(y(i, k), i), eggAt(y(i + 1, k), i + 1), eggAt(y(i + 1, k + 1), i + 1), eggAt(y(i, k + 1), i)
				b:quad(a, c, d, e, skin, V(0, 0.5, 0))
				if k == 1 then -- the thickness of the shell, and its inside
					local a2, c2 = eggAt(y(i, 1), i, 0.9), eggAt(y(i + 1, 1), i + 1, 0.9)
					b:quad(a, c, c2, a2, Color3.new(1, 1, 1), V(0, top and 1 or 0, 0))
					local z = V(0, top and 0.93 or 0.08, 0)
					b:tri(a2, c2, z, Color3.new(0.52, 0.5, 0.56))
				end
			end
		end
	end
	D.wpEggTop = { 212, function(b) b.jit = 0.02 half(b, true) end }
	D.wpEggBot = { 213, function(b) b.jit = 0.02 half(b, false) end }
	local function spots(b, top)
		local rng = Random.new(5)
		for i = 1, 26 do
			local y = 0.08 + 0.84 * (i - 0.5) / 26
			local a, s = i * 2.4, 0.032 + rng:NextNumber() * 0.05 * (1 - math.abs(y - 0.5))
			if (y > 0.62) == top and math.abs(y - 0.54) > 0.1 then
				local o = V(cos(a) * er(y), y, sin(a) * er(y))
				local n = V(cos(a), (y - 0.5) * 1.5, sin(a)).Unit
				local t = n:Cross(V(0, 1, 0)).Unit
				local u = t:Cross(n)
				local m = 6
				for k = 0, m - 1 do
					local function rim(w) local x = o + (t * cos(w) + u * sin(w) * 1.15) * s local r = er(x.Y) * 1.012 local f = V(x.X, 0, x.Z) return f.Unit * r + V(0, x.Y, 0) end
					b:tri(rim(k / m * 2 * pi), rim((k + 1) / m * 2 * pi), o * V(1.03, 1, 1.03), Color3.new(1, 1, 1), V(0, 0.5, 0))
				end
			end
		end
	end
	D.wpSpotTop = { 214, function(b) b.jit = 0.03 spots(b, true) end }
	D.wpSpotBot = { 215, function(b) b.jit = 0.03 spots(b, false) end }
	for c = 1, 3 do -- cracks: jagged dark lines that run away from the seam
		D["wpCrack" .. c] = { 220 + c, function(b)
			b.jit = 0
			local rng = Random.new(40 + c)
			local dark = rgb(70, 44, 48)
			local function on(a, y) local r = er(y) * 1.016 return V(cos(a) * r, y, sin(a) * r) end
			local function line(a, y, da, dy, n, w)
				for i = 1, n do
					local a2, y2 = a + da * (0.5 + rng:NextNumber()) * (i % 2 == 0 and -0.7 or 1), y + dy * (0.6 + rng:NextNumber() * 0.8)
					local w2 = w * (1 - i / n)
					b:quad(on(a - w, y), on(a + w, y), on(a2 + w2, y2), on(a2 - w2, y2), dark)
					a, y, w = a2, y2, w2
				end
			end
			for k = 0, 2 do local a = c * 0.7 + k * 2.1 line(a, 0.54, 0.24, 0.07, 5, 0.05) line(a + 0.1, 0.54, 0.22, -0.065, 5, 0.05) end
			for i = 0, N - 1 do if (i + c) % 3 == 0 then local a1, a2 = i / N * 2 * pi, (i + 1) / N * 2 * pi local s1, s2 = seam(i), seam((i + 1) % N) b:quad(on(a1, s1 - 0.012), on(a2, s2 - 0.012), on(a2, s2 + 0.012), on(a1, s1 + 0.012), dark) end end
		end }
	end
	D.wpNest = { 230, function(b) -- straw all around, 1 across
		b.jit = 0.12
		local rng = Random.new(8)
		for i = 1, 74 do
			local a, r, y = i * 2.4, 0.4 + rng:NextNumber() * 0.1, 0.02 + (i / 74) * 0.16
			local d = V(-sin(a), (rng:NextNumber() - 0.45) * 0.7, cos(a)).Unit
			local o = V(cos(a) * r, y, sin(a) * r)
			local l, w = 0.16 + rng:NextNumber() * 0.12, 0.014
			local n = V(cos(a), 0.5, sin(a)).Unit * w
			local s = d:Cross(n).Unit * w * 1.5
			local col = mix(rgb(226, 178, 88), rgb(166, 112, 52), rng:NextNumber())
			b:quad(o - d * l - s, o - d * l + s, o + d * l + s, o + d * l - s, col, o - n * 20)
			b:quad(o - d * l - s, o + d * l - s, o + d * l - n * 2, o - d * l - n * 2, mix(col, rgb(120, 76, 40), 0.4), o + s * 20)
		end
		b:lathe(V(0, 0, 0), { { 0, 0.42, 0.05, rgb(150, 100, 50) }, { 0.12, 0.47, 0.06, rgb(186, 134, 66) }, { 0.17, 0.4, 0.05, rgb(140, 92, 46) }, { 0.06, 0.2, 0, rgb(110, 70, 38) } }, 12, { bottom = true })
	end }
	return D
end
