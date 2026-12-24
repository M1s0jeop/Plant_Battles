-- PetalWaltzHandler: Stage 3 of Rose Bush ("petal_waltz" — Crimson Waltz).
-- Cast 1 ("Throw"): Throws a spinning 3D crimson rose (up to 52 studs, 115 studs/s, 3.6-stud swept hit).
--   • Enemy Hit: Deals 16 dmg & Marks target (5.0s) with hovering 3D rose, ring, and crimson tether.
--   • Miss/Wall/Max Range: Plants a 4.5s Ground Rose Blossom.
-- Cast 2 ("Blink", within 85 studs & after 0.22s arm delay):
--   • Marked Target: Blinks caster 4.2 studs directly behind target facing their back (wall-safe + ground snap),
--     setting up guaranteed RoseThorn Backstab CRITs, deals 24 AoE dmg (13-stud radius), and applies 3.5s
--     Petal Resonance — next follow-up hit >= 6 dmg (after 0.12s arm) erupts in Grand Rose Bloom (+28 or +36
--     dmg AoE in 14 studs) and refunds 3.5s off petal_waltz cooldown!
--   • Ground Blossom: Blinks caster to Blossom and triggers a 12-stud 360° Petal Cyclone (20 dmg + knockup).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Abilities = RS:WaitForChild("Abilities")
local PetalWaltz = Abilities:WaitForChild("PetalWaltz")

local COOLDOWN = 12.0
local THROW_RANGE = 52.0
local THROW_SPEED = 115.0
local HIT_RADIUS = 3.6
local THROW_DAMAGE = 16

local MARK_DURATION = 5.0
local BLOSSOM_DURATION = 4.5
local BLINK_ARM_DELAY = 0.22
local BLINK_MAX_RANGE = 85.0
local BLINK_BEHIND_DIST = 4.2

local MARK_BLINK_AOE_RADIUS = 13.0
local MARK_BLINK_DAMAGE = 24

local RESONANCE_DURATION = 3.5
local RESONANCE_ARM_DELAY = 0.12
local RESONANCE_MIN_HIT = 6
local RESONANCE_HEAVY_THRESHOLD = 24
local RESONANCE_BASE_DAMAGE = 28
local RESONANCE_HEAVY_DAMAGE = 36
local RESONANCE_AOE_RADIUS = 14.0
local CDR_REFUND = 3.5

local BLOSSOM_CYCLONE_RADIUS = 12.0
local BLOSSOM_CYCLONE_DAMAGE = 20

local ROSE_CRIMSON = Color3.fromRGB(235, 50, 105)
local ROSE_BRIGHT = Color3.fromRGB(255, 115, 165)
local ROSE_DARK = Color3.fromRGB(145, 18, 52)
local STEM_GREEN = Color3.fromRGB(50, 135, 60)
local SHADOW_ROSE = Color3.fromRGB(205, 35, 95)
local SHADOW_GLOW = Color3.fromRGB(255, 85, 145)

-- Dedicated VFX container so raycasts ignore roses, blossoms, rings, and resonance petals
local rosePetalsFolder = workspace:FindFirstChild("RosePetals")
if not rosePetalsFolder then
	rosePetalsFolder = Instance.new("Folder")
	rosePetalsFolder.Name = "RosePetals"
	rosePetalsFolder.Parent = workspace
end

local playerStates = {} -- [Player] = { cooldownEndsAt, castSeq, activeWindow, charConns }

-- ============================================================
-- TARGET & RAYCAST HELPERS
-- ============================================================

local function getAllTargetModels(casterChar)
	local results = {}
	local seen = {}

	local function collect(container)
		if not container then return end
		for _, m in ipairs(container:GetChildren()) do
			if m:IsA("Model")
				and m ~= casterChar
				and m.Name ~= "Gardener"
				and not m:GetAttribute("IsShadowClone")
				and not m:GetAttribute("PvPSafe")
				and not seen[m]
			then
				seen[m] = true
				local tRoot = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
				local tHum = m:FindFirstChildOfClass("Humanoid")
				if tRoot and tHum and tHum.Health > 0 then
					table.insert(results, { model = m, root = tRoot, hum = tHum })
				end
			end
		end
	end

	collect(workspace)
	local mapFolder = workspace:FindFirstChild("Map")
	collect(mapFolder and mapFolder:FindFirstChild("ActiveMobs"))

	return results
end

local function buildWorldExclude()
	local exclude = { rosePetalsFolder }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(exclude, p.Character)
		end
	end
	local clonesFolder = workspace:FindFirstChild("ShadowClones")
	if clonesFolder then table.insert(exclude, clonesFolder) end
	local arilsFolder = workspace:FindFirstChild("RubyArils")
	if arilsFolder then table.insert(exclude, arilsFolder) end
	local mapFolder = workspace:FindFirstChild("Map")
	local activeMobs = mapFolder and mapFolder:FindFirstChild("ActiveMobs")
	if activeMobs then table.insert(exclude, activeMobs) end
	local dummy = workspace:FindFirstChild("Dummy")
	if dummy then table.insert(exclude, dummy) end
	return exclude
end

local function distPointToSegment(p, a, b)
	local ab = b - a
	local abLenSq = ab:Dot(ab)
	if abLenSq < 1e-6 then
		return (p - a).Magnitude, 0
	end
	local t = math.clamp((p - a):Dot(ab) / abLenSq, 0, 1)
	local closest = a + ab * t
	return (p - closest).Magnitude, t
end

