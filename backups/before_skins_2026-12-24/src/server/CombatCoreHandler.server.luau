-- CombatCoreHandler: Unified Combat Core & Juice Engine for Plant Battles.
-- Provides:
--   • M1 4-Hit Plant-Infused Melee Combo (hits Players, Dummies, ActiveMobs & WalnutWalls)
--   • Directional Dash with 0.26s i-frames ("DodgeSuccess")
--   • Block (65% DR + Posture meter + Guard Break) & Perfect Parry (0 dmg, reset CDs, Counter-Stagger, 4s 1.5x Empower)
--   • Universal HealthChanged Hook: broadcasts floating DamagePopups, Hit-Flash Highlights & attacker attribution

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local GIANT = require(RS:WaitForChild("NutRules")).GIANT -- Walnut Helmet
local Abilities = RS:WaitForChild("Abilities")
local CombatAction = Abilities:WaitForChild("CombatAction")
local CombatEvent = Abilities:WaitForChild("CombatEvent")
local CoconutFX = Abilities:WaitForChild("CoconutFX")

-- ===== Config =====
local M1_DAMAGES = { 8, 9, 11, 15 }
local M1_RANGES = { 9.5, 9.5, 10.5, 11.5 }
local M1_CONE_DOT = 0.25
local M1_CD = 0.32
local M1_FINISHER_CD = 0.56
local M1_RESET_TIME = 1.15
local EMPOWER_MULT = 1.5

-- Coconut Slam gloves: every basic hit throws the enemy up (studs above the attacker), low enough to keep hitting it in the air
local COCO_HEIGHT = 7
local COCO_FINISHER_HEIGHT = 14
local COCO_REACH_UP = 15

local DASH_COOLDOWN = 2.4
local DASH_INVULN = 0.26

local PARRY_WINDOW = 0.26
local PARRY_WHIFF_CD = 1.6
local PARRY_EMPOWER_DUR = 4.0
local PARRY_COUNTER_RADIUS = 14.0
local PARRY_COUNTER_DMG = 18
local PARRY_STAGGER_DUR = 1.2

local BLOCK_DR = 0.65
local GUARD_BREAK_STUN = 1.3
local POSTURE_DECAY_IDLE = 18
local POSTURE_DECAY_BLOCK = 5

local fxFolder = workspace:FindFirstChild("CombatCoreFX")
if not fxFolder then
	fxFolder = Instance.new("Folder")
	fxFolder.Name = "CombatCoreFX"
	fxFolder.Parent = workspace
end

local playerStates = {} -- [Player] = state
local watchedHums = setmetatable({}, { __mode = "k" })
local deadTokens = setmetatable({}, { __mode = "k" })
local stunTokens = setmetatable({}, { __mode = "k" })
local savedStunSpeed = setmetatable({}, { __mode = "k" })
local giantHits = setmetatable({}, { __mode = "k" }) -- [Humanoid] = the extra a giant has just added to a hit

-- ============================================================
-- STATE & HELPERS
-- ============================================================

local function getState(player)
	local st = playerStates[player]
	if not st then
		st = {
			m1Step = 0,
			lastM1At = 0,
			m1CooldownUntil = 0,
			dashCooldownUntil = 0,
			invulnUntil = 0,
			parryWindowUntil = 0,
			parryCooldownUntil = 0,
			parryEmpoweredUntil = 0,
			blocking = false,
			posture = 0,
			savedWalkSpeed = 16,
			shieldModel = nil,
			shieldCore = nil,
			lastDodgeAt = 0,
			lastPostureSent = -1,
			charConns = {},
		}
		playerStates[player] = st
	end
	return st
end

local function isCCd(char)
	if not char then return true end
	return char:GetAttribute("VineRooted")
		or char:GetAttribute("RubyRooted")
		or char:GetAttribute("WalnutStunned")
		or char:GetAttribute("CombatStunned")
		or char:GetAttribute("FlytrapForm") -- a flytrap bites (FlytrapHandler), it does not punch, dash or block
		or char:GetAttribute("SunForm") -- nor does a sunflower (SunflowerHandler, SunflareHandler)
end

