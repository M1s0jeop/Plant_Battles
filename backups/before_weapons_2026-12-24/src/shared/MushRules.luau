-- MushRules: the numbers of the mushroom's three abilities, for the server (the rules) and every screen (the same sizes, the same times).
local R = {}
R.CLOUD = { cooldown = 12, time = 11, inner = 9, outer = 24, speed = 22, damage = 3, every = 0.5, shadowTime = 8 }
-- Spore Guillotine: the slash plants a mushroom on the enemy's head, the second press chops it off. The riper, the harder.
R.CHOP = {
	cooldown = 6, range = 8, cone = 0.55, high = 8, strike = 0.15, slash = 15,
	chop = { 20, 35, 55 }, ripe = { 0, 1.6, 4 }, fast = 3, -- damage and seconds of the three sizes; three times as fast on somebody who is caught or stands in your cloud
	life = 9, reach = 45, fall = 0.5, hold = 2, spread = 12, spreadMost = 3,
}
R.MINE = {
	charges = 3, recharge = 10, reach = 120, most = 6, health = 20, grow = 12,
	trigger = { 4.5, 8.5 }, blast = { 16, 28 }, damage = 18, mist = 3, mistTime = 4, mark = 3, dizzy = 4.5,
	shadowTrigger = 6.5, shadowBlast = 11, shadowLife = 14,
}
function R.stage(grown)
	return grown >= R.CHOP.ripe[3] and 3 or grown >= R.CHOP.ripe[2] and 2 or 1
end
function R.swell(age) return math.clamp(age / R.MINE.grow, 0, 1) end
function R.trigger(k) return R.MINE.trigger[1] + (R.MINE.trigger[2] - R.MINE.trigger[1]) * k end
function R.blast(k) return R.MINE.blast[1] + (R.MINE.blast[2] - R.MINE.blast[1]) * k end
return R