local function getSafeGroundY(pos, fallbackY, maxDrop)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = buildWorldExclude()
	local hit = workspace:Raycast(Vector3.new(pos.X, pos.Y + 8, pos.Z), Vector3.new(0, -35, 0), rp)
	if hit then
		local snapY = hit.Position.Y + 3.1
		if maxDrop and (fallbackY - snapY) > maxDrop then
			return fallbackY
		end
		return snapY
	end
	return fallbackY
end

local function getSurfaceY(pos)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = buildWorldExclude()
	local hit = workspace:Raycast(Vector3.new(pos.X, pos.Y + 8, pos.Z), Vector3.new(0, -45, 0), rp)
	return hit and hit.Position.Y or pos.Y
end

-- Wall-safe teleport point behind targetRoot so the caster faces their back cleanly
local function computeSafeBehindCFrame(targetRoot)
	local look = targetRoot.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.01 then
		flatLook = Vector3.new(0, 0, -1)
	else
		flatLook = flatLook.Unit
	end
	local behindDir = -flatLook

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = buildWorldExclude()

	local rayOrigin = targetRoot.Position + Vector3.new(0, 1.0, 0)
	local wallHit = workspace:Raycast(rayOrigin, behindDir * (BLINK_BEHIND_DIST + 2.2), rp)
	local safeDist = BLINK_BEHIND_DIST
	if wallHit then
		safeDist = math.max(0.8, wallHit.Distance - 2.0)
	end

	local candidatePos = targetRoot.Position + behindDir * safeDist
	local finalY = getSafeGroundY(candidatePos, targetRoot.Position.Y, 10)
	local destPos = Vector3.new(candidatePos.X, finalY, candidatePos.Z)
	local facePos = Vector3.new(targetRoot.Position.X, finalY, targetRoot.Position.Z)
	return CFrame.lookAt(destPos, facePos)
end

-- ============================================================
-- VISUAL EFFECTS HELPERS (PURE PROCEDURAL 3D)
-- ============================================================

local function spawnFloatingPopup(worldPos, text, color, isBig)
	local anchor = Instance.new("Part")
	anchor.Name = "PetalPopupAnchor"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Position = worldPos + Vector3.new(math.random(-12, 12) / 10, 2.2, math.random(-12, 12) / 10)
	anchor.Parent = rosePetalsFolder

	local gui = Instance.new("BillboardGui")
	gui.Size = isBig and UDim2.new(0, 210, 0, 52) or UDim2.new(0, 130, 0, 38)
	gui.AlwaysOnTop = true
	gui.Parent = anchor

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.2
	label.TextStrokeColor3 = Color3.fromRGB(35, 5, 18)
	label.Parent = gui

	TweenService:Create(anchor, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = anchor.Position + Vector3.new(0, isBig and 4.2 or 2.8, 0),
	}):Play()
	TweenService:Create(label, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(anchor, 0.9)
end

-- Builds a layered 3D low-poly Rose Model anchored around a central core part
local function createRoseModel(scale, isShadow, withTrail)
	scale = scale or 1
	local model = Instance.new("Model")
	model.Name = isShadow and "ShadowRose3D" or "CrimsonRose3D"

	local coreColor = isShadow and SHADOW_GLOW or ROSE_BRIGHT
	local outerColor = isShadow and SHADOW_ROSE or ROSE_CRIMSON
	local darkColor = isShadow and Color3.fromRGB(95, 12, 48) or ROSE_DARK
	local leafColor = isShadow and Color3.fromRGB(70, 25, 65) or STEM_GREEN

	local core = Instance.new("Part")
	core.Name = "Core"
	core.Shape = Enum.PartType.Ball
	core.Size = Vector3.new(0.95, 0.95, 0.95) * scale
	core.Color = coreColor
	core.Material = Enum.Material.Neon
	core.Anchored = true
	core.CanCollide = false
	core.CanQuery = false
	core.CastShadow = false
	core.Parent = model
	model.PrimaryPart = core

	local petals = {}

	local function addSubPart(name, size, color, mat, relCF)
		local baseSz = size * scale
		local p = Instance.new("Part")
		p.Name = name
		p.Size = baseSz
		p.Color = color
		p.Material = mat
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = false
		p.Parent = model
		table.insert(petals, { part = p, baseSize = baseSz, offset = relCF })
		return p
	end

	-- 6 Cupped outer petals + 4 inner spiral petals + 3 sepal leaves
	for i = 1, 6 do
		local a = (i / 6) * math.pi * 2
		local rel = CFrame.Angles(0, a, 0)
			* CFrame.new(0, 0.08 * scale, -0.58 * scale)
			* CFrame.Angles(math.rad(-26), 0, math.rad(12))
		addSubPart("OuterPetal", Vector3.new(0.75, 0.85, 0.16), outerColor, Enum.Material.SmoothPlastic, rel)
	end
	for i = 1, 4 do
		local a = (i / 4) * math.pi * 2 + 0.4
		local rel = CFrame.Angles(0, a, 0)
			* CFrame.new(0, 0.22 * scale, -0.34 * scale)
			* CFrame.Angles(math.rad(-14), 0, math.rad(-10))
		addSubPart("InnerPetal", Vector3.new(0.52, 0.62, 0.14), darkColor, Enum.Material.Neon, rel)
	end
	for i = 1, 3 do
		local a = (i / 3) * math.pi * 2
		local rel = CFrame.Angles(0, a, 0)
			* CFrame.new(0, -0.36 * scale, -0.45 * scale)
			* CFrame.Angles(math.rad(-58), 0, 0)
		addSubPart("SepalLeaf", Vector3.new(0.32, 0.1, 0.65), leafColor, Enum.Material.SmoothPlastic, rel)
	end

	if withTrail then
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.45 * scale, 0)
		a0.Parent = core
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.45 * scale, 0)
		a1.Parent = core

		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, coreColor),
			ColorSequenceKeypoint.new(1, outerColor),
		})
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		})
		trail.Lifetime = 0.28
		trail.MinLength = 0.1
		trail.LightEmission = 0.8
		trail.Parent = core
	end

	local coreBaseSize = core.Size

	local function setCenterCFrame(cf, mult)
		local m = mult or 1
		core.Size = coreBaseSize * m
		core.CFrame = cf
		for _, entry in ipairs(petals) do
			if entry.part.Parent then
				entry.part.Size = entry.baseSize * m
				local scaledOffset = CFrame.new(entry.offset.Position * m) * (entry.offset - entry.offset.Position)
				entry.part.CFrame = cf * scaledOffset
			end
		end
	end

	return model, core, setCenterCFrame
