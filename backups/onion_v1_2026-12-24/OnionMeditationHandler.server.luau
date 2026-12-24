-- OnionMeditationHandler: Channel Onion Meditation for 5 seconds.
-- Caster is put in complete stasis: anchored, immovable, knockup-immune,
-- with 60% damage reduction. An overhead storm cloud showers the area with
-- falling stinky onions that deal heavy direct-hit damage (32 dmg) and leave
-- behind lingering stink clouds that deal DoT, slow enemies, and disrupt vision.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Abilities = RS:WaitForChild("Abilities")
local OnionMeditation = Abilities:FindFirstChild("OnionMeditation")
if not OnionMeditation then
	OnionMeditation = Instance.new("RemoteEvent")
	OnionMeditation.Name = "OnionMeditation"
	OnionMeditation.Parent = Abilities
end

local OnionStink = Abilities:WaitForChild("OnionStink")

-- ===== Tuning & Config =====
local COOLDOWN             = 18     -- ability cooldown in seconds
local MEDITATION_DURATION  = 5.0    -- 5 seconds in stasis
local DAMAGE_REDUCTION     = 0.60   -- 60% damage reduction
local DIRECT_HIT_DAMAGE    = 32     -- main damage part if an onion hits a player
local CLOUD_RADIUS         = 20     -- mid-sized radius for falling onions
local CLOUD_HEIGHT         = 24     -- height of storm cloud above ground
local DROP_INTERVAL        = 0.30   -- time between falling onions (~16 total)
local FALL_SPEED           = 65     -- studs / sec downward velocity
local STINK_PUFF_LIFETIME  = 3.5    -- lingering stink cloud duration
local STINK_PUFF_RADIUS    = 6.5    -- radius of each lingering stink puff
local STINK_TICK_INTERVAL  = 0.5    -- frequency of stink DoT
local STINK_DAMAGE_TICK    = 2.5    -- DoT damage per tick (~5 DPS)
local STINK_WALKSPEED      = 10     -- slow applied inside stink puff
local SLOW_LINGER          = 0.8    -- slow duration after stepping out

local lastUsed = {}
local activeSessions = {}
local activeStinkPuffs = {}   -- { {center, spawnTime, casterChar, folder, cloud, smoke}, ... }
local slowedHumanoids = {}    -- [hum] = { orig = speed, expire = tick() }
local stinkTickAcc = 0

local function horizontalDist(a, b)
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- ===== Slow manager =====
local function applyStinkSlow(hum)
	local rec = slowedHumanoids[hum]
	if not rec then
		rec = { orig = (hum.WalkSpeed > STINK_WALKSPEED) and hum.WalkSpeed or 16 }
		slowedHumanoids[hum] = rec
	end
	rec.expire = tick() + SLOW_LINGER
	if hum.WalkSpeed > STINK_WALKSPEED then
		hum.WalkSpeed = STINK_WALKSPEED
	end
end

-- ===== Lingering Stink Cloud from Fallen Onion =====
local function dropStinkPuff(centerPos, casterChar)
	local folder = Instance.new("Folder")
	folder.Name = "OnionMeditationStink"
	folder.Parent = workspace

	-- Translucent green cloud body
	local cloud = Instance.new("Part")
	cloud.Shape = Enum.PartType.Ball
	cloud.Anchored = true
	cloud.CanCollide = false
	cloud.CanQuery = false
	cloud.Material = Enum.Material.Neon
	cloud.Color = Color3.fromRGB(150, 215, 90)
	cloud.Transparency = 0.75
	cloud.Size = Vector3.new(2, 2, 2)
	cloud.CFrame = CFrame.new(centerPos + Vector3.new(0, 1.2, 0))
	cloud.Parent = folder

	TweenService:Create(cloud, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(STINK_PUFF_RADIUS * 2, 4.5, STINK_PUFF_RADIUS * 2),
		Transparency = 0.84,
	}):Play()

	-- Smoke ParticleEmitter
	local emitterPart = Instance.new("Part")
	emitterPart.Size = Vector3.new(0.2, 0.2, 0.2)
	emitterPart.Transparency = 1
	emitterPart.Anchored = true
	emitterPart.CanCollide = false
	emitterPart.CanQuery = false
	emitterPart.CFrame = CFrame.new(centerPos + Vector3.new(0, 0.5, 0))
	emitterPart.Parent = folder

	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(160, 220, 95), Color3.fromRGB(105, 160, 55))
	smoke.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, STINK_PUFF_RADIUS * 0.6),
		NumberSequenceKeypoint.new(1, STINK_PUFF_RADIUS * 1.0),
	})
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(0.7, 0.75),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Lifetime = NumberRange.new(1.0, 1.8)
	smoke.Rate = 9
	smoke.Speed = NumberRange.new(0.4, 1.8)
	smoke.SpreadAngle = Vector2.new(180, 180)
	smoke.Parent = emitterPart

	local rec = {
		center = centerPos,
		spawnTime = tick(),
		casterChar = casterChar,
		folder = folder,
		cloud = cloud,
		smoke = smoke,
	}
	table.insert(activeStinkPuffs, rec)
