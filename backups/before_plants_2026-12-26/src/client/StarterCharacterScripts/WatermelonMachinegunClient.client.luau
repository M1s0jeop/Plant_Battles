-- WatermelonMachinegunClient: the key for the Watermelon Minigun, where it points, and its kick: in the air every shot pushes you the other way.
-- Shoot down and you hover up, which makes the Watermelon Slam afterwards harder. The rules are in WatermelonMachinegunHandler, the look in MelonMoves.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("MelonRules"))
local Moves = require(RS:WaitForChild("MelonMoves"))
local Mouse = require(RS:WaitForChild("BananaMoves"))
local Abilities = RS:WaitForChild("Abilities")
local Start, Aim, Stop = Abilities:WaitForChild("WatermelonMachinegunStart"), Abilities:WaitForChild("WatermelonMachinegunAim"), Abilities:WaitForChild("WatermelonMachinegunStop")

local char = script.Parent
local root, hum = char:WaitForChild("HumanoidRootPart"), char:WaitForChild("Humanoid")
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local FLAT = Vector3.new(1, 0, 1)
local COOLDOWN = Rules.GUN_COOLDOWN
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("watermelon_machinegun")):Connect(Up.live(myself, "watermelon_machinegun", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed, gun = -COOLDOWN, nil

local function myKey()
	for s, id in pairs(_G.EquippedAbilities or {}) do if id == "watermelon_machinegun" then return KEYS[s] end end
	return nil
end
RunService.Heartbeat:Connect(function()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	_G.AbilityCooldowns.watermelon_machinegun = gun and { lastUsed = 0, cd = 0, stackText = "STOP" } or { lastUsed = lastUsed, cd = COOLDOWN }
end)
local function caught()
	if root.Anchored or root:FindFirstChild("SwallowWeld") then return true end
	for _, a in ipairs({ "FlytrapForm", "SunForm", "CannonForm", "CombatStunned", "WalnutStunned", "VineRooted", "RubyRooted" }) do if char:GetAttribute(a) then return true end end
	return false
end
local function aim() -- from the gun to what the mouse points at
	local d = Mouse.aim(char) - root.Position
	return d.Magnitude > 3 and d.Unit or workspace.CurrentCamera.CFrame.LookVector
end
local function stop(tell)
	local G = gun
	if not G then return end
	gun = nil
	lastUsed = tick()
	G.conn:Disconnect()
	G.level:Destroy()
	G.at:Destroy()
	hum.AutoRotate = true
	Moves.gunEnd(char)
	if tell then Stop:FireServer() end
end
local function start()
	local G = { t = 0, sent = 0, dir = aim() }
	gun = G
	Start:FireServer()
	Aim:FireServer(G.dir)
	hum.AutoRotate = false
	G.at = Instance.new("Attachment")
	G.at.Name = "MelonGunAt"
	G.at.Parent = root
	G.level = Instance.new("AlignOrientation")
	G.level.Mode, G.level.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, G.at
	G.level.MaxTorque, G.level.Responsiveness, G.level.CFrame = 1e6, 60, root.CFrame.Rotation
	G.level.Parent = root
	Moves.gun(char, false, function() return G.dir end)
	G.conn = RunService.PreSimulation:Connect(function(dt)
		G.t += dt
		if hum.Health <= 0 or not root.Parent then stop(false) return end
		if G.t > Rules.GUN_TIME * Up.sp(myself, "watermelon_machinegun") or caught() or root:FindFirstChild("MelonSlam") then stop(true) return end
		G.dir = aim()
		if G.t - G.sent > 1 / 20 then
			G.sent = G.t
			Aim:FireServer(G.dir)
		end
		local face = G.dir * FLAT
		if face.Magnitude > 0.1 then G.level.CFrame = CFrame.lookAt(Vector3.zero, face) end
		G.level.Enabled = not root:FindFirstChild("MelonVelocity") -- on the big melon that one turns you
		if G.t > Rules.GUN_OPEN and hum.FloorMaterial == Enum.Material.Air and not root:FindFirstChild("MelonVelocity") and not root:FindFirstChild("MelonSlam") then
			local v = root.AssemblyLinearVelocity
			local push = -G.dir * Rules.KICK_POWER * (0.75 + 0.25 * Rules.ramp(G.t)) * dt
			local rise = push.Y > 0 and math.clamp(Rules.KICK_LIFT - v.Y, 0, push.Y) or 0 -- never down, and only up to a certain speed
			local side = push * FLAT
			if side.Magnitude > 0.01 and v:Dot(side.Unit) > Rules.KICK_SIDE then side = Vector3.zero end
			root.AssemblyLinearVelocity = v + side + Vector3.new(0, rise, 0)
		end
	end)
end
Stop.OnClientEvent:Connect(function() stop(false) end) -- the server says no
script.Destroying:Connect(function() stop(false) end)
UIS.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= myKey() then return end
	if gun then
		if gun.t > 0.3 then stop(true) end
	elseif tick() - lastUsed >= COOLDOWN and hum.Health > 0 and not caught() and not root:FindFirstChild("MelonSlam") then
		start()
	end
end)
