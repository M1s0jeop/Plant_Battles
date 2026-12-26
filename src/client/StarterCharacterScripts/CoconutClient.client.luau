-- CoconutClient: the key for Coconut Slam. Smash a coconut, wear the halves: for 5 seconds every basic hit throws enemies into the air.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local char = script.Parent
local hum = char:WaitForChild("Humanoid")
local CoconutSlam = RS:WaitForChild("Abilities"):WaitForChild("CoconutSlam")
local Coco = require(RS:WaitForChild("CocoMoves"))

-- the same numbers as in CoconutHandler
local COOLDOWN = 10
local BUFF_TIME = 5
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("coconut_slam")):Connect(Up.live(myself, "coconut_slam", COOLDOWN, function(v) COOLDOWN = v BUFF_TIME = 5 * Up.sp(myself, "coconut_slam") end))
local lastUsed = -COOLDOWN

local SLOT_KEYCODES = { [1] = Enum.KeyCode.Q, [2] = Enum.KeyCode.E, [3] = Enum.KeyCode.R, [4] = Enum.KeyCode.F }
local function getMyKey()
	for s, id in pairs(_G.EquippedAbilities or {}) do
		if id == "coconut_slam" then return SLOT_KEYCODES[s] end
	end
end

_G.AbilityCooldowns = _G.AbilityCooldowns or {}
local shownCooldown = { lastUsed = lastUsed, cd = COOLDOWN } -- the ability bar reads this
_G.AbilityCooldowns["coconut_slam"] = shownCooldown
RunService.Heartbeat:Connect(function() shownCooldown.lastUsed, shownCooldown.cd = lastUsed, COOLDOWN end)

UIS.InputBegan:Connect(function(input, processed)
	if processed or hum.Health <= 0 then return end
	local key = getMyKey()
	if not key or input.KeyCode ~= key or tick() - lastUsed < COOLDOWN then return end
	lastUsed = tick()
	CoconutSlam:FireServer()
	Coco.cast(char, { secs = BUFF_TIME })
end)
