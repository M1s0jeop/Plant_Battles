--!native
-- BossFilms: the three long scenes, each one single take without a cut (BossCinema opens the stage and closes it again).
--   voidKill  Malakor kills you: he lifts the light out of you, the stars gather around it, and the black hole it becomes drinks you
--   voidSlay  you kill Malakor: you call back every star he drank, crush them in your fist and throw them at him
--   iceSlay   you kill the Colossus: your seed grows into a giant lotus of ice that closes around him
-- A film gets s (the two actors, the sky, the colour and name of your last ability: see BossCinema) and returns its length, step(t, dt) and its stage.
local RS = game:GetService("ReplicatedStorage")
local FX = require(RS:WaitForChild("BossFX"))
local Stage = require(RS:WaitForChild("BossStage"))
local V3, rgb, A, C = Vector3.new, Color3.fromRGB, CFrame.Angles, CFrame.new
local cos, sin, pi, rand, max, min, rad, sqrt = math.cos, math.sin, math.pi, math.random, math.max, math.min, math.rad, math.sqrt
local WHITE, BLACK = rgb(255, 255, 255), rgb(0, 0, 0)
local span, glide, track, flow = Stage.span, Stage.glide, Stage.track, Stage.flow
local Hero = Stage.Hero

local Films = {}

-- things that happen once, at their time
local function cues(list)
	local i = 1
	table.sort(list, function(a, b) return a[1] < b[1] end)
	return function(t) while list[i] and t >= list[i][1] do i += 1 list[i - 1][2]() end end
end
local function camera(S, keys)
	local at = flow(keys)
	return function(t)
		local p, l, fov, roll = at(t)
		local breath = V3(math.noise(t * 0.5, 1), math.noise(t * 0.5, 5), 0) * 0.22 -- held by a hand, not by a machine
		local size = workspace.CurrentCamera.ViewportSize
		local wide = math.clamp(1.6 / (Films.aspect or size.X / max(1, size.Y)), 1, 1.7) -- on a narrow screen it steps back (Films.aspect: only for tests)
		S.cf = CFrame.lookAt(S.O + p + (p - l) * (wide - 1) * 0.35 + breath, S.O + l + breath * 0.6) * A(0, 0, rad(roll))
		S.eye, S.fov = S.cf.Position, min(88, fov * (1 + (wide - 1) * 0.35))
	end
end
local function curve3(a, b, c, k) return a:Lerp(b, k):Lerp(b:Lerp(c, k), k) end
local function loose(t, much, seed) -- a body without strength, moving a little by itself
	return function(j)
		local n = #j * 7 + j:byte(1) + (seed or 0)
		return V3(math.noise(t * 0.7, n, 0.5), math.noise(t * 0.6, n, 7.5) * 0.5, math.noise(t * 0.65, n, 14.5) * 0.7) * much
	end
end
local function debris(S, n, from, to, t0, t1, color, glow) -- pieces of the floor that are torn out and fly into the hole
	local list = {}
	for i = 1, S.count(n) do
		local a, r = rand() * 2 * pi, 6 + sqrt(rand()) * 62
		local at = from + V3(cos(a) * r, 0, sin(a) * r)
		local s = 1.6 + rand() * 3.2
		list[i] = { p = FX.mesh("plate", C(0, -4000, 0), s, color), g = FX.mesh("plateGlow", C(0, -4000, 0), s, glow, true), at = at, s = s, go = t0 + (t1 - t0) * (0.75 * rand() + 0.25 * r / 68), turn = V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 5, y = rand() * 6, th = rand() }
	end
	return function(t, target, live)
		for _, d in ipairs(list) do
			local q = (t - d.go) / 2.3
			if q >= 0 and q < 1 and live and (d.p.Position.Y < -2000 or (d.p.Position - S.eye).Magnitude > 20) then
				local e = q ^ 2.2
				local up = V3(0, 9 * (1 - (1 - min(1, q * 2)) ^ 2) + d.y * q, 0)
				local goal = target
				local p = (d.at + up):Lerp(goal, e)
				local side = (goal - d.at):Cross(V3(0, 1, 0)).Unit
				p += side * sin(q * pi) * 14 + V3(0, sin(q * pi) * 10, 0)
				local cf = C(p) * A(d.turn.X * q * 2.4, d.turn.Y * q * 2.4 + d.th * 6, d.turn.Z * q * 2.4)
				local s = d.s * min(1, q * 12) * (1 - 0.75 * e)
				FX.place(d.p, cf, s) FX.place(d.g, cf, s)
			else
				d.p.CFrame, d.g.CFrame = C(0, -4000, 0), C(0, -4000, 0)
			end
		end
	end
end
local function finale(S, s, len, colors, line, fov) -- the picture cracks and falls, behind it is the game
	local done = false
	return function(t)
		if done or t < len - 0.5 then return end
		done = true
		local scope = FX.scope
		FX.track, FX.scope = nil, nil -- the glass outlives the scene
		Stage.glass({ fov = fov, grow = 0.5, line = line, seed = 5,
			color = function(far, r) return colors[1]:Lerp(colors[2], math.clamp(far + (r - 0.5) * 0.5, 0, 1)):Lerp(colors[3], r * r * 0.6) end,
			camera = function() return s.alive() and S.cf or workspace.CurrentCamera.CFrame end,
			swap = s.finish })
		FX.scope = scope
	end
end

