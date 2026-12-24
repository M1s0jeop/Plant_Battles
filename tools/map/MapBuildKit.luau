-- MapBuildKit: shared shapes, colours and height field used to build the Giant's Garden map.
local K = {}
local rgb = Color3.fromRGB
K.C = {
	ink = rgb(38, 34, 48), lawnA = rgb(92, 186, 74), lawnB = rgb(108, 202, 84), path = rgb(222, 178, 120),
	gardA = rgb(118, 216, 88), gardB = rgb(134, 228, 100), dirt = rgb(134, 88, 58), dirt2 = rgb(118, 76, 50), dirt3 = rgb(150, 100, 66),
	mushA = rgb(134, 100, 218), mushB = rgb(150, 116, 232), mushW = rgb(84, 62, 150), mushW2 = rgb(74, 54, 134), mushW3 = rgb(96, 72, 166),
	emA = rgb(92, 82, 104), emB = rgb(104, 92, 116), emW = rgb(66, 58, 80), emW2 = rgb(58, 50, 72), emW3 = rgb(76, 66, 90),
	potA = rgb(150, 78, 70), potW = rgb(128, 62, 58), potW2 = rgb(114, 54, 52), potW3 = rgb(140, 70, 64),
	iceA = rgb(222, 242, 255), iceB = rgb(206, 232, 252), iceW = rgb(140, 190, 238), iceW2 = rgb(126, 176, 228), iceW3 = rgb(156, 204, 246),
	pondA = rgb(74, 172, 124), pondB = rgb(86, 186, 134), pondW = rgb(48, 116, 92), pondW2 = rgb(42, 104, 82), pondW3 = rgb(56, 128, 100), mud = rgb(116, 100, 70),
	sandA = rgb(248, 214, 140), sandB = rgb(240, 202, 124), sandW = rgb(206, 158, 92), sandW2 = rgb(192, 144, 82), sandW3 = rgb(220, 172, 104),
	wood = rgb(214, 160, 104), wood2 = rgb(188, 130, 80), bark = rgb(126, 80, 52), bark2 = rgb(110, 68, 44), bark3 = rgb(142, 92, 60),
	leaf = rgb(78, 176, 70), leaf2 = rgb(56, 148, 62), white = rgb(255, 250, 240), pink = rgb(255, 104, 178), yellow = rgb(255, 206, 60),
	red = rgb(236, 70, 66), blue = rgb(84, 164, 244), terra = rgb(214, 118, 76), terra2 = rgb(190, 98, 62), water = rgb(76, 198, 228),
}
-- terrain slots: 23.. (Snow keeps the surface almost texture free)
K.Slots = { "lawnA", "lawnB", "path", "gardA", "gardB", "mushA", "mushB", "emA", "emB", "potA", "iceA", "iceB", "pondA", "pondB", "mud", "sandA", "sandB", "dirt", "wood" }
K.SlotOf = {}
for i, n in ipairs(K.Slots) do K.SlotOf[n] = 22 + i end

