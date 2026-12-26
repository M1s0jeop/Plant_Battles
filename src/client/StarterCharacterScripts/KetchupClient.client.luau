-- KetchupClient: squirt a line of ketchup over the ground in front of you.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("TomatoRules"))
local Moves = require(RS:WaitForChild("TomatoMoves"))
local KetchupSlick = RS:WaitForChild("Abilities"):WaitForChild("KetchupSlick")

local char = script.Parent
local COOLDOWN = Rules.SLICK.cooldown
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("ketchup_slick")):Connect(Up.live(myself, "ketchup_slick", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed = -COOLDOWN
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do if id == "ketchup_slick" then return KEYS[slot] end end
end
_G.AbilityCooldowns = _G.AbilityCooldowns or {}
local shownCooldown = { lastUsed = lastUsed, cd = COOLDOWN } -- the ability bar reads this
_G.AbilityCooldowns["ketchup_slick"] = shownCooldown
RunService.Heartbeat:Connect(function() shownCooldown.lastUsed, shownCooldown.cd = lastUsed, COOLDOWN end)
UIS.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= myKey() or tick() - lastUsed < COOLDOWN then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or not char:FindFirstChild("HumanoidRootPart") then return end
	lastUsed = tick()
	KetchupSlick:FireServer()
	Moves.squirt(char)
end)
