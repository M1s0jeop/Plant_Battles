-- SpringOnionClient: the key for Spring Onion Bounce, and the jump itself: 0.35 s to ram the onion into the ground, then straight up with
-- control in the air. The look is in OnionMoves; SpringOnionHandler shows it to the others.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Onion = require(RS:WaitForChild("OnionMoves"))
local SpringOnionBounce = RS:WaitForChild("Abilities"):WaitForChild("SpringOnionBounce")

local character = script.Parent
local root = character:WaitForChild("HumanoidRootPart")
local humanoid = character:WaitForChild("Humanoid")
local COOLDOWN, JUMP, AIR_SPEED = 8, 350, 60
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("spring_onion")):Connect(Up.live(myself, "spring_onion", COOLDOWN, function(v) COOLDOWN = v JUMP, AIR_SPEED = 350 * math.sqrt(Up.dmg(myself, "spring_onion")), 60 * Up.sp(myself, "spring_onion") end))
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local lastUsed, busy = -COOLDOWN, false
local function myKey()
	for s, id in pairs(_G.EquippedAbilities or {}) do if id == "spring_onion" then return KEYS[s] end end
	return nil
end
_G.AbilityCooldowns = _G.AbilityCooldowns or {}
local shownCooldown = { lastUsed = lastUsed, cd = COOLDOWN } -- the ability bar reads this
_G.AbilityCooldowns.spring_onion = shownCooldown
RunService.Heartbeat:Connect(function() shownCooldown.lastUsed, shownCooldown.cd = lastUsed, COOLDOWN end)

local function bounce()
	busy = true
	Onion.bounce(character)
	task.wait(Onion.LAUNCH)
	busy = false
	root.AssemblyLinearVelocity = Vector3.new(0, JUMP, 0)
	local steer = Instance.new("BodyVelocity")
	steer.MaxForce, steer.Velocity = Vector3.new(2e4, 0, 2e4), Vector3.zero
	steer.Parent = root
	task.wait(0.2)
	while humanoid:GetState() == Enum.HumanoidStateType.Freefall or humanoid:GetState() == Enum.HumanoidStateType.Jumping do
		steer.Velocity = humanoid.MoveDirection * AIR_SPEED
		task.wait()
	end
	steer:Destroy()
end
UIS.InputBegan:Connect(function(input, processed)
	if processed or busy or input.KeyCode ~= myKey() or tick() - lastUsed < COOLDOWN then return end
	lastUsed = tick()
	task.spawn(bounce)
	SpringOnionBounce:FireServer()
end)
