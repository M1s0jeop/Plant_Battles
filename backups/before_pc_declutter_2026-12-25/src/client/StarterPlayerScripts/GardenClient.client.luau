-- GardenClient v6: Walk-to-Gate Claiming (no opening picker modal),
-- Crafted Claimed Fence & Gate Visuals (lanterns, wood trim, planters, vines, pergola bunting),
-- Live 3D Gate Signs & Beacons, Custom [E]/Click Gate Prompt, Seed Vault & Placement Bounds.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Keys = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- phone or not, and how big its screen is
local function press() return Keys.touch() and "tap its sign" or "press [E]" end
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local camera = workspace.CurrentCamera
local Prog = require(RS:WaitForChild("PlantProgression"))
local UI = require(RS:WaitForChild("PlantUIKit"))
local P = UI.Palette

local Remotes = RS:WaitForChild("GardenRemotes")
local PlantSeed = Remotes:WaitForChild("PlantSeed")
local WaterPlant = Remotes:WaitForChild("WaterPlant")
local GardenSync = Remotes:WaitForChild("GardenSync")
local RequestGarden = Remotes:WaitForChild("RequestGarden")
local ClaimGarden = Remotes:WaitForChild("ClaimGarden")

local NUM_GARDENS = 6

local state = {
	seeds = {},
	plants = {},
	garden = nil,
	bounds = nil,
	unlocked = {},
	claimedGardens = {},
	claimedOwners = {},
}
local pg = player:WaitForChild("PlayerGui")

-- Local client-only FX container for glowing gate rings, beacons, crafted fence trim, and placement boundaries
local fxFolder = workspace:FindFirstChild("_GardenSelectionFX")
if fxFolder then fxFolder:Destroy() end
fxFolder = Instance.new("Folder")
fxFolder.Name = "_GardenSelectionFX"
fxFolder.Parent = workspace

local pulseRings = {}          -- { part = BasePart, baseTrans = number, isMine = boolean }
local pulseBeacons = {}        -- { part = BasePart, baseTrans = number }
local signGuis = {}            -- [gardenIndex] = BillboardGui
local savedFenceOriginals = {} -- [BasePart] = { color, material, topSurface }
local activePromptGui = nil
local activePromptObj = nil
local activePromptHighlights = {}
local activeHoldTween = nil
local boundaryStrips = {}

local function getGardensFolder()
	local map = workspace:FindFirstChild("Map")
	return map and map:FindFirstChild("Gardens")
end

local function getGateCoords(i)
	local gardens = getGardensFolder()
	local plot = gardens and gardens:FindFirstChild("Garden_" .. i)
	if not plot then return nil end
	local bed = plot:FindFirstChild("SoilBed")
	local signAnchor = plot:FindFirstChild("SignAnchor")
	local claimAnchor = plot:FindFirstChild("ClaimAnchor")
	local topY = bed and (bed.Position.Y + bed.Size.Y * 0.5) or 3.5
	local gateZ = (signAnchor and signAnchor.Position.Z) or (bed and bed.Position.Z) or 212
	local isWest = bed and (bed.Position.X < 0) or (i <= 3)
	local claimX = (claimAnchor and claimAnchor.Position.X) or (isWest and -54.2 or 54.2)
	local signX = (signAnchor and signAnchor.Position.X) or (isWest and -57.6 or 57.6)
	return {
		plot = plot,
		bed = bed,
		signAnchor = signAnchor,
		claimAnchor = claimAnchor,
		topY = topY,
		gateZ = gateZ,
		claimPos = Vector3.new(claimX, topY, gateZ),
		signPos = Vector3.new(signX, topY + 10.8, gateZ),
		isWest = isWest,
	}
end

local function countTotalSeeds()
	local total = 0
	for _, c in pairs(state.seeds or {}) do
		total += (c or 0)
	end
	return total
end

-- ============ Add Seeds button into HUD Sidebar ============
local hud = pg:WaitForChild("NatureHUD")
local sidebar
do
	local t0 = tick()
	repeat
		for _, d in ipairs(hud:GetDescendants()) do if d.Name == "Sidebar" then sidebar = d break end end
		if not sidebar then task.wait(0.2) end
	until sidebar or tick() - t0 > 8
end

local seedsBtn
if sidebar then
	seedsBtn = sidebar:FindFirstChild("SeedsBtn") or sidebar:WaitForChild("SeedsBtn", 1.5)
	if not seedsBtn then
		seedsBtn = Instance.new("ImageButton")
		seedsBtn.Name = "SeedsBtn"
		seedsBtn.Parent = sidebar
		UI.styleSidebarTile(seedsBtn, UI.Icons.seeds, "SEEDS", P.EmeraldFace, P.EmeraldLip, 1)
	end
end

-- ============ Forward declarations ============
local showInfoToast
local updateClaimUI

-- ============ Seed Vault Modal (Overhanging Header + Forest Slate Body) ============
local oldSeedsGui = pg:FindFirstChild("SeedsInventoryGui")
if oldSeedsGui then oldSeedsGui:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "SeedsInventoryGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 60
gui.Parent = pg

local dim = Instance.new("Frame")
dim.Size = UDim2.new(1, 0, 1, 0)
dim.BackgroundColor3 = Color3.fromRGB(10, 16, 13)
dim.BackgroundTransparency = 0.45
dim.Visible = false
dim.Parent = gui

local modal = UI.makeModalWindow(dim, {
	name = "SeedVaultModal",
	title = "SEED VAULT",
	headerIcon = UI.Icons.seeds,
	width = 612,
	height = 442,
	position = UDim2.new(0.5, 0, 0.41, 0),
	headerFaceColor = P.TealFace,
	headerLipColor = P.TealLip,
	theme = "forest",
	maxScaleHeightMargin = 160,
	zIndex = 60,
})

local bz = modal.body.ZIndex + 2

local sub = Instance.new("TextLabel", modal.body)
sub.Size = UDim2.new(1, -36, 0, 20)
sub.Position = UDim2.new(0, 18, 0, 46)
sub.BackgroundTransparency = 1
sub.Text = (Keys.touch() and "Tap" or "Click") .. " a seed packet below, then plant it inside your garden!"
sub.TextXAlignment = Enum.TextXAlignment.Left
sub.TextSize = 13
sub.Font = UI.FontBody
sub.TextColor3 = P.MutedText
sub.ZIndex = bz

local vaultClaimNotice = Instance.new("Frame", modal.body)
vaultClaimNotice.Name = "ClaimGardenNotice"
vaultClaimNotice.Size = UDim2.new(1, -28, 0, 42)
vaultClaimNotice.Position = UDim2.new(0, 14, 0, 68)
vaultClaimNotice.BackgroundColor3 = P.GoldLip
vaultClaimNotice.BorderSizePixel = 0
vaultClaimNotice.Visible = false
vaultClaimNotice.ZIndex = bz + 4
UI.addCorner(vaultClaimNotice, 11)
UI.addStroke(vaultClaimNotice, 2.5, P.Ink)

local vcnFace = Instance.new("Frame", vaultClaimNotice)
vcnFace.Size = UDim2.new(1, 0, 1, -4)
vcnFace.BackgroundColor3 = P.White
vcnFace.BorderSizePixel = 0
vcnFace.ZIndex = bz + 5
UI.addCorner(vcnFace, 11)
UI.addVerticalGradient(vcnFace, UI.lighten(P.GoldFace, 0.14), P.GoldFace)

local vcnLbl = Instance.new("TextLabel", vcnFace)
vcnLbl.Size = UDim2.new(1, -24, 1, 0)
vcnLbl.Position = UDim2.new(0, 12, 0, 0)
vcnLbl.BackgroundTransparency = 1
vcnLbl.Text = "Walk to any glowing garden gate & " .. press() .. " to claim a plot first!"
vcnLbl.TextXAlignment = Enum.TextXAlignment.Center
vcnLbl.Font = UI.FontDisplay
vcnLbl.TextSize = 14
vcnLbl.TextColor3 = P.DarkInkText
vcnLbl.ZIndex = bz + 6

local gridTray = Instance.new("Frame", modal.body)
gridTray.Name = "GridTray"
gridTray.Size = UDim2.new(1, -28, 1, -84)
gridTray.Position = UDim2.new(0, 14, 0, 70)
gridTray.BackgroundColor3 = P.ForestWell
gridTray.BorderSizePixel = 0
gridTray.ZIndex = bz
UI.addCorner(gridTray, 14)
UI.addStroke(gridTray, 2.8, P.Ink)

local grid = Instance.new("ScrollingFrame", gridTray)
grid.Size = UDim2.new(1, -10, 1, -10)
grid.Position = UDim2.new(0, 5, 0, 5)
grid.BackgroundTransparency = 1
grid.BorderSizePixel = 0
grid.ScrollBarThickness = 6
grid.ScrollBarImageColor3 = P.EmeraldFace
grid.CanvasSize = UDim2.new(0, 0, 0, 0)
grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
grid.ZIndex = bz + 1

local gp = Instance.new("UIPadding", grid)
gp.PaddingTop = UDim.new(0, 8)
gp.PaddingBottom = UDim.new(0, 8)

local gl = Instance.new("UIGridLayout", grid)
gl.CellSize = UDim2.new(0, 174, 0, 184)
gl.CellPadding = UDim2.new(0, 12, 0, 12)
gl.HorizontalAlignment = Enum.HorizontalAlignment.Center
gl.SortOrder = Enum.SortOrder.LayoutOrder

local emptyState = Instance.new("Frame", gridTray)
emptyState.Name = "EmptySeedsState"
emptyState.Size = UDim2.new(1, -40, 1, -24)
emptyState.Position = UDim2.new(0, 20, 0, 12)
emptyState.BackgroundTransparency = 1
emptyState.Visible = false
emptyState.ZIndex = bz + 2

UI.makeIcon(emptyState, UI.Icons.seeds, UDim2.new(0, 56, 0, 56), UDim2.new(0.5, 0, 0.5, -44), Vector2.new(0.5, 0.5), bz + 2)

