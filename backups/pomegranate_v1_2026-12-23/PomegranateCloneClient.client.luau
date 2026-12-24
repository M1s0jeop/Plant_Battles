-- PomegranateCloneClient: Zed-W style Living Shadow ability ("pomegranate_clone").
-- Tap to quick-place or hold to preview placement (RMB cancels). Recast while active to swap positions.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local char = script.Parent
local root = char:WaitForChild("HumanoidRootPart")
local camera = workspace.CurrentCamera

local Abilities = RS:WaitForChild("Abilities")
local PomegranateClone = Abilities:WaitForChild("PomegranateClone")

local ABILITY_ID = "pomegranate_clone"
local COOLDOWN = 14.0
local MAX_RANGE = 55.0

local lastCastTime = -COOLDOWN
local cloneActive = false
local hasSwapped = false
local cloneExpiresAt = 0

local aiming = false
local previewFolder = nil
local ghostRoot = nil
local rangeRing = nil
local targetDisc = nil

local SLOT_KEYCODES = {
	[1] = Enum.KeyCode.Q,
	[2] = Enum.KeyCode.E,
	[3] = Enum.KeyCode.R,
	[4] = Enum.KeyCode.F,
}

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

local function computeAimPosition()
	local r = char:FindFirstChild("HumanoidRootPart") or root
	local startPos = r and r.Position or Vector3.new(0, 3, 0)

	local vp = camera.ViewportSize
	local ray = camera:ViewportPointToRay(vp.X / 2, vp.Y / 2)

	local aimIgnore = { char }
	if previewFolder then table.insert(aimIgnore, previewFolder) end
	local clonesFolder = workspace:FindFirstChild("ShadowClones")
	if clonesFolder then table.insert(aimIgnore, clonesFolder) end

	local aimRP = RaycastParams.new()
	aimRP.FilterType = Enum.RaycastFilterType.Exclude
	aimRP.FilterDescendantsInstances = aimIgnore

	local hit = workspace:Raycast(ray.Origin, ray.Direction * 220, aimRP)
	local rawTarget = hit and hit.Position or (ray.Origin + ray.Direction * MAX_RANGE)

	local flatDelta = Vector3.new(rawTarget.X - startPos.X, 0, rawTarget.Z - startPos.Z)
	local flatLook
	if flatDelta.Magnitude < 0.05 then
		local look = r and r.CFrame.LookVector or Vector3.new(0, 0, -1)
		flatLook = Vector3.new(look.X, 0, look.Z)
		flatLook = (flatLook.Magnitude >= 0.01) and flatLook.Unit or Vector3.new(0, 0, -1)
		flatDelta = flatLook * 20
	else
		flatLook = flatDelta.Unit
	end

	local clampedDist = math.min(flatDelta.Magnitude, MAX_RANGE)
	local destXZ = startPos + flatLook * clampedDist

	-- Ground snap ignoring mobs & clones
	local mapFolder = workspace:FindFirstChild("Map")
	local activeMobs = mapFolder and mapFolder:FindFirstChild("ActiveMobs")
	if activeMobs then table.insert(aimIgnore, activeMobs) end
	local gRP = RaycastParams.new()
	gRP.FilterType = Enum.RaycastFilterType.Exclude
	gRP.FilterDescendantsInstances = aimIgnore
	local gHit = workspace:Raycast(destXZ + Vector3.new(0, 12, 0), Vector3.new(0, -60, 0), gRP)
	local gy = gHit and gHit.Position.Y or (startPos.Y - 3)

	return Vector3.new(destXZ.X, gy + 3.0, destXZ.Z), flatLook, startPos, gy
end

local function clearPreview()
	aiming = false
	if previewFolder then
		previewFolder:Destroy()
		previewFolder = nil
	end
	ghostRoot = nil
	rangeRing = nil
	targetDisc = nil
end

