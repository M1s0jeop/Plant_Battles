-- FlytrapClient: the keys of the Venus Flytrap.
-- Key: dig. Key or click: burst out and catch. While chewing: click to chew faster, key to spit it out. As a flytrap: click to bite, key to change back.
-- The server decides (FlytrapHandler, attribute FlytrapForm on the character); your own moves are shown at once (TrapMoves).
local Players = game:GetService("Players")
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Abilities = RS:WaitForChild("Abilities")
local FlytrapDig = Abilities:WaitForChild("FlytrapDig")
local FlytrapEmerge = Abilities:WaitForChild("FlytrapEmerge")
local FlytrapSpit = Abilities:WaitForChild("FlytrapSpit")
local FlytrapBite = Abilities:WaitForChild("FlytrapBite")
local Moves = require(RS:WaitForChild("TrapMoves"))
local Aim = require(RS:WaitForChild("BananaMoves")).aim

local character = script.Parent
local root = character:WaitForChild("HumanoidRootPart")
local hum = character:WaitForChild("Humanoid")

local COOLDOWN, DIG_TIME, DIG_SPEED = 10, 7, 40 -- like in FlytrapHandler
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("flytrap")):Connect(Up.live(myself, "flytrap", COOLDOWN, function(v) COOLDOWN = v end))
local BITE_EVERY = 0.8
local lastUsed = -COOLDOWN
local digAt, upAt, bitAt = nil, nil, -9 -- when you went down, came up, last bit

local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do
		if id == "flytrap" then return KEYS[slot] end
	end
	return nil
end
local function form() return character:GetAttribute("FlytrapForm") end

local function aimDir() -- where the mouse points, flat
	local d = (Aim(character) - root.Position) * Vector3.new(1, 0, 1)
	return d.Magnitude > 1 and d.Unit or (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
end
local lookDir, lookAt = nil, 0
local function headDir() -- for the head: every frame would be too much
	if not lookDir or os.clock() - lookAt > 0.05 then lookDir, lookAt = aimDir(), os.clock() end
	return lookDir
end

local function emerge()
	digAt, upAt = nil, tick()
	FlytrapEmerge:FireServer()
	Moves.burst(character)
end
local function over() -- the server says it is done
	if digAt or upAt then lastUsed = tick() end
	digAt, upAt = nil, nil
	Moves.finish(character)
end
character:GetAttributeChangedSignal("FlytrapForm"):Connect(function() if not form() then over() end end)
hum.Died:Connect(function() Moves.drop(character) end)

RunService.Heartbeat:Connect(function()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	local now, state, words = tick(), form(), nil
	if digAt then
		words = "CHOMP"
		if now - digAt > DIG_TIME then emerge()
		elseif not state and now - digAt > 1.5 then over() lastUsed = -COOLDOWN end -- the server did not agree
	elseif upAt then
		words = state == "form" and string.format("%.1fs", math.max(0, (character:GetAttribute("FlytrapUntil") or 0) - workspace:GetServerTimeNow())) or "SPIT"
	end
	_G.AbilityCooldowns["flytrap"] = words and { lastUsed = 0, cd = 0, stackText = words } or { lastUsed = lastUsed, cd = COOLDOWN }
end)

UIS.InputBegan:Connect(function(input, processed)
	if processed or hum.Health <= 0 then return end
	local key = myKey()
	local pressed, click = key ~= nil and input.KeyCode == key, input.UserInputType == Enum.UserInputType.MouseButton1
	if not pressed and not click then return end
	local now, state = tick(), form()

	if digAt then
		if now - digAt > 0.25 then emerge() end
	elseif upAt then
		if state == "chew" then
			if click then FlytrapBite:FireServer(aimDir()) elseif now - upAt > 0.8 then FlytrapSpit:FireServer(aimDir()) end
		elseif state == "form" then
			if pressed then
				FlytrapSpit:FireServer(aimDir())
			elseif now - bitAt >= BITE_EVERY then
				bitAt = now
				local dir = aimDir()
				FlytrapBite:FireServer(dir)
				Moves.bite(character, dir, true)
			end
		end
	elseif pressed and now - lastUsed >= COOLDOWN then
		if root.Anchored or character:GetAttribute("CombatStunned") or character:GetAttribute("WalnutStunned") or character:GetAttribute("CombatBlocking") or character:GetAttribute("SunForm") or root:FindFirstChild("SwallowWeld") then return end
		digAt = now
		hum.WalkSpeed, hum.JumpHeight = DIG_SPEED, 0
		FlytrapDig:FireServer()
		Moves.dig(character, { aim = headDir })
	end
end)