local emptySeedsLbl = Instance.new("TextLabel", emptyState)
emptySeedsLbl.Size = UDim2.new(1, 0, 0, 72)
emptySeedsLbl.AnchorPoint = Vector2.new(0.5, 0)
emptySeedsLbl.Position = UDim2.new(0.5, 0, 0.5, -4)
emptySeedsLbl.BackgroundTransparency = 1
emptySeedsLbl.Text = "No seeds yet!\nVisit Barnaby's Seed Shop to buy Seed Packs."
emptySeedsLbl.TextWrapped = true
emptySeedsLbl.TextSize = 18
emptySeedsLbl.Font = UI.FontDisplay
emptySeedsLbl.TextColor3 = P.CreamText
emptySeedsLbl.ZIndex = bz + 2
UI.addTextStroke(emptySeedsLbl, 2, P.Ink)

-- packs that wait to be opened, above the seeds
local packShelf = Instance.new("Frame", modal.body)
packShelf.Name = "PackShelf"
packShelf.Size = UDim2.new(1, -28, 0, 56)
packShelf.BackgroundTransparency = 1
packShelf.ZIndex = bz
local setPanel -- further down
local packButtons = {}
for i, rarity in ipairs(Prog.PACK_ORDER) do
	local look = ({ Common = { P.EmeraldFace, P.EmeraldLip }, Rare = { P.SkyFace, P.SkyLip }, Legendary = { P.GoldFace, P.GoldLip } })[rarity]
	local b = UI.makeButton({
		name = rarity .. "Pack", parent = packShelf, size = UDim2.new(1 / 3, -8, 0, 52), position = UDim2.new((i - 0.5) / 3, 0, 0, 0), anchorPoint = Vector2.new(0.5, 0), text = "", textSize = 18, maxTextSize = 18,
		iconImage = UI.Icons["pack_" .. rarity:lower()], iconSize = 38, faceColor = look[1], lipColor = look[2], zIndex = bz + 2,
	})
	packButtons[rarity] = b
	b.root.MouseButton1Click:Connect(function()
		if not _G.OpenPackScene then return end
		if _G.OpenPackScene(rarity, function() setPanel(true) end) then dim.Visible = false end
	end)
end
local function showPacks() -- returns whether there are any
	local any = false
	for rarity, b in pairs(packButtons) do
		local n = player:GetAttribute("Pack" .. rarity) or 0
		any = any or n > 0
		b.root.Visible = n > 0
		b:setText("OPEN  x" .. n)
	end
	packShelf.Visible = any
	return any
end

-- Remove any stale opening picker modal (players now walk directly to a glowing gate & press [E])
local oldPickerGui = pg:FindFirstChild("GardenPickerGui")
if oldPickerGui then oldPickerGui:Destroy() end

-- ============ Banner & Toast Helpers ============
local function makeCartoonBanner(screenGui, text, opts)
	opts = opts or {}
	local shell = Instance.new("Frame", screenGui)
	shell.Name = "BannerShell"
	shell.AnchorPoint = Vector2.new(0.5, 0)
	shell.Position = UDim2.new(0.5, 0, 0, opts.topY or 20)
	shell.Size = UDim2.new(0, opts.width or 580, 0, opts.height or 48)
	shell.BackgroundColor3 = opts.lipColor or P.EmeraldLip
	shell.BorderSizePixel = 0
	shell.ZIndex = 10
	if Keys.touch() then -- below the row of bars
		local k = Keys.screen()
		Instance.new("UIScale", shell).Scale = 0.62 * k
		local wide = game:GetService("TextService"):GetTextSize(text, 16, UI.FontDisplay, Vector2.new(2000, 40)).X
		shell.Size = UDim2.fromOffset(math.clamp(wide + 100, 290, 460), 38) -- only as big as its words
		shell.Position = UDim2.new(0.5, 33 * k, 0, 62 * k)
	end
	UI.addCorner(shell, 14)
	UI.addStroke(shell, 3, P.Ink)

	local face = Instance.new("Frame", shell)
	face.Size = UDim2.new(1, 0, 1, -5)
	face.BackgroundColor3 = P.White
	face.BorderSizePixel = 0
	face.ZIndex = 11
	UI.addCorner(face, 14)
	UI.addVerticalGradient(face, opts.topColor or P.ForestBodyTop, opts.botColor or P.ForestBodyBot)
	UI.addGloss(face, 0.38, 0.78, 14)
	UI.addLeafSprig(face, UDim2.new(0, 24, 0.5, 0), Vector2.new(0.5, 0.5), 0.9, false, 13)

	local rightPad = opts.hasButton and 152 or 16
	local h = Instance.new("TextLabel", face)
	h.Name = "HintLabel"
	h.Size = UDim2.new(1, -(48 + rightPad), 1, 0)
	h.Position = UDim2.new(0, 44, 0, 0)
	h.BackgroundTransparency = 1
	h.Text = text
	h.TextScaled = true
	h.Font = UI.FontDisplay
	h.TextColor3 = opts.textColor or P.White
	h.ZIndex = 13
	UI.addTextStroke(h, 2, P.Ink)
	local hc = Instance.new("UITextSizeConstraint", h)
	hc.MaxTextSize = 16
	hc.MinTextSize = 10

	return h, face, shell
end

-- Toast notification (celebratory claim feedback!)
local toastToken = 0
local toastGui = pg:FindFirstChild("GardenClaimToastGui")
if toastGui then toastGui:Destroy() end
toastGui = Instance.new("ScreenGui")
toastGui.Name = "GardenClaimToastGui"
toastGui.IgnoreGuiInset = true
toastGui.ResetOnSpawn = false
toastGui.DisplayOrder = 70
toastGui.Enabled = false
toastGui.Parent = pg

local function toastSpot()
	local pip = player:GetAttribute("PipStep") ~= nil
	if Keys.touch() then return UDim2.new(0.5, 33 * Keys.screen(), 0, (pip and 138 or 62) * Keys.screen()) end
	return UDim2.new(0.5, 0, 0, pip and 116 or 22)
end
local function showClaimToast(gardenIdx)
	toastToken += 1
	local myToken = toastToken
	for _, ch in ipairs(toastGui:GetChildren()) do ch:Destroy() end

	local totalSeeds = countTotalSeeds()
	local msg = (totalSeeds > 0)
		and string.format("★ GARDEN #%d CLAIMED! Open SEEDS to plant! ★", gardenIdx)
		or string.format("★ GARDEN #%d CLAIMED! Visit SHOP to buy Seed Packs! ★", gardenIdx)

	local _, _, shell = makeCartoonBanner(toastGui, msg, {
		width = 600,
		height = 52,
		topY = 22,
		lipColor = P.GoldLip,
		topColor = UI.lighten(P.GoldFace, 0.18),
		botColor = P.GoldFace,
		textColor = P.White,
	})
	toastGui.Enabled = true
	if Keys.touch() and _G.PhoneSay then -- short, where everything is said on a phone
		shell.Visible, toastGui.Enabled = false, false
		_G.PhoneSay(totalSeeds > 0 and "Garden claimed! Open SEEDS" or "Garden claimed! Visit the SHOP", P.GoldLip, 2.8)
	end

	shell.Position = UDim2.new(0.5, 0, 0, -64)
	TweenService:Create(shell, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = toastSpot(), -- below Pip's bubble
	}):Play()

	-- Expanding emerald/gold burst ring at claimed gate
	local coords = getGateCoords(gardenIdx)
	if coords then
		local burst = Instance.new("Part")
		burst.Name = "ClaimBurstRing"
		burst.Shape = Enum.PartType.Cylinder
		burst.Size = Vector3.new(0.24, 3.0, 3.0)
		burst.Color = P.GoldFace
		burst.Material = Enum.Material.Neon
		burst.Transparency = 0.15
		burst.Anchored = true
		burst.CanCollide = false
		burst.CanQuery = false
		burst.CanTouch = false
		burst.CastShadow = false
		burst.CFrame = CFrame.new(coords.claimPos + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90))
		burst.Parent = fxFolder
		TweenService:Create(burst, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.24, 15.0, 15.0),
			Transparency = 1,
		}):Play()
		Debris:AddItem(burst, 0.72)
	end

	task.delay(4.0, function()
		if toastToken ~= myToken then return end
		local tw = TweenService:Create(shell, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, 0, 0, -64),
		})
		tw:Play()
		tw.Completed:Connect(function()
			if toastToken == myToken then toastGui.Enabled = false end
		end)
	end)
end

showInfoToast = function(msg)
	if Keys.touch() and _G.PhoneSay then _G.PhoneSay("Claim a garden first!", P.GoldLip, 2.4) return end
	toastToken += 1
	local myToken = toastToken
	for _, ch in ipairs(toastGui:GetChildren()) do ch:Destroy() end

	local _, _, shell = makeCartoonBanner(toastGui, msg, {
		width = 560,
		height = 48,
		topY = 22,
		lipColor = P.GoldLip,
		topColor = UI.lighten(P.GoldFace, 0.16),
		botColor = P.GoldFace,
		textColor = P.White,
	})
	toastGui.Enabled = true

	shell.Position = UDim2.new(0.5, 0, 0, -64)
	TweenService:Create(shell, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = toastSpot(), -- below Pip's bubble
	}):Play()

	task.delay(3.0, function()
		if toastToken ~= myToken then return end
		local tw = TweenService:Create(shell, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, 0, 0, -64),
		})
		tw:Play()
		tw.Completed:Connect(function()
			if toastToken == myToken then toastGui.Enabled = false end
		end)
	end)
end

-- ============ 3D World Gate Signs, Beacons & Crafted Claimed Fence Visuals ============
local function restoreFenceOriginal(part)
	local orig = savedFenceOriginals[part]
	if orig and part and part.Parent then
		part.Color = orig.color
		part.Material = orig.material
		part.TopSurface = orig.topSurface
	end
end

local function applyFenceStyle(part, color, material)
	if not savedFenceOriginals[part] then
		savedFenceOriginals[part] = {
			color = part.Color,
			material = part.Material,
			topSurface = part.TopSurface,
		}
	end
	part.Color = color
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
end

local function addTrimPart(parent, cf, size, color, opts)
	opts = opts or {}
	local p = Instance.new(opts.wedge and "WedgePart" or "Part")
	p.Name = opts.name or "FenceTrim"
	p.Size = size
	p.Color = color
	p.Material = opts.material or (opts.studs and Enum.Material.Plastic or Enum.Material.SmoothPlastic)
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
	p.CFrame = cf
	p.Parent = parent
	return p
end

