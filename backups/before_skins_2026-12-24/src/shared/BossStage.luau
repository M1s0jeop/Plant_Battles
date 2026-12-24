--!native
-- BossStage: what the boss films are made of. Everything here is a function of the film's own clock, so one shape can turn into the
-- next without a cut: camera paths, a black hole that really bends the light behind it, swarms of stars, actors that can be posed,
-- a mirror under the floor, big clouds, the drawn impact frame and the glass that breaks at the end.
local RS = game:GetService("ReplicatedStorage")
local FX = require(RS:WaitForChild("BossFX"))
local V3, rgb, A, C = Vector3.new, Color3.fromRGB, CFrame.Angles, CFrame.new
local cos, sin, pi, rand, sqrt, abs, max, min, rad = math.cos, math.sin, math.pi, math.random, math.sqrt, math.abs, math.max, math.min, math.rad
local WHITE, BLACK = rgb(255, 255, 255), rgb(0, 0, 0)
local AWAY = C(0, -4000, 0)

local Stage = {}

------------------------------------------------------------ values over time
function Stage.span(t, a, b) return math.clamp((t - a) / (b - a), 0, 1) end
function Stage.glide(t, a, b) return FX.smooth((t - a) / (b - a)) end
function Stage.track(keys) -- { { time, value }, ... }: rests at every key
	return function(t)
		if t <= keys[1][1] then return keys[1][2] end
		for i = 1, #keys - 1 do
			local a, b = keys[i], keys[i + 1]
			if t < b[1] then
				local k = (t - a[1]) / (b[1] - a[1])
				k = b[3] == "in" and k ^ 3 or b[3] == "out" and 1 - (1 - k) ^ 3 or b[3] == "line" and k or b[3] == "back" and FX.back(k) or k * k * (3 - 2 * k)
				return a[2] + (b[2] - a[2]) * k
			end
		end
		return keys[#keys][2]
	end
end
function Stage.flow(keys) -- { { time, value, value... }, ... }: runs through every key without stopping (this is what makes it one take)
	local n, width = #keys, #keys[1]
	local slope = {}
	for i = 1, n do
		slope[i] = {}
		for c = 2, width do
			slope[i][c] = (i == 1 or i == n) and keys[i][c] * 0 or (keys[i + 1][c] - keys[i - 1][c]) / (keys[i + 1][1] - keys[i - 1][1])
		end
	end
	return function(t)
		t = math.clamp(t, keys[1][1], keys[n][1])
		local i = 1
		while i < n - 1 and t >= keys[i + 1][1] do i += 1 end
		local a, b = keys[i], keys[i + 1]
		local h = b[1] - a[1]
		local k = (t - a[1]) / h
		local k2, k3 = k * k, k * k * k
		local out = {}
		for c = 2, width do
			out[c - 1] = a[c] * (2 * k3 - 3 * k2 + 1) + slope[i][c] * (h * (k3 - 2 * k2 + k)) + b[c] * (3 * k2 - 2 * k3) + slope[i + 1][c] * (h * (k3 - k2))
		end
		return table.unpack(out)
	end
end

------------------------------------------------------------ the set
-- S.O origin, S.eye / S.cf the camera of this frame, S.low fewer pieces on slow machines
function Stage.new(O, kind, low)
	local S = { O = O, kind = kind, low = low, eye = O + V3(0, 5, 10), cf = C(O), last = {} }
	local floor = FX.part(V3(1700, 1, 1700), C(O - V3(0, 0.55, 0)), kind == "Ice" and rgb(5, 12, 24) or rgb(3, 2, 7), false, nil, low and 0 or 0.34)
	floor.Reflectance = 0
	S.floor = floor
	S.ink = FX.disc("inkburst", C(O - V3(0, 60, 0)), 1, BLACK, { glow = 2, both = true, fade = 1 }) -- waits here, so that its picture is there when it is needed
	function S.count(n) return low and math.ceil(n * 0.5) or n end
	return S
end
function Stage.mirror(O, cf) -- the same thing upside down under the floor
	local x, y, z, a, b, c, d, e, f, g, h, i = cf:GetComponents()
	return CFrame.new(x, 2 * O.Y - y, z, -a, b, c, d, -e, -f, -g, h, i)
end
function Stage.facing(S, disc, pos, roll) -- turn a picture towards the camera
	disc.part.CFrame = CFrame.lookAt(pos, S.eye, S.cf.UpVector) * A(-pi / 2, 0, 0) * A(0, roll or 0, 0)
end
function Stage.stars(O, n, radius, color, size)
	local p = FX.part(V3(10, 10, 10), O + V3(0, 30, 0), WHITE, false, nil, 1)
	local e = FX.emitter(p, { tex = "glow", color = color, size = { { 0, size, size * 0.55 }, { 1, size, size * 0.55 } }, fade = { { 0, 1 }, { 0.05, 0.05, 0.05 }, { 0.3, 0.45, 0.3 }, { 0.5, 0.1, 0.1 }, { 0.75, 0.5, 0.3 }, { 0.95, 0.1 }, { 1, 1 } }, life = { 14, 18 }, speed = { 0, 0 }, shape = "Sphere", surface = true, glow = 4 })
	p.Size = V3(radius, radius, radius) * 2
	e:Emit(n)
	return { part = p, emitter = e }
end
function Stage.horizon(O, color, radius, width) -- the line of light all around
	local pts, beams = {}, {}
	local n = 14
	local p = FX.anchor(O + V3(0, 0.2, 0))
	for i = 1, n do
		local a = i / n * 2 * pi
		pts[i] = Instance.new("Attachment", p)
		pts[i].CFrame = CFrame.fromMatrix(V3(cos(a) * radius, 0, sin(a) * radius), V3(-sin(a), 0, cos(a)), V3(0, 1, 0))
	end
	local bend = radius * 2 * pi / n / 3
	for i = 1, n do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.CurveSize0, b.CurveSize1, b.Segments = pts[i], pts[i % n + 1], bend, bend, 8
		b.Texture, b.TextureMode, b.TextureLength, b.LightEmission, b.LightInfluence, b.FaceCamera = FX.Tex.horizon, Enum.TextureMode.Stretch, 1, 1, 0, true
		b.Width0, b.Width1, b.Color, b.Transparency = width, width, ColorSequence.new(color[1], color[2]), NumberSequence.new(0)
		b.Parent = p
		beams[i] = b
	end
	return { set = function(bright, w)
		for _, b in ipairs(beams) do
			b.Brightness = bright
			b.Width0, b.Width1 = w, w
		end
	end }
end
function Stage.nebula(O, list) -- { x, y, z, size, color, fade }
	local out = {}
	for i, q in ipairs(list) do
		local at = O + V3(q[1], q[2], q[3])
		local d = FX.disc("nebula", CFrame.lookAt(at, O + V3(0, 20, 0)) * A(-pi / 2, 0, 0) * A(0, i * 1.9, 0), q[4], q[5], { glow = 2, fade = 1 })
		out[i] = { d, q[6] }
	end
	return { set = function(k) for _, d in ipairs(out) do d[1].set(nil, 1 - (1 - d[2]) * k) end end }
end

------------------------------------------------------------ a swarm of small lights, all moved in one go
function Stage.swarm(n, color, thick, long)
	local parts, cfs = table.create(n), table.create(n)
	for i = 1, n do
		local s = thick * (0.6 + rand() * 0.8) * (1.25 - 0.8 * i / n) -- the later ones sit further out, closer to the camera
		parts[i] = FX.part(V3(s, s, long * (0.35 + rand() ^ 2 * 1.3)), AWAY, color(i, rand()), true)
		cfs[i] = AWAY
	end
	local W = { n = n }
	function W.set(at, eye, near) -- at(i) gives position and direction, or nothing to hide it. Nothing comes nearer to the eye than near
		for i = 1, n do
			local p, dir = at(i)
			cfs[i] = p and (not eye or (p - eye).Magnitude > near) and CFrame.lookAlong(p, dir) or AWAY
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	function W.echo(O, count) -- the first ones again, under the floor
		local twins, tcf = {}, {}
		for i = 1, min(count, n) do twins[i] = FX.part(parts[i].Size * V3(1, 1, 1), AWAY, parts[i].Color:Lerp(BLACK, 0.35), true) end
		function W.reflect()
			for i = 1, #twins do tcf[i] = cfs[i] == AWAY and AWAY or Stage.mirror(O, cfs[i]) end
			workspace:BulkMoveTo(twins, tcf, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
	function W.hide() W.set(function() end) if W.reflect then W.reflect() end end
	return W
end

------------------------------------------------------------ the black hole
-- light from behind passes above and below it: the picture of a point moves outwards as (b + sqrt(b2 + 4e2)) / 2, more the further behind it is
local function lens(p, at, n, R)
	local d = p - at
	local z = d:Dot(n)
	if z <= 0 or R < 0.02 then return p end
	local b = d - n * z
	local m = b.Magnitude
	if m < 0.001 then return p end
	local m2 = max((m + sqrt(m * m + 3.6 * R * z)) / 2, R * 1.12)
	return p + b * (m2 / m - 1)
end
Stage.lens = lens
-- arms of light: as a galaxy few turns and wide apart, as a disc wound up tight. o: arms, pts, color(u, mix), glow, low
function Stage.hole(S, o)
	local H = {}
	local box = FX.anchor(S.O)
	local TAU, LN = 2 * pi, math.log(7)
	local sets = {}
	local function strandSet(arms, pts, flip)
		local q = { arms = arms, pts = pts, flip = flip, at = {}, beams = {}, p = {}, w = {} }
		for a = 1, arms do
			q.at[a], q.beams[a], q.p[a], q.w[a] = {}, {}, table.create(pts), table.create(pts)
			for i = 1, pts do q.at[a][i] = Instance.new("Attachment", box) end
			for i = 1, pts - 1 do
				local b = Instance.new("Beam")
				b.Attachment0, b.Attachment1, b.Segments = q.at[a][i], q.at[a][i + 1], 5
				b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = FX.Tex.strand, Enum.TextureMode.Stretch, 0.2, (o.speed or 1.1) * 0.3
				b:SetTextureOffset((1 - i) * 0.2 % 1) -- one picture runs over five pieces, otherwise every piece shows as a rib
				b.LightEmission, b.LightInfluence, b.FaceCamera, b.Brightness = 1, 0, true, 0
				local function fade(u) return 1 - min(1, u / 0.05) * (1 - max(0, u - 0.62) / 0.38) ^ 1.3 end
				b.Transparency = NumberSequence.new(fade((i - 1) / (pts - 1)), fade(i / (pts - 1)))
				b.Parent = box
				q.beams[a][i] = b
			end
		end
		sets[#sets + 1] = q
		return q
	end
	strandSet(S.low and 3 or 5, S.low and 30 or 44)
	if o.mirror and not S.low then strandSet(3, 26, true) end
	-- the light that runs once around the edge of the shadow
	local edge, edgeBeams, EN = {}, {}, 20
	for i = 1, EN do edge[i] = Instance.new("Attachment", box) end
	for i = 1, EN do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.Segments, b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = edge[i], edge[i % EN + 1], 5, FX.Tex.strand, Enum.TextureMode.Stretch, 1, 1.6
		b.LightEmission, b.LightInfluence, b.FaceCamera, b.Brightness = 1, 0, true, 0
		b.Parent = box
		edgeBeams[i] = b
	end
	local ball = FX.ball(0.05, S.O - V3(0, 3000, 0), BLACK)
	local glow = FX.disc("glow", C(S.O), 1, WHITE, { glow = o.haze or 2, fade = 1 })
	local rim = FX.disc("halo", C(S.O), 1, WHITE, { glow = 5, fade = 1 })
	local core = FX.disc("glow", C(S.O), 1, WHITE, { glow = 6, fade = 1, z = 1 })
	local rays = FX.disc("needles", C(S.O), 1, WHITE, { glow = 3, fade = 1 })
	local painted, turnOf = -1, 0

	-- P: at, turn (CFrame), R, rin, rout, turns, rot, fill, bright, mix, core (size of the white middle), haze, rays
	function H.set(P)
		local at, turn, R, rin, rout, turns = P.at, P.turn, P.R, P.rin, P.rout, P.turns
		local n = (at - S.eye).Unit
		H.P, H.n = P, n
		local rx, rz = turn.XVector, turn.ZVector
		local up = turn.YVector
		if P.bright > 0.003 then
			local paint = abs(P.mix - painted) > 0.015
			if paint then turnOf = 6 painted = P.mix end
			for _, q in ipairs(sets) do
				local pts, arms, flip, base = q.pts, q.arms, q.flip, S.O
				for a = 1, arms do
					local ps, ws, ats, beams = q.p[a], q.w[a], q.at[a], q.beams[a]
					local start = a / arms * TAU + P.rot
					for i = 1, pts do
						local u = (i - 1) / (pts - 1)
						local r = rin + (rout - rin) * u ^ 1.35
						local th = start - turns * TAU * math.log(1 + 6 * u) / LN
						local dir = rx * cos(th) + rz * sin(th)
						local step = 1.35 * (rout - rin) * max(u, 0.02) ^ 0.35 * (1 + 6 * u) * LN / (turns * TAU * 6) * TAU / arms -- how far the next arm is
						step = min(step, (rout - rin) * 0.42, r * 0.9)
						local p = lens(at + dir * r, at, n, R)
						local d = lens(at + dir * (r + step * 0.5), at, n, R) - lens(at + dir * (r - step * 0.5), at, n, R)
						d -= n * d:Dot(n)
						ws[i] = max(d.Magnitude * P.fill, rout * 0.006)
						if flip then p = V3(p.X, 2 * base.Y - p.Y, p.Z) end
						ps[i] = p - base
					end
					for i = 1, pts do
						local tan = ps[min(pts, i + 1)] - ps[max(1, i - 1)]
						tan = tan.Magnitude > 0.001 and tan.Unit or rx
						local side = tan:Cross(n)
						ats[i].CFrame = CFrame.fromMatrix(ps[i], tan, side.Magnitude > 0.01 and side.Unit or up)
						if i > 1 then
							local b = beams[i - 1]
							local len = (ps[i] - ps[i - 1]).Magnitude / 3
							b.CurveSize0, b.CurveSize1, b.Width0, b.Width1 = len, len, ws[i - 1], ws[i]
							b.Brightness = P.bright * (flip and 0.35 or 1) * (1 + 0.55 * tan:Dot(-S.cf.RightVector)) -- the side that comes towards you is brighter
							if turnOf > 0 and (i + a) % 6 == turnOf % 6 then b.Color = ColorSequence.new(o.color((i - 2) / (pts - 1), P.mix), o.color((i - 1) / (pts - 1), P.mix)) end
						end
					end
				end
			end
			turnOf = max(0, turnOf - 1)
		elseif H.lit then
			for _, q in ipairs(sets) do for _, l in ipairs(q.beams) do for _, b in ipairs(l) do b.Brightness = 0 end end end
		end
		H.lit = P.bright > 0.003
		local s = max(R * 2, 0.05)
		ball.Size, ball.CFrame = V3(s, s, s), C(R > 0.03 and at or at - V3(0, 3000, 0))
		local right, upv = S.cf.RightVector, S.cf.UpVector
		local ringLight = min(1, R / 3) * P.bright
		for i = 1, EN do
			local a = i / EN * TAU
			local out = right * cos(a) + upv * sin(a)
			edge[i].CFrame = CFrame.fromMatrix(at + out * R * 1.24 - S.O, right * -sin(a) + upv * cos(a), out)
			local b = edgeBeams[i]
			b.CurveSize0, b.CurveSize1, b.Width0, b.Width1, b.Brightness = R * 1.24 * TAU / EN / 3, R * 1.24 * TAU / EN / 3, R * 0.36, R * 0.36, ringLight * 0.8
			if turnOf == 1 or not H.once then b.Color = ColorSequence.new(o.color(0.02, P.mix)) end
		end
		H.once = true
		Stage.facing(S, rim, at + n * R * 0.2, 0)
		rim.set(max(R * 4.05, 0.05), R > 0.05 and 1 - 0.95 * min(1, P.bright) or 1)
		Stage.facing(S, glow, at + n * (R * 1.5 + 2), 0)
		glow.set(max(0.05, P.hazeSize or R * 9), 1 - P.haze)
		Stage.facing(S, core, at - n * (R + 0.5), 0)
		core.set(max(P.core, 0.05), P.core > 0.06 and 0 or 1)
		Stage.facing(S, rays, at + n * (R * 0.6 + 1), P.rot * 0.15)
		rays.set(max(0.05, R * 9), 1 - (P.rays or 0))
		if paint or turnOf > 0 then local c = o.color(0.5, P.mix) glow.img[1].ImageColor3, rays.img[1].ImageColor3, rim.img[1].ImageColor3 = c, c, o.color(0.05, P.mix) end
	end
	function H.orbit(r, th, y) -- where something on its way around the hole is seen
		local P = H.P
		local turn = P.turn
		return lens(P.at + turn.XVector * (cos(th) * r) + turn.ZVector * (sin(th) * r) + turn.YVector * (y or 0), P.at, H.n, P.R)
	end
	return H
end

------------------------------------------------------------ actors
local R15 = {
	{ "R", "HumanoidRootPart", "LowerTorso", "Root" }, { "W", "LowerTorso", "UpperTorso", "Waist" }, { "N", "UpperTorso", "Head", "Neck" },
	{ "RS", "UpperTorso", "RightUpperArm", "RightShoulder" }, { "RE", "RightUpperArm", "RightLowerArm", "RightElbow" }, { "RW", "RightLowerArm", "RightHand", "RightWrist" },
	{ "LS", "UpperTorso", "LeftUpperArm", "LeftShoulder" }, { "LE", "LeftUpperArm", "LeftLowerArm", "LeftElbow" }, { "LW", "LeftLowerArm", "LeftHand", "LeftWrist" },
	{ "RH", "LowerTorso", "RightUpperLeg", "RightHip" }, { "RK", "RightUpperLeg", "RightLowerLeg", "RightKnee" }, { "RA", "RightLowerLeg", "RightFoot", "RightAnkle" },
	{ "LH", "LowerTorso", "LeftUpperLeg", "LeftHip" }, { "LK", "LeftUpperLeg", "LeftLowerLeg", "LeftKnee" }, { "LA", "LeftLowerLeg", "LeftFoot", "LeftAnkle" },
}
-- turns in degrees. Arms and legs: x up to the front, z outwards to the right. Elbow + bends, knee - bends, trunk + leans back. Y: how much lower the hips are
Stage.Hero = {
	ready = { R = { -4, 0, 0 }, W = { -6, 8, 0 }, N = { 6, -6, 0 }, RS = { 12, 0, 16 }, RE = { 34, 0, 0 }, LS = { 24, 0, -14 }, LE = { 46, 0, 0 }, RH = { -14, 0, 9 }, RK = { -14, 0, 0 }, LH = { 24, 0, -9 }, LK = { -26, 0, 0 }, Y = 0.22 },
	reach = { R = { 6, 0, 0 }, W = { 10, 12, 0 }, N = { 26, 8, 0 }, RS = { 168, 0, 12 }, RE = { 14, 0, 0 }, RW = { 24, 0, 0 }, LS = { -16, 0, -30 }, LE = { 26, 0, 0 }, RH = { -8, 0, 12 }, RK = { -8, 0, 0 }, LH = { 12, 0, -12 }, LK = { -14, 0, 0 }, Y = 0.1 },
	fist = { R = { -2, 14, 0 }, W = { 0, 18, 0 }, N = { 2, -18, 0 }, RS = { 96, 0, 34 }, RE = { 96, 0, 0 }, LS = { 10, 0, -30 }, LE = { 50, 0, 0 }, RH = { -12, 0, 12 }, RK = { -14, 0, 0 }, LH = { 20, 0, -12 }, LK = { -24, 0, 0 }, Y = 0.2 },
	wind = { R = { 10, -34, 0 }, W = { 14, -34, 0 }, N = { -4, 52, 0 }, RS = { -58, 0, 66 }, RE = { 74, 0, 0 }, LS = { 84, 0, -10 }, LE = { 12, 0, 0 }, RH = { -8, 0, 12 }, RK = { -34, 0, 0 }, LH = { 52, 0, -8 }, LK = { -44, 0, 0 }, Y = 0.38 },
	throw = { R = { -26, 34, 0 }, W = { -22, 30, 0 }, N = { 30, -44, 0 }, RS = { 112, 0, -16 }, RE = { 6, 0, 0 }, LS = { -46, 0, -36 }, LE = { 30, 0, 0 }, RH = { -40, 0, 8 }, RK = { -16, 0, 0 }, LH = { 58, 0, -6 }, LK = { -46, 0, 0 }, Y = 0.55 },
	wide = { R = { 4, 0, 0 }, W = { 8, 0, 0 }, N = { 16, 0, 0 }, RS = { 34, 0, 84 }, RE = { 22, 0, 0 }, RW = { 10, 0, 10 }, LS = { 34, 0, -84 }, LE = { 22, 0, 0 }, LW = { 10, 0, -10 }, RH = { 2, 0, 13 }, RK = { -6, 0, 0 }, LH = { 2, 0, -13 }, LK = { -6, 0, 0 }, Y = 0.12 },
	pull = { R = { -8, 0, 0 }, W = { -12, 0, 0 }, N = { 8, 0, 0 }, RS = { 86, 0, 8 }, RE = { 40, 0, 0 }, LS = { 86, 0, -8 }, LE = { 40, 0, 0 }, RH = { -18, 0, 11 }, RK = { -18, 0, 0 }, LH = { 32, 0, -11 }, LK = { -34, 0, 0 }, Y = 0.34 },
	brace = { R = { -20, 0, 0 }, W = { -14, 16, 0 }, N = { -8, 0, 0 }, RS = { 128, 0, -26 }, RE = { 84, 0, 0 }, LS = { -28, 0, -34 }, LE = { 20, 0, 0 }, RH = { -34, 0, 12 }, RK = { -14, 0, 0 }, LH = { 50, 0, -12 }, LK = { -50, 0, 0 }, Y = 0.5 },
	calm = { R = { 0, 0, 0 }, W = { 2, 0, 0 }, N = { 12, 0, 0 }, RS = { 4, 0, 10 }, RE = { 16, 0, 0 }, LS = { 4, 0, -10 }, LE = { 16, 0, 0 }, RH = { 0, 0, 7 }, RK = { -3, 0, 0 }, LH = { 0, 0, -7 }, LK = { -3, 0, 0 }, Y = 0.03 },
	kneel = { R = { -10, 0, 0 }, W = { -14, 0, 0 }, N = { 40, 0, 0 }, RS = { 26, 0, 12 }, RE = { 12, 0, 0 }, LS = { 40, 0, -8 }, LE = { 20, 0, 0 }, RH = { 4, 0, 8 }, RK = { -92, 0, 0 }, RA = { -24, 0, 0 }, LH = { 88, 0, -8 }, LK = { -84, 0, 0 }, Y = 0.95 },
	hung = { R = { 10, 0, 0 }, W = { 22, 0, 0 }, N = { 38, 0, 0 }, RS = { -34, 0, 46 }, RE = { 26, 0, 0 }, LS = { -34, 0, -46 }, LE = { 26, 0, 0 }, RH = { -14, 0, 8 }, RK = { -34, 0, 0 }, RA = { -30, 0, 0 }, LH = { 8, 0, -8 }, LK = { -52, 0, 0 }, LA = { -30, 0, 0 }, Y = 0 },
}
function Stage.blend(a, b, k)
	local out = {}
	for _, j in ipairs(R15) do
		local n = j[1]
		local p, q = a[n], b[n]
		out[n] = V3(p and p[1] or 0, p and p[2] or 0, p and p[3] or 0):Lerp(V3(q and q[1] or 0, q and q[2] or 0, q and q[3] or 0), k)
	end
	out.Y = (a.Y or 0) + ((b.Y or 0) - (a.Y or 0)) * k
	return out
end
function Stage.actor(model) -- a copy of a player that only moves when it is told to
	local root = model:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	hum.RequiresNeck, hum.BreakJointsOnDeath, hum.EvaluateStateMachine = false, false, false
	hum.DisplayDistanceType, hum.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
	local chain, ok = {}, true
	for _, j in ipairs(R15) do
		local a, b = model:FindFirstChild(j[2]), model:FindFirstChild(j[3])
		local p, q = a and a:FindFirstChild(j[4] .. "RigAttachment"), b and b:FindFirstChild(j[4] .. "RigAttachment")
		if not p or not q then ok = false break end
		chain[#chain + 1] = { j[1], a, b, p.CFrame, q.CFrame:Inverse() }
	end
	local Q = { model = model, root = root, stand = hum.HipHeight + root.Size.Y / 2 }
	if hum.HipHeight < 0.5 then Q.stand = 3 end
	if ok then
		local limb = { [root] = true }
		for _, c in ipairs(chain) do limb[c[3]] = true end
		for _, d in ipairs(model:GetDescendants()) do -- the joints go, what is worn stays welded
			if (d:IsA("JointInstance") and limb[d.Part0] and limb[d.Part1]) or d:IsA("AnimationConstraint") or d:IsA("BallSocketConstraint") or d:IsA("NoCollisionConstraint") then d:Destroy() end
		end
		for p in pairs(limb) do p.Anchored = true end
	else
		root.Anchored = true -- an old body: it can be moved, not posed
	end
	local size = root.Size.Y / 2 -- bigger and smaller avatars bend by the same amount
	function Q.set(cf, pose, mood) -- cf: where the feet stand. mood(name): extra turn in degrees
		local at = { [root] = cf * C(0, Q.stand - (pose and pose.Y or 0) * size, 0) }
		root.CFrame = at[root]
		if not ok then return end
		for _, c in ipairs(chain) do
			local v = pose and pose[c[1]] or Vector3.zero
			local m = mood and mood(c[1])
			if m then v += m end
			local w = at[c[2]] * c[4] * A(rad(v.X), rad(v.Y), rad(v.Z)) * c[5]
			at[c[3]] = w
			c[3].CFrame = w
		end
	end
	function Q.hand(side) local h = model:FindFirstChild(side == "L" and "LeftHand" or "RightHand") or root return (h.CFrame * C(0, -0.5, 0)).Position end
	return Q
end
function Stage.acting(keys) -- { { time, pose, ease }, ... } of an actor
	return function(t)
		local i = 1
		while keys[i + 1] and t >= keys[i + 1][1] do i += 1 end
		local a, b = keys[i], keys[i + 1]
		if not b then return Stage.blend(a[2], a[2], 0) end
		local k = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
		k = b[3] == "in" and k ^ 2.4 or b[3] == "out" and 1 - (1 - k) ^ 3 or b[3] == "back" and FX.back(k) or k * k * (3 - 2 * k)
		return Stage.blend(a[2], b[2], k)
	end
end
function Stage.twin(S, model, color) -- its reflection in the floor
	local src, dst, cfs = {}, {}, {}
	if S.low then return { step = function() end, hide = function() end } end
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local q = p:Clone()
			for _, d in ipairs(q:GetDescendants()) do if not d:IsA("DataModelMesh") then d:Destroy() end end
			if q:IsA("MeshPart") then q.TextureID = "" end
			q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow, q.Material, q.Color = true, false, false, false, false, Enum.Material.SmoothPlastic, color or rgb(0, 0, 0)
			if p.Material == Enum.Material.Neon then q.Material, q.Color = p.Material, p.Color end
			q.CFrame = AWAY
			q.Parent = FX.folder
			if FX.track then table.insert(FX.track, q) end
			src[#src + 1], dst[#dst + 1], cfs[#cfs + 1] = p, q, AWAY
		end
	end
	local T = {}
	function T.step()
		for i, p in ipairs(src) do cfs[i] = Stage.mirror(S.O, p.CFrame) end
		workspace:BulkMoveTo(dst, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	function T.hide() for i in ipairs(src) do cfs[i] = AWAY end workspace:BulkMoveTo(dst, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
	return T
end

------------------------------------------------------------ the blast
-- a big cloud that boils up out of a point. colors: hot, main, deep, dark
function Stage.cloud(S, at, n, radius, colors, seed)
	local r = Random.new(seed or 4)
	local puffs = {}
	n = S.count(n)
	for i = 1, n do
		local q = (i / n) ^ 0.6 -- the first ones sit in the middle and in front
		local a = i * 2.399 + r:NextNumber() * 0.5
		local p = FX.anchor(at)
		local g = Instance.new("BillboardGui")
		g.Size, g.LightInfluence, g.AlwaysOnTop, g.MaxDistance, g.ClipsDescendants, g.Brightness = UDim2.fromScale(1, 1), 0, false, 0, false, 1
		local l = Instance.new("ImageLabel")
		l.BackgroundTransparency, l.Size, l.Image, l.ImageTransparency, l.Rotation = 1, UDim2.fromScale(1, 1), FX.Tex.puff, 1, r:NextNumber() * 360
		l.Parent = g
		local grad = Instance.new("UIGradient")
		grad.Rotation = -math.deg(a) - l.Rotation
		grad.Parent = l
		g.Adornee, g.Parent = p, p
		puffs[i] = { p = p, g = g, l = l, grad = grad, a = a, q = q, s = 0.62 + r:NextNumber() * 0.5, spin = (r:NextNumber() - 0.5) * 24, lag = r:NextNumber() * 0.06, rot = l.Rotation }
	end
	local tick = 0
	local core = FX.disc("glow", C(at), 1, colors[1]:Lerp(colors[2], 0.45), { glow = 3, fade = 1 })
	return { set = function(k, fade, heat, squash) -- k: 0..1 how far it has grown, heat 1..0
		local n0 = (at - S.eye).Unit
		local right, up = S.cf.RightVector, S.cf.UpVector
		tick += 1
		Stage.facing(S, core, at - n0 * radius * 0.2, 0) -- light comes out of the middle as long as it is hot
		core.set(max(0.05, radius * 1.7 * min(1, k * 3)), 1 - (0.25 + 0.55 * heat) * (1 - fade))
		for i, f in ipairs(puffs) do
			local e = 1 - (1 - math.clamp((k - f.lag) / (1 - f.lag), 0, 1)) ^ 3.4
			local d = radius * f.q * (0.16 + 0.84 * e)
			local pos = at + right * cos(f.a) * d * 1.18 + up * (sin(f.a) * d * (squash or 0.86) + radius * 0.10 * k) + n0 * f.q * radius * 0.55
			f.p.CFrame = C(pos)
			local s = radius * (1.02 - 0.34 * f.q) * f.s * (0.12 + 0.88 * e) * 1.25
			f.g.Size = UDim2.fromScale(s, s)
			f.l.Rotation = f.rot + f.spin * k
			f.l.ImageTransparency = k <= 0 and 1 or min(1, fade + (1 - fade) * max(0, f.q - 0.8) * 0.5)
			if (i + tick) % 3 == 0 or tick < 3 then -- the side towards the middle glows
				local h = math.clamp(heat * 1.5 - f.q * 0.75, 0, 1)
				local inner = colors[2]:Lerp(colors[1], h):Lerp(colors[3], f.q * (1 - heat) * 0.7)
				local outer = colors[3]:Lerp(colors[2], h * 0.9):Lerp(colors[4], f.q * 0.65 * (1 - h))
				f.grad.Color = ColorSequence.new(inner, outer)
			end
		end
	end }
end
-- white ball of needles, crossed light and rings that run away. Call set with the seconds since the bang
function Stage.bang(S, at, size, color, pale)
	local ball, star, glow = FX.disc("needles", C(at), 1, WHITE, { glow = 6, fade = 1, z = 2 }), FX.disc("flare", C(at), 1, WHITE, { glow = 7, fade = 1, z = 3 }), FX.disc("glow", C(at), 1, color, { glow = 3, fade = 1 })
	local r1, r2, r3 = FX.disc("ring", C(at), 1, WHITE, { glow = 6, fade = 1, both = true }), FX.disc("ring", C(at), 1, pale, { glow = 5, fade = 1, both = true }), FX.disc("ring", C(at), 1, color, { glow = 4, fade = 1 })
	local tilt = A(rad(16), 0, rad(-13))
	return { set = function(t)
		if t < 0 then return end
		local e = 1 - (1 - min(1, t / 1.5)) ^ 4
		Stage.facing(S, ball, at, 0.4) ball.set(size * (0.4 + 1.35 * e), min(1, max(0, t - 0.10) / 0.62))
		Stage.facing(S, star, at, 0) star.set(size * (4.4 - 1.6 * e), min(1, t / 0.75))
		Stage.facing(S, glow, at, 0) glow.set(size * 5 * (0.6 + 0.4 * e), min(1, 0.15 + t / 1.5))
		r1.part.CFrame = C(at) * tilt r1.set(size * (0.8 + 6.2 * e), min(1, t / 1.0))
		r2.part.CFrame = C(at) * A(0, 0, rad(34)) * tilt r2.set(size * (0.6 + 4.6 * e), min(1, t / 0.85))
		Stage.facing(S, r3, at, 0) r3.set(size * (0.8 + 3.8 * e), min(1, t / 1.15))
	end }
end
function Stage.sparks(at, n, color, speed, life, size) -- long needles of light that shoot out and slow down
	FX.burst(at, n, { tex = "streak", color = color, size = { { 0, size }, { 0.5, size * 0.8 }, { 1, 0 } }, squash = { { 0, 5 }, { 1, 2.5 } }, life = { life * 0.5, life }, speed = { speed * 0.25, speed }, drag = 1.9, orient = "VelocityParallel", straight = true, glow = 5 })
end
-- the drawn frame: paper behind everybody, black strokes towards the middle. Only for a blink
function Stage.inkFrame(S, focus, behind, paper, stroke)
	local n = (focus - S.eye).Unit
	local dist = behind
	local p = S.eye + n * dist
	local size = dist * 4.4
	local back = FX.part(V3(size, size, 0.2), CFrame.lookAt(p + n * 0.6, S.eye), paper, true)
	local ink = S.ink
	ink.part.CFrame = CFrame.lookAt(p, S.eye) * A(-pi / 2, 0, 0)
	for _, i in ipairs(ink.img) do i.ImageColor3 = stroke end
	ink.set(dist * 4 * math.tan(rad(S.fov or 60) / 2), 0)
	return function() back:Destroy() ink.kill() end
end

------------------------------------------------------------ the glass at the end
local function tri3(a, b, c, color, thick) -- a flat triangle out of two wedges, returns { part, cframe } twice
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then c, a = a, c elseif acd > bcd and acd > abd then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = abs(ab:Dot(up))
	local out = {}
	for i, q in ipairs({ { ab, a, b, 1 }, { ac, a, c, -1 } }) do
		local w = Instance.new("WedgePart")
		w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow, w.Material = true, false, false, false, false, Enum.Material.SmoothPlastic
		w.Color, w.Reflectance, w.Size = color, 0.08, V3(thick, height, abs(q[1]:Dot(back)))
		out[i] = { w, CFrame.fromMatrix((q[2] + q[3]) / 2, right * q[4], up, back * q[4]) }
	end
	return out
end
-- grow: seconds until the cracks are everywhere, then swap() is called behind the closed glass, then it falls apart
function Stage.glass(o)
	local home = Instance.new("Folder")
	home.Name = "Glass"
	home.Parent = FX.folder
	local cam = workspace.CurrentCamera
	local Z = 5
	local h = math.tan(rad(o.fov or cam.FieldOfView) / 2) * Z
	local w = h * cam.ViewportSize.X / max(1, cam.ViewportSize.Y)
	local r = Random.new(o.seed or 3)
	local RINGS, SECT = { 0, 0.09, 0.25, 0.52, 0.98, 1.9 }, 12
	local mid = V3(w * 0.06, h * 0.1, 0)
	local pt, dirs, sum = {}, {}, 0
	for j = 1, SECT do sum += 0.45 + r:NextNumber() dirs[j] = sum end -- no two gaps are the same
	for i = 1, #RINGS do
		pt[i] = {}
		for j = 1, SECT do
			local a = dirs[j] / sum * 2 * pi + (i > 1 and i < #RINGS and (r:NextNumber() - 0.5) * 0.34 or 0)
			local q = RINGS[i] * (i > 1 and i < #RINGS and 0.76 + r:NextNumber() * 0.48 or 1)
			pt[i][j] = i == 1 and mid or mid + V3(cos(a) * q * w * 1.05, sin(a) * q * h * 1.25, 0)
		end
	end
	local lines, cells = {}, {}
	local function line(a, b, ring, thin)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Material, p.Color = true, false, false, false, false, Enum.Material.Neon, o.line
		local len = (b - a).Magnitude
		p.Size, p.CFrame = V3(0.018, 0.018, len), AWAY
		p.Parent = home
		lines[#lines + 1] = { p, CFrame.lookAt(a, b) + V3(0, 0, -Z + 0.05), (ring - 1) / (#RINGS - 1), len, thin or 1 }
	end
	for i = 1, #RINGS - 1 do
		for j = 1, SECT do
			local k = j % SECT + 1
			local a, b, c, d = pt[i][j], pt[i][k], pt[i + 1][k], pt[i + 1][j]
			local centre = (a + b + c + d) / 4
			local far = i / (#RINGS - 1)
			local col = o.color(far, r:NextNumber())
			local cell = { parts = {}, at = C(centre) + V3(0, 0, -Z), v = V3(centre.X * (0.7 + r:NextNumber() * 1.3), centre.Y * (0.6 + r:NextNumber()) + 0.8, 3.4 + r:NextNumber() * 3.4), spin = V3(r:NextNumber() - 0.5, r:NextNumber() - 0.5, r:NextNumber() - 0.5) * 7, lag = far * 0.22 + r:NextNumber() * 0.1 }
			for _, t in ipairs(i == 1 and { { mid, c, d } } or { { a, b, c }, { a, c, d } }) do
				if (t[2] - t[1]):Cross(t[3] - t[1]).Magnitude > 1e-4 then
					for _, q in ipairs(tri3(t[1] - centre, t[2] - centre, t[3] - centre, col, 0.03)) do cell.parts[#cell.parts + 1] = q end
				end
			end
			cells[#cells + 1] = cell
			if i > 1 and r:NextNumber() < 0.6 then line(d, c, i + 0.7, 0.7) end
			if i > 1 then line(a, d, i) else line(mid, d, 1) end
			if i > 1 and r:NextNumber() < 0.5 then line(a:Lerp(d, 0.3 + r:NextNumber() * 0.4), centre:Lerp(c, r:NextNumber() * 0.5), i + 0.5, 0.45) end -- a hair that runs off to the side
		end
	end
	local grow, broken = o.grow or 0.5, false
	FX.sound("shatter", nil, 0.35, 1.5)
	FX.run(grow + 1.35, function(_, t)
		local cf = o.camera()
		if t < grow then
			local k = t / grow
			for _, l in ipairs(lines) do
				local e = math.clamp((k - l[3] * 0.72) / 0.2, 0, 1)
				e = 1 - (1 - e) ^ 2
				l[1].CFrame = e > 0 and cf * l[2] * C(0, 0, -l[4] * e / 2) or AWAY
				if e > 0 then local s = (0.006 + 0.012 * (1 - e) + 0.004 * k) * l[5] l[1].Size = V3(s, s, l[4] * e) end
			end
			return
		end
		if not broken then
			broken = true
			for _, c in ipairs(cells) do for _, q in ipairs(c.parts) do q[1].CFrame = cf * c.at * q[2] q[1].Parent = home end end
			o.swap()
			FX.sound("shatter", nil, 0.9, 0.8) FX.sound("impact", nil, 0.6, 1)
			FX.shake(0.6)
			cf = o.camera()
		end
		local s = t - grow
		for _, l in ipairs(lines) do
			l[1].Transparency = min(1, s / 0.3)
			l[1].CFrame = s < 0.3 and cf * l[2] * C(0, 0, -l[4] / 2) or AWAY
		end
		local parts, cfs = {}, {}
		for _, c in ipairs(cells) do
			local q = max(0, s - c.lag)
			local at = c.at + c.v * q * (1 + q * 1.6) + V3(0, -6 * q * q, 0)
			local turn = cf * at * A(c.spin.X * q, c.spin.Y * q, c.spin.Z * q)
			local gone = at.Z > -0.4
			for _, p in ipairs(c.parts) do
				parts[#parts + 1], cfs[#cfs + 1] = p[1], gone and AWAY or turn * p[2]
				p[1].Transparency = min(0.6, q * 1.6) -- the picture in it goes out, what stays is glass
			end
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end, function() home:Destroy() end)
	return function() return broken end
end
return Stage
