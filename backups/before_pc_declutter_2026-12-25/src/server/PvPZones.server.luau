-- PvPZones: the gardens are safe, everywhere else you can fight anyone.
-- Inside the hedge you get an invisible ForceField plus the PvPSafe attribute (CombatTargets skips those characters).
-- Mobs ignore the shield: MobSpawnerHandler subtracts health directly.

local Players = game:GetService("Players")
local Bloom = require(game:GetService("ReplicatedStorage"):WaitForChild("Bloom"))

while true do
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			local safe = Bloom.inHome(root.Position)
			local shield = char:FindFirstChild("PvPShield")
			if safe and not shield then
				shield = Instance.new("ForceField")
				shield.Name = "PvPShield"
				shield.Visible = false
				shield.Parent = char
			elseif not safe and shield then
				shield:Destroy()
			end
			char:SetAttribute("PvPSafe", safe or nil)
			if plr:GetAttribute("PvPHot") ~= not safe then plr:SetAttribute("PvPHot", not safe) end
		end
	end
	task.wait(0.15)
end
