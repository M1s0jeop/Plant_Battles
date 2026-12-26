-- PlantModels: how the 13 plants are put together from the shapes in PlantAssets and AbilityAssets, three stages each. PlantVisuals calls it.
-- Everything is written in studs, for an ordinary plant of stage 3. Heights: onion 2.6, melon 3.4, mushroom 4.4, rose 5.5, kiwi 6.6, tomato 7.8, vine 9.2,
-- flytrap 10.8, pomegranate 12.6, sunflower 15, banana 17, walnut 20, coconut 25.
-- c (one plant that is being built): c.put(name, cf, size, color, shadow), c.fruit(family, cf, size, shadow) for what is special about it (that is what a
-- shiny plant changes), c.r(a, b) chance from its own seed, c.leaf(k) a green, c.var which colour its fruits have.
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, pi, rad = math.sin, math.cos, math.pi, math.rad
local M = {}

-- the fruits and flowers: the ordinary colour first, then the rarer ones. raw: not ripe yet. twin: the white one for shiny plants
M.Fruits = {
	tomato = { "tmTomato", "ptTomato2", "ptTomato3", raw = "ptTomatoRaw", twin = "tmTomato_g" },
	rose = { "ptRose1", "ptRose2", "ptRose3", "ptRose4", "ptRose5", twin = "roRose_g" },
	blossom = { "vnFlower", "ptBlossom2", "ptBlossom3", "ptBlossom4", twin = "vnFlower_g" },
	kiwi = { "kwFuzz", "ptKiwi2", twin = "kwFuzz_g" },
	pome = { "pmFruit", "ptPome2", "ptPome3", twin = "pmFruit_g" },
	melon = { "wmMelon", "ptMelon3", "ptMelon2", twin = "wmMelon_g" },
	cap = { "ptCap1", "ptCap3", "ptCap2", twin = "ptCap1_g" },
	bunch = { "ptBunch1", "ptBunch3", "ptBunch2", raw = "ptBunch2", twin = "ptBunch1_g" },
	coco = { "ptCoco1", "ptCoco3", "ptCoco2", raw = "ptCoco2", twin = "ptCoco1_g" },
	husk = { "ptHusk1", twin = "ptHusk1_g" },
	jawTop = { "ftJawTop", "ptJawTop2", "ptJawTop3", twin = "ftJawTop_g" },
	jawLow = { "ftJawLow", "ptJawLow2", "ptJawLow3", twin = "ftJawLow_g" },
	sun = { "ptSun1", "ptSun2", "ptSun3", twin = "ptSun1_g" },
	onion = { "onWhite", "ptOnion2", "onWhite", twin = "onWhite_g" },
	pom = { "ptPom1", "ptPom2", "ptPom3", twin = "ptPom1_g" },
}

local function dir(a, r, y) return V(sin(a) * r, y or 0, cos(a) * r) end -- a = 0 is the front (+Z)
local function lay(p, yaw, up, roll) return C(p) * A(0, yaw, 0) * A(-up, 0, 0) * A(0, 0, roll or 0) end -- for leaves: +Z goes that way, `up` above the horizon
local function face(p, d) -- +Y goes along d
	d = d.Unit
	local x = d:Cross(V(0, 0, 1))
	x = x.Magnitude > 0.05 and x.Unit or V(1, 0, 0)
	return CFrame.fromMatrix(p, x, d, x:Cross(d))
end
local function soil(c, r, h) c.put("ptSoil", C(0, 0.03, 0) * A(0, c.r(0, 6), 0), V(r, h or r * 0.9, r)) end
local function hang(c, p, q) -- a thin stalk from p down to q
	local d = (q - p).Magnitude
	if d > 0.05 then c.block(CFrame.lookAt((p + q) / 2, q, V(1, 0, 0)), V(0.09, 0.09, d), c.stalk) end
end

------------------------------------------------------------ Spring Onion
local function onion(c, p, s, top, lean, yaw, flower)
	local cf = C(p) * A(0, yaw, 0) * A(lean, 0, 0)
	c.fruit("onion", cf * C(0, 0.34 * s, 0), s, true)
	c.put("ptOnionTop", cf * C(0, 1.02 * s, 0) * A(0, c.r(0, 6), 0), V(1.15 * s + top * 0.25, top, 1.15 * s + top * 0.25), c.tint)
	if flower then
		c.put("ptCurl", cf * C(0, 1.0 * s, 0), V(0.05, top * 1.05, 0.05), c.leaf(0.8))
		c.fruit("pom", cf * C(0, 1.0 * s + top * 1.12, 0) * A(c.r(-0.2, 0.2), 0, 0), flower)
	end
end
local function onion1(c) soil(c, 0.72) onion(c, V(0, 0.1, 0), 0.36, 0.72, 0.05, 0) end
local function onion2(c)
	soil(c, 1.0)
	onion(c, V(-0.3, 0.1, 0.1), 0.44, 1.02, -0.06, 0)
	onion(c, V(0.36, 0.1, -0.06), 0.4, 0.84, 0.1, 1.4)
	onion(c, V(0.04, 0.1, 0.42), 0.32, 0.66, 0.12, 0.3)
end
local function onion3(c)
	soil(c, 1.35, 1.1)
	onion(c, V(0, 0.12, -0.05), 0.6, 1.3, 0.02, 0, 0.62)
	for i = 0, 3 + c.n(0, 1) do
		local a = i * 1.35 + c.r(0, 0.5)
		onion(c, dir(a, c.r(0.56, 0.7), 0.1), c.r(0.42, 0.54), c.r(0.85, 1.2), c.r(0.08, 0.2), a, i == 2 and 0.46)
	end