end

local function spawnPetalBurst(centerPos, count, radiusSpread, isShadow, bigExplosion)
	for i = 1, count do
		local petal = Instance.new("Part")
		petal.Name = "BurstPetal"
		petal.Size = bigExplosion and Vector3.new(0.95, 0.16, 1.35) or Vector3.new(0.65, 0.12, 0.85)
		if isShadow then
			petal.Color = (i % 2 == 0) and SHADOW_GLOW or SHADOW_ROSE
		else
			petal.Color = (i % 2 == 0) and ROSE_BRIGHT or ROSE_CRIMSON
		end
		petal.Material = Enum.Material.Neon
		petal.Transparency = 0.1
		petal.Anchored = true
		petal.CanCollide = false
		petal.CanQuery = false
		petal.CastShadow = false

		local a = (i / count) * math.pi * 2 + math.random() * 0.45
		local elev = math.random(-15, 55) / 10
		petal.CFrame = CFrame.new(centerPos) * CFrame.Angles(math.random() * 3, a, math.random() * 3)
		petal.Parent = rosePetalsFolder

		local dist = radiusSpread * (0.65 + math.random() * 0.55)
		local endPos = centerPos + Vector3.new(math.cos(a) * dist, elev, math.sin(a) * dist)
		TweenService:Create(petal, TweenInfo.new(bigExplosion and 0.55 or 0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(endPos) * CFrame.Angles(math.random() * 7, a + 3.2, math.random() * 7),
			Transparency = 1,
			Size = Vector3.new(0.15, 0.05, 0.2),
		}):Play()
		Debris:AddItem(petal, 0.6)
	end
end

local function spawnExpandingRing(centerPos, maxDiameter, color, duration)
	local ring = Instance.new("Part")
	ring.Name = "PetalShockRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.35, 3.0, 3.0)
	ring.CFrame = CFrame.new(centerPos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = color
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.2
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Parent = rosePetalsFolder

	TweenService:Create(ring, TweenInfo.new(duration or 0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.12, maxDiameter, maxDiameter),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, (duration or 0.34) + 0.05)
end

-- Spawn translucent rose-tinted afterimage when caster Phantom Steps
local function spawnAfterimage(char)
	local ghost = Instance.new("Model")
	ghost.Name = "RoseAfterimage"
	ghost.Parent = rosePetalsFolder

	for _, p in ipairs(char:GetChildren()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			local copy = Instance.new("Part")
			copy.Size = p.Size
			copy.CFrame = p.CFrame
			copy.Color = ROSE_CRIMSON
			copy.Material = Enum.Material.Neon
			copy.Transparency = 0.45
			copy.Anchored = true
			copy.CanCollide = false
			copy.CanQuery = false
			copy.CastShadow = false
			copy.Parent = ghost

			TweenService:Create(copy, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Transparency = 1,
			}):Play()
		end
	end
	Debris:AddItem(ghost, 0.45)
end

-- Swirling 360° Petal Cyclone VFX around centerPos (used by Ground Blossom & Shadow Clone Blink)
local function playCycloneVFX(centerPos, radius, isShadow)
	spawnExpandingRing(centerPos - Vector3.new(0, 2.2, 0), radius * 2.1, isShadow and SHADOW_GLOW or ROSE_BRIGHT, 0.38)
	spawnPetalBurst(centerPos, 18, radius * 0.95, isShadow, false)

	local numBlades = 12
	for i = 1, numBlades do
		local a = (i / numBlades) * math.pi * 2
		local slice = Instance.new("Part")
		slice.Name = "PetalCycloneArc"
		slice.Size = Vector3.new(2.2, 0.3, 3.6)
		slice.Color = (i % 2 == 0) and (isShadow and SHADOW_GLOW or ROSE_BRIGHT) or (isShadow and SHADOW_ROSE or ROSE_CRIMSON)
		slice.Material = Enum.Material.Neon
		slice.Transparency = 0.15
		slice.Anchored = true
		slice.CanCollide = false
		slice.CanQuery = false
		slice.CastShadow = false

		local startCF = CFrame.new(centerPos) * CFrame.Angles(0, a, math.rad(10)) * CFrame.new(0, 0.2, -3.2)
		local endCF = CFrame.new(centerPos) * CFrame.Angles(0, a + math.rad(-95), math.rad(-10)) * CFrame.new(0, 1.4, -radius)
		slice.CFrame = startCF
		slice.Parent = rosePetalsFolder

		TweenService:Create(slice, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = endCF,
			Size = Vector3.new(3.4, 0.1, 4.8),
			Transparency = 1,
		}):Play()
		Debris:AddItem(slice, 0.36)
	end
