-- Quests: every quest in the game, in the order they unlock. QuestService (server) counts them, QuestClient shows them.
-- To add one, put a new line into a chain below. A saved player keeps the step they are on, so add at the end of a chain rather than in the middle.
--
-- kind: what is counted
--   claim   a garden of your own        own     plants in your garden       grown   plants at stage `tier` or higher (rarity)
--   plant   seeds planted (rarity)      water   plants watered              open    seed packs slashed open (rarity)
--   buy     seed packs bought (rarity)
--   gold    gold earned (not from quests)
--   kill    creatures beaten (who)      types   different creatures beaten (who)
--   boss    bosses slain (who, within = seconds since the first hit)
--   rival   rivals or players beaten    wanted  the most wanted beaten      parry   perfect parries
--   pollen  pollen collected            carry   pollen carried at one time  heart   seconds holding the Heartbloom alone
--   pour    trips to a honey hive (min = pollen in that one trip)
-- where: what the arrow points at (Quests.PLACES, or "Garden" / "Hive" / "Heart")
-- reward: gold, nectar, pack (at most one). Weapons and skins can be added here later: `give` in QuestService hands them out.

local V3, rgb = Vector3.new, Color3.fromRGB
local Quests = {}

local CRITTERS = { "Thief", "Lurker", "Violet", "Hound", "Stump", "Roller", "Peng", "Snapper", "Prickle", "Bog", "Burble", "Fuse", "Chili" }
local RAPTORS, KRUGS = { "RaptorAlpha", "RaptorMini" }, { "AncientKrug", "MediumKrug", "MiniKrug" }

Quests.NAMES = { Thief = "Dandy Thief", Lurker = "Lurkshroom", Roller = "Frostcone", Snapper = "Sandsnap", Bog = "Lily Gulper", Fuse = "Fuseling",
	Violet = "Shy Violet", Hound = "Barkhound", Stump = "Grumpstump", Peng = "Pengourd", Prickle = "Pricklepuff", Burble = "Burbler", Chili = "Hothead" }
Quests.CRITTERS = CRITTERS
Quests.CRITTER_ICONS = { Thief = "mob_thief", Lurker = "mob_lurker", Roller = "mob_roller", Snapper = "mob_snapper", Bog = "mob_gulper", Fuse = "mob_fuse",
	Violet = "mob_violet", Hound = "mob_hound", Stump = "mob_stump", Peng = "mob_peng", Prickle = "mob_prickle", Burble = "mob_burble", Chili = "mob_chili" }

Quests.PLACES = { -- with more than one spot the arrow takes the closest
	Shop = { "Barnaby's shop", V3(-44, 38, 168) },
	Meadow = { "Meadow", V3(-44, 34, 50), V3(66, 34, 58) },
	Woods = { "Whispering Woods", V3(-178, 34, -113), V3(-229, 34, -192), V3(-127, 34, -222) },
	Raptors = { "Raptor camp", V3(112, 34, 74), V3(150, 34, -14), V3(-92, 34, -168) },
	Krugs = { "Krug camp", V3(-88, 34, 76), V3(246, 34, 90), V3(100, 34, -190) },
	Hounds = { "Barkhound den", V3(-148, 34, -100) },
	Ice = { "Colossus Pit", V3(234, 44, -222) },
	Void = { "Malakor's gate", V3(0, 54, -265) },
}
Quests.DYNAMIC = { Garden = "Your garden", Hive = "Glowing hive", Heart = "Heartbloom Island" }

------------------------------------------------------------ the first chapter: one small thing at a time, nobody can fail it
Quests.First = {
	name = "FIRST SPROUTS", icon = "leaf_sprig", face = rgb(79, 209, 58), lip = rgb(33, 134, 54),
	chest = { gold = 200, nectar = 25, pack = "Rare", egg = "Speckled" },
	gift = "Find the Basin", -- the stamp everybody starts with
	steps = {
		{ title = "A Place to Grow", task = "Claim a garden", line = "Pick any plot. They all have good dirt.", kind = "claim", need = 1, icon = "seeds", reward = { gold = 100 } },
		{ title = "Lucky Dip", task = "Get a seed pack and slash it open", line = "Three good cuts. Mind your fingers.", kind = "open", need = 1, icon = "pack_common", where = "Shop", reward = { gold = 40 } },
		{ title = "Green Fingers", task = "Plant a seed", line = "Pointy end up. I think.", kind = "own", need = 1, icon = "seed_drop", where = "Garden", reward = { gold = 40 } },
		{ title = "Thirsty Work", task = "Water a plant", line = "A wet plant grows twice as fast.", kind = "water", need = 1, icon = "water", where = "Garden", reward = { gold = 40 } },
		{ title = "Pest Control", task = "Beat 2 creatures", line = "The ones outside. Not my customers.", kind = "kill", need = 2, icon = "paw", where = "Meadow", reward = { gold = 60 } },
		{ title = "Gold Dust", task = "Collect 10 pollen", line = "Creatures drop it. So do players.", kind = "pollen", need = 10, icon = "plant_sunflower", where = "Meadow", reward = { gold = 60, nectar = 5 } },
		{ title = "Sweet Delivery", task = "Pour 10 pollen into a glowing hive", line = "Stand by it. The bees do the rest.", kind = "pour", need = 1, icon = "hive", where = "Hive", reward = { pack = "Common" } },

		{ title = "Growing Up", task = "Grow a plant to stage 2", line = "Each stage teaches you a new ability.", kind = "grown", tier = 2, need = 1, icon = "heart", where = "Garden", reward = { gold = 100, nectar = 5 } },
	},
}