local function restoreWalkSpeed(model, hum, fallbackSpeed)
	if not model or not model.Parent or not hum or not hum.Parent or hum.Health <= 0 then return end
	if model:GetAttribute("VineRooted") or model:GetAttribute("RubyRooted")
		or model:GetAttribute("WalnutStunned") or model:GetAttribute("CombatStunned") then
		return
	end
	local base = model:GetAttribute("BaseWalkSpeed") or savedStunSpeed[model] or fallbackSpeed or 16
	if model:GetAttribute("VineThicketSlowed") then
		hum.WalkSpeed = base / 2
	else
		hum.WalkSpeed = base
	end
end

local function grantTempDeadImmunity(hum, st, duration)
	if not hum or not hum.Parent then return end
	local tok = (deadTokens[hum] or 0) + 1
	deadTokens[hum] = tok
	pcall(function()
		hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	end)
	task.delay(duration + 0.04, function()
		if deadTokens[hum] ~= tok or not hum.Parent then return end
		local now = tick()
		if now < (st.invulnUntil or 0) or now < (st.parryWindowUntil or 0) then return end
		pcall(function()
			hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
			if hum.Health <= 0 then
				hum:ChangeState(Enum.HumanoidStateType.Dead)
			end
		end)
	end)
end

local function spawnShockRing(pos, maxDiameter, color, duration)
	local ring = Instance.new("Part")
	ring.Name = "CombatShockRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.28, 3.0, 3.0)
	ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = color
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.2
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Parent = fxFolder

	TweenService:Create(ring, TweenInfo.new(duration or 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.1, maxDiameter, maxDiameter),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, (duration or 0.3) + 0.05)
end

local function pulseHitFlash(model, tier)
	if not model or not model.Parent then return end
	local old = model:FindFirstChild("_CombatHitFlash")
	if old then old:Destroy() end

	local hl = Instance.new("Highlight")
	hl.Name = "_CombatHitFlash"
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.FillColor = (tier == "CRIT") and Color3.fromRGB(255, 200, 60) or Color3.fromRGB(255, 255, 255)
	hl.OutlineColor = (tier == "CRIT") and Color3.fromRGB(255, 95, 45) or Color3.fromRGB(255, 220, 180)
	hl.FillTransparency = 0.25
	hl.OutlineTransparency = 0.35
	hl.Parent = model

	TweenService:Create(hl, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		FillTransparency = 1,
		OutlineTransparency = 1,
	}):Play()
	Debris:AddItem(hl, 0.18)
end

local function spawnStaggerRing(targetModel, targetRoot, duration, color)
	if not targetRoot or not targetRoot.Parent then return end
	local ring = Instance.new("Part")
	ring.Name = "CombatStunHalo"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.16, 4.2, 4.2)
	ring.Color = color or Color3.fromRGB(115, 235, 255)
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.3
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Parent = fxFolder

	local startT = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local elapsed = tick() - startT
		if elapsed >= duration or not targetModel.Parent or not targetRoot.Parent then
			conn:Disconnect()
			if ring.Parent then ring:Destroy() end
			return
		end
		ring.CFrame = CFrame.new(targetRoot.Position + Vector3.new(0, 3.8 + math.sin(elapsed * 7) * 0.2, 0))
			* CFrame.Angles(0, elapsed * 4, math.rad(90))
	end)
end

local function applyCombatStun(model, duration, color)
	if not model or not model.Parent then return end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if not hum or hum.Health <= 0 then return end

	local tok = (stunTokens[model] or 0) + 1
	stunTokens[model] = tok

	if not model:GetAttribute("CombatStunned") and not model:GetAttribute("WalnutStunned")
		and not model:GetAttribute("VineRooted") and not model:GetAttribute("RubyRooted") then
		savedStunSpeed[model] = hum.WalkSpeed > 0 and hum.WalkSpeed or 16
	end

	model:SetAttribute("CombatStunned", true)
	hum.WalkSpeed = 0
	if root then
		spawnStaggerRing(model, root, duration, color)
	end

	task.delay(duration, function()
		if stunTokens[model] ~= tok or not model.Parent then return end
		model:SetAttribute("CombatStunned", nil)
		restoreWalkSpeed(model, hum, savedStunSpeed[model] or 16)
	end)
end

