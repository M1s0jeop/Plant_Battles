-- WalnutRamHandler: Stage 3 of Walnut ("walnut_ram" — Shellbreaker).
-- Hold to brace behind an upright 3D Carved Walnut Siege Shield (40% damage reduction while bracing).
-- Release to Battering-Ram charge forward (20–44 studs):
--   • Plows & carries hit enemies in front of the shield (22–36 dmg).
--   • Crashing carrying enemies into a wall triggers Seismic Wall-Slam (+24 dmg & 1.4s stun in 14 studs).
--   • Crashing into your own Walnut Wall shatters all standing nuts into bouncing Wall-Nut Bowling projectiles
--     (-3.0s cooldown refund & +8 studs bonus rush distance).
--   • Casting while Walnut Helmet is active unleashes Golden Ironbark Overdrive (+25% dmg, +2s helmet extension,
--     and -2.5s cooldown refund when hitting 2+ enemies or smashing a wall).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Abilities = RS:WaitForChild("Abilities")
local WalnutRam = Abilities:WaitForChild("WalnutRam")

local COOLDOWN = 13.0
local MIN_DIST = 20.0
local MAX_DIST = 44.0
local MIN_SPEED = 78.0
local MAX_SPEED = 100.0
local OWN_WALL_BONUS_DIST = 8.0

local PLOW_RADIUS = 5.5
local WALL_SLAM_RADIUS = 14.0
local SLAM_CANCEL_RADIUS = 12.0

local RAM_MIN_DMG = 22
local RAM_MAX_DMG = 36
local WALL_SLAM_DMG = 24
local SLAM_CANCEL_DMG = 18
local STUN_DURATION = 1.4

local BOWLING_WALL_DIST = 7.5
local BOWLING_RANGE = 54.0
local BOWLING_SPEED = 105.0
local BOWLING_BIG_DMG = 30
local BOWLING_SMALL_DMG = 22
local BOWLING_SHRAPNEL_DMG = 14
local BOWLING_SHRAPNEL_RADIUS = 10.0
local BOWLING_CDR_REFUND = 3.0

local HELMET_DMG_MULT = 1.25
local HELMET_CDR_REFUND = 2.5
local HELMET_EXTEND = 2.0

local ENEMY_WALL_SIEGE_DMG = 150
local BRACE_DR = 0.40

local SHELL_WOOD = Color3.fromRGB(152, 108, 60)
local SEAM_WOOD = Color3.fromRGB(92, 58, 30)
local RIM_IRON = Color3.fromRGB(120, 125, 132)
local IRONBARK_GOLD = Color3.fromRGB(255, 195, 70)
local IRONBARK_GLOW = Color3.fromRGB(255, 225, 120)
local SHADOW_SHELL = Color3.fromRGB(110, 40, 88)
local SHADOW_GLOW = Color3.fromRGB(220, 115, 190)

local fxFolder = workspace:FindFirstChild("WalnutRamFX")
if not fxFolder then
	fxFolder = Instance.new("Folder")
	fxFolder.Name = "WalnutRamFX"
	fxFolder.Parent = workspace
end

local playerStates = {} -- [Player] = state
local stunTokens = setmetatable({}, { __mode = "k" })
local savedStunSpeed = setmetatable({}, { __mode = "k" })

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
				and not (m.Parent and string.sub(m.Parent.Name, 1, 11) == "WalnutWall_")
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

local function buildWorldExclude(casterChar, ownWallFolder)
	local exclude = { fxFolder }
	if casterChar then table.insert(exclude, casterChar) end
	if ownWallFolder then table.insert(exclude, ownWallFolder) end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character and p.Character ~= casterChar then
			table.insert(exclude, p.Character)
		end
	end
	for _, name in ipairs({ "ShadowClones", "RosePetals", "RubyArils", "Dummy" }) do
		local inst = workspace:FindFirstChild(name)
		if inst then table.insert(exclude, inst) end
	end
	local mapFolder = workspace:FindFirstChild("Map")
	local activeMobs = mapFolder and mapFolder:FindFirstChild("ActiveMobs")
	if activeMobs then table.insert(exclude, activeMobs) end
	return exclude
end

local function distPointToSegment(p, a, b)
	local ab = b - a
	local lenSq = ab:Dot(ab)
	if lenSq < 1e-6 then
		return (p - a).Magnitude, 0
	end
	local t = math.clamp((p - a):Dot(ab) / lenSq, 0, 1)
	return (p - (a + ab * t)).Magnitude, t
end

local function getSurfaceY(pos, exclude)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = exclude
	local hit = workspace:Raycast(Vector3.new(pos.X, pos.Y + 8, pos.Z), Vector3.new(0, -45, 0), rp)
	return hit and hit.Position.Y or pos.Y
end

-- ============================================================
-- PROCEDURAL 3D MODELS & VFX
-- ============================================================

