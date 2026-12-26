-- CannonClient: the key for Coconut Cannon. First press: the cannon is there, the mouse turns it and moves the rings. Click fires a coconut,
-- the ability key fires yourself, Space packs it up. The rules are in CannonHandler, the look and the view in CocoCannon.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Cannon = require(RS:WaitForChild("CocoCannon"))
local Rules = require(RS:WaitForChild("CocoRules"))
local Abilities = RS:WaitForChild("Abilities")
local Start, Aim, Fire, Stop = Abilities:WaitForChild("CannonStart"), Abilities:WaitForChild("CannonAim"), Abilities:WaitForChild("CannonFire"), Abilities:WaitForChild("CannonStop")

local character = script.Parent
local hum = character:WaitForChild("Humanoid")
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local COOLDOWN = Rules.COOLDOWN
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("coconut_cannon")):Connect(Up.live(myself, "coconut_cannon", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed, shotAt, openAt, emptyAt = -COOLDOWN, 0, 0, nil
local gun -- while the cannon stands

local function myKey()
	for s, id in pairs(_G.EquippedAbilities or {}) do if id == "coconut_cannon" then return KEYS[s] end end
	return nil
end
local function ammo() return character:GetAttribute("CannonAmmo") or Rules.AMMO end
local function over()
	if not gun then return end
	gun, emptyAt = nil, nil
	lastUsed = tick()
	Cannon.close()
end
RunService.Heartbeat:Connect(function()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	_G.AbilityCooldowns.coconut_cannon = { lastUsed = lastUsed, cd = COOLDOWN }
	if not gun then return end
	if not gun.job or gun.over then over() return end
	if Cannon.aiming() then -- out of coconuts and no new one: packs up by itself
		emptyAt = ammo() <= 0 and (emptyAt or os.clock()) or nil
		if emptyAt and os.clock() - emptyAt > 4.5 then emptyAt = os.clock() Stop:FireServer() end
	end
end)
hum.Died:Connect(over)

local function words()
	local key = myKey()
	local n = ammo()
	if UIS.touch() then return (n > 0 and "SHOOT  (" .. n .. ")" or "EMPTY") .. "     TAP THE CANNON: FIRE YOURSELF" end
	return (n > 0 and "CLICK: FIRE  (" .. n .. ")" or character:GetAttribute("CannonForm") and require(RS:WaitForChild("PlantSkins")).of(character, "Coconut Palm") and "NO PRESENTS LEFT" or "NO COCONUTS LEFT") .. "     " .. (key and key.Name or "?") .. ": FIRE YOURSELF     SPACE: LEAVE"
end
UIS.InputBegan:Connect(function(input, processed)
	local key = myKey()
	if gun then
		if not Cannon.aiming() then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			if ammo() <= 0 or os.clock() - shotAt < Rules.GAP or os.clock() - openAt < 0.3 then return end
			shotAt = os.clock()
			Fire:FireServer("ball", gun.aim)
			gun.shoot()
		elseif key and input.KeyCode == key then
			if os.clock() - openAt > 0.7 then Fire:FireServer("me", gun.aim) end
		elseif input.KeyCode == Enum.KeyCode.Space then
			Stop:FireServer()
		end
		return
	end
	if processed or not key or input.KeyCode ~= key or tick() - lastUsed < COOLDOWN then return end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or hum.Health <= 0 or root.Anchored or root:FindFirstChild("SwallowWeld") then return end
	for _, a in ipairs({ "FlytrapForm", "SunForm", "CombatStunned", "WalnutStunned", "CannonForm" }) do if character:GetAttribute(a) then return end end
	gun = Cannon.open(character, { send = function(at) Aim:FireServer(at) end, words = words })
	if gun then
		openAt = os.clock()
		Start:FireServer(gun.aim)
	end
end)
