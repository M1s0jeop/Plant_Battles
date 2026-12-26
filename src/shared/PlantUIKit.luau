-- PlantUIKit: Shared Classic Roblox Cartoon x Botanical Plant UI Component Library
-- Bold ink outlines, overhanging 3D beveled header planks, chunky candy buttons,
-- top gloss sheen, checkerboard fills, recessed moss trays, and decorative leaf sprigs.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local PlantUIKit = {}

local Palette = {
	Ink = Color3.fromRGB(20, 26, 22),
	DropShadow = Color3.fromRGB(10, 14, 12),
	White = Color3.fromRGB(255, 255, 255),

	-- Cozy dark botanical slate (panels, recessed wells, Ability Loadout / Seed Vault / Guide)
	ForestBodyTop = Color3.fromRGB(54, 78, 68),
	ForestBodyBot = Color3.fromRGB(34, 52, 46),
	ForestWell = Color3.fromRGB(26, 40, 35),
	ForestRow = Color3.fromRGB(36, 54, 48),
	ForestRim = Color3.fromRGB(76, 108, 94),

	-- Warm earthy wood/bark trim for the bottom Action Dock
	BarkTop = Color3.fromRGB(92, 68, 48),
	BarkBot = Color3.fromRGB(60, 44, 30),
	BarkLip = Color3.fromRGB(40, 28, 18),

	-- Sunlit cream parchment (Seed Shop body)
	CreamTop = Color3.fromRGB(253, 250, 238),
	CreamBot = Color3.fromRGB(238, 232, 212),

	-- Candy cartoon button & header pairs (Face / 3D Bottom Lip)
	EmeraldFace = Color3.fromRGB(64, 214, 108),
	EmeraldLip = Color3.fromRGB(32, 138, 66),

	TealFace = Color3.fromRGB(48, 200, 152),
	TealLip = Color3.fromRGB(24, 128, 96),

	GoldFace = Color3.fromRGB(255, 198, 48),
	GoldLip = Color3.fromRGB(196, 124, 14),

	CrimsonFace = Color3.fromRGB(238, 64, 74),
	CrimsonLip = Color3.fromRGB(164, 30, 42),

	SkyFace = Color3.fromRGB(72, 184, 255),
	SkyLip = Color3.fromRGB(36, 118, 190),

	BerryFace = Color3.fromRGB(238, 96, 178),
	BerryLip = Color3.fromRGB(164, 48, 118),

	SlateFace = Color3.fromRGB(82, 108, 116),
	SlateLip = Color3.fromRGB(48, 66, 74),

	CreamText = Color3.fromRGB(246, 248, 240),
	MutedText = Color3.fromRGB(178, 204, 190),
	DarkInkText = Color3.fromRGB(32, 42, 36),
}

-- UI look switch: "Doubled" (flat two-tone faces, fat ink outline, two stacked hard shadows, matches
-- the Cartoon icons) or "Classic" (original glossy gradients). Full copy of the original UI scripts:
-- backups/ui_v1_2026-12-22
local UI_STYLE = "Doubled"
local DOUBLED = UI_STYLE == "Doubled"
PlantUIKit.Doubled = DOUBLED

-- Skills menu season switch: "None" (permanent garden look) or "Christmas"
local MENU_SEASON = "None"
PlantUIKit.Season = DOUBLED and MENU_SEASON or "None"
PlantUIKit.Holiday = {
	candy_cane = "rbxassetid://110307964168736",
	gift = "rbxassetid://116183023918702",
	holly = "rbxassetid://124651781538799",
	santa_hat = "rbxassetid://103932606147383",
	snowflake = "rbxassetid://70630435590163",
	snow_cap = "rbxassetid://115262231869699",
}

if DOUBLED then
	local rgb = Color3.fromRGB
	for key, col in pairs({
		Ink = rgb(23, 26, 38), DropShadow = rgb(23, 26, 38),
		ForestBodyTop = rgb(56, 122, 92), ForestBodyBot = rgb(56, 122, 92),
		ForestWell = rgb(30, 74, 60), ForestRow = rgb(70, 142, 108), ForestRim = rgb(110, 184, 142),
		BarkTop = rgb(190, 122, 72), BarkBot = rgb(190, 122, 72), BarkLip = rgb(112, 62, 42),
		CreamTop = rgb(255, 243, 212), CreamBot = rgb(255, 243, 212),
		EmeraldFace = rgb(79, 209, 58), EmeraldLip = rgb(33, 134, 54),
		TealFace = rgb(44, 204, 172), TealLip = rgb(18, 122, 116),
		GoldFace = rgb(255, 200, 46), GoldLip = rgb(226, 118, 26),
		CrimsonFace = rgb(255, 80, 78), CrimsonLip = rgb(184, 28, 62),
		SkyFace = rgb(88, 186, 255), SkyLip = rgb(38, 108, 210),
		BerryFace = rgb(255, 112, 170), BerryLip = rgb(194, 40, 112),
		SlateFace = rgb(130, 150, 186), SlateLip = rgb(74, 90, 130),
		MutedText = rgb(204, 236, 214),
	}) do
		Palette[key] = col
	end
end

PlantUIKit.Palette = Palette
PlantUIKit.FontDisplay = Enum.Font.FredokaOne
PlantUIKit.FontBody = Enum.Font.GothamBold

-- Icon set switch: "Cartoon" (simple, chunky; source in assets/icons) or "Classic" (original)
local ICON_STYLE = "Cartoon"

local IconSets = {}

IconSets.Cartoon = {
	leaf_sprig = "rbxassetid://73297194762353",
	seeds = "rbxassetid://107750825518059",
	shop = "rbxassetid://111171327391639",
	skills = "rbxassetid://105157313281028",
	guide = "rbxassetid://110022680528016",
	settings = "rbxassetid://76088249264593",
	coin = "rbxassetid://93504123100873",
	seed_drop = "rbxassetid://109823598067822",
	pack_common = "rbxassetid://85167296652660",
	pack_rare = "rbxassetid://93822288961125",
	pack_legendary = "rbxassetid://137193562690827",
	heart = "rbxassetid://85233779061956",
	wrench = "rbxassetid://127825541010665",
	lock = "rbxassetid://115150149877761",
	plant_vine = "rbxassetid://129069728487502",
	plant_tomato = "rbxassetid://110700270069688",
	plant_onion = "rbxassetid://99323122748582",
	plant_kiwi = "rbxassetid://90857730668406",
	plant_banana = "rbxassetid://90284571964264",
	plant_coconut = "rbxassetid://124590299108124",
	plant_mushroom = "rbxassetid://98111998864378",
	plant_walnut = "rbxassetid://107974288237730",
	plant_rose = "rbxassetid://113286869870560",
	plant_flytrap = "rbxassetid://132300516714858",
	plant_pomegranate = "rbxassetid://139786659594226",
	plant_watermelon = "rbxassetid://78857085801882",
	plant_sunflower = "rbxassetid://119803406774459",
}

IconSets.Classic = {
	seeds = "rbxassetid://118791820686599",
	shop = "rbxassetid://103932313829298",
	skills = "rbxassetid://72704627503725",
	guide = "rbxassetid://98269806321633",
	settings = "rbxassetid://114803013460726",
	coin = "rbxassetid://109047648842422",
	seed_drop = "rbxassetid://135402318425833",
	pack_common = "rbxassetid://130221171623013",
	pack_rare = "rbxassetid://118531372465490",
	pack_legendary = "rbxassetid://93029163589952",
	heart = "rbxassetid://74287039591505",
	wrench = "rbxassetid://131995303660935",
	lock = "rbxassetid://88671089101551",

	plant_vine = "rbxassetid://102747364548268",
	plant_tomato = "rbxassetid://90133324105370",
	plant_onion = "rbxassetid://127480188511520",
	plant_kiwi = "rbxassetid://136417738702011",
	plant_banana = "rbxassetid://95625915126772",
	plant_coconut = "rbxassetid://93864246322966",
	plant_mushroom = "rbxassetid://89652710908715",
	plant_walnut = "rbxassetid://76867326448611",
	plant_rose = "rbxassetid://75699008469877",
	plant_flytrap = "rbxassetid://109857757561343",
	plant_pomegranate = "rbxassetid://120612060591987",
	plant_watermelon = "rbxassetid://88388312430440",
	plant_sunflower = "rbxassetid://75192641635660",
}

