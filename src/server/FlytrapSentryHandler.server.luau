-- FlytrapSentryHandler: throw two seeds that grow into Venus flytraps. They bite enemies that come near.
-- Each bite damages the enemy, HEALS the caster and EXTENDS that sentry's life, so one that keeps eating can live on for a long time.
-- Sentries have 200 HP and can be killed. Casting again replaces the old pair.
-- Here a sentry is only an invisible body with health; the plant is drawn on every player's own screen (tag FlytrapSentry -> TrapClient -> TrapMoves).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Abilities = RS:WaitForChild("Abilities")
local FlytrapSummon = Abilities:WaitForChild("FlytrapSummon")
local TrapFX = Abilities:WaitForChild("TrapFX")

-- ===== Rules =====
local COOLDOWN = 14
local SENTRY_HP = 200
local BITE_RANGE = 9
local BITE_DAMAGE = 14
local BITE_INTERVAL = 1.2 -- seconds between a sentry's bites
local BITE_DELAY = 0.17 -- the neck needs that long to get there
local HEAL_PER_BITE = 8
local BASE_LIFESPAN = 12 -- seconds a sentry lives if it never bites
local LIFE_PER_BITE = 4
local MAX_LIFESPAN = 60
local SUMMON_OFFSET, SUMMON_AHEAD = 7, 5
local FLIGHT, SPROUT = 0.42, 0.5 -- the seed flies, then the plant shoots up

local pairsOf = {} -- [player] = { sentry, ... }
local all = {} -- [sentry] = true
local lastUsed = {}

local function box(model, name, size, at)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, size, CFrame.new(at)
	p.Transparency, p.Anchored, p.CanCollide, p.CastShadow = 1, true, false, false
	p.Parent = model
	return p
end

-- o: owner (Player), from (where the seed is thrown), at (the ground), shadow (grown by a shadow clone), range, damage, heal, span, char (who is never bitten)
local function plant(o)
	local now = workspace:GetServerTimeNow()
	local span = (o.span or BASE_LIFESPAN) * Up.sp(o.owner, "flytrap_sentry")
	local model = Instance.new("Model")
	model.Name = "FlytrapSentry"
	model:SetAttribute("Owner", o.owner.UserId)
	model:SetAttribute("Foot", o.at)
	model:SetAttribute("From", o.from)
	model:SetAttribute("Lands", now + FLIGHT)
	model:SetAttribute("Span", span)
	model:SetAttribute("DiesAt", now + FLIGHT + span)
	model:SetAttribute("Bites", 0)
	model:SetAttribute("Heal", o.heal or HEAL_PER_BITE)
	if o.shadow then model:SetAttribute("Shadow", true) model:SetAttribute("IsShadowClone", true) end
	box(model, "Base", Vector3.new(3, 2, 3), o.at + Vector3.new(0, 1, 0))
	box(model, "Stem", Vector3.new(1.4, 4, 1.4), o.at + Vector3.new(0, 4, 0))
	local head = box(model, "HumanoidRootPart", Vector3.new(3.4, 3.4, 3.4), o.at + Vector3.new(0, 6, 0))
	model.PrimaryPart = head
	local hum
	if o.shadow then -- nothing can hit it
		for _, p in ipairs(model:GetChildren()) do p.CanQuery, p.CanTouch = false, false end
	else
		hum = Instance.new("Humanoid")
		hum.MaxHealth, hum.Health = SENTRY_HP, SENTRY_HP
		hum.DisplayDistanceType, hum.NameDisplayDistance = Enum.HumanoidDisplayDistanceType.Viewer, 0
		hum.HealthDisplayType, hum.HealthDisplayDistance = Enum.HumanoidHealthDisplayType.AlwaysOff, 0
		hum.RequiresNeck, hum.BreakJointsOnDeath = false, false
		hum.Parent = model
	end
	local N = { model = model, head = head, hum = hum, o = o, nextBite = now + FLIGHT + SPROUT }
	model.Parent = workspace
	CollectionService:AddTag(model, "FlytrapSentry")
	all[N] = true
	return N
