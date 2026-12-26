-- GardenClient: claiming a garden at its gate (signs, light beacons, [E] signs that can be tapped), the seed vault, planting,
-- and making the garden bigger at the wooden sign in the back (askExpand, the scene in openRow).
-- What the gardens look like and where a plant may stand is in GardenPlots; the server builds them.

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
local Plots = require(RS:WaitForChild("GardenPlots"))
local P = UI.Palette

local Remotes = RS:WaitForChild("GardenRemotes")
local PlantSeed = Remotes:WaitForChild("PlantSeed")
local WaterPlant = Remotes:WaitForChild("WaterPlant")
local GardenSync = Remotes:WaitForChild("GardenSync")
local RequestGarden = Remotes:WaitForChild("RequestGarden")
local ClaimGarden = Remotes:WaitForChild("ClaimGarden")
local ExpandGarden = Remotes:WaitForChild("ExpandGarden")

local NUM_GARDENS = 6

local state = {
	seeds = {},
	plants = {},
	garden = nil,
	rows = 1, -- how many rows of beds are open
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
	return plot and { plot = plot, claimPos = Plots.frame(i) * Vector3.new(0, 0, -3.4) }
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
	shell.Position = UDim2.new(0.5, 0, 0, 12)
	local wide = game:GetService("TextService"):GetTextSize(text, 16, UI.FontDisplay, Vector2.new(2000, 40)).X
	shell.Size = UDim2.fromOffset(math.clamp(wide + 100, 290, 520), 38) -- only as big as its words
	Instance.new("UIScale", shell).Scale = Keys.touch() and 0.62 * Keys.screen() or 0.85
	shell.BackgroundColor3 = opts.lipColor or P.EmeraldLip
	shell.BorderSizePixel = 0
	shell.ZIndex = 10
	if Keys.touch() then -- below the row of bars
		local k = Keys.screen()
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

-- Messages are said by BloomHUD (_G.Say), short and out of the way
local function showClaimToast(gardenIdx)
	if _G.Say then _G.Say(countTotalSeeds() > 0 and "Garden claimed! Open SEEDS" or "Garden claimed! Visit the SHOP", P.GoldLip, 2.8) end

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

end

showInfoToast = function(msg)
	if _G.Say then _G.Say(msg, P.GoldLip, 2.4) end
end

-- ============ Signs above the gates ============
local function clearSelectionFX()
	for _, ch in ipairs(fxFolder:GetChildren()) do
		if ch.Name:find("^GardenSignSpot") or ch.Name:find("^OpenGate") then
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

local shownGates
local function refreshWorldGateVisuals()
	local haveGarden = state.garden ~= nil
	local key = tostring(state.garden)
	for i = 1, NUM_GARDENS do
		local o = state.claimedOwners and state.claimedOwners[i]
		key ..= "|" .. (o and o.userId .. o.name or tostring(state.claimedGardens and state.claimedGardens[i]))
	end
	if key == shownGates then return end -- the server tells us about every drop of water, the signs stay
	shownGates = key
	clearSelectionFX()

	for i = 1, NUM_GARDENS do
		local c = getGateCoords(i)
		if c then
			local ownerInfo = state.claimedOwners and state.claimedOwners[i]
			local isTaken = (state.claimedGardens and state.claimedGardens[i] == true) or (ownerInfo ~= nil)
			local isMine = (state.garden == i) or (ownerInfo and ownerInfo.userId == player.UserId)

			local spot = Instance.new("Part") -- our own, so that a far away gate does not lose its sign
			spot.Name, spot.Size, spot.Transparency, spot.Anchored = "GardenSignSpot_" .. i, Vector3.one, 1, true
			spot.CanCollide, spot.CanQuery, spot.CanTouch, spot.CastShadow = false, false, false, false
			spot.CFrame = Plots.frame(i) * CFrame.new(0, 12.6, 0)
			spot.Parent = fxFolder
			signGuis[i] = makeGateSignGui(spot, i, ownerInfo, isTaken, isMine)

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

-- A sign with a key on it, over the thing it belongs to. o: name, up, range, colours (lip, top, bottom, key = { lip, top, bottom }, bar), title, line, lineColor, click
local function showPromptSign(prompt, o)
	local anchor = prompt.Parent
	if not anchor or not anchor:IsA("BasePart") then return end
	activePromptObj = prompt
	local bb = Instance.new("BillboardGui")
	bb.Name = o.name
	bb.Adornee = anchor
	bb.StudsOffset = Vector3.new(0, o.up, 0)
	bb.Size = UDim2.new(6.8, 0, 2.2, 0)
	bb.AlwaysOnTop = false
	bb.Active = true
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.MaxDistance = o.range
	bb.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	bb.Parent = pg
	activePromptGui = bb

	local function box(parent, size, pos, anchorPoint, color, z, round)
		local f = Instance.new("Frame", parent)
		f.Size, f.Position, f.AnchorPoint = size, pos, anchorPoint
		f.BackgroundColor3, f.BorderSizePixel, f.ZIndex = color, 0, z
		Instance.new("UICorner", f).CornerRadius = UDim.new(round or 0.22, 0)
		return f
	end
	local function text(parent, words, size, pos, font, color, stroke, z)
		local t = Instance.new("TextLabel", parent)
		t.Size, t.Position, t.BackgroundTransparency = size, pos, 1
		t.Text, t.TextScaled, t.Font, t.TextColor3, t.ZIndex = words, true, font, color, z
		if stroke then UI.addTextStroke(t, stroke, P.Ink) end
		return t
	end
	local shell = box(onScreen(bb), UDim2.fromScale(0.85, 0.85), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), o.lip, 1)
	shell.Name = "PromptShell"
	UI.addStroke(shell, 2.6, P.Ink)
	local face = box(shell, UDim2.fromScale(1, 0.9), UDim2.new(), Vector2.zero, P.White, 2)
	UI.addVerticalGradient(face, o.top, o.bottom)
	UI.addGloss(face, 0.36, 0.78, 10)

	local keyShell = box(face, UDim2.fromScale(0.21, 0.72), UDim2.fromScale(0.04, 0.5), Vector2.new(0, 0.5), o.key[1], 4)
	UI.addStroke(keyShell, 2.2, P.Ink)
	local keyFace = box(keyShell, UDim2.fromScale(1, 0.88), UDim2.new(), Vector2.zero, P.White, 5)
	UI.addVerticalGradient(keyFace, o.key[2], o.key[3])
	UI.addGloss(keyFace, 0.42, 0.65, 8)
	text(keyFace, Keys.touch() and "!" or "E", UDim2.fromScale(0.9, 0.9), UDim2.fromScale(0.05, 0.05), UI.FontDisplay, P.White, 2, 7)

	text(face, o.title, UDim2.fromScale(0.7, 0.38), UDim2.fromScale(0.28, 0.1), UI.FontDisplay, P.White, 1.8, 5).TextXAlignment = Enum.TextXAlignment.Left
	text(face, o.line, UDim2.fromScale(0.7, 0.24), UDim2.fromScale(0.28, 0.48), UI.FontBody, o.lineColor, nil, 5).TextXAlignment = Enum.TextXAlignment.Left
	local barBg = box(face, UDim2.fromScale(0.68, 0.12), UDim2.fromScale(0.28, 0.78), Vector2.zero, P.ForestWell, 5, 0.5)
	UI.addStroke(barBg, 1.4, P.Ink)
	box(barBg, UDim2.fromScale(0, 1), UDim2.new(), Vector2.zero, o.bar, 6, 0.5).Name = "HoldFill"

	local btn = Instance.new("TextButton", shell)
	btn.Name = "PromptClickArea"
	btn.Size, btn.BackgroundTransparency, btn.AutoButtonColor, btn.Text, btn.ZIndex = UDim2.fromScale(1, 1), 1, false, "", 10
	btn.MouseButton1Click:Connect(o.click)
	TweenService:Create(shell, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 1) }):Play()
