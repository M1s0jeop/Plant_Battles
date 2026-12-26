-- GardenPlots: how the six gardens are laid out, what a bigger garden costs, and how one is put together from GardenAssets.
-- A garden is a path with raised beds left and right. It starts with one row (two beds) and grows backwards, away from the middle of the map.
-- Everything is measured in the garden's own places: x across (-19.5 … 19.5), z from the gate (0) to the back. Plants are saved like that too (s = x, d = z).
-- GardenService builds and sells, GardenClient shows it and plants with the same rules.
local RS = game:GetService("ReplicatedStorage")
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local M = {}

M.COUNT, M.ROWS = 6, 5
M.PRICES = { [2] = 50, [3] = 120, [4] = 250, [5] = 500 } -- nectar for each new row
M.GIFTS = { [2] = "a rain barrel", [3] = "a scarecrow", [4] = "a wheelbarrow", [5] = "a windmill" }
M.PITCH, M.WIDE = 13, 39
M.GROUND, M.SOIL = 28, 0.8 -- height of the lawn, and of the soil above it
local GATE_X, FIRST_Z, STEP_Z = 44, 208, 60
local FENCE = 6 -- higher than it looks, or people would step over it from the beds; a jump still gets across
local BED_X, HALF_X, HALF_Z = 11, 5.5, 4.2 -- middle of a bed, and how far from it a plant may stand
M.HALF_X, M.HALF_Z = HALF_X, HALF_Z

------------------------------------------------------------ places
function M.frame(i) -- the gate of garden i, on the ground; it looks to the middle of the map
	local side = i <= 3 and -1 or 1
	local at = V(GATE_X * side, M.GROUND, FIRST_Z + (i - 1) % 3 * STEP_Z)
	return CFrame.lookAt(at, at - V(side, 0, 0))
end
function M.toWorld(i, x, z) return M.frame(i) * V(x, M.SOIL, z) end
function M.toPlot(i, p)
	local q = M.frame(i):PointToObjectSpace(p)
	return q.X, q.Z
