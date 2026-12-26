-- StockClient: gets everything ready before you need it, so that the first cast does not stutter.
-- 1. all shapes and sounds of the abilities are loaded in the background after you join;
-- 2. for the abilities you have equipped, a stock of ready-made pieces is laid in, a few per frame (VineFX.warm).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local V = require(RS:WaitForChild("VineFX"))
local FX = require(RS:WaitForChild("BossFX"))
local Stock = require(RS:WaitForChild("EffectStock"))
local lp = Players.LocalPlayer

local PLANT = { vine_grapple = "Vine Plant", vine_cage = "Vine Plant", vine_thicket = "Vine Plant", coconut_slam = "Coconut Palm", coconut_shield = "Coconut Palm", coconut_cannon = "Coconut Palm" } -- the plants that have skins

task.spawn(function()
	task.wait(3)
	local list = RS:WaitForChild("AbilityAssets"):GetChildren()
	for i = 1, #list, 12 do -- in small helpings
		pcall(function() ContentProvider:PreloadAsync({ table.unpack(list, i, math.min(i + 11, #list)) }) end)
		task.wait(0.1)
	end
	local sounds = {}
	for _, id in pairs(FX.Snd) do
		local s = Instance.new("Sound")
		s.SoundId = id
		sounds[#sounds + 1] = s
	end
	for i = 1, #sounds, 8 do
		pcall(function() ContentProvider:PreloadAsync({ table.unpack(sounds, i, math.min(i + 7, #sounds)) }) end)
		task.wait(0.1)
	end
	for _, s in ipairs(sounds) do s:Destroy() end
end)

task.wait(2)
local ready = {} -- [ability .. look] = true
while true do
	for _, id in pairs(_G.EquippedAbilities or {}) do
		local look = PLANT[id] and V.skin(lp, PLANT[id])
		local key = tostring(id) .. (look and look.xmas and "*" or "")
		if not ready[key] then
			ready[key] = true
			if Stock[id] then V.warm(Stock[id], look) end
		end
	end
	task.wait(1)
end