local function createBlockBuckler(char, isParry)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return nil, nil end

	local model = Instance.new("Model")
	model.Name = "CombatGuardBuckler"

	local core = Instance.new("Part")
	core.Name = "GuardPlate"
	core.Size = Vector3.new(3.4, 4.2, 0.28)
	core.Color = isParry and Color3.fromRGB(115, 240, 255) or Color3.fromRGB(95, 200, 120)
	core.Material = Enum.Material.ForceField
	core.Transparency = 0.28
	core.CanCollide = false
	core.CanQuery = false
	core.Massless = true
	core.CastShadow = false
	core.CFrame = root.CFrame * CFrame.new(0, 0.2, -2.0)
	core.Parent = model

	local wc = Instance.new("WeldConstraint")
	wc.Part0 = root
	wc.Part1 = core
	wc.Parent = core

	local rim = Instance.new("Part")
	rim.Name = "GuardTrim"
	rim.Size = Vector3.new(3.65, 4.45, 0.16)
	rim.Color = isParry and Color3.fromRGB(255, 225, 115) or Color3.fromRGB(155, 115, 65)
	rim.Material = Enum.Material.Neon
	rim.Transparency = 0.55
	rim.CanCollide = false
	rim.CanQuery = false
	rim.Massless = true
	rim.CastShadow = false
	rim.CFrame = root.CFrame * CFrame.new(0, 0.2, -2.02)
	rim.Parent = model

	local wc2 = Instance.new("WeldConstraint")
	wc2.Part0 = root
	wc2.Part1 = rim
	wc2.Parent = rim

	model.PrimaryPart = core
	model.Parent = fxFolder
	return model, core
end

local function destroyBuckler(st)
	if st and st.shieldModel and st.shieldModel.Parent then
		st.shieldModel:Destroy()
	end
	if st then
		st.shieldModel = nil
		st.shieldCore = nil
	end
end

local function endBlock(player, st)
	if not st then return end
	st.blocking = false
	st.parryWindowUntil = 0
	destroyBuckler(st)
	local char = player.Character
	if char then
		char:SetAttribute("CombatBlocking", nil)
		char:SetAttribute("CombatParryWindow", nil)
		local hum = char:FindFirstChildOfClass("Humanoid")
		restoreWalkSpeed(char, hum, st.savedWalkSpeed)
	end
end

local function resolveAttackerUserId(victimModel, victimRoot)
	local stampedId = victimModel:GetAttribute("LastHitByUserId")
	local stampedAt = victimModel:GetAttribute("LastHitAt")
	if stampedId and stampedAt and (tick() - stampedAt) <= 0.35 then
		return stampedId
	end
	-- hits by AI rivals, mobs and lava are not a player's combo
	local now = os.clock()
	if now - (victimModel:GetAttribute("RivalHitAt") or -9) < 0.1 or now - (victimModel:GetAttribute("NoCredit") or -9) < 0.1 then return nil end
	if not victimRoot then return nil end

	local bestPlr, bestDist
	for _, plr in ipairs(Players:GetPlayers()) do
		local c = plr.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if r and c ~= victimModel then
			local d = (r.Position - victimRoot.Position).Magnitude
			if d <= 120 and (not bestDist or d < bestDist) then
				bestPlr, bestDist = plr, d
			end
		end
	end
	return bestPlr and bestPlr.UserId or nil
end

-- ============================================================
-- UNIVERSAL HEALTH HOOK (DAMAGE POPUPS, DODGE, BLOCK & PARRY)
-- ============================================================

