-- BossPoses: how both bosses move. Each act is a list of key poses { time, { joint = { x, y, z, rx, ry, rz } }, ease }.
-- Positions are in units of the boss's size, turns in degrees. Arms: rx up to the front, +rz to the right.
-- Used by MobAnimatorClient (the fight) and by BossCinema (the scene).
local rad, sin, abs = math.rad, math.sin, math.abs
local JOINT = { R = "RootJoint", N = "Neck", RS = "RightShoulder", LS = "LeftShoulder", RH = "RightHip", LH = "LeftHip", H = "HaloJoint", C = "CapeJoint" }
local ZERO = { 0, 0, 0, 0, 0, 0 }

local P = {}
local function mirror(keys)
	local swap, out = { RS = "LS", LS = "RS", RH = "LH", LH = "RH" }, {}
	for i, k in ipairs(keys) do
		local pose = {}
		for j, v in pairs(k[2]) do pose[swap[j] or j] = { -v[1], v[2], v[3], v[4], -v[5], -v[6] } end
		out[i] = { k[1], pose, k[3] }
	end
	return out
end
local function both(rx, ry, rz) return { 0, 0, 0, rx, ry, rz }, { 0, 0, 0, rx, -ry, -rz } end
local function pose(root, neck, rx, ry, rz, legs, extra)
	local r, l = both(rx, ry, rz)
	local q = { R = root, N = { 0, 0, 0, neck, 0, 0 }, RS = r, LS = l }
	if legs then q.RH, q.LH = { 0, 0, 0, legs[1], 0, 6 }, { 0, 0, 0, legs[2], 0, -6 } end
	for k, v in pairs(extra or {}) do q[k] = v end
	return q
end

