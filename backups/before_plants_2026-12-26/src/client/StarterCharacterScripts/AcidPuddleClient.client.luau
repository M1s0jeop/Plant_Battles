-- AcidPuddleClient: the key of Digestive Dissolve. First press: spit the acid where you aim. Second press: the trap snaps shut early.
-- The rules are in AcidPuddleHandler, everything you see in TrapMoves.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local AcidSpit = RS:WaitForChild("Abilities"):WaitForChild("AcidSpit")
local Moves = require(RS:WaitForChild("TrapMoves"))
local Aim = require(RS:WaitForChild("BananaMoves")).aim

local char = script.Parent
local COOLDOWN, MAX_RANGE = 9, 70 -- like in AcidPuddleHandler
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("acid_puddle")):Connect(Up.live(myself, "acid_puddle", COOLDOWN, function(v) COOLDOWN = v end))
local OPEN_FROM, OPEN_TO = 1, 6.45 -- between these moments after landing the key closes the trap
local FLY_SPEED, FLY_MIN, FLY_MAX = 95, 0.32, 0.7
local lastUsed, landsAt, closed = -COOLDOWN, 0, true

local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do
		if id == "acid_puddle" then return KEYS[slot] end
	end
	return nil
end
local function canSnap()
	local t = tick() - landsAt
	return not closed and t >= OPEN_FROM and t <= OPEN_TO
end

RunService.Heartbeat:Connect(function()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	_G.AbilityCooldowns["acid_puddle"] = { lastUsed = lastUsed, cd = COOLDOWN, stackText = canSnap() and "SNAP" or nil }
end)

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
UIS.InputBegan:Connect(function(input, processed)
	local key = myKey()
	if processed or not key or input.KeyCode ~= key then return end
	if canSnap() then
		closed = true
		AcidSpit:FireServer()
		return
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	if tick() - lastUsed < COOLDOWN or not root or char:GetAttribute("FlytrapForm") == "dig" then return end

	local at, kind = Aim(char)
	local off = (at - root.Position) * Vector3.new(1, 0, 1)
	local reach = kind == "sky" and 30 or math.min(off.Magnitude, MAX_RANGE)
	if off.Magnitude < 0.5 then off = root.CFrame.LookVector * Vector3.new(1, 0, 1) end
	local spot = root.Position + off.Unit * reach
	spot = Vector3.new(spot.X, kind == "sky" and root.Position.Y or at.Y, spot.Z)
	local skip = require(RS.CombatTargets).getModels()
	skip[#skip + 1] = char
	rp.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(spot + Vector3.new(0, 12, 0), Vector3.new(0, -40, 0), rp)
	local center = Vector3.new(spot.X, hit and hit.Position.Y or spot.Y, spot.Z)
	local flight = math.clamp((center - root.Position).Magnitude / FLY_SPEED, FLY_MIN, FLY_MAX)

	lastUsed, landsAt, closed = tick(), tick() + flight, false
	AcidSpit:FireServer(spot)
	Moves.spew(char, center, flight)
end)
