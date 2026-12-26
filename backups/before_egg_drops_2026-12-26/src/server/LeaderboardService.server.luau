-- LeaderboardService: the best players of all time, one ordered data store for each list in TopLists.
--   _G.TopAdd(player, list, amount)   something was achieved. Dev mode does not count.
-- Only what was added since the last save is written (IncrementAsync), so two servers can never overwrite each other.
-- The key is the player's UserId and the value one whole number, so Roblox's own Global tab could read these stores as well.
-- For testing in Studio: the attribute TestStore on this script writes to separate stores, also while SaveOff keeps the real save untouched.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UserService = game:GetService("UserService")
local DataStoreService = game:GetService("DataStoreService")
local TopLists = require(RS:WaitForChild("TopLists"))
local Sync = RS:WaitForChild("TopRemotes"):WaitForChild("Sync")

local READ_EVERY, SAVE_EVERY, KEEP = 120, 120, 50
local suffix = game:GetService("RunService"):IsStudio() and script:GetAttribute("TestStore") and "_Test" or ""
local stores, best = {}, {} -- best: [list] = { { id, v }, … } as it was last read
for _, list in ipairs(TopLists.Order) do
	best[list] = {}
	pcall(function() stores[list] = DataStoreService:GetOrderedDataStore("PlantBattles_Top_" .. list .. "_v1" .. suffix) end)
end
local mine = {} -- [player] = { [list] = { saved = total in the store (nil: not known yet), plus = came on top since } }
local dirty, writing = true, 0

function _G.TopAdd(plr, list, n)
	local m = mine[plr] and mine[plr][list]
	if not m or type(n) ~= "number" or not (n > 0 and n < 1e7) or plr:GetAttribute("DevMode") then return end
	m.plus += n
	dirty = true
end

------------------------------------------------------------ saving
local function push(plr, list, m, always) -- always: also without anything new, which reads the total and starts the entry of somebody new
	local n = math.floor(m.plus)
	if not stores[list] or m.busy or plr:GetAttribute("SaveOff") and suffix == "" or n < 1 and not always then return end
	m.busy = true
	m.plus -= n
	m.saved = m.saved and m.saved + n
	writing += 1
	local ok, total = pcall(function() return stores[list]:IncrementAsync(tostring(plr.UserId), n) end)
	writing -= 1
	m.busy = false
	if ok then
		m.saved = total
	else
		m.plus += n -- goes along with the next one
		m.saved = m.saved and m.saved - n
		warn("[Leaderboards] could not save " .. list .. ": " .. tostring(total))
	end
	dirty = true
	return ok
end
local function saveAll(plr, always)
	for list, m in pairs(mine[plr] or {}) do task.spawn(push, plr, list, m, always) end
end

------------------------------------------------------------ reading the best and their names
local names = {}
local function read(list)
	local ok, page = pcall(function() return stores[list]:GetSortedAsync(false, KEEP, 1):GetCurrentPage() end)
	if not ok then warn("[Leaderboards] could not read " .. list .. ": " .. tostring(page)) return end
	local new, ask = {}, {}
	for _, e in ipairs(page) do
		local id = tonumber(e.key)
		if id then
			new[#new + 1] = { id = id, v = e.value }
			if not names[id] and id > 0 then ask[#ask + 1] = id end
		end
	end
	if #ask > 0 then
		local got, infos = pcall(function() return UserService:GetUserInfosByUserIdsAsync(ask) end)
		for _, i in ipairs(got and infos or {}) do names[i.Id] = i.DisplayName end
	end
	best[list] = new
	dirty = true
end

------------------------------------------------------------ putting it together: the saved best, with today's fresh numbers of everybody who is here
local lists, own, sent = {}, {}, {}
local function build()
	for _, list in ipairs(TopLists.Order) do
		local rows, here = {}, {}
		for plr, all in pairs(mine) do
			local m = all[list]
			if m.saved then
				here[plr.UserId] = plr
				local v = m.saved + math.floor(m.plus)
				own[plr][list] = { v = v }
				if v > 0 then rows[#rows + 1] = { id = plr.UserId, v = v } end
			end
		end
		for _, e in ipairs(best[list]) do if not here[e.id] then rows[#rows + 1] = e end end
		table.sort(rows, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.id < b.id end)
		local out = {}
		for i, e in ipairs(rows) do
			local plr = here[e.id]
			if plr and i <= KEEP then own[plr][list].rank = i end
			if i <= TopLists.SHOWN then out[i] = { id = e.id, name = plr and plr.DisplayName or names[e.id] or "Gardener", v = e.v } end
		end
		lists[list] = out
	end
end
local function send(plr, all)
	Sync:FireClient(plr, all and lists or nil, own[plr])
end
task.spawn(function()
	local HttpService = game:GetService("HttpService")
	while true do
		task.wait(3)
		if dirty then
			dirty = false
			build()
			local text = HttpService:JSONEncode(lists)
			local new = text ~= sent.lists
			sent.lists = text
			for plr in pairs(mine) do
				local me = HttpService:JSONEncode(own[plr])
				if new or me ~= sent[plr] then send(plr, new) end
				sent[plr] = me
			end
		end
	end
end)
task.spawn(function()
	while true do
		for _, list in ipairs(TopLists.Order) do if stores[list] then read(list) end end -- one after the other
		task.wait(READ_EVERY)
	end
end)
task.spawn(function()
	while true do
		task.wait(SAVE_EVERY)
		for plr, all in pairs(mine) do
			local unread = false
			for _, m in pairs(all) do unread = unread or not m.saved end
			saveAll(plr, unread)
		end
	end
end)

------------------------------------------------------------ coming and going
local function join(plr)
	if mine[plr] then return end
	names[plr.UserId] = plr.DisplayName
	local all = {}
	for _, list in ipairs(TopLists.Order) do all[list] = { plus = 0 } end
	own[plr], mine[plr] = {}, all
	saveAll(plr, true)
end
Players.PlayerAdded:Connect(join)
for _, p in ipairs(Players:GetPlayers()) do join(p) end
Players.PlayerRemoving:Connect(function(plr)
	for list, m in pairs(mine[plr] or {}) do
		task.spawn(function()
			writing += 1
			while m.busy do task.wait() end -- a save that is still on its way
			push(plr, list, m)
			writing -= 1
		end)
	end
	mine[plr], own[plr], sent[plr] = nil, nil, nil
	dirty = true
end)
game:BindToClose(function()
	for plr in pairs(mine) do saveAll(plr) end
	task.wait()
	while writing > 0 do task.wait() end
end)
local asked = {}
Sync.OnServerEvent:Connect(function(plr) -- a screen that is ready asks for it
	if not own[plr] or os.clock() - (asked[plr.UserId] or -9) < 1 then return end
	asked[plr.UserId] = os.clock()
	send(plr, true)
end)

print("LeaderboardService loaded")