------------------------------------------------------------ then three chains side by side, so there is always a choice
Quests.ORDER = { "Hunt", "Grow", "Turf" }
Quests.Hunt = {
	name = "WILD HUNT", icon = "paw", face = rgb(255, 146, 60), lip = rgb(190, 74, 24),
	steps = {
		{ title = "Stop, Thief!", task = "Beat 3 Dandy Thieves", line = "They steal pollen. Steal it back.", kind = "kill", who = { "Thief" }, need = 3, icon = "mob_thief", where = "Meadow", reward = { gold = 90 } },
		{ title = "Not a Mushroom", task = "Beat 3 Lurkshrooms", line = "If a mushroom has eyebrows, hit it.", kind = "kill", who = { "Lurker" }, need = 3, icon = "mob_lurker", where = "Woods", reward = { gold = 110, nectar = 5 } },
		{ title = "Know Your Enemy", task = "Beat 4 different kinds of creatures", line = "Every biome has its own pest.", kind = "types", who = CRITTERS, need = 4, icon = "guide", reward = { egg = "Speckled", nectar = 5 } },
		{ title = "Beak Season", task = "Beat 6 raptors", line = "The big one calls the small ones.", kind = "kill", who = RAPTORS, need = 6, icon = "mob_raptor", where = "Raptors", reward = { gold = 180 } },
		{ title = "Rocks That Bite", task = "Beat 6 krugs", line = "Break one and you get two. Sorry.", kind = "kill", who = KRUGS, need = 6, icon = "mob_krug", where = "Krugs", reward = { gold = 200, nectar = 10 } },
		{ title = "Big Game", task = "Slay the Frost Colossus", line = "Bring friends. Or a coat.", kind = "boss", who = { "Ice" }, need = 1, icon = "boss_ice", where = "Ice", reward = { pack = "Rare", nectar = 10 } },
		{ title = "Bad Dog", task = "Beat 3 Barkhounds", line = "All bark. And also bite.", kind = "kill", who = { "Hound" }, need = 3, icon = "mob_hound", where = "Hounds", reward = { gold = 300 } },
		{ title = "Lights Out", task = "Slay Malakor", line = "He owes me for a pumpkin.", kind = "boss", who = { "Void" }, need = 1, icon = "boss_void", where = "Void", reward = { pack = "Rare", nectar = 15 } },
		{ title = "The Whole Zoo", task = "Beat 10 different kinds of creatures", line = "For science.", kind = "types", who = CRITTERS, need = 10, icon = "guide", reward = { gold = 450, egg = "Meadow" } },
		{ title = "Quick Thaw", task = "Slay the Frost Colossus within 90 seconds", line = "The clock starts with the first hit.", kind = "boss", who = { "Ice" }, within = 90, need = 1, icon = "boss_ice", where = "Ice", reward = { pack = "Rare", nectar = 20 } },
		{ title = "Beat the Clock", task = "Slay Malakor within 2 minutes", line = "He hates being rushed.", kind = "boss", who = { "Void" }, within = 120, need = 1, icon = "boss_void", where = "Void", reward = { egg = "Golden", pack = "Legendary" } },
	},
	loop = { title = "Open Season", task = "Beat 15 creatures", line = "There are always more of them.", kind = "kill", need = 15, icon = "paw", reward = { gold = 250, nectar = 10 } },
}
Quests.Grow = {
	name = "GREEN THUMB", icon = "water", face = rgb(79, 209, 58), lip = rgb(33, 134, 54),
	steps = {
		{ title = "Room for More", task = "Have 3 plants in your garden", line = "They get lonely.", kind = "own", need = 3, icon = "seeds", where = "Garden", reward = { gold = 90 } },
		{ title = "Rain Maker", task = "Water plants 4 times", line = "Wait until they are dry again.", kind = "water", need = 4, icon = "water", where = "Garden", reward = { gold = 110, nectar = 5 } },
		{ title = "Pocket Money", task = "Earn 300 gold", line = "Fights, hives, thieves. Gold is gold.", kind = "gold", need = 300, icon = "coin", reward = { pack = "Common" } },
		{ title = "Fully Grown", task = "Grow a plant to stage 3", line = "They grow up so fast.", kind = "grown", tier = 3, need = 1, icon = "heart", where = "Garden", reward = { gold = 180, egg = "Speckled" } },
		{ title = "Fancy Dirt", task = "Plant a Rare or Legendary seed", line = "Hives and blue packs have them.", kind = "plant", rarity = { "Rare", "Legendary" }, need = 1, icon = "pack_rare", where = "Garden", reward = { gold = 220 } },
		{ title = "Good Customer", task = "Buy 3 seed packs", line = "I am not biased. Buy more packs.", kind = "buy", need = 3, icon = "pack_common", where = "Shop", reward = { pack = "Rare" } },
		{ title = "Little Jungle", task = "Have 8 plants in your garden", line = "Leave a path. Trust me.", kind = "own", need = 8, icon = "seeds", where = "Garden", reward = { gold = 350, nectar = 10 } },
		{ title = "Money Tree", task = "Earn 1500 gold", line = "Sadly not a real plant.", kind = "gold", need = 1500, icon = "coin", reward = { pack = "Rare", nectar = 10 } },
		{ title = "Patience", task = "Grow a Rare plant to stage 2", line = "Fighting makes it go faster.", kind = "grown", tier = 2, rarity = { "Rare", "Legendary" }, need = 1, icon = "clock", where = "Garden", reward = { gold = 450, nectar = 15 } },
		{ title = "Crown Jewel", task = "Plant a Legendary seed", line = "Hold my hat. I need to sit down.", kind = "plant", rarity = { "Legendary" }, need = 1, icon = "pack_legendary", where = "Garden", reward = { gold = 600, egg = "Meadow" } },
		{ title = "Head Gardener", task = "Have 6 plants at stage 3", line = "You could run this place.", kind = "grown", tier = 3, need = 6, icon = "crown", where = "Garden", reward = { egg = "Golden", pack = "Legendary" } },
	},
	loop = { title = "Side Business", task = "Earn 1000 gold", line = "A gardener is never done.", kind = "gold", need = 1000, icon = "coin", reward = { gold = 200, nectar = 10 } },
}
Quests.Turf = {
	name = "TURF WAR", icon = "duel", face = rgb(255, 80, 78), lip = rgb(184, 28, 62),
	steps = {
		{ title = "Friendly Fire", task = "Beat a rival", line = "They started it. Probably.", kind = "rival", need = 1, icon = "duel", reward = { gold = 100 } },
		{ title = "Busy Bee", task = "Collect 40 pollen", line = "More pollen, more healing.", kind = "pollen", need = 40, icon = "plant_sunflower", reward = { gold = 120, nectar = 5 } },
		{ title = "Not Today", task = "Parry 2 attacks perfectly", line = "Block just before it hits you.", kind = "parry", need = 2, icon = "shield", reward = { gold = 160 } },
		{ title = "Bigger Bucket", task = "Pour 25 pollen in one trip", line = "Big loads give better packs.", kind = "pour", min = 25, need = 1, icon = "hive", where = "Hive", reward = { egg = "Speckled", nectar = 5 } },
		{ title = "King of the Island", task = "Hold the Heartbloom for 15 seconds", line = "Alone. That is the hard part.", kind = "heart", need = 15, icon = "heart", where = "Heart", reward = { gold = 240, nectar = 10 } },
		{ title = "Bad Neighbour", task = "Beat 5 rivals", line = "Their tomatoes were ugly anyway.", kind = "rival", need = 5, icon = "duel", reward = { pack = "Rare" } },
		{ title = "Wild Bloom", task = "Carry 60 pollen at once", line = "Everybody can see you now. Run.", kind = "carry", need = 60, icon = "plant_sunflower", reward = { gold = 350, nectar = 10 } },
		{ title = "Untouchable", task = "Parry 8 attacks perfectly", line = "Raptors are good practice.", kind = "parry", need = 8, icon = "shield", reward = { gold = 400, nectar = 10 } },
		{ title = "Crown Thief", task = "Beat the most wanted", line = "Follow the red marker.", kind = "wanted", need = 1, icon = "crown", reward = { egg = "Meadow", nectar = 20 } },
		{ title = "Heavy Load", task = "Pour 50 pollen in one trip", line = "The bees will write songs about you.", kind = "pour", min = 50, need = 1, icon = "hive", where = "Hive", reward = { gold = 600, nectar = 20 } },
		{ title = "Overgrown", task = "Pour 100 pollen in one trip", line = "I did not know that was possible.", kind = "pour", min = 100, need = 1, icon = "hive", where = "Hive", reward = { egg = "Golden", pack = "Legendary" } },
	},
	loop = { title = "Keep Them Humble", task = "Beat 6 rivals", line = "They keep coming back. So can you.", kind = "rival", need = 6, icon = "duel", reward = { gold = 250, nectar = 10 } },
}

