-- RubyRipHandler: Stage 3 of Pomegranate Tree ("ruby_rip").
-- Xayah-E + Zed-W inspired combo ability:
-- 1) Cast "Volley": fires a 5-seed fan of piercing Ruby Arils that stick in the ground tethered by crimson threads.
--    - Pomegranate Shadow synergy: active Shadow Clone fires 5 converging Shadow Arils tethered to itself (10 total!).
--    - Pomegranate Bomb synergy: throwing Pomegranate Bomb while arils are out plants +2 bonus Ruby Arils!
-- 2) Recast "Recall" within 6.5s: rips all arils back toward their anchor (player or clone) with swept hitboxes.
--    Hitting an enemy with 3+ returning arils encases & roots them in erupting ruby crystals and grants Crimson Rush.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Abilities = RS:WaitForChild("Abilities")
local RubyRip = Abilities:FindFirstChild("RubyRip")
if not RubyRip then
	RubyRip = Instance.new("RemoteEvent")
	RubyRip.Name = "RubyRip"
	RubyRip.Parent = Abilities
end

local arilsFolder = workspace:FindFirstChild("RubyArils")
if not arilsFolder then
	arilsFolder = Instance.new("Folder")
	arilsFolder.Name = "RubyArils"
	arilsFolder.Parent = workspace
end

-- Config
local COOLDOWN = 11.0
local WINDOW_DURATION = 6.5
local RECALL_ARM_DELAY = 0.26
local ARIL_COUNT = 5
local PLAYER_FAN_ANGLES = { -21, -10.5, 0, 10.5, 21 }
local CLONE_FAN_ANGLES = { -16, -8, 0, 8, 16 }
local OUTBOUND_SPEED = 115
local MAX_RANGE = 54
local RECALL_SPEED = 165
local HIT_RADIUS = 3.8
local OUTBOUND_DMG = 8
local RECALL_DMG_TABLE = { 16, 14, 12, 10, 9, 8, 7, 7, 6, 6 }
local ROOT_HIT_THRESHOLD = 3
local ROOT_DURATION = 1.6
local RUSH_DURATION = 1.5
local RUSH_BONUS_WS = 6

local CRIMSON = Color3.fromRGB(220, 35, 78)
local CRIMSON_BRIGHT = Color3.fromRGB(255, 85, 120)
local SHADOW_ROSE = Color3.fromRGB(190, 50, 145)
local SHADOW_CORE = Color3.fromRGB(245, 95, 195)

local lastCooldownStart = {} -- [player] = tick()
local activeSessions = {}    -- [player] = session
local activeRubyRoots = {}   -- [victimHum] = { count, origWS, origJP, char, root, isNPC }
local sessionTokenCounter = 0

local function getEnemyModels(casterChar)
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
				local root = m:FindFirstChild("HumanoidRootPart")
				local hum = m:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 then
					table.insert(results, { model = m, root = root, hum = hum })
				end
			end
		end
	end

	collect(workspace)
	local mapFolder = workspace:FindFirstChild("Map")
	collect(mapFolder and mapFolder:FindFirstChild("ActiveMobs"))
	return results
end

-- Excludes characters, mobs, shadow clones, and existing arils so outbound rays pierce bodies cleanly into terrain/walls
local function buildWorldExclude(casterChar)
	local list = { arilsFolder }
	if casterChar then table.insert(list, casterChar) end
	local clonesFolder = workspace:FindFirstChild("ShadowClones")
	if clonesFolder then table.insert(list, clonesFolder) end
	local mapFolder = workspace:FindFirstChild("Map")
	local activeMobs = mapFolder and mapFolder:FindFirstChild("ActiveMobs")
	if activeMobs then table.insert(list, activeMobs) end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character and plr.Character ~= casterChar then
			table.insert(list, plr.Character)
		end
	end
	local dummy = workspace:FindFirstChild("Dummy")
	if dummy then table.insert(list, dummy) end
	return list
