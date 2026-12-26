-- WalnutHelmetClient: put the walnut helmet on and become a giant. The cooldown starts when you are small again.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("NutRules"))
local Moves = require(RS:WaitForChild("NutMoves"))
local WalnutHelmet = RS:WaitForChild("Abilities"):WaitForChild("WalnutHelmet")

local char = script.Parent
local COOLDOWN = Rules.GIANT.cooldown
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("walnut_helmet")):Connect(Up.live(myself, "walnut_helmet", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed = -COOLDOWN
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do if id == "walnut_helmet" then return KEYS[slot] end end
end
RunService.Heartbeat:Connect(function()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	local till = char:GetAttribute("GiantUntil")
	_G.AbilityCooldowns["walnut_helmet"] = till and { lastUsed = tick(), cd = 0, stackText = string.format("[GIANT %ds]", math.max(0, math.ceil(till - workspace:GetServerTimeNow()))) } or { lastUsed = lastUsed, cd = COOLDOWN }
end)
char:GetAttributeChangedSignal("WalnutHelmetActive"):Connect(function()
	if not char:GetAttribute("WalnutHelmetActive") then lastUsed = tick() end
end)
UIS.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= myKey() or tick() - lastUsed < COOLDOWN or char:GetAttribute("WalnutHelmetActive") then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or char:GetAttribute("FlytrapForm") or char:GetAttribute("SunForm") or char:GetAttribute("CannonForm") then return end
	lastUsed = tick()
	WalnutHelmet:FireServer()
	Moves.giant(char, Rules.GIANT.time * Up.sp(myself, "walnut_helmet"))
end)
