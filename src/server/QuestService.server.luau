-- QuestService: counts quests, hands out the rewards and saves both. What the quests are is written in ReplicatedStorage.Quests.
-- Other scripts report what happened:
--   _G.QuestEvent(player, kind, amount, info)     something a quest may count
--   _G.QuestHit(player, model, damage, humanoid)  who helps with a fight, and since when a boss is being fought
--   _G.QuestKill(model, humanoid, lastHitter)     everybody who did at least a fifth of the damage gets it, not only the last hit
--   _G.QuestGarden(player)                        something changed in the garden
-- It also keeps the nectar and the plant skins, because they are saved together (what is bought can never get apart from what was paid):
--   _G.AddNectar(player, amount, why, position)   position: where the drops fly from on the player's screen
--   _G.SkinData(player)                           { owned = { [plant] = { id, … } }, worn = { [plant] = id } }, changed by SkinHandler
--   _G.SkinPaid(player, price)                    takes the nectar and saves, false if there is not enough
-- and the main weapons with their eggs, for the same reason (WeaponHandler, WeaponRules):
--   _G.WeaponData(player)                         { owned = { id, … }, worn = id, eggs = { [egg] = how many } }
--   _G.WeaponChanged(player, now)                 tell everybody; now: save at once
--   _G.AddEgg(player, egg, position, quiet)       position: where it flies from on the player's screen
-- and the level with everything upgrade points were put into (LevelService, Upgrades):
--   _G.AddXP(player, amount)                      levels up and hands out what a level gives
--   _G.LevelData(player)                          { xp, up = { [id] = { a, b, c } } }, changed by LevelService
--   _G.Points(player)                             upgrade points left
-- Also here: the Surprise Pod (Quests.Pod, drawn by PodClient) and whether Pip still shows the player around (GuideClient).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Analytics = game:GetService("AnalyticsService")
local inStudio = game:GetService("RunService"):IsStudio()

local Quests = require(RS:WaitForChild("Quests"))
local Prog = require(RS:WaitForChild("PlantProgression"))
local Up = require(RS:WaitForChild("Upgrades"))
local Skins = require(RS:WaitForChild("PlantSkins"))
local Weapons = require(RS:WaitForChild("WeaponRules"))
local EggEvent = RS:WaitForChild("WeaponRemotes"):WaitForChild("Egg")
local remotes = RS:WaitForChild("QuestRemotes")
local Drops = remotes:WaitForChild("Nectar")
local LevelUp = remotes:WaitForChild("LevelUp")
local Sync, Claim, Dev = remotes:WaitForChild("Sync"), remotes:WaitForChild("Claim"), remotes:WaitForChild("DevFinish")

local store
pcall(function() store = DataStoreService:GetDataStore("PlantBattles_Quests_v1") end)

local CHAINS = { "First", "Hunt", "Grow", "Turf" }
local BOSS_NECTAR = { Ice = 30, Void = 40 } -- smaller monsters: 1 to 3, by how much they can take
local PLAY_NECTAR = 9999 -- dev mode
local HELPED = 0.2 -- share of the health you have to take for a kill to count when somebody else ends it
local data, canSave, snapshots, dirty = {}, {}, {}, {}
local lastGold, questGold = {}, {}
local lastParry = setmetatable({}, { __mode = "k" })

-- How far new players get, for Creator Hub > Analytics > Funnels. 1 = joined, 2 to 9 = the eight first quests, 10 = the chest
local function reached(plr, step, name)
	if inStudio or plr:GetAttribute("DevMode") then return end
	pcall(function() Analytics:LogOnboardingFunnelStepEvent(plr, step, name) end)
end

------------------------------------------------------------ one player's progress
local function fresh()
	local d = { v = 2, nectar = 0, done = 0, chest = false, skins = { owned = {}, worn = {} }, weapons = { owned = { Weapons.START }, worn = Weapons.START, eggs = {} }, lvl = { xp = 0, up = {} } }
	for _, c in ipairs(CHAINS) do d[c] = { s = 1, p = { v = 0 }, n = { v = 0 } } end -- step, progress, what already counts for the step after it
	return d
end
local function copy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = copy(v) end
	return c
end
local function quest(chain, step)
	if chain == "First" then return Quests.First.steps[step] end
	return Quests.at(chain, step)
end
local function open(d, chain) -- can this chain be worked on?
	if chain == "First" then return Quests.First.steps[d.First.s] ~= nil end
	return d.chest
end
local function finished(q, p) return p.v >= q.need end