------------------------------------------------------------ Malakor kills you
function Films.voidKill(s)
	local O, me, foe = s.O, s.me, s.foe
	local S = Stage.new(O, "Void", s.low)
	local HOLE = O + V3(0, 42, -122)
	local BLUE, SKY, VIO, PINK = rgb(52, 74, 255), rgb(120, 190, 255), rgb(142, 52, 255), rgb(255, 78, 226)
	local view = camera(S, {
		{ 0.0, V3(-4.6, 2.3, 8.2), V3(2.4, 5.2, -16), 48, -4 },
		{ 1.7, V3(-6.4, 2.9, 11.5), V3(3.0, 9.5, -26), 54, -2 },
		{ 3.3, V3(-11, 5.5, 20), V3(1, 24, -70), 62, 1 },
		{ 5.1, V3(-13, 9, 28), V3(0, 33, -100), 64, 3 },
		{ 7.0, V3(-2, 10, 29), V3(0, 37, -112), 61, 0 },
		{ 8.8, V3(13, 14, 16), V3(0, 40, -118), 55, -5 },
		{ 10.1, V3(17, 17, 4), V3(0, 41, -121), 48, -7 },
		{ 10.75, V3(17.5, 17.4, 2), V3(0, 41, -121), 45, -7.5 },
		{ 11.5, V3(5, 21, 58), V3(0, 41, -118), 70, 3 },
		{ 13.6, V3(-6, 22, 78), V3(0, 41, -118), 70, 5 },
	})
	local line = Stage.horizon(O, { rgb(120, 84, 255), rgb(186, 120, 255) }, 780, 70)
	local neb = Stage.nebula(O, { { 190, 120, -420, 420, rgb(36, 84, 255), 0.25 }, { -260, 90, -430, 460, rgb(58, 40, 220), 0.45 }, { 40, 260, -400, 420, rgb(90, 40, 220), 0.5 }, { -120, 20, -470, 380, rgb(20, 96, 220), 0.5 } })
	Stage.stars(O, S.count(330), 640, { WHITE, rgb(196, 206, 255) }, 3.2)
	local hole = Stage.hole(S, { mirror = true, haze = 2.4, speed = 1.0, color = function(u, m)
		local hot = WHITE:Lerp(rgb(226, 232, 255), min(1, u * 4))
		local cold = u < 0.16 and hot:Lerp(SKY, u / 0.16) or SKY:Lerp(BLUE, min(1, (u - 0.16) / 0.4))
		local warm = u < 0.12 and hot:Lerp(rgb(214, 190, 255), u / 0.12) or u < 0.42 and rgb(214, 190, 255):Lerp(PINK, (u - 0.12) / 0.3) or PINK:Lerp(VIO, min(1, (u - 0.42) / 0.4))
		return cold:Lerp(warm, m)
	end })
	-- every star has its place in the disc and its own way there
	local N = S.count(360)
	local seat = {}
	for i = 1, N do
		local q = (i - 0.5) / N
		local far, a = 120 + rand() * 260, rand() * 2 * pi
		seat[i] = { r = 0.10 + 0.9 * q ^ 0.8, a = a, far = far, y = (rand() - 0.5) * far * 0.9, lag = rand() * 0.55, wob = (rand() - 0.5) * 0.07 }
	end
	local swarm = Stage.swarm(N, function(i, r) return r < 0.5 and WHITE or r < 0.75 and rgb(170, 196, 255) or r < 0.9 and rgb(150, 120, 255) or rgb(255, 150, 240) end, 0.3, 6)
	if not s.low then swarm.echo(O, 110) end
	local crackBig = FX.mesh("floorCracks", C(O + V3(0, 0.04, -26)), V3(7.5, 1, 7.5), rgb(150, 96, 255), true, 1)
	local plates = debris(S, 54, O + V3(0, 0, -62), HOLE, 6.0, 8.4, rgb(150, 140, 190), rgb(150, 90, 255))
	local spark, sparkGlow = FX.disc("flare", C(O), 1, WHITE, { glow = 7, fade = 1, z = 1 }), FX.disc("glow", C(O), 1, SKY, { glow = 4, fade = 1 })
	local thread = FX.beam(O, O, "strand", { WHITE, SKY }, 0.5, 2.4, { glow = 5, speed = -2.2, fade = 1 })
	local cloud = Stage.cloud(S, HOLE, 50, 98, { rgb(255, 236, 255), rgb(255, 96, 236), rgb(126, 40, 236), rgb(40, 18, 120) }, 7)
	local bang = Stage.bang(S, HOLE, 40, VIO, rgb(236, 214, 255))

	local R = track({ { 5.3, 0 }, { 7.9, 17.5, "back" }, { 9.1, 18.5 }, { 10.05, 0.0, "in" } })
	local wide = track({ { 2.0, 40 }, { 4.6, 66 }, { 6.4, 104 }, { 9.0, 112 }, { 10.25, 74 }, { 10.8, 60 } })
	local turns = track({ { 2.4, 0.62 }, { 4.8, 0.95 }, { 7.4, 2.5 }, { 9.0, 2.6 }, { 10.2, 0.55 } })
	local bright = track({ { 1.9, 0 }, { 3.8, 1.9 }, { 5.8, 1.7 }, { 8.0, 1.9 }, { 9.0, 1.9 }, { 9.9, 0.9 }, { 10.25, 0.30 }, { 10.8, 0.24 } })
	local speed = track({ { 2, 0.55 }, { 5, 0.75 }, { 8, 1.0 }, { 9.1, 1.1 }, { 10, 4.6 }, { 10.3, 0.5 } })
	local flat, open = A(rad(82), 0, rad(8)), A(rad(31), 0, rad(-10))
	local pull = track({ { 9.0, 1 }, { 10.05, 0.0, "in" } })
	local act = Stage.acting({ { 0, Hero.kneel }, { 1.3, Hero.kneel }, { 2.3, Hero.hung }, { 9.5, Hero.hung } })
	local rot, ang, last = 0, 0, 0
	FX.sound("drone", nil, 0.9, 0.7, 9.6) FX.sound("swell", nil, 0.7, 0.9, 5)
	local ink
	local cue = cues({
		{ 0.35, function() FX.sound("sub", nil, 0.8, 0.8) end },
		{ 1.5, function() FX.sound("whoosh", nil, 0.5, 0.55) end },
		{ 5.2, function() FX.sound("roar2", nil, 0.5, 0.5) FX.shake(0.35) end },
		{ 6.0, function() FX.sound("boom2", nil, 0.8, 0.6) FX.shake(0.6) end },
		{ 7.2, function() FX.sound("sub", nil, 1, 0.6) end },
		{ 8.95, function() FX.sound("reverse", nil, 1, 0.85) end },
		{ 10.82, function() ink = Stage.inkFrame(S, HOLE, 175, WHITE, BLACK) FX.sound("impact", nil, 1, 0.8) end },
		{ 10.92, function() ink() FX.flash(rgb(238, 226, 255), 0.35, 0.1) FX.sound("boom", nil, 1, 0.6) FX.sound("boom2", nil, 1, 0.5) FX.shake(1.15)
			Stage.sparks(HOLE, S.count(150), { WHITE, rgb(255, 170, 246) }, 260, 1.5, 6)
			FX.burst(HOLE, S.count(180), { tex = "glow", color = { WHITE, PINK }, size = { { 0, 2.6 }, { 1, 0 } }, life = { 1, 2.6 }, speed = { 20, 150 }, drag = 1.9, glow = 5 })
		end },
		{ 11.2, function() FX.title("CONSUMED", "Malakor drinks another star", rgb(196, 110, 255), 1.75, 0.72) end },
	})
	local fin = finale(S, s, 13.4, { rgb(120, 58, 140), rgb(15, 12, 22), rgb(64, 50, 80) }, rgb(236, 220, 255), 70)

	return 13.4, function(t, dt)
		view(t)
		cue(t)
		local calm = glide(t, 0, 1.1)
		s.sky.Color = rgb(24, 14, 60):Lerp(rgb(132, 78, 255), calm * (1 - glide(t, 6.4, 8.0))) -- the line where the floor ends goes out together with the floor
		line.set((0.55 + 0.25 * sin(t * 0.8)) * calm * (1 - glide(t, 6.4, 8.0)) + 1.6 * max(0, 1 - math.abs(t - 11.1) / 0.5), 70 + 60 * max(0, 1 - math.abs(t - 11.1) / 0.5))
		neb.set(glide(t, 1.4, 4.4) * (1 - 0.7 * glide(t, 9.2, 10.1)) + 0.6 * glide(t, 11, 11.8))
		-- the star
		local g = glide(t, 0.45, 1.3)
		local chest = me.root.Position + V3(0, 0.5, 0)
		local rise = glide(t, 0.9, 2.3)
		local at = curve3(chest, O + V3(-2, 30, -34), HOLE, rise)
		local dot = t < 5.6 and g * (0.9 + rise * 9 + 1.2 * sin(t * 31) * rise) * (1 - glide(t, 4.0, 5.6) * 0.6) or 0
		if t > 10.0 and t < 10.82 then dot = 5.5 + 3 * sin(t * 46) + 26 * span(t, 10.55, 10.82) ^ 4 at = HOLE end
		Stage.facing(S, spark, at, t * 0.3) spark.set(max(0.05, dot * 2.6), dot > 0.05 and 0 or 1)
		Stage.facing(S, sparkGlow, at, 0) sparkGlow.set(max(0.05, dot * 3.6), dot > 0.05 and 0.25 or 1)
		-- galaxy, disc, hole
		local w = speed(t)
		rot += w * dt
		local tip = glide(t, 4.3, 6.6)
		local turn = flat:Lerp(open, tip)
		local r, c, p = R(t), pull(t), wide(t)
		local live = t < 10.82
		hole.set({ at = HOLE, turn = turn, R = r, rin = max(r * 1.75, 2.2), rout = p * (t < 9 and 1 or 0.35 + 0.65 * c + 0.2 * glide(t, 10, 10.4)) * glide(t, 1.9, 4.4) + 3, turns = turns(t), rot = rot, fill = 0.42 + 0.85 * tip * c, bright = live and bright(t) or 0,
			mix = glide(t, 6.0, 8.3) * (1 - glide(t, 9.7, 10.2)), core = live and (13 * glide(t, 2.4, 4.0) * (1 - glide(t, 4.9, 5.9))) or 0, haze = live and (0.34 * glide(t, 2.4, 4.4) + 0.24 * glide(t, 6.6, 8.2)) * (t > 9 and c or 1) or 0, hazeSize = 90 + r * 5, rays = live and 0.5 * glide(t, 8.6, 9.3) * c or 0 })
		-- the swarm: from all over the sky into its lane, round and round, and down the drain
		ang += dt
		if t < 10.2 then
			local inner, outer = max(r * 1.7, 3), p * 0.98
			swarm.set(function(i)
				local q = seat[i]
				local k = glide(t, 1.3 + q.lag, 3.5 + q.lag * 1.4)
				if t < 0.9 + q.lag then return end
				local lane = inner + (outer - inner) * q.r
				local rr = (q.far + (lane - q.far) * (1 - (1 - k) ^ 2)) * (0.02 + 0.98 * c)
				local spin = 7.4 / (4 + lane * 0.42)
				local th = q.a + ang * spin * (0.25 + 0.75 * k) + (1 - k) * 0.5 + (1 - c) * 5 * (1 - q.r * 0.5) + rot * 0.12
				if rr < r * 1.15 or (c < 1 and rr < 4) then return end
				local y = q.y * (1 - k) + q.wob * lane
				local a = hole.orbit(rr, th, y)
				local b = hole.orbit(rr * (1 - 0.02 * (1 - k) - 0.05 * (1 - c)), th + 0.05, y * 0.985)
				local d = b - a
				return a, d.Magnitude > 0.001 and d.Unit or V3(1, 0, 0)
			end, S.eye, 34)
		elseif last < 10.2 then swarm.hide() end
		if swarm.reflect and t < 7.4 then swarm.reflect() end
		-- the floor breaks
		local gone = glide(t, 6.5, 8.0)
		crackBig.Transparency = 1 - glide(t, 4.7, 5.6) * (0.75 + 0.25 * sin(t * 9)) * (1 - gone)
		S.floor.Transparency = max(S.floor.Transparency, gone)
		plates(t, HOLE, live)
		-- you
		if t < 10.0 then
			local up = glide(t, 1.5, 4.6)
			local home = V3(0, 0, 0):Lerp(V3(-5, 10, -14), up) + V3(sin(t * 0.7) * 0.6, sin(t * 1.1) * 0.5, 0) * up
			local k = span(t, 5.9, 9.45)
			local pos, th = O + home, 0
			if k > 0 then -- the way around the hole gets smaller and faster
				local e = k * k * (3 - 2 * k)
				th = 1.32 + (e ^ 1.5) * 7.2
				local rr = 96 * (1 - e) ^ 0.75 + r * 0.5
				pos = pos:Lerp(hole.orbit(rr, th, 5 * (1 - e)), glide(t, 5.9, 7.3))
			end
			local tumble = max(0, t - 4.4)
			local ori = A(rad(-24) * up + tumble * 0.35 + k * k * 7, -0.35 * (1 - up) + tumble * 0.25, k * k * 5)
			local sunk = k > 0.985
			me.set(sunk and C(0, -4000, 0) or C(pos) * C(0, me.stand, 0) * ori * C(0, -me.stand, 0), act(t), loose(t, 26 * up, 3))
			-- your light still hangs on to you
			thread.a.Position, thread.b.Position = me.root.Position, t < 2.3 and at or HOLE
			thread.beam.Transparency = NumberSequence.new(1 - g * (sunk and 0 or 1) * 0.85, 1)
		elseif last < 10.0 then me.set(C(0, -4000, 0)) thread.beam.Transparency = NumberSequence.new(1) end
		if s.meTwin then if t < 7.4 then s.meTwin.step() elseif last < 7.4 then s.meTwin.hide() end end
		-- him: takes your light, turns round and conducts it all, claps his hands and the hole is gone
		local side = glide(t, 2.0, 4.6)
		local fpos = V3(1.5, 0, -27):Lerp(V3(29, 5, -46), side) + V3(0, sin(t * 0.9) * 0.6, 0) * side
		local look = V3(-0.05, 0, 1):Lerp(V3(-0.62, 0, -1), side)
		s.stand(O + fpos, look)
		if t < 2.1 then s.act("Rifts", min(0.45, t * 0.4), dt)
		elseif t < 9.3 then s.act("EventHorizon", 0.8 + (t - 2.1) * 0.82, dt)
		else s.act("EventHorizon", t < 10.82 and 6.7 + 0.65 * glide(t, 9.3, 10.1) or 7.35 + min(1.2, (t - 10.82) * 1.6), dt) end
		if s.foeTwin then if t < 7.4 then s.foeTwin.step() elseif last < 7.4 then s.foeTwin.hide() end end
		-- the blast
		local b = t - 10.92
		if b > 0 then
			bang.set(b)
			cloud.set(min(1, b / 1.9), glide(b, 1.3, 2.7) * 0.8, 1 - glide(b, 0.1, 2.3))
		end
		fin(t)
		last = t
	end, S
