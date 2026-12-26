-- WeaponRules: every number of the main weapons and their eggs, used by the server and by every screen.
-- CombatCoreHandler hits with them, WeaponMoves shows them, WeaponHandler hands them out, WeaponClient has the hall.
-- The weapon somebody holds is the attribute "Weapon" of the player. What the player has upgraded (Upgrades) is already in what M.stats returns, so everybody has to ask that one.
--   kind   "melee"  steps = { damage, range, cone (how far to the side: 1 straight ahead, -1 all around), cd (until the next one), knock = { along, up }, reachUp }
--                   late: seconds until the blow lands. splash: it hits everything around the spot in front of you instead of a cone
--          "charge" a melee weapon with a store of blows: each one costs a charge, they come back one by one
--          "shot"   flies to where the mouse points
--          "tick"   finds the enemy next to the mouse and keeps hurting it
local Up = require(script.Parent:WaitForChild("Upgrades"))
local M = {}

M.START = "sword"
M.RESET = 1.15 -- a pause this long starts the combo again
M.GRACE = 0.07 -- how much too early a blow may arrive at the server (the way there is never equally long)

M.Weapons = {
	sword = { name = "Garden Sword", rarity = "Common", kind = "melee", line = "Your first one. It has never let anybody down.", style = "All-rounder", steps = {
		{ dmg = 8, range = 9.5, cone = 0.25, cd = 0.32 }, { dmg = 9, range = 9.5, cone = 0.25, cd = 0.32 }, { dmg = 11, range = 10.5, cone = 0.25, cd = 0.34, knock = { 12, 12 } }, { dmg = 15, range = 11.5, cone = 0.2, cd = 0.56, knock = { 34, 18 } } } },
	twins = { name = "Twin Trowels", rarity = "Common", kind = "melee", line = "Dig, dig, dig, dig, dig.", style = "Very fast, weak hits", steps = {
		{ dmg = 5, range = 8.2, cone = 0.3, cd = 0.17 }, { dmg = 5, range = 8.2, cone = 0.3, cd = 0.17 }, { dmg = 5, range = 8.2, cone = 0.3, cd = 0.17 }, { dmg = 6, range = 8.4, cone = 0.3, cd = 0.17 }, { dmg = 6, range = 8.4, cone = 0.3, cd = 0.19 }, { dmg = 11, range = 9.4, cone = 0.1, cd = 0.42, knock = { 24, 14 } } } },
	thornsteel = { name = "Thornsteel Sword", rarity = "Common", kind = "melee", line = "The Garden Sword, grown up.", style = "All-rounder, but better", steps = {
		{ dmg = 10, range = 10, cone = 0.22, cd = 0.32 }, { dmg = 11, range = 10, cone = 0.22, cd = 0.32 }, { dmg = 13, range = 11, cone = 0.22, cd = 0.34, knock = { 12, 12 } }, { dmg = 18, range = 12, cone = 0.15, cd = 0.56, knock = { 36, 19 } } } },
	katana = { name = "Bamboo Katana", rarity = "Rare", kind = "melee", line = "Grows a little longer every spring.", style = "Long reach, narrow cuts", steps = {
		{ dmg = 11, range = 14, cone = 0.55, cd = 0.4 }, { dmg = 11, range = 14, cone = 0.55, cd = 0.4 }, { dmg = 20, range = 17, cone = 0.68, cd = 0.7, knock = { 30, 12 } } } },
	maul = { name = "Pumpkin Maul", rarity = "Rare", kind = "melee", line = "It is not subtle. It is a pumpkin.", style = "Slow, hits everything around", steps = {
		{ dmg = 17, splash = 7.5, ahead = 5.5, late = 0.2, cd = 0.74, knock = { 16, 14 } }, { dmg = 17, splash = 7.5, ahead = 5.5, late = 0.2, cd = 0.74, knock = { 16, 14 } }, { dmg = 28, splash = 11, ahead = 6, late = 0.3, cd = 1.15, knock = { 30, 30 } } } },
	thornbow = { name = "Thornbow", rarity = "Rare", kind = "shot", line = "For problems over there.", style = "Shoots far", shot = { dmg = 17, range = 95, speed = 165, size = 1.6, cd = 0.88, late = 0.03, knock = { 10, 5 } } },
	wand = { name = "Firefly Wand", rarity = "Legendary", kind = "tick", line = "They know where to go. Just point.", style = "Never misses, low damage", tick = { dmg = 5, every = 0.4, range = 44, near = 7, keep = 10, grace = 0.45 } },
	stinger = { name = "Wasp Stinger", rarity = "Legendary", kind = "charge", line = "Fills up with sting. Then let it all out.", style = "A burst of five, then slow", charges = 5, refill = 0.5, rest = 1.5, steps = {
		{ dmg = 13, range = 10.5, cone = 0.25, cd = 0.13 }, { dmg = 13, range = 10.5, cone = 0.25, cd = 0.13 }, { dmg = 13, range = 10.5, cone = 0.25, cd = 0.13 }, { dmg = 14, range = 11, cone = 0.25, cd = 0.13 }, { dmg = 22, range = 12.5, cone = 0.1, cd = 0.32, knock = { 34, 16 } } } },
}
M.ORDER = { "sword", "twins", "thornsteel", "katana", "maul", "thornbow", "wand", "stinger" }
-- bars in the hall: 0 to 1
M.Bars = {
	sword = { power = 0.5, speed = 0.6, reach = 0.36, crowd = 0.45 }, twins = { power = 0.24, speed = 1, reach = 0.28, crowd = 0.35 }, thornsteel = { power = 0.62, speed = 0.6, reach = 0.4, crowd = 0.48 }, katana = { power = 0.6, speed = 0.46, reach = 0.56, crowd = 0.25 },
	maul = { power = 0.95, speed = 0.22, reach = 0.5, crowd = 1 }, thornbow = { power = 0.75, speed = 0.26, reach = 1, crowd = 0.08 }, wand = { power = 0.2, speed = 0.7, reach = 0.78, crowd = 0.08 }, stinger = { power = 0.7, speed = 0.8, reach = 0.42, crowd = 0.45 },
}

