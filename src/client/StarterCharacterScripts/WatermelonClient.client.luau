-- WatermelonClient: the key for Watermelon Slam, and the fall itself: only in the air, 0.15 s to swing the melon, then straight down.
-- The rules are in WatermelonHandler, the look in MelonMoves.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("MelonRules"))
local Moves = require(RS:WaitForChild("MelonMoves"))
local Abilities = RS:WaitForChild("Abilities")
local Start, Hit = Abilities:WaitForChild("WatermelonStart"), Abilities:WaitForChild("WatermelonHit")

local char = script.Parent
local root, hum = char:WaitForChild("HumanoidRootPart"), char:WaitForChild("Humanoid")
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local WIND_UP, SPEED, LONGEST = 0.15, 400, 4
local COOLDOWN = Rules.SLAM_COOLDOWN
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("watermelon_slam")):Connect(Up.live(myself, "watermelon_slam", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed, busy = -COOLDOWN, false
local function myKey()
	for s, id in pairs(_G.EquippedAbilities or {}) do if id == "watermelon_slam" then return KEYS[s] end end
	return nil
end
_G.AbilityCooldowns = _G.AbilityCooldowns or {}
local shownCooldown = { lastUsed = lastUsed, cd = COOLDOWN } -- the ability bar reads this
_G.AbilityCooldowns.watermelon_slam = shownCooldown
RunService.Heartbeat:Connect(function() shownCooldown.lastUsed, shownCooldown.cd = lastUsed, COOLDOWN end)

local function slam()
	busy = true
	Start:FireServer()
	Moves.dive(char)
	local from = root.Position.Y
	task.wait(WIND_UP)
	for _, c in ipairs(root:GetChildren()) do -- whatever else pushes: from now on only down
		if c:IsA("BodyVelocity") or c:IsA("BodyForce") or c:IsA("BodyPosition") then c:Destroy() end
	end
	local fall = Instance.new("BodyVelocity")
	fall.Name = "MelonSlam"
	fall.Velocity, fall.MaxForce = Vector3.new(0, -SPEED, 0), Vector3.new(1e5, 1e5, 1e5)
	fall.Parent = root
	local ray = RaycastParams.new()
	ray.FilterDescendantsInstances = { char }
	local t, ground = 0, nil
	while t < LONGEST and hum.Health > 0 and root.Parent do
		t += task.wait()
		local r = workspace:Raycast(root.Position, Vector3.new(0, -15, 0), ray)
		if r and r.Instance.CanCollide then ground = r.Position break end
	end
	fall:Destroy()
	busy = false
	Moves.diveEnd(char)
	if not ground then return end
	root.CFrame = CFrame.new(root.Position.X, ground.Y + 3, root.Position.Z) * root.CFrame.Rotation
	root.AssemblyLinearVelocity = Vector3.zero
	local drop = math.max(0, from - root.Position.Y)
	Moves.slam(char, ground, Rules.tier(drop))
	Hit:FireServer(drop, ground)
end
UIS.InputBegan:Connect(function(input, processed)
	if processed or busy or input.KeyCode ~= myKey() or tick() - lastUsed < COOLDOWN then return end
	if hum.Health <= 0 or root.Anchored or root:FindFirstChild("SwallowWeld") or root:FindFirstChild("MelonVelocity") then return end
	for _, a in ipairs({ "FlytrapForm", "SunForm", "CannonForm", "CombatStunned", "WalnutStunned", "VineRooted", "RubyRooted" }) do if char:GetAttribute(a) then return end end
	local state = hum:GetState()
	if hum.FloorMaterial ~= Enum.Material.Air and state ~= Enum.HumanoidStateType.Freefall and state ~= Enum.HumanoidStateType.Jumping then return end
	lastUsed = tick()
	task.spawn(slam)
end)
