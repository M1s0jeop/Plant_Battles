-- CombatCoreClient: combat HUD, the mouse button for the main weapon (WeaponMoves), Dash (C) and Block/Parry (V) (GuardMoves),
-- Delayed-Trail Health Bar, Tactile Keycap Strip, Floating Damage Numbers, Camera Shake & Combo Counter.

local Players = game:GetService("Players")
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local Debris = game:GetService("Debris")

local localPlayer = Players.LocalPlayer
local char = script.Parent
local root = char:WaitForChild("HumanoidRootPart")
local hum = char:WaitForChild("Humanoid")
local camera = workspace.CurrentCamera
local playerGui = localPlayer:WaitForChild("PlayerGui")

local Abilities = RS:WaitForChild("Abilities")
local CombatAction = Abilities:WaitForChild("CombatAction")
local CombatEvent = Abilities:WaitForChild("CombatEvent")
local UI = require(RS:WaitForChild("PlantUIKit"))
local Coco = require(RS:WaitForChild("CocoMoves"))
local Weapons = require(RS:WaitForChild("WeaponMoves"))
local Guard = require(RS:WaitForChild("GuardMoves"))
local FX = require(RS:WaitForChild("BossFX"))
local P = UI.Palette

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)

local COMBO_WINDOW = 3.2
local DASH_SPEED = 78
local DASH_DURATION = 0.20

local blocking = false
local dashLastUsed = -10
local dashCooldown = 2.4
local parryEmpoweredUntil = 0
local currentPosture = 0

local comboHits = 0
local comboDmg = 0
local comboExpiresAt = 0
local cameraTrauma = 0

-- ============================================================
-- HELPERS
-- ============================================================

local function getPrimaryPlantColor()
	local id = _G.EquippedAbilities and _G.EquippedAbilities[1]
	if id and _G.AbilityRegistry then
		for _, ab in ipairs(_G.AbilityRegistry) do
			if ab.id == id and ab.color then
				return ab.color
			end
		end
	end
	return Color3.fromRGB(72, 224, 138)
end

local function isBusyAimingOrPlacing()
	if _G.MenuOpen or _G.GrappleActive then return true end
	if workspace:FindFirstChild("PlantGhost") then return true end
	for _, previewName in ipairs({ "PetalWaltzAimPreview", "WalnutRamAimPreview", "RubyRipAimPreview", "ShadowClonePreview" }) do
		if workspace:FindFirstChild(previewName) then
			return true
		end
	end
	if char:GetAttribute("CannonForm") or char:GetAttribute("FlytrapForm") or char:GetAttribute("SunForm") or char:GetAttribute("WatermelonMachinegunActive") then return true end
	return false
end

local function getFlatLookDir()
	local there = UIS.flat(char, 22) -- on a phone: at the enemy next to you
	if there then return there end
	local look = camera and camera.CFrame.LookVector or root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then
		flat = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	return (flat.Magnitude > 0.01) and flat.Unit or Vector3.new(0, 0, -1)
end

local function getDashDir()
	if hum and hum.MoveDirection.Magnitude > 0.1 then
		local flat = Vector3.new(hum.MoveDirection.X, 0, hum.MoveDirection.Z)
		if flat.Magnitude > 0.01 then
			return flat.Unit
		end
	end
	return UIS.touch() and (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit or getFlatLookDir()
end

-- ============================================================
-- HUD: CLASSIC CARTOON HP BAR, 3-CHIP CONTROLS, POSTURE & COMBO
-- ============================================================

local existingGui = playerGui:FindFirstChild("CombatJuiceGui")
if existingGui then existingGui:Destroy() end

local juiceGui = Instance.new("ScreenGui")
juiceGui.Name = "CombatJuiceGui"
juiceGui.ResetOnSpawn = true
juiceGui.IgnoreGuiInset = true
juiceGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
juiceGui.DisplayOrder = 18
juiceGui.Parent = playerGui

-- Fullscreen edge flash overlay (crimson hit / cyan-gold parry)
local flashFrame = Instance.new("Frame")
flashFrame.Size = UDim2.new(1, 0, 1, 0)
flashFrame.BackgroundTransparency = 1
flashFrame.BorderSizePixel = 0
flashFrame.Parent = juiceGui

local flashStroke = Instance.new("UIStroke", flashFrame)
flashStroke.Thickness = 8
flashStroke.Transparency = 1

local function triggerScreenFlash(color, startAlpha, duration)
	flashStroke.Color = color
	flashStroke.Transparency = startAlpha
	TweenService:Create(flashStroke, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Transparency = 1,
	}):Play()