local function spawnFloatingPopup(worldPos, text, color, isBig)
	local anchor = Instance.new("Part")
	anchor.Name = "WalnutPopupAnchor"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Position = worldPos + Vector3.new(math.random(-10, 10) / 10, 2.5, math.random(-10, 10) / 10)
	anchor.Parent = fxFolder

	local gui = Instance.new("BillboardGui")
	gui.Size = isBig and UDim2.new(0, 225, 0, 54) or UDim2.new(0, 145, 0, 40)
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
	label.TextStrokeColor3 = Color3.fromRGB(30, 18, 8)
	label.Parent = gui

	TweenService:Create(anchor, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = anchor.Position + Vector3.new(0, isBig and 4.0 or 2.8, 0),
	}):Play()
	TweenService:Create(label, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(anchor, 0.9)
end

local function spawnWoodChips(pos, count, isGold)
	for i = 1, count do
		local chip = Instance.new("Part")
		chip.Name = "WalnutChip"
		local s = math.random(25, 55) * 0.01
		chip.Size = Vector3.new(s, s * 0.65, s * 0.85)
		if isGold and i % 2 == 0 then
			chip.Color = IRONBARK_GOLD
			chip.Material = Enum.Material.Neon
		else
			chip.Color = (i % 2 == 0) and SHELL_WOOD or SEAM_WOOD
			chip.Material = Enum.Material.Wood
		end
		chip.CFrame = CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		chip.AssemblyLinearVelocity = Vector3.new(math.random(-22, 22), math.random(10, 28), math.random(-22, 22))
		chip.CanCollide = false
		chip.CanQuery = false
		chip.CastShadow = false
		chip.Parent = fxFolder
		TweenService:Create(chip, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Transparency = 1,
		}):Play()
		Debris:AddItem(chip, 0.8)
	end
end

local function spawnShockRing(centerPos, maxDiameter, color, duration)
	local ring = Instance.new("Part")
	ring.Name = "WalnutShockRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.35, 3.5, 3.5)
	ring.CFrame = CFrame.new(centerPos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = color
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.2
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Parent = fxFolder

	TweenService:Create(ring, TweenInfo.new(duration or 0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.14, maxDiameter, maxDiameter),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, (duration or 0.36) + 0.05)
end

-- Massive 3D carved walnut siege-shield welded in front of caster's root
local function createSiegeShield(char, isIronbark, isShadow)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end

	local model = Instance.new("Model")
	model.Name = "WalnutSiegeShield"

	local baseCol = isShadow and SHADOW_SHELL or SHELL_WOOD
	local seamCol = isShadow and Color3.fromRGB(65, 18, 52) or SEAM_WOOD
	local rimCol = isShadow and SHADOW_GLOW or (isIronbark and IRONBARK_GOLD or RIM_IRON)
	local rimMat = (isIronbark or isShadow) and Enum.Material.Neon or Enum.Material.Metal

	local function addWeldedPart(name, size, color, mat, offsetCF, shape)
		local p = Instance.new("Part")
		p.Name = name
		if shape then p.Shape = shape end
		p.Size = size
		p.Color = color
		p.Material = mat
		p.CanCollide = false
		p.CanQuery = false
		p.Massless = true
		p.CastShadow = false
		p.CFrame = root.CFrame * offsetCF
		p.Parent = model

		local wc = Instance.new("WeldConstraint")
		wc.Part0 = root
		wc.Part1 = p
		wc.Parent = p
		return p
	end

	-- Central arched walnut core + angled side wing plates
	local core = addWeldedPart("ShieldCore", Vector3.new(3.6, 5.2, 0.9), baseCol, Enum.Material.Wood, CFrame.new(0, 0.2, -2.25))
	addWeldedPart("LeftWing", Vector3.new(1.5, 4.6, 0.75), baseCol, Enum.Material.Wood, CFrame.new(-2.15, 0.1, -1.8) * CFrame.Angles(0, math.rad(-26), 0))
	addWeldedPart("RightWing", Vector3.new(1.5, 4.6, 0.75), baseCol, Enum.Material.Wood, CFrame.new(2.15, 0.1, -1.8) * CFrame.Angles(0, math.rad(26), 0))

	-- Carved walnut ridge crest + boss dome + top/bottom trim bars
	addWeldedPart("CenterRidge", Vector3.new(0.45, 5.5, 1.1), seamCol, Enum.Material.Wood, CFrame.new(0, 0.2, -2.38))
	addWeldedPart("BossCrest", Vector3.new(1.8, 1.8, 1.2), rimCol, rimMat, CFrame.new(0, 0.35, -2.45), Enum.PartType.Ball)
	addWeldedPart("TopTrim", Vector3.new(4.2, 0.42, 1.05), rimCol, rimMat, CFrame.new(0, 2.75, -2.18))
	addWeldedPart("BottomTrim", Vector3.new(4.2, 0.42, 1.05), rimCol, rimMat, CFrame.new(0, -2.35, -2.18))

	model.PrimaryPart = core
	model.Parent = fxFolder
	return model
end

local function createBowlingWalnut(isBig, isIronbark)
	local radius = isBig and 4.2 or 2.8
	local model = Instance.new("Model")
	model.Name = "BowlingWalnut"

	local ball = Instance.new("Part")
	ball.Name = "ShellBall"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(radius, radius, radius)
	ball.Color = isIronbark and Color3.fromRGB(195, 145, 55) or SHELL_WOOD
	ball.Material = Enum.Material.Wood
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CastShadow = false
	ball.Parent = model
	model.PrimaryPart = ball

	local seam = Instance.new("Part")
	seam.Name = "Seam"
	seam.Size = Vector3.new(0.32, radius * 1.04, radius * 1.04)
	seam.Color = isIronbark and IRONBARK_GOLD or SEAM_WOOD
	seam.Material = isIronbark and Enum.Material.Neon or Enum.Material.Wood
	seam.Anchored = true
	seam.CanCollide = false
	seam.CanQuery = false
	seam.CastShadow = false
	seam.Parent = model

	local a0 = Instance.new("Attachment", ball)
	a0.Position = Vector3.new(0, radius * 0.45, 0)
	local a1 = Instance.new("Attachment", ball)
	a1.Position = Vector3.new(0, -radius * 0.45, 0)

	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, isIronbark and IRONBARK_GLOW or Color3.fromRGB(255, 185, 85)),
		ColorSequenceKeypoint.new(1, SHELL_WOOD),
	})
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.Lifetime = 0.25
	trail.LightEmission = 0.7
	trail.Parent = ball

	local function setCF(cf)
		ball.CFrame = cf
		if seam.Parent then seam.CFrame = cf end
	end

	return model, setCF, radius * 0.5