K.Terraces = {
	{ id = "Garden", x = 0, z = 255, hx = 138, hz = 115, r = 44, y = 28, a = "gardA", b = "gardB", wall = { "dirt", "dirt2", "dirt3" }, lip = "gardB" },
	{ id = "Mushroom", x = -270, z = -60, r = 125, y = 32, a = "mushA", b = "mushB", wall = { "mushW", "mushW2", "mushW3" }, lip = "mushB" },
	{ id = "Mushroom2", x = -318, z = -112, r = 58, y = 52, a = "mushB", b = "mushA", wall = { "mushW", "mushW2", "mushW3" }, lip = "mushB", base = 32 },
	{ id = "Ember", x = 0, z = -305, r = 112, y = 44, a = "emA", b = "emB", wall = { "emW", "emW2", "emW3" }, lip = "emB" },
	{ id = "Ember2", x = 0, z = -326, r = 66, y = 72, a = "potA", b = "potA", wall = { "potW", "potW2", "potW3" }, lip = "terra2", base = 44, big = true },
	{ id = "Frozen", x = 272, z = -66, r = 125, y = 32, a = "iceA", b = "iceB", wall = { "iceW", "iceW2", "iceW3" }, lip = "iceA" },
	{ id = "Frozen2", x = 322, z = -118, r = 60, y = 52, a = "iceB", b = "iceA", wall = { "iceW", "iceW2", "iceW3" }, lip = "white", base = 32 },
	{ id = "Pond", x = -288, z = 226, r = 112, y = 12, a = "pondA", b = "pondB", wall = { "pondW", "pondW2", "pondW3" }, lip = "pondB" },
	{ id = "Sand", x = 290, z = 232, r = 112, y = 20, a = "sandA", b = "sandB", wall = { "sandW", "sandW2", "sandW3" }, lip = "sandA" },
	{ id = "Sand2", x = 334, z = 274, r = 52, y = 40, a = "sandB", b = "sandA", wall = { "sandW", "sandW2", "sandW3" }, lip = "sandB", base = 20 },
	{ id = "Stump", x = 0, z = 0, r = 78, y = 12, a = "wood", b = "wood" },
}
K.Pond = { x = -296, z = 232, r = 60, water = 9.6 }
-- ramps: {x,y,z} points
K.Paths = {
	{ { 0, 12, 70 }, { 0, 28, 150 } }, { { -70, 12, -16 }, { -154, 32, -34 } }, { { 0, 12, -70 }, { 0, 44, -201 } },
	{ { 70, 12, -17 }, { 156, 32, -38 } }, { { -56, 12, 44 }, { -110, 6, 86 }, { -206, 12, 161 } }, { { 56, 12, 44 }, { 110, 8, 88 }, { 206, 20, 164 } },
	{ { -130, 28, 250 }, { -184, 12, 240 } }, { { 130, 28, 250 }, { 186, 20, 240 } }, { { -284, 12, 124 }, { -272, 32, 57 } },
	{ { 286, 20, 128 }, { 276, 32, 51 } }, { { -181, 32, -141 }, { -80, 44, -232 } }, { { 182, 32, -145 }, { 81, 44, -234 } },
	{ { -283, 52, -74 }, { -250, 32, -38 } }, { { 0, 72, -264 }, { 0, 44, -206 } }, { { 283, 52, -77 }, { 252, 32, -44 } }, { { 300, 40, 242 }, { 268, 20, 212 } },
}
K.HW = 11
function K.pathAt(x, z) -- best path height + distance
	local bh, bd = -99, 1e9
	for _, p in ipairs(K.Paths) do
		for i = 1, #p - 1 do
			local a, b = p[i], p[i + 1]
			local dx, dz = b[1] - a[1], b[3] - a[3]
			local t = math.clamp(((x - a[1]) * dx + (z - a[3]) * dz) / (dx * dx + dz * dz), 0, 1)
			local d = math.sqrt((x - a[1] - dx * t) ^ 2 + (z - a[3] - dz * t) ^ 2)
			local h = a[2] + (b[2] - a[2]) * t - math.max(0, d - K.HW) * 1.5
			if d < 40 and h > bh then bh, bd = h, d end
		end
	end
	return bh, bd
end
function K.inside(t, x, z, grow) -- distance inside the terrace edge (positive = inside)
	if t.hx then
		local qx, qz = math.abs(x - t.x) - t.hx + t.r, math.abs(z - t.z) - t.hz + t.r
		return t.r - (math.sqrt(math.max(qx, 0) ^ 2 + math.max(qz, 0) ^ 2) + math.min(math.max(qx, qz), 0))
	end
	return t.r - math.sqrt((x - t.x) ^ 2 + (z - t.z) ^ 2)
