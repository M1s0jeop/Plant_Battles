-- ValleyKit: height field, colours and shape helpers for the Seaside Valley map (normal player scale).
local K = {}
local rgb = Color3.fromRGB
local V = Vector3.new
K.C = {
	ink = rgb(38, 34, 48), lawnA = rgb(104, 196, 84), lawnB = rgb(118, 208, 92), path = rgb(226, 190, 132),
	gardA = rgb(118, 214, 90), gardB = rgb(130, 224, 100), mushA = rgb(136, 118, 206), forA = rgb(66, 156, 84), forB = rgb(78, 170, 90),
	emA = rgb(92, 78, 92), emB = rgb(110, 90, 100), potA = rgb(156, 82, 70), iceA = rgb(232, 244, 255), iceB = rgb(214, 234, 252),
	pondA = rgb(92, 160, 104), pondB = rgb(106, 174, 108), mud = rgb(126, 108, 78), sandA = rgb(250, 222, 156), sandB = rgb(244, 212, 142),
	dirt = rgb(196, 150, 102), rock = rgb(142, 146, 166), rockB = rgb(158, 162, 182), wheat = rgb(240, 200, 92),
	wood = rgb(206, 150, 98), wood2 = rgb(178, 122, 78), bark = rgb(126, 82, 56), bark2 = rgb(104, 66, 46),
	leaf = rgb(84, 182, 76), leaf2 = rgb(62, 156, 68), leaf3 = rgb(110, 202, 88), pine = rgb(48, 134, 92), pine2 = rgb(58, 150, 100),
	white = rgb(255, 250, 240), pink = rgb(255, 122, 184), yellow = rgb(255, 208, 70), red = rgb(230, 74, 68), blue = rgb(88, 164, 240),
	stone = rgb(176, 180, 196), stone2 = rgb(150, 154, 174), water = rgb(70, 190, 232), sea = rgb(56, 170, 226), cream = rgb(255, 238, 206),
}
K.Slots = { "lawnA", "lawnB", "path", "gardA", "gardB", "mushA", "forA", "forB", "emA", "emB", "potA", "iceA", "iceB", "pondA", "pondB", "mud", "sandA", "sandB", "dirt", "rock", "rockB", "wheat" }
K.SlotOf = {}
for i, n in ipairs(K.Slots) do K.SlotOf[n] = 22 + i end

K.SEA = 8
K.Farm = { x = 95, z = 20, r = 66, y = 27 }
K.Peak = { x = 212, z = -322, r = 46, y = 104 }
K.Crater = { x = -150, z = -395 }
K.Marsh = { x = -235, z = 335, water = 10.6 }
K.Isle = { x = 650, z = 130 }
K.Garden = { x = 0, z = 255, hx = 138, hz = 115, r = 44, y = 28 }

local function N(x, z, s, k) return math.noise(x / s, z / s, k) end
local function ss(a, b, x) local t = math.clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
local function lerp(a, b, t) return a + (b - a) * t end
local function dist(x, z, a, b) return math.sqrt((x - a) ^ 2 + (z - b) ^ 2) end
local function smin(a, b, k) local h = math.clamp(.5 + .5 * (b - a) / k, 0, 1) return lerp(b, a, h) - k * h * (1 - h) end
K.N, K.ss, K.lerp, K.dist = N, ss, lerp, dist

