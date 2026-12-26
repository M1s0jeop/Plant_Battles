-- VineCageClient: fires the Vine Cage ability when its equipped slot key is pressed.

local RS = game:GetService("ReplicatedStorage")
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone

local Abilities = RS:WaitForChild("Abilities")
local VineCage = Abilities:WaitForChild("VineCage")

local Vines = require(RS:WaitForChild("VineMoves"))

local COOLDOWN = 8
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("vine_cage")):Connect(Up.live(myself, "vine_cage", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed = -COOLDOWN

local SLOT_KEYCODES = {
	[1] = Enum.KeyCode.Q,
	[2] = Enum.KeyCode.E,
	[3] = Enum.KeyCode.R,
	[4] = Enum.KeyCode.F
}

local function getMyKey()
	if _G.EquippedAbilities then
		for s, id in pairs(_G.EquippedAbilities) do
			if id == "vine_cage" then return SLOT_KEYCODES[s], s end
		end
	end
	return nil, nil
end

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	local myKey = getMyKey()
	if not myKey or input.KeyCode ~= myKey then return end
	if tick() - lastUsed < COOLDOWN then return end

	lastUsed = tick()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	_G.AbilityCooldowns["vine_cage"] = { lastUsed = lastUsed, cd = COOLDOWN }
	VineCage:FireServer()
	Vines.cagePose(script.Parent) -- the body moves at once; the vines come when the server says so (VineClient)
end)
