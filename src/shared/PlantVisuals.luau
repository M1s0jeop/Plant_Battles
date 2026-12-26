-- PlantVisuals: builds the plants of the garden: M.build(plant, stage, position, skin, look). What a plant consists of is written in PlantModels,
-- the Christmas ones in PlantSkinVisuals, and what makes one plant different from the next (colours, Mega, Tiny, shiny) in PlantLooks.
-- Pieces that may move carry the tag "PlantSway", what a rainbow plant changes "PlantRainbow"; PlantLife moves and colours them on every screen.
local RS = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Tags = game:GetService("CollectionService")
local Looks = require(RS:WaitForChild("PlantLooks"))
local Models = require(RS:WaitForChild("PlantModels"))

local M = {}

local activeScale = 1.0

local function addBlock(parent, pivotCF, offsetCF, size, color, opts)
	opts = opts or {}
	local p = Instance.new(opts.wedge and "WedgePart" or "Part")
	p.Name = opts.name or "Part"
	if activeScale ~= 1.0 then
		size = size * activeScale
		offsetCF = CFrame.new(offsetCF.Position * activeScale) * (offsetCF - offsetCF.Position)
	end
	p.Size = size
	p.Color = color
	local mat = opts.material or (opts.studs and Enum.Material.Plastic or Enum.Material.SmoothPlastic)
	p.Material = mat
	local surf = opts.studs and Enum.SurfaceType.Studs or Enum.SurfaceType.Smooth
	p.TopSurface = surf
	p.BottomSurface = surf
	if opts.studs then
		p.LeftSurface = surf
		p.RightSurface = surf
		p.FrontSurface = surf
		p.BackSurface = surf
	end
	p.Transparency = opts.transparency or 0
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = opts.castShadow == true
	p.CFrame = pivotCF * offsetCF
	p.Parent = parent
	return p
end

-- Lightweight ambient VFX for Stage 3 mature plants (+ optional subtle PointLight on Legendaries).
local function addAmbientVFX(anchorPart, colorA, colorB, opts)
	if not anchorPart then return end
	opts = opts or {}
	local pe = Instance.new("ParticleEmitter")
	pe.Name = opts.name or "PlantAmbientVFX"
	pe.Rate = opts.rate or 4
	pe.Lifetime = opts.lifetime or NumberRange.new(1.2, 2.2)
	pe.Speed = opts.speed or NumberRange.new(0.4, 1.4)
	pe.SpreadAngle = opts.spread or Vector2.new(180, 180)
	pe.Acceleration = opts.accel or Vector3.new(0, 0.3, 0)
	pe.LightEmission = opts.lightEmission or 0.8
	pe.Size = opts.size or NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.18),
		NumberSequenceKeypoint.new(0.45, 0.28),
		NumberSequenceKeypoint.new(1, 0),
	})
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.7, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	pe.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, colorA),
		ColorSequenceKeypoint.new(0.5, colorB or colorA),
		ColorSequenceKeypoint.new(1, colorA),
	})
	pe.Parent = anchorPart

	if opts.light then
		local pl = Instance.new("PointLight")
		pl.Name = "PlantAmbientGlow"
		pl.Color = opts.lightColor or colorA
		pl.Brightness = opts.lightBrightness or 1.2
		pl.Range = opts.lightRange or 10
		pl.Shadows = false
		pl.Parent = anchorPart
	end
end

------------------------------------------------------------ one plant
local WHITE = Color3.new(1, 1, 1)
local SWAY = { cap = 0.35, onion = 0, melon = 0, sun = 0.5, jawTop = 0.6, jawLow = 0.6, coco = 0.3, bunch = 0.7 } -- how much a fruit swings, 1 without an entry
local HANGS = { tomato = 0.5, kiwi = 0.6, pome = -0.5, bunch = 0, coco = 0.4, husk = 0.7 } -- where it is held, measured along its own Y
local LEAVES = { ptFeather = 1, ptHeart = 1, ptBanLeaf = 0.55, ptPalmLeaf = 0.55, ptCurl = 1.2, ptMelonLeaf = 0.7, ptOnionTop = 0.8 }