end

-- ============================================================
-- STATE CLEANUP & MARK / BLOSSOM / RESONANCE
-- ============================================================

local function getState(player)
	local st = playerStates[player]
	if not st then
		st = {
			cooldownEndsAt = 0,
			castSeq = 0,
			activeWindow = nil,
			charConns = {},
		}
		playerStates[player] = st
	end
	return st
end

local function clearActiveWindow(st)
	if not st or not st.activeWindow then return end
	local win = st.activeWindow
	st.activeWindow = nil

	if win.heartbeatConn then
		win.heartbeatConn:Disconnect()
	end
	for _, inst in ipairs(win.cleanupList) do
		if inst and inst.Parent then
			inst:Destroy()
		end
	end
	table.clear(win.cleanupList)
end

local function plantGroundBlossom(player, st, rawPos, castId, throwStartTime)
	clearActiveWindow(st)

	local surfY = getSurfaceY(rawPos)
	local blossomPos = Vector3.new(rawPos.X, surfY + 1.1, rawPos.Z)

	local cleanupList = {}
	local roseModel, _, setRoseCF = createRoseModel(1.45, false, false)
	roseModel.Name = "GroundRoseBlossom"
	roseModel.Parent = rosePetalsFolder
	table.insert(cleanupList, roseModel)

	local rune = Instance.new("Part")
	rune.Name = "BlossomRune"
	rune.Shape = Enum.PartType.Cylinder
	rune.Size = Vector3.new(0.18, 7.2, 7.2)
	rune.CFrame = CFrame.new(Vector3.new(blossomPos.X, surfY + 0.08, blossomPos.Z)) * CFrame.Angles(0, 0, math.rad(90))
	rune.Color = ROSE_CRIMSON
	rune.Material = Enum.Material.Neon
	rune.Transparency = 0.42
	rune.Anchored = true
	rune.CanCollide = false
	rune.CanQuery = false
	rune.CastShadow = false
	rune.Parent = rosePetalsFolder
	table.insert(cleanupList, rune)

	local startTime = tick()
	local expiresAt = startTime + BLOSSOM_DURATION

	local win = {
		kind = "Blossom",
		castId = castId,
		blossomPos = blossomPos,
		cleanupList = cleanupList,
		armedAt = (throwStartTime or startTime) + BLINK_ARM_DELAY,
		expiresAt = expiresAt,
	}

	win.heartbeatConn = RunService.Heartbeat:Connect(function()
		if st.activeWindow ~= win then return end
		local now = tick()
		if now >= expiresAt then
			clearActiveWindow(st)
			PetalWaltz:FireClient(player, "Expired", math.max(0, st.cooldownEndsAt - now))
			return
		end
		local t = now - startTime
		local bobY = math.sin(t * 3.8) * 0.35
		setRoseCF(CFrame.new(blossomPos + Vector3.new(0, bobY, 0)) * CFrame.Angles(0, t * 2.4, math.rad(8)))
	end)

	st.activeWindow = win
	PetalWaltz:FireClient(player, "Blossom", blossomPos, BLOSSOM_DURATION, math.max(0, st.cooldownEndsAt - startTime))
end

local function applyTargetMark(player, casterChar, st, targetEntry, castId, throwStartTime)
	clearActiveWindow(st)

	local targetModel = targetEntry.model
	local targetRoot = targetEntry.root
	local targetHum = targetEntry.hum

	local cleanupList = {}

	-- Hovering 3D spinning rose mark above victim
	local hoverRose, roseCore, setRoseCF = createRoseModel(1.25, false, false)
	hoverRose.Name = "MarkedRoseIcon"
	hoverRose.Parent = rosePetalsFolder
	table.insert(cleanupList, hoverRose)

	-- Ground indicator ring under victim
	local groundRing = Instance.new("Part")
	groundRing.Name = "MarkGroundRing"
	groundRing.Shape = Enum.PartType.Cylinder
	groundRing.Size = Vector3.new(0.16, 6.2, 6.2)
	groundRing.Color = ROSE_BRIGHT
	groundRing.Material = Enum.Material.Neon
	groundRing.Transparency = 0.32
	groundRing.Anchored = true
	groundRing.CanCollide = false
	groundRing.CanQuery = false
	groundRing.CastShadow = false
	groundRing.Parent = rosePetalsFolder
	table.insert(cleanupList, groundRing)

	-- Faint glowing crimson Beam tether from caster root to hovering rose
	local casterRoot = casterChar and casterChar:FindFirstChild("HumanoidRootPart")
	local att0 = Instance.new("Attachment")
	local att1 = Instance.new("Attachment")
	local beam = Instance.new("Beam")
	if casterRoot then
		att0.Parent = casterRoot
		att1.Parent = roseCore
		beam.Attachment0 = att0
		beam.Attachment1 = att1
		beam.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, ROSE_CRIMSON),
			ColorSequenceKeypoint.new(1, ROSE_BRIGHT),
		})
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(0.5, 0.35),
			NumberSequenceKeypoint.new(1, 0.55),
		})
		beam.Width0 = 0.25
		beam.Width1 = 0.42
		beam.FaceCamera = true
		beam.LightEmission = 0.9
		beam.Parent = roseCore
		table.insert(cleanupList, att0)
		table.insert(cleanupList, att1)
		table.insert(cleanupList, beam)
	end

	local startTime = tick()
	local expiresAt = startTime + MARK_DURATION

	local win = {
		kind = "Mark",
		castId = castId,
		targetModel = targetModel,
		targetRoot = targetRoot,
		targetHum = targetHum,
		cleanupList = cleanupList,
		armedAt = (throwStartTime or startTime) + BLINK_ARM_DELAY,
		expiresAt = expiresAt,
	}

	win.heartbeatConn = RunService.Heartbeat:Connect(function()
		if st.activeWindow ~= win then return end
		local now = tick()
		if now >= expiresAt or not targetModel.Parent or not targetRoot.Parent or targetHum.Health <= 0 then
			clearActiveWindow(st)
			PetalWaltz:FireClient(player, "Expired", math.max(0, st.cooldownEndsAt - now))
			return
		end

		local t = now - startTime
		local bobY = math.sin(t * 5.0) * 0.3
		local rosePos = targetRoot.Position + Vector3.new(0, 4.4 + bobY, 0)
		setRoseCF(CFrame.new(rosePos) * CFrame.Angles(math.rad(12), t * 3.4, 0))

		local gY = getSurfaceY(targetRoot.Position)
		local pulseScale = 5.8 + math.sin(t * 6.5) * 0.55
		groundRing.Size = Vector3.new(0.16, pulseScale, pulseScale)
		groundRing.CFrame = CFrame.new(Vector3.new(targetRoot.Position.X, gY + 0.08, targetRoot.Position.Z))
			* CFrame.Angles(0, 0, math.rad(90))

		-- Brighten tether while caster is within Blink range; dim slightly when out of range
		if casterRoot and casterRoot.Parent and beam.Parent then
			local inRange = (targetRoot.Position - casterRoot.Position).Magnitude <= BLINK_MAX_RANGE
			beam.Transparency = NumberSequence.new(inRange and 0.38 or 0.78)
		end
	end)

	st.activeWindow = win
	PetalWaltz:FireClient(player, "Marked", targetModel, MARK_DURATION, math.max(0, st.cooldownEndsAt - startTime))