end

local function groundSnap(pos, casterChar)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = buildWorldExclude(casterChar)
	local hit = workspace:Raycast(pos + Vector3.new(0, 14, 0), Vector3.new(0, -65, 0), rp)
	if hit then
		return hit.Position, hit.Normal
	end
	return pos, Vector3.new(0, 1, 0)
end

local function distPointToSegment(pt, segA, segB)
	local ab = segB - segA
	local abLenSq = ab:Dot(ab)
	if abLenSq < 1e-6 then
		return (pt - segA).Magnitude
	end
	local t = math.clamp((pt - segA):Dot(ab) / abLenSq, 0, 1)
	return (pt - (segA + ab * t)).Magnitude
end

local function getOrCreateAnchorAttachment(session, anchorRoot)
	if not anchorRoot or not anchorRoot.Parent then return nil end
	local att = session.anchorAttachments[anchorRoot]
	if att and att.Parent == anchorRoot then
		return att
	end
	att = Instance.new("Attachment")
	att.Name = "RubyRipBeamAnchor"
	att.Parent = anchorRoot
	session.anchorAttachments[anchorRoot] = att
	return att
end

local function spawnImpactSpark(pos, isShadow, big)
	local burst = Instance.new("Part")
	burst.Name = "RubySpark"
	burst.Shape = Enum.PartType.Ball
	burst.Size = Vector3.new(0.8, 0.8, 0.8)
	burst.Color = isShadow and SHADOW_CORE or CRIMSON_BRIGHT
	burst.Material = Enum.Material.Neon
	burst.Transparency = 0.2
	burst.Anchored = true
	burst.CanCollide = false
	burst.CanQuery = false
	burst.Position = pos
	burst.Parent = workspace

	local targetSz = big and Vector3.new(5.5, 5.5, 5.5) or Vector3.new(3.2, 3.2, 3.2)
	TweenService:Create(burst, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = targetSz,
		Transparency = 1,
	}):Play()
	Debris:AddItem(burst, 0.25)
end

local function showComboPopup(root, text)
	if not root or not root.Parent then return end
	local bg = Instance.new("BillboardGui")
	bg.Name = "RubyRipPopup"
	bg.Adornee = root
	bg.Size = UDim2.new(0, 210, 0, 46)
	bg.StudsOffset = Vector3.new(0, 4.4, 0)
	bg.AlwaysOnTop = true
	bg.Parent = workspace

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.Text = text
	lbl.TextColor3 = CRIMSON_BRIGHT
	lbl.TextStrokeColor3 = Color3.fromRGB(35, 6, 16)
	lbl.TextStrokeTransparency = 0.1
	lbl.Parent = bg

	TweenService:Create(bg, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		StudsOffset = Vector3.new(0, 6.8, 0),
	}):Play()
	Debris:AddItem(bg, 1.0)
end

local function grantCrimsonRush(caster)
	local char = caster.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not hum or hum.Health <= 0 then return end

	local baseWS = char:GetAttribute("BaseWalkSpeed") or 16
	if hum.WalkSpeed < baseWS + RUSH_BONUS_WS then
		hum.WalkSpeed = math.max(hum.WalkSpeed, baseWS) + RUSH_BONUS_WS
	end

	if root and root.Parent then
		spawnImpactSpark(root.Position, false, true)
	end

	local rushTag = (char:GetAttribute("RubyRushToken") or 0) + 1
	char:SetAttribute("RubyRushToken", rushTag)
	task.delay(RUSH_DURATION, function()
		if char.Parent and char:GetAttribute("RubyRushToken") == rushTag and hum.Parent and hum.Health > 0 then
			if not char:GetAttribute("VineRooted") and not char:GetAttribute("RubyRooted") then
				hum.WalkSpeed = math.max(16, hum.WalkSpeed - RUSH_BONUS_WS)
			end
		end
	end)
