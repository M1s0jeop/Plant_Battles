-- KiwiOrbitClient: the key of Kiwi Orbit. Three big kiwis circle around you, hurt whoever they run into and stop projectiles (KiwiOrbitHandler).
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SummonKiwiOrbit = RS:WaitForChild("Abilities"):WaitForChild("SummonKiwiOrbit")
local Rules = require(RS:WaitForChild("KiwiRules"))
local Moves = require(RS:WaitForChild("KiwiMoves"))

local character = script.Parent
local root = character:WaitForChild("HumanoidRootPart")
local hum = character:WaitForChild("Humanoid")
local COOLDOWN = Rules.ORBIT_COOLDOWN
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("kiwi_orbit")):Connect(Up.live(myself, "kiwi_orbit", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed = -COOLDOWN

local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do
		if id == "kiwi_orbit" then return KEYS[slot] end
	end
	return nil
end
_G.AbilityCooldowns = _G.AbilityCooldowns or {}
local shownCooldown = { lastUsed = lastUsed, cd = COOLDOWN } -- the ability bar reads this
_G.AbilityCooldowns["kiwi_orbit"] = shownCooldown
RunService.Heartbeat:Connect(function() shownCooldown.lastUsed, shownCooldown.cd = lastUsed, COOLDOWN end)

UIS.InputBegan:Connect(function(input, processed)
	if processed or hum.Health <= 0 then return end
	local key = myKey()
	if not key or input.KeyCode ~= key or tick() - lastUsed < COOLDOWN or _G.MenuOpen then return end
	if character:GetAttribute("SunForm") == "tower" or character:GetAttribute("FlytrapForm") or root:FindFirstChild("SwallowWeld") then return end
	lastUsed = tick()
	SummonKiwiOrbit:FireServer()
	Moves.loft(character)
end)