PlantUIKit.Icons = IconSets[ICON_STYLE]
for name, id in pairs({ -- quests: the same in both sets
	quest = "77869335187975", nectar = "117554604417077", paw = "100524807885844", water = "105942270138038", hive = "83089223123725",
	shield = "84568547439699", clock = "100279810085732", duel = "93945244163476", crown = "100955368559920", calendar = "128053565650615", check = "139937779045895",
	mob_thief = "92151770300138", mob_lurker = "75324268330855", mob_roller = "126963997058409", mob_snapper = "118928529860037", mob_gulper = "117356290072880", mob_fuse = "124835381944171",
	mob_violet = "116102523823348", mob_hound = "104141936319297", mob_stump = "97808521789483", mob_peng = "130746321522306", mob_prickle = "115180426678906", mob_burble = "138822197269999", mob_chili = "128924637873725",
	weapons = "93235042820298", w_sword = "134319978331303", w_twins = "118592132020938", w_thornsteel = "112335831691201", w_katana = "122465891963186", w_maul = "90866050072171", w_thornbow = "116554485396331", w_wand = "72616301873235", w_stinger = "81001089856717",
	egg_speckled = "125786662343822", egg_meadow = "108131903278279", egg_golden = "74230294300368",
	skins = "134180273591865", mana = "73107681958169", sprint = "100332494547395",
	mob_raptor = "97375406470484", mob_krug = "79258906338224", boss_ice = "80467503046225", boss_void = "101384877449065",
	-- slashing a seed pack open
	open_common = "108205483331052", open_rare = "116486325885825", open_legendary = "132211095663210", open_white = "95505748065113",
	open_rays = "112021244738115", open_cut = "116022816560438", open_spark = "131011400076919", sickle = "125161399351407",
}) do
	PlantUIKit.Icons[name] = "rbxassetid://" .. id
end

-- One icon per ability id (empty in Classic, so abilities fall back to their plant icon)
PlantUIKit.AbilityIcons = ICON_STYLE == "Cartoon" and {
	vine_grapple = "rbxassetid://110655802605938",
	vine_cage = "rbxassetid://105242641788714",
	vine_thicket = "rbxassetid://109338568133350",
	tomato = "rbxassetid://135004854658492",
	ketchup_slick = "rbxassetid://117893530196974",
	cherry_barrage = "rbxassetid://127021882742353",
	spring_onion = "rbxassetid://83772298154113",
	onion_breath = "rbxassetid://79751296923289",
	onion_meditation = "rbxassetid://116022351213408",
	kiwi_disengage = "rbxassetid://86235978106951",
	kiwi_toss = "rbxassetid://94525760893757",
	kiwi_orbit = "rbxassetid://119691718880509",
	banana_surf = "rbxassetid://138768170660647",
	peel_trap = "rbxassetid://101785880922062",
	banana_boomerang = "rbxassetid://130786892346228",
	coconut_slam = "rbxassetid://82613550472842",
	coconut_shield = "rbxassetid://70539989075146",
	coconut_cannon = "rbxassetid://78947885132644",
	mushroom_cloud = "rbxassetid://82223276532436",
	spore_guillotine = "rbxassetid://108963031973737",
	puff_mine = "rbxassetid://96365866200825",
	walnut_wall = "rbxassetid://110835689431600",
	walnut_helmet = "rbxassetid://96318548884963",
	walnut_ram = "rbxassetid://74172099250026",
	rose_thorn = "rbxassetid://118549730512446",
	thorn_slash = "rbxassetid://95244877340853",
	petal_waltz = "rbxassetid://84299689604855",
	flytrap = "rbxassetid://99504954592037",
	flytrap_sentry = "rbxassetid://137352972372365",
	acid_puddle = "rbxassetid://126015010605250",
	pomegranate = "rbxassetid://118206588367094",
	pomegranate_clone = "rbxassetid://76983557280636",
	ruby_rip = "rbxassetid://75765437672965",
	watermelon_slam = "rbxassetid://114068860179257",
	rolling_melon = "rbxassetid://107252691732037",
	watermelon_machinegun = "rbxassetid://87979848361536",
	sunflower_beam = "rbxassetid://75126219767165",
	sunflower_orbs = "rbxassetid://114526829781698",
	sunflower_flash = "rbxassetid://105105011393206",
} or {}

PlantUIKit.PlantIcons = {
	["Vine Plant"] = PlantUIKit.Icons.plant_vine,
	["Tomato Plant"] = PlantUIKit.Icons.plant_tomato,
	["Spring Onion"] = PlantUIKit.Icons.plant_onion,
	["Kiwi Vine"] = PlantUIKit.Icons.plant_kiwi,
	["Kiwi"] = PlantUIKit.Icons.plant_kiwi,
	["Banana Tree"] = PlantUIKit.Icons.plant_banana,
	["Coconut Palm"] = PlantUIKit.Icons.plant_coconut,
	["Mushroom"] = PlantUIKit.Icons.plant_mushroom,
	["Walnut"] = PlantUIKit.Icons.plant_walnut,
	["Rose Bush"] = PlantUIKit.Icons.plant_rose,
	["Venus Flytrap"] = PlantUIKit.Icons.plant_flytrap,
	["Pomegranate Tree"] = PlantUIKit.Icons.plant_pomegranate,
	["Watermelon"] = PlantUIKit.Icons.plant_watermelon,
	["Sunflower"] = PlantUIKit.Icons.plant_sunflower,
}

function PlantUIKit.makeIcon(parent, imageId, size, position, anchor, zIndex)
	local img = Instance.new("ImageLabel")
	img.Name = "IconImage"
	img.Size = size or UDim2.new(0, 32, 0, 32)
	img.Position = position or UDim2.new(0.5, 0, 0.5, 0)
	img.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ScaleType = Enum.ScaleType.Fit
	img.ResampleMode = Enum.ResamplerMode.Default
	img.Image = imageId or ""
	img.ZIndex = zIndex or ((parent and parent.ZIndex or 1) + 1)
	if parent then
		img.Parent = parent
	end
	return img
end

-- The picture of a plant cut into the pieces its seed needs. Returns the frame and the tiles: { frame, at = middle of the tile, set(on) }
local PIECE_GRID = { [1] = { 1, 1 }, [2] = { 2, 1 }, [4] = { 2, 2 }, [6] = { 3, 2 } }
function PlantUIKit.makePieces(parent, plantName, need, have, color, px, position, anchor, zIndex)
	local z = zIndex or 1
	local root = Instance.new("Frame")
	root.Size, root.Position, root.AnchorPoint = UDim2.fromOffset(px, px), position or UDim2.new(), anchor or Vector2.zero
	root.BackgroundColor3, root.BorderSizePixel, root.ZIndex = Palette.Ink, 0, z
	root.Parent = parent
	PlantUIKit.addCorner(root, math.floor(px * 0.1))

	local cols, rows = PIECE_GRID[need][1], PIECE_GRID[need][2]
	local gap = math.max(2, px * 0.02)
	local w, h = (px - gap * (cols + 1)) / cols, (px - gap * (rows + 1)) / rows
	local pad, src = px * 0.09, 512 -- free space around the picture, size of the picture file
	local k = src / (px - pad * 2)
	local tiles = {}
	for i = 1, need do
		local x, y = gap + ((i - 1) % cols) * (w + gap), gap + math.floor((i - 1) / cols) * (h + gap)
		local tile = Instance.new("Frame")
		tile.Size, tile.Position, tile.AnchorPoint = UDim2.fromOffset(w, h), UDim2.fromOffset(x + w / 2, y + h / 2), Vector2.new(0.5, 0.5)
		tile.BorderSizePixel, tile.ZIndex = 0, z + 1
		tile.Parent = root
		PlantUIKit.addCorner(tile, math.floor(px * 0.07))
		-- the part of the picture that lies on this tile
		local x0, x1 = math.max(x, pad), math.min(x + w, px - pad)
		local y0, y1 = math.max(y, pad), math.min(y + h, px - pad)
		local pic = Instance.new("ImageLabel")
		pic.BackgroundTransparency, pic.Image, pic.ZIndex = 1, PlantUIKit.PlantIcons[plantName] or "", z + 2
		pic.Position, pic.Size = UDim2.fromOffset(x0 - x, y0 - y), UDim2.fromOffset(x1 - x0, y1 - y0)
		pic.ImageRectOffset, pic.ImageRectSize = Vector2.new((x0 - pad) * k, (y0 - pad) * k), Vector2.new((x1 - x0) * k, (y1 - y0) * k)
		pic.Parent = tile
		local function set(on)
			tile.BackgroundColor3 = on and PlantUIKit.lighten(color, 0.45) or Palette.ForestWell
			pic.ImageColor3 = on and Palette.White or Color3.new(0, 0, 0)
			pic.ImageTransparency = on and 0 or 0.6
		end
		set(i <= have)
		tiles[i] = { frame = tile, at = Vector2.new(x + w / 2 - px / 2, y + h / 2 - px / 2), set = set }
	end
	return root, tiles