local function shape(name)
	local store = RS:FindFirstChild("PlantAssets")
	return store and store:FindFirstChild(name) or RS:WaitForChild("AbilityAssets"):WaitForChild(name)
end

-- what a shiny plant does with its fruits
local FINISH = {
	Glow = function(p, spec) p.Color, p.Material = spec.glow:Lerp(Color3.new(), 0.22), Enum.Material.Neon end, -- full brightness would only be a white blur
	Gold = function(p) p.Reflectance = 0.06 end,
	Crystal = function(p) p.Color, p.Material, p.Transparency, p.Reflectance = Color3.fromRGB(150, 226, 255), Enum.Material.Glass, 0.18, 0.2 end,
	Rainbow = function(p, _, n)
		p.Color, p.Material = Color3.fromHSV(n * 0.13 % 1, 0.62, 1), Enum.Material.SmoothPlastic
		p:SetAttribute("N", n)
		Tags:AddTag(p, "PlantRainbow")
	end,
}

local function context(model, pivot, spec, look)
	local rng = Random.new(look.seed or 1)
	local plain = not look.seed -- in the skin hall every plant shows its ordinary self
	local c = { stalk = Color3.fromRGB(96, 156, 62) }
	function c.r(a, b) return plain and (a + b) / 2 or rng:NextNumber(a, b) end
	function c.n(a, b) return plain and math.floor((a + b) / 2) or rng:NextInteger(a, b) end
	local v = c.r(0, 1)
	c.var = (plain or v < 0.46) and 1 or 1 + math.ceil((v - 0.46) / 0.54 * 9) -- one half has the ordinary colour, the rest shares the others
	local hue, warm = c.r(-0.018, 0.018), c.r(0.9, 1)
	c.tint = plain and WHITE or Color3.new(warm, 1, rng:NextNumber(0.8, 1)):Lerp(WHITE, 0.25)
	function c.leaf(k)
		if look.shiny == "Gold" and spec.gild then return Color3.fromRGB(255, 176, 40):Lerp(Color3.fromRGB(255, 226, 110), math.clamp(k, 0, 1)) end
		local h, s, val = spec.green[1]:Lerp(spec.green[2], math.clamp(k + c.r(-0.12, 0.12), 0, 1)):ToHSV()
		return Color3.fromHSV(math.clamp(h + hue, 0, 1), s, val)
	end
	function c.block(cf, size, color) return addBlock(model, pivot, cf, size, color) end
	function c.put(name, cf, size, color, shadow)
		local p = shape(name):Clone()
		size = typeof(size) == "Vector3" and size or Vector3.new(size, size, size)
		local off = p:GetAttribute("Offset") or Vector3.zero
		p.Size *= size
		p.Color = color or WHITE
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, shadow == true
		p.CFrame = pivot * cf * CFrame.new(off * size)
		if LEAVES[name] then
			p:SetAttribute("Hinge", -off * size / p.Size) -- in parts of its size, so it stays right when the plant grows
			p:SetAttribute("Sway", LEAVES[name])
			Tags:AddTag(p, "PlantSway")
		end
		p.Parent = model
		return p
	end
	local n = 0
	function c.fruit(family, cf, size, shadow, raw)
		local list = Models.Fruits[family]
		local twin = look.shiny and (look.shiny == "Gold" and list.twin:gsub("_g$", "_au") or list.twin)
		local p = c.put(twin or raw and list.raw or list[(c.var - 1) % #list + 1], cf, size, nil, shadow)
		n += 1
		if twin then FINISH[look.shiny](p, spec, n) p.Name = "Shiny" end
		local sway = SWAY[family] or 1
		if sway > 0 then
			local off = (p:GetAttribute("Offset") or Vector3.zero)
			p:SetAttribute("Hinge", (Vector3.new(0, HANGS[family] or 0, 0) - off) * (typeof(size) == "Vector3" and size or Vector3.one * size) / p.Size)
			p:SetAttribute("Sway", sway)
			Tags:AddTag(p, "PlantSway")
		end
		return p
	end
	return c
end

-- a rare plant can be seen from far away: a light and a few sparkles in its colour
local function shine(model, pivot, spec, look, tier, top)
	local kind = Looks.Shiny[look.shiny]
	local color = look.shiny == "Glow" and spec.glow or kind.color
	local at = addBlock(model, pivot, CFrame.new(0, top * 0.55, 0), Vector3.new(top * 0.5, top * 0.7, top * 0.5), color, { name = "Shine", transparency = 1 })
	addAmbientVFX(at, color, look.shiny == "Rainbow" and Color3.fromRGB(150, 210, 255) or WHITE, {
		name = "ShinySparkles", rate = 2 + tier * 1.5, lightEmission = 0.6, speed = NumberRange.new(0.1, 0.5), lifetime = NumberRange.new(0.7, 1.5), accel = Vector3.zero,
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.34), NumberSequenceKeypoint.new(1, 0) }),
		light = true, lightColor = color, lightBrightness = look.shiny == "Glow" and 0.8 or 0.35, lightRange = math.clamp(top * 0.9, 5, 12),
	})
	local e = at:FindFirstChild("ShinySparkles")
	e.Shape, e.Texture = Enum.ParticleEmitterShape.Box, "rbxasset://textures/particles/sparkles_main.dds"
	if look.shiny == "Rainbow" then
		local keys = {}
		for i = 0, 6 do keys[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6 * 0.98, 0.55, 1)) end
		e.Color = ColorSequence.new(keys)
	end
