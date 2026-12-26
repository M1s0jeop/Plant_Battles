-- KetchupHandler: squirt a long line of ketchup over the ground in front of you. You skate along it, enemies on it slip and slide about.
-- Only the rules are here (numbers in TomatoRules); every screen draws it (TomatoMoves, through TomatoFX).
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Rules = require(RS:WaitForChild("TomatoRules"))
local Ground = require(RS:WaitForChild("CocoRules")).ground
local Combat = require(script.Parent:WaitForChild("TomatoCombat"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local KetchupSlick = RS:WaitForChild("Abilities"):WaitForChild("KetchupSlick")
local SLICK = Rules.SLICK
local V3 = Vector3.new
local lastUsed = setmetatable({}, { __mode = "k" })

local function flop(e, dir, shadow) -- the legs are gone for a moment, and off they slide
	Combat.tell("slip", e.model, dir, shadow)
	if not e.hum.PlatformStand then
		e.hum.PlatformStand = true
		task.delay(SLICK.flop, function() if e.hum.Parent then e.hum.PlatformStand = false end end)
	end
	local push = Instance.new("BodyVelocity")
	push.Velocity, push.MaxForce, push.Parent = dir * SLICK.push, V3(1e5, 0, 1e5), e.root
	Debris:AddItem(push, SLICK.flop)
end
local function slick(owner, body, root, shadow)
	local dir = root.CFrame.LookVector * V3(1, 0, 1)
	dir = dir.Magnitude > 0.01 and dir.Unit or V3(0, 0, -1)
	local start = root.Position + dir * 2
	-- it follows the ground, and ends where the ground does
	local heights, y = {}, root.Position.Y
	for i = 0, SLICK.length / SLICK.step do
		local p = start + dir * i * SLICK.step
		local g = Ground(V3(p.X, y, p.Z), i == 0 and 2 or 7)
		if not g or i > 0 and g.Y < y - 14 then break end
		y = g.Y
		heights[#heights + 1] = y
	end
	if #heights < 2 then return end
	local S = { start = start, dir = dir, right = V3(-dir.Z, 0, dir.X), heights = heights }
	local speed, time = SLICK.speed * Up.dmg(owner, "ketchup_slick"), SLICK.time * Up.sp(owner, "ketchup_slick")
	Combat.tell("slick", body, start, dir, heights, shadow, time)

	local born, next, was = os.clock(), {}, nil
	local char = owner.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local function walk() -- back to the old speed, unless somebody else has changed it
		if was and hum.Parent and hum.WalkSpeed == speed then hum.WalkSpeed = was end
		was = nil
	end
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local t = now - born
		if t > time or not owner.Parent then
			conn:Disconnect()
			if hum then walk() end
			return
		end
		if not shadow and hum and root.Parent then
			local on = hum.Health > 0 and Rules.isOn(S, root.Position, t)
			if not on then walk()
			elseif not was and hum.WalkSpeed >= 16 and hum.WalkSpeed < speed and not Combat.busy(char, root) then -- not while something holds you back
				was = hum.WalkSpeed
				hum.WalkSpeed = speed
			elseif was and hum.WalkSpeed ~= speed then was = nil end
		end
		for _, e in ipairs(Combat.targets(owner, char)) do
			if now >= (next[e.model] or 0) and not e.root.Anchored and Rules.isOn(S, e.root.Position, t) then
				next[e.model] = now + SLICK.every
				local away = e.root.AssemblyLinearVelocity * V3(1, 0, 1) -- the way they were going
				if shadow then away = dir elseif away.Magnitude < 2 then
					local a = math.random() * math.pi * 2
					away = V3(math.cos(a), 0, math.sin(a))
				end
				flop(e, away.Unit, shadow)
			end
		end
	end)
end
_G.TomatoAPI = _G.TomatoAPI or {}
_G.TomatoAPI.slick = slick

KetchupSlick.OnServerEvent:Connect(function(player)
	local now = os.clock()
	if now - (lastUsed[player] or -99) < SLICK.cooldown * Up.cd(player, "ketchup_slick") - 0.1 then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end
	lastUsed[player] = now
	slick(player, char, root, false)
end)
print("KetchupHandler loaded!")
