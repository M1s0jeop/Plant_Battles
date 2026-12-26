-- WeaponPoses: how a body holds, swings and carries the main weapons, runs, dashes and guards (degrees, then studs; played by VineFX, used by WeaponMoves, GuardMoves and the weapon hall).
-- "Blade" turns the weapon in the right hand, "Blade2" the one in the left: { tilt, twist, roll }. Twist 90: the edge leads a cut to the left, -90: to the right, 180: upwards.
local C, A = CFrame.new, CFrame.Angles
local rad, sin, cos, pi, max, abs = math.rad, math.sin, math.cos, math.pi, math.max, math.abs
local M = {}

local OTHER = { RightShoulder = "LeftShoulder", RightElbow = "LeftElbow", RightHip = "LeftHip", RightKnee = "LeftKnee", RightAnkle = "LeftAnkle", Blade = "Blade2" }
for a, b in pairs(table.clone(OTHER)) do OTHER[b] = a end
local function mirror(k) -- the same with the other hand
	local out = {}
	for j, v in pairs(k) do out[OTHER[j] or j] = { v[1], -v[2], -v[3], v[4] and -v[4], v[5], v[6] } end
	return out
end
-- wind up, cut, stay there. snap: when the blow is there, stay: how long he stays in it
local function swing(wind, cut, o)
	o = o or {}
	local snap, dur = o.snap or 0.1, o.dur or 0.42
	local keys = { { 0, wind } }
	if o.hold then keys[#keys + 1] = { o.hold, o.wound or {} } end
	keys[#keys + 1] = { snap, cut, true }
	keys[#keys + 1] = { dur, o.after or {} }
	return { dur = dur, keys = keys, fly = o.fly }
end
local function both(k, o) for j, v in pairs(o) do k[j] = v end return k end

------------------------------------------------------------ one hand: the swords
local CUT_L = { -- from the right across to the left
	{ Waist = { -6, -46, 0 }, Neck = { 4, 36, 0 }, RightShoulder = { 82, 0, 74 }, RightElbow = { 38, 0, 0 }, LeftShoulder = { 44, 0, -24 }, LeftElbow = { 58, 0, 0 }, Root = { 0, 0, 0, 0, -0.2, 0 }, LeftHip = { 38, 0, -7 }, LeftKnee = { -46, 0, 0 }, RightHip = { -18, 0, 9 }, RightKnee = { -28, 0, 0 }, Blade = { 20, 90, 0 } },
	{ Waist = { -14, 48, 0 }, Neck = { 9, -38, 0 }, RightShoulder = { 84, 0, -46 }, RightElbow = { 6, 0, 0 }, LeftShoulder = { -36, 0, -32 }, LeftElbow = { 34, 0, 0 }, Root = { 0, 0, 0, 0, -0.38, -0.28 }, LeftHip = { 56, 0, -8 }, LeftKnee = { -62, 0, 0 }, RightHip = { -30, 0, 10 }, RightKnee = { -10, 0, 0 }, Blade = { -14, 90, 0 } },
}
local CUT_R = { -- and back again, a little upwards
	{ Waist = { -12, 52, 0 }, Neck = { 7, -40, 0 }, RightShoulder = { 70, 0, -54 }, RightElbow = { 54, 0, 0 }, LeftShoulder = { -30, 0, -32 }, LeftElbow = { 40, 0, 0 }, Root = { 0, 0, 0, 0, -0.38, 0 }, RightHip = { 46, 0, 8 }, RightKnee = { -56, 0, 0 }, LeftHip = { -16, 0, -9 }, LeftKnee = { -34, 0, 0 }, Blade = { 24, -90, 0 } },
	{ Waist = { 6, -46, 0 }, Neck = { 0, 36, 0 }, RightShoulder = { 104, 0, 66 }, RightElbow = { 4, 0, 0 }, LeftShoulder = { 42, 0, -20 }, LeftElbow = { 66, 0, 0 }, Root = { 0, 0, 0, 0, -0.2, -0.28 }, RightHip = { 58, 0, 8 }, RightKnee = { -60, 0, 0 }, LeftHip = { -30, 0, -8 }, LeftKnee = { -14, 0, 0 }, Blade = { -16, -90, 0 } },
}
local RISE = { -- from low on the right up over the left shoulder
	{ Waist = { -24, -36, 0 }, Neck = { 18, 28, 0 }, RightShoulder = { 14, 0, 46 }, RightElbow = { 22, 0, 0 }, LeftShoulder = { 50, 0, -14 }, LeftElbow = { 62, 0, 0 }, Root = { 0, 0, 0, 0, -0.6, 0 }, LeftHip = { 62, 0, -8 }, LeftKnee = { -78, 0, 0 }, RightHip = { -8, 0, 10 }, RightKnee = { -54, 0, 0 }, Blade = { 10, 140, 0 } },
	{ Waist = { 16, 34, 0 }, Neck = { -8, -24, 0 }, RightShoulder = { 148, 0, -30 }, RightElbow = { 6, 0, 0 }, LeftShoulder = { -40, 0, -34 }, LeftElbow = { 24, 0, 0 }, Root = { 0, 0, 0, 0, 0.12, -0.2 }, LeftHip = { 24, 0, -8 }, LeftKnee = { -20, 0, 0 }, RightHip = { -26, 0, 8 }, RightKnee = { -8, 0, 0 }, Blade = { 14, 140, 0 } },
}
local CHOP = { -- both hands over the head and down
	{ Waist = { 22, -10, 0 }, Neck = { -8, 8, 0 }, RightShoulder = { 172, 0, 6 }, RightElbow = { 46, 0, 0 }, LeftShoulder = { 168, 0, 18 }, LeftElbow = { 52, 0, 0 }, Root = { 4, 0, 0, 0, 0.18, 0.1 }, LeftHip = { 40, 0, -6 }, LeftKnee = { -58, 0, 0 }, RightHip = { -22, 0, 8 }, RightKnee = { -22, 0, 0 }, Blade = { 34, 0, 0 } },
	{ Waist = { -36, 6, 0 }, Neck = { 28, -4, 0 }, RightShoulder = { 58, 0, -16 }, RightElbow = { 6, 0, 0 }, LeftShoulder = { 60, 0, 26 }, LeftElbow = { 12, 0, 0 }, Root = { 0, 0, 0, 0, -0.75, -0.4 }, LeftHip = { 82, 0, -8 }, LeftKnee = { -88, 0, 0 }, RightHip = { -34, 0, 10 }, RightKnee = { -34, 0, 0 }, Blade = { -4, 0, 0 } },
}
local STAB = {
	{ Waist = { 4, -46, 0 }, Neck = { 0, 38, 0 }, RightShoulder = { 14, 0, 26 }, RightElbow = { 110, 0, 0 }, LeftShoulder = { 70, 0, -10 }, LeftElbow = { 40, 0, 0 }, Root = { 0, 0, 0, 0, -0.3, 0.1 }, LeftHip = { 44, 0, -6 }, LeftKnee = { -54, 0, 0 }, RightHip = { -10, 0, 8 }, RightKnee = { -40, 0, 0 }, Blade = { 20, 0, 0 } },
	{ Waist = { -18, 40, 0 }, Neck = { 12, -32, 0 }, RightShoulder = { 88, 0, -18 }, RightElbow = { 0, 0, 0 }, LeftShoulder = { -42, 0, -24 }, LeftElbow = { 48, 0, 0 }, Root = { 0, 0, 0, 0, -0.55, -0.5 }, LeftHip = { 76, 0, -6 }, LeftKnee = { -74, 0, 0 }, RightHip = { -38, 0, 8 }, RightKnee = { -12, 0, 0 }, Blade = { -28, 0, 0 } },
}
local CROSS = { -- both arms open, then crossed: the last blow of the trowels
	{ Waist = { 14, 0, 0 }, Neck = { -4, 0, 0 }, RightShoulder = { 130, 0, 62 }, RightElbow = { 30, 0, 0 }, LeftShoulder = { 130, 0, -62 }, LeftElbow = { 30, 0, 0 }, Root = { 0, 0, 0, 0, 0.1, 0 }, LeftHip = { 34, 0, -8 }, LeftKnee = { -50, 0, 0 }, RightHip = { -14, 0, 10 }, RightKnee = { -30, 0, 0 }, Blade = { 24, 60, 0 }, Blade2 = { 24, -60, 0 } },
	{ Waist = { -28, 0, 0 }, Neck = { 20, 0, 0 }, RightShoulder = { 64, 0, -42 }, RightElbow = { 14, 0, 0 }, LeftShoulder = { 64, 0, 42 }, LeftElbow = { 14, 0, 0 }, Root = { 0, 0, 0, 0, -0.55, -0.45 }, LeftHip = { 74, 0, -8 }, LeftKnee = { -78, 0, 0 }, RightHip = { -34, 0, 10 }, RightKnee = { -20, 0, 0 }, Blade = { -10, 60, 0 }, Blade2 = { -10, -60, 0 } },
}
local ONEHAND = { LeftShoulder = { 34, 0, -26 }, LeftElbow = { 78, 0, 0 } }
local function pair(p, o) return swing(p[1], p[2], o) end
local function flipped(p) return { mirror(p[1]), mirror(p[2]) } end
-- the katana is led with both hands
local TWO_L = { both(table.clone(CUT_L[1]), { LeftShoulder = { 70, 0, 34 }, LeftElbow = { 62, 0, 0 }, RightShoulder = { 96, 0, 58 } }), both(table.clone(CUT_L[2]), { LeftShoulder = { 78, 0, -38 }, LeftElbow = { 18, 0, 0 } }) }
local TWO_R = { both(table.clone(CUT_R[1]), { LeftShoulder = { 64, 0, -40 }, LeftElbow = { 40, 0, 0 } }), both(table.clone(CUT_R[2]), { LeftShoulder = { 96, 0, 40 }, LeftElbow = { 44, 0, 0 } }) }
-- the maul swings up over one shoulder and falls
local function slam(side)
	local up = { Waist = { 24, side * -34, 0 }, Neck = { -8, side * 24, 0 }, RightShoulder = { 168, 0, side > 0 and 26 or -14 }, RightElbow = { 58, 0, 0 }, LeftShoulder = { 150, 0, side > 0 and 30 or -12 }, LeftElbow = { 72, 0, 0 }, Root = { 6, 0, 0, 0, 0.1, 0.25 }, LeftHip = { 36, 0, -8 }, LeftKnee = { -50, 0, 0 }, RightHip = { -20, 0, 10 }, RightKnee = { -30, 0, 0 }, Blade = { 44, 0, 0 } }
	local down = { Waist = { -46, side * 10, 0 }, Neck = { 36, side * -8, 0 }, RightShoulder = { 50, 0, -14 }, RightElbow = { 4, 0, 0 }, LeftShoulder = { 54, 0, 24 }, LeftElbow = { 10, 0, 0 }, Root = { 0, 0, 0, 0, -0.95, -0.45 }, LeftHip = { 88, 0, -12 }, LeftKnee = { -96, 0, 0 }, RightHip = { -20, 0, 14 }, RightKnee = { -56, 0, 0 }, Blade = { 6, 0, 0 } }
	return swing(up, down, { hold = 0.11, wound = { Waist = { 30, side * -40, 0 } }, snap = 0.2, dur = 0.56 })
end
local CRASH = { dur = 0.82, fly = true, keys = { -- a jump, the pumpkin all the way around, and into the ground
	{ 0, { Waist = { -30, -20, 0 }, Neck = { 20, 14, 0 }, RightShoulder = { 20, 0, 30 }, RightElbow = { 20, 0, 0 }, LeftShoulder = { 30, 0, 20 }, LeftElbow = { 30, 0, 0 }, Root = { 0, 0, 0, 0, -0.8, 0 }, LeftHip = { 80, 0, -10 }, LeftKnee = { -100, 0, 0 }, RightHip = { 60, 0, 12 }, RightKnee = { -100, 0, 0 }, Blade = { -30, 0, 0 } } },
	{ 0.16, { Waist = { 34, 0, 0 }, Neck = { -14, 0, 0 }, RightShoulder = { 178, 0, 8 }, RightElbow = { 50, 0, 0 }, LeftShoulder = { 172, 0, -4 }, LeftElbow = { 58, 0, 0 }, Root = { 14, 0, 0, 0, 2.1, 0 }, LeftHip = { 20, 0, -10 }, LeftKnee = { -96, 0, 0 }, RightHip = { -10, 0, 12 }, RightKnee = { -104, 0, 0 }, Blade = { 50, 0, 0 } } },
	{ 0.2, {} },
	{ 0.3, { Waist = { -54, 0, 0 }, Neck = { 42, 0, 0 }, RightShoulder = { 48, 0, -14 }, RightElbow = { 2, 0, 0 }, LeftShoulder = { 52, 0, 22 }, LeftElbow = { 8, 0, 0 }, Root = { 0, 0, 0, 0, -1.25, -0.5 }, LeftHip = { 100, 0, -16 }, LeftKnee = { -116, 0, 0 }, RightHip = { 4, 0, 18 }, RightKnee = { -96, 0, 0 }, Blade = { 8, 0, 0 } }, true },
	{ 0.82, {} },
} }
local SHOOT = { dur = 0.34, keys = {
	{ 0, { Waist = { 0, 8, 0 }, Neck = { 2, -6, 0 }, RightShoulder = { 88, 0, -8 }, RightElbow = { 4, 0, 0 }, LeftShoulder = { 78, 0, 38 }, LeftElbow = { 22, 0, 0 }, Blade = { 0, 0, 0 }, Root = { 0, 0, 0, 0, -0.15, 0 }, LeftHip = { 30, 0, -8 }, LeftKnee = { -34, 0, 0 }, RightHip = { -20, 0, 10 }, RightKnee = { -14, 0, 0 } } },
	{ 0.04, {} },
	{ 0.09, { Waist = { 12, 4, 0 }, RightShoulder = { 104, 0, -4 }, RightElbow = { 34, 0, 0 }, LeftShoulder = { 88, 0, 36 }, LeftElbow = { 40, 0, 0 }, Root = { 0, 0, 0, 0, -0.2, 0.25 } }, true },
	{ 0.34, { Waist = { 2, 6, 0 }, RightShoulder = { 78, 0, -8 }, RightElbow = { 20, 0, 0 }, LeftShoulder = { 72, 0, 38 }, LeftElbow = { 30, 0, 0 } } },
} }
local POINT = { dur = 9, keys = { { 0, { Waist = { -4, 14, 0 }, Neck = { 2, -12, 0 }, RightShoulder = { 88, 0, 0 }, RightElbow = { 8, 0, 0 }, LeftShoulder = { 20, 0, -34 }, LeftElbow = { 60, 0, 0 }, Blade = { 26, 0, 0 } } } } }

local QUICK = { snap = 0.07, dur = 0.22 }
-- what one blow looks like. pose; arc: dir (1 right to left), tilt, wide (how far around), thin; fp: how it moves in first person; hand 2: the left one
M.Act = {
	sword = {
		{ pose = pair(CUT_L), arc = { dir = 1, tilt = 10 }, fp = 1 },
		{ pose = pair(CUT_R), arc = { dir = -1, tilt = 14 }, fp = -1 },
		{ pose = pair(RISE), arc = { dir = 1, tilt = -42 }, fp = "up" },
		{ pose = pair(CHOP, { hold = 0.06, snap = 0.14, dur = 0.56 }), arc = { dir = 1, tilt = 64, late = 0.07 }, fp = "down", big = true },
	},
	twins = {
		{ pose = pair(CUT_L, QUICK), arc = { dir = 1, tilt = 24, wide = 1.5 }, fp = 1 },
		{ pose = pair(flipped(CUT_L), QUICK), arc = { dir = -1, tilt = -24, wide = 1.5 }, fp = -1, hand = 2 },
		{ pose = pair(RISE, QUICK), arc = { dir = 1, tilt = -50, wide = 1.5 }, fp = "up" },
		{ pose = pair(flipped(RISE), QUICK), arc = { dir = -1, tilt = 50, wide = 1.5 }, fp = "up", hand = 2 },
		{ pose = pair(STAB, QUICK), stab = true, fp = "stab" },
		{ pose = pair(CROSS, { hold = 0.05, snap = 0.12, dur = 0.42 }), arc = { dir = 1, tilt = 52, wide = 1.7, late = 0.05 }, arc2 = { dir = -1, tilt = -52, wide = 1.7, late = 0.05 }, fp = "down", hand = 3, big = true },
	},
	katana = {
		{ pose = pair(TWO_L, { dur = 0.48 }), arc = { dir = 1, tilt = 4, wide = 1.35, thin = 0.5 }, fp = 1 },
		{ pose = pair(TWO_R, { dur = 0.48 }), arc = { dir = -1, tilt = 7, wide = 1.35, thin = 0.5 }, fp = -1 },
		{ pose = pair(CHOP, { hold = 0.05, snap = 0.12, dur = 0.7 }), arc = { dir = 1, tilt = 60, wide = 1.4, thin = 0.7, late = 0.05 }, line = true, fp = "down", big = true },
	},
	maul = { { pose = slam(1), fp = "slam", big = true }, { pose = slam(-1), fp = "slam", big = true }, { pose = CRASH, fp = "slam", big = true, huge = true } },
	stinger = {
		{ pose = pair(CUT_L, QUICK), arc = { dir = 1, tilt = 30, thin = 0.7 }, fp = 1 },
		{ pose = pair(CUT_R, QUICK), arc = { dir = -1, tilt = 26, thin = 0.7 }, fp = -1 },
		{ pose = pair(RISE, QUICK), arc = { dir = 1, tilt = -48, thin = 0.7 }, fp = "up" },
		{ pose = pair(CUT_R, QUICK), arc = { dir = -1, tilt = -30, thin = 0.7 }, fp = -1 },
		{ pose = pair(STAB, { hold = 0.04, snap = 0.1, dur = 0.5 }), stab = true, fp = "stab", big = true },
	},
	thornbow = { { pose = SHOOT, fp = "shoot" } },
	wand = { { pose = POINT, fp = "point" } },
}
M.Act.thornsteel = M.Act.sword

------------------------------------------------------------ standing around with it
local function cf(d) return C(d[4] or 0, d[5] or 0, d[6] or 0) * A(rad(d[1]), rad(d[2]), rad(d[3])) end
local function set(t) local o = {} for k, v in pairs(t) do o[k] = cf(v) end return o end
local HOLD = {
	sword = { RightShoulder = { 8, 0, 12 }, RightElbow = { 58, 0, 0 }, Blade = { 26, 0, 0 } },
	twins = { RightShoulder = { 6, 0, 14 }, RightElbow = { 62, 0, 0 }, LeftShoulder = { 6, 0, -14 }, LeftElbow = { 62, 0, 0 }, Blade = { 10, 0, 0 }, Blade2 = { 10, 0, 0 } },
	katana = { RightShoulder = { 16, 0, -4 }, RightElbow = { 62, 0, 0 }, LeftShoulder = { 26, 0, 24 }, LeftElbow = { 66, 0, 0 }, Blade = { 34, 0, 0 } },
	maul = { RightShoulder = { 30, 0, 10 }, RightElbow = { 108, 0, 0 }, Blade = { 78, 0, -8 } }, -- over the shoulder
	thornbow = { RightShoulder = { 14, 0, 0 }, RightElbow = { 74, 0, 0 }, LeftShoulder = { 26, 0, 26 }, LeftElbow = { 72, 0, 0 }, Blade = { 0, 0, 0 } },
	wand = { RightShoulder = { 12, 0, 12 }, RightElbow = { 76, 0, 0 }, Blade = { 66, 0, 0 } },
}
HOLD.thornsteel, HOLD.stinger = HOLD.sword, HOLD.sword
local RUN = { -- where the arm with the weapon stays while running. pump: how much it swings along
	sword = { RightShoulder = { -34, 0, 20 }, RightElbow = { 20, 0, 0 }, Blade = { -98, 0, 0 }, pump = 9 },
	twins = { RightShoulder = { -36, 0, 22 }, RightElbow = { 16, 0, 0 }, LeftShoulder = { -36, 0, -22 }, LeftElbow = { 16, 0, 0 }, Blade = { -66, 0, 0 }, Blade2 = { -66, 0, 0 }, pump = 8, two = true },
	katana = { RightShoulder = { -30, 0, 22 }, RightElbow = { 14, 0, 0 }, Blade = { -112, 0, 0 }, pump = 7 },
	maul = { RightShoulder = { 34, 0, 12 }, RightElbow = { 108, 0, 0 }, Blade = { 78, 0, -8 }, pump = 5 },
	thornbow = { RightShoulder = { 30, 0, -14 }, RightElbow = { 92, 0, 0 }, LeftShoulder = { 34, 0, 26 }, LeftElbow = { 84, 0, 0 }, Blade = { 0, 0, 30 }, pump = 7, two = true },
	wand = { RightShoulder = { -26, 0, 20 }, RightElbow = { 34, 0, 0 }, Blade = { -40, 0, 0 }, pump = 12 },
}
RUN.thornsteel, RUN.stinger = RUN.sword, RUN.sword
M.Hold, M.HoldKeys = {}, HOLD
for id, h in pairs(HOLD) do M.Hold[id] = set(h) end

------------------------------------------------------------ the sprint: a real run, leaning forward, knees high. a: where the legs are in the cycle (radians)
function M.run(a, id)
	local s, c = sin(a), cos(a)
	local w = id and RUN[id]
	local function leg(x) return 12 + 52 * sin(x), -(20 + 84 * max(0, cos(x)) ^ 1.3) end
	local rh, rk = leg(a)
	local lh, lk = leg(a + pi)
	local out = {
		Root = C(0, -0.12 + 0.24 * abs(c), 0) * A(rad(-9), rad(-5 * s), rad(2 * s)),
		Waist = A(rad(-13), rad(-11 * s), rad(-2 * s)),
		Neck = A(rad(17), rad(12 * s), 0),
		RightHip = A(rad(rh), 0, rad(3)), RightKnee = A(rad(rk), 0, 0), RightAnkle = A(rad(-10 + 16 * s), 0, 0),
		LeftHip = A(rad(lh), 0, rad(-3)), LeftKnee = A(rad(lk), 0, 0), LeftAnkle = A(rad(-10 - 16 * s), 0, 0),
		LeftShoulder = A(rad(6 + 58 * s), 0, rad(-7)), LeftElbow = A(rad(84 + 14 * s), 0, 0),
		RightShoulder = A(rad(6 - 58 * s), 0, rad(7)), RightElbow = A(rad(84 - 14 * s), 0, 0),
		Blade = CFrame.identity, Blade2 = CFrame.identity,
	}
	if w then
		local p = rad(w.pump * s)
		out.RightShoulder, out.RightElbow, out.Blade = A(-p, 0, 0) * cf(w.RightShoulder), cf(w.RightElbow), cf(w.Blade)
		if w.two then out.LeftShoulder, out.LeftElbow = A(p, 0, 0) * cf(w.LeftShoulder), cf(w.LeftElbow) end
		if w.Blade2 then out.Blade2 = cf(w.Blade2) end
	end
	return out
end

------------------------------------------------------------ the dash: a short, low lunge into any direction
local BACK = { RightShoulder = { -62, 0, 26 }, RightElbow = { 8, 0, 0 }, LeftShoulder = { -56, 0, -28 }, LeftElbow = { 14, 0, 0 }, Blade = { -62, 0, 0 }, Blade2 = { -62, 0, 0 } }
local function dash(k) return { dur = 0.2, fly = true, keys = { { 0, k }, { 0.13, {} }, { 0.2, { Waist = { -16, 0, 0 }, LeftKnee = { -60, 0, 0 }, RightKnee = { -50, 0, 0 } } } } } end
M.Dash = {
	F = dash(both({ Root = { -34, 0, 0, 0, -0.7, 0 }, Waist = { -16, 0, 0 }, Neck = { 40, 0, 0 }, LeftHip = { 96, 0, -4 }, LeftKnee = { -92, 0, 0 }, RightHip = { -26, 0, 6 }, RightKnee = { -14, 0, 0 } }, BACK)),
	B = dash({ Root = { 24, 0, 0, 0, -0.5, 0 }, Waist = { -26, 0, 0 }, Neck = { 6, 0, 0 }, LeftHip = { 46, 0, -10 }, LeftKnee = { -20, 0, 0 }, RightHip = { 62, 0, 10 }, RightKnee = { -74, 0, 0 }, RightShoulder = { 58, 0, 34 }, RightElbow = { 30, 0, 0 }, LeftShoulder = { 62, 0, -40 }, LeftElbow = { 24, 0, 0 }, Blade = { 10, 0, 0 }, Blade2 = { 10, 0, 0 } }),
	R = dash({ Root = { -10, 0, -30, 0, -0.65, 0 }, Waist = { -10, 14, 14 }, Neck = { 6, -10, 10 }, RightHip = { 30, 0, 44 }, RightKnee = { -66, 0, 0 }, LeftHip = { 4, 0, 4 }, LeftKnee = { -10, 0, 0 }, RightShoulder = { 40, 0, 30 }, RightElbow = { 60, 0, 0 }, LeftShoulder = { 30, 0, -78 }, LeftElbow = { 14, 0, 0 }, Blade = { 0, 0, 0 }, Blade2 = { -30, 0, 0 } }),
	L = dash({ Root = { -10, 0, 30, 0, -0.65, 0 }, Waist = { -10, -14, -14 }, Neck = { 6, 10, -10 }, LeftHip = { 30, 0, -44 }, LeftKnee = { -66, 0, 0 }, RightHip = { 4, 0, -4 }, RightKnee = { -10, 0, 0 }, LeftShoulder = { 40, 0, -30 }, LeftElbow = { 60, 0, 0 }, RightShoulder = { 30, 0, 78 }, RightElbow = { 14, 0, 0 }, Blade = { -30, 0, 0 }, Blade2 = { 0, 0, 0 } }),
}

------------------------------------------------------------ guarding: the weapon across the body. And the blow away when the parry was perfect
M.Guard = { dur = 60, keys = {
	{ 0, { Waist = { -4, 16, 0 }, Neck = { 4, -14, 0 }, RightShoulder = { 58, 0, -30 }, RightElbow = { 66, 0, 0 }, LeftShoulder = { 70, 0, 26 }, LeftElbow = { 74, 0, 0 }, Blade = { 50, 0, 52 }, Blade2 = { 50, 0, -52 }, Root = { 0, 0, 0, 0, -0.35, 0.1 }, LeftHip = { 34, 0, -10 }, LeftKnee = { -46, 0, 0 }, RightHip = { -14, 0, 14 }, RightKnee = { -34, 0, 0 } } },
} }
M.Parry = { dur = 0.46, keys = {
	{ 0, { Waist = { -8, 30, 0 }, RightShoulder = { 70, 0, -46 }, RightElbow = { 60, 0, 0 }, LeftShoulder = { 70, 0, 40 }, LeftElbow = { 70, 0, 0 }, Blade = { 20, -90, 0 }, Blade2 = { 20, 90, 0 } } },
	{ 0.09, { Waist = { 12, -34, 0 }, Neck = { -4, 26, 0 }, RightShoulder = { 118, 0, 74 }, RightElbow = { 6, 0, 0 }, LeftShoulder = { 60, 0, -74 }, LeftElbow = { 16, 0, 0 }, Blade = { -10, -90, 0 }, Blade2 = { -10, 90, 0 }, Root = { 0, 0, 0, 0, -0.1, -0.2 } }, true },
	{ 0.46, {} },
} }

------------------------------------------------------------ for the copy of yourself in the hall (BossStage.actor): the pose at one moment, in its own short names
local SHORT = { Root = "R", Waist = "W", Neck = "N", RightShoulder = "RS", RightElbow = "RE", LeftShoulder = "LS", LeftElbow = "LE", RightHip = "RH", RightKnee = "RK", LeftHip = "LH", LeftKnee = "LK", RightAnkle = "RA", LeftAnkle = "LA", Blade = "Blade", Blade2 = "Blade2" }
local STAND = { Root = { 0, 0, 0 }, Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 4, 0, 8 }, RightElbow = { 12, 0, 0 }, LeftShoulder = { 4, 0, -8 }, LeftElbow = { 12, 0, 0 }, RightHip = { -6, 0, 7 }, RightKnee = { -8, 0, 0 }, LeftHip = { 9, 0, -7 }, LeftKnee = { -12, 0, 0 }, RightAnkle = { 0, 0, 0 }, LeftAnkle = { 0, 0, 0 }, Blade = { 0, 0, 0 }, Blade2 = { 0, 0, 0 } }
function M.show(id, def, t, k) -- def: the blow that is running (or nil) at the time t, k: how much of it
	local out = {}
	local hold = HOLD[id]
	local a, b, u
	if def then
		local i = 1
		while def.keys[i + 1] and def.keys[i + 1][1] <= t do i += 1 end
		a, b = i, math.min(i + 1, #def.keys)
		local x, y = def.keys[a][1], def.keys[b][1]
		u = y > x and math.clamp((t - x) / (y - x), 0, 1) or 1
		u = def.keys[b][3] and u * u or u * u * (3 - 2 * u)
	end
	local function key(n, joint) -- what a key does not name stays as it was in the one before
		for i = n, 1, -1 do if def.keys[i][2][joint] then return def.keys[i][2][joint] end end
	end
	for joint, name in pairs(SHORT) do
		local base = hold[joint] or STAND[joint]
		local v = { base[1], base[2], base[3] }
		local p = def and (key(a, joint) or key(b, joint))
		if p then
			local q = key(b, joint)
			for i = 1, 3 do v[i] += (p[i] + (q[i] - p[i]) * u - v[i]) * k end
			if joint == "Root" then out.Y = -((p[5] or 0) + ((q[5] or 0) - (p[5] or 0)) * u) * k end
		end
		out[name] = Vector3.new(v[1], v[2], v[3])
	end
	return out
end
return M
