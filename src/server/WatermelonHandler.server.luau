-- WatermelonHandler: Watermelon Slam. You drop out of the air with a melon: the further the fall the harder it hits (MelonRules.TIERS).
-- If your own big melon lies where you land (Melon Rodeo), it bursts as well. The fall itself runs on the player's own screen (WatermelonClient),
-- the look is in MelonMoves.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Rules = require(RS:WaitForChild("MelonRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Combat = require(script.Parent:WaitForChild("MelonCombat"))
local Abilities = RS:WaitForChild("Abilities")

local function slam(owner, char, pos, tier, shadow)
	local T = Rules.TIERS[tier]
	local power, radius = Up.dmg(owner, "watermelon_slam"), T.radius * Up.sp(owner, "watermelon_slam")
	for _, e in ipairs(Combat.targets(owner, char)) do
		if (e.root.Position - pos).Magnitude <= radius and Combat.hurt(e, owner, T.damage * power) and T.push and e.hum.Health > 0 then
			Combat.shove(e, Combat.away(pos, e), T.push)
		end
	end
end
_G.MelonAPI = _G.MelonAPI or {}
_G.MelonAPI.slam = slam -- for the pomegranate's shadow clone

local falls, ready = {}, {} -- [player]
Abilities:WaitForChild("WatermelonStart").OnServerEvent:Connect(function(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or os.clock() < (ready[player] or 0) - 0.3 or Combat.busy(char, root) then return end
	ready[player] = os.clock() + Rules.SLAM_COOLDOWN * Up.cd(player, "watermelon_slam")
	falls[player] = { y = root.Position.Y, t = os.clock(), char = char }
	Combat.tellOthers(player, "dive", char)
end)
Abilities:WaitForChild("WatermelonHit").OnServerEvent:Connect(function(player, drop, pos)
	local F, char = falls[player], player.Character
	falls[player] = nil
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not F or F.char ~= char or os.clock() - F.t > 6 or not root or type(drop) ~= "number" or drop ~= drop or not Combat.vector(pos) then return end
	if ((pos - root.Position) * Vector3.new(1, 0, 1)).Magnitude > 60 then return end
	drop = math.clamp(drop, 0, math.max(0, F.y - pos.Y) + 40) -- no further than it really was
	local tier = Rules.tier(drop)
	Combat.tellOthers(player, "slam", char, pos, tier)
	slam(player, char, pos, tier)
	if _G.MelonAPI.smash then _G.MelonAPI.smash(player, pos) end
end)
Players.PlayerRemoving:Connect(function(player) falls[player], ready[player] = nil, nil end)