------------------------------------------------------------ the Colossus: heavy, slow to start, sudden at the end
local Ice = {}
P.Ice = Ice
Ice.SwingR = {
	{ 0, {} },
	{ 0.36, { R = { 0, 0.02, 0.18, 9, -42, -7 }, RS = { 0, 0, 0, 128, -30, 48 }, LS = { 0, 0, 0, 30, 0, -26 }, N = { 0, 0, 0, 0, 34, 0 }, RH = { 0, 0, 0, -20, 0, 6 }, LH = { 0, 0, 0, 16, 0, -6 } }, "out" },
	{ 0.5, { R = { 0, 0.06, 0.24, 12, -48, -8 }, RS = { 0, 0, 0, 140, -36, 54 }, LS = { 0, 0, 0, 36, 0, -28 }, N = { 0, 0, 0, 0, 38, 0 }, RH = { 0, 0, 0, -22, 0, 6 }, LH = { 0, 0, 0, 18, 0, -6 } } },
	{ 0.6, { R = { 0, -0.18, -0.5, -20, 48, 9 }, RS = { 0, 0, 0, 58, 78, -30 }, LS = { 0, 0, 0, -36, 0, -30 }, N = { 0, 0, 0, 6, -28, 0 }, RH = { 0, 0, 0, 26, 0, 6 }, LH = { 0, 0, 0, -26, 0, -6 } }, "in" },
	{ 0.78, { R = { 0, -0.22, -0.55, -22, 56, 10 }, RS = { 0, 0, 0, 50, 90, -36 }, LS = { 0, 0, 0, -40, 0, -32 }, N = { 0, 0, 0, 6, -32, 0 }, RH = { 0, 0, 0, 28, 0, 6 }, LH = { 0, 0, 0, -28, 0, -6 } }, "out" },
	{ 1.1, {} },
}
Ice.SwingL = mirror(Ice.SwingR)
local up = pose({ 0, 0.22, 0.2, 18, 0, 0 }, 22, 168, 0, 14, { -10, 12 })
local down = pose({ 0, -0.42, -0.5, -36, 0, 0 }, 22, 34, 0, -8, { 44, -14 })
Ice.Slam = { { 0, {} }, { 0.46, up, "out" }, { 0.64, pose({ 0, 0.3, 0.24, 22, 0, 0 }, 26, 176, 0, 16, { -12, 14 }) }, { 0.72, down, "in" }, { 1.0, pose({ 0, -0.38, -0.46, -32, 0, 0 }, 14, 30, 0, -8, { 40, -14 }), "out" }, { 1.35, {} } }
Ice.Glacier = {
	{ 0, {} },
	{ 0.55, { R = { 0, -0.05, 0.2, 14, -34, -4 }, N = { 0, 0, 0, -6, 30, 0 }, RS = { 0, 0, 0, 172, 0, 20 }, LS = { 0, 0, 0, 62, 0, -14 }, RH = { 0, 0, 0, -30, 0, 8 }, LH = { 0, 0, 0, 24, 0, -8 } }, "out" },
	{ 0.8, { R = { 0, 0.02, 0.26, 18, -40, -5 }, N = { 0, 0, 0, -8, 34, 0 }, RS = { 0, 0, 0, 184, 0, 24 }, LS = { 0, 0, 0, 70, 0, -14 }, RH = { 0, 0, 0, -32, 0, 8 }, LH = { 0, 0, 0, 26, 0, -8 } } },
	{ 0.9, { R = { 0, -0.62, -0.4, -42, 26, 4 }, N = { 0, 0, 0, 34, -16, 0 }, RS = { 0, 0, 0, 58, 0, 0 }, LS = { 0, 0, 0, -36, 0, -34 }, RH = { 0, 0, 0, -20, 0, 8 }, LH = { 0, 0, 0, 82, 0, -8 } }, "in" },
	{ 1.4, { R = { 0, -0.6, -0.38, -40, 24, 4 }, N = { 0, 0, 0, 38, -16, 0 }, RS = { 0, 0, 0, 56, 0, 0 }, LS = { 0, 0, 0, -30, 0, -34 }, RH = { 0, 0, 0, -18, 0, 8 }, LH = { 0, 0, 0, 80, 0, -8 } } },
	{ 1.8, {} },
}
Ice.Hail = { { 0, {} }, { 0.3, pose({ 0, -0.2, 0, -14, 0, 0 }, -10, 40, 30, -10, { 16, 16 }), "out" }, { 0.7, pose({ 0, 0.18, 0.1, 20, 0, 0 }, 30, 158, 0, 42, { -8, 8 }), "back" }, { 1.25, pose({ 0, 0.14, 0.1, 18, 0, 0 }, 28, 150, 0, 46, { -8, 8 }) }, { 1.6, {} } }
Ice.Leap = {
	{ 0, {} },
	{ 0.42, pose({ 0, -0.62, 0, -32, 0, 0 }, 26, -48, 0, 22, { 74, 74 }), "out" },
	{ 0.55, pose({ 0, -0.7, 0, -34, 0, 0 }, 28, -54, 0, 24, { 80, 80 }) },
	{ 0.75, pose({ 0, 0.1, 0, -8, 0, 0 }, 12, 160, 0, 20, { -26, -10 }), "out" },
	{ 1.2, pose({ 0, 0.1, 0, 14, 0, 0 }, -14, 178, 0, 18, { 44, 60 }) },
	{ 1.5, pose({ 0, -0.66, -0.2, -44, 0, 0 }, 34, 46, 0, 10, { 88, 40 }), "in" },
	{ 1.8, pose({ 0, -0.6, -0.2, -40, 0, 0 }, 30, 42, 0, 12, { 82, 38 }) },
	{ 2.2, {} },
}
Ice.Roar = { { 0, {} }, { 0.35, pose({ 0, -0.35, 0, -26, 0, 0 }, -16, 30, 40, 0, { 30, 30 }), "out" }, { 0.6, pose({ 0, 0.12, 0, 20, 0, 0 }, 34, 42, 0, 82, { -4, 14 }), "back" }, { 1.35, pose({ 0, 0.1, 0, 17, 0, 0 }, 30, 36, 0, 86, { -4, 14 }) }, { 1.7, {} }, shake = { 0.6, 1.35, 3 } }
Ice.AbsoluteZero = {
	{ 0, pose({ 0, -0.5, 0, -30, 0, 0 }, 10, 36, 0, 8, { 60, 30 }) },
	{ 0.7, pose({ 0, -0.3, 0, -24, 0, 0 }, -22, 72, 62, 0, { 40, 40 }), "smooth" },
	{ 1.5, pose({ 0, -0.24, 0, -20, 0, 0 }, -24, 78, 66, 0, { 36, 36 }) },
	{ 2.0, pose({ 0, 1.1, 0, 20, 0, 0 }, 36, 132, 0, 64, { -14, 10 }), "back" },
	{ 6.0, pose({ 0, 1.4, 0, 15, 0, 0 }, 26, 142, 0, 50, { -10, 14 }) },
	{ 6.42, pose({ 0, 1.5, 0, -26, 0, 0 }, -26, 86, 70, 0, { 56, 56 }), "smooth" },
	{ 6.6, pose({ 0, 0.5, 0, 24, 0, 0 }, 38, 50, 0, 96, { -18, 12 }), "in" },
	{ 7.4, pose({ 0, -0.1, 0, 6, 0, 0 }, 10, 26, 0, 40, { 0, 0 }), "smooth" },
	shake = { 1.9, 6.5, 1.6 }, hold = true,
}
Ice.Tired = { { 0, {} }, { 0.5, pose({ 0, -0.6, -0.1, -34, 0, 0 }, -24, 32, 0, 6, { 84, 10 }), "out" }, { 90, pose({ 0, -0.6, -0.1, -34, 0, 0 }, -24, 32, 0, 6, { 84, 10 }) }, breathe = 5, tail = 0.5 }

