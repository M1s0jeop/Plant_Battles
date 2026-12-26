-- PlantVisuals: Unified low-poly "Grow a Garden" 3-stage plant models (zero Ball spheres).
-- Covers all 13 PlantProgression.PLANTS across Stage 1 (Sprout), Stage 2 (Growing), Stage 3 (Mature + VFX).
-- Studded Plastic soil mounds/stems/bark/stakes paired with vibrant SmoothPlastic foliage, petals, and fruits.

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local M = {}

local PALETTE = {
	-- Earth, sand & stone
	soilLight = Color3.fromRGB(116, 74, 44),
	soilDark = Color3.fromRGB(86, 52, 30),
	sandLight = Color3.fromRGB(236, 208, 146),
	sandDark = Color3.fromRGB(206, 174, 114),
	pebbleLight = Color3.fromRGB(152, 146, 138),
	pebbleDark = Color3.fromRGB(116, 112, 106),
	stakeWood = Color3.fromRGB(148, 106, 62),
	stakeDark = Color3.fromRGB(112, 78, 44),

	-- Bark & woody stems
	barkPrimary = Color3.fromRGB(132, 76, 42),
	barkDark = Color3.fromRGB(96, 52, 28),
	barkLight = Color3.fromRGB(156, 98, 56),
	palmBarkA = Color3.fromRGB(146, 102, 62),
	palmBarkB = Color3.fromRGB(118, 78, 46),

	-- Greens (vibrant unified foliage ramp)
	stemLime = Color3.fromRGB(118, 200, 62),
	stemMid = Color3.fromRGB(78, 168, 48),
	stemDark = Color3.fromRGB(52, 126, 38),
	leafBright = Color3.fromRGB(110, 206, 58),
	leafMid = Color3.fromRGB(68, 166, 48),
	leafDeep = Color3.fromRGB(44, 118, 38),
	leafTeal = Color3.fromRGB(42, 132, 64),
	mossGreen = Color3.fromRGB(92, 174, 52),

	-- Spring Onion
	onionWhite = Color3.fromRGB(242, 240, 226),
	onionCream = Color3.fromRGB(224, 232, 198),
	onionTip = Color3.fromRGB(70, 178, 62),

	-- Tomato
	tomatoRed = Color3.fromRGB(226, 42, 38),
	tomatoDeep = Color3.fromRGB(186, 28, 28),
	tomatoGreen = Color3.fromRGB(146, 202, 64),
	dewBlue = Color3.fromRGB(116, 210, 255),

	-- Vine Plant
	vineBlossom = Color3.fromRGB(218, 182, 255),
	vinePetal = Color3.fromRGB(244, 226, 255),
	vineGold = Color3.fromRGB(255, 224, 96),

	-- Kiwi Vine
	kiwiSkin = Color3.fromRGB(134, 92, 48),
	kiwiSkinDark = Color3.fromRGB(102, 68, 34),
	kiwiFlesh = Color3.fromRGB(122, 214, 54),
	kiwiCore = Color3.fromRGB(232, 244, 182),
	kiwiSeed = Color3.fromRGB(36, 30, 28),

	-- Mushroom
	mushStalk = Color3.fromRGB(242, 232, 208),
	mushCollar = Color3.fromRGB(224, 208, 176),
	mushRed = Color3.fromRGB(218, 44, 48),
	mushRedDark = Color3.fromRGB(178, 28, 34),
	mushSpot = Color3.fromRGB(250, 246, 234),
	mushGlow = Color3.fromRGB(255, 220, 118),

	-- Rose Bush
	roseCrimson = Color3.fromRGB(224, 34, 72),
	roseDeep = Color3.fromRGB(162, 18, 48),
	rosePink = Color3.fromRGB(250, 112, 152),
	roseBlush = Color3.fromRGB(255, 178, 204),
	thornDark = Color3.fromRGB(82, 46, 36),

	-- Banana Tree
	bananaYellow = Color3.fromRGB(250, 218, 46),
	bananaGold = Color3.fromRGB(234, 182, 28),
	bananaGreen = Color3.fromRGB(154, 208, 56),
	bananaTip = Color3.fromRGB(86, 62, 34),
	bananaHeart = Color3.fromRGB(142, 34, 62),

	-- Coconut Palm
	cocoBrown = Color3.fromRGB(108, 66, 38),
	cocoDark = Color3.fromRGB(76, 44, 26),
	cocoGreen = Color3.fromRGB(112, 172, 54),

	-- Walnut
	walnutHusk = Color3.fromRGB(122, 174, 46),
	walnutShell = Color3.fromRGB(168, 118, 64),
	walnutRidged = Color3.fromRGB(132, 86, 42),

	-- Watermelon
	melonGreen = Color3.fromRGB(48, 146, 52),
	melonStripe = Color3.fromRGB(24, 82, 32),
	melonLight = Color3.fromRGB(88, 186, 66),
	melonFlower = Color3.fromRGB(255, 222, 68),
	melonPink = Color3.fromRGB(246, 68, 86),

	-- Sunflower
	sunYellow = Color3.fromRGB(255, 208, 32),
	sunAmber = Color3.fromRGB(242, 158, 22),
	sunDiskDark = Color3.fromRGB(74, 44, 24),
	sunDiskMid = Color3.fromRGB(108, 66, 34),
	sunPollen = Color3.fromRGB(255, 232, 110),

	-- Venus Flytrap
	trapOuter = Color3.fromRGB(112, 208, 52),
	trapOuterDark = Color3.fromRGB(76, 162, 42),
	trapInner = Color3.fromRGB(198, 28, 88),
	trapInnerDeep = Color3.fromRGB(138, 18, 58),
	trapTooth = Color3.fromRGB(228, 246, 158),
	trapGlow = Color3.fromRGB(154, 255, 78),

	-- Pomegranate Tree
	pomRuby = Color3.fromRGB(178, 22, 54),
	pomScarlet = Color3.fromRGB(222, 38, 76),
	pomCalyx = Color3.fromRGB(116, 14, 38),
	pomSplit = Color3.fromRGB(255, 52, 98),
	pomCoral = Color3.fromRGB(248, 92, 46),
	pomGold = Color3.fromRGB(255, 214, 62),
}

--------------------------------------------------------------------------------
-- Shared Low-Poly "Grow a Garden" Geometry & VFX Helpers
--------------------------------------------------------------------------------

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

local function addMound(parent, pivotCF, width, height, opts)
	opts = opts or {}
	local cDark = opts.dark or PALETTE.soilDark
	local cLight = opts.light or PALETTE.soilLight
	local isStuds = opts.studs ~= false
	addBlock(parent, pivotCF, CFrame.new(0, height * 0.25, 0), Vector3.new(width, height, width * 0.80), cDark, {
		name = "MoundBase", studs = isStuds,
	})
	addBlock(parent, pivotCF, CFrame.new(0, height * 0.30, 0) * CFrame.Angles(0, math.rad(45), 0), Vector3.new(width * 0.80, height * 0.86, width), cLight, {
		name = "MoundCross", studs = isStuds,
	})
	if opts.cap then
		addBlock(parent, pivotCF, CFrame.new(0, height * 0.68, 0) * CFrame.Angles(0, math.rad(18), 0), Vector3.new(width * 0.58, height * 0.62, width * 0.58), cLight, {
			name = "MoundCap", studs = isStuds,
		})
	end
	if opts.pebbles ~= false then
		local r = width * 0.48
		addBlock(parent, pivotCF, CFrame.new(r, height * 0.24, r * 0.32) * CFrame.Angles(0, math.rad(24), math.rad(-10)), Vector3.new(0.32, 0.22, 0.28), PALETTE.pebbleLight, {
			name = "Pebble",
		})
		addBlock(parent, pivotCF, CFrame.new(-r * 0.92, height * 0.20, -r * 0.28) * CFrame.Angles(0, math.rad(-38), math.rad(12)), Vector3.new(0.28, 0.18, 0.24), PALETTE.pebbleDark, {
			name = "Pebble",
		})
	end
end

local function addGrassTuft(parent, pivotCF, localPos, yawDeg, scale, col)
	local s = scale or 1.0
	local rot = CFrame.new(localPos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	addBlock(parent, pivotCF, rot * CFrame.Angles(math.rad(14), 0, math.rad(-12)), Vector3.new(0.20 * s, 0.46 * s, 0.14 * s), col or PALETTE.leafBright, {
		name = "GrassTuft", wedge = true,
	})
	addBlock(parent, pivotCF, rot * CFrame.new(0.10 * s, -0.04 * s, 0.04 * s) * CFrame.Angles(math.rad(-10), math.rad(75), math.rad(18)), Vector3.new(0.18 * s, 0.36 * s, 0.12 * s), PALETTE.leafMid, {
		name = "GrassTuft", wedge = true,
	})
end

-- Connects ordered 3D local points with overlapping oriented rectangular segments (zero gaps!).
local function addSegmentedCurve(parent, pivotCF, points, startSize, endSize, colorOrFn, opts)
	opts = opts or {}
	local n = #points - 1
	local lastPart
	for i = 1, n do
		local a = points[i]
		local b = points[i + 1]
		local mid = (a + b) * 0.5
		local dir = b - a
		local len = dir.Magnitude
		if len > 0.01 then
			local t = (n == 1) and 0 or (i - 1) / (n - 1)
			local w = startSize.X + (endSize.X - startSize.X) * t
			local h = startSize.Y + (endSize.Y - startSize.Y) * t
			local col = (type(colorOrFn) == "function") and colorOrFn(i, n, t) or colorOrFn
			local overlap = opts.overlap or 1.14
			local upHint = (math.abs(dir.Unit.Y) > 0.96) and Vector3.new(0, 0, 1) or Vector3.new(0, 1, 0)
			local segCF = CFrame.lookAt(mid, b, upHint)
			if opts.rollDeg then
				segCF = segCF * CFrame.Angles(0, 0, math.rad(opts.rollDeg))
			end
			lastPart = addBlock(parent, pivotCF, segCF, Vector3.new(w, h, len * overlap), col, {
				name = (opts.name or "Seg") .. "_" .. i,
				studs = opts.studs,
				castShadow = opts.castShadow,
				material = opts.material,
			})
		end
	end
	return lastPart
end

-- Chunky beveled Grow-a-Garden fruit: core cube + 3 slightly protruding axis cubes.
local function addBeveledFruit(parent, pivotCF, localPos, sizeVec, color, opts)
	opts = opts or {}
	local rot = opts.rot or CFrame.new()
	local baseCF = CFrame.new(localPos) * rot
	local sx, sy, sz = sizeVec.X, sizeVec.Y, sizeVec.Z
	local col = color
	local colAlt = opts.altColor or color
	local studs = opts.studs == true

	local core = addBlock(parent, pivotCF, baseCF, Vector3.new(sx, sy, sz), col, {
		name = (opts.name or "Fruit") .. "_Core", studs = studs, castShadow = opts.castShadow,
	})
	addBlock(parent, pivotCF, baseCF, Vector3.new(sx * 1.16, sy * 0.70, sz * 0.70), colAlt, {
		name = (opts.name or "Fruit") .. "_BevelX", studs = studs,
	})
	addBlock(parent, pivotCF, baseCF, Vector3.new(sx * 0.70, sy * 1.16, sz * 0.70), colAlt, {
		name = (opts.name or "Fruit") .. "_BevelY", studs = studs,
	})
	addBlock(parent, pivotCF, baseCF, Vector3.new(sx * 0.70, sy * 0.70, sz * 1.16), colAlt, {
		name = (opts.name or "Fruit") .. "_BevelZ", studs = studs,
	})

	if opts.stem then
		addBlock(parent, pivotCF, baseCF * CFrame.new(0, sy * 0.68, 0), Vector3.new(sx * 0.16, sy * 0.34, sz * 0.16), opts.stemColor or PALETTE.stemDark, {
			name = "FruitStem",
		})
	end
	if opts.calyxColor then
		local calY = opts.calyxBottom and (-sy * 0.56) or (sy * 0.56)
		addBlock(parent, pivotCF, baseCF * CFrame.new(0, calY, 0), Vector3.new(sx * 0.64, sy * 0.18, sz * 0.24), opts.calyxColor, {
			name = "FruitCalyxA",
		})
		addBlock(parent, pivotCF, baseCF * CFrame.new(0, calY, 0) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(sx * 0.64, sy * 0.18, sz * 0.24), opts.calyxColor, {
			name = "FruitCalyxB",
		})
	end
	return core
end

-- Simple stepped radial blocky flower in local XY plane facing +Z (or rotated via rotCF).
local function addRadialFlower(parent, pivotCF, localPos, rotCF, petalCount, radius, petalLen, petalWid, petalCol, centerCol, opts)
	opts = opts or {}
	local baseCF = CFrame.new(localPos) * (rotCF or CFrame.new())
	addBlock(parent, pivotCF, baseCF, Vector3.new(radius * 0.96, radius * 0.96, opts.centerThick or 0.26), centerCol, {
		name = (opts.name or "Flower") .. "_Center",
	})
	for i = 1, petalCount do
		local ang = math.rad((i - 1) * (360 / petalCount))
		local pCF = baseCF * CFrame.Angles(0, 0, ang) * CFrame.new(0, radius * 0.56 + petalLen * 0.32, opts.petalZ or 0)
		local pCol = (opts.petalAltColor and (i % 2 == 0)) and opts.petalAltColor or petalCol
		addBlock(parent, pivotCF, pCF, Vector3.new(petalWid, petalLen, opts.petalThick or 0.16), pCol, {
			name = (opts.name or "Flower") .. "_Petal",
		})
	end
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

--------------------------------------------------------------------------------
-- 1. SPRING ONION (Common — Compact/Low: ~3.8 tall)
--------------------------------------------------------------------------------

local function addOnionShoot(model, pivotCF, localPos, height, bulbW, yawDeg, leanDeg)
	local base = CFrame.new(localPos) * CFrame.Angles(0, math.rad(yawDeg), math.rad(leanDeg))
	-- White studded bulb base
	addBlock(model, pivotCF, base * CFrame.new(0, bulbW * 0.42, 0), Vector3.new(bulbW, bulbW * 1.15, bulbW), PALETTE.onionWhite, {
		name = "OnionBulb", studs = true,
	})
	-- Pale cream collar transition
	addBlock(model, pivotCF, base * CFrame.new(0, bulbW * 1.18, 0), Vector3.new(bulbW * 0.78, bulbW * 0.72, bulbW * 0.78), PALETTE.onionCream, {
		name = "OnionNeck", studs = true,
	})
	-- Upper green shoot splitting into 2 crisp angled stalks
	local greenH = math.max(0.8, height - bulbW * 1.4)
	addBlock(model, pivotCF, base * CFrame.new(-bulbW * 0.14, bulbW * 1.50 + greenH * 0.46, 0) * CFrame.Angles(0, 0, math.rad(7)), Vector3.new(bulbW * 0.44, greenH, bulbW * 0.44), PALETTE.stemLime, {
		name = "OnionStalkA", studs = true,
	})
	addBlock(model, pivotCF, base * CFrame.new(bulbW * 0.16, bulbW * 1.48 + greenH * 0.36, bulbW * 0.06) * CFrame.Angles(math.rad(6), 0, math.rad(-14)), Vector3.new(bulbW * 0.36, greenH * 0.80, bulbW * 0.36), PALETTE.onionTip, {
		name = "OnionStalkB",
	})
end

local function buildSpringOnionStage1(model, pivotCF)
	addMound(model, pivotCF, 1.85, 0.38, { cap = true })
	addOnionShoot(model, pivotCF, Vector3.new(0, 0.22, 0), 1.65, 0.40, 12, 3)
end

local function buildSpringOnionStage2(model, pivotCF)
	addMound(model, pivotCF, 2.35, 0.44, { cap = false })
	addGrassTuft(model, pivotCF, Vector3.new(-0.92, 0.28, 0.55), 35, 0.85)
	addOnionShoot(model, pivotCF, Vector3.new(-0.34, 0.20, 0.12), 2.55, 0.46, 15, 7)
	addOnionShoot(model, pivotCF, Vector3.new(0.36, 0.20, -0.08), 2.30, 0.42, -32, -8)
	addOnionShoot(model, pivotCF, Vector3.new(0.05, 0.22, 0.36), 1.95, 0.36, 65, 5)
end

local function buildSpringOnionStage3(model, pivotCF)
	addMound(model, pivotCF, 2.95, 0.48, { cap = false })
	addGrassTuft(model, pivotCF, Vector3.new(-1.15, 0.30, 0.62), 28, 1.0)
	addGrassTuft(model, pivotCF, Vector3.new(1.12, 0.30, -0.58), -40, 0.95)
	local shoots = {
		{ pos = Vector3.new(0.0, 0.24, 0.0),    h = 3.65, w = 0.56, yaw = 10,  lean = 2 },
		{ pos = Vector3.new(-0.62, 0.22, 0.24), h = 3.05, w = 0.48, yaw = 42,  lean = 10 },
		{ pos = Vector3.new(0.64, 0.22, 0.18),  h = 3.15, w = 0.48, yaw = -28, lean = -11 },
		{ pos = Vector3.new(-0.36, 0.22, -0.56),h = 2.85, w = 0.44, yaw = 120, lean = 8 },
		{ pos = Vector3.new(0.42, 0.22, -0.54), h = 2.75, w = 0.44, yaw = -115,lean = -9 },
	}
	for _, sh in ipairs(shoots) do
		addOnionShoot(model, pivotCF, sh.pos, sh.h, sh.w, sh.yaw, sh.lean)
	end
	-- Crisp extra curved tip blades + glistening morning dew VFX
	local vfxAnchor = addBlock(model, pivotCF, CFrame.new(0, 2.6, 0), Vector3.new(0.4, 0.4, 0.4), PALETTE.stemLime, {
		name = "VFXAnchor", transparency = 1,
	})
	addAmbientVFX(vfxAnchor, PALETTE.dewBlue, PALETTE.leafBright, {
		name = "DewSparkles", rate = 3, speed = NumberRange.new(0.2, 0.8), accel = Vector3.new(0, -1.2, 0),
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(0.5, 0.24), NumberSequenceKeypoint.new(1, 0) }),
	})