end
function K.height(x, z)
	local r = math.sqrt(x * x + z * z)
	local h = 4 + math.noise(x / 80, z / 80, 3.3) * 5
	h += math.clamp((r - 420) / 60, 0, 1) * 10
	local slot = (math.floor((x + 2000) / 40) % 2 == 0) and "lawnA" or "lawnB"
	for _, t in ipairs(K.Terraces) do
		local d = K.inside(t, x, z)
		if d > 3 then
			local y = t.y
			if t.id == "Garden" then
				slot = (math.floor((z + 2000) / 23) % 2 == 0) and t.a or t.b
			else
				slot = math.noise(x / 34, z / 34, t.y) > 0.08 and t.b or t.a
				if t.id ~= "Stump" and d > 16 then y += math.max(0, math.noise(x / 40, z / 40, 9)) * 3 end
			end
			h = math.max(h, y)
			if y < h - 0.01 and false then slot = slot end
		end
	end
	local pd = math.sqrt((x - K.Pond.x) ^ 2 + (z - K.Pond.z) ^ 2)
	if pd < K.Pond.r + 6 then
		h = math.min(h, 12 - 5 * math.clamp((K.Pond.r + 4 - pd) / 16, 0, 1))
		if pd < K.Pond.r + 3 then slot = "mud" end
	end
	local ph, d = K.pathAt(x, z)
	if ph > h - 0.6 and d < K.HW + 14 then
		h = math.max(h, ph)
		if d < K.HW - 2 then slot = "path" end
	end
	return h, slot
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
	if o.s == "Ell" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = b
		b.CanCollide = false
	end
	if o.nc then b.CanCollide = false b.CanQuery = false end
	b.CanTouch = false
	if o.t then b.Transparency = o.t end
	if o.ns then b.CastShadow = false end
	if o.n then b.Name = o.n end
	b.Parent = parent
	return b
end
local UP = CFrame.Angles(0, 0, math.pi / 2)
function K.disc(parent, pos, r, h, col, o) -- pos = centre of the TOP face
	o = o or {} o.s = "Cyl"
	return K.P(parent, CFrame.new(pos - Vector3.new(0, h / 2, 0)) * UP, Vector3.new(h, r * 2, r * 2), col, o)
end
function K.rod(parent, a, b, r, col, o)
	o = o or {} o.s = "Cyl"
	return K.P(parent, CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > .99 and Vector3.xAxis or Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0), Vector3.new((b - a).Magnitude, r * 2, r * 2), col, o)
