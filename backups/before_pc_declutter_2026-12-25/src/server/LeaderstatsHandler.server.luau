-- The numbers next to a player's name, and saving the gold. (Nectar is saved by QuestService, which also writes it in here.)
-- SaveOff = the garden could not be loaded, nothing of this visit is saved (GardenService)
-- Attributes on the player: GoldReady = loading is over; RealGold = the true amount while dev mode shows play money (set by GardenService)

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local START = 150 -- Enough starting money to buy your first Common Seed Pack!

local store
pcall(function() store = DataStoreService:GetDataStore("PlantBattles_Gold_v1") end)
local purse = {} -- [player] = { gold = IntValue, canSave, saved }

local function amount(plr, gold)
	return plr:GetAttribute("DevMode") and plr:GetAttribute("RealGold") or gold.Value
end

local function load(plr, p)
	local ok, saved = false, nil
	for try = 1, 4 do
		ok, saved = pcall(function() return store:GetAsync("User_" .. plr.UserId) end)
		if ok or not plr.Parent then break end
		task.wait(try * 2)
	end
	if purse[plr] ~= p then return end -- already gone again
	if ok then
		if type(saved) == "number" and saved == saved then
			local more = math.max(0, math.floor(saved)) - START -- what came in or was spent while loading stays
			if plr:GetAttribute("DevMode") then
				plr:SetAttribute("RealGold", math.max(0, (plr:GetAttribute("RealGold") or START) + more))
			else
				p.gold.Value = math.max(0, p.gold.Value + more)
			end
			p.saved = math.floor(saved)
		end
		p.canSave = true -- never write over something that could not be read
	else
		warn("[Leaderstats] could not load the gold of " .. plr.UserId .. ": " .. tostring(saved))
	end
	plr:SetAttribute("GoldReady", true)
end

local function save(plr)
	local p = purse[plr]
	if not p or not p.canSave or plr:GetAttribute("SaveOff") or amount(plr, p.gold) == p.saved then return end
	local now
	local ok, err = pcall(function()
		store:UpdateAsync("User_" .. plr.UserId, function()
			now = amount(plr, p.gold) -- read at the last moment, so an older amount never lands on top of a newer one
			return now, { plr.UserId }
		end)
	end)
	if ok then p.saved = now else warn("[Leaderstats] could not save gold: " .. tostring(err)) end
end

local function onPlayerAdded(player)
	if purse[player] then return end
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local gold = Instance.new("IntValue")
	gold.Name = "Gold"
	gold.Value = START
	gold.Parent = leaderstats

	local nectar = Instance.new("IntValue")
	nectar.Name = "Nectar"
	nectar.Value = player:GetAttribute("NectarJar") or 0
	nectar.Parent = leaderstats

	local seeds = Instance.new("IntValue")
	seeds.Name = "Seeds"
	seeds.Value = 0
	seeds.Parent = leaderstats

	local inv = Instance.new("Folder")
	inv.Name = "Inventory"
	inv.Parent = player

	local packs = Instance.new("IntValue")
	packs.Name = "PlantPacks"
	packs.Value = 0
	packs.Parent = inv

	purse[player] = { gold = gold, canSave = false }
	load(player, purse[player])
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, p) end
Players.PlayerRemoving:Connect(function(plr)
	save(plr)
	purse[plr] = nil
end)
game:BindToClose(function()
	local left = 0
	for plr in pairs(purse) do
		left += 1
		task.spawn(function() save(plr) left -= 1 end)
	end
	while left > 0 do task.wait() end
end)
task.spawn(function()
	while true do
		task.wait(120)
		for plr in pairs(purse) do task.spawn(save, plr) end
	end
end)
