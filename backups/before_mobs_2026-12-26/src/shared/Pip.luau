-- Pip: the little bee that shows new players around (GuideClient), and the Surprise Pod that grows next to every garden gate (PodClient).
-- Both are only drawn on the player's own screen, from meshes in AbilityAssets.
--   local bee = Pip.new(parent, scale)      bee.pose(cframe, time, busy)  bee.destroy()
--   local pod = Pip.pod(parent)             pod.pose(cframe, time, size, ready)  pod.destroy()

local RS = game:GetService("ReplicatedStorage")
local assets = RS:WaitForChild("AbilityAssets")
local rgb, V3, CF, ANG = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local Pip = {}

local HONEY, CREAM, INK = rgb(255, 196, 52), rgb(255, 224, 120), rgb(58, 40, 44)
local LEAF, LEAF2 = rgb(112, 208, 70), rgb(70, 160, 58)

local function piece(parent, mesh, size, color, clear)
	local p = assets:WaitForChild(mesh):Clone()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = true, false, false, false, false, true
	p.Material, p.Color, p.Transparency, p.Size = Enum.Material.SmoothPlastic, color, clear or 0, size
	if p:IsA("MeshPart") then p.TextureID = "" end
	p.Parent = parent
	return p
end

------------------------------------------------------------ the bee. It looks along -Z and is about 3 studs long at scale 1
local BEE = { -- mesh, size, color, where, transparency
	{ "ntBody", V3(1.8, 1.75, 2.3), HONEY, CF(0, 0, 0.35) },
	{ "ntBody", V3(1.88, 1.83, 0.4), INK, CF(0, 0, 0.12) },
	{ "ntBody", V3(1.66, 1.62, 0.4), INK, CF(0, 0, 0.86) },
	{ "ntLump", V3(1.62, 1.5, 1.5), CREAM, CF(0, 0.14, -0.95) },
	{ "kwSeed", V3(0.3, 0.7, 0.3), INK, CF(0, -0.05, 1.5) * ANG(math.rad(90), 0, 0) },
	{ "ntBody", V3(0.34, 0.5, 0.2), INK, CF(-0.36, 0.22, -1.52) * ANG(0, math.rad(20), 0) },
	{ "ntBody", V3(0.34, 0.5, 0.2), INK, CF(0.36, 0.22, -1.52) * ANG(0, math.rad(-20), 0) },
	{ "ntBody", V3(0.13, 0.16, 0.1), rgb(255, 255, 255), CF(-0.31, 0.34, -1.62) },
	{ "ntBody", V3(0.13, 0.16, 0.1), rgb(255, 255, 255), CF(0.41, 0.34, -1.62) },
	{ "ntBody", V3(0.26, 0.17, 0.12), rgb(255, 132, 120), CF(-0.55, -0.1, -1.4) * ANG(0, math.rad(38), 0) },
	{ "ntBody", V3(0.26, 0.17, 0.12), rgb(255, 132, 120), CF(0.55, -0.1, -1.4) * ANG(0, math.rad(-38), 0) },
	{ "vnLeaf", V3(0.5, 0.85, 0.14), LEAF, CF(-0.27, 1.05, -0.95) * ANG(0, 0, math.rad(48)) },
	{ "vnLeaf", V3(0.5, 0.85, 0.14), LEAF2, CF(0.27, 1.05, -0.95) * ANG(0, 0, math.rad(-48)) },
}
local WING = { size = V3(1.35, 1.75, 0.2), color = rgb(236, 250, 255), clear = 0.12 }

