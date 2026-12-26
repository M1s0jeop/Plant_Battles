-- HUDClient: Classic Cartoon x Botanical Plant UI for NatureHUD Sidebar,
-- Two-Tone Stat Bars with '+' Caps, Checkered Seed Shop, Spinner, and How To Play Guide.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local Keys = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- phone or not, and how big its screen is
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local hud = gui:WaitForChild("NatureHUD")
hud.Enabled = false
hud.IgnoreGuiInset = true
hud.DisplayOrder = 30
hud.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local Prog = require(RS:WaitForChild("PlantProgression"))
local UI = require(RS:WaitForChild("PlantUIKit"))
local P = UI.Palette
local Drawer = require(game:GetService("ReplicatedStorage"):WaitForChild("Drawer")) -- the buttons can be pushed off the screen

-- ============================================================
-- 1. LEFT VERTICAL CHUNKY CARTOON RAIL (6-TILE SIDEBAR)
-- ============================================================
local sidebar = hud:WaitForChild("Sidebar")
sidebar.Parent = Drawer.frame("Left", hud)
Drawer.tabIn("Left", hud)
sidebar.BackgroundTransparency = 1
sidebar.AnchorPoint = Vector2.new(0, 0.5)
sidebar.Position = UDim2.new(0, 14, 0.44, 0)
sidebar.Size = UDim2.new(0, 68, 0, 326) -- the skins and the weapons are on the right (WeaponClient)

local sbLayout = sidebar:FindFirstChildOfClass("UIListLayout")
if sbLayout then
	sbLayout.Padding = UDim.new(0, 8)
	sbLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	sbLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	sbLayout.SortOrder = Enum.SortOrder.LayoutOrder
end

local packsBtn = sidebar:FindFirstChild("PacksBtn")
if packsBtn then packsBtn.Visible = false end

local function ensureSidebarBtn(name)
	local existing = sidebar:FindFirstChild(name)
	if existing then return existing end
	local btn = Instance.new("ImageButton")
	btn.Name = name
	btn.BackgroundTransparency = 1
	btn.BorderSizePixel = 0
	btn.Parent = sidebar
	return btn
end

ensureSidebarBtn("SeedsBtn")
ensureSidebarBtn("GuideBtn")

local SETTINGS_FACE = Color3.fromRGB(116, 102, 232)
local SETTINGS_LIP = Color3.fromRGB(68, 56, 158)

local styledTiles = {}
local function applySidebarTile(btn, iconAsset, labelText, faceCol, lipCol, order)
	if not btn or styledTiles[btn] then return end
	styledTiles[btn] = true
	UI.styleSidebarTile(btn, iconAsset, labelText, faceCol, lipCol, order)
end

local function applySidebarStyles()
	applySidebarTile(sidebar:FindFirstChild("SeedsBtn"), UI.Icons.seeds, "SEEDS", P.EmeraldFace, P.EmeraldLip, 1)
	applySidebarTile(sidebar:FindFirstChild("ShopBtn"), UI.Icons.shop, "SHOP", P.GoldFace, P.GoldLip, 2)
	applySidebarTile(sidebar:FindFirstChild("InvBtn"), UI.Icons.skills, "SKILLS", P.SkyFace, P.SkyLip, 3)
	applySidebarTile(sidebar:FindFirstChild("GuideBtn"), UI.Icons.guide, "GUIDE", P.BerryFace, P.BerryLip, 5)
	applySidebarTile(sidebar:FindFirstChild("SettingsBtn"), UI.Icons.settings, "SETTINGS", SETTINGS_FACE, SETTINGS_LIP, 6)
end
applySidebarStyles()
sidebar.ChildAdded:Connect(function()
	task.defer(applySidebarStyles)
end)

-- ============================================================
-- 2. CONTROLS & COMBOS MODAL + CARTOON SETTINGS MODAL
-- ============================================================
local guideGui = gui:FindFirstChild("ControlsGuideGui")
if guideGui then guideGui:Destroy() end
guideGui = Instance.new("ScreenGui")
guideGui.Name = "ControlsGuideGui"
guideGui.ResetOnSpawn = false
guideGui.IgnoreGuiInset = true
guideGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
guideGui.DisplayOrder = 45
guideGui.Enabled = false
guideGui.Parent = gui

local guideDim = Instance.new("TextButton", guideGui)
guideDim.Size = UDim2.new(1, 0, 1, 0)
guideDim.BackgroundColor3 = Color3.fromRGB(10, 16, 13)
guideDim.BackgroundTransparency = 0.45
guideDim.BorderSizePixel = 0
guideDim.AutoButtonColor = false
guideDim.Text = ""

local guideModal = UI.makeModalWindow(guideDim, {
	name = "GuideModal",
	title = "HOW TO PLAY",
	headerIcon = UI.Icons.guide,
	width = 536,
	height = 640,
	position = UDim2.new(0.5, 0, 0.46, 0),
	headerFaceColor = P.SkyFace,
	headerLipColor = P.SkyLip,
	theme = "forest",
	maxScaleHeightMargin = 150,
	zIndex = 50,
})

local function makeSectionLabel(parent, text, posY, zIndex)
	local lbl = Instance.new("TextLabel", parent)
	lbl.Size = UDim2.new(1, -36, 0, 20)
	lbl.Position = UDim2.new(0, 18, 0, posY)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Font = UI.FontDisplay
	lbl.TextSize = 14
	lbl.TextColor3 = P.GoldFace
	lbl.ZIndex = zIndex
	UI.addTextStroke(lbl, 2, P.Ink)
	return lbl
end

