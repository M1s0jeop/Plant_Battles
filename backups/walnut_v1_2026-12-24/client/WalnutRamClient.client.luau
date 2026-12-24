-- WalnutRamClient: Stage 3 of Walnut ("walnut_ram" — Shellbreaker).
-- Hold key to brace behind a walnut siege shield & preview charge corridor (+ Wall-Nut Bowling lines).
-- Release to charge forward; press RMB while bracing to cancel cleanly; press key mid-rush to ground-slam early!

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
local WalnutRam = Abilities:WaitForChild("WalnutRam")

local ABILITY_ID = "walnut_ram"
local COOLDOWN = 13.0
local MIN_DIST = 20.0
local MAX_DIST = 44.0
local CHARGE_TIME_NORMAL = 1.40
local CHARGE_TIME_IRONBARK = 0.95
local BOWLING_WALL_DIST = 7.5
local BOWLING_FAN_ANGLES = { -14, -5, 5, 14 }

local SLOT_KEYCODES = {
	[1] = Enum.KeyCode.Q,
	[2] = Enum.KeyCode.E,
	[3] = Enum.KeyCode.R,
	[4] = Enum.KeyCode.F,
}

local lastCastTime = -COOLDOWN
local charging = false
local heldKey = nil
local chargeStart = 0
local rushing = false
local canCancelAt = 0
local rushDirClient = Vector3.new(0, 0, -1)
local activeBV = nil
local flashTagUntil = 0
local flashTagText = nil

local previewFolder = nil
local corridorFill, leftRail, rightRail, endRing
local bowlingRays = {}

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

local function distPointToSegment(p, a, b)
	local ab = b - a
	local lenSq = ab:Dot(ab)
	if lenSq < 1e-6 then
		return (p - a).Magnitude
	end
	local t = math.clamp((p - a):Dot(ab) / lenSq, 0, 1)
	return (p - (a + ab * t)).Magnitude
end

local function computeChargeState()
	local isIron = char:GetAttribute("WalnutHelmetActive") == true
	local maxTime = isIron and CHARGE_TIME_IRONBARK or CHARGE_TIME_NORMAL
	local alpha = math.clamp((tick() - chargeStart) / maxTime, 0, 1)
	local dist = MIN_DIST + alpha * (MAX_DIST - MIN_DIST)
	return alpha, dist, isIron
end

local function getFlatAimDir()
	local r = char:FindFirstChild("HumanoidRootPart") or root
	local look = camera and camera.CFrame.LookVector or (r and r.CFrame.LookVector) or Vector3.new(0, 0, -1)
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then
		flat = r and Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z) or Vector3.new(0, 0, -1)
	end
	return (flat.Magnitude > 0.01) and flat.Unit or Vector3.new(0, 0, -1)
end

local function clearPreview()
	charging = false
	heldKey = nil
	if previewFolder then
		previewFolder:Destroy()
		previewFolder = nil
	end
	corridorFill = nil
	leftRail = nil
	rightRail = nil
	endRing = nil
	bowlingRays = {}
end

local function makePreviewPart(name, size, color, trans, shape)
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
	charging = true
	chargeStart = tick()

	previewFolder = Instance.new("Folder")
	previewFolder.Name = "WalnutRamAimPreview"
	previewFolder.Parent = workspace

	corridorFill = makePreviewPart("CorridorFill", Vector3.new(5.2, 0.08, MIN_DIST), Color3.fromRGB(195, 135, 58), 0.58)
	leftRail = makePreviewPart("LeftRail", Vector3.new(0.26, 0.14, MIN_DIST), Color3.fromRGB(255, 190, 85), 0.25)
	rightRail = makePreviewPart("RightRail", Vector3.new(0.26, 0.14, MIN_DIST), Color3.fromRGB(255, 190, 85), 0.25)
	endRing = makePreviewPart("EndSlamRing", Vector3.new(0.16, 7.0, 7.0), Color3.fromRGB(255, 200, 95), 0.3, Enum.PartType.Cylinder)

	for i = 1, 4 do
		bowlingRays[i] = makePreviewPart("BowlingRay_" .. i, Vector3.new(0.32, 0.12, 48), Color3.fromRGB(255, 215, 95), 1.0)
	end
end

