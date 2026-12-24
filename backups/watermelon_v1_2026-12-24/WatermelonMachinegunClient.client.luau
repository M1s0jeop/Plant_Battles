-- WatermelonMachinegunClient: Equip and aim the Watermelon Machinegun.
-- Channels rapid-fire watermelon seeds for 5 seconds toward the cursor.
-- Starts off at a steady pace and quickly ramps up into a blazing barrage.
-- Heavily slows the player while firing with ramping recoil feel.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local char = script.Parent
local camera = workspace.CurrentCamera

local Abilities = RS:WaitForChild("Abilities")
local WatermelonMachinegunStart = Abilities:WaitForChild("WatermelonMachinegunStart")
local WatermelonMachinegunAim = Abilities:WaitForChild("WatermelonMachinegunAim")
local WatermelonMachinegunStop = Abilities:WaitForChild("WatermelonMachinegunStop")

local ABILITY_ID = "watermelon_machinegun"
local DURATION = 5.0
local COOLDOWN = 14
local lastUsed = -COOLDOWN
local active = false
local aimConn = nil
local stopTimer = nil
local sendAcc = 0
local AIM_SEND_RATE = 1 / 25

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

local function getAimDirection()
	local vp = camera.ViewportSize
	local ray = camera:ViewportPointToRay(vp.X / 2, vp.Y / 2)
	return ray.Direction.Unit
end

local function deactivate(fireServerStop)
	if not active then return end
	active = false
	lastUsed = tick() -- Cooldown starts on finish

	if aimConn then
		aimConn:Disconnect()
		aimConn = nil
	end
	if stopTimer then
		task.cancel(stopTimer)
		stopTimer = nil
	end

	-- Reset camera offset
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.CameraOffset = Vector3.zero
	end

	if fireServerStop then
		WatermelonMachinegunStop:FireServer()
	end
end

local function activate()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end

	active = true
	sendAcc = 0

	local startTime = tick()
	local aimDir = getAimDirection()

	WatermelonMachinegunStart:FireServer()
	WatermelonMachinegunAim:FireServer(aimDir)

	aimConn = RunService.RenderStepped:Connect(function(dt)
		if not active then return end

		local currentAim = getAimDirection()
		sendAcc = sendAcc + dt
		if sendAcc >= AIM_SEND_RATE then
			sendAcc = 0
			WatermelonMachinegunAim:FireServer(currentAim)
		end

		-- Recoil shake that ramps up with firing cadence
		local elapsed = tick() - startTime
		local ramp = math.clamp(elapsed / 1.6, 0.2, 1.0)
		local currentHum = char and char:FindFirstChildOfClass("Humanoid")
		if currentHum and currentHum.Health > 0 then
			local shakeStrength = 0.08 + (ramp * 0.18)
			currentHum.CameraOffset = Vector3.new(
				(math.random() - 0.5) * shakeStrength,
				(math.random() - 0.5) * shakeStrength,
				(math.random() - 0.5) * shakeStrength
			)
		end
	end)

	stopTimer = task.delay(DURATION, function()
		stopTimer = nil
		deactivate(true)
	end)
end

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	local myKey = getMyKey()
	if not myKey or input.KeyCode ~= myKey then return end

	if active then
		-- Press again to cancel early
		deactivate(true)
		return
	end

	if tick() - lastUsed < COOLDOWN then return end
	activate()
end)

-- Deactivate if humanoid dies
local hum = char:WaitForChild("Humanoid")
hum.Died:Connect(function()
	deactivate(false)
end)
