-- Field: the shape of the Bloomfall Basin. Heights, biome blending, lanes and wall positions all come from here.
-- Two flat fighting levels: the upland (26) and the lowland along the river (20.5) that floods when it rains.
local V2, V, rgb = Vector2.new, Vector3.new, Color3.fromRGB
local F = {}

F.UP, F.LOW, F.BED, F.HOME, F.FORGE, F.ISLE = 26, 20.5, 18, 28, 36, 23.6
F.H = V2(0, -55) -- the Heartbloom island
F.F = V2(0, -265) -- forge terrace
F.Mire = V2(-192, 56)
F.Pit = V2(234, -222) -- Colossus
F.Rivers = {
	{ V2(310, -112), V2(262, -126), V2(212, -140), V2(150, -135), V2(98, -110), V2(46, -92) },
	{ V2(-46, -20), V2(-95, 18), V2(-145, 42), V2(-188, 56), V2(-236, 86), V2(-310, 112) },
}
F.Pools = { { V2(-212, 34), 21 }, { V2(-166, 74), 15 }, { V2(-228, 82), 17 } }
-- lanes: { half width, points }
F.Paths = {
	{ 9, V2(0, 122), V2(2, 80), V2(-2, 45), V2(0, 12) },
	{ 9, V2(0, -122), V2(-3, -150), V2(0, -184), V2(0, -222) },
	{ 7.5, V2(-104, 146), V2(-122, 118), V2(-158, 104), V2(-206, 72), V2(-234, 20), V2(-236, -50), V2(-224, -118), V2(-186, -194), V2(-128, -250), V2(-78, -262) },
	{ 7.5, V2(104, 146), V2(126, 116), V2(182, 88), V2(228, 46), V2(236, -20), V2(226, -86), V2(212, -140), V2(188, -194), V2(128, -250), V2(78, -262) },
	{ 5, V2(-66, -55), V2(-104, -62), V2(-140, -72), V2(-180, -96), V2(-222, -112) },
	{ 5, V2(66, -55), V2(108, -52), V2(155, -46), V2(196, -44), V2(236, -30) },
	{ 4.5, V2(0, -150), V2(-46, -158), V2(-92, -166) },
	{ 4.5, V2(0, -150), V2(44, -156), V2(88, -170), V2(142, -184), V2(188, -194) },
	{ 4.5, V2(-2, 62), V2(-50, 60), V2(-88, 98), V2(-122, 118) },
	{ 4.5, V2(0, 62), V2(56, 44), V2(104, 58), V2(150, 78), V2(182, 88) },
	{ 4.5, V2(188, -194), V2(212, -208), V2(232, -222) },
	{ 4.5, V2(-186, -194), V2(-212, -206), V2(-236, -214) },
	{ 9, V2(0, 140), V2(0, 360) },
	{ 7, V2(-104, 146), V2(-60, 158), V2(0, 160), V2(60, 158), V2(104, 146) },
}
-- jungle walls: { radius, height, points }
F.Walls = {
	{ 12, 13, V2(-54, -181), V2(-42, -204) },
	{ 13, 15, V2(-126, -186), V2(-146, -160), V2(-172, -136) },
	{ 11, 12, V2(-92, -112), V2(-120, -106) },
	{ 12, 14, V2(-184, -66), V2(-190, -38), V2(-172, -12) },
	{ 11, 11, V2(-118, -28), V2(-140, -8) },
	{ 11, 12, V2(-39, 86), V2(-43, 108) },
	{ 11, 12, V2(-116, 82), V2(-128, 90) },
	{ 11, 12, V2(42, 78), V2(56, 100) },
	{ 12, 14, V2(148, 48), V2(166, 34), V2(182, 10) },
	{ 11, 12, V2(88, 16), V2(116, 4) },
	{ 12, 14, V2(192, -78), V2(170, -92) },
	{ 11, 12, V2(110, -78), V2(134, -88) },
	{ 12, 13, V2(50, -190), V2(62, -206) },
	{ 11, 12, V2(120, -212), V2(136, -206) },
	{ 11, 12, V2(-262, -166), V2(-246, -162) },
	{ 11, 11, V2(262, 14), V2(268, 34) },
	{ 11, 13, V2(-176, -238), V2(-196, -240) },
	{ 11, 13, V2(182, -240), V2(200, -246) },
	{ 11, 12, V2(-262, -14), V2(-268, 6) },
	{ 10, 11, V2(112, 98), V2(126, 92) },
}
F.Brush = { -- { centre, radius }
	{ V2(-28, 28), 9 }, { V2(30, 26), 9 }, { V2(-34, -136), 9 }, { V2(36, -134), 9 }, { V2(-104, -86), 10 }, { V2(104, -30), 10 },
	{ V2(-208, -20), 9 }, { V2(208, -8), 9 }, { V2(-150, 88), 9 }, { V2(150, 98), 9 }, { V2(-154, -204), 9 }, { V2(156, -206), 9 },
	{ V2(-246, -132), 9 }, { V2(248, -92), 9 }, { V2(-78, 126), 8 }, { V2(76, 124), 8 }, { V2(-88, -196), 9 }, { V2(172, -120), 9 },
}