end

------------------------------------------------------------ you kill Malakor
function Films.voidSlay(s)
	local O, me, foe = s.O, s.me, s.foe
	local S = Stage.new(O, "Void", s.low)
	local HIGH, LOW = O + V3(0, 38, -112), O + V3(0, 17, -58)
	local GOLD, AMBER, BLUE, ICE = rgb(255, 206, 120), rgb(255, 138, 52), rgb(42, 78, 255), rgb(168, 196, 255)
	local tint = s.tint
	local view = camera(S, {
		{ 0.0, V3(4.2, 2.1, 8.0), V3(1.6, 4.2, -14), 47, 4 },
		{ 1.3, V3(4.0, 1.8, 8.8), V3(1.5, 6.6, -20), 52, 3 },
		{ 2.7, V3(3.4, 2.2, 7.4), V3(0.7, 5.6, -10), 46, 1 },
		{ 3.7, V3(3.8, 2.8, 9.6), V3(1.8, 5.4, -20), 54, -2 },
		{ 4.6, V3(6.0, 3.2, 12.5), V3(3.5, 12, -52), 62, -3 },
		{ 6.0, V3(7.5, 3.2, 17), V3(1.0, 25, -100), 63, -1 },
		{ 7.8, V3(-4.0, 3.0, 18.5), V3(0, 27, -104), 60, 1 },
		{ 9.3, V3(-9.5, 3.4, 14.5), V3(0, 24, -88), 55, 3 },
		{ 10.35, V3(-8.0, 3.2, 11.0), V3(0.5, 14, -60), 48, 2 },
		{ 11.2, V3(-1.0, 7.5, 50), V3(0, 21, -60), 67, 0 },
		{ 13.9, V3(4.0, 9.0, 70), V3(0, 23, -60), 70, -1 },
	})
	local line = Stage.horizon(O, { rgb(255, 168, 84), rgb(255, 128, 60) }, 780, 60)
	local neb = Stage.nebula(O, { { -240, 110, -430, 470, rgb(40, 66, 220), 0.45 }, { 250, 70, -420, 440, rgb(60, 60, 200), 0.5 }, { 20, 230, -400, 400, rgb(150, 80, 40), 0.62 } })
	local sky = Stage.stars(O, S.count(160), 640, { WHITE, rgb(255, 232, 200) }, 3)
	local hole = Stage.hole(S, { mirror = true, haze = 2.6, speed = 1.0, color = function(u, m)
		local c = u < 0.06 and WHITE:Lerp(rgb(255, 224, 160), u / 0.06) or u < 0.36 and rgb(255, 224, 160):Lerp(rgb(255, 112, 20), (u - 0.06) / 0.3) or u < 0.54 and rgb(255, 112, 20):Lerp(rgb(80, 110, 255), (u - 0.36) / 0.18) or rgb(80, 110, 255):Lerp(rgb(24, 52, 255), min(1, (u - 0.54) / 0.26))
		return c:Lerp(rgb(255, 214, 150), m * 0.6)
	end })
	local N = S.count(380)
	local seat = {}
	for i = 1, N do -- first a star in the sky, then in your fist, then in the disc
		local a, e, far = (rand() - 0.5) * 2.6, 0.04 + rand() ^ 1.4 * 0.95, 90 + rand() * 150
		seat[i] = { star = V3(sin(a) * cos(e), sin(e), -cos(a) * cos(e)) * far, go = 0.75 + rand() * 1.15, r = 0.12 + 0.88 * ((i - 0.5) / N) ^ 0.8, a = rand() * 2 * pi, wob = (rand() - 0.5) * 0.06, lag = rand() * 0.35 }
	end
	local swarm = Stage.swarm(N, function(_, r) return r < 0.5 and WHITE or r < 0.72 and rgb(255, 214, 140) or rgb(140, 176, 255) end, 0.3, 5)
	if not s.low then swarm.echo(O, 130) end
	local spark, glow, rays = FX.disc("flare", C(O), 1, WHITE, { glow = 7, fade = 1, z = 1 }), FX.disc("glow", C(O), 1, tint, { glow = 5, fade = 1 }), FX.disc("needles", C(O), 1, tint:Lerp(WHITE, 0.4), { glow = 5, fade = 1 })
	local breath = FX.part(V3(3, 5, 1), C(O), WHITE, false, nil, 1) -- it runs out of him into your hand
	local smoke = FX.emitter(breath, { tex = "smoke", color = { rgb(70, 40, 220), rgb(60, 96, 255), rgb(150, 186, 255) }, size = { { 0, 5 }, { 0.6, 3 }, { 1, 0.3 } }, fade = { { 0, 1 }, { 0.2, 0.86 }, { 0.8, 0.8 }, { 1, 1 } }, life = { 0.8, 0.95 }, speed = { 48, 54 }, spread = 4, face = Enum.NormalId.Front, rate = 55, spin = { -80, 80 }, glow = 0.9 })
	smoke.Enabled = false
	local palm = FX.part(V3(8, 8, 8), C(O), WHITE, false, nil, 1)
	local needles = FX.emitter(palm, { tex = "streak", color = { WHITE, GOLD }, size = { { 0, 0 }, { 0.4, 0.34 }, { 1, 0.05 } }, squash = { { 0, 3 }, { 1, 2 } }, life = { 0.3, 0.4 }, speed = { 9, 11 }, shape = "Sphere", surface = true, inward = true, orient = "VelocityParallel", straight = true, rate = S.count(130), glow = 5 })
	needles.Enabled = false
	local cloud = Stage.cloud(S, HIGH:Lerp(LOW, 0.9), 48, 50, { rgb(255, 250, 230), rgb(255, 178, 84), rgb(190, 104, 74), rgb(40, 44, 122) }, 11)
	local bang = Stage.bang(S, HIGH:Lerp(LOW, 0.9), 27, AMBER, GOLD)
	local BOOM = HIGH:Lerp(LOW, 0.9)
	local pillar = FX.beam(BOOM - V3(0, 90, 0), BOOM + V3(0, 170, 0), "horizon", { WHITE, GOLD }, 26, 26, { glow = 8, fade = 1 })
	local rest = {} -- what is left of him flies past you
	for i, n in ipairs({ "mkHalo", "mkPauldron", "mkPauldron", "debris", "debris", "debris", "debris", "debris", "debris" }) do
		local a = i * 2.2
		rest[i] = { p = FX.mesh(n, C(0, -4000, 0), i < 4 and 2 or 1.1 + rand() * 1.6, rgb(12, 9, 18)), v = V3(cos(a) * (16 + rand() * 20), 20 + rand() * 18, 16 + rand() * 30), turn = V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 9 }
	end
	local R = track({ { 5.2, 0 }, { 6.9, 11.5, "back" }, { 8.6, 12.5 }, { 9.7, 0, "in" } })
	local bright = track({ { 4.45, 0 }, { 5.3, 1.2 }, { 7.2, 1.55 }, { 8.8, 1.7 }, { 9.6, 2.2 }, { 9.95, 0 } })
	local wide = track({ { 4.4, 4 }, { 6.6, 84, "out" }, { 8.7, 92 }, { 9.9, 3, "in" } })
	local turns = track({ { 4.4, 0.4 }, { 7.2, 1.35 }, { 8.8, 1.3 }, { 9.8, 0.7 } })
	local open, face = A(rad(27), 0, rad(9)), A(rad(68), 0, rad(-6))
	local act = Stage.acting({ { 0, Hero.ready }, { 0.45, Hero.ready }, { 1.0, Hero.reach, "out" }, { 2.2, Hero.reach }, { 2.62, Hero.fist, "in" }, { 3.05, Hero.fist }, { 3.6, Hero.wind }, { 3.72, Hero.wind }, { 3.9, Hero.throw, "in" }, { 4.35, Hero.throw }, { 5.4, Hero.wide }, { 8.7, Hero.wide }, { 9.5, Hero.pull }, { 10.2, Hero.pull }, { 10.5, Hero.brace, "out" }, { 11.7, Hero.brace }, { 13, Hero.calm } })
	local crush, HIT = 2.62, 4.4
	local rot, ang, last = 0, 0, 0
	FX.sound("drone", nil, 0.6, 0.9, 8.5) FX.sound("swell", nil, 0.7, 1.0, 5)
	local ink
	local cue = cues({
		{ 0.8, function() smoke.Enabled, needles.Enabled = true, true FX.sound("reverse", nil, 0.8, 0.8) end },
		{ 1.85, function() smoke.Enabled = false end },
		{ 2.25, function() needles.Enabled = false end },
		{ crush, function() FX.sound("impact", nil, 0.7, 1) FX.shake(0.5) Stage.sparks(me.hand("R"), 34, { WHITE, tint }, 34, 0.6, 0.9) end },
		{ 3.87, function() FX.sound("whoosh", nil, 0.9, 0.7)
			local from = me.hand("R")
			FX.ribbon(function(x) return curve3(from, O + V3(2, 15, -22), O + V3(7.5, 11, -42), min(1, x / 0.52) ^ 1.3) end, 0.55, { WHITE, tint }, 2.4, 0.5, { glow = 5 })
		end },
		{ HIT, function() FX.sound("boom2", nil, 1, 0.8) FX.sound("roar2", nil, 0.8, 0.6) FX.shake(0.7) Stage.sparks(O + V3(8, 11, -46), 60, { WHITE, GOLD }, 90, 0.9, 2.4) FX.flash(GOLD, 0.25, 0.65) end },
		{ 5.5, function() FX.sound("sub", nil, 1, 0.7) end },
		{ 8.6, function() FX.sound("reverse", nil, 1, 0.9) end },
		{ 10.3, function() ink = Stage.inkFrame(S, BOOM, 120, WHITE, BLACK) FX.sound("impact", nil, 1, 0.8) end },
		{ 10.4, function() ink() FX.flash(rgb(255, 246, 222), 0.4, 0.05) FX.sound("boom", nil, 1, 0.62) FX.sound("boom2", nil, 1, 0.55) FX.shake(1.2)
			Stage.sparks(BOOM, S.count(170), { WHITE, GOLD, AMBER }, 230, 1.7, 5)
			local drift = FX.part(V3(150, 1, 110), C(O + V3(0, 62, -45)), WHITE, false, nil, 1) -- what he had eaten comes down as honey-gold pollen
			FX.emitter(drift, { tex = "glow", color = { rgb(255, 224, 130), rgb(255, 176, 58) }, size = { { 0, 0 }, { 0.15, 1.1, 0.5 }, { 1, 0 } }, life = { 3, 4.5 }, speed = { 6, 14 }, spread = 25, face = Enum.NormalId.Bottom, rate = S.count(110), shape = "Box", glow = 4 }):Emit(S.count(130))
		end },
		{ 11.15, function() FX.title("MALAKOR SLAIN", s.ability and "with " .. s.ability or "The stars are free again", rgb(255, 168, 70), 2.1, 0.23) end },
	})
	local fin = finale(S, s, 13.7, { rgb(210, 136, 72), rgb(20, 16, 24), rgb(92, 64, 58) }, rgb(255, 240, 206), 70)

	return 13.7, function(t, dt)
		view(t)
		cue(t)
		local boom = max(0, 1 - math.abs(t - 10.6) / 0.6)
		s.sky.Color = rgb(24, 18, 40):Lerp(rgb(255, 152, 62), glide(t, 0, 0.9) * (0.62 + 0.38 * glide(t, 10.4, 11)))
		line.set((0.75 + 0.15 * sin(t)) * glide(t, 0, 0.9) + 3 * boom, 60 + 90 * boom)
		neb.set(glide(t, 1.0, 3) * (1 - glide(t, 1.2, 2.1) * 0.8) + glide(t, 4.8, 6.4) * 0.8 * (1 - glide(t, 9, 9.8)) + 1.0 * glide(t, 10.6, 11.6))
		-- you
		me.set(C(O) * A(0, rad(-8) * (1 - glide(t, 4, 5.4)), 0), act(t), loose(t, 3.5, 1))
		if s.meTwin then s.meTwin.step() end
		local hand = me.hand("R")
		-- the stars you call back
		local caught = 0
		if t < 2.95 then
			swarm.set(function(i)
				local q = seat[i]
				local k = span(t, q.go, q.go + 0.72)
				if k >= 1 or t < 0.15 then return end
				local p = O + q.star
				if k <= 0 then return p, (S.eye - p).Unit end -- still a point
				local e = k ^ 2.4
				local x = curve3(p, p:Lerp(hand, 0.5) + V3(-q.star.Z, 0, q.star.X) * 0.16 + V3(0, 10, 0), hand, e)
				local y = curve3(p, p:Lerp(hand, 0.5) + V3(-q.star.Z, 0, q.star.X) * 0.16 + V3(0, 10, 0), hand, min(1, e + 0.03))
				return x, (y - x).Magnitude > 0.001 and (y - x).Unit or V3(0, 1, 0)
			end, S.eye, 30)
			breath.CFrame, palm.CFrame = CFrame.lookAt(O + V3(8, 10, -44), hand), C(hand)
		end
		-- the light in your fist, its flight, and what it becomes
		local full = glide(t, 0.95, 2.35)
		local size = full * (1.7 + 0.25 * sin(t * 34)) * (t > crush and 1 - 0.5 * glide(t, crush, crush + 0.12) + 1.2 * glide(t, 3.0, 3.8) or 1)
		local at = hand
		local fly = span(t, 3.86, HIT)
		local goal = O + V3(7.5, 11, -42)
		if fly > 0 then at = curve3(hand, O + V3(2, 15, -22), goal, fly ^ 1.3) size = 2.4 + fly * 2 end
		if t > HIT then size = 0 end
		local fin2 = t > 9.7 and t < 10.3
		if fin2 then at = BOOM size = 3.2 + 1.2 * sin(t * 50) + 9 * span(t, 10.05, 10.3) ^ 3 end
		Stage.facing(S, spark, at, t * 0.6) spark.set(max(0.05, size * 3.4), size > 0.02 and 0 or 1)
		Stage.facing(S, glow, at, 0) glow.set(max(0.05, size * 3.0), size > 0.02 and 0.1 or 1)
		local ray = t > crush and t < 3.86 and max(0, 1 - (t - crush) / 0.9) or fin2 and 0.7 * span(t, 9.8, 10.2) or 0
		Stage.facing(S, rays, at, -t * 0.8) rays.set(max(0.05, (fin2 and 26 or 9) * (1.2 - ray * 0.4)), 1 - ray * 0.85)
		-- galaxy and hole
		local down = glide(t, 8.9, 9.8)
		local where = goal:Lerp(HIGH, glide(t, HIT, 6.3)):Lerp(BOOM, down)
		local w = track({ { 4, 2.4 }, { 6.5, 0.85 }, { 8.7, 0.95 }, { 9.8, 5 } })(t)
		rot += w * dt
		ang += dt
		local r, p = R(t), wide(t)
		local live = t > HIT and t < 9.95
		if live or last < 9.95 and last > HIT then
			local shut = glide(t, 8.7, 9.8)
			hole.set({ at = where, turn = open:Lerp(face, shut), R = r, rin = max(1, r * 1.7), rout = p + 1.5, turns = turns(t), rot = rot, fill = 0.85 - 0.5 * shut, bright = live and bright(t) or 0, mix = shut, core = live and (12 * glide(t, HIT, 4.9) * (1 - glide(t, 5.4, 6.4)) + 16 * glide(t, 9.0, 9.6) * (1 - glide(t, 9.7, 9.95))) or 0,
				haze = live and 0.42 * glide(t, 4.6, 6.4) * (1 - glide(t, 9.5, 9.95)) or 0, hazeSize = 40 + p * 1.5, rays = live and 0.4 * shut * (1 - glide(t, 9.6, 9.9)) or 0 })
			swarm.set(function(i)
				if not live then return end
				local q = seat[i]
				local lane = max(r * 1.65, 1.5) + (p * 1.02 - max(r * 1.65, 1.5)) * q.r
				if t < HIT + q.lag * 0.6 then return end
				local th = q.a + ang * 8.2 / (4 + lane * 0.4) + rot * 0.15 + shut * 3
				local y = q.wob * lane
				local a, b = hole.orbit(lane, th, y), hole.orbit(lane * (1 - 0.03 * shut), th + 0.05, y)
				return a, (b - a).Magnitude > 0.001 and (b - a).Unit or V3(1, 0, 0)
			end, S.eye, 34)
		elseif t >= 2.95 and last < 2.95 then swarm.hide() end
		if swarm.reflect and t < 10.2 then swarm.reflect() end
		-- him: staggers, is lifted, and has to fall into his own hole
		local b = t - 10.4
		if t < 9.9 then
			local up = glide(t, HIT, 6.2)
			local pos = V3(8, 0, -46)
			if t > HIT then
				local k = span(t, 5.2, 9.7)
				local th = 0.95 + k * 2.6 + k ^ 2.2 * 7
				local rr = 50 * (1 - k ^ 1.7) + r * 0.6
				local loop = hole.orbit(rr, th, 1) - O
				pos = (pos + V3(0, 12 * glide(t, HIT, 5.6), 0)):Lerp(loop, up)
			end
			local swing = max(0, t - 5)
			s.place(O + pos, t < HIT and V3(-0.16, 0, 1) or nil, t > HIT and A(rad(-20) * up + swing * 0.5, 0.5 * up + swing * 0.8, swing * 0.62) or nil)
			if t < HIT then s.act("Hurt", t % 2.6, dt) else s.act("Caught", t - HIT, dt) end
		elseif last < 9.9 then s.place(O - V3(0, 4000, 0)) end
		if s.foeTwin then if t < 9.9 then s.foeTwin.step() elseif last < 9.9 then s.foeTwin.hide() end end
		-- the blast
		if b > 0 then
			bang.set(b)
			cloud.set(min(1, b / 2.3), glide(b, 1.8, 3.6) * 0.7, 1 - glide(b, 0.2, 3.1))
			pillar.beam.Transparency = NumberSequence.new(min(1, b / 0.8))
			pillar.beam.Width0, pillar.beam.Width1 = 30 * (1 - min(1, b / 0.8)) + 2, 30 * (1 - min(1, b / 0.8)) + 2
			for _, d in ipairs(rest) do
				local q = 1 - math.exp(-b * 1.5)
				local x = BOOM + d.v * q * 1.5 + V3(0, -9 * b * b, 0)
				FX.place(d.p, x.Y > O.Y and C(x) * A(d.turn.X * b, d.turn.Y * b, d.turn.Z * b) or C(0, -4000, 0))
			end
		end
		fin(t)
		last = t
	end, S
