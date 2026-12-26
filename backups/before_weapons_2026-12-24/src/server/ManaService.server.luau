-- ManaService: keeps everybody's mana and says who may sprint. The numbers are in ReplicatedStorage.Mana, the keys and the look in SprintClient.
-- The speed itself is only raised on the runner's own screen: the WalkSpeed up here stays what it is, so every ability that slows somebody
-- down or gives a speed back keeps working without knowing about sprinting.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Mana = require(RS:WaitForChild("Mana"))
local Sprint = RS:WaitForChild("Abilities"):WaitForChild("Sprint")
local runs = {} -- [player] = a number that changes with every start and stop

local function set(plr, v, rate, wait)
	plr:SetAttribute("ManaV", math.clamp(v, 0, Mana.MAX))
	plr:SetAttribute("ManaR", rate)
	plr:SetAttribute("ManaT", workspace:GetServerTimeNow() + (wait or 0))
end
local function running(plr) return plr.Character and plr.Character:GetAttribute("Sprinting") == true end
local function stop(plr)
	runs[plr] = (runs[plr] or 0) + 1
	if not running(plr) then return end
	plr.Character:SetAttribute("Sprinting", nil)
	set(plr, Mana.now(plr), Mana.FILL, Mana.WAIT)
end
local function start(plr)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or running(plr) then return end
	local have = Mana.now(plr)
	if have < Mana.START then return end
	runs[plr] = (runs[plr] or 0) + 1
	local id = runs[plr]
	set(plr, have, -Mana.SPRINT)
	char:SetAttribute("Sprinting", true)
	task.delay(have / Mana.SPRINT, function() if runs[plr] == id then stop(plr) end end) -- out of breath
end
Sprint.OnServerEvent:Connect(function(plr, on) if on == true then start(plr) else stop(plr) end end)

function _G.SpendMana(plr, n)
	local have = Mana.now(plr)
	if have < n then return false end
	local run = running(plr)
	set(plr, have - n, run and -Mana.SPRINT or Mana.FILL, run and 0 or Mana.WAIT)
	if run then -- it will be empty sooner now
		runs[plr] += 1
		local id = runs[plr]
		task.delay((have - n) / Mana.SPRINT, function() if runs[plr] == id then stop(plr) end end)
	end
	return true
end

local function hook(plr)
	set(plr, Mana.MAX, Mana.FILL)
	plr.CharacterAdded:Connect(function()
		runs[plr] = (runs[plr] or 0) + 1
		set(plr, Mana.MAX, Mana.FILL)
	end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(plr) runs[plr] = nil end)
