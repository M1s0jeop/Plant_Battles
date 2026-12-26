-- PuffMineClient: plants a mushroom mine where the mouse points. Three in stock, a new one every ten seconds.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("MushRules"))
local Moves = require(RS:WaitForChild("MushMoves"))
local mouse = require(RS:WaitForChild("BananaMoves"))
local PlacePuffMine = RS:WaitForChild("Abilities"):WaitForChild("PlacePuffMine")

local char = script.Parent
local MINE = Rules.MINE
local charges, lastRegen, lastCast = MINE.charges, tick(), 0
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do if id == "puff_mine" then return KEYS[slot] end end
end
local COOLDOWN = MINE.recharge
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("puff_mine")):Connect(Up.live(myself, "puff_mine", COOLDOWN, function(v) COOLDOWN = v end))
local function refill()
	local now = tick()
	while charges < MINE.charges and now - lastRegen >= COOLDOWN do
		charges += 1
		lastRegen += COOLDOWN
	end
	if charges == MINE.charges then lastRegen = now end
end
RunService.Heartbeat:Connect(function()
	refill()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	_G.AbilityCooldowns["puff_mine"] = { lastUsed = charges > 0 and -COOLDOWN or lastRegen, cd = COOLDOWN, charges = charges }
end)
UIS.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= myKey() then return end
	refill()
	local root, hum = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
	if charges <= 0 or tick() - lastCast < 0.4 or not root or not hum or hum.Health <= 0 then return end
	lastCast = tick()
	charges -= 1
	local d = mouse.aim(char) - root.Position
	if d.Magnitude > MINE.reach then d = d.Unit * MINE.reach end
	PlacePuffMine:FireServer(root.Position + d)
	Moves.sow(char, root.Position + d)
end)
