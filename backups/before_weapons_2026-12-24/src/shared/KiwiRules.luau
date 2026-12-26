-- KiwiRules: the numbers of the kiwi's abilities, and what the server and every screen have to calculate the same way:
-- where the orbiting kiwis are and how the big kiwi ball rolls and bounces. Nothing is sent every frame.
local V3 = Vector3.new
local R = {}

------------------------------------------------------------ 1. Kiwi Disengage
R.PUSH_COOLDOWN, R.PUSH_RADIUS, R.PUSH_FORCE = 4, 18, 60

------------------------------------------------------------ 2. Kiwi Ball (the ability id is still kiwi_toss)
R.BALL_COOLDOWN = 9 -- starts when the ball is gone
R.BALL_LIFE, R.BALL_HIT_LIFE, R.BALL_MAX_LIFE = 11, 1.5, 18 -- every hit keeps it going a little longer
R.BALL_CHARGES = 5
R.BALL_CHARGE_PAUSE = 0.45 -- a beam or a volley counts as one hit in this time
R.BALL_RANGE = 75
R.BALL_SMALL, R.BALL_GROW = 0.85, 0.35 -- radius in the air, seconds until it is big
R.BALL_AGAIN = 0.8 -- before it can hit the same enemy again
R.BALL_MIN_SPEED = 15 -- slower than this it hurts nobody
R.DIRECT_DAMAGE = 10
local GRAVITY = 95
function R.ballRadius(charges) return 2 + 0.3 * charges end
function R.ballSpeed(charges) return 48 + 9 * charges end
function R.ballDamage(charges) return 8 + 4 * charges end
function R.burstRadius(charges) return 10 + 1.4 * charges end
function R.burstDamage(charges) return 12 + 5 * charges end
-- it soaks up the juice of the plant that hits it
R.JUICE = { "Blast", "Thorn", "Snare", "Heavy", "Stink", "Slick" }
R.PLANT = { -- the remote of an ability -> its juice
	PomegranateThrow = "Blast", RubyRip = "Blast", CherryBarrage = "Blast", SunflowerStart = "Blast", SunflowerSpin = "Blast", SunflareShine = "Blast",
	RoseThorn = "Thorn", ThornSlash = "Thorn", PetalWaltz = "Thorn",
	FireGrapple = "Snare", GrappleDecision = "Snare", VineCage = "Snare", VineThicket = "Snare", FlytrapBite = "Snare", FlytrapSummon = "Snare", FlytrapSpit = "Snare", AcidSpit = "Snare",
	CoconutSlam = "Heavy", CannonFire = "Heavy", WalnutRam = "Heavy", WalnutWall = "Heavy", WatermelonStart = "Heavy", RollingMelonStart = "Heavy", WatermelonMachinegunStart = "Heavy",
	OnionBreath = "Stink", OnionMeditation = "Stink", SpringOnionBounce = "Stink", MushroomCloud = "Stink", SporeGuillotine = "Stink", PlacePuffMine = "Stink",
	TomatoThrow = "Slick", KetchupSlick = "Slick", BananaSpawn = "Slick", BananaKick = "Slick", PeelThrow = "Slick", BoomerangThrow = "Slick",
}
R.BLAST_RADIUS, R.BLAST_SHARE = 9, 0.6 -- Blast: everybody around the hit gets a part of it
R.THORN_EXTRA = 8 -- Thorn: cuts deeper and goes straight through
R.SNARE_TIME = 1.1 -- Snare: holds on
R.HEAVY_HEIGHT = 13 -- Heavy: throws high into the air
R.STINK_DAMAGE, R.STINK_TICKS, R.STINK_LIFE, R.STINK_RADIUS = 3, 4, 3, 5.5 -- Stink: poison, and a cloud behind it
R.SLICK_SPEED = 1.35 -- Slick: faster, and it rolls on and on
function R.throw(from, to) -- the arc of the throw: speed at the start
	local d = to - from
	if d.Magnitude > R.BALL_RANGE then d = d.Unit * R.BALL_RANGE end
	local t = math.clamp(d.Magnitude / 78, 0.22, 1)
	return d / t + V3(0, GRAVITY * t / 2, 0)
end

R.BALL_HOME = 60 -- from that far it comes back to whoever hit it
function R.home(from, to) -- after it hit somebody: a high arc back
	local d = to - from
	local t = math.clamp(d.Magnitude / 38, 0.5, 1.2)
	return d / t + V3(0, GRAVITY * t / 2, 0)
end