local function makeGuideRow(parent, posY, keyBadgeText, badgeColor, descText, zIndex, iconImage)
	local row = Instance.new("Frame", parent)
	row.Size = UDim2.new(1, -32, 0, 38)
	row.Position = UDim2.new(0, 16, 0, posY)
	row.BackgroundColor3 = P.ForestRow
	row.BorderSizePixel = 0
	row.ZIndex = zIndex
	UI.addCorner(row, 10)
	UI.addStroke(row, 2.2, P.Ink)

	local badge = Instance.new("Frame", row)
	badge.Size = UDim2.new(0, 92, 0, 26)
	badge.Position = UDim2.new(0, 7, 0.5, 0)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.BackgroundColor3 = badgeColor
	badge.BorderSizePixel = 0
	badge.ZIndex = zIndex + 1
	UI.addCorner(badge, 7)
	UI.addStroke(badge, 2, P.Ink)

	if iconImage then
		UI.makeIcon(badge, iconImage, UDim2.new(0, 18, 0, 18), UDim2.new(0, 7, 0.5, 0), Vector2.new(0, 0.5), zIndex + 2)
		local bLbl = Instance.new("TextLabel", badge)
		bLbl.Size = UDim2.new(1, -28, 1, 0)
		bLbl.Position = UDim2.new(0, 25, 0, 0)
		bLbl.BackgroundTransparency = 1
		bLbl.Text = keyBadgeText
		bLbl.Font = UI.FontDisplay
		bLbl.TextScaled = true
		bLbl.TextColor3 = P.White
		bLbl.ZIndex = zIndex + 2
		UI.addTextStroke(bLbl, 1.8, P.Ink)
		local bC = Instance.new("UITextSizeConstraint", bLbl)
		bC.MaxTextSize = 13
		bC.MinTextSize = 9
	else
		local bLbl = Instance.new("TextLabel", badge)
		bLbl.Size = UDim2.new(1, -8, 1, 0)
		bLbl.Position = UDim2.new(0, 4, 0, 0)
		bLbl.BackgroundTransparency = 1
		bLbl.Text = keyBadgeText
		bLbl.Font = UI.FontDisplay
		bLbl.TextScaled = true
		bLbl.TextColor3 = P.White
		bLbl.ZIndex = zIndex + 2
		UI.addTextStroke(bLbl, 1.8, P.Ink)
		local bC = Instance.new("UITextSizeConstraint", bLbl)
		bC.MaxTextSize = 14
		bC.MinTextSize = 9
	end

	local desc = Instance.new("TextLabel", row)
	desc.Size = UDim2.new(1, -112, 1, -6)
	desc.Position = UDim2.new(0, 106, 0, 3)
	desc.BackgroundTransparency = 1
	desc.Text = descText
	desc.TextXAlignment = Enum.TextXAlignment.Left
	desc.TextScaled = true
	desc.TextWrapped = true
	desc.Font = UI.FontBody
	desc.TextColor3 = P.CreamText
	desc.ZIndex = zIndex + 1
	local dC = Instance.new("UITextSizeConstraint", desc)
	dC.MaxTextSize = 13
	dC.MinTextSize = 9
end

local gz = guideModal.body.ZIndex + 2
makeSectionLabel(guideModal.body, "GET RARE PLANTS", 48, gz)
makeGuideRow(guideModal.body, 70, "FIGHT", P.CrimsonFace, "Players, rivals, camps and bosses all drop pollen. Beaten players drop everything they carry!", gz)
makeGuideRow(guideModal.body, 114, "HIVE", P.TealFace, "Pour 10 or more into a glowing hive for a seed pack. Used hives fall asleep, others wake up", gz)
makeGuideRow(guideModal.body, 158, "FLOWER", P.BerryFace, "Every few minutes the Heartbloom opens. Stand in its ring alone to fill up fast", gz)
makeGuideRow(guideModal.body, 202, "EGG", P.GoldFace, "Bosses drop weapon eggs, and one falls from the sky in the middle. Carry it to your garden before someone beats you!", gz)

makeSectionLabel(guideModal.body, "COMBAT CONTROLS", 250, gz)
local phone = Keys.touch()
makeGuideRow(guideModal.body, 272, phone and "HIT" or "CLICK", P.EmeraldFace, (phone and "The big red button: " or "") .. "4-Hit Plant Combo (4th hit knocks enemies away)", gz)
makeGuideRow(guideModal.body, 316, phone and "MOVE" or "C  /  V", P.SkyFace, phone and "DASH dodges  •  BLOCK just before a hit is a perfect parry  •  RUN uses mana" or "C: Dodge Dash  •  V: Block / Perfect Parry  •  SHIFT: Sprint (uses mana)", gz)
makeGuideRow(guideModal.body, 360, phone and "ABILITY" or "Q E R F", P.GoldFace, phone and "Tap: aims by itself  •  Pull the button: aim yourself  •  Let go on the X: cancel" or "Cast equipped plant abilities  •  M: Plant Loadout", gz)

makeSectionLabel(guideModal.body, "PLANT COMBO SYNERGIES", 408, gz)
makeGuideRow(guideModal.body, 430, "ROSE", P.BerryFace, "Crimson Waltz mark -> step behind them -> Rose Thorn backstab -> Thorn Slash!", gz, UI.PlantIcons["Rose Bush"])
makeGuideRow(guideModal.body, 474, "NUT", Color3.fromRGB(185, 130, 62), "Walnut Wall + Shellbreaker = Bowling!  •  Smash trees for longer charges", gz, UI.PlantIcons["Walnut"])
makeGuideRow(guideModal.body, 518, "POME", P.CrimsonFace, "Deploy Shadow Clone -> converging Ruby Rip crystal pulls!", gz, UI.PlantIcons["Pomegranate Tree"])