end

local function spawnStunStars(targetModel, targetRoot, duration)
	local stars = {}
	for i = 1, 3 do
		local star = Instance.new("Part")
		star.Name = "WalnutStunStar"
		star.Size = Vector3.new(0.55, 0.55, 0.55)
		star.Color = (i == 1) and IRONBARK_GLOW or IRONBARK_GOLD
		star.Material = Enum.Material.Neon
		star.Anchored = true
		star.CanCollide = false
		star.CanQuery = false
		star.CastShadow = false
		star.Parent = fxFolder
		table.insert(stars, star)
	end

	local startT = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local elapsed = tick() - startT
		if elapsed >= duration or not targetModel.Parent or not targetRoot.Parent then
			conn:Disconnect()
			for _, s in ipairs(stars) do
				if s and s.Parent then s:Destroy() end
			end
			return
		end
		local topPos = targetRoot.Position + Vector3.new(0, 4.1, 0)
		for i, s in ipairs(stars) do
			local a = elapsed * 5.2 + (i - 1) * (math.pi * 2 / 3)
			s.CFrame = CFrame.new(topPos + Vector3.new(math.cos(a) * 1.85, math.sin(elapsed * 4 + i) * 0.2, math.sin(a) * 1.85))
				* CFrame.Angles(elapsed * 4, a, elapsed * 3)
		end
	end)
end

-- ============================================================
-- STUN & DAMAGE HELPERS
-- ============================================================

local function applyWalnutStun(targetModel, targetRoot, targetHum, duration)
	if not targetModel or not targetModel.Parent or not targetHum or targetHum.Health <= 0 then return end

	local token = (stunTokens[targetModel] or 0) + 1
	stunTokens[targetModel] = token

	if not targetModel:GetAttribute("WalnutStunned") and not targetModel:GetAttribute("VineRooted") and not targetModel:GetAttribute("RubyRooted") then
		savedStunSpeed[targetModel] = targetHum.WalkSpeed > 0 and targetHum.WalkSpeed or 16
	end

	targetModel:SetAttribute("WalnutStunned", true)
	targetHum.WalkSpeed = 0
	if targetRoot and targetRoot.Parent then
		targetRoot.AssemblyLinearVelocity = Vector3.zero
		spawnStunStars(targetModel, targetRoot, duration)
	end

	task.delay(duration, function()
		if stunTokens[targetModel] ~= token then return end
		if not targetModel.Parent then return end
		targetModel:SetAttribute("WalnutStunned", nil)
		if targetHum.Parent and targetHum.Health > 0 then
			if not targetModel:GetAttribute("VineRooted") and not targetModel:GetAttribute("RubyRooted") then
				local baseSpd = targetModel:GetAttribute("BaseWalkSpeed") or savedStunSpeed[targetModel] or 16
				if targetModel:GetAttribute("VineThicketSlowed") then
					targetHum.WalkSpeed = baseSpd / 2
				else
					targetHum.WalkSpeed = baseSpd
				end
			end
		end
	end)
end

-- ============================================================
-- WALL-NUT BOWLING PROJECTILE LAUNCHER
-- ============================================================

