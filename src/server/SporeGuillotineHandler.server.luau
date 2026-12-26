-- SporeGuillotineHandler: two presses.
--   1. The slash hits the nearest enemy in front of you and plants a mushroom on their head. It grows by itself: small, middle, ripe.
--      It grows three times as fast on somebody who is caught or stunned (cage, root, flytrap...) or stands in your own Mushroom Cloud.
--   2. The second press lets a guillotine grow around everybody who carries one of yours: the riper, the harder.
--      A ripe one bursts and jumps over to the enemies next to it. Those can be chopped too, but they do not spread any further.
--      Whoever is killed by the blade gives the ability back at once. Nobody chopped it in time: it withers.
-- Only the rules are here (numbers in MushRules); every screen draws it (MushMoves, through MushFX).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Rules = require(RS:WaitForChild("MushRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Combat = require(script.Parent:WaitForChild("TomatoCombat"))
local Abilities = RS:WaitForChild("Abilities")
local SporeGuillotine, MushFX = Abilities:WaitForChild("SporeGuillotine"), Abilities:WaitForChild("MushFX")
local CHOP = Rules.CHOP
local FLAT = Vector3.new(1, 0, 1)
local STEP = 0.1

local groups = {} -- [body] = all the mushrooms somebody has planted (the hero, or their shadow clone)
local function tell(...) MushFX:FireAllClients(...) end
local function ready(G, wait) -- the cooldown starts, or is over at once
	G.growing, G.ready = false, os.clock() + wait
	if not G.shadow then G.owner:SetAttribute("SporeReady", workspace:GetServerTimeNow() + wait) end
end
local function remove(G, c, silent)
	G.caps[c.id] = nil
	if not silent then tell("wilt", c.id) end
	if G.growing and not next(G.caps) then ready(G, CHOP.cooldown * Up.cd(G.owner, "spore_guillotine")) end
end

------------------------------------------------------------ who is caught
local cages, looked = {}, 0
local function inCage(pos) -- inside the bars of a Vine Cage
	if os.clock() - looked > 0.4 then
		looked = os.clock()
		table.clear(cages)
		for _, f in ipairs(workspace:GetChildren()) do
			if f:IsA("Folder") and f.Name:sub(1, 9) == "VineCage_" then
				local sum, n = Vector3.zero, 0
				for _, bar in ipairs(f:GetChildren()) do if bar:IsA("BasePart") then sum += bar.Position n += 1 end end
				if n > 0 then cages[#cages + 1] = sum / n end
			end
		end
	end
	for _, c in ipairs(cages) do if ((pos - c) * FLAT).Magnitude <= 9 then return true end end
	return false
end
local MARKS = { "WalnutStunned", "CombatStunned", "VineRooted", "RubyRooted", "VineCaged" }
local function caught(e)
	if e.hum.PlatformStand or e.hum.WalkSpeed <= 4.5 or e.root:FindFirstChild("SwallowWeld") then return true end
	for _, a in ipairs(MARKS) do if e.model:GetAttribute(a) then return true end end
	return inCage(e.root.Position)
end

------------------------------------------------------------ planting and growing
local function canCarry(e) return e.root.Name == "HumanoidRootPart" and e.model.Name ~= "KiwiBall" and e.hum.Health > 0 and e.model.Parent ~= nil end
local function sprout(G, e, from)
	local c = { id = Combat.id(), e = e, grown = 0, age = 0, stage = 1, second = from ~= nil }
	G.caps[c.id] = c
	tell("sprout", c.id, e.model, G.owner.UserId, from, G.shadow, c.second)
end
task.spawn(function()
	while true do
		local dt = task.wait(STEP)
		for body, G in pairs(groups) do
			if not body.Parent or not G.owner.Parent then
				for _, c in pairs(G.caps) do if not c.cut then remove(G, c) end end
				groups[body] = nil
				continue
			end
			for _, c in pairs(G.caps) do
				if c.cut then continue end
				c.age += dt
				if not canCarry(c.e) or c.age > CHOP.life then remove(G, c) continue end
				local fast = caught(c.e) or (_G.MushAPI and _G.MushAPI.inCloud and _G.MushAPI.inCloud(G.owner, c.e.root.Position))
				c.grown += dt * (fast and CHOP.fast or 1) * Up.sp(G.owner, "spore_guillotine")
				local stage = Rules.stage(c.grown)
				if stage ~= c.stage then
					c.stage = stage
					tell("ripen", c.id, stage)
				end
			end
		end
	end
end)

------------------------------------------------------------ the two presses
local function slash(G, root)
	G.busy = true
	ready(G, CHOP.cooldown * Up.cd(G.owner, "spore_guillotine"))
	tell("slash", G.body, G.shadow)
	task.delay(CHOP.strike, function() -- when the axe comes down
		G.busy = false
		if not root.Parent or not G.owner.Parent then return end
		local look = root.CFrame.LookVector * FLAT
		look = look.Magnitude > 0.05 and look.Unit or Vector3.zAxis
		local best, near, last
		for _, e in ipairs(Combat.targets(G.owner, G.owner.Character)) do
			local d = e.root.Position - root.Position
			local flat = d * FLAT
			if flat.Magnitude <= CHOP.range and math.abs(d.Y) < CHOP.high and (flat.Magnitude < 1.5 or flat.Unit:Dot(look) >= CHOP.cone) then
				if canCarry(e) then
					if not near or flat.Magnitude < near then best, near = e, flat.Magnitude end
				else last = last or e end -- mines and kiwi balls only if there is nobody else
			end
		end
		best = best or last
		if best and Combat.hurt(best, G.owner, CHOP.slash * Up.dmg(G.owner, "spore_guillotine")) and canCarry(best) then
			for _, c in pairs(G.caps) do if c.e.model == best.model and not c.cut then return end end -- carries one already
			G.growing = true -- the cooldown waits for the blade
			sprout(G, best)
		end
	end)
end
local function spread(G, c) -- a ripe one jumps over
	local from = c.e.root.Position + Vector3.new(0, 2.5, 0)
	local has, list = {}, {}
	for _, o in pairs(G.caps) do has[o.e.model] = true end
	for _, e in ipairs(Combat.targets(G.owner, G.owner.Character)) do
		local d = (e.root.Position - from).Magnitude
		if e.model ~= c.e.model and not has[e.model] and d <= CHOP.spread + 1 and canCarry(e) then list[#list + 1] = { e = e, d = d } end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	for i = 1, math.min(#list, CHOP.spreadMost) do sprout(G, list[i].e, from) end
end
local function chop(G, list)
	local ids = {}
	for i, c in ipairs(list) do
		c.cut, ids[i] = true, c.id
		if not c.e.model:GetAttribute("IsBoss") then Combat.slow(c.e.hum, CHOP.hold, CHOP.fall + 0.1) end
	end
	if G.growing then ready(G, CHOP.cooldown * Up.cd(G.owner, "spore_guillotine")) end
	tell("chop", G.body, ids, G.shadow)
	task.delay(CHOP.fall, function()
		for _, c in ipairs(list) do
			G.caps[c.id] = nil
			if not G.owner.Parent then continue end
			local alive = c.e.model.Parent ~= nil and c.e.hum.Health > 0
			local hit = alive and Combat.hurt(c.e, G.owner, CHOP.chop[c.stage] * Up.dmg(G.owner, "spore_guillotine"))
			local killed = hit and c.e.hum.Health <= 0 or false
			tell("cut", c.id, c.e.model, c.stage, killed, G.owner.UserId, G.shadow)
			if killed then ready(G, 0) end
			if hit and c.stage == 3 and not c.second then spread(G, c) end
		end
	end)
end
local function press(owner, body, root, shadow)
	local G = groups[body]
	if not G then
		G = { owner = owner, body = body, shadow = shadow, caps = {}, ready = 0 }
		groups[body] = G
	end
	if G.busy then return end
	local list = {}
	for _, c in pairs(G.caps) do
		if not c.cut and canCarry(c.e) and (c.e.root.Position - root.Position).Magnitude <= CHOP.reach + 3 then list[#list + 1] = c end
	end
	if #list > 0 then chop(G, list) return end
	if G.growing or os.clock() < G.ready - 0.1 then return end
	slash(G, root)
end
_G.MushAPI = _G.MushAPI or {}
_G.MushAPI.guillotine = press -- for the pomegranate's shadow clone

SporeGuillotine.OnServerEvent:Connect(function(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then press(player, char, root, false) end
end)
Players.PlayerAdded:Connect(function(player) player.CharacterAdded:Connect(function() player:SetAttribute("SporeReady", nil) end) end)
print("SporeGuillotineHandler loaded!")