-- only in the films: hit and swaying, and held up in the air until he is ice
Ice.Hurt = { { 0, pose({ 0, -0.3, 0.1, -16, 0, 6 }, -18, 40, 0, 10, { 40, 14 }) }, { 1.3, pose({ 0, -0.42, 0, -24, 8, -5 }, -26, 26, 0, 16, { 52, 6 }), "smooth" }, { 2.6, pose({ 0, -0.3, 0.1, -16, 0, 6 }, -18, 40, 0, 10, { 40, 14 }), "smooth" }, hold = true }
Ice.Caught = {
	{ 0, pose({ 0, -0.3, 0, -24, 0, 0 }, -16, 70, 60, 0, { 40, 30 }) },
	{ 0.5, { R = { 0, -0.05, 0, 6, -30, 8 }, N = { 0, 0, 0, 10, 24, 0 }, RS = { 0, 0, 0, 150, 0, 30 }, LS = { 0, 0, 0, 40, 0, -50 }, RH = { 0, 0, 0, -10, 0, 8 }, LH = { 0, 0, 0, 30, 0, -8 } }, "out" },
	{ 1.0, { R = { 0, 0, 0, 10, 32, -8 }, N = { 0, 0, 0, 14, -26, 0 }, RS = { 0, 0, 0, 46, 0, 54 }, LS = { 0, 0, 0, 156, 0, -28 }, RH = { 0, 0, 0, 24, 0, 8 }, LH = { 0, 0, 0, -14, 0, -8 } }, "smooth" },
	{ 1.9, pose({ 0, 0, 0, 20, 0, 0 }, 34, 62, 0, 84, { -16, -4 }), "back" },
	{ 3.4, pose({ 0, 0, 0, 24, 0, 0 }, 38, 54, 0, 90, { -20, -8 }), "smooth" },
	shake = { 0, 2.2, 3 }, hold = true,
}

