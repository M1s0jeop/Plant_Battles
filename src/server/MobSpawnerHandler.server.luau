-- MobSpawnerHandler: raptor swarms, krugs that split, and the bosses. All other creatures: BiomeMobs.
-- Integrates with CombatGrowthTracker, leaderstats.Gold, _G.AddCombatGrowth, and _G.AddPack.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Prog = require(RS:WaitForChild("PlantProgression"))
local BossBrain = require(script.Parent:WaitForChild("BossBrain")) -- how the two bosses look and fight

local AbilitiesFolder = RS:FindFirstChild("Abilities")
if not AbilitiesFolder then
	AbilitiesFolder = Instance.new("Folder")
	AbilitiesFolder.Name = "Abilities"
	AbilitiesFolder.Parent = RS
end
-- Mob hits go past the invisible PvPShield (PvPZones), but not past a real spawn ForceField
local function mobHit(hum, amount)
	for _, c in ipairs(hum.Parent:GetChildren()) do
		if c:IsA("ForceField") and c.Name ~= "PvPShield" then return end
	end
	hum.Parent:SetAttribute("NoCredit", os.clock()) -- so no player gets paid for it
	local plr = game:GetService("Players"):GetPlayerFromCharacter(hum.Parent)
	if plr and plr:GetAttribute("Newcomer") then amount *= 0.5 end -- still in the first chapter (QuestService)
	hum.Health = math.max(0, hum.Health - amount)
end

local MobAnimEvent = AbilitiesFolder:FindFirstChild("MobAnimEvent")
if not MobAnimEvent then
	MobAnimEvent = Instance.new("RemoteEvent")
	MobAnimEvent.Name = "MobAnimEvent"
	MobAnimEvent.Parent = AbilitiesFolder
end

local mapFolder = workspace:WaitForChild("Map", 15)
if not mapFolder then
	warn("[MobSpawnerHandler] Workspace.Map not found!")
	return
end

local spawnsFolder = mapFolder:WaitForChild("MobSpawns", 15)
if not spawnsFolder then
	warn("[MobSpawnerHandler] Workspace.Map.MobSpawns not found!")
	return
end

local activeMobsFolder = mapFolder:FindFirstChild("ActiveMobs")
if not activeMobsFolder then
	activeMobsFolder = Instance.new("Folder")
	activeMobsFolder.Name = "ActiveMobs"
	activeMobsFolder.Parent = mapFolder
else
	activeMobsFolder:ClearAllChildren()
end

-- Biome color & visual silhouette themes for Jungle Camps (marker attribute `CampVariant`)
local CAMP_VARIANTS = {
	Crimson = {
		prefix = "Crimson",
		raptorPrefix = "Crimson",
		bodyColor = Color3.fromRGB(196, 46, 58),
		secondaryColor = Color3.fromRGB(128, 28, 42),
		accentColor = Color3.fromRGB(255, 198, 58),
		particleColor = Color3.fromRGB(255, 145, 55),
	},
	Sunstone = {
		prefix = "Sunstone",
		raptorPrefix = "Suncrest",
		krugPrefix = "Sunstone",
		bodyColor = Color3.fromRGB(172, 106, 66),
		secondaryColor = Color3.fromRGB(132, 74, 46),
		accentColor = Color3.fromRGB(255, 194, 56),
		particleColor = Color3.fromRGB(255, 186, 64),
		raptorBodyColor = Color3.fromRGB(224, 92, 38),
		raptorSecondaryColor = Color3.fromRGB(164, 46, 28),
	},
	Twilight = {
		prefix = "Twilight",
		raptorPrefix = "Shadowfeather",
		bodyColor = Color3.fromRGB(78, 44, 126),
		secondaryColor = Color3.fromRGB(48, 28, 82),
		accentColor = Color3.fromRGB(212, 86, 255),
		particleColor = Color3.fromRGB(195, 85, 255),
	},
	Mossback = {
		prefix = "Brambleback",
		krugPrefix = "Brambleback",
		bodyColor = Color3.fromRGB(76, 88, 76),
		secondaryColor = Color3.fromRGB(54, 66, 56),
		accentColor = Color3.fromRGB(84, 214, 102),
		particleColor = Color3.fromRGB(102, 232, 118),
	},
	Frost = {
		prefix = "Glacier",
		krugPrefix = "Glacier",
		bodyColor = Color3.fromRGB(116, 162, 202),
		secondaryColor = Color3.fromRGB(72, 108, 144),
		accentColor = Color3.fromRGB(98, 226, 255),
		particleColor = Color3.fromRGB(138, 235, 255),
	},
}

-- what grows on a krug, and the colour of its stone. The meshes are in the place file (source: tools/map/basin/Props.luau)
local protos = game:GetService("ServerStorage"):WaitForChild("BasinKit").Protos
local WHITE = Color3.new(1, 1, 1)
local KRUG_LOOK = {
	Mossback = { mesh = "krugMoss", stone = Color3.fromRGB(150, 158, 150), dark = Color3.fromRGB(118, 126, 122), growth = WHITE },
	Frost = { mesh = "krugGems", stone = Color3.fromRGB(150, 184, 214), dark = Color3.fromRGB(110, 146, 182), growth = Color3.fromRGB(130, 232, 255) },
	Sunstone = { mesh = "krugGems", stone = Color3.fromRGB(206, 146, 98), dark = Color3.fromRGB(170, 112, 76), growth = Color3.fromRGB(255, 200, 70) },
}

