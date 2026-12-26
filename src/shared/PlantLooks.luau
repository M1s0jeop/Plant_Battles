-- PlantLooks: no two plants are the same. Which colours and shape a plant has comes from its id, so nothing has to be saved for that.
-- What is rare is rolled when a seed goes into the ground (GardenService) and saved with the plant: size = "Mega" or "Tiny", shiny = one of M.Shiny.
-- A Mega plant makes the abilities it has unlocked 10 percent stronger, a Tiny one cools them down 10 percent faster, on top of all upgrades (Upgrades reads it).
local rgb = Color3.fromRGB
local M = {}

M.Size = {
	Mega = { chance = 0.05, scale = 1.45, name = "Mega", color = rgb(255, 150, 50), text = "+10% damage" },
	Tiny = { chance = 0.05, scale = 0.55, name = "Tiny", color = rgb(110, 220, 255), text = "10% faster cooldowns" },
}
M.SizeOrder = { "Mega", "Tiny" }
M.Shiny = {
	Glow = { chance = 0.01, name = "Glowing", color = rgb(190, 255, 150) },
	Gold = { chance = 0.005, name = "Golden", color = rgb(255, 208, 64) },
	Crystal = { chance = 0.003, name = "Crystal", color = rgb(150, 230, 255) },
	Rainbow = { chance = 0.002, name = "Rainbow", color = rgb(255, 150, 220) },
}
M.ShinyOrder = { "Glow", "Gold", "Crystal", "Rainbow" }
M.DAMAGE, M.COOLDOWN = 1.1, 0.9

local function roll(list, order, luck)
	local r = math.random()
	for _, id in ipairs(order) do
		r -= list[id].chance * luck
		if r < 0 then return id end
	end
end
function M.roll(testing) return roll(M.Size, M.SizeOrder, testing and 7 or 1), roll(M.Shiny, M.ShinyOrder, testing and 30 or 1) end -- testing mode: mostly rare ones

-- the look of a planted plant: what PlantVisuals.build wants to know
function M.of(pl)
	local seed = 5381
	for i = 1, #pl.id do seed = (seed * 33 + pl.id:byte(i)) % 2147483647 end
	return { seed = seed, size = M.Size[pl.size] and pl.size or nil, shiny = M.Shiny[pl.shiny] and pl.shiny or nil }
end
function M.scale(look) -- everybody grows a little differently, on top of that Mega and Tiny
	if not look then return 1 end
	local own = look.seed and Random.new(look.seed):NextNumber(0.91, 1.09) or 1
	return own * (look.size and M.Size[look.size].scale or 1)
end
function M.title(size, shiny, plant) -- "Mega Golden Tomato Plant"
	return (size and M.Size[size].name .. " " or "") .. (shiny and M.Shiny[shiny].name .. " " or "") .. plant
end
function M.color(size, shiny) return shiny and M.Shiny[shiny].color or size and M.Size[size].color or nil end
return M