end

-- ===== Stink Puffs Heartbeat Management =====
RunService.Heartbeat:Connect(function(dt)
	local now = tick()

	-- Expire old stink puffs
	for i = #activeStinkPuffs, 1, -1 do
		local p = activeStinkPuffs[i]
		if now - p.spawnTime > STINK_PUFF_LIFETIME then
			if p.smoke then p.smoke.Enabled = false end
			if p.cloud then
				TweenService:Create(p.cloud, TweenInfo.new(0.5), { Transparency = 1 }):Play()
			end
			Debris:AddItem(p.folder, 1.8)
			table.remove(activeStinkPuffs, i)
		end
	end

	-- Restore expired slows
	for hum, rec in pairs(slowedHumanoids) do
		if now > rec.expire then
			if hum.Parent and hum.WalkSpeed <= STINK_WALKSPEED then
				hum.WalkSpeed = rec.orig
			end
			slowedHumanoids[hum] = nil
		end
	end

	if #activeStinkPuffs == 0 then return end

	-- Stink damage & effect cadence
	stinkTickAcc = stinkTickAcc + dt
	if stinkTickAcc < STINK_TICK_INTERVAL then return end
	stinkTickAcc = stinkTickAcc - STINK_TICK_INTERVAL

	for _, model in ipairs(CombatTargets.getModels()) do
		if not model:IsA("Model") then continue end
		local mRoot = model:FindFirstChild("HumanoidRootPart")
		local mHum = model:FindFirstChildOfClass("Humanoid")
		if not mRoot or not mHum or mHum.Health <= 0 then continue end

		-- Check if inside any enemy stink puff
		local inStink = false
		for _, p in ipairs(activeStinkPuffs) do
			if p.casterChar ~= model
				and math.abs(mRoot.Position.Y - p.center.Y) <= 7
				and horizontalDist(mRoot.Position, p.center) <= STINK_PUFF_RADIUS then
				inStink = true
				break
			end
		end

		if inStink then
			mHum:TakeDamage(STINK_DAMAGE_TICK)
			applyStinkSlow(mHum)
			local plr = Players:GetPlayerFromCharacter(model)
			if plr then
				OnionStink:FireClient(plr, STINK_TICK_INTERVAL + 0.6)
			end
		end
	end
end)

-- ===== Onion Splat Impact Visuals =====
local function onionImpact(pos, isDirectHit)
	-- Flying onion chunks
	local chunkCount = isDirectHit and 10 or 6
	for i = 1, chunkCount do
		local chunk = Instance.new("Part")
		local size = math.random(6, 12) * 0.1
		chunk.Size = Vector3.new(size, size, size * 0.5)
		chunk.Color = math.random() > 0.5 and Color3.fromRGB(240, 248, 220) or Color3.fromRGB(120, 195, 70)
		chunk.Material = Enum.Material.SmoothPlastic
		chunk.CanCollide = false
		chunk.CanQuery = false
		chunk.Position = pos + Vector3.new(0, 0.5, 0)
		chunk.AssemblyLinearVelocity = Vector3.new(math.random(-22, 22), math.random(14, 30), math.random(-22, 22))
		chunk.Parent = workspace
		Debris:AddItem(chunk, 0.9)
		TweenService:Create(chunk, TweenInfo.new(0.8), { Transparency = 1 }):Play()
	end

	-- Juice splat emitter
	local splatPart = Instance.new("Part")
	splatPart.Size = Vector3.new(0.2, 0.2, 0.2)
	splatPart.Transparency = 1
	splatPart.Anchored = true
	splatPart.CanCollide = false
	splatPart.Position = pos
	splatPart.Parent = workspace

	local burst = Instance.new("ParticleEmitter")
	burst.Texture = "rbxasset://textures/particles/smoke_main.dds"
	burst.Color = ColorSequence.new(Color3.fromRGB(175, 230, 110), Color3.fromRGB(120, 185, 60))
	burst.Size = NumberSequence.new(1.5, isDirectHit and 5.0 or 3.2)
	burst.Transparency = NumberSequence.new(0.3, 1)
	burst.Lifetime = NumberRange.new(0.35, 0.75)
	burst.Speed = NumberRange.new(5, isDirectHit and 15 or 9)
	burst.SpreadAngle = Vector2.new(180, 180)
	burst.Rate = 0
	burst.Parent = splatPart
	burst:Emit(isDirectHit and 26 or 14)
	Debris:AddItem(splatPart, 1.0)
