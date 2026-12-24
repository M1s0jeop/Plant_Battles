-- SkinHandler: buying and wearing plant skins. What there is stands in PlantSkins, what somebody has is kept and saved by QuestService.
-- SkinRemotes.Get()            -> { plants = { names you own }, owned, worn }, or nil while still loading
-- SkinRemotes.Pick(plant, id)  -> the same again; buys the skin first if you do not have it. id = false: the ordinary look
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Skins = require(RS:WaitForChild("PlantSkins"))
local Prog = require(RS:WaitForChild("PlantProgression"))
local remotes = RS:WaitForChild("SkinRemotes")
local START_PLANT = "Vine Plant" -- everybody starts with its first ability
local busy = {}

local function plantsOf(plr) -- planted, or a seed in the bag
	local have = { [START_PLANT] = true }
	for _, pl in ipairs(_G.GetPlayerPlants and _G.GetPlayerPlants(plr) or {}) do have[pl.plant] = true end
	for name, n in pairs(_G.GetPlayerSeeds and _G.GetPlayerSeeds(plr) or {}) do if n > 0 then have[name] = true end end
	local list = {}
	for name in pairs(have) do if Prog.PLANTS[name] then list[#list + 1] = name end end
	local rank = { Common = 1, Rare = 2, Legendary = 3 }
	table.sort(list, function(a, b)
		local sa, sb = Skins.Skins[a] ~= nil, Skins.Skins[b] ~= nil
		if sa ~= sb then return sa end -- those with skins first
		local ra, rb = rank[Prog.PLANTS[a].rarity] or 9, rank[Prog.PLANTS[b].rarity] or 9
		if ra ~= rb then return ra < rb end
		return a < b
	end)
	return list, have
end
local function view(plr)
	local s = _G.SkinData and _G.SkinData(plr)
	if not s then return end
	return { plants = plantsOf(plr), owned = s.owned, worn = s.worn }
end

remotes:WaitForChild("Get").OnServerInvoke = view
remotes:WaitForChild("Pick").OnServerInvoke = function(plr, plant, id)
	local s = _G.SkinData and _G.SkinData(plr)
	if not s or type(plant) ~= "string" or busy[plr] then return end
	local _, have = plantsOf(plr)
	if not have[plant] then return view(plr) end
	busy[plr] = true
	if not id then
		s.worn[plant] = nil
	elseif type(id) == "string" then
		local skin = Skins.find(plant, id)
		if skin then
			s.owned[plant] = s.owned[plant] or {}
			local mine = table.find(s.owned[plant], id)
			if not mine and _G.SkinPaid(plr, skin.price) then
				table.insert(s.owned[plant], id)
				mine = true
			end
			if mine then s.worn[plant] = id end
		end
	end
	_G.SkinChanged(plr)
	if _G.SyncGarden then _G.SyncGarden(plr) end -- the plants in the garden change at once
	busy[plr] = nil
	return view(plr)
end
Players.PlayerRemoving:Connect(function(plr) busy[plr] = nil end)