end

-- Container scaled cleanly with ActionDock via settings.hudScale
local combatCluster = Instance.new("Frame")
combatCluster.Name = "CombatHudCluster"
combatCluster.Size = UDim2.new(0, 444, 0, 200)
combatCluster.AnchorPoint = Vector2.new(0.5, 1)
combatCluster.Position = UDim2.new(0.5, 0, 1, -10)
combatCluster.BackgroundTransparency = 1
combatCluster.BorderSizePixel = 0
combatCluster.ClipsDescendants = false
combatCluster.Parent = juiceGui

local combatScale = Instance.new("UIScale", combatCluster)

-- Compact Glossy Cartoon Health Bar (6px above 104px Action Dock)
local hpBarFrame = Instance.new("Frame")
hpBarFrame.Name = "PlayerHealthBar"
hpBarFrame.Size = UDim2.new(0, 444, 0, 24)
hpBarFrame.AnchorPoint = Vector2.new(0.5, 1)
hpBarFrame.Position = UDim2.new(0.5, 0, 1, -131) -- the mana bar is below it (SprintClient)
hpBarFrame.BackgroundColor3 = P.ForestWell
hpBarFrame.BackgroundTransparency = 0
hpBarFrame.BorderSizePixel = 0
hpBarFrame.ZIndex = 10
hpBarFrame.Parent = combatCluster
UI.addCorner(hpBarFrame, 12)
UI.addStroke(hpBarFrame, 2.8, P.Ink)

local hpTrack = Instance.new("Frame", hpBarFrame)
hpTrack.Size = UDim2.new(1, 0, 1, 0)
hpTrack.BackgroundTransparency = 1
hpTrack.ClipsDescendants = true
hpTrack.ZIndex = 11
UI.addCorner(hpTrack, 11)

local hpInnerShadow = Instance.new("Frame", hpTrack)
hpInnerShadow.Size = UDim2.new(1, 0, 0, 4)
hpInnerShadow.BackgroundColor3 = P.DropShadow
hpInnerShadow.BackgroundTransparency = 0.55
hpInnerShadow.BorderSizePixel = 0
hpInnerShadow.ZIndex = 11

local ghostFill = Instance.new("Frame", hpTrack)
ghostFill.Name = "GhostFill"
ghostFill.Size = UDim2.new(1, 0, 1, 0)
ghostFill.BackgroundColor3 = P.White
ghostFill.BackgroundTransparency = 0.28
ghostFill.BorderSizePixel = 0
ghostFill.ZIndex = 12
UI.addCorner(ghostFill, 11)

local hpFill = Instance.new("Frame", hpTrack)
hpFill.Name = "HealthFill"
hpFill.Size = UDim2.new(1, 0, 1, 0)
hpFill.BackgroundColor3 = P.White
hpFill.BorderSizePixel = 0
hpFill.ZIndex = 13
UI.addCorner(hpFill, 11)

local hpGrad = Instance.new("UIGradient", hpFill)
hpGrad.Color = UI.toneSeq(Color3.fromRGB(108, 244, 142), P.EmeraldFace)
hpGrad.Rotation = 90
UI.addGloss(hpFill, 0.45, 0.58, 10)

local hpContentRow = Instance.new("Frame", hpBarFrame)
hpContentRow.Size = UDim2.new(1, 0, 1, 0)
hpContentRow.BackgroundTransparency = 1
hpContentRow.ZIndex = 16

local hpRowLayout = Instance.new("UIListLayout", hpContentRow)
hpRowLayout.FillDirection = Enum.FillDirection.Horizontal
hpRowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
hpRowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
hpRowLayout.Padding = UDim.new(0, 6)
hpRowLayout.SortOrder = Enum.SortOrder.LayoutOrder

local heartImg = UI.makeIcon(hpContentRow, UI.Icons.heart, UDim2.new(0, 18, 0, 18), nil, nil, 16)
heartImg.LayoutOrder = 1

local hpLabel = Instance.new("TextLabel", hpContentRow)
hpLabel.Name = "HealthText"
hpLabel.LayoutOrder = 2
hpLabel.Size = UDim2.new(0, 0, 1, 0)
hpLabel.AutomaticSize = Enum.AutomaticSize.X
hpLabel.BackgroundTransparency = 1
hpLabel.Font = UI.FontDisplay
hpLabel.TextSize = 15
hpLabel.TextColor3 = P.White
hpLabel.Text = "100 / 100 HP"
hpLabel.ZIndex = 16
UI.addTextStroke(hpLabel, 2.0, P.Ink)

