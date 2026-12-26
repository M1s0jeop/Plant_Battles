-- PlantSkins: every look a plant can wear. A skin changes the plant in your garden and all three of its abilities, never the rules.
-- What you own and wear is saved by QuestService (next to the nectar) and changed by SkinHandler. The look you wear is a player attribute that everybody can read.
-- scene: the place in ShowScenes behind it in the skin hall; several skins can share one, without it it is the garden.
-- A new skin needs: a line here, a look in VineFX (V.Look[id]) that the plant's *Moves module understands, and stages in PlantVisuals.
local Players = game:GetService("Players")
local rgb = Color3.fromRGB
local M = {}

M.Skins = {
	["Vine Plant"] = {
		{ id = "Christmas", scene = "Christmas", name = "Candy Cane Vine", price = 150, line = "Candy canes, fir garlands and fairy lights.", face = rgb(226, 48, 60), lip = rgb(150, 18, 40) },
	},
	["Coconut Palm"] = {
		{ id = "Christmas", scene = "Christmas", name = "Jolly Palm", price = 300, line = "Bauble fists, a snowman shield and a sleigh cannon.", face = rgb(226, 48, 60), lip = rgb(150, 18, 40) },
	},
}
function M.find(plant, id)
	for _, s in ipairs(M.Skins[plant] or {}) do if s.id == id then return s end end
end
function M.attribute(plant) return "Skin_" .. string.gsub(plant, " ", "_") end
-- who: a character, a player or a user id. Returns the id of the skin, or nil for the ordinary look
function M.of(who, plant)
	if type(who) == "number" then who = Players:GetPlayerByUserId(who)
	elseif who and who:IsA("Model") then who = Players:GetPlayerFromCharacter(who) end
	return who and who:GetAttribute(M.attribute(plant)) or nil
end
return M