end

local GOLD_KEY = { P.GoldLip, UI.lighten(P.GoldFace, 0.2), P.GoldFace }
local function showCustomClaimPrompt(prompt)
	destroyActivePrompt()
	local idx = prompt:GetAttribute("GardenIndex")
	if state.garden ~= nil or not idx then return end
	if state.claimedGardens and state.claimedGardens[idx] or state.claimedOwners and state.claimedOwners[idx] then return end
	showPromptSign(prompt, {
		name = "CustomClaimPromptGui", up = 2.4, range = 45,
		lip = P.EmeraldLip, top = P.ForestBodyTop, bottom = P.ForestBodyBot, key = GOLD_KEY, bar = P.EmeraldFace,
		title = "CLAIM GARDEN #" .. idx, line = Keys.touch() and "Tap here!" or "Press [E] or Click", lineColor = P.MutedText,
		click = function() ClaimGarden:FireServer(idx, false) end,
	})
	local c = getGateCoords(idx) -- the gate glows a little
	local gate = c and c.plot:FindFirstChild("gdGate", true)
	if gate then
		local hl = Instance.new("Highlight")
		hl.Name, hl.Adornee, hl.DepthMode = "GateHoverHighlight", gate, Enum.HighlightDepthMode.Occluded
		hl.FillColor, hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency = P.EmeraldFace, 1, P.EmeraldFace, 0.1
		hl.Parent = gate
		table.insert(activePromptHighlights, hl)
	end
