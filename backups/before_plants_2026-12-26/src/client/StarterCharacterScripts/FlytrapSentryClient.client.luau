-- FlytrapSentryClient: the key that throws two flytrap seeds. The rules are in FlytrapSentryHandler, the plants are drawn by TrapMoves.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local FlytrapSummon = RS:WaitForChild("Abilities"):WaitForChild("FlytrapSummon")

local COOLDOWN = 14
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("flytrap_sentry")):Connect(Up.live(myself, "flytrap_sentry", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed = -COOLDOWN

local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do
		if id == "flytrap_sentry" then return KEYS[slot] end
	end
	return nil
end

_G.AbilityCooldowns = _G.AbilityCooldowns or {}
local shownCooldown = { lastUsed = lastUsed, cd = COOLDOWN } -- the ability bar reads this
_G.AbilityCooldowns["flytrap_sentry"] = shownCooldown
RunService.Heartbeat:Connect(function() shownCooldown.lastUsed, shownCooldown.cd = lastUsed, COOLDOWN end)

UIS.InputBegan:Connect(function(input, processed)
	local key = myKey()
	if processed or not key or input.KeyCode ~= key or tick() - lastUsed < COOLDOWN then return end
	lastUsed = tick()
	FlytrapSummon:FireServer()
end)