local function addLantern(parent, basePos, scale, isMine, withLight)
	local s = scale or 1.0
	local ironCol = Color3.fromRGB(52, 54, 58)
	local glowCol = isMine and Color3.fromRGB(255, 224, 118) or Color3.fromRGB(238, 226, 198)
	local roofCol = isMine and Color3.fromRGB(46, 132, 66) or Color3.fromRGB(72, 56, 46)

	addTrimPart(parent, CFrame.new(basePos + Vector3.new(0, 0.10 * s, 0)), Vector3.new(1.10 * s, 0.20 * s, 1.10 * s), ironCol, {
		name = "LanternBase",
	})
	local core = addTrimPart(parent, CFrame.new(basePos + Vector3.new(0, 0.68 * s, 0)), Vector3.new(0.76 * s, 0.96 * s, 0.76 * s), glowCol, {
		name = "LanternCore", material = Enum.Material.Neon,
	})
	addTrimPart(parent, CFrame.new(basePos + Vector3.new(0, 1.26 * s, 0)), Vector3.new(1.36 * s, 0.24 * s, 1.36 * s), roofCol, {
		name = "LanternRoof", castShadow = true,
	})
	addTrimPart(parent, CFrame.new(basePos + Vector3.new(0, 1.48 * s, 0)), Vector3.new(0.74 * s, 0.22 * s, 0.74 * s), ironCol, {
		name = "LanternPeak",
	})
	if withLight and isMine then
		local pl = Instance.new("PointLight")
		pl.Name = "LanternLight"
		pl.Color = Color3.fromRGB(255, 214, 128)
		pl.Brightness = (s > 1.1) and 1.15 or 0.75
		pl.Range = (s > 1.1) and 16 or 12
		pl.Shadows = false
		pl.Parent = core
	end
end

local function addFlowerPlanter(parent, centerPos, isWest)
	local woodCol = Color3.fromRGB(132, 80, 44)
	local trimCol = Color3.fromRGB(88, 52, 28)
	local soilCol = Color3.fromRGB(98, 64, 38)
	local yaw = isWest and 0 or math.pi
	local base = CFrame.new(centerPos) * CFrame.Angles(0, yaw, 0)

	-- Crafted cedar planter box + bottom base trim
	addTrimPart(parent, base * CFrame.new(0, 0.52, 0), Vector3.new(1.55, 1.04, 4.20), woodCol, {
		name = "PlanterBox", material = Enum.Material.WoodPlanks, castShadow = true,
	})
	addTrimPart(parent, base * CFrame.new(0, 1.04, 0), Vector3.new(1.74, 0.20, 4.38), trimCol, {
		name = "PlanterRim", material = Enum.Material.WoodPlanks,
	})
	addTrimPart(parent, base * CFrame.new(0, 1.10, 0), Vector3.new(1.30, 0.22, 3.84), soilCol, {
		name = "PlanterSoil", studs = true,
	})
	-- 3 low-poly foliage tufts + bright garden blooms matching Grow-a-Garden plants
	local bloomColors = {
		Color3.fromRGB(255, 210, 42),
		Color3.fromRGB(246, 94, 118),
		Color3.fromRGB(255, 152, 68),
	}
	for i, dz in ipairs({ -1.25, 0, 1.25 }) do
		addTrimPart(parent, base * CFrame.new(0, 1.44, dz) * CFrame.Angles(math.rad(6), math.rad(i * 28), 0), Vector3.new(0.92, 0.54, 0.92), (i == 2) and Color3.fromRGB(64, 168, 48) or Color3.fromRGB(92, 194, 56), {
			name = "PlanterLeaf_" .. i,
		})
		addTrimPart(parent, base * CFrame.new(0, 1.84, dz) * CFrame.Angles(0, math.rad(i * 35), 0), Vector3.new(0.52, 0.34, 0.52), bloomColors[i], {
			name = "PlanterBloom_" .. i,
		})
		addTrimPart(parent, base * CFrame.new(0, 2.04, dz), Vector3.new(0.24, 0.16, 0.24), Color3.fromRGB(255, 240, 146), {
			name = "PlanterCenter_" .. i,
		})
	end
end

local function addRailVineCluster(parent, pos, yawDeg, bloomCol)
	local base = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	addTrimPart(parent, base * CFrame.new(0, 0.14, 0) * CFrame.Angles(0, math.rad(12), math.rad(-10)), Vector3.new(1.55, 0.32, 0.96), Color3.fromRGB(58, 156, 44), {
		name = "RailVineMain",
	})
	addTrimPart(parent, base * CFrame.new(0.58, -0.14, 0.32) * CFrame.Angles(math.rad(18), math.rad(-15), math.rad(16)), Vector3.new(0.98, 0.28, 0.68), Color3.fromRGB(98, 196, 56), {
		name = "RailVineDrapeA",
	})
	addTrimPart(parent, base * CFrame.new(-0.56, -0.18, -0.28) * CFrame.Angles(math.rad(-16), math.rad(20), math.rad(-18)), Vector3.new(0.88, 0.26, 0.64), Color3.fromRGB(76, 174, 48), {
		name = "RailVineDrapeB",
	})
	if bloomCol then
		addTrimPart(parent, base * CFrame.new(0.18, 0.38, 0.20) * CFrame.Angles(0, math.rad(45), 0), Vector3.new(0.42, 0.24, 0.42), bloomCol, {
			name = "RailVineBloom",
		})
		addTrimPart(parent, base * CFrame.new(0.18, 0.52, 0.20), Vector3.new(0.18, 0.14, 0.18), Color3.fromRGB(255, 232, 92), {
			name = "RailVineBud",
		})
	end
end

local function decorateClaimedGarden(plot, gardenIdx, isMine, c)
	local container = Instance.new("Folder")
	container.Name = "ClaimedDecor_" .. gardenIdx
	container.Parent = fxFolder

	-- 1) Rich wood makeover on existing fence posts, rails & gateposts
	local postCol = isMine and Color3.fromRGB(142, 86, 46) or Color3.fromRGB(92, 68, 54)
	local railCol = isMine and Color3.fromRGB(168, 108, 58) or Color3.fromRGB(118, 88, 66)
	local capCol = isMine and Color3.fromRGB(88, 52, 28) or Color3.fromRGB(64, 48, 38)
	local goldCol = Color3.fromRGB(244, 198, 62)

	local fencePosts, gatePosts = {}, {}
	local minX, maxX, minZ, maxZ = 1e9, -1e9, 1e9, -1e9
	for _, ch in ipairs(plot:GetChildren()) do
		if ch:IsA("BasePart") then
			if ch.Name == "FencePost" then
				applyFenceStyle(ch, postCol, Enum.Material.WoodPlanks)
				table.insert(fencePosts, ch)
				minX = math.min(minX, ch.Position.X); maxX = math.max(maxX, ch.Position.X)
				minZ = math.min(minZ, ch.Position.Z); maxZ = math.max(maxZ, ch.Position.Z)
			elseif ch.Name == "FenceRail" then
				applyFenceStyle(ch, railCol, Enum.Material.WoodPlanks)
			elseif ch.Name == "GatePost" then
				applyFenceStyle(ch, postCol, Enum.Material.WoodPlanks)
				table.insert(gatePosts, ch)
			end
		end
	end

	-- 2) Beveled timber post caps, corner lanterns & alternating gold/emerald finials
	local cornerIdx = 0
	for i, p in ipairs(fencePosts) do
		local topY = p.Position.Y + p.Size.Y * 0.5
		local capPos = Vector3.new(p.Position.X, topY + 0.14, p.Position.Z)
		addTrimPart(container, CFrame.new(capPos), Vector3.new(1.98, 0.30, 1.98), capCol, {
			name = "PostCap", material = Enum.Material.WoodPlanks, castShadow = true,
		})
		local isCorner = (math.abs(p.Position.X - minX) < 1.0 or math.abs(p.Position.X - maxX) < 1.0)
			and (math.abs(p.Position.Z - minZ) < 1.0 or math.abs(p.Position.Z - maxZ) < 1.0)
		if isCorner then
			cornerIdx += 1
			addLantern(container, Vector3.new(p.Position.X, topY + 0.28, p.Position.Z), 0.96, isMine, cornerIdx <= 2)
		elseif isMine and (i % 2 == 0) then
			addTrimPart(container, CFrame.new(p.Position.X, topY + 0.42, p.Position.Z), Vector3.new(0.76, 0.28, 0.76), goldCol, {
				name = "PostFinial",
			})
		end
	end

	-- 3) Hero gatepost collar trim & lanterns
	for _, gp in ipairs(gatePosts) do
		local topY = gp.Position.Y + gp.Size.Y * 0.5
		addTrimPart(container, CFrame.new(gp.Position.X, topY + 0.16, gp.Position.Z), Vector3.new(2.42, 0.34, 2.42), capCol, {
			name = "GateCap", material = Enum.Material.WoodPlanks, castShadow = true,
		})
		addTrimPart(container, CFrame.new(gp.Position.X, topY - 0.10, gp.Position.Z), Vector3.new(2.18, 0.18, 2.18), isMine and goldCol or Color3.fromRGB(118, 108, 96), {
			name = "GateGoldBand",
		})
		addLantern(container, Vector3.new(gp.Position.X, topY + 0.32, gp.Position.Z), 1.24, isMine, true)
	end

	if not isMine then
		return
	end

	-- 4) Flanking front cedar flower planter boxes on the avenue side of the fence
	local frontX = c.isWest and (maxX + 1.45) or (minX - 1.45)
	addFlowerPlanter(container, Vector3.new(frontX, c.topY, c.gateZ - 7.1), c.isWest)
	addFlowerPlanter(container, Vector3.new(frontX, c.topY, c.gateZ + 7.1), c.isWest)

	-- 5) Creeping botanical vines & blossoms along the top fence rails
	local railTopY = 6.32
	local midX = (minX + maxX) * 0.5
	local backX = c.isWest and minX or maxX
	local vineSpots = {
		{ Vector3.new(c.isWest and maxX or minX, railTopY, c.gateZ - 14.5), 90, Color3.fromRGB(255, 198, 62) },
		{ Vector3.new(c.isWest and maxX or minX, railTopY, c.gateZ + 14.5), 90, Color3.fromRGB(250, 126, 162) },
		{ Vector3.new(midX - 9.0, railTopY, minZ), 0, Color3.fromRGB(255, 224, 86) },
		{ Vector3.new(midX + 9.0, railTopY, minZ), 0, Color3.fromRGB(255, 148, 178) },
		{ Vector3.new(midX - 9.0, railTopY, maxZ), 180, Color3.fromRGB(255, 176, 82) },
		{ Vector3.new(midX + 9.0, railTopY, maxZ), 180, Color3.fromRGB(255, 224, 86) },
		{ Vector3.new(backX, railTopY, c.gateZ - 11.0), 90, Color3.fromRGB(248, 118, 152) },
		{ Vector3.new(backX, railTopY, c.gateZ + 11.0), 90, Color3.fromRGB(255, 218, 68) },
	}
	for _, vs in ipairs(vineSpots) do
		addRailVineCluster(container, vs[1], vs[2], vs[3])
	end

	-- 6) Crafted pergola entrance bunting, corner vine swags & warm firefly shimmer
	local pergX = c.isWest and -57.2 or 57.2
	local cord = addTrimPart(container, CFrame.new(pergX, 10.68, c.gateZ), Vector3.new(0.16, 0.16, 10.2), capCol, {
		name = "BuntingCord",
	})
	for idx, dz in ipairs({ -3.8, -1.9, 0, 1.9, 3.8 }) do
		local flagCol = (idx % 2 == 1) and P.EmeraldFace or goldCol
		addTrimPart(container, CFrame.new(pergX, 10.14, c.gateZ + dz), Vector3.new(0.14, 0.92, 1.18), flagCol, {
			name = "BuntingFlag_" .. idx,
		})
		addTrimPart(container, CFrame.new(pergX, 9.52, c.gateZ + dz), Vector3.new(0.14, 0.36, 0.66), flagCol, {
			name = "BuntingTip_" .. idx,
		})
	end
	for _, sgn in ipairs({ -1, 1 }) do
		addRailVineCluster(container, Vector3.new(pergX, 9.6, c.gateZ + sgn * 5.2), 90, Color3.fromRGB(255, 218, 72))
	end

	local fireflies = Instance.new("ParticleEmitter")
	fireflies.Name = "ClaimedGateFireflies"
	fireflies.Rate = 3
	fireflies.Lifetime = NumberRange.new(1.5, 2.4)
	fireflies.Speed = NumberRange.new(0.4, 1.1)
	fireflies.SpreadAngle = Vector2.new(180, 180)
	fireflies.LightEmission = 0.85
	fireflies.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.16),
		NumberSequenceKeypoint.new(0.5, 0.26),
		NumberSequenceKeypoint.new(1, 0),
	})
	fireflies.Color = ColorSequence.new(Color3.fromRGB(255, 232, 110), P.EmeraldFace)
	fireflies.Parent = cord

	-- 7) Subtle stone-and-timber welcome threshold inlay (replaces harsh solid-yellow neon pancake!)
	local threshX = c.isWest and -56.2 or 56.2
	addTrimPart(container, CFrame.new(threshX, c.topY + 0.04, c.gateZ), Vector3.new(3.4, 0.14, 7.6), capCol, {
		name = "WelcomeThresholdFrame", material = Enum.Material.WoodPlanks,
	})
	addTrimPart(container, CFrame.new(threshX, c.topY + 0.08, c.gateZ), Vector3.new(2.7, 0.12, 6.8), Color3.fromRGB(184, 174, 152), {
		name = "WelcomeThresholdStone", material = Enum.Material.Cobblestone,
	})
	for _, sgn in ipairs({ -1, 1 }) do
		addTrimPart(container, CFrame.new(threshX, c.topY + 0.12, c.gateZ + sgn * 3.1), Vector3.new(0.42, 0.12, 0.42), goldCol, {
			name = "ThresholdStud",
		})
	end
