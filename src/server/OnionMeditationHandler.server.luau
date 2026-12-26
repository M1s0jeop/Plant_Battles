-- OnionMeditationHandler: the rules of Onion Meditation, a channel of 5 seconds. The caster is anchored, cannot be moved or knocked up and
-- takes 60% less damage, while a storm cloud showers the area with stinky onions: heavy damage on a direct hit, and each leaves a stink cloud
-- that hurts, slows and blurs the eyes (OnionStink, drawn by OnionClient). The look is in OnionMoves and is announced through OnionFX.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local TweenService = game:GetService("TweenService")
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Abilities = RS:WaitForChild("Abilities")
local OnionMeditation = Abilities:WaitForChild("OnionMeditation")
local OnionStink = Abilities:WaitForChild("OnionStink")
local OnionFX = Abilities:WaitForChild("OnionFX")

local COOLDOWN             = 18     -- ability cooldown in seconds
local MEDITATION_DURATION  = 5.0    -- 5 seconds in stasis
local DAMAGE_REDUCTION     = 0.60   -- 60% damage reduction
local DIRECT_HIT_DAMAGE    = 32     -- main damage part if an onion hits somebody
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
local puffs = {}     -- { { center, spawnTime, casterChar, userId }, ... }
local slowed = {}    -- [hum] = { orig = speed, expire = tick() }
local tickAcc = 0
local onionId = 0

local function horizontalDist(a, b)
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end
local function mark(model, userId) -- whose hit it was
	model:SetAttribute("LastHitByUserId", userId)
	model:SetAttribute("LastHitAt", tick())
end

local function applyStinkSlow(hum)
	local rec = slowed[hum]
	if not rec then
		rec = { orig = (hum.WalkSpeed > STINK_WALKSPEED) and hum.WalkSpeed or 16 }
		slowed[hum] = rec
	end
	rec.expire = tick() + SLOW_LINGER
	if hum.WalkSpeed > STINK_WALKSPEED then hum.WalkSpeed = STINK_WALKSPEED end
end

local function dropStinkPuff(center, casterChar, userId)
	table.insert(puffs, { center = center, spawnTime = tick(), casterChar = casterChar, userId = userId, damage = STINK_DAMAGE_TICK * Up.dmg(casterChar, "onion_meditation") })
	OnionFX:FireAllClients("cloud", center, STINK_PUFF_RADIUS, STINK_PUFF_LIFETIME)
end