end

--------------------------------------------------------------------------------
-- 2. TOMATO PLANT (Common — Medium studded stalk + beveled red tomatoes + dew!)
--------------------------------------------------------------------------------

local function addTomatoFruit(model, pivotCF, localPos, scale, ripenCol)
	local s = scale or 1.0
	local core = addBeveledFruit(model, pivotCF, localPos, Vector3.new(0.92 * s, 0.82 * s, 0.92 * s), ripenCol or PALETTE.tomatoRed, {
		name = "Tomato",
		altColor = (ripenCol == PALETTE.tomatoGreen) and PALETTE.tomatoGreen or PALETTE.tomatoDeep,
		calyxColor = PALETTE.leafBright,
		stem = true,
		stemColor = PALETTE.stemDark,
	})
	return core
end

local function addTomatoBranch(model, pivotCF, stemPos, sideDir, reach, fruitCol, fruitScale)
	local dir = sideDir.Unit
	local mid = stemPos + dir * (reach * 0.52) + Vector3.new(0, 0.14, 0)
	local tip = stemPos + dir * reach + Vector3.new(0, -0.06, 0)
	addSegmentedCurve(model, pivotCF, { stemPos, mid, tip }, Vector3.new(0.22, 0.22, 0.22), Vector3.new(0.14, 0.14, 0.14), PALETTE.stemMid, {
		name = "Branch", studs = true,
	})
	-- Angled paddle leaf beyond fruit
	local leafPos = tip + dir * 0.42 + Vector3.new(0, 0.10, 0)
	local look = CFrame.lookAt(leafPos, leafPos + dir) * CFrame.Angles(math.rad(-18), 0, 0)
	addBlock(model, pivotCF, look, Vector3.new(0.54, 0.14, 0.92), PALETTE.leafBright, {
		name = "TomatoLeaf",
	})
	if fruitCol then
		addTomatoFruit(model, pivotCF, tip + Vector3.new(0, -0.62 * (fruitScale or 1), 0), fruitScale or 0.92, fruitCol)
	end
end

local function buildTomatoStage1(model, pivotCF)
	addMound(model, pivotCF, 2.00, 0.40, { cap = true })
	addBlock(model, pivotCF, CFrame.new(0, 1.05, 0) * CFrame.Angles(0, 0, math.rad(4)), Vector3.new(0.32, 1.75, 0.32), PALETTE.stemMid, {
		name = "Stalk", studs = true, castShadow = true,
	})
	addBlock(model, pivotCF, CFrame.new(0.46, 1.25, 0.08) * CFrame.Angles(0, math.rad(-12), math.rad(28)), Vector3.new(0.86, 0.14, 0.44), PALETTE.leafBright, { name = "Leaf" })
	addBlock(model, pivotCF, CFrame.new(-0.48, 1.62, -0.06) * CFrame.Angles(0, math.rad(16), math.rad(-26)), Vector3.new(0.90, 0.14, 0.46), PALETTE.leafMid, { name = "Leaf" })
	addBlock(model, pivotCF, CFrame.new(0.05, 2.02, 0) * CFrame.Angles(0, math.rad(45), 0), Vector3.new(0.36, 0.32, 0.36), PALETTE.tomatoGreen, { name = "GreenBud" })
end

local function buildTomatoStage2(model, pivotCF)
	addMound(model, pivotCF, 2.45, 0.44, { cap = false })
	-- Short rustic stake beside main stalk
	addBlock(model, pivotCF, CFrame.new(-0.34, 1.95, -0.24) * CFrame.Angles(0, math.rad(8), math.rad(2)), Vector3.new(0.24, 3.65, 0.24), PALETTE.stakeWood, {
		name = "GardenStake", studs = true,
	})
	addBlock(model, pivotCF, CFrame.new(0, 2.15, 0), Vector3.new(0.38, 3.95, 0.38), PALETTE.stemMid, {
		name = "MainStalk", studs = true, castShadow = true,
	})
	addTomatoBranch(model, pivotCF, Vector3.new(0, 1.95, 0), Vector3.new(1, 0, 0.3), 1.05, PALETTE.tomatoGreen, 0.72)
	addTomatoBranch(model, pivotCF, Vector3.new(0, 2.95, 0), Vector3.new(-0.9, 0, 0.45), 1.05, PALETTE.tomatoRed, 0.78)
	addTomatoBranch(model, pivotCF, Vector3.new(0, 3.65, 0), Vector3.new(0.35, 0, -0.95), 0.92, nil, 0.7)
	addBlock(model, pivotCF, CFrame.new(0, 4.25, 0) * CFrame.Angles(math.rad(12), math.rad(25), 0), Vector3.new(0.76, 0.14, 0.56), PALETTE.leafBright, { name = "CrownLeaf" })
end

local function buildTomatoStage3(model, pivotCF)
	addMound(model, pivotCF, 3.05, 0.48, { cap = false })
	addGrassTuft(model, pivotCF, Vector3.new(-1.12, 0.30, 0.62), 24, 1.0)
	addGrassTuft(model, pivotCF, Vector3.new(1.08, 0.30, -0.72), -50, 0.95)
	-- Tall wooden support stake + horizontal twine tie
	addBlock(model, pivotCF, CFrame.new(-0.36, 2.75, -0.26), Vector3.new(0.28, 5.25, 0.28), PALETTE.stakeWood, {
		name = "GardenStake", studs = true, castShadow = true,
	})
	addBlock(model, pivotCF, CFrame.new(-0.18, 2.85, -0.13) * CFrame.Angles(0, math.rad(-35), 0), Vector3.new(0.68, 0.12, 0.14), PALETTE.stakeDark, {
		name = "TwineTie",
	})
	-- Hero tall studded stalk + companion shorter stalk
	local mainStalk = addBlock(model, pivotCF, CFrame.new(0, 3.10, 0), Vector3.new(0.46, 5.95, 0.46), PALETTE.stemMid, {
		name = "MainStalk", studs = true, castShadow = true,
	})
	addBlock(model, pivotCF, CFrame.new(0.58, 2.30, -0.32) * CFrame.Angles(math.rad(-4), 0, math.rad(-10)), Vector3.new(0.36, 4.30, 0.36), PALETTE.stemLime, {
		name = "SideStalk", studs = true, castShadow = true,
	})
	-- 5 Distinct branches carrying chunky beveled crimson tomatoes!
	addTomatoBranch(model, pivotCF, Vector3.new(0, 2.35, 0), Vector3.new(-1, 0, 0.38), 1.32, PALETTE.tomatoRed, 1.0)
	addTomatoBranch(model, pivotCF, Vector3.new(0, 3.45, 0), Vector3.new(0.25, 0, 1.0), 1.28, PALETTE.tomatoRed, 1.04)
	addTomatoBranch(model, pivotCF, Vector3.new(0, 4.55, 0), Vector3.new(-0.78, 0, -0.62), 1.24, PALETTE.tomatoRed, 0.94)
	addTomatoBranch(model, pivotCF, Vector3.new(0, 5.45, 0), Vector3.new(0.92, 0, 0.35), 1.18, PALETTE.tomatoRed, 0.88)
	addTomatoBranch(model, pivotCF, Vector3.new(0.75, 3.65, -0.42), Vector3.new(0.85, 0, -0.52), 1.10, PALETTE.tomatoRed, 0.96)
	-- Crown leaves at apex
	addBlock(model, pivotCF, CFrame.new(0.08, 6.18, 0.12) * CFrame.Angles(math.rad(16), math.rad(20), math.rad(-12)), Vector3.new(0.96, 0.16, 0.56), PALETTE.leafBright, { name = "ApexLeafA" })
	addBlock(model, pivotCF, CFrame.new(-0.22, 6.12, -0.18) * CFrame.Angles(math.rad(-18), math.rad(-35), math.rad(14)), Vector3.new(0.90, 0.16, 0.52), PALETTE.leafMid, { name = "ApexLeafB" })
	-- Signature glistening blue water-dew drips!
	addAmbientVFX(mainStalk, PALETTE.dewBlue, Color3.fromRGB(190, 236, 255), {
		name = "TomatoDew", rate = 5, speed = NumberRange.new(0.4, 1.2), accel = Vector3.new(0, -3.2, 0),
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.14), NumberSequenceKeypoint.new(0.5, 0.22), NumberSequenceKeypoint.new(1, 0) }),
	})
end

--------------------------------------------------------------------------------
-- 3. VINE PLANT (Common — Medium climbing trellis vine with lavender blossoms)
--------------------------------------------------------------------------------

local function buildVineStage1(model, pivotCF)
	addMound(model, pivotCF, 2.00, 0.40, { cap = true })
	addBlock(model, pivotCF, CFrame.new(0, 1.05, -0.08), Vector3.new(0.24, 1.95, 0.24), PALETTE.stakeWood, { name = "MiniStake", studs = true })
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(0.18, 0.26, 0.08),
		Vector3.new(0.24, 0.90, 0.14),
		Vector3.new(-0.18, 1.48, 0.16),
		Vector3.new(0.08, 2.02, 0.0),
	}, Vector3.new(0.26, 0.26, 0.26), Vector3.new(0.16, 0.16, 0.16), PALETTE.stemLime, { name = "Vine", studs = true })
	addBlock(model, pivotCF, CFrame.new(0.48, 1.08, 0.24) * CFrame.Angles(0, math.rad(-20), math.rad(28)), Vector3.new(0.84, 0.14, 0.56), PALETTE.leafBright, { name = "VineLeaf" })
	addBlock(model, pivotCF, CFrame.new(-0.48, 1.62, 0.20) * CFrame.Angles(0, math.rad(24), math.rad(-24)), Vector3.new(0.88, 0.14, 0.58), PALETTE.leafMid, { name = "VineLeaf" })
end

local function buildVineStage2(model, pivotCF)
	addMound(model, pivotCF, 2.45, 0.44, { cap = false })
	-- Simple A-post trellis
	addBlock(model, pivotCF, CFrame.new(-0.46, 2.15, 0), Vector3.new(0.26, 4.10, 0.26), PALETTE.stakeWood, { name = "PostL", studs = true })
	addBlock(model, pivotCF, CFrame.new(0.46, 2.15, 0), Vector3.new(0.26, 4.10, 0.26), PALETTE.stakeWood, { name = "PostR", studs = true })
	addBlock(model, pivotCF, CFrame.new(0, 2.25, 0), Vector3.new(1.30, 0.20, 0.18), PALETTE.stakeDark, { name = "Rung1", studs = true })
	addBlock(model, pivotCF, CFrame.new(0, 3.65, 0), Vector3.new(1.30, 0.20, 0.18), PALETTE.stakeDark, { name = "Rung2", studs = true })
	-- Spiraling vine
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(-0.48, 0.30, 0.20),
		Vector3.new(-0.10, 1.20, 0.36),
		Vector3.new(0.52, 2.15, 0.22),
		Vector3.new(0.08, 3.05, -0.28),
		Vector3.new(-0.54, 3.78, 0.14),
		Vector3.new(0.18, 4.35, 0.28),
	}, Vector3.new(0.32, 0.32, 0.32), Vector3.new(0.18, 0.18, 0.18), PALETTE.stemMid, { name = "Vine", studs = true, castShadow = true })
	local leaves = {
		{ Vector3.new(-0.82, 1.65, 0.42), 25, 0.92, PALETTE.leafBright },
		{ Vector3.new(0.86, 2.38, 0.38), -32, 0.98, PALETTE.leafMid },
		{ Vector3.new(-0.84, 3.35, 0.34), 38, 0.95, PALETTE.leafBright },
		{ Vector3.new(0.76, 3.92, -0.26), -40, 0.90, PALETTE.leafDeep },
	}
	for _, l in ipairs(leaves) do
		addBlock(model, pivotCF, CFrame.new(l[1]) * CFrame.Angles(math.rad(14), math.rad(l[2]), math.rad(-14)), Vector3.new(l[3], 0.16, l[3] * 0.72), l[4], { name = "VineLeaf" })
	end
	addRadialFlower(model, pivotCF, Vector3.new(0.78, 2.85, 0.44), CFrame.Angles(math.rad(-18), math.rad(25), 0), 4, 0.26, 0.34, 0.22, PALETTE.vineBlossom, PALETTE.vineGold)
	addRadialFlower(model, pivotCF, Vector3.new(-0.62, 4.02, 0.40), CFrame.Angles(math.rad(-22), math.rad(-20), 0), 4, 0.24, 0.32, 0.20, PALETTE.vinePetal, PALETTE.vineGold)