end

local function clearSelectionFX()
	for _, ch in ipairs(fxFolder:GetChildren()) do
		if ch.Name ~= "ClaimBurstRing" and ch.Name ~= "PlacementBoundStrip" then
			ch:Destroy()
		end
	end
	for _, sg in pairs(signGuis) do
		if sg and sg.Parent then sg:Destroy() end
	end
	signGuis = {}
	pulseRings = {}
	pulseBeacons = {}
end

local function makeGateSignGui(anchorPart, gardenIdx, ownerInfo, isTaken, isMine)
	local bb = Instance.new("BillboardGui")
	bb.Name = "GardenSign_" .. gardenIdx
	bb.Adornee = anchorPart
	bb.Size = UDim2.new(9.2, 0, 3.0, 0)
	bb.StudsOffset = Vector3.new(0, 0.5, 0)
	bb.MaxDistance = 120
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	bb.Parent = pg

	local haveGarden = state.garden ~= nil
	local lipCol, topCol, botCol, pillCol, pillTxt, topTxt
	if isMine then
		lipCol = P.GoldLip
		topCol = UI.lighten(P.GoldFace, 0.16)
		botCol = P.GoldFace
		pillCol = P.EmeraldFace
		pillTxt = "GARDEN #" .. gardenIdx
		topTxt = "★ YOUR GARDEN ★"
	elseif isTaken then
		lipCol = P.Ink
		topCol = Color3.fromRGB(66, 72, 74)
		botCol = Color3.fromRGB(40, 44, 46)
		pillCol = P.CrimsonFace
		pillTxt = tostring(ownerInfo and ownerInfo.name or "Taken")
		topTxt = "GARDEN #" .. gardenIdx
	elseif not haveGarden then
		lipCol = P.EmeraldLip
		topCol = UI.lighten(P.EmeraldFace, 0.16)
		botCol = P.EmeraldFace
		pillCol = P.ForestWell
		pillTxt = "★ OPEN PLOT ★"
		topTxt = "GARDEN #" .. gardenIdx
	else
		lipCol = P.ForestWell
		topCol = P.ForestBodyTop
		botCol = P.ForestBodyBot
		pillCol = P.SlateLip
		pillTxt = "AVAILABLE"
		topTxt = "GARDEN #" .. gardenIdx
	end

	local shell = Instance.new("Frame", bb)
	shell.Size = UDim2.new(1, 0, 1, 0)
	shell.BackgroundColor3 = lipCol
	shell.BorderSizePixel = 0
	shell.ZIndex = 1
	local shellCorner = Instance.new("UICorner", shell)
	shellCorner.CornerRadius = UDim.new(0.24, 0)
	UI.addStroke(shell, 2.6, P.Ink)

	local face = Instance.new("Frame", shell)
	face.Size = UDim2.new(1, 0, 0.90, 0)
	face.BackgroundColor3 = P.White
	face.BorderSizePixel = 0
	face.ZIndex = 2
	local faceCorner = Instance.new("UICorner", face)
	faceCorner.CornerRadius = UDim.new(0.24, 0)
	UI.addVerticalGradient(face, topCol, botCol)
	UI.addGloss(face, 0.36, 0.72, 10)

	local title = Instance.new("TextLabel", face)
	title.Size = UDim2.new(0.92, 0, 0.48, 0)
	title.Position = UDim2.new(0.04, 0, 0.04, 0)
	title.BackgroundTransparency = 1
	title.Text = topTxt
	title.TextScaled = true
	title.Font = UI.FontDisplay
	title.TextColor3 = P.White
	title.ZIndex = 5
	UI.addTextStroke(title, 1.8, P.Ink)

	local pill = Instance.new("TextLabel", face)
	pill.Size = UDim2.new(0.82, 0, 0.36, 0)
	pill.AnchorPoint = Vector2.new(0.5, 1)
	pill.Position = UDim2.new(0.5, 0, 0.92, 0)
	pill.BackgroundColor3 = pillCol
	pill.BorderSizePixel = 0
	pill.Text = pillTxt
	pill.TextScaled = true
	pill.TextTruncate = Enum.TextTruncate.AtEnd
	pill.Font = UI.FontDisplay
	pill.TextColor3 = P.White
	pill.ZIndex = 5
	local pillCorner = Instance.new("UICorner", pill)
	pillCorner.CornerRadius = UDim.new(0.32, 0)
	local pillPad = Instance.new("UIPadding", pill)
	pillPad.PaddingLeft = UDim.new(0.06, 0)
	pillPad.PaddingRight = UDim.new(0.06, 0)
	UI.addStroke(pill, 1.6, P.Ink)
	UI.addTextStroke(pill, 1.4, P.Ink)

	return bb
end

