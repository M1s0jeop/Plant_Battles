-- ThicketClient: erupt a thicket of wild vines in a circle around you.

local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Abilities = RS:WaitForChild("Abilities")
local VineThicket = Abilities:WaitForChild("VineThicket")

local Vines = require(RS:WaitForChild("VineMoves"))

local COOLDOWN = 12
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
			if id == "vine_thicket" then return SLOT_KEYCODES[s], s end
		end
	end
	return nil, nil
end

_G.AbilityCooldowns = _G.AbilityCooldowns or {}
local shownCooldown = { lastUsed = lastUsed, cd = COOLDOWN } -- the ability bar reads this
_G.AbilityCooldowns["vine_thicket"] = shownCooldown
RunService.Heartbeat:Connect(function() shownCooldown.lastUsed = lastUsed end)

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	local myKey = getMyKey()
	if not myKey or input.KeyCode ~= myKey then return end
	if tick() - lastUsed < COOLDOWN then return end

	lastUsed = tick()
	VineThicket:FireServer()
	Vines.thicketPose(script.Parent) -- the body moves at once; the vines come when the server says so (VineClient)
end)
