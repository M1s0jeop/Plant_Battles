-- SunflareClient: the key of Sunflare Flash. Press to become a shining sunflower for a few seconds, press again to stop early.
-- The server looks after creatures that stare at you (SunflareHandler), every other player's screen after its own eyes (SunMoves).
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SunflareShine = RS:WaitForChild("Abilities"):WaitForChild("SunflareShine")
local Rules = require(RS:WaitForChild("SunRules"))
local Moves = require(RS:WaitForChild("SunMoves"))

local character = script.Parent
local root = character:WaitForChild("HumanoidRootPart")
local hum = character:WaitForChild("Humanoid")
local COOLDOWN = Rules.SHINE_COOLDOWN
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("sunflower_flash")):Connect(Up.live(myself, "sunflower_flash", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed = -COOLDOWN
local litAt = nil

local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do
		if id == "sunflower_flash" then return KEYS[slot] end
	end
	return nil
end
local function form() return character:GetAttribute("SunForm") end
local function over()
	if not litAt then return end
	litAt, lastUsed = nil, tick()
	Moves.dim(character)
end
character:GetAttributeChangedSignal("SunForm"):Connect(function() if not form() then over() end end)
hum.Died:Connect(function() Moves.drop(character) end)

RunService.Heartbeat:Connect(function()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	local words
	if litAt then
		words = string.format("%.1fs", math.max(0, Rules.SHINE_OPEN + Rules.SHINE_TIME - (tick() - litAt)))
		if form() ~= "shine" and tick() - litAt > 1.5 then -- the server did not agree
			over()
			lastUsed = -COOLDOWN
			return
		end
	end
	_G.AbilityCooldowns["sunflower_flash"] = words and { lastUsed = 0, cd = 0, stackText = words } or { lastUsed = lastUsed, cd = COOLDOWN }
end)

UIS.InputBegan:Connect(function(input, processed)
	if processed or hum.Health <= 0 then return end
	local key = myKey()
	if not key or input.KeyCode ~= key then return end
	if litAt then
		if tick() - litAt > 0.6 then SunflareShine:FireServer(false) end
		return
	end
	if tick() - lastUsed < COOLDOWN or _G.MenuOpen then return end
	if form() or character:GetAttribute("FlytrapForm") or character:GetAttribute("CombatStunned") or character:GetAttribute("WalnutStunned") or character:GetAttribute("CannonForm") or root:FindFirstChild("SwallowWeld") then return end
	litAt = tick()
	SunflareShine:FireServer(true)
	Moves.shine(character, false, nil, { mine = true })
end)
