-- PetalWaltzClient: Stage 3 of Rose Bush ("petal_waltz" — Crimson Waltz).
-- Hold key to preview a 52-stud rose trajectory & bloom reticle (RMB cancels).
-- Release or tap performs a backward acrobatic hop while hurling a spinning 3D rose.
-- Recast within window (and 85 studs) to Phantom Step behind Marked foes or into a Ground Blossom!

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local localPlayer = Players.LocalPlayer
local char = script.Parent
local root = char:WaitForChild("HumanoidRootPart")
local hum = char:WaitForChild("Humanoid")
local camera = workspace.CurrentCamera

local Abilities = RS:WaitForChild("Abilities")
local PetalWaltz = Abilities:WaitForChild("PetalWaltz")

local ABILITY_ID = "petal_waltz"
local COOLDOWN = 12.0
local MAX_RANGE = 52.0
local BLINK_MAX_RANGE = 85.0
local BLINK_ARM_DELAY = 0.22
local HOP_BACK_SPEED = 34
local HOP_UP_SPEED = 14

local SLOT_KEYCODES = {
	[1] = Enum.KeyCode.Q,
	[2] = Enum.KeyCode.E,
	[3] = Enum.KeyCode.R,
	[4] = Enum.KeyCode.F,
}

local lastCastTime = -COOLDOWN
local castSeq = 0
local throwInFlight = false
local windowActive = false
local windowKind = nil
local windowTargetModel = nil
local windowPos = Vector3.zero
local windowExpiresAt = 0
local canBlinkAt = 0
local blinkPendingUntil = 0
local tooFarUntil = 0
local refundFlashUntil = 0

local aiming = false
local heldKey = nil
local previewFolder = nil
local mainBeam, mainReticle, mainRing
local shadowBeam, shadowReticle

local function getMyKey()
	if _G.EquippedAbilities then
		for s, id in pairs(_G.EquippedAbilities) do
			if id == ABILITY_ID then
				return SLOT_KEYCODES[s], s
			end
		end
	end
	return nil, nil
end

local function findMyCloneRoot()
	local clonesFolder = workspace:FindFirstChild("ShadowClones")
	if not clonesFolder then return nil end
	local myClone = clonesFolder:FindFirstChild(localPlayer.Name .. "_ShadowClone")
	return myClone and myClone:FindFirstChild("HumanoidRootPart")
end

local function buildPreviewExclude(includeActors)
	local list = { char }
	if previewFolder then table.insert(list, previewFolder) end
	local clonesFolder = workspace:FindFirstChild("ShadowClones")
	if clonesFolder then table.insert(list, clonesFolder) end
	local petalsFolder = workspace:FindFirstChild("RosePetals")
	if petalsFolder then table.insert(list, petalsFolder) end
	local arilsFolder = workspace:FindFirstChild("RubyArils")
	if arilsFolder then table.insert(list, arilsFolder) end
	if not includeActors then
		local mapFolder = workspace:FindFirstChild("Map")
		local activeMobs = mapFolder and mapFolder:FindFirstChild("ActiveMobs")
		if activeMobs then table.insert(list, activeMobs) end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= localPlayer and p.Character then
				table.insert(list, p.Character)
			end
		end
		local dummy = workspace:FindFirstChild("Dummy")
		if dummy then table.insert(list, dummy) end
	end
	return list
end

