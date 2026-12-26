-- AcidPuddleHandler: Digestive Dissolve. Spit a ball of digestive acid; where it lands the ground turns into the inside of a giant flytrap.
-- Enemies standing in the pool take rapid damage, are slowed, and have their armor broken: bonus shred against Walnut Walls, and part of the
-- damage goes through ForceFields. At the end (or earlier, with the key again) the trap SNAPS shut: the longer they were dissolved, the harder.
-- What it looks like is drawn on every player's own screen (TrapFX -> TrapClient -> TrapMoves).
local RS = game:GetService("ReplicatedStorage")
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Abilities = RS:WaitForChild("Abilities")
local AcidSpit = Abilities:WaitForChild("AcidSpit")
local TrapFX = Abilities:WaitForChild("TrapFX")

-- ===== Rules =====
local COOLDOWN = 9
local PUDDLE_RADIUS = 11 -- same number in TrapMoves
local DURATION = 7
local TICK_INTERVAL = 0.35 -- rapid damage
local TICK_DAMAGE = 7 -- per tick (~20 a second)
local SHIELD_SHRED = 16 -- per tick against Walnut nuts (armor break)
local PIERCE_FRAC = 0.4 -- this fraction of each tick goes through ForceFields
local SLOW_MULT = 0.5
local MAX_RANGE = 70
local FLY_SPEED, FLY_MIN, FLY_MAX = 95, 0.32, 0.7 -- the ball of acid in the air
local SNAP_WARN = 0.55 -- the teeth rise that long before it closes
local SNAP_DAMAGE, SNAP_MORE, SNAP_FULL = 25, 15, 4 -- 25, and up to 15 more after 4 seconds in the acid
local SNAP_EARLIEST = 1 -- the key closes it at the earliest that long after it landed

local lastUsed, open = {}, {} -- [player] = the pool that can still be closed
local count = 0

