-- OnionBreathHandler: the rules of Onion Breath. Eat an onion and reek for a few seconds, leaving a trail of stink clouds behind you. Enemies
-- standing in the stink take damage over time, are slowed, and see everything blurred (OnionStink, drawn by OnionClient). Each cloud lingers
-- 5s after it drops, so the trail outlives the breath. The look is in OnionMoves and is announced through OnionFX.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Abilities = RS:WaitForChild("Abilities")
local OnionBreath = Abilities:WaitForChild("OnionBreath")
local OnionStink = Abilities:WaitForChild("OnionStink")
local OnionFX = Abilities:WaitForChild("OnionFX")

local COOLDOWN        = 12
local BREATH_DURATION = 6      -- how long you keep breathing out stink
local PUFF_LIFETIME   = 5      -- each cloud lingers this long after dropping
local DROP_INTERVAL   = 0.4    -- how often we consider dropping a cloud
local MIN_SPACING     = 4      -- min gap between clouds while moving
local MAX_DROP_GAP    = 1.4    -- refresh the cloud even if standing still
local PUFF_RADIUS     = 6.5    -- horizontal reach of a cloud
local PUFF_VERT       = 8      -- vertical tolerance
local TICK_INTERVAL   = 0.5    -- damage/effect cadence
local DAMAGE_PER_TICK = 3      -- => 6 dps
local STINK_WALKSPEED = 9      -- slow applied while in the stink
local SLOW_LINGER     = 0.7    -- slow hangs on briefly after leaving
local STINK_TTL       = TICK_INTERVAL + 0.5   -- how long the eyes stay blurred per ping

local lastUsed = {}
local puffs = {}     -- { { center, spawnTime, casterChar, userId }, ... }
local slowed = {}    -- [humanoid] = { orig, expire }
local tickAcc = 0

local function horizontalDist(a, b)
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function refreshSlow(hum)
	local rec = slowed[hum]
	if not rec then
		rec = { orig = (hum.WalkSpeed > STINK_WALKSPEED) and hum.WalkSpeed or 16 }
		slowed[hum] = rec
	end
	rec.expire = tick() + SLOW_LINGER
	if hum.WalkSpeed > STINK_WALKSPEED then hum.WalkSpeed = STINK_WALKSPEED end
end

local function dropPuff(center, caster, casterChar)
	table.insert(puffs, { center = center, spawnTime = tick(), casterChar = casterChar, userId = caster.UserId, damage = DAMAGE_PER_TICK * Up.dmg(caster, "onion_breath") })
	OnionFX:FireAllClients("cloud", center, PUFF_RADIUS, PUFF_LIFETIME)
end

RunService.Heartbeat:Connect(function(dt)
	local now = tick()
	for i = #puffs, 1, -1 do
		if now - puffs[i].spawnTime > PUFF_LIFETIME then table.remove(puffs, i) end
	end
	for hum, rec in pairs(slowed) do
		if now > rec.expire then
			if hum.Parent and hum.WalkSpeed <= STINK_WALKSPEED then hum.WalkSpeed = rec.orig end
			slowed[hum] = nil
		end
	end
	if #puffs == 0 then return end

	tickAcc += dt
	if tickAcc < TICK_INTERVAL then return end
	tickAcc -= TICK_INTERVAL

	local choking = {}
	for _, model in ipairs(CombatTargets.getModels()) do
		if not model:IsA("Model") then continue end
		local root, hum = model:FindFirstChild("HumanoidRootPart"), model:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 then continue end
		for _, p in ipairs(puffs) do -- inside any enemy stink cloud? (immune to your own breath)
			if p.casterChar ~= model and math.abs(root.Position.Y - p.center.Y) <= PUFF_VERT and horizontalDist(root.Position, p.center) <= PUFF_RADIUS then
				model:SetAttribute("LastHitByUserId", p.userId)
				model:SetAttribute("LastHitAt", now)
				hum:TakeDamage(p.damage)
				refreshSlow(hum)
				choking[#choking + 1] = model
				local plr = Players:GetPlayerFromCharacter(model)
				if plr then OnionStink:FireClient(plr, STINK_TTL) end
				break
			end
		end
	end
	if #choking > 0 then OnionFX:FireAllClients("choke", choking) end
end)

OnionBreath.OnServerEvent:Connect(function(caster)
	local now = tick()
	if lastUsed[caster] and now - lastUsed[caster] < COOLDOWN * Up.cd(caster, "onion_breath") - 0.1 then return end
	local char = caster.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or not char:FindFirstChild("HumanoidRootPart") then return end

	lastUsed[caster] = now
	local long = BREATH_DURATION * Up.sp(caster, "onion_breath")
	OnionFX:FireAllClients("breath", char, long)

	local lastPos, lastDrop = nil, 0
	local function groundedPos()
		local c = caster.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if not r then return nil end
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { c }
		local hit = workspace:Raycast(r.Position + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), rp)
		return Vector3.new(r.Position.X, hit and hit.Position.Y or (r.Position.Y - 2.5), r.Position.Z)
	end
	local function drop(pos)
		dropPuff(pos, caster, char)
		lastPos, lastDrop = pos, tick()
	end

	local first = groundedPos() -- always one right away, so standing still still reeks
	if first then drop(first) end
	while tick() - now < long do
		task.wait(DROP_INTERVAL)
		local c = caster.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 then break end
		local pos = groundedPos()
		if pos and (not lastPos or horizontalDist(pos, lastPos) >= MIN_SPACING or tick() - lastDrop >= MAX_DROP_GAP) then drop(pos) end
	end
end)

Players.PlayerRemoving:Connect(function(player) lastUsed[player] = nil end)
