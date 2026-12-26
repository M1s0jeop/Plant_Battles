-- MelonRules: the numbers of the watermelon's abilities, for the server and every screen. All three are about height:
-- the big melon throws you up, the minigun's kick lifts you, and the slam hits harder the further you fall.
local R = {}
local clamp, rad = math.clamp, math.rad
local function smooth(k) k = clamp(k, 0, 1) return k * k * (3 - 2 * k) end

------------------------------------------------------------ 1. WATERMELON SLAM
R.SLAM_COOLDOWN = 4
R.TIERS = { -- from: how far you fell
	{ from = 0, radius = 15, damage = 25 },
	{ from = 50, radius = 25, damage = 50 },
	{ from = 150, radius = 45, damage = 80, push = 80 },
	{ from = 400, radius = 80, damage = 9999, push = 150 },
}
function R.tier(drop)
	for i = #R.TIERS, 1, -1 do if drop >= R.TIERS[i].from then return i end end
	return 1
end

------------------------------------------------------------ 2. MELON RODEO (the ability id is still rolling_melon)
R.RIDE_TIME, R.RIDE_COOLDOWN = 8, 14 -- the cooldown starts when you are off
R.RISE = 0.35 -- it swells up under your feet
local SMALL, BIG, GROW = 3, 4.8, 5
function R.size(t) return smooth(t / GROW) end -- 0 to 1
function R.radius(t) -- t: seconds since the start
	local r = SMALL + (BIG - SMALL) * R.size(t)
	if t < R.RISE then local k = t / R.RISE - 1 r *= math.max(0.05, 1 + 2.9 * k ^ 3 + 1.9 * k ^ 2) end
	return r
end
function R.topSpeed(t) return 22 + 14 * R.size(t) end
R.ACCEL, R.COAST = 32, 9 -- heavy: slow to start, slow to turn, slow to stop
R.ROLL_MIN_SPEED = 8 -- slower than this it flattens nobody
function R.rollDamage(size) return math.floor(12 + 10 * size) end
R.FLAT_TIME, R.FLAT_SPEED, R.FLAT_AGAIN = 1.8, 5, 2.6 -- flat as a pancake: only crawling. Before the same enemy can be flattened again
R.LEAP = 150 -- jumping off: about 57 studs high
R.TRAMPOLINE = 92 -- coming down on your own melon
R.KICK_SPEED, R.KICK_TIME = 74, 1.7
R.WAIT_TIME, R.DROP_TIME = 6, 1.2 -- how long it lies there after the jump, and after you fell off
function R.burstRadius(size) return 11 + 4 * size end
function R.burstDamage(size) return math.floor(20 + 14 * size) end
R.BURST_UP = 46
R.SMASH_REACH, R.SMASH_RADIUS, R.SMASH_DAMAGE, R.SMASH_UP = 7, 24, 35, 72 -- a slam this close to it bursts it: further, harder, higher

------------------------------------------------------------ 3. WATERMELON MINIGUN
R.GUN_TIME, R.GUN_COOLDOWN = 5, 14
R.GUN_WALK = 11 -- you can run with it
R.GUN_OPEN = 0.25 -- before the first seed
function R.ramp(t) return clamp((t - R.GUN_OPEN) / 1.3, 0, 1) end
function R.interval(t) return 0.2 - 0.13 * R.ramp(t) ^ 1.4 end
R.SEED_DAMAGE, R.SEED_SPEED, R.SEED_RANGE, R.SEED_SPREAD = 4, 165, 105, rad(2.4)
R.SEEDS = 14 -- so many seeds and the melon that grows on the enemy is ripe
R.SPROUT_TIME = 2.4 -- without new seeds it bursts early, and weaker
R.POP_DAMAGE, R.POP_SPLASH, R.POP_RADIUS, R.POP_UP = 20, 14, 10, 42
R.KICK_POWER, R.KICK_LIFT, R.KICK_SIDE = 350, 20, 28 -- how hard the gun pushes you in the air, and the fastest it gets you up and sideways
return R