do -- Pip, the guide for new players, can be called back at any time
	local call = UI.makeButton({ name = "CallPip", parent = guideModal.body, size = UDim2.new(0, 168, 0, 40), position = UDim2.new(1, -16, 0, 567), anchorPoint = Vector2.new(1, 0), text = "CALL PIP", textSize = 17, maxTextSize = 17, minTextSize = 9, faceColor = P.GoldFace, lipColor = P.GoldLip, cornerRadius = 10, lipHeight = 4, strokeThickness = 2.6, textStrokeThickness = 1.8, zIndex = gz + 4 })
	local hint = makeSectionLabel(guideModal.body, "Lost? Pip shows you the way. And your plants keep growing while you are away!", 565, gz)
	hint.Size, hint.TextWrapped, hint.TextColor3 = UDim2.new(1, -222, 0, 40), true, P.CreamText
	player:GetAttributeChangedSignal("PipStep"):Connect(function() call:setText(player:GetAttribute("PipStep") and "SEND PIP HOME" or "CALL PIP") end)
	call.root.MouseButton1Click:Connect(function()
		if _G.TogglePip then _G.TogglePip() end
		guideGui.Enabled = false
	end)
end

-- SETTINGS MODAL
local settingsGui = gui:FindFirstChild("SettingsGui")
if settingsGui then settingsGui:Destroy() end
settingsGui = Instance.new("ScreenGui")
settingsGui.Name = "SettingsGui"
settingsGui.ResetOnSpawn = false
settingsGui.IgnoreGuiInset = true
settingsGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
settingsGui.DisplayOrder = 48
settingsGui.Enabled = false
settingsGui.Parent = gui

local settingsDim = Instance.new("TextButton", settingsGui)
settingsDim.Size = UDim2.new(1, 0, 1, 0)
settingsDim.BackgroundColor3 = Color3.fromRGB(10, 16, 13)
settingsDim.BackgroundTransparency = 0.45
settingsDim.BorderSizePixel = 0
settingsDim.AutoButtonColor = false
settingsDim.Text = ""

local settingsModal = UI.makeModalWindow(settingsDim, {
	headerIcon = UI.Icons.settings,
	name = "SettingsModal",
	title = "SETTINGS",
	width = 524,
	height = 532,
	position = UDim2.new(0.5, 0, 0.43, 0),
	headerFaceColor = SETTINGS_FACE,
	headerLipColor = SETTINGS_LIP,
	theme = "forest",
	maxScaleHeightMargin = 145,
	zIndex = 50,
})

local sz = settingsModal.body.ZIndex + 2
local initSettings = UI.getSettings()

local function makeSettingsRow(posY, height, labelText)
	local row = Instance.new("Frame", settingsModal.body)
	row.Size = UDim2.new(1, -32, 0, height)
	row.Position = UDim2.new(0, 16, 0, posY)
	row.BackgroundColor3 = P.ForestRow
	row.BorderSizePixel = 0
	row.ZIndex = sz
	UI.addCorner(row, 10)
	UI.addStroke(row, 2.2, P.Ink)

	local lbl = Instance.new("TextLabel", row)
	lbl.Size = UDim2.new(0, 210, 1, 0)
	lbl.Position = UDim2.new(0, 12, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Font = UI.FontDisplay
	lbl.TextSize = 15
	lbl.TextColor3 = P.CreamText
	lbl.ZIndex = sz + 1
	UI.addTextStroke(lbl, 1.8, P.Ink)
	return row
end

makeSectionLabel(settingsModal.body, "HUD & LAYOUT", 46, sz)
local hudScaleRow = makeSettingsRow(68, 44, "Ability Bar & HP Size")
local hudScaleSlider = UI.makeSlider(hudScaleRow, {
	name = "HudScaleSlider",
	min = 0.65,
	max = 1.15,
	step = 0.05,
	value = initSettings.hudScale,
	zIndex = sz + 2,
	onChanged = function(val)
		UI.setSetting("hudScale", val)
	end,
})

local menuScaleRow = makeSettingsRow(118, 44, "Ability Menu Size")
local menuScaleSlider = UI.makeSlider(menuScaleRow, {
	name = "MenuScaleSlider",
	min = 0.70,
	max = 1.10,
	step = 0.05,
	value = initSettings.menuScale,
	zIndex = sz + 2,
	onChanged = function(val)
		UI.setSetting("menuScale", val)
	end,
})

makeSectionLabel(settingsModal.body, "COMBAT DISPLAY", 174, sz)
local hintsRow = makeSettingsRow(196, 40, "C Dash & V Parry Bar")
local hintsToggle = UI.makeToggle(hintsRow, initSettings.showCombatHints, function(on)
	UI.setSetting("showCombatHints", on)
end, sz + 2)

local popupsRow = makeSettingsRow(242, 40, "Damage Popups")
local popupsToggle = UI.makeToggle(popupsRow, initSettings.damagePopups, function(on)
	UI.setSetting("damagePopups", on)
end, sz + 2)

local shakeRow = makeSettingsRow(288, 40, "Camera Shake")
local shakeToggle = UI.makeToggle(shakeRow, initSettings.screenShake, function(on)
	UI.setSetting("screenShake", on)
end, sz + 2)

local scenesRow = makeSettingsRow(334, 40, "Boss Cutscenes")
local scenesToggle = UI.makeToggle(scenesRow, initSettings.bossScenes, function(on)
	UI.setSetting("bossScenes", on)
end, sz + 2)

local lightRow = makeSettingsRow(380, 40, "Light Effects")
local lightToggle = UI.makeToggle(lightRow, initSettings.lightEffects, function(on)
	UI.setSetting("lightEffects", on)
end, sz + 2)

local resetBtnApi = UI.makeButton({
	name = "ResetDefaultsBtn",
	parent = settingsModal.body,
	size = UDim2.new(0, 210, 0, 40),
	position = UDim2.new(0.5, 0, 1, -14),
	anchorPoint = Vector2.new(0.5, 1),
	text = "RESET DEFAULTS",
	textSize = 15,
	maxTextSize = 15,
	faceColor = P.GoldFace,
	lipColor = P.GoldLip,
	cornerRadius = 11,
	lipHeight = 4,
	strokeThickness = 2.6,
	textStrokeThickness = 2,
	zIndex = sz + 2,
})

local function syncSettingsUI(s)
	hudScaleSlider:setValue(s.hudScale, false)
	menuScaleSlider:setValue(s.menuScale, false)
	hintsToggle:setValue(s.showCombatHints, false)
	popupsToggle:setValue(s.damagePopups, false)
	shakeToggle:setValue(s.screenShake, false)
	scenesToggle:setValue(s.bossScenes, false)
	lightToggle:setValue(s.lightEffects, false)
end
UI.onSettingsChanged(syncSettingsUI)

resetBtnApi.root.MouseButton1Click:Connect(function()
	UI.resetSettings()
	syncSettingsUI(UI.getSettings())
end)

local function setGuideOpen(open)
	if open then
		settingsGui.Enabled = false
		if _G.CloseShopWindow then _G.CloseShopWindow() end
	end
	guideGui.Enabled = open
	if open then
		local ts = guideModal.fitScale()
		guideModal.scale.Scale = ts * 0.78
		TweenService:Create(guideModal.scale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = ts,
		}):Play()
	end