end

local SKINNED = require(script.Parent:WaitForChild("PlantSkinVisuals"))({ block = addBlock, ambient = addAmbientVFX, scale = function() return activeScale end })

function M.hasCustomVisual(plantName)
	return Models.Plants[plantName] ~= nil
end

function M.stageScale(tier, progress, look) -- look: from PlantLooks.of
	-- Quantize progress to 5% steps to cap server ScaleTo calls
	local step = math.floor(math.clamp(progress or 0, 0, 1) * 20) / 20
	local own = Looks.scale(look)
	if tier == 1 then
		return (0.86 + 0.26 * step) * own
	elseif tier == 2 then
		return (0.90 + 0.20 * step) * own
	end
	return own
end

function M.build(plantName, tier, pos, skin, look) -- skin: an id from PlantSkins, or nil for the ordinary plant. look: from PlantLooks.of, or nil
	local dressed = skin and SKINNED[skin] and SKINNED[skin][plantName]
	local spec = Models.Plants[plantName]
	assert(spec, "No plant model for " .. tostring(plantName))
	local stage = math.clamp(tier or 1, 1, 3)
	look = look or {}

	local model = Instance.new("Model")
	model.Name = "GardenPlant_" .. plantName

	local yaw = math.rad((math.floor(pos.X * 13 + pos.Z * 29)) % 360)
	local pivotCF = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)

	local pivot = Instance.new("Part")
	pivot.Name = "RootPivot"
	pivot.Size = Vector3.new(0.6, 0.2, 0.6)
	pivot.Transparency = 1
	pivot.Anchored = true
	pivot.CanCollide = false
	pivot.CanQuery = false
	pivot.CanTouch = false
	pivot.CastShadow = false
	pivot.CFrame = pivotCF
	pivot.Parent = model
	model.PrimaryPart = pivot
	model.WorldPivot = pivotCF

	local top = dressed and dressed.topOffsets[stage] or spec.top[stage]
	activeScale = dressed and dressed.sizeScale or 1
	local ok, err = pcall(function()
		if dressed then dressed.stages[stage](model, pivotCF) else spec[stage](context(model, pivotCF, spec, look)) end
		activeScale = 1
		if look.shiny then
			shine(model, pivotCF, spec, look, stage, top)
		elseif stage == 3 and not dressed then
			local at = addBlock(model, pivotCF, CFrame.new(0, top * 0.55, 0), Vector3.new(0.5, 0.5, 0.5), WHITE, { name = "VFXAnchor", transparency = 1 })
			addAmbientVFX(at, spec.air[1], spec.air[2], { name = "PlantAir", rate = spec.air[3] })
			local e = at:FindFirstChild("PlantAir")
			at.Size = Vector3.new(top * 0.45, top * 0.6, top * 0.45)
			e.Shape = Enum.ParticleEmitterShape.Box
		end
	end)
	activeScale = 1
	if not ok then error(err, 0) end
	return model, pivot, top