local lastKnownFrac = 1
local function syncHealthBar(instant)
	local shell = char:GetAttribute("CoconutShield") -- inside the coconut: your real health is kept there meanwhile
	local maxHP = math.max(1, hum.MaxHealth - (shell and hum.MaxHealth > 100000 and 100000 or 0))
	local curHP = math.clamp(shell or hum.Health, 0, maxHP)
	local frac = curHP / maxHP
	hpLabel.Text = string.format("%d / %d HP", math.ceil(curHP), math.round(maxHP))

	local colA, colB
	if frac > 0.5 then
		colA, colB = Color3.fromRGB(112, 246, 146), P.EmeraldFace
	elseif frac > 0.25 then
		colA, colB = Color3.fromRGB(255, 224, 92), P.GoldFace
	else
		colA, colB = Color3.fromRGB(255, 114, 122), P.CrimsonFace
	end
	if shell then colA, colB = Color3.fromRGB(255, 252, 240), Color3.fromRGB(226, 200, 160) end -- white as coconut: the next hit does nothing
	hpGrad.Color = UI.toneSeq(colA, colB)

	if instant then
		hpFill.Size = UDim2.new(frac, 0, 1, 0)
		ghostFill.Size = UDim2.new(frac, 0, 1, 0)
	else
		TweenService:Create(hpFill, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.new(frac, 0, 1, 0),
		}):Play()
		if frac < lastKnownFrac then
			task.delay(0.14, function()
				TweenService:Create(ghostFill, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = UDim2.new(lastKnownFrac, 0, 1, 0),
				}):Play()
			end)
		else
			ghostFill.Size = UDim2.new(frac, 0, 1, 0)
		end
	end
	lastKnownFrac = frac
end

syncHealthBar(true)
hum.HealthChanged:Connect(function() syncHealthBar(false) end)
hum:GetPropertyChangedSignal("MaxHealth"):Connect(function() syncHealthBar(false) end)
char:GetAttributeChangedSignal("CoconutShield"):Connect(function() syncHealthBar(false) end)

-- As a flytrap you have 100 health more: the bar swells with it
local trapped = false
char:GetAttributeChangedSignal("FlytrapForm"):Connect(function()
	local form = char:GetAttribute("FlytrapForm")
	local on = form == "chew" or form == "form"
	if on == trapped then return end
	trapped = on
	TweenService:Create(hpBarFrame, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UIS.touch() and UDim2.new(0, on and 350 or 300, 0, on and 28 or 24) or on and UDim2.new(0, 560, 0, 29) or UDim2.new(0, 444, 0, 24),
	}):Play()
	TweenService:Create(hpLabel, TweenInfo.new(0.3), { TextSize = on and 19 or 15 }):Play()
	heartImg.Image = on and UI.AbilityIcons.flytrap or UI.Icons.heart
	heartImg.Size = on and UDim2.new(0, 26, 0, 26) or UDim2.new(0, 18, 0, 18)
end)

-- 4-Chip Chunky Cartoon Combat Control Strip (Y = -161, toggleable in Settings)
local controlsStrip = Instance.new("Frame")
controlsStrip.Name = "CombatControlsPill"
controlsStrip.Size = UDim2.new(0, 520, 0, 28)
controlsStrip.AnchorPoint = Vector2.new(0.5, 1)
controlsStrip.Position = UDim2.new(0.5, 0, 1, -161)
controlsStrip.BackgroundTransparency = 1
controlsStrip.Parent = combatCluster

local stripLayout = Instance.new("UIListLayout", controlsStrip)
stripLayout.FillDirection = Enum.FillDirection.Horizontal
stripLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
stripLayout.VerticalAlignment = Enum.VerticalAlignment.Center
stripLayout.Padding = UDim.new(0, 6)

