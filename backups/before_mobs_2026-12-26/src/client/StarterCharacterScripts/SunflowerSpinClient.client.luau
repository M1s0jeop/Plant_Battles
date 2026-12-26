-- SunflowerSpinClient: the key of Sunny Bloom. The petals open around you and go round once; stay close to your enemies, the three special ones heal you.
-- The server decides who is hit (SunflowerSpinHandler); your own petals are shown at once (SunMoves).
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SunflowerSpin = RS:WaitForChild("Abilities"):WaitForChild("SunflowerSpin")
local Rules = require(RS:WaitForChild("SunRules"))
local Moves = require(RS:WaitForChild("SunMoves"))

local character = script.Parent
local root = character:WaitForChild("HumanoidRootPart")
local hum = character:WaitForChild("Humanoid")
local COOLDOWN = Rules.SPIN_COOLDOWN
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("sunflower_orbs")):Connect(Up.live(myself, "sunflower_orbs", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed = -COOLDOWN

local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do
		if id == "sunflower_orbs" then return KEYS[slot] end
	end
	return nil
end
_G.AbilityCooldowns = _G.AbilityCooldowns or {}
local shownCooldown = { lastUsed = lastUsed, cd = COOLDOWN } -- the ability bar reads this
_G.AbilityCooldowns["sunflower_orbs"] = shownCooldown
RunService.Heartbeat:Connect(function() shownCooldown.lastUsed, shownCooldown.cd = lastUsed, COOLDOWN end)

UIS.InputBegan:Connect(function(input, processed)
	if processed or hum.Health <= 0 then return end
	local key = myKey()
	if not key or input.KeyCode ~= key or tick() - lastUsed < COOLDOWN or _G.MenuOpen then return end
	if character:GetAttribute("SunForm") == "tower" or character:GetAttribute("FlytrapForm") or root:FindFirstChild("SwallowWeld") then return end
	lastUsed = tick()
	SunflowerSpin:FireServer()
	Moves.spin(character, Rules.angleOf(root.CFrame.LookVector * Vector3.new(1, 0, 1)), false, { mine = true })
end)