end

local function setSettingsOpen(open)
	if open then
		guideGui.Enabled = false
		if _G.CloseShopWindow then _G.CloseShopWindow() end
		syncSettingsUI(UI.getSettings())
	end
	settingsGui.Enabled = open
	if open then
		local ts = settingsModal.fitScale()
		settingsModal.scale.Scale = ts * 0.78
		TweenService:Create(settingsModal.scale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = ts,
		}):Play()
	end
end
_G.ToggleSettingsMenu = function()
	setSettingsOpen(not settingsGui.Enabled)
end

local guideBtn = sidebar:FindFirstChild("GuideBtn")
if guideBtn then
	guideBtn.MouseButton1Click:Connect(function()
		setGuideOpen(not guideGui.Enabled)
	end)
end
local settingsBtn = sidebar:FindFirstChild("SettingsBtn")
if settingsBtn then
	settingsBtn.MouseButton1Click:Connect(function()
		setSettingsOpen(not settingsGui.Enabled)
	end)
end
guideModal.closeBtn.MouseButton1Click:Connect(function() setGuideOpen(false) end)
guideDim.MouseButton1Click:Connect(function() setGuideOpen(false) end)
settingsModal.closeBtn.MouseButton1Click:Connect(function() setSettingsOpen(false) end)
settingsDim.MouseButton1Click:Connect(function() setSettingsOpen(false) end)

-- ============================================================
-- 3. BOTTOM-LEFT TWO-TONE STAT BARS WITH ROUNDED '+' CAPS
-- ============================================================
local currencies = hud:WaitForChild("Currencies")
currencies.AnchorPoint = Vector2.new(0, 1)
currencies.Position = UDim2.new(0, 14, 1, -14)
currencies.Size = UDim2.new(0, 216, 0, 146)
currencies.BackgroundTransparency = 1

local curLayout = currencies:FindFirstChildOfClass("UIListLayout")
if curLayout then
	curLayout.Padding = UDim.new(0, 8)
	curLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
end

local polievackyFrame = currencies:FindFirstChild("Polievacky")
if polievackyFrame then polievackyFrame.Visible = false end

local goldFrame = currencies:WaitForChild("Nectar") -- made when the gold was still called nectar
local seedsFrame = currencies:WaitForChild("Seeds")
local goldLbl = goldFrame:WaitForChild("Val")
local seedsLbl = seedsFrame:WaitForChild("Val")
local jarFrame = goldFrame:Clone()
jarFrame.Name = "NectarJar"
jarFrame.Parent = currencies
local jarLbl = jarFrame:WaitForChild("Val")
goldFrame.LayoutOrder, jarFrame.LayoutOrder, seedsFrame.LayoutOrder = 1, 2, 3
if curLayout then curLayout.SortOrder = Enum.SortOrder.LayoutOrder end

-- the sidebar and the bars share the left edge: on a small screen both get smaller
local sideScale, barScale = Instance.new("UIScale", sidebar), Instance.new("UIScale", currencies)
local barsWere = { currencies.AnchorPoint, currencies.Position, currencies.Size }
local sideAlign, sideAlignY = sbLayout and sbLayout.HorizontalAlignment, sbLayout and sbLayout.VerticalAlignment
local GuiService = game:GetService("GuiService")
local pill = UDim2.new(0, 212, 0, 42) -- one of the bars
local refreshNumbers -- further down
local function short(n) return n >= 1e6 and string.format("%.1fM", n / 1e6) or n >= 1e5 and math.floor(n / 1000) .. "K" or tostring(n) end
local function fitTab() -- where the tab stands: right behind the last button on a phone, next to the middle of the column on a PC
	local x, y0, y1 = 0, math.huge, 0
	for _, b in ipairs(sidebar:GetChildren()) do
		if b:IsA("GuiObject") and b.Visible then
			local p = b.AbsolutePosition - sidebar.Parent.AbsolutePosition
			x, y0, y1 = math.max(x, p.X + b.AbsoluteSize.X), math.min(y0, p.Y), math.max(y1, p.Y + b.AbsoluteSize.Y)
		end
	end
	if x > 0 then Drawer.place("Left", x + 4, (y0 + y1) / 2, Keys.touch() and 0.72 * Keys.screen() or 1) end