-- what it rolls on: everything solid, but no bodies
local list, listed = {}, -9
local rp = RaycastParams.new()
rp.FilterType, rp.IgnoreWater, rp.RespectCanCollide = Enum.RaycastFilterType.Exclude, true, true
local function world()
	local now = os.clock()
	if now - listed > 0.4 then
		listed, list = now, {}
		for _, c in ipairs(workspace:GetChildren()) do if c:IsA("Model") and c:FindFirstChildOfClass("Humanoid") then list[#list + 1] = c end end
		local map = workspace:FindFirstChild("Map")
		local mobs = map and map:FindFirstChild("ActiveMobs")
		if mobs then list[#list + 1] = mobs end
		local clones = workspace:FindFirstChild("ShadowClones")
		if clones then list[#list + 1] = clones end
		rp.FilterDescendantsInstances = list
	end
	return rp
end
local sea
local function seaAt(p) -- how high the water stands there
	if not sea or not sea.Parent then
		local w = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Water")
		sea = w and w:FindFirstChild("Sea")
		if not sea then return nil end
	end
	local d = p - sea.Position
	if math.abs(d.X) > sea.Size.X / 2 or math.abs(d.Z) > sea.Size.Z / 2 then return nil end
	return sea.Position.Y + sea.Size.Y / 2
end

R.world = world -- also for the big watermelon

-- S = { pos, vel, r, slick }: moves on by dt. Returns the hardest knock against something: point, normal, speed
local SKIN = 0.06
local DOWN = V3(0, -1, 0)
local PROBES = { DOWN, V3(1, 0, 0), V3(-1, 0, 0), V3(0, 0, 1), V3(0, 0, -1) }
function R.step(S, dt)
	local params = world()
	S.vel += V3(0, -GRAVITY * dt, 0)
	local move, at, normal, power = S.vel * dt, nil, nil, 0
	S.ground = false
	for _ = 1, 4 do
		local len = move.Magnitude
		if len < 1e-4 then break end
		local dir = move / len
		local hit = workspace:Spherecast(S.pos, S.r - SKIN, dir * (len + SKIN), params)
		if not hit then S.pos += move break end
		local go = math.clamp(hit.Distance - SKIN, 0, len)
		S.pos += dir * go
		local n = hit.Normal
		local into = -S.vel:Dot(n)
		if into > 0 then
			local hard = into > 10
			S.vel += n * into * (hard and 1 + (n.Y > 0.6 and 0.52 or 0.86) or 1) -- a wall gives nearly everything back, the floor half of it
			if into > power then at, normal, power = hit.Position, n, into end
		end
		if n.Y > 0.6 then S.ground = true end
		move = dir * (len - go)
		move -= n * math.min(0, move:Dot(n))
	end
	for i, d in ipairs(PROBES) do -- never stuck in something, also while it grows
		local r = workspace:Raycast(S.pos, d * S.r, params)
		if r and r.Distance < S.r - 0.12 then
			S.pos += r.Normal * math.min(S.r - r.Distance, 0.5)
			if i == 1 then
				S.ground = true
				if S.vel.Y < 0 then S.vel *= V3(1, 0, 1) end
			end
		end
	end
	local level = seaAt(S.pos)
	if level and S.pos.Y - S.r * 0.25 < level then -- it swims
		local deep = math.clamp((level - S.pos.Y + S.r * 0.25) / S.r, 0, 1.6)
		S.vel = S.vel * math.exp(-1.5 * dt) + V3(0, GRAVITY * 1.7 * deep * dt, 0)
		S.wet = true
	else
		S.wet = false
	end
	local drag = S.slick and 0.3 or S.ground and 1.1 or 0.1 -- a shot that misses rolls about 50 studs
	local k = math.exp(-drag * dt)
	S.vel = V3(S.vel.X * k, S.vel.Y, S.vel.Z * k)
	return at, normal, power
end

------------------------------------------------------------ 3. Kiwi Orbit
R.ORBIT_COOLDOWN, R.ORBIT_TIME, R.ORBIT_COUNT = 10, 16, 3
R.ORBIT_RADIUS, R.ORBIT_SPEED, R.ORBIT_HEIGHT, R.ORBIT_GROW = 7, 3.1, 0.3, 0.45
R.ORBIT_SIZE = 4.6 -- how wide one of them is
R.ORBIT_BLOCK = 3.6 -- a projectile this close to its middle is stopped: about two out of three straight shots
R.ORBIT_REACH = 3.7 -- a body this close to its middle is hit
R.ORBIT_DAMAGE, R.ORBIT_AGAIN, R.ORBIT_SHOVE = 12, 0.8, 34
R.RUSH_SPEED, R.RUSH_TIME = 13, 2 -- the speed a lost kiwi gives you
function R.orbitAngle(i, phase, t) return phase + (i - 1) / R.ORBIT_COUNT * 2 * math.pi + t * R.ORBIT_SPEED end
function R.orbitPoint(center, i, phase, t) -- t: seconds since the start
	local k = math.clamp(t / R.ORBIT_GROW, 0, 1)
	local r = 1.5 + (R.ORBIT_RADIUS - 1.5) * (1 - (1 - k) ^ 3)
	local a = R.orbitAngle(i, phase, t)
	return center + V3(math.cos(a) * r, R.ORBIT_HEIGHT + math.sin(t * 2.2 + i * 2.1) * 0.35, math.sin(a) * r)
end
return R
