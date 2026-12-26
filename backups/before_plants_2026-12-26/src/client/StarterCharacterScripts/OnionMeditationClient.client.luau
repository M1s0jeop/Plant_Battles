-- OnionMeditationClient: the key for Onion Meditation. The onion closes around you at once on your own screen; the rules are in
-- OnionMeditationHandler, the look in OnionMoves. While you meditate the view comes a little closer and jumping is off.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Onion = require(RS:WaitForChild("OnionMoves"))
local OnionMeditation = RS:WaitForChild("Abilities"):WaitForChild("OnionMeditation")

local character = script.Parent
local camera = workspace.CurrentCamera
local COOLDOWN, TIME, RADIUS, HEIGHT = 18, 5, 20, 24 -- as in OnionMeditationHandler
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("onion_meditation")):Connect(Up.live(myself, "onion_meditation", COOLDOWN, function(v) COOLDOWN = v end))
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local lastUsed = -COOLDOWN
local function myKey()
	for s, id in pairs(_G.EquippedAbilities or {}) do if id == "onion_meditation" then return KEYS[s] end end
	return nil
end
_G.AbilityCooldowns = _G.AbilityCooldowns or {}
local shownCooldown = { lastUsed = lastUsed, cd = COOLDOWN } -- the ability bar reads this
_G.AbilityCooldowns.onion_meditation = shownCooldown
RunService.Heartbeat:Connect(function() shownCooldown.lastUsed, shownCooldown.cd = lastUsed, COOLDOWN end)
UIS.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= myKey() or tick() - lastUsed < COOLDOWN then return end
	local hum, root = character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 or character:GetAttribute("InMeditation") then return end
	lastUsed = tick()
	OnionMeditation:FireServer()
	Onion.storm(character, root.Position, TIME, RADIUS, HEIGHT)
end)

local meditating, baseFOV, noJump = false, camera.FieldOfView, nil
character:GetAttributeChangedSignal("InMeditation"):Connect(function()
	local now = character:GetAttribute("InMeditation") == true
	if now == meditating then return end
	meditating = now
	local hum = character:FindFirstChildOfClass("Humanoid")
	if now then
		baseFOV = camera.FieldOfView
		TweenService:Create(camera, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { FieldOfView = math.max(50, baseFOV - 6) }):Play()
		noJump = UIS.JumpRequest:Connect(function() if hum then hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false) end end)
	else
		if noJump then noJump:Disconnect() end
		if hum then hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true) end
		TweenService:Create(camera, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { FieldOfView = baseFOV }):Play()
	end
end)