-- what somebody hits with at the moment. who: the player or the character; without one: the plain weapon
local SPECIAL = { -- what the third upgrade of each weapon does. s: one blow, k: 1.1 for one step, 1.2 for two …
	sword = function(s, k) if s.knock then s.knock = { s.knock[1] * k, s.knock[2] * (1 + (k - 1) * 0.5) } end end,
	twins = function(s, k) s.range *= k end,
	thornsteel = function(s, k) s.cone = math.cos(math.min(math.pi, math.acos(s.cone) * k)) end,
	katana = function(s, k) s.range *= k end,
	maul = function(s, k) s.splash *= k end,
	thornbow = function(s, k) s.size *= k s.speed *= k end,
	wand = function(s, k) s.range *= k s.near *= k s.keep *= k end,
}
local made = {} -- [id .. steps]
function M.stats(id, who)
	id = M.Weapons[id] and id or M.START
	local base = M.Weapons[id]
	local a, b, c = Up.lv(who, id, 1), Up.lv(who, id, 2), Up.lv(who, id, 3)
	if a + b + c == 0 then return base end
	local key = id .. a .. b .. c
	if made[key] then return made[key] end
	local quick, power, special = Up.cd(who, id), Up.dmg(who, id), Up.sp(who, id)
	local function better(s)
		s = table.clone(s)
		s.dmg *= power
		if s.cd then s.cd *= quick end
		if s.every then s.every *= quick end
		if SPECIAL[id] then SPECIAL[id](s, special) end
		return s
	end
	local d = table.clone(base)
	if d.steps then
		local list = {}
		for i, s in ipairs(d.steps) do list[i] = better(s) end
		d.steps = list
	end
	if d.shot then d.shot = better(d.shot) end
	if d.tick then d.tick = better(d.tick) end
	if d.refill then d.refill *= quick end
	if d.charges then d.charges += c end
	made[key] = d
	return d
end
function M.of(player)
	local id = player and player:GetAttribute("Weapon")
	return M.Weapons[id] and id or M.START
end

------------------------------------------------------------ the store of the Wasp Stinger. Both sides count it in the same way: { n = full ones at the time t }
function M.charges(def, c, now)
	if not c then return def.charges, 1 end
	local since = now - c.t - (c.wait or 0)
	if c.n >= def.charges then return def.charges, 1 end
	if since <= 0 then return c.n, 0 end
	local more = since / def.refill
	local n = c.n + math.floor(more)
	if n >= def.charges then return def.charges, 1 end
	return n, more % 1
end
function M.spend(def, c, now) -- nil if there is nothing left
	local n = M.charges(def, c, now)
	if n < 1 then return nil end
	return { n = n - 1, t = now, wait = def.refill * 0.35 } -- refilling starts a moment after the last blow, so it is worth letting go
end

