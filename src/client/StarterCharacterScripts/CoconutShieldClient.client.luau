-- CoconutShieldClient: the key for Coconut Shield. The coconut closes at once on your own screen; the rules are in CoconutShieldHandler, the look in CocoCannon.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Cannon = require(RS:WaitForChild("CocoCannon"))
local Rules = require(RS:WaitForChild("CocoRules"))
local CoconutShield = RS:WaitForChild("Abilities"):WaitForChild("CoconutShield")

local character = script.Parent
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local COOLDOWN = Rules.SHIELD_COOLDOWN
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("coconut_shield")):Connect(Up.live(myself, "coconut_shield", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed = -COOLDOWN
local function myKey()
	for s, id in pairs(_G.EquippedAbilities or {}) do if id == "coconut_shield" then return KEYS[s] end end
	return nil
end
_G.AbilityCooldowns = _G.AbilityCooldowns or {}
local shownCooldown = { lastUsed = lastUsed, cd = COOLDOWN } -- the ability bar reads this
_G.AbilityCooldowns.coconut_shield = shownCooldown
RunService.Heartbeat:Connect(function() shownCooldown.lastUsed, shownCooldown.cd = lastUsed, COOLDOWN end)
UIS.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= myKey() or tick() - lastUsed < COOLDOWN then return end
	local hum = character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or character:GetAttribute("FlytrapForm") or character:GetAttribute("SunForm") or character:GetAttribute("CannonForm") then return end
	lastUsed = tick()
	CoconutShield:FireServer()
	Cannon.shield(character, Rules.SHIELD_TIME * Up.dmg(myself, "coconut_shield"))
end)