local function updatePreview()
	if not charging or not previewFolder then return end
	local r = char:FindFirstChild("HumanoidRootPart") or root
	if not r then return end

	local _, dist, isIron = computeChargeState()
	local dir = getFlatAimDir()
	local right = Vector3.new(-dir.Z, 0, dir.X)

	-- Rotate character softly toward aim direction while bracing
	r.CFrame = CFrame.lookAt(r.Position, r.Position + dir)

	local basePos = r.Position - Vector3.new(0, 2.2, 0)
	local endPos = basePos + dir * dist
	local midPos = basePos + dir * (dist * 0.5)

	local fillColor = isIron and Color3.fromRGB(255, 195, 65) or Color3.fromRGB(185, 130, 58)
	local railColor = isIron and Color3.fromRGB(255, 235, 130) or Color3.fromRGB(255, 185, 80)

	corridorFill.Size = Vector3.new(5.4, 0.08, dist)
	corridorFill.CFrame = CFrame.lookAt(midPos, endPos)
	corridorFill.Color = fillColor

	leftRail.Size = Vector3.new(0.26, 0.14, dist)
	leftRail.CFrame = CFrame.lookAt(midPos - right * 2.7, endPos - right * 2.7)
	leftRail.Color = railColor

	rightRail.Size = Vector3.new(0.26, 0.14, dist)
	rightRail.CFrame = CFrame.lookAt(midPos + right * 2.7, endPos + right * 2.7)
	rightRail.Color = railColor

	endRing.CFrame = CFrame.new(endPos) * CFrame.Angles(0, 0, math.rad(90))
	endRing.Color = railColor

	-- Detect own WalnutWall along the rush line & light up Bowling preview rays
	local ownWall = workspace:FindFirstChild("WalnutWall_" .. localPlayer.Name)
	local wallNuts = {}
	local hitsOwnWall = false
	if ownWall then
		for _, nutModel in ipairs(ownWall:GetChildren()) do
			local nRoot = nutModel:FindFirstChild("HumanoidRootPart")
			local nHum = nutModel:FindFirstChildOfClass("Humanoid")
			if nRoot and nHum and nHum.Health > 0 then
				table.insert(wallNuts, nRoot.Position)
				if distPointToSegment(nRoot.Position, r.Position, r.Position + dir * dist) <= BOWLING_WALL_DIST then
					hitsOwnWall = true
				end
			end
		end
	end

	for i = 1, 4 do
		local ray = bowlingRays[i]
		if hitsOwnWall and wallNuts[i] then
			local shotDir = (CFrame.Angles(0, math.rad(BOWLING_FAN_ANGLES[i] or 0), 0) * dir).Unit
			local origin = Vector3.new(wallNuts[i].X, wallNuts[i].Y, wallNuts[i].Z)
			local tip = origin + shotDir * 48
			ray.Transparency = 0.25
			ray.Size = Vector3.new(0.36, 0.12, 48)
			ray.CFrame = CFrame.lookAt(origin + shotDir * 24, tip)
		else
			ray.Transparency = 1
		end
	end
end

local function cancelBrace()
	if not charging then return end
	clearPreview()
	WalnutRam:FireServer("BraceCancel")
end

local function releaseRush()
	if not charging then return end
	local alpha = computeChargeState()
	local dir = getFlatAimDir()
	clearPreview()

	if hum.Health <= 0 or not char.Parent then
		WalnutRam:FireServer("BraceCancel")
		return
	end
	if char:GetAttribute("VineRooted") or char:GetAttribute("RubyRooted") or char:GetAttribute("WalnutStunned") then
		WalnutRam:FireServer("BraceCancel")
		return
	end

	WalnutRam:FireServer("Rush", dir, alpha)
end

local function stopRushPhysics()
	rushing = false
	if activeBV and activeBV.Parent then
		activeBV:Destroy()
	end
	activeBV = nil
	local r = char:FindFirstChild("HumanoidRootPart") or root
	if r then
		r.AssemblyLinearVelocity = Vector3.new(0, math.min(0, r.AssemblyLinearVelocity.Y), 0)
	end
end

local function pulseCameraFOV(delta, inTime, outTime)
	local base = camera.FieldOfView
	TweenService:Create(camera, TweenInfo.new(inTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		FieldOfView = math.clamp(base + delta, 65, 92),
	}):Play()
	task.delay(inTime, function()
		TweenService:Create(camera, TweenInfo.new(outTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			FieldOfView = base,
		}):Play()
	end)
end

-- ============================================================
-- INPUT & SERVER EVENTS
-- ============================================================

