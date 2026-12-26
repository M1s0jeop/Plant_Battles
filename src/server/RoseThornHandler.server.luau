-- RoseThornHandler: a stab with a hardened rose thorn. From behind it is a backstab: heavy damage (half of it goes straight through shields and
-- armour), three seconds of bleeding, a veil of petals that hides you for a moment, and one charge of Thorn Slash. A backstab that kills is ready again at once.
-- Only the rules are here (numbers in RoseRules); every screen draws it (RoseMoves, through RoseFX).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Rules = require(RS:WaitForChild("RoseRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Combat = require(script.Parent:WaitForChild("RoseCombat"))
local RoseThorn = RS:WaitForChild("Abilities"):WaitForChild("RoseThorn")
local T = Rules.THORN
local lastUsed, bleeding = {}, {} -- [player], [humanoid] = when it ends

local function bleed(e, player)
	local before = bleeding[e.hum]
	bleeding[e.hum] = os.clock() + T.bleedTime * Up.sp(player, "rose_thorn") + 0.05
	if before then return end -- stabbed again: it only lasts longer
	task.spawn(function()
		while true do
			task.wait(T.tick)
			if os.clock() > bleeding[e.hum] or not e.hum.Parent or e.hum.Health <= 0 or not Combat.hurt(e, player, T.bleed * Up.dmg(player, "rose_thorn")) then break end
		end
		bleeding[e.hum] = nil
	end)
end
local function stab(player, char, e, back) -- true: that was the end of them
	local power = Up.dmg(player, "rose_thorn")
	if not back then
		Combat.hurt(e, player, T.front * power)
		return false
	end
	if not Combat.hurt(e, player, T.back / 2 * power) then return false end
	e.hum.Health = math.max(0, e.hum.Health - T.back / 2 * power) -- the half that nothing stops
	if e.hum.Health <= 0 then return true end
	bleed(e, player)
	return false
end

RoseThorn.OnServerEvent:Connect(function(player, look, model, seen)
	local now = os.clock()
	if lastUsed[player] and now - lastUsed[player] < T.cooldown * Up.cd(player, "rose_thorn") - 0.15 then return end
	local char, root, hum = Combat.living(player)
	if not char or Combat.busy(char, root) then return end
	lastUsed[player] = now
	look = Rules.flat(Combat.vector(look) and look or root.CFrame.LookVector)
	local list = Combat.targets(player, char)
	local e, back = Rules.stab(root.Position, look, list)
	-- whom you saw in front of you counts, as long as it can be true: both of you have moved on a little in the meantime
	for _, o in ipairs(list) do
		if o.model == model and Rules.stab(root.Position, Rules.flat(o.root.Position - root.Position, look), { o }, T.slack) then
			e, back = o, Rules.behind(root.Position, o.root) >= (seen == true and T.behind - 0.4 or T.behind)
		end
	end
	Combat.others(player, "stab", char, look, e and e.model, back)
	if not e then return end
	local killed = stab(player, char, e, back)
	Combat.tell("stabbed", char, e.model, back, killed)
	if back then
		Combat.veil(char, hum)
		Combat.charge(player, T.charge)
		if killed then
			lastUsed[player] = nil
			RoseThorn:FireClient(player, "again")
		end
	end
end)
Players.PlayerRemoving:Connect(function(player) lastUsed[player] = nil end)

------------------------------------------------------------ the pomegranate's shadow clone stabs too
_G.RoseAPI = _G.RoseAPI or {}
function _G.RoseAPI.cloneStab(player, st)
	local look = Rules.flat(st.root.CFrame.LookVector)
	local e, back = Rules.stab(st.root.Position, look, Combat.targets(player, player.Character))
	Combat.tell("stab", st.model, look, e and e.model, back, true)
	if not e then return end
	Combat.tell("stabbed", st.model, e.model, back, stab(player, player.Character, e, back), true)
end