end

------------------------------------------------------------ Watermelon
local function melonLeaves(c, n, r, s0, s1, tint)
	for i = 0, n - 1 do
		local a = (i + 0.4) / n * 2 * pi + c.r(-0.15, 0.15)
		c.put("ptMelonLeaf", C(dir(a, r * c.r(0.85, 1.08), 0.05)) * A(0, a + c.r(-0.4, 0.4), 0) * A(c.r(0.05, 0.25), 0, 0), c.r(s0, s1), c.tint, i % 2 == 0)
	end
end
local function melon1(c)
	soil(c, 1.0)
	c.put("ptMelonLeaf", C(0.1, 0.1, 0) * A(0, 0.9, 0) * A(0.2, 0, 0), 1.05, c.tint, true)
	c.put("ptMelonLeaf", C(-0.12, 0.1, 0.05) * A(0, -2.1, 0) * A(0.3, 0, 0), 0.85, c.tint)
	c.fruit("melon", C(0.2, 0.36, 0.5) * A(1.2, 0.3, 0), 0.4)
end
local function melon2(c)
	soil(c, 1.6, 1.1)
	c.put("ptMelonVine", A(0, c.r(0, 6), 0), 1.3, c.tint)
	c.fruit("melon", C(0, 0.84, 0.15) * A(0, c.r(-0.6, 0.6), 0) * A(1.1, 0, 0), 1.35, true)
	melonLeaves(c, 5, 1.15, 1.2, 1.5)
	c.put("ptMelonBloom", C(-0.7, 0.62, 1.05) * A(0.5, 0, 0.3), 0.6, c.tint)
end
local function melon3(c)
	soil(c, 2.5, 1.4)
	c.put("ptMelonVine", C(0, 0.05, 0) * A(0, c.r(0, 6), 0), V(2.35, 2, 2.35), c.tint)
	c.fruit("melon", C(-0.15, 1.6, 0) * A(0, c.r(-0.7, 0.3), 0) * A(1.05, 0, 0), V(2.75, 2.9, 2.75), true)
	c.fruit("melon", C(1.75, 0.8, 1.15) * A(0, c.r(0.6, 1.6), 0) * A(1.25, 0, 0), c.r(1.1, 1.4), true)
	if c.n(0, 1) == 1 then c.fruit("melon", C(-1.75, 0.6, 1.2) * A(0, -0.8, 0) * A(1.2, 0, 0), c.r(0.75, 0.95), true) end
	melonLeaves(c, 8, 2.15, 1.8, 2.4)
	c.put("ptMelonLeaf", C(0.2, 0.6, -1.3) * A(0, 0.4, 0) * A(-0.25, 0, 0), 3.4, c.tint, true)
	for i = 0, 2 do local a = 0.5 + i * 2.2 + c.r(-0.3, 0.3) c.put("ptMelonBloom", face(dir(a, 1.95, 0.85 + i * 0.12), dir(a, 0.7, 1)), c.r(0.8, 1), c.tint) end
end

------------------------------------------------------------ Mushroom
local function shroom(c, p, h, w, yaw, lean, shadow)
	local cf = C(p) * A(0, yaw, 0) * A(lean, 0, 0)
	c.put("ptShroomStem", cf, V(w * 0.62, h, w * 0.62), nil, shadow)
	c.fruit("cap", cf * C(0, h * 0.96, 0) * A(lean * 0.6, c.r(0, 6), 0), V(w, w * 0.98, w), shadow)
end
local function shroom1(c) soil(c, 0.85) shroom(c, V(0, 0.12, 0), 0.75, 1.05, 0.4, 0.06, true) shroom(c, V(0.5, 0.1, 0.35), 0.34, 0.5, 1, 0.2) end
local function shroom2(c)
	soil(c, 1.25)
	shroom(c, V(-0.1, 0.12, 0), 1.6, 2.05, 0.4, 0.07, true)
	shroom(c, V(0.86, 0.1, 0.5), 0.75, 1, 1, 0.2, true)
	shroom(c, V(-0.7, 0.1, 0.8), 0.45, 0.64, -0.8, 0.16)
end
local function shroom3(c)
	soil(c, 1.9, 1.5)
	shroom(c, V(-0.1, 0.15, -0.1), 2.85, c.r(3.6, 4.1), c.r(0, 6), 0.05, true)
	shroom(c, V(1.35, 0.12, 0.7), 1.45, c.r(1.6, 1.95), 1.1, 0.16, true)
	shroom(c, V(-1.25, 0.12, 0.85), 0.95, c.r(1.15, 1.45), -0.9, 0.2, true)
	for i = 1, 1 + c.n(0, 2) do local a = 0.2 + i * 1.9 shroom(c, dir(a, 1.6, 0.1), 0.45, c.r(0.5, 0.7), a, 0.25) end
end