local function refreshWorldGateVisuals()
	clearSelectionFX()
	local haveGarden = state.garden ~= nil

	for i = 1, NUM_GARDENS do
		local c = getGateCoords(i)
		if c then
			local ownerInfo = state.claimedOwners and state.claimedOwners[i]
			local isTaken = (state.claimedGardens and state.claimedGardens[i] == true) or (ownerInfo ~= nil)
			local isMine = (state.garden == i) or (ownerInfo and ownerInfo.userId == player.UserId)

			if c.signAnchor then
				signGuis[i] = makeGateSignGui(c.signAnchor, i, ownerInfo, isTaken, isMine)
			end

			if isTaken and c.plot then
				decorateClaimedGarden(c.plot, i, isMine, c)
			elseif c.plot then
				-- Restore default unclaimed wood look if plot was freed
				for _, ch in ipairs(c.plot:GetChildren()) do
					if ch:IsA("BasePart") and (ch.Name == "FencePost" or ch.Name == "FenceRail" or ch.Name == "GatePost") then
						restoreFenceOriginal(ch)
					end
				end
			end

			if (not haveGarden) and (not isTaken) then
				-- Glowing emerald ground disc + soft vertical light beacon on open plots
				local ring = Instance.new("Part")
				ring.Name = "OpenGateRing_" .. i
				ring.Shape = Enum.PartType.Cylinder
				ring.Size = Vector3.new(0.14, 8.2, 8.2)
				ring.Color = P.EmeraldFace
				ring.Material = Enum.Material.Neon
				ring.Transparency = 0.42
				ring.Anchored = true
				ring.CanCollide = false
				ring.CanQuery = false
				ring.CanTouch = false
				ring.CastShadow = false
				ring.CFrame = CFrame.new(c.claimPos + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
				ring.Parent = fxFolder
				table.insert(pulseRings, { part = ring, baseTrans = 0.42, isMine = false })

				local beacon = Instance.new("Part")
				beacon.Name = "OpenGateBeacon_" .. i
				beacon.Shape = Enum.PartType.Cylinder
				beacon.Size = Vector3.new(24, 3.0, 3.0)
				beacon.Color = Color3.fromRGB(98, 255, 148)
				beacon.Material = Enum.Material.Neon
				beacon.Transparency = 0.87
				beacon.Anchored = true
				beacon.CanCollide = false
				beacon.CanQuery = false
				beacon.CanTouch = false
				beacon.CastShadow = false
				beacon.CFrame = CFrame.new(c.claimPos + Vector3.new(0, 12.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
				beacon.Parent = fxFolder
				table.insert(pulseBeacons, { part = beacon, baseTrans = 0.87 })
			end
		end
	end
end

-- ============ Custom Stylized [E] / Click Gate Prompt ============
local function destroyActivePrompt()
	if activeHoldTween then
		activeHoldTween:Cancel()
		activeHoldTween = nil
	end
	if activePromptGui then
		activePromptGui:Destroy()
		activePromptGui = nil
	end
	for _, hl in ipairs(activePromptHighlights) do
		if hl and hl.Parent then hl:Destroy() end
	end
	activePromptHighlights = {}
	activePromptObj = nil
end

local function onScreen(sign) -- on a phone the sign over the gate hides behind the bars: there it is a button above the HP bar
	if not Keys.touch() then return sign end
	local name, k = sign.Name, Keys.screen()
	sign:Destroy()
	local g = Instance.new("ScreenGui")
	g.Name, g.ResetOnSpawn, g.IgnoreGuiInset, g.DisplayOrder, g.ZIndexBehavior = name, false, true, 8, Enum.ZIndexBehavior.Sibling
	local holder = Instance.new("Frame", g)
	holder.BackgroundTransparency, holder.AnchorPoint = 1, Vector2.new(0.5, 1)
	holder.Size, holder.Position = UDim2.fromOffset(200 * k, 64 * k), UDim2.new(0.5, -72 * k, 1, -62 * k)
	g.Parent = pg
	activePromptGui = g
	return holder
end

local function showCustomClaimPrompt(prompt)
	destroyActivePrompt()
	if state.garden ~= nil then return end
	local idx = prompt:GetAttribute("GardenIndex")
	if not idx then return end
	local ownerInfo = state.claimedOwners and state.claimedOwners[idx]
	local isTaken = (state.claimedGardens and state.claimedGardens[idx] == true) or (ownerInfo ~= nil)
	if isTaken then return end
	local anchor = prompt.Parent
	if not anchor or not anchor:IsA("BasePart") then return end

	activePromptObj = prompt

	-- Match GardenSign's proven world-stud sizing & AlwaysOnTop=false configuration
	local bb = Instance.new("BillboardGui")
	bb.Name = "CustomClaimPromptGui"
	bb.Adornee = anchor
	bb.StudsOffset = Vector3.new(0, 2.4, 0)
	bb.Size = UDim2.new(6.8, 0, 2.2, 0)
	bb.AlwaysOnTop = false
	bb.Active = true
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.MaxDistance = 45
	bb.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	bb.Parent = pg
	activePromptGui = bb

	local shell = Instance.new("Frame", onScreen(bb))
	shell.Name = "PromptShell"
	shell.Size = UDim2.new(1, 0, 1, 0)
	shell.AnchorPoint = Vector2.new(0.5, 0.5)
	shell.Position = UDim2.new(0.5, 0, 0.5, 0)
	shell.BackgroundColor3 = P.EmeraldLip
	shell.BorderSizePixel = 0
	shell.ZIndex = 1
	local sc = Instance.new("UICorner", shell)
	sc.CornerRadius = UDim.new(0.22, 0)
	UI.addStroke(shell, 2.6, P.Ink)

	local face = Instance.new("Frame", shell)
	face.Size = UDim2.new(1, 0, 0.90, 0)
	face.BackgroundColor3 = P.White
	face.BorderSizePixel = 0
	face.ZIndex = 2
	local fc = Instance.new("UICorner", face)
	fc.CornerRadius = UDim.new(0.22, 0)
	UI.addVerticalGradient(face, P.ForestBodyTop, P.ForestBodyBot)
	UI.addGloss(face, 0.36, 0.78, 10)

	-- Left chunky 3D gold [E] keycap
	local keyShell = Instance.new("Frame", face)
	keyShell.Size = UDim2.new(0.21, 0, 0.72, 0)
	keyShell.Position = UDim2.new(0.04, 0, 0.5, 0)
	keyShell.AnchorPoint = Vector2.new(0, 0.5)
	keyShell.BackgroundColor3 = P.GoldLip
	keyShell.BorderSizePixel = 0
	keyShell.ZIndex = 4
	local ksc = Instance.new("UICorner", keyShell)
	ksc.CornerRadius = UDim.new(0.22, 0)
	UI.addStroke(keyShell, 2.2, P.Ink)

	local keyFace = Instance.new("Frame", keyShell)
	keyFace.Size = UDim2.new(1, 0, 0.88, 0)
	keyFace.BackgroundColor3 = P.White
	keyFace.BorderSizePixel = 0
	keyFace.ZIndex = 5
	local kfc = Instance.new("UICorner", keyFace)
	kfc.CornerRadius = UDim.new(0.22, 0)
	UI.addVerticalGradient(keyFace, UI.lighten(P.GoldFace, 0.2), P.GoldFace)
	UI.addGloss(keyFace, 0.42, 0.65, 8)

	local keyLbl = Instance.new("TextLabel", keyFace)
	keyLbl.Size = UDim2.new(0.9, 0, 0.9, 0)
	keyLbl.Position = UDim2.new(0.05, 0, 0.05, 0)
	keyLbl.BackgroundTransparency = 1
	keyLbl.Text = Keys.touch() and "!" or "E"
	keyLbl.TextScaled = true
	keyLbl.Font = UI.FontDisplay
	keyLbl.TextColor3 = P.White
	keyLbl.ZIndex = 7
	UI.addTextStroke(keyLbl, 2, P.Ink)

	local title = Instance.new("TextLabel", face)
	title.Size = UDim2.new(0.70, 0, 0.38, 0)
	title.Position = UDim2.new(0.28, 0, 0.10, 0)
	title.BackgroundTransparency = 1
	title.Text = "CLAIM GARDEN #" .. idx
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextScaled = true
	title.Font = UI.FontDisplay
	title.TextColor3 = P.White
	title.ZIndex = 5
	UI.addTextStroke(title, 1.8, P.Ink)

	local subLbl = Instance.new("TextLabel", face)
	subLbl.Size = UDim2.new(0.70, 0, 0.24, 0)
	subLbl.Position = UDim2.new(0.28, 0, 0.48, 0)
	subLbl.BackgroundTransparency = 1
	subLbl.Text = Keys.touch() and "Tap here!" or "Press [E] or Click"
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.TextScaled = true
	subLbl.Font = UI.FontBody
	subLbl.TextColor3 = P.MutedText
	subLbl.ZIndex = 5

	-- Hold progress bar
	local barBg = Instance.new("Frame", face)
	barBg.Size = UDim2.new(0.68, 0, 0.12, 0)
	barBg.Position = UDim2.new(0.28, 0, 0.78, 0)
	barBg.BackgroundColor3 = P.ForestWell
	barBg.BorderSizePixel = 0
	barBg.ZIndex = 5
	local bbgc = Instance.new("UICorner", barBg)
	bbgc.CornerRadius = UDim.new(0.5, 0)
	UI.addStroke(barBg, 1.4, P.Ink)

	local barFill = Instance.new("Frame", barBg)
	barFill.Name = "HoldFill"
	barFill.Size = UDim2.new(0, 0, 1, 0)
	barFill.BackgroundColor3 = P.EmeraldFace
	barFill.BorderSizePixel = 0
	barFill.ZIndex = 6
	local bfc = Instance.new("UICorner", barFill)
	bfc.CornerRadius = UDim.new(0.5, 0)

	local btn = Instance.new("TextButton", shell)
	btn.Name = "PromptClickArea"
	btn.Size = UDim2.new(1, 0, 1, 0)
	btn.BackgroundTransparency = 1
	btn.AutoButtonColor = false
	btn.Text = ""
	btn.ZIndex = 10
	btn.MouseButton1Click:Connect(function()
		ClaimGarden:FireServer(idx, false)
	end)

	-- Highlight the garden's two GatePosts in soft emerald glow
	local c = getGateCoords(idx)
	if c and c.plot then
		for _, ch in ipairs(c.plot:GetChildren()) do
			if ch:IsA("BasePart") and ch.Name == "GatePost" then
				local hl = Instance.new("Highlight")
				hl.Name = "GateHoverHighlight"
				hl.Adornee = ch
				hl.FillColor = P.EmeraldFace
				hl.FillTransparency = 0.72
				hl.OutlineColor = P.EmeraldFace
				hl.OutlineTransparency = 0.1
				hl.DepthMode = Enum.HighlightDepthMode.Occluded
				hl.Parent = ch
				table.insert(activePromptHighlights, hl)
			end
		end
	end

	-- Smooth pop-in scale
	shell.Size = UDim2.new(0.85, 0, 0.85, 0)
	TweenService:Create(shell, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(1, 0, 1, 0),
	}):Play()
end

local function showCustomWaterPrompt(prompt)
	destroyActivePrompt()
	if prompt:GetAttribute("OwnerUserId") ~= player.UserId then return end
	local plantId = prompt:GetAttribute("PlantId")
	local plantName = prompt:GetAttribute("PlantName") or "Plant"
	local anchor = prompt.Parent
	if not plantId or not anchor or not anchor:IsA("BasePart") then return end

	activePromptObj = prompt

	local bb = Instance.new("BillboardGui")
	bb.Name = "CustomWaterPromptGui"
	bb.Adornee = anchor
	bb.StudsOffset = Vector3.new(0, 2.0, 0)
	bb.Size = UDim2.new(6.8, 0, 2.2, 0)
	bb.AlwaysOnTop = false
	bb.Active = true
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.MaxDistance = 36
	bb.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	bb.Parent = pg
	activePromptGui = bb

	local shell = Instance.new("Frame", onScreen(bb))
	shell.Name = "PromptShell"
	shell.Size = UDim2.new(1, 0, 1, 0)
	shell.AnchorPoint = Vector2.new(0.5, 0.5)
	shell.Position = UDim2.new(0.5, 0, 0.5, 0)
	shell.BackgroundColor3 = P.TealLip
	shell.BorderSizePixel = 0
	shell.ZIndex = 1
	local sc = Instance.new("UICorner", shell)
	sc.CornerRadius = UDim.new(0.22, 0)
	UI.addStroke(shell, 2.6, P.Ink)

	local face = Instance.new("Frame", shell)
	face.Size = UDim2.new(1, 0, 0.90, 0)
	face.BackgroundColor3 = P.White
	face.BorderSizePixel = 0
	face.ZIndex = 2
	local fc = Instance.new("UICorner", face)
	fc.CornerRadius = UDim.new(0.22, 0)
	UI.addVerticalGradient(face, Color3.fromRGB(36, 98, 128), Color3.fromRGB(20, 56, 76))
	UI.addGloss(face, 0.36, 0.78, 10)

	local keyShell = Instance.new("Frame", face)
	keyShell.Size = UDim2.new(0.21, 0, 0.72, 0)
	keyShell.Position = UDim2.new(0.04, 0, 0.5, 0)
	keyShell.AnchorPoint = Vector2.new(0, 0.5)
	keyShell.BackgroundColor3 = Color3.fromRGB(38, 124, 182)
	keyShell.BorderSizePixel = 0
	keyShell.ZIndex = 4
	local ksc = Instance.new("UICorner", keyShell)
	ksc.CornerRadius = UDim.new(0.22, 0)
	UI.addStroke(keyShell, 2.2, P.Ink)

	local keyFace = Instance.new("Frame", keyShell)
	keyFace.Size = UDim2.new(1, 0, 0.88, 0)
	keyFace.BackgroundColor3 = P.White
	keyFace.BorderSizePixel = 0
	keyFace.ZIndex = 5
	local kfc = Instance.new("UICorner", keyFace)
	kfc.CornerRadius = UDim.new(0.22, 0)
	UI.addVerticalGradient(keyFace, Color3.fromRGB(128, 224, 255), Color3.fromRGB(64, 174, 238))
	UI.addGloss(keyFace, 0.42, 0.65, 8)

	local keyLbl = Instance.new("TextLabel", keyFace)
	keyLbl.Size = UDim2.new(0.9, 0, 0.9, 0)
	keyLbl.Position = UDim2.new(0.05, 0, 0.05, 0)
	keyLbl.BackgroundTransparency = 1
	keyLbl.Text = Keys.touch() and "!" or "E"
	keyLbl.TextScaled = true
	keyLbl.Font = UI.FontDisplay
	keyLbl.TextColor3 = P.White
	keyLbl.ZIndex = 7
	UI.addTextStroke(keyLbl, 2, P.Ink)

	local title = Instance.new("TextLabel", face)
	title.Size = UDim2.new(0.70, 0, 0.38, 0)
	title.Position = UDim2.new(0.28, 0, 0.10, 0)
	title.BackgroundTransparency = 1
	title.Text = "💧 WATER " .. string.upper(plantName)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextScaled = true
	title.Font = UI.FontDisplay
	title.TextColor3 = P.White
	title.ZIndex = 5
	UI.addTextStroke(title, 1.8, P.Ink)

	local subLbl = Instance.new("TextLabel", face)
	subLbl.Size = UDim2.new(0.70, 0, 0.24, 0)
	subLbl.Position = UDim2.new(0.28, 0, 0.48, 0)
	subLbl.BackgroundTransparency = 1
	subLbl.Text = Keys.touch() and "Tap here! (2x Growth)" or "Press [E] or Click (2x Growth)"
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.TextScaled = true
	subLbl.Font = UI.FontBody
	subLbl.TextColor3 = Color3.fromRGB(192, 238, 255)
	subLbl.ZIndex = 5

	local barBg = Instance.new("Frame", face)
	barBg.Size = UDim2.new(0.68, 0, 0.12, 0)
	barBg.Position = UDim2.new(0.28, 0, 0.78, 0)
	barBg.BackgroundColor3 = P.ForestWell
	barBg.BorderSizePixel = 0
	barBg.ZIndex = 5
	local bbgc = Instance.new("UICorner", barBg)
	bbgc.CornerRadius = UDim.new(0.5, 0)
	UI.addStroke(barBg, 1.4, P.Ink)

	local barFill = Instance.new("Frame", barBg)
	barFill.Name = "HoldFill"
	barFill.Size = UDim2.new(0, 0, 1, 0)
	barFill.BackgroundColor3 = Color3.fromRGB(98, 214, 255)
	barFill.BorderSizePixel = 0
	barFill.ZIndex = 6
	local bfc = Instance.new("UICorner", barFill)
	bfc.CornerRadius = UDim.new(0.5, 0)

	local btn = Instance.new("TextButton", shell)
	btn.Name = "PromptClickArea"
	btn.Size = UDim2.new(1, 0, 1, 0)
	btn.BackgroundTransparency = 1
	btn.AutoButtonColor = false
	btn.Text = ""
	btn.ZIndex = 10
	btn.MouseButton1Click:Connect(function()
		WaterPlant:FireServer(plantId)
	end)

	shell.Size = UDim2.new(0.85, 0, 0.85, 0)
	TweenService:Create(shell, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(1, 0, 1, 0),
	}):Play()
end

ProximityPromptService.PromptShown:Connect(function(prompt)
	if prompt and prompt.Name == "ClaimPrompt" then
		showCustomClaimPrompt(prompt)
	elseif prompt and prompt.Name == "WaterPrompt" then
		showCustomWaterPrompt(prompt)
	end
end)

ProximityPromptService.PromptHidden:Connect(function(prompt)
	if prompt and prompt == activePromptObj then
		destroyActivePrompt()
	end
end)

ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	if prompt == activePromptObj and activePromptGui then
		local fill = activePromptGui:FindFirstChild("HoldFill", true)
		if fill then
			if activeHoldTween then activeHoldTween:Cancel() end
			fill.Size = UDim2.new(0, 0, 1, 0)
			activeHoldTween = TweenService:Create(fill, TweenInfo.new(math.max(0.08, prompt.HoldDuration), Enum.EasingStyle.Linear), {
				Size = UDim2.new(1, 0, 1, 0),
			})
			activeHoldTween:Play()
		end
	end
end)

ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
	if prompt == activePromptObj and activePromptGui then
		if activeHoldTween then activeHoldTween:Cancel(); activeHoldTween = nil end
		local fill = activePromptGui:FindFirstChild("HoldFill", true)
		if fill then
			fill.Size = UDim2.new(0, 0, 1, 0)
		end
	end
