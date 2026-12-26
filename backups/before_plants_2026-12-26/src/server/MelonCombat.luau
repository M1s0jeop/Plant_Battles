-- MelonCombat: what the watermelon's three abilities do to somebody: hurt, throw aside, throw up, roll flat. Used by their handlers.
local RS = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Rules = require(RS:WaitForChild("MelonRules"))
local MelonFX = RS:WaitForChild("Abilities"):WaitForChild("MelonFX")
local V3 = Vector3.new
local M = {}

function M.tell(...) MelonFX:FireAllClients(...) end
function M.tellOthers(player, ...) -- the player has drawn it already
	for _, p in ipairs(game:GetService("Players"):GetPlayers()) do if p ~= player then MelonFX:FireClient(p, ...) end end
end
function M.targets(owner, char, walls) -- everybody but yourself, your clone and your own flytraps
	local out = {}
	for _, e in ipairs(CombatTargets.getAll(char, walls)) do
		if e.model:GetAttribute("Owner") ~= owner.UserId then out[#out + 1] = e end
	end
	return out
end
function M.hurt(e, owner, amount)
	if e.model:GetAttribute("CombatInvuln") or e.hum.Health <= 0 then return false end
	e.model:SetAttribute("LastHitByUserId", owner.UserId)
	e.model:SetAttribute("LastHitAt", tick())
	e.hum:TakeDamage(amount)
	return true
end
local function held(m) return m:GetAttribute("IsBoss") or m:GetAttribute("VineRooted") or m:GetAttribute("RubyRooted") or m:GetAttribute("VineCaged") end
function M.away(from, e)
	local d = (e.root.Position - from) * V3(1, 0, 1)
	return d.Magnitude > 0.1 and d.Unit or V3(0, 0, -1)
end
function M.shove(e, dir, force) -- the slam's push
	if e.root.Anchored or held(e.model) then return end
	local bv = Instance.new("BodyVelocity")
	bv.Velocity, bv.MaxForce = (dir + V3(0, 0.5, 0)).Unit * force, V3(1e5, 1e5, 1e5)
	bv.Parent = e.root
	Debris:AddItem(bv, 0.25)
end
function M.up(e, dir, speed, drift) -- speed: how fast it leaves the ground
	local api = _G.CombatCoreAPI
	if api and e.hum.Health > 0 then api.launch(e, dir, speed * speed / (2 * workspace.Gravity), e.root.Position.Y, drift or 10) end
end

------------------------------------------------------------ flat as a pancake: crawling, no jumps
local flat = {} -- [model]
function M.flatten(e, owner, amount, shadow) -- false: it has only just been flattened
	local now, F = os.clock(), flat[e.model]
	if F and now < F.again or not M.hurt(e, owner, amount) then return false end
	if e.hum.Health <= 0 or e.model:GetAttribute("IsBoss") or e.root.Anchored then
		flat[e.model] = { again = now + Rules.FLAT_AGAIN }
		task.delay(Rules.FLAT_AGAIN, function() if flat[e.model] and flat[e.model].again <= os.clock() then flat[e.model] = nil end end)
		return true
	end
	local hum = e.hum
	F = { again = now + Rules.FLAT_AGAIN, speed = hum.WalkSpeed, power = hum.JumpPower, height = hum.JumpHeight }
	flat[e.model] = F
	hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = math.min(Rules.FLAT_SPEED, hum.WalkSpeed), 0, 0
	F.set = hum.WalkSpeed
	M.tell("flat", e.model, Rules.FLAT_TIME, shadow)
	local function back() if hum.Parent and hum.WalkSpeed == F.set and F.set > 0 then hum.WalkSpeed = F.speed end end -- unless somebody else has changed it
	task.delay(Rules.FLAT_TIME, function()
		if hum.Parent then
			if hum.JumpPower == 0 then hum.JumpPower = F.power end
			if hum.JumpHeight == 0 then hum.JumpHeight = F.height end
			back()
			if hum.WalkSpeed ~= F.speed then task.delay(3, back) end -- a stun in the meantime gives the slow speed back when it ends
		end
		task.wait(Rules.FLAT_AGAIN - Rules.FLAT_TIME)
		if flat[e.model] == F then flat[e.model] = nil end
	end)
	return true
end
function M.busy(char, root) -- caught, or in another shape
	if root.Anchored or root:FindFirstChild("SwallowWeld") then return true end
	for _, a in ipairs({ "FlytrapForm", "SunForm", "CannonForm", "CombatStunned", "WalnutStunned", "VineRooted", "RubyRooted" }) do if char:GetAttribute(a) then return true end end
	return false
end
function M.vector(v, most) return typeof(v) == "Vector3" and v == v and v.Magnitude <= (most or 1e5) end
return M