------------------------------------------------------------ Rose Bush
local function cane(c, p, yaw, lean, h, rose)
	local cf = C(p) * A(0, yaw, 0) * A(lean, 0, 0)
	c.put("ptCane", cf, V(h, h, h), c.tint)
	c.put("ptFeather", cf * C(0, h * 0.5, h * 0.06) * A(0, 1.7, 0) * A(-0.4, 0, 0), h * 0.3, c.leaf(0.4))
	c.put("ptFeather", cf * C(0, h * 0.68, h * 0.12) * A(0, -1.5, 0) * A(-0.3, 0, 0), h * 0.27, c.leaf(0.7))
	if rose then c.fruit("rose", cf * C(0, h * 1.02, h * 0.345) * A(0.62, 0, 0) * A(0, c.r(0, 6), 0), V(rose, rose * 1.15, rose), true) end
end
local function rose1(c) soil(c, 0.85) cane(c, V(0, 0.1, -0.1), 0.3, 0, 1.35, 0.62) cane(c, V(0.1, 0.1, -0.1), 2.6, 0.2, 0.8) end
local function rose2(c)
	soil(c, 1.3)
	c.put("ptPuffFine", C(0, 0.95, 0) * A(0, c.r(0, 6), 0), 0.95, c.leaf(0.15), true)
	for i = 0, 3 do local a = i * 1.6 + 0.4 cane(c, dir(a, 0.2, 0.1), a, 0.1 + i % 2 * 0.15, 2.5 - i * 0.18, i < 3 and 0.8) end
end
local function rose3(c)
	soil(c, 1.95, 1.5)
	c.put("ptPuffFine", C(0, 1.75, 0) * A(0, c.r(0, 6), 0), V(1.55, 1.7, 1.55), c.leaf(0.25), true)
	for i = 0, 3 do local a = i * pi / 2 + c.r(0.3, 1) c.put("ptPuffFine", C(dir(a, 1.12, c.r(1.05, 1.45))) * A(0, c.r(0, 6), 0), c.r(0.85, 1.05), c.leaf(i % 2 * 0.3), true) end
	cane(c, V(0, 0.1, 0), c.r(0, 6), -0.18, 4.75, 1.65)
	local n = 5 + c.n(0, 2)
	for i = 0, n - 1 do local a = i / n * 2 * pi + c.r(-0.2, 0.2) cane(c, dir(a, 0.25, 0.1), a, 0.12 + i % 2 * 0.24, 3.75 - i % 2 * 0.65, c.r(1.2, 1.5)) end
	for i = 0, 1 do local a = 0.9 + i * 2.7 c.fruit("rose", face(dir(a, 1.62, 1.5), dir(a, 1, 0.5)), c.r(0.85, 1.05)) end
end

------------------------------------------------------------ Kiwi Vine
local function kiwi(c, p, len, s)
	hang(c, p, p - V(0, len, 0))
	c.fruit("kiwi", C(p - V(0, len + 0.56 * s, 0)) * A(c.r(-0.15, 0.15), c.r(0, 6), c.r(-0.15, 0.15)), s, true)
end
local function kiwi1(c)
	soil(c, 0.9)
	c.put("ptStake", C(-0.12, 0, -0.1), V(3.4, 1.9, 3.4))
	c.put("ptSproutWood", C(0.05, 0.12, 0), V(1.8, 1.9, 1.8), c.tint, true)
	c.put("ptHeart", lay(V(0.05, 1.6, 0), 0.4, 0.5), 0.8, c.leaf(0.6))
	c.fruit("kiwi", C(0.24, 0.62, 0.26) * A(0.2, 0, 0.2), 0.3)
end
local function kiwi2(c)
	soil(c, 1.25)
	c.put("ptPergola", C(0, 0, 0), V(2.6, 3.2, 2.6), nil, true)
	c.put("ptWinder", C(0, 0.1, 0) * A(0, c.r(0, 6), 0), V(4.2, 3.1, 4.2))
	c.put("ptRoof", C(0, 3.15, 0) * A(0, c.r(0, 6), 0), V(1.35, 1.3, 1.35), c.leaf(0.4), true)
	for i = 0, 1 do local a = 0.7 + i * pi c.put("ptRoof", C(dir(a, 0.95, 2.95)) * A(0, a, 0), 0.85, c.leaf(0.1 + i * 0.4), true) end
	for i = 0, 2 do local a = i * 2.1 + 0.4 kiwi(c, dir(a, 0.85, 2.9), 0.15 + i * 0.12, 0.5) end
end
local function kiwi3(c)
	soil(c, 1.8, 1.4)
	c.put("ptPergola", C(0, 0, 0), V(4.4, 5.7, 4.4), nil, true)
	c.put("ptWinder", C(0, 0.1, 0) * A(0, c.r(0, 6), 0), V(6.4, 5.5, 6.4))
	c.put("ptRoof", C(0, 5.75, 0) * A(0, c.r(0, 6), 0), V(2, 1.9, 2), c.leaf(0.5), true)
	for i = 0, 3 do local a = i * pi / 2 c.put("ptRoof", C(dir(a, 1.65, 5.32 + c.r(-0.1, 0.12))) * A(0, c.r(0, 6), 0) * A(c.r(-0.1, 0.1), 0, 0), c.r(1.2, 1.4), c.leaf(c.r(0, 0.5)), true) end
	local n = 7 + c.n(0, 3)
	for i = 0, n - 1 do local a = i / n * 2 * pi + 0.2 kiwi(c, dir(a, i % 2 == 0 and 2 or 1.15, 5.15), c.r(0.1, 0.75), c.r(0.72, 0.95)) end
	for i = 0, 3 do local a = 0.7 + i * pi / 2 c.put("ptBlossom4", face(dir(a, 2.05, 5.62), dir(a, 0.6, 1)), 0.5, nil) end
	c.put("ptCurl", C(dir(0.6, 1.5, 5.2)) * A(pi, 0, 0.1), V(1.1, 1.3, 1.1), c.leaf(0.8))
	c.put("ptCurl", C(dir(3.9, 1.7, 5.2)) * A(pi, 0, -0.1), V(1.1, 1, 1.1), c.leaf(0.6))
