-- CocoRules: the numbers of Coconut Shield and Coconut Cannon, and what the server and every screen have to calculate the same way.
local V3 = Vector3.new
local UP, FLAT = V3(0, 1, 0), V3(1, 0, 1)
local R = {}

------------------------------------------------------------ Coconut Shield: swallows one hit, however hard it is
R.SHIELD_COOLDOWN, R.SHIELD_TIME = 10, 8
R.SHIELD_TICK = 0.15 -- what arrives in the same moment (a volley, a shotgun) counts as that one hit

------------------------------------------------------------ Coconut Cannon
R.COOLDOWN = 18 -- starts when you are out of it
R.TIME = 20 -- longest time in it
R.AMMO, R.BONUS = 3, 2 -- coconuts, and how many more a bullseye can win
R.GAP = 0.4
R.HEALTH = 500
R.RANGE = 120
R.RADIUS, R.DAMAGE = 12, 40
R.BULL, R.BULL_DAMAGE, R.BULL_HEIGHT = 4.5, 60, 13 -- the inner ring: more damage, thrown high, one more coconut
R.HOP, R.DRIFT = 3.5, 14 -- everybody else in the blast is knocked away a little
R.LOAD = 0.4 -- jumping into the barrel
R.SELF_RADIUS, R.SELF_DAMAGE, R.SELF_HEIGHT = 10, 45, 9 -- you are the last cannonball

-- the ground under a point: no trees, no bodies, but the sea counts
local rp = RaycastParams.new()
rp.FilterType, rp.IgnoreWater = Enum.RaycastFilterType.Exclude, true
function R.ground(p, high)
	local skip = {}
	for _ = 1, 10 do
		rp.FilterDescendantsInstances = skip
		local r = workspace:Raycast(p + UP * (high or 45), V3(0, -260, 0), rp)
		if not r then return nil end
		local x = r.Instance
		local m = x:FindFirstAncestorOfClass("Model")
		local alive = m and m:FindFirstChildOfClass("Humanoid")
		if not alive and (x.Name == "Sea" or x:IsA("Terrain") or (x.CanCollide and not (x.Parent and x.Parent.Name == "Nature"))) then return r.Position, r.Normal end
		skip[#skip + 1] = alive and m or x
	end
	return nil
end
function R.clampAim(from, at)
	local d = (at - from) * FLAT
	if d.Magnitude > R.RANGE then d = d.Unit * R.RANGE elseif d.Magnitude < 8 then d = (d.Magnitude > 0.1 and d.Unit or V3(0, 0, -1)) * 8 end
	return from + d
end
-- the way through the air: how long, how high
function R.arc(from, to)
	local d = ((to - from) * FLAT).Magnitude
	return 0.72 + d / 220, 13 + d * 0.2
end
function R.point(from, to, high, k) return from:Lerp(to, k) + UP * 4 * high * k * (1 - k) end
function R.slope(from, to, high, k) return (to - from) + UP * 4 * high * (1 - 2 * k) end
-- the barrel in front of whoever fires it: the point it turns around, where it looks, and its mouth
R.OUT = 3.6
function R.barrel(base, to)
	local d = (to - base) * FLAT
	d = d.Magnitude > 0.1 and d.Unit or V3(0, 0, -1)
	local pivot = base + UP * 2.6 + d * R.OUT
	local _, high = R.arc(pivot, to)
	local dir = R.slope(pivot, to, high, 0).Unit
	return pivot, dir, d, pivot + dir * 3.6
end
return R
