-- CombatCoreClient: Obsidian Botanical Glass Combat HUD + M1 4-hit combo, Dash (C), Block/Parry (V),
-- Delayed-Trail Health Bar, Tactile Keycap Strip, Floating Damage Numbers, Camera Shake & Combo Counter.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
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
local P = UI.Palette

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)

local COMBO_WINDOW = 3.2
local DASH_SPEED = 78
local DASH_DURATION = 0.20

-- Joint cache so overlapping M1 swings never drift R6/R15 resting C0
local restingJointC0 = setmetatable({}, { __mode = "k" })
local jointToken = setmetatable({}, { __mode = "k" })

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
	return getFlatLookDir()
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
		Size = on and UDim2.new(0, 560, 0, 29) or UDim2.new(0, 444, 0, 24),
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
	controlsStrip.Visible = s.showCombatHints
	postureBg.Position = UDim2.new(0.5, 0, 1, s.showCombatHints and -195 or -163)
end
applyCombatSettings(activeSettings)
local settingsConn = UI.onSettingsChanged(applyCombatSettings)

-- Bold Cartoon Combo Counter (middle-right)
local comboCard = Instance.new("Frame", juiceGui)
comboCard.Name = "ComboCounter"
comboCard.Size = UDim2.new(0, 236, 0, 90)
comboCard.AnchorPoint = Vector2.new(1, 0.5)
comboCard.Position = UDim2.new(1, -22, 0.44, 0)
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

local function tweenJoint(joint, targetOffset, inTime, holdTime, outTime)
	if not joint or not joint:IsA("Motor6D") then return end
	local orig = restingJointC0[joint]
	if not orig then
		orig = joint.C0
		restingJointC0[joint] = orig
	end
	local tok = (jointToken[joint] or 0) + 1
	jointToken[joint] = tok

	TweenService:Create(joint, TweenInfo.new(inTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		C0 = orig * targetOffset,
	}):Play()
	task.delay(inTime + holdTime, function()
		if joint.Parent and jointToken[joint] == tok then
			TweenService:Create(joint, TweenInfo.new(outTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				C0 = orig,
			}):Play()
		end
	end)
end

-- Unified R15 + R6 joint lookup so full-body animations work on every Roblox avatar rig
local function getRigJoints(targetChar)
	local j = {}
	if not targetChar then return j end
	local lowerTorso = targetChar:FindFirstChild("LowerTorso")
	local upperTorso = targetChar:FindFirstChild("UpperTorso")
	local torso = targetChar:FindFirstChild("Torso")
	local head = targetChar:FindFirstChild("Head")

	if upperTorso and lowerTorso then
		-- R15 rig
		j.isR15 = true
		j.Root = lowerTorso:FindFirstChild("Root")
		j.Waist = upperTorso:FindFirstChild("Waist")
		j.Neck = head and head:FindFirstChild("Neck")
		local rUpper = targetChar:FindFirstChild("RightUpperArm")
		local lUpper = targetChar:FindFirstChild("LeftUpperArm")
		local rLower = targetChar:FindFirstChild("RightLowerArm")
		local lLower = targetChar:FindFirstChild("LeftLowerArm")
		j.RightShoulder = rUpper and rUpper:FindFirstChild("RightShoulder")
		j.LeftShoulder = lUpper and lUpper:FindFirstChild("LeftShoulder")
		j.RightElbow = rLower and rLower:FindFirstChild("RightElbow")
		j.LeftElbow = lLower and lLower:FindFirstChild("LeftElbow")
	elseif torso then
		-- R6 rig
		j.isR15 = false
		local hrp = targetChar:FindFirstChild("HumanoidRootPart")
		j.Root = hrp and hrp:FindFirstChild("RootJoint")
		j.Neck = torso:FindFirstChild("Neck")
		j.RightShoulder = torso:FindFirstChild("Right Shoulder")
		j.LeftShoulder = torso:FindFirstChild("Left Shoulder")
	end
	return j
end

local function holdJointPose(joint, offset, blendTime)
	if not joint or not joint:IsA("Motor6D") then return end
	local orig = restingJointC0[joint]
	if not orig then
		orig = joint.C0
		restingJointC0[joint] = orig
	end
	jointToken[joint] = (jointToken[joint] or 0) + 1
	TweenService:Create(joint, TweenInfo.new(blendTime or 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		C0 = orig * (offset or CFrame.new()),
	}):Play()
