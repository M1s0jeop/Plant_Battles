-- RubyRipClient: Stage 3 of Pomegranate Tree ("ruby_rip").
-- Hold to aim a 5-seed crimson fan (plus live Shadow Clone converging fan preview!); RMB cancels.
-- Release/tap throws Aril Volley. Recast within 6.5s to perform Crimson Recall!

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local localPlayer = Players.LocalPlayer
local char = script.Parent
local root = char:WaitForChild("HumanoidRootPart")
local camera = workspace.CurrentCamera

local Abilities = RS:WaitForChild("Abilities")
local RubyRip = Abilities:WaitForChild("RubyRip")

local ABILITY_ID = "ruby_rip"
local COOLDOWN = 11.0
local MAX_RANGE = 54.0
local RECALL_ARM_DELAY = 0.26

local PLAYER_FAN_ANGLES = { -21, -10.5, 0, 10.5, 21 }
local CLONE_FAN_ANGLES = { -16, -8, 0, 8, 16 }

local SLOT_KEYCODES = {
	[1] = Enum.KeyCode.Q,
	[2] = Enum.KeyCode.E,
	[3] = Enum.KeyCode.R,
	[4] = Enum.KeyCode.F,
}

local lastCastTime = -COOLDOWN
local arilsActive = false
local arilCount = 0
local windowExpiresAt = 0
local canRecallAt = 0

local aiming = false
local previewFolder = nil
local mainRays = {}   -- { beam, tip }
local shadowRays = {} -- { beam, tip }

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

local function buildPreviewExclude()
	local list = { char }
	if previewFolder then table.insert(list, previewFolder) end
	local clonesFolder = workspace:FindFirstChild("ShadowClones")
	if clonesFolder then table.insert(list, clonesFolder) end
	local arilsFolder = workspace:FindFirstChild("RubyArils")
	if arilsFolder then table.insert(list, arilsFolder) end
	local mapFolder = workspace:FindFirstChild("Map")
	local activeMobs = mapFolder and mapFolder:FindFirstChild("ActiveMobs")
	if activeMobs then table.insert(list, activeMobs) end
	return list
end

local function computeAimPoint()
	local r = char:FindFirstChild("HumanoidRootPart") or root
	local startPos = r and r.Position or Vector3.new(0, 3, 0)

	local vp = camera.ViewportSize
	local camRay = camera:ViewportPointToRay(vp.X / 2, vp.Y / 2)

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = buildPreviewExclude()

	local hit = workspace:Raycast(camRay.Origin, camRay.Direction * 240, rp)
	local targetPos = hit and hit.Position or (camRay.Origin + camRay.Direction * MAX_RANGE)

	local flatDelta = Vector3.new(targetPos.X - startPos.X, 0, targetPos.Z - startPos.Z)
	local baseDir
	if flatDelta.Magnitude < 0.05 then
		local look = r and r.CFrame.LookVector or Vector3.new(0, 0, -1)
		baseDir = Vector3.new(look.X, 0, look.Z)
		baseDir = (baseDir.Magnitude > 0.01) and baseDir.Unit or Vector3.new(0, 0, -1)
		targetPos = startPos + baseDir * MAX_RANGE
	else
		baseDir = flatDelta.Unit
	end

	return targetPos, baseDir, startPos
end

local function clearPreview()
	aiming = false
	if previewFolder then
		previewFolder:Destroy()
		previewFolder = nil
	end
	mainRays = {}
	shadowRays = {}
end

local function makeRayVisual(color, width, trans)
	local line = Instance.new("Part")
	line.Name = "FanAimLine"
	line.Size = Vector3.new(width, 0.08, 10)
	line.Color = color
	line.Material = Enum.Material.Neon
	line.Transparency = trans
	line.Anchored = true
	line.CanCollide = false
	line.CanQuery = false
	line.CastShadow = false
	line.Parent = previewFolder

	local tip = Instance.new("Part")
	tip.Name = "FanAimTip"
	tip.Size = Vector3.new(0.85, 0.85, 0.85)
	tip.Color = color
	tip.Material = Enum.Material.Neon
	tip.Transparency = math.max(0.15, trans - 0.15)
	tip.Anchored = true
	tip.CanCollide = false
	tip.CanQuery = false
	tip.CastShadow = false
	tip.Parent = previewFolder

	return { line = line, tip = tip }
end

local function createPreview()
	clearPreview()
	aiming = true

	previewFolder = Instance.new("Folder")
	previewFolder.Name = "RubyRipAimPreview"
	previewFolder.Parent = workspace

	for _ = 1, #PLAYER_FAN_ANGLES do
		table.insert(mainRays, makeRayVisual(Color3.fromRGB(255, 70, 105), 0.32, 0.42))
	end
	for _ = 1, #CLONE_FAN_ANGLES do
		table.insert(shadowRays, makeRayVisual(Color3.fromRGB(205, 80, 175), 0.24, 0.58))
	end
end