local function launchBowlingWalnut(casterChar, startPos, flatDir, isBig, isIronbark, ownWallFolder)
	local dmgMult = isIronbark and HELMET_DMG_MULT or 1.0
	local directDmg = math.round((isBig and BOWLING_BIG_DMG or BOWLING_SMALL_DMG) * dmgMult)
	local shrapnelDmg = math.round(BOWLING_SHRAPNEL_DMG * dmgMult)
	local hitRadius = isBig and 3.8 or 3.0

	local nutModel, setCF, halfR = createBowlingWalnut(isBig, isIronbark)
	nutModel.Parent = fxFolder

	local worldExclude = buildWorldExclude(casterChar, ownWallFolder)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = worldExclude

	local groundY = getSurfaceY(startPos, worldExclude)
	local pos = Vector3.new(startPos.X, groundY + halfR, startPos.Z)
	local dir = Vector3.new(flatDir.X, 0, flatDir.Z)
	if dir.Magnitude < 0.01 then dir = Vector3.new(0, 0, -1) end
	dir = dir.Unit
	setCF(CFrame.lookAt(pos, pos + dir))

	task.spawn(function()
		local traveled = 0
		local spin = 0
		local bouncesRemaining = 1
		local segHit = {} -- reset on ricochet so rebound can strike cleanly

		while traveled < BOWLING_RANGE and nutModel.Parent do
			local dt = RunService.Heartbeat:Wait()
			local stepDist = math.min(BOWLING_SPEED * dt, BOWLING_RANGE - traveled)
			local flatNext = pos + dir * stepDist
			local gY = getSurfaceY(flatNext, worldExclude)
			local nextPos = Vector3.new(flatNext.X, gY + halfR, flatNext.Z)

			local wallHit = workspace:Raycast(pos + Vector3.new(0, 0.4, 0), (flatNext - pos) + dir * 0.8, rp)
			local segEnd = wallHit and Vector3.new(wallHit.Position.X, nextPos.Y, wallHit.Position.Z) or nextPos
			if KiwiGuard.block(pos, segEnd, halfR, casterChar) then
				isBig = false -- it falls apart without its blast
				break
			end

			for _, entry in ipairs(getAllTargetModels(casterChar)) do
				if not segHit[entry.model] then
					local d1 = distPointToSegment(entry.root.Position, pos, segEnd)
					local d2 = distPointToSegment(entry.root.Position - Vector3.new(0, 1.5, 0), pos, segEnd)
					if math.min(d1, d2) <= hitRadius then
						segHit[entry.model] = true
						entry.hum:TakeDamage(directDmg)
						spawnWoodChips(entry.root.Position, 8, isIronbark)
						spawnFloatingPopup(entry.root.Position, "🎳 -" .. tostring(directDmg), isIronbark and IRONBARK_GLOW or IRONBARK_GOLD, false)
						local push = (dir + Vector3.new(0, 0.45, 0)).Unit
						entry.root.AssemblyLinearVelocity = push * 32 + Vector3.new(0, 18, 0)
					end
				end
			end

			if wallHit then
				local n = Vector3.new(wallHit.Normal.X, 0, wallHit.Normal.Z)
				if bouncesRemaining > 0 and n.Magnitude > 0.05 then
					bouncesRemaining -= 1
					n = n.Unit
					dir = (dir - 2 * dir:Dot(n) * n)
					dir = Vector3.new(dir.X, 0, dir.Z)
					if dir.Magnitude < 0.01 then dir = n else dir = dir.Unit end
					pos = Vector3.new(wallHit.Position.X, gY + halfR, wallHit.Position.Z) + n * 1.4
					table.clear(segHit)
					spawnWoodChips(wallHit.Position, 6, isIronbark)
					spawnFloatingPopup(wallHit.Position, "🎳 RICOCHET!", IRONBARK_GLOW, false)
					continue
				else
					pos = segEnd
					break
				end
			end

			pos = nextPos
			traveled += stepDist
			spin += dt * 18
			setCF(CFrame.lookAt(pos, pos + dir) * CFrame.Angles(-spin, 0, 0))
		end

		if nutModel.Parent then
			nutModel:Destroy()
		end
		spawnWoodChips(pos, isBig and 12 or 7, isIronbark)

		-- Big Walnuts detonate into a shrapnel splash on finish
		if isBig then
			spawnShockRing(pos - Vector3.new(0, halfR - 0.15, 0), BOWLING_SHRAPNEL_RADIUS * 2.0, isIronbark and IRONBARK_GOLD or SHELL_WOOD, 0.32)
			for _, entry in ipairs(getAllTargetModels(casterChar)) do
				local d = (Vector3.new(entry.root.Position.X, 0, entry.root.Position.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
				if d <= BOWLING_SHRAPNEL_RADIUS and math.abs(entry.root.Position.Y - pos.Y) <= 10 then
					entry.hum:TakeDamage(shrapnelDmg)
				end
			end
		end
	end)
end

-- ============================================================
-- STATE & BRACING / RUSH LIFECYCLE
-- ============================================================

local function getState(player)
	local st = playerStates[player]
	if not st then
		st = {
			cooldownEndsAt = 0,
			bracing = false,
			rushing = false,
			slamCancelled = false,
			canCancelAt = 0,
			savedWalkSpeed = 16,
			shieldModel = nil,
			braceConn = nil,
			rushConn = nil,
			charConns = {},
		}
		playerStates[player] = st
	end
	return st
end

local function cleanupBracing(player, st)
	if not st then return end
	st.bracing = false
	if st.braceConn then
		st.braceConn:Disconnect()
		st.braceConn = nil
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Parent and hum.Health > 0 then
		if not char:GetAttribute("VineRooted") and not char:GetAttribute("RubyRooted") and not char:GetAttribute("WalnutStunned") then
			local base = char:GetAttribute("BaseWalkSpeed") or st.savedWalkSpeed or 16
			if char:GetAttribute("VineThicketSlowed") then
				hum.WalkSpeed = base / 2
			else
				hum.WalkSpeed = base
			end
		end
	end
end

local function destroyShield(st)
	if st and st.shieldModel and st.shieldModel.Parent then
		st.shieldModel:Destroy()
	end
	if st then st.shieldModel = nil end
end

local function handleBraceStart(player, st)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not root or not hum or hum.Health <= 0 then return end
	if st.bracing or st.rushing then return end
	if tick() < (st.cooldownEndsAt or 0) then return end
	if char:GetAttribute("VineRooted") or char:GetAttribute("RubyRooted") or char:GetAttribute("WalnutStunned") then return end

	st.bracing = true
	st.savedWalkSpeed = hum.WalkSpeed > 0 and hum.WalkSpeed or 16
	hum.WalkSpeed = math.max(6, st.savedWalkSpeed * 0.45)

	destroyShield(st)
	local isIronbark = char:GetAttribute("WalnutHelmetActive") == true
	st.shieldModel = createSiegeShield(char, isIronbark, false)

	local lastHP = hum.Health
	local adjusting = false
	st.braceConn = hum.HealthChanged:Connect(function(newHP)
		if adjusting or not st.bracing then
			lastHP = newHP
			return
		end
		if newHP < lastHP then
			local dmg = lastHP - newHP
			local refund = dmg * BRACE_DR
			local healed = math.clamp(newHP + refund, 1, hum.MaxHealth)
			adjusting = true
			lastHP = healed
			hum.Health = healed
			adjusting = false
			spawnWoodChips(root.Position + root.CFrame.LookVector * 2.2, 4, isIronbark)
		else
			lastHP = newHP
		end
	end)
end

local function handleBraceCancel(player, st)
	cleanupBracing(player, st)
	destroyShield(st)
end

local function handleRush(player, st, rushDir, chargeAlpha)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not root or not hum or hum.Health <= 0 then
		handleBraceCancel(player, st)
		return
	end
	if st.rushing or tick() < (st.cooldownEndsAt or 0) then
		handleBraceCancel(player, st)
		return
	end
	if char:GetAttribute("VineRooted") or char:GetAttribute("RubyRooted") or char:GetAttribute("WalnutStunned") then
		handleBraceCancel(player, st)
		return
	end

	cleanupBracing(player, st)

	local alpha = math.clamp(tonumber(chargeAlpha) or 0, 0, 1)
	local dir
	if typeof(rushDir) == "Vector3" and rushDir.Magnitude > 0.01 then
		dir = Vector3.new(rushDir.X, 0, rushDir.Z)
	end
	if not dir or dir.Magnitude < 0.01 then
		local look = root.CFrame.LookVector
		dir = Vector3.new(look.X, 0, look.Z)
		if dir.Magnitude < 0.01 then dir = Vector3.new(0, 0, -1) end
	end
	dir = dir.Unit

	local isIronbark = char:GetAttribute("WalnutHelmetActive") == true
	local dmgMult = isIronbark and HELMET_DMG_MULT or 1.0
	local ramDmg = math.round((RAM_MIN_DMG + alpha * (RAM_MAX_DMG - RAM_MIN_DMG)) * dmgMult)
	local wallSlamDmg = math.round(WALL_SLAM_DMG * dmgMult)
	local slamCancelDmg = math.round(SLAM_CANCEL_DMG * dmgMult)

	local rushDist = MIN_DIST + alpha * (MAX_DIST - MIN_DIST)
	local rushSpeed = MIN_SPEED + alpha * (MAX_SPEED - MIN_SPEED)

	st.cooldownEndsAt = tick() + COOLDOWN
	st.rushing = true
	st.slamCancelled = false
	st.canCancelAt = tick() + 0.15

	destroyShield(st)
	st.shieldModel = createSiegeShield(char, isIronbark, false)

	root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
	WalnutRam:FireClient(player, "RushStart", dir, rushSpeed, rushDist, isIronbark)

	local startPos = root.Position
	local lastRootPos = startPos
	local traveled = 0
	local maxTime = (rushDist + 16) / rushSpeed + 0.45
	local startTime = tick()

	local hitSet = {} -- [Model] = true
	local hitCount = 0
	local carriedTargets = {} -- { { model, root, hum } }
	local smashedOwnWall = false
	local resultTag = nil
	local ownWallName = "WalnutWall_" .. player.Name

	local function finishRush(hitWall, wallHitResult)
		if not st.rushing then return end
		st.rushing = false
		if st.rushConn then
			st.rushConn:Disconnect()
			st.rushConn = nil
		end

		local finishPos = root.Parent and root.Position or lastRootPos

		if hitWall and wallHitResult then
			local slamPos = wallHitResult.Position
			spawnShockRing(Vector3.new(slamPos.X, slamPos.Y - 1.5, slamPos.Z), WALL_SLAM_RADIUS * 2.1, isIronbark and IRONBARK_GOLD or Color3.fromRGB(255, 165, 65), 0.42)
			spawnWoodChips(slamPos, 18, isIronbark)

			-- Enemy Walnut Wall siege shred check
			local wallFolder = wallHitResult.Instance and wallHitResult.Instance:FindFirstAncestorWhichIsA("Folder")
			if wallFolder and string.sub(wallFolder.Name, 1, 11) == "WalnutWall_" and wallFolder.Name ~= ownWallName then
				for _, nutModel in ipairs(wallFolder:GetChildren()) do
					local nHum = nutModel:FindFirstChildOfClass("Humanoid")
					if nHum and nHum.Health > 0 then
						nHum:TakeDamage(ENEMY_WALL_SIEGE_DMG)
					end
				end
				spawnFloatingPopup(slamPos, "🛡️ SHELL SHATTER! -" .. tostring(ENEMY_WALL_SIEGE_DMG), IRONBARK_GLOW, true)
			end

			local slammedSet = {}
			local function slamTarget(m, tRoot, tHum)
				if slammedSet[m] or not m.Parent or not tHum or tHum.Health <= 0 then return end
				slammedSet[m] = true
				tHum:TakeDamage(wallSlamDmg)
				applyWalnutStun(m, tRoot, tHum, STUN_DURATION)
				if not hitSet[m] then
					hitSet[m] = true
					hitCount += 1
				end
			end

			for _, entry in ipairs(carriedTargets) do
				slamTarget(entry.model, entry.root, entry.hum)
			end
			for _, entry in ipairs(getAllTargetModels(char)) do
				local d = (Vector3.new(entry.root.Position.X, 0, entry.root.Position.Z) - Vector3.new(slamPos.X, 0, slamPos.Z)).Magnitude
				if d <= WALL_SLAM_RADIUS and math.abs(entry.root.Position.Y - slamPos.Y) <= 12 then
					slamTarget(entry.model, entry.root, entry.hum)
				end
			end

			if next(slammedSet) ~= nil then
				spawnFloatingPopup(slamPos, "🛡️ WALL SLAM! -" .. tostring(wallSlamDmg) .. " (STUN)", isIronbark and IRONBARK_GLOW or IRONBARK_GOLD, true)
			end
		elseif st.slamCancelled then
			spawnShockRing(finishPos - Vector3.new(0, 2.2, 0), SLAM_CANCEL_RADIUS * 2.0, isIronbark and IRONBARK_GOLD or SHELL_WOOD, 0.36)
			spawnWoodChips(finishPos, 14, isIronbark)
			local slamHits = 0
			for _, entry in ipairs(getAllTargetModels(char)) do
				local d = (Vector3.new(entry.root.Position.X, 0, entry.root.Position.Z) - Vector3.new(finishPos.X, 0, finishPos.Z)).Magnitude
				if d <= SLAM_CANCEL_RADIUS and math.abs(entry.root.Position.Y - finishPos.Y) <= 10 then
					slamHits += 1
					entry.hum:TakeDamage(slamCancelDmg)
					entry.root.AssemblyLinearVelocity = dir * 18 + Vector3.new(0, 20, 0)
					if not hitSet[entry.model] then
						hitSet[entry.model] = true
						hitCount += 1
					end
				end
			end
			if slamHits > 0 then
				spawnFloatingPopup(finishPos, "💥 GROUND SLAM! -" .. tostring(slamCancelDmg), IRONBARK_GOLD, false)
			end
		else
			-- Clean end of charge: shove carried enemies forward/upward cleanly
			spawnShockRing(finishPos - Vector3.new(0, 2.2, 0), 12, SHELL_WOOD, 0.30)
			for _, entry in ipairs(carriedTargets) do
				if entry.model.Parent and entry.root.Parent and entry.hum.Health > 0 then
					entry.root.AssemblyLinearVelocity = dir * 28 + Vector3.new(0, 14, 0)
				end
			end
		end

		if isIronbark then
			if _G.WalnutHelmetAPI and _G.WalnutHelmetAPI.extend then
				_G.WalnutHelmetAPI.extend(player, HELMET_EXTEND)
			end
			if hitCount >= 2 or smashedOwnWall then
				st.cooldownEndsAt = math.max(tick(), st.cooldownEndsAt - HELMET_CDR_REFUND)
				resultTag = resultTag or "[-2.5s IRON!]"
			end
		end

		destroyShield(st)
		if player and player.Parent then
			local remCD = math.max(0, st.cooldownEndsAt - tick())
			WalnutRam:FireClient(player, "RushEnd", root.Parent and root.CFrame or CFrame.new(finishPos), remCD, resultTag)
		end
	end

	st.rushConn = RunService.Heartbeat:Connect(function()
		if not st.rushing then return end
		if not char.Parent or not root.Parent or hum.Health <= 0 then
			finishRush(false, nil)
			return
		end

		local curPos = root.Position
		local stepVec = Vector3.new(curPos.X - lastRootPos.X, 0, curPos.Z - lastRootPos.Z)
		traveled += stepVec.Magnitude
		local segStart = lastRootPos
		lastRootPos = curPos

		-- 1. Check own Walnut Wall for Wall-Nut Bowling synergy
		local ownWall = workspace:FindFirstChild(ownWallName)
		if ownWall and not smashedOwnWall then
			local wallNearby = false
			for _, nutModel in ipairs(ownWall:GetChildren()) do
				local nRoot = nutModel:FindFirstChild("HumanoidRootPart")
				local nHum = nutModel:FindFirstChildOfClass("Humanoid")
				if nRoot and nHum and nHum.Health > 0 then
					local d = distPointToSegment(nRoot.Position, segStart, curPos)
					if d <= BOWLING_WALL_DIST then
						wallNearby = true
						break
					end
				end
			end

			if wallNearby then
				smashedOwnWall = true
				rushDist += OWN_WALL_BONUS_DIST
				st.cooldownEndsAt = math.max(tick(), st.cooldownEndsAt - BOWLING_CDR_REFUND)
				resultTag = "[-3s BOWL!]"

				local collected = {}
				for _, nutModel in ipairs(ownWall:GetChildren()) do
					local nRoot = nutModel:FindFirstChild("HumanoidRootPart")
					local nHum = nutModel:FindFirstChildOfClass("Humanoid")
					if nRoot and nHum and nHum.Health > 0 then
						table.insert(collected, { pos = nRoot.Position, isBig = (nutModel.Name == "WalnutBig") })
					end
				end

				-- Sort nuts left-to-right relative to rush right vector so fan spreads cleanly outward
				local rightVec = Vector3.new(-dir.Z, 0, dir.X)
				table.sort(collected, function(a, b)
					return (a.pos - curPos):Dot(rightVec) < (b.pos - curPos):Dot(rightVec)
				end)

				ownWall:Destroy()
				spawnWoodChips(curPos + dir * 2.5, 16, isIronbark)
				spawnFloatingPopup(curPos + Vector3.new(0, 2, 0), "🎳 WALNUT BOWLING! -3s CD", IRONBARK_GLOW, true)

				local fanAngles = { -14, -5, 5, 14 }
				for i, entry in ipairs(collected) do
					local deg = fanAngles[i] or ((i - 2.5) * 9)
					local shotDir = (CFrame.Angles(0, math.rad(deg), 0) * dir).Unit
					launchBowlingWalnut(char, entry.pos, shotDir, entry.isBig, isIronbark, ownWall)
				end
			end
		end

		-- 2. Plow & carry enemies along the Battering Ram shield
		local shieldCenter = curPos + dir * 2.0
		for _, entry in ipairs(getAllTargetModels(char)) do
			if not hitSet[entry.model] then
				local d = distPointToSegment(entry.root.Position, segStart + dir * 1.5, shieldCenter)
				if d <= PLOW_RADIUS and math.abs(entry.root.Position.Y - curPos.Y) <= 9 then
					hitSet[entry.model] = true
					hitCount += 1
					entry.hum:TakeDamage(ramDmg)
					table.insert(carriedTargets, entry)
					spawnWoodChips(entry.root.Position, 7, isIronbark)
					spawnFloatingPopup(entry.root.Position, "🛡️ -" .. tostring(ramDmg), isIronbark and IRONBARK_GLOW or SHELL_WOOD, false)
				end
			end
		end

		-- Keep carried targets pinned directly in front of the siege shield
		local carryPos = curPos + dir * 4.5
		for _, entry in ipairs(carriedTargets) do
			if entry.model.Parent and entry.root.Parent and entry.hum.Health > 0 then
				local targetPlayer = Players:GetPlayerFromCharacter(entry.model)
				if targetPlayer then
					entry.root.AssemblyLinearVelocity = dir * rushSpeed + Vector3.new(0, 2, 0)
					local offset = carryPos - entry.root.Position
					if offset.Magnitude > 3.5 then
						entry.root.CFrame = CFrame.new(carryPos.X, entry.root.Position.Y, carryPos.Z) * entry.root.CFrame.Rotation
					end
				else
					entry.root.AssemblyLinearVelocity = Vector3.zero
					entry.root.CFrame = CFrame.new(carryPos.X, curPos.Y, carryPos.Z) * entry.root.CFrame.Rotation
				end
			end
		end

		-- 3. Check wall / enemy WalnutWall impact ahead
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = buildWorldExclude(char, ownWall)
		local wallHit = workspace:Raycast(curPos + Vector3.new(0, 1.0, 0), dir * 4.4, rp)
		if wallHit and math.abs(wallHit.Normal.Y) < 0.65 then
			finishRush(true, wallHit)
			return
		end

		if st.slamCancelled or traveled >= rushDist or (tick() - startTime) >= maxTime then
			finishRush(false, nil)
		end
	end)
end

WalnutRam.OnServerEvent:Connect(function(player, action, arg1, arg2)
	local st = getState(player)
	if action == "BraceStart" then
		handleBraceStart(player, st)
	elseif action == "BraceCancel" then
		handleBraceCancel(player, st)
	elseif action == "Rush" then
		handleRush(player, st, arg1, arg2)
	elseif action == "SlamCancel" then
		if st.rushing and tick() >= st.canCancelAt then
			st.slamCancelled = true
		end
	end
end)

-- ============================================================
-- SHADOW CLONE MIMIC API (_G.WalnutRamAPI)
-- ============================================================

_G.WalnutRamAPI = {
	fireCloneRam = function(caster, cloneSt, rushDir, _)
		local char = caster.Character
		local cloneRoot = cloneSt.root
		if not cloneRoot or not cloneRoot.Parent then return end

		local dir
		if typeof(rushDir) == "Vector3" and rushDir.Magnitude > 0.01 then
			dir = Vector3.new(rushDir.X, 0, rushDir.Z)
		end
		if not dir or dir.Magnitude < 0.01 then
			local look = cloneRoot.CFrame.LookVector
			dir = Vector3.new(look.X, 0, look.Z)
			if dir.Magnitude < 0.01 then dir = Vector3.new(0, 0, -1) end
		end
		dir = dir.Unit

		local shield = createSiegeShield(cloneSt.model, false, true)
		local exclude = buildWorldExclude(char, nil)
		table.insert(exclude, cloneSt.model)

		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = exclude

		local maxCloneDist = 30.0
		local wallHit = workspace:Raycast(cloneRoot.Position + Vector3.new(0, 1.0, 0), dir * maxCloneDist, rp)
		local targetDist = wallHit and math.max(2.0, wallHit.Distance - 2.5) or maxCloneDist

		local startPos = cloneRoot.Position
		local duration = 0.34
		local startT = tick()

		task.spawn(function()
			while tick() - startT < duration and cloneRoot.Parent and cloneSt.model.Parent do
				local dt = RunService.Heartbeat:Wait()
				local alpha = math.clamp((tick() - startT) / duration, 0, 1)
				local flatPos = startPos + dir * (targetDist * alpha)
				local gY = getSurfaceY(flatPos, exclude) + 3.0
				cloneRoot.CFrame = CFrame.lookAt(Vector3.new(flatPos.X, gY, flatPos.Z), Vector3.new(flatPos.X, gY, flatPos.Z) + dir)
				if dt <= 0 then break end
			end

			if shield and shield.Parent then shield:Destroy() end
			if not cloneRoot.Parent then return end

			local slamPos = cloneRoot.Position
			spawnShockRing(slamPos - Vector3.new(0, 2.2, 0), 22, SHADOW_GLOW, 0.36)
			for _, entry in ipairs(getAllTargetModels(char)) do
				local d = (Vector3.new(entry.root.Position.X, 0, entry.root.Position.Z) - Vector3.new(slamPos.X, 0, slamPos.Z)).Magnitude
				if d <= 11.0 and math.abs(entry.root.Position.Y - slamPos.Y) <= 10 then
					entry.hum:TakeDamage(22)
					entry.root.AssemblyLinearVelocity = dir * 20 + Vector3.new(0, 16, 0)
				end
			end
		end)
	end,
}

-- ============================================================
-- CHARACTER & PLAYER LIFECYCLE CLEANUP
-- ============================================================

local function hookPlayer(player)
	local st = getState(player)

	local function onCharacterAdded(char)
		handleBraceCancel(player, st)
		st.rushing = false
		if st.rushConn then st.rushConn:Disconnect() st.rushConn = nil end
		for _, c in ipairs(st.charConns) do c:Disconnect() end
		table.clear(st.charConns)

		local hum = char:WaitForChild("Humanoid", 10)
		if hum then
			table.insert(st.charConns, hum.Died:Connect(function()
				handleBraceCancel(player, st)
				st.rushing = false
				if st.rushConn then st.rushConn:Disconnect() st.rushConn = nil end
			end))
		end
	end

	if player.Character then onCharacterAdded(player.Character) end
	player.CharacterAdded:Connect(onCharacterAdded)
end

for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerAdded:Connect(hookPlayer)

Players.PlayerRemoving:Connect(function(player)
	local st = playerStates[player]
	if st then
		handleBraceCancel(player, st)
		st.rushing = false
		if st.rushConn then st.rushConn:Disconnect() end
		for _, c in ipairs(st.charConns) do c:Disconnect() end
		playerStates[player] = nil
	end
end)

print("WalnutRamHandler loaded!")