------------------------------------------------------------ eggs: what is in them (percent), shown to the player exactly like this
-- into, up: every tap has this chance (percent) to turn the egg into the next better one, and then the taps start again
M.EGG_ORDER = { "Speckled", "Meadow", "Golden" }
M.Eggs = {
	Speckled = { name = "Speckled Egg", icon = "egg_speckled", short = "SPECKLED", into = "Meadow", up = 10, odds = { Common = 72, Rare = 25, Legendary = 3 }, shell = Color3.fromRGB(246, 232, 204), spots = Color3.fromRGB(150, 104, 72), face = Color3.fromRGB(196, 146, 98), lip = Color3.fromRGB(122, 78, 48), from = "Bosses, quests, creatures and hives" },
	Meadow = { name = "Meadow Egg", icon = "egg_meadow", short = "MEADOW", into = "Golden", up = 6, odds = { Common = 30, Rare = 58, Legendary = 12 }, shell = Color3.fromRGB(120, 206, 255), spots = Color3.fromRGB(255, 255, 255), face = Color3.fromRGB(74, 170, 250), lip = Color3.fromRGB(30, 100, 190), from = "Bosses, hard quests and big hive loads" },
	Golden = { name = "Golden Egg", icon = "egg_golden", short = "GOLDEN", odds = { Common = 0, Rare = 55, Legendary = 45 }, shell = Color3.fromRGB(255, 186, 44), spots = Color3.fromRGB(255, 246, 190), face = Color3.fromRGB(255, 196, 44), lip = Color3.fromRGB(196, 118, 12), from = "The egg from the sky, bosses, the hardest quests" },
}
M.TWICE = { Common = 15, Rare = 30, Legendary = 80 } -- nectar for one you already have
M.TAPS = 3 -- how often you tap an egg until it breaks

-- a weapon you do not have yet comes first within its rarity, so there is no double as long as something of it is missing
function M.roll(egg, owned)
	local odds = M.Eggs[egg].odds
	local r, rarity = math.random() * 100, "Common"
	if r < odds.Legendary then rarity = "Legendary" elseif r < odds.Legendary + odds.Rare then rarity = "Rare" end
	local all, new = {}, {}
	for _, id in ipairs(M.ORDER) do
		if id ~= M.START and M.Weapons[id].rarity == rarity then
			all[#all + 1] = id
			if not owned[id] then new[#new + 1] = id end
		end
	end
	local pool = #new > 0 and new or all
	return pool[math.random(#pool)]
end

-- everything about one hatching at once. ups: true or false for every tap, true = it turned into the next egg. luck: testing mode sees more of it
function M.rollHatch(egg, owned, luck)
	local ups, plain = {}, 0
	while plain < M.TAPS do
		local E = M.Eggs[egg]
		local up = E.into ~= nil and math.random() * 100 < E.up * (luck or 1)
		ups[#ups + 1] = up
		if up then egg, plain = E.into, 0 else plain += 1 end
	end
	return ups, egg, M.roll(egg, owned)
end

------------------------------------------------------------ where they come from (chances from 0 to 1)
M.Drops = {
	boss = { Ice = { { "Golden", 0.12 }, { "Meadow", 0.45 }, { "Speckled", 1 } }, Void = { { "Golden", 0.2 }, { "Meadow", 0.5 }, { "Speckled", 1 } } }, -- the first one that hits. It lies there for everybody (EggDrops)
	sky = { { "Golden", 0.65 }, { "Meadow", 1 } }, -- the one that floats down in the middle
	creature = { { "Meadow", 0.008 }, { "Speckled", 0.05 } }, -- creatures of any size worth fighting
	hive = { { 60, { { "Meadow", 0.6 }, { "Speckled", 1 } } }, { 25, { { "Meadow", 0.12 }, { "Speckled", 0.35 } } }, { 10, { { "Speckled", 0.12 } } } }, -- by how much pollen you bring home
}
-- eggs out in the world: you carry them home on your back, everybody knows roughly where you are, and whoever beats you can take them
M.World = {
	reach = 6, -- how close you have to come to pick one up
	life = 120, -- seconds one lies on the ground
	rough = 26, every = 4, -- how far off the mark on the others' screens is, and how often it moves
	sky = { wait = 20, rounds = 2, high = 150, fall = 40, radius = 14 }, -- so long after every second Heartbloom, from how high, for how many seconds, how far from the flower
}
function M.pick(list)
	for _, e in ipairs(list or {}) do if math.random() < e[2] then return e[1] end end
end
function M.fromHive(n) for _, e in ipairs(M.Drops.hive) do if n >= e[1] then return M.pick(e[2]) end end end

------------------------------------------------------------ the wand: whom does the mouse mean? The enemy closest to the line you look along, seen from the camera
function M.nearLine(from, dir, pos)
	local along = math.max(0, (pos - from):Dot(dir))
	return (from + dir * along - pos).Magnitude
end
return M