end

------------------------------------------------------------ Tomato Plant
local function tomatoes(c, w, h, from, to, sizeOf, raw)
	for i = from, to do
		local k, a = 0.3 + i * 0.125, i * 2.4
		local p = V((sin(k * 7) * 0.022 + cos(a) * 0.17) * w, k * h, (cos(k * 6) * 0.02 - 0.02 + sin(a) * 0.17) * w)
		local s = sizeOf(i)
		c.fruit("tomato", C(p - V(0, s * 0.52, 0)) * A(c.r(-0.2, 0.2), c.r(0, 6), c.r(-0.2, 0.2)), s, true, i >= raw)
	end
end
local function feathers(c, h, n, from, to, l0, l1)
	for i = 0, n - 1 do
		local k = from + (to - from) * i / (n - 1)
		c.put("ptFeather", lay(V(0, k * h, 0), i * 2.4 + 0.7 + c.r(-0.2, 0.2), c.r(0, 0.4)), l0 + (l1 - l0) * k, c.leaf(k * 0.8))
	end
end
local function tomato1(c)
	soil(c, 0.85)
	c.put("ptStake", C(-0.1, 0, -0.12), V(3.6, 2.1, 3.6))
	c.put("ptTomatoStem", C(0, 0.1, 0), V(2.4, 1.6, 2.4), c.tint)
	feathers(c, 1.65, 5, 0.35, 1, 0.75, 0.6)
	c.fruit("tomato", C(0.28, 0.72, 0.24), 0.3, false, true)
end
local function tomato2(c)
	soil(c, 1.25)
	c.put("ptStake", C(-0.12, 0, -0.14), V(5, 4.4, 5), nil, true)
	c.put("ptTomatoStem", C(0, 0.1, 0), V(4.4, 4, 4.4), c.tint, true)
	feathers(c, 4.1, 9, 0.2, 1, 1.5, 1)
	tomatoes(c, 4.4, 4.1, 0, 3, function(i) return 0.72 - i * 0.05 end, 1)
end
local function tomato3(c)
	soil(c, 1.8, 1.4)
	c.put("ptStake", C(-0.16, 0, -0.2), V(8, 7.6, 8), nil, true)
	c.put("ptTomatoStem", C(0, 0.1, 0), V(8, 7, 8), c.tint, true)
	feathers(c, 7.1, 14, 0.14, 1, 2.3, 1.4)
	for i = 0, 2 do c.put("ptFeather", lay(V(0, 7, 0), i * 2.1, 0.9), 1.2, c.leaf(0.9)) end
	tomatoes(c, 8, 7.1, 0, 5, function(i) return c.r(1.25, 1.45) - i * 0.09 end, 5)
	for i = 0, c.n(1, 3) do local a = 1 + i * 2.1 c.fruit("tomato", C(dir(a, 0.72, 1.55 + i * 0.95)) * A(0.2, i, 0.1), c.r(0.75, 0.95), true, i == 2) end
end

------------------------------------------------------------ Vine Plant
local function blooms(c, h, n, s0, s1, r)
	for i = 1, n do -- big leaves between them
		local k, a = 0.12 + (i - 0.5) / n * 0.82, i * 2.4 + 1.3
		local d = V(sin(a) * (0.225 - k * 0.09) * h, 0, cos(a) * 0.07 * h)
		c.put("ptHeart", lay(V(0, k * h, 0) + d, math.atan2(d.X * 0.5, d.Z * 2), c.r(0, 0.6)), c.r(0.95, 1.2) * s1, c.leaf(k), true)
	end
	for i = 1, n do
		local k = 0.2 + (i - 0.5) / n * 0.8
		local a = i * 2.4 + c.r(-0.2, 0.2)
		local d = V(sin(a) * (0.235 - k * 0.09) * h, 0, cos(a) * 0.075 * h)
		c.fruit("blossom", face(V(0, k * h, 0) + d * 1.12, V(d.X * 0.7, 0.35 * r, d.Z * 2.4)) * A(0, c.r(0, 6), 0), c.r(s0, s1))
	end
end
local function vine1(c)
	soil(c, 0.9)
	c.put("ptTrellis", C(0, 0, 0), V(2.4, 2.3, 2.4))
	c.put("ptSnake1", C(0, 0.1, 0), V(2.4, 1.7, 2.4), c.tint)
	c.fruit("blossom", face(V(0.18, 1.72, 0.2), V(0.2, 0.4, 1)), 0.42)
	c.fruit("blossom", face(V(-0.4, 0.95, 0.22), V(-0.4, 0.3, 1)), 0.34)
end
local function vine2(c)
	soil(c, 1.3)
	c.put("ptTrellis", C(0, 0, 0), V(5.2, 5.2, 5.2), nil, true)
	c.put("ptSnake1", C(0, 0.1, 0), V(5.2, 4.4, 5.2), c.tint, true)
	c.put("ptSnake2", C(0, 0.1, 0), V(5, 3.4, 5), c.tint)
	blooms(c, 4.4, 5, 0.62, 0.8, 1)
