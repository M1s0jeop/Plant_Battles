-- CherryBarrageClient: fire a bunch of cherry tomatoes, one after the other, at what the mouse points at.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("TomatoRules"))
local Moves = require(RS:WaitForChild("TomatoMoves"))
local mouse = require(RS:WaitForChild("BananaMoves"))
local CherryBarrage = RS:WaitForChild("Abilities"):WaitForChild("CherryBarrage")

local char = script.Parent
local COOLDOWN = Rules.CHERRY.cooldown
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("cherry_barrage")):Connect(Up.live(myself, "cherry_barrage", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed = -COOLDOWN
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do if id == "cherry_barrage" then return KEYS[slot] end end
end
_G.AbilityCooldowns = _G.AbilityCooldowns or {}
local shownCooldown = { lastUsed = lastUsed, cd = COOLDOWN } -- the ability bar reads this
_G.AbilityCooldowns["cherry_barrage"] = shownCooldown
RunService.Heartbeat:Connect(function() shownCooldown.lastUsed, shownCooldown.cd = lastUsed, COOLDOWN end)
UIS.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= myKey() or tick() - lastUsed < COOLDOWN then return end
	local root, hum = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end
	local d = mouse.aim(char) - root.Position
	if d.Magnitude > Rules.RANGE then d = d.Unit * Rules.RANGE end
	lastUsed = tick()
	CherryBarrage:FireServer(root.Position + d)
	Moves.bunch(char, root.Position + d)
end)
