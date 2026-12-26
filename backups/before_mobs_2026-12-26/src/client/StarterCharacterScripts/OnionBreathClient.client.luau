-- OnionBreathClient: the key for Onion Breath. The bites start at once on your own screen; the rules are in OnionBreathHandler, the look in
-- OnionMoves, and what an enemy's stink does to your eyes in OnionClient.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Onion = require(RS:WaitForChild("OnionMoves"))
local OnionBreath = RS:WaitForChild("Abilities"):WaitForChild("OnionBreath")

local character = script.Parent
local COOLDOWN, BREATH_TIME = 12, 6 -- as in OnionBreathHandler
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("onion_breath")):Connect(Up.live(myself, "onion_breath", COOLDOWN, function(v) COOLDOWN = v BREATH_TIME = 6 * Up.sp(myself, "onion_breath") end))
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local lastUsed = -COOLDOWN
local function myKey()
	for s, id in pairs(_G.EquippedAbilities or {}) do if id == "onion_breath" then return KEYS[s] end end
	return nil
end
_G.AbilityCooldowns = _G.AbilityCooldowns or {}
local shownCooldown = { lastUsed = lastUsed, cd = COOLDOWN } -- the ability bar reads this
_G.AbilityCooldowns.onion_breath = shownCooldown
RunService.Heartbeat:Connect(function() shownCooldown.lastUsed, shownCooldown.cd = lastUsed, COOLDOWN end)
UIS.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= myKey() or tick() - lastUsed < COOLDOWN then return end
	local hum = character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	lastUsed = tick()
	OnionBreath:FireServer()
	Onion.breath(character, BREATH_TIME)
end)