end
local function vine3(c)
	soil(c, 2, 1.5)
	c.put("ptTrellis", C(0, 0, 0), V(9, 9.1, 9), nil, true)
	c.put("ptSnake1", C(0, 0.1, 0), V(9, 9, 9), c.tint, true)
	c.put("ptSnake2", C(0, 0.1, 0), V(9, 8.4, 9), c.tint, true)
	blooms(c, 8.7, 9 + c.n(0, 3), 1.1, 1.5, 2)
	for i = 0, 5 do local a = i * 1.05 + c.r(0, 0.4) c.put("ptHeart", lay(dir(a, 0.8, 0.3 + i % 2 * 0.3), a, c.r(0.2, 0.7)), c.r(1.1, 1.5), c.leaf(c.r(0, 0.7))) end
	for i = 0, 2 do local x = -1.3 + i * 1.3 c.put("ptCurl", C(x, 7.2 - math.abs(x) * 0.8, 0.3) * A(pi, c.r(0, 6), 0), V(1.6, c.r(1.2, 1.9), 1.6), c.leaf(0.9)) end
end

------------------------------------------------------------ Venus Flytrap
local function head(c, cf, s, open) -- cf: -Z is where it looks, the hinge at its origin
	c.put("ftCollar", cf * A(-pi / 2, 0, 0) * C(0, -0.36 * s, 0), s * 0.62, c.tint)
	c.fruit("jawTop", cf * C(0, 0.04 * s, 0) * A(open * 0.62, 0, 0), s, true)
	c.fruit("jawLow", cf * C(0, -0.04 * s, 0) * A(-open * 0.38, 0, 0) * A(0, 0, pi), s, true)
end
local function neck(c, p, yaw, h, s, open, up)
	local cf = C(p) * A(0, yaw, 0)
	c.put("ptNeck", cf, h, c.tint, true)
	head(c, cf * C(0, h * 1.03, h * 0.33) * A(0, pi, 0) * A(up, 0, 0), s, open)
end
local function rosette(c, n, len, off)
	for i = 0, n - 1 do local a = i / n * 2 * pi + off c.put("ftLeaf", lay(dir(a, len * 0.1, 0.16), a, c.r(0.1, 0.4)), V(len * 1.15, len, len * c.r(0.9, 1.1)), c.tint, true) end
end
local function trap1(c) soil(c, 1.05) rosette(c, 5, 0.85, 0.3) neck(c, V(0, 0.1, 0), c.r(-0.4, 0.4), 1.15, 0.95, 1, 0.25) end
local function trap2(c)
	soil(c, 1.6, 1.3)
	rosette(c, 7, 1.6, 0.2)
	c.put("ftBulb", C(0, 0.12, 0), V(1.25, 1.1, 1.25), c.tint, true)
	neck(c, V(0, 0.9, 0), c.r(-0.3, 0.3), 2.9, 2, c.r(0.7, 1.1), 0.25)
	neck(c, V(0.1, 0.7, 0), 2.2, 1.5, 1.1, 0.8, 0.1)
end
local function trap3(c)
	soil(c, 2.3, 1.6)
	rosette(c, 8, 2.7, 0.2)
	rosette(c, 5, 1.8, 0.6)
	c.put("ftBulb", C(0, 0.15, 0), V(2.3, 2, 2.3), c.tint, true)
	neck(c, V(0, 1.6, -0.1), c.r(-0.25, 0.25), 5.6, 3.5, c.r(0.85, 1.2), 0.3)
	neck(c, V(-0.3, 1.3, 0.1), -c.r(1.1, 1.5), 3.3, 2.2, c.r(0.5, 1.2), 0.15)
	neck(c, V(0.35, 1.2, 0), c.r(1.2, 1.7), 2.5, 1.8, c.r(0.5, 1.2), 0.1)
	if c.n(0, 1) == 1 then neck(c, V(0, 1.2, -0.3), 3.3, 1.9, 1.3, 0.6, 0) end
end

------------------------------------------------------------ Pomegranate Tree
local function puffs(c, list, name, a0, a1)
	for i, q in ipairs(list) do
		c.put(name, C(q[1] + V(c.r(-0.25, 0.25), c.r(-0.2, 0.2), c.r(-0.25, 0.25))) * A(0, c.r(0, 6), 0), V(q[2], q[2] * (q[3] or 1), q[2]) * c.r(0.93, 1.07), c.leaf(a0 + (a1 - a0) * (i % 3) / 2), true)
	end
end
local function pome(c, p, s, raw) c.fruit("pome", C(p) * A(0, c.r(0, 6), 0) * A(pi - c.r(0.1, 0.6), 0, 0), s, true, raw) end
local function pome1(c)
	soil(c, 1.05)
	c.put("ptSproutWood", C(0, 0.12, 0), 2, c.tint, true)
	c.fruit("pome", C(0.02, 1.86, 0.05) * A(0.2, 0, 0.1), 0.42)
end
local function pome2(c)
	soil(c, 1.6, 1.3)
	c.put("ptPomTrunk", C(0, 0, 0) * A(0, c.r(-0.4, 0.4), 0), V(8, 7.2, 8), nil, true)
	puffs(c, { { V(-1.2, 4.7, 0.3), 1.45 }, { V(1.25, 4.5, 0.5), 1.4 }, { V(0.1, 4.7, -1.2), 1.4 }, { V(0.1, 5.8, 0.1), 1.6 } }, "ptPuffFine", 0, 0.6)
	for i = 0, 3 do local a = i * 1.6 + 0.3 pome(c, dir(a, 1.5, 3.45 + i % 2 * 0.3), 0.8) end