end
local function fitLeft()
	task.delay(0.1, fitTab)
	local phone = Keys.touch()
	local h = hud.AbsoluteSize.Y
	pill = UDim2.new(0, phone and 96 or 212, 0, 42) -- on a phone only the picture and the number
	for _, f in ipairs({ goldFrame, jarFrame, seedsFrame }) do
		f.Size = pill
		local plus = f:FindFirstChild("PlusBtn", true)
		if plus then plus.Visible = not phone end
		f.Val.Size = UDim2.new(1, phone and -50 or -88, 1, 0)
	end
	if curLayout then curLayout.FillDirection, curLayout.VerticalAlignment = phone and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical, phone and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom end
	if sbLayout then sbLayout.FillDirection, sbLayout.HorizontalAlignment, sbLayout.VerticalAlignment = phone and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical, phone and Enum.HorizontalAlignment.Left or sideAlign, phone and Enum.VerticalAlignment.Top or sideAlignY end
	if refreshNumbers then refreshNumbers() end
	if phone then -- Roblox puts the thumbstick wherever a thumb lands in the lower two thirds of the left side: no button may be there. So one row above it
		local k = Keys.screen()
		sideScale.Scale, barScale.Scale = 0.7 * k, 0.66 * k
		sidebar.AnchorPoint, sidebar.Position, sidebar.Size = Vector2.zero, UDim2.fromOffset(8 * k, math.max(60 * k, 60)), UDim2.fromOffset(340, 60) -- below the buttons of Roblox itself, those do not shrink
		currencies.AnchorPoint, currencies.Position = Vector2.zero, UDim2.fromOffset(GuiService.TopbarInset.Min.X + 16 * k, 12)
		currencies.Size = UDim2.fromOffset(500, 44)
		return
	end
	sidebar.AnchorPoint, sidebar.Size = Vector2.new(0, 0.5), UDim2.new(0, 68, 0, 326)
	currencies.AnchorPoint, currencies.Position, currencies.Size = barsWere[1], barsWere[2], barsWere[3]
	local s = math.clamp((h - 40) / 479, 0.55, 1)
	sideScale.Scale, barScale.Scale = s, s
	sidebar.Position = UDim2.new(0, 14, 0, math.floor(math.min(h * 0.44, h - 24 - (146 + 163) * s)))
end
hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitLeft)
Keys.Changed:Connect(fitLeft)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fitLeft)
task.defer(fitLeft) -- when the bars below are finished

UI.styleStatBar(jarFrame, jarLbl, UI.Icons.nectar, Color3.fromRGB(255, 172, 66), Color3.fromRGB(190, 100, 20), Color3.fromRGB(255, 206, 120), function()
	if _G.ToggleQuests then _G.ToggleQuests() end -- that is where most of it comes from
end)
local lastJar
local function updateJar()
	local n = player:GetAttribute("NectarJar") or 0
	jarLbl.Text = Keys.touch() and short(n) or n .. " NECTAR"
	if lastJar and n > lastJar then
		jarFrame.Size = pill + UDim2.fromOffset(10, 4)
		TweenService:Create(jarFrame, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = pill }):Play()
	end
	lastJar = n
end
player:GetAttributeChangedSignal("NectarJar"):Connect(updateJar)
updateJar()

UI.styleStatBar(goldFrame, goldLbl, UI.Icons.coin, P.GoldFace, P.GoldLip, Color3.fromRGB(255, 232, 110), function()
	if _G.OpenShopWindow then _G.OpenShopWindow() end
end)
UI.styleStatBar(seedsFrame, seedsLbl, UI.Icons.seed_drop, P.EmeraldFace, P.EmeraldLip, Color3.fromRGB(155, 255, 175), function()
	if _G.ToggleSeedsVault then _G.ToggleSeedsVault() end
end)

local lastMoney = -1
local function updateStats()
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		local n = ls:FindFirstChild("Gold")
		if n then
			goldLbl.Text = Keys.touch() and short(n.Value) or "$ " .. tostring(n.Value)
			if lastMoney >= 0 and n.Value > lastMoney then
				goldFrame.Size = pill + UDim2.fromOffset(10, 4)
				TweenService:Create(goldFrame, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Size = pill,
				}):Play()
			end
			lastMoney = n.Value
		end

		local s = ls:FindFirstChild("Seeds")
		if s then
			seedsLbl.Text = Keys.touch() and short(s.Value) or tostring(s.Value) .. " SEEDS"
		end
	end
end
refreshNumbers = function() updateJar() updateStats() end

player.ChildAdded:Connect(function(c)
	if c.Name == "leaderstats" then
		c.ChildAdded:Connect(function(val)
			val.Changed:Connect(updateStats)
			updateStats()
		end)
		for _, val in ipairs(c:GetChildren()) do
			val.Changed:Connect(updateStats)
		end
		updateStats()
	end
end)
if player:FindFirstChild("leaderstats") then
	for _, val in ipairs(player.leaderstats:GetChildren()) do
		val.Changed:Connect(updateStats)
	end
end
updateStats()

-- ============================================================
-- 4. SEED PACK SHOP (CREAM BODY + OVERHANGING RED HEADER + CHECKER CARDS)
-- ============================================================
local remotes = RS:WaitForChild("PackRemotes")
local BuyPack = remotes:WaitForChild("BuyPack")
hud:WaitForChild("SpinnerLayer").Visible = false -- the old wheel; packs are slashed open now (PackClient)

-- ShopWindow
local shopWin = hud:WaitForChild("WindowsLayer"):WaitForChild("ShopWindow")
shopWin.AnchorPoint = Vector2.new(0.5, 0.5)
shopWin.Position = UDim2.new(0.5, 0, 0.41, 0)
shopWin.Size = UDim2.new(0, 660, 0, 434)
shopWin.BackgroundColor3 = P.White
shopWin.BackgroundTransparency = 0
shopWin.ClipsDescendants = false
shopWin.ZIndex = 20
UI.addCorner(shopWin, 20)
UI.addVerticalGradient(shopWin, P.CreamTop, P.CreamBot)
UI.addStroke(shopWin, 3.5, P.Ink)

local shopScale = shopWin:FindFirstChild("ShopScale") or shopWin:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", shopWin)
shopScale.Name = "ShopScale"
local function fitShopWin()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local low = vp.Y < 520 -- a phone: it may fill the whole height
	if low then shopWin.Position = UDim2.fromScale(0.5, 0.5) end
	local s = math.clamp(math.min((vp.X - 48) / 688, (vp.Y - (low and 30 or 170)) / 450, 1), 0.45, 1)
	shopScale.Scale = s
	shopWin:SetAttribute("TargetScale", s)
end
fitShopWin()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitShopWin)

