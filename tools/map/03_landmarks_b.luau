-- Frozen Greenhouse, Flooded Pond, Spilled Sand Pot, garden terrace, lawn props and the giant yard around it.
return function(K)
	local V = Vector3.new
	local P, disc, rod, ball, ell, tube, spline = K.P, K.disc, K.rod, K.ball, K.ell, K.tube, K.spline
	local C = K.C
	local rgb = Color3.fromRGB
	local wg = workspace.Map.WorldGeometry
	local rng = Random.new(99)
	local NEON = Enum.Material.Neon
	local function group(name, parent) local m = Instance.new("Model") m.Name = name return m, function() m.Parent = parent or wg task.wait() end end
	local shard = K.shard

	------------------------------------------------------------ FROZEN GREENHOUSE
	local ice, ice2, ice3 = rgb(150, 214, 255), rgb(188, 232, 255), rgb(116, 188, 246)
	local m, done = group("FrostCrystals")
	local function cluster(x, z, s)
		local y = K.tg(x, z) - 2
		shard(m, V(x, y, z), 9 * s, 44 * s, .05, rng:NextNumber(0, 3), ice, C.white)
		for i = 1, 4 do
			local a = i * 1.6 + rng:NextNumber(0, .5)
			local d = 8 * s
			shard(m, V(x + math.cos(a) * d, y, z + math.sin(a) * d), rng:NextNumber(4, 6.5) * s, rng:NextNumber(18, 30) * s, .32, -a + math.pi / 2, i % 2 == 0 and ice2 or ice3, C.white)
		end
	end
	cluster(372, -30, 1.5) cluster(352, 24, 1) cluster(196, -128, 1.25) cluster(232, 30, .8) cluster(300, -176, .8) cluster(378, -100, .9)
	done()
	m, done = group("SnowTrees")
	local function snowTree(x, z, s)
		local y = K.tg(x, z) - 1
		tube(m, { V(x, y, z), V(x + s * .5, y + 8 * s, z), V(x, y + 15 * s, z) }, 2 * s, 1.5 * s, "bark", { n = "Trunk" })
		for i, q in ipairs({ { 0, 19, 0, 8 }, { 6, 16, 2, 5.6 }, { -6, 16.5, -1, 6 }, { 1, 16, -6, 5.4 }, { 0, 26, 1, 5.4 } }) do
			ball(m, V(x + q[1] * s, y + q[2] * s, z + q[3] * s), q[4] * s, i % 2 == 0 and "iceB" or "white", { n = "Snowball" })
		end
	end
	snowTree(222, -20, 1.2) snowTree(204, 4, .85) snowTree(320, 30, 1.3) snowTree(374, 8, 1) snowTree(246, -160, 1.15) snowTree(270, -174, .8) snowTree(170, -80, .9)
	done()
	m, done = group("Snowman")
	do
		local x, z = 300, 10
		local y = K.tg(x, z)
		ball(m, V(x, y + 9, z), 11, "white") ball(m, V(x, y + 24, z), 8, "white") ball(m, V(x, y + 36, z), 6, "white")
		local f = CFrame.lookAt(V(x, y + 36, z), V(240, y + 34, 60))
		for s = -1, 1, 2 do ball(m, (f * CFrame.new(2.2 * s, 1.4, -5.3)).Position, .9, "ink") end
		rod(m, (f * CFrame.new(0, 0, -5)).Position, (f * CFrame.new(0, -.6, -11)).Position, .9, rgb(255, 140, 50))
		disc(m, V(x, y + 42.4, z), 7.4, 1.4, "ink") disc(m, V(x, y + 50, z), 4.8, 8, "ink") disc(m, V(x, y + 44.4, z), 5, 2, "red")
		for i = 0, 2 do ball(m, (CFrame.lookAt(V(x, y + 20 + i * 3.6, z), V(240, y + 20 + i * 3.6, 60)) * CFrame.new(0, 0, -7.6)).Position, .8, "ink") end
	end
	done()
	m, done = group("Greenhouse")
	do
		local base = CFrame.lookAt(V(322, 52, -118), V(322 - .693, 52, -118 + .721)) -- looks out of the door
		local R, N = 46, 9
		local pts = {}
		for rib = 0, 4 do
			pts[rib] = {}
			for i = 0, N do
				local a = i / N * math.pi
				pts[rib][i] = (base * CFrame.new(math.cos(a) * R, math.sin(a) * R * .95, -40 + rib * 20)).Position
			end
			for i = 0, N - 1 do rod(m, pts[rib][i], pts[rib][i + 1], 1.5, "white", { n = "Rib" }) end
			for i = 1, N - 1 do ball(m, pts[rib][i], 1.5, "white", { n = "RibJoint" }) end
		end
		for rib = 0, 3 do
			for i = 0, N do if i % 3 == 0 then rod(m, pts[rib][i], pts[rib + 1][i], 1.1, "iceB", { n = "Purlin" }) end end
			for i = 0, N - 1 do
				if rng:NextNumber() < .62 then
					local a, b, c, d = pts[rib][i], pts[rib][i + 1], pts[rib + 1][i], pts[rib + 1][i + 1]
					local mid = (a + b + c + d) / 4
					P(m, CFrame.fromMatrix(mid, (b - a).Unit, (b - a).Unit:Cross((c - a).Unit) * -1, (c - a).Unit), V((b - a).Magnitude - 1, .5, 18), ice2, { t = .55, n = "Pane", ns = true })
				end
			end
		end
		disc(m, V(322, 52.4, -118), 38, 1, "iceA", { n = "FrostRing" }) disc(m, V(322, 52.5, -118), 34, 1, ice2, { n = "FrostRing" })
		for i = 0, 5 do P(m, CFrame.new(322, 52.7, -118) * CFrame.Angles(0, i * math.pi / 6 * 1, 0), V(56, .4, 1.6), "white", { nc = true, n = "Snowflake" }) end
	end
	done()

	------------------------------------------------------------ FLOODED POND
	m, done = group("PondWater")
	local px, pz, pr, wy = K.Pond.x, K.Pond.z, K.Pond.r, K.Pond.water
	disc(m, V(px, wy, pz), pr + 1, .5, "water", { nc = true, ns = true, t = .18, n = "Water" })
	disc(m, V(px, wy - .15, pz), pr + 3, .4, "white", { nc = true, ns = true, t = .25, n = "Foam" })
	for i = 1, 5 do -- lily pads
		local a = i * 1.3 + .3
		local d = pr * ({ .62, .7, .5, .74, .6 })[i]
		local x, z = px + math.cos(a) * d, pz + math.sin(a) * d
		local r = ({ 10, 8, 7, 9, 6.5 })[i]
		disc(m, V(x, wy + .9, z), r, 1.2, i % 2 == 0 and "leaf" or rgb(98, 200, 92), { n = "LilyPad" })
		disc(m, V(x, wy + 1, z), r * .8, 1.2, rgb(120, 216, 108), { n = "LilyPad" })
		P(m, CFrame.new(x, wy + .95, z) * CFrame.Angles(0, a, 0) * CFrame.new(r * .6, 0, 0), V(r * .9, 1.3, 1.4), "leaf2", { nc = true })
		if i % 2 == 1 then
			for k = 0, 7 do local b = k / 8 * 6.28 ell(m, CFrame.new(x, wy + 2.6, z) * CFrame.Angles(0, b, .7) * CFrame.new(1.8, 0, 0), V(4.4, 1.2, 2.2), k % 2 == 0 and "pink" or rgb(255, 160, 206)) end
			ball(m, V(x, wy + 2.8, z), 1.4, "yellow")
		end
	end
	done()
	m, done = group("RubberDuck")
	do
		local cf = CFrame.new(px - 8, wy - 1, pz - 6) * CFrame.Angles(0, math.rad(-125), .04)
		local y, y2, o = rgb(255, 214, 54), rgb(246, 188, 38), rgb(255, 132, 40)
		ell(m, cf * CFrame.new(0, 7, 0), V(26, 17, 34), y) ell(m, cf * CFrame.new(0, 13, 14) * CFrame.Angles(-.7, 0, 0), V(12, 8, 14), y2)
		ball(m, (cf * CFrame.new(0, 21, -9)).Position, 9.4, y)
		ell(m, cf * CFrame.new(0, 19.6, -19), V(10, 3.6, 9), o) ell(m, cf * CFrame.new(0, 18, -18), V(8, 2.6, 7), rgb(232, 104, 32))
		for s = -1, 1, 2 do
			ell(m, cf * CFrame.new(13 * s, 9, 3) * CFrame.Angles(.15, 0, -.25 * s), V(5, 10, 18), y2)
			ell(m, cf * CFrame.new(4.6 * s, 24, -16.4), V(3, 4, 2.4), "ink") ell(m, cf * CFrame.new(4.1 * s, 25, -17.6), V(1.2, 1.5, .8), "white")
		end
		P(m, cf * CFrame.new(0, 7, 0), V(20, 14, 26), y, { t = 1, ns = true })
	end
	done()
	m, done = group("Cattails")
	for i = 1, 26 do
		local a = i / 26 * 6.28 + rng:NextNumber(-.08, .08)
		local d = pr + rng:NextNumber(6, 13)
		local x, z = px + math.cos(a) * d, pz + math.sin(a) * d
		if not K.onPath(x, z, 17) and i % 7 ~= 0 then
			local y, h = K.tg(x, z) - 1, rng:NextNumber(14, 26)
			local tip = V(x + rng:NextNumber(-3, 3), y + h, z + rng:NextNumber(-3, 3))
			rod(m, V(x, y, z), tip, .5, "leaf2") rod(m, tip - V(0, 1, 0), tip + V(0, 5, 0), 1.4, "bark") ball(m, tip + V(0, 5, 0), 1.4, "bark")
			P(m, CFrame.new(x + 1.4, y + h * .32, z) * CFrame.Angles(.2, a, .12), V(1.6, h * .7, .5), "leaf", { nc = true })
		end
	end
	done()
	m, done = group("WateringCan") -- the reason the pond is flooded
	do
		local cf = CFrame.lookAt(V(-404, 41, 172), V(px, 41, pz)) * CFrame.Angles(math.rad(-24), 0, 0)
		local a, b, d = rgb(52, 178, 188), rgb(38, 150, 166), rgb(255, 196, 62)
		P(m, cf * CFrame.Angles(0, 0, math.pi / 2), V(52, 54, 54), a, { s = "Cyl", n = "Can" })
		for _, q in ipairs({ { -25, 57, 5 }, { 25, 57, 5 }, { 0, 55, 7 } }) do P(m, cf * CFrame.new(0, q[1], 0) * CFrame.Angles(0, 0, math.pi / 2), V(q[3], q[2], q[2]), b, { s = "Cyl", n = "CanBand" }) end
		P(m, cf * CFrame.new(0, 27.6, 0) * CFrame.Angles(0, 0, math.pi / 2), V(1, 46, 46), rgb(30, 104, 124), { s = "Cyl", n = "CanInside" })
		local function w(x, y, z) return (cf * CFrame.new(x, y, z)).Position end
		tube(m, spline({ w(0, -14, -24), w(0, -4, -42), w(0, 16, -60), w(0, 27, -70) }, 3), 7, 4.6, a, { n = "Spout" }, b)
		rod(m, w(0, 26, -69), w(0, 33, -76), 10, d, { n = "Rose" })
		rod(m, w(0, 33, -76), w(0, 33.8, -76.8), 8.6, rgb(255, 226, 130), { n = "RoseFace" })
		tube(m, spline({ w(0, 22, 26), w(0, 30, 44), w(0, 6, 54), w(0, -18, 27) }, 4), 3.4, 3.4, d, { n = "Handle" })
		tube(m, spline({ w(0, 26, -22), w(0, 48, -10), w(0, 48, 10), w(0, 26, 22) }, 3), 3, 3, d, { n = "TopHandle" })
		local from = w(0, 35, -78)
		local to = V(px - 30, wy, pz - 18)
		for i = -2, 2 do -- pouring water
			local s = V(0, 0, i * 3.6)
			tube(m, spline({ from + s * .8, from + (to - from) * .45 + V(0, 9 - math.abs(i), 0) + s, to + s * 1.5 }, 4), 1.5, 2.1, i % 2 == 0 and "water" or rgb(160, 230, 246), { nc = true, ns = true, t = .1, n = "Pour" })
		end
		for i = 0, 7 do local q = i / 8 * 6.28 ball(m, to + V(math.cos(q) * 11, rng:NextNumber(-1, 1), math.sin(q) * 13), rng:NextNumber(2, 4.4), "white", { nc = true, t = .15, n = "Splash" }) end
		local e = Instance.new("Part") e.Name = "SplashFX" e.Anchored = true e.CanCollide = false e.CanQuery = false e.Transparency = 1 e.Size = V(16, 1, 20) e.Position = to e.Parent = m
		local pe = Instance.new("ParticleEmitter") pe.Color = ColorSequence.new(rgb(255, 255, 255)) pe.Rate = 16 pe.Lifetime = NumberRange.new(.7, 1.2) pe.Speed = NumberRange.new(10, 18) pe.SpreadAngle = Vector2.new(35, 35) pe.Acceleration = V(0, -30, 0) pe.Size = NumberSequence.new(1.4, .2) pe.Parent = e
	end
	done()

	------------------------------------------------------------ SPILLED SAND POT
	m, done = group("Cacti")
	local function cactus(x, z, s, yaw)
		local y = K.tg(x, z) - 1
		local g, g2 = rgb(78, 186, 88), rgb(60, 160, 76)
		local cf = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
		local function w(a, b, c) return (cf * CFrame.new(a * s, b * s, (c or 0) * s)).Position end
		tube(m, { w(0, 0), w(0, 12), w(0, 24), w(0, 34) }, 5 * s, 4.6 * s, g, { n = "Cactus" }, g2)
		tube(m, spline({ w(4, 13), w(11, 13.5), w(13, 18), w(13, 26) }, 3), 2.9 * s, 2.7 * s, g, { n = "Arm" }, g2)
		tube(m, spline({ w(-4, 19), w(-10, 19.5), w(-11.6, 23), w(-11.6, 30) }, 3), 2.5 * s, 2.3 * s, g, { n = "Arm" }, g2)
		for k = 0, 5 do local q = k / 6 * 6.28 ell(m, CFrame.new(w(0, 38.5)) * CFrame.Angles(0, q, .5) * CFrame.new(2 * s, 0, 0), V(4 * s, 1.2 * s, 2.4 * s), k % 2 == 0 and "pink" or rgb(255, 160, 206)) end
		ball(m, w(0, 39.4), 1.3 * s, "yellow")
		for k = 0, 11 do local q = k * 2.1 P(m, CFrame.new(w(math.cos(q) * 5, 5 + k * 2.4, math.sin(q) * 5)) * CFrame.Angles(0, -q, 0), V(1.6 * s, .35 * s, .35 * s), "white", { nc = true, ns = true, n = "Spike" }) end
	end
	cactus(372, 206, 1.25, .4) cactus(214, 268, .95, 1.4) cactus(306, 142, .8, 2.2) cactus(238, 150, 1.05, .2) cactus(384, 254, .8, 1) cactus(376, 296, .9, 2.4)
	done()
	m, done = group("SpilledPot")
	do
		local cf = CFrame.lookAt(V(262, 43, 312), V(228, 40, 250)) * CFrame.Angles(.06, 0, 0) -- mouth points at the camp
		for i = 0, 19 do
			local a = i / 20 * 6.283
			local seg = cf * CFrame.Angles(0, 0, a)
			P(m, seg * CFrame.new(0, 25, 8) * CFrame.Angles(math.rad(5), 0, 0), V(9.2, 4, 56), i % 2 == 0 and "terra" or "terra2", { n = "PotWall" })
			P(m, seg * CFrame.new(0, 28.6, -24), V(10.8, 7, 15), "terra", { n = "PotRim" })
		end
		P(m, cf * CFrame.new(0, 0, 36) * CFrame.Angles(0, math.pi / 2, 0), V(4, 46, 46), "terra2", { s = "Cyl", n = "PotBase" })
		P(m, cf * CFrame.new(0, 0, 33.6) * CFrame.Angles(0, math.pi / 2, 0), V(1, 38, 38), rgb(120, 60, 44), { s = "Cyl", n = "PotInside" })
		for i, q in ipairs({ { 0, -34, 6, 56, 14, 50 }, { -4, -30, -30, 50, 10, 44 }, { 10, -31, -44, 40, 6, 34 } }) do ell(m, CFrame.new((cf * CFrame.new(q[1], 0, q[3])).Position.X, 19 + (i == 1 and 2 or 0), (cf * CFrame.new(q[1], 0, q[3])).Position.Z), V(q[4], q[5], q[6]), i % 2 == 0 and "sandB" or "sandA", { n = "SandPile", nc = true }) end
	end
	done()
	m, done = group("SandCastle")
	do
		local c, s1, s2 = V(350, 40, 296), rgb(244, 206, 130), rgb(226, 182, 106)
		local function tower(o, r, h, flag)
			local p = c + o
			disc(m, p + V(0, h, 0), r, h + 3, s1, { n = "Tower" }) disc(m, p + V(0, h + 1.6, 0), r + 1.2, 3.2, s2, { n = "TowerTop" })
			for k = 0, 5 do local q = k / 6 * 6.28 P(m, CFrame.new(p + V(math.cos(q) * r * .92, h + 3, math.sin(q) * r * .92)) * CFrame.Angles(0, -q, 0), V(2.6, 3, 3), s1, { n = "Merlon" }) end
			P(m, CFrame.new(p + V(0, h * .6, 0)) * CFrame.Angles(0, math.pi / 4, 0), V(r * .5, 4, r * 2 + .3), "bark2", { nc = true, n = "Window" })
			if flag then rod(m, p + V(0, h, 0), p + V(0, h + 15, 0), .5, "bark") P(m, CFrame.new(p + V(4, h + 12.5, 0)), V(8, 5, .5), "red", { nc = true, n = "Flag" }) end
		end
		tower(V(0, 0, 0), 8, 30, true) tower(V(-20, 0, 4), 5.6, 17) tower(V(14, 0, -18), 5.6, 17) tower(V(-14, 0, 16), 0.1 + 5, 12)
		P(m, CFrame.new(c + V(-10, 5, 2)) * CFrame.Angles(0, .2, 0), V(20, 12, 4), s2) P(m, CFrame.new(c + V(7, 5, -9)) * CFrame.Angles(0, .9, 0), V(22, 12, 4), s2)
	end
	done()

	------------------------------------------------------------ LAWN PROPS
	local function free(x, z, pad)
		for _, t in ipairs(K.Terraces) do if K.inside(t, x, z) > -(pad or 8) then return false end end
		if (x - 262) ^ 2 + (z - 330) ^ 2 < 60 ^ 2 or (x + 404) ^ 2 + (z - 172) ^ 2 < 55 ^ 2 or (x - 176) ^ 2 + (z + 216) ^ 2 < 34 ^ 2 or (x + 168) ^ 2 + (z + 218) ^ 2 < 26 ^ 2 then return false end -- big props
		local _, d = K.pathAt(x, z)
		return d > 24
	end
	local function blade(parent, x, z, h, lean, yaw, col)
		local y = K.tg(x, z) - 2
		local cf = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
		local w = h * .11
		local a = cf * CFrame.Angles(lean * .4, 0, 0)
		P(parent, a * CFrame.new(0, h * .27, 0), V(w, h * .56, w * .3), col, { n = "Grass" })
		local b = a * CFrame.new(0, h * .54, 0) * CFrame.Angles(lean, 0, 0)
		for s = -1, 1, 2 do P(parent, b * CFrame.new(w * .25 * s, h * .23, 0) * CFrame.Angles(0, -s * math.pi / 2, 0), V(w * .3, h * .48, w * .5), col, { s = "Wedge", n = "GrassTip" }) end
	end
	local greens = { C.leaf, C.leaf2, rgb(104, 200, 84) }
	for sector = 0, 7 do
		m, done = group("GrassClumps" .. sector)
		local tries, made = 0, 0
		while made < 11 and tries < 200 do
			tries += 1
			local a, d = (sector + rng:NextNumber()) / 8 * 6.283, rng:NextNumber(100, 462)
			local x, z = math.cos(a) * d, math.sin(a) * d
			if free(x, z, 14) then
				made += 1
				local big = d > 400 and 1.7 or 1
				for k = 1, rng:NextInteger(4, 6) do
					blade(m, x + rng:NextNumber(-7, 7), z + rng:NextNumber(-7, 7), rng:NextNumber(16, 40) * big, rng:NextNumber(.12, .5), rng:NextNumber(0, 6.28), greens[k % 3 + 1])
				end
			end
		end
		done()
	end
	m, done = group("Daisies")
	local function daisy(x, z, h, r, pet)
		local y = K.tg(x, z) - 1
		local a = rng:NextNumber(0, 6.28)
		local top = V(x + math.cos(a) * h * .12, y + h, z + math.sin(a) * h * .12)
		tube(m, spline({ V(x, y, z), V(x, y + h * .5, z), top }, 2), r * .13, r * .1, "leaf2", { n = "Stem" })
		local cf = CFrame.new(top) * CFrame.Angles(math.sin(a) * .5, 0, -math.cos(a) * .5)
		for k = 0, 9 do ell(m, cf * CFrame.Angles(0, k / 10 * 6.283, .08) * CFrame.new(r * .66, 0, 0), V(r * .8, r * .14, r * .4), pet, { n = "Petal" }) end
		ell(m, cf * CFrame.new(0, r * .08, 0), V(r * .7, r * .36, r * .7), "yellow", { n = "Eye" })
	end
	local pets, cnt = { C.white, rgb(255, 170, 210), C.white, rgb(176, 160, 255), rgb(255, 120, 110) }, 0
	for i = 1, 400 do
		local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(120, 440)
		local x, z = math.cos(a) * d, math.sin(a) * d
		if cnt < 24 and free(x, z, 14) then cnt += 1 daisy(x, z, rng:NextNumber(18, 44), rng:NextNumber(7, 13), pets[cnt % 5 + 1]) end
	end
	done()
	m, done = group("Pebbles") cnt = 0
	for i = 1, 400 do
		local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(95, 455)
		local x, z = math.cos(a) * d, math.sin(a) * d
		if cnt < 34 and free(x, z, 4) then cnt += 1 local s = rng:NextNumber(3, 10) ball(m, V(x, K.tg(x, z) + s * .15, z), s, ({ rgb(170, 176, 190), rgb(146, 152, 170), rgb(196, 200, 210) })[cnt % 3 + 1], { n = "Pebble" }) end
	end
	done()
	m, done = group("GardenHose")
	do
		local h1, h2 = rgb(46, 168, 104), rgb(255, 214, 74)
		local path = { { 452, 60 }, { 430, 62 }, { 414, 78, 16 }, { 398, 98, 4 }, { 158, 104, 4 }, { 142, 96, 14 }, { 132, 60, 4 }, { 150, 20, 4 } }
		local pts = {}
		for _, q in ipairs({ { 470, 40, 90 }, { 452, 10, 96 }, { 430, 6, 86 }, { 420, 9, 60 }, { 424, 7, 20 }, { 430, 24, -20 }, { 420, 7, -70 }, { 410, 9, -130 }, { 370, 24, -190 }, { 320, 8, -230 }, { 250, 8, -262 }, { 190, 22, -276 }, { 160, 8, -310 }, { 172, 8, -350 } }) do pts[#pts + 1] = V(q[1], q[2], q[3]) end
		for i, p in ipairs(pts) do local g = K.height(p.X, p.Z) if p.Y < 12 then pts[i] = V(p.X, g + 5, p.Z) else pts[i] = V(p.X, g + p.Y, p.Z) end end
		tube(m, spline(pts, 5), 5, 5, h1, { n = "Hose" }, rgb(56, 184, 116))
		local e, d = pts[#pts], (pts[#pts] - pts[#pts - 1]).Unit
		rod(m, e, e + d * 16, 7, h2, { n = "Nozzle" }) rod(m, e + d * 16, e + d * 26, 4.6, rgb(240, 180, 50), { n = "Nozzle" })
	end
	done()
	m, done = group("Trowel")
	do
		local cf = CFrame.new(-168, K.tg(-168, -218) - 6, -218) * CFrame.Angles(.16, .6, -.14)
		local steel, steel2 = rgb(204, 214, 228), rgb(170, 184, 204)
		P(m, cf * CFrame.new(0, 26, 0), V(26, 40, 3), steel) for s = -1, 1, 2 do P(m, cf * CFrame.new(6.5 * s, 0, 0) * CFrame.Angles(math.pi, s * math.pi / 2, 0), V(3, 14, 13), steel, { s = "Wedge" }) end
		P(m, cf * CFrame.new(0, 26, 0), V(5, 40, 5), steel2)
		local function w(y) return (cf * CFrame.new(0, y, 0)).Position end
		rod(m, w(44), w(66), 2.6, steel2) rod(m, w(64), w(100), 6.4, "red") ball(m, w(100), 6.4, "red") rod(m, w(63), w(68), 7.4, rgb(255, 214, 74)) rod(m, w(80), w(83), 6.9, rgb(200, 50, 52)) rod(m, w(88), w(91), 6.9, rgb(200, 50, 52))
	end
	done()
	m, done = group("Gnome")
	do
		local x, z = 176, -216
		local cf = CFrame.lookAt(V(x, K.tg(x, z), z), V(40, K.tg(x, z), 0))
		local blue, blue2, skin, red = rgb(74, 132, 232), rgb(56, 108, 206), rgb(255, 204, 168), rgb(234, 66, 62)
		local function E(x1, y1, z1, a, b, c, col, r) return ell(m, cf * CFrame.new(x1, y1, z1) * (r or CFrame.identity), V(a, b, c), col, { n = "Gnome" }) end
		for s = -1, 1, 2 do E(9 * s, 4, -5, 14, 11, 22, "bark") E(8.4 * s, 12, 0, 13, 20, 14, blue2) E(19 * s, 30, -4, 11, 26, 12, blue, CFrame.Angles(-.3, 0, .35 * s)) ball(m, (cf * CFrame.new(20.6 * s, 18, -11)).Position, 5, "white") end
		E(0, 30, 0, 40, 40, 34, blue) disc(m, (cf * CFrame.new(0, 25, 0)).Position, 19.6, 4.6, "bark2") P(m, cf * CFrame.new(0, 22.8, -18.6), V(8, 7, 3), rgb(255, 208, 66))
		E(0, 50, 0, 25, 24, 24, skin) E(0, 42, -8, 24, 30, 16, "white") E(-7, 47, -9, 13, 11, 10, "white") E(7, 47, -9, 13, 11, 10, "white") ball(m, (cf * CFrame.new(0, 51, -13)).Position, 3.8, rgb(255, 160, 130))
		for s = -1, 1, 2 do E(5.4 * s, 55, -10.4, 3, 4.6, 2.4, "ink") E(5 * s, 56, -11.4, 1.2, 1.6, 1, "white") E(5.6 * s, 59.4, -10, 7, 2, 3, "white") end
		local prev = 14
		for i = 0, 8 do local r = 14.4 * (1 - i / 9) + .8 P(m, cf * CFrame.new(math.sin(i * .16) * i * .5, 61 + i * 4.6, i * .35) * CFrame.Angles(0, 0, math.pi / 2), V(5, r * 2, r * 2), i % 2 == 0 and red or rgb(222, 56, 56), { s = "Cyl", n = "Hat" }) end
		P(m, cf * CFrame.new(0, 26, 0), V(30, 50, 26), blue, { t = 1, ns = true })
	end
	done()
	m, done = group("Snail")
	do
		local x, z = 150, 118 -- by the sand ramp
		x, z = 128, 134
		if not free(x, z, 0) then x, z = 158, 60 end
		local cf = CFrame.lookAt(V(x, K.tg(x, z), z), V(90, K.tg(x, z), -20))
		local g, g2 = rgb(166, 214, 96), rgb(146, 194, 80)
		ell(m, cf * CFrame.new(0, 3.4, 2), V(13, 8, 38), g) ell(m, cf * CFrame.new(0, 10, -15) * CFrame.Angles(.3, 0, 0), V(10, 19, 10), g) ball(m, (cf * CFrame.new(0, 18, -18)).Position, 5.6, g)
		for s = -1, 1, 2 do rod(m, (cf * CFrame.new(2 * s, 21, -18)).Position, (cf * CFrame.new(4 * s, 29, -20)).Position, .8, g2) ball(m, (cf * CFrame.new(4 * s, 30, -20)).Position, 2.2, "white") ball(m, (cf * CFrame.new(4 * s, 30, -21.4)).Position, 1.2, "ink") end
		for i = 0, 4 do local r = 13 - i * 2.6 for s = -1, 1, 2 do P(m, cf * CFrame.new(s * (3 + i * 1.5), 16 + i * .6, 4 - i * .4) , V(6, r * 2, r * 2), ({ rgb(255, 146, 66), rgb(255, 112, 148), rgb(255, 178, 84), rgb(255, 132, 160), rgb(255, 206, 110) })[i + 1], { s = "Cyl", n = "Shell" }) end end
	end
	done()
	m, done = group("Ladybugs")
	for i, q in ipairs({ { -118, -92, 1.2, .8 }, { 128, -122, 1, 2.6 }, { -150, 96, .9, 4 }, { 420, 160, 1.6, 1 } }) do
		local x, z, s = q[1], q[2], q[3]
		local cf = CFrame.new(x, K.tg(x, z), z) * CFrame.Angles(0, q[4], 0)
		ell(m, cf * CFrame.new(0, 4 * s, 0), V(15 * s, 13 * s, 18 * s), "red") ball(m, (cf * CFrame.new(0, 4 * s, -9 * s)).Position, 4.4 * s, "ink") ell(m, cf * CFrame.new(0, 4.1 * s, 0), V(1 * s, 13.4 * s, 18.4 * s), "ink", { nc = true })
		for k, o in ipairs({ { 4, 8.6, -3 }, { -4, 8.6, -3 }, { 5.2, 7, 3 }, { -5.2, 7, 3 } }) do ell(m, cf * CFrame.new(o[1] * s, o[2] * s, o[3] * s), V(4 * s, 3 * s, 4 * s), "ink") end
		for e = -1, 1, 2 do ball(m, (cf * CFrame.new(2 * e * s, 5.4 * s, -12.6 * s)).Position, 1.3 * s, "white") end
		P(m, cf * CFrame.new(0, 3 * s, 0), V(10 * s, 10 * s, 13 * s), "red", { t = 1, ns = true })
	end
	done()

	------------------------------------------------------------ THE YARD AROUND IT
	local NF = 88
	for part = 0, 3 do
		m, done = group("YardFence" .. part)
		for i = part * NF / 4, (part + 1) * NF / 4 - 1 do
			local a = i / NF * 6.283
			local x, z = math.cos(a) * 474, math.sin(a) * 474
			local cf = CFrame.lookAt(V(x, 0, z), V(0, 0, 0))
			local h = 104 + rng:NextNumber(0, 12)
			local col = ({ rgb(255, 244, 226), rgb(246, 232, 210), rgb(250, 238, 218) })[i % 3 + 1]
			P(m, cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, rng:NextNumber(-.012, .012)), V(28, h, 5), col, { n = "Picket" })
			for s = -1, 1, 2 do P(m, cf * CFrame.new(7 * s, h + 7, 0) * CFrame.Angles(0, -s * math.pi / 2, 0), V(5, 14, 14), col, { s = "Wedge", n = "PicketTip" }) end
			if i % 2 == 0 then for _, ry in ipairs({ 32, 82 }) do P(m, CFrame.lookAt(V(math.cos(a + .036) * 479, ry, math.sin(a + .036) * 479), V(0, ry, 0)), V(70, 10, 5), rgb(226, 208, 182), { n = "Rail" }) end end
		end
		done()
	end
	m, done = group("YardHedges")
	for i = 1, 34 do
		local a = i / 34 * 6.283
		local d = 580 + (i % 3) * 34
		local x, z = math.cos(a) * d, math.sin(a) * d
		if not (math.abs(x) < 210 and z < 0) then
			local r = rng:NextNumber(52, 84)
			ball(m, V(x, 60 + (i % 2) * 34, z), r, ({ rgb(72, 158, 74), rgb(88, 178, 82), rgb(58, 140, 70) })[i % 3 + 1], { nc = true, n = "Hedge" })
			ball(m, V(x * 1.02 + 40, 40, z * 1.02 - 30), r * .8, rgb(64, 148, 72), { nc = true, n = "Hedge" })
		end
	end
	disc(m, V(0, -3, 0), 900, 6, "lawnA", { n = "FarLawn" })
	done()
	m, done = group("GiantHouse")
	do
		local z = -690
		local wall, wall2, roof, roof2, trim = rgb(255, 236, 204), rgb(244, 220, 184), rgb(232, 88, 74), rgb(210, 72, 64), rgb(255, 252, 244)
		P(m, CFrame.new(0, 90, z), V(340, 190, 160), wall) P(m, CFrame.new(0, 10, z), V(350, 34, 170), rgb(176, 168, 176))
		for s = -1, 1, 2 do
			P(m, CFrame.new(0, 238, z + 45 * s) * CFrame.Angles(0, s > 0 and math.pi or 0, 0), V(376, 108, 100), s > 0 and roof or roof2, { s = "Wedge" })
			for f = 0, 1 do
				local wx, wy2 = 98 * s, 66 + f * 74
				P(m, CFrame.new(wx, wy2, z + 80), V(62, 50, 6), trim) P(m, CFrame.new(wx, wy2, z + 82), V(52, 40, 5), rgb(120, 200, 246)) P(m, CFrame.new(wx, wy2, z + 84), V(4, 42, 5), trim) P(m, CFrame.new(wx, wy2, z + 84), V(54, 4, 5), trim)
				for q = -1, 1, 2 do P(m, CFrame.new(wx + 42 * q, wy2, z + 81), V(20, 52, 5), rgb(76, 148, 224)) end
				P(m, CFrame.new(wx, wy2 - 30, z + 88), V(66, 12, 16), "terra") for k = -2, 2 do ball(m, V(wx + k * 13, wy2 - 20, z + 90), 8, k % 2 == 0 and "pink" or "yellow") end
			end
		end
		P(m, CFrame.new(0, 56, z + 81), V(66, 100, 6), trim) P(m, CFrame.new(0, 54, z + 83), V(54, 92, 6), rgb(128, 82, 54)) ball(m, V(18, 52, z + 88), 4, "yellow") P(m, CFrame.new(0, 140, z + 82), V(46, 40, 5), trim) P(m, CFrame.new(0, 140, z + 84), V(38, 32, 5), rgb(255, 226, 140))
		P(m, CFrame.new(110, 290, z - 10), V(36, 90, 36), rgb(196, 104, 84)) P(m, CFrame.new(110, 338, z - 10), V(44, 12, 44), rgb(166, 84, 70))
		for i = 0, 3 do ball(m, V(114 + i * 14, 366 + i * 26, z - 14), 14 + i * 7, "white", { t = .12 + i * .1, ns = true }) end
	end
	done()
end
