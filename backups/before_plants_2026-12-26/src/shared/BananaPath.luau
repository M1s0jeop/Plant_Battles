-- BananaPath: what the server and every screen have to agree on about bananas: how the Bananarang flies, how fast the big banana rides,
-- and what can stop them. Nothing is sent every frame: both sides calculate the same flight, so it is smooth however slow the connection is.
local V3 = Vector3.new
local P = {}

------------------------------------------------------------ what is in the way
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = true
function P.actor(inst) -- the body this part belongs to
	local m = inst:FindFirstAncestorOfClass("Model")
	while m do
		if m:FindFirstChildOfClass("Humanoid") then return m end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return nil
end
function P.cast(from, way, skip) -- the first solid thing (the water's surface counts); bodies and things you can walk through do not
	local filter = table.clone(skip)
	for _ = 1, 8 do
		params.FilterDescendantsInstances = filter
		local r = workspace:Raycast(from, way, params)
		if not r then return nil end
		local body = P.actor(r.Instance)
		if not body and (r.Instance.CanCollide or r.Instance.Name == "Sea") then return r end
		filter[#filter + 1] = body or r.Instance
	end
	return nil
end

------------------------------------------------------------ the Bananarang
-- Out it goes at full speed and slows down before it turns; back it gathers speed again. That takes as long as the old steady 95 studs a second.
P.MIN_RANGE, P.MAX_RANGE = 30, 110
local SPEED, EASE = 120, 0.3
function P.range(charge) return P.MIN_RANGE + (P.MAX_RANGE - P.MIN_RANGE) * charge end
function P.hand(root) return root.Position + V3(0, 1.3, 0) end
function P.reach(from, dir, range, skip) -- how far it gets, and the wall that stops it
	local r = P.cast(from, dir * range, skip)
	if r then return math.max((r.Position - from).Magnitude - 1, 0.5), r.Normal end
	return range, nil
end
function P.outTime(dist, wall) return dist / SPEED * (wall and 1 or 1 + EASE) end
function P.out(t, dist, wall) -- studs flown after t seconds
	if wall then return math.min(SPEED * t, dist) end
	local t1, t2 = (1 - EASE) * dist / SPEED, 2 * EASE * dist / SPEED
	if t < t1 then return SPEED * t end
	local u = math.min(t - t1, t2)
	return (1 - EASE) * dist + SPEED * u - SPEED * u * u / (2 * t2)
end
function P.home(t, dist) -- how much of the way back it has done, 1 = caught
	local t2 = 2 * EASE * dist / SPEED
	if t < t2 then return SPEED * t * t / (2 * t2) / dist end
	return math.min(EASE + SPEED * (t - t2) / dist, 1)
end
function P.back(turn, target, side, f, dist) -- where it is then: it follows its owner, on a slight bow
	return turn:Lerp(target, f) + side * (math.sin(math.pi * f) * math.min(dist * 0.06, 2.5))
end

------------------------------------------------------------ the ride
P.RIDE_TIME, P.RIDE_COOLDOWN, P.RIDE_PAUSE = 10, 6, 2
P.RIDE_MIN, P.RIDE_MAX, P.RIDE_ACCEL = 10, 120, 3.5
function P.rideSpeed(t) return P.RIDE_MIN + (P.RIDE_MAX - P.RIDE_MIN) * math.clamp(t / P.RIDE_ACCEL, 0, 1) end
function P.kickSpeed(power) return 80 + 60 * power end -- the banana you kicked away; power 0 to 1 = how fast you were
P.KICK_TIME = 0.55
P.PEEL_CHARGES, P.PEEL_RECHARGE = 3, 7
return P
