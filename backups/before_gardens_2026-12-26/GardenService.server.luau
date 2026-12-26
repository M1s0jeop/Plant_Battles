-- GardenService v3:
-- - Players buy Seed Packs of different rarities (Common, Rare, Legendary) at the Gardener's Shop, keep them in their bag
--   and slash them open for pieces of seeds (PackHandler, PlantProgression). Enough pieces become a seed.
-- - Seeds go into their inventory and can be freely planted anywhere in their garden with size-based spacing.
-- - Each plant grows through 3 Stages over playtime, with combat points shaving time off the next stage.
-- - Stage 1, 2, and 3 unlock the 1st, 2nd, and 3rd abilities of that plant tree.
-- - Now and then a seed becomes a Mega, a Tiny or a shiny plant (PlantLooks). Mega and Tiny help the abilities they have unlocked (refreshGifts).
-- - Plants keep growing while their owner is away, at AWAY_RATE of the normal speed (growWhileAway). PodClient shows what happened.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DSS = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local Prog = require(RS:WaitForChild("PlantProgression"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local PlantVisuals = require(RS:WaitForChild("PlantVisuals"))
local Skins = require(RS:WaitForChild("PlantSkins"))
local Looks = require(RS:WaitForChild("PlantLooks"))
local Remotes = RS:WaitForChild("GardenRemotes")
local PlantSeed = Remotes:WaitForChild("PlantSeed")
local WaterPlant = Remotes:WaitForChild("WaterPlant")
local GardenSync = Remotes:WaitForChild("GardenSync")
local RequestGarden = Remotes:WaitForChild("RequestGarden")
local ClaimGarden = Remotes:WaitForChild("ClaimGarden")
local ToggleDevMode = Remotes:FindFirstChild("ToggleDevMode")
if not ToggleDevMode then
	ToggleDevMode = Instance.new("RemoteEvent")
	ToggleDevMode.Name = "ToggleDevMode"
	ToggleDevMode.Parent = Remotes
end

-- Testing mode is only for the owner of the game. Everybody else neither sees its button (attribute "Tester", AbilityMenu) nor gets it from here.
local function isOwner(player) return game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId end
local function markOwner(player) if isOwner(player) then player:SetAttribute("Tester", true) end end
Players.PlayerAdded:Connect(markOwner)
for _, p in ipairs(Players:GetPlayers()) do markOwner(p) end

local store = DSS:GetDataStore("PlantBattles_Garden_v3")
local NUM_GARDENS = 6
local WATER_DURATION = 180 -- 3 minutes of active 2x watering boost per splash
local WATER_MULT = 2.0
local AWAY_RATE, AWAY_MAX = 0.5, 10 * 3600 -- half speed while you are gone, for up to ten hours

local DATA = {}
local DEV_SNAPSHOTS = {} -- [userId] = { nectar = number, seeds = table, plants = table, savedAt = number }
local CLAIMED = {}   -- gardenIndex -> userId
local plantIdCounter = 0

local function makePlantId(userId)
	plantIdCounter += 1
	return "p_" .. HttpService:GenerateGUID(false)
end

local function deepCopy(orig)
	if type(orig) ~= "table" then return orig end
	local copy = {}
	for k, v in pairs(orig) do
		copy[deepCopy(k)] = deepCopy(v)
	end
	return copy
end

-- garden soil beds + gate anchors + bounds
local GARDEN_BEDS = {}
local CLAIM_ANCHORS = {}
local SIGN_ANCHORS = {}
local function ensureGateAnchor(plot, name, pos)
	local a = plot:FindFirstChild(name)
	if not a then
		a = Instance.new("Part")
		a.Name = name
		a.Size = Vector3.new(2, 2, 2)
		a.Transparency = 1
		a.Anchored = true
		a.CanCollide = false
		a.CanQuery = false
		a.CanTouch = false
		a.CastShadow = false
		a.Parent = plot
	end
	a.Position = pos
	return a
end

local function indexBeds()
	local map = workspace:WaitForChild("Map", 15)
	local gardens = map and map:WaitForChild("Gardens", 15)
	if not gardens then return end
	for i = 1, NUM_GARDENS do
		local plot = gardens:FindFirstChild("Garden_" .. i)
		if plot then
			local bed = plot:FindFirstChild("SoilBed") or plot:FindFirstChild("DirtRim1") or plot:FindFirstChildWhichIsA("BasePart")
			GARDEN_BEDS[i] = bed
			if bed then
				bed.CanQuery = true
				local gateSumZ, gateCount = 0, 0
				for _, ch in ipairs(plot:GetChildren()) do
					if ch:IsA("BasePart") and ch.Name == "GatePost" then
						gateSumZ += ch.Position.Z
						gateCount += 1
					end
				end
				local gateZ = (gateCount > 0) and (gateSumZ / gateCount) or bed.Position.Z
				local isWest = bed.Position.X < 0
				local claimX = isWest and -54.2 or 54.2
				local signX = isWest and -57.6 or 57.6
				CLAIM_ANCHORS[i] = ensureGateAnchor(plot, "ClaimAnchor", Vector3.new(claimX, bed.Position.Y + 1.45, gateZ))
				SIGN_ANCHORS[i] = ensureGateAnchor(plot, "SignAnchor", Vector3.new(signX, bed.Position.Y + 11.55, gateZ))
			end
		end
	end
end
indexBeds()

local function bedBounds(idx)
	local bed = GARDEN_BEDS[idx]
	if not bed then return nil end
	local margin = 1.8
	return {
		cframe = bed.CFrame,
		halfX = bed.Size.X / 2 - margin,
		halfZ = bed.Size.Z / 2 - margin,
		topY = bed.Position.Y + bed.Size.Y / 2,
		minX = bed.Position.X - bed.Size.X / 2 + margin, maxX = bed.Position.X + bed.Size.X / 2 - margin,
		minZ = bed.Position.Z - bed.Size.Z / 2 + margin, maxZ = bed.Position.Z + bed.Size.Z / 2 - margin,
	}
end

-- Check if a world XZ is anywhere inside the claimed garden bed
local function insideBed(idx, x, z)
	local b = bedBounds(idx)
	if not b then return false end
	local lp = b.cframe:PointToObjectSpace(Vector3.new(x, b.cframe.Position.Y, z))
	if math.abs(lp.X) > b.halfX or math.abs(lp.Z) > b.halfZ then return false end
	return true
end

local function worldToFrac(idx, x, z)
	local b = bedBounds(idx)
	if not b then return 0.5, 0.5 end
	local lp = b.cframe:PointToObjectSpace(Vector3.new(x, b.cframe.Position.Y, z))
	local fx = (lp.X + b.halfX) / math.max(1, (b.halfX * 2))
	local fz = (lp.Z + b.halfZ) / math.max(1, (b.halfZ * 2))
	return math.clamp(fx, 0, 1), math.clamp(fz, 0, 1)
end

local function fracToWorld(idx, fx, fz)
	local b = bedBounds(idx)
	if not b then return 0, 0, 1.5 end
	local localX = (fx or 0.5) * (b.halfX * 2) - b.halfX
	local localZ = (fz or 0.5) * (b.halfZ * 2) - b.halfZ
	local wp = b.cframe:PointToWorldSpace(Vector3.new(localX, 0, localZ))
	return wp.X, wp.Z, b.topY
end

local function defaultData()
	return { seeds = {}, plants = {}, packs = {}, pieces = {} }
end

-- ===== unlocked abilities (starter abilities + union across all planted plants' stages) =====
local DEBUG_UNLOCK_ALL = false

local function computeUnlocked(pdata)
	local set = {}
	for _, id in ipairs(Prog.STARTER_ABILITIES or {}) do
		set[id] = true
	end
	if DEBUG_UNLOCK_ALL or pdata.devMode then
		for _, data in pairs(Prog.PLANTS) do
			for _, id in ipairs(data.abilities) do set[id] = true end
		end
		return set
	end
	for _, pl in ipairs(pdata.plants) do
		for _, id in ipairs(Prog.unlockedAbilities(pl.plant, pl.growth or 0)) do
			set[id] = true
		end
	end
	return set
end

-- ===== What the Mega and Tiny plants give: ability -> "M", "T" or "MT". Several of the same kind do not add up =====
local GIFTS = {}
local function refreshGifts(player, pdata)
	local gifts, all = {}, {}
	for _, pl in ipairs(pdata.plants) do
		local letter = pl.size == "Mega" and "M" or pl.size == "Tiny" and "T"
		if letter then
			for _, id in ipairs(Prog.unlockedAbilities(pl.plant, pl.growth or 0)) do
				local has = gifts[id] or ""
				if not has:find(letter, 1, true) then gifts[id] = letter == "M" and "M" .. has or has .. "T" end
			end
		end
	end
	for id, letters in pairs(gifts) do all[#all + 1] = id .. letters end
	table.sort(all)
	local key = table.concat(all, " ")
	local old = GIFTS[player]
	GIFTS[player] = { by = gifts, key = key }
	if (old and old.key or "") ~= key and _G.LevelChanged then _G.LevelChanged(player) end
end
_G.PlantGift = function(player, id) return GIFTS[player] and GIFTS[player].by[id] or "" end -- QuestService writes it behind the upgrades
Players.PlayerRemoving:Connect(function(player) GIFTS[player] = nil end)

local function updateSeedLeaderstat(player, pdata)
	local ls = player:FindFirstChild("leaderstats")
	local seedsVal = ls and ls:FindFirstChild("Seeds")
	if seedsVal and pdata and pdata.seeds then
		local total = 0
		for _, c in pairs(pdata.seeds) do
			total += (c or 0)
		end
		seedsVal.Value = total
	end
end

-- ===== 3-Stage World Plant Visuals =====
local plantModels = {} -- [plantId] = { model = Model, tier = number, timerLbl = TextLabel, titleLbl = TextLabel, billboard = BillboardGui, baseTopOffset = number, scale = number, isCustom = boolean }

local function stageProgress(plantName, growth)
	local tier = Prog.tierForGrowth(plantName, growth or 0)
	if tier >= Prog.MAX_TIER then return 1 end
	local thresholds = Prog.getThresholds(plantName)
	local startT = thresholds[tier] or 0
	local nextT = thresholds[tier + 1] or startT
	if nextT <= startT then return 1 end
	return math.clamp(((growth or 0) - startT) / (nextT - startT), 0, 1)
end

local function getPlantEffectiveRate(plantName, wateredLeft)
	local weatherMult, autoWaters, pausesWaterDecay, wDef = 1.0, false, false, nil
	if _G.GetWeatherGardenMultiplier then
		weatherMult, autoWaters, pausesWaterDecay, wDef = _G.GetWeatherGardenMultiplier(plantName)
	end
	local isWatered = autoWaters or ((wateredLeft or 0) > 0)
	local totalMult = (isWatered and WATER_MULT or 1.0) * (weatherMult or 1.0)
	return totalMult, isWatered, autoWaters, pausesWaterDecay, wDef
end

local function formatPlantTimerText(plantName, growth, wateredLeft)
	local tier = Prog.tierForGrowth(plantName, growth)
	if tier >= Prog.MAX_TIER then
		return "✨ STAGE 3 (MAX)", Color3.fromRGB(255, 230, 90)
	end
	local rem = Prog.timeRemaining(plantName, growth)
	local totalMult, isWatered, autoWaters, _, wDef = getPlantEffectiveRate(plantName, wateredLeft)
	if totalMult > 1.01 then
		local badge = "💧"
		if wDef and wDef.id and wDef.id ~= "Clear" and (autoWaters or (wDef.gardenMult and wDef.gardenMult > 1.0)) then
			badge = wDef.icon or "✨"
		end
		return string.format("%s %.1fx • %s", badge, totalMult, Prog.formatDuration(rem)),
			isWatered and Color3.fromRGB(116, 228, 255) or Color3.fromRGB(255, 226, 118)
	end
	return "⏳ Next Stage: " .. Prog.formatDuration(rem), Color3.fromRGB(220, 245, 220)
end

local function ensureWaterFX(rootAdornee, isWatered)
	local fx = rootAdornee:FindFirstChild("WateredDewVFX")
	if not fx then
		fx = Instance.new("ParticleEmitter")
		fx.Name = "WateredDewVFX"
		fx.Rate = 4
		fx.Lifetime = NumberRange.new(0.8, 1.3)
		fx.Speed = NumberRange.new(0.6, 1.6)
		fx.SpreadAngle = Vector2.new(120, 120)
		fx.Acceleration = Vector3.new(0, -3.5, 0)
		fx.LightEmission = 0.65
		fx.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.22),
			NumberSequenceKeypoint.new(0.6, 0.18),
			NumberSequenceKeypoint.new(1, 0),
		})
		fx.Color = ColorSequence.new(Color3.fromRGB(108, 214, 255), Color3.fromRGB(218, 246, 255))
		fx.Parent = rootAdornee
	end
	fx.Enabled = isWatered == true
	return fx
end

local function ensureWaterPrompt(rootAdornee, ownerId, plantId, plantName, tier)
	local existing = rootAdornee:FindFirstChild("WaterPrompt")
	if tier >= Prog.MAX_TIER then
		if existing then existing:Destroy() end
		return nil
	end
	if not existing then
		existing = Instance.new("ProximityPrompt")
		existing.Name = "WaterPrompt"
		existing.ActionText = "Water"
		existing.ObjectText = plantName
		existing.KeyboardKeyCode = Enum.KeyCode.E
		existing.HoldDuration = 0.12
		existing.MaxActivationDistance = 12
		existing.RequiresLineOfSight = false
		existing.Style = Enum.ProximityPromptStyle.Custom
		existing.Parent = rootAdornee
	end
	existing:SetAttribute("OwnerUserId", ownerId)
	existing:SetAttribute("PlantId", plantId)
	existing:SetAttribute("PlantName", plantName)
	return existing
end

local function buildPlantVisual(plant, growth, pos, wateredLeft, ownerId, plantId, look)
	local info = Prog.PLANTS[plant] or {}
	local tier = Prog.tierForGrowth(plant, growth or 0)
	local plantColor = info.color or Color3.fromRGB(120, 200, 120)

	local model, rootAdornee, baseTopOffset, initialScale, isCustom
	if PlantVisuals.hasCustomVisual(plant) then
		isCustom = true
		model, rootAdornee, baseTopOffset = PlantVisuals.build(plant, tier, pos, ownerId and Skins.of(ownerId, plant), look)
		initialScale = PlantVisuals.stageScale(tier, stageProgress(plant, growth), look)
		if math.abs(initialScale - 1) > 0.005 then
			model:ScaleTo(initialScale)
		end
	else
		isCustom = false
		initialScale = 1
		local radius = Prog.getRadius(plant)

		model = Instance.new("Model")
		model.Name = "GardenPlant_" .. plant

		-- Subtle soil mound base sized to the stage
		local moundDiam = math.min(radius * 1.4, 1.4 + tier * 0.7)
		local mound = Instance.new("Part")
		mound.Name = "Mound"
		mound.Shape = Enum.PartType.Cylinder
		mound.Anchored = true; mound.CanCollide = false; mound.CanQuery = false
		mound.Size = Vector3.new(0.45, moundDiam, moundDiam)
		mound.Color = Color3.fromRGB(92, 62, 38)
		mound.Material = Enum.Material.Ground
		mound.CFrame = CFrame.new(pos + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
		mound.Parent = model

		-- Stem / Trunk (grows taller and thicker each stage)
		local stemH = (tier == 1 and 1.6) or (tier == 2 and 3.1) or 4.8
		local stemW = (tier == 1 and 0.45) or (tier == 2 and 0.75) or 1.15
		local stem = Instance.new("Part")
		stem.Name = "Stem"
		stem.Anchored = true; stem.CanCollide = false; stem.CanQuery = false
		stem.Size = Vector3.new(stemW, stemH, stemW)
		stem.Color = (tier == 3 and Color3.fromRGB(85, 130, 55)) or Color3.fromRGB(70, 155, 60)
		stem.Material = Enum.Material.SmoothPlastic
		stem.CFrame = CFrame.new(pos + Vector3.new(0, stemH / 2, 0))
		stem.Parent = model
		model.PrimaryPart = stem
		rootAdornee = stem

		if tier == 1 then
			-- STAGE 1: Cute Sprout (2 angled leaves + small bud)
			for side = -1, 1, 2 do
				local leaf = Instance.new("Part")
				leaf.Name = "SproutLeaf"
				leaf.Anchored = true; leaf.CanCollide = false; leaf.CanQuery = false
				leaf.Size = Vector3.new(0.9, 0.25, 0.5)
				leaf.Color = Color3.fromRGB(95, 200, 85)
				leaf.Material = Enum.Material.SmoothPlastic
				leaf.CFrame = CFrame.new(pos + Vector3.new(side * 0.45, stemH * 0.75, 0)) * CFrame.Angles(0, 0, math.rad(side * 25))
				leaf.Parent = model
			end
			local bud = Instance.new("Part")
			bud.Name = "Canopy"
			bud.Shape = Enum.PartType.Ball
			bud.Anchored = true; bud.CanCollide = false; bud.CanQuery = false
			bud.Size = Vector3.new(1.1, 1.1, 1.1)
			bud.Color = plantColor
			bud.Material = Enum.Material.SmoothPlastic
			bud.CFrame = CFrame.new(pos + Vector3.new(0, stemH + 0.35, 0))
			bud.Parent = model
		elseif tier == 2 then
			-- STAGE 2: Medium Bush / Growing Sapling with side leaves & budding fruits
			local canopy = Instance.new("Part")
			canopy.Name = "Canopy"
			canopy.Shape = Enum.PartType.Ball
			canopy.Anchored = true; canopy.CanCollide = false; canopy.CanQuery = false
			canopy.Size = Vector3.new(2.7, 2.4, 2.7)
			canopy.Color = Color3.fromRGB(65, 165, 65)
			canopy.Material = Enum.Material.SmoothPlastic
			canopy.CFrame = CFrame.new(pos + Vector3.new(0, stemH + 0.5, 0))
			canopy.Parent = model

			for i = 1, 2 do
				local ang = math.rad(i * 180 + 35)
				local fruit = Instance.new("Part")
				fruit.Name = "BudFruit"
				fruit.Shape = Enum.PartType.Ball
				fruit.Anchored = true; fruit.CanCollide = false; fruit.CanQuery = false
				fruit.Size = Vector3.new(1.0, 1.0, 1.0)
				fruit.Color = plantColor
				fruit.Material = Enum.Material.SmoothPlastic
				fruit.CFrame = CFrame.new(pos + Vector3.new(math.cos(ang) * 1.1, stemH + 0.7, math.sin(ang) * 1.1))
				fruit.Parent = model
			end
		else
			-- STAGE 3: Full-Grown Lush Plant with layered canopy & glowing fruits/bloom
			local mainCanopy = Instance.new("Part")
			mainCanopy.Name = "Canopy"
			mainCanopy.Shape = Enum.PartType.Ball
			mainCanopy.Anchored = true; mainCanopy.CanCollide = false; mainCanopy.CanQuery = false
			mainCanopy.Size = Vector3.new(4.0, 3.5, 4.0)
			mainCanopy.Color = Color3.fromRGB(55, 155, 55)
			mainCanopy.Material = Enum.Material.SmoothPlastic
			mainCanopy.CFrame = CFrame.new(pos + Vector3.new(0, stemH + 0.8, 0))
			mainCanopy.Parent = model

			for i = 1, 4 do
				local ang = math.rad(i * 90)
				local fruit = Instance.new("Part")
				fruit.Name = "RipeFruit"
				fruit.Shape = Enum.PartType.Ball
				fruit.Anchored = true; fruit.CanCollide = false; fruit.CanQuery = false
				fruit.Size = Vector3.new(1.3, 1.3, 1.3)
				fruit.Color = plantColor
				fruit.Material = Enum.Material.Neon
				fruit.CFrame = CFrame.new(pos + Vector3.new(math.cos(ang) * 1.65, stemH + 0.9, math.sin(ang) * 1.65))
				fruit.Parent = model
			end

			local crown = Instance.new("Part")
			crown.Name = "CrownBloom"
			crown.Shape = Enum.PartType.Ball
			crown.Anchored = true; crown.CanCollide = false; crown.CanQuery = false
			crown.Size = Vector3.new(1.6, 1.6, 1.6)
			crown.Color = plantColor
			crown.Material = Enum.Material.SmoothPlastic
			crown.CFrame = CFrame.new(pos + Vector3.new(0, stemH + 2.5, 0))
			crown.Parent = model
		end

		baseTopOffset = stemH + (tier == 1 and 1.8 or (tier == 2 and 2.6 or 3.8))
	end

	-- Overhead BillboardGui showing Plant Name, Stage (1..3), and Live Timer
	local bb = Instance.new("BillboardGui")
	bb.Name = "PlantBillboard"
	bb.Size = UDim2.new(0, (look.size or look.shiny) and 210 or 150, 0, 44)
	bb.StudsOffset = Vector3.new(0, baseTopOffset * initialScale, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 55
	bb.Adornee = rootAdornee
	bb.Parent = rootAdornee

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name = "TitleLabel"
	titleLbl.Size = UDim2.new(1, 0, 0.55, 0)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = (info.icon or "🌱") .. " " .. Looks.title(look.size, look.shiny, plant) .. " [S" .. tier .. "/3]"
	titleLbl.TextScaled = true
	titleLbl.Font = Enum.Font.GothamBlack
	titleLbl.TextColor3 = Looks.color(look.size, look.shiny) or plantColor
	titleLbl.TextStrokeTransparency = 0.25
	titleLbl.Parent = bb

	local timerText, timerColor = formatPlantTimerText(plant, growth or 0, wateredLeft)
	local timerLbl = Instance.new("TextLabel")
	timerLbl.Name = "TimerLabel"
	timerLbl.Size = UDim2.new(1, 0, 0.45, 0)
	timerLbl.Position = UDim2.new(0, 0, 0.55, 0)
	timerLbl.BackgroundTransparency = 1
	timerLbl.Text = timerText
	timerLbl.TextScaled = true
	timerLbl.Font = Enum.Font.GothamBold
	timerLbl.TextColor3 = timerColor
	timerLbl.TextStrokeTransparency = 0.3
	timerLbl.Parent = bb

	local _, isWatered = getPlantEffectiveRate(plant, wateredLeft)
	local dewFx = ensureWaterFX(rootAdornee, isWatered and tier < Prog.MAX_TIER)
	ensureWaterPrompt(rootAdornee, ownerId, plantId, plant, tier)

	return model, tier, timerLbl, titleLbl, bb, baseTopOffset, initialScale, isCustom, dewFx, rootAdornee
end

local function refreshPlantVisuals(player)
	local pdata = DATA[player.UserId]
	if not pdata or not pdata.garden then return end

	local activeIds = {}
	for _, pl in ipairs(pdata.plants) do
		activeIds[pl.id] = true
		local fx, fz = pl.fx, pl.fz
		if fx == nil and pl.x ~= nil then fx, fz = worldToFrac(pdata.garden, pl.x, pl.z) end
		local wx, wz, topY = fracToWorld(pdata.garden, fx, fz)
		local pos = Vector3.new(wx, topY, wz)
		local newTier = Prog.tierForGrowth(pl.plant, pl.growth or 0)

		local existing = plantModels[pl.id]
		local look = existing and existing.look or Looks.of(pl)
		local skin = Skins.of(player, pl.plant)
		if existing and existing.model and existing.model.Parent and existing.skin == skin and existing.tier == newTier and existing.garden == pdata.garden and existing.plant == pl.plant then
			-- Same stage & garden: update timer text, boost color & dew VFX without rebuilding 3D parts
			local timerText, timerColor = formatPlantTimerText(pl.plant, pl.growth or 0, pl.wateredLeft)
			if existing.timerLbl then
				existing.timerLbl.Text = timerText
				existing.timerLbl.TextColor3 = timerColor
			end
			if existing.dewFx then
				local _, isWatered = getPlantEffectiveRate(pl.plant, pl.wateredLeft)
				existing.dewFx.Enabled = isWatered and newTier < Prog.MAX_TIER
			end
			if existing.isCustom then
				local newScale = PlantVisuals.stageScale(newTier, stageProgress(pl.plant, pl.growth or 0), look)
				if math.abs(newScale - (existing.scale or 1)) > 0.005 then
					existing.model:ScaleTo(newScale)
					if existing.billboard then
						existing.billboard.StudsOffset = Vector3.new(0, existing.baseTopOffset * newScale, 0)
					end
					existing.scale = newScale
				end
			end
		else
			local wasStageUp = existing and existing.tier and existing.garden == pdata.garden and (newTier > existing.tier or existing.skin ~= skin)
			if existing and existing.model then
				existing.model:Destroy()
			end
			local model, tier, timerLbl, titleLbl, bb, baseTopOffset, scale, isCustom, dewFx, rootAdornee = buildPlantVisual(pl.plant, pl.growth or 0, pos, pl.wateredLeft, player.UserId, pl.id, look)
			model:SetAttribute("Owner", player.UserId)
			model:SetAttribute("PlantId", pl.id)
			model.Parent = workspace
			plantModels[pl.id] = {
				model = model,
				tier = tier,
				garden = pdata.garden,
				plant = pl.plant,
				skin = skin,
				look = look,
				timerLbl = timerLbl,
				titleLbl = titleLbl,
				billboard = bb,
				baseTopOffset = baseTopOffset,
				scale = scale,
				isCustom = isCustom,
				dewFx = dewFx,
				rootAdornee = rootAdornee,
				owner = player.UserId,
			}
			if wasStageUp and isCustom then
				local info = Prog.PLANTS[pl.plant]
				PlantVisuals.playStageUpEffect(pos, newTier, info and info.color)
			end
		end
	end

	-- Clean up any removed plants for this player
	for id, entry in pairs(plantModels) do
		if entry.owner == player.UserId and not activeIds[id] then
			if entry.model then entry.model:Destroy() end
			plantModels[id] = nil
		end
	end
end

local function syncToClient(player, extraFlags)
	local pdata = DATA[player.UserId]
	if not pdata then return end
	updateSeedLeaderstat(player, pdata)
	refreshGifts(player, pdata)
	for _, rarity in ipairs(Prog.PACK_ORDER) do player:SetAttribute("Pack" .. rarity, pdata.packs[rarity] or 0) end -- for the shop, the seed bag and PackClient
	local claimedStatus = {}
	local claimedOwners = {}
	for i = 1, NUM_GARDENS do
		local uid = CLAIMED[i]
		claimedStatus[i] = uid ~= nil
		if uid then
			local ownerPlr = Players:GetPlayerByUserId(uid)
			claimedOwners[i] = {
				userId = uid,
				name = ownerPlr and ownerPlr.DisplayName or "Player",
			}
		end
	end
	GardenSync:FireClient(player, {
		seeds = pdata.seeds,
		plants = pdata.plants,
		pieces = pdata.pieces,
		garden = pdata.garden,
		bounds = pdata.garden and bedBounds(pdata.garden) or nil,
		unlocked = computeUnlocked(pdata),
		claimedGardens = claimedStatus,
		claimedOwners = claimedOwners,
		justClaimed = extraFlags and extraFlags.justClaimed or nil,
		rare = extraFlags and extraFlags.rare or nil,
		devMode = pdata.devMode == true,
	})
	refreshPlantVisuals(player)
end

local function broadcastClaims(justClaimedPlayer, justClaimedIndex)
	for _, p in ipairs(Players:GetPlayers()) do
		if DATA[p.UserId] then
			if justClaimedPlayer and p == justClaimedPlayer and justClaimedIndex then
				syncToClient(p, { justClaimed = justClaimedIndex })
			else
				syncToClient(p)
			end
		end
	end
end

-- ===== What grew while the player was away =====
local function growWhileAway(player, d)
	local away = d.last and os.time() - d.last or 0
	if away < 300 then return end
	local add, nectar = math.floor(math.min(away, AWAY_MAX) * AWAY_RATE), 0
	local report = { away = away, max = AWAY_MAX, plants = {} }
	for _, pl in ipairs(d.plants) do
		local from = pl.growth or 0
		local tier = Prog.tierForGrowth(pl.plant, from)
		if tier < Prog.MAX_TIER then
			pl.growth = from + add
			for t = tier + 1, Prog.tierForGrowth(pl.plant, pl.growth) do nectar += Prog.stageNectar(pl.plant, t) end
			report.plants[#report.plants + 1] = { plant = pl.plant, from = from, to = pl.growth, size = pl.size, shiny = pl.shiny }
		end
	end
	report.nectar = nectar
	Remotes:WaitForChild("Away"):FireClient(player, report)
	if nectar > 0 then
		task.spawn(function() -- QuestService keeps the nectar and may still be loading
			for _ = 1, 80 do
				if not player.Parent then return end
				if _G.SkinData and _G.SkinData(player) then return _G.AddNectar(player, nectar, "grow") end
				task.wait(0.25)
			end
		end)
	end
end

-- ===== DataStore =====
local function loadData(player)
	local key = "u_" .. player.UserId
	local ok, result
	for try = 1, 4 do
		ok, result = pcall(function() return store:GetAsync(key) end)
		if ok or not player.Parent or try == 4 then break end
		task.wait(try * 2)
	end
	if not player.Parent then return end
	local d
	if not ok then -- the real garden is still out there: play with an empty one, but never save anything this visit
		warn("[GardenService] could not load the garden of " .. player.UserId .. ": " .. tostring(result))
		player:SetAttribute("SaveOff", true) -- gold and quests stop saving too, so nothing is paid for seeds that are not kept
	end
	if ok and type(result) == "table" then
		result.seeds = result.seeds or {}
		result.plants = result.plants or {}
		result.packs = result.packs or {} -- packs that are not opened yet: rarity -> how many
		result.pieces = result.pieces or {} -- pieces of seeds: plant -> how many
		result.garden = nil -- Always require choosing a garden on join/rejoin
		local seenIds = {}
		for _, pl in ipairs(result.plants) do
			if not pl.id or seenIds[pl.id] then
				pl.id = makePlantId(player.UserId)
			end
			seenIds[pl.id] = true
		end
		growWhileAway(player, result)
		d = result
	else
		d = defaultData()
	end
	DATA[player.UserId] = d
end

local function saveData(player)
	local pdata = DATA[player.UserId]
	if not pdata or player:GetAttribute("SaveOff") then return end
	-- If the player is in Dev Mode, persist their real pre-dev snapshot instead of temporary testing items
	local real = DEV_SNAPSHOTS[player.UserId] or pdata
	local toSave = { seeds = real.seeds, plants = real.plants, packs = real.packs, pieces = real.pieces, last = os.time() }
	local ok, err = pcall(function() store:SetAsync("u_" .. player.UserId, toSave) end)
	if not ok then warn("[GardenService] could not save: " .. tostring(err)) end
end

local claimPrompts = {}

local function refreshPromptStates()
	for i = 1, NUM_GARDENS do
		local cp = claimPrompts[i]
		if cp then
			cp.Enabled = (CLAIMED[i] == nil)
		end
	end
end

-- ===== Claim a garden (once per session; required on every rejoin) =====
local function claimGarden(player, index, teleportToGate)
	index = tonumber(index)
	if not index or index < 1 or index > NUM_GARDENS or not GARDEN_BEDS[index] then return false end
	local pdata = DATA[player.UserId]
	if not pdata then return false end
	if pdata.garden ~= nil then return false end
	if CLAIMED[index] ~= nil and CLAIMED[index] ~= player.UserId then return false end

	CLAIMED[index] = player.UserId
	pdata.garden = index
	for _, pl in ipairs(pdata.plants) do
		if pl.fx == nil and pl.x ~= nil then
			pl.fx, pl.fz = worldToFrac(index, pl.x, pl.z)
			pl.x, pl.z = nil, nil
		end
	end
	refreshPromptStates()
	if _G.QuestGarden then _G.QuestGarden(player) end

	if teleportToGate then
		local bed = GARDEN_BEDS[index]
		local char = player.Character
		if bed and char then
			local gateZ = (SIGN_ANCHORS[index] and SIGN_ANCHORS[index].Position.Z) or bed.Position.Z
			local gateX = (index <= 3) and -50.5 or 50.5
			local topY = bed.Position.Y + bed.Size.Y * 0.5
			local gatePos = Vector3.new(gateX, topY + 3.2, gateZ)
			local lookTarget = Vector3.new(bed.Position.X, gatePos.Y, gateZ)
			char:PivotTo(CFrame.lookAt(gatePos, lookTarget))
		end
	end

	return true
end

-- Which garden a player owns and its soil bed (WildSeedService uses this)
_G.GetPlayerGarden = function(player)
	local pdata = DATA[player.UserId]
	local index = pdata and pdata.garden
	return index, index and GARDEN_BEDS[index]
end

-- Has this player's garden taught them the ability? (LevelService)
_G.HasAbility = function(player, id)
	local pdata = DATA[player.UserId]
	return pdata ~= nil and computeUnlocked(pdata)[id] == true
end

-- The plants in it, only to read (QuestService). nil until the save is loaded
_G.GetPlayerPlants = function(player)
	local pdata = DATA[player.UserId]
	return pdata and pdata.plants
end

-- ===== Seed packs and pieces of seeds (PackHandler, quests, hives and boss chests call these) =====
_G.GetPlayerSeeds = function(player)
	local pdata = DATA[player.UserId]
	return pdata and pdata.seeds
end
_G.AddPack = function(player, rarity, n)
	local pdata = DATA[player.UserId]
	if not pdata or not Prog.PACKS[rarity] then return false end
	pdata.packs[rarity] = (pdata.packs[rarity] or 0) + (n or 1)
	syncToClient(player)
	return true
end
_G.TakePack = function(player, rarity) -- also returns what is left
	local pdata = DATA[player.UserId]
	if not pdata or (pdata.packs[rarity] or 0) < 1 then return false end
	pdata.packs[rarity] -= 1
	if pdata.packs[rarity] < 1 then pdata.packs[rarity] = nil end
	return true, pdata.packs
end
-- Enough pieces turn into seeds by themselves. The screen is not told yet: that would spoil what is in the pack (_G.SyncGarden)
_G.AddPieces = function(player, plantName, n)
	local pdata, info = DATA[player.UserId], Prog.PLANTS[plantName]
	if not pdata or not info then return end
	local before = pdata.pieces[plantName] or 0
	local have = before + n
	local seeds = have // info.pieces
	have -= seeds * info.pieces
	pdata.pieces[plantName] = have > 0 and have or nil
	if seeds > 0 then pdata.seeds[plantName] = (pdata.seeds[plantName] or 0) + seeds end
	return before, seeds
end
_G.HasNothingToPlant = function(player)
	local pdata = DATA[player.UserId]
	return pdata ~= nil and #pdata.plants == 0 and next(pdata.seeds) == nil
end
_G.SyncGarden = function(player) syncToClient(player) end

-- ===== Grant a whole seed =====
_G.GrantPlantSeed = function(player, plantName)
	local pdata = DATA[player.UserId]
	if not pdata or not Prog.PLANTS[plantName] then return end
	pdata.seeds[plantName] = (pdata.seeds[plantName] or 0) + 1
	syncToClient(player)
end

-- ===== Plant a seed anywhere in the player's garden with size-based spacing =====
PlantSeed.OnServerEvent:Connect(function(player, plantName, x, z)
	local pdata = DATA[player.UserId]
	if not pdata or not pdata.garden then return end
	if not Prog.PLANTS[plantName] then return end
	if (pdata.seeds[plantName] or 0) <= 0 then return end
	x, z = tonumber(x), tonumber(z)
	if not x or not z then return end
	if not insideBed(pdata.garden, x, z) then return end

	local newRadius = Prog.getRadius(plantName)

	-- Reject if overlapping another plant's size radius
	for _, pl in ipairs(pdata.plants) do
		local ex, ez = fracToWorld(pdata.garden, pl.fx, pl.fz)
		local existingRadius = Prog.getRadius(pl.plant)
		local minDist = newRadius + existingRadius
		local dx, dz = x - ex, z - ez
		if (dx * dx + dz * dz) < (minDist * minDist) then
			return
		end
	end

	if not pdata.devMode then
		pdata.seeds[plantName] = pdata.seeds[plantName] - 1
		if pdata.seeds[plantName] <= 0 then pdata.seeds[plantName] = nil end
	end
	local fx, fz = worldToFrac(pdata.garden, x, z)
	local thresholds = Prog.getThresholds(plantName)
	local initialGrowth = pdata.devMode and ((thresholds and thresholds[Prog.MAX_TIER]) or 999999) or 0
	local size, shiny = Looks.roll(pdata.devMode)
	table.insert(pdata.plants, {
		id = makePlantId(player.UserId),
		size = size, -- "Mega", "Tiny" or nothing
		shiny = shiny,
		plant = plantName,
		growth = initialGrowth,
		fx = fx,
		fz = fz,
	})
	if size or shiny then
		syncToClient(player, { rare = { plant = plantName, size = size, shiny = shiny } })
		local wx, wz, topY = fracToWorld(pdata.garden, fx, fz)
		PlantVisuals.playStageUpEffect(Vector3.new(wx, topY, wz), 3, Looks.color(size, shiny))
	else
		syncToClient(player)
	end
	if _G.QuestEvent then
		_G.QuestEvent(player, "plant", 1, { rarity = Prog.PLANTS[plantName].rarity })
		_G.QuestGarden(player)
	end
end)

-- ===== Active Plant Watering =====
local function waterPlantForPlayer(player, plantId)
	local pdata = DATA[player.UserId]
	if not pdata or not pdata.garden then return end
	if type(plantId) ~= "string" then return end
	for _, pl in ipairs(pdata.plants) do
		if pl.id == plantId then
			local tier = Prog.tierForGrowth(pl.plant, pl.growth or 0)
			if tier >= Prog.MAX_TIER then return end
			if _G.QuestEvent and (pl.wateredLeft or 0) < WATER_DURATION * 0.5 then _G.QuestEvent(player, "water") end -- pouring over a wet plant does not count
			pl.wateredLeft = WATER_DURATION
			local wx, wz, topY = fracToWorld(pdata.garden, pl.fx, pl.fz)
			if PlantVisuals.playWaterEffect then
				PlantVisuals.playWaterEffect(Vector3.new(wx, topY, wz), tier)
			end
			refreshPlantVisuals(player)
			syncToClient(player)
			return
		end
	end
end

WaterPlant.OnServerEvent:Connect(waterPlantForPlayer)

-- ===== Helper to advance growth on a player's plants (supports watering & weather multipliers) =====
local function advancePlayerPlants(player, secondsToAdd, ignoreMultipliers)
	local pdata = DATA[player.UserId]
	if not pdata or #pdata.plants == 0 then return end

	local stageChanged = false
	for _, pl in ipairs(pdata.plants) do
		local oldTier = Prog.tierForGrowth(pl.plant, pl.growth or 0)
		if oldTier < Prog.MAX_TIER then
			local addSec = secondsToAdd
			if not ignoreMultipliers then
				local totalMult, _, autoWaters, pausesWaterDecay = getPlantEffectiveRate(pl.plant, pl.wateredLeft)
				if autoWaters then
					pl.wateredLeft = math.max(pl.wateredLeft or 0, 60)
				end
				addSec = secondsToAdd * totalMult
				if (pl.wateredLeft or 0) > 0 and not autoWaters and not pausesWaterDecay then
					pl.wateredLeft = math.max(0, pl.wateredLeft - secondsToAdd)
				end
			end
			pl.growth = (pl.growth or 0) + addSec
			local newTier = Prog.tierForGrowth(pl.plant, pl.growth)
			if newTier > oldTier then
				stageChanged = true
				if _G.AddXP then _G.AddXP(player, Up.XP.stage[newTier] or 0) end
				if _G.AddNectar and not pdata.devMode then -- a plant that reaches a new stage gives nectar
					local fx, fz = pl.fx, pl.fz
					local x, z, y = 0, 0, nil
					if fx and pdata.garden then x, z, y = fracToWorld(pdata.garden, fx, fz) end
					_G.AddNectar(player, Prog.stageNectar(pl.plant, newTier), "grow", y and Vector3.new(x, y + 2, z))
				end
			end
		end
	end

	if stageChanged then
		syncToClient(player)
		if _G.QuestGarden then _G.QuestGarden(player) end
	else
		refreshPlantVisuals(player)
	end
end

-- ===== Combat time-reduction (much lower on mobs compared to players, boosted in weather biome) =====
_G.AddCombatGrowth = function(player, damage, isKill, isPlayerVictim, weatherGrowthMult)
	local pdata = DATA[player.UserId]
	if not pdata or #pdata.plants == 0 then return end
	local dmgRate = isPlayerVictim and (Prog.TIME_REDUCTION_PER_DAMAGE_PLAYER or 0.60) or (Prog.TIME_REDUCTION_PER_DAMAGE_MOB or 0.10)
	local killRate = isPlayerVictim and (Prog.TIME_REDUCTION_PER_KILL_PLAYER or 30) or (Prog.TIME_REDUCTION_PER_KILL_MOB or 4)
	local mult = weatherGrowthMult or 1.0
	local shavedSeconds = ((damage or 0) * dmgRate + (isKill and killRate or 0)) * mult
	if shavedSeconds > 0 then
		advancePlayerPlants(player, shavedSeconds, true)
	end
end

-- ===== 1-Second Playtime Growth Loop =====
task.spawn(function()
	while true do
		task.wait(1)
		for _, p in ipairs(Players:GetPlayers()) do
			if DATA[p.UserId] then
				advancePlayerPlants(p, 1)
			end
		end
	end
end)

RequestGarden.OnServerEvent:Connect(function(player)
	syncToClient(player)
end)

ClaimGarden.OnServerEvent:Connect(function(player, index, fromModal)
	local idx = tonumber(index)
	if idx and claimGarden(player, idx, fromModal == true) then
		broadcastClaims(player, idx)
	end
end)

-- ===== Developer Testing Mode Toggle =====
-- Switches between full Dev Mode (all abilities unlocked, $999,999 gold, 10x of every seed, max-stage plants)
-- and Regular Mode (restores exact normal player money, seeds, plants, and stage locks).
ToggleDevMode.OnServerEvent:Connect(function(player)
	if not isOwner(player) then return end
	local pdata = DATA[player.UserId]
	if not pdata then return end

	local ls = player:FindFirstChild("leaderstats")
	local nectar = ls and ls:FindFirstChild("Gold")

	if not pdata.devMode then
		-- Snapshot normal player state before entering Dev Mode
		DEV_SNAPSHOTS[player.UserId] = {
			nectar = nectar and nectar.Value or 150,
			seeds = deepCopy(pdata.seeds or {}),
			plants = deepCopy(pdata.plants or {}),
			packs = deepCopy(pdata.packs),
			pieces = deepCopy(pdata.pieces),
			savedAt = tick(),
		}
		pdata.devMode = true
		player:SetAttribute("RealGold", nectar and nectar.Value or 150) -- what gets saved while the play money is out (LeaderstatsHandler)
		player:SetAttribute("DevMode", true)

		if nectar then
			nectar.Value = 999999
		end

		-- Grant 10 of every plant seed in the game
		pdata.seeds = {}
		for plantName, _ in pairs(Prog.PLANTS) do
			pdata.seeds[plantName] = 10
		end
		pdata.packs, pdata.pieces = {}, {}
		for _, rarity in ipairs(Prog.PACK_ORDER) do pdata.packs[rarity] = 20 end

		-- Max out growth on any currently planted plants to Stage 3
		for _, pl in ipairs(pdata.plants) do
			local thresholds = Prog.getThresholds(pl.plant)
			pl.growth = (thresholds and thresholds[Prog.MAX_TIER]) or 999999
		end
	else
		-- Restore normal player state
		local snap = DEV_SNAPSHOTS[player.UserId]
		DEV_SNAPSHOTS[player.UserId] = nil
		pdata.devMode = false
		player:SetAttribute("DevMode", false)

		if snap then
			if nectar then
				nectar.Value = player:GetAttribute("RealGold") or snap.nectar
			end
			pdata.seeds, pdata.packs, pdata.pieces = snap.seeds or {}, snap.packs, snap.pieces
			local elapsed = math.max(0, math.floor(tick() - (snap.savedAt or tick())))
			pdata.plants = snap.plants or {}
			for _, pl in ipairs(pdata.plants) do
				pl.growth = (pl.growth or 0) + elapsed
			end
		end
	end

	syncToClient(player)
end)

-- Claim ProximityPrompts mounted at each garden's open gate ClaimAnchor
do
	for i = 1, NUM_GARDENS do
		local bed = GARDEN_BEDS[i]
		if bed then
			local oldBedCp = bed:FindFirstChild("ClaimPrompt")
			if oldBedCp then oldBedCp:Destroy() end
		end
		local anchor = CLAIM_ANCHORS[i]
		if anchor then
			local oldCp = anchor:FindFirstChild("ClaimPrompt")
			if oldCp then oldCp:Destroy() end
			local cp = Instance.new("ProximityPrompt")
			cp.Name = "ClaimPrompt"
			cp.ActionText = "Claim Garden " .. i
			cp.ObjectText = "Garden #" .. i
			cp.KeyboardKeyCode = Enum.KeyCode.E
			cp.HoldDuration = 0.2
			cp.MaxActivationDistance = 18
			cp.RequiresLineOfSight = false
			cp.Style = Enum.ProximityPromptStyle.Custom
			cp:SetAttribute("GardenIndex", i)
			cp.Parent = anchor
			claimPrompts[i] = cp
		end
	end
	refreshPromptStates()
end

-- ===== Lifecycle =====
local function setup(player)
	loadData(player)
	if not player.Parent then return end
	task.wait(0.4)
	-- Do NOT auto-claim: every joining/rejoining player chooses their own open garden plot.
	broadcastClaims()
end
Players.PlayerAdded:Connect(setup)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(setup, p) end

Players.PlayerRemoving:Connect(function(player)
	saveData(player)
	local pdata = DATA[player.UserId]
	local freedGarden = false
	if pdata and pdata.garden and CLAIMED[pdata.garden] == player.UserId then
		CLAIMED[pdata.garden] = nil
		freedGarden = true
	end
	for id, entry in pairs(plantModels) do
		if entry.owner == player.UserId then
			if entry.model then entry.model:Destroy() end
			plantModels[id] = nil
		end
	end
	DATA[player.UserId] = nil
	DEV_SNAPSHOTS[player.UserId] = nil
	if freedGarden then
		refreshPromptStates()
		broadcastClaims()
	end
end)
game:BindToClose(function() for _, p in ipairs(Players:GetPlayers()) do saveData(p) end end)
task.spawn(function() while true do task.wait(120); for _, p in ipairs(Players:GetPlayers()) do saveData(p) end end end)

local ProximityPromptService = game:GetService("ProximityPromptService")
ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
	if prompt.Name == "ClaimPrompt" then
		local idx = prompt:GetAttribute("GardenIndex")
		if idx and claimGarden(player, idx, false) then
			broadcastClaims(player, idx)
		end
	elseif prompt.Name == "WaterPrompt" then
		if prompt:GetAttribute("OwnerUserId") == player.UserId then
			local plantId = prompt:GetAttribute("PlantId")
			waterPlantForPlayer(player, plantId)
		end
	end
end)

print("GardenService v5 loaded (Active Watering & Weather Boosts)!")