------------------------------------------------------------ Malakor: floats, flowing, cape and halo follow
local Void = {}
P.Void = Void
Void.SwingR = {
	{ 0, {} },
	{ 0.32, { R = { 0, 0.14, 0.22, 12, -46, -12 }, RS = { 0, 0, 0, 120, -40, 66 }, LS = { 0, 0, 0, 40, 20, -10 }, N = { 0, 0, 0, 0, 38, 0 }, C = { 0, 0, 0, 6, 14, 0 } }, "out" },
	{ 0.44, { R = { 0, 0.18, 0.26, 14, -54, -14 }, RS = { 0, 0, 0, 128, -46, 72 }, LS = { 0, 0, 0, 44, 20, -10 }, N = { 0, 0, 0, 0, 42, 0 }, C = { 0, 0, 0, 6, 18, 0 } } },
	{ 0.54, { R = { 0, -0.1, -0.5, -20, 52, 12 }, RS = { 0, 0, 0, 72, 84, -20 }, LS = { 0, 0, 0, -30, 0, -46 }, N = { 0, 0, 0, 8, -34, 0 }, C = { 0, 0, 0, -26, -24, 0 } }, "in" },
	{ 0.74, { R = { 0, -0.12, -0.52, -20, 62, 12 }, RS = { 0, 0, 0, 64, 96, -24 }, LS = { 0, 0, 0, -32, 0, -50 }, N = { 0, 0, 0, 8, -38, 0 }, C = { 0, 0, 0, -18, -18, 0 } }, "out" },
	{ 1.0, {} },
}
Void.SwingL = mirror(Void.SwingR)
Void.Slam = { { 0, {} }, { 0.44, pose({ 0, 0.7, 0.2, 20, 0, 0 }, 20, 170, 0, 18, nil, { C = { 0, 0, 0, 10, 0, 0 } }), "out" }, { 0.6, pose({ 0, 0.78, 0.22, 24, 0, 0 }, 24, 178, 0, 20, nil, { C = { 0, 0, 0, 14, 0, 0 } }) }, { 0.68, pose({ 0, -0.5, -0.4, -38, 0, 0 }, 26, 38, 0, 4, nil, { C = { 0, 0, 0, -44, 0, 0 } }), "in" }, { 0.96, pose({ 0, -0.44, -0.4, -34, 0, 0 }, 20, 34, 0, 6, nil, { C = { 0, 0, 0, -12, 0, 0 } }), "out" }, { 1.3, {} } }
local cutR = { R = { 0, 0.1, -0.3, -12, 58, 14 }, RS = { 0, 0, 0, 84, 92, 0 }, LS = { 0, 0, 0, 104, -20, -58 }, N = { 0, 0, 0, 4, -44, 0 }, C = { 0, 0, 0, -20, -20, 0 } }
Void.Wave = {
	{ 0, {} },
	{ 0.42, { R = { 0, 0.2, 0.2, 12, -58, -14 }, RS = { 0, 0, 0, 104, -34, 74 }, LS = { 0, 0, 0, 60, 30, 0 }, N = { 0, 0, 0, 0, 48, 0 }, C = { 0, 0, 0, 6, 20, 0 } }, "out" },
	{ 0.56, cutR, "in" },
	{ 0.86, { R = { 0, 0.12, -0.2, -8, 62, 14 }, RS = { 0, 0, 0, 78, 98, 0 }, LS = { 0, 0, 0, 112, -24, -70 }, N = { 0, 0, 0, 4, -48, 0 }, C = { 0, 0, 0, 0, -10, 0 } }, "out" },
	{ 1.0, mirror({ { 0, cutR } })[1][2], "in" },
	{ 1.3, mirror({ { 0, cutR } })[1][2] },
	{ 1.75, {} },
}
local call = function(rx, y) return { R = { 0, 0.3 + y, 0, 6, -16, 0 }, RS = { 0, 0, 0, rx, 0, 12 }, LS = { 0, 0, 0, 24, 0, -40 }, N = { 0, 0, 0, 6, 14, 0 }, C = { 0, 0, 0, -12, 0, 0 } } end
Void.Rifts = { { 0, {} }, { 0.3, call(70, 0), "out" }, { 0.45, call(140, 0.12), "back" } }
for i = 1, 6 do -- the hand pulls every claw out of the ground
	local t = 0.45 + (i - 1) * 0.33
	table.insert(Void.Rifts, { t + 0.2, call(86, 0), "smooth" })
	table.insert(Void.Rifts, { t + 0.33, call(146, 0.12), "back" })