end)

-- ============ confirm dialog ============
local function confirmDialog(text, onYes)
	local cd = Instance.new("Frame", gui)
	cd.Size = UDim2.new(1, 0, 1, 0)
	cd.BackgroundColor3 = Color3.fromRGB(10, 16, 13)
	cd.BackgroundTransparency = 0.45
	cd.ZIndex = 90

	local cModal = UI.makeModalWindow(cd, {
		name = "ConfirmModal",
		title = "CONFIRM ACTION",
		width = 410,
		height = 224,
		position = UDim2.new(0.5, 0, 0.46, 0),
		headerFaceColor = P.GoldFace,
		headerLipColor = P.GoldLip,
		theme = "forest",
		zIndex = 91,
	})
	cModal.closeBtn.MouseButton1Click:Connect(function() cd:Destroy() end)

	local q = Instance.new("TextLabel", cModal.body)
	q.Size = UDim2.new(1, -32, 0, 90)
	q.Position = UDim2.new(0, 16, 0, 48)
	q.BackgroundTransparency = 1
	q.Text = text
	q.TextWrapped = true
	q.TextScaled = true
	q.Font = UI.FontDisplay
	q.TextColor3 = P.White
	q.ZIndex = 94
	UI.addTextStroke(q, 2, P.Ink)
	local qc = Instance.new("UITextSizeConstraint", q)
	qc.MaxTextSize = 18
	qc.MinTextSize = 11

	local yesBtn = UI.makeButton({
		name = "YesBtn",
		parent = cModal.body,
		size = UDim2.new(0.44, 0, 0, 44),
		position = UDim2.new(0.04, 0, 1, -14),
		anchorPoint = Vector2.new(0, 1),
		text = "✓ YES",
		textSize = 17,
		maxTextSize = 17,
		faceColor = P.EmeraldFace,
		lipColor = P.EmeraldLip,
		zIndex = 94,
	})

	local noBtn = UI.makeButton({
		name = "NoBtn",
		parent = cModal.body,
		size = UDim2.new(0.44, 0, 0, 44),
		position = UDim2.new(0.96, 0, 1, -14),
		anchorPoint = Vector2.new(1, 1),
		text = "X CANCEL",
		textSize = 17,
		maxTextSize = 17,
		faceColor = P.CrimsonFace,
		lipColor = P.CrimsonLip,
		zIndex = 94,
	})

	yesBtn.root.MouseButton1Click:Connect(function() cd:Destroy(); if onYes then onYes() end end)
	noBtn.root.MouseButton1Click:Connect(function() cd:Destroy() end)
end

-- ============ placement mode (with size-based radius rings & glowing perimeter frame) ============
local placing, ghost, ghostRing, hint = nil, nil, nil, nil
local existingRings = {}

local function clearExistingRings()
	for _, r in ipairs(existingRings) do
		if r and r.Parent then r:Destroy() end
	end
	existingRings = {}
end

local function clearBoundaryStrips()
	for _, s in ipairs(boundaryStrips) do
		if s and s.Parent then s:Destroy() end
	end
	boundaryStrips = {}
end

local function spawnBoundaryFrame()
	clearBoundaryStrips()
	local b = state.bounds
	if not b or not b.cframe or not b.halfX or not b.halfZ then return end
	local w = b.halfX * 2
	local d = b.halfZ * 2
	local y = (b.topY or 3.5) + 0.14
	local thick = 0.45
	local h = 0.22
	local strips = {
		{ off = Vector3.new(0, 0, -b.halfZ), sz = Vector3.new(w + thick, h, thick) },
		{ off = Vector3.new(0, 0, b.halfZ),  sz = Vector3.new(w + thick, h, thick) },
		{ off = Vector3.new(-b.halfX, 0, 0), sz = Vector3.new(thick, h, d + thick) },
		{ off = Vector3.new(b.halfX, 0, 0),  sz = Vector3.new(thick, h, d + thick) },
	}
	for _, spec in ipairs(strips) do
		local strip = Instance.new("Part")
		strip.Name = "PlacementBoundStrip"
		strip.Size = spec.sz
		strip.Color = P.EmeraldFace
		strip.Material = Enum.Material.Neon
		strip.Transparency = 0.3
		strip.Anchored = true
		strip.CanCollide = false
		strip.CanQuery = false
		strip.CanTouch = false
		strip.CastShadow = false
		local wp = b.cframe:PointToWorldSpace(spec.off)
		strip.CFrame = CFrame.new(wp.X, y, wp.Z) * (b.cframe - b.cframe.Position)
		strip.Parent = fxFolder
		table.insert(boundaryStrips, strip)
	end