------------------------------------------------------------ three small ones a day, one from each list. No streaks: a missed day costs nothing
Quests.Daily = {
	{
		{ id = "d_any", title = "Beat 6 creatures", kind = "kill", need = 6, icon = "paw", reward = { gold = 70 } },
		{ id = "d_types", title = "Beat 3 kinds of creatures", kind = "types", who = CRITTERS, need = 3, icon = "guide", reward = { gold = 80 } },
		{ id = "d_raptor", title = "Beat 4 raptors", kind = "kill", who = RAPTORS, need = 4, icon = "mob_raptor", where = "Raptors", reward = { gold = 90 } },
		{ id = "d_krug", title = "Beat 4 krugs", kind = "kill", who = KRUGS, need = 4, icon = "mob_krug", where = "Krugs", reward = { gold = 90 } },
	},
	{
		{ id = "d_pollen", title = "Collect 30 pollen", kind = "pollen", need = 30, icon = "plant_sunflower", reward = { gold = 70 } },
		{ id = "d_pour", title = "Visit a hive 2 times", kind = "pour", need = 2, icon = "hive", where = "Hive", reward = { gold = 90 } },
		{ id = "d_gold", title = "Earn 200 gold", kind = "gold", need = 200, icon = "coin", reward = { gold = 60 } },
	},
	{
		{ id = "d_rival", title = "Beat 2 rivals", kind = "rival", need = 2, icon = "duel", reward = { gold = 90 } },
		{ id = "d_parry", title = "Parry 2 attacks", kind = "parry", need = 2, icon = "shield", reward = { gold = 90 } },
		{ id = "d_heart", title = "Hold the Heartbloom 8 s", kind = "heart", need = 8, icon = "heart", where = "Heart", reward = { gold = 90 } },
	},
}
Quests.DailyChest = { nectar = 10, pack = "Common", egg = "Speckled" }