end
table.insert(Void.Rifts, { 2.75, {} })
Void.Stars = { { 0, {} }, { 0.4, pose({ 0, 0.1, 0, -14, 0, 0 }, -12, 40, 50, 0, nil), "out" }, { 0.85, pose({ 0, 0.75, 0.1, 14, 0, 0 }, 16, 96, 0, 84, nil, { C = { 0, 0, 0, -16, 0, 0 } }), "back" }, { 1.0, pose({ 0, 0.8, 0.15, 16, 0, 0 }, 18, 104, 0, 88, nil, { C = { 0, 0, 0, -20, 0, 0 } }) }, { 1.12, pose({ 0, 0.6, -0.2, -12, 0, 0 }, 12, 96, 10, 14, nil, { C = { 0, 0, 0, -36, 0, 0 } }), "in" }, { 2.25, pose({ 0, 0.62, -0.2, -10, 0, 0 }, 10, 90, 10, 18, nil, { C = { 0, 0, 0, -30, 0, 0 } }) }, { 2.6, {} }, spin = 9, shake = { 1.1, 2.3, 2 } }
Void.BlinkOut = { { 0, {} }, { 0.22, pose({ 0, 0.3, 0, -10, 40, 0 }, -26, 62, 70, 0, nil, { C = { 0, 0, 0, 16, 0, 0 } }), "out" }, { 0.5, pose({ 0, 0.5, 0, -10, 400, 0 }, -30, 66, 76, 0, nil, { C = { 0, 0, 0, 20, 0, 0 } }), "in" }, spin = 12 }
Void.BlinkSlam = { { 0, pose({ 0, 0.75, 0.2, 22, 0, 0 }, 22, 172, 0, 20, nil, { C = { 0, 0, 0, 14, 0, 0 } }) }, { 0.52, pose({ 0, 0.85, 0.24, 26, 0, 0 }, 26, 180, 0, 22, nil, { C = { 0, 0, 0, 18, 0, 0 } }) }, { 0.62, pose({ 0, -0.55, -0.4, -40, 0, 0 }, 30, 40, 0, 2, nil, { C = { 0, 0, 0, -46, 0, 0 } }), "in" }, { 0.95, pose({ 0, -0.48, -0.4, -36, 0, 0 }, 24, 36, 0, 4, nil, { C = { 0, 0, 0, -10, 0, 0 } }), "out" }, { 1.25, {} } }
Void.Roar = { { 0, {} }, { 0.4, pose({ 0, -0.1, 0, -18, 0, 0 }, -20, 46, 50, 0, nil), "out" }, { 0.75, pose({ 0, 0.55, 0, 16, 0, 0 }, 30, 66, 0, 92, nil, { C = { 0, 0, 0, -22, 0, 0 } }), "back" }, { 1.35, pose({ 0, 0.6, 0, 14, 0, 0 }, 28, 60, 0, 96, nil, { C = { 0, 0, 0, -26, 0, 0 } }) }, { 1.7, {} }, spin = 6, shake = { 0.75, 1.35, 2 } }
Void.EventHorizon = {
	{ 0, {} },
	{ 0.8, pose({ 0, -0.2, 0, -26, 0, 0 }, -26, 58, 66, 0, nil, { C = { 0, 0, 0, 10, 0, 0 } }), "smooth" },
	{ 1.2, pose({ 0, -0.24, 0, -28, 0, 0 }, -28, 62, 70, 0, nil, { C = { 0, 0, 0, 12, 0, 0 } }) },
	{ 2.0, pose({ 0, 0.5, 0, 16, 0, 0 }, 34, 150, 0, 58, nil, { C = { 0, 0, 0, -30, 0, 0 } }), "back" },
	{ 6.9, pose({ 0, 0.8, 0, 12, 0, 0 }, 30, 158, 0, 44, nil, { C = { 0, 0, 0, -34, 0, 0 } }) },
	{ 7.35, pose({ 0, 0.8, 0, -18, 0, 0 }, 6, 92, 64, 0, nil, { C = { 0, 0, 0, 10, 0, 0 } }), "smooth" },
	{ 7.6, pose({ 0, 0.2, 0, -24, 0, 0 }, 20, 30, 0, 74, nil, { C = { 0, 0, 0, -60, 0, 0 } }), "in" },
	{ 8.4, pose({ 0, 0.1, 0, -6, 0, 0 }, 0, 20, 0, 34, nil), "smooth" },
	spin = 7, shake = { 1.9, 7.4, 1.4 }, hold = true,
}
Void.Tired = { { 0, {} }, { 0.5, pose({ 0, -0.42, -0.1, -30, 0, 0 }, -28, 14, 0, 10, nil, { C = { 0, 0, 0, 8, 0, 0 }, H = { 0, -0.8, 0.2, 40, 0, 0 } }), "out" }, { 90, pose({ 0, -0.42, -0.1, -30, 0, 0 }, -28, 14, 0, 10, nil, { C = { 0, 0, 0, 8, 0, 0 }, H = { 0, -0.8, 0.2, 40, 0, 0 } }) }, breathe = 4, tail = 0.5 }

