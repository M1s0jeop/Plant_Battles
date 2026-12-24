-- ThornSlashClient: Client input, dynamic cooldown reduction (0.7s per hit),
-- 5s Yone-Q style combo stack HUD tracking, and 360-degree spin visual on the 3rd slash.

local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local char = script.Parent
local root = char:WaitForChild("HumanoidRootPart")

local Abilities = RS:WaitForChild("Abilities")
local ThornSlash = Abilities:WaitForChild("ThornSlash")

local BASE_COOLDOWN = 3.0
local currentCd = BASE_COOLDOWN
local lastUsed = -BASE_COOLDOWN

local comboStage = 1
local stackExpiresAt = 0
local lastDashDir = Vector3.new(0, 0, -1)

local SLOT_KEYCODES = {
	[1] = Enum.KeyCode.Q,
	[2] = Enum.KeyCode.E,
	[3] = Enum.KeyCode.R,
	[4] = Enum.KeyCode.F,
}

local function getMyKey()
	if _G.EquippedAbilities then
		for s, id in pairs(_G.EquippedAbilities) do
			if id == "thorn_slash" then
				return SLOT_KEYCODES[s], s
			end
		end
	end
	return nil, nil
end

-- Play a single 360-degree character spin over `duration` seconds
local function spinCharacterOnce(duration)
	local currentRoot = char and char:FindFirstChild("HumanoidRootPart") or root
	if not currentRoot or not currentRoot.Parent then return end

	local rJoint = currentRoot:FindFirstChild("RootJoint")
		or (char:FindFirstChild("LowerTorso") and char.LowerTorso:FindFirstChild("Root"))
	if not rJoint or not rJoint:IsA("Motor6D") then return end

	local origC0 = rJoint.C0
	local isR6 = (rJoint.Name == "RootJoint")
	local startT = tick()

	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not rJoint.Parent then
			conn:Disconnect()
			return
		end
		local alpha = math.clamp((tick() - startT) / duration, 0, 1)
		local angle = alpha * math.pi * 2
		if isR6 then
			rJoint.C0 = origC0 * CFrame.Angles(0, 0, angle)
		else
			rJoint.C0 = origC0 * CFrame.Angles(0, angle, 0)
		end
		if alpha >= 1 then
			conn:Disconnect()
			rJoint.C0 = origC0
		end
	end)
end

-- Ambessa-E style 3rd cast: Pre-dash 360 spin -> longer client-owned forward dash -> brief landing beat -> Post-dash 360 spin + server trigger
local function runAmbessaDashAndSecondSlash(dashDir)
	local flatDir = Vector3.new(dashDir.X, 0, dashDir.Z)
	if flatDir.Magnitude < 0.01 then
		local r = char and char:FindFirstChild("HumanoidRootPart") or root
		local look = r and r.CFrame.LookVector or Vector3.new(0, 0, -1)
		flatDir = Vector3.new(look.X, 0, look.Z)
	end
	flatDir = (flatDir.Magnitude >= 0.01) and flatDir.Unit or Vector3.new(0, 0, -1)

	-- 1. Pre-Dash 360° Spin (0.0s .. 0.18s)
	spinCharacterOnce(0.18)

	-- 2. Forward Dash (0.18s .. 0.46s, 95 studs/s for 0.28s ~= 26.5 studs)
	task.delay(0.18, function()
		if not char or not char.Parent then return end
		local r = char:FindFirstChild("HumanoidRootPart") or root
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not r or not r.Parent or not hum or hum.Health <= 0 then return end

		local bv = Instance.new("BodyVelocity")
		bv.Name = "ThornSlashDashVel"
		bv.MaxForce = Vector3.new(1e5, 0, 1e5)
		bv.P = 12500
		bv.Velocity = flatDir * 95
		bv.Parent = r

		task.delay(0.28, function()
			if bv and bv.Parent then
				bv:Destroy()
			end

			-- 3. Brief 0.04s landing beat -> Post-Dash 360° Spin & Server Trigger (t = 0.50s)
			task.delay(0.04, function()
				if not char or not char.Parent then return end
				local postHum = char:FindFirstChildOfClass("Humanoid")
				if not postHum or postHum.Health <= 0 then return end

				spinCharacterOnce(0.22)
				ThornSlash:FireServer(flatDir, "PostDash")
			end)
		end)
	end)
end

ThornSlash.OnClientEvent:Connect(function(effectiveCooldown, slashStep, nextComboStage, stackRemaining, hitCount)
	if type(effectiveCooldown) == "number" then
		currentCd = effectiveCooldown
	end
	if type(nextComboStage) == "number" then
		comboStage = nextComboStage
	end
	if type(stackRemaining) == "number" and stackRemaining > 0 then
		stackExpiresAt = tick() + stackRemaining
	else
		stackExpiresAt = 0
	end
	if slashStep == 3 then
		runAmbessaDashAndSecondSlash(lastDashDir)
	end
end)

RunService.Heartbeat:Connect(function()
	local now = tick()
	if comboStage > 1 and now > stackExpiresAt then
		comboStage = 1
		stackExpiresAt = 0
	end

	local stackText = nil
	if comboStage == 2 then
		stackText = "(2/3)"
	elseif comboStage == 3 then
		stackText = "[360°]"
	end

	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	_G.AbilityCooldowns["thorn_slash"] = {
		lastUsed = lastUsed,
		cd = currentCd,
		stackText = stackText,
	}
end)

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end

	local myKey = getMyKey()
	if not myKey or input.KeyCode ~= myKey then return end
	if tick() - lastUsed < currentCd then return end

	lastUsed = tick()
	currentCd = BASE_COOLDOWN
	local r = char:FindFirstChild("HumanoidRootPart") or root
	local look = r and r.CFrame.LookVector or Vector3.new(0, 0, -1)
	local flat = Vector3.new(look.X, 0, look.Z)
	lastDashDir = (flat.Magnitude >= 0.01) and flat.Unit or Vector3.new(0, 0, -1)
	ThornSlash:FireServer(lastDashDir)
end)