function Pip.new(parent, scale)
	scale = scale or 1
	local model = Instance.new("Model")
	model.Name = "Pip"
	local parts, rest = {}, {}
	for i, b in ipairs(BEE) do
		parts[i] = piece(model, b[1], b[2] * scale, b[3])
		rest[i] = CF(b[4].Position * scale) * b[4].Rotation
	end
	local wings = {}
	for side = -1, 1, 2 do
		local w = piece(model, "roPetal", WING.size * scale, WING.color, WING.clear)
		wings[#wings + 1] = { p = w, side = side }
	end
	model.Parent = parent
	local all, at = {}, {}
	for i, p in ipairs(parts) do all[i] = p end
	for _, w in ipairs(wings) do all[#all + 1] = w.p end
	local bee = { model = model, parts = all }
	function bee.pose(cf, t, busy) -- busy: 0 to 1, how much it wriggles
		local wob = busy or 0
		cf *= ANG(math.sin(t * 3.1) * 0.06 + wob * math.sin(t * 15) * 0.1, 0, math.sin(t * 2.3) * 0.07 + wob * math.sin(t * 19) * 0.12)
		for i in ipairs(parts) do at[i] = cf * rest[i] end
		for i, w in ipairs(wings) do
			local flap = math.sin(t * 46) * 0.55
			at[#parts + i] = cf * CF(w.side * 0.45 * scale, 0.72 * scale, 0.05 * scale) * ANG(math.rad(18), 0, -w.side * (0.75 + flap)) * CF(0, WING.size.Y * 0.5 * scale, 0)
		end
		workspace:BulkMoveTo(all, at, Enum.BulkMoveMode.FireCFrameChanged)
	end
	function bee.still(cf) -- for pictures
		for i, p in ipairs(parts) do p.CFrame = cf * rest[i] end
		for _, w in ipairs(wings) do w.p.CFrame = cf * CF(w.side * 0.45 * scale, 0.72 * scale, 0.05 * scale) * ANG(math.rad(18), 0, -w.side * 0.75) * CF(0, WING.size.Y * 0.5 * scale, 0) end
	end
	function bee.destroy() model:Destroy() end
	return bee
end

-- Pip's face in a round picture frame
function Pip.portrait(parent, z)
	local vp = Instance.new("ViewportFrame")
	vp.Size, vp.BackgroundTransparency, vp.Ambient, vp.LightColor, vp.LightDirection, vp.ZIndex = UDim2.fromScale(1, 1), 1, rgb(205, 200, 200), rgb(255, 255, 255), V3(-0.6, -1, 0.8), z or 2
	local world = Instance.new("Model", vp)
	Pip.new(world, 1).still(CF())
	local cam = Instance.new("Camera", vp)
	cam.FieldOfView = 34
	cam.CFrame = CFrame.lookAt(V3(2.5, 1.5, -7.6), V3(0, 0.38, -0.25))
	vp.CurrentCamera = cam
	vp.Parent = parent
	return vp
end

------------------------------------------------------------ the pod: a plump bud on a mound that swells until it is ready
local POD = { -- mesh, size, color, where; the bud itself comes after the leaves so it can breathe on its own
	{ "vnMound", V3(4.4, 1.1, 4.4), rgb(122, 78, 48), CF(0, 0.35, 0) },
	{ "vnLeaf", V3(1.5, 2.4, 0.3), LEAF, CF(1.2, 1.0, 0) * ANG(0, math.rad(90), 0) * ANG(math.rad(-62), 0, 0) },
	{ "vnLeaf", V3(1.5, 2.4, 0.3), LEAF2, CF(-1.2, 1.0, 0) * ANG(0, math.rad(-90), 0) * ANG(math.rad(-62), 0, 0) },
	{ "vnLeaf", V3(1.5, 2.4, 0.3), LEAF2, CF(0, 1.0, 1.2) * ANG(math.rad(62), 0, 0) },
	{ "vnLeaf", V3(1.5, 2.4, 0.3), LEAF, CF(0, 1.0, -1.2) * ANG(math.rad(-62), 0, 0) },
}
local PETALS, PINK, PINK2 = 6, rgb(255, 128, 170), rgb(240, 92, 146)
local BUD = { V3(1.5, 1.7, 1.5), rgb(255, 214, 74), CF(0, 1.5, 0) } -- the golden heart inside

function Pip.pod(parent)
	local model = Instance.new("Model")
	model.Name = "SurprisePod"
	local base, bud = {}, {}
	for i, b in ipairs(POD) do base[i] = piece(model, b[1], b[2], b[3]) end
	bud[1] = piece(model, "ntLump", BUD[1], BUD[2])
	bud[2] = piece(model, "xmStar", V3(1.2, 1.3, 0.4), rgb(255, 214, 74))
	for k = 1, PETALS do bud[k + 2] = piece(model, "roPetal", V3(1.9, 3.4, 0.5), k % 2 == 0 and PINK or PINK2) end
	local light = Instance.new("PointLight", bud[1])
	light.Color, light.Range, light.Brightness, light.Enabled = rgb(255, 210, 120), 14, 1.6, false
	model.Parent = parent
	local pod = { model = model, base = base, bud = bud, light = light }
	local placed
	function pod.pose(cf, t, size, ready, open) -- size: 0.35 (just planted) to 1 (ready); open: 0 to 1, how far the petals have fallen apart
		if placed ~= cf then
			placed = cf
			for i, b in ipairs(POD) do base[i].CFrame = cf * b[4] end
		end
		light.Enabled = ready == true
		local breath = math.sin(t * (ready and 5 or 1.6)) * (ready and 0.05 or 0.02)
		local jump = ready and math.max(0, math.sin(t * 2.2) - 0.75) * 4 or 0 -- a restless little hop when it is full
		local at = cf * CF(0, 0.7 + jump * 0.5, 0) * ANG(math.sin(t * 21) * 0.09 * jump, ready and t * 0.4 or 0, math.sin(t * 17) * 0.09 * jump)
		local wide, tall = size * (1 - breath), size * (1 + breath)
		bud[1].Size, bud[1].CFrame = V3(BUD[1].X * wide, BUD[1].Y * tall, BUD[1].Z * wide), at * CF(0, 1.5 * tall, 0)
		bud[2].Transparency = ready and 0 or 1
		bud[2].CFrame = at * CF(0, 4.6 * tall + math.sin(t * 2.6) * 0.2, 0) * ANG(0, t * 1.4, 0)
		local lean = math.rad(-9 + breath * 60 + (open or 0) * 105)
		for k = 1, PETALS do
			local inner = k % 2 == 0
			bud[k + 2].Size = V3(1.9 * wide, 3.4 * tall, 0.5 * wide)
			bud[k + 2].CFrame = at * ANG(0, k / PETALS * math.pi * 2, 0) * CF(0, 0.25 * tall, (inner and 0.7 or 0.9) * wide) * ANG(lean, 0, 0) * CF(0, 1.7 * tall, 0)
		end
	end
	function pod.destroy() model:Destroy() end
	return pod
end

return Pip