Void.Hurt = { { 0, pose({ 0, -0.2, 0.1, -14, 0, 7 }, -20, 40, 10, 6, nil, { C = { 0, 0, 0, 6, 0, 0 }, H = { 0, -0.3, 0, 12, 0, 0 } }) }, { 1.3, pose({ 0, -0.34, 0, -24, 9, -6 }, -30, 22, 0, 14, nil, { C = { 0, 0, 0, 12, 0, 0 }, H = { 0, -0.6, 0.1, 26, 0, 0 } }), "smooth" }, { 2.6, pose({ 0, -0.2, 0.1, -14, 0, 7 }, -20, 40, 10, 6, nil, { C = { 0, 0, 0, 6, 0, 0 }, H = { 0, -0.3, 0, 12, 0, 0 } }), "smooth" }, hold = true }
Void.Caught = {
	{ 0, pose({ 0, 0, 0.3, 30, 0, 0 }, 40, 30, 0, 100, nil, { C = { 0, 0, 0, -60, 0, 0 } }) },
	{ 0.6, { R = { 0, 0, 0, -10, 40, 14 }, N = { 0, 0, 0, 24, -30, 0 }, RS = { 0, 0, 0, 150, 0, 40 }, LS = { 0, 0, 0, 60, 0, -80 }, C = { 0, 0, 0, -40, 20, 0 } }, "smooth" },
	{ 1.4, { R = { 0, 0, 0, 14, -30, -16 }, N = { 0, 0, 0, 30, 30, 0 }, RS = { 0, 0, 0, 40, 0, 96 }, LS = { 0, 0, 0, 160, 0, -40 }, C = { 0, 0, 0, -58, -24, 0 } }, "smooth" },
	{ 2.4, { R = { 0, 0, 0, -16, 26, 10 }, N = { 0, 0, 0, 10, -34, 0 }, RS = { 0, 0, 0, 158, 0, 30 }, LS = { 0, 0, 0, 100, 0, -90 }, C = { 0, 0, 0, -36, 24, 0 } }, "smooth" },
	{ 3.6, pose({ 0, 0, 0, 22, 0, 0 }, 40, 130, 0, 70, nil, { C = { 0, 0, 0, -64, 0, 0 } }), "smooth" },
	{ 5.4, pose({ 0, 0, 0, 30, 0, 0 }, 44, 168, 0, 30, nil, { C = { 0, 0, 0, -70, 0, 0 } }), "smooth" },
	spin = 14, shake = { 0, 5.4, 2 }, hold = true,
}

------------------------------------------------------------ putting them together
local EASE = {
	out = function(k) return 1 - (1 - k) ^ 3 end,
	["in"] = function(k) return k ^ 2.2 end,
	smooth = function(k) return k * k * (3 - 2 * k) end,
	back = function(k) return 1 + 2.7 * (k - 1) ^ 3 + 1.7 * (k - 1) ^ 2 end,
}
local function cf(v, s) return CFrame.new(v[1] * s, v[2] * s, v[3] * s) * CFrame.Angles(rad(v[4]), rad(v[5]), rad(v[6])) end

