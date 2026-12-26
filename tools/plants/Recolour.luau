-- Recolour: other colours of the fruits and flowers, and a nearly white and a golden twin of everything that can be shiny (name .. "_g", name .. "_au").
-- It takes a finished mesh (ReplicatedStorage.PlantAssets or AbilityAssets) and only changes the colours in its corners, the shape stays the same.
local AS = game:GetService("AssetService")
local M = {}
local function red(h) return h < 0.045 or h > 0.86 end
local function swap(is, nh, ks, kv) return function(h, s, v) if is(h, s, v) then return nh, s * ks, v * kv end return h, s, v end end
local function tomato(h) return h < 0.06 or h > 0.9 end
local function pinkish(h, s) return h > 0.62 and h < 0.95 and s > 0.05 end
local function brown(h) return h > 0.02 and h < 0.135 end
local function yellow(h, s) return h > 0.09 and h < 0.17 and s > 0.6 end
-- M.LIST[new name] = { source, function(h, s, v) -> h, s, v }. Colours are HSV, all from 0 to 1
M.LIST = {
	ptTomato2 = { "tmTomato", swap(tomato, 0.125, 0.86, 1.06) },
	ptTomato3 = { "tmTomato", swap(tomato, 0.93, 0.62, 0.72) },
	ptTomatoRaw = { "tmTomato", swap(tomato, 0.24, 0.62, 0.92) },
	ptRose1 = { "roRose", swap(red, 0.965, 0.9, 1.5) },
	ptRose2 = { "roRose", swap(red, 0.93, 0.5, 1.5) },
	ptRose3 = { "roRose", swap(red, 0.13, 0.2, 1.75) },
	ptRose4 = { "roRose", swap(red, 0.12, 0.72, 1.65) },
	ptRose5 = { "roRose", swap(red, 0.77, 0.5, 1.5) },
	ptBlossom2 = { "vnFlower", swap(pinkish, 0.93, 1.5, 1) },
	ptBlossom3 = { "vnFlower", swap(pinkish, 0.58, 1.9, 1) },
	ptBlossom4 = { "vnFlower", swap(pinkish, 0.12, 0.35, 1.05) },
	ptBlossom5 = { "vnFlower", swap(pinkish, 0.025, 3.4, 1) },
	ptKiwi2 = { "kwFuzz", swap(brown, 0.115, 0.92, 1.4) },
	ptPome2 = { "pmFruit", swap(red, 0.03, 0.86, 1.2) },
	ptPome3 = { "pmFruit", swap(red, 0.83, 0.75, 0.9) },
	ptMelon2 = { "wmMelon", function(h, s, v) if h > 0.18 and h < 0.5 then return 0.135, v < 0.5 and 0.85 or 0.62, v < 0.5 and 0.94 or 1 end return h, s, v end },
	ptMelon3 = { "wmMelon", function(h, s, v) if h > 0.18 and h < 0.5 then return 0.36, v < 0.5 and 0.8 or 0.3, v < 0.5 and v * 0.62 or v * 0.9 end return h, s, v end },
	ptBunch2 = { "ptBunch1", swap(yellow, 0.235, 0.72, 0.86) },
	ptBunch3 = { "ptBunch1", swap(yellow, 0, 0.72, 0.84) },
	ptCoco2 = { "ptCoco1", swap(function(h, _, v) return v > 0.2 and h < 0.13 end, 0.24, 0.9, 1.25) },
	ptCoco3 = { "ptCoco1", swap(function(h, _, v) return v > 0.2 and h < 0.13 end, 0.085, 1.3, 1.5) },
	ptJawTop2 = { "ftJawTop", swap(red, 0.79, 0.86, 1) },
	ptJawLow2 = { "ftJawLow", swap(red, 0.79, 0.86, 1) },
	ptJawTop3 = { "ftJawTop", swap(red, 0.07, 0.95, 1.12) },
	ptJawLow3 = { "ftJawLow", swap(red, 0.07, 0.95, 1.12) },
	ptPom2 = { "ptPom1", function(h, s, v) return h, s * 0.18, v * 1.15 end },
	ptPom3 = { "ptPom1", function(_, s, v) return 0.94, s, v * 1.04 end },
	ptOnion2 = { "onWhite", function(h, s, v) if h > 0.16 and h < 0.4 and s > 0.12 then return h, s, v end return 0.89, 0.5, v * 0.86 end },
}
M.TWINS = { "ptPom1", "onWhite", "wmMelon", "ptCap1", "roRose", "tmTomato", "kwFuzz", "vnFlower", "ftJawTop", "ftJawLow", "ptSun1", "pmFruit", "ptBunch1", "ptHusk1", "ptCoco1" }
for _, n in ipairs(M.TWINS) do M.LIST[n .. "_g"], M.LIST[n .. "_au"] = { n, "twin" }, { n, "gold" } end
local AU = { Color3.fromRGB(206, 112, 8), Color3.fromRGB(255, 186, 22), Color3.fromRGB(255, 244, 150) }

-- a new part like `from`, with other colours
function M.make(name, from)
	local how = M.LIST[name][2]
	local m = AS:CreateEditableMeshAsync(from.MeshContent, { FixedSize = false })
	local ids = m:GetColors()
	if type(how) == "string" then
		local lo, hi, lum = 1, 0, {}
		for _, id in ipairs(ids) do
			local c = m:GetColor(id)
			lum[id] = c.R * 0.45 + c.G * 0.45 + c.B * 0.1
			lo, hi = math.min(lo, lum[id]), math.max(hi, lum[id])
		end
		for _, id in ipairs(ids) do
			local k = (lum[id] - lo) / math.max(0.01, hi - lo)
			local v = 0.62 + 0.38 * k
			m:SetColor(id, how == "twin" and Color3.new(v, v, v) or k < 0.5 and AU[1]:Lerp(AU[2], k * 2) or AU[2]:Lerp(AU[3], k * 2 - 1))
		end
	else
		for _, id in ipairs(ids) do
			local h, s, v = how(m:GetColor(id):ToHSV())
			m:SetColor(id, Color3.fromHSV(math.clamp(h, 0, 1), math.clamp(s, 0, 1), math.clamp(v, 0, 1)))
		end
	end
	local p = AS:CreateMeshPartAsync(Content.fromObject(m), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic })
	p.Name, p.Size = name, from.Size
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Material, p.Color, p.DoubleSided = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), true
	p:SetAttribute("Offset", from:GetAttribute("Offset"))
	return p
end
return M
