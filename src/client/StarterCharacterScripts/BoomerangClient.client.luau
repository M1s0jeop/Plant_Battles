-- BoomerangClient: HOLD the ability key to charge (throws farther), release to throw. It flies to what the mouse points at,
-- also in third person. While a boomerang is out, the key is locked until it returns; hold it and the next one is charged as soon as it is caught.

local Players = game:GetService("Players")
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local char = script.Parent
local root = char:WaitForChild("HumanoidRootPart")
local hum = char:WaitForChild("Humanoid")

local Abilities = RS:WaitForChild("Abilities")
local BoomerangThrow = Abilities:WaitForChild("BoomerangThrow")
local BoomerangReturn = Abilities:WaitForChild("BoomerangReturn")
local Moves = require(RS:WaitForChild("BananaMoves"))
local Path = require(RS:WaitForChild("BananaPath"))
local Up = require(RS:WaitForChild("Upgrades"))

local MAX_CHARGE_TIME = 1.2   -- seconds to reach full charge/range
local charging = false
local chargeStart = 0
local outThere = false        -- true while a boomerang is flying (key locked)
local thrownAt = 0
local held, line              -- the banana in the hand, the line you see while aiming
local turner                  -- turns you towards the mouse

local SLOT_KEYCODES = {
	[1] = Enum.KeyCode.Q,
	[2] = Enum.KeyCode.E,
	[3] = Enum.KeyCode.R,
	[4] = Enum.KeyCode.F
}
local function getMyKey()
	if _G.EquippedAbilities then
		for s, id in pairs(_G.EquippedAbilities) do
			if id == "banana_boomerang" then return SLOT_KEYCODES[s], s end
		end
	end
	return nil, nil
end
local function charge() return math.clamp((tick() - chargeStart) / MAX_CHARGE_TIME, 0, 1) end

-- the hero looks where the throw goes (in first person the camera does that already)
local function face(dir)
	local flat = dir * Vector3.new(1, 0, 1)
	if Moves.firstPerson() or flat.Magnitude < 0.05 or Moves.riding(char) then
		if turner then turner.Enabled = false end
		return
	end
	if not turner then
		local at = Instance.new("Attachment")
		at.Name = "BananaAim"
		at.Parent = root
		turner = Instance.new("AlignOrientation")
		turner.Mode, turner.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, at
		turner.MaxTorque, turner.Responsiveness = 1e6, 45
		turner.Parent = at
	end
	turner.CFrame = CFrame.lookAt(Vector3.zero, flat)
	turner.Enabled = true
	hum.AutoRotate = false
end
local function relax()
	if turner then turner.Enabled = false end
	hum.AutoRotate = true
end

local function stopCharging()
	charging = false
	if line then line.kill() line = nil end
end
local function startCharging()
	charging = true
	chargeStart = tick()
	held = Moves.charge(char)
	line = Moves.rangAim()
end

RunService.RenderStepped:Connect(function()
	if not charging then return end
	if hum.Health <= 0 or not root.Parent then
		stopCharging()
		return
	end
	local k = charge()
	held.k = k
	local dir = Moves.throwDir(char)
	face(dir)
	local dist, wall = Path.reach(Path.hand(root), dir, Path.range(k) * Up.sp(player, "banana_boomerang"), { char })
	line.set(Path.hand(root), dir, dist, wall)
end)

-- HUD cooldown ring shows "charging" fill while held, and "out" while flying
RunService.Heartbeat:Connect(function()
	if outThere and tick() - thrownAt > 6 then outThere = false end -- the answer got lost
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	if outThere then
		-- show as on cooldown (full) until it returns
		_G.AbilityCooldowns["banana_boomerang"] = { lastUsed = tick(), cd = 999 }
	elseif charging then
		-- repurpose the ring to show charge building up
		_G.AbilityCooldowns["banana_boomerang"] = { lastUsed = tick() - charge() * 2, cd = 2 }
	else
		_G.AbilityCooldowns["banana_boomerang"] = { lastUsed = 0, cd = 0 }
	end
end)

BoomerangReturn.OnClientEvent:Connect(function()
	outThere = false
	local myKey = getMyKey()
	if myKey and not charging and hum.Health > 0 and UIS:IsKeyDown(myKey) and not UIS:GetFocusedTextBox() then startCharging() end
end)

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	local myKey = getMyKey()
	if not myKey or input.KeyCode ~= myKey then return end
	if outThere or charging or hum.Health <= 0 then return end       -- locked until it comes back
	startCharging()
end)

UIS.InputEnded:Connect(function(input)
	local myKey = getMyKey()
	if not charging or (myKey and input.KeyCode ~= myKey) then return end
	if not myKey then -- taken out of the slots meanwhile
		stopCharging()
		Moves.drop(char)
		relax()
		return
	end
	local frac = charge()
	stopCharging()
	local dir, point = Moves.throwDir(char)
	outThere, thrownAt = true, tick()
	face(dir)
	-- your own screen does not wait for the server: the same flight is calculated on both sides
	local dist, wall = Path.reach(Path.hand(root), dir, Path.range(frac) * Up.sp(player, "banana_boomerang"), { char })
	Moves.rang(nil, char, Path.hand(root), dir, dist, wall)
	BoomerangThrow:FireServer(dir, frac, point)
	task.delay(0.3, function() if not charging then relax() end end)
end)