local M = {}
function M.base(kind, t, speed, s) -- standing and moving
	local walk = math.clamp(speed / 9, 0, 1)
	local p = {}
	if kind == "Void" then
		local bob, sway = sin(t * 1.7), sin(t * 1.1)
		p.RootJoint = cf({ sway * 0.05, 1.0 + bob * 0.1, 0, -20 * walk + bob * 1.5, sway * 4, sway * 3 }, s)
		p.Neck = cf({ 0, 0, 0, 14 * walk - bob * 2, sway * 7 * (1 - walk), 0 }, s)
		p.RightShoulder = cf({ 0, 0, 0, 14 - 52 * walk + bob * 5, 0, 14 + bob * 4 }, s)
		p.LeftShoulder = cf({ 0, 0, 0, 14 - 52 * walk + sin(t * 1.7 + 0.8) * 5, 0, -14 - bob * 4 }, s)
		p.CapeJoint = cf({ 0, 0, 0, -6 - 26 * walk + sin(t * 3.1) * (3 + 5 * walk), sin(t * 2.2) * 4, 0 }, s)
	else
		local w = t * 4.6
		local st, breath = sin(w), sin(t * 1.9)
		local step = abs(sin(w)) ^ 0.7
		p.RootJoint = cf({ st * 0.07 * walk, (step * 0.16 - 0.1) * walk + breath * 0.03, 0, -11 * walk + breath * 2 * (1 - walk), st * 11 * walk, -st * 5 * walk }, s)
		p.Neck = cf({ 0, 0, 0, 9 * walk - breath * 2, -st * 9 * walk + sin(t * 0.8) * 9 * (1 - walk), 0 }, s)
		p.RightShoulder = cf({ 0, 0, 0, -st * 34 * walk + 12, 0, 9 + breath * 3 }, s)
		p.LeftShoulder = cf({ 0, 0, 0, st * 34 * walk + 12, 0, -9 - breath * 3 }, s)
		p.RightHip = cf({ 0, 0, 0, st * 36 * walk, 0, 0 }, s)
		p.LeftHip = cf({ 0, 0, 0, -st * 36 * walk, 0, 0 }, s)
	end
	return p
end

function M.act(kind, name, at, s) -- pose and how much of it counts, nil when it is over
	local keys = P[kind][name]
	if not keys then return end
	local i = 1
	while keys[i + 1] and at >= keys[i + 1][1] do i += 1 end
	local a, b = keys[i], keys[i + 1]
	if not b and not keys.hold and at > a[1] then return end
	local k = b and (at - a[1]) / (b[1] - a[1]) or 0
	k = b and b[3] and EASE[b[3]](k) or k
	local out = {}
	local first, last = next(a[2]) == nil, b and next(b[2]) == nil
	for short, joint in pairs(JOINT) do
		local v, w = a[2][short], b and b[2][short] or (not b and a[2][short]) or nil
		if first then v = w end
		if last then w = v end
		if v or w then
			v, w = v or ZERO, w or ZERO
			local q = {}
			for n = 1, 6 do q[n] = v[n] + (w[n] - v[n]) * k end
			if short == "R" and keys.breathe then q[2] += sin(at * 4.5) * 0.03 q[4] += sin(at * 4.5) * keys.breathe end
			if keys.shake and at > keys.shake[1] and at < keys.shake[2] and short ~= "H" then q[4] += sin(at * 61 + #joint) * keys.shake[3] q[6] += sin(at * 53 + #joint) * keys.shake[3] * 0.7 end
			out[joint] = cf(q, s)
		end
	end
	return out, first and k or last and 1 - k or 1, keys.spin or 0
end

function M.pose(kind, t, speed, name, at, left, s) -- everything: standing, act on top, halo
	local p = M.base(kind, t, speed, s)
	local spin = 0
	if name and name ~= "" and at then
		local q, weight, fast = M.act(kind, name, at, s)
		if q then
			local keys = P[kind][name]
			if keys.tail then weight = math.min(weight, math.clamp((left or 9) / keys.tail, 0, 1)) end
			spin = fast * weight
			for joint, c in pairs(q) do
				if joint == "RootJoint" and kind == "Void" then c += Vector3.yAxis * s * 1.0 end -- it always floats
				p[joint] = (p[joint] or CFrame.identity):Lerp(c, weight)
			end
		end
	end
	return p, spin
end
return M
