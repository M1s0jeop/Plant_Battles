-- ThornSlashClient: the rose blade. Every press uses a charge and is the next step of the combo: cut, cut back, spin-dash-spin.
-- It starts here at once; the server (ThornSlashHandler) counts the charges too and puts this screen right.
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local FX = require(RS:WaitForChild("BossFX"))
local Rules = require(RS:WaitForChild("RoseRules"))
local Moves = require(RS:WaitForChild("RoseMoves"))
local Targets = require(RS:WaitForChild("CombatTargets"))
local ThornSlash = RS:WaitForChild("Abilities"):WaitForChild("ThornSlash")

local char = script.Parent
local root, hum = char:WaitForChild("HumanoidRootPart"), char:WaitForChild("Humanoid")
local S = Rules.SLASH
local ID = "thorn_slash"
local n, since = S.charges, 0 -- charges, when the one that is filling up began
local step, till, ready, sent, wish = 1, 0, 0, os.clock() * 1000 // 1, 0
local born = sent -- the server knows no cast of this life yet as long as its number is lower
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do if id == ID then return KEYS[slot] end end
end
local COOLDOWN = S.recharge
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("thorn_slash")):Connect(Up.live(myself, "thorn_slash", COOLDOWN, function(v) COOLDOWN = v end))
local function fill(now)
	while n < S.charges and now - since >= COOLDOWN do n += 1 since += COOLDOWN end
end

local function enemyAhead(dir) -- whom the cut is meant for
	local best, dist = nil, S.seek
	for _, e in ipairs(Targets.getAll(char)) do
		local d = (e.root.Position - root.Position) * Vector3.new(1, 0, 1)
		if d.Magnitude < dist and math.abs(e.root.Position.Y - root.Position.Y) < 8 and (d.Magnitude < 3 or d.Unit:Dot(dir) > 0.6) then best, dist = e, d.Magnitude end
	end
	return best, dist
end
local function face(dir) root.CFrame = CFrame.lookAt(root.Position, root.Position + dir) end
local function finisher(dir)
	hum.AutoRotate = false
	task.delay(S.wind, function()
		if Moves.busy(char) then return end
		face(dir)
		Moves.slip(char, Targets.getAll(char), S.dashTime + 0.08)
		Moves.steady(char, dir, S.land + 0.25 - S.wind)
		if Moves.lunge(char, dir, S.dash, S.dashTime) then
			task.delay(S.dashTime + 0.02, function() root.AssemblyLinearVelocity *= Vector3.new(0.3, 1, 0.3) end) -- he stops where he spins
		end
	end)
	task.delay(S.land, function()
		if hum.Health > 0 then ThornSlash:FireServer(dir, "PostDash") end
	end)
	task.delay(S.land + 0.25, function() hum.AutoRotate = true end)
end
local function cast(now)
	wish = 0
	local dir = Moves.facing(char)
	if now > till then step = 1 end
	local e, dist = enemyAhead(dir)
	if e and dist > 1 and step < 3 then dir = Rules.flat(e.root.Position - root.Position, dir) end
	if n == S.charges then since = now end
	n -= 1
	sent += 1
	ThornSlash:FireServer(dir, "Cut", sent, step)
	Moves.slash(char, step, dir)
	face(dir)
	ready = now + S.gap[step]
	if step < 3 then
		local size = e and math.max(0, (math.min(e.root.Size.X, e.root.Size.Z) - 2) / 2) or 0
		local back = hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection:Dot(dir) < -0.3 -- he wants to get away
		if not back then
			if not e then Moves.lunge(char, dir, S.stepIdle, S.step) elseif dist - size > 5 then Moves.lunge(char, dir, math.min(S.stepSpeed, (dist - size - 4.5) / S.step), S.step) end
		end
		step, till = step + 1, now + S.window
	else
		finisher(dir)
		step, till = 1, 0
	end
end
ThornSlash.OnClientEvent:Connect(function(seq, charges, rest, nextStep, wait, what, hits)
	local now = os.clock()
	fill(now)
	seq = math.max(seq, born)
	n = math.clamp(charges - (sent - seq), 0, S.charges) -- the ones you have used in the meantime
	since = now - (COOLDOWN - rest)
	if seq == sent then step, till = nextStep, now + wait end
	if what == "gift" then Moves.gift(char) end
	if hits and hits > 0 then FX.shake(what == 4 and 0.22 or 0.12) end
end)

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	fill(now)
	if wish > now and n > 0 and now >= ready and not Moves.busy(char) then cast(now) end -- pressed a moment too early
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	local words = step == 3 and now < till and "SPIN " .. n or n .. "/" .. S.charges
	_G.AbilityCooldowns[ID] = n > 0 and { lastUsed = 0, cd = 0, stackText = words } or { lastUsed = tick() - (now - since), cd = COOLDOWN, stackText = words }
end)
UIS.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= myKey() or Moves.busy(char) then return end
	local now = os.clock()
	fill(now)
	if n > 0 and now >= ready then cast(now) else wish = now + 0.3 end
end)