end

-- Grand Rose Bloom triggered when a Petal-Resonated target takes any follow-up hit >= 6 dmg
local function triggerGrandRoseBloom(player, casterChar, st, bloomCenter, triggerDrop)
	local bonusDmg = (triggerDrop >= RESONANCE_HEAVY_THRESHOLD) and RESONANCE_HEAVY_DAMAGE or RESONANCE_BASE_DAMAGE

	-- Apply Grand Rose Bloom AoE damage
	for _, entry in ipairs(getAllTargetModels(casterChar)) do
		local tPos = entry.root.Position
		local flatDist = (Vector3.new(tPos.X, 0, tPos.Z) - Vector3.new(bloomCenter.X, 0, bloomCenter.Z)).Magnitude
		if flatDist <= RESONANCE_AOE_RADIUS and math.abs(tPos.Y - bloomCenter.Y) <= 12 then
			entry.hum:TakeDamage(bonusDmg)
		end
	end

	-- Dramatic blooming rose eruption VFX
	spawnExpandingRing(bloomCenter - Vector3.new(0, 1.5, 0), RESONANCE_AOE_RADIUS * 2.2, ROSE_BRIGHT, 0.42)
	spawnExpandingRing(bloomCenter - Vector3.new(0, 1.2, 0), RESONANCE_AOE_RADIUS * 1.4, Color3.fromRGB(255, 210, 225), 0.32)
	spawnPetalBurst(bloomCenter, 26, RESONANCE_AOE_RADIUS * 0.9, false, true)

	local bigRose, _, setBigCF = createRoseModel(1.0, false, false)
	bigRose.Name = "GrandBloomExplosion"
	bigRose.Parent = rosePetalsFolder
	local growStart = tick()
	local growConn
	growConn = RunService.Heartbeat:Connect(function()
		local alpha = math.clamp((tick() - growStart) / 0.36, 0, 1)
		local s = 0.6 + alpha * 3.4
		if bigRose.Parent then
			for _, desc in ipairs(bigRose:GetChildren()) do
				if desc:IsA("BasePart") then
					desc.Transparency = math.clamp(alpha * 1.05, 0, 1)
				end
			end
			setBigCF(CFrame.new(bloomCenter + Vector3.new(0, alpha * 2.2, 0)) * CFrame.Angles(0, alpha * math.pi * 1.5, 0), s)
		end
		if alpha >= 1 then
			growConn:Disconnect()
			if bigRose.Parent then bigRose:Destroy() end
		end
	end)

	spawnFloatingPopup(bloomCenter, "🌹 GRAND BLOOM! -" .. tostring(bonusDmg), Color3.fromRGB(255, 195, 220), true)

	-- Refund 3.5s off cooldown cleanly
	st.cooldownEndsAt = math.max(tick(), (st.cooldownEndsAt or tick()) - CDR_REFUND)
	if player and player.Parent then
		PetalWaltz:FireClient(player, "Refund", math.max(0, st.cooldownEndsAt - tick()))
	end
end

