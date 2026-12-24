-- RoseRules: the numbers of the rose's three abilities, for the server (the rules) and every screen (the same sizes, the same times).
local R = {}
local V3 = Vector3.new
local FLAT = V3(1, 0, 1)

-- Thorn Slash: up to three stored charges. Two quick cuts, then the finisher: spin, dash, spin.
R.SLASH = {
	charges = 3, recharge = 2.6, back = 0.6, -- seconds for one charge; every enemy hit takes that much off
	gap = { 0.24, 0.26, 0.9 }, window = 4, -- seconds until the next step can follow; how long the combo waits for it
	reach = 11, cone = 0.5, near = 3.2, high = 9, damage = { 12, 14 },
	step = 0.12, stepSpeed = 46, stepIdle = 14, seek = 17, -- the small lunge that sticks to an enemy in front of you
	spin = { 16, 24 }, radius = 12, spinHigh = 10, out = 24, up = 26,
	wind = 0.14, dash = 95, dashTime = 0.26, land = 0.44, late = 0.8, -- the finisher: the dash starts, how fast and long, the second spin, and when the server stops waiting for it
}
-- Rose Thorn: a stab. From behind it is a backstab: it bleeds, hides you for a moment and gives a slash back.
R.THORN = {
	cooldown = 4, reach = 8, slack = 2.5, cone = 0.55, high = 8, front = 15, back = 50, behind = 0.55,
	bleed = 4, tick = 0.5, bleedTime = 3, veil = 1.8, speed = 1.3, charge = 1,
}
-- Crimson Waltz: throw a rose, then step to where it is.
R.WALTZ = {
	cooldown = 12, range = 52, speed = 115, radius = 3.6, damage = 16,
	mark = 5, blossom = 4.5, arm = 0.22, far = 85, behind = 4.2,
	stepRadius = 13, stepDamage = 24, charge = 1,
	petals = 3.5, petalsArm = 0.12, least = 6, heavy = 24, bloom = 28, bloomHeavy = 36, bloomRadius = 14, refund = 3.5,
	storm = 20, stormRadius = 12, hopBack = 34, hopUp = 26, hopTime = 0.24, shadow = 14, shadowStorm = 18,
}

function R.flat(d, other)
	d *= FLAT
	return d.Magnitude > 0.05 and d.Unit or other or V3(0, 0, -1)
end
function R.behind(from, root) -- 1: exactly in their back, -1: in front of them
	return R.flat(root.CFrame.LookVector):Dot(R.flat(root.Position - from, V3(0, 1, 0)))
end
function R.stab(pos, look, list, more) -- the closest one in front of the dagger, and whether you are behind them
	local T, best, dist = R.THORN, nil, 1e9
	for _, e in ipairs(list) do
		local off = e.root.Position - pos
		local d = (off * FLAT).Magnitude - math.max(0, (math.min(e.root.Size.X, e.root.Size.Z) - 2) / 2) -- big ones begin earlier
		if d <= T.reach + (more or 0) and d < dist and math.abs(off.Y) < T.high and (d < 1.5 or R.flat(off):Dot(look) >= T.cone) then best, dist = e, d end
	end
	return best, best ~= nil and R.behind(pos, best.root) >= T.behind
end
return R