end
local function pome3(c)
	soil(c, 2.2, 1.5)
	c.put("ptPomTrunk", C(0, 0, 0) * A(0, c.r(-0.4, 0.4), 0), V(12.6, 12.6, 12.6), nil, true)
	puffs(c, { { V(-2.35, 8.1, 0.6), 2.25 }, { V(2.3, 7.8, 1.1), 2.2 }, { V(0.2, 8, -2.3), 2.2 }, { V(0.2, 10.2, 0.2), 2.6 }, { V(-0.6, 7.7, 2), 1.7 } }, "ptPuffFine", 0, 0.7)
	local n = 8 + c.n(0, 3)
	for i = 0, n - 1 do
		local a = i / n * 2 * pi + c.r(-0.15, 0.15)
		local low = i % 2 == 0
		pome(c, dir(a, low and 2.7 or 3.5, low and c.r(5.7, 6.2) or c.r(6.9, 7.6)), c.r(1.35, 1.7))
	end
	for i = 0, 5 do local a = i * 1.05 + 0.5 c.put("ptBlossom5", face(dir(a, 2.1 + i % 2 * 1.4, 10.9 - i % 2 * 1.6), dir(a, 0.8, 0.8)), c.r(0.55, 0.75)) end
end

------------------------------------------------------------ Sunflower
local function bloom(c, cf, s) -- a flower head that looks along +Z
	c.fruit("sun", cf, V(s, s, s * 1.1), true)
	c.put("snDisc", cf * C(0, 0, 0.035 * s) * A(pi / 2, 0, 0), V(0.47, 0.5, 0.47) * s)
	c.put("ptSunBack", cf, V(0.43, 0.43, 0.4) * s, c.tint)
end
local function sun1(c)
	soil(c, 1)
	c.put("ptSprout", C(0, 0.1, 0), V(2, 2.2, 2), c.tint, true)
	bloom(c, C(0, 1.72, 0.12) * A(-0.35, 0, 0), 1)
end
local function sun2(c)
	soil(c, 1.4, 1.2)
	c.put("ptSunStem", C(0, 0, 0), V(9, 6.4, 9), c.tint, true)
	for i = 0, 4 do c.put("ptHeart", lay(V(0, 1.2 + i * 0.95, -0.1), i * 2.4 + 0.8, 0.35), 1.9 - i * 0.16, c.leaf(i * 0.2), true) end
	bloom(c, C(0, 6.35, 0.75) * A(0.12, 0, c.r(0, 1)), 3.1)
end
local function sun3(c)
	soil(c, 2, 1.5)
	c.put("ptSunStem", C(0, 0, 0), V(12, 12.1, 12), c.tint, true)
	for i = 0, 7 do c.put("ptHeart", lay(V(0, 1.3 + i * 1.18, -0.2), i * 2.4 + 0.8 + c.r(-0.2, 0.2), c.r(0.2, 0.5)), c.r(3, 3.4) - i * 0.2, c.leaf(i * 0.12), true) end
	bloom(c, C(0, 12, 1.1) * A(0.14, c.r(-0.15, 0.15), 0) * A(0, 0, c.r(0, 1)), c.r(5.7, 6.3))
	for i = 0, c.n(0, 2) do -- small ones on the side
		local a = ({ 1.25, -1.35, 2.9 })[i + 1]
		local y, h = 6.6 - i * 1.25, 2.1
		local cf = C(0, y, -0.2) * A(0, a, 0) * A(0.62, 0, 0)
		c.put("ptSunStem", cf, V(5, h, 5), c.tint)
		bloom(c, cf * C(0, h, 0.42) * A(-0.35, 0, 0), 1.9 - i * 0.2)
	end
end

------------------------------------------------------------ Banana Tree
local function fan(c, name, p, n, up, len, off, shadow)
	for i = 0, n - 1 do
		local a = (i + off) / n * 2 * pi + c.r(-0.14, 0.14)
		local l = len * c.r(0.92, 1.08)
		c.put(name, lay(p, a, up + c.r(-0.08, 0.08), c.r(-0.12, 0.12)), V(l * 1.15, l, l), c.leaf(c.r(0, 0.8)), shadow)
	end
end
local function banana1(c)
	soil(c, 1.05)
	c.put("ptBanTrunk", C(0, 0, 0), V(2.5, 1.5, 2.5), c.tint, true)
	fan(c, "ptBanLeaf", V(0.04, 1.45, 0), 4, 0.5, 1.7, 0.3, true)
	c.put("ptBanLeaf", lay(V(0.04, 1.4, 0), 1, 1.15), 1.4, c.leaf(1))
end
local function banana2(c)
	soil(c, 1.6, 1.3)
	c.put("ptBanTrunk", C(0, 0, 0), V(8, 5.4, 8), c.tint, true)
	fan(c, "ptBanLeaf", V(0.15, 5.3, 0), 6, 0.35, 3.9, 0.3, true)
	fan(c, "ptBanLeaf", V(0.15, 5.4, 0), 2, 1.05, 3.4, 0.6)
	hang(c, V(0.2, 5.4, 0.2), V(0.4, 5.3, 1.15)) c.fruit("bunch", C(0.4, 5.35, 1.15), V(1.9, 1.9, 1.9), true, true)