local function watchHumanoidModel(model)
	if not model or not model:IsA("Model") then return end
	if model.Name == "Gardener" or model:GetAttribute("IsShadowClone") then return end

	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if not hum or not root or watchedHums[hum] then return end
	watchedHums[hum] = true

	local lastHealth = hum.Health
	local adjusting = false

	hum.HealthChanged:Connect(function(newHealth)
		if adjusting then
			lastHealth = newHealth
			return
		end
		if tick() - (model:GetAttribute("HealthResetAt") or 0) < 0.12 then -- bonus health that ends (FlytrapHandler) is not damage
			lastHealth = newHealth
			return
		end
		local prevHP = lastHealth
		local drop = prevHP - newHealth
		lastHealth = newHealth
		if drop < 0.8 then return end
		local extra = giantHits[hum]
		if extra then
			giantHits[hum] = nil
			if math.abs(extra - drop) < 0.06 then return end -- already shown together with the hit
		end

		local victimPlayer = Players:GetPlayerFromCharacter(model)
		local vst = victimPlayer and playerStates[victimPlayer]
		local now = tick()

		-- 1. Dash i-Frames
		if vst and now < (vst.invulnUntil or 0) then
			adjusting = true
			hum.Health = math.clamp(prevHP, 1, hum.MaxHealth)
			lastHealth = hum.Health
			adjusting = false
			if now - (vst.lastDodgeAt or 0) >= 0.14 then
				vst.lastDodgeAt = now
				CombatEvent:FireAllClients("DodgeSuccess", root.Position, victimPlayer.UserId)
			end
			return
		end

		-- 2. Perfect Parry
		if vst and now < (vst.parryWindowUntil or 0) then
			adjusting = true
			hum.Health = math.clamp(prevHP, 1, hum.MaxHealth)
			lastHealth = hum.Health
			adjusting = false

			vst.parryWindowUntil = 0
			vst.parryCooldownUntil = 0
			vst.dashCooldownUntil = 0
			vst.posture = math.max(0, (vst.posture or 0) - 30)
			vst.parryEmpoweredUntil = now + PARRY_EMPOWER_DUR
			model:SetAttribute("CombatParryWindow", nil)
			model:SetAttribute("ParryEmpowered", true)

			task.delay(PARRY_EMPOWER_DUR, function()
				if model.Parent and tick() >= (vst.parryEmpoweredUntil or 0) then
					model:SetAttribute("ParryEmpowered", nil)
				end
			end)

			pcall(function()
				if now >= (vst.invulnUntil or 0) then
					hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
				end
			end)

			if vst.shieldCore and vst.shieldCore.Parent then
				vst.shieldCore.Color = Color3.fromRGB(255, 210, 75)
			end

			spawnShockRing(root.Position, PARRY_COUNTER_RADIUS * 2.0, Color3.fromRGB(120, 245, 255), 0.34)
			CombatEvent:FireClient(victimPlayer, "PostureUpdate", vst.posture, true)
			CombatEvent:FireClient(victimPlayer, "ParryReady", PARRY_EMPOWER_DUR)
			CombatEvent:FireAllClients("ParrySuccess", root.Position, victimPlayer.UserId)
			if _G.QuestEvent then _G.QuestEvent(victimPlayer, "parry") end

			-- Counter-Stagger AoE around defender
			for _, entry in ipairs(CombatTargets.getAll(model, false)) do
				if (entry.root.Position - root.Position).Magnitude <= PARRY_COUNTER_RADIUS then
					entry.model:SetAttribute("LastHitByUserId", victimPlayer.UserId)
					entry.model:SetAttribute("LastHitAt", tick())
					entry.hum:TakeDamage(PARRY_COUNTER_DMG)
					local push = entry.root.Position - root.Position
					local flat = Vector3.new(push.X, 0, push.Z)
					local dir = (flat.Magnitude > 0.05) and flat.Unit or Vector3.new(0, 0, -1)
					entry.root.AssemblyLinearVelocity = dir * 22 + Vector3.new(0, 12, 0)
					applyCombatStun(entry.model, PARRY_STAGGER_DUR, Color3.fromRGB(120, 245, 255))
				end
			end
			return
		end

		-- 3. Holding Block (65% DR + Posture buildup)
		if vst and vst.blocking then
			local actualDmg = drop * (1 - BLOCK_DR)
			local refunded = drop * BLOCK_DR
			adjusting = true
			hum.Health = math.clamp(newHealth + refunded, 1, hum.MaxHealth)
			lastHealth = hum.Health
			adjusting = false

			vst.posture = math.min(100, (vst.posture or 0) + drop * 0.75)
			drop = actualDmg
			CombatEvent:FireClient(victimPlayer, "PostureUpdate", vst.posture, false)
			CombatEvent:FireAllClients("BlockHit", root.Position, victimPlayer.UserId)

			if vst.posture >= 100 then
				vst.posture = 0
				endBlock(victimPlayer, vst)
				applyCombatStun(model, GUARD_BREAK_STUN, Color3.fromRGB(255, 70, 70))
				spawnShockRing(root.Position, 14, Color3.fromRGB(255, 70, 70), 0.35)
				CombatEvent:FireClient(victimPlayer, "PostureUpdate", 0, false)
				CombatEvent:FireAllClients("GuardBreak", root.Position, victimPlayer.UserId)
			end
		end

		-- 4. Universal Floating Damage Number & Hit-Flash
		local attackerUserId = resolveAttackerUserId(model, root)
		local attacker = attackerUserId and Players:GetPlayerByUserId(attackerUserId)
		local power = attacker and attacker.Character and attacker.Character ~= model and attacker.Character:GetAttribute("GiantPower")
		if power and hum.Health > 0 then -- whatever a giant does hurts more
			local more = math.min(hum.Health, drop * (power - 1))
			giantHits[hum] = more
			hum.Health -= more
			drop += more
		end
		local tier = (drop >= 42 and "CRIT")
			or (drop >= 22 and "HEAVY")
			or (drop >= 7 and "NORMAL")
			or "DOT"

		if tier ~= "DOT" then
			pulseHitFlash(model, tier)
		end

		CombatEvent:FireAllClients("DamagePopup", root.Position, math.max(1, math.round(drop)), tier, attackerUserId, model)
	end)