-- Mob, Jungle Camp & Boss Definitions
local MOB_DEFS = {
	-- 1. League-Style Raptors Swarm Camp (1 Alpha + 4 Hatchlings, fast 8s camp respawn)
	RaptorAlpha = {
		displayName = "Crimson Razorbeak",
		archetype = "Raptor",
		maxHealth = 68,
		walkSpeed = 14.8,
		scale = 0.96,
		damage = 7,
		attackRange = 5.8,
		attackCooldown = 1.05,
		aggroRange = 34,
		leashRange = 46,
		respawnTime = 8.0,
		bonusNectar = 20,
		bonusGrowth = 14,
		killScale = 1.0,
		bodyColor = Color3.fromRGB(196, 46, 58),
		secondaryColor = Color3.fromRGB(128, 28, 42),
		accentColor = Color3.fromRGB(255, 198, 58),
		particleColor = Color3.fromRGB(255, 145, 55),
	},
	RaptorMini = {
		displayName = "Crimson Hatchling",
		archetype = "Raptor",
		maxHealth = 26,
		walkSpeed = 16.2,
		scale = 0.56,
		damage = 3,
		attackRange = 5.0,
		attackCooldown = 0.95,
		aggroRange = 34,
		leashRange = 46,
		respawnTime = 8.0,
		bonusNectar = 5,
		bonusGrowth = 4,
		killScale = 0.25,
		bodyColor = Color3.fromRGB(214, 66, 72),
		secondaryColor = Color3.fromRGB(142, 36, 48),
		accentColor = Color3.fromRGB(255, 212, 78),
		particleColor = Color3.fromRGB(255, 165, 68),
	},

	-- 2. League-Style Splitting Krugs Camp (Ancient -> 2 Medium -> 4 Pebble Krugs, 9s camp respawn)
	AncientKrug = {
		displayName = "Ancient Krug",
		archetype = "Krug",
		splitInto = "MediumKrug",
		splitCount = 2,
		maxHealth = 95,
		walkSpeed = 10.8,
		scale = 1.18,
		damage = 9,
		attackRange = 6.5,
		attackCooldown = 1.35,
		aggroRange = 34,
		leashRange = 46,
		respawnTime = 9.0,
		bonusNectar = 22,
		bonusGrowth = 15,
		killScale = 1.0,
		bodyColor = Color3.fromRGB(94, 98, 92),
		secondaryColor = Color3.fromRGB(68, 74, 68),
		accentColor = Color3.fromRGB(92, 215, 108),
		particleColor = Color3.fromRGB(105, 230, 120),
	},
	MediumKrug = {
		displayName = "Krug",
		archetype = "Krug",
		splitInto = "MiniKrug",
		splitCount = 2,
		maxHealth = 44,
		walkSpeed = 12.8,
		scale = 0.78,
		damage = 5,
		attackRange = 5.6,
		attackCooldown = 1.15,
		aggroRange = 34,
		leashRange = 46,
		respawnTime = 9.0,
		bonusNectar = 9,
		bonusGrowth = 6,
		killScale = 0.45,
		bodyColor = Color3.fromRGB(104, 108, 102),
		secondaryColor = Color3.fromRGB(74, 80, 74),
		accentColor = Color3.fromRGB(102, 225, 118),
		particleColor = Color3.fromRGB(115, 235, 130),
	},
	MiniKrug = {
		displayName = "Pebble Krug",
		archetype = "Krug",
		maxHealth = 18,
		walkSpeed = 15.0,
		scale = 0.48,
		damage = 3,
		attackRange = 4.8,
		attackCooldown = 0.95,
		aggroRange = 36,
		leashRange = 48,
		respawnTime = 9.0,
		bonusNectar = 4,
		bonusGrowth = 3,
		killScale = 0.20,
		bodyColor = Color3.fromRGB(116, 120, 114),
		secondaryColor = Color3.fromRGB(82, 88, 82),
		accentColor = Color3.fromRGB(122, 238, 136),
		particleColor = Color3.fromRGB(128, 242, 142),
	},

	-- World Bosses
	SapphireGolemBoss = {
		displayName = "Frostbite Colossus [BOSS]",
		isBoss = true,
		isIceBoss = true,
		maxHealth = 850,
		walkSpeed = 10.5,
		scale = 2.05,
		damage = 22,
		attackRange = 9.5,
		attackCooldown = 1.5,
		aggroRange = 48,
		leashRange = 62,
		respawnTime = 40,
		bonusNectar = 220,
		bonusGrowth = 120,
		legendaryChance = 0.35,
		bodyColor = Color3.fromRGB(104, 160, 198),
		secondaryColor = Color3.fromRGB(66, 122, 178),
		accentColor = Color3.fromRGB(150, 220, 250),
		particleColor = Color3.fromRGB(220, 250, 255),
	},
	ArchWarlockBoss = {
		displayName = "Arch-Warlock Malakor [BOSS]",
		isBoss = true,
		maxHealth = 1100,
		walkSpeed = 11.5,
		scale = 2.2,
		damage = 25,
		attackRange = 10.0,
		attackCooldown = 1.4,
		aggroRange = 54,
		leashRange = 66,
		respawnTime = 45,
		bonusNectar = 320,
		bonusGrowth = 180,
		legendaryChance = 0.65,
		bodyColor = Color3.fromRGB(24, 18, 34),
		secondaryColor = Color3.fromRGB(48, 26, 72),
		accentColor = Color3.fromRGB(190, 75, 255),
		particleColor = Color3.fromRGB(205, 95, 255),
	},
}

-- Apply optional biome CampVariant tint & silhouette metadata onto a shallow copy of def
local function resolveDefWithVariant(baseDef, variantName)
	if not variantName or not CAMP_VARIANTS[variantName] then
		return baseDef
	end
	local v = CAMP_VARIANTS[variantName]
	local copy = {}
	for k, val in pairs(baseDef) do
		copy[k] = val
	end
	copy.variant = variantName
	copy.bodyColor = (baseDef.archetype == "Raptor" and v.raptorBodyColor) or v.bodyColor
	copy.secondaryColor = (baseDef.archetype == "Raptor" and v.raptorSecondaryColor) or v.secondaryColor
	copy.accentColor = v.accentColor
	copy.particleColor = v.particleColor

	if baseDef.archetype == "Raptor" then
		local p = v.raptorPrefix or v.prefix
		copy.displayName = (baseDef.scale > 0.75) and (p .. " Razorbeak") or (p .. " Hatchling")
	elseif baseDef.archetype == "Krug" then
		local p = v.krugPrefix or v.prefix
		if baseDef.splitInto == "MediumKrug" then
			copy.displayName = "Ancient " .. p .. " Krug"
		elseif baseDef.splitInto == "MiniKrug" then
			copy.displayName = p .. " Krug"
		else
			copy.displayName = p .. " Pebble"
		end
	end
	return copy
end

local function notifyPlayerReward(player, titleText, subtitleText, accentColor)
	local pgui = player:FindFirstChildOfClass("PlayerGui")
	if not pgui then return end

	local sg = Instance.new("ScreenGui")
	sg.Name = "BossRewardToast"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.Parent = pgui

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 360, 0, 74)
	frame.Position = UDim2.new(0.5, -180, 0, 28)
	frame.BackgroundColor3 = Color3.fromRGB(20, 16, 28)
	frame.BackgroundTransparency = 0.1
	frame.BorderSizePixel = 0
	frame.Parent = sg

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = accentColor or Color3.fromRGB(185, 95, 255)
	stroke.Thickness = 2
	stroke.Parent = frame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -20, 0, 32)
	title.Position = UDim2.new(0, 10, 0, 8)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 17
	title.TextColor3 = accentColor or Color3.fromRGB(255, 215, 90)
	title.Text = titleText
	title.Parent = frame

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.new(1, -20, 0, 24)
	sub.Position = UDim2.new(0, 10, 0, 40)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.GothamMedium
	sub.TextSize = 14
	sub.TextColor3 = Color3.fromRGB(230, 230, 240)
	sub.Text = subtitleText
	sub.Parent = frame

	Debris:AddItem(sg, 4.2)