end

-- Client UI Settings synced via LocalPlayer attributes (survives respawns)
local DEFAULT_SETTINGS = {
	hudScale = 0.82,
	menuScale = 0.86,
	showCombatHints = true,
	damagePopups = true,
	screenShake = true,
	bossScenes = true,
	lightEffects = false, -- Perf: always light, not only when the game stutters
}
PlantUIKit.DEFAULT_SETTINGS = DEFAULT_SETTINGS

local ATTR_KEYS = {
	hudScale = "UI_HudScale",
	menuScale = "UI_MenuScale",
	showCombatHints = "UI_ShowCombatHints",
	damagePopups = "UI_DamagePopups",
	screenShake = "UI_ScreenShake",
	bossScenes = "UI_BossScenes",
	lightEffects = "UI_LightEffects",
}

local settingsListeners = {}
local attrHooked = false

local function clampSetting(key, val)
	if key == "hudScale" then
		local n = tonumber(val) or DEFAULT_SETTINGS.hudScale
		return math.clamp(math.round(n * 20) / 20, 0.65, 1.15)
	elseif key == "menuScale" then
		local n = tonumber(val) or DEFAULT_SETTINGS.menuScale
		return math.clamp(math.round(n * 20) / 20, 0.70, 1.10)
	else
		if val == nil then return DEFAULT_SETTINGS[key] end
		return val == true
	end
end

local function ensureAttrHook()
	if attrHooked then return end
	local lp = Players.LocalPlayer
	if not lp then return end
	attrHooked = true
	for k, attrName in pairs(ATTR_KEYS) do
		if lp:GetAttribute(attrName) == nil then
			lp:SetAttribute(attrName, DEFAULT_SETTINGS[k])
		end
		lp:GetAttributeChangedSignal(attrName):Connect(function()
			local s = PlantUIKit.getSettings()
			for i = #settingsListeners, 1, -1 do
				local fn = settingsListeners[i]
				if fn then task.spawn(fn, s) end
			end
		end)
	end
end

function PlantUIKit.getSettings()
	ensureAttrHook()
	local lp = Players.LocalPlayer
	local out = {}
	for k, attrName in pairs(ATTR_KEYS) do
		local raw = lp and lp:GetAttribute(attrName)
		if raw == nil then
			raw = DEFAULT_SETTINGS[k]
		end
		out[k] = clampSetting(k, raw)
	end
	return out
end

function PlantUIKit.setSetting(key, val)
	local attrName = ATTR_KEYS[key]
	if not attrName then return end
	ensureAttrHook()
	local lp = Players.LocalPlayer
	local clamped = clampSetting(key, val)
	if lp then
		lp:SetAttribute(attrName, clamped)
	end
	return clamped
end

function PlantUIKit.resetSettings()
	ensureAttrHook()
	local lp = Players.LocalPlayer
	if not lp then return end
	for k, attrName in pairs(ATTR_KEYS) do
		lp:SetAttribute(attrName, DEFAULT_SETTINGS[k])
	end
end

function PlantUIKit.onSettingsChanged(callback)
	ensureAttrHook()
	table.insert(settingsListeners, callback)
	return {
		Disconnect = function()
			local idx = table.find(settingsListeners, callback)
			if idx then table.remove(settingsListeners, idx) end
		end,
	}
end

function PlantUIKit.darken(col, factor)
	factor = factor or 0.62
	return Color3.new(
		math.clamp(col.R * factor, 0, 1),
		math.clamp(col.G * factor, 0, 1),
		math.clamp(col.B * factor, 0, 1)
	)
end

function PlantUIKit.lighten(col, amount)
	amount = amount or 0.2
	return col:Lerp(Palette.White, math.clamp(amount, 0, 1))
end

-- Two-colour face fill: smooth gradient in Classic, one flat tone in Doubled
function PlantUIKit.toneSeq(topCol, botCol)
	if DOUBLED then
		return ColorSequence.new(topCol:Lerp(botCol, 0.5))
	end
	return ColorSequence.new(topCol, botCol)
end

local function hardShadow(inst, name, x, y, spread, alpha, z)
	local sh = inst:FindFirstChild(name) or Instance.new("UIShadow")
	sh.Name = name
	sh.Color = Palette.Ink
	sh.BlurRadius = UDim.new(0, 0)
	sh.Offset = UDim2.fromOffset(x, y)
	sh.Spread = UDim2.fromOffset(spread, spread)
	sh.Transparency = alpha
	sh.ZIndex = z
	sh.Parent = inst
	return sh
end

-- Doubled look: solid ink shadow + a softer second one further out
function PlantUIKit.addDoubleShadow(inst, spread, k)
	if not DOUBLED then return end
	k = k or 1
	hardShadow(inst, "InkShadow", 2 * k, 4 * k, spread or 3, 0, -1)
	hardShadow(inst, "SoftShadow", 5 * k, 9 * k, spread or 3, 0.7, -2)
end

function PlantUIKit.addCorner(inst, px)
	local c = inst:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px or 12)
	c.Parent = inst
	return c
end

function PlantUIKit.addStroke(inst, thickness, color, transparency)
	if DOUBLED then
		local t = thickness or 3
		local st = inst:FindFirstChild("BorderStroke") or Instance.new("UIStroke")
		st.Name = "BorderStroke"
		st.Color = color or Palette.Ink
		st.Thickness = t >= 2.4 and math.min(t * 1.2, 4) or t
		st.Transparency = transparency or 0
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.LineJoinMode = Enum.LineJoinMode.Round
		st.Parent = inst
		if t >= 2.6 and st.Color == Palette.Ink then
			if inst.BackgroundColor3 == Palette.ForestWell then
				-- wells and trays are cut in, so the shadow falls inside them
				hardShadow(inst, "InsetShadow", 3, 6, 0, 0.6, -1).Inset = true
			else
				PlantUIKit.addDoubleShadow(inst, st.Thickness)
			end
		end
		return st
	end
	local st = inst:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	st.Color = color or Palette.Ink
	st.Thickness = thickness or 3
	st.Transparency = transparency or 0
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.Parent = inst
	return st
end

function PlantUIKit.addTextStroke(lbl, thickness, color, transparency)
	if DOUBLED then
		local t = thickness or 2.2
		local st = lbl:FindFirstChild("TextStroke") or Instance.new("UIStroke")
		st.Name = "TextStroke"
		st.Color = color or Palette.Ink
		st.Thickness = t * 1.1
		st.Transparency = transparency or 0
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		st.LineJoinMode = Enum.LineJoinMode.Round
		st.Parent = lbl
		if t >= 1.8 then
			local sh = hardShadow(lbl, "TextShadow", 1, math.max(2, t), 0, 0, -1)
			sh.Mode = Enum.ApplyShadowMode.Text
			st:GetPropertyChangedSignal("Enabled"):Connect(function()
				sh.Enabled = st.Enabled
			end)
		end
		return st
	end
	local st = lbl:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	st.Color = color or Palette.Ink
	st.Thickness = thickness or 2.2
	st.Transparency = transparency or 0
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.Parent = lbl
	return st
end

function PlantUIKit.addVerticalGradient(inst, topCol, botCol, rotation)
	local g = inst:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
	g.Color = PlantUIKit.toneSeq(topCol, botCol)
	g.Rotation = rotation or 90
	g.Parent = inst
	return g
end

