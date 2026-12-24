-- Stump arena, Mushroom Hollow and Ember Pot landmarks.
return function(K)
	local V = Vector3.new
	local P, disc, rod, ball, ell, tube, spline = K.P, K.disc, K.rod, K.ball, K.ell, K.tube, K.spline
	local C = K.C
	local rgb = Color3.fromRGB
	local wg = workspace.Map.WorldGeometry
	local rng = Random.new(21)
	local function group(name, parent) local m = Instance.new("Model") m.Name = name return m, function() m.Parent = parent or wg task.wait() end end

	------------------------------------------------------------ THE STUMP
	local m, done = group("Stump")
	local rings = { "wood2", "wood", "wood2", "wood", "wood2", "wood" }
	local radii = { 77, 73, 55, 51, 31, 27 }
	for i, r in ipairs(radii) do disc(m, V(0, 12.1 + i * 0.12, 0), r, 1.2, rings[i], { n = "Ring" }) end
	for k = 0, 2 do -- cracks from the middle
		local a = k * 2.2 + 0.5
		P(m, CFrame.new(0, 12.75, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -46), V(1.6, .3, 52), "wood2", { nc = true, n = "Crack" })
	end
	local n = 44
	for i = 1, n do -- bark
		local a = i / n * 2 * math.pi
		local x, z = math.cos(a) * 78, math.sin(a) * 78
		if not K.onPath(x, z, 14) then
			local h = rng:NextNumber(15, 19)
			P(m, CFrame.new(x, h / 2 - 2.5, z) * CFrame.Angles(0, -a, 0), V(rng:NextNumber(6, 9), h, 12.4), ({ "bark", "bark2", "bark3" })[i % 3 + 1], { n = "Bark" })
		end
	end
	for i = 0, 6 do -- roots spreading into the lawn
		local a = i / 7 * 2 * math.pi + .33
		local d = V(math.cos(a), 0, math.sin(a))
		local e = d * 128
		if not K.onPath(e.X, e.Z, 20) and not K.onPath(d.X * 100, d.Z * 100, 20) then
			local s = V(-d.Z, 0, d.X) * rng:NextNumber(-14, 14)
			tube(m, spline({ d * 74 + V(0, 8, 0), d * 92 + V(0, 8, 0) + s * .4, d * 110 + V(0, 5, 0) + s, d * 130 + V(0, 1, 0) + s * .6 }, 3), 6, 2.5, "bark", { n = "Root" }, "bark3")
		end
	end
	for i = 0, 5 do -- cover: acorns and log slices
		local a = i / 6 * 2 * math.pi + .52
		local x, z = math.cos(a) * 46, math.sin(a) * 46
		if i % 2 == 0 then
			local c = CFrame.new(x, 16.4, z) * CFrame.Angles(0, a, .35)
			ell(m, c, V(9, 11, 9), "wood2", { n = "Acorn" })
			ell(m, c * CFrame.new(0, 4, 0), V(10.6, 5.6, 10.6), "bark", { n = "AcornCap" })
			rod(m, (c * CFrame.new(0, 6, 0)).Position, (c * CFrame.new(1, 9.4, 0)).Position, .8, "bark2")
			P(m, c, V(8, 9, 8), "bark", { t = 1, n = "Block", ns = true })
		else
			disc(m, V(x, 17.4, z), 6, 5, "bark", { n = "LogSlice" })
			disc(m, V(x, 17.6, z), 5.2, .4, "wood", { n = "LogTop" })
			disc(m, V(x, 17.7, z), 3.2, .4, "wood2", { n = "LogTop" })
		end
	end
	done()

	-- sunflower standing over the arena
	local function sunflower(parent, base, h, r, tilt, face)
		local f = V(math.cos(face), 0, math.sin(face))
		local top = base + V(0, h, 0) + f * h * .08
		tube(parent, spline({ base - V(0, 2, 0), base + V(0, h * .35, 0) - f * h * .05, base + V(0, h * .75, 0) - f * h * .03, top }, 3), r * .17, r * .13, "leaf", { n = "Stem" }, "leaf2")
		for s = -1, 1, 2 do
			local p = base + V(0, h * (s > 0 and .34 or .5), 0)
			ell(parent, CFrame.lookAt(p, p + V(-f.Z, .45, f.X) * s) * CFrame.new(0, 0, -r * .75), V(r * .7, r * .13, r * 1.5), s > 0 and "leaf" or "leaf2", { n = "Leaf" })
		end
		local cf = CFrame.lookAt(top, top + f + V(0, tilt, 0))
		for ring = 0, 1 do
			for i = 1, 14 do
				local a = (i + ring * .5) / 14 * 2 * math.pi
				ell(parent, cf * CFrame.new(0, 0, ring * r * .1) * CFrame.Angles(0, 0, a) * CFrame.new(0, r * .72, 0) * CFrame.Angles(-.18, 0, 0), V(r * .36, r * .95, r * .12), ring == 0 and "yellow" or rgb(244, 160, 40), { n = "Petal" })
			end
		end
		ell(parent, cf, V(r * 1.05, r * 1.05, r * .46), rgb(122, 72, 40), { n = "Face" })
		ell(parent, cf * CFrame.new(0, 0, -r * .13), V(r * .7, r * .7, r * .3), rgb(150, 92, 52), { n = "Face2" })
	end
	K.sunflower = sunflower
	m, done = group("SunflowerLandmark")
	disc(m, V(0, 14.4, 0), 9, 2.4, "dirt", { n = "Mound" })
	disc(m, V(0, 15, 0), 7, 1.4, "dirt3", { n = "Mound" })
	sunflower(m, V(0, 14, 0), 58, 19, .25, math.pi / 2)
	done()

	------------------------------------------------------------ MUSHROOMS
	local function mushroom(parent, x, z, h, r, cap, spot, lean, o)
		local y = K.tg(x, z) - 1.5
		o = o or {}
		local a = rng:NextNumber(0, 6.28)
		local off = V(math.cos(a), 0, math.sin(a)) * (lean or h * .08)
		local top = V(x, y + h, z) + off
		tube(parent, spline({ V(x, y, z), V(x, y + h * .5, z) - off * .5, top }, 3), r * .27, r * .2, rgb(255, 240, 220), { n = "Stalk" }, rgb(246, 226, 204))
		disc(parent, V(x, y + 1.8, z), r * .4, 2.4, rgb(236, 214, 196), { n = "StalkFoot" })
		disc(parent, top - V(0, h * .22 - r * .06, 0), r * .34, r * .1, rgb(255, 250, 238), { n = "Skirt", nc = true })
		local tilt = CFrame.new(top) * CFrame.Angles(rng:NextNumber(-.12, .12), a, rng:NextNumber(-.12, .12))
		ell(parent, tilt * CFrame.new(0, r * .1, 0), V(r * 2, r * 1.15, r * 2), cap, { n = "Cap" })
		P(parent, tilt * CFrame.new(0, -r * .05, 0) * CFrame.Angles(0, 0, math.pi / 2), V(r * .16, r * 1.92, r * 1.92), rgb(255, 232, 214), { s = "Cyl", n = "Gills" })
		P(parent, tilt * CFrame.new(0, r * .32, 0) * CFrame.Angles(0, 0, math.pi / 2), V(r * .6, r * 1.45, r * 1.45), cap, { s = "Cyl", t = 1, n = "CapWalk", ns = true })
		for i = 1, 9 do -- spots sit on the cap surface
			local th = i == 1 and 0 or (i <= 4 and .62 or 1.06)
			local ph = i * 2.4
			local dir = V(math.sin(th) * math.cos(ph), math.cos(th), math.sin(th) * math.sin(ph))
			local p = V(dir.X * r, dir.Y * r * .575 + r * .1, dir.Z * r)
			local nrm = V(dir.X / r, dir.Y / (r * .575), dir.Z / r).Unit
			local s = r * (i == 1 and .42 or i <= 4 and .32 or .22)
			ell(parent, tilt * CFrame.lookAt(p * 1, p + nrm) , V(s, s, r * .07), spot, { n = "Spot", nc = true })
		end
		if o.light then
			local l = Instance.new("PointLight") l.Color = cap l.Range = r * 2.2 l.Brightness = 1.2 l.Parent = parent:FindFirstChild("Gills")
		end
	end
	K.mushroom = mushroom
	local caps = { C.pink, rgb(94, 188, 255), rgb(196, 92, 255), rgb(255, 128, 96) }
	m, done = group("MushroomGiants")
	mushroom(m, -372, -36, 66, 34, C.pink, C.white, 6)
	mushroom(m, -232, -150, 52, 27, rgb(94, 188, 255), C.white, 5)
	mushroom(m, -340, 26, 40, 21, rgb(196, 92, 255), C.white, 4)
	done()
	m, done = group("MushroomGiantsUpper")
	mushroom(m, -352, -136, 78, 40, rgb(196, 92, 255), rgb(255, 220, 255), 7)
	mushroom(m, -306, -154, 48, 23, C.pink, C.white, 4)
	mushroom(m, -363, -96, 34, 17, rgb(94, 188, 255), C.white, 3)
	done()
	m, done = group("MushroomSmalls")
	local placed = 0
	for i = 1, 90 do
		local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(30, 116)
		local x, z = -270 + math.cos(a) * d, -60 + math.sin(a) * d
		if placed < 18 and not K.onPath(x, z, 18) and K.inside(K.Terraces[3], x, z) < -10 and (d > 92 or rng:NextNumber() < .22) then
			placed += 1
			local r = rng:NextNumber(3, 8)
			mushroom(m, x, z, r * rng:NextNumber(1.6, 2.4), r, caps[rng:NextInteger(1, 4)], C.white, 1, { light = r > 6 })
		end
	end
	done()
	m, done = group("MushroomShelves") -- shelf fungus on the outer walls you can climb
	for i = 0, 6 do
		local a = 2.0 + i * .13
		local x, z = -270 + math.cos(a) * 128, -60 + math.sin(a) * 128
		disc(m, V(x, 9 + i * 3.6, z), 10, 2.6, i % 2 == 0 and "pink" or rgb(255, 150, 200), { n = "Shelf" })
		disc(m, V(x, 7 + i * 3.6, z), 8, 2, rgb(255, 232, 214), { n = "ShelfUnder" })
	end
	done()

	------------------------------------------------------------ EMBER POT
	m, done = group("EmberPools")
	local lava, lava2 = rgb(255, 122, 34), rgb(255, 206, 70)
	local function pool(x, z, r)
		local y = K.g(x, z)
		disc(m, V(x, y + 1.1, z), r + 3.5, 2.6, "emW2", { n = "PoolRim" })
		local l = disc(m, V(x, y + 1.35, z), r, 2.4, lava, { n = "Lava", m = Enum.Material.Neon, ns = true })
		disc(m, V(x + r * .1, y + 1.45, z - r * .1), r * .62, 2.4, lava2, { n = "Lava", m = Enum.Material.Neon, ns = true })
		local pl = Instance.new("PointLight") pl.Color = lava pl.Range = 34 pl.Brightness = 1.6 pl.Parent = l
	end
	pool(-84, -300, 11) pool(88, -318, 12) pool(-62, -386, 9) pool(66, -390, 10) pool(-72, -250, 7) pool(74, -256, 7)
	done()
	m, done = group("EmberRocks")
	local shard = K.shard
	for i = 1, 26 do
		local a = i / 26 * 6.28 + rng:NextNumber(-.06, .06)
		local d = rng:NextNumber(94, 103)
		local x, z = math.cos(a) * d, -305 + math.sin(a) * d
		if not K.onPath(x, z, 20) then
			local h = rng:NextNumber(12, 34)
			shard(m, V(x, K.g(x, z) - 2, z), h * .32, h, rng:NextNumber(-.2, .2), a, i % 2 == 0 and "emW" or "emW2", i % 3 == 0 and lava or C.emB)
		end
	end
	done()
	m, done = group("EmberBossRing")
	disc(m, V(0, 72.3, -326), 50, 1, "potW2", { n = "ArenaRing" })
	disc(m, V(0, 72.45, -326), 47, 1, "potA", { n = "ArenaRing" })
	for i = 0, 7 do
		local a = i / 8 * 6.28 + .39
		P(m, CFrame.new(math.cos(a) * 27, 72.6, -326 + math.sin(a) * 27) * CFrame.Angles(0, -a, 0), V(30, .5, 2.4), lava, { m = Enum.Material.Neon, nc = true, ns = true, n = "LavaCrack" })
	end
	for i = 0, 6 do -- giant matchsticks burning around the rim
		local a = i / 7 * 6.28 - math.pi / 2 + math.pi / 7 + math.pi
		local x, z = math.cos(a) * 57, -326 + math.sin(a) * 57
		if not K.onPath(x, z, 14) then
			local b, t = V(x, 71, z), V(x + math.cos(a) * 5, 108 + (i % 2) * 9, z + math.sin(a) * 5)
			P(m, CFrame.lookAt((b + t) / 2, t), V(4.4, 4.4, (t - b).Magnitude), "wood", { n = "Match" })
			ell(m, t, V(8, 10, 8), "red", { n = "MatchHead" })
			ell(m, t + V(0, 8, 0), V(9, 17, 9), rgb(255, 84, 24), { m = Enum.Material.Neon, n = "Flame", ns = true, nc = true })
			local core = ell(m, t + V(0, 6, 0), V(9.6, 9, 9.6), lava2, { m = Enum.Material.Neon, n = "FlameCore", ns = true, nc = true })
			local pl = Instance.new("PointLight") pl.Color = lava pl.Range = 42 pl.Brightness = 2 pl.Parent = core
			local pe = Instance.new("ParticleEmitter") pe.Color = ColorSequence.new(lava2, lava) pe.LightEmission = 1 pe.Rate = 5 pe.Lifetime = NumberRange.new(1.5, 2.5) pe.Speed = NumberRange.new(5, 9) pe.SpreadAngle = Vector2.new(25, 25) pe.Size = NumberSequence.new(1.1, 0) pe.Parent = core
		end
	end
	done()
end