local function computeAimPoint()
	local r = char:FindFirstChild("HumanoidRootPart") or root
	local startPos = r and (r.Position + Vector3.new(0, 1.0, 0)) or Vector3.new(0, 4, 0)

	local vp = camera.ViewportSize
	local camRay = camera:ViewportPointToRay(vp.X / 2, vp.Y / 2)

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = buildPreviewExclude(true)

	local camHit = workspace:Raycast(camRay.Origin, camRay.Direction * 240, rp)
	local rawTarget = camHit and camHit.Position or (camRay.Origin + camRay.Direction * MAX_RANGE)

	local flatDelta = Vector3.new(rawTarget.X - startPos.X, 0, rawTarget.Z - startPos.Z)
	local baseDir
	if flatDelta.Magnitude < 0.05 then
		local look = r and r.CFrame.LookVector or Vector3.new(0, 0, -1)
		local flatLook = Vector3.new(look.X, 0, look.Z)
		baseDir = (flatLook.Magnitude > 0.01) and flatLook.Unit or Vector3.new(0, 0, -1)
	else
		baseDir = flatDelta.Unit
	end

	-- Clamp forward line along baseDir up to MAX_RANGE, stopping at first wall or enemy hit
	local lineDelta = rawTarget - startPos
	local projDist = math.clamp(Vector3.new(lineDelta.X, 0, lineDelta.Z):Dot(baseDir), 6, MAX_RANGE)
	local endPos = startPos + baseDir * projDist
	if math.abs(rawTarget.Y - startPos.Y) < projDist * 0.75 then
		local targetDist = (rawTarget - startPos).Magnitude
		if targetDist > 2 and targetDist <= MAX_RANGE then
			endPos = rawTarget
		else
			endPos = startPos + ((rawTarget - startPos).Unit * MAX_RANGE)
		end
	end

	local lineRp = RaycastParams.new()
	lineRp.FilterType = Enum.RaycastFilterType.Exclude
	lineRp.FilterDescendantsInstances = buildPreviewExclude(true)
	local lineHit = workspace:Raycast(startPos + baseDir * 1.5, endPos - (startPos + baseDir * 1.5), lineRp)
	local lockedEnemy = false
	if lineHit then
		endPos = lineHit.Position
		local hitModel = lineHit.Instance:FindFirstAncestorOfClass("Model")
		if hitModel and hitModel ~= char and hitModel:FindFirstChildOfClass("Humanoid") then
			lockedEnemy = true
		end
	end

	return endPos, baseDir, startPos, lockedEnemy
end

local function clearPreview()
	aiming = false
	heldKey = nil
	if previewFolder then
		previewFolder:Destroy()
		previewFolder = nil
	end
	mainBeam = nil
	mainReticle = nil
	mainRing = nil
	shadowBeam = nil
	shadowReticle = nil
end

local function makePart(name, size, color, trans, shape)
	local p = Instance.new("Part")
	p.Name = name
	if shape then p.Shape = shape end
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Neon
	p.Transparency = trans
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = previewFolder
	return p
end

local function createPreview(key)
	clearPreview()
	heldKey = key
	aiming = true

	previewFolder = Instance.new("Folder")
	previewFolder.Name = "PetalWaltzAimPreview"
	previewFolder.Parent = workspace

	mainBeam = makePart("MainRoseLine", Vector3.new(0.28, 0.12, 10), Color3.fromRGB(255, 85, 145), 0.38)
	mainReticle = makePart("MainRoseReticle", Vector3.new(1.5, 1.5, 1.5), Color3.fromRGB(255, 115, 165), 0.2, Enum.PartType.Ball)
	mainRing = makePart("MainRoseRing", Vector3.new(0.14, 5.2, 5.2), Color3.fromRGB(235, 50, 105), 0.45, Enum.PartType.Cylinder)

	shadowBeam = makePart("ShadowRoseLine", Vector3.new(0.22, 0.1, 10), Color3.fromRGB(205, 55, 165), 1.0)
	shadowReticle = makePart("ShadowRoseReticle", Vector3.new(1.1, 1.1, 1.1), Color3.fromRGB(220, 85, 185), 1.0, Enum.PartType.Ball)
end

local function updatePreview()
	if not aiming or not previewFolder then return end

	local targetPos, _, startPos, lockedEnemy = computeAimPoint()
	local origin = startPos
	local delta = targetPos - origin
	local dist = math.max(0.2, delta.Magnitude)
	local mid = origin + delta * 0.5

	mainBeam.Size = Vector3.new(0.28, 0.12, dist)
	mainBeam.CFrame = CFrame.lookAt(mid, targetPos)
	mainReticle.Position = targetPos
	mainRing.CFrame = CFrame.new(targetPos) * CFrame.Angles(0, 0, math.rad(90))

	if lockedEnemy then
		mainBeam.Color = Color3.fromRGB(255, 160, 200)
		mainReticle.Color = Color3.fromRGB(255, 200, 225)
		mainReticle.Size = Vector3.new(1.85, 1.85, 1.85)
		mainRing.Color = Color3.fromRGB(255, 140, 185)
	else
		mainBeam.Color = Color3.fromRGB(235, 50, 105)
		mainReticle.Color = Color3.fromRGB(255, 115, 165)
		mainReticle.Size = Vector3.new(1.35, 1.35, 1.35)
		mainRing.Color = Color3.fromRGB(235, 50, 105)
	end

	local cloneRoot = findMyCloneRoot()
	if cloneRoot then
		local cOrigin = cloneRoot.Position + Vector3.new(0, 1.0, 0)
		local cDelta = targetPos - cOrigin
		local cDist = math.max(0.2, math.min(MAX_RANGE, cDelta.Magnitude))
		local cDir = (cDelta.Magnitude > 0.05) and cDelta.Unit or Vector3.new(0, 0, -1)
		local cEnd = cOrigin + cDir * cDist
		shadowBeam.Transparency = 0.52
		shadowReticle.Transparency = 0.35
		shadowBeam.Size = Vector3.new(0.22, 0.1, cDist)
		shadowBeam.CFrame = CFrame.lookAt(cOrigin + cDir * (cDist * 0.5), cEnd)
		shadowReticle.Position = cEnd
	else
		shadowBeam.Transparency = 1
		shadowReticle.Transparency = 1
	end