end

-- Two-phase Astra-style strike pose: anticipation windup -> explosive snap -> smooth recovery
local function playPoseKeyframes(joint, windCF, strikeCF, windT, strikeT, holdT, recT)
	if not joint or not joint:IsA("Motor6D") then return end
	local orig = restingJointC0[joint]
	if not orig then
		orig = joint.C0
		restingJointC0[joint] = orig
	end
	local tok = (jointToken[joint] or 0) + 1
	jointToken[joint] = tok

	TweenService:Create(joint, TweenInfo.new(windT, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		C0 = orig * windCF,
	}):Play()
	task.delay(windT, function()
		if not joint.Parent or jointToken[joint] ~= tok then return end
		TweenService:Create(joint, TweenInfo.new(strikeT, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
			C0 = orig * strikeCF,
		}):Play()
		task.delay(strikeT + holdT, function()
			if not joint.Parent or jointToken[joint] ~= tok then return end
			TweenService:Create(joint, TweenInfo.new(recT, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				C0 = orig,
			}):Play()
		end)
	end)
end

local function setGuardStance(targetChar, active)
	local j = getRigJoints(targetChar)
	if active then
		if j.isR15 then
			holdJointPose(j.Waist, CFrame.Angles(math.rad(-10), math.rad(16), 0), 0.10)
			holdJointPose(j.RightShoulder, CFrame.Angles(math.rad(68), math.rad(-28), math.rad(-22)), 0.10)
			holdJointPose(j.LeftShoulder, CFrame.Angles(math.rad(64), math.rad(28), math.rad(22)), 0.10)
			holdJointPose(j.RightElbow, CFrame.Angles(math.rad(48), 0, 0), 0.10)
			holdJointPose(j.LeftElbow, CFrame.Angles(math.rad(48), 0, 0), 0.10)
		else
			holdJointPose(j.RightShoulder, CFrame.Angles(math.rad(12), math.rad(55), math.rad(82)), 0.10)
			holdJointPose(j.LeftShoulder, CFrame.Angles(math.rad(12), math.rad(-55), math.rad(-82)), 0.10)
		end
	else
		for _, jObj in pairs(j) do
			if typeof(jObj) == "Instance" and jObj:IsA("Motor6D") then
				holdJointPose(jObj, CFrame.new(), 0.14)
			end
		end
	end
end

local function spawnHitSparks(worldPos, color, isCrit, isHeavy)
	local count = isCrit and 6 or (isHeavy and 4 or 2)
	local scale = isCrit and 1.45 or (isHeavy and 1.1 or 0.78)
	for i = 1, count do
		local angZ = (i % 2 == 0) and 40 or -40
		local bar = Instance.new("Part")
		bar.Name = "CombatHitSpark"
		bar.Size = Vector3.new(0.14 * scale, 2.0 * scale, 0.14 * scale)
		bar.Color = (i % 2 == 0) and color or Color3.new(1, 1, 1)
		bar.Material = Enum.Material.Neon
		bar.Transparency = 0.05
		bar.Anchored = true
		bar.CanCollide = false
		bar.CanQuery = false
		bar.CastShadow = false
		bar.CFrame = CFrame.new(worldPos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(math.random() * 1.2 - 0.6, math.random() * math.pi, math.rad(angZ))
		bar.Parent = workspace
		TweenService:Create(bar, TweenInfo.new(isCrit and 0.24 or 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.04, 4.4 * scale, 0.04),
			Transparency = 1,
		}):Play()
		Debris:AddItem(bar, 0.28)
	end
end