end

-- ===== Create 3D Onion Model (BIGGER ONION) =====
local function createOnionModel()
	local model = Instance.new("Model")
	model.Name = "FallingOnion"

	-- Big round onion bulb (3.0 studs diameter)
	local bulb = Instance.new("Part")
	bulb.Name = "Bulb"
	bulb.Shape = Enum.PartType.Ball
	bulb.Size = Vector3.new(3.0, 3.0, 3.0)
	bulb.Color = Color3.fromRGB(240, 248, 225)
	bulb.Material = Enum.Material.SmoothPlastic
	bulb.CanCollide = false
	bulb.CanQuery = false
	bulb.Massless = true
	bulb.Parent = model

	-- Green leafy sprout on top
	local sprout = Instance.new("Part")
	sprout.Name = "Sprout"
	sprout.Size = Vector3.new(0.65, 2.2, 0.65)
	sprout.Color = Color3.fromRGB(95, 195, 60)
	sprout.Material = Enum.Material.SmoothPlastic
	sprout.CanCollide = false
	sprout.CanQuery = false
	sprout.Massless = true
	sprout.CFrame = bulb.CFrame * CFrame.new(0, 2.0, 0)
	sprout.Parent = model

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = bulb
	weld.Part1 = sprout
	weld.Parent = bulb

	-- Stink trail particles
	local trailEmitter = Instance.new("ParticleEmitter")
	trailEmitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	trailEmitter.Color = ColorSequence.new(Color3.fromRGB(160, 220, 90), Color3.fromRGB(110, 170, 60))
	trailEmitter.Size = NumberSequence.new(1.4, 3.6)
	trailEmitter.Transparency = NumberSequence.new(0.35, 1)
	trailEmitter.Lifetime = NumberRange.new(0.5, 0.9)
	trailEmitter.Rate = 30
	trailEmitter.Speed = NumberRange.new(1, 3.5)
	trailEmitter.SpreadAngle = Vector2.new(20, 20)
	trailEmitter.Parent = bulb

	model.PrimaryPart = bulb
	return model, bulb
end

-- ===== Spawn One Falling Onion =====
local function spawnFallingOnion(spawnPos, casterChar)
	local onionModel, bulb = createOnionModel()
	bulb.CFrame = CFrame.new(spawnPos) * CFrame.Angles(math.random() * math.pi, math.random() * math.pi, 0)
	onionModel.Parent = workspace

	local currentPos = spawnPos
	local hasImpacted = false

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { casterChar, onionModel }

	task.spawn(function()
		local startTime = tick()
		while not hasImpacted and (tick() - startTime < 3.5) do
			local dt = task.wait(0.03)
			local stepDist = FALL_SPEED * dt
			local nextPos = currentPos - Vector3.new(0, stepDist, 0)

			if KiwiGuard.block(currentPos, nextPos, 0.8, casterChar) then
				hasImpacted = true
				onionImpact(currentPos, false)
				onionModel:Destroy()
				return
			end
			local hit = workspace:Raycast(currentPos, nextPos - currentPos, rayParams)
			if hit then
				hasImpacted = true
				local hitPos = hit.Position

				-- Check if hit a player or dummy (direct hit = main damage part!)
				local hitModel = hit.Instance:FindFirstAncestorOfClass("Model")
				local hitHum = hitModel and hitModel:FindFirstChildOfClass("Humanoid")
				local isDirectHit = false

				if hitHum and hitHum.Health > 0 and hitModel ~= casterChar then
					isDirectHit = true
					hitHum:TakeDamage(DIRECT_HIT_DAMAGE)
				end

				onionImpact(hitPos, isDirectHit)
				dropStinkPuff(hitPos, casterChar)
				onionModel:Destroy()
				return
			else
				currentPos = nextPos
				bulb.CFrame = CFrame.new(currentPos) * CFrame.Angles(tick() * 5, tick() * 3, 0)
			end
		end

		if not hasImpacted and onionModel.Parent then
			onionImpact(currentPos, false)
			dropStinkPuff(currentPos, casterChar)
			onionModel:Destroy()
		end
	end)
