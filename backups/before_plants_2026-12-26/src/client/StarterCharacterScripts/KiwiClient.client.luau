-- KiwiClient: the key of Kiwi Disengage. A kiwi bursts between your hands and everybody around you is pushed away (KiwiHandler). Your own burst is shown at once.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local KiwiDisengage = RS:WaitForChild("Abilities"):WaitForChild("KiwiDisengage")
local Rules = require(RS:WaitForChild("KiwiRules"))
local Moves = require(RS:WaitForChild("KiwiMoves"))

local character = script.Parent
local root = character:WaitForChild("HumanoidRootPart")
local hum = character:WaitForChild("Humanoid")
local COOLDOWN = Rules.PUSH_COOLDOWN
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("kiwi_disengage")):Connect(Up.live(myself, "kiwi_disengage", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed = -COOLDOWN

local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do
		if id == "kiwi_disengage" then return KEYS[slot] end
	end
	return nil
end
_G.AbilityCooldowns = _G.AbilityCooldowns or {}
local shownCooldown = { lastUsed = lastUsed, cd = COOLDOWN } -- the ability bar reads this
_G.AbilityCooldowns["kiwi_disengage"] = shownCooldown
RunService.Heartbeat:Connect(function() shownCooldown.lastUsed, shownCooldown.cd = lastUsed, COOLDOWN end)

UIS.InputBegan:Connect(function(input, processed)
	if processed or hum.Health <= 0 then return end
	local key = myKey()
	if not key or input.KeyCode ~= key or tick() - lastUsed < COOLDOWN or _G.MenuOpen then return end
	if character:GetAttribute("SunForm") == "tower" or character:GetAttribute("FlytrapForm") or root:FindFirstChild("SwallowWeld") then return end
	lastUsed = tick()
	KiwiDisengage:FireServer()
	Moves.push(character, nil, false, true)
end)
