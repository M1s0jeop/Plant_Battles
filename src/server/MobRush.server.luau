-- MobRush: every few minutes one place on the map is swarmed. Three waves of small creatures, then a giant one. Together with whoever is there
-- you beat as many as you can; at the end everybody gets nectar for their own kills, and a seed pack for hitting the giant.
-- The creatures themselves (their brains, the jump of the giant) are in BiomeMobs, their looks in CritterClient, the words and the marker in BloomHUD.
-- What everybody can read: Map.MobRush with the attributes
--   State (nil, "Soon", "Fight", "Giant"), At, Ends (server time), Area, Icon (kind of creature), Wave, Left, Color
-- Player attribute RushKills while a rush is on

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Bloom = require(RS:WaitForChild("Bloom"))
local map = workspace:WaitForChild("Map")
while not (_G.Bloom and _G.SpawnCritter) do task.wait() end
local B = _G.Bloom
local V3 = Vector3.new
local rng = Random.new()

------------------------------------------------------------ the numbers
local FIRST, EVERY = 270, 480 -- seconds: the first one after the server has started, and from one to the next
local WARN = 25 -- so long everybody knows about it before it starts
local WAVES = { 11, 13, 15 } -- small ones, for one player
local MORE = 0.45 -- this much more for every other player who is there
local ALIVE, ALIVE_MORE, ALIVE_MAX = 13, 4, 26 -- how many at the same time
local WAVE_TIME, GIANT_TIME = 32, 100
local ALONE = 40 -- seconds without anybody there until they give up
local SMALL = { scale = 0.62, hp = 50, power = 1, pollen = 1, nectar = 6, growth = 5 }
local GIANT = { scale = 2.5, hp = 750, more = 450, power = 1.3, pollen = 16, nectar = 180, growth = 90 }
local NECTAR = { from = 3, least = 10, most = 40, at = 40 } -- 10 nectar from 3 kills on, up to 40 for 40 kills
local PACK = { { "Legendary", 0.05 }, { "Rare", 0.35 }, { "Common", 1 } }
-- the places: nothing but grass for 28 studs around, away from the hives, the camps, the bosses and the gardens
local AREAS = {
	Meadow = { name = "Meadow", small = { "Thief" }, giant = "Thief", brain = "Jumper", title = "King Dandy", color = Color3.fromRGB(226, 160, 40), at = { { 4, 88 } } },
	Woods = { name = "Whispering Woods", small = { "Hound" }, giant = "Lurker", title = "Lurkshroom King", color = Color3.fromRGB(150, 84, 210), at = { { -240, -116 }, { -232, -200 }, { -160, -96 } } },
	Frost = { name = "Frost Glade", small = { "Peng" }, giant = "Roller", title = "Frostcone King", color = Color3.fromRGB(64, 140, 214), at = { { 164, -208 }, { 228, -72 } } },
	Dunes = { name = "Sunstone Dunes", small = { "Prickle" }, giant = "Prickle", title = "Pricklepuff King", color = Color3.fromRGB(222, 104, 136), at = { { 224, 8 }, { 224, 38 } } },
	Forge = { name = "Forge Road", small = { "Chili", "Chili", "Fuse" }, giant = "Chili", title = "Hothead King", color = Color3.fromRGB(222, 84, 40), at = { { 0, -194 } } }, -- the slope in front of Malakor's gate, the only place there that is not too close to him
}

------------------------------------------------------------
local conf = Instance.new("Configuration")
conf.Name = "MobRush"
conf.Parent = map
local function now() return workspace:GetServerTimeNow() end
local function flat(a, b) return ((a - b) * V3(1, 0, 1)).Magnitude end
local function tell(...) B.event:FireAllClients("Rush", ...) end
local function set(list) for k, v in pairs(list) do conf:SetAttribute(k, v) end end
local function clear() _G.RushAt = nil for k in pairs(conf:GetAttributes()) do if k ~= "Test" then conf:SetAttribute(k, nil) end end end