end

local function stopPlacing()
	placing = nil
	if ghost then ghost:Destroy(); ghost = nil end
	if ghostRing then ghostRing:Destroy(); ghostRing = nil end
	if hint then hint:Destroy(); hint = nil end
	clearExistingRings()
	clearBoundaryStrips()
end

local function inBounds(pos)
	local b = state.bounds
	if not b then return false end
	if b.cframe and b.halfX then
		local lp = b.cframe:PointToObjectSpace(Vector3.new(pos.X, b.cframe.Position.Y, pos.Z))
		if math.abs(lp.X) > b.halfX or math.abs(lp.Z) > b.halfZ then return false end
		return true
	end
	return pos.X >= b.minX and pos.X <= b.maxX and pos.Z >= b.minZ and pos.Z <= b.maxZ
end

local function plantWorldXZ(pl)
	local b = state.bounds
	if not b then return nil end
	if b.cframe and b.halfX then
		local localX = (pl.fx or 0.5) * (b.halfX * 2) - b.halfX
		local localZ = (pl.fz or 0.5) * (b.halfZ * 2) - b.halfZ
		local wp = b.cframe:PointToWorldSpace(Vector3.new(localX, 0, localZ))
		return wp.X, wp.Z
	end
	local x = b.minX + (pl.fx or 0.5) * (b.maxX - b.minX)
	local z = b.minZ + (pl.fz or 0.5) * (b.maxZ - b.minZ)
	return x, z
end

local function tooClose(pos, plantName)
	local newR = Prog.getRadius(plantName or placing)
	for _, pl in ipairs(state.plants or {}) do
		local ex, ez = plantWorldXZ(pl)
		if ex then
			local existingR = Prog.getRadius(pl.plant)
			local minDist = newR + existingR
			local dx, dz = pos.X - ex, pos.Z - ez
			if (dx * dx + dz * dz) < (minDist * minDist) then return true end
		end
	end
	return false
end

local function validSpot(pos)
	return inBounds(pos) and not tooClose(pos, placing)
end

local placingSince = 0
local function startPlacing(plantName)
	placingSince = os.clock()
	if state.garden == nil or state.bounds == nil then
		dim.Visible = false
		showInfoToast("Walk to any glowing garden gate & " .. press() .. " to claim a plot!")
		return
	end
	stopPlacing()
	placing = plantName
	local info = Prog.PLANTS[plantName] or {}
	local r = Prog.getRadius(plantName)
	local topY = (state.bounds and state.bounds.topY) or 3.5

	ghost = Instance.new("Part")
	ghost.Name = "PlantGhost"; ghost.Anchored = true; ghost.CanCollide = false; ghost.CanQuery = false
	ghost.Shape = Enum.PartType.Ball; ghost.Size = Vector3.new(2.2, 2.2, 2.2)
	ghost.Color = info.color or Color3.fromRGB(120, 200, 120); ghost.Material = Enum.Material.ForceField
	ghost.Transparency = 0.25; ghost.Parent = workspace

	ghostRing = Instance.new("Part")
	ghostRing.Name = "PlantRadiusRing"; ghostRing.Anchored = true; ghostRing.CanCollide = false; ghostRing.CanQuery = false
	ghostRing.Shape = Enum.PartType.Cylinder
	ghostRing.Size = Vector3.new(0.15, r * 2, r * 2)
	ghostRing.Color = info.color or Color3.fromRGB(120, 200, 120)
	ghostRing.Material = Enum.Material.Neon
	ghostRing.Transparency = 0.55
	ghostRing.Parent = workspace

	for _, pl in ipairs(state.plants or {}) do
		local ex, ez = plantWorldXZ(pl)
		if ex then
			local er = Prog.getRadius(pl.plant)
			local ring = Instance.new("Part")
			ring.Name = "ExistingPlantRing"
			ring.Anchored = true; ring.CanCollide = false; ring.CanQuery = false
			ring.Shape = Enum.PartType.Cylinder
			ring.Size = Vector3.new(0.12, er * 2, er * 2)
			ring.Color = Color3.fromRGB(255, 190, 80)
			ring.Material = Enum.Material.Neon
			ring.Transparency = 0.65
			ring.CFrame = CFrame.new(ex, topY + 0.08, ez) * CFrame.Angles(0, 0, math.rad(90))
			ring.Parent = workspace
			table.insert(existingRings, ring)
		end
	end

	spawnBoundaryFrame()

	hint = Instance.new("ScreenGui"); hint.Name = "PlaceHint"; hint.Enabled = player:GetAttribute("PipStep") ~= 3; hint.IgnoreGuiInset = true; hint.Parent = pg
	makeCartoonBanner(hint, Keys.touch() and "Tap your garden to plant " .. plantName or "Click inside YOUR glowing Garden #" .. state.garden .. " border to plant " .. plantName .. "  (RMB / Esc cancels)")
	dim.Visible = false
end

local function buildPlacementFilter()
	local filter = { player.Character, ghost, ghostRing, fxFolder }
	for _, r in ipairs(existingRings) do table.insert(filter, r) end
	for _, s in ipairs(boundaryStrips) do table.insert(filter, s) end
	return filter
end

-- Gentle RenderStepped pulse for glowing gate rings/beacons + placement ghost update
local pulseTime, pulseWait = 0, 0
RunService.RenderStepped:Connect(function(dt)
	pulseTime += dt
	pulseWait += dt
	if pulseWait > 0.045 and (#pulseRings > 0 or #pulseBeacons > 0) then -- a slow glow: about twenty steps a second look the same
		pulseWait = 0
		local wave = math.sin(pulseTime * 3.0)
		for i = #pulseRings, 1, -1 do
			local entry = pulseRings[i]
			if entry.part and entry.part.Parent then
				entry.part.Transparency = math.clamp(entry.baseTrans + wave * 0.14, 0.15, 0.85)
			else
				table.remove(pulseRings, i)
			end
		end
		for i = #pulseBeacons, 1, -1 do
			local entry = pulseBeacons[i]
			if entry.part and entry.part.Parent then
				entry.part.Transparency = math.clamp(entry.baseTrans + wave * 0.06, 0.72, 0.94)
			else
				table.remove(pulseBeacons, i)
			end
		end
	end

	if not placing or not ghost or not ghostRing then return end
	local ray = camera:ScreenPointToRay(mouse.X, mouse.Y) -- the mouse does not count the top bar
	local rp = RaycastParams.new()
	rp.FilterDescendantsInstances = buildPlacementFilter()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, rp)
	if hit then
		local ok = validSpot(hit.Position)
		local col = ok and (Prog.PLANTS[placing].color or Color3.fromRGB(120, 200, 120)) or Color3.fromRGB(220, 60, 60)
		ghost.Position = hit.Position + Vector3.new(0, 1.2, 0)
		ghost.Color = col
		ghostRing.CFrame = CFrame.new(hit.Position + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
		ghostRing.Color = col
	end
end)

local function plantAt(x, y)
	do
		local ray = camera:ScreenPointToRay(x, y)
		local rp = RaycastParams.new()
		rp.FilterDescendantsInstances = buildPlacementFilter()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, rp)
		if hit and inBounds(hit.Position) then
			if tooClose(hit.Position, placing) then
				if hint then
					local lbl = hint:FindFirstChild("HintLabel", true)
					if lbl then
						lbl.Text = Keys.touch() and "Too close to another plant!" or "Too close to another plant! Pick a spot slightly farther away."
						lbl.TextColor3 = Color3.fromRGB(255, 165, 165)
					end
				end
				return
			end
			local pos, pn = hit.Position, placing
			stopPlacing()
			PlantSeed:FireServer(pn, pos.X, pos.Z)
		elseif hit then
			if hint then
				local lbl = hint:FindFirstChild("HintLabel", true)
				if lbl then
					lbl.Text = Keys.touch() and "Tap inside your own garden!" or "Click inside YOUR glowing fenced Garden #" .. tostring(state.garden) .. " soil bed!"
					lbl.TextColor3 = P.GoldFace
				end
			end
		end
	end
end
UIS.InputBegan:Connect(function(input, gpe)
	if not placing then return end
	if input.KeyCode == Enum.KeyCode.Escape or input.UserInputType == Enum.UserInputType.MouseButton2 then
		stopPlacing()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 and not gpe then
		plantAt(mouse.X, mouse.Y)
	end
end)
_G.StopPlacing = stopPlacing -- the red button on a phone (TouchClient)
UIS.TouchTap:Connect(function(at, gpe) -- phones
	if placing and not gpe and os.clock() - placingSince > 0.3 then plantAt(at[1].X, at[1].Y) end -- not with the tap on the PLANT button itself
end)

