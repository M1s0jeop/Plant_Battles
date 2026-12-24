-- WalnutHelmetClient: Equip the Walnut Helmet, track cooldown, and handle
-- client-side defensive feedback while active.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local char = script.Parent

local Abilities = RS:WaitForChild("Abilities")
local WalnutHelmet = Abilities:WaitForChild("WalnutHelmet")

local ABILITY_ID = "walnut_helmet"
local COOLDOWN = 16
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

	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end

	if char:GetAttribute("WalnutHelmetActive") then return end

	lastUsed = tick()
	WalnutHelmet:FireServer()
end)

-- Subtle defense aura / UI vignette on LocalPlayer when wearing helmet
local playerGui = player:WaitForChild("PlayerGui")
local oldVignette = playerGui:FindFirstChild("WalnutHelmetGui")
if oldVignette then oldVignette:Destroy() end
local vignetteGui = Instance.new("ScreenGui")
vignetteGui.Name = "WalnutHelmetGui"
vignetteGui.ResetOnSpawn = true
vignetteGui.IgnoreGuiInset = true
vignetteGui.DisplayOrder = 15
vignetteGui.Parent = playerGui

local borderFrame = Instance.new("Frame")
borderFrame.Size = UDim2.new(1, 0, 1, 0)
borderFrame.BackgroundTransparency = 1
borderFrame.BorderSizePixel = 0
borderFrame.Parent = vignetteGui

local stroke = Instance.new("UIStroke", borderFrame)
stroke.Color = Color3.fromRGB(180, 135, 75)
stroke.Thickness = 5
stroke.Transparency = 1

local function updateHelmetVisuals(active)
	if active then
		TweenService:Create(stroke, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 0.55,
		}):Play()
	else
		TweenService:Create(stroke, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
		}):Play()
	end
end

char:GetAttributeChangedSignal("WalnutHelmetActive"):Connect(function()
	updateHelmetVisuals(char:GetAttribute("WalnutHelmetActive") == true)
end)

player.CharacterAdded:Connect(function(newChar)
	char = newChar
	stroke.Transparency = 1
	newChar:GetAttributeChangedSignal("WalnutHelmetActive"):Connect(function()
		updateHelmetVisuals(newChar:GetAttribute("WalnutHelmetActive") == true)
	end)
end)