function PlantUIKit.addGloss(face, heightScale, startAlpha, cornerPx)
	local existing = face:FindFirstChild("Gloss")
	if existing then existing:Destroy() end

	if DOUBLED then
		-- Darker second tone along the bottom + a small hand-drawn style shine (dash and dot)
		local r = cornerPx or 12
		local holder = Instance.new("Frame")
		holder.Name = "Gloss"
		holder.Size = UDim2.fromScale(1, 1)
		holder.BackgroundTransparency = 1
		holder.BorderSizePixel = 0
		holder.ZIndex = face.ZIndex + 1
		holder.Parent = face

		local band = Instance.new("Frame", holder)
		band.Name = "ShadeBand"
		band.Size = UDim2.fromScale(1, 1)
		band.BackgroundColor3 = Color3.fromRGB(58, 16, 72)
		band.BorderSizePixel = 0
		band.ZIndex = holder.ZIndex
		PlantUIKit.addCorner(band, r)
		local bandGrad = Instance.new("UIGradient", band)
		bandGrad.Rotation = 90
		local function fitBand()
			local h = band.AbsoluteSize.Y
			if h < 1 then return end
			local cut = 1 - math.clamp(h * 0.24, 4, 16) / h
			bandGrad.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(cut, 1),
				NumberSequenceKeypoint.new(math.min(cut + 0.002, 0.999), 0.8),
				NumberSequenceKeypoint.new(1, 0.8),
			})
		end
		bandGrad.Transparency = NumberSequence.new(1)
		fitBand()
		band:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitBand)

		local inset = math.clamp(r, 6, 14)
		for _, d in ipairs({ { inset, 14 }, { inset + 18, 4 } }) do
			local dash = Instance.new("Frame", holder)
			dash.Name = "Shine"
			dash.Size = UDim2.fromOffset(d[2], 4)
			dash.Position = UDim2.fromOffset(d[1], 4)
			dash.BackgroundColor3 = Palette.White
			dash.BackgroundTransparency = 0.25
			dash.BorderSizePixel = 0
			dash.ZIndex = holder.ZIndex
			PlantUIKit.addCorner(dash, 2)
			if d[2] == 4 then
				-- the dot only fits on wider pieces
				local function fitDot()
					dash.Visible = holder.AbsoluteSize.X >= 56
				end
				fitDot()
				holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitDot)
			end
		end
		return holder
	end

	local gloss = Instance.new("Frame")
	gloss.Name = "Gloss"
	gloss.Size = UDim2.new(1, -10, heightScale or 0.42, 0)
	gloss.Position = UDim2.new(0, 5, 0, 3)
	gloss.BackgroundColor3 = Palette.White
	gloss.BackgroundTransparency = 0
	gloss.BorderSizePixel = 0
	gloss.ZIndex = face.ZIndex + 1
	gloss.Parent = face

	local r = math.max(4, (cornerPx or 12) - 4)
	PlantUIKit.addCorner(gloss, r)

	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	local a0 = startAlpha or 0.68
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, a0),
		NumberSequenceKeypoint.new(0.65, math.min(1, a0 + 0.18)),
		NumberSequenceKeypoint.new(1, 1),
	})
	grad.Parent = gloss
	return gloss
end

function PlantUIKit.addCheckerPattern(parent, cols, rows, alpha, cornerPx, zIndex)
	local existing = parent:FindFirstChild("CheckerLayer")
	if existing then existing:Destroy() end

	cols = cols or 5
	rows = rows or 7
	alpha = alpha or 0.87

	local layer = Instance.new("Frame")
	layer.Name = "CheckerLayer"
	layer.Size = UDim2.new(1, 0, 1, 0)
	layer.BackgroundTransparency = 1
	layer.BorderSizePixel = 0
	layer.ClipsDescendants = true
	layer.ZIndex = zIndex or (parent.ZIndex + 1)
	layer.Parent = parent
	if cornerPx and cornerPx > 0 then
		PlantUIKit.addCorner(layer, cornerPx)
	end
	if DOUBLED then
		-- Simple diagonal shine instead of the busy checkerboard
		layer.BackgroundColor3 = Palette.White
		layer.BackgroundTransparency = 0
		local g = Instance.new("UIGradient", layer)
		g.Rotation = 28
		local keys = { NumberSequenceKeypoint.new(0, 1) }
		for _, stripe in ipairs({ { 0.3, 0.52 }, { 0.57, 0.62 } }) do
			table.insert(keys, NumberSequenceKeypoint.new(stripe[1], 1))
			table.insert(keys, NumberSequenceKeypoint.new(stripe[1] + 0.002, 0.82))
			table.insert(keys, NumberSequenceKeypoint.new(stripe[2], 0.82))
			table.insert(keys, NumberSequenceKeypoint.new(stripe[2] + 0.002, 1))
		end
		table.insert(keys, NumberSequenceKeypoint.new(1, 1))
		g.Transparency = NumberSequence.new(keys)
		return layer
	end

	local cw = 1 / cols
	local ch = 1 / rows
	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			if (r + c) % 2 == 0 then
				local sq = Instance.new("Frame")
				sq.Size = UDim2.new(cw, 1, ch, 1)
				sq.Position = UDim2.new(c * cw, 0, r * ch, 0)
				sq.BackgroundColor3 = Palette.White
				sq.BackgroundTransparency = alpha
				sq.BorderSizePixel = 0
				sq.ZIndex = layer.ZIndex
				sq.Parent = layer
			end
		end
	end
	return layer
end

-- Big icon hanging over the left end of a header (Classic keeps the little leaf sprig)
function PlantUIKit.addHeaderIcon(headerFace, imageId, zIndex)
	if not DOUBLED then
		return PlantUIKit.addLeafSprig(headerFace, UDim2.new(0, 28, 0.5, 0), Vector2.new(0.5, 0.5), 1, false, zIndex)
	end
	local img = PlantUIKit.makeIcon(headerFace, imageId, UDim2.fromOffset(78, 78), UDim2.new(0, 22, 0.5, -4), Vector2.new(0.5, 0.5), zIndex)
	img.Name = "HeaderIcon"
	img.Rotation = -8
	return img
end

function PlantUIKit.addLeafSprig(parent, position, anchor, scale, flipX, zIndex)
	if DOUBLED then
		local px = math.round(40 * (scale or 1))
		local leaf = PlantUIKit.makeIcon(parent, PlantUIKit.Icons.leaf_sprig or PlantUIKit.Icons.skills, UDim2.fromOffset(px, px), position or UDim2.new(0, 22, 0.5, 0), anchor, zIndex or (parent.ZIndex + 2))
		leaf.Name = "LeafSprig"
		leaf.Rotation = flipX and 14 or -14
		return leaf
	end
	local sprig = Instance.new("Frame")
	sprig.Name = "LeafSprig"
	sprig.Size = UDim2.new(0, math.round(34 * (scale or 1)), 0, math.round(24 * (scale or 1)))
	sprig.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	sprig.Position = position or UDim2.new(0, 22, 0.5, 0)
	sprig.BackgroundTransparency = 1
	sprig.BorderSizePixel = 0
	sprig.ZIndex = zIndex or (parent.ZIndex + 2)
	sprig.Parent = parent

	local s = scale or 1
	local dir = flipX and -1 or 1

	local bigLeaf = Instance.new("Frame", sprig)
	bigLeaf.Size = UDim2.new(0, math.round(20 * s), 0, math.round(12 * s))
	bigLeaf.AnchorPoint = Vector2.new(0.5, 0.5)
	bigLeaf.Position = UDim2.new(0.5, -4 * dir * s, 0.5, 2 * s)
	bigLeaf.Rotation = -26 * dir
	bigLeaf.BackgroundColor3 = Color3.fromRGB(92, 226, 98)
	bigLeaf.BorderSizePixel = 0
	bigLeaf.ZIndex = sprig.ZIndex
	PlantUIKit.addCorner(bigLeaf, 99)
	PlantUIKit.addStroke(bigLeaf, 2.2, Palette.Ink)

	local smallLeaf = Instance.new("Frame", sprig)
	smallLeaf.Size = UDim2.new(0, math.round(15 * s), 0, math.round(9 * s))
	smallLeaf.AnchorPoint = Vector2.new(0.5, 0.5)
	smallLeaf.Position = UDim2.new(0.5, 7 * dir * s, 0.5, -4 * s)
	smallLeaf.Rotation = 28 * dir
	smallLeaf.BackgroundColor3 = Color3.fromRGB(134, 244, 114)
	smallLeaf.BorderSizePixel = 0
	smallLeaf.ZIndex = sprig.ZIndex + 1
	PlantUIKit.addCorner(smallLeaf, 99)
	PlantUIKit.addStroke(smallLeaf, 2.2, Palette.Ink)

	return sprig