RunService.Heartbeat:Connect(function(dt)
	local now = tick()
	for i = #puffs, 1, -1 do
		if now - puffs[i].spawnTime > STINK_PUFF_LIFETIME then table.remove(puffs, i) end
	end
	for hum, rec in pairs(slowed) do
		if now > rec.expire then
			if hum.Parent and hum.WalkSpeed <= STINK_WALKSPEED then hum.WalkSpeed = rec.orig end
			slowed[hum] = nil
		end
	end
	if #puffs == 0 then return end

	tickAcc += dt
	if tickAcc < STINK_TICK_INTERVAL then return end
	tickAcc -= STINK_TICK_INTERVAL

	local choking = {}
	for _, model in ipairs(CombatTargets.getModels()) do
		if not model:IsA("Model") then continue end
		local root, hum = model:FindFirstChild("HumanoidRootPart"), model:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 then continue end
		for _, p in ipairs(puffs) do
			if p.casterChar ~= model and math.abs(root.Position.Y - p.center.Y) <= 7 and horizontalDist(root.Position, p.center) <= STINK_PUFF_RADIUS then
				mark(model, p.userId)
				hum:TakeDamage(p.damage)
				applyStinkSlow(hum)
				choking[#choking + 1] = model
				local plr = Players:GetPlayerFromCharacter(model)
				if plr then OnionStink:FireClient(plr, STINK_TICK_INTERVAL + 0.6) end
				break
			end
		end
	end
	if #choking > 0 then OnionFX:FireAllClients("choke", choking) end
end)

local function spawnFallingOnion(from, casterChar, userId)
	onionId += 1
	local id = onionId
	OnionFX:FireAllClients("drop", id, from, FALL_SPEED)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { casterChar }

	task.spawn(function()
		local pos = from
		local start = tick()
		while tick() - start < 3.5 do
			local dt = task.wait(0.03)
			local nextPos = pos - Vector3.new(0, FALL_SPEED * dt, 0)
			if KiwiGuard.block(pos, nextPos, 0.8, casterChar) then
				OnionFX:FireAllClients("splat", id, pos, false)
				return
			end
			local hit = workspace:Raycast(pos, nextPos - pos, params)
			if hit then
				local model = hit.Instance:FindFirstAncestorOfClass("Model")
				local hum = model and model:FindFirstChildOfClass("Humanoid")
				local direct = hum ~= nil and hum.Health > 0 and model ~= casterChar
				if direct then
					mark(model, userId)
					hum:TakeDamage(DIRECT_HIT_DAMAGE * Up.dmg(casterChar, "onion_meditation"))
				end
				OnionFX:FireAllClients("splat", id, hit.Position, direct, direct and model or nil)
				dropStinkPuff(hit.Position, casterChar, userId)
				return
			end
			pos = nextPos
		end
		OnionFX:FireAllClients("splat", id, pos, false)
		dropStinkPuff(pos, casterChar, userId)
	end)
end

OnionMeditation.OnServerEvent:Connect(function(caster)
	local now = tick()
	if lastUsed[caster] and now - lastUsed[caster] < COOLDOWN * Up.cd(caster, "onion_meditation") - 0.1 then return end
	if activeSessions[caster] then return end

	local char = caster.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end

	lastUsed[caster] = now
	local origWS, origJP, origJH, origAR = hum.WalkSpeed, hum.JumpPower, hum.JumpHeight, hum.AutoRotate
	local origCFrame, centerPos = root.CFrame, root.Position

	-- stasis: nothing moves the caster
	root.Anchored = true
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.JumpHeight = 0
	hum.AutoRotate = false
	char:SetAttribute("InMeditation", true)
	local saved = 1 - (1 - DAMAGE_REDUCTION) * Up.less(caster, "onion_meditation", 3)
	char:SetAttribute("DamageReduction", saved)

	local hoverTarget = origCFrame + Vector3.new(0, 1.2, 0)
	TweenService:Create(root, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = hoverTarget }):Play()
	OnionFX:FireAllClients("storm", char, centerPos, MEDITATION_DURATION, CLOUD_RADIUS, CLOUD_HEIGHT, false, true)

	-- 60% of every hit is given back
	local lastHealth = hum.Health
	local healthConn = hum.HealthChanged:Connect(function(newHealth)
		if newHealth < lastHealth then
			local targetHP = math.clamp(newHealth + (lastHealth - newHealth) * saved, 1, hum.MaxHealth)
			lastHealth = targetHP
			hum.Health = targetHP
			OnionFX:FireAllClients("stormHit", char)
		else
			lastHealth = newHealth
		end
	end)

	local session = { startTime = tick(), cleanedUp = false }
	activeSessions[caster] = session

	local function cleanup()
		if session.cleanedUp then return end
		session.cleanedUp = true
		activeSessions[caster] = nil
		healthConn:Disconnect()
		OnionFX:FireAllClients("stormEnd", char)

		local c = caster.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if c then
			c:SetAttribute("InMeditation", nil)
			c:SetAttribute("DamageReduction", nil)
		end
		if r and h and h.Health > 0 then
			TweenService:Create(r, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = origCFrame }):Play()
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
	end

	local diedConn
	diedConn = hum.Died:Connect(function()
		diedConn:Disconnect()
		cleanup()
	end)

	task.spawn(function()
		local nextDropTime = 0
		while tick() - session.startTime < MEDITATION_DURATION and not session.cleanedUp do
			local elapsed = tick() - session.startTime
			local c = caster.Character
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 then break end

			if root.Parent then root.CFrame = hoverTarget + Vector3.new(0, math.sin(elapsed * 3) * 0.18, 0) end

			if tick() >= nextDropTime then
				nextDropTime = tick() + DROP_INTERVAL
				local r = math.sqrt(math.random()) * CLOUD_RADIUS
				local a = math.random() * math.pi * 2
				spawnFallingOnion(centerPos + Vector3.new(r * math.cos(a), CLOUD_HEIGHT, r * math.sin(a)), char, caster.UserId)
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