-- honey hives: bring pollen here { centre, direction the door looks }
F.Hives = { { V2(-68, 60), 2.4 }, { V2(190, 61), 0.5 }, { V2(147, -61), 0.2 }, { V2(-204, -120), 2.6 }, { V2(18, -170), 1.6 }, { V2(-216, 2), 1.2 }, { V2(114, -237), 2.9 } }

local function seg(p, a, b)
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
	return (p - (a + ab * t)).Magnitude, t
end
F.seg = seg
local function line(p, pts, from)
	local best = 1e9
	for i = from or 1, #pts - 1 do best = math.min(best, (seg(p, pts[i], pts[i + 1]))) end
	return best
end
F.line = line
local function sm(t) t = math.clamp(t, 0, 1) return t * t * (3 - 2 * t) end
F.sm = sm

function F.river(p) return math.min(line(p, F.Rivers[1]), line(p, F.Rivers[2])) end
function F.path(p) -- distance to the edge of the nearest lane, negative inside
	local best = 1e9
	for _, l in ipairs(F.Paths) do best = math.min(best, line(p, l, 2) - l[1]) end
	return best
end
function F.wall(p) -- distance to the nearest wall footprint
	local best = 1e9
	for _, w in ipairs(F.Walls) do best = math.min(best, line(p, w, 3) - w[1]) end
	return best
end
function F.inside(x, z) -- roughly how far inside the border cliffs
	local q = ((math.abs(x) / 290) ^ 4.5 + (math.abs(z + 72) / 238) ^ 4.5) ^ (1 / 4.5)
	local d = (1 - q) * 240
	if z > 60 then d = math.max(d, math.min(141 - math.abs(x), 374 - z)) end
	return d
end
function F.forge(x, z) return (((math.abs(x) / 80) ^ 4 + (math.abs(z + 265) / 47) ^ 4) ^ 0.25 - 1) * 55 end
local function ramp(h, along, side, width, top, len) -- a straight ramp falling from the terrace
	if along < -8 or along > len or side > width + 5 then return h end
	local r = F.FORGE + (top - F.FORGE) * math.clamp(along / len, 0, 1)
	return math.max(h, r - math.max(side - width, 0) * 2.2)
end

function F.height(x, z)
	local p = V2(x, z)
	local dH = (p - F.H).Magnitude
	local dr = F.river(p)
	local low = math.min(dH - 92, dr - 31, (p - F.Mire).Magnitude - 62)
	local h = F.LOW + (F.UP - F.LOW) * sm(low / 24)
	h = h + (F.HOME - h) * sm((z - 112) / 24) * sm((190 - math.abs(x)) / 30)
	local bed = math.min(dr - 12, math.abs(dH - 59) - 9)
	for _, q in ipairs(F.Pools) do bed = math.min(bed, (p - q[1]).Magnitude - q[2]) end
	if bed < 7 then h = F.BED + (h - F.BED) * sm(bed / 7) end
	if dH < 50 then h = F.BED + (F.ISLE - F.BED) * math.clamp((50 - dH) / 6, 0, 1) end
	local f = F.forge(x, z)
	if f < 5 then h = math.max(h, F.FORGE - math.max(f, 0) * 2) end
	h = ramp(h, -218 - z == 0 and 0 or (z + 218), math.abs(x), 17, F.UP, 38)
	h = ramp(h, math.abs(x) - 79, math.abs(z + 262), 14, F.UP, 40)
	return h