end

local function buildVineStage3(model, pivotCF)
	addMound(model, pivotCF, 3.10, 0.48, { cap = false })
	addGrassTuft(model, pivotCF, Vector3.new(-1.18, 0.30, 0.56), 25, 1.0)
	addGrassTuft(model, pivotCF, Vector3.new(1.18, 0.30, -0.48), -35, 0.95)
	-- Tall wooden lattice ladder trellis
	addBlock(model, pivotCF, CFrame.new(-0.68, 2.85, 0), Vector3.new(0.32, 5.45, 0.32), PALETTE.stakeWood, { name = "PostL", studs = true, castShadow = true })
	addBlock(model, pivotCF, CFrame.new(0.68, 2.85, 0), Vector3.new(0.32, 5.45, 0.32), PALETTE.stakeWood, { name = "PostR", studs = true, castShadow = true })
	for _, y in ipairs({ 1.65, 3.05, 4.45, 5.45 }) do
		addBlock(model, pivotCF, CFrame.new(0, y, 0), Vector3.new(1.86, 0.22, 0.22), PALETTE.stakeDark, { name = "Rung", studs = true })
	end
	-- Twin curling studded climbing vines
	local vfxAnchor = addSegmentedCurve(model, pivotCF, {
		Vector3.new(-0.68, 0.30, 0.24),
		Vector3.new(-0.20, 1.35, 0.44),
		Vector3.new(0.76, 2.40, 0.30),
		Vector3.new(0.24, 3.50, -0.34),
		Vector3.new(-0.78, 4.55, 0.26),
		Vector3.new(0.10, 5.65, 0.36),
		Vector3.new(0.95, 5.20, 0.42),
	}, Vector3.new(0.38, 0.38, 0.38), Vector3.new(0.18, 0.18, 0.18), function(i)
		return (i % 2 == 0) and PALETTE.stemLime or PALETTE.stemMid
	end, { name = "VineA", studs = true, castShadow = true })
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(0.68, 0.30, -0.22),
		Vector3.new(0.15, 1.50, -0.40),
		Vector3.new(-0.72, 2.75, -0.28),
		Vector3.new(-0.18, 3.95, 0.38),
		Vector3.new(0.78, 4.95, 0.24),
		Vector3.new(0.32, 6.08, 0.08),
	}, Vector3.new(0.34, 0.34, 0.34), Vector3.new(0.16, 0.16, 0.16), PALETTE.stemMid, { name = "VineB", studs = true })
	-- Lush angled foliage clusters along trellis
	local foliage = {
		{ Vector3.new(-1.12, 1.95, 0.48), 22, 1.15, PALETTE.leafBright },
		{ Vector3.new(1.18, 2.65, 0.46), -30, 1.20, PALETTE.leafMid },
		{ Vector3.new(-1.16, 3.55, -0.42), 38, 1.18, PALETTE.leafDeep },
		{ Vector3.new(1.16, 4.18, -0.36), -40, 1.15, PALETTE.leafBright },
		{ Vector3.new(-1.18, 4.90, 0.42), 20, 1.22, PALETTE.leafBright },
		{ Vector3.new(1.22, 5.18, 0.40), -24, 1.16, PALETTE.leafMid },
		{ Vector3.new(0.05, 5.88, 0.44), 12, 1.24, PALETTE.leafBright },
	}
	for _, f in ipairs(foliage) do
		addBlock(model, pivotCF, CFrame.new(f[1]) * CFrame.Angles(math.rad(14), math.rad(f[2]), math.rad(-14)), Vector3.new(f[3], 0.18, f[3] * 0.72), f[4], { name = "VineLeaf" })
	end
	-- 4 Proud lavender-white blossoms
	addRadialFlower(model, pivotCF, Vector3.new(-0.98, 2.48, 0.62), CFrame.Angles(math.rad(-18), math.rad(-25), 0), 4, 0.28, 0.38, 0.24, PALETTE.vineBlossom, PALETTE.vineGold)
	addRadialFlower(model, pivotCF, Vector3.new(1.06, 3.45, 0.56), CFrame.Angles(math.rad(-14), math.rad(30), 0), 4, 0.28, 0.38, 0.24, PALETTE.vinePetal, PALETTE.vineGold)
	addRadialFlower(model, pivotCF, Vector3.new(-0.96, 5.38, 0.52), CFrame.Angles(math.rad(-26), math.rad(-18), 0), 4, 0.30, 0.40, 0.24, PALETTE.vineBlossom, PALETTE.vineGold)
	addRadialFlower(model, pivotCF, Vector3.new(0.45, 6.26, 0.24), CFrame.Angles(math.rad(-48), math.rad(10), 0), 4, 0.28, 0.38, 0.22, PALETTE.vinePetal, PALETTE.vineGold)

	addAmbientVFX(vfxAnchor, PALETTE.vineBlossom, PALETTE.leafBright, {
		name = "VinePollen", rate = 4, speed = NumberRange.new(0.3, 1.0),
	})
end

--------------------------------------------------------------------------------
-- 4. KIWI VINE (Common — Medium T-bar pergola vine with fuzzy kiwis + sliced hero)
--------------------------------------------------------------------------------

local function addKiwiFruit(model, pivotCF, localPos, scale, showSlice)
	local s = scale or 1.0
	addBlock(model, pivotCF, CFrame.new(localPos + Vector3.new(0, 0.50 * s, 0)), Vector3.new(0.10 * s, 0.38 * s, 0.10 * s), PALETTE.barkDark, { name = "KiwiStem" })
	local core = addBeveledFruit(model, pivotCF, localPos, Vector3.new(0.76 * s, 0.88 * s, 0.76 * s), PALETTE.kiwiSkin, {
		name = "Kiwi", altColor = PALETTE.kiwiSkinDark, studs = true,
	})
	if showSlice then
		local horiz = Vector3.new(localPos.X, 0, localPos.Z)
		local outDir = (horiz.Magnitude > 0.05) and horiz.Unit or Vector3.new(0, 0, 1)
		local facePos = localPos + outDir * (0.44 * s)
		local faceCF = CFrame.lookAt(facePos, facePos + outDir)
		addBlock(model, pivotCF, faceCF, Vector3.new(0.58 * s, 0.64 * s, 0.10 * s), PALETTE.kiwiFlesh, { name = "KiwiFlesh" })
		addBlock(model, pivotCF, faceCF * CFrame.new(0, 0, -0.05 * s), Vector3.new(0.24 * s, 0.28 * s, 0.08 * s), PALETTE.kiwiCore, { name = "KiwiCore" })
		addBlock(model, pivotCF, faceCF * CFrame.new(0.20 * s, 0.14 * s, -0.06 * s), Vector3.new(0.08 * s, 0.08 * s, 0.06 * s), PALETTE.kiwiSeed, { name = "KiwiSeed" })
		addBlock(model, pivotCF, faceCF * CFrame.new(-0.20 * s, -0.14 * s, -0.06 * s), Vector3.new(0.08 * s, 0.08 * s, 0.06 * s), PALETTE.kiwiSeed, { name = "KiwiSeed" })
	end
	return core
end

local function buildKiwiStage1(model, pivotCF)
	addMound(model, pivotCF, 2.00, 0.40, { cap = true })
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(0, 0.26, 0),
		Vector3.new(0.14, 1.05, 0.06),
		Vector3.new(-0.10, 1.85, -0.04),
	}, Vector3.new(0.32, 0.32, 0.32), Vector3.new(0.20, 0.20, 0.20), PALETTE.barkLight, { name = "KiwiStem", studs = true })
	addBlock(model, pivotCF, CFrame.new(0.50, 1.38, 0.12) * CFrame.Angles(0, math.rad(-14), math.rad(24)), Vector3.new(0.92, 0.16, 0.72), PALETTE.leafBright, { name = "KiwiLeaf" })
	addBlock(model, pivotCF, CFrame.new(-0.52, 1.82, -0.08) * CFrame.Angles(0, math.rad(18), math.rad(-22)), Vector3.new(0.96, 0.16, 0.76), PALETTE.leafMid, { name = "KiwiLeaf" })
end

local function buildKiwiStage2(model, pivotCF)
	addMound(model, pivotCF, 2.50, 0.44, { cap = false })
	-- Wooden T-bar trellis
	addBlock(model, pivotCF, CFrame.new(0, 2.05, 0), Vector3.new(0.34, 3.85, 0.34), PALETTE.stakeWood, { name = "TPost", studs = true, castShadow = true })
	addBlock(model, pivotCF, CFrame.new(0, 3.88, 0), Vector3.new(3.10, 0.26, 0.28), PALETTE.stakeDark, { name = "TBar", studs = true })
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(0.22, 0.30, 0.22),
		Vector3.new(-0.24, 1.55, 0.24),
		Vector3.new(0.18, 2.85, -0.22),
		Vector3.new(0, 3.98, 0),
	}, Vector3.new(0.28, 0.28, 0.28), Vector3.new(0.22, 0.22, 0.22), PALETTE.barkLight, { name = "KiwiVine", studs = true })
	-- Broad canopy drape over T-bar
	local drape = {
		{ Vector3.new(0, 4.24, 0), Vector3.new(3.40, 0.46, 1.50), PALETTE.leafMid },
		{ Vector3.new(-1.12, 4.02, 0.42), Vector3.new(1.30, 0.40, 1.15), PALETTE.leafBright },
		{ Vector3.new(1.12, 4.08, -0.35), Vector3.new(1.30, 0.40, 1.15), PALETTE.leafDeep },
	}
	for _, d in ipairs(drape) do
		addBlock(model, pivotCF, CFrame.new(d[1]) * CFrame.Angles(math.rad(6), math.rad(8), 0), d[2], d[3], { name = "KiwiCanopy", castShadow = true })
	end
	addKiwiFruit(model, pivotCF, Vector3.new(-1.05, 3.22, 0.42), 0.78, false)
	addKiwiFruit(model, pivotCF, Vector3.new(1.08, 3.26, 0.35), 0.78, true)
end

local function buildKiwiStage3(model, pivotCF)
	addMound(model, pivotCF, 3.20, 0.48, { cap = false })
	addGrassTuft(model, pivotCF, Vector3.new(-1.25, 0.30, 0.62), 20, 1.0)
	addGrassTuft(model, pivotCF, Vector3.new(1.22, 0.30, -0.60), -35, 0.95)
	-- Sturdy wide wooden T-bar pergola
	addBlock(model, pivotCF, CFrame.new(0, 2.45, 0), Vector3.new(0.46, 4.65, 0.46), PALETTE.stakeWood, { name = "TPost", studs = true, castShadow = true })
	addBlock(model, pivotCF, CFrame.new(0, 4.68, 0), Vector3.new(4.35, 0.30, 0.32), PALETTE.stakeDark, { name = "TBarMain", studs = true })
	addBlock(model, pivotCF, CFrame.new(0, 4.68, 0), Vector3.new(0.32, 0.30, 3.05), PALETTE.stakeDark, { name = "TBarCross", studs = true })
	-- Twisting woody kiwi vine trunk
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(0.36, 0.30, 0.28),
		Vector3.new(-0.34, 1.65, 0.32),
		Vector3.new(0.32, 3.10, -0.28),
		Vector3.new(-0.18, 4.35, 0.22),
		Vector3.new(0, 4.82, 0),
	}, Vector3.new(0.34, 0.34, 0.34), Vector3.new(0.24, 0.24, 0.24), PALETTE.barkPrimary, { name = "KiwiTrunkVine", studs = true, castShadow = true })
	-- Lush broad pergola foliage mat (underside ~4.70 so hanging kiwis shine freely below!)
	local mats = {
		{ Vector3.new(0, 5.18, 0), Vector3.new(2.85, 0.62, 2.45), PALETTE.leafDeep },
		{ Vector3.new(-1.55, 4.98, 0.42), Vector3.new(1.85, 0.56, 1.75), PALETTE.leafMid },
		{ Vector3.new(1.55, 5.02, -0.35), Vector3.new(1.85, 0.56, 1.75), PALETTE.leafBright },
		{ Vector3.new(0.18, 5.05, 1.25), Vector3.new(2.25, 0.50, 1.45), PALETTE.leafBright },
		{ Vector3.new(-0.22, 5.05, -1.25), Vector3.new(2.20, 0.50, 1.40), PALETTE.leafMid },
		{ Vector3.new(0.0, 5.58, 0.15), Vector3.new(2.20, 0.48, 1.65), PALETTE.leafBright },
	}
	local vfxAnchor
	for i, m in ipairs(mats) do
		local blk = addBlock(model, pivotCF, CFrame.new(m[1]) * CFrame.Angles(math.rad(i % 2 == 0 and 5 or -5), math.rad(i * 12), 0), m[2], m[3], {
			name = "KiwiLeafMat_" .. i, castShadow = true,
		})
		if i == 1 then vfxAnchor = blk end
	end
	-- 5 Hanging kiwis (2 hero sliced facing outward!)
	addKiwiFruit(model, pivotCF, Vector3.new(-1.42, 4.02, 0.92), 0.96, true)
	addKiwiFruit(model, pivotCF, Vector3.new(1.45, 4.05, 0.85), 0.96, true)
	addKiwiFruit(model, pivotCF, Vector3.new(0.15, 3.92, 1.25), 0.88, false)
	addKiwiFruit(model, pivotCF, Vector3.new(-1.18, 4.08, -1.02), 0.90, false)
	addKiwiFruit(model, pivotCF, Vector3.new(1.22, 4.00, -0.95), 0.90, false)

	addAmbientVFX(vfxAnchor, PALETTE.kiwiFlesh, PALETTE.kiwiCore, {
		name = "KiwiSparkles", rate = 3, speed = NumberRange.new(0.3, 1.0),
	})
end

--------------------------------------------------------------------------------
-- 5. MUSHROOM (Rare — Compact/Low toadstool cluster + cream spots + glowing spores)
--------------------------------------------------------------------------------