local function spawnCrescentArc(baseCF, color, radius, tiltDeg, arcSpan, heavy)
	local segCount = heavy and 9 or 7
	local dur = heavy and 0.26 or 0.19
	for i = 1, segCount do
		local frac = (i - 1) / (segCount - 1)
		local yaw = math.rad(-arcSpan * 0.5 + frac * arcSpan)
		local taper = math.sin(frac * math.pi)
		local len = (heavy and 2.5 or 1.85) * (0.45 + taper * 0.75)
		local thick = (heavy and 0.32 or 0.22) * (0.4 + taper * 0.7)
		local depth = (heavy and 1.3 or 0.95) * (0.45 + taper * 0.65)

		local seg = Instance.new("Part")
		seg.Name = "M1SlashSeg"
		seg.Size = Vector3.new(len, thick, depth)
		seg.Color = color
		seg.Material = Enum.Material.Neon
		seg.Transparency = 0.14
		seg.Anchored = true
		seg.CanCollide = false
		seg.CanQuery = false
		seg.CastShadow = false
		local rotCF = baseCF * CFrame.Angles(0, 0, math.rad(tiltDeg)) * CFrame.Angles(0, yaw, 0)
		seg.CFrame = rotCF * CFrame.new(0, 0, -radius * 0.66)
		seg.Parent = workspace

		TweenService:Create(seg, TweenInfo.new(dur, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
			CFrame = rotCF * CFrame.new(0, 0, -radius * 1.18),
			Size = Vector3.new(len * 0.82, thick * 0.35, depth * 0.62),
			Transparency = 1,
		}):Play()
		Debris:AddItem(seg, dur + 0.04)

		-- Bright white inner blade sheen
		if i >= 2 and i <= segCount - 1 then
			local core = Instance.new("Part")
			core.Name = "M1SlashCore"
			core.Size = Vector3.new(len * 0.85, thick * 0.52, depth * 0.42)
			core.Color = Color3.new(1, 1, 1)
			core.Material = Enum.Material.Neon
			core.Transparency = 0.08
			core.Anchored = true
			core.CanCollide = false
			core.CanQuery = false
			core.CastShadow = false
			core.CFrame = rotCF * CFrame.new(0, 0, -radius * 0.70)
			core.Parent = workspace

			TweenService:Create(core, TweenInfo.new(dur * 0.82, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
				CFrame = rotCF * CFrame.new(0, 0, -radius * 1.24),
				Transparency = 1,
			}):Play()
			Debris:AddItem(core, dur + 0.03)
		end
	end
end

