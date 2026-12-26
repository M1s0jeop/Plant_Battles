-- RubyRipHandler: Stage 3 of Pomegranate Tree ("ruby_rip").
-- Xayah-E + Zed-W inspired combo ability:
-- 1) Cast "Volley": fires a 5-seed fan of piercing Ruby Arils that stick in the ground tethered by crimson threads.
--    - Pomegranate Shadow synergy: active Shadow Clone fires 5 converging Shadow Arils tethered to itself (10 total!).
--    - Pomegranate Bomb synergy: throwing Pomegranate Bomb while arils are out plants +2 bonus Ruby Arils!
-- 2) Recast "Recall" within 6.5s: rips all arils back toward their anchor (player or clone) with swept hitboxes.
--    Hitting an enemy with 3+ returning arils encases & roots them in erupting ruby crystals and grants Crimson Rush.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local RunService = game:GetService("RunService")

local Abilities = RS:WaitForChild("Abilities")
local RubyRip = Abilities:FindFirstChild("RubyRip")
if not RubyRip then
	RubyRip = Instance.new("RemoteEvent")
	RubyRip.Name = "RubyRip"
	RubyRip.Parent = Abilities
end

local PomFX = Abilities:WaitForChild("PomFX")

-- The seeds exist here only as numbers; every player's screen draws them (PomMoves), so OUTBOUND_SPEED, RECALL_SPEED and MAX_RANGE
-- have to be the same over there.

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

-- Excludes characters, mobs and shadow clones so outbound rays pierce bodies cleanly into terrain/walls
local function buildWorldExclude(casterChar)
	local list = {}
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

local function grantCrimsonRush(caster)
	local char = caster.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum or hum.Health <= 0 then return end

	local baseWS = char:GetAttribute("BaseWalkSpeed") or 16
	if hum.WalkSpeed < baseWS + RUSH_BONUS_WS then
		hum.WalkSpeed = math.max(hum.WalkSpeed, baseWS) + RUSH_BONUS_WS
	end

	PomFX:FireAllClients("rush", char, RUSH_DURATION)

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

	local long = ROOT_DURATION * Up.sp(casterChar, "ruby_rip")
	PomFX:FireAllClients("prison", victimModel, hitCount, long)

	local released = false
	local function release()
		if released then return end
		released = true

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
	task.delay(long, release)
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
	end
	if not session.recalled then PomFX:FireAllClients("wither", session.token) end

	if notifyClient and player.Parent then
		RubyRip:FireClient(player, reason or "Expired")
	end
end

-- index: its number in this cast, which is how the screens know which one is meant
local function plantAril(session, aril, hitPos, normal)
	aril.planted = true
	aril.pos = hitPos + Vector3.new(0, 0.9, 0)
	PomFX:FireAllClients("plant", session.token, aril.index, hitPos, normal, aril.anchorRoot, aril.isShadow)
end

local function addAril(session, origin, anchorRoot, isShadow)
	local aril = {
		index = #session.arils + 1,
		anchorRoot = anchorRoot,
		isShadow = isShadow,
		pos = origin,
		planted = false,
		recalling = false,
		dead = false,
		outHitSet = {},
	}
	table.insert(session.arils, aril)
	return aril
end