local function addToadstool(model, pivotCF, localPos, stalkH, stalkW, capW, capH, leanDeg, yawDeg, withSpots)
	local base = CFrame.new(localPos) * CFrame.Angles(0, math.rad(yawDeg or 0), math.rad(leanDeg or 0))
	addBlock(model, pivotCF, base * CFrame.new(0, stalkH * 0.45, 0), Vector3.new(stalkW, stalkH, stalkW), PALETTE.mushStalk, {
		name = "MushStalk", studs = true, castShadow = true,
	})
	if withSpots then
		addBlock(model, pivotCF, base * CFrame.new(0, stalkH * 0.70, 0), Vector3.new(stalkW * 1.38, stalkH * 0.16, stalkW * 1.38), PALETTE.mushCollar, {
			name = "MushCollar",
		})
	end
	local capBaseY = stalkH * 0.92
	local capPart = addBlock(model, pivotCF, base * CFrame.new(0, capBaseY + capH * 0.36, 0), Vector3.new(capW, capH * 0.62, capW), PALETTE.mushRed, {
		name = "MushCapLower", castShadow = true,
	})
	addBlock(model, pivotCF, base * CFrame.new(0, capBaseY + capH * 0.80, 0), Vector3.new(capW * 0.74, capH * 0.50, capW * 0.74), PALETTE.mushRed, {
		name = "MushCapMid", castShadow = true,
	})
	addBlock(model, pivotCF, base * CFrame.new(0, capBaseY + capH * 1.12, 0), Vector3.new(capW * 0.42, capH * 0.28, capW * 0.42), PALETTE.mushRedDark, {
		name = "MushCapCrown",
	})
	if withSpots then
		local spots = {
			{ Vector3.new(capW * 0.30, capBaseY + capH * 0.62, capW * 0.38), Vector3.new(0.38, 0.22, 0.18) },
			{ Vector3.new(-capW * 0.32, capBaseY + capH * 0.60, capW * 0.32), Vector3.new(0.32, 0.20, 0.18) },
			{ Vector3.new(capW * 0.22, capBaseY + capH * 0.62, -capW * 0.38), Vector3.new(0.34, 0.20, 0.18) },
			{ Vector3.new(-capW * 0.26, capBaseY + capH * 0.94, 0.14), Vector3.new(0.28, 0.16, 0.28) },
			{ Vector3.new(0.18, capBaseY + capH * 1.18, -0.10), Vector3.new(0.24, 0.16, 0.24) },
		}
		for _, sp in ipairs(spots) do
			addBlock(model, pivotCF, base * CFrame.new(sp[1]), sp[2], PALETTE.mushSpot, { name = "MushSpot" })
		end
	end
	return capPart
end

local function buildMushroomStage1(model, pivotCF)
	addMound(model, pivotCF, 1.90, 0.36, { cap = true })
	addToadstool(model, pivotCF, Vector3.new(0, 0.22, 0), 0.95, 0.38, 1.05, 0.56, 4, 15, false)
	addToadstool(model, pivotCF, Vector3.new(0.54, 0.18, 0.26), 0.52, 0.22, 0.58, 0.34, -12, -25, false)
end

local function buildMushroomStage2(model, pivotCF)
	addMound(model, pivotCF, 2.55, 0.42, { cap = false })
	addGrassTuft(model, pivotCF, Vector3.new(-1.02, 0.26, 0.58), 32, 0.95)
	addToadstool(model, pivotCF, Vector3.new(-0.10, 0.20, 0), 1.85, 0.68, 2.25, 1.05, 5, 12, true)
	addToadstool(model, pivotCF, Vector3.new(0.88, 0.18, 0.46), 0.95, 0.34, 1.08, 0.54, -14, -30, false)
end

local function buildMushroomStage3(model, pivotCF)
	addMound(model, pivotCF, 3.35, 0.48, { cap = false })
	addGrassTuft(model, pivotCF, Vector3.new(-1.38, 0.30, 0.72), 20, 1.05)
	addGrassTuft(model, pivotCF, Vector3.new(1.30, 0.30, -0.78), -45, 1.0)
	local heroCap = addToadstool(model, pivotCF, Vector3.new(0, 0.24, 0), 2.55, 0.98, 3.45, 1.55, 4, 10, true)
	addToadstool(model, pivotCF, Vector3.new(1.32, 0.22, 0.64), 1.38, 0.48, 1.58, 0.76, -15, -24, true)
	addToadstool(model, pivotCF, Vector3.new(-1.26, 0.20, -0.48), 1.12, 0.40, 1.24, 0.62, 16, 40, false)
	addAmbientVFX(heroCap, PALETTE.mushGlow, PALETTE.mushSpot, {
		name = "SporeMotes", rate = 4, speed = NumberRange.new(0.3, 1.0), accel = Vector3.new(0, 0.45, 0),
	})
end

--------------------------------------------------------------------------------
-- 6. ROSE BUSH (Rare — Medium thorny emerald shrub crowned with spiral red/pink roses)
--------------------------------------------------------------------------------

local function addBlockyRose(model, pivotCF, localPos, rotCF, scale, outerCol, innerCol)
	local s = scale or 1.0
	local base = CFrame.new(localPos) * (rotCF or CFrame.new())
	addBlock(model, pivotCF, base * CFrame.Angles(0, math.rad(22), 0), Vector3.new(0.76 * s, 0.46 * s, 0.76 * s), outerCol, { name = "RoseOuter" })
	addBlock(model, pivotCF, base * CFrame.new(0, 0.16 * s, 0) * CFrame.Angles(0, math.rad(67), 0), Vector3.new(0.56 * s, 0.42 * s, 0.56 * s), innerCol, { name = "RoseMid" })
	addBlock(model, pivotCF, base * CFrame.new(0, 0.30 * s, 0) * CFrame.Angles(0, math.rad(15), 0), Vector3.new(0.30 * s, 0.32 * s, 0.30 * s), PALETTE.roseDeep, { name = "RoseCore" })
end

local function buildRoseStage1(model, pivotCF)
	addMound(model, pivotCF, 2.00, 0.38, { cap = true })
	addBlock(model, pivotCF, CFrame.new(0, 0.96, 0) * CFrame.Angles(0, 0, math.rad(5)), Vector3.new(0.28, 1.55, 0.28), PALETTE.stemDark, { name = "RoseStem", studs = true })
	addBlock(model, pivotCF, CFrame.new(0.46, 1.08, 0.08) * CFrame.Angles(0, math.rad(-10), math.rad(24)), Vector3.new(0.78, 0.14, 0.46), PALETTE.leafMid, { name = "Leaf" })
	addBlock(model, pivotCF, CFrame.new(-0.46, 1.38, -0.06) * CFrame.Angles(0, math.rad(14), math.rad(-22)), Vector3.new(0.80, 0.14, 0.48), PALETTE.leafBright, { name = "Leaf" })
	addBlockyRose(model, pivotCF, Vector3.new(-0.04, 1.80, 0), CFrame.Angles(0, 0, math.rad(6)), 0.68, PALETTE.roseCrimson, PALETTE.rosePink)
end

local function buildRoseStage2(model, pivotCF)
	addMound(model, pivotCF, 2.65, 0.44, { cap = false })
	addBlock(model, pivotCF, CFrame.new(-0.32, 1.15, 0.14) * CFrame.Angles(0, 0, math.rad(16)), Vector3.new(0.30, 1.95, 0.30), PALETTE.thornDark, { name = "WoodyStemL", studs = true })
	addBlock(model, pivotCF, CFrame.new(0.34, 1.20, -0.10) * CFrame.Angles(0, 0, math.rad(-18)), Vector3.new(0.30, 2.05, 0.30), PALETTE.thornDark, { name = "WoodyStemR", studs = true })
	local shrubs = {
		{ Vector3.new(0, 2.25, 0), Vector3.new(2.25, 1.55, 2.15), PALETTE.leafDeep },
		{ Vector3.new(-0.85, 1.95, 0.42), Vector3.new(1.55, 1.25, 1.55), PALETTE.leafMid },
		{ Vector3.new(0.88, 2.05, -0.35), Vector3.new(1.55, 1.30, 1.50), PALETTE.leafBright },
	}
	for _, sh in ipairs(shrubs) do
		addBlock(model, pivotCF, CFrame.new(sh[1]) * CFrame.Angles(math.rad(6), math.rad(22), 0), sh[2], sh[3], { name = "ShrubBlock", castShadow = true })
	end
	addBlockyRose(model, pivotCF, Vector3.new(-0.72, 2.75, 0.78), CFrame.Angles(math.rad(38), 0, math.rad(16)), 0.90, PALETTE.roseCrimson, PALETTE.rosePink)
	addBlockyRose(model, pivotCF, Vector3.new(0.76, 2.86, 0.56), CFrame.Angles(math.rad(32), 0, math.rad(-22)), 0.92, PALETTE.rosePink, PALETTE.roseBlush)
	addBlockyRose(model, pivotCF, Vector3.new(0.05, 3.16, -0.42), CFrame.Angles(math.rad(-28), 0, 0), 0.88, PALETTE.roseCrimson, PALETTE.rosePink)
end

local function buildRoseStage3(model, pivotCF)
	addMound(model, pivotCF, 3.45, 0.48, { cap = false })
	addGrassTuft(model, pivotCF, Vector3.new(-1.32, 0.30, 0.68), 32, 1.0)
	addGrassTuft(model, pivotCF, Vector3.new(1.36, 0.30, -0.58), -28, 1.0)
	-- Thorny base woody stems
	for i, ang in ipairs({ 0, 120, 240 }) do
		local cf = CFrame.Angles(0, math.rad(ang), 0) * CFrame.new(0, 1.15, 0.45) * CFrame.Angles(math.rad(18), 0, 0)
		addBlock(model, pivotCF, cf, Vector3.new(0.36, 2.05, 0.36), PALETTE.thornDark, { name = "RoseBase_" .. i, studs = true, castShadow = true })
	end
	-- Lush multi-tiered blocky emerald bush
	local blocks = {
		{ Vector3.new(0, 2.55, 0), Vector3.new(3.15, 2.15, 3.05), PALETTE.leafDeep },
		{ Vector3.new(-1.25, 2.15, 0.72), Vector3.new(2.05, 1.65, 1.95), PALETTE.leafMid },
		{ Vector3.new(1.28, 2.20, 0.68), Vector3.new(2.05, 1.65, 1.95), PALETTE.leafBright },
		{ Vector3.new(-1.18, 2.25, -0.78), Vector3.new(2.00, 1.60, 1.95), PALETTE.leafMid },
		{ Vector3.new(1.18, 2.25, -0.76), Vector3.new(2.00, 1.60, 1.95), PALETTE.leafDeep },
		{ Vector3.new(0.05, 3.55, -0.05), Vector3.new(2.25, 1.45, 2.15), PALETTE.leafBright },
	}
	local vfxAnchor
	for i, b in ipairs(blocks) do
		local blk = addBlock(model, pivotCF, CFrame.new(b[1]) * CFrame.Angles(math.rad(i * 4 - 10), math.rad(i * 22), 0), b[2], b[3], {
			name = "RoseBush_" .. i, castShadow = true,
		})
		if i == 6 then vfxAnchor = blk end
	end
	-- 7 Proud layered crimson & blush blocky roses
	local roses = {
		{ Vector3.new(0.0, 4.42, 0.12), CFrame.Angles(math.rad(12), 0, 0), 1.15, PALETTE.roseCrimson, PALETTE.rosePink },
		{ Vector3.new(-1.28, 3.22, 1.38), CFrame.Angles(math.rad(52), 0, math.rad(28)), 1.05, PALETTE.rosePink, PALETTE.roseBlush },
		{ Vector3.new(1.32, 3.26, 1.34), CFrame.Angles(math.rad(50), 0, math.rad(-26)), 1.08, PALETTE.roseCrimson, PALETTE.rosePink },
		{ Vector3.new(1.88, 2.95, -0.35), CFrame.Angles(math.rad(-10), 0, math.rad(-62)), 1.0, PALETTE.rosePink, PALETTE.roseBlush },
		{ Vector3.new(-1.86, 2.92, -0.40), CFrame.Angles(math.rad(-10), 0, math.rad(62)), 1.0, PALETTE.roseCrimson, PALETTE.rosePink },
		{ Vector3.new(-0.82, 3.45, -1.42), CFrame.Angles(math.rad(-52), 0, math.rad(18)), 1.02, PALETTE.roseCrimson, PALETTE.rosePink },
		{ Vector3.new(0.88, 3.40, -1.40), CFrame.Angles(math.rad(-50), 0, math.rad(-18)), 0.98, PALETTE.rosePink, PALETTE.roseBlush },
	}
	for _, r in ipairs(roses) do
		addBlockyRose(model, pivotCF, r[1], r[2], r[3], r[4], r[5])
	end
	addAmbientVFX(vfxAnchor, PALETTE.rosePink, PALETTE.roseCrimson, {
		name = "RosePetals", rate = 4, speed = NumberRange.new(0.4, 1.2), accel = Vector3.new(0.2, -0.6, 0.1),
	})
end

--------------------------------------------------------------------------------
-- 7. BANANA TREE (Rare — Tall tropical pseudostem + arching fronds + curved yellow bananas)
--------------------------------------------------------------------------------

local function addCurvedBanana(model, pivotCF, topPos, yawDeg, scale, color)
	local s = scale or 1.0
	local rot = CFrame.new(topPos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local pts = {
		Vector3.new(0, 0, 0),
		Vector3.new(0, -0.58 * s, 0.24 * s),
		Vector3.new(0, -1.18 * s, 0.20 * s),
		Vector3.new(0, -1.62 * s, -0.14 * s),
	}
	for i = 1, 3 do
		local a, b = pts[i], pts[i + 1]
		local mid = (a + b) * 0.5
		local len = (b - a).Magnitude
		local seg = rot * CFrame.lookAt(mid, b)
		local w = (0.38 - (i - 1) * 0.04) * s
		addBlock(model, pivotCF, seg, Vector3.new(w, w, len * 1.18), color or PALETTE.bananaYellow, {
			name = "BananaSeg_" .. i, studs = true,
		})
	end
	addBlock(model, pivotCF, rot * CFrame.new(pts[4] + Vector3.new(0, -0.06 * s, -0.06 * s)), Vector3.new(0.20 * s, 0.20 * s, 0.20 * s), PALETTE.bananaTip, {
		name = "BananaTip",
	})
end

local function addArchingFrond(model, pivotCF, origin, yawDeg, length, width, archH, droop, col)
	local rot = CFrame.new(origin) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local p0 = Vector3.new(0, 0, 0)
	local p1 = Vector3.new(0, archH, length * 0.34)
	local p2 = Vector3.new(0, archH * 0.55 - droop * 0.35, length * 0.72)
	local p3 = Vector3.new(0, -droop, length)
	local pts = { p0, p1, p2, p3 }
	for i = 1, 3 do
		local a, b = pts[i], pts[i + 1]
		local mid = (a + b) * 0.5
		local len = (b - a).Magnitude
		local w = (i == 2) and width or (width * (i == 1 and 0.80 or 0.62))
		local c = (i == 1) and PALETTE.stemLime or (col or PALETTE.leafBright)
		addBlock(model, pivotCF, rot * CFrame.lookAt(mid, b), Vector3.new(w, 0.18, len * 1.16), c, {
			name = "Frond_" .. i, castShadow = (i == 2),
		})
	end
end

local function buildBananaStage1(model, pivotCF)
	addMound(model, pivotCF, 2.15, 0.40, { cap = true })
	addBlock(model, pivotCF, CFrame.new(0, 1.05, 0), Vector3.new(0.56, 1.75, 0.56), PALETTE.stemLime, { name = "PseudoStem", studs = true, castShadow = true })
	addArchingFrond(model, pivotCF, Vector3.new(0, 1.85, 0), 25, 1.65, 0.72, 0.58, 0.25, PALETTE.leafBright)
	addArchingFrond(model, pivotCF, Vector3.new(0, 1.85, 0), -145, 1.60, 0.68, 0.55, 0.28, PALETTE.leafMid)
end

local function buildBananaStage2(model, pivotCF)
	addMound(model, pivotCF, 2.75, 0.44, { cap = false })
	addGrassTuft(model, pivotCF, Vector3.new(-1.12, 0.28, 0.62), 20, 1.0)
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(0, 0.25, 0),
		Vector3.new(0.08, 2.05, 0.04),
		Vector3.new(-0.04, 3.85, 0),
	}, Vector3.new(0.92, 0.92, 0.92), Vector3.new(0.68, 0.68, 0.68), function(i)
		return (i == 1) and PALETTE.stemMid or PALETTE.stemLime
	end, { name = "PseudoStem", studs = true, castShadow = true })
	for i, ang in ipairs({ 0, 72, 144, 216, 288 }) do
		addArchingFrond(model, pivotCF, Vector3.new(-0.04, 3.78, 0), ang, 2.85, 1.05, 0.95, 0.68, (i % 2 == 0) and PALETTE.leafMid or PALETTE.leafBright)
	end
	addCurvedBanana(model, pivotCF, Vector3.new(0.65, 3.65, 0.35), 40, 0.85, PALETTE.bananaGreen)
	addCurvedBanana(model, pivotCF, Vector3.new(0.85, 3.62, 0.12), 75, 0.82, PALETTE.bananaYellow)