-- Restyle existing Header (keeps Header.CloseBtn identity for WindowManager!)
local shopHeader = shopWin:WaitForChild("Header")
shopHeader.Size = UDim2.new(1, 24, 0, 56)
shopHeader.AnchorPoint = Vector2.new(0.5, 0)
shopHeader.Position = UDim2.new(0.5, 0, 0, -18)
shopHeader.BackgroundColor3 = P.CrimsonLip
shopHeader.BackgroundTransparency = 0
shopHeader.BorderSizePixel = 0
shopHeader.ZIndex = 24
UI.addCorner(shopHeader, 14)
UI.addStroke(shopHeader, 3.5, P.Ink)

local shopClose = shopHeader:WaitForChild("CloseBtn")
for _, ch in ipairs(shopHeader:GetChildren()) do
	if ch ~= shopClose and not ch:IsA("UICorner") and not ch:IsA("UIStroke") then
		ch:Destroy()
	end
end

local headerFace = Instance.new("Frame", shopHeader)
headerFace.Name = "HeaderFace"
headerFace.Size = UDim2.new(1, 0, 1, -6)
headerFace.BackgroundColor3 = P.White
headerFace.BorderSizePixel = 0
headerFace.ZIndex = 25
UI.addCorner(headerFace, 14)
UI.addVerticalGradient(headerFace, UI.lighten(P.CrimsonFace, 0.14), P.CrimsonFace)
UI.addGloss(headerFace, 0.44, 0.62, 14)

UI.addHeaderIcon(headerFace, UI.Icons.shop, 28)

local headerTitle = Instance.new("TextLabel", headerFace)
headerTitle.Name = "Title"
headerTitle.Size = UDim2.new(1, -130, 1, 0)
headerTitle.AnchorPoint = Vector2.new(0.5, 0.5)
headerTitle.Position = UDim2.new(0.5, 0, 0.5, 0)
headerTitle.BackgroundTransparency = 1
headerTitle.Text = "GARDENER'S SEED SHOP"
headerTitle.Font = UI.FontDisplay
headerTitle.TextSize = 25
headerTitle.TextColor3 = P.White
headerTitle.ZIndex = 27
UI.addTextStroke(headerTitle, 2.8, P.Ink)

-- Keep original shopClose instance alive while turning its visuals into a 3D cartoon X button
shopClose:ClearAllChildren()
shopClose.Size = UDim2.new(0, 38, 0, 38)
shopClose.AnchorPoint = Vector2.new(1, 0.5)
shopClose.Position = UDim2.new(1, -8, 0.5, -3)
shopClose.BackgroundTransparency = 1
shopClose.BorderSizePixel = 0
shopClose.AutoButtonColor = false
shopClose.Text = ""
shopClose.ZIndex = 29

local cShell = Instance.new("Frame", shopClose)
cShell.Size = UDim2.new(1, 0, 1, 0)
cShell.BackgroundColor3 = Color3.fromRGB(115, 22, 30)
cShell.BorderSizePixel = 0
cShell.ZIndex = 29
UI.addCorner(cShell, 10)
UI.addStroke(cShell, 2.8, P.Ink)

local cFace = Instance.new("Frame", cShell)
cFace.Size = UDim2.new(1, 0, 1, -4)
cFace.BackgroundColor3 = P.White
cFace.BorderSizePixel = 0
cFace.ZIndex = 30
UI.addCorner(cFace, 10)
local cGrad = UI.addVerticalGradient(cFace, Color3.fromRGB(255, 112, 120), Color3.fromRGB(218, 46, 58))
UI.addGloss(cFace, 0.44, 0.65, 10)

local cLbl = Instance.new("TextLabel", cFace)
cLbl.Size = UDim2.new(1, 0, 1, 0)
cLbl.BackgroundTransparency = 1
cLbl.Text = "X"
cLbl.Font = UI.FontDisplay
cLbl.TextSize = 20
cLbl.TextColor3 = P.White
cLbl.ZIndex = 32
UI.addTextStroke(cLbl, 2.2, P.Ink)

shopClose.MouseEnter:Connect(function()
	cGrad.Color = UI.toneSeq(Color3.fromRGB(255, 138, 146), Color3.fromRGB(238, 66, 78))
end)
shopClose.MouseLeave:Connect(function()
	cGrad.Color = UI.toneSeq(Color3.fromRGB(255, 112, 120), Color3.fromRGB(218, 46, 58))
	cShell.Position = UDim2.new(0, 0, 0, 0)
	cShell.Size = UDim2.new(1, 0, 1, 0)
end)
shopClose.MouseButton1Down:Connect(function()
	cShell.Position = UDim2.new(0, 0, 0, 2)
	cShell.Size = UDim2.new(1, 0, 1, -2)
end)
shopClose.MouseButton1Up:Connect(function()
	cShell.Position = UDim2.new(0, 0, 0, 0)
	cShell.Size = UDim2.new(1, 0, 1, 0)
end)

-- Subheader banner inside cream body
local shopSub = shopWin:FindFirstChild("ShopSubBanner") or Instance.new("TextLabel", shopWin)
shopSub.Name = "ShopSubBanner"
shopSub.Size = UDim2.new(1, -28, 0, 22)
shopSub.Position = UDim2.new(0, 14, 0, 44)
shopSub.BackgroundTransparency = 1
shopSub.Text = "SLASH PACKS OPEN, COLLECT THE PIECES, GROW NEW PLANTS!"shopSub.Font = UI.FontDisplay
shopSub.TextSize = 14
shopSub.TextColor3 = Color3.fromRGB(58, 92, 66)
shopSub.ZIndex = 22

local shopContent = shopWin:WaitForChild("Content")
shopContent.Size = UDim2.new(1, -24, 0, 314)
shopContent.Position = UDim2.new(0, 12, 0, 72)
shopContent.CanvasSize = UDim2.new(0, 0, 0, 0)
shopContent.AutomaticCanvasSize = Enum.AutomaticSize.None
shopContent.ScrollingEnabled = false
shopContent.ScrollBarThickness = 0
shopContent.BackgroundTransparency = 1
shopContent.ZIndex = 22
shopContent:ClearAllChildren()

