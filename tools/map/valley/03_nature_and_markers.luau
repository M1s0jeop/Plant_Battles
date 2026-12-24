-- Trees, rocks, plants, seed nests, bounce mushrooms, world edge walls and the mob markers.
return function(K)
	local V = Vector3.new
	local P, disc, rod, ball, ell, cone = K.P, K.disc, K.rod, K.ball, K.ell, K.cone
	local rgb, A, tg, N = Color3.fromRGB, CFrame.Angles, K.tg, K.N
	local map = workspace.Map
	local wg = map.WorldGeometry
	local rng = Random.new(23)
	local function group(name) local old = wg:FindFirstChild(name) if old then old:Destroy() end local m = Instance.new("Model") m.Name = name return m, function() m.Parent = wg task.wait() end end

	local taken = {} -- x, z, r
	for n, s in pairs(K.Spots) do taken[#taken + 1] = { s[1], s[2], n:find("^Boss") and 58 or 13 } end
	for _, s in pairs(K.Nests) do taken[#taken + 1] = { s[1], s[2], 15 } end
	for _, s in ipairs({ { K.Farm.x, K.Farm.z, 74 }, { 40, -8, 16 }, { -372, -98, 26 }, { -262, 306, 24 }, { -240, 292, 14 }, { 366, -128, 20 }, { 206, -214, 17 }, { 186, -206, 7 }, { 196, 98, 38 }, { -60, 48, 28 }, { 372, 130, 20 }, { 676, 122, 7 }, { 652, 142, 20 }, { -20, 122, 8 }, { 26, 98, 8 }, { 148, 238, 8 }, { -150, 266, 8 }, { -214, -22, 8 }, { 252, 116, 8 }, { 138, -96, 8 }, { 366, 172, 11 } }) do taken[#taken + 1] = s end
	local function free(x, z, r, path)
		if K.gardenOut(x, z) < 6 or K.pathAt(x, z) < (path or 9) + r * .3 or K.riverAt(x, z) < 13 + r * .4 then return false end
		for _, t in ipairs(taken) do if (x - t[1]) ^ 2 + (z - t[2]) ^ 2 < (t[3] + r) ^ 2 then return false end end
		return true
	end
	-- tries random spots in a box; ok(x, z, y, normal) decides, make(m, x, y, z, i) builds
	local function scatter(name, count, box, r, ok, make, path)
		local m, done = group(name)
		local n = 0
		for _ = 1, count * 14 do
			if n >= count then break end
			local x, z = rng:NextNumber(box[1], box[2]), rng:NextNumber(box[3], box[4])
			if free(x, z, r, path) then
				local y, nrm = tg(x, z)
				if nrm.Y > .8 and ok(x, z, y) then n += 1 make(m, x, y, z, n) if r > 1.5 then taken[#taken + 1] = { x, z, r } end end
			end
		end
		done()
		return n
	end
	local function snow(x, z) return K.dist(x, z, 235, -345) < 205 end
	local function crater(x, z) return K.dist(x, z, K.Crater.x, K.Crater.z) < 128 end
	local function marsh(x, z) return K.dist(x, z, K.Marsh.x, K.Marsh.z) < 116 end

	local function oak(m, x, y, z, i, s, c)
		s = s or rng:NextNumber(.75, 1.35)
		local h = 11 * s
		rod(m, V(x, y - 1, z), V(x + rng:NextNumber(-1, 1), y + h + 2, z), 1.15 * s, i % 3 == 0 and "bark2" or "bark", { n = "Trunk" })
		local a = rng:NextNumber(0, 6)
		c = c or ({ { "leaf", "leaf3" }, { "leaf2", "leaf" }, { "leaf3", "leaf" } })[i % 3 + 1]
		ell(m, V(x, y + h + 4.6 * s, z), V(15, 11.5, 15) * s, c[1], { n = "Leaves" })
		for k = 0, 2 do local b = a + k * 2.1 ell(m, V(x + math.cos(b) * 5 * s, y + h + (2.2 + k * .9) * s, z + math.sin(b) * 5 * s), V(9.6, 7.6, 9.6) * s, k == 1 and c[2] or c[1], { n = "Leaves" }) end
		ell(m, V(x + 1.4 * s, y + h + 9.4 * s, z - s), V(9, 6.6, 9) * s, c[2], { n = "Leaves" })
	end
	local function pine(m, x, y, z, i, white)
		local s = rng:NextNumber(.75, 1.4)
		rod(m, V(x, y - 1, z), V(x, y + 7 * s, z), 1 * s, "bark2", { n = "Trunk" })
		for k = 0, 2 do
			local c = cone(m, V(x, y + (4 + k * 5.4) * s, z), (14 - k * 3.4) * s, (10 - k) * s, white and k > 0 and "white" or (i + k) % 2 == 0 and "pine" or "pine2", { n = "Leaves" })
			c.CanCollide = false
			if white and k == 0 then cone(m, V(x, y + 7.6 * s, z), 10.4 * s, 6.6 * s, "white", { nc = true, n = "Snow" }) end
		end
	end
	local function shroom(m, x, y, z, s, col)
		rod(m, V(x, y - .6, z), V(x + .2 * s, y + 3.4 * s, z), .6 * s, "cream", { n = "Stalk" })
		ell(m, V(x + .2 * s, y + 3.8 * s, z), V(5, 3.3, 5) * s, col, { n = "Cap" }) disc(m, V(x + .2 * s, y + 3.75 * s, z), 2.35 * s, .5 * s, "cream", { nc = true })
		for k = 0, 3 do local a = k * 1.7 local r = k == 3 and .2 or 1.45 ell(m, CFrame.new(x + .2 * s + math.cos(a) * r * s, y + (k == 3 and 5.35 or 4.95) * s, z + math.sin(a) * r * s), V(1, .5, 1) * s, "white", { nc = true, n = "Spot" }) end
	end
	local function rock(m, x, y, z, s, c1, c2, cap)
		P(m, CFrame.new(x, y + s * .3, z) * A(rng:NextNumber(-.3, .3), rng:NextNumber(0, 3), rng:NextNumber(-.3, .3)), V(s * 1.5, s * 1.3, s * 1.2), c1, { n = "Rock" })
		P(m, CFrame.new(x + s * .7, y + s * .1, z + s * .4) * A(rng:NextNumber(-.4, .4), rng:NextNumber(0, 3), .2), V(s, s * .8, s * .9), c2, { n = "Rock" })
		if cap then ell(m, V(x, y + s * .95, z), V(s * 1.5, s * .5, s * 1.3), "white", { nc = true }) end
	end
	local function bush(m, x, y, z, i)
		local s = rng:NextNumber(.8, 1.3)
		for k = 0, 2 do ell(m, V(x + (k - 1) * 2 * s, y + 1.1 * s, z + (k % 2) * s), V(3.8, 3.2 + k % 2, 3.6) * s, k % 2 == 0 and "leaf2" or "leaf", { n = "Bush" }) end
		if i % 2 == 0 then for k = 0, 3 do ball(m, V(x + (k - 1.5) * 1.4 * s, y + (2.2 + k % 2 * .6) * s, z - 1.2 * s), .38, ({ "pink", "red", "yellow" })[i % 3 + 1], { nc = true, ns = true }) end end
	end
	local function flower(m, x, y, z, col)
		P(m, CFrame.new(x, y + .9, z), V(.22, 2, .22), "leaf2", { nc = true, ns = true }) ell(m, CFrame.new(x, y + 2, z) * A(.2, 0, .2), V(1.7, .5, 1.7), col, { nc = true, ns = true }) ball(m, V(x, y + 2.2, z), .32, col == "yellow" and "white" or "yellow", { nc = true, ns = true })
	end
	local function tuft(m, x, y, z, c) for k = -1, 1 do P(m, CFrame.new(x + k * .5, y + .7, z) * A(k * .18, k + x, k * .3), V(.32, 2 - math.abs(k) * .5, .32), c, { nc = true, ns = true, n = "Grass" }) end end

	local o = {}
	-- the woods are dense in clumps, with clearings
	o.oaks = scatter("WoodsOaks", 105, { -510, -120, -270, 215 }, 5.4, function(x, z, y) return K.forest(x, z) > .3 and not marsh(x, z) and not crater(x, z) and N(x, z, 60, 31) > -.22 end, function(m, x, y, z, i) oak(m, x, y, z, i, nil, i % 4 == 0 and { rgb(58, 146, 96), rgb(70, 162, 100) } or i % 4 == 1 and { rgb(74, 160, 78), rgb(94, 180, 84) } or nil) end)
	o.pines = scatter("WoodsPines", 60, { -520, -110, -330, 160 }, 4.4, function(x, z) return K.forest(x, z) > .1 and not crater(x, z) end, function(m, x, y, z, i) pine(m, x, y, z, i) end)
	o.shrooms = scatter("WoodsMushrooms", 74, { -500, -150, -230, 180 }, 1.4, function(x, z) return K.forest(x, z) > .5 and N(x, z, 42, 21) > .02 end, function(m, x, y, z, i) shroom(m, x, y, z, i % 9 == 0 and rng:NextNumber(2.2, 3) or rng:NextNumber(.5, 1.4), ({ rgb(170, 104, 236), rgb(255, 110, 170), rgb(92, 170, 255), rgb(236, 82, 82) })[i % 4 + 1]) end, 7)
	o.meadow = scatter("MeadowTrees", 34, { -170, 350, -230, 430 }, 6, function(x, z, y) return not snow(x, z) and not marsh(x, z) and not crater(x, z) and K.shore(x, z) > 74 and K.forest(x, z) < .3 and N(x, z, 90, 17) > .02 end, function(m, x, y, z, i) oak(m, x, y, z, i) end)
	o.snowpines = scatter("SnowPines", 46, { 60, 380, -430, -150 }, 4.4, function(x, z, y) return snow(x, z) and K.shore(x, z) > 24 and N(x, z, 60, 14) > -.18 end, function(m, x, y, z, i) pine(m, x, y, z, i, true) end)
	o.snowrocks = scatter("SnowRocks", 22, { 60, 380, -430, -150 }, 3, function(x, z) return snow(x, z) and K.shore(x, z) > 20 end, function(m, x, y, z, i) rock(m, x, y, z, rng:NextNumber(2, 5), "rock", "rockB", true) end)
	o.iceshards = scatter("IceShards", 14, { 90, 370, -400, -170 }, 3, function(x, z, y) return snow(x, z) and y > 60 end, function(m, x, y, z, i) for q = -1, 1 do K.shard(m, V(x + q * 2, y - 1, z + q), 2.4 - math.abs(q) * .7, 9 - math.abs(q) * 4, q * .3, i, rgb(150, 214, 255), rgb(232, 248, 255)) end end)
	o.palms = scatter("Palms", 22, { 230, 400, -110, 440 }, 4, function(x, z, y) local s = K.shore(x, z) return s > 12 and s < 74 end, function(m, x, y, z, i)
		local s, a = rng:NextNumber(.85, 1.25), rng:NextNumber(0, 6)
		local pts = K.spline({ V(x, y - 1, z), V(x + math.cos(a) * 1.4, y + 8 * s, z + math.sin(a) * 1.4), V(x + math.cos(a) * 5, y + 17 * s, z + math.sin(a) * 5) }, 3)
		for k = 1, #pts - 1 do rod(m, pts[k], pts[k + 1], .9 - k * .06, k % 2 == 0 and "wood2" or "wood", { n = "Trunk" }) end
		local t = pts[#pts]
		for k = 0, 6 do local b = k / 7 * 6.283 local c = CFrame.new(t) * A(0, b, 0) ell(m, c * A(.28, 0, 0) * CFrame.new(0, .6, -3.6), V(2.6, .7, 8), k % 2 == 0 and "leaf" or "leaf2", { nc = true }) ell(m, c * CFrame.new(0, 1.5, -8.9) * A(-.55, 0, 0), V(2, .6, 5.4), k % 2 == 0 and "leaf" or "leaf2", { nc = true }) end
		for k = 0, 2 do ball(m, t + V(math.cos(k * 2.1) * 1.1, -.9, math.sin(k * 2.1) * 1.1), .75, "bark2", { nc = true }) end
	end)
	-- island gets its own palms and jungle bushes
	do
		local m, done = group("IslandPlants")
		for i, q in ipairs({ { 616, 100 }, { 610, 128 }, { 622, 164 }, { 640, 84 }, { 690, 90 }, { 700, 118 }, { 684, 172 }, { 654, 186 }, { 632, 112 }, { 668, 178 } }) do
			local x, z = q[1], q[2] local y = tg(x, z)
			if y > 9 then
				if i % 3 == 0 then oak(m, x, y, z, i, .8) else
					local s = .9 + (i % 3) * .15 rod(m, V(x, y - 1, z), V(x + 1.6, y + 9 * s, z + 1), .95, "wood", { n = "Trunk" }) rod(m, V(x + 1.6, y + 9 * s, z + 1), V(x + 4.4, y + 17 * s, z + 2), .8, "wood2", { n = "Trunk" })
					for k = 0, 6 do local c = CFrame.new(x + 4.4, y + 17 * s, z + 2) * A(0, k / 7 * 6.283 + i, 0) ell(m, c * A(.28, 0, 0) * CFrame.new(0, .6, -3.6), V(2.6, .7, 8), k % 2 == 0 and "leaf" or "leaf2", { nc = true }) ell(m, c * CFrame.new(0, 1.5, -8.9) * A(-.55, 0, 0), V(2, .6, 5.4), "leaf2", { nc = true }) end
				end
				bush(m, x + 5, tg(x + 5, z - 4), z - 4, i)
			end
		end
		done()
	end
	o.rocks = scatter("Rocks", 60, { -500, 390, -250, 460 }, 2.4, function(x, z, y) return not snow(x, z) and not marsh(x, z) and y > 9 end, function(m, x, y, z, i) rock(m, x, y, z, i % 7 == 0 and rng:NextNumber(4, 6.5) or rng:NextNumber(1, 2.8), "rock", "rockB") end)
	o.bushes = scatter("Bushes", 62, { -480, 340, -240, 430 }, 2, function(x, z) return not snow(x, z) and not marsh(x, z) and not crater(x, z) and K.shore(x, z) > 60 end, bush, 7)
	for part = 1, 3 do
		scatter("Flowers" .. part, 62, { -480, 340, -230, 430 }, .5, function(x, z) return not snow(x, z) and not marsh(x, z) and not crater(x, z) and K.shore(x, z) > 62 and N(x, z, 36, 40 + part) > .12 end, function(m, x, y, z, i) flower(m, x, y, z, ({ "white", "pink", "yellow", rgb(160, 140, 255) })[(i + part) % 4 + 1]) end, 6)
		scatter("Grass" .. part, 120, { -490, 350, -240, 440 }, .4, function(x, z) return not snow(x, z) and not crater(x, z) and K.shore(x, z) > 56 and N(x, z, 30, 50 + part) > 0 end, function(m, x, y, z, i) tuft(m, x, y, z, i % 3 == 0 and "leaf3" or "leaf") end, 6)
	end
	o.reeds = scatter("Reeds", 70, { -345, -130, 225, 440 }, .8, function(x, z, y) return marsh(x, z) and y > 6.5 and y < 12.6 end, function(m, x, y, z, i) for k = -1, 1 do local h = rng:NextNumber(5, 8) P(m, CFrame.new(x + k * 1.1, y + h / 2, z + k * .6) * A(k * .07, 0, k * .09), V(.28, h, .28), "leaf2", { nc = true, ns = true }) if k ~= 1 then disc(m, V(x + k * 1.1, y + h + .8, z + k * .6), .42, 1.9, "bark", { nc = true, ns = true }) end end end)
	do
		local m, done = group("LilyPads")
		local n = 0
		for _ = 1, 400 do local x, z = K.Marsh.x + rng:NextNumber(-90, 90), K.Marsh.z + rng:NextNumber(-90, 90) if n < 26 and tg(x, z) < 9.4 and K.dist(x, z, -262, 306) > 15 then n += 1 local r = rng:NextNumber(1.6, 3.4) disc(m, V(x, K.Marsh.water + .25, z), r, .35, n % 2 == 0 and "leaf" or "leaf3", { n = "LilyPad" }) if n % 3 == 0 then ell(m, V(x, K.Marsh.water + .7, z), V(1.8, 1.2, 1.8), "pink", { nc = true }) ball(m, V(x, K.Marsh.water + 1.2, z), .4, "yellow", { nc = true }) end end end
		done()
	end
	o.dead = scatter("DeadTrees", 11, { -330, -140, 240, 430 }, 5, function(x, z, y) return marsh(x, z) and y > 8 end, function(m, x, y, z, i) local h = rng:NextNumber(10, 16) rod(m, V(x, y - 1, z), V(x + 1, y + h, z), .9, "bark2") for k = 0, 3 do local a = k * 1.7 + i rod(m, V(x + .5, y + h * (.45 + k * .13), z), V(x + math.cos(a) * 4.6, y + h * (.62 + k * .15), z + math.sin(a) * 4.6), .35, "bark2") end end)
	o.charred = scatter("CharredTrees", 16, { -270, -30, -490, -270 }, 4, function(x, z) local d = K.dist(x, z, K.Crater.x, K.Crater.z) return d > 60 and d < 128 end, function(m, x, y, z, i) local h = rng:NextNumber(9, 15) rod(m, V(x, y - 1, z), V(x + 1, y + h, z), .9, rgb(62, 52, 62)) for k = 0, 2 do local a = k * 2.2 + i rod(m, V(x + .5, y + h * (.5 + k * .14), z), V(x + math.cos(a) * 4, y + h * (.7 + k * .16), z + math.sin(a) * 4), .32, rgb(62, 52, 62)) end end)
	do -- garden greenery
		local m, done = group("GardenTrees")
		for i, q in ipairs({ { -120, 180, 1 }, { 120, 178, 1.05 }, { -122, 300, .95 }, { 122, 302, 1 }, { -112, 342, 1.1 }, { 112, 344, .95 }, { 38, 350, .9 }, { -40, 352, .9 } }) do oak(m, q[1], 28, q[2], i, q[3]) for k = 0, 6 do local a = k * 2.4 ball(m, V(q[1] + math.cos(a) * 7 * q[3], 28 + (13 + k % 3 * 2.6) * q[3], q[2] + math.sin(a) * 7 * q[3]), .8, i % 2 == 0 and "red" or "yellow", { nc = true, n = "Fruit" }) end end
		for i, q in ipairs({ { -28, 152 }, { 28, 152 }, { -116, 212 }, { 116, 212 }, { 60, 158 }, { -116, 276 }, { 116, 276 }, { 22, 352 }, { -26, 352 } }) do bush(m, q[1], 28, q[2], i * 2) end
		done()
	end

	-------------------------------------------------------------- nests that hold the Wild Seeds
	local nests = map:FindFirstChild("SeedNests")
	if nests then nests:Destroy() end
	nests = Instance.new("Folder") nests.Name = "SeedNests"
	for kind, s in pairs(K.Nests) do
		local x, z = s[1], s[2]
		local y = tg(x, z) + (kind == "Golden" and 1.5 or 0)
		local m = Instance.new("Model") m.Name = "Nest_" .. kind
		disc(m, V(x, y + 1.4, z), 6.4, 2.4, kind == "Golden" and "stone2" or "stone") disc(m, V(x, y + 2, z), 5.2, 1.4, kind == "Golden" and "yellow" or "stone2")
		for k = 0, 13 do local a = k / 14 * 6.283 P(m, CFrame.new(x + math.cos(a) * 4, y + 2.7 + (k % 2) * .6, z + math.sin(a) * 4) * A(0, -a, 0) * A(.25 * (k % 3 - 1), .2, 0), V(1.1, 1, 3.6), k % 3 == 0 and "wood" or k % 3 == 1 and "bark" or "wood2", { n = "Twig" }) end
		local bed = disc(m, V(x, y + 2.8, z), 3.6, .8, "wheat", { n = "Straw" })
		m.PrimaryPart = bed
		m.Parent = nests
	end
	nests.Parent = map

	-------------------------------------------------------------- bouncy mushrooms, woods only
	local pads = map.BouncePads
	pads:ClearAllChildren()
	for _, q in ipairs({ { -300, -40, 96 }, { -350, 8, 110 }, { -392, -58, 120 }, { -270, 40, 96 }, { -336, -136, 104 } }) do
		local x, z = q[1], q[2] local y = tg(x, z)
		local m = Instance.new("Model") m.Name = "BounceMushroom"
		rod(m, V(x, y - 1, z), V(x, y + 2, z), 1.7, "cream") ell(m, V(x, y + 2.3, z), V(9.4, 4.4, 9.4), rgb(255, 92, 84), { n = "Cap" }) disc(m, V(x, y + 2.3, z), 4.5, .7, "cream")
		for k = 0, 5 do local a = k / 5 * 6.283 local r = k == 5 and 0 or 2.8 ell(m, V(x + math.cos(a) * r, y + (k == 5 and 4.5 or 3.9), z + math.sin(a) * r), V(1.7, .6, 1.7), "white", { nc = true, n = "Spot" }) end
		local pad = disc(m, V(x, y + 4.3, z), 4, 2, "white", { t = 1, n = "BouncePad", ns = true }) pad.CanTouch = true pad:SetAttribute("Power", q[3]) m.PrimaryPart = pad m.Parent = pads
	end

	-------------------------------------------------------------- invisible walls along the mountains
	do
		local m, done = group("EdgeWalls")
		for _, w in ipairs({ { -556, 150, -40, 4, 1100 }, { -60, 150, -548, 1000, 4 }, { 330, 150, -500, 260, 4 } }) do P(m, CFrame.new(w[1], w[2] + 60, w[3]), V(w[4], 420, w[5]), "white", { t = 1, ns = true, n = "EdgeWall" }).CanQuery = false end
		done()
	end

	-------------------------------------------------------------- mob markers
	local mark = map.MobSpawns
	if not mark:FindFirstChild("Camp_Krugs_Island") then local c = mark.Camp_Krugs_SE_Sunstone:Clone() c.Name = "Camp_Krugs_Island" c.Parent = mark end
	for _, s in ipairs(mark:GetChildren()) do
		local q = K.Spots[s.Name]
		if q then s.CFrame = CFrame.new(q[1], tg(q[1], q[2]) + 3 + (s.Name == "Boss_ArchWarlock" and 1 or 0), q[2]) else o["missing " .. s.Name] = 1 end
	end
	return o
end