local function makeControlChip(width, keyText, actionText, badgeFace)
	local chip = Instance.new("Frame", controlsStrip)
	chip.Size = UDim2.new(0, width, 0, 28)
	chip.BackgroundColor3 = P.ForestWell
	chip.BorderSizePixel = 0
	chip.ZIndex = 10
	UI.addCorner(chip, 9)
	UI.addStroke(chip, 2.4, P.Ink)

	local face = Instance.new("Frame", chip)
	face.Size = UDim2.new(1, 0, 1, -3)
	face.BackgroundColor3 = P.White
	face.BorderSizePixel = 0
	face.ClipsDescendants = true
	face.ZIndex = 11
	UI.addCorner(face, 9)
	local faceGrad = UI.addVerticalGradient(face, P.ForestBodyTop, P.ForestBodyBot)

	local fill = Instance.new("Frame", face)
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.BackgroundColor3 = badgeFace
	fill.BackgroundTransparency = 0.35
	fill.BorderSizePixel = 0
	fill.ZIndex = 12
	UI.addCorner(fill, 8)

	local badgeW = (#keyText > 2) and 40 or 22
	local keyBadge = Instance.new("TextLabel", face)
	keyBadge.Size = UDim2.new(0, badgeW, 0, 18)
	keyBadge.Position = UDim2.new(0, 5, 0.5, 0)
	keyBadge.AnchorPoint = Vector2.new(0, 0.5)
	keyBadge.BackgroundColor3 = badgeFace
	keyBadge.BorderSizePixel = 0
	keyBadge.Font = UI.FontDisplay
	keyBadge.TextSize = 11
	keyBadge.TextColor3 = P.White
	keyBadge.Text = keyText
	keyBadge.ZIndex = 14
	UI.addCorner(keyBadge, 6)
	UI.addStroke(keyBadge, 1.8, P.Ink)
	UI.addTextStroke(keyBadge, 1.5, P.Ink)

	local labelX = badgeW + 9
	local lbl = Instance.new("TextLabel", face)
	lbl.Size = UDim2.new(1, -(labelX + 5), 1, 0)
	lbl.Position = UDim2.new(0, labelX, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = UI.FontDisplay
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = P.White
	lbl.Text = actionText
	lbl.ZIndex = 14
	UI.addTextStroke(lbl, 1.6, P.Ink)
	Instance.new("UITextSizeConstraint", lbl).MaxTextSize = 12

	return { frame = chip, face = face, faceGrad = faceGrad, fill = fill, keyBadge = keyBadge, label = lbl }
end

local attackChip = makeControlChip(112, "LMB", "COMBO", P.EmeraldFace)
local dashChip = makeControlChip(122, "C", "DASH READY", P.SkyFace)
local parryChip = makeControlChip(136, "V", "PARRY / BLOCK", P.GoldFace)
makeControlChip(118, "SHIFT", "SPRINT", P.BerryFace)

-- Guard Posture Bar
local postureBg = Instance.new("Frame", combatCluster)
postureBg.Size = UDim2.new(0, 260, 0, 11)
postureBg.AnchorPoint = Vector2.new(0.5, 1)
postureBg.Position = UDim2.new(0.5, 0, 1, -195)
postureBg.BackgroundColor3 = P.ForestWell
postureBg.BorderSizePixel = 0
postureBg.Visible = false
postureBg.ClipsDescendants = true
UI.addCorner(postureBg, 99)
UI.addStroke(postureBg, 2.4, P.Ink)

local postureFill = Instance.new("Frame", postureBg)
postureFill.Size = UDim2.new(0, 0, 1, 0)
postureFill.BackgroundColor3 = P.GoldFace
postureFill.BorderSizePixel = 0
UI.addCorner(postureFill, 99)

local activeSettings = UI.getSettings()
local function applyCombatSettings(s)
	activeSettings = s
	combatScale.Scale = s.hudScale
	local phone = UIS.touch()
	controlsStrip.Visible = s.showCombatHints and not phone
	postureBg.Position = UDim2.new(0.5, 0, 1, phone and -57 or s.showCombatHints and -195 or -163)
	hpBarFrame.Position = UDim2.new(0.5, 0, 1, phone and -25 or -131) -- the mana bar is below it (SprintClient)
	if not trapped then hpBarFrame.Size = UDim2.new(0, phone and 300 or 444, 0, 24) end
	if phone then -- between the thumbstick and the buttons
		local k = UIS.screen()
		combatScale.Scale = 0.8 * k
		combatCluster.Position = UDim2.new(0.5, -72 * k, 1, -5 * k)
	else combatCluster.Position = UDim2.new(0.5, 0, 1, -10) end
end
applyCombatSettings(activeSettings)
UIS.Changed:Connect(function() applyCombatSettings(activeSettings) end)
local settingsConn = UI.onSettingsChanged(applyCombatSettings)

-- Bold Cartoon Combo Counter (middle-right)
local comboCard = Instance.new("Frame", juiceGui)
comboCard.Name = "ComboCounter"
comboCard.Size = UDim2.new(0, 236, 0, 90)
comboCard.AnchorPoint = Vector2.new(1, 0.5)
local comboSize = Instance.new("UIScale", comboCard)
local function placeCombo() -- left of the WEAPONS and SKINS buttons
	local k = UIS.touch() and UIS.screen() or nil
	comboSize.Scale = k and 0.5 * k or 1
	comboCard.Position = UDim2.new(1, -(localPlayer:GetAttribute("SideWidth") or 88), k and 0 or 0.44, k and 148 * k or 0)
end
placeCombo()
UIS.Changed:Connect(placeCombo)
local comboConn = localPlayer:GetAttributeChangedSignal("SideWidth"):Connect(placeCombo)
comboCard.BackgroundColor3 = P.ForestWell
comboCard.BorderSizePixel = 0
comboCard.Visible = false
UI.addCorner(comboCard, 16)
UI.addStroke(comboCard, 3.2, P.Ink)

local comboFace = Instance.new("Frame", comboCard)
comboFace.Size = UDim2.new(1, 0, 1, -5)
comboFace.BackgroundColor3 = P.White
comboFace.BorderSizePixel = 0
comboFace.ZIndex = 11
UI.addCorner(comboFace, 16)
local comboGrad = UI.addVerticalGradient(comboFace, P.ForestBodyTop, P.ForestBodyBot)
UI.addGloss(comboFace, 0.36, 0.72, 16)

local comboTitle = Instance.new("TextLabel", comboFace)
comboTitle.Size = UDim2.new(1, -18, 0, 38)
comboTitle.Position = UDim2.new(0, 9, 0, 6)
comboTitle.BackgroundTransparency = 1
comboTitle.Font = UI.FontDisplay
comboTitle.TextScaled = true
comboTitle.TextXAlignment = Enum.TextXAlignment.Right
comboTitle.Text = "0 HIT"
comboTitle.TextColor3 = P.GoldFace
comboTitle.ZIndex = 13
UI.addTextStroke(comboTitle, 2.4, P.Ink)
Instance.new("UITextSizeConstraint", comboTitle).MaxTextSize = 32

local comboSub = Instance.new("TextLabel", comboFace)
comboSub.Size = UDim2.new(1, -18, 0, 20)
comboSub.Position = UDim2.new(0, 9, 0, 44)
comboSub.BackgroundTransparency = 1
comboSub.Font = UI.FontDisplay
comboSub.TextScaled = true
comboSub.TextXAlignment = Enum.TextXAlignment.Right
comboSub.Text = "0 TOTAL DMG"
comboSub.TextColor3 = P.White
comboSub.ZIndex = 13
UI.addTextStroke(comboSub, 1.8, P.Ink)
Instance.new("UITextSizeConstraint", comboSub).MaxTextSize = 15

local timerBg = Instance.new("Frame", comboFace)
timerBg.Size = UDim2.new(1, -18, 0, 8)
timerBg.Position = UDim2.new(0, 9, 1, -14)
timerBg.BackgroundColor3 = P.ForestWell
timerBg.BorderSizePixel = 0
timerBg.ClipsDescendants = true
timerBg.ZIndex = 13
UI.addCorner(timerBg, 99)
UI.addStroke(timerBg, 1.8, P.Ink)

local timerFill = Instance.new("Frame", timerBg)
timerFill.Size = UDim2.new(1, 0, 1, 0)
timerFill.BackgroundColor3 = P.GoldFace
timerFill.BorderSizePixel = 0
timerFill.ZIndex = 14
UI.addCorner(timerFill, 99)

-- ============================================================
-- FLOATING POPUPS, SLASH VFX & ARM ANIMATION
-- ============================================================

local function spawnLocalPopup(worldPos, text, color, scaleSize, driftY)
	local anchor = Instance.new("Part")
	anchor.Name = "CombatPopup"
	anchor.Size = Vector3.new(0.15, 0.15, 0.15)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Position = worldPos + Vector3.new(math.random(-14, 14) / 10, 1.8 + math.random(0, 8) / 10, math.random(-14, 14) / 10)
	anchor.Parent = workspace

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, scaleSize * 3.8, 0, scaleSize)
	bb.AlwaysOnTop = true
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.Text = text
	lbl.TextColor3 = color
	lbl.TextStrokeTransparency = 0.15
	lbl.TextStrokeColor3 = Color3.fromRGB(20, 14, 10)
	lbl.Parent = bb

	TweenService:Create(anchor, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = anchor.Position + Vector3.new(0, driftY or 3.0, 0),
	}):Play()
	TweenService:Create(lbl, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(anchor, 0.8)
end

local function spawnHitSparks(pos, color, strong) -- somebody was hit by something
	FX.flare(pos, color, strong and 5 or 3, 0.14)
	FX.burst(pos, strong and 8 or 4, { tex = "glow", color = { color, Color3.new(1, 1, 1) }, size = { { 0, strong and 0.5 or 0.34 }, { 1, 0 } }, life = { 0.18, 0.4 }, speed = { 8, strong and 26 or 18 }, drag = 5, accel = Vector3.new(0, -20, 0), glow = 3 })
end

local lastBlow = 0 -- when you last attacked
local attack = Weapons.control(char, {
	dir = getFlatLookDir,
	color = getPrimaryPlantColor,
	busy = function()
		return blocking or hum.Health <= 0 or isBusyAimingOrPlacing() or char:GetAttribute("VineRooted") or char:GetAttribute("RubyRooted") or char:GetAttribute("WalnutStunned") or char:GetAttribute("CombatStunned")
	end,
	power = function() -- the strong blow after a perfect parry is used up
		local on = tick() < parryEmpoweredUntil
		parryEmpoweredUntil = 0
		return on
	end,
})

-- ============================================================
-- INPUTS: LMB (M1), C (DASH), V (BLOCK / PERFECT PARRY)
-- ============================================================

UIS.InputBegan:Connect(function(input, gp)
	if gp or UIS:GetFocusedTextBox() then return end
	if hum.Health <= 0 or not char.Parent then return end

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if not isBusyAimingOrPlacing() then attack.press() end -- hold it to go on
	elseif char:GetAttribute("FlytrapForm") or char:GetAttribute("SunForm") or char:GetAttribute("CannonForm") then
		return -- no arms and legs to dash and block with, or both hands on the cannon
	elseif input.KeyCode == Enum.KeyCode.C then
		CombatAction:FireServer("Dash", getDashDir(), getPrimaryPlantColor())
	elseif input.KeyCode == Enum.KeyCode.V then
		if not blocking then
			blocking = true
			Guard.stand(char, true)
			CombatAction:FireServer("BlockStart")
		end
	end
end)

local function letDown()
	if not blocking then return end
	blocking = false
	Guard.stand(char, false)
	CombatAction:FireServer("BlockEnd")
end
UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then attack.release() end
	if input.KeyCode == Enum.KeyCode.V then letDown() end
end)
UIS.WindowFocusReleased:Connect(function()
	attack.stop()
	letDown()
end)