end

local function showCustomWaterPrompt(prompt)
	destroyActivePrompt()
	local plantId = prompt:GetAttribute("PlantId")
	if prompt:GetAttribute("OwnerUserId") ~= player.UserId or not plantId then return end
	showPromptSign(prompt, {
		name = "CustomWaterPromptGui", up = 2, range = 36,
		lip = P.TealLip, top = Color3.fromRGB(36, 98, 128), bottom = Color3.fromRGB(20, 56, 76), bar = Color3.fromRGB(98, 214, 255),
		key = { Color3.fromRGB(38, 124, 182), Color3.fromRGB(128, 224, 255), Color3.fromRGB(64, 174, 238) },
		title = "💧 WATER " .. string.upper(prompt:GetAttribute("PlantName") or "Plant"),
		line = Keys.touch() and "Tap here! (2x Growth)" or "Press [E] or Click (2x Growth)", lineColor = Color3.fromRGB(192, 238, 255),
		click = function() WaterPlant:FireServer(plantId) end,
	})
end

local askExpand -- further down
local function showExpandPrompt(prompt)
	destroyActivePrompt()
	local price = Plots.PRICES[state.rows + 1]
	if prompt:GetAttribute("OwnerUserId") ~= player.UserId or not price then return end
	showPromptSign(prompt, {
		name = "CustomExpandPromptGui", up = 3.4, range = 30,
		lip = P.GoldLip, top = P.ForestBodyTop, bottom = P.ForestBodyBot, key = GOLD_KEY, bar = P.GoldFace,
		title = "EXPAND GARDEN", line = "Two new beds for " .. price .. " nectar", lineColor = Color3.fromRGB(255, 226, 140),
		click = function() askExpand() end,
	})
end