local function attachPetalResonance(player, casterChar, st, targetModel, targetRoot, targetHum)
	local startTime = tick()
	local armedAt = startTime + RESONANCE_ARM_DELAY
	local expiresAt = startTime + RESONANCE_DURATION

	targetModel:SetAttribute("PetalResonated", true)

	-- Build 3 orbiting neon rose petals around targetRoot
	local petals = {}
	for i = 1, 3 do
		local p = Instance.new("Part")
		p.Name = "ResonanceOrbitPetal"
		p.Size = Vector3.new(0.7, 0.14, 1.05)
		p.Color = (i == 1) and Color3.fromRGB(255, 200, 220) or ROSE_BRIGHT
		p.Material = Enum.Material.Neon
		p.Transparency = 0.1
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = false
		p.Parent = rosePetalsFolder
		table.insert(petals, p)
	end

	local prevHealth = targetHum.Health
	local triggered = false
	local hbConn
	local hcConn

	local function cleanup()
		if hbConn then hbConn:Disconnect() hbConn = nil end
		if hcConn then hcConn:Disconnect() hcConn = nil end
		for _, p in ipairs(petals) do
			if p and p.Parent then p:Destroy() end
		end
		if targetModel and targetModel.Parent then
			targetModel:SetAttribute("PetalResonated", nil)
		end
	end

	hcConn = targetHum.HealthChanged:Connect(function(newHealth)
		local drop = prevHealth - newHealth
		prevHealth = newHealth
		if triggered then return end
		if tick() < armedAt then return end
		if drop >= RESONANCE_MIN_HIT then
			triggered = true
			local center = (targetRoot and targetRoot.Parent) and targetRoot.Position or casterChar:GetPivot().Position
			cleanup()
			triggerGrandRoseBloom(player, casterChar, st, center, drop)
		end
	end)

	hbConn = RunService.Heartbeat:Connect(function()
		if triggered then return end
		local now = tick()
		if now >= expiresAt or not targetModel.Parent or not targetRoot.Parent or targetHum.Health <= 0 then
			cleanup()
			return
		end
		local t = now - startTime
		local basePos = targetRoot.Position
		for i, p in ipairs(petals) do
			if p.Parent then
				local a = t * 4.8 + (i - 1) * (math.pi * 2 / 3)
				local orbitPos = basePos + Vector3.new(math.cos(a) * 2.7, math.sin(t * 3 + i) * 0.55 + 0.4, math.sin(a) * 2.7)
				p.CFrame = CFrame.new(orbitPos) * CFrame.Angles(0.35, -a, math.rad(18))
			end
		end
	end)
end

-- ============================================================
-- CAST 1 (THROW) & CAST 2 (BLINK) HANDLERS
-- ============================================================

local function handleThrow(player, st, targetPoint, baseDir)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not root or not hum or hum.Health <= 0 then return end
	if st.activeWindow then return end
	if tick() < (st.cooldownEndsAt or 0) then return end

	-- Resolve flat normalized throw direction
	local dir
	if typeof(baseDir) == "Vector3" and baseDir.Magnitude > 0.01 then
		dir = Vector3.new(baseDir.X, 0, baseDir.Z)
	elseif typeof(targetPoint) == "Vector3" then
		dir = Vector3.new(targetPoint.X - root.Position.X, 0, targetPoint.Z - root.Position.Z)
	end
	if not dir or dir.Magnitude < 0.01 then
		local look = root.CFrame.LookVector
		dir = Vector3.new(look.X, 0, look.Z)
		if dir.Magnitude < 0.01 then dir = Vector3.new(0, 0, -1) end
	end
	dir = dir.Unit

	st.castSeq += 1
	local castId = st.castSeq
	local throwStartTime = tick()
	st.cooldownEndsAt = throwStartTime + COOLDOWN

	-- Vertical aim tilt bounded modestly if cursor targeted high/low ground
	local launchDir = dir
	if typeof(targetPoint) == "Vector3" then
		local originGuess = root.Position + dir * 2.2 + Vector3.new(0, 1.0, 0)
		local rawDelta = targetPoint - originGuess
		local horiz = Vector3.new(rawDelta.X, 0, rawDelta.Z).Magnitude
		if horiz > 1.0 and math.abs(rawDelta.Y) < horiz * 0.75 then
			launchDir = rawDelta.Unit
		end
	end

	local startPos = root.Position + dir * 2.2 + Vector3.new(0, 1.0, 0)
	local roseModel, _, setRoseCF = createRoseModel(1.15, false, true)
	roseModel.Parent = rosePetalsFolder
	setRoseCF(CFrame.lookAt(startPos, startPos + launchDir))

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = buildWorldExclude()

	task.spawn(function()
		local pos = startPos
		local traveled = 0
		local spin = 0

		while traveled < THROW_RANGE and roseModel.Parent do
			local dt = RunService.Heartbeat:Wait()
			local stepDist = math.min(THROW_SPEED * dt, THROW_RANGE - traveled)
			local nextPos = pos + launchDir * stepDist
			if KiwiGuard.block(pos, nextPos, 0.8, player) then -- the same as hitting a wall
				roseModel:Destroy()
				spawnPetalBurst(nextPos, 8, 3.5, false, false)
				plantGroundBlossom(player, st, nextPos, castId, throwStartTime)
				return
			end

			local wallHit = workspace:Raycast(pos, nextPos - pos, rp)
			local segEnd = wallHit and wallHit.Position or nextPos

			-- Swept closest-enemy check along [pos, segEnd]
			local bestEntry = nil
			local bestT = 2
			for _, entry in ipairs(getAllTargetModels(char)) do
				local d1, t1 = distPointToSegment(entry.root.Position, pos, segEnd)
				local d2, t2 = distPointToSegment(entry.root.Position + Vector3.new(0, 1.2, 0), pos, segEnd)
				local d = math.min(d1, d2)
				local tHit = (d1 <= d2) and t1 or t2
				if d <= HIT_RADIUS and tHit < bestT then
					bestT = tHit
					bestEntry = entry
				end
			end

			if bestEntry then
				local hitPos = pos:Lerp(segEnd, bestT)
				roseModel:Destroy()
				bestEntry.hum:TakeDamage(THROW_DAMAGE)
				spawnPetalBurst(hitPos, 10, 4.2, false, false)
				if bestEntry.hum.Health <= 0 then
					plantGroundBlossom(player, st, hitPos, castId, throwStartTime)
				else
					spawnFloatingPopup(hitPos, "🌹 MARKED -" .. tostring(THROW_DAMAGE), ROSE_BRIGHT, false)
					applyTargetMark(player, char, st, bestEntry, castId, throwStartTime)
				end
				return
			end

			if wallHit then
				roseModel:Destroy()
				spawnPetalBurst(wallHit.Position, 8, 3.5, false, false)
				plantGroundBlossom(player, st, wallHit.Position + wallHit.Normal * 0.4, castId, throwStartTime)
				return
			end

			pos = nextPos
			traveled += stepDist
			spin += dt * 16
			setRoseCF(CFrame.lookAt(pos, pos + launchDir) * CFrame.Angles(0, 0, spin))
		end

		if roseModel.Parent then
			roseModel:Destroy()
			spawnPetalBurst(pos, 8, 3.6, false, false)
			plantGroundBlossom(player, st, pos, castId, throwStartTime)
		end
	end)