end

------------------------------------------------------------ you kill the Colossus
function Films.iceSlay(s)
	local O, me = s.O, s.me
	local S = Stage.new(O, "Ice", s.low)
	local AT = O + V3(0, 0, -54)
	local CYAN, DEEP, PALE = rgb(110, 214, 255), rgb(40, 110, 236), rgb(226, 248, 255)
	local tint = s.tint
	local view = camera(S, {
		{ 0.0, V3(-4.4, 2.2, 7.6), V3(-1.4, 4.4, -14), 47, -4 },
		{ 0.9, V3(-4.8, 2.4, 9.2), V3(-1.0, 6.0, -26), 53, -2 },
		{ 1.8, V3(-6.4, 2.6, 13), V3(-0.6, 8, -48), 57, 0 },
		{ 3.2, V3(-10, 2.8, 20), V3(0, 13, -54), 60, 2 },
		{ 4.8, V3(-10, 3.0, 25), V3(0, 14.5, -54), 60, 1 },
		{ 6.8, V3(1, 3.0, 19), V3(0, 14.5, -54), 55, 0 },
		{ 8.4, V3(11, 3.2, 17), V3(0, 14, -54), 54, -2 },
		{ 9.7, V3(10, 3.0, 14), V3(0, 12, -54), 50, -3 },
		{ 10.35, V3(9.4, 2.9, 12.5), V3(0, 11.5, -54), 47, -3 },
		{ 11.2, V3(2, 7, 58), V3(0, 21, -54), 67, 0 },
		{ 13.9, V3(-3, 9, 78), V3(0, 24, -54), 70, 1 },
	})
	local line = Stage.horizon(O, { rgb(150, 226, 255), rgb(96, 190, 255) }, 780, 64)
	local neb = Stage.nebula(O, { { -230, 120, -430, 460, rgb(24, 92, 190), 0.55 }, { 240, 100, -420, 440, rgb(20, 120, 170), 0.6 } })
	Stage.stars(O, S.count(300), 640, { WHITE, rgb(206, 238, 255) }, 2.8)
	-- northern lights
	local lights = {}
	for i = 1, 3 do
		local anchor, pts = FX.anchor(O), {}
		for k = 1, 7 do pts[k] = Instance.new("Attachment", anchor) end
		local beams = {}
		for k = 1, 6 do
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1, b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed, b.Segments = pts[k], pts[k + 1], FX.Tex.aurora, Enum.TextureMode.Stretch, 1, 0.03 * (i % 2 * 2 - 1), 8
			b.LightEmission, b.LightInfluence, b.FaceCamera, b.Brightness = 1, 0, true, 0
			b.Color = ColorSequence.new(({ rgb(70, 255, 196), rgb(80, 190, 255), rgb(150, 120, 255) })[i], ({ rgb(60, 214, 255), rgb(70, 255, 206), rgb(90, 160, 255) })[i])
			b.Transparency = NumberSequence.new(k == 1 and 1 or 0.1, k == 6 and 1 or 0.1)
			b.Parent = anchor
			beams[k] = b
		end
		lights[i] = function(t, bright)
			for k = 1, 7 do
				local x = (4 - k) * 135 + (i - 2) * 60 -- from right to left: that way the bright hem hangs down
				pts[k].CFrame = CFrame.fromMatrix(V3(x, 128 + i * 34 + 20 * sin(t * 0.32 + k * 1.1 + i * 2), -400 - 46 * cos(k * 1.7 + i + t * 0.2)), V3(-1, 0.12 * sin(k + i + t * 0.3), 0).Unit, V3(0, 1, 0))
			end
			for k, b in ipairs(beams) do b.CurveSize0, b.CurveSize1, b.Width0, b.Width1, b.Brightness = 45, 45, 130 + 20 * i, 130 + 20 * i, bright * (0.8 + 0.35 * sin(t * 0.9 + k * 1.3 + i)) end
		end
	end
	local snow = FX.part(V3(130, 1, 120), C(O + V3(0, 46, -30)), WHITE, false, nil, 1)
	local flakes = FX.emitter(snow, { tex = "flake", color = WHITE, size = { { 0, 0 }, { 0.12, 0.5, 0.25 }, { 1, 0.2 } }, life = { 5, 7 }, speed = { 6, 10 }, spread = 18, face = Enum.NormalId.Bottom, rate = S.count(80), shape = "Box", glow = 2.4, spin = { -80, 80 }, drag = 0 })
	flakes:Emit(S.count(80))
	-- the lotus: four rings of petals. closed and open are how far they lean out
	local RINGS = { { n = 5, h = 25, foot = 1.4, shut = -3, open = 9, lag = 0.34 }, { n = 7, h = 31, foot = 2.4, shut = -4, open = 33, lag = 0.2 }, { n = 9, h = 36, foot = 3.2, shut = -4, open = 57, lag = 0.1 }, { n = 11, h = 35, foot = 3.8, shut = -3.5, open = 77, lag = 0 } }
	local petals = {}
	for i, q in ipairs(RINGS) do
		for k = 1, s.low and math.ceil(q.n * 0.7) or q.n do
			local n = s.low and math.ceil(q.n * 0.7) or q.n
			local p = { ring = q, a = (k + i * 0.37) / n * 2 * pi, body = FX.mesh("icePetal", C(0, -4000, 0), 0.01, nil, true, 0.5), edge = FX.mesh("icePetalEdge", C(0, -4000, 0), 0.01, nil, true, 0.12), size = q.h * (0.94 + rand() * 0.12), sway = rand() * 6 }
			if not s.low then p.twin = FX.mesh("icePetal", C(0, -4000, 0), 0.01, rgb(120, 130, 150), true, 0.72) end
			petals[#petals + 1] = p
		end
	end
	local scaleWas = -1
	local function lotus(base, scale, open, t, clear)
		if scale <= 0.004 then
			if scaleWas > 0 then for _, p in ipairs(petals) do p.body.CFrame, p.edge.CFrame = C(0, -4000, 0), C(0, -4000, 0) if p.twin then p.twin.CFrame = C(0, -4000, 0) end end scaleWas = 0 end
			return
		end
		local resize = math.abs(scale - scaleWas) > 0.0005 and scale or nil
		scaleWas = scale
		local tone = rgb(86, 158, 255):Lerp(WHITE, open) -- shut they lie over each other, and all that light would only be white
		for i, p in ipairs(petals) do
			local q = p.ring
			local o = math.clamp(open * 1.35 - q.lag, 0, 1)
			o = o * o * (3 - 2 * o)
			local lean = q.shut + (q.open - q.shut) * o + sin(t * 1.3 + p.sway) * 1.3 * o
			local cf = C(base) * A(0, p.a + t * 0.05, 0) * C(0, 0, q.foot * scale) * A(rad(lean), 0, 0)
			local k = resize and p.size * scale or nil
			FX.place(p.body, cf, k) FX.place(p.edge, cf, k)
			p.body.Transparency = clear
			p.body.Color = tone
			if p.twin then
				if k then FX.place(p.twin, cf, k) end
				FX.place(p.twin, cf)
				p.twin.CFrame = Stage.mirror(O, p.twin.CFrame)
			end
		end
	end
	local heart, heart2 = FX.disc("glow", C(AT), 1, PALE, { glow = 4, fade = 1 }), FX.disc("glow", C(AT), 1, CYAN, { glow = 2.4, fade = 1 })
	local sigil = FX.disc("sigil", C(AT + V3(0, 0.05, 0)), 1, CYAN, { glow = 3, fade = 1 })
	local cracks = FX.mesh("floorCracks", C(AT + V3(0, 0.04, 0)), V3(5, 1, 5), rgb(130, 220, 255), true, 1)
	local seed, seedGlow, rays = FX.disc("flare", C(O), 1, WHITE, { glow = 7, fade = 1, z = 1 }), FX.disc("glow", C(O), 1, tint, { glow = 5, fade = 1 }), FX.disc("needles", C(O), 1, PALE, { glow = 5, fade = 1 })
	local crust = {} -- ice that grows on him while the flower is open
	for i = 1, S.count(12) do
		local a = i * 2.4
		crust[i] = { p = FX.mesh("iceSpike", C(0, -4000, 0), 0.01, rgb(190, 236, 255), nil, nil, s.foe), cf = A(0, a, 0) * C(0, -5.5 + (i % 5) * 2.5, 1.8) * A(rad(66 + i % 3 * 14), 0, 0), s = 0.26 + (i % 4) * 0.09, t = 5.0 + i * 0.16 }
	end
	local BOOM = AT + V3(0, 14, 0)
	local cloud = Stage.cloud(S, BOOM + V3(0, 6, 0), 48, 46, { rgb(250, 254, 255), rgb(176, 232, 255), rgb(70, 146, 236), rgb(16, 44, 122) }, 21)
	local bang = Stage.bang(S, BOOM, 25, CYAN, PALE)
	local pillar = FX.beam(BOOM - V3(0, 90, 0), BOOM + V3(0, 170, 0), "horizon", { WHITE, CYAN }, 26, 26, { glow = 8, fade = 1 })
	local act = Stage.acting({ { 0, Hero.ready }, { 0.2, Hero.fist }, { 0.62, Hero.wind }, { 0.78, Hero.wind }, { 0.95, Hero.throw, "in" }, { 1.5, Hero.throw }, { 2.4, Hero.ready }, { 3.3, Hero.ready }, { 4.5, Hero.wide }, { 8.0, Hero.wide }, { 8.8, Hero.pull }, { 10.1, Hero.pull }, { 10.5, Hero.brace, "out" }, { 11.7, Hero.brace }, { 13, Hero.calm } })
	local open = track({ { 3.3, 0 }, { 5.3, 1 }, { 8.1, 1 }, { 9.0, 0 } })
	local grow = track({ { 1.65, 0 }, { 3.0, 1, "back" }, { 8.7, 1 }, { 9.75, 0.03, "in" }, { 9.85, 0 } })
	local LAND = 1.6
	local last = 0
	FX.sound("swell", nil, 0.7, 1.15, 6)
	local ink
	local function flying(n, mesh, size, power, neon, color)
		FX.shatter(BOOM, S.count(n), { mesh = mesh, size = size, power = power, up = 0.15, fall = 12, life = 2.7, neon = neon, color = color, from = 2, slow = function(x) return x < 0.16 and 1.9 or 0.45 end })
	end
	local cue = cues({
		{ 0.88, function() FX.sound("whoosh", nil, 0.9, 0.75) end },
		{ LAND, function() FX.sound("freeze", nil, 1, 0.8) FX.sound("boom2", nil, 0.8, 0.8) FX.shake(0.55) Stage.sparks(AT + V3(0, 1, 6), 50, { WHITE, tint }, 70, 0.8, 1.8) end },
		{ 2.0, function() FX.sound("roar", nil, 0.7, 0.7) end },
		{ 3.4, function() FX.sound("freeze", nil, 0.8, 0.6) FX.sound("swell", nil, 0.8, 0.9, 5) end },
		{ 5.0, function() FX.sound("freeze", nil, 0.7, 1.1) end },
		{ 8.1, function() FX.sound("reverse", nil, 1, 0.9) end },
		{ 9.0, function() FX.sound("boom2", nil, 0.7, 1) FX.shake(0.4) end },
		{ 10.3, function() ink = Stage.inkFrame(S, BOOM, 92, rgb(236, 250, 255), rgb(6, 26, 74)) FX.sound("impact", nil, 1, 0.85) end },
		{ 10.4, function() ink() FX.flash(rgb(226, 246, 255), 0.4, 0.05) FX.sound("boom", nil, 1, 0.75) FX.sound("shatter", nil, 1, 0.7) FX.sound("shatter", nil, 0.8, 0.5) FX.shake(1.2)
			Stage.sparks(BOOM, S.count(150), { WHITE, CYAN }, 220, 1.7, 4.4)
			flying(40, "chip", 1.5, 74, false, rgb(214, 244, 255)) flying(16, "iceShard", 0.5, 60) flying(20, "chip", 0.6, 90, true, CYAN)
			FX.burst(BOOM, S.count(70), { tex = "flake", color = WHITE, size = { 2.2, 0.8 }, life = { 1.8, 3.2 }, speed = { 10, 90 }, drag = 2.2, accel = V3(0, -5, 0), spin = { -160, 160 }, glow = 3 })
			flakes.Rate = S.count(200)
			flakes:Emit(S.count(90))
		end },
		{ 11.15, function() FX.title("COLOSSUS SLAIN", s.ability and "with " .. s.ability or "The long winter is over", rgb(70, 176, 255), 2.1, 0.23) end },
	})
	local fin = finale(S, s, 13.7, { rgb(168, 206, 224), rgb(24, 40, 58), rgb(96, 132, 156) }, rgb(236, 252, 255), 70)

	return 13.7, function(t, dt)
		view(t)
		cue(t)
		local boom = max(0, 1 - math.abs(t - 10.6) / 0.6)
		line.set((0.6 + 0.12 * sin(t)) * glide(t, 0, 0.9) + 3 * boom, 64 + 90 * boom)
		neb.set(glide(t, 0.6, 2.4))
		local north = 0.55 * glide(t, 0.4, 2.4) * (1 - 0.6 * glide(t, 8.4, 9.6)) + 0.75 * glide(t, 10.9, 12.4)
		for _, l in ipairs(lights) do l(t, north) end
		me.set(C(O) * A(0, rad(8) * (1 - glide(t, 3, 4.5)), 0), act(t), loose(t, 3.5, 1))
		if s.meTwin then s.meTwin.step() end
		-- the seed
		local hand = me.hand("R")
		local fly = span(t, 0.9, LAND)
		local at = fly > 0 and curve3(hand, O + V3(-1, 21, -30), AT + V3(0, 0.6, 7), fly) or hand
		local size = t < LAND and glide(t, 0, 0.35) * (1.1 + 0.15 * sin(t * 30) + fly * 1.2) or 0
		local rest = t > 9.8 and t < 10.3
		if rest then at = BOOM size = 2.6 + sin(t * 50) + 8 * span(t, 10.05, 10.3) ^ 3 end
		Stage.facing(S, seed, at, t * 0.6) seed.set(max(0.05, size * 3.2), size > 0.02 and 0 or 1)
		Stage.facing(S, seedGlow, at, 0) seedGlow.set(max(0.05, size * 3), size > 0.02 and 0.1 or 1)
		local ray = rest and 0.75 * span(t, 9.85, 10.25) or max(0, 1 - math.abs(t - LAND - 0.1) / 0.35) * 0.8
		Stage.facing(S, rays, rest and BOOM or AT + V3(0, 1.5, 6), t * 0.7) rays.set(rest and 26 or 20, 1 - ray)
		-- frost on the mirror, then the flower out of it
		local cold = 1 - (1 - span(t, LAND, 3.4)) ^ 3
		local over = 1 - glide(t, 9.2, 9.9)
		sigil.set(max(0.05, 74 * cold), 1 - 0.6 * min(1, cold * 1.5) * over * (0.85 + 0.15 * sin(t * 2.2)), t * 7)
		cracks.Transparency = 1 - glide(t, LAND, 2.1) * 0.7 * (1 - glide(t, 3.5, 5.5))
		local g, o = grow(t), open(t)
		local lift = V3(0, 14 * glide(t, 8.9, 9.8), 0)
		lotus(AT + lift, g, o, t, 0.66 - 0.12 * o)
		local lit = min(1, g) * (0.75 + 0.25 * sin(t * 1.7))
		Stage.facing(S, heart, AT + lift + V3(0, 7 * g, 0), 0) heart.set(max(0.05, (26 + 16 * o) * g), g > 0.004 and 1 - (0.05 + 0.29 * o) * lit or 1)
		Stage.facing(S, heart2, AT + lift + V3(0, 11 * g, -6), 0) heart2.set(max(0.05, (90 + 70 * o) * g), g > 0.004 and 1 - (0.3 + 0.12 * o) * lit or 1)
		-- him: hit, shut in, held up in the light until he is ice, gone
		if t < 9.75 then
			local up = glide(t, 3.4, 5.4)
			local shake = t > 2 and t < 5 and sin(t * 40) * 0.12 or 0
			s.place(AT + V3(shake, 6.5 * up + lift.Y * 0.4, 0), V3(-0.1, 0, 1), nil)
			local still = glide(t, 6.0, 7.2) -- slower and slower
			if t < LAND then s.act("Hurt", t % 2.6, dt)
			else s.act("Caught", t < 3.3 and (t - LAND) * 0.5 or min(3.4, 0.85 + (t - 3.3) * 0.8), dt) end -- he beats against it from inside
			s.freeze(still)
			if t > 8.7 then s.fadeFoe(glide(t, 8.7, 9.1)) end
			local mid = AT + V3(shake, 6.5 * up + lift.Y * 0.4 + s.foot + 1, 0)
			for _, c in ipairs(crust) do
				local k = FX.back(math.clamp((t - c.t) / 0.35, 0, 1)) * (1 - glide(t, 8.6, 9.0))
				if k > 0.01 and t > c.t then FX.place(c.p, C(mid) * c.cf, c.s * k) else c.p.CFrame = C(0, -4000, 0) end
			end
		elseif last < 9.75 then
			s.place(O - V3(0, 4000, 0))
			for _, c in ipairs(crust) do c.p.CFrame = C(0, -4000, 0) end
		end
		if s.foeTwin then if t < 9.75 then s.foeTwin.step() elseif last < 9.75 then s.foeTwin.hide() end end
		local b = t - 10.4
		if b > 0 then
			bang.set(b)
			cloud.set(min(1, b / 2.3), glide(b, 1.8, 3.6) * 0.7, 1 - glide(b, 0.2, 3.1))
			pillar.beam.Transparency = NumberSequence.new(min(1, b / 0.8))
			pillar.beam.Width0, pillar.beam.Width1 = 30 * (1 - min(1, b / 0.8)) + 2, 30 * (1 - min(1, b / 0.8)) + 2
		end
		fin(t)
		last = t
	end, S
end
return Films