-- o: char (never hurt), owner (Player), thrower (model that spits), center, shadow, slow, armor (shred and pierce), snap (factor for the last bite)
local function pour(o)
	count += 1
	local center, id = o.center, count
	local power, long = Up.dmg(o.owner, "acid_puddle"), DURATION * Up.sp(o.owner, "acid_puddle")
	local flight = math.clamp((center - o.from).Magnitude / FLY_SPEED, FLY_MIN, FLY_MAX)
	TrapFX:FireAllClients("spew", o.thrower, center, flight, id, { shadow = o.shadow, owner = o.char })
	local P = { id = id, landed = tick() + flight }
	local affected = {} -- [humanoid] = { was, now, time }
	local acc = 0

	local function free(hum, a)
		if a.set and hum.Parent and math.abs(hum.WalkSpeed - a.set) < 0.05 then hum.WalkSpeed = a.was end -- unless somebody else changed it meanwhile
		a.set = nil
	end
	local function stamp(model)
		model:SetAttribute("LastHitByUserId", o.owner.UserId)
		model:SetAttribute("LastHitAt", tick())
	end
	local function within()
		local list = {}
		for _, model in ipairs(CombatTargets.getModelsWithWalls()) do
			if model ~= o.char and model ~= o.thrower and model:GetAttribute("Owner") ~= o.owner.UserId then -- not even your own sentries
				local hum, root = model:FindFirstChildOfClass("Humanoid"), model:FindFirstChild("HumanoidRootPart")
				if hum and root and hum.Health > 0 and not root:FindFirstChild("SwallowWeld") then
					local d = root.Position - center
					if d.X * d.X + d.Z * d.Z <= PUDDLE_RADIUS * PUDDLE_RADIUS and math.abs(d.Y) <= 6 then list[#list + 1] = { model = model, hum = hum, root = root } end
				end
			end
		end
		return list
	end
	function P.arm() -- the teeth rise
		if P.snapAt then return end
		P.snapAt = tick() + SNAP_WARN
		TrapFX:FireAllClients("snap", id, SNAP_WARN)
	end
	local mouth, tall, was = o.from + Vector3.new(0, 1.5, 0), 4 + (center - o.from).Magnitude * 0.13, nil -- the arc as TrapMoves.spew draws it
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local now = tick()
		if now < P.landed then
			local k = math.clamp((now - P.landed + flight - 0.1) / math.max(0.15, flight - 0.1), 0, 1)
			local at = mouth:Lerp(center, k) + Vector3.new(0, math.sin(k * math.pi) * tall, 0)
			if KiwiGuard.block(was or at, at, 0.8, o.owner) then
				conn:Disconnect()
				if open[o.owner] == P then open[o.owner] = nil end
				TrapFX:FireAllClients("fizzle", id, at)
			end
			was = at
			return
		end
		if now >= P.landed + long - SNAP_WARN then P.arm() end
		local inside = within()
		if P.snapAt and now >= P.snapAt then
			conn:Disconnect()
			for hum, a in pairs(affected) do free(hum, a) end
			if open[o.owner] == P then open[o.owner] = nil end
			for _, e in ipairs(inside) do
				local a = affected[e.hum]
				stamp(e.model)
				e.hum:TakeDamage((SNAP_DAMAGE + SNAP_MORE * math.min(1, (a and a.time or 0) / SNAP_FULL)) * (o.snap or 1) * power)
				local d = (center - e.root.Position) * Vector3.new(1, 0, 1)
				local api = _G.CombatCoreAPI
				if api and api.launch and e.hum.Health > 0 and d.Magnitude > 2 then api.launch(e, d.Unit, 3, e.root.Position.Y, math.min(22, d.Magnitude * 2.1)) end -- the lobes sweep them together
			end
			return
		end
		acc += dt
		local hit = acc >= TICK_INTERVAL
		if hit then acc -= TICK_INTERVAL end
		local here = {}
		for _, e in ipairs(inside) do
			local hum = e.hum
			here[hum] = true
			local a = affected[hum]
			if not a then a = { time = 0 } affected[hum] = a end
			a.time += dt
			if o.slow and hum.WalkSpeed > 0.1 and (not a.set or hum.WalkSpeed > a.set + 0.05) then
				a.was = hum.WalkSpeed
				a.set = a.was * SLOW_MULT
				hum.WalkSpeed = a.set
			end
			if hit then
				stamp(e.model)
				if o.armor and e.model.Name:find("Walnut") then
					hum:TakeDamage(SHIELD_SHRED * power)
				elseif o.armor then
					local pierce = TICK_DAMAGE * power * PIERCE_FRAC
					hum:TakeDamage(TICK_DAMAGE * power - pierce)
					hum.Health = math.max(0, hum.Health - pierce)
				else
					hum:TakeDamage(TICK_DAMAGE * power)
				end
			end
		end
		for hum, a in pairs(affected) do if not here[hum] then free(hum, a) end end
	end)
	return P
end

AcidSpit.OnServerEvent:Connect(function(caster, targetPos)
	local now = tick()
	local P = open[caster]
	if P and P.id then -- the key again: close it now
		if now >= P.landed + SNAP_EARLIEST then P.arm() end
		return
	end
	if lastUsed[caster] and now - lastUsed[caster] < COOLDOWN * Up.cd(caster, "acid_puddle") - 0.1 then return end
	if typeof(targetPos) ~= "Vector3" or targetPos ~= targetPos then return end
	local char = caster.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end

	local off = (targetPos - root.Position) * Vector3.new(1, 0, 1)
	if off.Magnitude > MAX_RANGE then
		local at = root.Position + off.Unit * MAX_RANGE
		targetPos = Vector3.new(at.X, targetPos.Y, at.Z)
	end
	lastUsed[caster] = now
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local skip = CombatTargets.getModels()
	skip[#skip + 1] = char
	rp.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(targetPos + Vector3.new(0, 12, 0), Vector3.new(0, -40, 0), rp)
	local center = Vector3.new(targetPos.X, hit and hit.Position.Y or targetPos.Y, targetPos.Z)
	open[caster] = pour({ char = char, owner = caster, thrower = char, from = root.Position, center = center, slow = true, armor = true })
end)

Players.PlayerRemoving:Connect(function(p) lastUsed[p], open[p] = nil, nil end)
_G.TrapAPI = _G.TrapAPI or {}
_G.TrapAPI.pour = pour -- the pomegranate's shadow clone spits as well (PomegranateCloneMimic)
print("AcidPuddleHandler loaded!")
