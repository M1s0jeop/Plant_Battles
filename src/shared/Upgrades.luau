-- Upgrades: levels, what they give, and what an upgrade point can be put into. Used by the server and by every screen.
-- Every ability and every main weapon has three rows with M.MAX steps each: 1 = cooldown (weapons: attack speed), 2 = power, 3 = the special thing.
-- What somebody has is the attribute "Up_<id>" of the player, three digits like "102", and behind them an M or T from a Mega or Tiny plant (PlantLooks). LevelService hands it out, QuestService saves it.
-- The handlers multiply their numbers with M.cd / M.dmg / M.sp. `who` is a player, a character, or nil (then nothing is upgraded).
local Players = game:GetService("Players")
local Looks = require(game:GetService("ReplicatedStorage"):WaitForChild("PlantLooks"))
local M = {}

M.MAX = 5
M.STEP = 0.1
M.SLOTS = { 1, 2, 4, 8 } -- the level that opens each ability slot
M.KEEP = 8 -- who played before there were levels starts here, with all four slots

------------------------------------------------------------ levels
function M.need(level) -- xp from this level to the next
	local k = level - 1
	return math.min(800, 30 + 14 * k + k * k)
end
function M.total(level) -- xp from the start to this level
	local n = 0
	for l = 1, level - 1 do n += M.need(l) end
	return n
end
function M.at(xp) -- level, xp into it, xp it needs
	local level = 1
	while xp >= M.need(level) do
		xp -= M.need(level)
		level += 1
	end
	return level, xp, M.need(level)
end
function M.points(level) return level - 1 + math.floor(level / 5) end -- all points up to this level
function M.reward(level) -- what reaching it gives
	local r = { points = level % 5 == 0 and 2 or 1, gold = math.min(400, 50 + 10 * level) }
	if level % 10 == 0 then r.nectar, r.pack = 25, "Rare" elseif level % 5 == 0 then r.nectar, r.pack = 10, "Common" end
	if level % 25 == 0 then r.egg = "Golden" end
	for i, l in ipairs(M.SLOTS) do if l == level and i > 1 then r.slot = i end end
	return r
end
function M.open(player) -- how many ability slots are open
	local level, n = player:GetAttribute("Level") or 1, 0
	for _, l in ipairs(M.SLOTS) do if level >= l then n += 1 end end
	return n
end

M.XP = { boss = 150, rival = 20, egg = 40, plant = 5, water = 3, open = 5, First = 35, quest = 60, day = 40, Chest = 80, DailyChest = 80, Pod = 20, stage = { 0, 20, 40 } }
function M.xpKill(health) return math.clamp(math.floor(health / 12 + 0.5), 4, 20) end
function M.xpFor(kind, n, info) -- for what QuestService hears about anyway
	if kind == "pour" then return math.min(40, info.pollen or 0) end
	if kind == "rival" or kind == "plant" or kind == "water" or kind == "open" then return M.XP[kind] * n end
	return 0
end