local function playSwingVFX(attackerChar, dir, step, plantCol, empowered)
	if not attackerChar or not attackerChar.Parent then return end
	local aRoot = attackerChar:FindFirstChild("HumanoidRootPart")
	if not aRoot then return end

	local j = getRigJoints(attackerChar)
	local isHeavy = (step == 4 or empowered)

	-- Full-body 4-hit choreography (R15 & R6)
	if j.isR15 then
		if step == 1 then
			playPoseKeyframes(j.Waist, CFrame.Angles(0, math.rad(-26), 0), CFrame.Angles(math.rad(-8), math.rad(34), 0), 0.05, 0.07, 0.07, 0.16)
			playPoseKeyframes(j.RightShoulder, CFrame.Angles(math.rad(65), math.rad(-35), math.rad(65)), CFrame.Angles(math.rad(78), math.rad(55), math.rad(-38)), 0.05, 0.07, 0.07, 0.16)
			playPoseKeyframes(j.RightElbow, CFrame.Angles(math.rad(28), 0, 0), CFrame.Angles(math.rad(12), 0, 0), 0.05, 0.07, 0.07, 0.16)
		elseif step == 2 then
			playPoseKeyframes(j.Waist, CFrame.Angles(0, math.rad(28), 0), CFrame.Angles(math.rad(-10), math.rad(-36), 0), 0.05, 0.07, 0.07, 0.16)
			playPoseKeyframes(j.LeftShoulder, CFrame.Angles(math.rad(72), math.rad(35), math.rad(-65)), CFrame.Angles(math.rad(82), math.rad(-58), math.rad(38)), 0.05, 0.07, 0.07, 0.16)
			playPoseKeyframes(j.LeftElbow, CFrame.Angles(math.rad(28), 0, 0), CFrame.Angles(math.rad(12), 0, 0), 0.05, 0.07, 0.07, 0.16)
		elseif step == 3 then
			playPoseKeyframes(j.Waist, CFrame.Angles(math.rad(-14), 0, 0), CFrame.Angles(math.rad(16), 0, 0), 0.05, 0.08, 0.07, 0.17)
			playPoseKeyframes(j.RightShoulder, CFrame.Angles(math.rad(-18), 0, math.rad(24)), CFrame.Angles(math.rad(145), math.rad(-18), math.rad(-22)), 0.05, 0.08, 0.07, 0.17)
			playPoseKeyframes(j.LeftShoulder, CFrame.Angles(math.rad(-18), 0, math.rad(-24)), CFrame.Angles(math.rad(145), math.rad(18), math.rad(22)), 0.05, 0.08, 0.07, 0.17)
		else
			playPoseKeyframes(j.Waist, CFrame.Angles(math.rad(18), math.rad(-32), 0), CFrame.Angles(math.rad(-26), math.rad(42), 0), 0.07, 0.09, 0.09, 0.22)
			playPoseKeyframes(j.RightShoulder, CFrame.Angles(math.rad(162), 0, math.rad(22)), CFrame.Angles(math.rad(18), math.rad(22), math.rad(-18)), 0.07, 0.09, 0.09, 0.22)
			playPoseKeyframes(j.LeftShoulder, CFrame.Angles(math.rad(154), 0, math.rad(-22)), CFrame.Angles(math.rad(20), math.rad(-22), math.rad(18)), 0.07, 0.09, 0.09, 0.22)
		end
	else
		if step == 3 then
			playPoseKeyframes(j.RightShoulder, CFrame.Angles(math.rad(-35), 0, math.rad(12)), CFrame.Angles(math.rad(-20), math.rad(75), math.rad(135)), 0.05, 0.08, 0.07, 0.17)
			playPoseKeyframes(j.LeftShoulder, CFrame.Angles(math.rad(-35), 0, math.rad(-12)), CFrame.Angles(math.rad(-20), math.rad(-75), math.rad(-135)), 0.05, 0.08, 0.07, 0.17)
		elseif step == 4 or empowered then
			playPoseKeyframes(j.RightShoulder, CFrame.Angles(0, 0, math.rad(155)), CFrame.Angles(math.rad(-35), math.rad(78), math.rad(45)), 0.07, 0.09, 0.09, 0.22)
			playPoseKeyframes(j.LeftShoulder, CFrame.Angles(0, 0, math.rad(-155)), CFrame.Angles(math.rad(-35), math.rad(-78), math.rad(-45)), 0.07, 0.09, 0.09, 0.22)
		else
			local isRight = (step % 2 == 1)
			local sJoint = isRight and j.RightShoulder or j.LeftShoulder
			local rotY = isRight and math.rad(75) or math.rad(-75)
			local rotZ = isRight and math.rad(100) or math.rad(-100)
			playPoseKeyframes(sJoint, CFrame.Angles(0, -rotY * 0.4, rotZ * 0.4), CFrame.Angles(math.rad(-20), rotY, rotZ), 0.05, 0.07, 0.07, 0.16)
		end
	end

	local baseCF = CFrame.lookAt(aRoot.Position + dir * 1.4, aRoot.Position + dir * 6)
	local tilt = (step == 1 and 18) or (step == 2 and -22) or (step == 3 and 78) or 8
	local color = empowered and Color3.fromRGB(255, 220, 95) or (plantCol or Color3.fromRGB(72, 224, 138))
	local arcRadius = isHeavy and 6.2 or 4.8

	spawnCrescentArc(baseCF, color, arcRadius, tilt, isHeavy and 148 or 124, isHeavy)
	if step == 3 then
		spawnCrescentArc(baseCF, color, arcRadius * 0.95, -78, 118, false)
	elseif isHeavy then
		spawnCrescentArc(baseCF, Color3.fromRGB(255, 232, 128), arcRadius * 0.85, -24, 136, true)
		local ring = Instance.new("Part")
		ring.Name = "M1FinisherRing"
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.22, 2.2, 2.2)
		ring.Color = color
		ring.Material = Enum.Material.Neon
		ring.Transparency = 0.2
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CastShadow = false
		ring.CFrame = CFrame.new(aRoot.Position + dir * 3.0 - Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		ring.Parent = workspace
		TweenService:Create(ring, TweenInfo.new(0.32, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.10, 14.5, 14.5),
			Transparency = 1,
		}):Play()
		Debris:AddItem(ring, 0.36)
		if attackerChar == char then
			local baseFOV = camera.FieldOfView
			TweenService:Create(camera, TweenInfo.new(0.06), { FieldOfView = math.clamp(baseFOV + 3.5, 65, 92) }):Play()
			task.delay(0.08, function()
				TweenService:Create(camera, TweenInfo.new(0.18), { FieldOfView = baseFOV }):Play()
			end)
		end
	end
