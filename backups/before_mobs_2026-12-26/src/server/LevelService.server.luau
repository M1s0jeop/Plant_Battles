-- LevelService: puts an upgrade point into an ability or a main weapon. What the rows do and what levels give is written in Upgrades, QuestService keeps and saves it.
-- QuestRemotes.Upgrade(id, track) -> true if the point was taken
local RS = game:GetService("ReplicatedStorage")
local Up = require(RS:WaitForChild("Upgrades"))
RS:WaitForChild("QuestRemotes"):WaitForChild("Upgrade").OnServerInvoke = function(plr, id, track)
	local d = _G.LevelData and _G.LevelData(plr)
	if not d or type(id) ~= "string" or not Up.Rows[id] or (track ~= 1 and track ~= 2 and track ~= 3) then return false end
	if _G.Points(plr) < 1 then return false end
	if Up.Weapons[id] then -- only what is yours
		if not plr:GetAttribute("DevMode") and not table.find(_G.WeaponData(plr).owned, id) then return false end
	elseif not (_G.HasAbility and _G.HasAbility(plr, id)) then
		return false
	end
	local u = d.up[id] or { 0, 0, 0 }
	if u[track] >= Up.MAX then return false end
	u[track] += 1
	d.up[id] = u
	_G.LevelChanged(plr)
	return true
end
print("LevelService loaded")