local kills, hitGiant = {}, {}
local running = false
function _G.RushKill(plr, size) -- QuestService decides whose kill it was
	if not running then return end
	if size == "Giant" then hitGiant[plr] = true end
	kills[plr] = (kills[plr] or 0) + 1
	plr:SetAttribute("RushKills", kills[plr])
end
Players.PlayerRemoving:Connect(function(plr) kills[plr], hitGiant[plr] = nil, nil end)

local last
local function rush(which)
	local names = {}
	for k in pairs(AREAS) do if k ~= last then names[#names + 1] = k end end
	table.sort(names)
	which = AREAS[which] and which or names[rng:NextInteger(1, #names)]
	last = which
	local A = AREAS[which]
	local spot = A.at[rng:NextInteger(1, #A.at)]
	local at = V3(spot[1], B.ground(spot[1], spot[2], 60) or 26, spot[2])
	local function there() -- who is taking part
		local list = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			local root = B.rootOf(plr)
			if root and flat(root.Position, at) < 85 and not Bloom.inHome(root.Position) then list[#list + 1] = { plr, root } end
		end
		return list
	end

	table.clear(kills)
	table.clear(hitGiant)
	for _, plr in ipairs(Players:GetPlayers()) do plr:SetAttribute("RushKills", nil) end
	_G.RushAt = at -- the ordinary creatures leave everybody alone who stands there (BiomeMobs)
	set({ At = at, Ends = now() + WARN, Area = which, Icon = A.small[1], Color = A.color, Wave = 0, State = "Soon" })
	tell("soon", A.name, at)
	task.wait(WARN)
	running = true

	local herd = {} -- [creature] = true
	local count = 0
	local turn = {} -- whose turn it is to bite, shared by all of them
	local function small()
		local who = there()
		local mid = #who > 0 and who[rng:NextInteger(1, #who)][2].Position or at
		if flat(mid, at) > 30 then mid = at + (mid - at) * V3(1, 0, 1) / flat(mid, at) * 30 end
		local a, r = rng:NextNumber() * math.pi * 2, rng:NextNumber(11, 19) -- around somebody, never right on top of them
		local p = V3(mid.X + math.cos(a) * r, 0, mid.Z + math.sin(a) * r)
		local y = B.ground(p.X, p.Z, at.Y + 9)
		if not y or math.abs(y - at.Y) > 5 or Bloom.inHome(p) then p, y = at + V3(math.cos(a) * 9, 0, math.sin(a) * 9), at.Y end
		local kind = A.small[rng:NextInteger(1, #A.small)]
		local o = table.clone(SMALL)
		o.at, o.act, o.arrive = V3(p.X, y, p.Z), "Emerge", 0.7
		if kind ~= "Fuse" then o.brain = "Swarm" else o.hp, o.power = 30, 0.6 end
		o.gone = function(m) if herd[m] then herd[m] = nil count -= 1 end end
		local m = _G.SpawnCritter({ kind = kind, pos = at, count = 1, alive = 0, turn = turn }, o)
		herd[m] = true
		count += 1
	end
	local lonely = 0
	local function wait(t) -- true: nobody has been here for a long time
		task.wait(t)
		lonely = #there() > 0 and 0 or lonely + t
		return lonely > ALONE
	end
	local gaveUp = false

	for wave, n in ipairs(WAVES) do
		local crowd = math.max(#there(), 1) - 1
		n = math.floor(math.min(n * (1 + MORE * crowd), n * 3) + 0.5)
		local most = math.min(ALIVE + ALIVE_MORE * crowd, ALIVE_MAX)
		set({ State = "Fight", Wave = wave, Left = n + count, Ends = now() + WAVE_TIME })
		tell("wave", wave, at)
		local start, todo = os.clock(), n
		while true do
			for _ = 1, 3 do if todo > 0 and count < most then todo -= 1 small() end end
			set({ Left = todo + count })
			gaveUp = wait(0.45)
			if gaveUp or todo == 0 and count <= 2 or os.clock() - start > WAVE_TIME then break end
		end
		if gaveUp or wait(3) then gaveUp = true break end -- time to breathe
	end

	local won = false
	if not gaveUp then
		local crowd = math.max(#there(), 1) - 1
		local o = table.clone(GIANT)
		o.hp += GIANT.more * crowd
		o.at, o.act, o.arrive, o.title, o.brain = at, "Land", 1.35, A.title, A.brain
		local dead = false
		o.gone = function() dead = true end
		set({ State = "Giant", Icon = A.giant, Left = 100, Ends = now() + GIANT_TIME })
		tell("giant", A.title, at)
		task.wait(0.4)
		local FX = RS.Abilities.CritterFX
		FX:FireAllClients("Mark", at, 13, 1.2)
		local king = _G.SpawnCritter({ kind = A.giant, pos = at, count = 1, alive = 0, turn = turn }, o)
		king.model:SetAttribute("PvPSafe", true) -- not while it is still falling
		task.delay(1.2, function()
			if not king.model.Parent then return end
			king.model:SetAttribute("PvPSafe", nil)
			FX:FireAllClients("Slam", at, 13, A.color)
			for _, p in ipairs(there()) do
				local d = (p[2].Position - at) * V3(1, 0, 1)
				if d.Magnitude < 13 then FX:FireClient(p[1], "Shove", (d.Magnitude > 0.5 and d.Unit or V3(1, 0, 0)) * 46 + V3(0, 34, 0), 0.25) end
			end
		end)
		local start, more = os.clock(), 0
		while not dead and not gaveUp and os.clock() - start < GIANT_TIME do
			more += 0.25
			if more > 3.5 and count < 4 + crowd then more = 0 small() end -- a few keep coming
			set({ Left = math.ceil(math.max(king.hum.Health, 0) / king.hum.MaxHealth * 100) })
			gaveUp = wait(0.25)
		end
		won = dead
		if not dead then _G.ScareCritter(king) end
	end
	for m in pairs(herd) do _G.ScareCritter(m) end
	running = false

	for plr, n in pairs(kills) do
		if plr.Parent and n >= NECTAR.from then
			local k = math.clamp((n - NECTAR.from) / (NECTAR.at - NECTAR.from), 0, 1)
			local nectar = math.floor(NECTAR.least + (NECTAR.most - NECTAR.least) * k + 0.5)
			local rarity
			if won and hitGiant[plr] then
				local r = rng:NextNumber()
				for _, p in ipairs(PACK) do
					if r < p[2] then rarity = p[1] break end
					r -= p[2]
				end
				if _G.AddPack then _G.AddPack(plr, rarity, 1) end
			end
			local root = B.rootOf(plr)
			if _G.AddNectar then _G.AddNectar(plr, nectar, "drop", root and root.Position or at) end
			B.event:FireClient(plr, "Rush", "paid", nectar, rarity, n)
			if _G.QuestSave then task.delay(1, _G.QuestSave, plr) end
		end
	end
	tell("over", won, at)
	clear()
	task.delay(6, function() if not running then for _, plr in ipairs(Players:GetPlayers()) do plr:SetAttribute("RushKills", nil) end end end)
end

local busy = false
local function go(which)
	if busy then return end
	busy = true
	local ok, err = pcall(rush, which)
	if not ok then
		warn("[MobRush] " .. tostring(err))
		running = false
		clear()
	end
	busy = false
end
if game:GetService("RunService"):IsStudio() then -- to try it out: attribute Test = "Meadow", "Woods", "Frost", "Dunes", "Forge"
	conf:GetAttributeChangedSignal("Test"):Connect(function()
		local what = conf:GetAttribute("Test")
		if not what then return end
		conf:SetAttribute("Test", nil)
		go(what)
	end)
end
local function ready() -- somebody who has finished the first chapter, and nothing else big going on
	if B.state:GetAttribute("Heart") ~= "Closed" or B.skyEgg then return false end
	for _, plr in ipairs(Players:GetPlayers()) do if not plr:GetAttribute("Newcomer") then return true end end
	return false
end
print("MobRush loaded")
task.wait(FIRST)
while true do
	while busy or not ready() do task.wait(1) end
	local start = os.clock()
	go()
	task.wait(math.max(60, EVERY - (os.clock() - start)))
end