end

local function buildBananaStage3(model, pivotCF)
	addMound(model, pivotCF, 3.55, 0.48, { cap = false })
	addGrassTuft(model, pivotCF, Vector3.new(-1.42, 0.30, 0.72), 25, 1.1)
	addGrassTuft(model, pivotCF, Vector3.new(1.38, 0.30, -0.68), -38, 1.05)
	-- Tall chunky studded banana pseudostem
	local stemTop = addSegmentedCurve(model, pivotCF, {
		Vector3.new(0, 0.25, 0),
		Vector3.new(0.14, 2.40, 0.08),
		Vector3.new(0.0, 4.75, 0.04),
		Vector3.new(-0.12, 6.95, 0),
	}, Vector3.new(1.26, 1.26, 1.26), Vector3.new(0.86, 0.86, 0.86), function(i)
		return (i % 2 == 1) and PALETTE.stemMid or PALETTE.stemLime
	end, { name = "PseudoStem", studs = true, castShadow = true })
	-- 6 Dramatic arching tropical paddle fronds
	for i, ang in ipairs({ 0, 60, 120, 180, 240, 300 }) do
		addArchingFrond(model, pivotCF, Vector3.new(-0.12, 6.85, 0), ang + 15, 4.15, 1.38, 1.45, 1.08, (i % 2 == 0) and PALETTE.leafMid or PALETTE.leafBright)
	end
	-- Hanging banana stalk + dramatic curved yellow banana bunch + maroon blossom heart!
	addBlock(model, pivotCF, CFrame.new(0.82, 6.08, 0.36) * CFrame.Angles(0, 0, math.rad(-25)), Vector3.new(0.28, 1.55, 0.28), PALETTE.stemDark, { name = "BunchStalk", studs = true })
	addCurvedBanana(model, pivotCF, Vector3.new(0.95, 6.22, 0.42), 55, 1.12, PALETTE.bananaYellow)
	addCurvedBanana(model, pivotCF, Vector3.new(1.18, 6.18, 0.08), 85, 1.06, PALETTE.bananaGold)
	addCurvedBanana(model, pivotCF, Vector3.new(0.80, 6.15, 0.78), 25, 1.04, PALETTE.bananaYellow)
	addCurvedBanana(model, pivotCF, Vector3.new(-0.88, 6.25, -0.45), -135, 1.02, PALETTE.bananaYellow)
	addCurvedBanana(model, pivotCF, Vector3.new(-1.05, 6.18, -0.10), -100, 0.96, PALETTE.bananaGold)
	addBlock(model, pivotCF, CFrame.new(1.12, 4.55, 0.46) * CFrame.Angles(math.rad(12), math.rad(35), 0), Vector3.new(0.46, 0.68, 0.46), PALETTE.bananaHeart, { name = "BananaHeart" })

	addAmbientVFX(stemTop, PALETTE.bananaYellow, PALETTE.leafBright, {
		name = "TropicalSparkles", rate = 4, speed = NumberRange.new(0.4, 1.2),
	})
end

--------------------------------------------------------------------------------
-- 8. COCONUT PALM (Rare — Tallest leaning ringed trunk + sandy mound + coconuts)
--------------------------------------------------------------------------------

local function buildCoconutStage1(model, pivotCF)
	addMound(model, pivotCF, 2.25, 0.40, { dark = PALETTE.sandDark, light = PALETTE.sandLight, cap = true })
	addBeveledFruit(model, pivotCF, Vector3.new(0, 0.44, 0), Vector3.new(0.76, 0.72, 0.76), PALETTE.cocoBrown, { name = "SeedCoco", altColor = PALETTE.cocoDark, studs = true })
	addArchingFrond(model, pivotCF, Vector3.new(0, 0.85, 0), 20, 1.55, 0.56, 0.72, 0.15, PALETTE.leafBright)
	addArchingFrond(model, pivotCF, Vector3.new(0, 0.85, 0), -155, 1.48, 0.54, 0.68, 0.18, PALETTE.leafMid)
end

local function buildCoconutStage2(model, pivotCF)
	addMound(model, pivotCF, 2.95, 0.46, { dark = PALETTE.sandDark, light = PALETTE.sandLight, cap = false })
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(0, 0.28, 0),
		Vector3.new(0.32, 1.75, 0.10),
		Vector3.new(0.78, 3.25, 0.16),
		Vector3.new(1.08, 4.78, 0.12),
	}, Vector3.new(0.86, 0.86, 0.86), Vector3.new(0.56, 0.56, 0.56), function(i)
		return (i % 2 == 1) and PALETTE.palmBarkA or PALETTE.palmBarkB
	end, { name = "PalmTrunk", studs = true, castShadow = true })
	for i, ang in ipairs({ 0, 72, 144, 216, 288 }) do
		addArchingFrond(model, pivotCF, Vector3.new(1.08, 4.72, 0.12), ang, 2.85, 0.84, 1.05, 0.92, (i % 2 == 0) and PALETTE.leafMid or PALETTE.leafBright)
	end
	addBeveledFruit(model, pivotCF, Vector3.new(1.36, 4.22, 0.48), Vector3.new(0.68, 0.68, 0.68), PALETTE.cocoGreen, { name = "GreenCoco", studs = true })
	addBeveledFruit(model, pivotCF, Vector3.new(0.78, 4.24, 0.42), Vector3.new(0.66, 0.66, 0.66), PALETTE.cocoBrown, { name = "BrownCoco", studs = true })
end

local function buildCoconutStage3(model, pivotCF)
	addMound(model, pivotCF, 3.85, 0.52, { dark = PALETTE.sandDark, light = PALETTE.sandLight, cap = false })
	-- Tall iconic sweeping ringed palm trunk
	local crownPos = Vector3.new(1.65, 10.60, 0.25)
	local topSeg = addSegmentedCurve(model, pivotCF, {
		Vector3.new(0, 0.28, 0),
		Vector3.new(0.25, 1.95, 0.08),
		Vector3.new(0.62, 3.65, 0.16),
		Vector3.new(1.05, 5.45, 0.22),
		Vector3.new(1.40, 7.25, 0.25),
		Vector3.new(1.58, 9.00, 0.25),
		crownPos,
	}, Vector3.new(1.18, 1.18, 1.18), Vector3.new(0.72, 0.72, 0.72), function(i)
		return (i % 2 == 1) and PALETTE.palmBarkA or PALETTE.palmBarkB
	end, { name = "PalmTrunk", studs = true, castShadow = true })
	-- 7 Graceful sweeping palm fronds
	for i, ang in ipairs({ 0, 52, 104, 156, 208, 260, 312 }) do
		addArchingFrond(model, pivotCF, crownPos + Vector3.new(0, -0.05, 0), ang, 3.75, 1.06, 1.45, 1.55, (i % 2 == 0) and PALETTE.leafMid or PALETTE.leafBright)
	end
	-- Tight hanging cluster of chunky coconuts tucked directly beneath the fronds
	local cocos = {
		{ Vector3.new(0.42, -0.62, 0.34), PALETTE.cocoBrown },
		{ Vector3.new(-0.42, -0.60, 0.32), PALETTE.cocoGreen },
		{ Vector3.new(0.05, -0.66, -0.46), PALETTE.cocoBrown },
		{ Vector3.new(0.46, -0.58, -0.26), PALETTE.cocoDark },
	}
	for _, c in ipairs(cocos) do
		addBeveledFruit(model, pivotCF, crownPos + c[1], Vector3.new(0.84, 0.84, 0.84), c[2], {
			name = "Coconut", altColor = PALETTE.cocoDark, studs = true,
		})
	end
	addAmbientVFX(topSeg, Color3.fromRGB(255, 240, 182), PALETTE.leafBright, {
		name = "BeachBreeze", rate = 3, speed = NumberRange.new(0.6, 1.5), accel = Vector3.new(0.4, -0.2, 0),
	})
end

--------------------------------------------------------------------------------
-- 9. WALNUT (Rare — Tall sturdy oak-like canopy tree with green husks & brown nuts)
--------------------------------------------------------------------------------

local function addWalnutCluster(model, pivotCF, localPos, scale, splitShell)
	local s = scale or 1.0
	addBlock(model, pivotCF, CFrame.new(localPos + Vector3.new(0, 0.42 * s, 0)), Vector3.new(0.12 * s, 0.38 * s, 0.12 * s), PALETTE.barkDark, { name = "WalnutStem" })
	local col = splitShell and PALETTE.walnutShell or PALETTE.walnutHusk
	local alt = splitShell and PALETTE.walnutRidged or PALETTE.stemMid
	addBeveledFruit(model, pivotCF, localPos, Vector3.new(0.76 * s, 0.84 * s, 0.72 * s), col, {
		name = "Walnut", altColor = alt, studs = true,
	})
end

local function buildWalnutStage1(model, pivotCF)
	addMound(model, pivotCF, 2.05, 0.40, { cap = true })
	addBlock(model, pivotCF, CFrame.new(0, 0.96, 0) * CFrame.Angles(0, 0, math.rad(-5)), Vector3.new(0.38, 1.55, 0.38), PALETTE.barkPrimary, { name = "SaplingTrunk", studs = true, castShadow = true })
	addBlock(model, pivotCF, CFrame.new(0.48, 1.48, 0.08) * CFrame.Angles(0, math.rad(-14), math.rad(28)), Vector3.new(0.95, 0.18, 0.56), PALETTE.leafBright, { name = "Leaf" })
	addBlock(model, pivotCF, CFrame.new(-0.48, 1.72, -0.06) * CFrame.Angles(0, math.rad(16), math.rad(-26)), Vector3.new(0.95, 0.18, 0.56), PALETTE.leafMid, { name = "Leaf" })
end

local function buildWalnutStage2(model, pivotCF)
	addMound(model, pivotCF, 2.70, 0.46, { cap = false })
	addBlock(model, pivotCF, CFrame.new(0, 1.45, 0), Vector3.new(0.76, 2.65, 0.76), PALETTE.barkDark, { name = "Trunk", studs = true, castShadow = true })
	addBlock(model, pivotCF, CFrame.new(-0.42, 3.05, 0.10) * CFrame.Angles(0, 0, math.rad(24)), Vector3.new(0.44, 1.75, 0.44), PALETTE.barkPrimary, { name = "ForkL", studs = true })
	addBlock(model, pivotCF, CFrame.new(0.44, 3.12, -0.08) * CFrame.Angles(0, 0, math.rad(-22)), Vector3.new(0.44, 1.85, 0.44), PALETTE.barkPrimary, { name = "ForkR", studs = true })
	local canopy = {
		{ Vector3.new(0, 4.45, 0), Vector3.new(2.45, 1.65, 2.35), PALETTE.leafMid },
		{ Vector3.new(-1.05, 4.05, 0.35), Vector3.new(1.75, 1.35, 1.65), PALETTE.leafDeep },
		{ Vector3.new(1.08, 4.12, -0.28), Vector3.new(1.75, 1.35, 1.65), PALETTE.leafBright },
	}
	for i, c in ipairs(canopy) do
		addBlock(model, pivotCF, CFrame.new(c[1]) * CFrame.Angles(0, math.rad(i * 18), 0), c[2], c[3], { name = "Canopy_" .. i, castShadow = true })
	end
	addWalnutCluster(model, pivotCF, Vector3.new(-0.98, 3.02, 0.68), 0.78, true)
	addWalnutCluster(model, pivotCF, Vector3.new(1.02, 3.08, 0.56), 0.78, false)
end

local function buildWalnutStage3(model, pivotCF)
	addMound(model, pivotCF, 3.70, 0.52, { cap = false })
	-- Flared root buttresses
	for _, ang in ipairs({ 45, 135, 225, 315 }) do
		local cf = CFrame.Angles(0, math.rad(ang), 0) * CFrame.new(0, 0.38, 1.05) * CFrame.Angles(math.rad(-50), 0, 0)
		addBlock(model, pivotCF, cf, Vector3.new(0.58, 1.10, 0.68), PALETTE.barkDark, { name = "Root", wedge = true })
	end
	-- Sturdy broad walnut trunk + 4 stout boughs
	addBlock(model, pivotCF, CFrame.new(0, 1.85, 0), Vector3.new(1.48, 3.45, 1.48), PALETTE.barkDark, { name = "TrunkLower", studs = true, castShadow = true })
	addBlock(model, pivotCF, CFrame.new(-0.08, 3.95, 0) * CFrame.Angles(0, 0, math.rad(-4)), Vector3.new(1.18, 1.95, 1.18), PALETTE.barkPrimary, { name = "TrunkUpper", studs = true, castShadow = true })
	for i, ang in ipairs({ 40, 130, 220, 310 }) do
		local cf = CFrame.Angles(0, math.rad(ang), 0) * CFrame.new(0, 5.15, 0.92) * CFrame.Angles(math.rad(36), 0, 0)
		addBlock(model, pivotCF, cf, Vector3.new(0.56, 2.35, 0.56), PALETTE.barkPrimary, { name = "Bough_" .. i, studs = true, castShadow = true })
	end
	-- Broad oak-like layered blocky canopy (underside ~5.35 so hanging walnuts read clearly!)
	local canopy = {
		{ Vector3.new(0, 6.75, 0), Vector3.new(3.25, 1.85, 3.15), PALETTE.leafDeep },
		{ Vector3.new(-1.68, 6.28, 1.18), Vector3.new(2.25, 1.65, 2.15), PALETTE.leafMid },
		{ Vector3.new(1.68, 6.32, 1.14), Vector3.new(2.25, 1.65, 2.15), PALETTE.leafBright },
		{ Vector3.new(-1.62, 6.38, -1.16), Vector3.new(2.20, 1.60, 2.10), PALETTE.leafDeep },
		{ Vector3.new(1.62, 6.35, -1.14), Vector3.new(2.20, 1.60, 2.10), PALETTE.leafMid },
		{ Vector3.new(0, 8.05, 0.08), Vector3.new(2.85, 1.75, 2.65), PALETTE.leafBright },
		{ Vector3.new(0.10, 9.05, -0.05), Vector3.new(1.95, 1.25, 1.85), PALETTE.leafBright },
	}
	local vfxAnchor
	for i, c in ipairs(canopy) do
		local blk = addBlock(model, pivotCF, CFrame.new(c[1]) * CFrame.Angles(math.rad(i % 2 == 0 and 4 or -4), math.rad(i * 19), 0), c[2], c[3], {
			name = "WalnutCanopy_" .. i, castShadow = true,
		})
		if i == 6 then vfxAnchor = blk end
	end
	-- 6 Hanging walnuts (mix of ripe golden-brown shells & split green husks)
	local nuts = {
		{ Vector3.new(-1.68, 5.02, 1.38), true },
		{ Vector3.new(1.65, 5.06, 1.32), false },
		{ Vector3.new(0.18, 4.95, 1.76), true },
		{ Vector3.new(-1.55, 5.08, -1.30), false },
		{ Vector3.new(1.58, 5.05, -1.28), true },
		{ Vector3.new(2.58, 6.82, 0.30), false },
	}
	for _, n in ipairs(nuts) do
		addWalnutCluster(model, pivotCF, n[1], 0.96, n[2])
	end
	addAmbientVFX(vfxAnchor, PALETTE.walnutShell, PALETTE.leafBright, {
		name = "WalnutMotes", rate = 3, speed = NumberRange.new(0.3, 1.0), accel = Vector3.new(0.15, -0.5, 0),
	})