end

function PlantUIKit.makeButton(opts)
	local corner = opts.cornerRadius or 12
	local lip = opts.lipHeight or 5
	local strokePx = opts.strokeThickness or 3
	local z = opts.zIndex or 5

	local curFace = opts.faceColor or Palette.EmeraldFace
	local curLip = opts.lipColor or PlantUIKit.darken(curFace, 0.58)

	local root = Instance.new("TextButton")
	root.Name = opts.name or "CartoonButton"
	root.Size = opts.size or UDim2.new(0, 140, 0, 44)
	root.Position = opts.position or UDim2.new(0, 0, 0, 0)
	root.AnchorPoint = opts.anchorPoint or Vector2.new(0, 0)
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AutoButtonColor = false
	root.Text = ""
	root.ZIndex = z
	if opts.layoutOrder then root.LayoutOrder = opts.layoutOrder end
	root.Parent = opts.parent

	local shell = Instance.new("Frame")
	shell.Name = "Shell"
	shell.Size = UDim2.new(1, 0, 1, 0)
	shell.Position = UDim2.new(0, 0, 0, 0)
	shell.BackgroundColor3 = curLip
	shell.BorderSizePixel = 0
	shell.ZIndex = z
	shell.Parent = root
	PlantUIKit.addCorner(shell, corner)
	local stroke = PlantUIKit.addStroke(shell, strokePx, Palette.Ink)

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.new(1, 0, 1, -lip)
	face.Position = UDim2.new(0, 0, 0, 0)
	face.BackgroundColor3 = Palette.White
	face.BorderSizePixel = 0
	face.ZIndex = z + 1
	face.Parent = shell
	PlantUIKit.addCorner(face, corner)
	local grad = PlantUIKit.addVerticalGradient(face, PlantUIKit.lighten(curFace, 0.16), curFace)
	PlantUIKit.addGloss(face, 0.44, 0.65, corner)

	local hasIcon = opts.iconImage and opts.iconImage ~= ""
	local iconSz = opts.iconSize or 20
	local iconImg = nil
	if hasIcon then
		iconImg = PlantUIKit.makeIcon(
			face,
			opts.iconImage,
			UDim2.new(0, iconSz, 0, iconSz),
			UDim2.new(0, 10, 0.5, 0),
			Vector2.new(0, 0.5),
			z + 3
		)
	end

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	if hasIcon then
		label.Size = UDim2.new(1, -(iconSz + 18), 1, -4)
		label.Position = UDim2.new(0, iconSz + 12, 0, 2)
	else
		label.Size = UDim2.new(1, -12, 1, -4)
		label.Position = UDim2.new(0, 6, 0, 2)
	end
	label.BackgroundTransparency = 1
	label.Text = opts.text or "BUTTON"
	label.Font = opts.font or PlantUIKit.FontDisplay
	label.TextScaled = true
	label.TextColor3 = opts.textColor or Palette.White
	label.ZIndex = z + 3
	label.Parent = face

	local tsc = Instance.new("UITextSizeConstraint", label)
	tsc.MaxTextSize = opts.maxTextSize or opts.textSize or 20
	tsc.MinTextSize = opts.minTextSize or 10

	local textStrokeInst = PlantUIKit.addTextStroke(label, opts.textStrokeThickness or 2.2, Palette.Ink)
	textStrokeInst.Enabled = (opts.textStroke ~= false)

	local function setHovered(hovering)
		if hovering then
			grad.Color = PlantUIKit.toneSeq(PlantUIKit.lighten(curFace, 0.25), PlantUIKit.lighten(curFace, 0.08))
		else
			grad.Color = PlantUIKit.toneSeq(PlantUIKit.lighten(curFace, 0.16), curFace)
		end
	end

	local function setPressed(down)
		if down then
			shell.Size = UDim2.new(1, 0, 1, -2)
			shell.Position = UDim2.new(0, 0, 0, 2)
			face.Size = UDim2.new(1, 0, 1, -math.max(2, lip - 2))
		else
			shell.Size = UDim2.new(1, 0, 1, 0)
			shell.Position = UDim2.new(0, 0, 0, 0)
			face.Size = UDim2.new(1, 0, 1, -lip)
		end
	end

	root.MouseEnter:Connect(function() setHovered(true) end)
	root.MouseLeave:Connect(function() setHovered(false); setPressed(false) end)
	root.MouseButton1Down:Connect(function() setPressed(true) end)
	root.MouseButton1Up:Connect(function() setPressed(false) end)

	local api = {
		root = root,
		shell = shell,
		face = face,
		label = label,
		iconImage = iconImg,
		stroke = stroke,
		textStroke = textStrokeInst,
	}

	function api:setTheme(faceColor, lipColor, textColor, enableTextStroke)
		curFace = faceColor
		curLip = lipColor or PlantUIKit.darken(faceColor, 0.58)
		shell.BackgroundColor3 = curLip
		grad.Color = PlantUIKit.toneSeq(PlantUIKit.lighten(curFace, 0.16), curFace)
		if textColor then label.TextColor3 = textColor end
		if enableTextStroke ~= nil then textStrokeInst.Enabled = enableTextStroke end
	end

	function api:setText(txt)
		label.Text = txt
	end

	function api:setIcon(imgId)
		if iconImg then iconImg.Image = imgId or "" end
	end

	return api
end

-- the colour patch behind an icon that shows how rare something is (skin hall, weapon hall)
PlantUIKit.Rarity = { Common = { Palette.EmeraldFace, Palette.EmeraldLip }, Rare = { Palette.SkyFace, Palette.SkyLip }, Legendary = { Palette.GoldFace, Palette.GoldLip } }
function PlantUIKit.rarityTile(parent, rarity, chosen, locked) -- fills parent and gives back the face for the icon
	local c = PlantUIKit.Rarity[rarity] or PlantUIKit.Rarity.Common
	local paper = Color3.fromRGB(226, 214, 190)
	local shell = Instance.new("Frame", parent)
	shell.AnchorPoint, shell.Position, shell.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(chosen and 1.08 or 1, chosen and 1.08 or 1)
	shell.BackgroundColor3, shell.BorderSizePixel = locked and not chosen and c[2]:Lerp(paper, 0.12) or c[2], 0
	PlantUIKit.addCorner(shell, 13)
	PlantUIKit.addStroke(shell, 2.8, Palette.Ink)
	local face = Instance.new("Frame", shell)
	face.Size, face.BackgroundColor3, face.BorderSizePixel = UDim2.new(1, 0, 1, -5), locked and not chosen and c[1]:Lerp(paper, 0.2) or c[1], 0
	PlantUIKit.addCorner(face, 13)
	if chosen then -- a white frame inside
		local ring = Instance.new("Frame", face)
		ring.Position, ring.Size, ring.BackgroundTransparency = UDim2.fromOffset(4, 4), UDim2.new(1, -8, 1, -8), 1
		PlantUIKit.addCorner(ring, 10)
		PlantUIKit.addStroke(ring, 3, Palette.White)
	end
	return face
