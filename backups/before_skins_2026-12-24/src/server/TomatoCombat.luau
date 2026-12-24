-- TomatoCombat: what the tomato's abilities share on the server: things that fly in an arc, and slowing somebody down for a moment.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local Combat = require(script.Parent:WaitForChild("MelonCombat")) -- damage with credit for the attacker
local TomatoFX = RS:WaitForChild("Abilities"):WaitForChild("TomatoFX")
local M = { hurt = Combat.hurt, targets = Combat.targets, busy = Combat.busy, vector = Combat.vector }

function M.tell(...) TomatoFX:FireAllClients(...) end
local count = 0
function M.id() count += 1 return count end

-- a new hit makes it last longer; the old speed only comes back if nobody else has changed it meanwhile
local slowed = {}
function M.slow(hum, speed, secs)
	slowed[speed] = slowed[speed] or {}
	local list = slowed[speed]
	local S = list[hum]
	if S then S.till = os.clock() + secs return end
	S = { was = hum.WalkSpeed, till = os.clock() + secs }
	list[hum] = S
	hum.WalkSpeed = math.min(hum.WalkSpeed, speed)
	task.spawn(function()
		while S.till > os.clock() do task.wait(S.till - os.clock()) end
		list[hum] = nil
		if hum.Parent and hum.WalkSpeed <= speed then hum.WalkSpeed = S.was end
	end)
end

local function victim(inst, owner) -- who does this body part belong to, and may they be hit?
	local m = inst:FindFirstAncestorOfClass("Model")
	if not m or m == owner.Character or m.Name == "Gardener" or m:GetAttribute("IsShadowClone") or m:GetAttribute("PvPSafe") or m:GetAttribute("Owner") == owner.UserId then return nil end
	local hum = m:FindFirstChildOfClass("Humanoid")
	local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
	return hum and root and hum.Health > 0 and { model = m, hum = hum, root = root } or nil
end
M.victim = victim -- also used by the mushroom's mines
-- rule: gravity, time and size out of TomatoRules. weight: how much of a circling kiwi it takes away. done(pos, normal, enemy or nil)
function M.fly(owner, from, v, rule, ignore, weight, done)
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, ignore
	task.spawn(function()
		local pos, t = from, 0
		while t < rule.time do
			local dt = RunService.Heartbeat:Wait()
			t += dt
			local step = v * dt
			if KiwiGuard.block(pos, pos + step, rule.size, owner, weight) then done(pos + step, Vector3.yAxis, nil) return end
			local hit = workspace:Raycast(pos, step, params)
			local e = hit and victim(hit.Instance, owner)
			if not e then -- it is as thick as it looks when it brushes against somebody
				local near = workspace:Spherecast(pos, rule.size, step, params)
				local e2 = near and victim(near.Instance, owner)
				if e2 then hit, e = near, e2 end
			end
			if hit then done(hit.Position, hit.Normal, e) return end
			pos += step
			v -= Vector3.new(0, rule.gravity * dt, 0)
		end
	end)
end
return M