------------------------------------------------------------ what the rows are called. more: what the number does, as a sign in front of the percent
local function row(name, sign) return { name = name, sign = sign or "+" } end
local DMG = row("Damage")
local function ab(power, special, cool) return { cool or row("Cooldown", "-"), power, special } end
M.Rows = {
	vine_grapple = ab(row("Reach"), row("Root time")),
	vine_cage = ab(DMG, row("Cage time")),
	vine_thicket = ab(row("Vine time"), row("Slow")),
	tomato = ab(DMG, row("Slow time")),
	ketchup_slick = ab(row("Slide speed"), row("Sauce time")),
	cherry_barrage = ab(DMG, row("Stagger time")),
	spring_onion = ab(row("Jump height"), row("Air speed")),
	onion_breath = ab(DMG, row("Stink time")),
	onion_meditation = ab(DMG, row("Damage taken", "-")),
	kiwi_disengage = ab(row("Push force"), row("Push radius")),
	kiwi_toss = ab(DMG, row("Ball time")),
	kiwi_orbit = ab(DMG, row("Orbit time")),
	banana_surf = ab(DMG, row("Surf speed")),
	peel_trap = ab(DMG, row("Slip time")),
	banana_boomerang = ab(DMG, row("Range"), row("Way back", "-")),
	coconut_slam = ab(row("Throw height"), row("Glove time")),
	coconut_shield = ab(row("Shield time"), { name = "Heals when hit", sign = "+", each = 8, unit = " HP" }),
	coconut_cannon = ab(DMG, row("Blast size")),
	mushroom_cloud = ab(DMG, row("Cloud time")),
	spore_guillotine = ab(DMG, row("Ripening speed")),
	puff_mine = ab(DMG, row("Blast size")),
	walnut_wall = ab(row("Nut health"), row("Wall time")),
	walnut_helmet = ab(row("Giant strength"), row("Giant time")),
	walnut_ram = ab(DMG, row("Charge distance")),
	thorn_slash = ab(DMG, row("Refill per hit")),
	rose_thorn = ab(DMG, row("Veil and bleeding")),
	petal_waltz = ab(DMG, row("Mark time")),
	flytrap = ab(DMG, row("Flytrap time")),
	flytrap_sentry = ab(DMG, row("Sentry time")),
	acid_puddle = ab(DMG, row("Pool time")),
	pomegranate = ab(DMG, row("Blast size")),
	pomegranate_clone = ab(row("Reach"), row("Shadow time")),
	ruby_rip = ab(DMG, row("Root time")),
	watermelon_slam = ab(DMG, row("Splash size")),
	rolling_melon = ab(DMG, row("Steering")),
	watermelon_machinegun = ab(DMG, row("Shooting time")),
	sunflower_beam = ab(DMG, row("Heating speed")),
	sunflower_orbs = ab(DMG, row("Healing")),
	sunflower_flash = ab(DMG, row("Blind time")),
}
local function weapon(special) return { row("Attack speed"), DMG, special } end
M.Weapons = {
	sword = weapon(row("Knock-back")),
	twins = weapon(row("Reach")),
	thornsteel = weapon(row("Wider cuts")),
	katana = weapon(row("Reach")),
	maul = weapon(row("Splash size")),
	thornbow = weapon(row("Easier aim")),
	wand = weapon(row("Range")),
	stinger = weapon({ name = "Stings", sign = "+", each = 1, unit = "" }),
}
for id, r in pairs(M.Weapons) do M.Rows[id] = r end
function M.text(id, track, n) -- what n steps in this row do, as a few letters
	local r = M.Rows[id][track]
	if n == 0 then return r.each and "0" or "0%" end
	if r.each then return r.sign .. r.each * n .. r.unit end
	if r.sign == "-" then return "-" .. math.floor((1 - (1 - M.STEP) ^ n) * 100 + 0.5) .. "%" end
	if M.Weapons[id] and track == 1 then return "+" .. math.floor(((1 - M.STEP) ^ -n - 1) * 100 + 0.5) .. "%" end
	return "+" .. math.floor(M.STEP * n * 100 + 0.5) .. "%"
end

------------------------------------------------------------ what somebody has
function M.key(id) return "Up_" .. id end
function M.lv(who, id, track)
	if not who then return 0 end
	if not who:IsA("Player") then
		who = Players:GetPlayerFromCharacter(who)
		if not who then return 0 end
	end
	local s = who:GetAttribute("Up_" .. id)
	return s and (string.byte(s, track) or 48) - 48 or 0
end
function M.gift(who, id) -- has a Mega plant, has a Tiny plant that taught this ability
	if who and not who:IsA("Player") then who = Players:GetPlayerFromCharacter(who) end
	local s = who and who:GetAttribute("Up_" .. id)
	if not s or #s < 4 then return false, false end
	return s:find("M", 4, true) ~= nil, s:find("T", 4, true) ~= nil
end
function M.cd(who, id)
	local _, tiny = M.gift(who, id)
	return (1 - M.STEP) ^ M.lv(who, id, 1) * (tiny and Looks.COOLDOWN or 1)
end -- always 10 percent of what is left, so it never gets to zero
function M.dmg(who, id) return (1 + M.STEP * M.lv(who, id, 2)) * (M.gift(who, id) and Looks.DAMAGE or 1) end
function M.sp(who, id) return 1 + M.STEP * M.lv(who, id, 3) end

function M.less(who, id, track) return (1 - M.STEP) ^ M.lv(who, id, track) end -- for rows with a minus

-- on the screens: calls set(seconds) now, and gives back what has to be connected to the attribute (by the script itself, so it ends with it):
-- player:GetAttributeChangedSignal(Up.key(id)):Connect(Up.live(player, id, seconds, function(v) … end))
function M.live(player, id, base, set)
	local function go() set(base * M.cd(player, id)) end
	go()
	return go
end
return M