end

--------------------------------------------------------------------------------
-- 10. WATERMELON (Legendary — Wide low creeping vine + giant striped blocky melons!)
--------------------------------------------------------------------------------

local function addStripedMelon(model, pivotCF, localPos, scale, yawDeg)
	local s = scale or 1.0
	local rot = CFrame.Angles(0, math.rad(yawDeg or 0), 0)
	local base = CFrame.new(localPos) * rot
	local core = addBeveledFruit(model, pivotCF, localPos, Vector3.new(1.92 * s, 1.62 * s, 1.92 * s), PALETTE.melonGreen, {
		name = "Watermelon", altColor = PALETTE.melonGreen, rot = rot, studs = true, castShadow = true,
	})
	-- Signature Grow-a-Garden dark green vertical/block stripes hugging sides
	for _, ang in ipairs({ 0, 90 }) do
		addBlock(model, pivotCF, base * CFrame.Angles(0, math.rad(ang), 0), Vector3.new(2.26 * s, 0.34 * s, 0.56 * s), PALETTE.melonStripe, {
			name = "MelonStripe",
		})
		addBlock(model, pivotCF, base * CFrame.Angles(0, math.rad(ang), 0) * CFrame.new(0, 0.48 * s, 0), Vector3.new(1.78 * s, 0.24 * s, 0.48 * s), PALETTE.melonLight, {
			name = "MelonHighlight",
		})
	end
	-- Curly top vine stem
	addBlock(model, pivotCF, base * CFrame.new(0, 1.08 * s, 0) * CFrame.Angles(0, 0, math.rad(16)), Vector3.new(0.22 * s, 0.46 * s, 0.22 * s), PALETTE.stemDark, {
		name = "MelonStem", studs = true,
	})
	return core
end

local function buildWatermelonStage1(model, pivotCF)
	addMound(model, pivotCF, 2.35, 0.38, { cap = false })
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(-0.85, 0.24, 0.15),
		Vector3.new(0, 0.32, 0),
		Vector3.new(0.95, 0.24, -0.18),
	}, Vector3.new(0.24, 0.24, 0.24), Vector3.new(0.18, 0.18, 0.18), PALETTE.stemLime, { name = "MelonVine", studs = true })
	addBlock(model, pivotCF, CFrame.new(-0.48, 0.44, 0.32) * CFrame.Angles(math.rad(10), math.rad(22), 0), Vector3.new(0.86, 0.16, 0.72), PALETTE.leafBright, { name = "MelonLeaf" })
	addBlock(model, pivotCF, CFrame.new(0.54, 0.46, -0.32) * CFrame.Angles(math.rad(-8), math.rad(-28), 0), Vector3.new(0.88, 0.16, 0.74), PALETTE.leafMid, { name = "MelonLeaf" })
	addRadialFlower(model, pivotCF, Vector3.new(0.08, 0.56, 0.08), CFrame.Angles(math.rad(-80), 0, 0), 4, 0.20, 0.26, 0.18, PALETTE.melonFlower, PALETTE.sunAmber)
end

local function buildWatermelonStage2(model, pivotCF)
	addMound(model, pivotCF, 3.35, 0.42, { cap = false })
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(-1.55, 0.26, 0.55),
		Vector3.new(-0.55, 0.32, 0.15),
		Vector3.new(0.65, 0.30, -0.25),
		Vector3.new(1.62, 0.24, -0.58),
	}, Vector3.new(0.28, 0.28, 0.28), Vector3.new(0.18, 0.18, 0.18), PALETTE.stemMid, { name = "MelonVine", studs = true })
	addStripedMelon(model, pivotCF, Vector3.new(0.15, 1.02, 0.10), 0.72, 18)
	addBlock(model, pivotCF, CFrame.new(-1.22, 0.50, 0.72) * CFrame.Angles(math.rad(12), math.rad(30), 0), Vector3.new(1.18, 0.18, 0.94), PALETTE.leafBright, { name = "MelonLeaf" })
	addBlock(model, pivotCF, CFrame.new(1.32, 0.48, -0.68) * CFrame.Angles(math.rad(-10), math.rad(-35), 0), Vector3.new(1.15, 0.18, 0.92), PALETTE.leafMid, { name = "MelonLeaf" })
	addRadialFlower(model, pivotCF, Vector3.new(-1.05, 0.64, -0.58), CFrame.Angles(math.rad(-75), 0, 0), 4, 0.22, 0.28, 0.18, PALETTE.melonFlower, PALETTE.sunAmber)
end

local function buildWatermelonStage3(model, pivotCF)
	addMound(model, pivotCF, 4.45, 0.46, { cap = false })
	-- Wide sprawling studded creeping melon vines!
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(-2.25, 0.26, 0.95),
		Vector3.new(-0.95, 0.34, 0.30),
		Vector3.new(0.45, 0.32, -0.18),
		Vector3.new(2.15, 0.26, -0.95),
	}, Vector3.new(0.34, 0.34, 0.34), Vector3.new(0.22, 0.22, 0.22), PALETTE.stemMid, { name = "VineMain", studs = true })
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(-0.40, 0.30, 0.10),
		Vector3.new(-0.75, 0.28, -1.25),
		Vector3.new(-1.42, 0.24, -1.95),
	}, Vector3.new(0.28, 0.28, 0.28), Vector3.new(0.18, 0.18, 0.18), PALETTE.stemLime, { name = "VineSide", studs = true })
	-- Hero colossal striped melon + companion medium melon!
	local hero = addStripedMelon(model, pivotCF, Vector3.new(-0.45, 1.48, 0.35), 1.18, 16)
	addStripedMelon(model, pivotCF, Vector3.new(1.52, 0.98, -0.62), 0.72, -32)
	-- Lush broad melon leaves + bright yellow blossoms
	local leaves = {
		{ Vector3.new(-2.05, 0.52, 1.25), 24, 1.45, PALETTE.leafBright },
		{ Vector3.new(0.85, 0.52, 1.55), -18, 1.38, PALETTE.leafMid },
		{ Vector3.new(-1.48, 0.50, -1.68), 42, 1.42, PALETTE.leafMid },
		{ Vector3.new(2.18, 0.48, 0.75), -40, 1.32, PALETTE.leafBright },
	}
	for _, lf in ipairs(leaves) do
		addBlock(model, pivotCF, CFrame.new(lf[1]) * CFrame.Angles(math.rad(10), math.rad(lf[2]), 0), Vector3.new(lf[3], 0.20, lf[3] * 0.80), lf[4], { name = "MelonLeaf" })
	end
	addRadialFlower(model, pivotCF, Vector3.new(0.72, 0.72, 1.48), CFrame.Angles(math.rad(-72), 0, 0), 5, 0.24, 0.30, 0.20, PALETTE.melonFlower, PALETTE.sunAmber)
	addRadialFlower(model, pivotCF, Vector3.new(-1.68, 0.68, -1.35), CFrame.Angles(math.rad(-72), 0, 0), 5, 0.22, 0.28, 0.18, PALETTE.melonFlower, PALETTE.sunAmber)

	addAmbientVFX(hero, PALETTE.melonPink, PALETTE.melonLight, {
		name = "MelonJuicySparkles", rate = 4, speed = NumberRange.new(0.4, 1.2),
	})
end

--------------------------------------------------------------------------------
-- 11. SUNFLOWER (Legendary — Towering studded stalk + iconic golden petal halo + PointLight!)
--------------------------------------------------------------------------------

local function addSunflowerHead(model, pivotCF, localPos, radius, petalCount, tiltDeg)
	local base = CFrame.new(localPos) * CFrame.Angles(math.rad(tiltDeg or -18), 0, 0)
	-- Green calyx backing disk so rear view looks finished!
	addBlock(model, pivotCF, base * CFrame.new(0, 0, -0.34), Vector3.new(radius * 1.42, radius * 1.42, 0.42), PALETTE.stemDark, {
		name = "SunCalyx",
	})
	-- Stepped octagonal dark-chocolate seed disk (2 crossed blocks)
	local disk = addBlock(model, pivotCF, base * CFrame.new(0, 0, 0.08), Vector3.new(radius * 1.18, radius * 1.18, 0.56), PALETTE.sunDiskDark, {
		name = "SunSeedDisk", castShadow = true,
	})
	addBlock(model, pivotCF, base * CFrame.new(0, 0, 0.16) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(radius * 1.06, radius * 1.06, 0.46), PALETTE.sunDiskMid, {
		name = "SunSeedInner",
	})
	-- Bold double-ring radial golden blocky petals!
	local pLen = radius * 0.92
	local pWid = radius * 0.40
	for i = 1, petalCount do
		local ang = math.rad((i - 1) * (360 / petalCount))
		local zOff = (i % 2 == 0) and -0.10 or 0.04
		local col = (i % 2 == 0) and PALETTE.sunAmber or PALETTE.sunYellow
		local pCF = base * CFrame.Angles(0, 0, ang) * CFrame.new(0, radius * 0.58 + pLen * 0.44, zOff)
		addBlock(model, pivotCF, pCF, Vector3.new(pWid, pLen, 0.22), col, {
			name = "SunPetal_" .. i, castShadow = true,
		})
	end
	return disk
end

local function buildSunflowerStage1(model, pivotCF)
	addMound(model, pivotCF, 2.15, 0.40, { cap = true })
	addBlock(model, pivotCF, CFrame.new(0, 1.02, 0) * CFrame.Angles(0, 0, math.rad(4)), Vector3.new(0.42, 1.65, 0.42), PALETTE.stemLime, { name = "SunStalk", studs = true, castShadow = true })
	addBlock(model, pivotCF, CFrame.new(0.56, 1.25, 0.08) * CFrame.Angles(0, math.rad(-10), math.rad(26)), Vector3.new(1.02, 0.16, 0.78), PALETTE.leafBright, { name = "SunLeaf" })
	addBlock(model, pivotCF, CFrame.new(-0.56, 1.50, -0.06) * CFrame.Angles(0, math.rad(14), math.rad(-26)), Vector3.new(1.00, 0.16, 0.76), PALETTE.leafMid, { name = "SunLeaf" })
	addBlock(model, pivotCF, CFrame.new(-0.04, 1.98, 0.05) * CFrame.Angles(math.rad(-14), 0, 0), Vector3.new(0.68, 0.68, 0.46), PALETTE.sunYellow, { name = "SunBud" })
end

local function buildSunflowerStage2(model, pivotCF)
	addMound(model, pivotCF, 2.75, 0.46, { cap = false })
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(0, 0.26, 0),
		Vector3.new(0.08, 2.35, 0.06),
		Vector3.new(-0.04, 4.45, 0.18),
	}, Vector3.new(0.54, 0.54, 0.54), Vector3.new(0.38, 0.38, 0.38), PALETTE.stemLime, { name = "SunStalk", studs = true, castShadow = true })
	for i, l in ipairs({
		{ Vector3.new(0.86, 1.75, 0.12), -14, 24, PALETTE.leafBright },
		{ Vector3.new(-0.88, 2.65, -0.08), 16, -24, PALETTE.leafMid },
		{ Vector3.new(0.82, 3.45, 0.20), -18, 20, PALETTE.leafBright },
	}) do
		addBlock(model, pivotCF, CFrame.new(l[1]) * CFrame.Angles(0, math.rad(l[2]), math.rad(l[3])), Vector3.new(1.38, 0.18, 1.02), l[4], { name = "SunLeaf_" .. i })
	end
	addSunflowerHead(model, pivotCF, Vector3.new(-0.04, 4.65, 0.38), 1.02, 10, -22)
end

local function buildSunflowerStage3(model, pivotCF)
	addMound(model, pivotCF, 3.55, 0.52, { cap = false })
	addGrassTuft(model, pivotCF, Vector3.new(-1.38, 0.32, 0.72), 25, 1.05)
	addGrassTuft(model, pivotCF, Vector3.new(1.36, 0.32, -0.66), -35, 1.05)
	-- Towering sturdy studded stalk curving slightly toward sun!
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(0, 0.28, 0),
		Vector3.new(0.14, 2.75, 0.08),
		Vector3.new(0.0, 5.45, 0.20),
		Vector3.new(-0.08, 8.15, 0.48),
	}, Vector3.new(0.76, 0.76, 0.76), Vector3.new(0.50, 0.50, 0.50), function(i)
		return (i % 2 == 1) and PALETTE.stemMid or PALETTE.stemLime
	end, { name = "SunStalk", studs = true, castShadow = true })
	-- 6 Bold alternating heart-like leaf paddles
	local leaves = {
		{ Vector3.new(1.22, 2.25, 0.18), -12, 22, 1.92, PALETTE.leafBright },
		{ Vector3.new(-1.26, 3.35, -0.10), 16, -24, 1.98, PALETTE.leafMid },
		{ Vector3.new(1.28, 4.55, 0.28), -20, 20, 1.95, PALETTE.leafBright },
		{ Vector3.new(-1.24, 5.75, 0.08), 22, -22, 1.88, PALETTE.leafMid },
		{ Vector3.new(1.12, 6.85, 0.42), -14, 18, 1.72, PALETTE.leafBright },
		{ Vector3.new(-1.05, 7.25, 0.36), 18, -18, 1.62, PALETTE.leafBright },
	}
	for i, l in ipairs(leaves) do
		addBlock(model, pivotCF, CFrame.new(l[1]) * CFrame.Angles(math.rad(12), math.rad(l[2]), math.rad(l[3])), Vector3.new(l[4], 0.22, l[4] * 0.76), l[5], { name = "SunLeaf_" .. i, castShadow = true })
	end
	-- Massive iconic golden sunflower head (radius 1.78 -> ~6.2 total blossom width!)
	local disk = addSunflowerHead(model, pivotCF, Vector3.new(-0.08, 8.38, 0.86), 1.68, 12, -24)
	addAmbientVFX(disk, PALETTE.sunPollen, PALETTE.sunYellow, {
		name = "SunPollenGlow", rate = 5, speed = NumberRange.new(0.4, 1.3),
		light = true, lightColor = PALETTE.sunYellow, lightBrightness = 1.25, lightRange = 12,
	})