-- ============================================================
-- SERVER EVENTS
-- ============================================================

CombatEvent.OnClientEvent:Connect(function(evType, a, b, c, d, e, f, g, h)
	if evType == "DamagePopup" then
		local pos, dmg, tier, attackerUserId, victimModel = a, b, c, d, e
		local col = Color3.fromRGB(255, 255, 255)
		local sz = 36
		local text = "-" .. tostring(dmg)
		local drift = 3.0
		if tier == "CRIT" then
			col = Color3.fromRGB(255, 210, 65)
			sz = 52
			text = "-" .. tostring(dmg) .. "!"
			drift = 4.2
		elseif tier == "HEAVY" then
			col = Color3.fromRGB(255, 165, 65)
			sz = 44
			drift = 3.5
		elseif tier == "DOT" then
			col = Color3.fromRGB(190, 145, 255)
			sz = 26
			drift = 2.2
		end
		if activeSettings.damagePopups then
			spawnLocalPopup(pos, text, col, sz, drift)
		end
		if tier ~= "DOT" then
			if attackerUserId == localPlayer.UserId and tick() - lastBlow < 0.5 then
				Weapons.hit(char, pos, tier ~= "NORMAL")
			else
				spawnHitSparks(pos, col, tier ~= "NORMAL")
			end
		end

		if attackerUserId == localPlayer.UserId then
			local now = tick()
			if now < comboExpiresAt then
				comboHits += 1
				comboDmg += dmg
			else
				comboHits = 1
				comboDmg = dmg
			end
			comboExpiresAt = now + COMBO_WINDOW
			comboCard.Visible = true
			comboTitle.Text = tostring(comboHits) .. " HIT COMBO!"
			comboSub.Text = tostring(comboDmg) .. " TOTAL DMG"

			local tierCol = (comboHits >= 20 and Color3.fromRGB(238, 84, 156))
				or (comboHits >= 10 and Color3.fromRGB(255, 148, 48))
				or (comboHits >= 5 and P.GoldFace)
				or P.EmeraldFace
			comboTitle.TextColor3 = P.White
			comboCard.BackgroundColor3 = UI.darken(tierCol, 0.45)
			comboGrad.Color = UI.toneSeq(UI.lighten(tierCol, 0.14), UI.darken(tierCol, 0.72))
			timerFill.BackgroundColor3 = P.GoldFace

			comboCard.Size = UDim2.new(0, 250, 0, 96)
			TweenService:Create(comboCard, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Size = UDim2.new(0, 236, 0, 90),
			}):Play()

			cameraTrauma = math.min(1, cameraTrauma + (tier == "CRIT" and 0.68 or tier == "HEAVY" and 0.40 or tier == "NORMAL" and 0.22 or 0.06))
		elseif victimModel == char then
			cameraTrauma = math.min(1, cameraTrauma + 0.30)
			triggerScreenFlash(Color3.fromRGB(240, 72, 92), 0.35, 0.25)
		end
	elseif evType == "M1VFX" then
		if a == char then lastBlow = tick() end
		if f then Coco.swing(a, b, c) -- f: Coconut Slam gloves are on
		elseif a ~= char then Weapons.swing(a, b, c, g, e, h) end -- your own swing was there the moment you clicked
	elseif evType == "Shot" then
		if b == char then lastBlow = tick() + 0.6 end
		Weapons.shot(a, b, c, d, e, f)
	elseif evType == "ShotEnd" then
		Weapons.shotEnd(a, b, c, d)
	elseif evType == "Wand" then
		Weapons.wand(a, b)
	elseif evType == "WandTick" then
		Weapons.wandTick(a, b, c)
	elseif evType == "DashConfirm" then
		local dir, cd = a, b
		dashLastUsed = tick()
		dashCooldown = cd or 2.4
		local r = char:FindFirstChild("HumanoidRootPart") or root
		if r then
			local oldBV = r:FindFirstChild("CombatDashVel")
			if oldBV then oldBV:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "CombatDashVel"
			bv.MaxForce = Vector3.new(1e5, 0, 1e5)
			bv.P = 14000
			bv.Velocity = dir * DASH_SPEED
			bv.Parent = r
			Debris:AddItem(bv, DASH_DURATION)
		end
		local baseFOV = camera.FieldOfView
		TweenService:Create(camera, TweenInfo.new(0.08), { FieldOfView = math.clamp(baseFOV + 5, 65, 90) }):Play()
		task.delay(DASH_DURATION, function()
			TweenService:Create(camera, TweenInfo.new(0.20), { FieldOfView = baseFOV }):Play()
		end)
	elseif evType == "DashVFX" then
		Guard.dash(a, b)
	elseif evType == "DodgeSuccess" then
		spawnLocalPopup(a, "⚡ DODGE!", Color3.fromRGB(130, 245, 255), 40, 3.2)
		if b == localPlayer.UserId then
			triggerScreenFlash(Color3.fromRGB(82, 196, 255), 0.32, 0.28)
		end
	elseif evType == "ParrySuccess" then
		spawnLocalPopup(a, "⚔️ PARRY!", Color3.fromRGB(255, 225, 95), 50, 4.0)
		local who = b and Players:GetPlayerByUserId(b)
		if who and who.Character then Guard.parry(who.Character) end
		if b == localPlayer.UserId then
			dashLastUsed = -10
			cameraTrauma = math.min(1, cameraTrauma + 0.55)
			triggerScreenFlash(Color3.fromRGB(255, 210, 80), 0.15, 0.35)
			local baseFOV = camera.FieldOfView
			TweenService:Create(camera, TweenInfo.new(0.05), { FieldOfView = math.clamp(baseFOV + 4.5, 65, 92) }):Play()
			task.delay(0.06, function()
				TweenService:Create(camera, TweenInfo.new(0.18), { FieldOfView = baseFOV }):Play()
			end)
		end
	elseif evType == "ParryReady" then
		parryEmpoweredUntil = tick() + (a or 4.0)
	elseif evType == "BlockHit" then
		spawnLocalPopup(a, "🛡️ BLOCKED", Color3.fromRGB(150, 225, 165), 32, 2.5)
		local who = b and Players:GetPlayerByUserId(b)
		if who and who.Character then Guard.blocked(who.Character) end
	elseif evType == "GuardBreak" then
		spawnLocalPopup(a, "💔 GUARD BREAK!", Color3.fromRGB(240, 72, 92), 48, 3.8)
		local who = b and Players:GetPlayerByUserId(b)
		if who and who.Character then Guard.broken(who.Character) end
		if b == localPlayer.UserId then
			blocking = false
			Guard.stand(char, false)
			cameraTrauma = math.min(1, cameraTrauma + 0.85)
			triggerScreenFlash(Color3.fromRGB(240, 60, 75), 0.1, 0.45)
		end
	elseif evType == "PostureUpdate" then
		currentPosture = a or 0
	end
