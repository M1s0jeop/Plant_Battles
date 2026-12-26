-- TomatoRules: the numbers of the tomato's three abilities, for the server (the rules) and every screen (the same arcs, the same times).
local R = {}
R.THROW = { cooldown = 3, damage = 20, slow = 8, slowTime = 2, speed = 55, gravity = 60, size = 0.65, time = 4 }
R.CHERRY = { cooldown = 5, count = 6, gap = 0.12, damage = 6, shred = 18, slow = 4, slowTime = 0.35, spread = math.rad(2.5), speed = 90, gravity = 25, size = 0.35, time = 1.2 }
R.SLICK = { cooldown = 10, time = 8, length = 45, width = 7, step = 3, grow = 0.45, speed = 30, push = 26, flop = 0.45, every = 1 }
R.RANGE = 200 -- how far you can aim

-- where a point is on the sauce: how far along, how far to the side, and how high the ground is there
function R.onSlick(S, p)
	local rel = p - S.start
	local along, side = rel:Dot(S.dir), math.abs(rel:Dot(S.right))
	local last = #S.heights - 1
	local k = math.clamp(along / R.SLICK.step, 0, last)
	local i = math.min(math.floor(k), last - 1)
	local y = S.heights[i + 1] + (S.heights[i + 2] - S.heights[i + 1]) * (k - i)
	return along, side, y
end
function R.isOn(S, p, t) -- t: how long ago it was squirted; the front end needs a moment to get there
	local along, side, y = R.onSlick(S, p)
	local reach = (#S.heights - 1) * R.SLICK.step * math.min(1, t / R.SLICK.grow)
	return along >= 0 and along <= reach and side <= R.SLICK.width / 2 + 0.5 and math.abs(p.Y - y) <= 7
end
return R