end

--------------------------------------------------------------------------------
-- 12. VENUS FLYTRAP (Legendary — Dramatic hinged toothed crimson-jaw traps + PointLight!)
--------------------------------------------------------------------------------

local function addFlytrapHead(model, pivotCF, origin, yawDeg, headScale, jawOpenDeg)
	local s = headScale or 1.0
	local openRad = math.rad(jawOpenDeg or 32)
	local base = CFrame.new(origin) * CFrame.Angles(0, math.rad(yawDeg), math.rad(-18))

	-- Lower jaw (green shell outside, crimson throat inside)
	local lowCF = base * CFrame.Angles(openRad, 0, 0)
	local jaw = addBlock(model, pivotCF, lowCF * CFrame.new(0, 0, 0.65 * s), Vector3.new(1.58 * s, 0.34 * s, 1.38 * s), PALETTE.trapOuter, { name = "TrapLowerShell", castShadow = true })
	addBlock(model, pivotCF, lowCF * CFrame.new(0, 0.16 * s, 0.65 * s), Vector3.new(1.36 * s, 0.14 * s, 1.18 * s), PALETTE.trapInner, { name = "TrapLowerMaw" })

	-- Upper jaw (green shell outside, deep crimson throat inside)
	local upCF = base * CFrame.Angles(-openRad, 0, 0)
	addBlock(model, pivotCF, upCF * CFrame.new(0, 0, 0.65 * s), Vector3.new(1.58 * s, 0.34 * s, 1.38 * s), PALETTE.trapOuterDark, { name = "TrapUpperShell", castShadow = true })
	addBlock(model, pivotCF, upCF * CFrame.new(0, -0.16 * s, 0.65 * s), Vector3.new(1.36 * s, 0.14 * s, 1.18 * s), PALETTE.trapInnerDeep, { name = "TrapUpperMaw" })

	-- Sharp iconic pale-lime wedge teeth ringing front rim!
	for _, xOff in ipairs({ -0.56, -0.18, 0.18, 0.56 }) do
		addBlock(model, pivotCF, lowCF * CFrame.new(xOff * s, 0.36 * s, 1.24 * s), Vector3.new(0.16 * s, 0.44 * s, 0.18 * s), PALETTE.trapTooth, {
			name = "LowerTooth", wedge = true,
		})
		addBlock(model, pivotCF, upCF * CFrame.new(xOff * s, -0.36 * s, 1.24 * s) * CFrame.Angles(math.rad(180), 0, 0), Vector3.new(0.16 * s, 0.44 * s, 0.18 * s), PALETTE.trapTooth, {
			name = "UpperTooth", wedge = true,
		})
	end
	return jaw
end

local function buildFlytrapStage1(model, pivotCF)
	addMound(model, pivotCF, 2.15, 0.40, { cap = true })
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(0, 0.24, 0),
		Vector3.new(0.10, 0.92, 0.12),
		Vector3.new(0.0, 1.48, 0.34),
	}, Vector3.new(0.38, 0.22, 0.38), Vector3.new(0.28, 0.20, 0.28), PALETTE.stemLime, { name = "Petiole", studs = true })
	addFlytrapHead(model, pivotCF, Vector3.new(0, 1.48, 0.34), 0, 0.68, 28)
end

local function buildFlytrapStage2(model, pivotCF)
	addMound(model, pivotCF, 2.85, 0.44, { cap = false })
	-- Rosette base leaves
	for _, ang in ipairs({ 0, 120, 240 }) do
		addBlock(model, pivotCF, CFrame.Angles(0, math.rad(ang), 0) * CFrame.new(0, 0.46, 0.92) * CFrame.Angles(math.rad(12), 0, 0), Vector3.new(0.76, 0.18, 1.65), PALETTE.leafMid, { name = "BaseLeaf" })
	end
	-- Main hero stalk + secondary smaller stalk
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(0, 0.30, 0),
		Vector3.new(-0.22, 1.75, 0.22),
		Vector3.new(0.05, 3.35, 0.52),
	}, Vector3.new(0.56, 0.34, 0.56), Vector3.new(0.38, 0.26, 0.38), PALETTE.stemLime, { name = "HeroNeck", studs = true, castShadow = true })
	addFlytrapHead(model, pivotCF, Vector3.new(0.05, 3.35, 0.52), 18, 0.96, 36)

	addSegmentedCurve(model, pivotCF, {
		Vector3.new(0.28, 0.30, -0.18),
		Vector3.new(0.95, 1.25, -0.45),
		Vector3.new(1.18, 2.15, -0.25),
	}, Vector3.new(0.42, 0.26, 0.42), Vector3.new(0.30, 0.20, 0.30), PALETTE.stemMid, { name = "SideNeck", studs = true })
	addFlytrapHead(model, pivotCF, Vector3.new(1.18, 2.15, -0.25), -58, 0.72, 26)
end

local function buildFlytrapStage3(model, pivotCF)
	addMound(model, pivotCF, 3.65, 0.50, { cap = false })
	-- Bold spreading rosette petioles
	for i, ang in ipairs({ 0, 90, 180, 270 }) do
		addBlock(model, pivotCF, CFrame.Angles(0, math.rad(ang + 25), 0) * CFrame.new(0, 0.54, 1.25) * CFrame.Angles(math.rad(14), 0, 0), Vector3.new(0.96, 0.22, 2.15), (i % 2 == 0) and PALETTE.leafDeep or PALETTE.leafMid, { name = "RosetteLeaf_" .. i })
	end
	-- Tall towering central apex head + 2 flanking snapping heads!
	addSegmentedCurve(model, pivotCF, {
		Vector3.new(0, 0.34, 0),
		Vector3.new(-0.34, 2.20, 0.22),
		Vector3.new(0.06, 4.15, 0.48),
		Vector3.new(0.10, 5.25, 0.78),
	}, Vector3.new(0.76, 0.46, 0.76), Vector3.new(0.46, 0.30, 0.46), PALETTE.stemLime, { name = "AlphaNeck", studs = true, castShadow = true })
	local heroJaw = addFlytrapHead(model, pivotCF, Vector3.new(0.10, 5.25, 0.78), 10, 1.26, 38)

	addSegmentedCurve(model, pivotCF, {
		Vector3.new(-0.35, 0.34, 0.15),
		Vector3.new(-1.35, 1.75, 0.45),
		Vector3.new(-1.72, 3.25, 0.28),
	}, Vector3.new(0.56, 0.34, 0.56), Vector3.new(0.36, 0.24, 0.36), PALETTE.stemMid, { name = "LeftNeck", studs = true, castShadow = true })
	addFlytrapHead(model, pivotCF, Vector3.new(-1.72, 3.25, 0.28), 72, 0.92, 30)

	addSegmentedCurve(model, pivotCF, {
		Vector3.new(0.42, 0.34, -0.22),
		Vector3.new(1.42, 1.80, -0.35),
		Vector3.new(1.75, 3.45, -0.18),
	}, Vector3.new(0.56, 0.34, 0.56), Vector3.new(0.36, 0.24, 0.36), PALETTE.stemMid, { name = "RightNeck", studs = true, castShadow = true })
	addFlytrapHead(model, pivotCF, Vector3.new(1.75, 3.45, -0.18), -65, 0.94, 34)

	addAmbientVFX(heroJaw, PALETTE.trapGlow, PALETTE.trapInner, {
		name = "NectarLureGlow", rate = 5, speed = NumberRange.new(0.4, 1.1),
		light = true, lightColor = PALETTE.trapGlow, lightBrightness = 1.15, lightRange = 11,
	})
end

--------------------------------------------------------------------------------
-- 13. POMEGRANATE TREE (Legendary — Harmonized Grow-a-Garden low-poly fruiting tree!)
--------------------------------------------------------------------------------

local function addPomegranateFruit(parent, pivotCF, localPos, scale, variantColor, hasRubySplit)
	local s = scale or 1.0
	local bodyCol = variantColor or PALETTE.pomRuby
	local tilt = CFrame.Angles(math.rad(8), 0, math.rad(-6))

	addBlock(parent, pivotCF, CFrame.new(localPos + Vector3.new(0, 0.50 * s, 0)), Vector3.new(0.12 * s, 0.44 * s, 0.12 * s), PALETTE.barkDark, { name = "FruitStem" })
	addBlock(parent, pivotCF, CFrame.new(localPos) * tilt, Vector3.new(0.76 * s, 0.72 * s, 0.76 * s), bodyCol, { name = "PomegranateBody", studs = true })
	addBlock(parent, pivotCF, CFrame.new(localPos) * tilt * CFrame.Angles(0, math.rad(45), 0), Vector3.new(0.76 * s, 0.62 * s, 0.76 * s), bodyCol, { name = "PomegranateBelly" })
	addBlock(parent, pivotCF, CFrame.new(localPos + Vector3.new(0, -0.43 * s, 0)) * tilt * CFrame.Angles(0, math.rad(22), 0), Vector3.new(0.42 * s, 0.22 * s, 0.42 * s), PALETTE.pomCalyx, { name = "FruitCalyx" })

	if hasRubySplit then
		local horiz = Vector3.new(localPos.X, 0, localPos.Z)
		local outDir = (horiz.Magnitude > 0.05) and horiz.Unit or Vector3.new(0, 0, 1)
		local jewelLocal = localPos + outDir * (0.40 * s)
		local jewelCF = CFrame.lookAt(jewelLocal, jewelLocal + outDir)
		addBlock(parent, pivotCF, jewelCF * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(0.32 * s, 0.32 * s, 0.12 * s), PALETTE.pomSplit, {
			name = "RubySplitCore", material = Enum.Material.Neon,
		})
	end
end

local function addPomBlossom(parent, pivotCF, localPos, rotAngles, scale)
	local s = scale or 1.0
	local baseCF = CFrame.new(localPos) * (rotAngles or CFrame.new())
	addBlock(parent, pivotCF, baseCF * CFrame.Angles(0, math.rad(45), 0), Vector3.new(0.44 * s, 0.20 * s, 0.44 * s), PALETTE.pomCoral, { name = "BlossomPetals" })
	addBlock(parent, pivotCF, baseCF * CFrame.new(0, 0.08 * s, 0), Vector3.new(0.20 * s, 0.24 * s, 0.20 * s), PALETTE.pomGold, { name = "BlossomCenter" })
end

local function buildPomegranateStage1(model, pivotCF)
	addMound(model, pivotCF, 2.05, 0.42, { cap = true })
	addBlock(model, pivotCF, CFrame.new(0, 0.76, 0) * CFrame.Angles(0, 0, math.rad(5)), Vector3.new(0.34, 1.08, 0.34), PALETTE.barkPrimary, { name = "StemLower", studs = true, castShadow = true })
	addBlock(model, pivotCF, CFrame.new(-0.06, 1.56, 0) * CFrame.Angles(0, math.rad(12), math.rad(-6)), Vector3.new(0.25, 0.96, 0.25), PALETTE.barkLight, { name = "StemUpper", studs = true, castShadow = true })
	addBlock(model, pivotCF, CFrame.new(0.42, 1.32, 0.05) * CFrame.Angles(0, math.rad(-12), math.rad(28)), Vector3.new(0.90, 0.18, 0.44), PALETTE.leafBright, { name = "SproutLeaf" })
	addBlock(model, pivotCF, CFrame.new(-0.44, 1.80, -0.05) * CFrame.Angles(0, math.rad(16), math.rad(-32)), Vector3.new(0.94, 0.18, 0.44), PALETTE.leafBright, { name = "SproutLeaf" })
	addBlock(model, pivotCF, CFrame.new(0.02, 1.94, 0.36) * CFrame.Angles(math.rad(30), math.rad(8), 0), Vector3.new(0.40, 0.18, 0.78), PALETTE.leafMid, { name = "SproutLeaf" })
	addBlock(model, pivotCF, CFrame.new(0, 2.04, 0) * CFrame.Angles(0, math.rad(45), 0), Vector3.new(0.24, 0.14, 0.24), PALETTE.pomCalyx, { name = "ApexCalyx" })
	addBlock(model, pivotCF, CFrame.new(0, 2.20, 0) * CFrame.Angles(math.rad(15), math.rad(45), math.rad(10)), Vector3.new(0.36, 0.32, 0.36), PALETTE.pomScarlet, { name = "ApexBud" })
	addBlock(model, pivotCF, CFrame.new(0, 2.42, 0) * CFrame.Angles(0, math.rad(22), 0), Vector3.new(0.16, 0.16, 0.16), PALETTE.pomGold, { name = "ApexCrown" })
end

