-- PeelTrapClient: throw a banana peel trap to where the mouse points. Three peels; every 7 seconds one comes back.

local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local char = script.Parent

local Abilities = RS:WaitForChild("Abilities")
local PeelThrow = Abilities:WaitForChild("PeelThrow")
local Moves = require(RS:WaitForChild("BananaMoves"))
local Path = require(RS:WaitForChild("BananaPath"))

local CHARGES, RECHARGE = Path.PEEL_CHARGES, Path.PEEL_RECHARGE
local Up = require(RS:WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("peel_trap")):Connect(Up.live(myself, "peel_trap", RECHARGE, function(v) RECHARGE = v end))
local BETWEEN = 0.35 -- the arm needs a moment
local charges = CHARGES
local lastRegen = tick()
local lastThrow = 0

local SLOT_KEYCODES = {
	[1] = Enum.KeyCode.Q,
	[2] = Enum.KeyCode.E,
	[3] = Enum.KeyCode.R,
	[4] = Enum.KeyCode.F
}
local function getMyKey()
	if _G.EquippedAbilities then
		for s, id in pairs(_G.EquippedAbilities) do
			if id == "peel_trap" then return SLOT_KEYCODES[s], s end
		end
	end
	return nil, nil
end

RunService.Heartbeat:Connect(function()
	local now = tick()
	while charges < CHARGES and now - lastRegen >= RECHARGE do
		charges += 1
		lastRegen += RECHARGE
	end
	if charges >= CHARGES then lastRegen = now end
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	_G.AbilityCooldowns["peel_trap"] = { lastUsed = charges > 0 and now - RECHARGE or lastRegen, cd = RECHARGE, charges = charges }
end)

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	local myKey = getMyKey()
	if not myKey or input.KeyCode ~= myKey then return end
	local root, hum = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
	if charges <= 0 or tick() - lastThrow < BETWEEN or not root or not hum or hum.Health <= 0 then return end

	local target, kind = Moves.aim(char)
	if kind == "sky" then -- nothing under the mouse: forwards, at the player's height
		local dir = (target - workspace.CurrentCamera.CFrame.Position) * Vector3.new(1, 0, 1)
		if dir.Magnitude < 0.01 then dir = root.CFrame.LookVector end
		target = root.Position + dir.Unit * 40
	end
	lastThrow = tick()
	charges -= 1
	Moves.lob(char)
	PeelThrow:FireServer(target)
end)
