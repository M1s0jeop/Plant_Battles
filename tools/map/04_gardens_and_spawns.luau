-- Lifts gardens, shop and spawns onto the terrace (once), decorates it, places signs, bounce mushrooms and mob markers.
return function(K)
	local V = Vector3.new
	local P, disc, rod, ball, ell, tube, spline = K.P, K.disc, K.rod, K.ball, K.ell, K.tube, K.spline
	local rgb = Color3.fromRGB
	local map = workspace.Map
	local wg = map.WorldGeometry
	local rng = Random.new(5)
	local function group(name) local m = Instance.new("Model") m.Name = name return m, function() m.Parent = wg task.wait() end end
	local GY = 28

	if not map:GetAttribute("GiantsGardenLifted") then
		map:SetAttribute("GiantsGardenLifted", true)
		local up = V(0, 26, 0)
		for _, g in ipairs(map.Gardens:GetChildren()) do g:PivotTo(g:GetPivot() + up) end
		map.GardenerShop:PivotTo(map.GardenerShop:GetPivot() + up)
		for _, s in ipairs(workspace:GetChildren()) do if s:IsA("SpawnLocation") then s.CFrame += up end end
	end

	local m, done = group("GardenPlaza")
	disc(m, V(0, GY + .35, 172), 27, 1, "dirt3", { n = "Plaza" }) disc(m, V(0, GY + .5, 172), 25, 1, rgb(255, 232, 192), { n = "Plaza" }) disc(m, V(0, GY + .6, 172), 15, 1, rgb(248, 214, 160), { n = "Plaza" }) disc(m, V(0, GY + .7, 172), 12.5, 1, rgb(255, 238, 206), { n = "Plaza" })
	for i = 0, 17 do
		local z = 204 + i * 8.4
		if math.abs(z - 268) > 17 then disc(m, V((i % 2 == 0 and 5 or -5) + rng:NextNumber(-1, 1), GY + .4, z), rng:NextNumber(4.2, 5.8), 1, i % 3 == 0 and rgb(236, 208, 168) or rgb(255, 232, 192), { n = "SteppingStone" }) end
	end
	done()
	m, done = group("BirdBath")
	disc(m, V(0, GY + 1, 268), 13, 2, rgb(206, 212, 226)) disc(m, V(0, GY + 2, 268), 10, 1.4, rgb(226, 232, 242))
	tube(m, { V(0, GY + 1, 268), V(0, GY + 6, 268), V(0, GY + 11, 268) }, 3.4, 2.6, rgb(206, 212, 226)) disc(m, V(0, GY + 14, 268), 11, 3, rgb(226, 232, 242)) disc(m, V(0, GY + 14.2, 268), 9.4, 2.6, "water", { ns = true })
	ell(m, CFrame.new(5, GY + 18.6, 262) * CFrame.Angles(0, .8, 0), V(6, 6, 9), rgb(84, 164, 244)) ball(m, V(3.2, GY + 22, 259.6), 2.7, rgb(84, 164, 244)) ell(m, CFrame.new(1.6, GY + 21.6, 257.4) * CFrame.Angles(0, .8, 0), V(1.4, 1.2, 2.6), "yellow") ball(m, V(4.5, GY + 22.8, 257.4), .5, "ink") ball(m, V(1.2, GY + 22.8, 259.6), .5, "ink")
	done()

	m, done = group("GardenPickets")
	local t = K.Terraces[1]
	local inner = { x = t.x, z = t.z, hx = t.hx - 5, hz = t.hz - 5, r = t.r - 5 }
	local pts = K.perimeter(inner, 5.6)
	for i = 1, #pts do
		local a, b = pts[i], pts[i % #pts + 1]
		local mid = (a + b) / 2
		if not K.onPath(mid.X, mid.Z, 17) then
			local cf = CFrame.lookAt(V(mid.X, GY, mid.Z), V(b.X, GY, b.Z)) * CFrame.Angles(0, math.pi / 2, 0)
			P(m, cf * CFrame.new(0, 3, 0), V(3, 6, .8), "white", { n = "Picket" })
			P(m, cf * CFrame.new(0, 6, 0) * CFrame.Angles(0, 0, math.pi / 4), V(2.1, 2.1, .78), "white", { n = "PicketTip" })
			P(m, cf * CFrame.new(0, 3.6, .5), V((b - a).Magnitude * 1.05, 1, .5), rgb(238, 224, 202), { n = "Rail" })
		end
	end
	done()

	m, done = group("GardenTrees")
	local function appleTree(x, z, s, fruit)
		tube(m, { V(x, GY - 1, z), V(x + s, GY + 8 * s, z), V(x, GY + 15 * s, z) }, 2.2 * s, 1.7 * s, "bark", { n = "Trunk" })
		for i, q in ipairs({ { 0, 20, 0, 8.4 }, { 6.4, 17, 2, 6 }, { -6.4, 17.6, -1, 6.4 }, { 1, 17, -6.4, 5.8 }, { -1, 17, 6.4, 5.6 }, { 0, 27, 1, 6 } }) do ball(m, V(x + q[1] * s, GY + q[2] * s, z + q[3] * s), q[4] * s, i % 2 == 0 and "leaf" or rgb(100, 198, 84), { n = "Leaves" }) end
		for i = 0, 6 do local a = i * 2.4 ball(m, V(x + math.cos(a) * 9.6 * s, GY + (15 + (i % 3) * 4) * s, z + math.sin(a) * 9.6 * s), 1.5 * s, fruit, { n = "Fruit" }) end
	end
	for i, q in ipairs({ { -117, 178, 1, "red" }, { 117, 178, .95, "yellow" }, { -118, 300, 1.05, "yellow" }, { 118, 300, 1, "red" }, { -112, 338, .9, "red" }, { 110, 342, 1.1, "yellow" }, { -36, 352, 1, "red" }, { 36, 354, .9, "yellow" }, { 82, 164, .9, "red" }, { -88, 160, .9, "yellow" } }) do appleTree(q[1], q[2], q[3], q[4]) end
	for i, q in ipairs({ { -30, 150 }, { 30, 150 }, { -112, 208 }, { 112, 208 }, { -14, 356 }, { 14, 357 }, { 62, 156 }, { -112, 280 }, { 112, 280 } }) do
		for k = 0, 2 do ball(m, V(q[1] + (k - 1) * 4.4, GY + 2, q[2] + (k % 2) * 2), 3.6 + (k % 2), k % 2 == 0 and "leaf2" or "leaf", { n = "Bush" }) end
		for k = 0, 4 do ball(m, V(q[1] - 6 + k * 3, GY + 5 + (k % 2), q[2] - 2.6 + (k % 3)), .9, ({ "pink", "yellow", "white" })[(i + k) % 3 + 1], { n = "Blossom", nc = true }) end
	end
	done()

	m, done = group("GardenGate") -- two potted tulips holding a sign over the ramp
	for s = -1, 1, 2 do
		local x, z = 17 * s, 149
		disc(m, V(x, GY + 9, z), 5, 9, "terra") disc(m, V(x, GY + 11, z), 6.2, 3.4, "terra2") disc(m, V(x, GY + 11.2, z), 5, 1, "dirt2")
		tube(m, { V(x, GY + 10, z), V(x, GY + 20, z), V(x, GY + 30, z) }, 1.2, 1, "leaf2")
		for k = -1, 1, 2 do ell(m, CFrame.new(x + 3.4 * k, GY + 17, z) * CFrame.Angles(0, 0, -.5 * k), V(2.4, 13, 4), "leaf") end
		for k = 0, 4 do local a = k / 5 * 6.28 ell(m, CFrame.new(x + math.cos(a) * 2.6, GY + 35, z + math.sin(a) * 2.6) * CFrame.Angles(math.sin(a) * .16, 0, -math.cos(a) * .16), V(5.6, 12, 5.6), s < 0 and (k % 2 == 0 and "pink" or rgb(255, 146, 200)) or (k % 2 == 0 and "yellow" or rgb(255, 226, 120)), { n = "Tulip" }) end
	end
	local function sign(parent, cf, w, h, title, sub, col, both)
		P(parent, cf, V(w, h, 1.6), "bark2", { n = "SignBack" })
		local b = P(parent, cf, V(w - 1.6, h - 1.6, 2.2), rgb(255, 238, 206), { n = "SignFace" })
		for _, face in ipairs(both and { Enum.NormalId.Front, Enum.NormalId.Back } or { Enum.NormalId.Front }) do
			local g = Instance.new("SurfaceGui") g.Face = face g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.PixelsPerStud = 30 g.LightInfluence = .3 g.MaxDistance = 400
			local l = Instance.new("TextLabel") l.BackgroundTransparency = 1 l.Size = UDim2.fromScale(.94, sub and .56 or .84) l.Position = UDim2.fromScale(.03, .06) l.Font = Enum.Font.FredokaOne l.TextScaled = true l.Text = title l.TextColor3 = col
			local st = Instance.new("UIStroke") st.Color = rgb(26, 24, 38) st.Thickness = 5 st.LineJoinMode = Enum.LineJoinMode.Round st.Parent = l
			l.Parent = g
			if sub then local l2 = Instance.new("TextLabel") l2.BackgroundTransparency = 1 l2.Size = UDim2.fromScale(.9, .3) l2.Position = UDim2.fromScale(.05, .64) l2.Font = Enum.Font.FredokaOne l2.TextScaled = true l2.Text = sub l2.TextColor3 = rgb(74, 50, 38) l2.Parent = g end
			g.Parent = b
		end
	end
	sign(m, CFrame.new(0, GY + 27, 149), 32, 9, "GARDENS", "Safe zone: no fighting", rgb(134, 228, 100), true)
	done()

	m, done = group("SignPosts")
	for _, q in ipairs({
		{ -62, 14, "MUSHROOM HOLLOW", "Wolves and treants", rgb(214, 130, 255), -154, -34 }, { 17, -72, "EMBER POT", "Boss: Malakor", rgb(255, 146, 60), 0, -201 },
		{ 62, 14, "FROZEN GREENHOUSE", "Boss: Colossus", rgb(140, 214, 255), 156, -38 }, { -38, 62, "FLOODED POND", "Toads and krugs", rgb(98, 224, 170), -206, 161 }, { 38, 62, "SPILLED SAND POT", "Raptors and krugs", rgb(255, 206, 96), 206, 164 },
	}) do
		local x, z = q[1], q[2]
		local y = 12.6
		local cf = CFrame.lookAt(V(x, y + 9, z), V(0, y + 9, 0))
		P(m, cf * CFrame.new(0, -4.5, 1.6), V(1.8, 14, 1.8), "bark", { n = "Post" })
		sign(m, cf * CFrame.new(0, 1, 0), 19, 7, q[3], q[4], q[5], true)
	end
	done()

	-- bounce mushrooms at the foot of the terraces
	local pads = map:FindFirstChild("BouncePads")
	if pads then pads:Destroy() end
	pads = Instance.new("Folder") pads.Name = "BouncePads"
	for _, q in ipairs({ { -134, -99, 118 }, { -200, 62, 118 }, { -122, -262, 134 }, { 122, -262, 134 }, { 134, -99, 118 }, { 204, 62, 118 }, { -152, 206, 116 }, { 154, 318, 116 }, { 0, 384, 116 }, { -104, 121, 116 }, { 104, 121, 116 }, { 168, 188, 104 }, { -404, -110, 118 }, { 404, 40, 118 }, { -90, -398, 134 } }) do
		local x, z = q[1], q[2]
		local y = K.tg(x, z)
		local pm = Instance.new("Model") pm.Name = "BounceMushroom"
		disc(pm, V(x, y + 4, z), 3.2, 6, rgb(255, 240, 220), { n = "Stalk" })
		ell(pm, CFrame.new(x, y + 4.4, z), V(17, 8, 17), rgb(255, 92, 84), { n = "Cap" })
		disc(pm, V(x, y + 4.4, z), 8.3, 1, rgb(255, 236, 214), { n = "Gills" })
		for k = 0, 5 do local a = k / 5 * 6.28 local r = k == 5 and 0 or 5 ell(pm, CFrame.new(x + math.cos(a) * r, y + (k == 5 and 8.3 or 7.2), z + math.sin(a) * r) * CFrame.Angles(math.sin(a) * .5 * (r / 5), 0, -math.cos(a) * .5 * (r / 5)), V(3, .8, 3), "white", { n = "Spot", nc = true }) end
		local pad = disc(pm, V(x, y + 8, z), 7, 3, rgb(255, 255, 255), { t = 1, n = "BouncePad", ns = true })
		pad.CanTouch = true
		pad:SetAttribute("Power", q[3])
		pm.PrimaryPart = pad
		pm.Parent = pads
	end
	pads.Parent = map

	-- mob markers: name -> x, z
	local spots = {
		WoodsMob_1 = { -212, -72 }, WoodsMob_2 = { -300, 14 }, WoodsMob_3 = { -310, -96 }, WoodsMob_4 = { -248, -124 }, Camp_Raptors_NW_Fungal = { -226, 12 }, Camp_Wolf_NW_Hollow = { -322, -40 },
		Camp_Raptors_InnerNW = { -72, -122 }, Camp_Krugs_InnerNE = { 72, -122 }, Camp_Wolf_InnerSW = { -158, 26 }, Camp_Raptors_InnerSE = { 150, 14 },
		ForgeMob_1 = { -46, -226 }, ForgeMob_2 = { 46, -226 }, ForgeMob_3 = { 86, -284 }, Boss_ArchWarlock = { 0, -334 },
		SapphireMob_1 = { 228, -58 }, SapphireMob_2 = { 272, -14 }, SapphireMob_3 = { 300, -34 }, Camp_Krugs_NE_Glacial = { 340, -16 }, Camp_Gromp_NE_Frost = { 224, -98 }, Boss_SapphireGolem = { 322, -124 },
		Camp_Krugs_SW_Bog = { -300, 150 }, Camp_Gromp_SW_Mire = { -304, 316 }, Camp_Raptors_SE_Canyon = { 266, 232 }, Camp_Krugs_SE_Sunstone = { 332, 262 },
	}
	local extra = map.MobSpawns:FindFirstChild("Camp_Gromp_SW_Pond2")
	if not extra then extra = map.MobSpawns.Camp_Gromp_SW_Mire:Clone() extra.Name = "Camp_Gromp_SW_Pond2" extra.Parent = map.MobSpawns end
	spots.Camp_Gromp_SW_Pond2 = { -218, 210 }
	local miss = {}
	for _, s in ipairs(map.MobSpawns:GetChildren()) do
		local q = spots[s.Name]
		if q then s.CFrame = CFrame.new(q[1], K.tg(q[1], q[2]) + 3, q[2]) else miss[#miss + 1] = s.Name end
	end
	return miss
end
