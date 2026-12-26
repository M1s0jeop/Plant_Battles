-- SunflowerClient: the key of Sunflower Beam. Press to grow into the sun tower, look at somebody far away and hold them in the ring; press again to stop.
-- The server decides who is hit (SunflowerHandler, attribute SunForm on the character); your own tower and crosshair are shown at once (SunMoves).
local Players = game:GetService("Players")
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Abilities = RS:WaitForChild("Abilities")
local SunflowerStart = Abilities:WaitForChild("SunflowerStart")
local SunflowerAim = Abilities:WaitForChild("SunflowerAim")
local SunflowerStop = Abilities:WaitForChild("SunflowerStop")
local Rules = require(RS:WaitForChild("SunRules"))
local Moves = require(RS:WaitForChild("SunMoves"))

local character = script.Parent
local root = character:WaitForChild("HumanoidRootPart")
local hum = character:WaitForChild("Humanoid")
local COOLDOWN = Rules.BEAM_COOLDOWN
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("sunflower_beam")):Connect(Up.live(myself, "sunflower_beam", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed = -COOLDOWN
local grownAt = nil -- when you started, nil: not a tower

local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do
		if id == "sunflower_beam" then return KEYS[slot] end
	end
	return nil
end
local function form() return character:GetAttribute("SunForm") end

local function over()
	if not grownAt then return end
	grownAt, lastUsed = nil, tick()
	Moves.fall(character)
end
character:GetAttributeChangedSignal("SunForm"):Connect(function() if not form() then over() end end)
hum.Died:Connect(function() Moves.drop(character) end)

RunService.Heartbeat:Connect(function()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	local words
	if grownAt then
		local now = tick()
		words = string.format("%.1fs", math.max(0, Rules.GROW + Rules.BEAM_TIME - (now - grownAt)))
		if form() ~= "tower" and now - grownAt > 1.5 then -- the server did not agree
			over()
			lastUsed = -COOLDOWN
			hum.WalkSpeed = 16
			return
		end
	end
	_G.AbilityCooldowns["sunflower_beam"] = words and { lastUsed = 0, cd = 0, stackText = words } or { lastUsed = lastUsed, cd = COOLDOWN }
end)

UIS.InputBegan:Connect(function(input, processed)
	if processed or hum.Health <= 0 then return end
	local key = myKey()
	if not key or input.KeyCode ~= key then return end
	if grownAt then
		if tick() - grownAt > 0.4 then SunflowerStop:FireServer() end
		return
	end
	if tick() - lastUsed < COOLDOWN or _G.MenuOpen then return end
	if root.Anchored or form() or character:GetAttribute("FlytrapForm") or character:GetAttribute("CombatStunned") or character:GetAttribute("WalnutStunned") or character:GetAttribute("CannonForm") or root:FindFirstChild("SwallowWeld") then return end
	grownAt = tick()
	hum.WalkSpeed = 0
	SunflowerStart:FireServer()
	Moves.tower(character, false, workspace.CurrentCamera.CFrame.LookVector, { mine = true, send = function(dir) SunflowerAim:FireServer(dir) end })
end)
