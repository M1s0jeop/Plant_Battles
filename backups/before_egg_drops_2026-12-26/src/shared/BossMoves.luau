-- BossMoves: every number of the two boss fights. The server (BossBrain) and the effects (BossClient) read the same ones,
-- so what you see on the ground is exactly what hits you. Times are seconds from the start of the move.
local V3 = Vector3.new
return {
	Ice = {
		title = "FROSTBITE COLOSSUS", centre = V3(234, 26, -222), arena = 30, reach = 11, damage = 22, speed = 11.5, swingEvery = 1.35,
		ult = "AbsoluteZero", specials = { "Glacier", "Hail", "Leap" },
		SwingR = { wind = 0.52, len = 1.1 }, SwingL = { wind = 0.52, len = 1.1 }, Slam = { wind = 0.7, len = 1.35, radius = 9, damage = 28 },
		Glacier = { wind = 0.9, len = 1.8, gap = 0.055, step = 3.6, count = 11, width = 4.6, damage = 26, min = 9, max = 46 },
		Hail = { wind = 0.7, len = 1.6, count = 10, gap = 0.18, fall = 0.95, radius = 6.2, damage = 22, min = 0, max = 50 },
		Leap = { wind = 0.55, air = 0.95, len = 2.2, radius = 11.5, damage = 30, min = 12, max = 48 },
		AbsoluteZero = { name = "ABSOLUTE ZERO", hint = "Hide behind the ice!", lock = 3.2, blast = 6.6, len = 7.4, radius = 34, damage = 85, pillars = 5, ring = 17, rise = 1.5, tired = 3.6 },
	},
	Void = {
		title = "ARCH-WARLOCK MALAKOR", centre = V3(0, 36, -265), arena = 31, reach = 11, damage = 24, speed = 12.5, swingEvery = 1.3,
		ult = "EventHorizon", specials = { "Rifts", "Stars", "Blink", "Wave" },
		SwingR = { wind = 0.48, len = 1.0 }, SwingL = { wind = 0.48, len = 1.0 }, Slam = { wind = 0.66, len = 1.3, radius = 9.5, damage = 30 },
		Wave = { wind = 0.55, len = 1.75, second = 0.45, speed = 66, range = 42, width = 5.5, damage = 20, min = 10, max = 44 },
		Rifts = { wind = 0.4, len = 2.7, count = 6, gap = 0.33, fuse = 0.95, radius = 6.4, damage = 22, min = 0, max = 50 },
		Stars = { wind = 1.0, len = 2.6, count = 8, gap = 0.17, speed = 43, turn = 1.9, life = 2.6, damage = 10, min = 9, max = 52 },
		Blink = { out = 0.5, gone = 0.35, slam = 0.6, len = 2.1, radius = 10.5, damage = 28, min = 8, max = 52 },
		EventHorizon = { name = "EVENT HORIZON", hint = "Run! It is pulling you in!", lock = 3.2, blast = 7.6, len = 8.4, radius = 25, damage = 90, pull = 10.5, core = 8, height = 27, tired = 3.6 },
	},
}
