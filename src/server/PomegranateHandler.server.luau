-- PomegranateHandler: throw a pomegranate grenade on an arc. On impact it deals direct-hit damage and splits into seed splinters
-- that scatter, then each seed pops with AoE damage. Only the rules are here: every player's screen draws it (PomMoves, through PomFX).
-- The hero and the shadow clone throw the same grenade (_G.PomegranateAPI, used by PomegranateCloneMimic).

local RS = game:GetService("ReplicatedStorage")
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local RunService = game:GetService("RunService")
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))

local Abilities = RS:WaitForChild("Abilities")
local PomegranateThrow = Abilities:WaitForChild("PomegranateThrow")
local PomFX = Abilities:WaitForChild("PomFX")

-- Config (PomMoves draws the same arcs: keep both gravities the same over there)
local COOLDOWN = 6
local DIRECT_DAMAGE = 15      -- bonk damage if the grenade itself hits someone
local SEED_COUNT = 6
local SEED_DAMAGE = 12        -- per seed explosion
local SEED_RADIUS = 7         -- explosion radius per seed
local SEED_FUSE = 0.55        -- base fuse, staggered per seed
local LOB_SPEED = 60
local GRAVITY = 70
local SEED_GRAVITY = 85
local MAX_TARGET_DIST = 250

local lastUsed = setmetatable({}, { __mode = "k" })
local throws = 0

local function explode(pos, casterChar)
	local power, radius = Up.dmg(casterChar, "pomegranate"), SEED_RADIUS * Up.sp(casterChar, "pomegranate")
	for _, model in ipairs(CombatTargets.getModels()) do
		if model ~= casterChar then
			local mRoot = model:FindFirstChild("HumanoidRootPart")
			local mHum = model:FindFirstChildOfClass("Humanoid")
			if mRoot and mHum and mHum.Health > 0 and (mRoot.Position - pos).Magnitude <= radius then
				mHum:TakeDamage(SEED_DAMAGE * power)
			end
		end
	end
end

-- moves a point along its arc until it hits something or the time is up: returns the hit, where it was, and the time
local function fall(pos, v, gravity, params, maxTime, who, weight) -- the last thing it returns: a kiwi was in the way
	local elapsed = 0
	while elapsed < maxTime do
		local dt = RunService.Heartbeat:Wait()
		elapsed += dt
		if KiwiGuard.block(pos, pos + v * dt, 0.6, who, weight) then return nil, pos, elapsed, true end
		local hit = workspace:Raycast(pos, v * dt, params)
		if hit then return hit, pos, elapsed end
		pos += v * dt
		v += Vector3.new(0, -gravity, 0) * dt
	end
	return nil, pos, elapsed
end

-- body: who throws it (the hero or the shadow clone), ignore: what it flies through
local function throw(caster, body, root, targetPoint, ignore, shadow)
	local char = caster.Character
	local origin = root.Position + root.CFrame.LookVector * 1.5 + Vector3.new(0, 2, 0)
	local delta = targetPoint - origin
	local flightTime = math.clamp(delta.Magnitude / LOB_SPEED, 0.4, 2)
	local vel = (delta - 0.5 * Vector3.new(0, -GRAVITY, 0) * flightTime * flightTime) / flightTime

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore

	throws += 1
	local id = throws
	PomFX:FireAllClients("throw", body, id, origin, vel, shadow)

	task.spawn(function()
		local hit, stop, _, blocked = fall(origin, vel, GRAVITY, params, 4, caster)
		if blocked then -- it bursts on the kiwi, without its seeds
			PomFX:FireAllClients("split", id, stop, Vector3.yAxis, {}, {}, char, shadow)
			return
		end
		if not hit then return end -- into the void

		-- direct hit bonus damage
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		if model and model ~= char and model.Name ~= "Gardener" and not model:GetAttribute("IsShadowClone") then
			local vHum = model:FindFirstChildOfClass("Humanoid")
			if vHum and vHum.Health > 0 then vHum:TakeDamage(DIRECT_DAMAGE * Up.dmg(caster, "pomegranate")) end
		end

		-- split into seed splinters
		local splitPos = hit.Position + hit.Normal * 0.6
		local vels, fuses = {}, {}
		for i = 1, SEED_COUNT do
			vels[i] = Vector3.new(math.random(-16, 16), math.random(16, 26), math.random(-16, 16))
			fuses[i] = SEED_FUSE + i * 0.12
		end
		PomFX:FireAllClients("split", id, splitPos, hit.Normal, vels, fuses, char, shadow)
		for i = 1, SEED_COUNT do
			task.spawn(function()
				local landed, pos, t, blocked = fall(splitPos, vels[i], SEED_GRAVITY, params, fuses[i], caster, 0.34)
				if landed then
					pos = landed.Position + landed.Normal * 0.25
					task.wait(fuses[i] - t)
				end
				PomFX:FireAllClients("pop", id, i, pos, shadow)
				if not blocked then explode(pos, char) end
			end)
		end
	end)
end
_G.PomegranateAPI = { throw = throw }

PomegranateThrow.OnServerEvent:Connect(function(caster, targetPoint)
	local now = tick()
	if lastUsed[caster] and now - lastUsed[caster] < COOLDOWN * Up.cd(caster, "pomegranate") - 0.1 then return end
	if typeof(targetPoint) ~= "Vector3" then return end

	local char = caster.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	if (targetPoint - root.Position).Magnitude > MAX_TARGET_DIST then return end

	lastUsed[caster] = now
	throw(caster, char, root, targetPoint, { char }, false)
end)

print("PomegranateHandler loaded!")