end

-- ===== Overhead Storm Cloud Visual =====
local function createStormCloud(centerPos)
	local cloudFolder = Instance.new("Folder")
	cloudFolder.Name = "OnionStormCloud"
	cloudFolder.Parent = workspace

	local cloudCenter = centerPos + Vector3.new(0, CLOUD_HEIGHT, 0)

	-- Overlapping cloudy puffs forming the stinky storm cloud
	local puffOffsets = {
		Vector3.new(0, 0, 0),
		Vector3.new(7, 1, 4),
		Vector3.new(-7, -0.5, 5),
		Vector3.new(5, 0.5, -6),
		Vector3.new(-6, 1, -5),
		Vector3.new(11, -0.5, -1),
		Vector3.new(-10, 0, 2),
		Vector3.new(2, -1, 9),
		Vector3.new(-2, 0.5, -10),
	}

	local cloudParts = {}
	for _, offset in ipairs(puffOffsets) do
		local puff = Instance.new("Part")
		puff.Shape = Enum.PartType.Ball
		puff.Size = Vector3.new(math.random(11, 15), math.random(6, 9), math.random(11, 15))
		puff.Color = math.random() > 0.5 and Color3.fromRGB(115, 160, 80) or Color3.fromRGB(85, 125, 60)
		puff.Material = Enum.Material.SmoothPlastic
		puff.Transparency = 0.35
		puff.Anchored = true
		puff.CanCollide = false
		puff.CanQuery = false
		puff.Position = cloudCenter + offset
		puff.Parent = cloudFolder
		table.insert(cloudParts, puff)
	end

	-- Rain / mist emitter drifting downwards from the cloud
	local rainPart = Instance.new("Part")
	rainPart.Size = Vector3.new(CLOUD_RADIUS * 1.8, 1, CLOUD_RADIUS * 1.8)
	rainPart.Transparency = 1
	rainPart.Anchored = true
	rainPart.CanCollide = false
	rainPart.CanQuery = false
	rainPart.Position = cloudCenter - Vector3.new(0, 2, 0)
	rainPart.Parent = cloudFolder

	local rainEmitter = Instance.new("ParticleEmitter")
	rainEmitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	rainEmitter.Color = ColorSequence.new(Color3.fromRGB(160, 215, 95), Color3.fromRGB(120, 175, 65))
	rainEmitter.Size = NumberSequence.new(1.2, 3.5)
	rainEmitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(0.7, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	rainEmitter.Lifetime = NumberRange.new(1.8, 2.5)
	rainEmitter.Rate = 35
	rainEmitter.Speed = NumberRange.new(8, 16)
	rainEmitter.SpreadAngle = Vector2.new(15, 15)
	rainEmitter.Acceleration = Vector3.new(0, -12, 0)
	rainEmitter.Parent = rainPart

	return cloudFolder, cloudParts, rainEmitter
end

-- ===== Ground Zen Ring & Onion Shield Visuals (NO TEXT BILLBOARDS) =====
local function createMeditationAura(root, char)
	local auraFolder = Instance.new("Folder")
	auraFolder.Name = "MeditationAura"
	auraFolder.Parent = char

	local groundY = root.Position.Y - 2.8

	-- Glowing green Zen circle at base
	local zenRing = Instance.new("Part")
	zenRing.Shape = Enum.PartType.Cylinder
	zenRing.Size = Vector3.new(0.3, 10, 10)
	zenRing.Color = Color3.fromRGB(160, 235, 105)
	zenRing.Material = Enum.Material.Neon
	zenRing.Transparency = 0.4
	zenRing.Anchored = true
	zenRing.CanCollide = false
	zenRing.CanQuery = false
	zenRing.CFrame = CFrame.new(root.Position.X, groundY, root.Position.Z) * CFrame.Angles(0, 0, math.pi / 2)
	zenRing.Parent = auraFolder

	-- Orbiting onion runes around the zen ring
	local runes = {}
	local RUNE_COUNT = 8
	for i = 1, RUNE_COUNT do
		local angle = (i / RUNE_COUNT) * math.pi * 2
		local rune = Instance.new("Part")
		rune.Shape = Enum.PartType.Ball
		rune.Size = Vector3.new(0.7, 0.7, 0.7)
		rune.Color = Color3.fromRGB(240, 255, 215)
		rune.Material = Enum.Material.Neon
		rune.Anchored = true
		rune.CanCollide = false
		rune.CanQuery = false
		rune.Position = Vector3.new(
			root.Position.X + math.cos(angle) * 4.6,
			groundY + 0.3,
			root.Position.Z + math.sin(angle) * 4.6
		)
		rune.Parent = auraFolder
		table.insert(runes, { part = rune, baseAngle = angle })
	end

	-- Translucent Stasis Shield Bubble around caster
	local shield = Instance.new("Part")
	shield.Shape = Enum.PartType.Ball
	shield.Size = Vector3.new(6.8, 6.8, 6.8)
	shield.Color = Color3.fromRGB(170, 240, 120)
	shield.Material = Enum.Material.ForceField
	shield.Transparency = 0.45
	shield.Anchored = true
	shield.CanCollide = false
	shield.CanQuery = false
	shield.Position = root.Position + Vector3.new(0, 0.5, 0)
	shield.Parent = auraFolder

	-- Swirling sparkles inside shield
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Color = ColorSequence.new(Color3.fromRGB(200, 255, 140))
	sparkles.Size = NumberSequence.new(0.4, 0.9)
	sparkles.Transparency = NumberSequence.new(0.2, 1)
	sparkles.Lifetime = NumberRange.new(1.0, 1.8)
	sparkles.Rate = 18
	sparkles.Speed = NumberRange.new(1, 3)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Parent = shield

	return auraFolder, zenRing, shield, runes, groundY
end

-- ===== Cast Onion Meditation =====
OnionMeditation.OnServerEvent:Connect(function(caster)
	local now = tick()
	if lastUsed[caster] and now - lastUsed[caster] < COOLDOWN - 0.1 then return end
	if activeSessions[caster] then return end

	local char = caster.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end

	lastUsed[caster] = now

	-- Store original state
	local origWS = hum.WalkSpeed
	local origJP = hum.JumpPower
	local origJH = hum.JumpHeight
	local origAR = hum.AutoRotate
	local origCFrame = root.CFrame
	local centerPos = root.Position

	-- 1. Apply Stasis & Total Movement / Knockup Immunity
	root.Anchored = true
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.JumpHeight = 0
	hum.AutoRotate = false

	char:SetAttribute("InMeditation", true)
	char:SetAttribute("DamageReduction", DAMAGE_REDUCTION)

	-- Levitate slightly up into zen hover pose
	local hoverTarget = origCFrame + Vector3.new(0, 1.2, 0)
	TweenService:Create(root, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		CFrame = hoverTarget
	}):Play()

	-- 2. Visuals: Zen Ring, Shield, Runes & Overhead Storm Cloud (NO SOUNDS / NO TEXT)
	local auraFolder, zenRing, shield, runes, groundY = createMeditationAura(root, char)
	local cloudFolder, cloudParts, rainEmitter = createStormCloud(centerPos)

	-- 3. Damage Reduction: 60% mitigation hook
	local lastHealth = hum.Health
	local healthConn = hum.HealthChanged:Connect(function(newHealth)
		if newHealth < lastHealth then
			local dmg = lastHealth - newHealth
			local refunded = dmg * DAMAGE_REDUCTION
			local targetHP = math.clamp(newHealth + refunded, 1, hum.MaxHealth)
			lastHealth = targetHP
			hum.Health = targetHP

			-- Shield visual pulse on hit (clean visual response, no text)
			if shield and shield.Parent then
				TweenService:Create(shield, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Transparency = 0.15,
					Color = Color3.fromRGB(205, 255, 140)
				}):Play()
				task.delay(0.12, function()
					if shield and shield.Parent then
						TweenService:Create(shield, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
							Transparency = 0.45,
							Color = Color3.fromRGB(170, 240, 120)
						}):Play()
					end
				end)
			end
		else
			lastHealth = newHealth
		end
	end)

	local session = {
		startTime = tick(),
		cleanedUp = false,
	}
	activeSessions[caster] = session

	-- Cleanup function
	local function cleanup()
		if session.cleanedUp then return end
		session.cleanedUp = true
		activeSessions[caster] = nil

		if healthConn then healthConn:Disconnect() end

		-- Restore character state
		local c = caster.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local r = c and c:FindFirstChild("HumanoidRootPart")

		if c then
			c:SetAttribute("InMeditation", nil)
			c:SetAttribute("DamageReduction", nil)
		end

		if r and h and h.Health > 0 then
			-- Lower back to ground smoothly
			TweenService:Create(r, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = origCFrame
			}):Play()
			task.delay(0.3, function()
				if r.Parent then r.Anchored = false end
			end)
		elseif r then
			r.Anchored = false
		end

		if h and h.Health > 0 then
			h.WalkSpeed = origWS > 0 and origWS or 16
			h.JumpPower = origJP > 0 and origJP or 50
			h.JumpHeight = origJH > 0 and origJH or 7.2
			h.AutoRotate = origAR
		end

		-- Fade out meditation visuals
		if auraFolder and auraFolder.Parent then
			for _, d in ipairs(auraFolder:GetDescendants()) do
				if d:IsA("BasePart") then
					TweenService:Create(d, TweenInfo.new(0.5), { Transparency = 1 }):Play()
				elseif d:IsA("ParticleEmitter") then
					d.Enabled = false
				end
			end
			Debris:AddItem(auraFolder, 0.6)
		end

		-- Fade out storm cloud
		if cloudFolder and cloudFolder.Parent then
			if rainEmitter then rainEmitter.Enabled = false end
			for _, puff in ipairs(cloudParts) do
				if puff.Parent then
					TweenService:Create(puff, TweenInfo.new(0.8), { Transparency = 1 }):Play()
				end
			end
			Debris:AddItem(cloudFolder, 1.0)
		end
	end

	-- Died listener
	local diedConn
	diedConn = hum.Died:Connect(function()
		diedConn:Disconnect()
		cleanup()
	end)

	-- 4. Channel loop: 5 seconds of falling onions & rune rotations
	task.spawn(function()
		local nextDropTime = 0

		while (tick() - session.startTime < MEDITATION_DURATION) and not session.cleanedUp do
			local elapsed = tick() - session.startTime

			-- Verify caster is still alive
			local currentC = caster.Character
			local currentHum = currentC and currentC:FindFirstChildOfClass("Humanoid")
			if not currentC or not currentHum or currentHum.Health <= 0 then
				break
			end

			-- Rotate zen runes
			local runeAngle = elapsed * 1.5
			for _, rData in ipairs(runes) do
				if rData.part.Parent then
					local a = rData.baseAngle + runeAngle
					rData.part.Position = Vector3.new(
						centerPos.X + math.cos(a) * 4.6,
						groundY + 0.3 + math.sin(elapsed * 4 + rData.baseAngle) * 0.15,
						centerPos.Z + math.sin(a) * 4.6
					)
				end
			end

			-- Subtle breathing bob
			if root.Parent then
				root.CFrame = hoverTarget + Vector3.new(0, math.sin(elapsed * 3) * 0.18, 0)
			end

			-- Spawn falling onion at interval
			if tick() >= nextDropTime then
				nextDropTime = tick() + DROP_INTERVAL

				-- Random drop position within CLOUD_RADIUS
				local r = math.sqrt(math.random()) * CLOUD_RADIUS
				local theta = math.random() * math.pi * 2
				local dropSpawn = Vector3.new(
					centerPos.X + r * math.cos(theta),
					centerPos.Y + CLOUD_HEIGHT,
					centerPos.Z + r * math.sin(theta)
				)

				spawnFallingOnion(dropSpawn, char)
			end

			task.wait(0.03)
		end

		cleanup()
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	lastUsed[player] = nil
	if activeSessions[player] then
		activeSessions[player].cleanedUp = true
		activeSessions[player] = nil
	end
end)

print("OnionMeditationHandler loaded!")