end

for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("Model") then
		watchHumanoidModel(d)
	end
end
workspace.DescendantAdded:Connect(function(inst)
	if inst:IsA("Model") then
		task.defer(function()
			watchHumanoidModel(inst)
		end)
	elseif inst:IsA("Humanoid") or inst.Name == "HumanoidRootPart" then
		local m = inst.Parent
		if m and m:IsA("Model") then
			task.defer(function()
				watchHumanoidModel(m)
			end)
		end
	end
end)

-- ============================================================
-- COMBAT ACTIONS: M1 COMBO, DASH, BLOCK / PARRY
-- ============================================================

-- While an enemy flies the server moves it: otherwise the player standing next to it does, and the throw loses its height.
local thrownAt = setmetatable({}, { __mode = "k" })
local function takeOver(root)
	if not root:CanSetNetworkOwnership() then return end
	if not thrownAt[root] then
		if not root:GetNetworkOwnershipAuto() then return end -- always the server's
		root:SetNetworkOwner(nil)
	end
	local id = (thrownAt[root] or 0) + 1
	thrownAt[root] = id
	task.delay(1.5, function()
		if thrownAt[root] ~= id then return end
		thrownAt[root] = nil
		if root:IsDescendantOf(workspace) and root:CanSetNetworkOwnership() then root:SetNetworkOwnershipAuto() end
	end)
end

-- Throws a target into the air. Bosses, anchored things and enemies held by roots stay where they are.
local function launch(entry, dir, height, fromY, drift)
	local root, model = entry.root, entry.model
	if not root.Parent or root.Anchored or entry.hum.Health <= 0 then return end
	if model:GetAttribute("IsBoss") or model:GetAttribute("VineRooted") or model:GetAttribute("RubyRooted") then return end
	local climb = math.max(height - (root.Position.Y - fromY), 1.5) -- somebody already in the air only gets what is missing
	local v = dir * drift + Vector3.new(0, math.sqrt(2 * workspace.Gravity * climb), 0)
	local victim = Players:GetPlayerFromCharacter(model)
	if victim then
		Abilities.CritterFX:FireClient(victim, "Shove", v, 0.15) -- players move themselves, so their own screen has to do it
	else
		takeOver(root)
		entry.hum:ChangeState(Enum.HumanoidStateType.Freefall)
		root.AssemblyLinearVelocity = v
	end
end