end

local function handleBlink(player, st)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not root or not hum or hum.Health <= 0 then return end

	local win = st.activeWindow
	if not win then return end
	local now = tick()
	if now < win.armedAt then return end

	if win.kind == "Mark" then
		local tModel = win.targetModel
		local tRoot = win.targetRoot
		local tHum = win.targetHum
		if not tModel or not tModel.Parent or not tRoot or not tRoot.Parent or not tHum or tHum.Health <= 0 then
			clearActiveWindow(st)
			PetalWaltz:FireClient(player, "Expired", math.max(0, st.cooldownEndsAt - now))
			return
		end

		if (tRoot.Position - root.Position).Magnitude > BLINK_MAX_RANGE + 6 then
			return
		end

		clearActiveWindow(st)
		spawnAfterimage(char)
		spawnPetalBurst(root.Position, 12, 4.5, false, false)

		local destCF = computeSafeBehindCFrame(tRoot)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = destCF

		local arrivalPos = destCF.Position
		spawnPetalBurst(arrivalPos, 16, 6.0, false, false)
		spawnExpandingRing(arrivalPos - Vector3.new(0, 2.0, 0), MARK_BLINK_AOE_RADIUS * 2.0, ROSE_CRIMSON, 0.34)

		-- Attach Petal Resonance BEFORE applying Blink AoE so 0.12s arm guard ignores Blink itself cleanly
		attachPetalResonance(player, char, st, tModel, tRoot, tHum)

		for _, entry in ipairs(getAllTargetModels(char)) do
			local pPos = entry.root.Position
			local flatDist = (Vector3.new(pPos.X, 0, pPos.Z) - Vector3.new(arrivalPos.X, 0, arrivalPos.Z)).Magnitude
			if flatDist <= MARK_BLINK_AOE_RADIUS and math.abs(pPos.Y - arrivalPos.Y) <= 10 then
				entry.hum:TakeDamage(MARK_BLINK_DAMAGE)
				spawnPetalBurst(pPos, 6, 3.2, false, false)
			end
		end
		spawnFloatingPopup(tRoot.Position, "💃 PHANTOM STEP! -" .. tostring(MARK_BLINK_DAMAGE), ROSE_CRIMSON, false)

		PetalWaltz:FireClient(player, "Blinked", destCF, math.max(0, st.cooldownEndsAt - now), true)
	elseif win.kind == "Blossom" then
		local bPos = win.blossomPos
		if (bPos - root.Position).Magnitude > BLINK_MAX_RANGE + 6 then
			return
		end

		clearActiveWindow(st)
		spawnAfterimage(char)
		spawnPetalBurst(root.Position, 10, 4.0, false, false)

		local safeY = getSafeGroundY(bPos, bPos.Y + 2.0, 8)
		local flatDir = Vector3.new(bPos.X - root.Position.X, 0, bPos.Z - root.Position.Z)
		local lookDir = (flatDir.Magnitude > 0.1) and flatDir.Unit or root.CFrame.LookVector
		local destPos = Vector3.new(bPos.X, safeY, bPos.Z)
		local destCF = CFrame.lookAt(destPos, destPos + Vector3.new(lookDir.X, 0, lookDir.Z))

		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = destCF

		playCycloneVFX(destPos, BLOSSOM_CYCLONE_RADIUS, false)

		local hits = 0
		for _, entry in ipairs(getAllTargetModels(char)) do
			local ePos = entry.root.Position
			local flatDelta = Vector3.new(ePos.X - destPos.X, 0, ePos.Z - destPos.Z)
			if flatDelta.Magnitude <= BLOSSOM_CYCLONE_RADIUS and math.abs(ePos.Y - destPos.Y) <= 10 then
				hits += 1
				entry.hum:TakeDamage(BLOSSOM_CYCLONE_DAMAGE)
				spawnPetalBurst(ePos, 6, 3.2, false, false)
				local push = (flatDelta.Magnitude > 0.1) and flatDelta.Unit or lookDir
				entry.root.AssemblyLinearVelocity = push * 14 + Vector3.new(0, 22, 0)
			end
		end
		if hits > 0 then
			spawnFloatingPopup(destPos, "🌸 PETAL CYCLONE! -" .. tostring(BLOSSOM_CYCLONE_DAMAGE), ROSE_BRIGHT, false)
		end

		PetalWaltz:FireClient(player, "Blinked", destCF, math.max(0, st.cooldownEndsAt - now), false)
	end