local function spawnVolley(session, caster, body, origin, baseDir, angles, anchorRoot, isShadow)
	local char = caster.Character
	local dirs = {}
	for i, deg in ipairs(angles) do dirs[i] = (CFrame.Angles(0, math.rad(deg), 0) * baseDir).Unit end
	PomFX:FireAllClients("volley", session.token, body, anchorRoot, origin, dirs, #session.arils + 1, isShadow)

	local worldRP = RaycastParams.new()
	worldRP.FilterType = Enum.RaycastFilterType.Exclude
	worldRP.FilterDescendantsInstances = buildWorldExclude(char)

	for _, dir in ipairs(dirs) do
		local aril = addAril(session, origin, anchorRoot, isShadow)
		task.spawn(function()
			local traveled = 0
			while not aril.dead and not aril.recalling and not session.closed and traveled < MAX_RANGE do
				local dt = RunService.Heartbeat:Wait()
				if aril.dead or aril.recalling or session.closed then break end

				local prevPos = aril.pos
				local step = math.min(OUTBOUND_SPEED * dt, MAX_RANGE - traveled)
				local nextPos = prevPos + dir * step
				traveled += step

				if KiwiGuard.block(prevPos, nextPos, 0.5, caster, 0.5) then
					aril.dead = true
					PomFX:FireAllClients("lost", session.token, aril.index, nextPos)
					break
				end

				-- Piercing outbound damage check
				for _, enemy in ipairs(getEnemyModels(char)) do
					if not aril.outHitSet[enemy.model] then
						if distPointToSegment(enemy.root.Position, prevPos, nextPos) <= HIT_RADIUS then
							aril.outHitSet[enemy.model] = true
							enemy.hum:TakeDamage(OUTBOUND_DMG * Up.dmg(caster, "ruby_rip"))
							PomFX:FireAllClients("hit", enemy.model, nil, isShadow, prevPos)
						end
					end
				end

				local hit = workspace:Raycast(prevPos, nextPos - prevPos, worldRP)
				if hit then
					plantAril(session, aril, hit.Position, hit.Normal)
					break
				end
				aril.pos = nextPos
			end

			if not aril.planted and not aril.dead and not aril.recalling and not session.closed then
				local gp, gn = groundSnap(aril.pos, char)
				plantAril(session, aril, gp, gn)
			end
		end)
	end
end

local function spawnBonusBombArils(session, caster, landPos)
	local char = caster.Character
	local casterRoot = char and char:FindFirstChild("HumanoidRootPart")
	if not casterRoot or not casterRoot.Parent or session.closed or session.recalled then return end

	for i = 1, 2 do
		local a = math.random() * math.pi * 2
		local off = Vector3.new(math.cos(a) * (2.5 + i), 0, math.sin(a) * (2.5 + i))
		local gp, gn = groundSnap(landPos + off, char)
		plantAril(session, addAril(session, gp, casterRoot, false), gp, gn)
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
		if not aril.dead then
			aril.recalling = true
			table.insert(snapshotArils, aril)
		end
	end

	if #snapshotArils == 0 then
		cleanupSession(caster, true, "Expired")
		return
	end

	PomFX:FireAllClients("recall", session.token, char)

	-- 0.08s anticipation: they are torn out of the ground
	for _, aril in ipairs(snapshotArils) do
		aril.pos = aril.pos + Vector3.new(0, 1.35, 0)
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
			return casterRoot
		end
		return nil
	end

	for idx, aril in ipairs(snapshotArils) do
		totalHitsPerAril[idx] = {}
		task.spawn(function()
			local pos = aril.pos
			local elapsed = 0
			while elapsed < 1.35 and not session.closed do
				local dt = RunService.Heartbeat:Wait()
				elapsed += dt
				local anchor = resolveAnchor(aril)
				if not anchor then break end

				local targetPos = anchor.Position
				local toAnchor = targetPos - pos
				local dist = toAnchor.Magnitude
				local step = RECALL_SPEED * dt
				local nextPos = (dist <= step + 2.2) and targetPos or (pos + toAnchor.Unit * step)

				if KiwiGuard.block(pos, nextPos, 0.5, caster, 0.5) then
					PomFX:FireAllClients("lost", session.token, aril.index, nextPos)
					break
				end

				-- Swept segment hit detection against living enemies
				for _, enemy in ipairs(getEnemyModels(char)) do
					if not totalHitsPerAril[idx][enemy.model] then
						if distPointToSegment(enemy.root.Position, pos, nextPos) <= HIT_RADIUS then
							totalHitsPerAril[idx][enemy.model] = true
							totalHitInstances += 1

							local n = (hitCounts[enemy.model] or 0) + 1
							hitCounts[enemy.model] = n
							local dmg = RECALL_DMG_TABLE[n] or 6
							enemy.hum:TakeDamage(dmg * Up.dmg(caster, "ruby_rip"))
							PomFX:FireAllClients("hit", enemy.model, n, aril.isShadow, pos)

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
			end

			aril.dead = true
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
			spawnVolley(session, caster, cloneSt.model, origin, baseDir, CLONE_FAN_ANGLES, cloneRoot, true)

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

		for _, aril in ipairs(session.arils) do
			if not aril.dead and aril.anchorRoot == cloneRoot then
				aril.anchorRoot = casterRoot
			end
		end
		PomFX:FireAllClients("anchor", session.token, cloneRoot, casterRoot)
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
		if lastCooldownStart[caster] and (now - lastCooldownStart[caster]) < (COOLDOWN * Up.cd(caster, "ruby_rip") - 0.15) then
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
		}
		session.diedConn = hum.Died:Connect(function()
			if activeSessions[caster] and activeSessions[caster].token == myToken then
				cleanupSession(caster, true, "Expired")
			end
		end)
		activeSessions[caster] = session

		local origin = root.Position + baseDir * 1.6 + Vector3.new(0, 0.5, 0)
		spawnVolley(session, caster, char, origin, baseDir, PLAYER_FAN_ANGLES, root, false)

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