end

local function spawnBossSeedChest(position, def)
	local chestModel = Instance.new("Model")
	chestModel.Name = "BossSeedChest"

	local base = Instance.new("Part")
	base.Name = "ChestCore"
	base.Size = Vector3.new(4.2, 3.0, 2.8)
	base.Position = position + Vector3.new(0, 1.5, 0)
	base.Anchored = true
	base.CanCollide = true
	base.CanTouch = false
	base.Material = Enum.Material.Slate
	base.Color = def.bodyColor
	base.Parent = chestModel

	local trim = Instance.new("Part")
	trim.Name = "NeonTrim"
	trim.Size = Vector3.new(4.4, 0.6, 3.0)
	trim.Position = base.Position + Vector3.new(0, 0.8, 0)
	trim.Anchored = true
	trim.CanCollide = false
	trim.CanTouch = false
	trim.Material = Enum.Material.Neon
	trim.Color = def.accentColor
	trim.Parent = chestModel

	local pl = Instance.new("PointLight")
	pl.Color = def.accentColor
	pl.Brightness = 2.5
	pl.Range = 22
	pl.Parent = trim

	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(def.accentColor)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 0),
	})
	pe.Rate = 18
	pe.Lifetime = NumberRange.new(1.2, 2.2)
	pe.Speed = NumberRange.new(2, 5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Parent = trim

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ClaimBossPackPrompt"
	prompt.ActionText = "Open Boss Seed Chest"
	prompt.ObjectText = def.displayName .. " Spoils"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 16
	prompt.RequiresLineOfSight = false
	prompt.Parent = base

	local claimed = false
	prompt.Triggered:Connect(function(player)
		if claimed then return end
		claimed = true
		prompt.Enabled = false

		local isLegendary = (math.random() <= (def.legendaryChance or 0.4))
		local rarity = isLegendary and "Legendary" or "Rare"
		_G.AddPack(player, rarity, 2)
		notifyPlayerReward(
			player,
			"✨ 2 " .. rarity:upper() .. " SEED PACKS!",
			"From " .. def.displayName .. ". Slash them open in your SEEDS bag",
			isLegendary and Color3.fromRGB(255, 195, 50) or Color3.fromRGB(80, 180, 255)
		)

		chestModel:Destroy()
	end)

	chestModel.Parent = activeMobsFolder
	Debris:AddItem(chestModel, 60)
end

-- Build a low-part procedural Biome-Themed Creature / Camp Monster / Boss Model with HumanoidRootPart + Humanoid
local function buildMobModel(mobType, def, spawnCFrame)
	local s = def.scale or 1.0
	local variant = def.variant or ""
	local model = Instance.new("Model")
	model.Name = def.displayName

	local function weldPart(part, parentPart)
		part.CanTouch = false
		if part.Name ~= "Torso" then
			part.CastShadow = false
		end
		local wc = Instance.new("WeldConstraint")
		wc.Part0 = parentPart
		wc.Part1 = part
		wc.Parent = part
	end

	local function attachMotor(parentPart, childPart, jointName, pivotPos)
		childPart.CanTouch = false
		if childPart.Name ~= "Torso" then
			childPart.CastShadow = false
		end
		local pivotCF = CFrame.new(pivotPos)
		local m = Instance.new("Motor6D")
		m.Name = jointName
		m.Part0 = parentPart
		m.Part1 = childPart
		m.C0 = parentPart.CFrame:ToObjectSpace(pivotCF)
		m.C1 = childPart.CFrame:ToObjectSpace(pivotCF)
		m.Parent = parentPart
		return m
	end

	local arch = def.archetype
	local rootYOffset = (arch == "Raptor" and 2.35 * s)
		or (arch == "Krug" and 2.35 * s)
		or (3.0 * s)
	local hipHeight = (arch == "Raptor" and 1.35 * s)
		or (arch == "Krug" and 1.25 * s)
		or (1.8 * s)

	local rootCF = CFrame.new(spawnCFrame.Position + Vector3.new(0, rootYOffset, 0))

	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = Vector3.new(2.2 * s, 2.0 * s, 2.0 * s)
	hrp.CFrame = rootCF
	hrp.Transparency = 1
	hrp.CanCollide = false
	hrp.CanTouch = false
	hrp.Anchored = false
	hrp.Parent = model

	local torso, head

	if arch == "Raptor" then
		-- Sleek horizontal feathered Razorbeak Raptor silhouette + Biome Plume/Wing Accents
		torso = Instance.new("Part")
		torso.Name = "Torso"
		torso.Size = Vector3.new(1.75 * s, 1.55 * s, 2.85 * s)
		torso.CFrame = rootCF * CFrame.Angles(math.rad(-10), 0, 0)
		torso.Color = def.bodyColor
		torso.Material = Enum.Material.SmoothPlastic
		torso.CanCollide = true
		torso.Anchored = false
		torso.Parent = model
		attachMotor(hrp, torso, "RootJoint", rootCF.Position)

		head = Instance.new("Part")
		head.Name = "Head"
		head.Size = Vector3.new(1.35 * s, 1.35 * s, 1.45 * s)
		head.CFrame = rootCF * CFrame.new(0, 1.15 * s, -1.25 * s)
		head.Color = def.secondaryColor
		head.Material = Enum.Material.SmoothPlastic
		head.CanCollide = false
		head.Anchored = false
		head.Parent = model
		attachMotor(torso, head, "Neck", rootCF.Position + Vector3.new(0, 0.58 * s, -1.0 * s))

		local beak = Instance.new("WedgePart")
		beak.Name = "Beak"
		beak.Size = Vector3.new(0.75 * s, 0.72 * s, 1.35 * s)
		beak.CFrame = head.CFrame * CFrame.new(0, -0.12 * s, -1.25 * s) * CFrame.Angles(math.rad(-14), 0, 0)
		beak.Color = def.accentColor
		beak.Material = Enum.Material.SmoothPlastic
		beak.CanCollide = false
		beak.Anchored = false
		beak.Parent = model
		weldPart(beak, head)

		local crest = Instance.new("WedgePart")
		crest.Name = "CrownPlume"
		crest.Size = Vector3.new(0.45 * s, 1.05 * s, 1.72 * s)
		crest.CFrame = head.CFrame * CFrame.new(0, 0.88 * s, 0.35 * s) * CFrame.Angles(math.rad(22), math.rad(180), 0)
		crest.Color = def.accentColor
		crest.Material = Enum.Material.Neon
		crest.CanCollide = false
		crest.Anchored = false
		crest.Parent = model
		weldPart(crest, head)

		for _, side in ipairs({ -1, 1 }) do
			local eye = Instance.new("Part")
			eye.Name = "Eye"
			eye.Size = Vector3.new(0.18 * s, 0.24 * s, 0.34 * s)
			eye.CFrame = head.CFrame * CFrame.new(side * 0.66 * s, 0.16 * s, -0.28 * s)
			eye.Color = def.accentColor
			eye.Material = Enum.Material.Neon
			eye.CanCollide = false
			eye.Anchored = false
			eye.Parent = model
			weldPart(eye, head)

			local wing = Instance.new("WedgePart")
			wing.Name = side < 0 and "LeftWing" or "RightWing"
			wing.Size = Vector3.new(0.42 * s, 1.35 * s, 2.35 * s)
			wing.CFrame = rootCF * CFrame.new(side * 1.12 * s, 0.22 * s, 0.15 * s) * CFrame.Angles(math.rad(14), math.rad(180 + side * 16), math.rad(-side * 34))
			wing.Color = def.secondaryColor
			wing.Material = Enum.Material.SmoothPlastic
			wing.CanCollide = false
			wing.Anchored = false
			wing.Parent = model
			attachMotor(torso, wing, side < 0 and "LeftWing" or "RightWing", rootCF.Position + Vector3.new(side * 0.86 * s, 0.36 * s, -0.35 * s))

			if variant == "Twilight" then
				local runeTip = Instance.new("Part")
				runeTip.Name = "WingRuneTip"
				runeTip.Size = Vector3.new(0.28 * s, 0.28 * s, 0.85 * s)
				runeTip.CFrame = wing.CFrame * CFrame.new(0, 0.45 * s, 0.85 * s)
				runeTip.Color = def.accentColor
				runeTip.Material = Enum.Material.Neon
				runeTip.CanCollide = false
				runeTip.Anchored = false
				runeTip.Parent = model
				weldPart(runeTip, wing)
			end

			local leg = Instance.new("Part")
			leg.Name = side < 0 and "Left Leg" or "Right Leg"
			leg.Size = Vector3.new(0.45 * s, 1.65 * s, 0.45 * s)
			leg.CFrame = rootCF * CFrame.new(side * 0.55 * s, -1.35 * s, 0.15 * s)
			leg.Color = def.accentColor
			leg.Material = Enum.Material.SmoothPlastic
			leg.CanCollide = false
			leg.Anchored = false
			leg.Parent = model
			attachMotor(torso, leg, side < 0 and "LeftHip" or "RightHip", rootCF.Position + Vector3.new(side * 0.55 * s, -0.62 * s, 0.15 * s))
		end

		local tail = Instance.new("WedgePart")
		tail.Name = "TailFeathers"
		tail.Size = Vector3.new(1.35 * s, 0.65 * s, 2.25 * s)
		tail.CFrame = rootCF * CFrame.new(0, 0.35 * s, 2.15 * s) * CFrame.Angles(math.rad(18), math.rad(180), 0)
		tail.Color = (variant == "Sunstone" or variant == "Crimson") and def.accentColor or def.secondaryColor
		tail.Material = Enum.Material.SmoothPlastic
		tail.CanCollide = false
		tail.Anchored = false
		tail.Parent = model
		attachMotor(torso, tail, "TailJoint", rootCF.Position + Vector3.new(0, 0.22 * s, 1.28 * s))

	elseif arch == "Krug" then
		-- a boulder with moss, ice or amber on its back. The smallest one is only a face with feet
		local look = KRUG_LOOK[variant] or KRUG_LOOK.Mossback
		local function piece(name, mesh, at, k, color)
			local p = protos[mesh]:Clone()
			local offset = p:GetAttribute("Offset") * k
			for a in pairs(p:GetAttributes()) do p:SetAttribute(a, nil) end
			p.Name, p.Size, p.CFrame = name, p.Size * k, rootCF * at * CFrame.new(offset)
			if color then p.Color = color end
			p.Anchored, p.CanCollide, p.CanQuery = false, name == "Torso", true
			p.Parent = model
			return p
		end
		local function joint(p, on, name, x, y, z) attachMotor(on, p, name, (rootCF * CFrame.new(x * s, y * s, z * s)).Position) end
		if s < 0.6 then
			torso = piece("Torso", "krugPebble", CFrame.new(0, -0.35 * s, 0), 1.2 * s, look.stone)
			joint(torso, hrp, "RootJoint", 0, 0, 0)
			head = piece("Head", "mobEyes", CFrame.new(0, 0.05 * s, -1.75 * s), 1.15 * s)
			joint(head, torso, "Neck", 0, 0.05, -1.75)
			weldPart(piece("Growth", look.mesh, CFrame.new(0, 0.1 * s, 0), 0.62 * s, look.growth), torso)
		else
			torso = piece("Torso", "krugBody", CFrame.new(0, 0.1 * s, 0), 1.05 * s, look.stone)
			joint(torso, hrp, "RootJoint", 0, 0, 0)
			weldPart(piece("Growth", look.mesh, CFrame.new(0, 0.1 * s, 0), 1.05 * s, look.growth), torso)
			head = piece("Head", "krugHead", CFrame.new(0, 0.35 * s, -1.75 * s), 1.05 * s, look.stone)
			joint(head, torso, "Neck", 0, 0.25, -1.25)
			weldPart(piece("Eyes", "mobEyes", CFrame.new(0, 0.55 * s, -2.6 * s), 0.95 * s), head)
			joint(piece("Right Arm", "krugArm", CFrame.new(1.85 * s, 0.6 * s, -0.35 * s), 1.05 * s, look.stone), torso, "RightShoulder", 1.85, 0.6, -0.35)
			joint(piece("Left Arm", "krugArm", CFrame.new(-1.85 * s, 0.5 * s, -0.3 * s), 0.86 * s, look.dark), torso, "LeftShoulder", -1.85, 0.5, -0.3)
		end
		for _, side in ipairs({ -1, 1 }) do
			local small = s < 0.6
			local x, y, z = side * (small and 0.7 or 0.8), small and -1.85 or -1.65, small and 0 or 0.25
			joint(piece(side < 0 and "Left Leg" or "Right Leg", "krugLeg", CFrame.new(x * s, y * s, z * s), (small and 0.8 or 1) * s, look.dark), torso, side < 0 and "LeftHip" or "RightHip", x, y + 0.6, z)
		end

	else
		-- Classic Humanoid Golem / Construct / Boss Silhouette
		local bodyMat = def.isIceBoss and Enum.Material.Ice or Enum.Material.Slate

		torso = Instance.new("Part")
		torso.Name = "Torso"
		torso.Size = Vector3.new(2.4 * s, 2.6 * s, 1.5 * s)
		torso.CFrame = rootCF
		torso.Color = def.bodyColor
		torso.Material = bodyMat
		torso.CanCollide = true
		torso.Anchored = false
		torso.Parent = model
		attachMotor(hrp, torso, "RootJoint", rootCF.Position)

		local core = Instance.new("Part")
		core.Name = "ArcaneCore"
		core.Size = Vector3.new(1.1 * s, 1.2 * s, 1.6 * s)
		core.CFrame = rootCF * CFrame.new(0, 0.1 * s, 0)
		core.Color = def.accentColor
		core.Material = Enum.Material.Neon
		core.CanCollide = false
		core.Anchored = false
		core.Parent = model
		weldPart(core, torso)

		head = Instance.new("Part")
		head.Name = "Head"
		head.Size = Vector3.new(1.6 * s, 1.5 * s, 1.6 * s)
		head.CFrame = rootCF * CFrame.new(0, 2.05 * s, 0)
		head.Color = def.secondaryColor
		head.Material = bodyMat
		head.CanCollide = false
		head.Anchored = false
		head.Parent = model
		attachMotor(torso, head, "Neck", rootCF.Position + Vector3.new(0, 1.3 * s, 0))

		for _, side in ipairs({ -0.38, 0.38 }) do
			local eye = Instance.new("Part")
			eye.Name = "Eye"
			eye.Size = Vector3.new(0.32 * s, 0.22 * s, 0.2 * s)
			eye.CFrame = head.CFrame * CFrame.new(side * s, 0.15 * s, -0.75 * s)
			eye.Color = def.accentColor
			eye.Material = Enum.Material.Neon
			eye.CanCollide = false
			eye.Anchored = false
			eye.Parent = model
			weldPart(eye, head)
		end

		for _, side in ipairs({ -1, 1 }) do
			local arm = Instance.new("Part")
			arm.Name = side == -1 and "Left Arm" or "Right Arm"
			arm.Size = Vector3.new(0.95 * s, 2.4 * s, 0.95 * s)
			arm.CFrame = rootCF * CFrame.new(side * 1.75 * s, 0, 0)
			arm.Color = def.bodyColor
			arm.Material = bodyMat
			arm.CanCollide = false
			arm.Anchored = false
			arm.Parent = model
			attachMotor(torso, arm, side == -1 and "LeftShoulder" or "RightShoulder", rootCF.Position + Vector3.new(side * 1.5 * s, 1.0 * s, 0))

			local crest = Instance.new("Part")
			crest.Name = "ShoulderCrest"
			crest.Size = Vector3.new(0.75 * s, 1.4 * s, 0.75 * s)
			crest.CFrame = rootCF * CFrame.new(side * 1.85 * s, 1.35 * s, 0) * CFrame.Angles(0, 0, math.rad(-side * 24))
			crest.Color = def.accentColor
			crest.Material = Enum.Material.Neon
			crest.CanCollide = false
			crest.Anchored = false
			crest.Parent = model
			weldPart(crest, arm)

			if def.isIceBoss then
				local gauntlet = Instance.new("Part")
				gauntlet.Name = "IceGauntlet"
				gauntlet.Size = Vector3.new(1.25 * s, 1.45 * s, 1.25 * s)
				gauntlet.CFrame = arm.CFrame * CFrame.new(0, -0.35 * s, 0)
				gauntlet.Color = def.secondaryColor
				gauntlet.Material = Enum.Material.Ice
				gauntlet.Transparency = 0.15
				gauntlet.CanCollide = false
				gauntlet.Anchored = false
				gauntlet.Parent = model
				weldPart(gauntlet, arm)

				local icicleSpike = Instance.new("WedgePart")
				icicleSpike.Name = "ShoulderIcicle"
				icicleSpike.Size = Vector3.new(0.65 * s, 2.2 * s, 0.85 * s)
				icicleSpike.CFrame = rootCF * CFrame.new(side * 2.15 * s, 2.1 * s, 0) * CFrame.Angles(0, 0, math.rad(-side * 32))
				icicleSpike.Color = def.bodyColor
				icicleSpike.Material = Enum.Material.Ice
				icicleSpike.CanCollide = false
				icicleSpike.Anchored = false
				icicleSpike.Parent = model
				weldPart(icicleSpike, arm)
			end
		end

		for _, side in ipairs({ -0.65, 0.65 }) do
			local leg = Instance.new("Part")
			leg.Name = side < 0 and "Left Leg" or "Right Leg"
			leg.Size = Vector3.new(0.95 * s, 2.2 * s, 0.95 * s)
			leg.CFrame = rootCF * CFrame.new(side * s, -2.1 * s, 0)
			leg.Color = def.secondaryColor
			leg.Material = bodyMat
			leg.CanCollide = false
			leg.Anchored = false
			leg.Parent = model
			attachMotor(torso, leg, side < 0 and "LeftHip" or "RightHip", rootCF.Position + Vector3.new(side * s, -1.15 * s, 0))
		end

		if def.isBoss then
			for i = -1, 1 do
				local spire = Instance.new("Part")
				spire.Name = "BossSpire"
				spire.Size = Vector3.new(0.55 * s, (2.2 - math.abs(i) * 0.4) * s, 0.55 * s)
				spire.CFrame = rootCF * CFrame.new(i * 0.85 * s, 2.4 * s, 0.65 * s) * CFrame.Angles(math.rad(-20), 0, math.rad(-i * 15))
				spire.Color = def.accentColor
				spire.Material = Enum.Material.Neon
				spire.CanCollide = false
				spire.Anchored = false
				spire.Parent = model
				weldPart(spire, torso)
			end

			if def.isIceBoss then
				local iceChest = Instance.new("Part")
				iceChest.Name = "GlacierChestPlate"
				iceChest.Size = Vector3.new(2.65 * s, 2.2 * s, 1.75 * s)
				iceChest.CFrame = rootCF * CFrame.new(0, 0.15 * s, 0)
				iceChest.Color = def.bodyColor
				iceChest.Material = Enum.Material.Ice
				iceChest.Transparency = 0.22
				iceChest.CanCollide = false
				iceChest.Anchored = false
				iceChest.Parent = model
				weldPart(iceChest, torso)

				for k = -1, 1 do
					local crownShard = Instance.new("WedgePart")
					crownShard.Name = "IceCrownShard"
					crownShard.Size = Vector3.new(0.35 * s, (1.1 - math.abs(k) * 0.2) * s, 0.45 * s)
					crownShard.CFrame = head.CFrame * CFrame.new(k * 0.45 * s, 1.15 * s, 0) * CFrame.Angles(0, 0, math.rad(-k * 18))
					crownShard.Color = def.accentColor
					crownShard.Material = Enum.Material.Neon
					crownShard.CanCollide = false
					crownShard.Anchored = false
					crownShard.Parent = model
					weldPart(crownShard, head)
				end
			end

			local bossLight = Instance.new("PointLight")
			bossLight.Color = def.accentColor
			bossLight.Brightness = 1.2
			bossLight.Range = 26
			bossLight.Parent = core
		end
	end

	-- Lightweight Particle Aura (skipped on tiny swarm hatchlings/pebbles to save GPU fillrate!)
	if s >= 0.72 then
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "MobAura"
		pe.Color = ColorSequence.new(def.particleColor)
		pe.LightEmission = 0.85
		pe.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.32 * s),
			NumberSequenceKeypoint.new(1, 0),
		})
		pe.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		})
		pe.Lifetime = NumberRange.new(0.9, 1.6)
		pe.Rate = def.isBoss and 15 or 5
		pe.Speed = NumberRange.new(1.2, 3.0)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = torso
	end

	local hum = Instance.new("Humanoid")
	hum.MaxHealth = def.maxHealth
	hum.Health = def.maxHealth
	hum.WalkSpeed = def.walkSpeed
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HipHeight = hipHeight
	hum.Parent = model

	-- stand with the feet on the ground: measure them, because the humanoid adds the leg length on top of HipHeight
	local low = hrp.Position.Y - hrp.Size.Y / 2
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local cf, half = p.CFrame, p.Size / 2
			low = math.min(low, p.Position.Y - math.abs(cf.RightVector.Y) * half.X - math.abs(cf.UpVector.Y) * half.Y - math.abs(cf.LookVector.Y) * half.Z)
		end
	end
	local leg = model:FindFirstChild("Left Leg")
	hum.HipHeight = hrp.Position.Y - low - hrp.Size.Y / 2 - (leg and leg.Size.Y or 0)
	model:SetAttribute("FootDrop", hrp.Position.Y - low)

	model:SetAttribute("BaseWalkSpeed", def.walkSpeed)
	model:SetAttribute("KillRewardScale", def.killScale or 1.0)
	model:SetAttribute("MobType", mobType) -- quests ask for it
	model:SetAttribute("MobArchetype", arch or "Humanoid")
	model:SetAttribute("MobScale", s)
	model:SetAttribute("MobAccent", def.accentColor)
	model:SetAttribute("IsBoss", def.isBoss == true)

	local isMini = (s < 0.65)
	local bg = Instance.new("BillboardGui")
	bg.Name = "HealthBarGui"
	bg.Adornee = head
	bg.Size = def.isBoss and UDim2.new(0, 170, 0, 38)
		or (isMini and UDim2.new(0, 82, 0, 22) or UDim2.new(0, 118, 0, 28))
	bg.StudsOffset = Vector3.new(0, math.max(1.25, 1.75 * s), 0)
	bg.AlwaysOnTop = false
	bg.MaxDistance = def.isBoss and 110 or (isMini and 48 or 65)
	bg.Parent = head

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, 0, 0, isMini and 11 or 15)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = def.isBoss and 13 or (isMini and 9 or 11)
	nameLbl.TextColor3 = def.isBoss and def.accentColor or Color3.fromRGB(235, 235, 245)
	nameLbl.TextStrokeTransparency = 0.3
	nameLbl.Text = def.displayName
	nameLbl.Parent = bg

	local barBack = Instance.new("Frame")
	barBack.Size = UDim2.new(1, 0, 0, def.isBoss and 11 or (isMini and 6 or 8))
	barBack.Position = UDim2.new(0, 0, 0, isMini and 13 or 17)
	barBack.BackgroundColor3 = Color3.fromRGB(24, 20, 32)
	barBack.BorderSizePixel = 0
	barBack.Parent = bg

	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0, 4)
	barCorner.Parent = barBack

	local barFill = Instance.new("Frame")
	barFill.Name = "Fill"
	barFill.Size = UDim2.new(1, 0, 1, 0)
	barFill.BackgroundColor3 = def.accentColor
	barFill.BorderSizePixel = 0
	barFill.Parent = barBack

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 4)
	fillCorner.Parent = barFill

	local hpText = Instance.new("TextLabel")
	hpText.Size = UDim2.new(1, 0, 1, 0)
	hpText.BackgroundTransparency = 1
	hpText.Font = Enum.Font.GothamBold
	hpText.TextSize = isMini and 8 or 9
	hpText.TextColor3 = Color3.fromRGB(255, 255, 255)
	hpText.TextStrokeTransparency = 0.4
	hpText.Text = math.floor(hum.Health) .. " / " .. def.maxHealth
	hpText.Parent = barBack

	hum.HealthChanged:Connect(function(newHP)
		local ratio = math.clamp(newHP / math.max(1, def.maxHealth), 0, 1)
		barFill.Size = UDim2.new(ratio, 0, 1, 0)
		hpText.Text = math.max(0, math.floor(newHP)) .. " / " .. def.maxHealth
	end)

	model.PrimaryPart = hrp
	if def.isBoss then
		BossBrain.dress(model, def)
		bg.StudsOffset = Vector3.new(0, 7.5, 0)
	end
	model.Parent = activeMobsFolder
	return model, hum, hrp