local function handleM1(player, st, aimDir, accentColor)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not root or not hum or hum.Health <= 0 then return end
	if st.blocking or isCCd(char) then return end

	local now = tick()
	if now < st.m1CooldownUntil then return end

	if now - st.lastM1At > M1_RESET_TIME or st.m1Step >= 4 then
		st.m1Step = 1
	else
		st.m1Step += 1
	end
	st.lastM1At = now
	st.m1CooldownUntil = now + ((st.m1Step == 4) and M1_FINISHER_CD or M1_CD)

	local dir
	if typeof(aimDir) == "Vector3" and aimDir.Magnitude > 0.01 then
		dir = Vector3.new(aimDir.X, 0, aimDir.Z)
	end
	if not dir or dir.Magnitude < 0.01 then
		local look = root.CFrame.LookVector
		dir = Vector3.new(look.X, 0, look.Z)
	end
	dir = (dir.Magnitude > 0.01) and dir.Unit or Vector3.new(0, 0, -1)

	local empowered = (now < (st.parryEmpoweredUntil or 0))
	if empowered then
		st.parryEmpoweredUntil = 0
		char:SetAttribute("ParryEmpowered", nil)
	end

	local baseDmg = M1_DAMAGES[st.m1Step] or 9
	local dmg = empowered and math.round(baseDmg * EMPOWER_MULT) or baseDmg
	local giant = char:GetAttribute("GiantPower") ~= nil
	local range = (M1_RANGES[st.m1Step] or 9.5) + (empowered and 1.8 or 0) + (giant and GIANT.reach or 0)
	local plantCol = (typeof(accentColor) == "Color3") and accentColor or Color3.fromRGB(120, 225, 115)

	local coco = workspace:GetServerTimeNow() < (char:GetAttribute("CoconutFists") or 0)
	local reachUp = (coco and COCO_REACH_UP or 8.5) + (giant and GIANT.reach or 0)
	local thrown = {}

	CombatEvent:FireAllClients("M1VFX", char, dir, st.m1Step, plantCol, empowered, coco)

	for _, entry in ipairs(CombatTargets.getAll(char, true)) do
		local delta = entry.root.Position - root.Position
		if delta.Y <= reachUp and delta.Y >= -8.5 then
			local flat = Vector3.new(delta.X, 0, delta.Z)
			local d = flat.Magnitude
			local wide = entry.model.Name == "KiwiBall" and entry.root.Size.X / 2 or entry.model:GetAttribute("GiantPower") and GIANT.wide or 0 -- a big ball is reached at its skin, not in the middle; giants are easier to hit
			if d <= range + wide and (d <= 2.8 + wide or flat.Unit:Dot(dir) >= M1_CONE_DOT) then
				entry.model:SetAttribute("LastHitByUserId", player.UserId)
				entry.model:SetAttribute("LastHitAt", now)
				if entry.model.Name == "KiwiBall" then entry.model:SetAttribute("Punch", dir) end -- the ball flies where you look
				local dodged = entry.model:GetAttribute("CombatInvuln") or entry.model:GetAttribute("CombatParryWindow")
				entry.hum:TakeDamage(dmg)

				if coco then
					if not dodged then table.insert(thrown, entry) end
				elseif st.m1Step == 4 or empowered then
					entry.root.AssemblyLinearVelocity = dir * 34 + Vector3.new(0, 18, 0)
				elseif st.m1Step == 3 then
					entry.root.AssemblyLinearVelocity = dir * 12 + Vector3.new(0, 12, 0)
				end
			end
		end
	end

	if #thrown > 0 then
		local step, fromY = st.m1Step, root.Position.Y
		local models = {}
		for i, entry in ipairs(thrown) do models[i] = entry.model end
		task.delay(0.07, function() -- when the glove arrives
			CoconutFX:FireAllClients("hits", char, models, step)
			for _, entry in ipairs(thrown) do
				launch(entry, dir, step == 4 and COCO_FINISHER_HEIGHT or COCO_HEIGHT, fromY, step == 4 and 9 or 4)
			end
		end)
	end
end

local function handleDash(player, st, dashDir, accentColor)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not root or not hum or hum.Health <= 0 then return end
	if isCCd(char) then return end

	local now = tick()
	if now < st.dashCooldownUntil then return end

	if st.blocking then
		endBlock(player, st)
	end

	local dir
	if typeof(dashDir) == "Vector3" and dashDir.Magnitude > 0.01 then
		dir = Vector3.new(dashDir.X, 0, dashDir.Z)
	end
	if not dir or dir.Magnitude < 0.01 then
		local look = root.CFrame.LookVector
		dir = Vector3.new(look.X, 0, look.Z)
	end
	dir = (dir.Magnitude > 0.01) and dir.Unit or Vector3.new(0, 0, -1)

	st.dashCooldownUntil = now + DASH_COOLDOWN
	st.invulnUntil = now + DASH_INVULN
	char:SetAttribute("CombatInvuln", true)
	grantTempDeadImmunity(hum, st, DASH_INVULN)

	task.delay(DASH_INVULN, function()
		if char.Parent and tick() >= st.invulnUntil then
			char:SetAttribute("CombatInvuln", nil)
		end
	end)

	local plantCol = (typeof(accentColor) == "Color3") and accentColor or Color3.fromRGB(130, 235, 130)
	CombatEvent:FireClient(player, "DashConfirm", dir, DASH_COOLDOWN)
	CombatEvent:FireAllClients("DashVFX", char, dir, plantCol)