local function buildPomegranateStage2(model, pivotCF)
	addMound(model, pivotCF, 2.55, 0.46, { cap = false })
	addGrassTuft(model, pivotCF, Vector3.new(0.85, 0.30, -0.70), 35, 0.95)
	addGrassTuft(model, pivotCF, Vector3.new(-0.92, 0.30, 0.58), -50, 0.95)
	addBlock(model, pivotCF, CFrame.new(0, 0.90, 0), Vector3.new(0.66, 1.65, 0.66), PALETTE.barkDark, { name = "TrunkLower", studs = true, castShadow = true })
	addBlock(model, pivotCF, CFrame.new(0.04, 1.95, 0) * CFrame.Angles(0, 0, math.rad(-4)), Vector3.new(0.54, 1.25, 0.54), PALETTE.barkPrimary, { name = "TrunkMid", studs = true, castShadow = true })
	addBlock(model, pivotCF, CFrame.new(-0.46, 3.12, 0.14) * CFrame.Angles(math.rad(-6), 0, math.rad(26)), Vector3.new(0.38, 1.95, 0.38), PALETTE.barkPrimary, { name = "ForkLeft", studs = true, castShadow = true })
	addBlock(model, pivotCF, CFrame.new(0.48, 3.18, 0.10) * CFrame.Angles(math.rad(-4), 0, math.rad(-25)), Vector3.new(0.38, 2.00, 0.38), PALETTE.barkPrimary, { name = "ForkRight", studs = true, castShadow = true })
	addBlock(model, pivotCF, CFrame.new(0.02, 3.05, -0.40) * CFrame.Angles(math.rad(-22), 0, math.rad(4)), Vector3.new(0.32, 1.60, 0.32), PALETTE.barkLight, { name = "ForkRear", studs = true, castShadow = true })
	local leaves = {
		{ Vector3.new(0.0, 4.95, 0.0), CFrame.Angles(math.rad(6), math.rad(22), math.rad(-5)), Vector3.new(1.75, 1.45, 1.75), PALETTE.leafBright },
		{ Vector3.new(-1.02, 4.35, 0.42), CFrame.Angles(math.rad(-8), math.rad(38), math.rad(10)), Vector3.new(1.55, 1.35, 1.55), PALETTE.leafMid },
		{ Vector3.new(1.02, 4.45, 0.35), CFrame.Angles(math.rad(10), math.rad(-28), math.rad(-8)), Vector3.new(1.55, 1.35, 1.55), PALETTE.leafBright },
		{ Vector3.new(0.05, 4.55, -0.82), CFrame.Angles(math.rad(-12), math.rad(15), math.rad(6)), Vector3.new(1.60, 1.35, 1.55), PALETTE.leafMid },
		{ Vector3.new(-0.88, 4.02, -0.22), CFrame.Angles(math.rad(4), math.rad(52), math.rad(8)), Vector3.new(1.35, 1.15, 1.35), PALETTE.leafDeep },
		{ Vector3.new(0.90, 4.08, -0.30), CFrame.Angles(math.rad(-6), math.rad(-42), math.rad(-8)), Vector3.new(1.35, 1.15, 1.35), PALETTE.leafDeep },
		{ Vector3.new(0.10, 5.28, 0.20), CFrame.Angles(math.rad(8), math.rad(-18), math.rad(12)), Vector3.new(1.35, 1.20, 1.35), PALETTE.leafBright },
	}
	for _, lf in ipairs(leaves) do
		addBlock(model, pivotCF, CFrame.new(lf[1]) * lf[2], lf[3], lf[4], { name = "CanopyBlock", castShadow = true })
	end
	addPomBlossom(model, pivotCF, Vector3.new(1.86, 4.65, 0.72), CFrame.Angles(0, 0, math.rad(-65)), 1.05)
	addPomBlossom(model, pivotCF, Vector3.new(-1.86, 4.45, 0.70), CFrame.Angles(0, 0, math.rad(65)), 1.05)
	addPomBlossom(model, pivotCF, Vector3.new(0.32, 5.82, 0.78), CFrame.Angles(math.rad(42), 0, 0), 1.0)
	addPomegranateFruit(model, pivotCF, Vector3.new(-1.05, 3.22, 0.85), 0.72, PALETTE.pomRuby, false)
	addPomegranateFruit(model, pivotCF, Vector3.new(1.08, 3.28, 0.76), 0.72, PALETTE.pomScarlet, false)
	addPomegranateFruit(model, pivotCF, Vector3.new(-0.08, 3.22, -1.08), 0.72, PALETTE.pomRuby, false)
end

local function buildPomegranateStage3(model, pivotCF)
	addMound(model, pivotCF, 3.60, 0.48, { cap = false })
	for _, angDeg in ipairs({ 40, 130, 225, 315 }) do
		local rootCF = CFrame.Angles(0, math.rad(angDeg), 0) * CFrame.new(0, 0.36, 1.02) * CFrame.Angles(math.rad(-52), 0, 0)
		addBlock(model, pivotCF, rootCF, Vector3.new(0.56, 1.05, 0.65), PALETTE.barkDark, { name = "RootButtress", wedge = true })
	end
	addGrassTuft(model, pivotCF, Vector3.new(-1.25, 0.32, -0.82), 40, 1.05)
	addGrassTuft(model, pivotCF, Vector3.new(0.62, 0.32, 1.38), -25, 1.0)
	-- Sculpted S-curved studded bark trunk + 4 boughs
	addBlock(model, pivotCF, CFrame.new(0.0, 1.05, 0.0) * CFrame.Angles(0, 0, math.rad(6)), Vector3.new(1.50, 2.15, 1.50), PALETTE.barkDark, { name = "TrunkLower", studs = true, castShadow = true })
	addBlock(model, pivotCF, CFrame.new(-0.18, 2.90, 0.0) * CFrame.Angles(0, math.rad(8), math.rad(-9)), Vector3.new(1.24, 2.25, 1.24), PALETTE.barkPrimary, { name = "TrunkMid", studs = true, castShadow = true })
	addBlock(model, pivotCF, CFrame.new(0.05, 4.40, 0.0) * CFrame.Angles(0, math.rad(-5), math.rad(4)), Vector3.new(1.06, 1.55, 1.06), PALETTE.barkPrimary, { name = "TrunkUpper", studs = true, castShadow = true })
	local boughs = {
		{ Vector3.new(0.82, 5.45, -0.72), CFrame.Angles(math.rad(-28), 0, math.rad(-30)), Vector3.new(0.58, 2.45, 0.58) },
		{ Vector3.new(-0.85, 5.40, -0.66), CFrame.Angles(math.rad(-26), 0, math.rad(32)), Vector3.new(0.56, 2.40, 0.56) },
		{ Vector3.new(0.88, 5.50, 0.76), CFrame.Angles(math.rad(28), 0, math.rad(-32)), Vector3.new(0.60, 2.50, 0.60) },
		{ Vector3.new(-0.82, 5.35, 0.72), CFrame.Angles(math.rad(26), 0, math.rad(30)), Vector3.new(0.56, 2.35, 0.56) },
	}
	for i, b in ipairs(boughs) do
		addBlock(model, pivotCF, CFrame.new(b[1]) * b[2], b[3], PALETTE.barkPrimary, { name = "Bough_" .. i, studs = true, castShadow = true })
	end
	local canopy = {
		{ Vector3.new(0.0, 6.85, 0.0), CFrame.Angles(math.rad(4), math.rad(18), math.rad(-4)), Vector3.new(2.40, 1.85, 2.40), PALETTE.leafDeep },
		{ Vector3.new(0.08, 8.15, -0.05), CFrame.Angles(math.rad(-5), math.rad(-24), math.rad(5)), Vector3.new(2.35, 1.95, 2.35), PALETTE.leafMid },
		{ Vector3.new(-0.10, 8.95, 0.10), CFrame.Angles(math.rad(8), math.rad(36), math.rad(-6)), Vector3.new(1.85, 1.55, 1.85), PALETTE.leafBright },
		{ Vector3.new(1.52, 6.55, 1.32), CFrame.Angles(math.rad(10), math.rad(-32), math.rad(-10)), Vector3.new(1.95, 1.65, 1.95), PALETTE.leafMid },
		{ Vector3.new(-1.50, 6.45, 1.36), CFrame.Angles(math.rad(-8), math.rad(28), math.rad(10)), Vector3.new(1.95, 1.65, 1.95), PALETTE.leafMid },
		{ Vector3.new(1.48, 6.65, -1.32), CFrame.Angles(math.rad(-10), math.rad(42), math.rad(-8)), Vector3.new(1.95, 1.65, 1.95), PALETTE.leafDeep },
		{ Vector3.new(-1.52, 6.55, -1.28), CFrame.Angles(math.rad(10), math.rad(-38), math.rad(8)), Vector3.new(1.95, 1.65, 1.95), PALETTE.leafMid },
		{ Vector3.new(1.38, 7.68, 0.05), CFrame.Angles(math.rad(6), math.rad(14), math.rad(-12)), Vector3.new(1.85, 1.65, 1.85), PALETTE.leafBright },
		{ Vector3.new(-1.35, 7.72, -0.08), CFrame.Angles(math.rad(-6), math.rad(-20), math.rad(12)), Vector3.new(1.85, 1.65, 1.85), PALETTE.leafBright },
	}
	local coreCanopyPart
	for i, c in ipairs(canopy) do
		local blk = addBlock(model, pivotCF, CFrame.new(c[1]) * c[2], c[3], c[4], { name = "CanopyBlock_" .. i, castShadow = true })
		if i == 2 then coreCanopyPart = blk end
	end
	addAmbientVFX(coreCanopyPart, PALETTE.pomGold, PALETTE.pomSplit, {
		name = "PomegranateShimmer", rate = 3, speed = NumberRange.new(0.6, 1.5),
	})
	local fruits = {
		{ Vector3.new(-1.62, 5.05, 1.68), PALETTE.pomScarlet, true },
		{ Vector3.new(1.60, 5.10, 1.62), PALETTE.pomRuby, true },
		{ Vector3.new(1.92, 5.20, -1.45), PALETTE.pomScarlet, false },
		{ Vector3.new(-1.90, 5.15, -1.40), PALETTE.pomRuby, false },
		{ Vector3.new(0.15, 5.30, 2.02), PALETTE.pomRuby, false },
		{ Vector3.new(2.45, 7.10, 0.42), PALETTE.pomScarlet, false },
		{ Vector3.new(-2.40, 7.15, -0.35), PALETTE.pomRuby, false },
	}
	for _, f in ipairs(fruits) do
		addPomegranateFruit(model, pivotCF, f[1], 1.0, f[2], f[3])
	end
	addPomBlossom(model, pivotCF, Vector3.new(2.22, 8.10, 0.65), CFrame.Angles(math.rad(15), 0, math.rad(-58)), 1.05)
	addPomBlossom(model, pivotCF, Vector3.new(-2.20, 8.15, 0.60), CFrame.Angles(math.rad(12), 0, math.rad(58)), 1.05)
	addPomBlossom(model, pivotCF, Vector3.new(0.28, 9.75, 0.55), CFrame.Angles(math.rad(25), 0, math.rad(-10)), 1.05)
	addPomBlossom(model, pivotCF, Vector3.new(-0.72, 8.85, -1.25), CFrame.Angles(math.rad(-42), 0, math.rad(25)), 1.0)
	addPomBlossom(model, pivotCF, Vector3.new(0.85, 8.20, -1.65), CFrame.Angles(math.rad(-55), 0, math.rad(-20)), 1.0)
end

--------------------------------------------------------------------------------
-- Registry & Public API
--------------------------------------------------------------------------------

local BUILDERS = {
	["Spring Onion"] = {
		sizeScale = 0.58,
		topOffsets = { [1] = 1.8, [2] = 2.5, [3] = 3.3 },
		stages = { [1] = buildSpringOnionStage1, [2] = buildSpringOnionStage2, [3] = buildSpringOnionStage3 },
	},
	["Tomato Plant"] = {
		sizeScale = 0.78,
		topOffsets = { [1] = 2.3, [2] = 4.2, [3] = 6.2 },
		stages = { [1] = buildTomatoStage1, [2] = buildTomatoStage2, [3] = buildTomatoStage3 },
	},
	["Vine Plant"] = {
		sizeScale = 0.85,
		topOffsets = { [1] = 2.3, [2] = 4.2, [3] = 6.4 },
		stages = { [1] = buildVineStage1, [2] = buildVineStage2, [3] = buildVineStage3 },
	},
	["Kiwi Vine"] = {
		sizeScale = 0.88,
		topOffsets = { [1] = 2.4, [2] = 4.5, [3] = 6.2 },
		stages = { [1] = buildKiwiStage1, [2] = buildKiwiStage2, [3] = buildKiwiStage3 },
	},
	["Mushroom"] = {
		sizeScale = 0.66,
		topOffsets = { [1] = 1.8, [2] = 2.9, [3] = 4.1 },
		stages = { [1] = buildMushroomStage1, [2] = buildMushroomStage2, [3] = buildMushroomStage3 },
	},
	["Rose Bush"] = {
		sizeScale = 0.85,
		topOffsets = { [1] = 2.3, [2] = 3.8, [3] = 5.4 },
		stages = { [1] = buildRoseStage1, [2] = buildRoseStage2, [3] = buildRoseStage3 },
	},
	["Banana Tree"] = {
		sizeScale = 1.38,
		topOffsets = { [1] = 3.8, [2] = 8.4, [3] = 13.8 },
		stages = { [1] = buildBananaStage1, [2] = buildBananaStage2, [3] = buildBananaStage3 },
	},
	["Coconut Palm"] = {
		sizeScale = 1.54,
		topOffsets = { [1] = 3.8, [2] = 10.6, [3] = 19.6 },
		stages = { [1] = buildCoconutStage1, [2] = buildCoconutStage2, [3] = buildCoconutStage3 },
	},
	["Walnut"] = {
		sizeScale = 1.42,
		topOffsets = { [1] = 3.8, [2] = 8.6, [3] = 15.2 },
		stages = { [1] = buildWalnutStage1, [2] = buildWalnutStage2, [3] = buildWalnutStage3 },
	},
	["Watermelon"] = {
		sizeScale = 0.88,
		topOffsets = { [1] = 2.0, [2] = 3.2, [3] = 4.2 },
		stages = { [1] = buildWatermelonStage1, [2] = buildWatermelonStage2, [3] = buildWatermelonStage3 },
	},
	["Sunflower"] = {
		sizeScale = 1.04,
		topOffsets = { [1] = 2.9, [2] = 6.8, [3] = 12.6 },
		stages = { [1] = buildSunflowerStage1, [2] = buildSunflowerStage2, [3] = buildSunflowerStage3 },
	},
	["Venus Flytrap"] = {
		sizeScale = 1.18,
		topOffsets = { [1] = 3.0, [2] = 6.2, [3] = 9.2 },
		stages = { [1] = buildFlytrapStage1, [2] = buildFlytrapStage2, [3] = buildFlytrapStage3 },
	},
	["Pomegranate Tree"] = {
		sizeScale = 1.24,
		topOffsets = { [1] = 4.0, [2] = 8.2, [3] = 13.8 },
		stages = { [1] = buildPomegranateStage1, [2] = buildPomegranateStage2, [3] = buildPomegranateStage3 },
	},
}

local SKINNED = require(script.Parent:WaitForChild("PlantSkinVisuals"))({ block = addBlock, ambient = addAmbientVFX, scale = function() return activeScale end })

function M.hasCustomVisual(plantName)
	return BUILDERS[plantName] ~= nil
end

function M.stageScale(tier, progress)
	-- Quantize progress to 5% steps to cap server ScaleTo calls
	local step = math.floor(math.clamp(progress or 0, 0, 1) * 20) / 20
	if tier == 1 then
		return 0.86 + 0.26 * step
	elseif tier == 2 then
		return 0.90 + 0.20 * step
	end
	return 1.0
end

function M.build(plantName, tier, pos, skin) -- skin: an id from PlantSkins, or nil for the ordinary plant
	local spec = skin and SKINNED[skin] and SKINNED[skin][plantName] or BUILDERS[plantName]
	assert(spec, "No custom PlantVisuals spec for " .. tostring(plantName))
	local clampedTier = math.clamp(tier or 1, 1, 3)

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

	activeScale = spec.sizeScale or 1.0
	local ok, err = pcall(spec.stages[clampedTier], model, pivotCF)
	activeScale = 1.0
	if not ok then error(err, 0) end
	local baseTopOffset = spec.topOffsets[clampedTier] or 5.0
	return model, pivot, baseTopOffset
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
	emitter.Color = ColorSequence.new(col, PALETTE.pomGold)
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
