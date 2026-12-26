-- World: puts the props on the ground. Each section is its own function and can be run again by itself.
local V, V2, rgb, A = Vector3.new, Vector2.new, Color3.fromRGB, CFrame.Angles
return function(F, protos, map, backup)
	local world = map:FindFirstChild("WorldGeometry")
	local W = {}
	local folder

	local function open(name, parent)
		parent = parent or world
		local old = parent:FindFirstChild(name)
		if old then old:Destroy() end
		folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = parent
		return folder
	end

	-- solid meshes; everything else is only looks and never blocks a shot
	local SOLID = {}
	for _, n in ipairs({ "mesa1", "mesa2", "mesa3", "mesaTop1", "mesaTop2", "mesaTop3", "mount1", "mount2", "mount3", "trunk", "trunkTwist", "palmTrunk", "cactus", "rockA", "rockB", "crystal", "pillar", "pillarBroken", "block", "arch", "bridge", "fence", "hedge", "log", "stump", "lampPost", "pot", "floorHeart", "floorForge", "floorHome", "floorFrost", "heartCore", "mushStem", "mushCap", "lilyPad", "stone" }) do SOLID[n] = true end
	W.SOLID = SOLID

	local rng = Random.new(5)
	local count = 0
	local function place(name, cf, scale, color, shadow)
		local proto = protos[name]
		local p = proto:Clone()
		if typeof(scale) == "number" then scale = V(scale, scale, scale) end
		scale = scale or V(1, 1, 1)
		p.Size = proto.Size * scale
		p.CFrame = cf * CFrame.new(proto:GetAttribute("Offset") * scale)
		if color then p.Color = color end
		p.CanCollide, p.CanQuery = SOLID[name] or false, SOLID[name] or false
		p.CastShadow = shadow ~= false
		p:SetAttribute("Offset", nil)
		p:SetAttribute("Tris", nil)
		p.Parent = folder
		count += 1
		if count % 60 == 0 then task.wait() end
		return p
	end
	W.place = place
	local function part(name, size, cf, color, props)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Color, p.Anchored = name, size, cf, color, true
		p.Material, p.TopSurface, p.BottomSurface = Enum.Material.SmoothPlastic, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		for k, v in pairs(props or {}) do p[k] = v end
		p.Parent = folder
		return p
	end
	local function vary(c, k) local n = 1 + (rng:NextNumber() - 0.5) * 2 * (k or 0.09) return Color3.new(math.clamp(c.R * n, 0, 1), math.clamp(c.G * n, 0, 1), math.clamp(c.B * n, 0, 1)) end
	local function pick(t) return t[rng:NextInteger(1, #t)] end
	local function at(x, z, dy, turn) return CFrame.new(x, F.height(x, z) + (dy or 0), z) * A(0, turn or rng:NextNumber() * 6.28, 0) end

	local STYLE = {
		Meadow = { rock = rgb(126, 118, 110), top = rgb(88, 138, 58), leaf = { rgb(92, 150, 62), rgb(116, 164, 68), rgb(76, 134, 60) }, bark = rgb(108, 74, 50), low = { rgb(104, 160, 66), rgb(128, 172, 74) }, bloom = { rgb(224, 120, 140), rgb(232, 194, 84), rgb(222, 218, 210) }, canopy = { "canopyA", "canopyB", "canopyC" }, trunk = "trunk" },
		Home = { rock = rgb(134, 124, 114), top = rgb(100, 150, 64), leaf = { rgb(104, 158, 66), rgb(128, 170, 72), rgb(214, 134, 156), rgb(226, 156, 172) }, bark = rgb(112, 78, 54), low = { rgb(112, 166, 70), rgb(132, 176, 78) }, bloom = { rgb(224, 120, 140), rgb(232, 194, 84), rgb(222, 218, 210), rgb(150, 130, 210) }, canopy = { "canopyA", "canopyB" }, trunk = "trunk" },
		Woods = { rock = rgb(82, 72, 98), top = rgb(96, 62, 124), leaf = { rgb(104, 62, 146), rgb(80, 58, 138), rgb(58, 104, 126), rgb(132, 70, 140) }, bark = rgb(66, 50, 70), low = { rgb(92, 66, 128), rgb(62, 104, 122) }, bloom = { rgb(206, 90, 150), rgb(104, 180, 196) }, canopy = { "canopyB", "canopyA" }, trunk = "trunkTwist" },
		Forge = { rock = rgb(56, 46, 58), top = rgb(74, 56, 72), leaf = { rgb(118, 46, 44), rgb(92, 44, 54) }, bark = rgb(40, 32, 40), low = { rgb(104, 52, 52), rgb(82, 58, 74) }, bloom = { rgb(232, 110, 52) }, canopy = { "canopyB" }, trunk = "trunkTwist" },
		Frost = { rock = rgb(112, 132, 156), top = rgb(190, 200, 208), leaf = { rgb(52, 98, 92), rgb(62, 110, 104), rgb(46, 86, 92) }, bark = rgb(86, 68, 64), low = { rgb(150, 184, 192), rgb(176, 198, 206) }, bloom = { rgb(120, 180, 220), rgb(200, 210, 220) }, canopy = { "pine" }, trunk = "trunk" },
		Sun = { rock = rgb(184, 118, 72), top = rgb(206, 164, 92), leaf = { rgb(94, 146, 58), rgb(114, 154, 62) }, bark = rgb(146, 104, 68), low = { rgb(166, 160, 74), rgb(190, 164, 82) }, bloom = { rgb(230, 116, 80), rgb(232, 190, 80) }, canopy = { "palmLeaves" }, trunk = "palmTrunk" },
		Mire = { rock = rgb(88, 94, 80), top = rgb(60, 108, 64), leaf = { rgb(60, 112, 66), rgb(82, 122, 58), rgb(50, 98, 74) }, bark = rgb(82, 72, 56), low = { rgb(70, 124, 68), rgb(96, 136, 62) }, bloom = { rgb(220, 134, 170), rgb(226, 206, 110) }, canopy = { "canopyB", "canopyA" }, trunk = "trunkTwist" },
	}
	W.STYLE = STYLE

	local function tree(x, z, s, biome, dy)
		local b = biome or F.biome(x, z)
		local st = STYLE[b]
		local cf = at(x, z, (dy or 0) - 0.2)
		if b == "Frost" then
			place("trunk", cf, V(s * 0.8, s * 0.55, s * 0.8), vary(st.bark))
			place("pine", cf, s * 1.25, vary(pick(st.leaf)))
			place("pineSnow", cf, s * 1.25, rgb(212, 218, 224), false)
		elseif b == "Sun" then
			if rng:NextNumber() < 0.42 then place("cactus", cf, s * 0.95, vary(rgb(82, 134, 70))) return end
			place("palmTrunk", cf, s, vary(st.bark))
			place("palmLeaves", cf * CFrame.new(V(3, 11.3, 0.5) * s), s, vary(pick(st.leaf)))
		elseif b == "Woods" and rng:NextNumber() < 0.3 then
			local cap = pick({ rgb(190, 64, 118), rgb(70, 140, 160), rgb(132, 80, 176) })
			place("mushStem", cf, s * 1.35, rgb(190, 172, 186)) place("mushCap", cf, s * 1.35, vary(cap)) place("mushSpots", cf, s * 1.35, rgb(226, 214, 220), false)
		elseif b == "Forge" then
			place("trunkTwist", cf, s, vary(st.bark))
		else
			local tw = st.trunk == "trunkTwist"
			place(st.trunk, cf, s, vary(st.bark))
			place(pick(st.canopy), cf * CFrame.new((tw and V(-0.3, 5.4, -0.3) or V(0, 4.6, 0)) * s), s * (tw and 1.25 or 1.1), vary(pick(st.leaf)))
			if tw then place("canopyC", cf * CFrame.new(V(3, 4.4, -1.6) * s), s * 0.5, vary(pick(st.leaf))) end
		end
	end
	W.tree = tree

	local function mesa(x, z, r, h, y, biome)
		local b = biome or F.biome(x, z)
		local st = STYLE[b]
		local k = rng:NextInteger(1, 3)
		local cf = CFrame.new(x, y or F.height(x, z) - 0.6, z) * A(0, rng:NextNumber() * 6.28, 0)
		local s = V(r / 10.6, h / 10.4, r / 10.6)
		local rock = vary(st.rock, 0.07)
		place("mesa" .. k, cf, s, rock)
		place("mesaTop" .. k, cf, s, vary(st.top, 0.06), false)
		return cf
	end

	------------------------------------------------------------ walls
	function W.walls()
		open("JungleWalls")
		for _, w in ipairs(F.Walls) do
			for i = 3, #w - 1 do
				local a, b = w[i], w[i + 1]
				local L = (b - a).Magnitude
				local n = math.max(1, math.round(L / (w[1] * 0.95)))
				for k = (i == 3 and 0 or 1), n do
					local p = a:Lerp(b, k / n) + V2(rng:NextNumber() - 0.5, rng:NextNumber() - 0.5) * 2.4
					local h = w[2] * (0.86 + rng:NextNumber() * 0.34)
					local r = w[1] * (0.88 + rng:NextNumber() * 0.24)
					local y = F.height(p.X, p.Y) - 0.6
					mesa(p.X, p.Y, r, h, y)
					local st = STYLE[F.biome(p.X, p.Y)]
					-- something growing on top, boulders leaning on the side
					if rng:NextNumber() < 0.62 then tree(p.X + (rng:NextNumber() - 0.5) * 5, p.Y + (rng:NextNumber() - 0.5) * 5, 0.85 + rng:NextNumber() * 0.35, nil, h - 0.9) end
					place("bush", CFrame.new(p.X + (rng:NextNumber() - 0.5) * r, y + h, p.Y + (rng:NextNumber() - 0.5) * r), 0.9 + rng:NextNumber() * 0.5, vary(pick(st.low)), false)
					for _ = 1, 2 do
						local t = rng:NextNumber() * 6.28
						local q = V2(p.X + math.cos(t) * r * 1.02, p.Y + math.sin(t) * r * 1.02)
						if F.path(q) > 1.5 then place(pick({ "rockA", "rockB" }), at(q.X, q.Y, -0.3), 0.6 + rng:NextNumber() * 0.5, vary(st.rock)) end
					end
				end
			end
		end
	end

	------------------------------------------------------------ the rim: cliffs in front, faceted mountains behind
	function W.border()
		open("Border")
		local c = V2(0, 20)
		local ring, a = {}, 0
		while a < math.pi * 2 do
			local d = V2(math.cos(a), math.sin(a))
			local r = 60
			while F.inside(c.X + d.X * r, c.Y + d.Y * r) > 4 and r < 420 do r += 1.5 end
			ring[#ring + 1] = { c + d * r, d, r }
			a += 17 / r
		end
		W.ring = ring
		local walls = Instance.new("Folder")
		walls.Name = "Bounds"
		walls.Parent = folder
		for i, q in ipairs(ring) do
			local nx = ring[i % #ring + 1]
			local pv = ring[(i - 2) % #ring + 1]
			local t = (nx[1] - pv[1]).Unit
			local out = V2(t.Y, -t.X)
			if out:Dot(q[2]) < 0 then out = -out end
			local p = q[1] + out * (12 + rng:NextNumber() * 4)
			local b = F.biome(q[1].X, q[1].Y)
			local base = F.height(q[1].X, q[1].Y)
			local forge = b == "Forge" and 1.2 or 1
			mesa(p.X, p.Y, 15 + rng:NextNumber() * 5, (22 + rng:NextNumber() * 13) * forge, base - 3, b)
			if i % 2 == 0 then local p2 = q[1] + out * (32 + rng:NextNumber() * 6) mesa(p2.X, p2.Y, 20 + rng:NextNumber() * 6, 38 + rng:NextNumber() * 16, base - 4, b) end
			if rng:NextNumber() < 0.5 then tree(p.X, p.Y, 1.1 + rng:NextNumber() * 0.5, b, 0) end
			if i % 4 == 0 then
				local st = STYLE[b]
				for row = 1, 2 do
					local p3 = q[1] + out * (row == 1 and 78 or 160)
					local k = rng:NextInteger(1, 3)
					local s = (row == 1 and 5.2 or 8.6) * (0.85 + rng:NextNumber() * 0.35)
					local hs = s * (0.95 + rng:NextNumber() * 0.5)
					local cf = CFrame.new(p3.X, 12, p3.Y) * A(0, rng:NextNumber() * 6.28, 0)
					local m = place("mount" .. k, cf, V(s, hs, s), vary(st.rock:Lerp(b == "Frost" and rgb(150, 176, 200) or st.top, 0.35), 0.06), false)
					m.CanCollide, m.CanQuery = false, false
					if b == "Frost" or (row == 2 and b ~= "Sun" and b ~= "Forge") then place("mountSnow" .. k, cf, V(s, hs, s) * 1.01, rgb(208, 216, 224), false) end
				end
			end
			-- unseen wall so nobody climbs out
			local m = (q[1] + nx[1]) / 2 + out * 9
			local wall = part("Bound", V((nx[1] - q[1]).Magnitude + 6, 260, 3), CFrame.lookAt(V(m.X, 130, m.Y), V(m.X + out.X, 130, m.Y + out.Y)), rgb(255, 255, 255), { Transparency = 1, CanQuery = false, CanTouch = false, CastShadow = false })
			wall.Parent = walls
		end
		part("FarGround", V(1500, 2, 1500), CFrame.new(0, 9, 0), rgb(66, 104, 84), { CanQuery = false })
	end

	------------------------------------------------------------ river, moat, bridges, lily pads
	function W.water()
		local f = open("Water", map)
		local s = protos.waterSheet
		local sheet = place("waterSheet", CFrame.new(0, 19.5, -20), 1, nil, false)
		sheet.Name = "WaterSheet"
		sheet.Transparency = 0.22
		sheet.Material = Enum.Material.SmoothPlastic
		sheet.Reflectance = 0.04
		part("Sea", V(646, 0.4, 330), CFrame.new(0, 19.3, -20), rgb(60, 150, 200), { Transparency = 1, CanCollide = false, CanTouch = false, CastShadow = false })
		-- bridges over the moat
		for i = 0, 3 do
			local a = i * math.pi / 2
			local d = V(math.sin(a), 0, math.cos(a))
			local h = V(F.H.X, 0, F.H.Y)
			local p1, p2 = h + d * 41 + V(0, 25.6, 0), h + d * 77 + V(0, 23, 0)
			local b = place("bridge", CFrame.lookAt((p1 + p2) / 2, p2) , V(1.05, 1, 1.12), rgb(176, 164, 150))
			b.Name = "Bridge"
		end
		-- lily pads: small dry platforms, they rise with the flood
		local pads = Instance.new("Folder")
		pads.Name = "LilyPads"
		pads.Parent = f
		folder = pads
		local spots = {}
		for i = 0, 7 do local a = (i + 0.5) / 8 * math.pi * 2 spots[#spots + 1] = V2(F.H.X + math.cos(a) * 60, F.H.Y + math.sin(a) * 60) end
		for _, q in ipairs({ { 262, -128 }, { 186, -141 }, { 162, -132 }, { 128, -126 }, { 104, -108 }, { 80, -106 }, { -74, 0 }, { -96, 16 }, { -118, 34 }, { -146, 40 }, { -170, 60 }, { -200, 36 }, { -214, 52 }, { -190, 76 }, { -226, 88 }, { -252, 92 }, { -224, 30 }, { -178, 88 }, { 62, -6 }, { -60, -108 }, { 74, -92 }, { -82, -40 }, { 88, -58 }, { 24, 24 }, { -24, 20 }, { -40, -128 }, { 40, -126 }, { -134, 12 }, { 150, -152 } }) do spots[#spots + 1] = V2(q[1], q[2]) end
		for i, q in ipairs(spots) do
			local sz = 1.15 + rng:NextNumber() * 0.5
			local ground = F.height(q.X, q.Y)
			local y = math.max(ground + 0.35, 19.55)
			local p = place("lilyPad", CFrame.new(q.X, y + 0.3, q.Y) * A(0, rng:NextNumber() * 6.28, 0), V(sz, 1.3, sz), vary(rgb(196, 204, 190), 0.06))
			p.Name = "LilyPad"
			p:SetAttribute("Rest", p.Position.Y)
			p:SetAttribute("Float", p.Position.Y - y) -- height of the part above the water when it floats
			if i % 3 == 0 then
				local l = place("lotus", CFrame.new(q.X + 1.6, y + 0.5, q.Y + 1.2), 0.9, pick({ rgb(222, 132, 168), rgb(226, 210, 216) }), false)
				l.Name = "Lotus"
				l:SetAttribute("Rest", l.Position.Y)
				l:SetAttribute("Float", l.Position.Y - y)
			end
		end
	end

	------------------------------------------------------------ Heartbloom island, forge terrace, Colossus pit
	function W.arenas()
		open("Heartbloom")
		local h = CFrame.new(F.H.X, F.ISLE, F.H.Y)
		place("floorHeart", h * CFrame.new(0, 0.12, 0), 1, rgb(196, 192, 188))
		local core = place("heartCore", h * CFrame.new(0, 0.2, 0), 1.25, rgb(214, 206, 196))
		core.Name = "Core"
		place("sepals", h * CFrame.new(0, 0.5, 0), 1.15, rgb(200, 200, 190), false)
		for ring = 1, 2 do
			for i = 0, 6 do
				local a = (i + ring * 0.5) / 7 * math.pi * 2
				local base = h * CFrame.new(0, 1.6 + ring * 0.7, 0) * A(0, a, 0) * CFrame.new(0, 0, 3.6 - ring * 0.5)
				local p = place("petal", base * A(math.rad(-72 - ring * 5), 0, 0), ring == 1 and 1.25 or 0.98, ring == 1 and rgb(222, 88, 122) or rgb(236, 140, 158))
				p.Name = "Petal"
				p:SetAttribute("Base", base)
				p:SetAttribute("Ring", ring)
				p:SetAttribute("Offset", protos.petal:GetAttribute("Offset") * (ring == 1 and 1.25 or 0.98))
			end
		end
		for i = 0, 7 do -- cover around the island, gaps in front of the bridges
			local a = (i + 0.5) / 8 * math.pi * 2
			local r = i % 2 == 0 and 34 or 32
			place(i % 2 == 0 and "pillar" or "pillarBroken", h * A(0, -a, 0) * CFrame.new(r, 0, 0) * A(0, i, 0), i % 2 == 0 and 0.95 or 1.05, rgb(172, 164, 154))
			place("bush", h * A(0, -a, 0) * CFrame.new(r + 3.6, 0, 2.6), 1.05, vary(rgb(206, 116, 140)), false)
			place("grass", h * A(0, -a, 0) * CFrame.new(r - 2.6, 0.1, -2), 1.2, vary(rgb(104, 156, 66)), false)
		end

		open("ForgeTerrace")
		local fo = CFrame.new(F.F.X, F.FORGE, F.F.Y)
		place("floorForge", fo * CFrame.new(0, 0.12, 0), 1, rgb(184, 178, 184))
		for i = 0, 7 do
			local a = (i + 0.5) / 8 * math.pi * 2
			if i ~= 5 and i ~= 6 then place(i % 3 == 1 and "pillarBroken" or "pillar", fo * A(0, -a, 0) * CFrame.new(35, 0, 0) * A(0, i, 0), 1.15, rgb(84, 70, 86)) end
		end
		for s = -1, 1, 2 do
			place("crystal", fo * CFrame.new(46 * s, 0, -26) * A(0, s, 0), 2.1, rgb(214, 74, 44))
			place("crystal", fo * CFrame.new(62 * s, 0, -14) * A(0, s * 2, 0), 1.4, rgb(168, 60, 150))
			place("crystal", fo * CFrame.new(56 * s, 0, 28) * A(0, s * 3, 0), 1.2, rgb(214, 74, 44))
			place("arch", fo * CFrame.new(76 * s, 0, 3) * A(0, math.pi / 2, 0), V(1.35, 1.15, 1.2), rgb(82, 68, 84))
			for k = 0, 3 do place("block", fo * CFrame.new((22 + k * 14) * s, 0, 40 - k * 3) * A(0, k, 0), 1.1, rgb(78, 66, 80)) end
		end
		place("arch", fo * CFrame.new(0, 0, 43), V(1.6, 1.25, 1.2), rgb(82, 68, 84))
		-- lava pools: glow, and they burn
		for _, q in ipairs({ { -52, 6, 9 }, { 52, 6, 9 }, { -34, -34, 7 }, { 34, -34, 7 } }) do
			local l = place("lavaPool", fo * CFrame.new(q[1], 0.15, q[2]) * A(0, q[1], 0), V(q[3] / 8, 1, q[3] / 8), rgb(255, 255, 255), false)
			l.Name = "Lava"
			l:SetAttribute("Radius", q[3] * 0.86)
			for k = 0, 6 do local a = k / 7 * 6.28 place("rockA", fo * CFrame.new(q[1] + math.cos(a) * q[3], -0.2, q[2] + math.sin(a) * q[3]) * A(0, a * 3, 0), 0.5, rgb(60, 48, 60)) end
		end

		-- the warlock's purple portal, like on the first map
		place("arch", fo * CFrame.new(0, -1, -35), V(1.8, 1.8, 1.4), rgb(96, 80, 100))
		local sw = place("swirl", fo * CFrame.new(0, 11.5, -35.6), V(1.42, 1.5, 1), rgb(220, 200, 230), false)
		sw.Name = "Portal"
		sw.Material = Enum.Material.Neon
		for s = -1, 1, 2 do place("crystal", fo * CFrame.new(21 * s, 0, -36) * A(0, s, 0), 1.9, rgb(168, 60, 150)) end

		open("ColossusPit")
		local cy = F.height(F.Pit.X, F.Pit.Y)
		local co = CFrame.new(F.Pit.X, cy, F.Pit.Y)
		place("floorFrost", co * CFrame.new(0, 0.2, 0), 0.82, rgb(142, 150, 160))
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			local p = V2(F.Pit.X + math.cos(a) * 31, F.Pit.Y + math.sin(a) * 31)
			if F.path(p) > 6 and F.inside(p.X, p.Y) > 0 then
				place("crystal", CFrame.new(p.X, F.height(p.X, p.Y), p.Y) * A(0, i, 0), 1.3 + (i % 3) * 0.45, vary(rgb(104, 172, 214)))
				place("rockB", CFrame.new(p.X + 3, F.height(p.X, p.Y) - 0.3, p.Y + 3) * A(0, i * 2, 0), 0.8, vary(rgb(120, 140, 162)))
			end
		end
		-- frozen spring where the river starts, and the reed cave where it leaves
		open("RiverEnds")
		local y = 18
		for k = -2, 2 do place("crystal", CFrame.new(286, y, -121 + k * 6) * A(0.1, k, 0.2), 1.2 + math.abs(k) * 0.3, vary(rgb(120, 184, 220))) end
		local fall = place("fallSheet", CFrame.new(291, 17, -120) * A(0, -math.pi / 2, 0), V(1, 1, 1), rgb(150, 206, 236), false)
		fall.Name = "Waterfall"
		fall.Transparency = 0.12
		place("arch", CFrame.new(-291, 17, 105) * A(0, math.pi / 2 - 0.35, 0), V(1.5, 1, 1.4), rgb(92, 96, 82))
	end

	------------------------------------------------------------ the gardens
	function W.home()
		open("Home")
		local G = 28
		part("HomeFloor", V(282, 4, 236), CFrame.new(0, G - 2, 260), rgb(120, 170, 80), { Transparency = 1, CastShadow = false }) -- solid footing under the flat garden tiles
		place("floorHome", CFrame.new(0, G + 0.1, 164), 1, rgb(196, 192, 186))
		-- hedge line with three gates
		local gates = { -104, 0, 104 }
		local function hedge(x, z, turn)
			place("hedge", CFrame.new(x, F.height(x, z) - 0.3, z) * A(0, turn, 0), V(1.05, 1.25, 1.15), vary(rgb(84, 138, 60), 0.06))
			if rng:NextNumber() < 0.5 then place("flowers", CFrame.new(x + (rng:NextNumber() - 0.5) * 5, F.height(x, z) + 3.2, z) * A(0, x, 0), 1.25, vary(pick(STYLE.Home.bloom)), false) end
		end
		for x = -138, 138, 7.6 do
			local gate = false
			for _, g in ipairs(gates) do gate = gate or math.abs(x - g) < 13 end
			if not gate then hedge(x, 139, 0) end
		end
		for z = 146, 176, 7.6 do hedge(-141, z, math.pi / 2) hedge(141, z, math.pi / 2) end
		for _, g in ipairs(gates) do
			local y = F.height(g, 139)
			place("arch", CFrame.new(g, y - 0.3, 139), V(1.25, 1.05, 0.95), rgb(178, 168, 154))
			for s = -1, 1, 2 do
				place("bush", CFrame.new(g + 14.4 * s, y, 142), 1.3, vary(rgb(214, 126, 150)), false)
				place("canopyB", CFrame.new(g + 9 * s, y + 13.5, 139), 0.62, vary(rgb(98, 152, 62)), false)
			end
		end
		-- lamps and flower beds along the walk
		for z = 184, 348, 41 do for s = -1, 1, 2 do
			place("lampPost", CFrame.new(14 * s, G, z) * A(0, s > 0 and math.pi or 0, 0), 1.15, rgb(112, 78, 56))
			local g = place("lampGlow", CFrame.new(14 * s, G, z) * A(0, s > 0 and math.pi or 0, 0), 1.15, rgb(255, 214, 120), false)
			g.Material = Enum.Material.Neon
		end end
		for z = 186, 352, 7 do for s = -1, 1, 2 do
			place("flowers", CFrame.new((11.4 + rng:NextNumber()) * s, G - 0.1, z) * A(0, z, 0), 1.15 + rng:NextNumber() * 0.5, vary(pick(STYLE.Home.bloom)), false)
			place("grass", CFrame.new((12.6 + rng:NextNumber() * 2) * s, G - 0.1, z + 3) * A(0, z, 0), 1.1, vary(pick(STYLE.Home.low)), false)
		end end
		-- orchard behind the gardens
		for s = -1, 1, 2 do
			for z = 192, 366, 13 do tree((114 + rng:NextNumber() * 16) * s, z + rng:NextNumber() * 5, 0.95 + rng:NextNumber() * 0.4, "Home") end
			for z = 240, 300, 56 do tree(76 * s + 8, z, 0.8, "Home") place("bush", CFrame.new(76 * s - 8, G, z), 1.2, vary(pick(STYLE.Home.low)), false) end
		end
		for i = 0, 40 do
			local x, z = rng:NextNumber() * 2 - 1, 150 + rng:NextNumber() * 215
			x = (x > 0 and 1 or -1) * (102 + math.abs(x) * 34)
			place(pick({ "grass", "fern", "flowers", "grass" }), CFrame.new(x, G - 0.1, z) * A(0, z, 0), 1.1 + rng:NextNumber() * 0.5, vary(pick(i % 3 == 0 and STYLE.Home.bloom or STYLE.Home.low)), false)
		end
		for _, q in ipairs({ { 30, 150 }, { -30, 150 }, { 66, 184 }, { -66, 184 } }) do local c = CFrame.new(q[1], G, q[2]) place("pot", c, 0.9, rgb(204, 196, 190)) place("bush", c * CFrame.new(0, 3, 0), 1, vary(pick({ rgb(214, 126, 150), rgb(112, 166, 70), rgb(228, 186, 84) })), false) end
		-- cottages, stall and pergolas from the first map
		local old = backup.Map.WorldGeometry.SanctuaryGrove
		for _, m in ipairs(old:GetChildren()) do
			if m.Name == "VillageCottage" or m.Name == "HerbalistMarketStall" or m.Name:match("^GardenPergola") then
				local c = m:Clone()
				c:PivotTo(c:GetPivot() + V(0, 27, 0))
				c.Parent = folder
			end
		end
	end

	------------------------------------------------------------ brush, plants you can use, camps
	function W.play()
		local b = open("Brush", map)
		for i, q in ipairs(F.Brush) do
			local c, r = q[1], q[2]
			local st = STYLE[F.biome(c.X, c.Y)]
			local m = Instance.new("Model")
			m.Name = "Brush" .. i
			m:SetAttribute("Center", V(c.X, F.height(c.X, c.Y), c.Y))
			m:SetAttribute("Radius", r)
			m.Parent = b
			folder = m
			for k = 0, 10 do
				local a, d = k * 2.4, math.sqrt((k + 0.4) / 11) * (r - 1.6)
				place("brush", at(c.X + math.cos(a) * d, c.Y + math.sin(a) * d, -0.2, k), 0.95 + rng:NextNumber() * 0.25, vary(st.low[1], 0.08), false)
			end
		end
		local pl = open("MapPlants", map)
		for i, q in ipairs({ { -78, -24 }, { 80, -14 }, { -44, -226 }, { 44, -226 }, { -200, -148 }, { 172, -216 }, { -136, 62 }, { 132, 30 }, { -18, 100 }, { 20, 96 }, { -244, 12 }, { 246, -58 } }) do
			local m = Instance.new("Model")
			m.Name = "BoomCone"
			m:SetAttribute("Center", V(q[1], F.height(q[1], q[2]), q[2]))
			m.Parent = pl
			folder = m
			place("boomCone", at(q[1], q[2], 0), 1.15, rgb(206, 196, 190))
		end
		for i, q in ipairs({ { -72, 40 }, { 116, -98 }, { -20, 62 }, { 24, -152 }, { -246, -66 }, { 244, 4 }, { -100, -230 }, { 104, -232 }, { -176, 100 }, { 196, 100 } }) do
			local m = Instance.new("Model")
			m.Name = "HoneyFruit"
			m:SetAttribute("Center", V(q[1], F.height(q[1], q[2]), q[2]))
			m.Parent = pl
			folder = m
			local cf = at(q[1], q[2], 0)
			place("honeyBush", cf, 1.2, rgb(200, 196, 190))
			place("honeyFruit", cf, 1.2, rgb(214, 200, 190), false).Name = "Fruit"
		end
		local ms = open("MobSpawns", map)
		for _, q in ipairs(W.CAMPS) do
			local p = part(q[1], V(2, 2, 2), CFrame.new(q[2], F.height(q[2], q[3]) + 2, q[3]), rgb(255, 0, 0), { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
			for k, v in pairs(q[4]) do p:SetAttribute(k, v) end
		end
	end
	W.CAMPS = {
		{ "Camp_Raptors_Woods", -92, -168, { CampType = "Raptors", CampVariant = "Twilight", RespawnTime = 14 } },
		{ "Camp_Wolf_Woods", -148, -100, { CampType = "ShadowWolf", CampVariant = "Twilight", RespawnTime = 14 } },
		{ "WoodsMob_1", -236, -212, { MobType = "CorruptedTreant" } },
		{ "WoodsMob_2", -256, -92, { MobType = "ShadowBramble" } },
		{ "WoodsMob_3", -200, -160, { MobType = "ShadowBramble" } },
		{ "Camp_Gromp_Mire", -258, 46, { CampType = "Gromp", CampVariant = "Emerald", RespawnTime = 14 } },
		{ "Camp_Krugs_Mire", -88, 76, { CampType = "Krugs", CampVariant = "Mossback", RespawnTime = 14 } },
		{ "Camp_Raptors_Sun", 112, 74, { CampType = "Raptors", CampVariant = "Sunstone", RespawnTime = 14 } },
		{ "Camp_Krugs_Sun", 246, 90, { CampType = "Krugs", CampVariant = "Sunstone", RespawnTime = 14 } },
		{ "Camp_Raptors_Rim", 150, -14, { CampType = "Raptors", CampVariant = "Crimson", RespawnTime = 14 } },
		{ "Camp_Krugs_Frost", 100, -190, { CampType = "Krugs", CampVariant = "Frost", RespawnTime = 14 } },
		{ "Camp_Gromp_Frost", 262, -52, { CampType = "Gromp", CampVariant = "Frost", RespawnTime = 14 } },
		{ "SapphireMob_1", 262, -172, { MobType = "SapphireShardling" } },
		{ "SapphireMob_2", 164, -216, { MobType = "SapphireShardling" } },
		{ "ForgeMob_1", -56, -278, { MobType = "ObsidianConstruct" } },
		{ "ForgeMob_2", 56, -278, { MobType = "ObsidianConstruct" } },
		{ "Boss_ArchWarlock", 0, -270, { MobType = "ArchWarlockBoss", IsBoss = true, RespawnTime = 150 } },
		{ "Boss_SapphireGolem", 234, -222, { MobType = "SapphireGolemBoss", IsBoss = true, RespawnTime = 150 } },
	}

	------------------------------------------------------------ nature
	function W.nature()
		open("Nature")
		local taken = {}
		local function free(p, r) for _, t in ipairs(taken) do if (t[1] - p).Magnitude < r + t[2] then return false end end return true end
		for _, q in ipairs(W.CAMPS) do taken[#taken + 1] = { V2(q[2], q[3]), 13 } end
		for _, q in ipairs(F.Brush) do taken[#taken + 1] = { q[1], q[2] } end
		for _, m in ipairs(map.MapPlants:GetChildren()) do local c = m:GetAttribute("Center") taken[#taken + 1] = { V2(c.X, c.Z), 4 } end
		taken[#taken + 1] = { F.H, 52 } taken[#taken + 1] = { F.F, 44 } taken[#taken + 1] = { F.Pit, 36 }
		local function open3(x, z) return z < 134 and F.inside(x, z) > 5 end
		local trees, small = 0, 0
		for _ = 1, 5200 do -- trees hug walls and cliffs, fights happen in the open
			local x, z = rng:NextNumber() * 580 - 290, rng:NextNumber() * 440 - 306
			local p = V2(x, z)
			if open3(x, z) then
				local dw, din = F.wall(p), F.inside(x, z)
				local near = math.min(dw, din - 8)
				if near > 0.5 and near < 13 and F.path(p) > 4 and F.height(x, z) > 20.3 and F.forge(x, z) > 6 and free(p, 6.5) then
					tree(x, z, 0.85 + rng:NextNumber() * 0.5)
					taken[#taken + 1] = { p, 2 }
					trees += 1
				end
			end
		end
		for _ = 1, 26 do -- a few lone trees out in the open as landmarks
			for _ = 1, 40 do
				local x, z = rng:NextNumber() * 500 - 250, rng:NextNumber() * 400 - 280
				local p = V2(x, z)
				if open3(x, z) and F.wall(p) > 14 and F.path(p) > 5 and F.height(x, z) > 20.3 and F.forge(x, z) > 12 and free(p, 11) then tree(x, z, 1.1 + rng:NextNumber() * 0.3) taken[#taken + 1] = { p, 3 } trees += 1 break end
			end
		end
		for _ = 1, 3400 do
			local x, z = rng:NextNumber() * 580 - 290, rng:NextNumber() * 440 - 306
			local p = V2(x, z)
			if open3(x, z) and small < 1150 and F.path(p) > 0.6 and F.wall(p) > 0 and (p - F.H).Magnitude > 47 and F.forge(x, z) > 2 then
				local h = F.height(x, z)
				local b = F.biome(x, z)
				local st = STYLE[b]
				local r = rng:NextNumber()
				local wet = h < 20.2
				if wet then
					if b == "Frost" then if r < 0.16 then place("rockA", at(x, z, -0.2), 0.5 + r, vary(st.rock), false) end
					elseif r < 0.34 and F.river(p) > 9 then place("reeds", at(x, z), 0.9 + r, rgb(186, 184, 176), false) small += 1 end
				elseif free(p, 0.5) then
					local s = 0.9 + rng:NextNumber() * 0.7
					if r < 0.46 then place("grass", at(x, z, -0.1), s * 1.15, vary(pick(st.low)), false)
					elseif r < 0.62 then place("flowers", at(x, z, -0.2), s, vary(pick(st.bloom)), false)
					elseif r < 0.73 then place(b == "Frost" and "grass" or "fern", at(x, z, -0.1), s, vary(pick(st.low)), false)
					elseif r < 0.82 then place("bush", at(x, z, -0.2), s * 0.85, vary(pick(st.low)), false)
					elseif r < 0.88 then place("rockA", at(x, z, -0.3), s * 0.42, vary(st.rock), false).CanCollide = false
					elseif r < 0.93 and (b == "Woods" or b == "Mire") then local c = at(x, z, -0.1) local k = s * 0.42 place("mushStem", c, k, rgb(190, 172, 186), false) place("mushCap", c, k, vary(rgb(196, 76, 126)), false) place("mushSpots", c, k, rgb(226, 214, 220), false)
					elseif r < 0.94 and b == "Frost" then place("crystal", at(x, z, -0.2), s * 0.6, vary(rgb(110, 176, 214)), false)
					elseif r < 0.95 and (b == "Meadow" or b == "Mire") and F.path(p) > 5 then place(pick({ "log", "stump" }), at(x, z), s, vary(st.bark)) end
					small += 1
				end
			end
		end
		-- stepping stones on the lanes
		for _, l in ipairs(F.Paths) do
			for i = 2, #l - 1 do
				local a, b = l[i], l[i + 1]
				local L = (b - a).Magnitude
				for d = 0, L, 7 do
					local p = a:Lerp(b, d / L) + V2(rng:NextNumber() - 0.5, rng:NextNumber() - 0.5) * l[1] * 1.3
					if (p - F.H).Magnitude > 78 and F.forge(p.X, p.Y) > 40 and p.Y < 136 and F.height(p.X, p.Y) > 20 then
						local st = F.mix((F.weights(p.X, p.Y)), "path")
						local s = place("stone", at(p.X, p.Y, -0.05), V(0.7, 0.7, 0.7) * (0.7 + rng:NextNumber() * 0.6), vary(st:Lerp(rgb(170, 166, 160), 0.35)), false)
						s.CanCollide = false
					end
				end
			end
		end
		return trees, small
	end
	return W
end
