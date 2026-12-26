-- WalnutHelmetHandler: two shell halves shut around your head and you become a giant: more health, less damage taken, everything you do hurts more,
-- longer punches; but slow and easier to hit. Projectiles that come near the head are still stopped. Health counts in proportion when you
-- shrink back. Numbers in NutRules; the extra damage and the reach are applied by CombatCoreHandler (attribute GiantPower).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("NutRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Abilities = RS:WaitForChild("Abilities")
local WalnutHelmet, NutFX = Abilities:WaitForChild("WalnutHelmet"), Abilities:WaitForChild("NutFX")
local G = Rules.GIANT
local FORMS = { "FlytrapForm", "SunForm", "CannonForm" } -- these change the body and the health as well
local lastUsed, active = {}, {} -- [player]

local THROWN = { "tomato", "kiwi", "mortar", "cherry", "pomegranate", "banana", "projectile", "bullet", "spore", "peel", "seed", "onion", "acid" }
local function isThrown(part, char)
	if not part.Parent or part:IsDescendantOf(char) then return false end
	local name = part.Name:lower()
	for _, w in ipairs(THROWN) do
		if name:find(w, 1, true) then
			local by = part:GetAttribute("Creator") or part:GetAttribute("Owner")
			by = type(by) == "number" and Players:GetPlayerByUserId(by) or nil
			local me = Players:GetPlayerFromCharacter(char)
			return not (by and me and (by == me or (not by.Neutral and not me.Neutral and by.Team ~= nil and by.Team == me.Team)))
		end
	end
	return false
end
local function held(char) return char:GetAttribute("VineRooted") or char:GetAttribute("RubyRooted") or char:GetAttribute("WalnutStunned") or char:GetAttribute("CombatStunned") end

local function resize(char, hum, size) -- the engine scales the walking speed as well: that one is ours
	local speed = hum.WalkSpeed
	char:ScaleTo(size)
	hum.WalkSpeed = speed
end

local function finish(player, S, how)
	if active[player] ~= S then return end
	active[player] = nil
	lastUsed[player] = os.clock()
	for _, c in ipairs(S.conns) do c:Disconnect() end
	local char, hum = S.char, S.hum
	if not char.Parent then return end
	for _, a in ipairs({ "WalnutHelmetActive", "DamageReduction", "GiantPower", "GiantUntil", "BaseWalkSpeed" }) do char:SetAttribute(a, nil) end
	NutFX:FireAllClients("small", char, how)
	if hum.Health <= 0 then return end
	if _G.CocoAPI and _G.CocoAPI.dropShield then _G.CocoAPI.dropShield(player) end -- it remembers the giant's health
	char:SetAttribute("HealthResetAt", tick()) -- giving the bonus back is not damage (CombatCoreHandler, CombatGrowthTracker)
	local left = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
	hum.MaxHealth = S.max
	hum.Health = math.max(1, S.max * left)
	resize(char, hum, 1)
	local function normal()
		if active[player] or not char.Parent or hum.Health <= 0 then return end
		if hum.WalkSpeed == G.speed then hum.WalkSpeed = 16 elseif hum.WalkSpeed == G.speed / 2 then hum.WalkSpeed = 8 end
		if hum.JumpPower > 60 and hum.JumpPower < 70 then hum.JumpPower = 50 end
	end
	normal()
	task.delay(3, normal) -- a stun that began while you were big gives the slow walk back when it ends
end

WalnutHelmet.OnServerEvent:Connect(function(player)
	if active[player] or os.clock() - (lastUsed[player] or -99) < G.cooldown * Up.cd(player, "walnut_helmet") - 0.2 then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not char:FindFirstChild("Head") or not hum or hum.Health <= 0 then return end
	for _, a in ipairs(FORMS) do if char:GetAttribute(a) then return end end
	if _G.CocoAPI and _G.CocoAPI.dropShield then _G.CocoAPI.dropShield(player) end
	local long = G.time * Up.sp(player, "walnut_helmet")
	local S = { char = char, hum = hum, max = hum.MaxHealth, conns = {}, till = os.clock() + long, long = long }
	active[player] = S
	lastUsed[player] = os.clock()
	char:SetAttribute("HealthResetAt", tick())
	hum.MaxHealth = S.max + G.health
	hum.Health *= hum.MaxHealth / S.max
	S.last = hum.Health
	char:SetAttribute("WalnutHelmetActive", true)
	char:SetAttribute("DamageReduction", G.cut)
	char:SetAttribute("GiantPower", 1 + (G.power - 1) * Up.dmg(player, "walnut_helmet"))
	char:SetAttribute("GiantUntil", workspace:GetServerTimeNow() + long)
	char:SetAttribute("BaseWalkSpeed", G.speed) -- every slow and stun gives this one back
	if not held(char) then hum.WalkSpeed = char:GetAttribute("VineThicketSlowed") and G.speed / 2 or G.speed end
	NutFX:FireAllClients("giant", char, long)
	task.spawn(function() -- grows in jerks
		local t0 = os.clock()
		for _, g in ipairs(G.grow) do
			task.wait(math.max(0, g[1] - (os.clock() - t0)))
			if active[player] ~= S or not char.Parent then return end
			resize(char, hum, g[2])
		end
	end)

	S.conns[1] = hum.HealthChanged:Connect(function(h)
		local d = S.last - h
		S.last = h
		if d < 0.05 or active[player] ~= S or tick() - (char:GetAttribute("HealthResetAt") or 0) < 0.12 then return end
		if h <= 0 and d < 14 then return end -- the last bit of health does not last for ever
		hum.Health = math.min(hum.MaxHealth, hum.Health + d * G.cut)
		if d > 3 then NutFX:FireAllClients("clang", char) end
	end)
	S.conns[2] = hum.Died:Connect(function() finish(player, S, "dead") end)
	for _, a in ipairs(FORMS) do
		S.conns[#S.conns + 1] = char:GetAttributeChangedSignal(a):Connect(function() if char:GetAttribute(a) then finish(player, S, "over") end end)
	end
	local near = OverlapParams.new()
	near.FilterType, near.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { char, workspace:WaitForChild("Map") }
	S.conns[#S.conns + 1] = RunService.Heartbeat:Connect(function()
		if active[player] ~= S then return end
		local head = char.Parent and char:FindFirstChild("Head")
		if not head or os.clock() > S.till then return finish(player, S, "over") end
		for _, p in ipairs(workspace:GetPartBoundsInRadius(head.Position, G.head * char:GetScale(), near)) do
			if isThrown(p, char) then
				NutFX:FireAllClients("ping", char, p.Position)
				p:Destroy()
			end
		end
	end)
end)

_G.WalnutHelmetAPI = {
	extend = function(player, secs) -- the Shellbreaker keeps you big
		local S = active[player]
		if not S then return false end
		S.till = math.min(os.clock() + S.long, S.till + (secs or 2))
		S.char:SetAttribute("GiantUntil", workspace:GetServerTimeNow() + S.till - os.clock())
		return true
	end,
	shrink = function(player) if active[player] then finish(player, active[player], "over") end end, -- for the cannon, which needs the real health
}
Players.PlayerRemoving:Connect(function(player)
	local S = active[player]
	if S then for _, c in ipairs(S.conns) do c:Disconnect() end end
	active[player], lastUsed[player] = nil, nil
end)
print("WalnutHelmetHandler loaded!")
