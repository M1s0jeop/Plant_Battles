-- SporeGuillotineClient: first press: a slash that plants a mushroom on a head. Second press: off with it.
-- While one of yours is growing, the button shows CHOP, RIPE! or FAR (more than 45 studs away).
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("MushRules"))
local Moves = require(RS:WaitForChild("MushMoves"))
local SporeGuillotine = RS:WaitForChild("Abilities"):WaitForChild("SporeGuillotine")

local char, player = script.Parent, Players.LocalPlayer
local COOLDOWN = Rules.CHOP.cooldown
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("spore_guillotine")):Connect(Up.live(myself, "spore_guillotine", COOLDOWN, function(v) COOLDOWN = v end))
local pressed = 0
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do if id == "spore_guillotine" then return KEYS[slot] end end
end
local function left() return (player:GetAttribute("SporeReady") or 0) - workspace:GetServerTimeNow() end -- the server knows when it is ready
RunService.Heartbeat:Connect(function()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	local word, first = Moves.crop()
	_G.AbilityCooldowns["spore_guillotine"] = first and { lastUsed = 0, cd = 0, stackText = word } or { lastUsed = tick() - COOLDOWN + math.max(0, left()), cd = COOLDOWN, stackText = word }
end)
UIS.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= myKey() or tick() - pressed < 0.35 then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	local word, first = Moves.crop()
	if word and word ~= "FAR" then
		pressed = tick()
		SporeGuillotine:FireServer()
		Moves.call(char)
	elseif not first and left() <= 0 then
		pressed = tick()
		SporeGuillotine:FireServer()
		Moves.slash(char)
	end
end)