local listLayout = Instance.new("UIListLayout")
listLayout.FillDirection = Enum.FillDirection.Horizontal
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
listLayout.VerticalAlignment = Enum.VerticalAlignment.Center
listLayout.Padding = UDim.new(0, 14)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = shopContent

local statusBanner = shopWin:FindFirstChild("StatusBanner") or Instance.new("TextLabel", shopWin)
statusBanner.Name = "StatusBanner"
statusBanner.Size = UDim2.new(1, -28, 0, 26)
statusBanner.Position = UDim2.new(0, 14, 1, -34)
statusBanner.BackgroundColor3 = Color3.fromRGB(224, 214, 190)
statusBanner.BorderSizePixel = 0
statusBanner.Text = "Fight mobs in combat to earn $ and speed up plant stages!"
statusBanner.Font = UI.FontBody
statusBanner.TextSize = 12
statusBanner.TextColor3 = P.DarkInkText
statusBanner.ZIndex = 22
UI.addCorner(statusBanner, 9)
UI.addStroke(statusBanner, 2, Color3.fromRGB(165, 152, 124))

local PACK_VISUALS = {
	Common = { face = Color3.fromRGB(76, 212, 108), lip = Color3.fromRGB(36, 134, 62), btnFace = P.GoldFace, btnLip = P.GoldLip },
	Rare = { face = Color3.fromRGB(72, 182, 255), lip = Color3.fromRGB(36, 114, 186), btnFace = P.GoldFace, btnLip = P.GoldLip },
	Legendary = { face = Color3.fromRGB(255, 198, 48), lip = Color3.fromRGB(192, 116, 14), btnFace = P.EmeraldFace, btnLip = P.EmeraldLip },
}

local function shopSays(words, good)
	statusBanner.Text = words
	statusBanner.TextColor3 = good and Color3.fromRGB(24, 112, 52) or Color3.fromRGB(190, 34, 48)
end
local function buyPack(rarity)
	local pack = Prog.PACKS[rarity]
	local ls = player:FindFirstChild("leaderstats")
	local gold = ls and ls:FindFirstChild("Gold")
	if not gold or gold.Value < pack.price then
		shopSays("Not enough $! Need $" .. pack.price .. " for " .. pack.name .. ".")
		return
	end
	BuyPack:FireServer(rarity)
	shopSays(pack.name .. " is in your bag. Slash it open now or later!", true)
end