end
function PlantUIKit.styleSidebarTile(btn, iconAsset, labelText, faceCol, lipCol, order)
	if not btn then return end
	btn:ClearAllChildren()
	btn.LayoutOrder = order
	btn.Size = UDim2.new(0, 58, 0, 58)
	btn.BackgroundTransparency = 1
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	if btn:IsA("ImageButton") then btn.Image = "" end

	local lip = lipCol or PlantUIKit.darken(faceCol, 0.58)

	local shell = Instance.new("Frame")
	shell.Name = "Shell"
	shell.Size = UDim2.new(1, 0, 1, 0)
	shell.BackgroundColor3 = lip
	shell.BorderSizePixel = 0
	shell.ZIndex = btn.ZIndex + 1
	shell.Parent = btn
	PlantUIKit.addCorner(shell, 13)
	PlantUIKit.addStroke(shell, 2.8, Palette.Ink)

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.new(1, 0, 1, -5)
	face.BackgroundColor3 = Palette.White
	face.BorderSizePixel = 0
	face.ZIndex = shell.ZIndex + 1
	face.Parent = shell
	PlantUIKit.addCorner(face, 13)
	local grad = PlantUIKit.addVerticalGradient(face, PlantUIKit.lighten(faceCol, 0.18), faceCol)
	PlantUIKit.addGloss(face, 0.45, 0.65, 13)

	if type(iconAsset) == "string" and string.sub(iconAsset, 1, 13) == "rbxassetid://" then
		PlantUIKit.makeIcon(
			face,
			iconAsset,
			DOUBLED and UDim2.new(0, 48, 0, 48) or UDim2.new(0, 32, 0, 32),
			DOUBLED and UDim2.new(0.5, 0, 0, -3) or UDim2.new(0.5, 0, 0, 5),
			Vector2.new(0.5, 0),
			face.ZIndex + 2
		)
	else
		local ico = Instance.new("TextLabel")
		ico.Name = "Icon"
		ico.Size = UDim2.new(1, 0, 0, 30)
		ico.Position = UDim2.new(0, 0, 0, 4)
		ico.BackgroundTransparency = 1
		ico.Text = tostring(iconAsset or "")
		ico.TextSize = 23
		ico.ZIndex = face.ZIndex + 2
		ico.Parent = face
	end

	local lbl = Instance.new("TextLabel")
	lbl.Name = "Title"
	lbl.Size = UDim2.new(1, -6, 0, 15)
	lbl.AnchorPoint = Vector2.new(0.5, 1)
	lbl.Position = UDim2.new(0.5, 0, 1, -2)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.Font = PlantUIKit.FontDisplay
	lbl.TextSize = DOUBLED and 12 or 11
	lbl.TextColor3 = Palette.White
	lbl.ZIndex = face.ZIndex + 3
	lbl.Parent = face
	PlantUIKit.addTextStroke(lbl, 2, Palette.Ink)

	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, 62, 0, 62),
		}):Play()
		grad.Color = PlantUIKit.toneSeq(PlantUIKit.lighten(faceCol, 0.28), PlantUIKit.lighten(faceCol, 0.08))
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, 58, 0, 58),
		}):Play()
		grad.Color = PlantUIKit.toneSeq(PlantUIKit.lighten(faceCol, 0.18), faceCol)
		shell.Position = UDim2.new(0, 0, 0, 0)
		shell.Size = UDim2.new(1, 0, 1, 0)
	end)
	btn.MouseButton1Down:Connect(function()
		shell.Position = UDim2.new(0, 0, 0, 2)
		shell.Size = UDim2.new(1, 0, 1, -2)
	end)
	btn.MouseButton1Up:Connect(function()
		shell.Position = UDim2.new(0, 0, 0, 0)
		shell.Size = UDim2.new(1, 0, 1, 0)
	end)
end

function PlantUIKit.styleStatBar(frame, valLbl, iconAsset, capFaceCol, capLipCol, valCol, onPlusClick)
	frame.Size = UDim2.new(0, 212, 0, 42)
	frame.BackgroundColor3 = Palette.ForestWell
	frame.BackgroundTransparency = 0
	frame.BorderSizePixel = 0

	for _, ch in ipairs(frame:GetChildren()) do
		if ch ~= valLbl then ch:Destroy() end
	end
	for _, ch in ipairs(valLbl:GetChildren()) do
		ch:Destroy()
	end

	PlantUIKit.addCorner(frame, 14)
	PlantUIKit.addStroke(frame, 3, Palette.Ink)
	PlantUIKit.addDoubleShadow(frame, 3.6)

	local track = Instance.new("Frame")
	track.Name = "TrackClip"
	track.Size = UDim2.new(1, 0, 1, 0)
	track.BackgroundTransparency = 1
	track.BorderSizePixel = 0
	track.ClipsDescendants = true
	track.ZIndex = frame.ZIndex + 1
	track.Parent = frame
	PlantUIKit.addCorner(track, 12)

	-- Concentric rounded left icon cap (R = 14 - 4 = 10)
	local leftCap = Instance.new("Frame", track)
	leftCap.Name = "IconBadge"
	leftCap.Size = UDim2.new(0, 36, 0, 34)
	leftCap.AnchorPoint = Vector2.new(0, 0.5)
	leftCap.Position = UDim2.new(0, 4, 0.5, 0)
	leftCap.BackgroundColor3 = capLipCol or PlantUIKit.darken(capFaceCol, 0.58)
	leftCap.BorderSizePixel = 0
	leftCap.ZIndex = track.ZIndex + 2
	PlantUIKit.addCorner(leftCap, 10)
	PlantUIKit.addStroke(leftCap, 2.2, Palette.Ink)

	local leftFace = Instance.new("Frame", leftCap)
	leftFace.Size = UDim2.new(1, 0, 1, -4)
	leftFace.BackgroundColor3 = Palette.White
	leftFace.BorderSizePixel = 0
	leftFace.ZIndex = leftCap.ZIndex + 1
	PlantUIKit.addCorner(leftFace, 10)
	PlantUIKit.addVerticalGradient(leftFace, PlantUIKit.lighten(capFaceCol, 0.16), capFaceCol)
	PlantUIKit.addGloss(leftFace, 0.42, 0.65, 10)

	if type(iconAsset) == "string" and string.sub(iconAsset, 1, 13) == "rbxassetid://" then
		if DOUBLED then
			-- icon pops out of the bar instead of sitting in a badge
			leftCap.Visible = false
			PlantUIKit.makeIcon(frame, iconAsset, UDim2.new(0, 52, 0, 52), UDim2.new(0, 20, 0.5, 0), Vector2.new(0.5, 0.5), frame.ZIndex + 8)
		else
			PlantUIKit.makeIcon(leftFace, iconAsset, UDim2.new(0, 24, 0, 24), UDim2.new(0.5, 0, 0.5, 0), Vector2.new(0.5, 0.5), leftFace.ZIndex + 2)
		end
	else
		local ico = Instance.new("TextLabel", leftFace)
		ico.Size = UDim2.new(1, 0, 1, 0)
		ico.BackgroundTransparency = 1
		ico.Text = tostring(iconAsset or "")
		ico.TextSize = 20
		ico.ZIndex = leftFace.ZIndex + 2
	end

	-- Value label in middle dark well
	valLbl.Size = UDim2.new(1, -88, 1, 0)
	valLbl.Position = UDim2.new(0, 48, 0, 0)
	valLbl.BackgroundTransparency = 1
	valLbl.Font = PlantUIKit.FontDisplay
	valLbl.TextScaled = false
	valLbl.TextSize = 18
	valLbl.TextXAlignment = Enum.TextXAlignment.Left
	valLbl.TextColor3 = valCol or Palette.White
	valLbl.ZIndex = track.ZIndex + 2
	PlantUIKit.addTextStroke(valLbl, 2.2, Palette.Ink)

	-- Concentric rounded right '+' cap (R = 14 - 4 = 10)
	local plusBtn = Instance.new("TextButton", track)
	plusBtn.Name = "PlusBtn"
	plusBtn.Size = UDim2.new(0, 34, 0, 34)
	plusBtn.AnchorPoint = Vector2.new(1, 0.5)
	plusBtn.Position = UDim2.new(1, -4, 0.5, 0)
	plusBtn.BackgroundColor3 = Palette.EmeraldLip
	plusBtn.BorderSizePixel = 0
	plusBtn.AutoButtonColor = false
	plusBtn.Text = ""
	plusBtn.ZIndex = track.ZIndex + 2
	PlantUIKit.addCorner(plusBtn, 10)
	PlantUIKit.addStroke(plusBtn, 2.2, Palette.Ink)

	local plusFace = Instance.new("Frame", plusBtn)
	plusFace.Size = UDim2.new(1, 0, 1, -4)
	plusFace.BackgroundColor3 = Palette.White
	plusFace.BorderSizePixel = 0
	plusFace.ZIndex = plusBtn.ZIndex + 1
	PlantUIKit.addCorner(plusFace, 10)
	local pGrad = PlantUIKit.addVerticalGradient(plusFace, PlantUIKit.lighten(Palette.EmeraldFace, 0.16), Palette.EmeraldFace)
	PlantUIKit.addGloss(plusFace, 0.42, 0.65, 10)

	local plusTxt = Instance.new("TextLabel", plusFace)
	plusTxt.Size = UDim2.new(1, 0, 1, 0)
	plusTxt.BackgroundTransparency = 1
	plusTxt.Text = "+"
	plusTxt.Font = PlantUIKit.FontDisplay
	plusTxt.TextSize = 22
	plusTxt.TextColor3 = Palette.White
	plusTxt.ZIndex = plusFace.ZIndex + 2
	PlantUIKit.addTextStroke(plusTxt, 2.2, Palette.Ink)

	plusBtn.MouseEnter:Connect(function()
		pGrad.Color = PlantUIKit.toneSeq(PlantUIKit.lighten(Palette.EmeraldFace, 0.28), PlantUIKit.lighten(Palette.EmeraldFace, 0.08))
	end)
	plusBtn.MouseLeave:Connect(function()
		pGrad.Color = PlantUIKit.toneSeq(PlantUIKit.lighten(Palette.EmeraldFace, 0.16), Palette.EmeraldFace)
		plusFace.Position = UDim2.new(0, 0, 0, 0)
		plusFace.Size = UDim2.new(1, 0, 1, -4)
	end)
	plusBtn.MouseButton1Down:Connect(function()
		plusFace.Position = UDim2.new(0, 0, 0, 2)
		plusFace.Size = UDim2.new(1, 0, 1, -2)
	end)
	plusBtn.MouseButton1Up:Connect(function()
		plusFace.Position = UDim2.new(0, 0, 0, 0)
		plusFace.Size = UDim2.new(1, 0, 1, -4)
	end)
	if onPlusClick then
		plusBtn.MouseButton1Click:Connect(onPlusClick)
	end

	return frame