end

local function applyRubyRoot(victimModel, victimRoot, victimHum, hitCount, casterChar)
	if not victimModel or not victimModel.Parent or not victimRoot or not victimRoot.Parent or not victimHum or victimHum.Health <= 0 then
		return
	end

	local isNPC = (Players:GetPlayerFromCharacter(victimModel) == nil)
	local entry = activeRubyRoots[victimHum]
	if entry then
		entry.count += 1
	else
		local baseWS = victimModel:GetAttribute("BaseWalkSpeed")
			or victimModel:GetAttribute("ThicketOrigWS")
			or victimHum.WalkSpeed
		entry = {
			count = 1,
			origWS = (baseWS > 0) and baseWS or 16,
			origJP = (victimHum.JumpPower > 0) and victimHum.JumpPower or 50,
			char = victimModel,
			root = victimRoot,
			isNPC = isNPC,
		}
		activeRubyRoots[victimHum] = entry
	end

	victimModel:SetAttribute("RubyRooted", true)
	victimHum.WalkSpeed = 0
	victimHum.JumpPower = 0
	if isNPC then
		victimHum:MoveTo(victimRoot.Position)
		victimRoot.AssemblyLinearVelocity = Vector3.zero
		victimRoot.Anchored = true
	else
		victimRoot.AssemblyLinearVelocity = Vector3.zero
	end

	-- Erupting 5-shard Ruby Crystal Cage + Ground Ring
	local floorPos = groundSnap(victimRoot.Position, casterChar)
	local crystalFolder = Instance.new("Model")
	crystalFolder.Name = "RubyCrystalPrison"
	crystalFolder.Parent = arilsFolder

	local ring = Instance.new("Part")
	ring.Name = "RubyPrisonRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.22, 8.8, 8.8)
	ring.CFrame = CFrame.new(floorPos + Vector3.new(0, 0.14, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = CRIMSON
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.3
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Parent = crystalFolder

	for i = 1, 5 do
		local a = (i / 5) * math.pi * 2 + 0.25
		local shard = Instance.new("WedgePart")
		shard.Name = "PrisonShard"
		shard.Size = Vector3.new(1.25, 5.4, 1.55)
		local targetCF = CFrame.new(floorPos + Vector3.new(math.cos(a) * 2.1, 2.3, math.sin(a) * 2.1))
			* CFrame.Angles(0, -a + math.pi * 0.5, math.rad(24))
		shard.CFrame = targetCF * CFrame.new(0, -3.5, 0)
		shard.Color = (i % 2 == 0) and CRIMSON or CRIMSON_BRIGHT
		shard.Material = Enum.Material.Glass
		shard.Transparency = 0.18
		shard.Anchored = true
		shard.CanCollide = false
		shard.CanQuery = false
		shard.Parent = crystalFolder

		TweenService:Create(shard, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			CFrame = targetCF,
		}):Play()
	end

	showComboPopup(victimRoot, string.format("💎 %dx RUBY RIP! ROOTED!", hitCount))

	local released = false
	local function release()
		if released then return end
		released = true

		if crystalFolder.Parent then
			for _, p in ipairs(crystalFolder:GetChildren()) do
				if p:IsA("BasePart") then
					TweenService:Create(p, TweenInfo.new(0.2), {
						Transparency = 1,
						Position = p.Position - Vector3.new(0, 1.5, 0),
					}):Play()
				end
			end
			Debris:AddItem(crystalFolder, 0.25)
		end

		local cur = activeRubyRoots[victimHum]
		if cur then
			cur.count -= 1
			if cur.count <= 0 then
				activeRubyRoots[victimHum] = nil
				if victimModel.Parent then
					victimModel:SetAttribute("RubyRooted", nil)
				end
				if isNPC and victimRoot.Parent and not (victimModel.Parent and victimModel:GetAttribute("VineRooted")) then
					victimRoot.Anchored = false
				end
				if victimHum.Parent and victimHum.Health > 0 then
					if not (victimModel.Parent and victimModel:GetAttribute("VineRooted")) then
						local restoreWS = cur.origWS
						if victimModel.Parent and victimModel:GetAttribute("VineThicketSlowed") then
							restoreWS = restoreWS / 2
						end
						victimHum.WalkSpeed = restoreWS
						victimHum.JumpPower = cur.origJP
					end
				end
			end
		end
	end

	victimHum.Died:Once(release)
	task.delay(ROOT_DURATION, release)
end

local function buildRubyArilVisual(pos, dir, isShadow, session, anchorRoot)
	local model = Instance.new("Model")
	model.Name = isShadow and "ShadowRubyAril" or "RubyAril"

	local lookDir = (dir.Magnitude > 0.05) and dir.Unit or Vector3.new(0, 0, -1)
	local coreCF = CFrame.lookAt(pos, pos + lookDir)

	local coreCol = isShadow and SHADOW_CORE or CRIMSON_BRIGHT
	local shardCol = isShadow and SHADOW_ROSE or CRIMSON

	local core = Instance.new("Part")
	core.Name = "ArilCore"
	core.Shape = Enum.PartType.Ball
	core.Size = Vector3.new(0.45, 0.45, 0.45)
	core.Color = coreCol
	core.Material = Enum.Material.Neon
	core.Anchored = true
	core.CanCollide = false
	core.CanQuery = false
	core.CFrame = coreCF
	core.Parent = model

	local function addShard(offsetCF, size, rotCF, mat, trans, col)
		local w = Instance.new("WedgePart")
		w.Size = size
		w.Color = col
		w.Material = mat
		w.Transparency = trans
		w.Anchored = false
		w.Massless = true
		w.CanCollide = false
		w.CanQuery = false
		w.CFrame = coreCF * offsetCF * rotCF
		w.Parent = model
		local wc = Instance.new("WeldConstraint")
		wc.Part0 = core
		wc.Part1 = w
		wc.Parent = w
	end

	-- Twin symmetrical crystal blades pointing forward (-Z) and back (+Z)
	addShard(CFrame.new(0, 0, -0.55), Vector3.new(0.36, 0.9, 0.48), CFrame.Angles(math.rad(-90), 0, 0), Enum.Material.Glass, 0.12, shardCol)
	addShard(CFrame.new(0, 0, 0.45),  Vector3.new(0.32, 0.7, 0.42), CFrame.Angles(math.rad(90), math.rad(180), 0), Enum.Material.Neon, 0.25, coreCol)

	local aTop = Instance.new("Attachment", core)
	aTop.Position = Vector3.new(0, 0.28, 0)
	local aBot = Instance.new("Attachment", core)
	aBot.Position = Vector3.new(0, -0.28, 0)
	local aMid = Instance.new("Attachment", core)

	local trail = Instance.new("Trail")
	trail.Attachment0 = aTop
	trail.Attachment1 = aBot
	trail.Color = ColorSequence.new(coreCol, shardCol)
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.Lifetime = 0.22
	trail.MinLength = 0.1
	trail.LightEmission = 0.85
	trail.Parent = core

	local beam = Instance.new("Beam")
	beam.Attachment0 = aMid
	beam.Attachment1 = getOrCreateAnchorAttachment(session, anchorRoot)
	beam.Color = ColorSequence.new(coreCol, shardCol)
	beam.Transparency = NumberSequence.new(isShadow and 0.65 or 0.54)
	beam.Width0 = 0.14
	beam.Width1 = 0.24
	beam.FaceCamera = true
	beam.LightEmission = 0.6
	beam.Parent = core

	model.PrimaryPart = core
	model.Parent = arilsFolder
	return model, core, beam
end

local function cleanupSession(player, notifyClient, reason)
	local session = activeSessions[player]
	if not session then return end
	activeSessions[player] = nil
	session.closed = true

	if session.diedConn then
		session.diedConn:Disconnect()
		session.diedConn = nil
	end

	for _, aril in ipairs(session.arils) do
		aril.dead = true
		if aril.model and aril.model.Parent then
			aril.model:Destroy()
		end
	end

	for _, att in pairs(session.anchorAttachments) do
		if att and att.Parent then
			att:Destroy()
		end
	end

	if notifyClient and player.Parent then
		RubyRip:FireClient(player, reason or "Expired")
	end
end

local function createEmbeddedRing(pos, isShadow, parentModel)
	local ring = Instance.new("Part")
	ring.Name = "ArilGroundRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.14, 2.7, 2.7)
	ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = isShadow and SHADOW_CORE or CRIMSON
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.38
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Parent = parentModel
	return ring
end

local function plantArilVisual(aril, hitPos, normal, isShadow)
	aril.planted = true
	aril.pos = hitPos + Vector3.new(0, 0.9, 0)
	local upTilt = (normal + Vector3.new(0, 1.5, 0)).Unit
	aril.core.CFrame = CFrame.lookAt(aril.pos, aril.pos - upTilt)
	createEmbeddedRing(hitPos, isShadow, aril.model)
end

local function spawnArilProjectile(session, caster, origin, dir, anchorRoot, isShadow)
	local char = caster.Character
	local model, core, beam = buildRubyArilVisual(origin, dir, isShadow, session, anchorRoot)

	local aril = {
		model = model,
		core = core,
		beam = beam,
		anchorRoot = anchorRoot,
		isShadow = isShadow,
		pos = origin,
		planted = false,
		recalling = false,
		dead = false,
		outHitSet = {},
	}
	table.insert(session.arils, aril)

	local worldRP = RaycastParams.new()
	worldRP.FilterType = Enum.RaycastFilterType.Exclude
	worldRP.FilterDescendantsInstances = buildWorldExclude(char)

	task.spawn(function()
		local traveled = 0
		local prevPos = origin
		local spin = 0

		while not aril.dead and not aril.recalling and not session.closed and traveled < MAX_RANGE do
			local dt = RunService.Heartbeat:Wait()
			if aril.dead or aril.recalling or session.closed or not core.Parent then break end

			local step = math.min(OUTBOUND_SPEED * dt, MAX_RANGE - traveled)
			local nextPos = prevPos + dir * step
			traveled += step

			-- Piercing outbound damage check
			for _, enemy in ipairs(getEnemyModels(char)) do
				if not aril.outHitSet[enemy.model] then
					if distPointToSegment(enemy.root.Position, prevPos, nextPos) <= HIT_RADIUS then
						aril.outHitSet[enemy.model] = true
						enemy.hum:TakeDamage(OUTBOUND_DMG)
						spawnImpactSpark(enemy.root.Position, isShadow, false)
					end
				end
			end

			local hit = workspace:Raycast(prevPos, nextPos - prevPos, worldRP)
			if hit then
				plantArilVisual(aril, hit.Position, hit.Normal, isShadow)
				break
			end

			spin += dt * 10
			core.CFrame = CFrame.lookAt(nextPos, nextPos + dir) * CFrame.Angles(0, 0, spin)
			aril.pos = nextPos
			prevPos = nextPos
		end

		if not aril.planted and not aril.dead and not aril.recalling and not session.closed and core.Parent then
			local gp, gn = groundSnap(aril.pos, char)
			plantArilVisual(aril, gp, gn, isShadow)
		end

		-- Gentle planted spin shimmer while awaiting Recall
		while not aril.dead and not aril.recalling and not session.closed and core.Parent do
			local dt = RunService.Heartbeat:Wait()
			if aril.dead or aril.recalling or session.closed then break end
			core.CFrame = core.CFrame * CFrame.Angles(0, 0, dt * 2.5)
		end
	end)
end

local function spawnBonusBombArils(session, caster, landPos)
	local char = caster.Character
	local casterRoot = char and char:FindFirstChild("HumanoidRootPart")
	if not casterRoot or not casterRoot.Parent or session.closed or session.recalled then return end

	for i = 1, 2 do
		local a = math.random() * math.pi * 2
		local off = Vector3.new(math.cos(a) * (2.5 + i), 0, math.sin(a) * (2.5 + i))
		local gp, gn = groundSnap(landPos + off, char)
		local model, core, beam = buildRubyArilVisual(gp + Vector3.new(0, 0.9, 0), Vector3.new(0, 1, 0), false, session, casterRoot)
		local aril = {
			model = model,
			core = core,
			beam = beam,
			anchorRoot = casterRoot,
			isShadow = false,
			pos = gp + Vector3.new(0, 0.9, 0),
			planted = true,
			recalling = false,
			dead = false,
			outHitSet = {},
		}
		plantArilVisual(aril, gp, gn, false)
		table.insert(session.arils, aril)

		task.spawn(function()
			while not aril.dead and not aril.recalling and not session.closed and core.Parent do
				local dt = RunService.Heartbeat:Wait()
				if aril.dead or aril.recalling or session.closed then break end
				core.CFrame = core.CFrame * CFrame.Angles(0, 0, dt * 2.5)
			end
		end)
	end

	if caster.Parent then
		RubyRip:FireClient(caster, "ArilCount", #session.arils)
	end
end

local function performRecall(caster, session)
	if session.recalled or session.closed then return end
	session.recalled = true

	local char = caster.Character
	local casterRoot = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not casterRoot then
		cleanupSession(caster, true, "Expired")
		return
	end

	local snapshotArils = {}
	for _, aril in ipairs(session.arils) do
		if not aril.dead and aril.core and aril.core.Parent then
			aril.recalling = true
			aril.pos = aril.core.Position
			-- Remove ground rings immediately on pull
			for _, child in ipairs(aril.model:GetChildren()) do
				if child.Name == "ArilGroundRing" then
					child:Destroy()
				end
			end
			table.insert(snapshotArils, aril)
		end
	end

	if #snapshotArils == 0 then
		cleanupSession(caster, true, "Expired")
		return
	end

	-- 0.08s anticipation levitation flash
	for _, aril in ipairs(snapshotArils) do
		aril.pos = aril.pos + Vector3.new(0, 1.35, 0)
		aril.core.CFrame = CFrame.new(aril.pos) * aril.core.CFrame.Rotation
	end
	task.wait(0.08)
	if session.closed then return end

	local hitCounts = {} -- [victimModel] = count across ALL arils (player + clone + bomb)
	local totalHitInstances = 0
	local totalHitsPerAril = {}
	local pending = #snapshotArils
	local rootedTargets = {} -- track models already rooted in this recall wave so each gets rooted once

	local function resolveAnchor(aril)
		if aril.anchorRoot and aril.anchorRoot.Parent then
			return aril.anchorRoot
		end
		if casterRoot and casterRoot.Parent then
			aril.anchorRoot = casterRoot
			if aril.beam and aril.beam.Parent then
				aril.beam.Attachment1 = getOrCreateAnchorAttachment(session, casterRoot)
			end
			return casterRoot
		end
		return nil
	end

	for idx, aril in ipairs(snapshotArils) do
		totalHitsPerAril[idx] = {}
		task.spawn(function()
			local pos = aril.pos
			local elapsed = 0
			while elapsed < 1.35 and not session.closed and aril.core and aril.core.Parent do
				local dt = RunService.Heartbeat:Wait()
				elapsed += dt
				local anchor = resolveAnchor(aril)
				if not anchor then break end

				local targetPos = anchor.Position
				local toAnchor = targetPos - pos
				local dist = toAnchor.Magnitude
				local step = RECALL_SPEED * dt
				local nextPos = (dist <= step + 2.2) and targetPos or (pos + toAnchor.Unit * step)

				-- Swept segment hit detection against living enemies
				for _, enemy in ipairs(getEnemyModels(char)) do
					if not totalHitsPerAril[idx][enemy.model] then
						if distPointToSegment(enemy.root.Position, pos, nextPos) <= HIT_RADIUS then
							totalHitsPerAril[idx][enemy.model] = true
							totalHitInstances += 1

							local n = (hitCounts[enemy.model] or 0) + 1
							hitCounts[enemy.model] = n
							local dmg = RECALL_DMG_TABLE[n] or 6
							enemy.hum:TakeDamage(dmg)
							spawnImpactSpark(enemy.root.Position, aril.isShadow, n >= ROOT_HIT_THRESHOLD)

							if n >= ROOT_HIT_THRESHOLD and not rootedTargets[enemy.model] then
								rootedTargets[enemy.model] = true
								applyRubyRoot(enemy.model, enemy.root, enemy.hum, n, char)
							end
						end
					end
				end

				if dist <= step + 2.2 then
					break
				end
				pos = nextPos
				aril.core.CFrame = CFrame.lookAt(pos, targetPos)
			end

			aril.dead = true
			if aril.model and aril.model.Parent then
				aril.model:Destroy()
			end
			pending -= 1
		end)
	end

	-- Wait for all arils to return cleanly (max 1.5s safety)
	local waitStart = tick()
	while pending > 0 and (tick() - waitStart) < 1.55 do
		RunService.Heartbeat:Wait()
	end

	-- Also check anyone who ended up with >= 3 hits right at completion for popup accuracy
	local rootedAny = next(rootedTargets) ~= nil
	if rootedAny then
		grantCrimsonRush(caster)
	end

	if caster.Parent then
		RubyRip:FireClient(caster, "Recalled", totalHitInstances, rootedAny)
	end
	cleanupSession(caster, false)
end

-- Public Shadow Clone & Cross-Ability Hook API
_G.RubyRipAPI = {
	fireCloneVolley = function(caster, cloneSt, aimPoint)
		task.defer(function()
			local session = activeSessions[caster]
			if not session or session.recalled or session.closed then return end
			if (tick() - session.castTick) > 0.28 then return end
			if not cloneSt or not cloneSt.root or not cloneSt.root.Parent then return end

			local cloneRoot = cloneSt.root
			local baseDir
			if typeof(aimPoint) == "Vector3" then
				baseDir = Vector3.new(aimPoint.X - cloneRoot.Position.X, 0, aimPoint.Z - cloneRoot.Position.Z)
			else
				baseDir = Vector3.new(cloneRoot.CFrame.LookVector.X, 0, cloneRoot.CFrame.LookVector.Z)
			end
			if baseDir.Magnitude < 0.05 then
				baseDir = Vector3.new(0, 0, -1)
			end
			baseDir = baseDir.Unit

			local origin = cloneRoot.Position + baseDir * 1.5 + Vector3.new(0, 0.5, 0)
			for _, deg in ipairs(CLONE_FAN_ANGLES) do
				local d = (CFrame.Angles(0, math.rad(deg), 0) * baseDir).Unit
				spawnArilProjectile(session, caster, origin, d, cloneRoot, true)
			end

			if caster.Parent then
				RubyRip:FireClient(caster, "ArilCount", #session.arils)
			end
		end)
	end,

	onCloneExpired = function(caster, cloneRoot)
		local session = activeSessions[caster]
		if not session or session.closed then return end
		local char = caster.Character
		local casterRoot = char and char:FindFirstChild("HumanoidRootPart")
		if not casterRoot or not casterRoot.Parent then return end

		local newAtt = getOrCreateAnchorAttachment(session, casterRoot)
		for _, aril in ipairs(session.arils) do
			if not aril.dead and aril.anchorRoot == cloneRoot then
				aril.anchorRoot = casterRoot
				if aril.beam and aril.beam.Parent and newAtt then
					aril.beam.Attachment1 = newAtt
				end
			end
		end
	end,
}

-- Pomegranate Bomb Synergy: planting extra arils when throwing a grenade during active Ruby Rip
local PomThrow = Abilities:FindFirstChild("PomegranateThrow")
local function hookPomBomb(remote)
	if not remote or not remote:IsA("RemoteEvent") then return end
	remote.OnServerEvent:Connect(function(caster, targetPoint)
		if typeof(targetPoint) ~= "Vector3" then return end
		local session = activeSessions[caster]
		if not session or session.recalled or session.closed then return end
		local char = caster.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then return end

		local token = session.token
		local origin = root.Position + root.CFrame.LookVector * 1.5 + Vector3.new(0, 2, 0)
		local flightTime = math.clamp((targetPoint - origin).Magnitude / 60, 0.4, 2.0)

		task.delay(flightTime, function()
			local cur = activeSessions[caster]
			if cur and cur.token == token and not cur.recalled and not cur.closed then
				spawnBonusBombArils(cur, caster, targetPoint)
			end
		end)
	end)
end
if PomThrow then
	hookPomBomb(PomThrow)
else
	Abilities.ChildAdded:Connect(function(child)
		if child.Name == "PomegranateThrow" then
			hookPomBomb(child)
		end
	end)
end

RubyRip.OnServerEvent:Connect(function(caster, action, aimPoint)
	local char = caster.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end

	if action == "Volley" then
		local now = tick()
		if activeSessions[caster] and not activeSessions[caster].recalled then
			return
		end
		if lastCooldownStart[caster] and (now - lastCooldownStart[caster]) < (COOLDOWN - 0.15) then
			return
		end

		cleanupSession(caster, false)

		local baseDir
		if typeof(aimPoint) == "Vector3" then
			baseDir = Vector3.new(aimPoint.X - root.Position.X, 0, aimPoint.Z - root.Position.Z)
		else
			baseDir = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		end
		if baseDir.Magnitude < 0.05 then
			baseDir = Vector3.new(0, 0, -1)
		end
		baseDir = baseDir.Unit

		sessionTokenCounter += 1
		local myToken = sessionTokenCounter
		local session = {
			token = myToken,
			castTick = now,
			expiresAt = now + WINDOW_DURATION,
			recalled = false,
			closed = false,
			arils = {},
			anchorAttachments = {},
		}
		session.diedConn = hum.Died:Connect(function()
			if activeSessions[caster] and activeSessions[caster].token == myToken then
				cleanupSession(caster, true, "Expired")
			end
		end)
		activeSessions[caster] = session

		local origin = root.Position + baseDir * 1.6 + Vector3.new(0, 0.5, 0)
		for _, deg in ipairs(PLAYER_FAN_ANGLES) do
			local d = (CFrame.Angles(0, math.rad(deg), 0) * baseDir).Unit
			spawnArilProjectile(session, caster, origin, d, root, false)
		end

		RubyRip:FireClient(caster, "VolleyStarted", #session.arils, WINDOW_DURATION)

		task.delay(WINDOW_DURATION, function()
			local cur = activeSessions[caster]
			if cur and cur.token == myToken and not cur.recalled and not cur.closed then
				lastCooldownStart[caster] = tick()
				cleanupSession(caster, true, "Expired")
			end
		end)
	elseif action == "Recall" then
		local session = activeSessions[caster]
		if not session or session.recalled or session.closed then return end
		if (tick() - session.castTick) < (RECALL_ARM_DELAY - 0.05) then return end

		lastCooldownStart[caster] = tick()
		performRecall(caster, session)
	end
end)

Players.PlayerRemoving:Connect(function(plr)
	cleanupSession(plr, false)
	lastCooldownStart[plr] = nil
end)

print("RubyRipHandler loaded!")
