-- KiwiTossClient: the key of the Kiwi Ball. The first press throws the kiwi to where you point; it swells up to a big ball that everything you do can hit.
-- Press again and it bursts. The cooldown starts when the ball is gone (KiwiTossHandler keeps KiwiBall and KiwiBallReady on the player).
local Players = game:GetService("Players")
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local KiwiToss = RS:WaitForChild("Abilities"):WaitForChild("KiwiToss")
local Rules = require(RS:WaitForChild("KiwiRules"))
local Moves = require(RS:WaitForChild("KiwiMoves"))

local player = Players.LocalPlayer
local character = script.Parent
local root = character:WaitForChild("HumanoidRootPart")
local hum = character:WaitForChild("Humanoid")
local sentAt = -9

local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do
		if id == "kiwi_toss" then return KEYS[slot] end
	end
	return nil
end
local function out() return player:GetAttribute("KiwiBall") == true end
local function wait() return math.max(0, (player:GetAttribute("KiwiBallReady") or 0) - workspace:GetServerTimeNow()) end

local COOLDOWN = Rules.BALL_COOLDOWN
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("kiwi_toss")):Connect(Up.live(myself, "kiwi_toss", COOLDOWN, function(v) COOLDOWN = v end))
RunService.Heartbeat:Connect(function()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	local flying = out() or tick() - sentAt < 0.4
	_G.AbilityCooldowns["kiwi_toss"] = flying and { lastUsed = 0, cd = 0, stackText = Moves.myBall() and "BURST" or "..." } or { lastUsed = tick() - COOLDOWN + wait(), cd = COOLDOWN }
end)

UIS.InputBegan:Connect(function(input, processed)
	if processed or hum.Health <= 0 then return end
	local key = myKey()
	if not key or input.KeyCode ~= key or tick() - sentAt < 0.4 then return end
	if out() then
		if not Moves.myBall() then return end -- still in the air
		sentAt = tick()
		KiwiToss:FireServer(root.Position)
		Moves.crush(character)
		return
	end
	if wait() > 0 or _G.MenuOpen then return end
	if character:GetAttribute("SunForm") == "tower" or character:GetAttribute("FlytrapForm") or character:GetAttribute("CombatStunned") or root:FindFirstChild("SwallowWeld") then return end
	sentAt = tick()
	Moves.pitch(character)
	KiwiToss:FireServer((Moves.aim(character)))
end)