end
local function banana3(c)
	soil(c, 2.3, 1.6)
	c.put("ptBanTrunk", C(0, 0, 0), V(12.5, 11.6, 12.5), c.tint, true)
	fan(c, "ptBanLeaf", V(0.25, 11.3, 0), 6 + c.n(0, 1), 0.3, 6.4, 0.3, true)
	fan(c, "ptBanLeaf", V(0.25, 11.6, 0), 4, 0.85, 5.6, 0.8, true)
	fan(c, "ptBanLeaf", V(0.25, 11, 0), 3, -0.15, 5, 0.95, true)
	c.put("ptBanLeaf", lay(V(0.25, 11.7, 0), 2, 1.3), 5.2, c.leaf(1))
	hang(c, V(0.3, 11.6, 0.3), V(0.7, 11.35, 2.1)) c.fruit("bunch", C(0.7, 11.4, 2.1) * A(0, c.r(-0.4, 0.4), 0), V(5, 4.8, 5), true)
	if c.n(0, 2) == 0 then c.fruit("bunch", C(-0.9, 11.2, -1.6) * A(0, c.r(0, 3), 0), V(3.2, 3.2, 3.2), true) end
	c.put("ptSprout", C(1.75, 0.2, 0.9) * A(0, 1, 0), 1.6, c.tint)
end

------------------------------------------------------------ Walnut
local function husk(c, p, len, s) hang(c, p, p - V(0, len, 0)) c.fruit("husk", C(p - V(0, len + 0.7 * s, 0)) * A(c.r(-0.15, 0.15), c.r(0, 6), 0), s, true) end
local function walnut1(c)
	soil(c, 1.1)
	c.put("ptSproutWood", C(0, 0.12, 0), 2.6, c.tint, true)
	c.fruit("husk", C(0.5, 0.38, 0.45) * A(1.3, 0.6, 0), 0.6, true)
end
local function walnut2(c)
	soil(c, 1.8, 1.4)
	c.put("ptNutTrunk", C(0, 0, 0) * A(0, c.r(-0.3, 0.3), 0), V(9, 10.6, 9), nil, true)
	puffs(c, { { V(-1.8, 6.7, 0.7), 2.1 }, { V(1.8, 6.2, 1), 2 }, { V(0.6, 6.8, -1.8), 2.1 }, { V(-0.1, 8.6, 0), 2.4 } }, "ptPuff", 0.4, 1)
	for i = 0, 3 do local a = i * 1.6 + 0.4 husk(c, dir(a, 2, 5.5), 0.1 + i % 2 * 0.4, 0.8) end
end
local function walnut3(c)
	soil(c, 2.7, 1.8)
	c.put("ptNutTrunk", C(0, 0, 0) * A(0, c.r(-0.3, 0.3), 0), V(15, 19.6, 15), nil, true)
	puffs(c, { { V(-3.3, 12.2, 1.2), 3.3 }, { V(3.2, 11.4, 1.9), 3.2 }, { V(1.1, 12.6, -3.3), 3.3 }, { V(-0.3, 16.6, 0), 3.8 }, { V(-1.9, 14.9, -1.9), 2.7 }, { V(1.9, 15, 1.4), 2.7 }, { V(-0.4, 11.4, 3), 2.3 } }, "ptPuff", 0.35, 1)
	local n = 7 + c.n(0, 3)
	for i = 0, n - 1 do local a = i / n * 2 * pi + c.r(-0.2, 0.2) husk(c, dir(a, i % 2 == 0 and 3.6 or 2.4, 9.9 + c.r(-0.2, 0.3)), c.r(0.2, 1.3), c.r(1.25, 1.6)) end
	c.fruit("husk", C(1.9, 0.75, 1.5) * A(1.2, 0.8, 0), 1.2, true)
	c.put("ntKernel", C(-1.7, 0.7, 1.7) * A(0.4, 0.3, 0.2), 0.75, nil, true)
end

------------------------------------------------------------ Coconut Palm
local function nuts(c, p, n, r, s, raw)
	for i = 0, n - 1 do local a = i / n * 2 * pi + c.r(-0.2, 0.2) c.fruit("coco", C(p + dir(a, r, c.r(-0.25, 0.1) * s)) * A(0, a, 0) * A(c.r(0, 0.5), 0, 0), s * c.r(0.9, 1.1), true, raw and i % 2 == 0) end
end
local function sand(c, r, h) c.put("ptSand", C(0, 0.03, 0) * A(0, c.r(0, 6), 0), V(r, h, r)) end
local function palm1(c)
	sand(c, 1.25, 1.1)
	c.fruit("coco", C(0, 0.55, 0) * A(0.3, 0.3, 0.35), 1.25, true)
	fan(c, "ptPalmLeaf", V(0.05, 1.05, 0), 4, 0.6, 1.9, 0.2, true)
	c.put("ptPalmLeaf", lay(V(0.05, 1.05, 0), 1, 1.2), 1.5, c.leaf(1))
end
local function palm2(c)
	sand(c, 2, 1.5)
	c.put("ptPalmTrunk", C(0, 0, 0), V(15, 9.6, 15), nil, true)
	local top = V(2.4, 9.5, 0.3)
	fan(c, "ptPalmLeaf", top, 6, 0.1, 4.4, 0.2, true)
	fan(c, "ptPalmLeaf", top + V(0, 0.1, 0), 4, 0.6, 3.8, 0.6, true)
	nuts(c, top - V(0, 0.5, 0), 3, 0.62, 0.9, true)
