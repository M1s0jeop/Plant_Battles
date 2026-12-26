-- Bloom: shared numbers for the pollen loop. Fight -> collect pollen -> you bloom -> bring it to an awake honey hive -> rarer seed pack.

local rgb, V2, V3 = Color3.fromRGB, Vector2.new, Vector3.new
local Bloom = {}

-- how much pollen you carry decides how far you have bloomed
Bloom.STAGES = {
	{ at = 5, name = "Sprout", color = rgb(150, 226, 104) },
	{ at = 15, name = "Bud", color = rgb(96, 214, 190) },
	{ at = 30, name = "Bloom", color = rgb(255, 142, 180) },
	{ at = 60, name = "Wild Bloom", color = rgb(192, 124, 255) },
	{ at = 100, name = "Overgrown", color = rgb(255, 200, 70) },
}
function Bloom.stage(n)
	local s = 0
	for i, d in ipairs(Bloom.STAGES) do if n >= d.at then s = i end end
	return s, Bloom.STAGES[s]
end

-- bringing a bigger load at once gives a better seed pack
Bloom.TIERS = {
	{ at = 10, odds = { Common = 0.84, Rare = 0.15, Legendary = 0.01 } },
	{ at = 25, odds = { Common = 0.44, Rare = 0.48, Legendary = 0.08 } },
	{ at = 50, odds = { Common = 0, Rare = 0.75, Legendary = 0.25 } },
	{ at = 100, odds = { Common = 0, Rare = 0, Legendary = 1 } },
}
function Bloom.tier(n)
	local t = 0
	for i, d in ipairs(Bloom.TIERS) do if n >= d.at then t = i end end
	return t, Bloom.TIERS[t], Bloom.TIERS[t + 1]
end
Bloom.NECTAR_PER_POLLEN = 5

-- places
Bloom.HEART = V3(0, 23.8, -55)
Bloom.HEART_RADIUS = 17
-- honey hives (Map.Hives.Hive1, Hive2, ...): only a few are awake, and one that was used falls asleep while another wakes up elsewhere
Bloom.HIVES = { "Meadow", "Dunes", "East Rim", "Woods", "Forge Road", "Mire", "Frost Glade" }
Bloom.HIVES_AWAKE = 3
Bloom.HIVE_RADIUS = 8.5
Bloom.HIVE_SHIFT = 100 -- seconds until an unused hive moves on
Bloom.POUR_MIN, Bloom.POUR_TIME = 10, 2.5 -- pollen you need, seconds you have to stand there without being hit
function Bloom.inHome(p) return math.abs(p.X) < 141 and p.Z > 139 and p.Z < 378 end

Bloom.AREAS = {
	{ "HEARTBLOOM ISLAND", "Hold it when the flower opens", rgb(255, 150, 176), 0, -55, 50 },
	{ "FORGE TERRACE", "Malakor's gate", rgb(255, 150, 66), 0, -268, 72 },
	{ "COLOSSUS PIT", "Something huge sleeps here", rgb(150, 220, 255), 234, -222, 36 },
	{ "WHISPERING WOODS", "Shy violets and barkhounds", rgb(206, 150, 255), -205, -160, 125 },
	{ "FROST GLADE", "Mind the pengourds", rgb(170, 226, 255), 205, -170, 118 },
	{ "SUNSTONE DUNES", "Raptors and krugs", rgb(255, 206, 104), 220, 60, 122 },
	{ "GREEN MIRE", "Floods first when it rains", rgb(100, 230, 160), -205, 74, 112 },
}

-- the lanes as walking routes for the AI rivals
Bloom.LANES = {
	{ V2(0, 150), V2(0, 122), V2(2, 80), V2(-2, 45), V2(0, 14), V2(0, -14), V2(0, -30) },
	{ V2(0, -80), V2(0, -96), V2(0, -124), V2(-3, -150), V2(0, -184), V2(0, -222), V2(0, -246) },
	{ V2(-104, 150), V2(-104, 134), V2(-122, 118), V2(-158, 104), V2(-206, 72), V2(-234, 20), V2(-236, -50), V2(-224, -118), V2(-186, -194), V2(-128, -250), V2(-78, -262), V2(-46, -262) },
	{ V2(104, 150), V2(104, 134), V2(126, 116), V2(182, 88), V2(228, 46), V2(236, -20), V2(226, -86), V2(212, -140), V2(188, -194), V2(128, -250), V2(78, -262), V2(46, -262) },
	{ V2(-26, -55), V2(-42, -55), V2(-70, -55), V2(-104, -62), V2(-140, -72), V2(-180, -96), V2(-222, -112) },
	{ V2(26, -55), V2(42, -55), V2(70, -55), V2(108, -52), V2(155, -46), V2(196, -44), V2(236, -30) },
	{ V2(-3, -150), V2(-46, -158), V2(-92, -166) },
	{ V2(-3, -150), V2(44, -156), V2(88, -170), V2(142, -184), V2(188, -194), V2(214, -210), V2(232, -222) },
	{ V2(-2, 62), V2(-50, 60), V2(-88, 98), V2(-122, 118) },
	{ V2(0, 62), V2(56, 44), V2(104, 58), V2(150, 78), V2(182, 88) },
	{ V2(-186, -194), V2(-212, -206), V2(-236, -214) },
	{ V2(0, -30), V2(-26, -55), V2(0, -80), V2(26, -55), V2(0, -30) },
}
Bloom.ROAM = { V2(-92, -160), V2(-150, -96), V2(-230, -120), V2(-88, 90), V2(112, 66), V2(238, 80), V2(150, -30), V2(96, -178), V2(240, -60), V2(0, -200), V2(0, 60), V2(-60, 58), V2(64, 44), V2(-222, 34), V2(196, -190) }

return Bloom