end

local function handleBlockStart(player, st)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not root or not hum or hum.Health <= 0 then return end
	if st.blocking or isCCd(char) then return end

	local now = tick()
	st.blocking = true
	st.savedWalkSpeed = hum.WalkSpeed > 0 and hum.WalkSpeed or 16
	hum.WalkSpeed = math.max(5, st.savedWalkSpeed * 0.50)
	char:SetAttribute("CombatBlocking", true)

	local openedParry = (now >= st.parryCooldownUntil)
	if openedParry then
		st.parryCooldownUntil = now + PARRY_WHIFF_CD
		st.parryWindowUntil = now + PARRY_WINDOW
		char:SetAttribute("CombatParryWindow", true)
		grantTempDeadImmunity(hum, st, PARRY_WINDOW)
	end

	destroyBuckler(st)
	local m, core = createBlockBuckler(char, openedParry)
	st.shieldModel = m
	st.shieldCore = core

	if openedParry then
		task.delay(PARRY_WINDOW, function()
			if char.Parent and tick() >= st.parryWindowUntil then
				char:SetAttribute("CombatParryWindow", nil)
			end
			if core and core.Parent and st.blocking then
				core.Color = Color3.fromRGB(95, 200, 120)
			end
		end)
	end
end

CombatAction.OnServerEvent:Connect(function(player, action, arg1, arg2)
	local st = getState(player)
	if action == "M1" then
		handleM1(player, st, arg1, arg2)
	elseif action == "Dash" then
		handleDash(player, st, arg1, arg2)
	elseif action == "BlockStart" then
		handleBlockStart(player, st)
	elseif action == "BlockEnd" then
		endBlock(player, st)
	end
end)

-- Posture decay loop
task.spawn(function()
	while true do
		local dt = task.wait(0.25)
		for player, st in pairs(playerStates) do
			if player.Parent and (st.posture or 0) > 0 then
				local rate = st.blocking and POSTURE_DECAY_BLOCK or POSTURE_DECAY_IDLE
				st.posture = math.max(0, st.posture - rate * dt)
				if math.abs(st.posture - (st.lastPostureSent or -1)) >= 1 or st.posture == 0 then
					st.lastPostureSent = st.posture
					CombatEvent:FireClient(player, "PostureUpdate", st.posture, false)
				end
			end
		end
	end
end)

-- Lifecycle cleanup
local function hookPlayer(player)
	local st = getState(player)
	local function onChar(char)
		endBlock(player, st)
		st.posture = 0
		st.invulnUntil = 0
		st.parryWindowUntil = 0
		st.parryEmpoweredUntil = 0
		for _, c in ipairs(st.charConns) do c:Disconnect() end
		table.clear(st.charConns)

		watchHumanoidModel(char)
		local hum = char:WaitForChild("Humanoid", 10)
		if hum then
			table.insert(st.charConns, hum.Died:Connect(function()
				endBlock(player, st)
			end))
		end
	end

	if player.Character then onChar(player.Character) end
	player.CharacterAdded:Connect(onChar)
end

for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerAdded:Connect(hookPlayer)
Players.PlayerRemoving:Connect(function(player)
	local st = playerStates[player]
	if st then
		destroyBuckler(st)
		for _, c in ipairs(st.charConns) do c:Disconnect() end
		playerStates[player] = nil
	end
end)

_G.CombatCoreAPI = {
	launch = launch,
	applyStun = function(model, duration, color)
		applyCombatStun(model, duration or 1.4, color or Color3.fromRGB(255, 215, 70))
	end,
}

print("CombatCoreHandler loaded!")