local function createPreview()
	clearPreview()
	aiming = true

	previewFolder = Instance.new("Folder")
	previewFolder.Name = "PomegranateShadowPreview"
	previewFolder.Parent = workspace

	-- Translucent crimson dummy ghost
	local ghostModel = Instance.new("Model")
	ghostModel.Name = "GhostDummy"
	ghostModel.Parent = previewFolder

	local function makeGhostPart(name, size, offsetCF)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = Color3.fromRGB(225, 45, 80)
		p.Material = Enum.Material.Neon
		p.Transparency = 0.65
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = false
		p.Parent = ghostModel
		if ghostRoot then
			p.CFrame = ghostRoot.CFrame * offsetCF
			local wc = Instance.new("WeldConstraint")
			wc.Part0 = ghostRoot
			wc.Part1 = p
			wc.Parent = p
		end
		return p
	end

	local initPos, initLook = computeAimPosition()

	ghostRoot = Instance.new("Part")
	ghostRoot.Name = "GhostRoot"
	ghostRoot.Size = Vector3.new(2, 2, 1)
	ghostRoot.Transparency = 1
	ghostRoot.Anchored = true
	ghostRoot.CanCollide = false
	ghostRoot.CanQuery = false
	ghostRoot.CFrame = CFrame.lookAt(initPos, initPos + initLook)
	ghostRoot.Parent = ghostModel

	makeGhostPart("Torso", Vector3.new(2, 2, 1), CFrame.new(0, 0, 0))
	makeGhostPart("Head", Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 1.5, 0))
	makeGhostPart("LeftArm", Vector3.new(1, 2, 1), CFrame.new(-1.5, 0, 0))
	makeGhostPart("RightArm", Vector3.new(1, 2, 1), CFrame.new(1.5, 0, 0))
	makeGhostPart("LeftLeg", Vector3.new(1, 2, 1), CFrame.new(-0.5, -2, 0))
	makeGhostPart("RightLeg", Vector3.new(1, 2, 1), CFrame.new(0.5, -2, 0))

	targetDisc = Instance.new("Part")
	targetDisc.Shape = Enum.PartType.Cylinder
	targetDisc.Size = Vector3.new(0.15, 6, 6)
	targetDisc.Color = Color3.fromRGB(255, 70, 105)
	targetDisc.Material = Enum.Material.Neon
	targetDisc.Transparency = 0.4
	targetDisc.Anchored = true
	targetDisc.CanCollide = false
	targetDisc.CanQuery = false
	targetDisc.Parent = previewFolder

	rangeRing = Instance.new("Part")
	rangeRing.Shape = Enum.PartType.Cylinder
	rangeRing.Size = Vector3.new(0.1, MAX_RANGE * 2, MAX_RANGE * 2)
	rangeRing.Color = Color3.fromRGB(195, 30, 65)
	rangeRing.Material = Enum.Material.Neon
	rangeRing.Transparency = 0.85
	rangeRing.Anchored = true
	rangeRing.CanCollide = false
	rangeRing.CanQuery = false
	rangeRing.Parent = previewFolder
end

RunService.RenderStepped:Connect(function()
	if not aiming or not ghostRoot or not ghostRoot.Parent then return end
	local pos, flatLook, startPos, gy = computeAimPosition()
	ghostRoot.CFrame = CFrame.lookAt(pos, pos + flatLook)
	if targetDisc then
		targetDisc.CFrame = CFrame.new(pos.X, gy + 0.08, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	end
	if rangeRing then
		rangeRing.CFrame = CFrame.new(startPos.X, startPos.Y - 2.9, startPos.Z) * CFrame.Angles(0, 0, math.rad(90))
	end
end)

RunService.Heartbeat:Connect(function()
	local now = tick()
	if cloneActive and now >= cloneExpiresAt then
		cloneActive = false
	end

	local stackText = nil
	local displayLastUsed = lastCastTime
	local displayCd = COOLDOWN

	if cloneActive then
		local remClone = math.max(0, cloneExpiresAt - now)
		if not hasSwapped then
			stackText = string.format("[SWAP %.1fs]", remClone)
			displayLastUsed = 0
			displayCd = 0
		else
			stackText = string.format("[CLONE %.1fs]", remClone)
		end
	end

	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	_G.AbilityCooldowns[ABILITY_ID] = {
		lastUsed = displayLastUsed,
		cd = displayCd,
		stackText = stackText,
	}
end)

PomegranateClone.OnClientEvent:Connect(function(eventType, arg1)
	if eventType == "Spawned" then
		local dur = (type(arg1) == "number") and arg1 or 10.0
		cloneActive = true
		hasSwapped = false
		lastCastTime = tick()
		cloneExpiresAt = lastCastTime + dur
	elseif eventType == "Swapped" then
		hasSwapped = true
		if typeof(arg1) == "CFrame" then
			local r = char:FindFirstChild("HumanoidRootPart") or root
			if r and r.Parent then
				r.AssemblyLinearVelocity = Vector3.zero
				r.CFrame = arg1
			end
		end
	elseif eventType == "Expired" then
		cloneActive = false
		cloneExpiresAt = 0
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

	if cloneActive and not hasSwapped and tick() < cloneExpiresAt then
		PomegranateClone:FireServer("Swap")
		return
	end

	if tick() - lastCastTime < COOLDOWN then return end
	if not aiming then
		createPreview()
	end
end)

UIS.InputEnded:Connect(function(input)
	local myKey = getMyKey()
	if not myKey or input.KeyCode ~= myKey then return end
	if not aiming then return end

	local aimedPos = computeAimPosition()
	clearPreview()

	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	if tick() - lastCastTime < COOLDOWN then return end

	lastCastTime = tick()
	PomegranateClone:FireServer("Spawn", aimedPos)
end)

char.AncestryChanged:Connect(function(_, parent)
	if not parent then
		clearPreview()
	end
end)
