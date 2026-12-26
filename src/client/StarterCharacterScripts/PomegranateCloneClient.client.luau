-- PomegranateCloneClient: Zed-W style Living Shadow ability ("pomegranate_clone").
-- Tap to quick-place or hold to preview placement (RMB cancels). Recast while active to swap positions.

local Players = game:GetService("Players")
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local char = script.Parent
local root = char:WaitForChild("HumanoidRootPart")
local camera = workspace.CurrentCamera

local Abilities = RS:WaitForChild("Abilities")
local PomegranateClone = Abilities:WaitForChild("PomegranateClone")
local Moves = require(RS:WaitForChild("PomMoves"))

local ABILITY_ID = "pomegranate_clone"
local COOLDOWN = 14.0
local MAX_RANGE = 55.0
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("pomegranate_clone")):Connect(Up.live(myself, "pomegranate_clone", COOLDOWN, function(v) COOLDOWN = v MAX_RANGE = 55 * Up.dmg(myself, "pomegranate_clone") end))

local lastCastTime = -COOLDOWN
local cloneActive = false
local hasSwapped = false
local cloneExpiresAt = 0

local aiming = false
local preview = nil -- what you see while aiming (Moves.shadowAim)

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

	local from, way = UIS.ray(char, not UIS.touch())
	local ray = { Origin = from, Direction = way }

	local aimIgnore = { char }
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
	if preview then
		preview.kill()
		preview = nil
	end
end

local function createPreview()
	clearPreview()
	aiming = true
	preview = Moves.shadowAim(MAX_RANGE)
end

RunService.RenderStepped:Connect(function(dt)
	if not aiming or not preview then return end
	local pos, _, startPos, gy = computeAimPosition()
	preview.move(Vector3.new(pos.X, gy, pos.Z), startPos - Vector3.new(0, 2.9, 0), dt)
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
	Moves.act(char, Moves.Pose.SUMMON)
end)

char.AncestryChanged:Connect(function(_, parent)
	if not parent then
		clearPreview()
	end
end)
