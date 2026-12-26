-- MeshKit: small low-poly mesh builder. Every prop in the Bloomfall Basin map comes out of here so they share one style:
-- flat shaded facets, soft light-to-dark gradients baked into the corners, no textures.
-- Grey meshes are tinted with MeshPart.Color, so one mesh can serve every biome.
local AS = game:GetService("AssetService")
local V, rgb = Vector3.new, Color3.fromRGB
local K = {}

local B = {}
B.__index = B
function K.new(seed) return setmetatable({ t = {}, rng = Random.new(seed or 1), jit = 0.05 }, B) end

local function shade(c, k)
	if type(c) == "number" then c = Color3.new(c, c, c) end
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end
K.shade = shade

function B:tri(a, b, c, col, away) -- away: a point the face must look away from
	local M = self.cf
	if M then a, b, c, away = M * a, M * b, M * c, away and M * away end
	if away then
		local n = (b - a):Cross(c - a)
		if n:Dot((a + b + c) / 3 - away) < 0 then b, c = c, b end
	end
	if (b - a):Cross(c - a).Magnitude < 1e-4 then return end
	if type(col) == "function" then col = col((a + b + c) / 3, (b - a):Cross(c - a).Unit) end
	self.t[#self.t + 1] = { a, b, c, shade(col, 1 + (self.rng:NextNumber() - 0.5) * 2 * self.jit) }
end
-- a triangle with its own corner colours and one lighting direction, seen from both sides (grass blades)
function B:blade(a, b, c, ca, cb, cc, n)
	self.t[#self.t + 1] = { a, b, c, { ca, cb, cc }, n }
	self.t[#self.t + 1] = { a, c, b, { ca, cc, cb }, n }
end
function B:quad(a, b, c, d, col, away) self:tri(a, b, c, col, away) self:tri(a, c, d, col, away) end

-- icosphere blob
local PHI = (1 + math.sqrt(5)) / 2
local ICO = { V(-1, PHI, 0), V(1, PHI, 0), V(-1, -PHI, 0), V(1, -PHI, 0), V(0, -1, PHI), V(0, 1, PHI), V(0, -1, -PHI), V(0, 1, -PHI), V(PHI, 0, -1), V(PHI, 0, 1), V(-PHI, 0, -1), V(-PHI, 0, 1) }
local ICOF = { { 1, 12, 6 }, { 1, 6, 2 }, { 1, 2, 8 }, { 1, 8, 11 }, { 1, 11, 12 }, { 2, 6, 10 }, { 6, 12, 5 }, { 12, 11, 3 }, { 11, 8, 7 }, { 8, 2, 9 }, { 4, 10, 5 }, { 4, 5, 3 }, { 4, 3, 7 }, { 4, 7, 9 }, { 4, 9, 10 }, { 5, 10, 6 }, { 3, 5, 12 }, { 7, 3, 11 }, { 9, 7, 8 }, { 10, 9, 2 } }
function B:blob(c, r, jitter, sub, col, floor) -- floor: lowest unit y, flattens the underside
	local ox = self.rng:NextNumber() * 50
	local function pt(d)
		d = d.Unit
		local k = 1 + math.noise(d.X * 1.7 + ox, d.Y * 1.7, d.Z * 1.7) * jitter * 2
		local y = d.Y * k
		if floor then y = math.max(y, floor) end
		return c + V(d.X * k * r.X, y * r.Y, d.Z * k * r.Z)
	end
	local function go(a, b, d, n)
		if n == 0 then return self:tri(pt(a), pt(b), pt(d), col, c) end
		local ab, bd, da = (a + b).Unit, (b + d).Unit, (d + a).Unit
		go(a.Unit, ab, da, n - 1) go(b.Unit, bd, ab, n - 1) go(d.Unit, da, bd, n - 1) go(ab, bd, da, n - 1)
	end
	for _, f in ipairs(ICOF) do go(ICO[f[1]].Unit, ICO[f[2]].Unit, ICO[f[3]].Unit, sub) end
end

-- rings of points stacked upwards; ring = { y, radius, jitter, col, x, z }; every second ring is turned half a step
function B:lathe(o, rings, n, opt)
	opt = opt or {}
	local pts = {}
	local shape = {}
	for i = 1, n do shape[i] = 1 + (self.rng:NextNumber() - 0.5) * 2 * (opt.shape or 0) end
	for k, r in ipairs(rings) do
		pts[k] = {}
		for i = 1, n do
			local a = (i + ((opt.straight and 0) or (k % 2) * 0.5)) / n * math.pi * 2 + (opt.turn or 0)
			local rr = r[2] * shape[i] * (1 + (self.rng:NextNumber() - 0.5) * 2 * (r[3] or 0))
			pts[k][i] = o + V(math.cos(a) * rr * (opt.sx or 1) + (r[5] or 0), r[1] + (self.rng:NextNumber() - 0.5) * (r[7] or 0), math.sin(a) * rr * (opt.sz or 1) + (r[6] or 0))
		end
	end
	for k = 1, #rings - 1 do
		local mid = o + V(((rings[k][5] or 0) + (rings[k + 1][5] or 0)) / 2, (rings[k][1] + rings[k + 1][1]) / 2, ((rings[k][6] or 0) + (rings[k + 1][6] or 0)) / 2)
		local col = rings[k][4] or opt.col
		for i = 1, n do
			local j = i % n + 1
			local a, b, c, d = pts[k][i], pts[k][j], pts[k + 1][i], pts[k + 1][j]
			if opt.straight or k % 2 == 1 then self:tri(a, b, d, col, mid) self:tri(a, d, c, col, mid)
			else self:tri(a, b, c, col, mid) self:tri(b, d, c, col, mid) end
		end
	end
	local function cap(k, dy, col)
		local r = rings[k]
		local c = o + V(r[5] or 0, r[1] + dy, r[6] or 0)
		local from = c + V(0, k == 1 and 5 or -5, 0)
		for i = 1, n do self:tri(pts[k][i], pts[k][i % n + 1], c, col, from) end
	end
	if opt.top ~= false then cap(#rings, opt.peak or 0, opt.topCol or rings[#rings][4] or opt.col) end
	if opt.bottom then cap(1, 0, rings[1][4] or opt.col) end
	return pts
end

function B:box(cf, s, col, taper) -- taper: top size factor
	local t = taper or 1
	local h = s / 2
	local p = {}
	for i, q in ipairs({ { -1, -1, -1 }, { 1, -1, -1 }, { 1, -1, 1 }, { -1, -1, 1 }, { -1, 1, -1 }, { 1, 1, -1 }, { 1, 1, 1 }, { -1, 1, 1 } }) do
		local k = q[2] > 0 and t or 1
		p[i] = cf * V(q[1] * h.X * k, q[2] * h.Y, q[3] * h.Z * k)
	end
	for _, f in ipairs({ { 1, 2, 3, 4 }, { 5, 6, 7, 8 }, { 1, 2, 6, 5 }, { 2, 3, 7, 6 }, { 3, 4, 8, 7 }, { 4, 1, 5, 8 } }) do self:quad(p[f[1]], p[f[2]], p[f[3]], p[f[4]], col, cf.Position) end
end

-- a folded leaf: starts at p, points along dir, droops by bend
function B:leaf(p, dir, len, width, bend, c1, c2, fold)
	dir = dir.Unit
	local side = dir:Cross(math.abs(dir.Y) > 0.95 and V(1, 0, 0) or V(0, 1, 0)).Unit
	local up = side:Cross(dir).Unit
	local m = p + dir * len * 0.45 + up * (fold or 0.12) * width - V(0, bend * 0.25, 0)
	local l, r = p + dir * len * 0.4 - side * width / 2 - V(0, bend * 0.2, 0), p + dir * len * 0.4 + side * width / 2 - V(0, bend * 0.2, 0)
	local tip = p + dir * len - V(0, bend, 0)
	self:tri(p, l, m, c1) self:tri(p, m, r, shade(c1, 0.9)) self:tri(l, tip, m, c2 or c1) self:tri(m, tip, r, shade(c2 or c1, 0.9))
end

-- turn the triangles into a MeshPart whose CFrame sits at the mesh's own origin (attribute Offset = centre)
function B:part(name, fidelity)
	local m = AS:CreateEditableMesh()
	local ids, lo, hi = {}, V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, t in ipairs(self.t) do for i = 1, 3 do lo, hi = lo:Min(t[i]), hi:Max(t[i]) end end
	local mid = (lo + hi) / 2 -- meshes have to be centred on themselves
	local cols = {}
	local function vert(p)
		local k = string.format("%.3f|%.3f|%.3f", p.X, p.Y, p.Z)
		if not ids[k] then ids[k] = m:AddVertex(p - mid) end
		return ids[k]
	end
	for _, t in ipairs(self.t) do
		local a, b, c = vert(t[1]), vert(t[2]), vert(t[3])
		if a ~= b and b ~= c and a ~= c then
			local f = m:AddTriangle(a, b, c)
			local n = m:AddNormal(t[5] or (t[2] - t[1]):Cross(t[3] - t[1]).Unit)
			m:SetFaceNormals(f, { n, n, n })
			local ci = {}
			for i = 1, 3 do
				local col = type(t[4]) == "table" and t[4][i] or t[4]
				local ck = col:ToHex()
				cols[ck] = cols[ck] or m:AddColor(col, 1)
				ci[i] = cols[ck]
			end
			m:SetFaceColors(f, ci)
		end
	end
	local p = AS:CreateMeshPartAsync(Content.fromObject(m), { CollisionFidelity = fidelity or Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic })
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Material, p.Color, p.DoubleSided = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), true
	p:SetAttribute("Offset", mid)
	p:SetAttribute("Tris", #self.t)
	p.CFrame = CFrame.new(mid)
	return p, m
end

-- save a freshly built mesh to the owner's Roblox account, so it stays when the place is closed
function K.upload(p, name, fidelity)
	for try = 1, 6 do
		local ok, res, id = pcall(function() return AS:CreateAssetAsync(p.MeshContent.Object, Enum.AssetType.Mesh, { Name = "Basin_" .. name, Description = "Plant Battles map piece" }) end)
		if ok and res == Enum.CreateAssetResult.Success then
			local q = AS:CreateMeshPartAsync(Content.fromUri("rbxassetid://" .. id), { CollisionFidelity = fidelity })
			q.Name, q.Size, q.CFrame, q.Color, q.Material, q.DoubleSided = p.Name, p.Size, p.CFrame, p.Color, p.Material, p.DoubleSided
			q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow
			for k, v in pairs(p:GetAttributes()) do q:SetAttribute(k, v) end
			q:SetAttribute("Uploaded", id)
			q.Parent = p.Parent
			p:Destroy()
			return q
		end
		warn("upload " .. name .. " try " .. try .. ": " .. tostring(res) .. " " .. tostring(id))
		task.wait(12)
	end
end

return K
