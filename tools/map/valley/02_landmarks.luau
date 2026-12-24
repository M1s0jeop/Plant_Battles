-- Hand-placed landmarks: garden gate and cottage, farmyard arena, windmill, bridge, boss arenas, marsh hut, dock, lighthouse, island ruin.
return function(K)
	local V = Vector3.new
	local P, disc, rod, ball, ell, cone, shard = K.P, K.disc, K.rod, K.ball, K.ell, K.cone, K.shard
	local rgb, A, tg = Color3.fromRGB, CFrame.Angles, K.tg
	local wg = workspace.Map.WorldGeometry
	local rng = Random.new(11)
	local function group(name) local old = wg:FindFirstChild(name) if old then old:Destroy() end local m = Instance.new("Model") m.Name = name return m, function() m.Parent = wg task.wait() return m end end
	local function at(x, z, yaw, dy) return CFrame.new(x, tg(x, z) + (dy or 0), z) * A(0, math.rad(yaw or 0), 0) end
	K.group, K.at = group, at

	local function sign(parent, cf, w, h, title, sub, col, both)
		P(parent, cf, V(w, h, .5), "bark2", { n = "SignBack" })
		local b = P(parent, cf, V(w - .5, h - .5, .7), "cream", { n = "SignFace" })
		for _, face in ipairs(both and { Enum.NormalId.Front, Enum.NormalId.Back } or { Enum.NormalId.Front }) do
			local g = Instance.new("SurfaceGui") g.Face = face g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.PixelsPerStud = 60 g.LightInfluence = .3 g.MaxDistance = 220
			local function text(t, size, pos, c, stroke)
				local l = Instance.new("TextLabel") l.BackgroundTransparency = 1 l.Size = size l.Position = pos l.Font = Enum.Font.FredokaOne l.TextScaled = true l.Text = t l.TextColor3 = c
				if stroke then local st = Instance.new("UIStroke") st.Color = rgb(26, 24, 38) st.Thickness = 4 st.LineJoinMode = Enum.LineJoinMode.Round st.Parent = l end
				l.Parent = g
			end
			text(title, UDim2.fromScale(.94, sub and .56 or .84), UDim2.fromScale(.03, .06), col, true)
			if sub then text(sub, UDim2.fromScale(.9, .3), UDim2.fromScale(.05, .64), rgb(74, 50, 38)) end
			g.Parent = b
		end
	end
	local function house(m, cf, w, d, h, wall, roof, o) -- door on -Z
		o = o or {}
		P(m, cf * CFrame.new(0, .5, 0), V(w + 1.4, 3, d + 1.4), "stone2")
		P(m, cf * CFrame.new(0, h / 2 + 1, 0), V(w, h, d), wall, { n = "Wall" })
		local rise = w * .42
		for s = -1, 1, 2 do
			P(m, cf * CFrame.new(s * w / 4, h + 1 + rise / 2, d / 2 - .5) * A(0, s > 0 and -math.pi / 2 or math.pi / 2, 0), V(1, rise, w / 2), wall, { s = "Wedge" })
			P(m, cf * CFrame.new(s * w / 4, h + 1 + rise / 2, -d / 2 + .5) * A(0, s > 0 and -math.pi / 2 or math.pi / 2, 0), V(1, rise, w / 2), wall, { s = "Wedge" })
			local len = math.sqrt((w / 2) ^ 2 + rise ^ 2) + 2.4
			P(m, cf * CFrame.new(s * (w / 4 + .55), h + 1.2 + rise / 2, 0) * A(0, 0, -s * math.atan2(rise, w / 2)), V(len, 1, d + 3), roof, { n = "Roof" })
			P(m, cf * CFrame.new(s * w * .28, h * .52 + 1, -d / 2 - .1), V(3.6, 3.6, .5), "white") P(m, cf * CFrame.new(s * w * .28, h * .52 + 1, -d / 2 - .2), V(2.8, 2.8, .5), rgb(142, 214, 246))
			P(m, cf * CFrame.new(s * w * .28, h * .52 - 1.2, -d / 2 - .8), V(4, 1, 1.4), "bark") for k = -1, 1 do ball(m, (cf * CFrame.new(s * w * .28 + k * 1.2, h * .52 - .4, -d / 2 - .8)).Position, .65, k == 0 and "yellow" or "pink", { nc = true }) end
		end
		P(m, cf * CFrame.new(0, 4.6, -d / 2 - .1), V(4.6, 7.4, .6), "white") P(m, cf * CFrame.new(0, 4.4, -d / 2 - .25), V(3.6, 6.6, .6), o.door or "bark") ball(m, (cf * CFrame.new(1.2, 4.2, -d / 2 - .7)).Position, .25, "yellow", { nc = true })
		P(m, cf * CFrame.new(0, 1, -d / 2 - 1.8), V(5, 1.6, 2.6), "stone")
		P(m, cf * CFrame.new(w * .26, h + 1 + rise * .8, d * .2), V(2.6, rise * 1.1, 2.6), "stone2") P(m, cf * CFrame.new(w * .26, h + 1 + rise * 1.36, d * .2), V(3.2, .8, 3.2), "stone")
	end
	local function hay(m, cf, s) s = s or 1 P(m, cf * CFrame.new(0, 1.7 * s, 0), V(5.4, 3.4, 3.4) * s, "wheat", { n = "Hay" }) for k = -1, 1, 2 do P(m, cf * CFrame.new(k * 1.4 * s, 1.7 * s, 0), V(.4, 3.5, 3.5) * s, rgb(206, 150, 70), { nc = true }) end end
	local function roll(m, cf) P(m, cf * CFrame.new(0, 2.6, 0), V(5, 5.2, 5.2), "wheat", { s = "Cyl", n = "Hay" }) P(m, cf * CFrame.new(0, 2.6, 0), V(5.1, 3, 3), rgb(218, 170, 74), { s = "Cyl", nc = true }) end
	local function fence(m, a, b, col) -- two posts and rails following the ground
		local n = math.max(1, math.floor((b - a).Magnitude / 7 + .5))
		local last
		for i = 0, n do
			local q = a:Lerp(b, i / n) q = V(q.X, tg(q.X, q.Z), q.Z)
			P(m, CFrame.new(q + V(0, 1.7, 0)), V(.9, 4.4, .9), col or "bark", { n = "Post" })
			if last then for _, y in ipairs({ 1.5, 3 }) do local c = (last + q) / 2 + V(0, y, 0) P(m, CFrame.lookAt(c, q + V(0, y, 0)), V(.4, .7, (q - last).Magnitude), col or "wood2", { n = "Rail" }) end end
			last = q
		end
	end
	K.fence = fence
	local function barrel(m, cf) P(m, cf * CFrame.new(0, 1.7, 0) * A(0, 0, math.pi / 2), V(3.4, 2.8, 2.8), "wood2", { s = "Cyl" }) for _, y in ipairs({ .8, 2.6 }) do P(m, cf * CFrame.new(0, y, 0) * A(0, 0, math.pi / 2), V(.4, 3, 3), "stone2", { s = "Cyl", nc = true }) end end
	local function crate(m, cf, s) P(m, cf * CFrame.new(0, s / 2, 0), V(s, s, s), "wood") for k = -1, 1, 2 do P(m, cf * CFrame.new(0, s / 2 + k * s * .4, 0), V(s + .3, s * .16, s + .3), "wood2") end end

	-------------------------------------------------------------- gardens
	local GY = K.Garden.y
	local m, done = group("GardenPlaza")
	disc(m, V(0, GY + .2, 170), 21, 1, "stone2", { n = "Plaza" }) disc(m, V(0, GY + .32, 170), 19.6, 1, "cream", { n = "Plaza" }) disc(m, V(0, GY + .4, 170), 9, 1, rgb(244, 212, 160), { n = "Plaza" })
	for i = 0, 26 do local z = 194 + i * 5.6 if math.abs(z - 268) > 13 then P(m, CFrame.new(rng:NextNumber(-.8, .8), GY - .2, z) * A(0, rng:NextNumber(-.2, .2), 0), V(rng:NextNumber(7, 9), 1, 4.6), i % 3 == 0 and rgb(236, 212, 172) or "cream", { n = "PathStone" }) end end
	done()
	m, done = group("Fountain")
	disc(m, V(0, GY + 2, 268), 9, 2.4, "stone2") disc(m, V(0, GY + 2.2, 268), 8, 2, "water", { ns = true }) disc(m, V(0, GY + 6, 268), 1.3, 6, "stone") disc(m, V(0, GY + 6.6, 268), 4, 1, "stone") disc(m, V(0, GY + 6.8, 268), 3.3, 1, "water", { ns = true }) ball(m, V(0, GY + 7.6, 268), 1.2, "stone")
	done()
	m, done = group("GardenPickets")
	local G = K.Garden
	local pts = {}
	do
		local hx, hz, r = G.hx - 5, G.hz - 5, G.r - 5
		local ix, iz = hx - r, hz - r
		local function arc(cx, cz, a0) for k = 0, 13 do local a = a0 + k / 14 * math.pi / 2 pts[#pts + 1] = V(cx + math.cos(a) * r, GY, cz + math.sin(a) * r) end end
		local function line(ax, az, bx, bz) local n = math.ceil(math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2) / 4.4) for k = 0, n - 1 do pts[#pts + 1] = V(ax + (bx - ax) * k / n, GY, az + (bz - az) * k / n) end end
		arc(ix, G.z + iz, 0) line(ix, G.z + hz, -ix, G.z + hz) arc(-ix, G.z + iz, math.pi / 2) line(-hx, G.z + iz, -hx, G.z - iz) arc(-ix, G.z - iz, math.pi) line(-ix, G.z - hz, ix, G.z - hz) arc(ix, G.z - iz, -math.pi / 2) line(hx, G.z - iz, hx, G.z + iz)
	end
	for i = 1, #pts do
		local a, b = pts[i], pts[i % #pts + 1]
		local mid = (a + b) / 2
		local open = math.abs(mid.X) < 15 and mid.Z < 200 or math.abs(mid.Z - 250) < 13 or math.abs(mid.X) < 9 and mid.Z > 300
		if not open then
			local cf = CFrame.lookAt(mid, b) * A(0, math.pi / 2, 0)
			P(m, cf * CFrame.new(0, 1.9, 0), V(1.5, 3.8, .5), "white", { n = "Picket" }) P(m, cf * CFrame.new(0, 3.8, 0) * A(0, 0, math.pi / 4), V(1.06, 1.06, .48), "white", { n = "PicketTip" })
			P(m, cf * CFrame.new(0, 2.4, .4), V((b - a).Magnitude * 1.04, .6, .35), rgb(238, 224, 202), { n = "Rail" })
		end
	end
	done()
	m, done = group("GardenGate")
	for s = -1, 1, 2 do
		P(m, CFrame.new(14 * s, GY + 7, 145), V(2, 15, 2), "bark", { n = "Post" }) P(m, CFrame.new(14 * s, GY + .8, 145), V(3.4, 2.6, 3.4), "stone")
		rod(m, V(14 * s, GY + 9.5, 145), V(9.5 * s, GY + 13.8, 145), .6, "bark")
		for k = 0, 5 do ball(m, V(14 * s + math.sin(k * 2) * 1.2, GY + 2.4 + k * 2, 144.4 + math.cos(k * 3) * .9), 1.05, k % 3 == 0 and "pink" or "leaf", { nc = true }) end
	end
	P(m, CFrame.new(0, GY + 14.4, 145), V(33, 1.8, 2.2), "bark") sign(m, CFrame.new(0, GY + 11, 145), 17, 4.6, "GARDENS", "Safe zone: no fighting", rgb(140, 232, 104), true)
	done()
	m, done = group("Cottage") house(m, CFrame.new(-2, GY, 346) , 24, 17, 10, "cream", rgb(224, 96, 84), { door = rgb(88, 150, 210) }) done()

	-------------------------------------------------------------- farmyard fight zone
	local FX, FZ, FY = K.Farm.x, K.Farm.z, K.Farm.y
	m, done = group("Barn") -- open at both ends so you can fight through it
	do
		local cf = CFrame.new(FX + 48, FY, FZ - 26) * A(0, math.rad(62), 0)
		local red, w, d, h = rgb(206, 70, 62), 30, 38, 14
		for s = -1, 1, 2 do
			P(m, cf * CFrame.new(s * w / 2, h / 2 - .5, 0), V(1.4, h + 1, d), red, { n = "Wall" })
			for k = -1, 1 do P(m, cf * CFrame.new(s * (w / 2 + .5), h / 2, k * d / 2.1), V(1.2, h, 1.6), "white") end
			for e = -1, 1, 2 do
				P(m, cf * CFrame.new(s * (w / 2 - 4), h / 2 - .5, e * d / 2), V(8, h + 1, 1.4), red, { n = "Wall" })
				P(m, cf * CFrame.new(s * w / 4, h + 5, e * d / 2) * A(0, s > 0 and -math.pi / 2 or math.pi / 2, 0), V(1.4, 10, w / 2), red, { s = "Wedge" })
				P(m, cf * CFrame.new(s * 7.6, h / 2 - .5, e * (d / 2 + .5)), V(1.4, h + 1, 1), "white")
			end
			P(m, cf * CFrame.new(s * (w / 4 + .7), h + 5.4, 0) * A(0, 0, -s * math.atan2(10, w / 2)), V(20.6, 1.2, d + 5), rgb(96, 84, 98), { n = "Roof" })
			rod(m, (cf * CFrame.new(s * 6, 0, 0)).Position, (cf * CFrame.new(s * 6, h, 0)).Position, .8, "bark")
		end
		for e = -1, 1, 2 do P(m, cf * CFrame.new(0, h, e * (d / 2 + .5)), V(16.6, 1.4, 1), "white") disc(m, (cf * CFrame.new(0, h + 4.4, e * d / 2)).Position, .1, .1, "white") P(m, cf * CFrame.new(0, h + 4.4, e * d / 2) , V(4.4, 4.4, 1.8), "white") P(m, cf * CFrame.new(0, h + 4.4, e * d / 2), V(3.4, 3.4, 2), "ink") end
		P(m, cf * CFrame.new(-10, 9, 6), V(9, .8, 24), "wood", { n = "Loft" }) for i = 0, 6 do P(m, cf * CFrame.new(-10 + 0, i * 1.35 + .5, -14.6 + i * 1.3), V(5, .7, 1.6), "wood2", { n = "Stair" }) end
		hay(m, cf * CFrame.new(-10, 9.4, 13)) hay(m, cf * CFrame.new(10, 0, 12) * A(0, .4, 0)) hay(m, cf * CFrame.new(10.5, 3.4, 12)) hay(m, cf * CFrame.new(11, 0, -10) * A(0, 1.4, 0))
	end
	done()
	m, done = group("Farmyard")
	for _, q in ipairs({ { -22, 16, 20 }, { -26, 10, 80 }, { 14, 34, 50 }, { 20, -30, 120 }, { -8, -38, 10 }, { 4, 50, 0 } }) do hay(m, CFrame.new(FX + q[1], FY, FZ + q[2]) * A(0, math.rad(q[3]), 0)) end
	hay(m, CFrame.new(FX - 24, FY + 3.4, FZ + 13) * A(0, .7, 0)) hay(m, CFrame.new(FX + 14, FY + 3.4, FZ + 34) * A(0, 1.2, 0))
	for _, q in ipairs({ { 30, 14, 30 }, { -38, -14, 100 }, { -16, 44, 60 }, { 34, 40, 10 } }) do roll(m, CFrame.new(FX + q[1], FY, FZ + q[2]) * A(0, math.rad(q[3]), 0)) end
	for _, q in ipairs({ { 8, -22 }, { 11, -21 }, { 9.6, -18.6 }, { -40, 24 }, { -37, 26 } }) do barrel(m, CFrame.new(FX + q[1], FY, FZ + q[2])) end
	crate(m, CFrame.new(FX - 14, FY, FZ - 20) * A(0, .3, 0), 4) crate(m, CFrame.new(FX - 18, FY, FZ - 22) * A(0, .9, 0), 3.2) crate(m, CFrame.new(FX - 14, FY + 4, FZ - 20) * A(0, .7, 0), 2.8)
	do -- cart
		local cf = CFrame.new(FX - 40, FY, FZ + 2) * A(0, .5, 0)
		P(m, cf * CFrame.new(0, 3.2, 0), V(6, .8, 10), "wood") for s = -1, 1, 2 do P(m, cf * CFrame.new(s * 3, 4.4, 0), V(.6, 2.4, 10), "wood2") P(m, cf * CFrame.new(s * 3.8, 2.4, 2), V(.7, 4.8, 4.8), "bark", { s = "Cyl" }) P(m, cf * CFrame.new(s * 3.9, 2.4, 2), V(.8, 1.4, 1.4), "yellow", { s = "Cyl" }) rod(m, (cf * CFrame.new(s * 2, 3, -5)).Position, (cf * CFrame.new(s * 1.6, .6, -11)).Position, .35, "bark") end
		for k = 0, 6 do ball(m, (cf * CFrame.new((k % 3 - 1) * 1.7, 4.4 + (k > 4 and 1 or 0), -3 + k * 1)).Position, 1.3, k % 2 == 0 and rgb(255, 146, 50) or rgb(244, 124, 42)) end
	end
	do -- silo
		local x, z = FX + 58, FZ + 14 local y = tg(x, z)
		disc(m, V(x, y + 26, z), 7.6, 28, "stone") for k = 0, 3 do disc(m, V(x, y + 5 + k * 6.4, z), 7.9, .8, "stone2") end ell(m, V(x, y + 26, z), V(15.6, 11, 15.6), rgb(206, 70, 62))
	end
	do -- scarecrow by the wheat
		local x, z = 196, 70 local y = tg(x, z)
		rod(m, V(x, y, z), V(x, y + 8, z), .35, "bark") rod(m, V(x - 3.6, y + 6, z), V(x + 3.6, y + 6, z), .3, "bark") P(m, CFrame.new(x, y + 5.2, z), V(3, 3.4, 1.4), "blue") ball(m, V(x, y + 8.4, z), 1.3, "wheat") cone(m, V(x, y + 9.2, z), 4.4, 2.6, "bark2") disc(m, V(x, y + 9.4, z), 2.4, .3, "bark2")
	end
	for _, l in ipairs({ { 40, -34, 78, -62 }, { 26, -8, 38, -32 }, { 60, 86, 104, 92 }, { 166, 70, 222, 70 }, { 226, 74, 226, 120 }, { 166, 122, 222, 122 }, { 164, 34, 176, 12 } }) do fence(m, V(l[1], 0, l[2]), V(l[3], 0, l[4])) end
	for i = 0, 9 do for k = 0, 6 do local x, z = 170 + i * 5.8 + (k % 2) * 2.6, 78 + k * 6.4 if K.pathAt(x, z) > 9 then local y = tg(x, z) for q = -1, 1, 2 do P(m, CFrame.new(x + q * .8, y + 1.7, z) * A(q * .12, i + k, q * .1), V(.5, 4, .5), "wheat", { nc = true, ns = true }) end ell(m, V(x, y + 4.2, z), V(2.6, 2, 2.4), rgb(252, 214, 104), { nc = true, ns = true }) end end end
	sign(m, CFrame.lookAt(V(60, tg(60, 60) + 5, 60), V(46, tg(60, 60) + 5, 78)), 10, 3.6, "OLD FARMYARD", "Fighting allowed here!", rgb(255, 128, 112), true) for q = -1, 1, 2 do rod(m, V(60 + 4.2 * q, tg(60, 60) - 1, 60 + 3.3 * q), V(60 + 4.2 * q, tg(60, 60) + 7, 60 + 3.3 * q), .4, "bark") end
	done()
	m, done = group("Windmill")
	do
		local x, z = 40, -8 local y = tg(x, z) - 1
		for i = 0, 5 do disc(m, V(x, y + 6 * (i + 1), z), 8.4 - i * .7, 6.05, i % 2 == 0 and "cream" or "white") end
		disc(m, V(x, y + 14, z), 9.4, 1, "wood2") cone(m, V(x, y + 36, z), 13, 9, rgb(224, 96, 84)) P(m, CFrame.new(x + 6, y + 5, z + 6) * A(0, math.rad(45), 0), V(4.4, 8, 3), "bark")
		for _, q in ipairs({ 20, 28 }) do P(m, CFrame.new(x, y + q, z) * A(0, math.rad(45), 0) * CFrame.new(0, 0, 6.4), V(2.6, 3, 1.6), rgb(142, 214, 246)) end
		done()
		local b = Instance.new("Model") b.Name = "WindmillBlades"
		local hub = CFrame.new(x, y + 31, z) * A(0, math.rad(45), 0) * CFrame.new(0, 0, 8)
		b.PrimaryPart = P(b, hub * A(0, math.pi / 2, 0), V(4, 2.4, 2.4), "bark", { s = "Cyl", nc = true })
		for k = 0, 3 do local c = hub * CFrame.new(0, 0, 1) * A(0, 0, k * math.pi / 2) P(b, c * CFrame.new(0, 10, 0), V(.8, 19, .6), "bark", { nc = true }) P(b, c * CFrame.new(1.8, 11.4, 0), V(3.4, 15, .3), "white", { nc = true }) for q = 0, 3 do P(b, c * CFrame.new(1.8, 5.4 + q * 4, .1), V(3.6, .4, .4), "wood2", { nc = true }) end end
		b.ModelStreamingMode = Enum.ModelStreamingMode.Atomic b.Parent = wg
	end

	-------------------------------------------------------------- bridge
	m, done = group("Bridge")
	do
		local a, b = V(-39, 0, 66), V(-83, 0, 33)
		a = V(a.X, tg(a.X, a.Z), a.Z) b = V(b.X, tg(b.X, b.Z), b.Z)
		local n, prev = 15, nil
		for i = 0, n do
			local t = i / n local q = a:Lerp(b, t) + V(0, math.sin(t * math.pi) * 3.6 + .1, 0)
			if prev then
				local cf = CFrame.lookAt((prev + q) / 2, q)
				P(m, cf, V(13, .9, (q - prev).Magnitude + .3), i % 2 == 0 and "wood" or "wood2", { n = "Plank" })
				for s = -1, 1, 2 do P(m, cf * CFrame.new(s * 6.2, 3.6, 0), V(.7, .7, (q - prev).Magnitude + .3), "bark", { n = "Rail" }) if i % 3 == 1 then P(m, cf * CFrame.new(s * 6.2, 1.4, 0), V(1, 5.4, 1), "bark", { n = "Post" }) end end
			end
			prev = q
		end
	end
	done()

	-------------------------------------------------------------- Frostpeak arena
	m, done = group("FrostArena")
	do
		local x, y, z = K.Peak.x, K.Peak.y, K.Peak.z
		disc(m, V(x, y + .3, z), 33, 1, rgb(176, 222, 250), { n = "IceRing" }) disc(m, V(x, y + .4, z), 30, 1, rgb(206, 238, 255), { n = "Ice" })
		for i = 0, 7 do
			local a = i / 8 * 6.283 + .5
			if math.cos(a - math.rad(125)) < .8 or true then
				local px, pz = x + math.cos(a) * 41, z + math.sin(a) * 41
				if K.pathAt(px, pz) > 11 then P(m, CFrame.new(px, tg(px, pz) + 6, pz) * A(rng:NextNumber(-.06, .06), -a, rng:NextNumber(-.06, .06)), V(4, 14 + i % 3 * 2, 7), "stone", { n = "Stone" }) P(m, CFrame.new(px, tg(px, pz) + 13.6 + i % 3, pz) * A(0, -a, 0), V(4.8, 1.8, 7.8), "white", { n = "SnowCap" }) end
			end
		end
		for i = 0, 6 do local a = i / 7 * 6.283 + .2 local px, pz = x + math.cos(a) * 52, z + math.sin(a) * 52 if K.pathAt(px, pz) > 12 then for q = -1, 1 do shard(m, V(px + q * 3, tg(px, pz) - 1, pz + q * 2), 3 - math.abs(q), 13 - math.abs(q) * 5, q * .25, a, rgb(150, 214, 255), rgb(232, 248, 255)) end end end
	end
	done()
	m, done = group("FrostCabin")
	do local cf = at(120, -214, 150, -.5) end
	house(m, at(206, -214, 60, 0), 17, 13, 8, "wood", "white", { door = rgb(214, 84, 76) })
	do -- snowman, person sized
		local x, z = 186, -206 local y = tg(x, z)
		ball(m, V(x, y + 1.8, z), 2.4, "white") ball(m, V(x, y + 5, z), 1.8, "white") ball(m, V(x, y + 7.6, z), 1.3, "white") for s = -1, 1, 2 do ball(m, V(x + .5 * s, y + 7.9, z + 1.1), .2, "ink", { nc = true }) rod(m, V(x + 1.5 * s, y + 5.4, z), V(x + 3.6 * s, y + 6.8, z), .16, "bark") end
		disc(m, V(x, y + 8.8, z), 1.6, .3, "ink") disc(m, V(x, y + 10.4, z), 1.05, 1.7, "ink") ell(m, CFrame.new(x, y + 7.5, z + 1.7), V(.5, .5, 1.6), rgb(255, 146, 50)) disc(m, V(x, y + 6.6, z), 1.5, .7, "red")
	end
	done()

	-------------------------------------------------------------- Ember Crater arena
	m, done = group("EmberArena")
	do
		local x, z = -146, -408 local y = 15.2
		disc(m, V(x, y + .9, z), 31, 1.6, rgb(70, 58, 72), { n = "Ring" }) disc(m, V(x, y + 1, z), 28.4, 1.6, rgb(122, 66, 62), { n = "Floor" }) disc(m, V(x, y + 1.1, z), 9, 1.6, rgb(70, 58, 72), { n = "Floor" }) disc(m, V(x, y + 1.2, z), 6.4, 1.6, rgb(255, 128, 44), { n = "Core", m = Enum.Material.Neon })
		for i = 0, 7 do
			local a = i / 8 * 6.283 + .39 local px, pz = x + math.cos(a) * 33, z + math.sin(a) * 33 local gy = tg(px, pz)
			P(m, CFrame.new(px, gy + 3.4, pz) * A(0, -a, 0), V(3.4, 8, 3.4), rgb(82, 68, 84), { n = "Pillar" }) disc(m, V(px, gy + 8.6, pz), 2.8, 1.4, rgb(58, 48, 62)) ell(m, V(px, gy + 10.4, pz), V(3.4, 5.4, 3.4), rgb(255, 104, 34), { m = Enum.Material.Neon, ns = true, nc = true, n = "Flame" }) ell(m, V(px, gy + 9.8, pz), V(3.6, 2.8, 3.6), rgb(255, 208, 74), { m = Enum.Material.Neon, ns = true, nc = true, n = "Flame" })
			if i % 2 == 0 then local l = Instance.new("PointLight") l.Color = rgb(255, 140, 60) l.Range = 20 l.Brightness = 1.2 l.Parent = m:GetChildren()[#m:GetChildren()] end
		end
		for _, q in ipairs({ { -98, -396, 7 }, { -192, -352, 6 }, { -200, -402, 7 }, { -122, -446, 7 }, { -164, -450, 5 }, { -112, -348, 6 } }) do
			local gy = tg(q[1], q[2]) disc(m, V(q[1], gy + .5, q[2]), q[3], 1.2, rgb(58, 48, 62), { n = "PoolRim" }) disc(m, V(q[1], gy + .6, q[2]), q[3] - 1.4, 1.2, rgb(255, 118, 36), { m = Enum.Material.Neon, n = "Lava" }) disc(m, V(q[1] + 1, gy + .65, q[2] - 1), q[3] * .45, 1.2, rgb(255, 200, 70), { m = Enum.Material.Neon, n = "Lava" })
		end
		for i = 0, 25 do local a = i / 26 * 6.283 local d = rng:NextNumber(66, 92) local px, pz = K.Crater.x + math.cos(a) * d, K.Crater.z + math.sin(a) * d if K.pathAt(px, pz) > 13 then local s = rng:NextNumber(.6, 1.5) shard(m, V(px, tg(px, pz) - 1.5, pz), 4 * s, 15 * s, rng:NextNumber(-.28, .28), a, i % 2 == 0 and rgb(76, 62, 84) or rgb(94, 76, 98), i % 3 == 0 and rgb(255, 134, 54) or rgb(130, 106, 132)) end end
	end
	done()

	-------------------------------------------------------------- the old great tree in the woods
	m, done = group("GreatTree")
	do
		local x, z = -372, -98 local y = tg(x, z) - 2
		disc(m, V(x, y + 26, z), 6.5, 28, "bark") disc(m, V(x, y + 46, z), 5, 22, "bark") ell(m, V(x, y + 2, z), V(21, 13, 21), "bark")
		for i = 0, 6 do local a = i / 7 * 6.283 local ex, ez = x + math.cos(a) * 19, z + math.sin(a) * 19 rod(m, V(x + math.cos(a) * 4, y + 6, z + math.sin(a) * 4), V(ex, tg(ex, ez) - .4, ez), 1.7, "bark2") end
		for i = 0, 4 do local a = i / 5 * 6.283 + .4 rod(m, V(x, y + 34 + i * 2, z), V(x + math.cos(a) * 20, y + 48 + i * 2, z + math.sin(a) * 20), 1.8, "bark") ell(m, V(x + math.cos(a) * 21, y + 53 + i * 2, z + math.sin(a) * 21), V(30, 19, 30), i % 2 == 0 and "leaf2" or "leaf", { n = "Leaves" }) end
		ell(m, V(x, y + 64, z), V(42, 26, 42), "leaf", { n = "Leaves" }) ell(m, V(x + 4, y + 73, z - 3), V(26, 17, 26), "leaf3", { n = "Leaves" })
		P(m, CFrame.new(x + 4.6, y + 7.4, z + 4.6) * A(0, math.rad(45), 0), V(4.6, 7.4, 2), rgb(74, 48, 40)) ball(m, V(x + 7.4, y + 13.6, z + 4), 1, "yellow", { m = Enum.Material.Neon, nc = true })
	end
	done()

	-------------------------------------------------------------- marsh hut and jetty
	m, done = group("MarshHut")
	do
		local cf = CFrame.new(-262, K.Marsh.water + 4, 306) * A(0, math.rad(-120), 0)
		for sx = -1, 1, 2 do for sz = -1, 1, 2 do rod(m, (cf * CFrame.new(8 * sx, -9, 8 * sz)).Position, (cf * CFrame.new(8 * sx, 0, 8 * sz)).Position, .7, "bark") end end
		P(m, cf, V(20, 1, 20), "wood", { n = "Deck" }) P(m, cf * CFrame.new(0, 4.6, 2.6), V(12, 9, 10), "wood2") P(m, cf * CFrame.new(0, 4, -2.6), V(3.6, 7, .6), "bark2")
		K.pyr(m, cf * CFrame.new(0, 9, 2.6), 17, 9, rgb(122, 168, 96)) ball(m, (cf * CFrame.new(4, 6, -3)).Position, .7, "yellow", { m = Enum.Material.Neon, nc = true })
		for i = 0, 8 do P(m, cf * CFrame.new(0, -.2 - i * .42, -11 - i * 2.3), V(6, .7, 2.1), i % 2 == 0 and "wood" or "wood2", { n = "Plank" }) end
	end
	done()

	-------------------------------------------------------------- shore: dock, lighthouse, umbrellas, boat
	m, done = group("Dock")
	for i = 0, 17 do local x = 372 + i * 2.5 P(m, CFrame.new(x, 11, 130), V(2.4, .8, 13), i % 2 == 0 and "wood" or "wood2", { n = "Plank" }) if i % 4 == 1 then for s = -1, 1, 2 do rod(m, V(x, -8, 130 + 6 * s), V(x, 14, 130 + 6 * s), .8, "bark") end end end
	P(m, CFrame.new(369, 10.3, 130) * A(0, 0, .2), V(6, .8, 13), "wood", { n = "Plank" })
	sign(m, CFrame.lookAt(V(380, 17, 139), V(360, 17, 128)), 13, 4.4, "LOST ISLAND", "Cross with a Grapple, Onion, Banana or Melon", rgb(255, 214, 92), true) rod(m, V(380.3, 9, 139.3), V(380.3, 15, 139.3), .5, "bark")
	done()
	m, done = group("GrapplePosts") -- hop from post to post with Vine Grapple
	for _, q in ipairs({ { 474, 118 }, { 532, 142 } }) do
		local x, z = q[1], q[2]
		for k = 0, 2 do local a = k * 2.1 rod(m, V(x + math.cos(a) * 5, -14, z + math.sin(a) * 5), V(x + math.cos(a) * 5, 11, z + math.sin(a) * 5), 1.2, "bark") end
		disc(m, V(x, 12, z), 9, 1.4, "wood", { n = "Platform" }) disc(m, V(x, 12.1, z), 7.4, 1.4, "wood2", { n = "Platform" }) rod(m, V(x, 11, z), V(x, 27, z), 1, "bark")
		disc(m, V(x, 28.6, z), 3, 1.8, "yellow") for k = 0, 9 do ball(m, V(x + math.sin(k * 1.4) * 1.3, 13 + k * 1.5, z + math.cos(k * 1.4) * 1.3), .8, k % 2 == 0 and "leaf" or "leaf2", { nc = true }) end
		local tgt = P(m, CFrame.new(x, 20, z), V(2.4, 8.4, 8.4), "red", { s = "Cyl", n = "GrappleTarget" }) P(m, CFrame.new(x, 20, z), V(2.6, 5.6, 5.6), "white", { s = "Cyl", n = "GrappleTarget" }) P(m, CFrame.new(x, 20, z), V(2.8, 2.8, 2.8), "red", { s = "Cyl", n = "GrappleTarget" })
	end
	done()
	m, done = group("Lighthouse")
	do
		local x, z = 366, -128 local y = tg(x, z) - 2
		disc(m, V(x, y + 5, z), 13, 9, "stone2") for i = 0, 5 do disc(m, V(x, y + 5 + 8 * (i + 1), z), 8.6 - i * .6, 8.05, i % 2 == 0 and "white" or "red") end
		disc(m, V(x, y + 54.6, z), 8, 1.6, "stone2") disc(m, V(x, y + 60, z), 3.6, 6, rgb(255, 232, 140), { m = Enum.Material.Neon, n = "Lamp" }) for k = 0, 5 do local a = k / 6 * 6.283 rod(m, V(x + math.cos(a) * 5, y + 54, z + math.sin(a) * 5), V(x + math.cos(a) * 5, y + 60.4, z + math.sin(a) * 5), .35, "ink") end
		cone(m, V(x, y + 60, z), 14, 7, "red") ball(m, V(x, y + 67.4, z), .9, "yellow") P(m, CFrame.new(x - 7.4, y + 9, z + 4) * A(0, math.rad(-60), 0), V(4, 8, 2.6), "bark")
	end
	done()
	m, done = group("BeachThings")
	for i, q in ipairs({ { 366, 34 }, { 372, 72 }, { 348, 268 }, { 356, 306 }, { 150, 440 }, { 36, 446 } }) do
		local x, z = q[1], q[2] local y = tg(x, z)
		rod(m, V(x, y - 1, z), V(x + .8, y + 9, z), .3, "white") cone(m, V(x + .8, y + 7.6, z), 13, 3.4, ({ "red", "blue", "yellow" })[i % 3 + 1]) ball(m, V(x + .8, y + 11, z), .5, "white", { nc = true }) P(m, CFrame.new(x + 3, y + .3, z + 3) * A(0, i, 0), V(4, .4, 7.4), ({ "pink", "yellow", "blue" })[i % 3 + 1]) ball(m, V(x - 4, y + 1.2, z + 4), 1.2, i % 2 == 0 and "red" or "white")
	end
	do local cf = CFrame.new(366, tg(366, 172) + 1, 172) * A(0, .7, .12) ell(m, cf, V(7, 4.6, 15), "blue") P(m, cf * CFrame.new(0, 1.4, 0), V(6, .9, 11), "wood") P(m, cf * CFrame.new(0, 2, 2), V(6.6, .5, 1.6), "wood2") P(m, cf * CFrame.new(0, 2, -2.6), V(6, .5, 1.6), "wood2") end
	done()

	-------------------------------------------------------------- island ruin
	m, done = group("IslandRuin")
	do
		local x, z = K.Nests.Golden[1], K.Nests.Golden[2] local y = tg(x, z)
		disc(m, V(x, y - .4, z), 19.6, 3, "stone") disc(m, V(x, y + .8, z), 17, 3, "stone2") disc(m, V(x, y + 1.5, z), 14, 3, "stone")
		for i = 0, 6 do local a = i / 7 * 6.283 local h = ({ 13, 6, 13, 13, 4, 13, 9 })[i + 1] disc(m, V(x + math.cos(a) * 14.4, y + h, z + math.sin(a) * 14.4), 1.7, h + 1, "stone") disc(m, V(x + math.cos(a) * 14.4, y + 2.4, z + math.sin(a) * 14.4), 2.3, 1.4, "stone2") if h > 12 then P(m, CFrame.new(x + math.cos(a) * 14.4, y + h + .6, z + math.sin(a) * 14.4) * A(0, -a, 0), V(4.4, 1.4, 4.4), "stone2") end ball(m, V(x + math.cos(a) * 14, y + 3 + i % 3, z + math.sin(a) * 14), 1.4, "leaf", { nc = true }) end
		local c = at(676, 122, 200, .2) P(m, c * CFrame.new(0, 1.6, 0), V(5, 3, 3.4), "wood2") P(m, c * CFrame.new(0, 3.1, 0), V(5, 3.4, 3.4), "bark", { s = "Cyl" }) P(m, c * CFrame.new(0, 2.6, -1.8), V(1, 1.3, .4), "yellow") for s = -1, 1, 2 do P(m, c * CFrame.new(1.7 * s, 2.4, 0), V(.5, 4.6, 3.7), "yellow") end
	end
	done()

	-------------------------------------------------------------- signposts at the crossings
	m, done = group("SignPosts")
	for _, s in ipairs({
		{ -20, 122, { "MUSHROOM WOODS", "Moss Seed nest", rgb(206, 150, 255), -330, -56 }, { "EMBER CRATER", "Boss: Malakor", rgb(255, 150, 66), -150, -370 } },
		{ 26, 98, { "OLD FARMYARD", "Fighting allowed", rgb(255, 128, 112), 95, 20 }, { "FROSTPEAK", "Boss: Colossus", rgb(150, 220, 255), 212, -300 }, { "SUNNY SHORE", "Sun Seed nest", rgb(255, 214, 92), 372, 130 } },
		{ 148, 238, { "SUNNY SHORE", "Sun Seed nest", rgb(255, 214, 92), 372, 132 } }, { -150, 266, { "REED MARSH", "Toads and krugs", rgb(110, 226, 170), -235, 335 } },
		{ -214, -22, { "MUSHROOM WOODS", "Moss Seed nest", rgb(206, 150, 255), -330, -56 }, { "EMBER CRATER", "Boss: Malakor", rgb(255, 150, 66), -150, -370 } },
		{ 252, 116, { "LOST ISLAND", "Golden Seed nest", rgb(255, 214, 92), 650, 130 } }, { 138, -96, { "FROSTPEAK", "Boss: Colossus", rgb(150, 220, 255), 212, -300 } },
	}) do
		local x, z = s[1], s[2] local y = tg(x, z)
		P(m, CFrame.new(x, y + 2.6 + (#s - 2) * 1.6, z), V(.9, 7 + (#s - 2) * 3.2, .9), "bark", { n = "Post" })
		for i = 3, #s do local q = s[i] local h = y + 4.6 + (i - 3) * 3.3 local d = (V(q[4], 0, q[5]) - V(x, 0, z)).Unit local cf = CFrame.lookAt(V(x, h, z), V(x, h, z) + V(-d.Z, 0, d.X)) sign(m, cf * CFrame.new((cf:VectorToObjectSpace(d)).X * 5.3, 0, 0), 9.4, 3, q[1], q[2], q[3], true) end
	end
	done()
	K.sign, K.house = sign, house
	return #wg:GetDescendants()
end
