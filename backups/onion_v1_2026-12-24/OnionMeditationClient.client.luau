-- OnionMeditationClient: cast Onion Meditation, track cooldown, and handle
-- local camera/audio feel while in the 5-second meditation stasis.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local Abilities = RS:WaitForChild("Abilities")
local OnionMeditation = Abilities:WaitForChild("OnionMeditation")

local ABILITY_ID = "onion_meditation"
local COOLDOWN = 18
local lastUsed = -COOLDOWN

local SLOT_KEYCODES = {
	[1] = Enum.KeyCode.Q,
	[2] = Enum.KeyCode.E,
	[3] = Enum.KeyCode.R,
	[4] = Enum.KeyCode.F,
}

local function getMyKey()
	if _G.EquippedAbilities then
		for s, id in pairs(_G.EquippedAbilities) do
			if id == ABILITY_ID then return SLOT_KEYCODES[s], s end
		end
	end
	return nil, nil
end

RunService.Heartbeat:Connect(function()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	_G.AbilityCooldowns[ABILITY_ID] = { lastUsed = lastUsed, cd = COOLDOWN }
end)

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	local myKey = getMyKey()
	if not myKey or input.KeyCode ~= myKey then return end
	if tick() - lastUsed < COOLDOWN then return end

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end

	-- Check if already meditating
	if char:GetAttribute("InMeditation") then return end

	lastUsed = tick()
	OnionMeditation:FireServer()
end)

-- Camera / zen feel while in stasis
local baseFOV = camera.FieldOfView
local isMeditating = false
local jumpBlockConn = nil

local function onMeditationChanged(meditating)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")

	if meditating and not isMeditating then
		isMeditating = true
		baseFOV = camera.FieldOfView

		-- Gentle FOV ease-in for meditation focus
		TweenService:Create(camera, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
			FieldOfView = math.max(50, baseFOV - 6),
		}):Play()

		-- Block jump inputs while in stasis
		if jumpBlockConn then jumpBlockConn:Disconnect() end
		jumpBlockConn = UIS.JumpRequest:Connect(function()
			if isMeditating and hum then
				hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
			end
		end)
	elseif not meditating and isMeditating then
		isMeditating = false
		if jumpBlockConn then
			jumpBlockConn:Disconnect()
			jumpBlockConn = nil
		end
		if hum then
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		end
		TweenService:Create(camera, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
			FieldOfView = baseFOV,
		}):Play()
	end
end

-- Watch character attributes for InMeditation
local function bindCharacter(char)
	char:GetAttributeChangedSignal("InMeditation"):Connect(function()
		onMeditationChanged(char:GetAttribute("InMeditation") == true)
	end)
end

if player.Character then
	bindCharacter(player.Character)
end
player.CharacterAdded:Connect(bindCharacter)