local function gardenOf(plr)
	local plants = _G.GetPlayerPlants and _G.GetPlayerPlants(plr)
	if not plants then return end
	local g = { claimed = _G.GetPlayerGarden(plr) ~= nil, plants = {} }
	for _, pl in ipairs(plants) do
		local info = Prog.PLANTS[pl.plant]
		g.plants[#g.plants + 1] = { tier = Prog.tierForGrowth(pl.plant, pl.growth or 0), rarity = info and info.rarity or "Common" }
	end
	return g
end
local function byState(q, p, g)
	if not Quests.STATE[q.kind] or finished(q, p) then return false end
	local v = math.min(q.need, Quests.state(q, g))
	if v <= p.v then return false end
	p.v = v
	return true
end
local function count(q, p, kind, n, info)
	if Quests.STATE[q.kind] or finished(q, p) then return false end
	local add, set, key = Quests.worth(q, kind, n, info)
	if key and add > 0 then
		p.set = p.set or {}
		if p.set[key] then return false end
		p.set[key] = true
	end
	local v = math.min(q.need, set and math.max(p.v, set) or p.v + add)
	if v == p.v then return false end
	p.v = v
	return true
end

------------------------------------------------------------ the day's three
local function today() return math.floor(os.time() / 86400) end
local function rollDay(plr, d)
	local rng = Random.new(plr.UserId % 1000003 + today() * 7919)
	local day = { day = today(), ids = {}, q = {}, chest = false }
	for i, list in ipairs(Quests.Daily) do
		day.ids[i] = list[rng:NextInteger(1, #list)].id
		day.q[i] = { p = { v = 0 }, got = false }
	end
	d.Daily = day
end

------------------------------------------------------------ telling the player
local function view(plr, d)
	local out = { nectar = d.nectar, done = d.done, chest = d.chest, dev = plr:GetAttribute("DevMode") == true, pip = d.pip, pod = d.pod }
	for _, c in ipairs(CHAINS) do out[c] = { s = d[c].s, v = d[c].p.v, set = d[c].p.set } end
	if d.Daily and d.chest then
		out.Daily = { ids = d.Daily.ids, chest = d.Daily.chest, ends = (d.Daily.day + 1) * 86400, q = {} }
		for i, q in ipairs(d.Daily.q) do out.Daily.q[i] = { v = q.p.v, set = q.p.set, got = q.got } end
	end
	return out
end
local function dress(plr, d) -- everybody can read what somebody wears (PlantSkins.of)
	for plant in pairs(Skins.Skins) do
		local id = d.skins.worn[plant]
		plr:SetAttribute(Skins.attribute(plant), id and Skins.find(plant, id) and id or nil)
	end
	local w, n = d.weapons, 0
	for _, e in ipairs(Weapons.EGG_ORDER) do n += w.eggs[e] or 0 end
	local mine = Weapons.Weapons[w.worn] and (table.find(w.owned, w.worn) or plr:GetAttribute("DevMode"))
	plr:SetAttribute("Weapon", mine and w.worn or Weapons.START)
	plr:SetAttribute("EggCount", n)
	plr:SetAttribute("MenusHidden", d.menus or "") -- Drawer
end
local function points(d)
	local n = Up.points((Up.at(d.lvl.xp))) + (d.lvl.play or 0)
	for _, u in pairs(d.lvl.up) do n -= u[1] + u[2] + u[3] end
	return n
end
local function dressLevel(plr, d) -- everybody can read it (Upgrades.lv)
	local level, xp, need = Up.at(d.lvl.xp)
	plr:SetAttribute("LevelXP", xp)
	plr:SetAttribute("LevelNeed", need)
	plr:SetAttribute("Level", level)
	plr:SetAttribute("UpPoints", points(d))
	for id in pairs(Up.Rows) do
		local u = d.lvl.up[id]
		local gift = _G.PlantGift and _G.PlantGift(plr, id) or "" -- a Mega or Tiny plant (GardenService)
		plr:SetAttribute(Up.key(id), (u or gift ~= "") and (u and string.format("%d%d%d", u[1], u[2], u[3]) or "000") .. gift or nil)
	end
end
local function changed(plr)
	if dirty[plr] then return end
	dirty[plr] = true
	task.delay(0.15, function()
		dirty[plr] = nil
		local d = data[plr]
		if not d or not plr.Parent then return end
		plr:SetAttribute("NectarJar", d.nectar)
		plr:SetAttribute("Newcomer", not d.chest or nil) -- creatures hit half as hard until the first chapter is done
		local stat = plr:FindFirstChild("leaderstats") and plr.leaderstats:FindFirstChild("Nectar")
		if stat then stat.Value = d.nectar end
		dress(plr, d)
		dressLevel(plr, d)
		Sync:FireClient(plr, view(plr, d))
	end)
end

function _G.AddNectar(plr, n, why, at)
	local d = data[plr]
	if not d or not n or n <= 0 then return end
	d.nectar += n
	if _G.TopAdd then _G.TopAdd(plr, "nectar", n) end -- leaderboard
	Drops:FireClient(plr, n, why, at)
	changed(plr)
end

function _G.WeaponData(plr) return data[plr] and data[plr].weapons end
function _G.AddEgg(plr, egg, at, quiet)
	local d = data[plr]
	if not d or not Weapons.Eggs[egg] then return end
	d.weapons.eggs[egg] = (d.weapons.eggs[egg] or 0) + 1
	if not quiet then EggEvent:FireClient(plr, egg, at) end
	changed(plr)
end

local function refreshGarden(plr)
	local d = data[plr]
	local g = d and gardenOf(plr)
	if not g then return end
	local hit = false
	for _, c in ipairs(CHAINS) do
		if open(d, c) then hit = byState(quest(c, d[c].s), d[c].p, g) or hit end
	end
	if hit then changed(plr) end
end

function _G.QuestEvent(plr, kind, n, info)
	local d = data[plr]
	if not d then return end
	n, info = n or 1, info or {}
	if kind == "parry" then -- something that touches you all the time is still only one parry
		local now = os.clock()
		if now - (lastParry[plr] or -9) < 0.8 then return end
		lastParry[plr] = now
	end
	local hit = false
	for _, c in ipairs(CHAINS) do
		if open(d, c) then
			local q = quest(c, d[c].s)
			if not finished(q, d[c].p) then
				hit = count(q, d[c].p, kind, n, info) or hit
			else -- done but not collected yet: it already counts for the next one, so nothing you do is wasted
				local after = quest(c, d[c].s + 1)
				if after then count(after, d[c].n, kind, n, info) end
			end
		end
	end
	if d.Daily and d.chest then
		for i, id in ipairs(d.Daily.ids) do
			local q = Quests.byId[id]
			if q and not d.Daily.q[i].got then hit = count(q, d.Daily.q[i].p, kind, n, info) or hit end
		end
	end
	local xp = Up.xpFor(kind, n, info)
	if xp > 0 then _G.AddXP(plr, xp) end
	if hit then changed(plr) end
end
_G.QuestGarden = refreshGarden

------------------------------------------------------------ fights: who helped, and how long a boss has been fought
local fights = setmetatable({}, { __mode = "k" }) -- model -> { start, by = { [player] = damage } }
local function clearClocks(f) for plr in pairs(f.by) do plr:SetAttribute("QuestClock", nil) end end
local function timed(d, who) -- is the player on a "slay it within" quest for this boss?
	if not d or not d.chest then return false end
	local q = quest("Hunt", d.Hunt.s)
	return q.within and table.find(q.who, who) and not finished(q, d.Hunt.p)
end
function _G.QuestHit(plr, model, damage, hum)
	local f = fights[model]
	if not f or hum.Health + damage >= hum.MaxHealth - 0.5 then -- it was unhurt until now
		if f then clearClocks(f) end
		f = { start = workspace:GetServerTimeNow(), by = {}, hum = hum }
		fights[model] = f
	end
	f.by[plr] = (f.by[plr] or 0) + damage
	local boss = model:GetAttribute("BossKind")
	if boss and timed(data[plr], boss) then plr:SetAttribute("QuestClock", f.start) end
end
function _G.QuestKill(model, hum, last)
	local boss, who = model:GetAttribute("BossKind"), model:GetAttribute("Critter") or model:GetAttribute("MobType")
	local f = fights[model]
	fights[model] = nil
	if f then clearClocks(f) end
	if not boss and not who or model:GetAttribute("Fled") then return end
	local rush = model:GetAttribute("Rush") -- from a mob rush: "Small" ones do not drop nectar or eggs one by one, MobRush pays for them all together
	local lucky = {}
	if last and not model:GetAttribute("Boomed") then lucky[last] = true end -- a Fuseling that blew itself up is nobody's work
	for plr, dmg in pairs(f and f.by or {}) do if plr.Parent and dmg >= hum.MaxHealth * (rush == "Giant" and 0.05 or HELPED) then lucky[plr] = true end end
	local pay = boss and (BOSS_NECTAR[boss] or 30) or math.clamp(math.floor(hum.MaxHealth / 60 + 0.5), 1, 3)
	local body = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	for plr in pairs(lucky) do
		if rush and _G.RushKill then _G.RushKill(plr, rush) end
		if rush ~= "Small" and (boss or hum.MaxHealth >= 40 or math.random() < 0.5) then _G.AddNectar(plr, pay, "kill", body and body.Position) end -- the tiny ones only every other time
		local egg = not boss and rush ~= "Small" and hum.MaxHealth >= 40 and Weapons.pick(Weapons.Drops.creature) -- the egg of a boss lies on the ground for everybody (EggDrops)
		if egg then _G.AddEgg(plr, egg, body and body.Position) end
		_G.AddXP(plr, boss and Up.XP.boss or Up.xpKill(hum.MaxHealth))
		if boss then
			_G.QuestEvent(plr, "boss", 1, { who = boss, seconds = f and workspace:GetServerTimeNow() - f.start or 0 })
		else
			_G.QuestEvent(plr, "kill", 1, { who = who })
		end
	end
end
task.spawn(function()
	while true do
		task.wait(1)
		for model, f in pairs(fights) do -- a boss that healed up starts the clock over
			if not model.Parent or f.hum.Health >= f.hum.MaxHealth then clearClocks(f) fights[model] = nil end
		end
	end
end)

------------------------------------------------------------ rewards
local function give(plr, d, r)
	local out = { gold = r.gold, nectar = r.nectar, pack = r.pack, egg = r.egg }
	local gold = plr:FindFirstChild("leaderstats") and plr.leaderstats:FindFirstChild("Gold")
	if r.gold and gold then
		questGold[plr] = (questGold[plr] or 0) + r.gold -- so it does not count as earned
		gold.Value += r.gold
	end
	if r.nectar then
		d.nectar += r.nectar
		if _G.TopAdd then _G.TopAdd(plr, "nectar", r.nectar) end
	end
	if r.pack then _G.AddPack(plr, r.pack, 1) end
	if r.egg then _G.AddEgg(plr, r.egg, nil, true) end
	return out
end
function _G.LevelData(plr) return data[plr] and data[plr].lvl end
function _G.Points(plr) return data[plr] and points(data[plr]) or 0 end
function _G.LevelChanged(plr)
	if not data[plr] then return end
	dressLevel(plr, data[plr])
	changed(plr)
end
function _G.AddXP(plr, n)
	local d = data[plr]
	if not d or not (n > 0) then return end
	local before = Up.at(d.lvl.xp)
	d.lvl.xp += math.floor(n + 0.5)
	local after = Up.at(d.lvl.xp)
	for level = before + 1, after do
		local r = Up.reward(level)
		give(plr, d, r)
		LevelUp:FireClient(plr, level, r)
	end
	if after > before then
		dressLevel(plr, d)
		task.delay(1, _G.QuestSave, plr)
	end
	changed(plr)
end
local function collect(plr, d, slot)
	if slot == "Chest" then
		if d.chest or open(d, "First") then return end
		d.chest = true
		reached(plr, #Quests.First.steps + 2, "First chapter done")
		rollDay(plr, d)
		return give(plr, d, Quests.First.chest)
	elseif slot == "Pod" then
		local pod = d.pod
		if os.time() < pod.ready or not _G.GetPlayerGarden(plr) then return end
		local r = Quests.Pod[Quests.podDay(pod.n)]
		pod.n, pod.ready = pod.n + 1, os.time() + Quests.POD_TIME
		if not inStudio then pcall(function() Analytics:LogCustomEvent(plr, "PodOpened", pod.n) end) end
		task.delay(1, _G.QuestSave, plr)
		return give(plr, d, r)
	elseif table.find(CHAINS, slot) then
		if not open(d, slot) then return end
		local c = d[slot]
		local q = quest(slot, c.s)
		if not finished(q, c.p) then return end
		if slot == "First" then reached(plr, c.s + 1, q.title) end
		c.s, c.p, c.n = c.s + 1, c.n, { v = 0 }
		d.done += 1
		return give(plr, d, q.reward)
	elseif d.Daily and d.chest then
		local day = d.Daily
		if slot == "DailyChest" then
			for _, e in ipairs(day.q) do if not e.got then return end end
			if day.chest then return end
			day.chest = true
			return give(plr, d, Quests.DailyChest)
		end
		local i = tonumber(string.match(slot, "^Day([123])$"))
		local q = i and Quests.byId[day.ids[i]]
		if not q or day.q[i].got or not finished(q, day.q[i].p) then return end
		day.q[i].got = true
		d.done += 1
		return give(plr, d, q.reward)
	end
end
Claim.OnServerInvoke = function(plr, slot)
	local d = data[plr]
	if not d or type(slot) ~= "string" or not gardenOf(plr) then return end -- without a loaded garden a pack would get lost
	local got = collect(plr, d, slot)
	if got then
		_G.AddXP(plr, Up.XP[slot] or slot:match("^Day%d") and Up.XP.day or Up.XP.quest)
		refreshGarden(plr)
		changed(plr)
	end
	return got
end

local function newDay(plr, d) -- what was finished but not collected is paid out, nobody loses anything overnight
	if not d.chest or d.Daily and d.Daily.day == today() then return end
	if d.Daily then
		if not gardenOf(plr) then return end
		for i = 1, #Quests.Daily do collect(plr, d, "Day" .. i) end
		collect(plr, d, "DailyChest")
	end
	rollDay(plr, d)
	changed(plr)
end

------------------------------------------------------------ gold that was earned: every plus that did not come from a quest
local function watchGold(plr)
	local gold = plr:WaitForChild("leaderstats", 20)
	gold = gold and gold:WaitForChild("Gold", 20)
	if not gold then return end
	while not plr:GetAttribute("GoldReady") do -- the gold you come back with is not earned
		if not plr.Parent then return end
		task.wait(0.2)
	end
	lastGold[plr], questGold[plr] = gold.Value, 0
	gold.Changed:Connect(function(v)
		local plus = v - (lastGold[plr] or v)
		lastGold[plr] = v
		if plus <= 0 or plus > 50000 then return end -- the dev mode hands out a million
		local ours = math.min(plus, questGold[plr] or 0)
		questGold[plr] = (questGold[plr] or 0) - ours
		if plus > ours then _G.QuestEvent(plr, "gold", plus - ours) end
	end)
end

------------------------------------------------------------ saving
local function load(plr)
	local key, ok, saved = "User_" .. plr.UserId, false, nil
	for try = 1, 4 do
		ok, saved = pcall(function() return store:GetAsync(key) end)
		if ok or not plr.Parent then break end
		task.wait(try * 2)
	end
	if not plr.Parent then return end
	canSave[plr] = ok -- never write over something that could not be read
	if not ok then warn("[QuestService] could not load quests of " .. plr.UserId .. ": " .. tostring(saved)) end
	local d = fresh()
	if type(saved) == "table" then
		for k, v in pairs(saved) do d[k] = v end
		if not saved.lvl and (d.done > 0 or d.chest) then -- 2026-12-26: whoever played before there were levels keeps all slots, and gets the points for what is done
			local steps = d.chest and #Quests.First.steps or math.min(d.done, #Quests.First.steps)
			d.lvl = { up = {}, xp = math.max(Up.total(Up.KEEP), steps * Up.XP.First + (d.done - steps) * Up.XP.quest + (d.chest and Up.XP.Chest or 0)) }
		end
	end
	d.lvl.up = d.lvl.up or {}
	if d.v < 2 then -- 2026-12-25: opening a pack moved from the seventh to the second place. Nobody has to do anything twice
		local was = d.First.s
		d.First.s = ({ 1, 3, 4, 5, 6, 7, 8 })[was] or was
		d.First.n = { v = 0 }
		if was == 7 then d.First.p = { v = 0 } end
		d.v = 2
	end
	d.pod = d.pod or { n = 0, ready = os.time() + Quests.POD_TIME }
	if ok and saved == nil then reached(plr, 1, "Joined") end
	d.skins.owned, d.skins.worn = d.skins.owned or {}, d.skins.worn or {}
	local w = d.weapons
	w.owned, w.eggs = w.owned or { Weapons.START }, w.eggs or {}
	if not table.find(w.owned, Weapons.START) then table.insert(w.owned, 1, Weapons.START) end
	if not w.gift then -- everybody's first egg
		w.gift = true
		w.eggs.Speckled = (w.eggs.Speckled or 0) + 1
	end
	data[plr] = d
end
local function save(plr)
	local d = snapshots[plr] or data[plr]
	if not d or not canSave[plr] or plr:GetAttribute("SaveOff") then return end -- SaveOff: the garden could not be loaded
	d = copy(d)
	local ok, err = pcall(function() store:UpdateAsync("User_" .. plr.UserId, function() return d, { plr.UserId } end) end)
	if not ok then warn("[QuestService] could not save: " .. tostring(err)) end
end

_G.QuestSave = save

function _G.SkinData(plr) return data[plr] and data[plr].skins end
function _G.SkinChanged(plr) if data[plr] then dress(plr, data[plr]) changed(plr) end end
function _G.WeaponChanged(plr, now)
	if not data[plr] then return end
	dress(plr, data[plr])
	changed(plr)
	if now then task.delay(1, save, plr) end
end
function _G.SkinPaid(plr, price)
	local d = data[plr]
	if not d or d.nectar < price then return false end
	d.nectar -= price
	changed(plr)
	task.delay(1, save, plr)
	return true
end

local function join(plr)
	task.spawn(watchGold, plr)
	load(plr)
	if not data[plr] then return end
	changed(plr)
	local function devMode() -- playing around in dev mode leaves the real progress alone
		if plr:GetAttribute("DevMode") then
			if not snapshots[plr] then
				snapshots[plr] = copy(data[plr])
				data[plr].nectar = PLAY_NECTAR
				data[plr].weapons.eggs = { Speckled = 9, Meadow = 9, Golden = 9 }
				data[plr].lvl.xp, data[plr].lvl.play = math.max(data[plr].lvl.xp, Up.total(30)), 700 -- enough for everything
			end
		elseif snapshots[plr] then
			data[plr], snapshots[plr] = snapshots[plr], nil
			task.delay(0.5, refreshGarden, plr)
		end
		changed(plr)
	end
	plr:GetAttributeChangedSignal("DevMode"):Connect(devMode)
	for _ = 1, 40 do if gardenOf(plr) then break end task.wait(0.25) end
	if not data[plr] then return end
	newDay(plr, data[plr])
	refreshGarden(plr)
	devMode()
end
Players.PlayerAdded:Connect(join)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(join, p) end
Players.PlayerRemoving:Connect(function(plr)
	save(plr)
	data[plr], canSave[plr], snapshots[plr], lastGold[plr], questGold[plr] = nil, nil, nil, nil, nil
end)
game:BindToClose(function()
	local left = 0
	for _, p in ipairs(Players:GetPlayers()) do
		left += 1
		task.spawn(function() save(p) left -= 1 end)
	end
	while left > 0 do task.wait() end
end)
Sync.OnServerEvent:Connect(function(plr) if data[plr] then changed(plr) end end) -- a screen that is ready asks for it

-- Pip: "on" and "off" are remembered, "broke" asks for help: no pack, no seed and not enough gold to buy one would be the end of the tutorial
remotes:WaitForChild("Pip").OnServerEvent:Connect(function(plr, what, left, right)
	local d = data[plr]
	if not d then return end
	if what == "menus" then -- which buttons are pushed off the screen
		d.menus = (left == true and "L" or "") .. (right == true and "R" or "")
		if snapshots[plr] then snapshots[plr].menus = d.menus end
		return
	end
	if what == "on" or what == "off" then
		d.pip = what
		changed(plr)
	elseif what == "broke" and (d.First.s == 2 or d.First.s == 3) and d.First.p.v < 1 and _G.HasNothingToPlant(plr) then
		local gold = plr:FindFirstChild("leaderstats") and plr.leaderstats:FindFirstChild("Gold")
		for _, r in ipairs(Prog.PACK_ORDER) do if (plr:GetAttribute("Pack" .. r) or 0) > 0 then return end end
		if gold and gold.Value < Prog.PACKS.Common.price then _G.AddPack(plr, "Common", 1) end
	end
end)

-- dev mode only: finish what is being worked on, to look at everything quickly
Dev.OnServerEvent:Connect(function(plr, slot)
	local d = data[plr]
	if not d or not plr:GetAttribute("DevMode") or type(slot) ~= "string" then return end
	if slot == "Pod" then
		d.pod.ready = os.time()
	elseif table.find(CHAINS, slot) and open(d, slot) then
		d[slot].p.v = quest(slot, d[slot].s).need
	elseif d.Daily and string.match(slot, "^Day[123]$") then
		local i = tonumber(slot:sub(4))
		d.Daily.q[i].p.v = Quests.byId[d.Daily.ids[i]].need
	end
	changed(plr)
end)

task.spawn(function()
	local t = 0
	while true do
		task.wait(20)
		t += 1
		for plr, d in pairs(data) do
			newDay(plr, d)
			if t % 6 == 0 then task.spawn(save, plr) end
		end
	end
end)

print("QuestService loaded")