end
local function remove(N, how) -- "wilt" or "dead": the plant's end is played on the screens before the body goes
	if not all[N] then return end
	all[N] = nil
	if N.model.Parent then
		N.model:SetAttribute("Gone", how)
		N.head.Name = "Stump" -- nobody aims at it any more
		Debris:AddItem(N.model, 1.2)
	end
end

local function bite(N, now)
	local o = N.o
	local char = o.char or o.owner.Character
	local best, near = nil, o.range or BITE_RANGE
	for _, e in ipairs(CombatTargets.getAll(char, false)) do
		if e.model.Name ~= "FlytrapSentry" and not e.root:FindFirstChild("SwallowWeld") then
			local d = (e.root.Position - N.head.Position).Magnitude
			if d <= near then best, near = e, d end
		end
	end
	if not best then return end
	N.nextBite = now + BITE_INTERVAL
	TrapFX:FireAllClients("nip", N.model, best.model, char)
	task.delay(BITE_DELAY, function()
		if not all[N] or not best.model.Parent or best.hum.Health <= 0 then return end
		best.model:SetAttribute("LastHitByUserId", o.owner.UserId)
		best.model:SetAttribute("LastHitAt", tick())
		best.hum:TakeDamage((o.damage or BITE_DAMAGE) * Up.dmg(o.owner, "flytrap_sentry"))
		N.model:SetAttribute("Bites", N.model:GetAttribute("Bites") + 1)
		if best.model.Name == "KiwiBall" then return end -- it bats the ball away, but there is nothing to eat
		if not o.shadow then
			local t = workspace:GetServerTimeNow()
			N.model:SetAttribute("DiesAt", math.min(t + MAX_LIFESPAN, N.model:GetAttribute("DiesAt") + LIFE_PER_BITE))
		end
		task.wait(0.4) -- the good of it travels to the caster
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then hum.Health = math.min(hum.MaxHealth, hum.Health + (o.heal or HEAL_PER_BITE)) end
	end)
end
RunService.Heartbeat:Connect(function()
	local now = workspace:GetServerTimeNow()
	for N in pairs(all) do
		if not N.model.Parent then
			all[N] = nil
		elseif N.hum and N.hum.Health <= 0 then
			remove(N, "dead")
		elseif now >= N.model:GetAttribute("DiesAt") or not N.o.owner.Parent then
			remove(N, "wilt")
		elseif now >= N.nextBite then
			N.nextBite = now + 0.1
			bite(N, now)
		end
	end
end)

local function clear(player)
	for _, N in ipairs(pairsOf[player] or {}) do remove(N, "wilt") end
	pairsOf[player] = nil
end

FlytrapSummon.OnServerEvent:Connect(function(caster)
	local now = tick()
	if lastUsed[caster] and now - lastUsed[caster] < COOLDOWN * Up.cd(caster, "flytrap_sentry") - 0.1 then return end
	local char = caster.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end
	lastUsed[caster] = now
	clear(caster)
	pairsOf[caster] = {}
	TrapFX:FireAllClients("sow", char)

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local skip = CombatTargets.getModels()
	skip[#skip + 1] = char
	rp.FilterDescendantsInstances = skip
	local fwd = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	fwd = fwd.Magnitude > 0.05 and fwd.Unit or Vector3.new(0, 0, -1)
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	for side = -1, 1, 2 do
		local spot = root.Position + fwd * SUMMON_AHEAD + right * (side * SUMMON_OFFSET)
		local hit = workspace:Raycast(spot + Vector3.new(0, 6, 0), Vector3.new(0, -30, 0), rp)
		local at = Vector3.new(spot.X, hit and hit.Position.Y or root.Position.Y - 3, spot.Z)
		table.insert(pairsOf[caster], plant({ owner = caster, from = root.Position + right * side * 1.4 + Vector3.new(0, 1, 0), at = at }))
	end
end)

Players.PlayerRemoving:Connect(function(p)
	clear(p)
	lastUsed[p] = nil
end)

_G.TrapAPI = _G.TrapAPI or {}
_G.TrapAPI.plant = plant -- the pomegranate's shadow clone grows one too (PomegranateCloneMimic)
print("FlytrapSentryHandler loaded!")