end

local function getNearestPlayer(pos, maxDist)
	local bestPlr, bestRoot, bestHum, bestDist
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			local d = (root.Position - pos).Magnitude
			if d <= maxDist and (not bestDist or d < bestDist) then
				bestPlr, bestRoot, bestHum, bestDist = plr, root, hum, d
			end
		end
	end
	return bestPlr, bestRoot, bestHum, bestDist
end

local function getGroundY(pos)
	local exclude = { activeMobsFolder }
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(exclude, plr.Character)
		end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = exclude
	local origin = Vector3.new(pos.X, pos.Y + 12, pos.Z)
	local hit = workspace:Raycast(origin, Vector3.new(0, -110, 0), rp)
	return hit and hit.Position.Y or (pos.Y - 3)
end

local function playKrugSplitBurst(pos, accentColor)
	local ring = Instance.new("Part")
	ring.Name = "KrugSplitBurst"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.25, 1.5, 1.5)
	ring.CFrame = CFrame.new(pos.X, getGroundY(pos) + 0.2, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanTouch = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = accentColor
	ring.Transparency = 0.25
	ring.Parent = workspace

	TweenService:Create(ring, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.25, 8.5, 8.5),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, 0.36)
end

local function runCreatureUnit(mobType, def, spawnPos, campHomePos, campState, onUnitFinalized, popVelocity)
	local groundSpawnPos = Vector3.new(spawnPos.X, getGroundY(spawnPos), spawnPos.Z)
	local model, hum, hrp = buildMobModel(mobType, def, CFrame.new(groundSpawnPos))
	if popVelocity then
		hrp.AssemblyLinearVelocity = popVelocity
	end

	local lastAttack = 0
	local attackIndex = 0
	local attackingUntil = 0
	local lastHP = def.maxHealth
	local lastFlinchAt = 0
	local dead = false

	local function chooseMobMove()
		attackIndex += 1
		if def.archetype == "Raptor" then
			return (attackIndex % 2 == 1) and "BeakSnap" or "TalonLunge", 0.24
		else
			return (attackIndex % 2 == 1) and "BoulderSmash" or "ShoulderBash", 0.38
		end
	end

	local function isMobCCd()
		return model:GetAttribute("VineRooted")
			or model:GetAttribute("RubyRooted")
			or model:GetAttribute("WalnutStunned")
			or model:GetAttribute("CombatStunned")
			or model:GetAttribute("Dazed")
	end

	local function restoreMobSpeed()
		if dead or not model.Parent or hum.Health <= 0 then return end
		if isMobCCd() then
			hum.WalkSpeed = 0
		elseif model:GetAttribute("VineThicketSlowed") then
			hum.WalkSpeed = (def.walkSpeed or 12) / 2
		else
			hum.WalkSpeed = def.walkSpeed or 12
		end
	end

	hum.HealthChanged:Connect(function(newHP)
		local drop = lastHP - newHP
		lastHP = newHP
		if drop >= 1 and newHP > 0 and not dead and (tick() - lastFlinchAt) >= 0.14 then
			lastFlinchAt = tick()
			MobAnimEvent:FireAllClients(model, "HitFlinch", (drop >= 24) and 0.30 or 0.18, hrp.Position)
		end
		if newHP < hum.MaxHealth and campState then
			local _, nearRoot = getNearestPlayer(hrp.Position, 55)
			if nearRoot then
				campState.alertTarget = nearRoot
				campState.alertUntil = tick() + 5.0
			end
		end
	end)

	hum.Died:Connect(function()
		if dead then return end
		dead = true

		local deathPos = hrp.Position
		MobAnimEvent:FireAllClients(model, "Death", 1.15, deathPos)
		local killerPlr = tick() - (model:GetAttribute("LastHitAt") or 0) < 0.5 and Players:GetPlayerByUserId(model:GetAttribute("LastHitByUserId") or 0) or getNearestPlayer(deathPos, 115)
		if killerPlr then
			local nectarMult, growthMult = 1.0, 1.0
			if _G.GetWeatherBiomeMultiplier then
				nectarMult, growthMult = _G.GetWeatherBiomeMultiplier(deathPos)
			end
			local ls = killerPlr:FindFirstChild("leaderstats")
			local nectar = ls and ls:FindFirstChild("Gold")
			if nectar and def.bonusNectar then
				nectar.Value += math.max(1, math.floor(def.bonusNectar * 0.45 * nectarMult + 0.5))
			end
			if _G.AddCombatGrowth and def.bonusGrowth then
				_G.AddCombatGrowth(killerPlr, def.bonusGrowth * 0.5, false, false, growthMult)
			end
		end

		if def.isBoss then
			-- bosses burst into pollen: enough for a good seed, if you can carry it home
			local dropPos = Vector3.new(deathPos.X, getGroundY(deathPos), deathPos.Z)
			local function drop()
				if _G.DropPollen then
					_G.DropPollen(dropPos, 60)
					if _G.DropNectar then _G.DropNectar(dropPos, def.isIceBoss and 30 or 40) end
					if _G.Bloom then _G.Bloom.event:FireAllClients("BossDown", def.isIceBoss and "The Colossus" or "Malakor") end
					if _G.BossEgg then _G.BossEgg(def.isIceBoss and "Ice" or "Void", dropPos) end -- EggDrops
				else
					spawnBossSeedChest(dropPos, def)
				end
			end
			if killerPlr then BossBrain.slain(killerPlr, model, drop) else drop() end -- it waits until the killer has seen their film
		elseif _G.DropPollen then
			_G.DropPollen(deathPos, math.clamp(math.floor(def.maxHealth / 36 + 0.5), 1, 6))
		end

		if def.splitInto and campState and campState.spawnSplitChildren then
			playKrugSplitBurst(deathPos, def.accentColor)
			campState.spawnSplitChildren(def.splitInto, def.splitCount or 2, deathPos)
		end

		task.delay(def.isBoss and 3.2 or (def.scale and def.scale < 0.7) and 1.1 or 1.8, function()
			if model and model.Parent then
				model:Destroy()
			end
		end)

		if onUnitFinalized then
			onUnitFinalized()
		end
	end)

	if def.isBoss then
		task.spawn(BossBrain.run, model, hum, hrp, def, campHomePos)
		return
	end

	task.spawn(function()
		while not dead and model.Parent and hum.Health > 0 do
			if model:GetAttribute("VineRooted") or model:GetAttribute("RubyRooted") or model:GetAttribute("WalnutStunned") or model:GetAttribute("CombatStunned") or model:GetAttribute("Dazed") then -- Dazed: SunflareHandler lets it stagger about
				task.wait(0.2)
				continue
			end

			local distFromHome = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(campHomePos.X, 0, campHomePos.Z)).Magnitude

			if not model:GetAttribute("VineCaged") and distFromHome > (def.leashRange or 48) then
				hum:MoveTo(campHomePos)
				hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * 0.08)
				task.wait(0.75)
			else
				local targetPlr, targetRoot, targetHum, targetDist = getNearestPlayer(hrp.Position, def.aggroRange or 35)

				if not targetRoot and campState and campState.alertTarget and campState.alertTarget.Parent and tick() < (campState.alertUntil or 0) then
					local ar = campState.alertTarget
					local char = ar.Parent
					local aHum = char and char:FindFirstChildOfClass("Humanoid")
					if aHum and aHum.Health > 0 then
						local d = (ar.Position - hrp.Position).Magnitude
						if d <= (def.leashRange or 48) then
							targetRoot, targetHum, targetDist = ar, aHum, d
						end
					end
				end

				if targetRoot and targetHum then
					if campState then
						campState.alertTarget = targetRoot
						campState.alertUntil = math.max(campState.alertUntil or 0, tick() + 2.5)
					end

					hum:MoveTo(targetRoot.Position)

					local atkCD = def.attackCooldown or 1.35
					if targetDist <= (def.attackRange or 6.2) and (tick() - lastAttack) >= atkCD and tick() >= attackingUntil then
						local moveName, windup = chooseMobMove()
						lastAttack = tick()
						attackingUntil = tick() + windup + 0.18

						-- Slow slightly during windup so player can read & dodge/parry the telegraph
						if not isMobCCd() then
							hum.WalkSpeed = math.max(1.5, (def.walkSpeed or 12) * 0.22)
						end
						MobAnimEvent:FireAllClients(model, moveName, windup, targetRoot.Position)

						local capturedTargetRoot = targetRoot
						local capturedTargetHum = targetHum
						local hitDmg = (moveName == "HeavySlam") and math.round((def.damage or 10) * 1.25) or (def.damage or 10)
						task.delay(windup, function()
							if not dead and model.Parent and hum.Health > 0 then
								restoreMobSpeed()
								if not isMobCCd() and capturedTargetRoot and capturedTargetRoot.Parent and capturedTargetHum and capturedTargetHum.Health > 0 then
									local hitDist = (capturedTargetRoot.Position - hrp.Position).Magnitude
									if hitDist <= (def.attackRange or 6.2) + 3.5 then
										mobHit(capturedTargetHum, hitDmg)
										local tChar = capturedTargetRoot.Parent
										if tChar and not tChar:GetAttribute("CombatInvuln") and not tChar:GetAttribute("CombatParryWindow") and not tChar:GetAttribute("CombatBlocking") then
											local push = capturedTargetRoot.Position - hrp.Position
											local flat = Vector3.new(push.X, 0, push.Z)
											local pushDir = (flat.Magnitude > 0.05) and flat.Unit or Vector3.new(0, 0, -1)
											local kb = (moveName == "HeavySlam" or moveName == "BoulderSmash") and 22 or 12
											capturedTargetRoot.AssemblyLinearVelocity = pushDir * kb + Vector3.new(0, 10, 0)
										end
									end
								end
							end
						end)
					end

					task.wait(0.22)
				else
					local angle = math.random() * math.pi * 2
					local r = (def.scale and def.scale < 0.7) and math.random(2, 6) or math.random(3, 9)
					local wanderPos = spawnPos + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
					hum:MoveTo(wanderPos)
					task.wait(math.random(22, 36) / 10)
				end
			end
		end
	end)