end

local function playDashParticles(targetChar, dir, plantCol)
	local tRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
	if not tRoot then return end
	local col = plantCol or Color3.fromRGB(72, 224, 138)

	-- Dynamic forward dash lean
	local j = getRigJoints(targetChar)
	if j.isR15 and j.Waist then
		tweenJoint(j.Waist, CFrame.Angles(math.rad(-28), 0, 0), 0.06, 0.14, 0.16)
	elseif j.Root then
		tweenJoint(j.Root, CFrame.Angles(math.rad(-20), 0, 0), 0.06, 0.14, 0.16)
	end

	-- Twin glowing wind rings bursting behind the dasher
	for r = 1, 2 do
		local ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.18, 2.2 + r * 0.6, 2.2 + r * 0.6)
		ring.Color = (r == 1) and Color3.new(1, 1, 1) or col
		ring.Material = Enum.Material.Neon
		ring.Transparency = 0.22
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CastShadow = false
		local rp = tRoot.Position - dir * (r * 1.4)
		ring.CFrame = CFrame.lookAt(rp, rp + dir) * CFrame.Angles(0, math.rad(90), 0)
		ring.Parent = workspace
		TweenService:Create(ring, TweenInfo.new(0.28, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.08, 6.2 + r * 1.4, 6.2 + r * 1.4),
			Transparency = 1,
		}):Play()
		Debris:AddItem(ring, 0.32)
	end

	for i = 1, 10 do
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.45, 0.12, 0.85)
		p.Color = (i % 2 == 0) and Color3.fromRGB(255, 255, 255) or col
		p.Material = Enum.Material.Neon
		p.Transparency = 0.15
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = false
		local offset = Vector3.new(math.random(-20, 20) / 10, math.random(-15, 15) / 10, math.random(-20, 20) / 10)
		p.CFrame = CFrame.lookAt(tRoot.Position + offset, tRoot.Position + offset + dir)
		p.Parent = workspace
		TweenService:Create(p, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = p.CFrame + (-dir * 4.2) + Vector3.new(0, 1.0, 0),
			Transparency = 1,
		}):Play()
		Debris:AddItem(p, 0.35)
	end
end

-- ============================================================
-- INPUTS: LMB (M1), C (DASH), V (BLOCK / PERFECT PARRY)
-- ============================================================

UIS.InputBegan:Connect(function(input, gp)
	if gp or UIS:GetFocusedTextBox() then return end
	if hum.Health <= 0 or not char.Parent then return end

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if isBusyAimingOrPlacing() then return end
		CombatAction:FireServer("M1", getFlatLookDir(), getPrimaryPlantColor())
	elseif char:GetAttribute("FlytrapForm") or char:GetAttribute("SunForm") or char:GetAttribute("CannonForm") then
		return -- no arms and legs to dash and block with, or both hands on the cannon
	elseif input.KeyCode == Enum.KeyCode.C then
		CombatAction:FireServer("Dash", getDashDir(), getPrimaryPlantColor())
	elseif input.KeyCode == Enum.KeyCode.V then
		if not blocking then
			blocking = true
			setGuardStance(char, true)
			CombatAction:FireServer("BlockStart")
		end
	end
end)

UIS.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.V and blocking then
		blocking = false
		setGuardStance(char, false)
		CombatAction:FireServer("BlockEnd")
	end
end)

UIS.WindowFocusReleased:Connect(function()
	if blocking then
		blocking = false
		setGuardStance(char, false)
		CombatAction:FireServer("BlockEnd")
	end
end)

-- ============================================================
-- SERVER EVENTS
-- ============================================================