end

function M.playStageUpEffect(pos, tier, accentColor)
	local col = accentColor or Color3.fromRGB(200, 40, 70)
	local ring = Instance.new("Part")
	ring.Name = "PlantStageUpRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.18, 1.2, 1.2)
	ring.Color = col
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.15
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.18, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace

	local endDiam = (tier >= 3) and 8.4 or 5.8
	TweenService:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.18, endDiam, endDiam),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, 0.65)

	local puffAnchor = Instance.new("Part")
	puffAnchor.Name = "PlantStageUpPuff"
	puffAnchor.Size = Vector3.new(0.5, 0.5, 0.5)
	puffAnchor.Transparency = 1
	puffAnchor.Anchored = true
	puffAnchor.CanCollide = false
	puffAnchor.CanQuery = false
	puffAnchor.CanTouch = false
	puffAnchor.CastShadow = false
	puffAnchor.CFrame = CFrame.new(pos + Vector3.new(0, 1.6 * (tier or 1), 0))
	puffAnchor.Parent = workspace

	local emitter = Instance.new("ParticleEmitter")
	emitter.Speed = NumberRange.new(3, 8)
	emitter.Lifetime = NumberRange.new(0.6, 1.0)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.LightEmission = 0.85
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Color = ColorSequence.new(col, Color3.fromRGB(255, 214, 62))
	emitter.Enabled = false
	emitter.Parent = puffAnchor
	emitter:Emit((tier >= 3) and 22 or 14)
	Debris:AddItem(puffAnchor, 1.4)
end

function M.playWaterEffect(pos, tier)
	local ring = Instance.new("Part")
	ring.Name = "PlantWaterSplashRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.16, 1.0, 1.0)
	ring.Color = Color3.fromRGB(92, 206, 255)
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.2
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.22, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace

	local endDiam = (tier and tier >= 2) and 5.6 or 4.8
	TweenService:Create(ring, TweenInfo.new(0.48, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.16, endDiam, endDiam),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, 0.56)

	local splashAnchor = Instance.new("Part")
	splashAnchor.Name = "PlantWaterSplash"
	splashAnchor.Size = Vector3.new(0.6, 0.6, 0.6)
	splashAnchor.Transparency = 1
	splashAnchor.Anchored = true
	splashAnchor.CanCollide = false
	splashAnchor.CanQuery = false
	splashAnchor.CanTouch = false
	splashAnchor.CastShadow = false
	splashAnchor.CFrame = CFrame.new(pos + Vector3.new(0, 1.4 + 0.6 * (tier or 1), 0))
	splashAnchor.Parent = workspace

	local drops = Instance.new("ParticleEmitter")
	drops.Name = "WaterDrops"
	drops.Speed = NumberRange.new(5, 11)
	drops.Lifetime = NumberRange.new(0.45, 0.85)
	drops.SpreadAngle = Vector2.new(65, 65)
	drops.EmissionDirection = Enum.NormalId.Top
	drops.Acceleration = Vector3.new(0, -18, 0)
	drops.LightEmission = 0.55
	drops.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.26),
		NumberSequenceKeypoint.new(0.6, 0.22),
		NumberSequenceKeypoint.new(1, 0),
	})
	drops.Color = ColorSequence.new(Color3.fromRGB(108, 214, 255), Color3.fromRGB(224, 248, 255))
	drops.Enabled = false
	drops.Parent = splashAnchor
	drops:Emit(18)
	Debris:AddItem(splashAnchor, 1.1)
end

return M