end

function PlantUIKit.makeModalWindow(parent, opts)
	local w = opts.width or 600
	local h = opts.height or 440
	local z = opts.zIndex or 50
	local isCream = (opts.theme == "cream")
	local bodyTop = opts.bodyTopColor or (isCream and Palette.CreamTop or Palette.ForestBodyTop)
	local bodyBot = opts.bodyBotColor or (isCream and Palette.CreamBot or Palette.ForestBodyBot)
	local hFace = opts.headerFaceColor or Palette.EmeraldFace
	local hLip = opts.headerLipColor or PlantUIKit.darken(hFace, 0.58)
	local headerHeight = 56
	local bodyOffsetY = 16

	local outer = Instance.new("Frame")
	outer.Name = opts.name or "ModalPanel"
	outer.Size = UDim2.new(0, w, 0, h)
	outer.AnchorPoint = opts.anchorPoint or Vector2.new(0.5, 0.5)
	outer.Position = opts.position or UDim2.new(0.5, 0, 0.44, 0)
	outer.BackgroundTransparency = 1
	outer.BorderSizePixel = 0
	outer.ClipsDescendants = false
	outer.ZIndex = z
	outer.Parent = parent

	local uiScale = Instance.new("UIScale", outer)
	local marginY = opts.maxScaleHeightMargin or 150
	local place = outer.Position
	local scaleMult = opts.scaleMult or 1
	local function fitScale()
		local cam = workspace.CurrentCamera
		if not cam then return 1 end
		local vp = cam.ViewportSize
		local low = vp.Y < 520 -- a phone: the window may fill the whole height
		outer.Position = low and UDim2.fromScale(0.5, 0.5) or place
		local s = math.clamp(math.min((vp.X - 48) / (w + 28), (vp.Y - (low and 26 or marginY)) / (h + 12), 1), 0.45, 1) * (low and 1 or scaleMult)
		uiScale.Scale = s
		outer:SetAttribute("TargetScale", s)
		return s
	end
	fitScale()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScale)

	-- Soft drop shadow behind body
	local drop = Instance.new("Frame", outer)
	drop.Name = "DropShadow"
	drop.Size = UDim2.new(1, 4, 1, -bodyOffsetY + 4)
	drop.Position = UDim2.new(0, -2, 0, bodyOffsetY + 6)
	drop.BackgroundColor3 = Palette.DropShadow
	drop.BackgroundTransparency = 0.48
	drop.BorderSizePixel = 0
	drop.ZIndex = z
	PlantUIKit.addCorner(drop, 20)
	drop.Visible = not DOUBLED

	-- Main rounded modal body
	local body = Instance.new("Frame", outer)
	body.Name = "Body"
	body.Size = UDim2.new(1, 0, 1, -bodyOffsetY)
	body.Position = UDim2.new(0, 0, 0, bodyOffsetY)
	body.BackgroundColor3 = Palette.White
	body.BorderSizePixel = 0
	body.ClipsDescendants = false
	body.ZIndex = z + 1
	PlantUIKit.addCorner(body, 20)
	PlantUIKit.addVerticalGradient(body, bodyTop, bodyBot)
	PlantUIKit.addStroke(body, 3.5, Palette.Ink)

	-- Soft header drop shadow strip across top of body
	local hDrop = Instance.new("Frame", outer)
	hDrop.Size = UDim2.new(1, 14, 0, 10)
	hDrop.AnchorPoint = Vector2.new(0.5, 0)
	hDrop.Position = UDim2.new(0.5, 0, 0, headerHeight - 3)
	hDrop.BackgroundColor3 = Palette.DropShadow
	hDrop.BackgroundTransparency = 0.55
	hDrop.BorderSizePixel = 0
	hDrop.ZIndex = z + 4
	PlantUIKit.addCorner(hDrop, 6)
	hDrop.Visible = not DOUBLED

	-- Overhanging 3D beveled header plank (+24px wider than body!)
	local header = Instance.new("Frame", outer)
	header.Name = "Header"
	header.Size = UDim2.new(1, 24, 0, headerHeight)
	header.AnchorPoint = Vector2.new(0.5, 0)
	header.Position = UDim2.new(0.5, 0, 0, 0)
	header.BackgroundColor3 = hLip
	header.BorderSizePixel = 0
	header.ZIndex = z + 6
	PlantUIKit.addCorner(header, 14)
	PlantUIKit.addStroke(header, 3.5, Palette.Ink)
	PlantUIKit.addDoubleShadow(header, 4, 0.55)

	local headerFace = Instance.new("Frame", header)
	headerFace.Name = "HeaderFace"
	headerFace.Size = UDim2.new(1, 0, 1, -6)
	headerFace.BackgroundColor3 = Palette.White
	headerFace.BorderSizePixel = 0
	headerFace.ZIndex = z + 7
	PlantUIKit.addCorner(headerFace, 14)
	PlantUIKit.addVerticalGradient(headerFace, PlantUIKit.lighten(hFace, 0.14), hFace)
	PlantUIKit.addGloss(headerFace, 0.44, 0.62, 14)

	if DOUBLED and opts.headerIcon then
		PlantUIKit.addHeaderIcon(headerFace, opts.headerIcon, z + 10)
	elseif opts.showLeaf ~= false then
		PlantUIKit.addLeafSprig(headerFace, opts.leafPos or UDim2.new(0, 26, 0.5, 0), Vector2.new(0.5, 0.5), 1, false, z + 9)
	end

	local titleLbl = Instance.new("TextLabel", headerFace)
	titleLbl.Name = "Title"
	titleLbl.Size = UDim2.new(1, -120, 1, 0)
	titleLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	titleLbl.Position = UDim2.new(0.5, 0, 0.5, 0)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = opts.title or "WINDOW"
	titleLbl.Font = PlantUIKit.FontDisplay
	titleLbl.TextSize = opts.titleSize or 25
	titleLbl.TextColor3 = Palette.White
	titleLbl.ZIndex = z + 9
	PlantUIKit.addTextStroke(titleLbl, 2.8, Palette.Ink)

	local closeBtnApi = PlantUIKit.makeButton({
		name = "CloseBtn",
		parent = headerFace,
		size = UDim2.new(0, 38, 0, 38),
		anchorPoint = Vector2.new(1, 0.5),
		position = UDim2.new(1, -8, 0.5, 0),
		text = "X",
		textSize = 20,
		maxTextSize = 20,
		faceColor = Palette.CrimsonFace,
		lipColor = Palette.CrimsonLip,
		cornerRadius = 10,
		lipHeight = 4,
		strokeThickness = 2.8,
		textStrokeThickness = 2.2,
		zIndex = z + 9,
	})

	return {
		outer = outer,
		scale = uiScale,
		body = body,
		header = header,
		headerFace = headerFace,
		titleLabel = titleLbl,
		closeBtn = closeBtnApi.root,
		closeBtnApi = closeBtnApi,
		fitScale = fitScale,
		setScaleMultiplier = function(m)
			scaleMult = m or 1
			return fitScale()
		end,
	}