------------------------------------------------------------ the Surprise Pod next to your gate: it ripens in real time, also while you are away. Seven of them get better and better,
-- then it starts over. Nobody loses a place by coming back late: a ripe pod waits
Quests.POD_TIME = 16 * 3600 -- seconds until the next one is ripe
Quests.Pod = {
	{ gold = 100, pack = "Rare" },
	{ gold = 150, egg = "Speckled" },
	{ nectar = 15, pack = "Rare" },
	{ gold = 300, nectar = 15 },
	{ gold = 150, egg = "Meadow" },
	{ nectar = 25, pack = "Rare" },
	{ nectar = 50, pack = "Legendary", egg = "Meadow" },
}
function Quests.podDay(opened) return opened % #Quests.Pod + 1 end

------------------------------------------------------------ shared rules
Quests.byId = {}
for _, list in ipairs(Quests.Daily) do for _, q in ipairs(list) do Quests.byId[q.id] = q end end

-- the quest at a step of a chain. After the last one the chain keeps handing out its loop quest, so the list is never empty
function Quests.at(chain, step)
	local c = Quests[chain]
	return c.steps[step] or c.loop
end

local function has(list, x) return not list or table.find(list, x) ~= nil end
-- how much one thing that happened is worth for a quest: a number to add, or a second value to raise it to
function Quests.worth(q, kind, n, info)
	if q.kind == "types" then return kind == "kill" and info.who and has(q.who, info.who) and 1 or 0, nil, info.who end
	if q.kind ~= kind then return 0 end
	if kind == "kill" or kind == "boss" then
		if not has(q.who, info.who) then return 0 end
		if q.within and (info.seconds or math.huge) > q.within then return 0 end
	elseif kind == "plant" or kind == "open" or kind == "buy" then
		if not has(q.rarity, info.rarity) then return 0 end
	elseif kind == "pour" then
		return info.pollen >= (q.min or 0) and 1 or 0
	elseif kind == "carry" then
		return 0, n
	end
	return n
end
-- quests about how things are, not about what you do: what you already have counts right away
Quests.STATE = { claim = true, own = true, grown = true }
function Quests.state(q, garden) -- garden: { claimed, plants = { { tier, rarity } } }
	if q.kind == "claim" then return garden.claimed and 1 or 0 end
	local n = 0
	for _, p in ipairs(garden.plants) do
		if (q.kind == "own" or p.tier >= q.tier) and has(q.rarity, p.rarity) then n += 1 end
	end
	return n
end

return Quests