UIS.InputBegan:Connect(function(input, gp)
	if gp or UIS:GetFocusedTextBox() then return end

	if input.UserInputType == Enum.UserInputType.MouseButton2 and charging then
		cancelBrace()
		return
	end

	if hum.Health <= 0 or not char.Parent then return end
	local myKey = getMyKey()
	if not myKey or input.KeyCode ~= myKey then return end

	-- Pressing key again mid-rush triggers early ground SlamCancel
	if rushing then
		if tick() >= canCancelAt then
			WalnutRam:FireServer("SlamCancel")
		end
		return
	end

	if charging then return end
	if tick() - lastCastTime < COOLDOWN then return end
	if char:GetAttribute("VineRooted") or char:GetAttribute("RubyRooted") or char:GetAttribute("WalnutStunned") then return end

	createPreview(myKey)
	WalnutRam:FireServer("BraceStart")
end)

UIS.InputEnded:Connect(function(input)
	if not charging then return end
	local myKey = getMyKey()
	if (heldKey and input.KeyCode == heldKey) or (myKey and input.KeyCode == myKey) then
		releaseRush()
	end
end)

WalnutRam.OnClientEvent:Connect(function(eventType, arg1, arg2, arg3, arg4)
	if eventType == "RushStart" then
		local dir, speed, dist = arg1, arg2, arg3
		stopRushPhysics()
		rushing = true
		canCancelAt = tick() + 0.15
		rushDirClient = dir or getFlatAimDir()
		lastCastTime = tick()

		local r = char:FindFirstChild("HumanoidRootPart") or root
		if r then
			r.CFrame = CFrame.lookAt(r.Position, r.Position + rushDirClient)
			local bv = Instance.new("BodyVelocity")
			bv.Name = "WalnutRamVelocity"
			bv.MaxForce = Vector3.new(1e5, 0, 1e5)
			bv.P = 15000
			bv.Velocity = rushDirClient * speed
			bv.Parent = r
			activeBV = bv
			pulseCameraFOV(8, 0.1, (dist / speed) + 0.12)
		end

		local startTick = lastCastTime
		task.delay((dist / speed) + 0.5, function()
			if rushing and lastCastTime == startTick then
				stopRushPhysics()
			end
		end)
	elseif eventType == "RushEnd" then
		local _, cooldownRem, tag = arg1, arg2, arg3
		stopRushPhysics()
		if type(cooldownRem) == "number" then
			lastCastTime = tick() - (COOLDOWN - cooldownRem)
		end
		if type(tag) == "string" and tag ~= "" then
			flashTagText = tag
			flashTagUntil = tick() + 1.4
		end
	end
end)

-- ============================================================
-- RENDER LOOP (PREVIEW + RUSH ORIENTATION + HUD COOLDOWN)
-- ============================================================

local lastDustAt = 0
RunService.RenderStepped:Connect(function()
	if charging then
		updatePreview()
	elseif rushing then
		local r = char:FindFirstChild("HumanoidRootPart") or root
		if r then
			r.CFrame = CFrame.lookAt(r.Position, r.Position + rushDirClient)
			if tick() - lastDustAt >= 0.05 then
				lastDustAt = tick()
				local dust = Instance.new("Part")
				dust.Size = Vector3.new(0.8, 0.3, 0.8)
				dust.Color = Color3.fromRGB(165, 120, 68)
				dust.Material = Enum.Material.Wood
				dust.Transparency = 0.25
				dust.Anchored = true
				dust.CanCollide = false
				dust.CanQuery = false
				dust.CastShadow = false
				dust.CFrame = CFrame.new(r.Position - Vector3.new(0, 2.3, 0)) * CFrame.Angles(0, math.random() * 6, 0)
				dust.Parent = workspace
				TweenService:Create(dust, TweenInfo.new(0.28), { Size = Vector3.new(1.8, 0.1, 1.8), Transparency = 1 }):Play()
				Debris:AddItem(dust, 0.3)
			end
		end
	end

	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	local now = tick()

	if charging then
		local alpha, _, isIron = computeChargeState()
		local pct = math.floor(alpha * 100)
		_G.AbilityCooldowns[ABILITY_ID] = {
			lastUsed = now,
			cd = 0,
			stackText = isIron and ("[IRONBARK " .. pct .. "%]") or ("[CHARGE " .. pct .. "%]"),
		}
	elseif rushing then
		_G.AbilityCooldowns[ABILITY_ID] = {
			lastUsed = now,
			cd = 0,
			stackText = "[SLAM!]",
		}
	else
		_G.AbilityCooldowns[ABILITY_ID] = {
			lastUsed = lastCastTime,
			cd = COOLDOWN,
			stackText = (now < flashTagUntil) and flashTagText or nil,
		}
	end
end)

hum.Died:Connect(function()
	clearPreview()
	stopRushPhysics()
end)

char.AncestryChanged:Connect(function(_, parent)
	if not parent then
		clearPreview()
		stopRushPhysics()
	end
end)

UIS.WindowFocusReleased:Connect(cancelBrace)