function K.spline(p, n) -- Catmull-Rom through the points
	local out = {}
	for i = 1, #p - 1 do
		local a, b, c, d = p[math.max(1, i - 1)], p[i], p[i + 1], p[math.min(#p, i + 2)]
		for k = 0, n - 1 do local t = k / n out[#out + 1] = 0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t) end
	end
	out[#out + 1] = p[#p]
	return out
end
-- river: x, water height, z
K.River = K.spline({ V(128, 48, -222), V(112, 42, -190), V(70, 34, -128), V(22, 28, -72), V(-24, 24, 8), V(-60, 21.5, 48), V(-104, 18, 92), V(-168, 14, 166), V(-206, 10.6, 246), V(-236, 10.6, 330), V(-250, 10, 408), V(-262, 8, 500) }, 14)
K.Paths = {}
for i, p in ipairs({
	{ { 0, 150 }, { 6, 104 }, { 38, 62 }, { 95, 20 } },
	{ { 95, 20 }, { 128, -66 }, { 162, -150 }, { 168, -226 }, { 212, -300 } },
	{ { 0, 150 }, { -16, 98 }, { -60, 48 }, { -118, 14 }, { -226, -8 }, { -330, -56 } },
	{ { -226, -8 }, { -222, -92 }, { -166, -196 }, { -158, -290 }, { -150, -370 } },
	{ { 95, 20 }, { 186, 44 }, { 262, 104 }, { 378, 130 } },
	{ { 136, 250 }, { 206, 240 }, { 290, 196 }, { 372, 132 } },
	{ { -136, 250 }, { -164, 258 }, { -180, 292 } },
	{ { 262, 104 }, { 318, 20 }, { 352, -92 } },
}) do
	local q = {}
	for k, a in ipairs(p) do q[k] = V(a[1], 0, a[2]) end
	K.Paths[i] = K.spline(q, 26)
end
-- distance lookups on the 4 stud grid
local function raster(lines, reach)
	local g = {}
	for _, l in ipairs(lines) do
		for _, p in ipairs(l) do
			local cx, cz = math.floor(p.X / 4), math.floor(p.Z / 4)
			local n = math.ceil(reach / 4)
			for x = cx - n, cx + n do for z = cz - n, cz + n do
				local d = dist(x * 4 + 2, z * 4 + 2, p.X, p.Z)
				local k = x * 4096 + z
				if d < reach and (not g[k] or d < g[k][1]) then g[k] = { d, p.Y } end
			end end
		end
	end
	return g
end
local riverG, pathG = raster({ K.River }, 46), raster(K.Paths, 24)
local function key(x, z) return math.floor(x / 4) * 4096 + math.floor(z / 4) end
function K.riverAt(x, z) local e = riverG[key(x, z)] if e then return e[1], e[2] end return 99, 0 end
function K.pathAt(x, z) local e = pathG[key(x, z)] return e and e[1] or 99 end

function K.forest(x, z) return 1 - ss(.72, 1.12, math.sqrt(((x + 350) / 215) ^ 2 + ((z + 20) / 250) ^ 2) + N(x, z, 70, 6) * .16) end
function K.shore(x, z) -- distance inland from the coast, negative in the sea
	local e, s = 395 + N(z, 7, 90, 2) * 34 - x, 478 + N(x, 3, 90, 4) * 24 - z
	return smin(smin(e, s, 90), dist(x, z, 462, 130) - 74, 34)
end
function K.gardenOut(x, z, grow) -- distance outside the garden lawn (negative inside)
	local g = K.Garden
	local qx, qz = math.abs(x - g.x) - g.hx + g.r, math.abs(z - g.z) - g.hz + g.r
	return math.sqrt(math.max(qx, 0) ^ 2 + math.max(qz, 0) ^ 2) + math.min(math.max(qx, qz), 0) - g.r
end
local function pre(x, z)
	local h = 27 + N(x, z, 130, 1.7) * 13 + N(x, z, 46, 4.1) * 3
	h += K.forest(x, z) * (7 + N(x, z, 88, 8.2) * 26)
	h += math.max(ss(470, 575, -x + N(z, x, 70, 3) * 44), ss(462, 565, -z + N(x, z, 70, 5) * 44)) * (100 + N(x, z, 55, 2.2) * 54)
	local m = math.clamp(1 - dist(x, z, 235, -345) / 285, 0, 1)
	h += 86 * (m * .55 + ss(0, 1, m) * .45) + m * N(x, z, 40, 3.3) * 9
	h += 85 * ss(0, 1, 1 - dist(x, z, 282, -440) / 135) * (1 + N(x, z, 28, 9) * .35)
	h = lerp(h, K.Peak.y, 1 - ss(K.Peak.r, K.Peak.r + 44, dist(x, z, K.Peak.x, K.Peak.z)))
	local c = K.Crater
	local d = dist(x, z, c.x, c.z)
	if d < 180 then
		local open = ss(.35, .85, (z - c.z) / math.max(d, 1))
		h += (1 - open) * 20 * math.exp(-((d - 106) / 20) ^ 2)
		h = lerp(h, 15 + N(x, z, 18, 2) * 1.5, 1 - ss(58, 102, d))
	end
	return h
end
-- mob camps and nests get a softly levelled spot: x, z
K.Spots = {
	WoodsMob_1 = { -262, -72 }, WoodsMob_2 = { -404, 62 }, WoodsMob_3 = { -432, -92 }, WoodsMob_4 = { -322, -178 }, Camp_Raptors_NW_Fungal = { -292, 76 }, Camp_Wolf_NW_Hollow = { -414, -14 },
	Camp_Raptors_InnerNW = { -62, -196 }, Camp_Krugs_InnerNE = { 20, -214 }, Camp_Wolf_InnerSW = { -186, 74 }, Camp_Raptors_InnerSE = { 208, -28 },
	ForgeMob_1 = { -194, -376 }, ForgeMob_2 = { -108, -368 }, ForgeMob_3 = { -190, -428 }, Boss_ArchWarlock = { -146, -408 },
	SapphireMob_1 = { 196, -186 }, SapphireMob_2 = { 122, -286 }, SapphireMob_3 = { 278, -262 }, Camp_Krugs_NE_Glacial = { 316, -196 }, Camp_Gromp_NE_Frost = { 128, -350 }, Boss_SapphireGolem = { 212, -326 },
	Camp_Krugs_SW_Bog = { -316, 246 }, Camp_Gromp_SW_Mire = { -290, 372 }, Camp_Gromp_SW_Pond2 = { -184, 344 }, Camp_Raptors_SE_Canyon = { 330, -30 }, Camp_Krugs_SE_Sunstone = { 316, 268 }, Camp_Krugs_Island = { 664, 98 },
}
K.Nests = { Moss = { -346, -72 }, Meadow = { 95, 20 }, Sun = { 352, 214 }, Golden = { 652, 142 } }
local flats = {}
for name, s in pairs(K.Spots) do if not name:find("^Boss") and not name:find("^Forge") and name ~= "Camp_Krugs_Island" and name ~= "Camp_Gromp_SW_Pond2" then flats[#flats + 1] = { s[1], s[2], pre(s[1], s[2]) } end end
flats[#flats + 1] = { K.Nests.Moss[1], K.Nests.Moss[2], pre(K.Nests.Moss[1], K.Nests.Moss[2]) }

function K.raw(x, z)
	local h = pre(x, z)
	for _, f in ipairs(flats) do
		if math.abs(x - f[1]) < 34 and math.abs(z - f[2]) < 34 then h = lerp(h, f[3], 1 - ss(11, 32, dist(x, z, f[1], f[2]))) end
	end
	h = lerp(h, K.Farm.y, 1 - ss(K.Farm.r, K.Farm.r + 46, dist(x, z, K.Farm.x, K.Farm.z)))
	local sd = K.shore(x, z)
	if sd < 140 then
		local cap = sd > 0 and 8 + sd * .17 + N(x, z, 26, 7) * 3 * ss(14, 50, sd) or math.max(-12, 8 + sd * .26)
		h = lerp(cap, h, lerp(ss(45, 132, sd), ss(4, 28, sd), ss(-120, -215, z)))
	end
	local md = dist(x, z, K.Marsh.x, K.Marsh.z)
	if md < 120 then h = lerp(h, math.min(h, 10.8 + N(x, z, 20, 5) * 6.5), 1 - ss(56, 118, md)) end
	local go = K.gardenOut(x, z)
	if go < 64 then h = lerp(h, K.Garden.y, 1 - ss(3, 62, go)) end
	local rd, ry = K.riverAt(x, z)
	if rd < 46 and sd > 0 then
		h = rd < 9 and ry - 2.4 or lerp(ry - 2.4, lerp(ry + 1.4, h, ss(13, 44, rd)), ss(8, 14, rd))
	end
	local id = dist(x, z, K.Isle.x, K.Isle.z)
	if id < 120 then
		local r = 68 + N(x, z, 34, 3) * 22 - id
		h = math.max(h, r > 0 and 8 + 9 * ss(0, 40, r) + r * .06 + ss(0, 1, 1 - dist(x, z, 676, 160) / 34) * 22 or 8 + r * .5)
	end
	return math.min(h, 188)
end
function K.slotAt(x, z, h, slope)
	local n = N(x, z, 30, 11)
	local sd = K.shore(x, z)
	local rd = K.riverAt(x, z)
	local id = dist(x, z, K.Isle.x, K.Isle.z)
	if id < 130 and h > -11 then return slope > 1.1 and "rock" or (h < 13.5 + n * 3 and "sandA" or (n > .1 and "lawnA" or "lawnB")) end
	if sd < 0 then return "sandB" end
	if rd < 11 then return "mud" end
	local cd = dist(x, z, K.Crater.x, K.Crater.z)
	if K.pathAt(x, z) < 6 + n * 3 and slope < 1 and K.gardenOut(x, z) > -2 then return cd < 105 and "emB" or "path" end
	if K.gardenOut(x, z) < 2 then return n > 0 and "gardA" or "gardB" end
	if cd < 122 + n * 26 then return cd < 46 + n * 14 and "potA" or (n > .05 and "emB" or "emA") end
	if slope > .98 then return n > 0 and "rock" or "rockB" end
	local wide = z > -140 and 62 or 10
	if z > 300 and x < 250 then wide = 24 end
	if sd < wide + n * 34 then return n > .1 and "sandB" or "sandA" end
	if dist(x, z, 235, -345) < 222 + N(x, z, 44, 8) * 70 or h > 118 then return n > .1 and "iceB" or "iceA" end
	local md = dist(x, z, K.Marsh.x, K.Marsh.z)
	if md < 108 + n * 30 then return h < 10.4 and "mud" or (n > 0 and "pondA" or "pondB") end
	if dist(x, z, K.Farm.x, K.Farm.z) < 38 + n * 16 then return "dirt" end
	if math.abs(x - 196) < 30 and math.abs(z - 96) < 22 then return "wheat" end
	local f = K.forest(x, z)
	if f > .45 or h > 62 then return N(x, z, 42, 21) > .27 and "mushA" or (n > 0 and "forA" or "forB") end
	return n > 0 and "lawnA" or "lawnB"
end

local M = Enum.Material.SmoothPlastic
function K.P(parent, cf, size, col, o)
	o = o or {}
	local b = Instance.new(o.s == "Wedge" and "WedgePart" or o.s == "Corner" and "CornerWedgePart" or "Part")
	b.Anchored = true
	b.TopSurface, b.BottomSurface = 0, 0
	b.Material = o.m or M
	b.Color = typeof(col) == "string" and K.C[col] or col
	if o.s == "Cyl" then b.Shape = Enum.PartType.Cylinder elseif o.s == "Ball" then b.Shape = Enum.PartType.Ball end
	b.Size = size
	b.CFrame = cf
	if o.s == "Ell" then local m = Instance.new("SpecialMesh") m.MeshType = Enum.MeshType.Sphere m.Parent = b b.CanCollide = false end
	if o.nc then b.CanCollide = false b.CanQuery = false end
	b.CanTouch = false
	if o.t then b.Transparency = o.t end
	if o.ns then b.CastShadow = false end
	if o.n then b.Name = o.n end
	b.Parent = parent
	return b
end
local function opt(o, s) o = o and table.clone(o) or {} o.s = s return o end
function K.disc(parent, pos, r, h, col, o) return K.P(parent, CFrame.new(pos - V(0, h / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), V(h, r * 2, r * 2), col, opt(o, "Cyl")) end -- pos = middle of the top
function K.rod(parent, a, b, r, col, o)
	return K.P(parent, CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > .99 and Vector3.xAxis or Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0), V((b - a).Magnitude, r * 2, r * 2), col, opt(o, "Cyl"))
end
function K.ball(parent, p, r, col, o) return K.P(parent, CFrame.new(p), Vector3.one * r * 2, col, opt(o, "Ball")) end
function K.ell(parent, cf, size, col, o) return K.P(parent, typeof(cf) == "Vector3" and CFrame.new(cf) or cf, size, col, opt(o, "Ell")) end
function K.pyr(parent, cf, w, h, col, o) -- pyramid standing on cf
	for q = 0, 3 do K.P(parent, cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, q * math.pi / 2, 0) * CFrame.new(w / 4, 0, w / 4) * CFrame.Angles(0, math.pi / 2, 0), V(w / 2, h, w / 2), col, opt(o, "Corner")) end
end
function K.cone(parent, base, w, h, col, o) -- smooth cone standing on base
	local b = K.P(parent, CFrame.new(base + V(0, h / 2, 0)), V(w * .7, h, w * .7), col, o)
	local m = Instance.new("SpecialMesh") m.MeshType = Enum.MeshType.FileMesh m.MeshId = "rbxassetid://1033714" m.Scale = V(w / 1.87, h / .81, w / 1.87) m.Parent = b
	return b
end
function K.shard(parent, pos, w, h, lean, yaw, col, tip)
	local cf = CFrame.new(pos) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(lean, 0, 0)
	K.P(parent, cf * CFrame.new(0, h * .32, 0), V(w, h * .64 + 3, w), col, { n = "Shard" })
	K.pyr(parent, cf * CFrame.new(0, h * .64 + 1.5, 0), w, h * .36, tip or col, { n = "ShardTip" })
end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
function K.tg(x, z) -- terrain height
	rp.FilterDescendantsInstances = { workspace.Terrain }
	local h = workspace:Raycast(V(x, 260, z), V(0, -400, 0), rp)
	return h and h.Position.Y or K.raw(x, z), h and h.Normal or Vector3.yAxis
end
return K