end

local function startSpawnerForMarker(marker)
	if not marker:IsA("BasePart") then return end
	marker.CanCollide = false
	marker.CanTouch = false
	marker.CanQuery = false
	marker.Anchored = true
	marker.Transparency = 1

	local campType = marker:GetAttribute("CampType")
	local variant = marker:GetAttribute("CampVariant")
	local homePos = Vector3.new(marker.Position.X, getGroundY(marker.Position), marker.Position.Z)

	if campType == "Raptors" then
		local alphaDef = resolveDefWithVariant(MOB_DEFS.RaptorAlpha, variant or "Crimson")
		local miniDef = resolveDefWithVariant(MOB_DEFS.RaptorMini, variant or "Crimson")
		local respawnDelay = marker:GetAttribute("RespawnTime") or alphaDef.respawnTime or 8.0

		local function spawnRaptorFlock()
			local campState = { living = 5, alertTarget = nil, alertUntil = 0 }
			local respawnScheduled = false
			local function onMemberDied()
				campState.living -= 1
				if campState.living <= 0 and not respawnScheduled then
					respawnScheduled = true
					task.delay(respawnDelay, spawnRaptorFlock)
				end
			end

			runCreatureUnit("RaptorAlpha", alphaDef, homePos, homePos, campState, onMemberDied)
			for i = 1, 4 do
				local ang = (i / 4) * math.pi * 2 + 0.4
				local offset = Vector3.new(math.cos(ang) * 5.4, 0, math.sin(ang) * 5.4)
				runCreatureUnit("RaptorMini", miniDef, homePos + offset, homePos, campState, onMemberDied)
			end
		end

		spawnRaptorFlock()

	elseif campType == "Krugs" then
		local ancientDef = resolveDefWithVariant(MOB_DEFS.AncientKrug, variant or "Mossback")
		local mediumDef = resolveDefWithVariant(MOB_DEFS.MediumKrug, variant or "Mossback")
		local miniDef = resolveDefWithVariant(MOB_DEFS.MiniKrug, variant or "Mossback")
		local respawnDelay = marker:GetAttribute("RespawnTime") or ancientDef.respawnTime or 9.0

		local krugDefs = {
			AncientKrug = ancientDef,
			MediumKrug = mediumDef,
			MiniKrug = miniDef,
		}

		local function spawnKrugCamp()
			local campState = { living = 2, alertTarget = nil, alertUntil = 0 }
			local respawnScheduled = false

			local function onKrugDied()
				campState.living -= 1
				if campState.living <= 0 and not respawnScheduled then
					respawnScheduled = true
					task.delay(respawnDelay, spawnKrugCamp)
				end
			end

			campState.spawnSplitChildren = function(childType, count, parentDeathPos)
				local cDef = krugDefs[childType]
				if not cDef then return end
				campState.living += count
				for i = 1, count do
					local ang = (i / count) * math.pi * 2 + math.random() * 0.6
					local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
					local childPos = parentDeathPos + dir * 3.0
					local popVel = Vector3.new(dir.X * 11, 20, dir.Z * 11)
					runCreatureUnit(childType, cDef, childPos, homePos, campState, onKrugDied, popVel)
				end
			end

			runCreatureUnit("AncientKrug", ancientDef, homePos + Vector3.new(-3.2, 0, 0), homePos, campState, onKrugDied)
			runCreatureUnit("MediumKrug", mediumDef, homePos + Vector3.new(3.5, 0, 1.2), homePos, campState, onKrugDied)
		end

		spawnKrugCamp()

	else
		local mobType = marker:GetAttribute("MobType") -- a boss
		local def = resolveDefWithVariant(MOB_DEFS[mobType], variant)
		local respawnDelay = marker:GetAttribute("RespawnTime") or def.respawnTime or 13

		local function spawnSingle()
			runCreatureUnit(mobType, def, homePos, homePos, nil, function()
				task.delay(respawnDelay, spawnSingle)
			end)
		end

		spawnSingle()
	end
end

for _, marker in ipairs(spawnsFolder:GetChildren()) do
	task.spawn(startSpawnerForMarker, marker)
end

print("[MobSpawnerHandler] Spawned all Biome-Themed Mobs, Raptors Swarms, Splitting Krugs & Bosses!")
