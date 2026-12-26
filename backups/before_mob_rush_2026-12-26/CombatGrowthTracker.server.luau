-- CombatGrowthTracker: awards money (Nectar) and speeds up garden plant growth timers
-- when players deal damage to or defeat other players or NPCs (Dummies, Sentries, etc.).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Prog = require(RS:WaitForChild("PlantProgression"))

local ATTRIBUTION_RANGE = 120   -- studs; a player within this of the victim can be credited
local moneyRemainder = {}       -- [userId] = fractional Nectar accumulator

local function awardCombatReward(plr, damage, isKill, killScale, isPlayerVictim, victimPos)
	if not plr then return end
	local scale = killScale or 1
	local nectarMult, growthMult = 1.0, 1.0
	if _G.GetWeatherBiomeMultiplier and victimPos then
		nectarMult, growthMult = _G.GetWeatherBiomeMultiplier(victimPos)
	end

	-- 1. Grant Nectar (money) — reduced PvE, boosted inside Weather-active biomes
	local ls = plr:FindFirstChild("leaderstats")
	local nectar = ls and ls:FindFirstChild("Gold")
	if nectar then
		local dmgRate = isPlayerVictim and (Prog.MONEY_PER_DAMAGE_PLAYER or 0.35) or (Prog.MONEY_PER_DAMAGE_MOB or 0.16)
		local killRate = isPlayerVictim and (Prog.MONEY_PER_KILL_PLAYER or 45) or (Prog.MONEY_PER_KILL_MOB or 12)
		local earned = ((damage or 0) * dmgRate + (isKill and (killRate * scale) or 0)) * (nectarMult or 1.0)
		local total = (moneyRemainder[plr.UserId] or 0) + earned
		local whole = math.floor(total)
		moneyRemainder[plr.UserId] = total - whole
		if whole > 0 then
			nectar.Value = nectar.Value + whole
		end
	end

	-- 2. Reduce plant stage timers (much lower on mobs compared to players, boosted in Weather biome)
	if _G.AddCombatGrowth then
		if isKill and scale < 0.65 then
			_G.AddCombatGrowth(plr, (damage or 0), true, isPlayerVictim, (growthMult or 1.0) * scale)
		else
			_G.AddCombatGrowth(plr, damage, isKill, isPlayerVictim, growthMult or 1.0)
		end
	end
end

-- find the player most likely responsible for damage to `victimRoot`:
-- nearest player (excluding the victim themselves) within range.
local function creditPlayer(victimModel, victimRoot)
	-- hits by AI rivals, mobs and lava are nobody's work (RivalBots, MobSpawnerHandler and MapWeather mark them)
	local now = os.clock()
	if now - (victimModel:GetAttribute("RivalHitAt") or -9) < 0.1 or now - (victimModel:GetAttribute("NoCredit") or -9) < 0.1 then return nil end
	if tick() - (victimModel:GetAttribute("LastHitAt") or 0) < 0.25 then -- an ability that says whose hit it was, from however far away (Sunflower Beam)
		local plr = Players:GetPlayerByUserId(victimModel:GetAttribute("LastHitByUserId") or 0)
		if plr and plr.Character ~= victimModel then return plr end
	end
	local best, bestDist
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and char ~= victimModel and not (char:GetAttribute("PvPSafe") and victimModel.Name ~= "Dummy") then
			local d = (root.Position - victimRoot.Position).Magnitude
			if d <= ATTRIBUTION_RANGE and (not bestDist or d < bestDist) then
				best, bestDist = plr, d
			end
		end
	end
	return best
end

local tracked = setmetatable({}, {__mode = "k"})

local function watch(model)
	if tracked[model] then return end
	if model.Name == "Gardener" then return end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not hum or not root then return end
	tracked[model] = true

	local isPlayerVictim = (Players:GetPlayerFromCharacter(model) ~= nil)
	local lastHealth = hum.Health
	hum.HealthChanged:Connect(function(newHealth)
		local delta = lastHealth - newHealth
		lastHealth = newHealth
		if tick() - (model:GetAttribute("HealthResetAt") or 0) < 0.12 then return end -- bonus health that ends is not damage
		if delta > 0.5 then  -- took damage
			local plr = creditPlayer(model, root)
			if plr then
				if _G.QuestHit then _G.QuestHit(plr, model, delta, hum) end
				if _G.TopAdd and (isPlayerVictim or model:GetAttribute("RivalId") or model:GetAttribute("Critter") or model:GetAttribute("MobType") or model:GetAttribute("BossKind")) then
					_G.TopAdd(plr, "damage", delta + math.min(newHealth, 0)) -- leaderboard: only health that was really there, and not the training dummy
				end
				awardCombatReward(plr, delta, false, 1, isPlayerVictim, root.Position)
			end
		end
	end)
	hum.Died:Connect(function()
		local plr = creditPlayer(model, root)
		if _G.QuestKill then _G.QuestKill(model, hum, plr) end
		if plr then
			local scale = model:GetAttribute("KillRewardScale") or 1
			awardCombatReward(plr, 0, true, scale, isPlayerVictim, root.Position)  -- scaled kill bonus
		end
	end)
end

-- watch existing + future workspace models with humanoids (dummies, sentries' victims, etc.)
for _, m in ipairs(workspace:GetDescendants()) do
	if m:IsA("Model") then watch(m) end
end
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("Model") then
		task.wait(0.1)
		watch(d)
	elseif d:IsA("Humanoid") then
		local m = d.Parent
		if m and m:IsA("Model") then task.wait(0.1); watch(m) end
	end
end)

print("CombatGrowthTracker loaded!")