-- ============ Seed Vault Grid ============
local function buildGrid()
	local needsGarden = (state.garden == nil)
	vaultClaimNotice.Visible = needsGarden
	local packs = showPacks()
	local top = needsGarden and 118 or 70
	packShelf.Position = UDim2.new(0, 14, 0, top)
	if packs then top += 62 end
	gridTray.Position = UDim2.new(0, 14, 0, top)
	gridTray.Size = UDim2.new(1, -28, 1, -(top + 14))
	emptySeedsLbl.Text = packs and "No seeds yet!\nSlash a pack open and see what is inside." or "No seeds yet!\nVisit Barnaby's Seed Shop to buy Seed Packs."

	for _, c in ipairs(grid:GetChildren()) do
		if not c:IsA("UIGridLayout") and not c:IsA("UIPadding") then c:Destroy() end
	end
	local any, order = false, 0
	for plantName, count in pairs(state.seeds) do
		if count and count > 0 then
			any = true; order += 1
			local info = Prog.PLANTS[plantName] or {}
			local cardCol = info.color or P.EmeraldFace
			local cardLip = UI.darken(cardCol, 0.56)

			local card = Instance.new("TextButton")
			card.Name = "SeedCard"
			card.LayoutOrder = order
			card.BackgroundTransparency = 1
			card.BorderSizePixel = 0
			card.Text = ""
			card.AutoButtonColor = false
			card.ZIndex = bz + 2
			card.Parent = grid

			local shell = Instance.new("Frame", card)
			shell.Size = UDim2.new(1, 0, 1, 0)
			shell.BackgroundColor3 = cardLip
			shell.BorderSizePixel = 0
			shell.ZIndex = bz + 2
			UI.addCorner(shell, 14)
			UI.addStroke(shell, 3, P.Ink)

			local face = Instance.new("Frame", shell)
			face.Size = UDim2.new(1, 0, 1, -5)
			face.BackgroundColor3 = P.White
			face.BorderSizePixel = 0
			face.ZIndex = bz + 3
			UI.addCorner(face, 14)
			local cg = UI.addVerticalGradient(face, UI.lighten(cardCol, 0.14), cardCol)
			UI.addCheckerPattern(face, 4, 5, 0.87, 14, bz + 4)
			UI.addGloss(face, 0.34, 0.7, 14)

			local rar = Instance.new("TextLabel", face)
			rar.Size = UDim2.new(0, 82, 0, 20)
			rar.Position = UDim2.new(0, 8, 0, 8)
			rar.BackgroundColor3 = P.ForestWell
			rar.Text = string.upper(info.rarity or "Common")
			rar.TextSize = 11
			rar.Font = UI.FontDisplay
			rar.TextColor3 = P.White
			rar.ZIndex = bz + 6
			UI.addCorner(rar, 6)
			UI.addStroke(rar, 2, P.Ink)
			UI.addTextStroke(rar, 1.6, P.Ink)

			UI.makeIcon(
				face,
				UI.PlantIcons[plantName] or UI.Icons.seeds,
				UDim2.new(0, 54, 0, 54),
				UDim2.new(0.5, 0, 0, 28),
				Vector2.new(0.5, 0),
				bz + 6
			)

			local nm = Instance.new("TextLabel", face)
			nm.Size = UDim2.new(1, -14, 0, 26)
			nm.Position = UDim2.new(0, 7, 0, 84)
			nm.BackgroundTransparency = 1
			nm.Text = plantName
			nm.TextScaled = true
			nm.TextWrapped = true
			nm.Font = UI.FontDisplay
			nm.TextColor3 = P.White
			nm.ZIndex = bz + 6
			UI.addTextStroke(nm, 2, P.Ink)
			Instance.new("UITextSizeConstraint", nm).MaxTextSize = 16

			local st = info.stageTimes or { 0, 60, 180 }
			local tm = Instance.new("TextLabel", face)
			tm.Size = UDim2.new(1, -14, 0, 18)
			tm.Position = UDim2.new(0, 7, 0, 112)
			tm.BackgroundTransparency = 1
			tm.Text = "Stage 2: " .. Prog.formatDuration(st[2])
			tm.TextSize = 12
			tm.Font = UI.FontDisplay
			tm.TextColor3 = P.CreamText
			tm.ZIndex = bz + 6
			UI.addTextStroke(tm, 1.6, P.Ink)

			local cnt = Instance.new("TextLabel", face)
			cnt.Size = UDim2.new(1, -18, 0, 32)
			cnt.AnchorPoint = Vector2.new(0.5, 1)
			cnt.Position = UDim2.new(0.5, 0, 1, -8)
			cnt.BackgroundColor3 = needsGarden and P.GoldFace or P.EmeraldFace
			cnt.Text = needsGarden and "CLAIM GATE FIRST" or ("PLANT  (×" .. count .. ")")
			cnt.TextSize = 13
			cnt.Font = UI.FontDisplay
			cnt.TextColor3 = P.White
			cnt.ZIndex = bz + 6
			UI.addCorner(cnt, 9)
			UI.addStroke(cnt, 2.2, P.Ink)
			UI.addTextStroke(cnt, 1.8, P.Ink)

			card.MouseEnter:Connect(function()
				cg.Color = UI.toneSeq(UI.lighten(cardCol, 0.24), UI.lighten(cardCol, 0.08))
			end)
			card.MouseLeave:Connect(function()
				cg.Color = UI.toneSeq(UI.lighten(cardCol, 0.14), cardCol)
				shell.Position = UDim2.new(0, 0, 0, 0)
				shell.Size = UDim2.new(1, 0, 1, 0)
			end)
			card.MouseButton1Down:Connect(function()
				shell.Position = UDim2.new(0, 0, 0, 2)
				shell.Size = UDim2.new(1, 0, 1, -2)
			end)
			card.MouseButton1Up:Connect(function()
				shell.Position = UDim2.new(0, 0, 0, 0)
				shell.Size = UDim2.new(1, 0, 1, 0)
			end)
			card.MouseButton1Click:Connect(function()
				if state.garden == nil then
					dim.Visible = false
					showInfoToast("Walk to any glowing garden gate & " .. press() .. " to claim a plot!")
				else
					startPlacing(plantName)
				end
			end)
		end
	end
	-- plants that still miss some pieces
	for plantName, have in pairs(state.pieces or {}) do
		local info = Prog.PLANTS[plantName]
		if info and have > 0 then
			any = true
			order += 1
			local shell = Instance.new("Frame", grid)
			shell.LayoutOrder = 1000 - math.floor(have / info.pieces * 100) -- the nearly finished ones first
			shell.BackgroundColor3, shell.BorderSizePixel, shell.ZIndex = P.ForestRow, 0, bz + 2
			UI.addCorner(shell, 14)
			UI.addStroke(shell, 3, P.Ink)
			UI.makePieces(shell, plantName, info.pieces, have, info.color, 104, UDim2.new(0.5, 0, 0, 12), Vector2.new(0.5, 0), bz + 3)
			for i, line in ipairs({ { plantName, 16, P.White, 122 }, { have .. " / " .. info.pieces .. " pieces", 15, P.GoldFace, 148 } }) do
				local l = Instance.new("TextLabel", shell)
				l.Size, l.Position, l.BackgroundTransparency = UDim2.new(1, -14, 0, 24), UDim2.new(0, 7, 0, line[4]), 1
				l.Text, l.Font, l.TextColor3, l.TextScaled, l.ZIndex = line[1], UI.FontDisplay, line[3], true, bz + 6
				Instance.new("UITextSizeConstraint", l).MaxTextSize = line[2]
				UI.addTextStroke(l, 2, P.Ink)
			end
		end
	end
	grid.Visible = any
	emptyState.Visible = not any
end

function setPanel(open)
	dim.Visible = open
	if open then
		buildGrid()
		local ts = modal.fitScale()
		modal.scale.Scale = ts * 0.78
		TweenService:Create(modal.scale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = ts,
		}):Play()
		if updateClaimUI then updateClaimUI() end
	elseif updateClaimUI then
		updateClaimUI()
	end
end
_G.ToggleSeedsVault = function() setPanel(not dim.Visible) end

if seedsBtn then seedsBtn.MouseButton1Click:Connect(function() setPanel(not dim.Visible) end) end
modal.closeBtn.MouseButton1Click:Connect(function() setPanel(false) end)
dim.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		local m = UIS:GetMouseLocation()
		local bp, bs = modal.outer.AbsolutePosition, modal.outer.AbsoluteSize
		if m.X < bp.X or m.X > bp.X + bs.X or m.Y < bp.Y or m.Y > bp.Y + bs.Y then
			setPanel(false)
		end
	end
end)

-- ============ Claim Prompt State & Floating Top Guide Banner ============
local claimHintGui
local hintSeen = false
updateClaimUI = function()
	local gardens = getGardensFolder()
	local haveGarden = state.garden ~= nil

	if gardens then
		for i = 1, NUM_GARDENS do
			local plot = gardens:FindFirstChild("Garden_" .. i)
			local anchor = plot and (plot:FindFirstChild("ClaimAnchor") or plot:FindFirstChild("SoilBed"))
			local cp = anchor and anchor:FindFirstChild("ClaimPrompt")
			if cp then
				local ownerInfo = state.claimedOwners and state.claimedOwners[i]
				local taken = (state.claimedGardens and state.claimedGardens[i] == true) or (ownerInfo ~= nil)
				cp.Enabled = (not haveGarden) and (not taken)
			end
		end
	end

	if haveGarden then
		destroyActivePrompt()
	end

	-- Show floating top banner whenever player has no garden yet and Seed Vault is closed
	local showBanner = (not haveGarden) and (not dim.Visible) and not player:GetAttribute("PipStep") -- Pip says it himself
	if showBanner then
		if not claimHintGui then
			claimHintGui = Instance.new("ScreenGui")
			claimHintGui.Name = "ClaimHint"
			claimHintGui.IgnoreGuiInset = true
			claimHintGui.ResetOnSpawn = false
			claimHintGui.DisplayOrder = Keys.touch() and 3 or 40 -- on a phone the windows need that place
			claimHintGui.Parent = pg

			makeCartoonBanner(claimHintGui, Keys.touch() and "Tap a glowing garden sign to claim it" or "Walk to any glowing garden gate & " .. press() .. " to claim your plot!", {
				width = 560,
				height = 46,
				topY = 18,
			})
		end
		if not Keys.touch() then claimHintGui.Enabled = true
		elseif not hintSeen then -- on a phone only for a moment, the signs themselves glow
			hintSeen, claimHintGui.Enabled = true, true
			task.delay(7, function() claimHintGui.Enabled = false end)
		end
	elseif claimHintGui then
		claimHintGui.Enabled = false
	end
end

player:GetAttributeChangedSignal("PipStep"):Connect(function() updateClaimUI() end)

GardenSync.OnClientEvent:Connect(function(data)
	if not data or data.openPicker then return end
	state.seeds = data.seeds or {}
	state.pieces = data.pieces or {}
	state.plants = data.plants or {}
	state.garden = data.garden
	state.bounds = data.bounds
	state.unlocked = data.unlocked or {}
	state.claimedGardens = data.claimedGardens or {}
	state.claimedOwners = data.claimedOwners or {}

	if dim.Visible then
		buildGrid()
	end

	refreshWorldGateVisuals()
	updateClaimUI()

	if data.justClaimed then
		showClaimToast(data.justClaimed)
	end
end)

-- Initial sync wait & prompt refresh in case gardens replicate slightly after script start
task.spawn(function()
	local map = workspace:WaitForChild("Map", 10)
	if map then map:WaitForChild("Gardens", 10) end
	refreshWorldGateVisuals()
	updateClaimUI()
end)

task.wait(0.8)
RequestGarden:FireServer()
print("GardenClient v7 loaded (walk-to-claim, crafted fences & active watering)!")