end

F.Biomes = {
	-- the game's bright light lifts colours a lot, so these look dull on paper
	{ name = "Meadow", at = V2(0, 0), r = 165, col = rgb(104, 152, 70), alt = rgb(84, 134, 60), path = rgb(184, 158, 112), bed = rgb(188, 170, 120) },
	{ name = "Home", at = V2(0, 245), r = 185, col = rgb(114, 162, 76), alt = rgb(96, 146, 66), path = rgb(190, 178, 154), bed = rgb(188, 170, 120) },
	{ name = "Woods", at = V2(-205, -165), r = 178, col = rgb(98, 74, 118), alt = rgb(78, 60, 100), path = rgb(136, 114, 138), bed = rgb(104, 94, 124) },
	{ name = "Forge", at = V2(0, -290), r = 108, col = rgb(68, 56, 66), alt = rgb(52, 42, 52), path = rgb(106, 90, 96), bed = rgb(64, 54, 64) },
	{ name = "Frost", at = V2(212, -178), r = 178, col = rgb(184, 194, 202), alt = rgb(158, 176, 194), path = rgb(138, 154, 174), bed = rgb(130, 158, 178) },
	{ name = "Sun", at = V2(222, 78), r = 172, col = rgb(206, 168, 100), alt = rgb(192, 146, 78), path = rgb(164, 114, 70), bed = rgb(192, 162, 108) },
	{ name = "Mire", at = V2(-212, 74), r = 160, col = rgb(72, 120, 76), alt = rgb(56, 100, 70), path = rgb(126, 110, 72), bed = rgb(98, 102, 64) },
}
function F.weights(x, z)
	local wx, wz = x + math.noise(x / 46, z / 46, 3.3) * 38, z + math.noise(x / 46, z / 46, 9.1) * 38
	local w, sum, best, bi = {}, 0, 0, 1
	for i, b in ipairs(F.Biomes) do
		w[i] = math.exp(-4.6 * ((V2(wx, wz) - b.at).Magnitude / b.r) ^ 1.7)
		sum += w[i]
		if w[i] > best then best, bi = w[i], i end
	end
	for i in ipairs(w) do w[i] /= math.max(sum, 1e-9) end
	return w, bi
end
function F.mix(w, key)
	local r, g, b = 0, 0, 0
	for i, q in ipairs(F.Biomes) do local c = q[key] r += c.R * w[i] g += c.G * w[i] b += c.B * w[i] end
	return Color3.new(r, g, b)
end
function F.biome(x, z) local _, i = F.weights(x, z) return F.Biomes[i].name end

function F.color(x, z, h, ny)
	local w = F.weights(x, z)
	local p = V2(x, z)
	local c = F.mix(w, "col"):Lerp(F.mix(w, "alt"), math.clamp(math.noise(x / 24, z / 24, 1.7) * 1.4 + 0.4, 0, 1))
	local dp = F.path(p) + math.noise(x / 9, z / 9, 5) * 3
	if dp < 3 then c = c:Lerp(F.mix(w, "path"), dp < 0 and 0.92 or 0.45) end
	if h < F.LOW - 0.5 and (p - F.H).Magnitude > 44 then c = c:Lerp(F.mix(w, "bed"), math.clamp((F.LOW - 0.3 - h) / 1.1, 0, 1) * 0.95) end
	if ny < 0.86 then c = c:Lerp(F.mix(w, "alt"):Lerp(rgb(120, 112, 118), 0.55), 0.8) end
	local k = 1 - 0.2 * sm(1 - F.wall(p) / 8) - 0.18 * sm(1 - (F.inside(x, z) - 6) / 16)
	return Color3.new(c.R * k, c.G * k, c.B * k)
end
return F
