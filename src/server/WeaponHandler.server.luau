-- WeaponHandler: choosing the main weapon and hatching eggs. What there is stands in WeaponRules, what somebody has is kept and saved by QuestService.
-- WeaponRemotes.Get()       -> { owned, worn, eggs, dev }, or nil while still loading. dev: in dev mode every weapon can be tried
-- WeaponRemotes.Pick(id)    -> the same again
-- WeaponRemotes.Hatch(egg)  -> { ups, egg (what it is in the end), id, new, nectar (instead of one you already have), state = the same again }, or nil
--   Studio only, to look at one: player attribute TestHatch = "Speckled 1100 katana" (taps with 1 upgrade the egg, the last three have to be 0)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Rules = require(RS:WaitForChild("WeaponRules"))
local remotes = RS:WaitForChild("WeaponRemotes")
local lastHatch = {}
local inStudio = game:GetService("RunService"):IsStudio()

local function view(plr)
	local w = _G.WeaponData and _G.WeaponData(plr)
	if not w then return end
	return { owned = w.owned, worn = plr:GetAttribute("Weapon") or w.worn, eggs = w.eggs, dev = plr:GetAttribute("DevMode") == true }
end
remotes:WaitForChild("Get").OnServerInvoke = view
remotes:WaitForChild("Pick").OnServerInvoke = function(plr, id)
	local w = _G.WeaponData and _G.WeaponData(plr)
	if not w then return end
	if type(id) == "string" and Rules.Weapons[id] and (table.find(w.owned, id) or plr:GetAttribute("DevMode")) then
		w.worn = id
		_G.WeaponChanged(plr)
	end
	return view(plr)
end
remotes:WaitForChild("Hatch").OnServerInvoke = function(plr, egg)
	local w = _G.WeaponData and _G.WeaponData(plr)
	if not w or type(egg) ~= "string" or not Rules.Eggs[egg] or (w.eggs[egg] or 0) < 1 then return end
	if os.clock() - (lastHatch[plr] or -9) < 0.8 then return end
	lastHatch[plr] = os.clock()
	w.eggs[egg] -= 1
	local have = {}
	for _, id in ipairs(w.owned) do have[id] = true end
	local ups, final, id = Rules.rollHatch(egg, have, plr:GetAttribute("DevMode") and 4 or 1)
	local test = inStudio and plr:GetAttribute("TestHatch")
	if test then
		local from, taps, what = test:match("(%a+) (%d+) (%a+)")
		if from == egg and Rules.Weapons[what] then
			ups, final, id = {}, egg, what
			for c in taps:gmatch("%d") do
				ups[#ups + 1] = c == "1"
				if c == "1" then final = Rules.Eggs[final].into end
			end
		end
	end
	local new, nectar = not have[id], nil
	if new then
		table.insert(w.owned, id)
	else
		nectar = Rules.TWICE[Rules.Weapons[id].rarity]
		_G.AddNectar(plr, nectar, "egg")
	end
	_G.WeaponChanged(plr, true) -- it is yours from here on, whatever happens to the animation
	return { ups = ups, egg = final, id = id, new = new, nectar = nectar, state = view(plr) }
end
Players.PlayerRemoving:Connect(function(plr) lastHatch[plr] = nil end)
print("WeaponHandler loaded")
