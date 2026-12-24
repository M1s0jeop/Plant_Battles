-- NutRules: the numbers of the walnut's three abilities, for the server (the rules) and every screen (the same sizes, the same times).
local R = {}
local V3 = Vector3.new
R.WALL = { cooldown = 15, health = 300, life = 30, ahead = 5, big = V3(5, 8.5, 3), small = V3(3.2, 4, 2.6), cracks = { 0.66, 0.33 }, shadowLife = 15 }
-- where the four stand, seen from the middle: how far to the right, which size
R.LAYOUT = { { -4.3, "big" }, { -1.65, "small" }, { 1.65, "small" }, { 4.3, "big" } }

-- Walnut Helmet: a giant. power: everything the giant does hurts that much more (CombatCoreHandler); reach: longer punches; wide: easier to hit
R.GIANT = {
	time = 8, cooldown = 16, scale = 1.8, health = 100, cut = 0.55, power = 1.35, speed = 11, reach = 3.5, wide = 1.4, head = 2.3, shadowTime = 7,
	grow = { { 0.24, 1.3 }, { 0.34, 1.16 }, { 0.46, 1.58 }, { 0.56, 1.42 }, { 0.7, 1.8 } }, -- seconds, size
}

-- Shellbreaker: hold, let go, steer. Everything it breaks on the way makes it go further, faster and harder.
R.RAM = {
	cooldown = 13, dist = { 20, 44 }, speed = { 78, 100 }, damage = { 22, 36 }, hold = 1.4, holdGiant = 0.95, cut = 0.4, walk = 0.45, turn = 80,
	plow = 5.5, high = 9, slam = 24, slamRadius = 14, stun = 1.4, stop = 18, stopRadius = 12,
	more = 7, faster = 0.05, harder = 0.12, most = 6, stopMore = 5, -- for each thing it has broken
	siege = 150, wallNear = 7.5, wallMore = 8, wallBack = 3, giantBack = 2.5, giantMore = 2,
	shadowDist = 30, shadowDamage = 22, shadowRadius = 11,
}
R.PROBE = { { 0, 1.6 }, { 0, 3.2 }, { -1.2, 1.6 }, { 1.2, 1.6 }, { -1.2, 3.2 }, { 1.2, 3.2 } } -- where the charge feels for a wall: to the side, above the ground
R.BOWL = { range = 54, speed = 105, big = 30, small = 22, bigSize = 4.2, smallSize = 2.8, reachBig = 3.8, reachSmall = 3, blast = 14, blastRadius = 10, fan = { -14, -5, 5, 14 } }
-- pieces of the landscape that fly on when it is broken. each: how often one enemy can be hit by them in one charge
R.CHUNK = { range = 36, speed = 92, big = 28, small = 18, bigSize = 3.2, smallSize = 2.1, reach = 3, each = 3, fan = { 0, -19, 19 }, regrow = 22 }
R.SLIDE = { rocks = 7, damage = 20, radius = 5, wide = 13, out = 13, wait = 0.3, step = 0.1, fall = 0.55, high = 24, each = 2 } -- a cliff does not break, but rocks come down from it

------------------------------------------------------------ what can be broken
local KIND = {
	trunk = "wood", trunkTwist = "wood", palmTrunk = "wood", log = "wood", stump = "wood", lampPost = "wood",
	rockA = "rock", rockB = "rock", block = "rock", pot = "rock", crystal = "crystal", cactus = "green", hedge = "green", mushCap = "shroom", mushStem = "shroom",
}
local WHERE = { "Nature", "JungleWalls", "ForgeTerrace", "ColossusPit", "Home", "Border" }
local filter
local function world()
	local map = workspace:FindFirstChild("Map")
	return map and map:FindFirstChild("WorldGeometry")
end
function R.kind(part) -- nil if it stays standing
	local k = part and KIND[part.Name]
	return k and not part:GetAttribute("NutBroken") and part:IsDescendantOf(world()) and k or nil
end
function R.cliff(part) return part ~= nil and part.Name:sub(1, 4) == "mesa" end
function R.ahead(at, dir, reach, wide, high) -- everything breakable in front of the shield; at: the ground in front of the feet
	local w = world()
	if not w then return {} end
	if not filter then
		filter = OverlapParams.new()
		filter.FilterType = Enum.RaycastFilterType.Include
		local t = {}
		for _, n in ipairs(WHERE) do t[#t + 1] = w:FindFirstChild(n) end
		filter.FilterDescendantsInstances = t
	end
	local mid, out = at + dir * reach / 2 + V3(0, high / 2 + 0.6, 0), {}
	for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.lookAt(mid, mid + dir), V3(wide, high, reach), filter)) do if R.kind(p) then out[#out + 1] = p end end
	return out
end
function R.charge(held, giant) return math.clamp(held / (giant and R.RAM.holdGiant or R.RAM.hold), 0, 1) end
function R.mix(t, k) return t[1] + (t[2] - t[1]) * k end
return R