ProximityPromptService.PromptShown:Connect(function(prompt)
	if prompt and prompt.Name == "ClaimPrompt" then
		showCustomClaimPrompt(prompt)
	elseif prompt and prompt.Name == "WaterPrompt" then
		showCustomWaterPrompt(prompt)
	elseif prompt and prompt.Name == "ExpandPrompt" then
		showExpandPrompt(prompt)
	end
end)
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "ExpandPrompt" and prompt:GetAttribute("OwnerUserId") == player.UserId then askExpand() end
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
local function confirmDialog(title, text, onYes)
	local cd = Instance.new("Frame", gui)
	cd.Size = UDim2.new(1, 0, 1, 0)
	cd.BackgroundColor3 = Color3.fromRGB(10, 16, 13)
	cd.BackgroundTransparency = 0.45
	cd.ZIndex = 90
	cd.Name = "Ask"

	local cModal = UI.makeModalWindow(cd, {
		name = "ConfirmModal",
		title = title,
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
	return cd
end

-- ============ a bigger garden ============
local asking
askExpand = function()
	local row = state.rows + 1
	local price = Plots.PRICES[row]
	if not state.garden or not price or asking and asking.Parent then return end
	local ls = player:FindFirstChild("leaderstats")
	local have = ls and ls:FindFirstChild("Nectar") and ls.Nectar.Value or 0
	if have < price then return _G.Say("You need " .. price - have .. " more nectar!", P.GoldLip, 2.6) end
	asking = confirmDialog("BIGGER GARDEN", "Open two new beds for " .. price .. " nectar? You also get " .. Plots.GIFTS[row] .. "!", function() ExpandGarden:FireServer(row) end)
end

-- the scene: weeds fly off, the fence walks back, the new beds come up one after the other
local V3 = Vector3.new
local busyUntil = {} -- [garden] = when its scene is over
local function sound(id, at, volume, speed)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Position, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = "GardenSound", V3(1, 1, 1), at, 1, true, false, false, false
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed, s.RollOffMaxDistance = "rbxassetid://" .. id, volume, speed, 90
	s.Parent = p
	p.Parent = fxFolder
	s:Play()
	Debris:AddItem(p, 4)
end
local function openRow(i, row)
	local c = getGateCoords(i)
	local new, back = c and c.plot:FindFirstChild("Row_" .. row), c and c.plot:FindFirstChild("Back")
	if not new or not back then return end
	local at, z = Plots.frame(i), Plots.rowZ(row)
	local middle = at * V3(0, 0, z)
	if (camera.CFrame.Position - middle).Magnitude > 220 then return end
	local moves, bits, rng = {}, {}, Random.new()
	local E = Enum.EasingStyle
	local function move(p, from, t, dur, style)
		local to = p.CFrame
		p.CFrame = from
		moves[#moves + 1] = { p = p, from = from, to = to, t = t, dur = dur, style = style or E.Back }
	end
	local function dust(pos, n, wide, power, green)
		for _ = 1, n do
			local p = Instance.new("Part")
			local s = rng:NextNumber(0.25, 0.7)
			p.Name, p.Size, p.Material, p.CastShadow = "GardenBit", V3(s, green and s * 0.25 or s * 0.8, s), Enum.Material.SmoothPlastic, false
			p.Color = green and Color3.fromRGB(96, 178, 62):Lerp(Color3.fromRGB(188, 214, 92), rng:NextNumber()) or Color3.fromRGB(94, 58, 36):Lerp(Color3.fromRGB(150, 100, 62), rng:NextNumber())
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			local from = pos + V3(rng:NextNumber(-wide, wide), 0.4, rng:NextNumber(-wide, wide))
			p.Position = from
			p.Parent = fxFolder
			bits[#bits + 1] = { p = p, at = from, v = V3(rng:NextNumber(-7, 7), rng:NextNumber(0.7, 1.2) * power, rng:NextNumber(-7, 7)), size = p.Size, spin = V3(rng:NextNumber(-9, 9), rng:NextNumber(-9, 9), 0), born = os.clock() }
		end
	end
	-- the wild patches that stood here
	local wild = {}
	for s = -1, 1, 2 do
		local from = RS.GardenAssets[(row - 1 + (s > 0 and 1 or 0)) % 2 == 0 and "gdWild1" or "gdWild2"]
		local p = from:Clone()
		local spot = at * CFrame.new(s * 11, 0, z)
		p.Parent = fxFolder
		wild[#wild + 1] = { p = p, spot = spot, offset = from:GetAttribute("Offset"), size = from.Size, t = s > 0 and 0.12 or 0 }
		p.CFrame = spot * CFrame.new(wild[#wild].offset)
	end
	local cues = {}
	local function cue(t, f) cues[#cues + 1] = { t = t, f = f } end
	for _, w in wild do cue(w.t + 0.28, function() dust(w.spot.Position, 20, 4.5, 26, true) dust(w.spot.Position, 14, 4.5, 20) end) end
	cue(0, function() sound("9114518577", middle, 0.7, 0.8) sound("9118598722", middle, 0.8, 0.8) end)
	-- the fence at the back walks to its new place
	local step = at:VectorToWorldSpace(V3(0, 0, -Plots.PITCH))
	for _, p in back:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Block" then
			if p.Name:find("^gdWild") then move(p, p.CFrame - V3(0, 5, 0), 1.7, 0.6) else move(p, p.CFrame + step, 0.35, 0.9, E.Quad) end
		end
	end
	-- the new row
	local fences = 0
	for _, p in new:GetChildren() do
		local q = at:PointToObjectSpace(p.Position)
		if p.Name == "gdPath" then move(p, p.CFrame - V3(0, 1.2, 0), 0.95, 0.4, E.Quad)
		elseif p.Name == "gdBed" then
			local t = q.X < 0 and 1.05 or 1.3
			local spot = p.Position
			move(p, p.CFrame - V3(0, 2.6, 0), t, 0.55)
			cue(t + 0.1, function() dust(spot, 22, 5.5, 17) sound("9118616114", spot, 0.7, 0.75) end)
		elseif p.Name == "gdFence" or p.Name == "gdPost" then
			fences += 1
			move(p, p.CFrame - V3(0, 4.6, 0), 1.35 + fences * 0.05, 0.45)
		elseif p.Name ~= "Block" and p.Name ~= "BedBlock" then -- the present falls from the sky
			move(p, p.CFrame + V3(0, 34, 0), 2.1, 0.75, E.Bounce)
			if p.Name ~= "gdSails" then
				local spot = V3(p.Position.X, Plots.GROUND, p.Position.Z)
				cue(2.38, function() dust(spot, 16, 1.6, 16) sound("9118616114", spot, 0.8, 0.6) end)
			end
		end
	end
	if i == state.garden then
		cue(2.5, function()
			_G.Say("Your garden got bigger!", P.EmeraldLip, 3)
			local s = Instance.new("Sound")
			s.SoundId, s.Volume, s.PlaybackSpeed = "rbxassetid://9113520310", 0.5, 0.85
			game:GetService("SoundService"):PlayLocalSound(s)
			Debris:AddItem(s, 5)
		end)
	end
	local start = os.clock()
	busyUntil[i] = start + 3.2
	local run
	run = RunService.Heartbeat:Connect(function(dt)
		local t = os.clock() - start
		for _, q in cues do if not q.done and t >= q.t then q.done = true q.f() end end
		for _, m in moves do
			if m.p.Parent and not m.done and t >= m.t then
				local k = (t - m.t) / m.dur
				m.done = k >= 1
				m.p.CFrame = m.done and m.to or m.from:Lerp(m.to, TweenService:GetValue(k, m.style, m.style == E.Quad and Enum.EasingDirection.InOut or Enum.EasingDirection.Out))
			end
		end
		for _, w in wild do
			local k = math.clamp((t - w.t) / 0.42, 0, 1)
			if k >= 1 then w.p.Parent = nil
			else
				local s = k < 0.35 and 1 + k * 0.3 or math.max(0.05, 1.1 * (1 - (k - 0.35) / 0.65))
				w.p.Size = w.size * s
				w.p.CFrame = w.spot * CFrame.new(0, k > 0.35 and (k - 0.35) * 6 or 0, 0) * CFrame.Angles(math.sin(t * 50) * 0.05, k * k * 2, math.cos(t * 46) * 0.05) * CFrame.new(w.offset * s)
			end
		end
		for n = #bits, 1, -1 do
			local b = bits[n]
			local age = os.clock() - b.born
			if age > 1.1 then b.p:Destroy() table.remove(bits, n)
			else
				b.v += V3(0, -60 * dt, 0)
				b.at += b.v * dt
				if b.at.Y < Plots.GROUND + 0.15 then b.at = V3(b.at.X, Plots.GROUND + 0.15, b.at.Z) b.v = V3(b.v.X * 0.5, 0, b.v.Z * 0.5) end
				b.p.CFrame = CFrame.new(b.at) * CFrame.Angles(b.spin.X * age, b.spin.Y * age, 0)
				if age > 0.7 then b.p.Size = b.size * math.max(0.05, (1.1 - age) / 0.4) end
			end
		end
		if t > 4 then
			run:Disconnect()
			for _, w in wild do w.p:Destroy() end
			for _, b in bits do b.p:Destroy() end
			for _, m in moves do if m.p.Parent then m.p.CFrame = m.to end end
		end
	end)
end
Remotes:WaitForChild("GardenOpened").OnClientEvent:Connect(openRow)

-- a gate between the camera and the player turns see-through
local faded, fade = nil, 0
local GATE_PIECES = { "gdGate", "gdGlow", "gdBunting" }
local function inTheWay()
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not head then return end
	for i = 1, NUM_GARDENS do
		local at = Plots.frame(i)
		local a, b = at:PointToObjectSpace(camera.CFrame.Position), at:PointToObjectSpace(head.Position)
		if math.abs(a.X) < 9 and math.abs(b.X) < 9 and a.Y < 16 and math.min(a.Z, b.Z) < 2.5 and math.max(a.Z, b.Z) > -2.5 and math.abs(a.Z) < 11 then
			local c = getGateCoords(i)
			return c and c.plot:FindFirstChild("Front")
		end
	end
end
local function fadeGate(dt)
	local now = inTheWay()
	if now and now ~= faded then
		if faded then for _, n in GATE_PIECES do if faded:FindFirstChild(n) then faded[n].LocalTransparencyModifier = 0 end end end
		faded, fade = now, 0
	end
	if not faded then return end
	fade = math.clamp(fade + (now and dt or -dt) * 5, 0, 1)
	for _, n in GATE_PIECES do if faded:FindFirstChild(n) then faded[n].LocalTransparencyModifier = fade * (n == "gdGlow" and 1 or 0.82) end end
	if fade == 0 and not now then faded = nil end
end

-- the little windmills turn
local mills, lookAgain = {}, 0
RunService.Heartbeat:Connect(function(dt)
	fadeGate(dt)
	lookAgain -= dt
	if lookAgain < 0 then
		lookAgain, mills = 1.5, {}
		local gardens = getGardensFolder()
		for i = 1, NUM_GARDENS do
			local row = gardens and gardens:FindFirstChild("Garden_" .. i) and gardens["Garden_" .. i]:FindFirstChild("Row_5")
			local sails = row and row:FindFirstChild("gdSails")
			local hub = Plots.frame(i) * CFrame.new(0, 5, 60.5)
			if sails and (camera.CFrame.Position - hub.Position).Magnitude < 170 then mills[#mills + 1] = { i = i, p = sails, hub = hub, offset = CFrame.new(sails:GetAttribute("Offset")) } end
		end
	end
	for _, m in mills do
		if os.clock() > (busyUntil[m.i] or 0) then m.p.CFrame = m.hub * CFrame.Angles(0, 0, os.clock() * 0.9) * m.offset end
	end
end)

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

local function spawnBoundaryFrame() -- a green frame around every bed
	clearBoundaryStrips()
	local at, w, d = Plots.frame(state.garden), Plots.HALF_X + 0.8, Plots.HALF_Z + 0.8
	for _, bed in ipairs(Plots.beds(state.rows)) do
		for s = -1, 1, 2 do
			for _, q in ipairs({ { 0, s * d, w * 2 + 0.3, 0.3 }, { s * w, 0, 0.3, d * 2 + 0.3 } }) do
				local strip = Instance.new("Part")
				strip.Name, strip.Size, strip.Color, strip.Material, strip.Transparency = "PlacementBoundStrip", Vector3.new(q[3], 0.22, q[4]), P.EmeraldFace, Enum.Material.Neon, 0.3
				strip.Anchored, strip.CanCollide, strip.CanQuery, strip.CanTouch, strip.CastShadow = true, false, false, false, false
				strip.CFrame = at * CFrame.new(bed.x + q[1], Plots.SOIL + 0.16, bed.z + q[2])
				strip.Parent = fxFolder
				table.insert(boundaryStrips, strip)
			end
		end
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
	return state.garden ~= nil and Plots.inBed(state.rows, Plots.toPlot(state.garden, pos))
end
local function tooClose(pos, plantName)
	local x, z = Plots.toPlot(state.garden, pos)
	return Plots.tooClose(state.plants, x, z, Prog.getRadius(plantName), Prog.getRadius)
end
local function validSpot(pos)
	return inBounds(pos) and not tooClose(pos, placing)
end
local function aimAt(x, y) -- where on the soil somebody points
	if not state.garden then return end
	local ray = camera:ScreenPointToRay(x, y) -- the mouse does not count the top bar
	local down = ray.Direction.Y
	local t = down < -0.02 and (Plots.GROUND + Plots.SOIL - ray.Origin.Y) / down
	return t and t > 0 and t < 400 and ray.Origin + ray.Direction * t or nil
end

local placingSince = 0
local function startPlacing(plantName)
	placingSince = os.clock()
	if state.garden == nil then
		dim.Visible = false
		showInfoToast("Claim a garden first!")
		return
	end
	if not Plots.free(state.plants, state.rows, Prog.getRadius(plantName), Prog.getRadius, 0, 0) then
		dim.Visible = false
		showInfoToast(Plots.PRICES[state.rows + 1] and "No room for it! Expand your garden." or "Your garden is full!")
		return
	end
	stopPlacing()
	placing = plantName
	local info = Prog.PLANTS[plantName] or {}
	local r = Prog.getRadius(plantName)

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
		if pl.s then
			local er = Prog.getRadius(pl.plant)
			local ring = Instance.new("Part")
			ring.Name = "ExistingPlantRing"
			ring.Anchored = true; ring.CanCollide = false; ring.CanQuery = false
			ring.Shape = Enum.PartType.Cylinder
			ring.Size = Vector3.new(0.12, er * 2, er * 2)
			ring.Color = Color3.fromRGB(255, 190, 80)
			ring.Material = Enum.Material.Neon
			ring.Transparency = 0.65
			ring.CFrame = CFrame.new(Plots.toWorld(state.garden, pl.s, pl.d) + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
			ring.Parent = workspace
			table.insert(existingRings, ring)
		end
	end

	spawnBoundaryFrame()

	hint = Instance.new("ScreenGui"); hint.Name = "PlaceHint"; hint.Enabled = player:GetAttribute("PipStep") ~= 3; hint.IgnoreGuiInset = true; hint.Parent = pg
	makeCartoonBanner(hint, Keys.touch() and "Tap your garden to plant " .. plantName or "Plant " .. plantName .. " in your garden  (right click: cancel)")
	dim.Visible = false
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
	local hit = aimAt(mouse.X, mouse.Y)
	if hit then
		local ok = validSpot(hit)
		local col = ok and (Prog.PLANTS[placing].color or Color3.fromRGB(120, 200, 120)) or Color3.fromRGB(220, 60, 60)
		ghost.Position = hit + Vector3.new(0, 1.2, 0)
		ghost.Color = col
		ghostRing.CFrame = CFrame.new(hit + Vector3.new(0, 0.14, 0)) * CFrame.Angles(0, 0, math.rad(90))
		ghostRing.Color = col
	end
end)

local function plantAt(x, y)
	do
		local hit = aimAt(x, y)
		if hit and inBounds(hit) then
			if tooClose(hit, placing) then
				if hint then
					local lbl = hint:FindFirstChild("HintLabel", true)
					if lbl then
						lbl.Text = "Too close to another plant!"
						lbl.TextColor3 = Color3.fromRGB(255, 165, 165)
					end
				end
				return
			end
			local pos, pn = hit, placing
			stopPlacing()
			PlantSeed:FireServer(pn, pos.X, pos.Z)
		elseif hit then
			if hint then
				local lbl = hint:FindFirstChild("HintLabel", true)
				if lbl then
					lbl.Text = (Keys.touch() and "Tap" or "Click") .. " on the soil in your garden!"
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
					showInfoToast("Claim a garden first!")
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

	if haveGarden and activePromptObj then -- the claiming is over, and a plant that just got water does not ask for more
		local done = activePromptObj.Name == "ClaimPrompt"
		if activePromptObj.Name == "WaterPrompt" then
			for _, pl in ipairs(state.plants) do
				if pl.id == activePromptObj:GetAttribute("PlantId") and (pl.wateredLeft or 0) > 5 then done = true end
			end
		end
		if done then destroyActivePrompt() end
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

			makeCartoonBanner(claimHintGui, Keys.touch() and "Tap a glowing garden sign to claim it" or "Press [E] at a glowing garden gate")
		end
		if not hintSeen then -- only for a moment, the signs themselves glow
			hintSeen, claimHintGui.Enabled = true, true
			task.delay(7, function() claimHintGui.Enabled = false end)
		end
	elseif claimHintGui then
		claimHintGui.Enabled = false
	end
end

player:GetAttributeChangedSignal("PipStep"):Connect(function() updateClaimUI() end)

local Looks = require(RS:WaitForChild("PlantLooks"))
local SoundService = game:GetService("SoundService")
local function rgbDeep(c) -- white letters have to stay readable on it
	local h, s = c:ToHSV()
	return Color3.fromHSV(h, math.max(s, 0.7), 0.72)
end
GardenSync.OnClientEvent:Connect(function(data)
	if not data or data.openPicker then return end
	state.seeds = data.seeds or {}
	state.pieces = data.pieces or {}
	state.plants = data.plants or {}
	state.garden = data.garden
	state.rows = data.rows or 1
	state.unlocked = data.unlocked or {}
	state.claimedGardens = data.claimedGardens or {}
	state.claimedOwners = data.claimedOwners or {}

	if dim.Visible then
		buildGrid()
	end

	refreshWorldGateVisuals()
	updateClaimUI()

	if data.rare then -- the seed became something special
		local r = data.rare
		local gift = r.size and Looks.Size[r.size].text
		_G.Say(Looks.title(r.size, r.shiny, r.plant) .. "!" .. (gift and " " .. gift or ""), r.shiny and rgbDeep(Looks.color(r.size, r.shiny)) or rgbDeep(Looks.Size[r.size].color), 4)
		local s = Instance.new("Sound")
		s.SoundId, s.Volume, s.PlaybackSpeed = "rbxassetid://9113520310", 0.5, r.shiny and 0.8 or 0.95
		SoundService:PlayLocalSound(s)
	end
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
