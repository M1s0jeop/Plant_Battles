-- PackHandler: buying seed packs and slashing them open. Packs, pieces and seeds themselves live in GardenService;
-- chances, prices and how many pieces a plant needs are in PlantProgression.
--   BuyPack(rarity)    pays for a pack and puts it into the bag
--   OpenPack(rarity)   the first slash: takes a pack out of the bag, decides everything and returns what to show
--   ClaimReward()      the animation is over, now the bag may show what was inside

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Prog = require(RS:WaitForChild("PlantProgression"))
local remotes = RS:WaitForChild("PackRemotes")
local BuyPack, OpenPack, ClaimReward = remotes:WaitForChild("BuyPack"), remotes:WaitForChild("OpenPack"), remotes:WaitForChild("ClaimReward")

local showing = {} -- [player] = number of the opening whose content the bag does not show yet

local function reveal(player, which)
	if not showing[player] or which and showing[player] ~= which then return end
	showing[player] = nil
	_G.SyncGarden(player)
end

BuyPack.OnServerEvent:Connect(function(player, rarity)
	local pack = type(rarity) == "string" and Prog.PACKS[rarity]
	if not pack or not _G.GetPlayerPlants(player) then return end -- without a loaded garden the pack would get lost
	local gold = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Nectar") -- the gold is still called Nectar in there
	if not gold or gold.Value < pack.price then return end
	gold.Value -= pack.price
	_G.AddPack(player, rarity, 1)
	if _G.QuestEvent then _G.QuestEvent(player, "buy", 1, { rarity = rarity }) end
end)

local count = 0
OpenPack.OnServerInvoke = function(player, rarity)
	if type(rarity) ~= "string" or not Prog.PACKS[rarity] then return end
	local ok, left = _G.TakePack(player, rarity)
	if not ok then return end
	local cuts, final, plant, pieces = Prog.rollOpening(rarity, rarity == "Common" and _G.HasNothingToPlant(player))
	local before, seeds = _G.AddPieces(player, plant, pieces) -- it is yours from here on, whatever happens to the animation
	if _G.QuestEvent then _G.QuestEvent(player, "open", 1, { rarity = final }) end
	count += 1
	local mine = count
	showing[player] = mine
	task.delay(45, reveal, player, mine)
	return { cuts = cuts, rarity = final, plant = plant, pieces = pieces, before = before, seeds = seeds, left = left }
end

ClaimReward.OnServerEvent:Connect(function(player) reveal(player) end)
Players.PlayerRemoving:Connect(function(player) showing[player] = nil end)