end
local function palm3(c)
	sand(c, 2.9, 1.9)
	local trunk = A(0, c.r(-0.3, 0.3), 0) * A(0, 0, c.r(-0.03, 0.02))
	c.put("ptPalmTrunk", trunk, V(24, 21, 24), nil, true)
	local p = trunk * V(24 * 0.16, 21, 0.48)
	fan(c, "ptPalmLeaf", p, 7, 0, 7.2, 0.2, true)
	fan(c, "ptPalmLeaf", p + V(0, 0.2, 0), 5, 0.5, 6.6, 0.6, true)
	fan(c, "ptPalmLeaf", p + V(0, 0.3, 0), 2, 1.05, 5, 0.4)
	nuts(c, p - V(0, 0.85, 0), 4 + c.n(0, 2), 1.05, 1.55)
	c.fruit("coco", C(-1.5, 0.75, 1.4) * A(0.4, -0.5, 0.5), 1.35, true)
end

-- green: two greens every leaf lies between. top: where the name stands. glow: the light of a glowing one. gild: its fruits are yellow anyway, so a golden one has golden leaves too. air: what floats around a grown one
M.Plants = {
	["Spring Onion"] = { onion1, onion2, onion3, top = { 1.6, 2.2, 3.4 }, green = { rgb(66, 170, 62), rgb(118, 206, 70) }, glow = rgb(214, 150, 255), air = { rgb(216, 170, 255), rgb(255, 255, 255), 2 } },
	["Watermelon"] = { melon1, melon2, melon3, top = { 1.8, 2.6, 4.2 }, green = { rgb(66, 160, 60), rgb(120, 206, 74) }, glow = rgb(120, 255, 130), air = { rgb(255, 224, 110), rgb(190, 255, 150), 3 } },
	["Mushroom"] = { shroom1, shroom2, shroom3, top = { 2, 3.2, 5.3 }, green = { rgb(70, 150, 60), rgb(130, 200, 80) }, glow = rgb(255, 90, 80), air = { rgb(255, 222, 130), rgb(255, 246, 220), 4 } },
	["Rose Bush"] = { rose1, rose2, rose3, top = { 2.3, 3.7, 6.3 }, green = { rgb(54, 140, 56), rgb(108, 196, 78) }, glow = rgb(255, 70, 130), air = { rgb(255, 150, 180), rgb(255, 214, 226), 3 } },
	["Kiwi Vine"] = { kiwi1, kiwi2, kiwi3, top = { 2.4, 4.5, 7.5 }, green = { rgb(86, 168, 52), rgb(156, 214, 82) }, glow = rgb(180, 255, 70), air = { rgb(200, 255, 130), rgb(255, 250, 214), 3 } },
	["Tomato Plant"] = { tomato1, tomato2, tomato3, top = { 2.7, 5.2, 8.7 }, green = { rgb(62, 146, 50), rgb(126, 200, 70) }, glow = rgb(255, 80, 50), air = { rgb(255, 170, 120), rgb(190, 255, 150), 2 } },
	["Vine Plant"] = { vine1, vine2, vine3, top = { 2.9, 6, 10 }, green = { rgb(58, 150, 52), rgb(128, 208, 74) }, glow = rgb(200, 130, 255), air = { rgb(222, 188, 255), rgb(255, 240, 160), 3 } },
	["Venus Flytrap"] = { trap1, trap2, trap3, top = { 2.8, 6, 11.4 }, green = { rgb(60, 150, 52), rgb(130, 206, 70) }, glow = rgb(160, 255, 60), air = { rgb(180, 255, 110), rgb(255, 120, 170), 3 } },
	["Pomegranate Tree"] = { pome1, pome2, pome3, top = { 3.1, 8, 13.5 }, green = { rgb(38, 118, 56), rgb(98, 178, 70) }, glow = rgb(255, 50, 80), air = { rgb(255, 90, 120), rgb(255, 214, 100), 4 } },
	["Sunflower"] = { sun1, sun2, sun3, top = { 3.2, 8.8, 16 }, green = { rgb(62, 146, 50), rgb(124, 198, 68) }, gild = true, glow = rgb(255, 200, 40), air = { rgb(255, 224, 90), rgb(255, 250, 190), 4 } },
	["Banana Tree"] = { banana1, banana2, banana3, top = { 3.6, 9.6, 17.9 }, green = { rgb(84, 176, 56), rgb(150, 220, 78) }, gild = true, glow = rgb(255, 226, 60), air = { rgb(255, 236, 120), rgb(200, 255, 150), 3 } },
	["Walnut"] = { walnut1, walnut2, walnut3, top = { 3.6, 11.8, 20.9 }, green = { rgb(78, 156, 50), rgb(150, 208, 78) }, glow = rgb(255, 190, 90), air = { rgb(210, 236, 130), rgb(255, 226, 160), 3 } },
	["Coconut Palm"] = { palm1, palm2, palm3, top = { 3.9, 13.4, 25.8 }, green = { rgb(62, 158, 62), rgb(134, 208, 78) }, glow = rgb(120, 255, 220), air = { rgb(255, 246, 210), rgb(180, 240, 255), 3 } },
}
return M