end

PetalWaltz.OnServerEvent:Connect(function(player, action, targetPoint, baseDir)
	local st = getState(player)
	if action == "Throw" then
		handleThrow(player, st, targetPoint, baseDir)
	elseif action == "Blink" then
		handleBlink(player, st)
	end
end)

-- ============================================================
-- SHADOW CLONE MIMIC API (_G.PetalWaltzAPI)
-- ============================================================

_G.PetalWaltzAPI = {
	fireCloneRose = function(caster, cloneSt, aimPoint)
		local char = caster.Character
		local cloneRoot = cloneSt.root
		if not cloneRoot or not cloneRoot.Parent then return end

		local origin = cloneRoot.Position + cloneRoot.CFrame.LookVector * 1.8 + Vector3.new(0, 1.0, 0)
		local dir
		if typeof(aimPoint) == "Vector3" then
			local d = aimPoint - origin
			if d.Magnitude > 0.1 then
				dir = d.Unit
			end
		end
		if not dir then
			dir = cloneRoot.CFrame.LookVector
		end

		local roseModel, _, setRoseCF = createRoseModel(1.0, true, true)
		roseModel.Parent = rosePetalsFolder
		setRoseCF(CFrame.lookAt(origin, origin + dir))

		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = buildWorldExclude()

		task.spawn(function()
			local pos = origin
			local traveled = 0
			local spin = 0

			while traveled < THROW_RANGE and roseModel.Parent do
				local dt = RunService.Heartbeat:Wait()
				local stepDist = math.min(THROW_SPEED * dt, THROW_RANGE - traveled)
				local nextPos = pos + dir * stepDist
				if KiwiGuard.block(pos, nextPos, 0.8, char) then
					roseModel:Destroy()
					spawnPetalBurst(nextPos, 8, 3.2, true, false)
					return
				end

				local wallHit = workspace:Raycast(pos, nextPos - pos, rp)
				local segEnd = wallHit and wallHit.Position or nextPos

				local bestEntry = nil
				local bestT = 2
				for _, entry in ipairs(getAllTargetModels(char)) do
					local d1, t1 = distPointToSegment(entry.root.Position, pos, segEnd)
					local d2, t2 = distPointToSegment(entry.root.Position + Vector3.new(0, 1.2, 0), pos, segEnd)
					local d = math.min(d1, d2)
					local tHit = (d1 <= d2) and t1 or t2
					if d <= HIT_RADIUS and tHit < bestT then
						bestT = tHit
						bestEntry = entry
					end
				end

				if bestEntry then
					local hitPos = pos:Lerp(segEnd, bestT)
					roseModel:Destroy()
					bestEntry.hum:TakeDamage(14)
					spawnPetalBurst(hitPos, 10, 4.0, true, false)
					spawnExpandingRing(hitPos, 6.5, SHADOW_GLOW, 0.25)
					return
				end

				if wallHit then
					roseModel:Destroy()
					spawnPetalBurst(wallHit.Position, 8, 3.2, true, false)
					return
				end

				pos = nextPos
				traveled += stepDist
				spin += dt * 16
				setRoseCF(CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, spin))
			end

			if roseModel.Parent then
				roseModel:Destroy()
				spawnPetalBurst(pos, 7, 3.0, true, false)
			end
		end)
	end,

	fireCloneCyclone = function(caster, cloneSt)
		local char = caster.Character
		local cloneRoot = cloneSt.root
		if not cloneRoot or not cloneRoot.Parent then return end

		local center = cloneRoot.Position
		playCycloneVFX(center, BLOSSOM_CYCLONE_RADIUS, true)

		for _, entry in ipairs(getAllTargetModels(char)) do
			local ePos = entry.root.Position
			local flatDelta = Vector3.new(ePos.X - center.X, 0, ePos.Z - center.Z)
			if flatDelta.Magnitude <= BLOSSOM_CYCLONE_RADIUS and math.abs(ePos.Y - center.Y) <= 10 then
				entry.hum:TakeDamage(18)
				spawnPetalBurst(ePos, 6, 3.0, true, false)
				local push = (flatDelta.Magnitude > 0.1) and flatDelta.Unit or Vector3.new(0, 0, -1)
				entry.root.AssemblyLinearVelocity = push * 10 + Vector3.new(0, 16, 0)
			end
		end
	end,
}

-- ============================================================
-- CHARACTER & PLAYER LIFECYCLE CLEANUP
-- ============================================================

local function hookPlayer(player)
	local st = getState(player)

	local function onCharacterAdded(char)
		clearActiveWindow(st)
		for _, c in ipairs(st.charConns) do
			c:Disconnect()
		end
		table.clear(st.charConns)

		local hum = char:WaitForChild("Humanoid", 10)
		if hum then
			table.insert(st.charConns, hum.Died:Connect(function()
				clearActiveWindow(st)
			end))
		end
	end

	if player.Character then
		onCharacterAdded(player.Character)
	end
	player.CharacterAdded:Connect(onCharacterAdded)
end

for _, p in ipairs(Players:GetPlayers()) do
	hookPlayer(p)
end
Players.PlayerAdded:Connect(hookPlayer)

Players.PlayerRemoving:Connect(function(player)
	local st = playerStates[player]
	if st then
		clearActiveWindow(st)
		for _, c in ipairs(st.charConns) do
			c:Disconnect()
		end
		playerStates[player] = nil
	end
end)

print("PetalWaltzHandler loaded!")