end

local function spawnClientHopPetals(pos)
	for i = 1, 7 do
		local petal = Instance.new("Part")
		petal.Size = Vector3.new(0.55, 0.1, 0.75)
		petal.Color = (i % 2 == 0) and Color3.fromRGB(255, 115, 165) or Color3.fromRGB(235, 50, 105)
		petal.Material = Enum.Material.Neon
		petal.Transparency = 0.15
		petal.Anchored = true
		petal.CanCollide = false
		petal.CanQuery = false
		petal.CastShadow = false
		local a = (i / 7) * math.pi * 2
		petal.CFrame = CFrame.new(pos) * CFrame.Angles(math.random() * 2, a, 0)
		petal.Parent = workspace

		TweenService:Create(petal, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * 3.2, 1.2, math.sin(a) * 3.2)) * CFrame.Angles(3, a + 2, 2),
			Transparency = 1,
		}):Play()
		Debris:AddItem(petal, 0.35)
	end
end

local function pulseCameraFOV()
	local baseFOV = camera.FieldOfView
	local punchFOV = math.clamp(baseFOV + 9, 65, 92)
	TweenService:Create(camera, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		FieldOfView = punchFOV,
	}):Play()
	task.delay(0.08, function()
		TweenService:Create(camera, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			FieldOfView = baseFOV,
		}):Play()
	end)
end

local function releaseThrow()
	local targetPos, baseDir = computeAimPoint()
	clearPreview()

	local r = char:FindFirstChild("HumanoidRootPart") or root
	if not r or not hum or hum.Health <= 0 then return end

	castSeq += 1
	local mySeq = castSeq
	lastCastTime = tick()
	throwInFlight = true
	canBlinkAt = tick() + BLINK_ARM_DELAY

	-- Face throw direction & execute backward acrobatic hop unless rooted
	r.CFrame = CFrame.lookAt(r.Position, r.Position + baseDir)
	if not char:GetAttribute("VineRooted") and not char:GetAttribute("RubyRooted") then
		r.AssemblyLinearVelocity = -baseDir * HOP_BACK_SPEED + Vector3.new(0, HOP_UP_SPEED, 0)
		spawnClientHopPetals(r.Position - Vector3.new(0, 1.8, 0))
	end

	PetalWaltz:FireServer("Throw", targetPos, baseDir)

	task.delay(0.95, function()
		if castSeq == mySeq and throwInFlight and not windowActive then
			throwInFlight = false
		end
	end)
end

-- ============================================================
-- INPUT & SERVER EVENTS
-- ============================================================

UIS.InputBegan:Connect(function(input, gp)
	if gp or UIS:GetFocusedTextBox() then return end

	if input.UserInputType == Enum.UserInputType.MouseButton2 and aiming then
		clearPreview()
		return
	end

	if hum.Health <= 0 or not char.Parent then return end
	local myKey = getMyKey()
	if not myKey or input.KeyCode ~= myKey then return end

	-- Recast Cast 2: Phantom Step
	if windowActive and tick() < windowExpiresAt then
		if tick() < canBlinkAt or tick() < blinkPendingUntil then return end
		local r = char:FindFirstChild("HumanoidRootPart") or root
		if not r then return end

		if windowKind == "Mark" and windowTargetModel and windowTargetModel.Parent then
			local tRoot = windowTargetModel:FindFirstChild("HumanoidRootPart") or windowTargetModel.PrimaryPart
			if tRoot then
				windowPos = tRoot.Position
			end
		end

		if (windowPos - r.Position).Magnitude > BLINK_MAX_RANGE then
			tooFarUntil = tick() + 0.65
			return
		end

		blinkPendingUntil = tick() + 0.35
		PetalWaltz:FireServer("Blink")
		return
	end

	-- Cast 1: Hold-to-aim Rose Flurry
	if throwInFlight then return end
	if tick() - lastCastTime < COOLDOWN then return end
	if aiming then return end

	createPreview(myKey)
end)