end)

-- ============================================================
-- RENDER LOOP (CAMERA SHAKE + COMBO TIMER + CONTROLS CHIPS)
-- ============================================================

local fight = {} -- for the buttons on a phone (TouchClient)
_G.Fight = fight
-- writes only what is new: a changed label or colour lets the whole picture of the HUD be drawn again
local wrote = {}
local function word(chip, text, color)
	if wrote[chip] == text and wrote[chip.label] == color then return end
	wrote[chip], wrote[chip.label] = text, color
	chip.label.Text, chip.label.TextColor3 = text, color
end
local function wide(chip, k)
	if wrote[chip.fill] == k then return end
	wrote[chip.fill] = k
	chip.fill.Size = UDim2.new(k, 0, 1, 0)
end
local function face(chip, badge, top, bottom)
	if wrote[chip.keyBadge] == top then return end
	wrote[chip.keyBadge] = top
	chip.keyBadge.BackgroundColor3 = badge
	chip.faceGrad.Color = UI.toneSeq(top, bottom)
end
local STRONG, STRONG2, GUARD, GUARD2, PALEBLUE = Color3.fromRGB(108, 92, 42), Color3.fromRGB(68, 56, 22), Color3.fromRGB(48, 96, 126), Color3.fromRGB(30, 62, 84), Color3.fromRGB(165, 240, 255)
RunService.RenderStepped:Connect(function(dt)
	local now = tick()

	if not activeSettings.screenShake then
		cameraTrauma = 0
	elseif cameraTrauma > 0.005 then
		local shake = cameraTrauma * cameraTrauma
		local rx = math.rad((math.random() - 0.5) * 3.2 * shake)
		local ry = math.rad((math.random() - 0.5) * 3.2 * shake)
		local rz = math.rad((math.random() - 0.5) * 4.5 * shake)
		camera.CFrame = camera.CFrame * CFrame.Angles(rx, ry, rz)
		cameraTrauma = math.max(0, cameraTrauma - dt * 2.6)
	else
		cameraTrauma = 0
	end

	if comboCard.Visible then
		local rem = comboExpiresAt - now
		if rem <= 0 then
			comboCard.Visible = false
			comboHits = 0
			comboDmg = 0
		else
			timerFill.Size = UDim2.new(math.clamp(rem / COMBO_WINDOW, 0, 1), 0, 1, 0)
		end
	end

	if blocking or currentPosture > 0.5 then
		postureBg.Visible = true
		local frac = math.clamp(currentPosture / 100, 0, 1)
		postureFill.Size = UDim2.new(frac, 0, 1, 0)
		postureFill.BackgroundColor3 = (frac >= 0.75 and Color3.fromRGB(240, 72, 92))
			or (frac >= 0.45 and Color3.fromRGB(255, 175, 55))
			or Color3.fromRGB(72, 224, 138)
	else
		postureBg.Visible = false
	end

	-- Update 3 chunky cartoon chips
	local dashRem = math.max(0, dashCooldown - (now - dashLastUsed))
	if dashRem > 0.05 then
		word(dashChip, string.format("DASH %.1fs", dashRem), P.MutedText)
		wide(dashChip, 1 - math.clamp(dashRem / dashCooldown, 0, 1))
	else
		word(dashChip, "DASH READY", P.White)
		wide(dashChip, 0)
	end

	attack.update()
	local says, wait = attack.info()
	fight.dash, fight.says, fight.wait, fight.strong, fight.block = dashRem / dashCooldown, says, wait, now < parryEmpoweredUntil, blocking
	wide(attackChip, wait or 0)
	if now < parryEmpoweredUntil then
		word(attackChip, "STRONG!", P.GoldFace)
		face(attackChip, P.GoldFace, STRONG, STRONG2)
	else
		word(attackChip, says, P.White)
		face(attackChip, P.EmeraldFace, P.ForestBodyTop, P.ForestBodyBot)
	end

	if blocking then
		word(parryChip, "BLOCKING", PALEBLUE)
		face(parryChip, P.SkyFace, GUARD, GUARD2)
	else
		word(parryChip, "PARRY / BLOCK", P.White)
		face(parryChip, P.GoldFace, P.ForestBodyTop, P.ForestBodyBot)
	end
end)

hum.Died:Connect(function()
	attack.stop()
	if blocking then
		blocking = false
		CombatAction:FireServer("BlockEnd")
	end
end)

char.AncestryChanged:Connect(function(_, parent)
	if not parent then
		if settingsConn then settingsConn:Disconnect() end
		comboConn:Disconnect()
		if blocking then
			blocking = false
			CombatAction:FireServer("BlockEnd")
		end
	end
end)