end
function M.rowZ(r) return (r - 0.5) * M.PITCH end
function M.beds(rows) -- the middles of all beds that are open
	local list = {}
	for r = 1, rows do for s = -1, 1, 2 do list[#list + 1] = { x = s * BED_X, z = M.rowZ(r) } end end
	return list
end
function M.inBed(rows, x, z)
	local r = math.clamp(math.floor(z / M.PITCH) + 1, 1, rows)
	return math.abs(math.abs(x) - BED_X) < HALF_X + 0.02 and math.abs(z - M.rowZ(r)) < HALF_Z + 0.02
end
function M.tooClose(plants, x, z, radius, radiusOf)
	for _, pl in ipairs(plants) do
		if pl.s then
			local need = radius + radiusOf(pl.plant)
			if (pl.s - x) ^ 2 + (pl.d - z) ^ 2 < need * need then return true end
		end
	end
	return false
end
function M.free(plants, rows, radius, radiusOf, wantX, wantZ, step) -- the closest place where such a plant still fits
	local bx, bz, best
	step = step or 0.7
	for _, bed in ipairs(M.beds(rows)) do
		for x = bed.x - HALF_X, bed.x + HALF_X + 0.01, step do
			for z = bed.z - HALF_Z, bed.z + HALF_Z + 0.01, step do
				local d = (x - wantX) ^ 2 + (z - wantZ) ^ 2
				if (not best or d < best) and not M.tooClose(plants, x, z, radius, radiusOf) then bx, bz, best = x, z, d end
			end
		end
	end
	return bx, bz
end

-- Plants from the time of the one big bed (fx, fz) move into the new beds: the big ones first, in as few rows as they need.
-- Returns how many rows that takes, or nil if there was nothing to move. No plant ever gets lost.
function M.moveIn(plants, rows, radiusOf)
	local old = {}
	for _, pl in ipairs(plants) do if not (pl.s and pl.d) then old[#old + 1] = pl end end
	if #old == 0 then return nil end
	table.sort(old, function(a, b)
		local ra, rb = radiusOf(a.plant), radiusOf(b.plant)
		if ra ~= rb then return ra > rb end
		return tostring(a.id) < tostring(b.id)
	end)
	for r = rows, M.ROWS do
		for _, pl in ipairs(old) do pl.s, pl.d = nil, nil end
		local all = true
		for _, pl in ipairs(old) do
			local wantX, wantZ = ((pl.fx or 0.5) - 0.5) * 33, (pl.fz or 0.5) * r * M.PITCH
			local radius = radiusOf(pl.plant)
			local x, z = M.free(plants, r, radius, radiusOf, wantX, wantZ)
			if not x then
				all = false
				if r < M.ROWS then break end
				repeat -- even the biggest garden is full: a little closer together
					radius -= 0.4
					x, z = M.free(plants, r, radius, radiusOf, wantX, wantZ)
				until x or radius < -4
				if not x then x, z = BED_X, M.rowZ(r) end
			end
			pl.s, pl.d = x, z
		end
		if all or r == M.ROWS then return r end
	end
end

------------------------------------------------------------ putting a garden together
local function piece(parent, at, name, opt)
	opt = opt or {}
	local from = RS.GardenAssets[name]
	local size = opt.scale or Vector3.one
	local offset = from:GetAttribute("Offset") * size
	local p = from:Clone()
	p:SetAttribute("Offset", opt.keep and offset or nil)
	p:SetAttribute("Tris", nil)
	p:SetAttribute("Uploaded", nil)
	p.Size *= size
	p.CFrame = at * C(offset)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, opt.solid == true, false, opt.solid == true
	if opt.color then p.Color = opt.color end
	if opt.material then p.Material = opt.material end
	p.Parent = parent
	return p
end
local function block(parent, at, size, name, ray) -- nobody sees it, but nobody walks through it
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Transparency, p.CastShadow = name or "Block", size, at, 1, false
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, true, false, ray == true
	p.Parent = parent
	return p
end
local function folder(plot, name)
	local old = plot:FindFirstChild(name)
	if old then old:Destroy() end
	local f = Instance.new("Folder")
	f.Name = name
	return f
end
local function anchor(plot, name, at)
	local a = plot:FindFirstChild(name)
	if not a then
		a = Instance.new("Part")
		a.Name, a.Size, a.Transparency, a.CastShadow = name, V(2, 2, 2), 1, false
		a.Anchored, a.CanCollide, a.CanTouch, a.CanQuery = true, false, false, false
		a.Parent = plot
	end
	a.CFrame = at
	return a
end

local function front(plot, at)
	local f = folder(plot, "Front")
	piece(f, at, "gdGate")
	piece(f, at, "gdGlow", { color = Color3.fromRGB(255, 214, 120), material = Enum.Material.Neon })
	piece(f, at, "gdBunting")
	for s = -1, 1, 2 do
		piece(f, at * C(s * 7.6, 0, -1.7), "gdPlanter", { solid = true })
		piece(f, at * C(s * 12.25, 0, 0), "gdPost")
		for q = 0, 1 do piece(f, at * C(s * (8.65 + q * 7.25), 0, 0), "gdFence", { scale = V(7.25 / 6.5, 1, 1) }) end
		block(f, at * C(s * 12.2, FENCE / 2, 0), V(15.4, FENCE, 0.7))
		block(f, at * C(s * 4.55, 4, 0), V(0.9, 8, 2.8))
	end
	for q = 0, 2 do piece(f, at * C(0, 0, -7.4 - q * 10) * A(0, q % 2 * math.pi, 0), "gdLane") end
	f.Parent = plot
end
local function row(plot, at, r)
	local f = folder(plot, "Row_" .. r)
	local z, turn = M.rowZ(r), r % 2 * math.pi
	piece(f, at * C(0, 0, z) * A(0, turn, 0), "gdPath")
	for s = -1, 1, 2 do
		piece(f, at * C(s * BED_X, 0, z) * A(0, turn + (s > 0 and math.pi or 0), 0), "gdBed")
		block(f, at * C(s * BED_X, 0.42, z), V(14, 0.86, 11.6), "BedBlock", true)
		for q = 0, 1 do
			piece(f, at * C(s * 19.5, 0, z - 3.25 + q * 6.5) * A(0, -s * math.pi / 2, 0), "gdFence")
			piece(f, at * C(s * 19.5, 0, z - 6.5 + q * 6.5), "gdPost")
		end
		block(f, at * C(s * 19.5, FENCE / 2, z), V(0.7, FENCE, 13))
	end
	if r == 2 then piece(f, at * C(-15, 0, -2.4), "gdBarrel", { solid = true })
	elseif r == 3 then piece(f, at * C(BED_X, 0, 2 * M.PITCH), "gdScare")
	elseif r == 4 then piece(f, at * C(14.6, 0, -2.6) * A(0, math.pi / 2, 0), "gdBarrow", { solid = true })
	elseif r == 5 then
		piece(f, at * C(0, 0, 62.2), "gdMill", { solid = true })
		piece(f, at * C(0, 5, 60.5), "gdSails", { keep = true })
	end
	f.Parent = plot
end
local function board(f, at, price) -- what is written on the sign
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Transparency, p.CastShadow = "SignFace", V(4.1, 2.1, 0.1), at * C(0, 2.83, -0.36), 1, false
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 50, 0.6, 90
	local function text(words, size, pos, color)
		local t = Instance.new("TextLabel")
		t.Size, t.Position, t.BackgroundTransparency, t.Text, t.TextScaled = size, pos, 1, words, true
		t.Font, t.TextColor3 = Enum.Font.FredokaOne, color
		local s = Instance.new("UIStroke")
		s.Thickness, s.Color, s.Parent = 3, Color3.fromRGB(58, 32, 20), t
		t.Parent = g
	end
	text("EXPAND", UDim2.fromScale(0.86, 0.42), UDim2.fromScale(0.07, 0.03), Color3.fromRGB(255, 246, 222))
	text(tostring(price), UDim2.fromScale(0.4, 0.42), UDim2.fromScale(0.45, 0.53), Color3.fromRGB(255, 218, 92))
	local icon = Instance.new("ImageLabel")
	icon.Size, icon.Position, icon.BackgroundTransparency, icon.Image, icon.ScaleType = UDim2.fromScale(0.24, 0.46), UDim2.fromScale(0.22, 0.51), 1, "rbxassetid://117554604417077", Enum.ScaleType.Fit
	icon.Parent = g
	g.Parent = p
	p.Parent = f
end
local function back(plot, at, rows)
	local f = folder(plot, "Back")
	local z = rows * M.PITCH
	for i = -3, 3 do
		piece(f, at * C(i * 6.5, 0, z), "gdPost")
		if i < 3 then piece(f, at * C(i * 6.5 + 3.25, 0, z) * A(0, math.pi, 0), "gdFence") end
	end
	block(f, at * C(0, FENCE / 2, z), V(M.WIDE, FENCE, 0.7))
	if rows < M.ROWS then
		for s = -1, 1, 2 do piece(f, at * C(s * BED_X, 0, z + M.PITCH / 2), (rows + (s > 0 and 1 or 0)) % 2 == 0 and "gdWild1" or "gdWild2") end
		piece(f, at * C(0, 0, z - 1.7), "gdSign")
		board(f, at * C(0, 0, z - 1.7), M.PRICES[rows + 1])
	end
	f.Parent = plot
end

function M.build(plot, i, rows) -- only what changed is built again
	local at, had = M.frame(i), plot:GetAttribute("Rows")
	if not plot:FindFirstChild("Front") then front(plot, at) end
	for r = 1, M.ROWS do
		local f = plot:FindFirstChild("Row_" .. r)
		if r <= rows and not f then row(plot, at, r) elseif r > rows and f then f:Destroy() end
	end
	if had ~= rows or not plot:FindFirstChild("Back") then back(plot, at, rows) end
	-- one flat piece as big as the open garden, only for scripts: where it is, and whether somebody is inside
	local bed = plot:FindFirstChild("SoilBed") or anchor(plot, "SoilBed", at)
	bed.Transparency, bed.CanCollide, bed.CanQuery, bed.CastShadow = 1, false, false, false
	bed.Size, bed.CFrame = V(M.WIDE, M.SOIL, rows * M.PITCH), at * C(0, M.SOIL / 2, rows * M.PITCH / 2)
	anchor(plot, "ClaimAnchor", at * C(0, 2.4, -3.4))
	anchor(plot, "SignAnchor", at * C(0, 12.6, 0))
	anchor(plot, "ExpandAnchor", at * C(0, 2.6, rows * M.PITCH - 2.4))
	plot:SetAttribute("Rows", rows)
end
function M.dress(plot, taken) -- flags and light at the gate while somebody lives here
	local f = plot:FindFirstChild("Front")
	if not f then return end
	f.gdBunting.Transparency = taken and 0 or 1
	f.gdGlow.Color = taken and Color3.fromRGB(255, 214, 120) or Color3.fromRGB(150, 132, 104)
	f.gdGlow.Material = taken and Enum.Material.Neon or Enum.Material.SmoothPlastic
end

return M