CombatEvent.OnClientEvent:Connect(function(evType, a, b, c, d, e, f)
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
			spawnHitSparks(pos, col, tier == "CRIT", tier == "HEAVY")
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
		if f then Coco.swing(a, b, c) else playSwingVFX(a, b, c, d, e) end -- f: Coconut Slam gloves are on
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
		playDashParticles(a, b, c)
	elseif evType == "DodgeSuccess" then
		spawnLocalPopup(a, "⚡ DODGE!", Color3.fromRGB(130, 245, 255), 40, 3.2)
		if b == localPlayer.UserId then
			triggerScreenFlash(Color3.fromRGB(82, 196, 255), 0.32, 0.28)
		end
	elseif evType == "ParrySuccess" then
		spawnLocalPopup(a, "⚔️ PARRY!", Color3.fromRGB(255, 225, 95), 50, 4.0)
		spawnHitSparks(a, Color3.fromRGB(255, 225, 95), true, true)
		if b == localPlayer.UserId then
			dashLastUsed = -10
			cameraTrauma = math.min(1, cameraTrauma + 0.55)
			triggerScreenFlash(Color3.fromRGB(255, 210, 80), 0.15, 0.35)
			local j = getRigJoints(char)
			if j.isR15 then
				playPoseKeyframes(j.RightShoulder, CFrame.Angles(math.rad(68), math.rad(-28), math.rad(-22)), CFrame.Angles(math.rad(95), math.rad(15), math.rad(68)), 0.03, 0.06, 0.09, 0.18)
				playPoseKeyframes(j.LeftShoulder, CFrame.Angles(math.rad(64), math.rad(28), math.rad(22)), CFrame.Angles(math.rad(95), math.rad(-15), math.rad(-68)), 0.03, 0.06, 0.09, 0.18)
			end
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
	elseif evType == "GuardBreak" then
		spawnLocalPopup(a, "💔 GUARD BREAK!", Color3.fromRGB(240, 72, 92), 48, 3.8)
		if b == localPlayer.UserId then
			blocking = false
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
		dashChip.label.Text = string.format("DASH %.1fs", dashRem)
		dashChip.label.TextColor3 = P.MutedText
		dashChip.fill.Size = UDim2.new(1 - math.clamp(dashRem / dashCooldown, 0, 1), 0, 1, 0)
	else
		dashChip.label.Text = "DASH READY"
		dashChip.label.TextColor3 = P.White
		dashChip.fill.Size = UDim2.new(0, 0, 1, 0)
	end

	if now < parryEmpoweredUntil then
		attackChip.label.Text = "PARRY 1.5x"
		attackChip.label.TextColor3 = P.GoldFace
		attackChip.keyBadge.BackgroundColor3 = P.GoldFace
		attackChip.faceGrad.Color = UI.toneSeq(Color3.fromRGB(108, 92, 42), Color3.fromRGB(68, 56, 22))
	else
		attackChip.label.Text = "COMBO"
		attackChip.label.TextColor3 = P.White
		attackChip.keyBadge.BackgroundColor3 = P.EmeraldFace
		attackChip.faceGrad.Color = UI.toneSeq(P.ForestBodyTop, P.ForestBodyBot)
	end

	if blocking then
		parryChip.label.Text = "BLOCKING"
		parryChip.label.TextColor3 = Color3.fromRGB(165, 240, 255)
		parryChip.keyBadge.BackgroundColor3 = P.SkyFace
		parryChip.faceGrad.Color = UI.toneSeq(Color3.fromRGB(48, 96, 126), Color3.fromRGB(30, 62, 84))
	else
		parryChip.label.Text = "PARRY / BLOCK"
		parryChip.label.TextColor3 = P.White
		parryChip.keyBadge.BackgroundColor3 = P.GoldFace
		parryChip.faceGrad.Color = UI.toneSeq(P.ForestBodyTop, P.ForestBodyBot)
	end
end)

hum.Died:Connect(function()
	if blocking then
		blocking = false
		CombatAction:FireServer("BlockEnd")
	end
end)

char.AncestryChanged:Connect(function(_, parent)
	if not parent then
		if settingsConn then settingsConn:Disconnect() end
		if blocking then
			blocking = false
			CombatAction:FireServer("BlockEnd")
		end
	end
end)
