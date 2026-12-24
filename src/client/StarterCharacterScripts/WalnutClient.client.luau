-- WalnutClient: place a walnut wall in front of you.
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("NutRules"))
local Moves = require(RS:WaitForChild("NutMoves"))
local WalnutWall = RS:WaitForChild("Abilities"):WaitForChild("WalnutWall")

local char = script.Parent
local COOLDOWN = Rules.WALL.cooldown
local lastUsed = -COOLDOWN
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do if id == "walnut_wall" then return KEYS[slot] end end
end
RunService.Heartbeat:Connect(function()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	_G.AbilityCooldowns["walnut_wall"] = { lastUsed = lastUsed, cd = COOLDOWN }
end)
UIS.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= myKey() or tick() - lastUsed < COOLDOWN then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	lastUsed = tick()
	WalnutWall:FireServer()
	Moves.raise(char)
end)
