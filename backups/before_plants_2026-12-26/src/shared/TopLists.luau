-- TopLists: the four leaderboards at the back of the gardens. Counted and saved by LeaderboardService, drawn by LeaderboardClient,
-- the boards themselves stand in workspace.Map.Leaderboards (built by tools/map/basin/Leaderboards.luau).
local rgb = Color3.fromRGB
local T = {}
T.SHOWN = 10 -- places on a board
T.Order = { "damage", "kills", "nectar", "pollen" }
T.Lists = {
	damage = { title = "MOST DAMAGE", icon = "w_maul", face = rgb(255, 80, 78), lip = rgb(184, 28, 62) }, -- dealt to players, rivals and monsters
	kills = { title = "MOST KNOCKOUTS", icon = "duel", face = rgb(88, 186, 255), lip = rgb(38, 108, 210) }, -- players and rivals
	nectar = { title = "MOST NECTAR", icon = "nectar", face = rgb(255, 176, 46), lip = rgb(206, 98, 20) }, -- everything ever earned, spending does not take it away
	pollen = { title = "MOST SUNFLOWERS", icon = "plant_sunflower", face = rgb(79, 209, 58), lip = rgb(33, 134, 54) }, -- pollen picked up
}

function T.number(n) -- 12,345 … 1.23M
	n = math.floor(n)
	if n >= 1e9 then return string.format("%.2fB", math.floor(n / 1e7) / 100) end
	if n >= 1e6 then return string.format("%.2fM", math.floor(n / 1e4) / 100) end
	local s = tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (s:gsub("^,", ""))
end

return T