end
function K.ball(parent, p, r, col, o) o = o or {} o.s = "Ball" return K.P(parent, CFrame.new(p), Vector3.one * r * 2, col, o) end
function K.ell(parent, cf, size, col, o) o = o or {} o.s = "Ell" return K.P(parent, typeof(cf) == "Vector3" and CFrame.new(cf) or cf, size, col, o) end
function K.spline(p, n) -- Catmull-Rom through the points
	local out = {}
	for i = 1, #p - 1 do
		local a, b, c, d = p[math.max(1, i - 1)], p[i], p[i + 1], p[math.min(#p, i + 2)]
		for k = 0, n - 1 do
			local t = k / n
			out[#out + 1] = 0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
		end
	end
	out[#out + 1] = p[#p]
	return out
end
function K.tube(parent, pts, r0, r1, col, o, col2)
	local n = #pts
	for i = 1, n do
		local r = r0 + (r1 - r0) * (i - 1) / math.max(1, n - 1)
		local c = (col2 and i % 2 == 0) and col2 or col
		local oo = o and table.clone(o) or {}
		K.ball(parent, pts[i], r, c, oo)
		if i < n then K.rod(parent, pts[i], pts[i + 1], r, c, o and table.clone(o) or {}) end
	end
end
function K.perimeter(t, step)
	local pts = {}
	if t.hx then
		local r, ix, iz = t.r, t.hx - t.r, t.hz - t.r
		local function arc(cx, cz, a0) local n = math.ceil(r * math.pi / 2 / step) for k = 0, n - 1 do local a = a0 + k / n * math.pi / 2 pts[#pts + 1] = Vector3.new(cx + math.cos(a) * r, 0, cz + math.sin(a) * r) end end
		local function line(ax, az, bx, bz) local l = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2) local n = math.ceil(l / step) for k = 0, n - 1 do pts[#pts + 1] = Vector3.new(ax + (bx - ax) * k / n, 0, az + (bz - az) * k / n) end end
		arc(t.x + ix, t.z + iz, 0) line(t.x + ix, t.z + t.hz, t.x - ix, t.z + t.hz) arc(t.x - ix, t.z + iz, math.pi / 2) line(t.x - t.hx, t.z + iz, t.x - t.hx, t.z - iz)
		arc(t.x - ix, t.z - iz, math.pi) line(t.x - ix, t.z - t.hz, t.x + ix, t.z - t.hz) arc(t.x + ix, t.z - iz, -math.pi / 2) line(t.x + t.hx, t.z - iz, t.x + t.hx, t.z + iz)
	else
		local n = math.ceil(2 * math.pi * t.r / step)
		for k = 0, n - 1 do local a = k / n * 2 * math.pi pts[#pts + 1] = Vector3.new(t.x + math.cos(a) * t.r, 0, t.z + math.sin(a) * t.r) end
	end
	return pts
end
function K.onPath(x, z, m) -- is (x,z) on a ramp mouth?
	local h, d = K.pathAt(x, z)
	return d < (m or 17), h
end
function K.rim(parent, t, rng)
	local pts = K.perimeter(t, 13)
	local n = #pts
	for i = 1, n do
		local a, b = pts[i], pts[i % n + 1]
		local mid = (a + b) / 2
		local cf0 = CFrame.lookAt(mid, mid + Vector3.new(-(b - a).Z, 0, (b - a).X)) -- looks inwards or outwards
		if K.inside(t, (cf0 * CFrame.new(0, 0, -5)).X, (cf0 * CFrame.new(0, 0, -5)).Z) < K.inside(t, mid.X, mid.Z) then cf0 *= CFrame.Angles(0, math.pi, 0) end
		local len = (b - a).Magnitude
		local on, ph = K.onPath(mid.X, mid.Z, 19)
		local y0 = (t.base or 0) - 3
		local top = t.y
		if on then top = math.min(t.y - 1.5, ph - 2) end
		local j = rng:NextNumber(0, 1.6)
		local wh = top - 3 - y0
		if wh > 1 then
			K.P(parent, cf0 * CFrame.new(0, y0 + wh / 2, 4 - j), Vector3.new(len * 1.12, wh, 9), t.wall[(i % 3) + 1], { n = "Cliff" })
			local bh = math.min(wh * .32, rng:NextNumber(5, 9))
			K.P(parent, cf0 * CFrame.new(0, y0 + bh / 2, 1.6 - j), Vector3.new(len * 1.12, bh, 9), t.wall[((i + 1) % 3) + 1], { n = "CliffFoot" })
		end
		if not on then
			local lh = (t.big and 9 or 5) + ((i % 2 == 0) and rng:NextNumber(0, 2) or rng:NextNumber(2, 5))
			K.P(parent, cf0 * CFrame.new(0, t.y + 0.35 - lh / 2, t.big and 2 or 3), Vector3.new(len * 1.14, lh, t.big and 17 or 14), t.lip, { n = "Lip" })
		end
	end
end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
function K.g(x, z, top) -- real ground height
	rp.FilterDescendantsInstances = { workspace.Terrain, workspace.Map.WorldGeometry }
	local h = workspace:Raycast(Vector3.new(x, top or 200, z), Vector3.new(0, -400, 0), rp)
	return h and h.Position.Y or K.height(x, z)
end
function K.tg(x, z) -- terrain only, ignores props
	rp.FilterDescendantsInstances = { workspace.Terrain }
	local h = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), rp)
	return h and h.Position.Y or K.height(x, z)
end
function K.model(folder, name) local m = Instance.new("Model") m.Name = name return m end
function K.shard(parent, pos, w, h, lean, yaw, col, tip) -- pointed crystal
	if typeof(col) == "string" then col = K.C[col] end
	local cf = CFrame.new(pos) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(lean, 0, 0)
	K.P(parent, cf * CFrame.new(0, h * .32, 0), Vector3.new(w, h * .64 + 3, w), col, { n = "Shard" })
	for q = 0, 3 do
		K.P(parent, cf * CFrame.new(0, h * .82 + 1.5, 0) * CFrame.Angles(0, q * math.pi / 2, 0) * CFrame.new(w / 4, 0, w / 4) * CFrame.Angles(0, 1 * math.pi / 2, 0), Vector3.new(w / 2, h * .36, w / 2), tip or col, { s = "Corner", n = "ShardTip" })
	end
end
return K
