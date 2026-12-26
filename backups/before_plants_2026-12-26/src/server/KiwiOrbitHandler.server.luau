-- KiwiOrbitHandler (Kiwi Orbit): three big kiwis circle around you.
--   * whoever they run into gets hurt and pushed aside; that and ordinary attacks do them no harm
--   * a projectile that meets one is stopped (KiwiGuard): that kiwi bursts and makes you run faster for a moment
-- The screens draw it (KiwiMoves) from the KiwiFX messages; where the kiwis are, both sides calculate with KiwiRules.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Rules = require(RS:WaitForChild("KiwiRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Guard = require(script.Parent:WaitForChild("KiwiGuard"))
local Abilities = RS:WaitForChild("Abilities")
local SummonKiwiOrbit, KiwiFX = Abilities:WaitForChild("SummonKiwiOrbit"), Abilities:WaitForChild("KiwiFX")

local lastUsed, current = {}, {} -- current[body] = its orbit
local lastId = 0

------------------------------------------------------------ the run after a kiwi was lost
local running = {} -- [humanoid] = until
local function held(m) return m:GetAttribute("VineRooted") or m:GetAttribute("RubyRooted") or m:GetAttribute("VineCaged") or m:GetAttribute("CombatStunned") or m:GetAttribute("WalnutStunned") end
local function rush(char, hum)
	local ends = os.clock() + Rules.RUSH_TIME
	local was = running[hum]
	running[hum] = ends
	if not was then
		if held(char) or hum.WalkSpeed <= 0 then running[hum] = nil return end
		hum.WalkSpeed += Rules.RUSH_SPEED
	end
	local function finish()
		local t = running[hum]
		if not t then return end
		if t > os.clock() + 0.02 then task.delay(t - os.clock(), finish) return end -- another kiwi burst in the meantime
		running[hum] = nil
		local base = char:GetAttribute("BaseWalkSpeed") or 16
		if hum.Parent and not held(char) and hum.WalkSpeed > base then hum.WalkSpeed = math.max(base, hum.WalkSpeed - Rules.RUSH_SPEED) end
	end
	if not was then task.delay(Rules.RUSH_TIME, finish) end
end

------------------------------------------------------------ the kiwis
local function stop(o)
	if not Guard.orbits[o] then return end
	Guard.orbits[o] = nil
	if current[o.body] == o then current[o.body] = nil end
	KiwiFX:FireAllClients("unorbit", o.id)
end
-- o = { body, root, hum, char (the hero), owner, shadow, damage, time }
local function start(o)
	if current[o.body] then stop(current[o.body]) end
	lastId += 1
	o.damage, o.time = (o.damage or Rules.ORBIT_DAMAGE) * Up.dmg(o.owner, "kiwi_orbit"), (o.time or Rules.ORBIT_TIME) * Up.sp(o.owner, "kiwi_orbit")
	o.id, o.phase, o.start, o.hits = lastId, math.random() * 6, workspace:GetServerTimeNow(), {}
	o.alive = {}
	for i = 1, Rules.ORBIT_COUNT do o.alive[i] = 1 end
	function o.pop(i, at)
		if not o.alive[i] then return end
		o.alive[i] = nil
		KiwiFX:FireAllClients("pop", o.id, i, at, o.body, not o.shadow)
		if not o.shadow and o.hum.Health > 0 then rush(o.body, o.hum) end
		if not next(o.alive) then task.delay(0.1, stop, o) end
	end
	function o.chip(i, at) KiwiFX:FireAllClients("chip", o.id, i, at) end
	current[o.body] = o
	Guard.orbits[o] = true
	KiwiFX:FireAllClients("orbit", o.id, o.body, o.phase, o.start, o.time or Rules.ORBIT_TIME, o.shadow)
	return o
end

local function strike(o, e, now)
	o.hits[e.model] = now
	e.model:SetAttribute("LastHitByUserId", o.owner.UserId)
	e.model:SetAttribute("LastHitAt", tick())
	e.hum:TakeDamage(o.damage or Rules.ORBIT_DAMAGE)
	local out = (e.root.Position - o.root.Position) * Vector3.new(1, 0, 1)
	out = out.Magnitude > 0.1 and out.Unit or Vector3.new(0, 0, -1)
	if not e.model:GetAttribute("IsBoss") and not e.root.Anchored and not held(e.model) then
		local bv = Instance.new("BodyVelocity")
		bv.Velocity, bv.MaxForce = (out + Vector3.new(0, 0.35, 0)).Unit * Rules.ORBIT_SHOVE, Vector3.new(1e5, 1e5, 1e5)
		bv.Parent = e.root
		Debris:AddItem(bv, 0.16)
	end
	KiwiFX:FireAllClients("knock", e.model, out, o.shadow)
end
RunService.Heartbeat:Connect(function()
	if not next(Guard.orbits) then return end
	local now = workspace:GetServerTimeNow()
	for o in pairs(Guard.orbits) do
		local t = now - o.start
		if not o.body.Parent or not o.root.Parent or o.hum.Health <= 0 or t > (o.time or Rules.ORBIT_TIME) or not o.owner.Parent then
			stop(o)
		elseif t > Rules.ORBIT_GROW * 0.6 and not o.body:GetAttribute("PvPSafe") then
			local spots
			for _, e in ipairs(CombatTargets.getAll(o.char)) do
				local d = e.root.Position - o.root.Position
				local wide = e.model:GetAttribute("IsBoss") and 3 or 0
				if e.model ~= o.body and e.model.Name ~= "KiwiBall" and e.model:GetAttribute("Owner") ~= o.owner.UserId and d.Magnitude < Rules.ORBIT_RADIUS + Rules.ORBIT_REACH + wide + 2 and now - (o.hits[e.model] or -9) > Rules.ORBIT_AGAIN then
					if not spots then
						spots = {}
						for i in pairs(o.alive) do spots[#spots + 1] = Rules.orbitPoint(o.root.Position, i, o.phase, t) end
					end
					for _, p in ipairs(spots) do
						local gap = e.root.Position - p
						gap = Vector3.new(gap.X, math.max(0, math.abs(gap.Y) - 2), gap.Z) -- a body is taller than wide
						if gap.Magnitude <= Rules.ORBIT_REACH + wide then strike(o, e, now) break end
					end
				end
			end
		end
	end
end)

SummonKiwiOrbit.OnServerEvent:Connect(function(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end
	local now = os.clock()
	if lastUsed[player] and now - lastUsed[player] < Rules.ORBIT_COOLDOWN * Up.cd(player, "kiwi_orbit") - 0.3 then return end
	lastUsed[player] = now
	start({ body = char, root = root, hum = hum, char = char, owner = player })
end)
Players.PlayerRemoving:Connect(function(p)
	lastUsed[p] = nil
	for o in pairs(Guard.orbits) do if o.owner == p then stop(o) end end
end)

_G.KiwiAPI = _G.KiwiAPI or {}
_G.KiwiAPI.orbit = start -- for the shadow clone (PomegranateCloneMimic)
print("KiwiOrbitHandler loaded!")