for order, rarity in ipairs(Prog.PACK_ORDER) do
	local pack = Prog.PACKS[rarity]
	local vis = PACK_VISUALS[rarity] or PACK_VISUALS.Common

	local card = Instance.new("Frame")
	card.Name = rarity .. "PackCard"
	card.LayoutOrder = order
	card.Size = UDim2.new(0, 198, 0, 294)
	card.BackgroundColor3 = vis.lip
	card.BorderSizePixel = 0
	card.ZIndex = 23
	card.Parent = shopContent
	UI.addCorner(card, 16)
	UI.addStroke(card, 3, P.Ink)

	local face = Instance.new("Frame", card)
	face.Size = UDim2.new(1, 0, 1, -6)
	face.BackgroundColor3 = P.White
	face.BorderSizePixel = 0
	face.ZIndex = 24
	UI.addCorner(face, 16)
	UI.addVerticalGradient(face, UI.lighten(vis.face, 0.16), vis.face)
	UI.addCheckerPattern(face, 5, 7, 0.86, 16, 25)
	UI.addGloss(face, 0.34, 0.72, 16)

	local badge = Instance.new("TextLabel", face)
	badge.Size = UDim2.new(0, 118, 0, 24)
	badge.AnchorPoint = Vector2.new(0.5, 0)
	badge.Position = UDim2.new(0.5, 0, 0, 10)
	badge.BackgroundColor3 = P.ForestWell
	badge.BorderSizePixel = 0
	badge.Text = string.upper(rarity)
	badge.Font = UI.FontDisplay
	badge.TextSize = 14
	badge.TextColor3 = P.White
	badge.ZIndex = 27
	UI.addCorner(badge, 8)
	UI.addStroke(badge, 2.2, P.Ink)
	UI.addTextStroke(badge, 1.8, P.Ink)

	local packArtMap = {
		Common = UI.Icons.pack_common,
		Rare = UI.Icons.pack_rare,
		Legendary = UI.Icons.pack_legendary,
	}

	local glowDisc = Instance.new("Frame", face)
	glowDisc.Name = "PackGlowDisc"
	glowDisc.Size = UDim2.new(0, 68, 0, 68)
	glowDisc.AnchorPoint = Vector2.new(0.5, 0)
	glowDisc.Position = UDim2.new(0.5, 0, 0, 36)
	glowDisc.BackgroundColor3 = P.White
	glowDisc.BackgroundTransparency = 0.72
	glowDisc.BorderSizePixel = 0
	glowDisc.ZIndex = 26
	UI.addCorner(glowDisc, 99)

	UI.makeIcon(
		face,
		packArtMap[rarity] or UI.Icons.pack_common,
		UDim2.new(0, 68, 0, 68),
		UDim2.new(0.5, 0, 0, 36),
		Vector2.new(0.5, 0),
		27
	)

	local inside = Instance.new("TextLabel", face)
	inside.Name = "Inside"
	inside.Size = UDim2.new(1, -8, 0, 16)
	inside.Position = UDim2.new(0, 4, 0, 105)
	inside.BackgroundTransparency = 1
	inside.Text = pack.pieces .. (pack.pieces > 1 and " pieces" or " piece") .. (pack.into and ("  •  " .. math.round(Prog.upgradeChance(rarity) * 100) .. "% upgrade") or " of one plant")
	inside.Font = UI.FontDisplay
	inside.TextSize = 14
	inside.TextColor3 = P.CreamTop
	inside.ZIndex = 28
	UI.addTextStroke(inside, 1.8, P.Ink)

	local poolList = Instance.new("Frame", face)
	poolList.Name = "PlantPoolList"
	poolList.Size = UDim2.new(1, -16, 0, 112)
	poolList.Position = UDim2.new(0, 8, 0, 121)	poolList.BackgroundTransparency = 1
	poolList.BorderSizePixel = 0
	poolList.ZIndex = 27

	local pLayout = Instance.new("UIListLayout", poolList)
	pLayout.FillDirection = Enum.FillDirection.Vertical
	pLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	pLayout.Padding = UDim.new(0, 2)
	pLayout.SortOrder = Enum.SortOrder.LayoutOrder

	for idx, entry in ipairs(pack.plants) do
		local row = Instance.new("Frame", poolList)
		row.Name = "PlantRow_" .. idx
		row.LayoutOrder = idx
		row.Size = UDim2.new(1, 0, 0, 20)
		row.BackgroundTransparency = 1
		row.ZIndex = 27

		local rLayout = Instance.new("UIListLayout", row)
		rLayout.FillDirection = Enum.FillDirection.Horizontal
		rLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		rLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		rLayout.Padding = UDim.new(0, 5)
		rLayout.SortOrder = Enum.SortOrder.LayoutOrder

		local miniIcon = UI.makeIcon(
			row,
			UI.PlantIcons[entry.plant] or UI.Icons.seeds,
			UDim2.new(0, 18, 0, 18),
			nil,
			nil,
			28
		)
		miniIcon.LayoutOrder = 1

		local nmLbl = Instance.new("TextLabel", row)
		nmLbl.LayoutOrder = 2
		nmLbl.Size = UDim2.new(0, 0, 1, 0)
		nmLbl.AutomaticSize = Enum.AutomaticSize.X
		nmLbl.BackgroundTransparency = 1
		nmLbl.Text = entry.plant .. "  " .. entry.weight .. "%"
		nmLbl.Font = UI.FontDisplay
		nmLbl.TextSize = 13
		nmLbl.TextColor3 = P.White
		nmLbl.ZIndex = 28
		UI.addTextStroke(nmLbl, 1.8, P.Ink)
	end

	local buyApi = UI.makeButton({
		name = "BuyPackBtn",
		parent = face,
		size = UDim2.new(1, -22, 0, 44),
		position = UDim2.new(0.5, 0, 1, -10),
		anchorPoint = Vector2.new(0.5, 1),
		text = "BUY  $" .. pack.price,
		minTextSize = 8,
		textSize = 18,
		maxTextSize = 18,
		faceColor = vis.btnFace,
		lipColor = vis.btnLip,
		cornerRadius = 11,
		lipHeight = 5,
		strokeThickness = 2.8,
		textStrokeThickness = 2.2,
		zIndex = 27,
	})
	buyApi.root.MouseButton1Click:Connect(function()
		buyPack(rarity)
	end)
	local openApi = UI.makeButton({
		name = "OpenPackBtn", parent = face, size = UDim2.new(0.5, -14, 0, 44), position = UDim2.new(1, -10, 1, -10), anchorPoint = Vector2.new(1, 1), text = "OPEN", textSize = 18, maxTextSize = 18, minTextSize = 8,
		faceColor = P.CrimsonFace, lipColor = P.CrimsonLip, cornerRadius = 11, lipHeight = 5, strokeThickness = 2.8, textStrokeThickness = 2.2, zIndex = 27,
	})
	openApi.root.MouseButton1Click:Connect(function()
		if _G.OpenPackScene then _G.OpenPackScene(rarity, _G.OpenShopWindow) end
	end)
	local function showBag() -- packs that wait in the bag can be opened right here
		local n = player:GetAttribute("Pack" .. rarity) or 0
		openApi.root.Visible = n > 0
		openApi:setText("OPEN x" .. n)
		buyApi.root.Size = n > 0 and UDim2.new(0.5, -14, 0, 44) or UDim2.new(1, -20, 0, 44)
		buyApi.root.Position = n > 0 and UDim2.new(0, 10, 1, -10) or UDim2.new(0.5, 0, 1, -10)
		buyApi.root.AnchorPoint = Vector2.new(n > 0 and 0 or 0.5, 1)
		buyApi:setText((n > 0 and "BUY $" or "BUY  $") .. pack.price)
	end
	showBag()
	player:GetAttributeChangedSignal("Pack" .. rarity):Connect(showBag)
end

-- Gardener NPC Shop Proximity & Prompt Integration
ProximityPromptService.PromptTriggered:Connect(function(prompt, plr)
	if plr == player and prompt.Name == "ShopPrompt" then
		if _G.OpenShopWindow then
			_G.OpenShopWindow()
		else
			shopWin.Visible = true
		end
	end
end)

local wasNearGardener, shopLook = false, 0
RunService.Heartbeat:Connect(function(dt)
	shopLook += dt
	if shopLook < 0.12 then return end
	shopLook = 0
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local map = workspace:FindFirstChild("Map")
	local shopModel = map and map:FindFirstChild("GardenerShop")
	local counter = shopModel and shopModel:FindFirstChild("Counter")
	if not root or not counter then return end

	local dist = (root.Position - counter.Position).Magnitude
	if dist <= 13 and not wasNearGardener then
		wasNearGardener = true
		local opening = player.PlayerGui:FindFirstChild("PackOpening")
		if _G.OpenShopWindow and not (opening and opening.Enabled) then			_G.OpenShopWindow()
		end
	elseif dist > 17 and wasNearGardener then
		wasNearGardener = false
		if _G.CloseShopWindow then
			_G.CloseShopWindow()
		end
	end
end)

hud.Enabled = true
shopWin:GetPropertyChangedSignal("Visible"):Connect(function()
	if shopWin.Visible then
		guideGui.Enabled = false
		settingsGui.Enabled = false
	end
end)
print("HUDClient loaded with Classic Cartoon Plant UI!")