UIS.InputEnded:Connect(function(input)
	if not aiming then return end
	local myKey = getMyKey()
	if (heldKey and input.KeyCode == heldKey) or (myKey and input.KeyCode == myKey) then
		releaseThrow()
	end
end)

PetalWaltz.OnClientEvent:Connect(function(eventType, arg1, arg2, arg3)
	if eventType == "Marked" then
		local targetModel, duration, _ = arg1, arg2, arg3
		throwInFlight = false
		windowActive = true
		windowKind = "Mark"
		windowTargetModel = targetModel
		if targetModel and targetModel.Parent then
			local tRoot = targetModel:FindFirstChild("HumanoidRootPart") or targetModel.PrimaryPart
			if tRoot then windowPos = tRoot.Position end
		end
		windowExpiresAt = tick() + (duration or 5.0)
	elseif eventType == "Blossom" then
		local blossomPos, duration, _ = arg1, arg2, arg3
		throwInFlight = false
		windowActive = true
		windowKind = "Blossom"
		windowTargetModel = nil
		windowPos = blossomPos
		windowExpiresAt = tick() + (duration or 4.5)
	elseif eventType == "Blinked" then
		local destCF, cooldownRem = arg1, arg2
		windowActive = false
		throwInFlight = false
		blinkPendingUntil = 0
		windowTargetModel = nil
		if typeof(destCF) == "CFrame" then
			local r = char:FindFirstChild("HumanoidRootPart") or root
			if r then
				r.AssemblyLinearVelocity = Vector3.zero
				r.AssemblyAngularVelocity = Vector3.zero
				r.CFrame = destCF
			end
			pulseCameraFOV()
		end
		if type(cooldownRem) == "number" then
			lastCastTime = tick() - (COOLDOWN - cooldownRem)
		end
	elseif eventType == "Refund" then
		local cooldownRem = arg1
		if type(cooldownRem) == "number" then
			lastCastTime = tick() - (COOLDOWN - cooldownRem)
		end
		refundFlashUntil = tick() + 1.2
	elseif eventType == "Expired" then
		local cooldownRem = arg1
		windowActive = false
		throwInFlight = false
		blinkPendingUntil = 0
		windowTargetModel = nil
		if type(cooldownRem) == "number" then
			lastCastTime = tick() - (COOLDOWN - cooldownRem)
		end
	end
end)

-- ============================================================
-- RENDER LOOP (AIM PREVIEW + HUD COOLDOWN STATE)
-- ============================================================

RunService.RenderStepped:Connect(function()
	if aiming then
		updatePreview()
	end

	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	local now = tick()

	if windowActive then
		local r = char:FindFirstChild("HumanoidRootPart") or root
		if windowKind == "Mark" and windowTargetModel and windowTargetModel.Parent then
			local tRoot = windowTargetModel:FindFirstChild("HumanoidRootPart") or windowTargetModel.PrimaryPart
			if tRoot then windowPos = tRoot.Position end
		end

		local remWin = math.max(0, windowExpiresAt - now)
		local inRange = r and ((windowPos - r.Position).Magnitude <= BLINK_MAX_RANGE)
		local statusTag
		if now < tooFarUntil or not inRange then
			statusTag = "[OUT OF RNG]"
		elseif windowKind == "Mark" then
			statusTag = string.format("[STEP %.1fs]", remWin)
		else
			statusTag = string.format("[BLINK %.1fs]", remWin)
		end

		_G.AbilityCooldowns[ABILITY_ID] = {
			lastUsed = now,
			cd = 0,
			stackText = statusTag,
		}
	elseif throwInFlight then
		_G.AbilityCooldowns[ABILITY_ID] = {
			lastUsed = now,
			cd = 0,
			stackText = "[ROSE]",
		}
	else
		_G.AbilityCooldowns[ABILITY_ID] = {
			lastUsed = lastCastTime,
			cd = COOLDOWN,
			stackText = (now < refundFlashUntil) and "[-3.5s CD!]" or nil,
		}
	end
end)

hum.Died:Connect(function()
	clearPreview()
	windowActive = false
	throwInFlight = false
end)

char.AncestryChanged:Connect(function(_, parent)
	if not parent then
		clearPreview()
	end
end)

UIS.WindowFocusReleased:Connect(clearPreview)
