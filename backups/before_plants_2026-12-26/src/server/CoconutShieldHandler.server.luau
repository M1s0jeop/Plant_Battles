-- CoconutShieldHandler: a coconut around you that swallows ONE hit, no matter how hard. Then it is broken.
-- While it is up the humanoid has a huge reserve of health on top. Any damage only dents that, and the dent tells us that the hit has come;
-- after that (or when time is up) you have exactly the health you had. The screens draw it (CocoCannon) from the CoconutFX messages.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Rules = require(RS:WaitForChild("CocoRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Abilities = RS:WaitForChild("Abilities")
local CoconutShield, CoconutFX = Abilities:WaitForChild("CoconutShield"), Abilities:WaitForChild("CoconutFX")
local RESERVE = 100000

local lastUsed, active = {}, {} -- [player]

local function finish(player, S)
	if active[player] ~= S then return end
	active[player] = nil
	S.conn:Disconnect()
	local hum = S.hum
	if S.char.Parent then S.char:SetAttribute("CoconutShield", nil) end
	if hum.Parent and hum.Health > 0 then
		S.char:SetAttribute("HealthResetAt", tick()) -- taking the reserve back is not damage (CombatCoreHandler, CombatGrowthTracker)
		hum.MaxHealth = S.max
		hum.Health = math.min(S.health + (S.hit and 8 * Up.lv(player, "coconut_shield", 3) or 0), S.max) -- upgraded: the swallowed hit heals
	end
end

CoconutShield.OnServerEvent:Connect(function(player)
	local now = tick()
	if now - (lastUsed[player] or 0) < Rules.SHIELD_COOLDOWN * Up.cd(player, "coconut_shield") - 0.3 or active[player] then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or char:GetAttribute("FlytrapForm") or char:GetAttribute("SunForm") or char:GetAttribute("CannonForm") then return end -- these change the health as well
	lastUsed[player] = now
	local S = { char = char, hum = hum, health = hum.Health, max = hum.MaxHealth }
	active[player] = S
	char:SetAttribute("HealthResetAt", now)
	char:SetAttribute("CoconutShield", S.health) -- what the health bar shows meanwhile
	hum.MaxHealth += RESERVE
	hum.Health = S.health + RESERVE * 0.9 -- room above it, so that healing can be seen
	local last = hum.Health
	S.conn = hum.HealthChanged:Connect(function(h)
		local d = h - last
		last = h
		if active[player] ~= S then return end
		if d > 0 and not S.hit then -- healing goes through (the engine heals a share of everything, so of that only the share of your own health)
			S.health = math.min(S.max, S.health + (d > 300 and d * S.max / hum.MaxHealth or d))
			char:SetAttribute("CoconutShield", S.health)
		elseif d < -0.05 and not S.hit then
			S.hit = true
			CoconutFX:FireAllClients("shieldHit", char)
			task.delay(Rules.SHIELD_TICK, finish, player, S)
		end
	end)
	local long = Rules.SHIELD_TIME * Up.dmg(player, "coconut_shield")
	CoconutFX:FireAllClients("shield", char, long)
	task.delay(long, function()
		if active[player] == S and not S.hit then
			CoconutFX:FireAllClients("shieldOver", char)
			finish(player, S)
		end
	end)
end)
Players.PlayerRemoving:Connect(function(p)
	if active[p] then finish(p, active[p]) end
	lastUsed[p] = nil
end)

_G.CocoAPI = _G.CocoAPI or {}
_G.CocoAPI.dropShield = function(player) -- the cannon needs the real health
	local S = active[player]
	if S then
		CoconutFX:FireAllClients("shieldOver", S.char)
		finish(player, S)
	end
end
print("CoconutShieldHandler loaded!")