end

function PlantUIKit.makeToggle(parent, initialOn, onChanged, zIndex)
	local isOn = initialOn ~= false
	local z = zIndex or 12
	local btnApi = PlantUIKit.makeButton({
		name = "ToggleBtn",
		parent = parent,
		size = UDim2.new(0, 86, 0, 32),
		anchorPoint = Vector2.new(1, 0.5),
		position = UDim2.new(1, -10, 0.5, 0),
		text = isOn and "ON" or "OFF",
		textSize = 14,
		maxTextSize = 14,
		minTextSize = 11,
		faceColor = isOn and Palette.EmeraldFace or Palette.CrimsonFace,
		lipColor = isOn and Palette.EmeraldLip or Palette.CrimsonLip,
		cornerRadius = 9,
		lipHeight = 4,
		strokeThickness = 2.4,
		textStrokeThickness = 1.8,
		zIndex = z,
	})

	local function applyVisual(val)
		isOn = val == true
		btnApi:setText(isOn and "ON" or "OFF")
		btnApi:setTheme(
			isOn and Palette.EmeraldFace or Palette.CrimsonFace,
			isOn and Palette.EmeraldLip or Palette.CrimsonLip,
			Palette.White,
			true
		)
	end

	btnApi.root.MouseButton1Click:Connect(function()
		applyVisual(not isOn)
		if onChanged then
			onChanged(isOn)
		end
	end)

	return {
		root = btnApi.root,
		setValue = function(_, v, fireCallback)
			applyVisual(v)
			if fireCallback and onChanged then
				onChanged(isOn)
			end
		end,
		getValue = function() return isOn end,
	}
end

function PlantUIKit.makeSlider(parent, opts)
	opts = opts or {}
	local minVal = opts.min or 0.65
	local maxVal = opts.max or 1.15
	local step = opts.step or 0.05
	local z = opts.zIndex or 12
	local curVal = math.clamp(opts.value or minVal, minVal, maxVal)

	local container = Instance.new("Frame")
	container.Name = opts.name or "SliderControl"
	container.Size = UDim2.new(0, 266, 0, 32)
	container.AnchorPoint = Vector2.new(1, 0.5)
	container.Position = UDim2.new(1, -10, 0.5, 0)
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.ZIndex = z
	container.Parent = parent

	local track = Instance.new("TextButton", container)
	track.Name = "TrackBtn"
	track.Size = UDim2.new(0, 134, 0, 16)
	track.Position = UDim2.new(0, 36, 0.5, 0)
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.BackgroundColor3 = Palette.ForestWell
	track.BorderSizePixel = 0
	track.AutoButtonColor = false
	track.Text = ""
	track.ZIndex = z + 1
	PlantUIKit.addCorner(track, 99)
	PlantUIKit.addStroke(track, 2.2, Palette.Ink)

	local fill = Instance.new("Frame", track)
	fill.Name = "Fill"
	fill.Size = UDim2.new(0.5, 0, 1, 0)
	fill.BackgroundColor3 = Palette.EmeraldFace
	fill.BorderSizePixel = 0
	fill.ZIndex = z + 2
	PlantUIKit.addCorner(fill, 99)
	PlantUIKit.addGloss(fill, 0.45, 0.65, 99)

	local thumb = Instance.new("Frame", track)
	thumb.Name = "Thumb"
	thumb.Size = UDim2.new(0, 22, 0, 22)
	thumb.AnchorPoint = Vector2.new(0.5, 0.5)
	thumb.Position = UDim2.new(0.5, 0, 0.5, 0)
	thumb.BackgroundColor3 = Palette.GoldFace
	thumb.BorderSizePixel = 0
	thumb.ZIndex = z + 4
	PlantUIKit.addCorner(thumb, 99)
	PlantUIKit.addStroke(thumb, 2.4, Palette.Ink)

	local pctPill = Instance.new("TextLabel", container)
	pctPill.Name = "PercentPill"
	pctPill.Size = UDim2.new(0, 54, 0, 28)
	pctPill.AnchorPoint = Vector2.new(1, 0.5)
	pctPill.Position = UDim2.new(1, 0, 0.5, 0)
	pctPill.BackgroundColor3 = Palette.ForestWell
	pctPill.BorderSizePixel = 0
	pctPill.Font = PlantUIKit.FontDisplay
	pctPill.TextSize = 13
	pctPill.TextColor3 = Palette.GoldFace
	pctPill.Text = "100%"
	pctPill.ZIndex = z + 1
	PlantUIKit.addCorner(pctPill, 8)
	PlantUIKit.addStroke(pctPill, 2.2, Palette.Ink)
	PlantUIKit.addTextStroke(pctPill, 1.6, Palette.Ink)

	local function snapAndRender(rawVal)
		local stepped = math.round((rawVal - minVal) / step) * step + minVal
		curVal = math.clamp(math.round(stepped * 100) / 100, minVal, maxVal)
		local frac = math.clamp((curVal - minVal) / math.max(0.0001, maxVal - minVal), 0, 1)
		fill.Size = UDim2.new(frac, 0, 1, 0)
		thumb.Position = UDim2.new(frac, 0, 0.5, 0)
		pctPill.Text = tostring(math.round(curVal * 100)) .. "%"
		return curVal
	end

	local function setFromMouseX(mouseX)
		local tw = math.max(1, track.AbsoluteSize.X)
		local frac = math.clamp((mouseX - track.AbsolutePosition.X) / tw, 0, 1)
		local nextVal = snapAndRender(minVal + frac * (maxVal - minVal))
		if opts.onChanged then opts.onChanged(nextVal) end
	end

	local minusApi = PlantUIKit.makeButton({
		name = "MinusBtn",
		parent = container,
		size = UDim2.new(0, 30, 0, 28),
		position = UDim2.new(0, 0, 0.5, 0),
		anchorPoint = Vector2.new(0, 0.5),
		text = "-",
		textSize = 18,
		maxTextSize = 18,
		faceColor = Palette.SlateFace,
		lipColor = Palette.SlateLip,
		cornerRadius = 8,
		lipHeight = 3,
		strokeThickness = 2.2,
		textStrokeThickness = 1.8,
		zIndex = z + 1,
	})
	minusApi.root.MouseButton1Click:Connect(function()
		local nextVal = snapAndRender(curVal - step)
		if opts.onChanged then opts.onChanged(nextVal) end
	end)

	local plusApi = PlantUIKit.makeButton({
		name = "PlusBtn",
		parent = container,
		size = UDim2.new(0, 30, 0, 28),
		position = UDim2.new(0, 176, 0.5, 0),
		anchorPoint = Vector2.new(0, 0.5),
		text = "+",
		textSize = 18,
		maxTextSize = 18,
		faceColor = Palette.SlateFace,
		lipColor = Palette.SlateLip,
		cornerRadius = 8,
		lipHeight = 3,
		strokeThickness = 2.2,
		textStrokeThickness = 1.8,
		zIndex = z + 1,
	})
	plusApi.root.MouseButton1Click:Connect(function()
		local nextVal = snapAndRender(curVal + step)
		if opts.onChanged then opts.onChanged(nextVal) end
	end)

	local dragging = false
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromMouseX(input.Position.X)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromMouseX(input.Position.X)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	snapAndRender(curVal)

	return {
		root = container,
		minusBtn = minusApi.root,
		plusBtn = plusApi.root,
		trackBtn = track,
		setValue = function(_, v, fireCallback)
			local res = snapAndRender(v)
			if fireCallback and opts.onChanged then
				opts.onChanged(res)
			end
		end,
		getValue = function() return curVal end,
	}
end

return PlantUIKit
