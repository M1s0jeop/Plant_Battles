-- FlytrapHandler: Venus Flytrap. Dig, burst out as a big walking flytrap, chew what you caught, then bite your way around for a few seconds.
-- The attribute FlytrapForm on the character says where it is: "dig" -> "chew" (jaws breaking out, enemy in the mouth) -> "form" (free to bite) -> nothing.
-- What it looks like is drawn on every player's own screen (TrapFX -> TrapClient -> TrapMoves).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Abilities = RS:WaitForChild("Abilities")
local FlytrapDig = Abilities:WaitForChild("FlytrapDig")
local FlytrapEmerge = Abilities:WaitForChild("FlytrapEmerge")
local FlytrapSpit = Abilities:WaitForChild("FlytrapSpit")
local FlytrapBite = Abilities:WaitForChild("FlytrapBite")
local TrapFX = Abilities:WaitForChild("TrapFX")

-- ===== Rules =====
local COOLDOWN = 10 -- from the moment you are yourself again (same number in FlytrapClient and the AbilityMenu registry)
local DIG_TIME, DIG_SPEED = 7, 40
local CATCH_RADIUS, CATCH_HEIGHT = 7, 9 -- same radius in TrapMoves (the ring)
local SNAP_DELAY, SNAP_DAMAGE = 0.24, 10 -- the jaws come up, then they close on the one they caught
local BURST_DAMAGE, BURST_THROW = 14, 6 -- everybody else in the ring is hurt and thrown up
local BIG_BITE = 40 -- bosses and whatever is too big or too firmly rooted to be picked up
local WHOLE = 0.3 -- with this much health or less it is swallowed whole
local MUNCHES, MUNCH_EVERY, MUNCH_FAST, MUNCH_DAMAGE = 4, 0.55, 0.3, 8 -- clicking chews faster
local SPIT_DAMAGE, SPIT_SPEED, SPIT_HEIGHT = 14, 46, 5
local CHEW_SPEED = 7
local FORM_TIME, FORM_SPEED, FORM_JUMP = 5, 9, 4
local BONUS_HEALTH = 100 -- on top while you are a plant. It takes the hits first
local BITE_DAMAGE, BITE_EVERY, BITE_DELAY = 30, 0.8, 0.18
local BITE_AHEAD, BITE_WIDE, BITE_HIGH = 5.5, 5.5, 9 -- a circle in front of the plant
local MOUTH = CFrame.new(0, 4.4, -5) * CFrame.Angles(math.rad(90), 0, 0) -- where the caught one hangs, seen from the caster's root

local FLAT = Vector3.new(1, 0, 1)
local states = {} -- [player] = state
local swallowed = {} -- [model] = true: its parts touch nothing

------------------------------------------------------------ who touches whom
pcall(function()
	PhysicsService:RegisterCollisionGroup("Characters")
	PhysicsService:RegisterCollisionGroup("Digging")
	PhysicsService:CollisionGroupSetCollidable("Digging", "Default", true)
	PhysicsService:CollisionGroupSetCollidable("Digging", "Characters", false)
	PhysicsService:CollisionGroupSetCollidable("Digging", "Digging", false)
	PhysicsService:CollisionGroupSetCollidable("Characters", "Default", true)
	PhysicsService:CollisionGroupSetCollidable("Characters", "Characters", true)
end)
pcall(function()
	PhysicsService:RegisterCollisionGroup("Swallowed")
	for _, g in ipairs(PhysicsService:GetRegisteredCollisionGroups()) do PhysicsService:CollisionGroupSetCollidable("Swallowed", g.name, false) end
end)
local function group(model, name)
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.CollisionGroup ~= name then p.CollisionGroup = name end
	end
end
task.spawn(function() -- newcomers join the group of the characters
	while task.wait(1) do
		for _, model in ipairs(CombatTargets.getModels()) do
			local plr = Players:GetPlayerFromCharacter(model)
			local S = plr and states[plr]
			if model:FindFirstChildOfClass("Humanoid") and not swallowed[model] and not (S and S.phase == "dig") then group(model, "Characters") end
		end
	end
end)