local function updateFanRaySet(rayList, originPos, baseDir, fanAngles, rp)
	for i, deg in ipairs(fanAngles) do
		local entry = rayList[i]
		if entry then
			local dir = (CFrame.Angles(0, math.rad(deg), 0) * baseDir).Unit
			local hit = workspace:Raycast(originPos, dir * MAX_RANGE, rp)
			local endPos = hit and hit.Position or (originPos + dir * MAX_RANGE)
			local dist = math.max(0.5, (endPos - originPos).Magnitude)

			entry.line.Size = Vector3.new(entry.line.Size.X, 0.08, dist)
			entry.line.CFrame = CFrame.lookAt(originPos:Lerp(endPos, 0.5), endPos)
			entry.tip.CFrame = CFrame.new(endPos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(math.rad(45), tick() * 2 + i, math.rad(45))
		end
	end
end

RunService.RenderStepped:Connect(function()
	if not aiming or not previewFolder then return end
	local aimPoint, baseDir, startPos = computeAimPoint()

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = buildPreviewExclude()

	local pOrigin = startPos + Vector3.new(0, 0.3, 0)
	updateFanRaySet(mainRays, pOrigin, baseDir, PLAYER_FAN_ANGLES, rp)

	local cloneRoot = findMyCloneRoot()
	if cloneRoot and cloneRoot.Parent then
		local cDelta = Vector3.new(aimPoint.X - cloneRoot.Position.X, 0, aimPoint.Z - cloneRoot.Position.Z)
		local cDir = (cDelta.Magnitude > 0.05) and cDelta.Unit or Vector3.new(cloneRoot.CFrame.LookVector.X, 0, cloneRoot.CFrame.LookVector.Z).Unit
		local cOrigin = cloneRoot.Position + Vector3.new(0, 0.3, 0)
		updateFanRaySet(shadowRays, cOrigin, cDir, CLONE_FAN_ANGLES, rp)
	else
		for _, entry in ipairs(shadowRays) do
			entry.line.CFrame = CFrame.new(0, -500, 0)
			entry.tip.CFrame = CFrame.new(0, -500, 0)
		end
	end
end)

RunService.Heartbeat:Connect(function()
	local now = tick()
	if arilsActive and now >= windowExpiresAt then
		arilsActive = false
	end

	local stackText = nil
	local displayLastUsed = lastCastTime
	local displayCd = COOLDOWN

	if arilsActive then
		local rem = math.max(0, windowExpiresAt - now)
		stackText = string.format("[RIP %dx | %.1fs]", arilCount, rem)
		displayLastUsed = 0
		displayCd = 0
	end

	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	_G.AbilityCooldowns[ABILITY_ID] = {
		lastUsed = displayLastUsed,
		cd = displayCd,
		stackText = stackText,
	}
end)

local fovToken = 0
local restFov = nil
local function doFovPunch(amount)
	if not camera then return end
	if not restFov then
		restFov = camera.FieldOfView
	end
	fovToken += 1
	local myToken = fovToken
	TweenService:Create(camera, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		FieldOfView = math.clamp(restFov + amount, 50, 95),
	}):Play()
	task.delay(0.11, function()
		if camera and fovToken == myToken then
			local targetFov = restFov
			TweenService:Create(camera, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				FieldOfView = targetFov,
			}):Play()
			task.delay(0.25, function()
				if fovToken == myToken then
					restFov = nil
				end
			end)
		end
	end)
end

RubyRip.OnClientEvent:Connect(function(eventType, arg1, arg2)
	if eventType == "VolleyStarted" then
		local count = (type(arg1) == "number") and arg1 or 5
		local dur = (type(arg2) == "number") and arg2 or 6.5
		local now = tick()
		arilsActive = true
		arilCount = count
		canRecallAt = now + RECALL_ARM_DELAY
		windowExpiresAt = now + dur
	elseif eventType == "ArilCount" then
		if type(arg1) == "number" then
			arilCount = arg1
		end
	elseif eventType == "Recalled" then
		arilsActive = false
		arilCount = 0
		windowExpiresAt = 0
		lastCastTime = tick()
		doFovPunch(arg2 and 5.5 or 3.5)
	elseif eventType == "Expired" then
		arilsActive = false
		arilCount = 0
		windowExpiresAt = 0
		lastCastTime = tick()
	end
end)

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end

	if input.UserInputType == Enum.UserInputType.MouseButton2 and aiming then
		clearPreview()
		return
	end

	local myKey = getMyKey()
	if not myKey or input.KeyCode ~= myKey then return end

	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end

	local now = tick()
	if arilsActive and now < windowExpiresAt then
		if now >= canRecallAt then
			RubyRip:FireServer("Recall")
		end
		return
	end

	if now - lastCastTime < COOLDOWN then return end
	if not aiming then
		createPreview()
	end
end)

UIS.InputEnded:Connect(function(input)
	local myKey = getMyKey()
	if not myKey or input.KeyCode ~= myKey then return end
	if not aiming then return end

	local aimPoint = computeAimPoint()
	clearPreview()

	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	if arilsActive or (tick() - lastCastTime < COOLDOWN) then return end

	RubyRip:FireServer("Volley", aimPoint)
	doFovPunch(-2.0)
end)

char.AncestryChanged:Connect(function(_, parent)
	if not parent then
		clearPreview()
	end
end)