------------------------------------------------------------ small things
local function flat(d, other)
	d *= FLAT
	return d.Magnitude > 0.05 and d.Unit or other or Vector3.new(0, 0, -1)
end
local function direction(v, S) -- what a player's screen sends us is only a wish
	return typeof(v) == "Vector3" and v.Magnitude < 1e6 and v == v and flat(v, flat(S.root.CFrame.LookVector)) or flat(S.root.CFrame.LookVector)
end
local function credit(model, player)
	model:SetAttribute("LastHitByUserId", player.UserId)
	model:SetAttribute("LastHitAt", tick())
end
local function hurt(S, e, amount)
	credit(e.model, S.player)
	e.hum:TakeDamage(amount * Up.dmg(S.player, "flytrap"))
end
local function dodges(model) return model:GetAttribute("CombatInvuln") or model:GetAttribute("CombatParryWindow") end
local function around(S, walls) -- everybody but yourself and your own sentries
	local list = {}
	for _, e in ipairs(CombatTargets.getAll(S.char, walls)) do
		if e.model:GetAttribute("Owner") ~= S.player.UserId then list[#list + 1] = e end
	end
	return list
end
local function light(e) -- can it be picked up?
	local m = e.model
	if e.root.Anchored or m:GetAttribute("IsBoss") or m.Name == "FlytrapSentry" or m:GetAttribute("VineRooted") or m:GetAttribute("RubyRooted") or m:GetAttribute("VineCaged") then return false end
	if swallowed[m] or e.root:FindFirstChild("SwallowWeld") or m:GetAttribute("FlytrapForm") == "chew" or m:GetAttribute("FlytrapForm") == "form" then return false end
	local s = m:GetExtentsSize()
	return math.max(s.X, s.Y, s.Z) <= 11
end
local function toss(e, dir, height, speed)
	local api = _G.CombatCoreAPI
	if api and api.launch then api.launch(e, dir, height, e.root.Position.Y, speed) end
end

------------------------------------------------------------ into the mouth and out again
local function grab(S, e)
	local F = { model = e.model, hum = e.hum, root = e.root, speed = e.hum.WalkSpeed, power = e.hum.JumpPower, height = e.hum.JumpHeight, light = {} }
	swallowed[F.model] = true
	for _, p in ipairs(F.model:GetDescendants()) do
		if p:IsA("BasePart") then
			F.light[p] = p.Massless
			p.Massless, p.CollisionGroup = true, "Swallowed"
		end
	end
	F.model:SetAttribute("CombatStunned", true)
	F.hum.WalkSpeed, F.hum.JumpPower, F.hum.JumpHeight = 0, 0, 0
	F.hum.PlatformStand = true
	S.root.RootPriority = 50 -- the caster carries, not the other way round
	local w = Instance.new("Weld")
	w.Name = "SwallowWeld"
	w.Part0, w.Part1, w.C0 = S.root, F.root, MOUTH
	w.Parent = F.root
	F.weld = w
	pcall(function() if S.root:CanSetNetworkOwnership() then S.root:SetNetworkOwner(S.player) end end)
	S.food = F
end
local function letGo(S, F, place)
	if S.food == F then S.food = nil end
	if F.weld then F.weld:Destroy() end
	if S.root.Parent then S.root.RootPriority = 0 end
	local m = F.model
	if not m.Parent or F.hum.Health <= 0 then
		task.delay(5, function() swallowed[m] = nil end) -- the body stays out of everybody's way until it is gone
		return
	end
	swallowed[m] = nil
	for p, was in pairs(F.light) do if p.Parent then p.Massless, p.CollisionGroup = was, "Characters" end end
	if place then F.root.CFrame = place end
	F.root.AssemblyLinearVelocity, F.root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	m:SetAttribute("CombatStunned", nil)
	F.hum.PlatformStand = false
	F.hum.JumpPower, F.hum.JumpHeight = F.power, F.height
	local base = m:GetAttribute("BaseWalkSpeed") or (F.speed > 0 and F.speed) or (Players:GetPlayerFromCharacter(m) and 16) or 0
	F.hum.WalkSpeed = m:GetAttribute("VineThicketSlowed") and base / 2 or base
end
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
local function ahead(S, dir, reach, skip) -- a free place in front of the plant
	ray.FilterDescendantsInstances = { S.char, skip }
	local from = S.root.Position + Vector3.new(0, 1.5, 0)
	local hit = workspace:Raycast(from, dir * (reach + 2), ray)
	local d = hit and math.max(0, (hit.Position - from).Magnitude - 2) or reach
	return CFrame.lookAt(from + dir * d, from + dir * (d - 1))
end
local function spit(S, dir)
	local F = S.food
	if not F then return end
	dir = direction(dir, S)
	letGo(S, F, ahead(S, dir, 6, F.model))
	TrapFX:FireAllClients("spit", S.char, F.model, dir)
	if F.model.Parent and F.hum.Health > 0 then
		hurt(S, F, SPIT_DAMAGE)
		toss(F, dir, SPIT_HEIGHT, SPIT_SPEED)
	end
end
local function eatWhole(S, F) -- what is in the mouth goes down
	credit(F.model, S.player)
	TrapFX:FireAllClients("gulp", S.char, F.model)
	F.kill = os.clock() + 0.3 -- the jaws are shut by then
end

------------------------------------------------------------ the phases
local function toForm(S)
	S.phase = "form"
	S.long = FORM_TIME * Up.sp(S.player, "flytrap")
	S.till = os.clock() + S.long
	S.hum.WalkSpeed = FORM_SPEED
	S.char:SetAttribute("FlytrapUntil", workspace:GetServerTimeNow() + S.long)
	S.char:SetAttribute("FlytrapForm", "form")
end
local function finish(S)
	if not S.phase then return end
	local came = S.phase ~= "dig"
	S.phase = nil
	S.ready = os.clock() + COOLDOWN * Up.cd(S.player, "flytrap")
	if S.food then letGo(S, S.food, S.root.Parent and ahead(S, flat(S.root.CFrame.LookVector), 5, S.food.model) or nil) end
	local char, hum = S.char, S.hum
	if not char.Parent then return end
	if came and hum.Health > 0 and hum.MaxHealth - BONUS_HEALTH >= math.min(S.max, 100) then -- unless something else has set it back already
		char:SetAttribute("HealthResetAt", tick()) -- giving the bonus back is not damage (CombatCoreHandler, CombatGrowthTracker)
		hum.Health = math.min(hum.Health, S.health)
		hum.MaxHealth -= BONUS_HEALTH
	end
	char:SetAttribute("FlytrapForm", nil)
	char:SetAttribute("FlytrapUntil", nil)
	group(char, "Characters")
	hum.JumpPower, hum.JumpHeight = S.power, S.height
	if not (char:GetAttribute("VineRooted") or char:GetAttribute("RubyRooted") or char:GetAttribute("WalnutStunned") or char:GetAttribute("CombatStunned")) then
		hum.WalkSpeed = char:GetAttribute("VineThicketSlowed") and 8 or 16
	end
	TrapFX:FireAllClients("end", char)
end

local function emerge(S)
	S.phase, S.at = "burst", os.clock()
	local char, hum, root = S.char, S.hum, S.root
	char:SetAttribute("FlytrapForm", "chew")
	group(char, "Characters")
	hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = 0, 20, FORM_JUMP
	S.health, S.max = hum.Health, hum.MaxHealth
	hum.MaxHealth += BONUS_HEALTH
	hum.Health += BONUS_HEALTH
	S.lastHealth = hum.Health
	-- the nearest one is caught, the others only get the teeth
	S.others = {}
	local best, near
	for _, e in ipairs(around(S, false)) do
		local d = e.root.Position - root.Position
		local far = (d * FLAT).Magnitude
		if far <= CATCH_RADIUS and math.abs(d.Y) <= CATCH_HEIGHT then
			S.others[#S.others + 1] = e
			if light(e) and not dodges(e.model) and (not near or far < near) then best, near = e, far end
		end
	end
	if not best then
		for _, e in ipairs(S.others) do if not best or (e.root.Position - root.Position).Magnitude < near then best, near = e, (e.root.Position - root.Position).Magnitude end end
	end
	local how
	if best then
		how = (not light(best) or dodges(best.model)) and "bite" or best.hum.Health / best.hum.MaxHealth <= WHOLE and "gulp" or "eat"
		S.best = best
		if how ~= "bite" then grab(S, best) end
	end
	S.how = how
	TrapFX:FireAllClients("burst", char, best and best.model or nil, how)
end
local function snap(S)
	S.phase = "chew"
	S.hum.WalkSpeed = CHEW_SPEED
	for _, e in ipairs(S.others) do
		if e.model ~= (S.best and S.best.model) and e.model.Parent and e.hum.Health > 0 then
			hurt(S, e, BURST_DAMAGE)
			toss(e, flat(e.root.Position - S.root.Position), BURST_THROW, 14)
		end
	end
	local e = S.best
	if S.how == "bite" then
		if e.model.Parent and e.hum.Health > 0 then hurt(S, e, BIG_BITE) end
		TrapFX:FireAllClients("bit", S.char, { e.model })
		toForm(S)
	elseif S.how == "gulp" then
		S.food.kill = os.clock() + 0.3
		credit(e.model, S.player)
	elseif S.how == "eat" then
		hurt(S, e, SNAP_DAMAGE)
		S.munched, S.lastMunch, S.nextMunch = 0, os.clock(), os.clock() + 0.7
	else
		toForm(S)
	end
end
local function chew(S, now)
	local F = S.food
	if not F or not F.model.Parent then S.food = nil toForm(S) return end
	if F.kill then
		if now >= F.kill then
			credit(F.model, S.player)
			F.hum.Health = 0
			letGo(S, F)
			toForm(S)
		end
		return
	end
	if F.hum.Health <= 0 then letGo(S, F) TrapFX:FireAllClients("gulp", S.char, F.model) toForm(S) return end
	if not F.model:GetAttribute("CombatStunned") then F.model:SetAttribute("CombatStunned", true) end
	if S.munched >= MUNCHES then
		if now >= S.lastMunch + 0.42 then spit(S) toForm(S) end
	elseif now >= S.nextMunch then
		S.munched += 1
		S.lastMunch, S.nextMunch = now, now + MUNCH_EVERY
		if F.hum.Health <= MUNCH_DAMAGE then eatWhole(S, F) return end
		TrapFX:FireAllClients("munch", S.char, S.munched)
		task.delay(0.13, function() if S.food == F and F.hum.Health > 0 then hurt(S, F, MUNCH_DAMAGE) end end)
	end
end

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for _, S in pairs(states) do
		if S.phase then
			if not S.char.Parent or not S.root.Parent or S.hum.Health <= 0 then
				finish(S)
			else
				if S.phase ~= "dig" then -- healing counts for the hero underneath as well
					local h = S.hum.Health
					if h > S.lastHealth then S.health = math.min(S.max, S.health + h - S.lastHealth) end
					S.lastHealth = h
					local top = S.phase == "chew" and CHEW_SPEED or S.phase == "form" and FORM_SPEED or 0
					if S.hum.WalkSpeed > top then S.hum.WalkSpeed = top end -- a slow or a stun that ended has made it fast again
				end
				if S.phase == "dig" then
					if now > S.at + DIG_TIME + 0.7 then emerge(S) end
				elseif S.phase == "burst" then
					if now >= S.at + SNAP_DELAY then snap(S) end
				elseif S.phase == "chew" then
					chew(S, now)
				elseif S.phase == "form" then
					local F = S.food
					if F and F.kill and now >= F.kill then
						credit(F.model, S.player)
						F.hum.Health = 0
						letGo(S, F)
					elseif now >= S.till and not F then
						finish(S)
					end
				end
			end
		end
	end
end)

------------------------------------------------------------ what the player wants
FlytrapDig.OnServerEvent:Connect(function(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 or root.Anchored then return end
	local old = states[player]
	if old and (old.phase or old.char == char and os.clock() < (old.ready or 0) - 0.15) then return end
	if char:GetAttribute("CombatStunned") or char:GetAttribute("WalnutStunned") or char:GetAttribute("CombatBlocking") or char:GetAttribute("SunForm") or root:FindFirstChild("SwallowWeld") then return end
	local S = { player = player, char = char, hum = hum, root = root, phase = "dig", at = os.clock(), power = hum.JumpPower, height = hum.JumpHeight > 0 and hum.JumpHeight or 7.2, nextBite = 0 }
	states[player] = S
	char:SetAttribute("FlytrapForm", "dig")
	group(char, "Digging")
	hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = DIG_SPEED, 0, 0
	TrapFX:FireAllClients("dig", char)
end)

FlytrapEmerge.OnServerEvent:Connect(function(player)
	local S = states[player]
	if S and S.phase == "dig" and S.root.Parent and S.hum.Health > 0 then emerge(S) end
end)

FlytrapSpit.OnServerEvent:Connect(function(player, dir) -- the key once more: spit it out, or be yourself again
	local S = states[player]
	if not S then return end
	if S.phase == "chew" and S.food and not S.food.kill and S.munched and S.munched >= 1 then
		spit(S, dir)
		toForm(S)
	elseif S.phase == "form" and os.clock() > S.till - S.long + 0.4 and not S.food then
		finish(S)
	end
end)

FlytrapBite.OnServerEvent:Connect(function(player, dir)
	local S = states[player]
	if not S then return end
	local now = os.clock()
	if S.phase == "chew" and S.munched and S.nextMunch then -- chew faster
		S.nextMunch = math.min(S.nextMunch, math.max(now, S.lastMunch + MUNCH_FAST))
		return
	end
	if S.phase ~= "form" or now < S.nextBite or S.food then return end
	S.nextBite = now + BITE_EVERY - 0.08
	dir = direction(dir, S)
	TrapFX:FireAllClients("bite", S.char, dir)
	task.delay(BITE_DELAY, function()
		if S.phase ~= "form" or not S.root.Parent then return end
		local at = S.root.Position + dir * BITE_AHEAD
		local got = {}
		for _, e in ipairs(around(S, true)) do
			local d = e.root.Position - at
			local s = e.model:GetExtentsSize()
			local far = (d * FLAT).Magnitude - math.clamp((s.X + s.Z) / 4 - 1.5, 0, 9)
			if far <= BITE_WIDE and math.abs(d.Y) <= BITE_HIGH + s.Y / 3 then got[#got + 1] = { e = e, far = far } end
		end
		table.sort(got, function(a, b) return a.far < b.far end)
		local models = {}
		for _, g in ipairs(got) do
			local e = g.e
			if not S.food and light(e) and not dodges(e.model) and e.hum.Health / e.hum.MaxHealth <= WHOLE then
				grab(S, e)
				eatWhole(S, S.food)
			else
				hurt(S, e, BITE_DAMAGE)
				models[#models + 1] = e.model
			end
		end
		if #models > 0 then TrapFX:FireAllClients("bit", S.char, models) end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	if states[player] then finish(states[player]) end
	states[player] = nil
end)
print("FlytrapHandler loaded!")
