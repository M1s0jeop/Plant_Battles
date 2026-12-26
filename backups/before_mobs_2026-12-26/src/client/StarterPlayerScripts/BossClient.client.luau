-- BossClient: everything you see and hear when a boss fights. The server (BossBrain) sends the name of a move, when it began and where;
-- the numbers come from BossMoves, so a circle on the ground is exactly as big as what will hit you.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local FX = require(RS:WaitForChild("BossFX"))
local Moves = require(RS:WaitForChild("BossMoves"))
local Cinema = require(RS:WaitForChild("BossCinema"))
local V3, rgb, A = Vector3.new, Color3.fromRGB, CFrame.Angles
local FLAT = V3(1, 0, 1)
local cos, sin, pi, rand = math.cos, math.sin, math.pi, math.random
local WHITE = rgb(255, 255, 255)
local INK = {
	-- ice lies on white snow: deep blue for everything on the ground, and only half the light
	Ice = { main = rgb(48, 156, 255), pale = rgb(150, 218, 255), deep = rgb(16, 72, 190), floor = rgb(12, 74, 214), heat = 0.45, smoke = rgb(170, 208, 244), bit = "chip", bitColor = rgb(214, 244, 255), mark = "sigil" },
	Void = { main = rgb(176, 84, 255), pale = rgb(236, 214, 255), deep = rgb(78, 22, 160), floor = rgb(176, 84, 255), heat = 1, smoke = rgb(58, 24, 96), bit = "debris", mark = "runes" },
}
local lp = Players.LocalPlayer
local function me()
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart"), hum, char
end
local function now() return workspace:GetServerTimeNow() end
local function gap(a, b) return ((a - b) * FLAT).Magnitude end
local function near(pos, range) local r = me() return r and (r.Position - pos).Magnitude < range end
local sight = RaycastParams.new()
sight.FilterType, sight.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace:WaitForChild("Map"):WaitForChild("WorldGeometry") }
local function ground(p) local r = workspace:Raycast(p + V3(0, 7, 0), V3(0, -24, 0), sight) return r and r.Position or p end
local function flat(p, up) return CFrame.new(p + V3(0, up or 0.2, 0)) end
local function face(p, dir) return CFrame.lookAt(p, p + dir) end

------------------------------------------------------------ pieces that many moves share
local function mark(pos, radius, kind, dur, quiet) -- the warning on the ground: fills up, and when it is full it hits
	local c = INK[kind]
	local edge = FX.disc("ring", flat(pos, 0.22), radius * 2.1, c.floor, { glow = 3 })
	local sig = FX.disc(c.mark, flat(pos, 0.26), radius * 1.9, c.floor, { glow = 2.4, fade = 1 })
	local fill = FX.disc("glow", flat(pos, 0.18), 0.5, c.floor, { glow = 2.4, fade = 0.25 })
	FX.run(dur, function(k, t)
		edge.set(radius * 2.1 * (1 + 0.5 * (1 - FX.out(math.min(1, t / 0.25)))), 1 - math.min(1, t / 0.15) * (0.8 + 0.2 * sin(t * 26)))
		sig.set(nil, quiet and 0.35 or 1 - math.min(0.9, t * 4), t * 90)
		fill.set(radius * 2.3 * k + 0.5, 0.45 - 0.3 * k)
	end, function() edge.kill() sig.kill() fill.kill() end)
end
local function wave(pos, color, from, to, dur, glow) -- a ring that runs outwards
	local d = FX.disc("ring", flat(pos, 0.35), from, color, { glow = glow or 4 })
	FX.run(dur, function(k) d.set(from + (to - from) * FX.out(k), k ^ 1.6) end, d.kill)
end
local function shell(pos, color, size, dur, from) -- a bubble of light that bursts open
	local b = FX.ball(1, pos, color, true, from or 0.35)
	FX.run(dur, function(k)
		local q = size * FX.out(k)
		b.Size, b.Transparency = V3(q, q, q), (from or 0.35) + (1 - (from or 0.35)) * k ^ 0.7
	end, function() b:Destroy() end)
end
local function cracks(pos, radius, color, dur)
	local p = FX.mesh("crack", flat(pos, 0.16) * A(0, rand() * 6, 0), 0.01, color, true)
	FX.run(dur, function(k, t)
		p.Transparency = math.clamp((k - 0.35) / 0.65, 0, 1)
	end, function() p:Destroy() end)
	local at = flat(pos, 0.16) * A(0, rand() * 6, 0)
	FX.run(0.22, function(k) FX.place(p, at, V3(radius / 9, 1, radius / 9) * math.max(0.02, FX.out(k))) end)
	return p
end
local function smoke(pos, kind, n, size, speed, up)
	local c = INK[kind]
	FX.burst(pos + V3(0, 1, 0), n, { tex = "smoke", color = c.smoke, size = { { 0, size * 0.4 }, { 0.3, size }, { 1, size * 1.5 } }, fade = { { 0, kind == "Ice" and 0.55 or 0.35 }, { 0.5, kind == "Ice" and 0.75 or 0.6 }, { 1, 1 } }, life = { 0.5, 1.1 }, speed = { speed * 0.4, speed }, spread = Vector2.new(82, 180), accel = V3(0, up or 5, 0), drag = 3.4, spin = { -70, 70 }, add = kind == "Ice" and 0.1 or 0, lit = kind == "Ice" and 0.5 or 0, glow = 1.5 })
end
local function sparks(pos, color, n, speed, size, life)
	FX.burst(pos, n, { tex = "streak", color = { WHITE, color }, size = { size or 1.6, 0 }, squash = { { 0, 2 }, { 1, 3 } }, life = { (life or 0.5) * 0.5, life or 0.5 }, speed = { speed * 0.4, speed }, drag = 3, orient = "VelocityParallel", straight = true, glow = 4 })
end
local function impact(pos, kind, radius, power) -- something big comes down
	local c = INK[kind]
	wave(pos, c.pale, radius * 0.4, radius * 2.9, 0.42, 5 * c.heat)
	wave(pos, c.floor, radius * 0.2, radius * 2.2, 0.6, 3)
	local g = FX.disc("glow", flat(pos, 0.3), radius * 3, c.floor, { glow = 4 * c.heat })
	FX.run(0.5, function(k) g.set(nil, k) end, g.kill)
	cracks(pos, radius, c.floor, 1.3)
	shell(pos + V3(0, 1, 0), c.pale, radius * 1.3, 0.24, 0.35 + 0.35 * (1 - c.heat))
	smoke(pos, kind, math.floor(6 + radius), radius * 0.55, radius * 3.4)
	sparks(pos + V3(0, 1, 0), c.main, 16 + math.floor(radius), radius * 6)
	FX.shatter(pos + V3(0, 0.5, 0), math.floor(5 + radius * 0.8), { mesh = c.bit, color = c.bitColor, size = 0.75, power = 24 + radius * 1.4, up = 0.9, from = radius * 0.4, life = 1 })
	FX.light(pos + V3(0, 4, 0), c.main, radius * 3.4, 6 * c.heat, 0.6)
	FX.flare(pos + V3(0, 2, 0), c.pale, radius * (0.6 + c.heat), 0.25)
	FX.shake(power, pos)
end
local function spike(pos, size, tilt, hold, quiet) -- ice that shoots out of the ground, but never over your own eyes
	local root = me()
	if size > 0.5 and (gap(pos, workspace.CurrentCamera.CFrame.Position) < 9 * size + 3 or root and gap(pos, root.Position) < 4) then return end
	local p = FX.mesh("iceSpike", CFrame.new(pos), 0.01)
	local at = CFrame.new(pos) * (tilt or CFrame.identity) * A(0, rand() * 6, 0)
	FX.run(0.17, function(k) FX.place(p, at * CFrame.new(0, -9 * size * (1 - FX.back(k)), 0), size) end)
	FX.after(hold, function()
		if not quiet then
			FX.shatter(pos + V3(0, 3 * size, 0), 4, { size = 0.6 * size + 0.25, power = 14, color = INK.Ice.bitColor, from = 1.5 * size, life = 0.7 })
		end
		FX.run(0.22, function(k) p.Transparency = k FX.place(p, at * CFrame.new(0, -5 * size * k, 0), size) end, function() p:Destroy() end)
	end)
	return p
end
local function claw(pos, size, turn, hold) -- a claw of the void grabbing upwards
	local p = FX.mesh("tendril", CFrame.new(pos), 0.01)
	FX.run(hold, function(k, t)
		local rise = FX.back(math.min(1, t / 0.2)) * (1 - FX.inn(math.clamp((k - 0.62) / 0.38, 0, 1)))
		FX.place(p, CFrame.new(pos) * A(0, turn, 0) * A(0, 0, math.rad(-14 + 26 * k)) * CFrame.new(0, -10 * size * (1 - rise), 0), V3(size, size * math.max(0.05, rise), size))
	end, function() p:Destroy() end)
end
local function slash(cf, radius, color, dur, turn, front) -- the crescent of a swing: colour behind, white in front
	for i = 1, 3 do
		local p = FX.mesh("slash", cf, 0.1, i == 2 and front or color, true, i == 3 and 0.55 or 0)
		FX.run(dur * (i == 3 and 1.5 or 1), function(k)
			local e = FX.out(k)
			FX.place(p, cf * A(0, turn * (0.95 - 1.7 * e), 0) * CFrame.new(0, i * 0.05, 0), radius / 10 * (i == 2 and 0.94 or i == 3 and 1.12 or 1) * (0.75 + 0.3 * e))
			p.Transparency = math.max(i == 3 and 0.55 or 0, (k - 0.35) / 0.65)
		end, function() p:Destroy() end)
	end
end

------------------------------------------------------------ one move at a time per boss
local current, looks = {}, {}
local function begin(model, t0, name)
	local kind = model:GetAttribute("BossKind")
	local c = { model = model, kind = kind, ink = INK[kind], M = Moves[kind], m = Moves[kind][name], root = model:FindFirstChild("HumanoidRootPart"), torso = model:FindFirstChild("Torso"), live = true, trash = {}, scope = { jobs = {} }, foot = model:GetAttribute("FootDrop") or 7, t0 = t0 }
	function c.at(t, fn)
		local wait = t - (now() - t0)
		if wait <= 0 then if wait > -0.3 then fn() end else task.delay(wait, function() if c.live then FX.within(c.scope, fn) end end) end
	end
	function c.hand(side) -- where a hand is right now
		local arm = model:FindFirstChild(side == "L" and "Left Arm" or "Right Arm")
		return arm and (arm.CFrame * CFrame.new(0, -4.3, 0)).Position or c.root.Position
	end
	function c.feet() return c.root.Position - V3(0, c.foot, 0) end
	function c.keep(p) c.trash[#c.trash + 1] = p return p end
	function c.stop()
		c.live = false
		for _, p in ipairs(c.trash) do FX.stopEmit(p, 1.5) end
	end
	return c
end
local function charge(c, side, dur, size) -- light gathering in a hand
	local a = c.keep(FX.anchor(c.hand(side)))
	FX.emitter(a, { tex = "streak", color = c.ink.main, size = { 0.2, size * 0.5 }, squash = 2, life = { 0.25, 0.4 }, speed = { size * 9, size * 11 }, shape = "Sphere", inward = true, surface = true, rate = 60, orient = "VelocityParallel", straight = true, glow = 4 })
	a.Size = V3(size, size, size) * 5
	FX.emitter(a, { tex = "glow", color = c.ink.main, size = size * 1.9, life = { 0.12, 0.12 }, rate = 30, locked = true, fade = 0.55, glow = 3, shape = "Sphere" }).Speed = NumberRange.new(0)
	local core = FX.anchor(a.Position)
	FX.emitter(core, { tex = "flare", color = c.ink.pale, size = { size, size * 1.6 }, life = { 0.12, 0.12 }, rate = 24, locked = true, fade = 0.2, spin = { 90, 90 }, glow = 4 })
	FX.run(dur, function() local p = c.hand(side) a.Position, core.Position = p, p end, function() FX.stopEmit(a, 0.5) FX.stopEmit(core, 0.3) end)
end
local function trailOn(c, side, dur)
	local set = looks[c.model]
	for _, t in ipairs(set and set.trails[side] or {}) do t.Enabled = true FX.after(dur, function() t.Enabled = false end) end
end

local SHOW = {}
local function swing(c, side)
	local s = side == "R" and 1 or -1
	FX.flare(c.hand(side), c.ink.pale, 5, 0.3)
	c.at(c.m.wind - 0.08, function()
		trailOn(c, side, 0.4)
		local look = c.root.CFrame.LookVector
		local p = c.root.Position + V3(0, 0.6, 0) + look * 1.5
		slash(face(p, look) * A(math.rad(-6), 0, math.rad(16 * s)), c.M.reach + 2.5, c.ink.main, 0.26, s, c.kind == "Ice" and c.ink.pale or WHITE)
		FX.sound("whoosh", p, 0.55, c.kind == "Ice" and 0.8 or 1.05)
		FX.after(0.07, function()
			sparks(p + look * 8, c.ink.main, 14, 40, 1.4, 0.4)
			if c.kind == "Ice" then FX.shatter(p + look * 8, 5, { size = 0.6, power = 22, color = c.ink.bitColor }) end
			FX.shake(0.32, p)
		end)
	end)
end
function SHOW.SwingR(c) swing(c, "R") end
function SHOW.SwingL(c) swing(c, "L") end
function SHOW.Slam(c)
	local at = ground(c.feet() + c.root.CFrame.LookVector * 6.5)
	mark(at, c.m.radius, c.kind, c.m.wind)
	charge(c, "R", c.m.wind, 1.2) charge(c, "L", c.m.wind, 1.2)
	c.at(c.m.wind, function()
		impact(at, c.kind, c.m.radius, 0.62)
		FX.sound("boom", at, 0.7, 1.1)
		for i = 1, 6 do
			local a = i / 6 * 6.283
			local p = at + V3(cos(a), 0, sin(a)) * 5.5
			if c.kind == "Ice" then spike(ground(p), 0.42, A(0, -a, 0) * A(0, 0, math.rad(-26)), 0.5) else claw(ground(p), 0.42, -a, 0.6) end
		end
	end)
end
function SHOW.Parried(c)
	local p = c.root.Position + c.root.CFrame.LookVector * 5
	FX.flare(p, WHITE, 14, 0.3) sparks(p, rgb(255, 226, 140), 26, 60) wave(c.feet(), WHITE, 3, 22, 0.35) FX.shake(0.4, p)
end
function SHOW.Roar(c)
	local far = near(c.root.Position, 75)
	FX.sound(c.kind == "Ice" and "roar" or "roar2", c.root, 0.9, c.kind == "Ice" and 0.8 or 0.72)
	Cinema.prepare(c.model)
	c.at(0.6, function()
		local head = c.model:FindFirstChild("Head")
		for i = 0, 3 do FX.after(i * 0.16, function() wave(c.feet(), i % 2 == 0 and c.ink.pale or c.ink.main, 4, 58, 0.7, 3) if head then shell(head.Position, c.ink.main, 22, 0.4, 0.8) end end) end
		smoke(c.feet(), c.kind, 18, 6, 46)
		sparks(c.root.Position, c.ink.main, 40, 80, 2.2, 0.8)
		FX.light(c.root, c.ink.main, 60, 5, 1)
		FX.shake(0.75, c.root.Position)
		if far then
			local r = FX.overlay("rush", c.ink.pale, 0.6, 3)
			FX.run(0.7, function(k, t) r.ImageTransparency = 0.6 + 0.4 * k r.Size = UDim2.fromScale(1.25 + 0.1 * sin(t * 50), 1.25) end, function() r:Destroy() end)
			FX.title(c.M.title, c.kind == "Ice" and "Warden of the frozen pit" or "He who drinks the stars", c.kind == "Ice" and c.ink.deep or c.ink.main, 2.6, 0.68)
		end
	end)
end

------------------------------------------------------------ the Colossus
function SHOW.Glacier(c, d)
	charge(c, "R", c.m.wind, 1.9)
	FX.sound("freeze", c.root, 0.8, 1)
	local long = c.m.count * c.m.step + 4
	for _, dir in ipairs(d.dirs) do -- frost creeping forward shows the line
		local q = FX.part(V3(c.m.width * 2, 0.08, 1), face(d.from, dir), c.ink.floor, true, nil, 0.7)
		local rim = {}
		for s = -1, 1, 2 do rim[#rim + 1] = { FX.part(V3(0.35, 0.12, 1), face(d.from, dir), c.ink.floor, true), s } end
		FX.run(c.m.wind + 0.15, function(k, t)
			local l = long * FX.out(math.min(1, t / (c.m.wind * 0.8)))
			q.Size, q.CFrame, q.Transparency = V3(c.m.width * 2, 0.08, l), face(d.from + V3(0, 0.2, 0), dir) * CFrame.new(0, 0, -l / 2), 0.6 - 0.15 * sin(t * 20)
			for _, r in ipairs(rim) do r[1].Size, r[1].CFrame = V3(0.35, 0.12, l), face(d.from + V3(0, 0.24, 0), dir) * CFrame.new(r[2] * c.m.width, 0, -l / 2) end
		end, function() q:Destroy() for _, r in ipairs(rim) do r[1]:Destroy() end end)
	end
	c.at(c.m.wind, function()
		c.firm = true
		local p = ground(d.from + d.dirs[1] * 4)
		impact(p, "Ice", 6, 0.6)
		FX.sound("boom2", p, 0.9, 1)
		for _, dir in ipairs(d.dirs) do
			for i = 1, c.m.count do
				FX.after(i * c.m.gap, function()
					local at = ground(d.from + dir * (4 + i * c.m.step) + V3(rand() - 0.5, 0, rand() - 0.5) * 2)
					local size = 0.5 + 0.55 * i / c.m.count
					spike(at, size, CFrame.lookAt(Vector3.zero, dir) * A(math.rad(-20 + rand() * 12), 0, math.rad((i % 2 * 2 - 1) * 12)), 0.75 + rand() * 0.25, i % 2 == 0)
					smoke(at, "Ice", 3, 4, 14)
					if i % 2 == 0 then sparks(at + V3(0, 2, 0), c.ink.main, 7, 34) FX.shatter(at, 3, { size = 0.7, power = 30, color = c.ink.bitColor }) end
					if i % 3 == 0 then FX.sound("shatter", at, 0.45, 1.2) FX.shake(0.4, at) end
					if i == c.m.count then wave(at, c.ink.pale, 4, 26, 0.4) FX.light(at + V3(0, 3, 0), c.ink.main, 26, 5, 0.5) end
				end)
			end
		end
	end)
end
function SHOW.Hail(c, spots)
	charge(c, "R", c.m.wind, 1.5) charge(c, "L", c.m.wind, 1.5)
	local mid = Vector3.zero
	for _, s in ipairs(spots) do mid += s[1] / #spots end
	local sky = mid + V3(0, 46, 0)
	c.at(c.m.wind - 0.15, function()
		c.firm = true
		FX.sound("freeze", mid, 0.9, 0.8)
		local last = spots[#spots][2] + c.m.fall - c.m.wind + 0.4
		local gate, halo = FX.disc("sigil", CFrame.new(sky), 1, c.ink.pale, { glow = 2.4, both = true }), FX.disc("glow", CFrame.new(sky + V3(0, 0.5, 0)), 1, c.ink.deep, { glow = 1.6, both = true })
		FX.run(last, function(k, t) -- a snowflake opens in the sky, the shards come out of it
			local q = math.min(FX.back(math.min(1, t / 0.45)), FX.smooth((last - t) / 0.35))
			gate.set(54 * math.max(0.01, q), 0.1, t * 50)
			halo.set(84 * math.max(0.01, q), 0.2)
		end, function() gate.kill() halo.kill() end)
	end)
	for n, s in ipairs(spots) do
		c.at(s[2], function()
			local at = s[1]
			mark(at, c.m.radius, "Ice", c.m.fall, true)
			local lean = CFrame.lookAt(sky + (at - sky) * FLAT * 0.55, at) * A(math.rad(90), 0, 0)
			local from, turn = lean.Position, rand() * 6
			local p = FX.mesh("iceShard", CFrame.new(from), 1.7)
			local a0, a1 = Instance.new("Attachment", p), Instance.new("Attachment", p)
			a0.Position, a1.Position = V3(1.2, 4, 0), V3(-1.2, 4, 0)
			local t = Instance.new("Trail")
			t.Attachment0, t.Attachment1, t.Lifetime, t.LightEmission, t.LightInfluence, t.Brightness, t.FaceCamera = a0, a1, 0.22, 1, 0, 3, true
			t.Color, t.Transparency, t.WidthScale = FX.cseq({ WHITE, c.ink.main }), FX.seq({ 0.1, 1 }), FX.seq({ 1, 0.2 })
			t.Parent = p
			local fall, hangs = c.m.fall, c.m.fall - 0.42
			FX.run(fall, function(_, q)
				local k = math.clamp((q - hangs) / 0.42, 0, 1)
				local grow = FX.back(math.min(1, q / 0.35))
				FX.place(p, lean.Rotation * A(0, turn + q * 3, 0) + from:Lerp(at + V3(0, 3.2, 0), k ^ 1.6), 1.7 * math.max(0.02, grow))
			end, function()
				impact(at, "Ice", c.m.radius, 0.45)
				FX.sound("shatter", at, 0.6, 0.9 + rand() * 0.3)
				if n % 3 == 1 then FX.sound("boom2", at, 0.5, 1.2) end
				t.Enabled = false
				FX.after(0.4 + rand() * 0.3, function() FX.shatter(p.Position, 7, { size = 0.9, power = 18, color = c.ink.bitColor }) p:Destroy() end)
			end)
		end)
	end
end
function SHOW.Leap(c, d)
	if not d.soft then mark(d.to, c.m.radius, "Ice", c.m.wind + c.m.air) end
	c.at(c.m.wind, function()
		c.firm = true
		local at = c.feet()
		cracks(at, 7, c.ink.main, 0.9) smoke(at, "Ice", 14, 5, 30) wave(at, c.ink.pale, 3, 22, 0.4)
		FX.shatter(at, 8, { size = 0.8, power = 34, color = c.ink.bitColor, from = 2 })
		FX.sound("whoosh", c.root, 0.7, 0.65) FX.shake(0.4, at)
		trailOn(c, "L", c.m.air) trailOn(c, "R", c.m.air)
		local a = FX.anchor(c.root.Position)
		FX.emitter(a, { tex = "smoke", color = c.ink.smoke, size = { 3, 5 }, fade = { 0.55, 1 }, life = { 0.4, 0.7 }, rate = 45, speed = { 1, 4 }, add = 0.4, lit = 0.4, glow = 1 })
		FX.emitter(a, { tex = "flake", color = WHITE, size = { 0.9, 0 }, life = { 0.5, 1 }, rate = 40, speed = { 4, 10 }, spin = { -200, 200 } })
		FX.run(c.m.air, function() a.Position = c.root.Position end, function() FX.stopEmit(a, 1.2) end)
	end)
	c.at(c.m.wind + c.m.air, function()
		impact(d.to, "Ice", c.m.radius * (d.soft and 0.7 or 1), d.soft and 0.6 or 0.95)
		FX.sound("boom", d.to, 0.95, 0.9)
		for i = 1, d.soft and 0 or 11 do
			local a = i / 11 * 6.283
			spike(ground(d.to + V3(cos(a), 0, sin(a)) * 8.6), 0.62 + (i % 2) * 0.22, A(0, -a, 0) * A(0, 0, math.rad(-38)), 0.7 + i % 3 * 0.1, i % 2 == 0)
		end
	end)
end
local function storm(c, centre, range, tex, dur, inward) -- things flying in towards the middle
	local a = c.keep(FX.part(V3(range, range * 0.7, range) * 2, centre + V3(0, 6, 0), WHITE, false, nil, 1))
	FX.emitter(a, { tex = "streak", color = { WHITE, c.ink.main }, size = { { 0, 0 }, { 0.3, 1.6 }, { 1, 0.4 } }, squash = 3, life = { 0.7, 1.1 }, speed = { inward * 0.7, inward }, shape = "Sphere", surface = true, inward = true, rate = 110, orient = "VelocityParallel", straight = true, glow = 3 })
	FX.emitter(a, { tex = tex, color = c.ink.pale, size = { 0.5, 0.9 }, life = { 1.2, 2.2 }, speed = { 4, 9 }, rate = 60, spin = { -120, 120 }, shape = "Box" })
	FX.after(dur, function() FX.stopEmit(a, 2) end)
	return a
end
function SHOW.AbsoluteZero(c, d)
	c.firm = true
	local m, at = c.m, d.centre
	local close = near(at, 95)
	if close then
		FX.tone(0.9, { tint = rgb(130, 170, 232), bright = -0.14, contrast = 0.3, sat = -0.1 })
		if d.lock then Cinema.lock(c, at, m) end
		FX.after(d.lock and 0.5 or 0.2, function() if c.live then FX.title(m.name, m.hint, c.ink.deep, m.lock - 0.3, d.lock and 0.8 or 0.68) end end)
	end
	FX.sound("swell", nil, close and 0.55 or 0, 1, m.blast)
	storm(c, at, 34, "flake", m.blast - 0.3, 34)
	local sig, rim, clockRing = FX.disc("sigil", flat(at, 0.24), 1, c.ink.main, { glow = 3 }), FX.disc("ring", flat(at, 0.3), 1, c.ink.pale, { glow = 3 }), FX.disc("glow", flat(at, 0.2), 1, c.ink.main, { glow = 2.4 })
	local inner = FX.disc("runes", flat(at, 0.28), 1, c.ink.pale, { glow = 2 })
	FX.run(m.blast, function(_, t)
		if not c.live then return end
		local open = FX.out(math.clamp((t - 0.3) / 1.1, 0, 1))
		local left = math.clamp((t - m.lock) / (m.blast - m.lock), 0, 1)
		local beat = 0.5 + 0.5 * sin(t * (6 + 16 * left))
		sig.set(m.radius * 1.9 * open + 0.1, 0.15 + 0.35 * beat * left, t * 22)
		inner.set(m.radius * 0.8 * open + 0.1, 0.3, -t * 40)
		rim.set(m.radius * 2.1 * open + 0.1, 0.1 + 0.4 * beat)
		clockRing.set(m.radius * 2.4 * left + 0.1, 0.35)
	end, function() sig.kill() rim.kill() clockRing.kill() inner.kill() end)
	c.at(0.2, function() charge(c, "L", 1.6, 2) charge(c, "R", 1.6, 2) end)
	local walls = {}
	for i, s in ipairs(d.spots) do
		c.at(m.rise - 0.12 + i * 0.05, function()
			local p = FX.mesh("icePillar", CFrame.new(s), 1)
			walls[#walls + 1] = p
			local turn = A(0, rand() * 6, 0)
			FX.run(0.5, function(k) FX.place(p, CFrame.new(s + V3(0, -10 * (1 - FX.back(k)), 0)) * turn) end)
			cracks(s, 5, c.ink.main, 1) smoke(s, "Ice", 8, 4, 18) FX.shatter(s, 5, { size = 0.8, power = 26, color = c.ink.bitColor, from = 2.4 })
			if i % 2 == 1 then FX.sound("freeze", s, 0.7, 1.1) end
			FX.shake(0.4, s)
		end)
	end
	c.at(1.95, function() -- a frozen star grows over its hands
		FX.sound("roar", c.root, 0.8, 0.7)
		impact(at, "Ice", 12, 0.8)
		local star = at + V3(0, 23.5, 0)
		local pillar = FX.beam(star, at + V3(0, 74, 0), "ribbon", { c.ink.pale, c.ink.main }, 5, 16, { glow = 1.6, speed = 2.5, fade = { 0.25, 0.9 } })
		local big, small, haze = FX.disc("flake", CFrame.new(star), 0.1, c.ink.pale, { glow = 2.4, both = true }), FX.disc("sigil", CFrame.new(star), 0.1, c.ink.main, { glow = 2.4, both = true }), FX.disc("glow", CFrame.new(star), 0.1, c.ink.main, { glow = 2, both = true, fade = 0.2 })
		local core, shards = FX.mesh("iceShard", CFrame.new(star), 0.01, rgb(214, 242, 255), true), {}
		for i = 1, 9 do shards[i] = FX.mesh("iceShard", CFrame.new(star), 0.01) end
		local span = m.blast - 1.95
		FX.run(span, function(k, t)
			local shut = 1 - FX.inn(math.clamp((t - span + 0.4) / 0.4, 0, 1)) -- draws itself together just before the blast
			local g = FX.back(math.min(1, t / 0.6)) * (0.8 + 0.6 * k) * (0.12 + 0.88 * shut)
			local face3 = CFrame.lookAt(star, workspace.CurrentCamera.CFrame.Position) * A(pi / 2, 0, 0)
			big.part.CFrame, small.part.CFrame, haze.part.CFrame = face3 + (star - workspace.CurrentCamera.CFrame.Position).Unit * 1.5, face3 + (star - workspace.CurrentCamera.CFrame.Position).Unit * 2, face3 + (star - workspace.CurrentCamera.CFrame.Position).Unit * 3
			big.set(15 * g, nil, t * 60) small.set(20 * g, 0.2, -t * 40) haze.set(30 * g * (1 + 0.06 * sin(t * 24)))
			FX.place(core, CFrame.new(star) * A(t * 2, t * 3, 0), 0.6 * g + 0.01)
			for i, p in ipairs(shards) do
				local a = i / 9 * 6.283 + t * (2 + 3 * k)
				local cf = CFrame.new(star) * A(0.4, 0, 0.25 * (i % 3 - 1)) * V3(cos(a) * 9 * g, sin(a * 2 + i) * 0.8, sin(a) * 9 * g)
				FX.place(p, CFrame.lookAt(cf, star) * A(-pi / 2, 0, 0), (0.3 + i % 3 * 0.09) * math.min(1, g) + 0.01)
			end
			pillar.beam.Width0 = 5 * g
		end, function() pillar.kill() big.kill() small.kill() haze.kill() core:Destroy() for _, p in ipairs(shards) do p:Destroy() end end)
		local sky = FX.disc("galaxy", CFrame.new(at + V3(0, 62, 0)), 1, rgb(150, 220, 255), { glow = 1.6, both = true })
		FX.run(m.blast - 1.95 + 0.5, function(k, t) sky.set(120 * FX.out(math.min(1, t / 1.4)) + 0.1, 0.25 + 0.75 * FX.inn(k), -t * 26) end, sky.kill)
		for i = 0, 2 do -- wreaths of frost circling it
			FX.ribbon(function(t) local a, r = t * (3.2 + i * 0.5) + i * 2.1, 9 + i * 2.5 return at + V3(cos(a) * r, 8 + i * 3 + sin(a * 1.3) * 3, sin(a) * r) end, m.blast - 2, { WHITE, c.ink.main }, 0.9, 0.55)
		end
	end)
	c.at(m.blast - 0.45, function() if close then FX.sound("reverse", nil, 0.7) end end)
	c.at(m.blast, function()
		if close then
			FX.flash(rgb(200, 232, 255), 0.6, 0.2)
			FX.tone(1.6)
			FX.edge("frost", WHITE, 2.4, 0.7)
		end
		FX.sound("boom", at, 1, 0.75) FX.sound("shatter", at, 1, 0.7) FX.sound("impact", at, 0.8)
		impact(at, "Ice", 20, 1.2)
		shell(at + V3(0, 3, 0), c.ink.main, m.radius * 2.1, 0.55, 0.45) shell(at + V3(0, 3, 0), c.ink.pale, m.radius * 1.2, 0.35, 0.3)
		for i = 0, 2 do FX.after(i * 0.09, function() wave(at, i == 1 and c.ink.floor or WHITE, 10, m.radius * 2.6, 0.65, 5) end) end
		for ring = 1, 5 do -- a field of ice runs outwards
			FX.after(ring * 0.055, function()
				local r, n = ring * 6.1, 4 + ring * 3
				for i = 1, n do
					local a = (i + ring % 2 * 0.5) / n * 6.283
					local s = at + V3(cos(a), 0, sin(a)) * (r + rand() * 1.5)
					spike(ground(s), 0.55 + 0.13 * ring + rand() * 0.2, A(0, -a, 0) * A(0, 0, math.rad(-24 - rand() * 14)), 1.2 + ring * 0.08 + rand() * 0.3, (i + ring) % 4 ~= 0)
				end
			end)
		end
		FX.after(0.16, function()
			for _, p in ipairs(walls) do FX.shatter(p.Position, 9, { size = 1.3, power = 34, color = c.ink.bitColor, from = 2.4 }) p:Destroy() end
		end)
		local snow = FX.part(V3(70, 1, 70), at + V3(0, 26, 0), WHITE, false, nil, 1)
		FX.emitter(snow, { tex = "flake", color = WHITE, size = { 0.7, 0.5 }, life = { 3, 4 }, speed = { 5, 9 }, spread = 14, face = Enum.NormalId.Bottom, rate = 90, spin = { -90, 90 }, shape = "Box" })
		FX.after(2, function() FX.stopEmit(snow, 4) end)
	end)
	c.at(0, function() c.trash[#c.trash + 1] = FX.anchor(at) end)
	c.over = function() for _, p in ipairs(walls) do p:Destroy() end if close then FX.tone(0.6) end end
end

------------------------------------------------------------ Malakor
function SHOW.WaveCast(c)
	charge(c, "R", c.M.Wave.wind, 1.6)
	c.at(c.M.Wave.wind, function() charge(c, "L", c.M.Wave.second, 1.6) end)
end
function SHOW.Wave(c, d)
	local m = c.M.Wave
	local cf = face(d.from + V3(0, 3.6, 0), d.dir) * A(0, 0, math.rad(d.tilt))
	FX.sound("whoosh", cf.Position, 0.7, 1.15)
	FX.shake(0.35, cf.Position)
	trailOn(c, d.tilt > 0 and "R" or "L", 0.4)
	local parts = {}
	for i = 1, 3 do parts[i] = FX.mesh("slash", cf, 0.5, i == 2 and WHITE or i == 1 and c.ink.main or rgb(20, 6, 40), true, i == 3 and 0.15 or 0) end
	local glow = FX.disc("glow", CFrame.new(d.from + V3(0, 0.25, 0)), m.width * 3, c.ink.main, { glow = 3, fade = 0.25 })
	local a = FX.part(V3(m.width * 1.8, 1, 1), cf, WHITE, false, nil, 1)
	FX.emitter(a, { tex = "smoke", color = c.ink.smoke, size = { 2.4, 4 }, fade = { 0.3, 1 }, life = { 0.3, 0.6 }, rate = 70, speed = { 0, 3 }, add = 0, glow = 1, shape = "Box" })
	FX.emitter(a, { tex = "glow", color = { WHITE, c.ink.main }, size = { 0.9, 0 }, life = { 0.3, 0.7 }, rate = 70, speed = { 2, 8 }, shape = "Box", glow = 4 })
	local mark0 = 0
	FX.run(m.range / m.speed, function(k, t)
		local p = cf + d.dir * (3 + t * m.speed)
		local fade = math.clamp((k - 0.85) / 0.15, 0, 1)
		for i, q in ipairs(parts) do FX.place(q, p * CFrame.new(0, (i - 2) * 0.12, m.width - (i == 3 and -1.2 or 0)), m.width / 8.5 * (i == 2 and 0.9 or i == 3 and 1.18 or 1)) q.Transparency = math.max(i == 3 and 0.15 or 0, fade) end
		a.CFrame = p
		local g = d.from + d.dir * (3 + t * m.speed)
		glow.part.CFrame = flat(g, 0.25)
		if t > mark0 then -- a burning cut in the ground
			mark0 = t + 0.045
			local cut = FX.part(V3(0.5, 0.06, 4), face(ground(g) + V3(0, 0.14, 0), d.dir), c.ink.main, true)
			FX.run(0.7, function(q) cut.Transparency = q cut.Size = V3(0.5 * (1 - q), 0.06, 4) end, function() cut:Destroy() end)
		end
	end, function() for _, q in ipairs(parts) do q:Destroy() end glow.kill() FX.stopEmit(a, 0.7) end)
end
function SHOW.RiftCast(c)
	charge(c, "R", c.M.Rifts.len - 0.3, 1.5)
	FX.sound("drone", c.root, 0.5, 1.2, 2.2)
end
function SHOW.Rift(c, pos)
	local m = c.M.Rifts
	mark(pos, m.radius, "Void", m.fuse)
	local hole = FX.disc("glow", flat(pos, 0.2), 0.5, rgb(6, 1, 14), { glow = 2 })
	FX.run(m.fuse + 0.7, function(k, t) hole.set(m.radius * 2.6 * math.min(FX.out(math.min(1, t / 0.5)), (1 - k) * 4) + 0.05, 0.1, t * 260) end, hole.kill)
	local a = FX.part(V3(m.radius * 1.5, 0.5, m.radius * 1.5), pos, WHITE, false, nil, 1)
	FX.emitter(a, { tex = "streak", color = c.ink.main, size = { 1.2, 0 }, squash = 3, life = { 0.3, 0.6 }, speed = { 14, 26 }, spread = 4, face = Enum.NormalId.Top, rate = 45, orient = "VelocityParallel", straight = true, shape = "Box", glow = 4 })
	FX.after(m.fuse, function()
		FX.stopEmit(a, 1)
		impact(pos, "Void", m.radius, 0.5)
		FX.sound("boom2", pos, 0.7, 1.15)
		for i = 1, 5 do local q = i / 5 * 6.283 + rand() claw(pos + V3(cos(q), 0, sin(q)) * 3.6, 0.62 + rand() * 0.25, -q, 0.75) end
		local ray = FX.part(V3(26, 3, 3), CFrame.new(pos + V3(0, 13, 0)) * A(0, 0, pi / 2), c.ink.main, true, Enum.PartType.Cylinder, 0.2)
		FX.run(0.3, function(k) ray.Size = V3(26, 4 * (1 - k), 4 * (1 - k)) ray.Transparency = 0.2 + 0.8 * k end, function() ray:Destroy() end)
	end)
end
local volley = {}
function SHOW.Stars(c, d)
	local m = c.m
	FX.sound("swell", c.root, 0.5, 1.6, 1.6)
	local set = {}
	volley[d.id] = set
	for i = 1, m.count do
		c.at((i - 1) * 0.08, function() -- the stars light up along the halo
			local a = (i - 0.5) / m.count * pi
			local size = 1.7
			local core, dark = FX.ball(0.1, c.root.Position, WHITE), FX.anchor(c.root.Position)
			local s = { core = core, at = dark }
			set[i] = s
			FX.emitter(dark, { tex = "flare", color = c.ink.main, size = { 4.6, 3.4 }, life = { 0.14, 0.14 }, rate = 26, locked = true, fade = 0.15, spin = { 200, 200 }, glow = 4, z = 0.5 })
			FX.emitter(dark, { tex = "glow", color = c.ink.main, size = 5.5, life = { 0.15, 0.15 }, rate = 20, locked = true, fade = 0.5, glow = 3 })
			local a0, a1 = Instance.new("Attachment", core), Instance.new("Attachment", core)
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1, tr.Lifetime, tr.LightEmission, tr.LightInfluence, tr.Brightness, tr.FaceCamera, tr.MinLength = a0, a1, 0.3, 1, 0, 1.6, true, 0.05
			tr.Color, tr.Transparency, tr.WidthScale = FX.cseq({ c.ink.pale, c.ink.main, c.ink.deep }), FX.seq({ 0.1, 1 }), FX.seq({ 1, 0 })
			tr.Parent = core
			a0.Position, a1.Position = V3(0, size * 0.27, 0), V3(0, -size * 0.27, 0)
			local go = m.wind + (i - 1) * m.gap - (i - 1) * 0.08
			local pos, vel
			s.job = FX.run(go + m.life, function(_, t, dt)
				local q = size * FX.back(math.min(1, t / 0.3))
				core.Size = V3(q, q, q)
				local cf = c.root.CFrame
				if t < go then
					pos = (cf * CFrame.new(cos(a) * 7, 5 + sin(a) * 6 + sin(t * 5 + i) * 0.3, 2.5)).Position
				else
					if not vel then
						vel = cf:VectorToWorldSpace(V3(cos(a) * 0.7, sin(a) * 0.5 + 0.15, -1)).Unit
						FX.sound("pass", pos, 0.35, 1.4 + i * 0.05) FX.flare(pos, WHITE, 7, 0.2)
					end
					if d.target.Parent and t - go < 1.7 then vel = vel:Lerp((d.target.Position - pos).Unit, math.min(1, m.turn * dt * (1 + (t - go) * 1.6))).Unit end
					pos += vel * m.speed * dt
				end
				core.CFrame = face(pos, vel or cf.LookVector)
				dark.Position = pos
			end, function() core.Transparency = 1 FX.gone(core, 0.5) FX.stopEmit(dark, 0.3) set[i] = nil end)
		end)
	end
end
function SHOW.StarHit(c, d)
	local s = volley[d.id] and volley[d.id][d.i]
	if s then s.job.stop = true end
	shell(d.at, c.ink.main, 9, 0.28) sparks(d.at, c.ink.main, 14, 44) FX.light(d.at, c.ink.main, 20, 5, 0.3) FX.shake(0.25, d.at)
	FX.sound("boom2", d.at, 0.4, 1.6)
end
local function implode(c, pos, dur) -- space folding into a point
	local a = FX.part(V3(22, 22, 22), pos, WHITE, false, nil, 1)
	FX.emitter(a, { tex = "streak", color = { c.ink.main, WHITE }, size = { 0.4, 2 }, squash = 3, life = { 0.2, 0.32 }, speed = { 34, 40 }, shape = "Sphere", surface = true, inward = true, rate = 220, orient = "VelocityParallel", straight = true, glow = 4 })
	FX.after(dur, function() FX.stopEmit(a, 0.4) end)
end
local function hole(pos, size, dur, tilt) -- a small black hole that opens and shuts
	local b = FX.ball(0.1, pos, rgb(0, 0, 0))
	local d = FX.disc("disc", CFrame.new(pos) * (tilt or A(0.4, 0, 0.3)), 0.1, WHITE, { glow = 3, both = true })
	local f = FX.disc("disc", CFrame.lookAt(pos, workspace.CurrentCamera.CFrame.Position) * A(pi / 2, 0, 0), 0.1, WHITE, { glow = 2.4, both = true, fade = 0.3 })
	FX.run(dur, function(k, t)
		local q = math.max(0.02, sin(math.min(1, k * 1.02) * pi) ^ 0.6) * size
		b.Size = V3(q, q, q)
		d.set(q * 3.6, nil, t * 420) f.set(q * 2.5, nil, -t * 300)
	end, function() b:Destroy() d.kill() f.kill() end)
end
function SHOW.BlinkOut(c)
	local m = c.M.Blink
	implode(c, c.root.Position, m.out - 0.1)
	FX.sound("reverse", c.root, 0.7, 1.2)
	c.at(m.out - 0.3, function() c.firm = true hole(c.root.Position + V3(0, 1, 0), 9, 0.75) end)
	c.at(m.out - 0.04, function()
		local set = looks[c.model]
		if set then set.hidden = true end
		smoke(c.feet(), "Void", 16, 6, 24) sparks(c.root.Position, c.ink.main, 24, 60) FX.shake(0.3, c.root.Position)
	end)
	FX.after(m.out + m.gone + 0.6, function() local set = looks[c.model] if set then set.hidden = false end end) -- never stays away
end
function SHOW.BlinkIn(c, d)
	local m = c.M.Blink
	c.firm = true
	local p = d.at + V3(0, c.foot + 1, 0)
	if not d.soft then mark(d.at, m.radius, "Void", m.gone + m.slam) end
	hole(p, 10, m.gone + 0.35)
	c.at(m.gone - 0.05, function()
		local set = looks[c.model]
		if set then set.hidden = false end
		sparks(p, c.ink.main, 30, 60) smoke(d.at, "Void", 12, 5, 20) wave(d.at, c.ink.main, 3, 24, 0.4) FX.sound("whoosh", p, 0.7, 0.8)
	end)
	if d.soft then return end
	c.at(m.gone + 0.05, function() charge(c, "R", m.slam, 1.8) charge(c, "L", m.slam, 1.8) end)
	c.at(m.gone + m.slam, function()
		if not c.model.Parent or c.model:GetAttribute("Act") ~= "BlinkSlam" then return end
		impact(d.at, "Void", m.radius, 0.85) FX.sound("boom", d.at, 0.9, 1)
		for i = 1, 9 do local a = i / 9 * 6.283 claw(ground(d.at + V3(cos(a), 0, sin(a)) * 7.4), 0.7, -a, 0.7) end
	end)
end
function SHOW.EventHorizon(c, d)
	c.firm = true
	local m, at = c.m, d.centre
	local top = at + V3(0, m.height, 0)
	local close = near(at, 95)
	if close then
		FX.tone(1, { tint = rgb(206, 178, 255), bright = -0.14, contrast = 0.32, sat = -0.2 })
		if d.lock then Cinema.lock(c, at, m) end
		FX.after(d.lock and 0.5 or 0.2, function() if c.live then FX.title(m.name, m.hint, c.ink.main, m.lock - 0.3, d.lock and 0.8 or 0.68) end end)
		FX.sound("drone", nil, 0.7, 0.8, m.blast)
		FX.sound("swell", nil, 0.5, 0.9, m.blast)
	end
	c.at(0.1, function() charge(c, "L", 1.7, 2.2) charge(c, "R", 1.7, 2.2) end)
	-- the floor breaks open
	local net = { FX.mesh("crack", flat(at, 0.16), 0.01, c.ink.main, true), FX.mesh("crack", flat(at, 0.2), 0.01, c.ink.pale, true) }
	local runes, rim = FX.disc("runes", flat(at, 0.3), 1, c.ink.main, { glow = 2.4 }), FX.disc("ring", flat(at, 0.34), 1, c.ink.main, { glow = 2.4 })
	FX.run(m.blast + 0.5, function(k, t)
		local open = FX.out(math.clamp((t - 0.5) / 1.4, 0, 1))
		local shut = math.clamp((t - m.blast) / 0.5, 0, 1)
		for i, p in ipairs(net) do
			local s = m.radius / 9.4 * open * (i == 1 and 1 or 0.55) + 0.01
			FX.place(p, flat(at, 0.12 + i * 0.05) * A(0, i * 1.1, 0), V3(s, 1, s))
			p.Color = c.ink.deep:Lerp(c.ink.pale, 0.45 + 0.35 * sin(t * 5 + i))
			p.Transparency = shut
		end
		local beat = 0.5 + 0.5 * sin(t * (5 + 14 * math.max(0, k - 0.45)))
		runes.set(m.radius * 1.5 * open + 0.1, math.max(0.25, shut), -t * 30)
		rim.set(m.radius * 2.1 * open + 0.1, math.max(0.1 + 0.4 * beat, shut))
	end, function() for _, p in ipairs(net) do p:Destroy() end runes.kill() rim.kill() end)
	storm(c, at + V3(0, 6, 0), 38, "glow", m.blast - 0.5, 40)
	c.at(1.5, function() for i = 0, 5 do FX.after(i * 0.09, function() FX.bolt(c.hand(i % 2 == 0 and "L" or "R"), top, c.ink.pale, 3.4, 0.3) end) end end)
	-- the black hole
	c.at(1.9, function()
		FX.sound("roar2", c.root, 0.8, 0.6) FX.sound("impact", at, 0.9)
		FX.shake(0.9, at) sparks(top, c.ink.main, 60, 110, 3, 0.8) shell(top, c.ink.pale, 46, 0.5) wave(at, c.ink.main, 6, 70, 0.8)
		if close then FX.flash(rgb(214, 180, 255), 0.35, 0.45) end
		local size, span = 12, m.blast - 1.9
		local ball = FX.ball(0.1, top, rgb(0, 0, 0))
		local discs = {
			{ FX.disc("disc", CFrame.new(top) * A(math.rad(17), 0, math.rad(8)), 0.1, WHITE, { glow = 3.4, both = true }), 4.1, 300 },
			{ FX.disc("galaxy", CFrame.new(top) * A(math.rad(17), 0, math.rad(8)) * CFrame.new(0, -0.2, 0), 0.1, rgb(220, 190, 255), { glow = 1.8, both = true, fade = 0.2 }), 7.4, 90 },
			{ FX.disc("glow", CFrame.new(top), 0.1, c.ink.main, { glow = 2, both = true, fade = 0.3 }), 6 },
		}
		local lens = FX.disc("disc", CFrame.new(top), 0.1, WHITE, { glow = 2.8, both = true, fade = 0.1 }) -- light bent over the top: always faces you
		local lamp = Instance.new("PointLight", ball)
		lamp.Color, lamp.Range, lamp.Brightness = c.ink.main, 60, 4
		FX.run(span, function(_, t)
			local grow = FX.back(math.min(1, t / 0.6)) * (1 + 0.25 * math.min(1, t / span))
			local shut = 1 - FX.inn(math.clamp((t - (span - 0.42)) / 0.42, 0, 1))
			local q = math.max(0.02, size * grow * shut * (1 + 0.03 * sin(t * 19)))
			ball.Size = V3(q, q, q)
			local rush = 1 + t / span * 1.6
			for _, x in ipairs(discs) do x[1].set(q * x[2], nil, x[3] and t * x[3] * rush) end
			discs[3][1].part.CFrame = CFrame.lookAt(top, workspace.CurrentCamera.CFrame.Position) * A(pi / 2, 0, 0) + (top - workspace.CurrentCamera.CFrame.Position).Unit * 4
			lens.part.CFrame = CFrame.lookAt(top, workspace.CurrentCamera.CFrame.Position) * A(pi / 2, 0, 0) + (top - workspace.CurrentCamera.CFrame.Position).Unit * 2
			lens.set(q * 2.35, nil, -t * 160 * rush)
			lamp.Brightness = 4 + sin(t * 23)
		end, function() ball:Destroy() lens.kill() for _, x in ipairs(discs) do x[1].kill() end end)
		for i = 0, 5 do -- ribbons winding into it
			local tilt = A(rand() * 0.9 - 0.45 + 0.3, i * 1.05, rand() * 0.7 - 0.35)
			local speed, dir = 2.6 + rand() * 1.4, i % 2 == 0 and 1 or 0.8
			FX.ribbon(function(t)
				local k = t % 2.2 / 2.2
				local r, a = 32 * (1 - k) ^ 1.3 + 7, i * 1.3 + t * speed * dir * (1 + k)
				return top + tilt * V3(cos(a) * r, sin(a * 2) * 1.2, sin(a) * r)
			end, span - 0.4, i % 3 == 0 and { WHITE, c.ink.main } or { c.ink.pale, c.ink.main, c.ink.deep }, 0.5 + (i % 3) * 0.35, 0.6, { glow = 3 })
		end
		for i = 1, 26 do -- stones tear loose and spiral up
			local a0, r0, s = rand() * 6.283, 8 + rand() * 24, 0.6 + rand() * 1.5
			local start, wait, turn = ground(at + V3(cos(a0), 0, sin(a0)) * r0), rand() * 1.2, V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 6
			local p = FX.mesh("debris", CFrame.new(start - V3(0, 3, 0)), s)
			local life = span - 0.1 - wait
			FX.after(wait, function()
				FX.run(life, function(k, t)
					local up = FX.smooth(k * 1.1)
					local r, a = r0 * (1 - k ^ 2.4 * 0.95), a0 + t * (0.35 + k * 2.2)
					FX.place(p, CFrame.new(at.X + cos(a) * r, start.Y + (m.height) * up * (0.35 + 0.65 * k ^ 1.4) + sin(t * 2 + i) * 0.5, at.Z + sin(a) * r) * A(turn.X * t, turn.Y * t, turn.Z * t), s * (1 - k ^ 5))
				end, function() p:Destroy() end)
			end)
		end
	end)
	-- it drags you in. Players move themselves, so this happens here
	c.at(m.lock, function()
		local veil = close and FX.overlay("veil", rgb(22, 6, 40), 1, 3)
		local rush = close and FX.overlay("rush", c.ink.main, 1, 2)
		FX.run(m.blast - 0.35 - m.lock, function(k, t, dt)
			local root, _, char = me()
			if veil then veil.ImageTransparency, rush.ImageTransparency, rush.Size = 0.4 - 0.3 * k, 0.9 - 0.25 * k, UDim2.fromScale(1.3 + 0.12 * sin(t * 40), 1.3) end
			if not root or not c.live or gap(root.Position, at) > 58 or char:GetAttribute("CombatInvuln") or root.Anchored then return end
			local v = (at - root.Position) * FLAT
			if v.Magnitude < 2.5 then return end
			local step = v.Unit * m.pull * (0.75 + 0.35 * k) * dt
			if not workspace:Raycast(root.Position, v.Unit * 2.4, sight) then root.CFrame += step end
			FX.shake(0.16 + 0.14 * k)
		end, function() if veil then veil:Destroy() rush:Destroy() end end)
	end)
	c.at(m.blast - 0.42, function()
		if close then
			FX.sound("reverse", nil, 0.9, 0.9)
			FX.tone(0.25, { tint = rgb(235, 225, 255), contrast = 0.9, sat = -1, bright = -0.05 })
			local ink = FX.overlay("ink", WHITE, 1, 6)
			ink.SizeConstraint = Enum.SizeConstraint.RelativeXX
			FX.run(0.42, function(k) ink.ImageTransparency = 1 - 0.75 * FX.inn(k) ink.Size, ink.Rotation = UDim2.fromScale(3.4 - 2.4 * k, 3.4 - 2.4 * k), k * 160 end, function() ink:Destroy() end)
		end
	end)
	c.at(m.blast, function()
		if close then FX.flash(rgb(240, 226, 255), 0.75, 0.05) FX.tone(1.4) FX.edge("veil", rgb(22, 6, 40), 1.8, 0.8) end
		FX.sound("boom", at, 1, 0.65) FX.sound("impact", at, 1, 0.8) FX.sound("boom2", at, 0.9, 0.7)
		impact(at, "Void", 21, 1.2)
		shell(top, WHITE, 30, 0.35, 0) shell(at + V3(0, 4, 0), c.ink.main, m.radius * 2.2, 0.6, 0.35) shell(at + V3(0, 4, 0), c.ink.pale, m.radius * 1.4, 0.4, 0.2)
		for i = 0, 3 do FX.after(i * 0.08, function() wave(at, i % 2 == 0 and WHITE or c.ink.main, 8, m.radius * (2.4 + i * 0.35), 0.7, 5) end) end
		local g = FX.disc("galaxy", CFrame.new(at + V3(0, 5, 0)), 10, WHITE, { glow = 3, both = true }) -- the stars it swallowed
		FX.run(1.3, function(k, t) g.set(10 + 110 * FX.out(k), k ^ 1.4, t * 200) end, g.kill)
		FX.shatter(at + V3(0, 5, 0), 26, { mesh = "debris", size = 1.6, power = 70, up = 0.5, from = 6, life = 1.4 })
		for i = 1, 14 do local a = i / 14 * 6.283 claw(ground(at + V3(cos(a), 0, sin(a)) * (13 + i % 2 * 6)), 0.9 + i % 3 * 0.25, -a, 0.95) end
		FX.burst(at + V3(0, 6, 0), 90, { tex = "glow", color = { WHITE, c.ink.main }, size = { { 0, 1.4 }, { 1, 0 } }, life = { 0.8, 2 }, speed = { 30, 90 }, drag = 2.4, glow = 5 })
	end)
	c.over = function() -- it died in the middle of it: the hole falls apart with it
		if now() - c.t0 > 1.9 and now() - c.t0 < m.blast then shell(top, c.ink.main, 34, 0.5) sparks(top, c.ink.pale, 50, 90, 2.4, 0.8) FX.sound("boom2", top, 0.7, 0.8) end
		if close then FX.tone(0.6) end
	end
end

------------------------------------------------------------ both
function SHOW.Tired(c, seconds)
	local a = c.keep(FX.anchor(c.root.Position))
	FX.emitter(a, { tex = "smoke", color = c.ink.smoke, size = { 2, 4.5 }, fade = { 0.6, 1 }, life = { 0.8, 1.4 }, speed = { 2, 5 }, rate = 12, accel = V3(0, 5, 0), add = c.kind == "Ice" and 0.4 or 0, lit = 0.3, glow = 1 })
	FX.run(seconds, function() if c.root then a.Position = c.root.Position + V3(0, 3, 0) end end, function() FX.stopEmit(a, 1.5) end)
end
function SHOW.Hurt(c, d)
	if c.kind == "Ice" then FX.edge("frost", WHITE, d.heavy and 1.5 or 0.8, d.heavy and 0.75 or 0.45) else FX.edge("veil", rgb(40, 10, 74), d.heavy and 1.1 or 0.6, d.heavy and 0.85 or 0.5) end
	FX.shake(d.heavy and 0.65 or 0.35)
end
function SHOW.Fall(c) -- how a boss ends
	local set, p = looks[c.model], c.root.Position
	FX.tone(0.8)
	FX.sound(c.kind == "Ice" and "roar" or "roar2", c.root, 0.9, 0.6)
	if c.kind == "Ice" then -- light breaks out of the cracks, then it bursts
		for i = 1, 6 do FX.after(i * 0.2, function() FX.flare(p + V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 7, c.ink.pale, 9, 0.35) sparks(p, c.ink.main, 10, 50) FX.shake(0.3, p) FX.sound("shatter", p, 0.4, 1.3) end) end
	else -- his own hole takes him
		implode(c, p, 1.4) hole(p + V3(0, 2, 0), 16, 2.1)
	end
	FX.after(1.45, function()
		if set then set.hidden = true end
		impact(p - V3(0, c.foot, 0), c.kind, 14, 1.1) FX.sound("boom", p, 1, 0.8)
		shell(p, WHITE, 34, 0.4, 0.05)
		FX.shatter(p, 30, { mesh = c.kind == "Ice" and "iceShard" or "debris", size = c.kind == "Ice" and 0.55 or 1.2, power = 44, from = 3, life = 1.8 })
	end)
end

------------------------------------------------------------ how a boss looks while nothing happens
local function dress(model)
	local kind, torso = model:GetAttribute("BossKind"), model:FindFirstChild("Torso")
	if not kind or not torso or not model:FindFirstChild("mkCape") and kind == "Void" or not model:FindFirstChild("Head") or not model:FindFirstChild("Left Arm") or not model:FindFirstChild("Right Arm") then return end
	if looks[model] and looks[model].torso == torso then return end
	local c, set = INK[kind], { torso = torso, trails = { L = {}, R = {} } }
	looks[model] = set
	local aura = torso:FindFirstChild("MobAura")
	if aura then aura.Enabled = false end
	local feet = Instance.new("Attachment", torso)
	feet.Position = V3(0, -5, 0)
	set.emit = {}
	if kind == "Ice" then
		set.emit = { FX.emitter(feet, { tex = "smoke", color = c.smoke, size = { 2.5, 5 }, fade = { { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }, life = { 1.2, 2 }, speed = { 2, 5 }, spread = Vector2.new(85, 180), rate = 9, add = 0.4, lit = 0.4, glow = 1 }), FX.emitter(torso, { tex = "flake", color = WHITE, size = { 0.7, 0.1 }, life = { 1.2, 2.2 }, speed = { 2, 6 }, rate = 9, spin = { -90, 90 }, accel = V3(0, -3, 0) }) }
	else
		set.emit = { FX.emitter(feet, { tex = "smoke", color = rgb(30, 12, 52), size = { 3, 5.5 }, fade = { { 0, 1 }, { 0.25, 0.35 }, { 1, 1 } }, life = { 1, 1.8 }, speed = { 1, 4 }, spread = Vector2.new(85, 180), rate = 16, add = 0, glow = 1, lit = 0.2 }), FX.emitter(torso, { tex = "glow", color = { WHITE, c.main }, size = { 0.55, 0 }, life = { 1, 2 }, speed = { 1, 4 }, rate = 14, accel = V3(0, 4, 0), glow = 4 }) }
	end
	for side, name in pairs({ L = "Left Arm", R = "Right Arm" }) do -- light behind the hands, only while they strike
		local arm = model:FindFirstChild(name)
		for i = 1, 2 do
			local a0, a1 = Instance.new("Attachment", arm), Instance.new("Attachment", arm)
			a0.Position, a1.Position = V3(0, i == 1 and -5.2 or -4.7, 0), V3(0, i == 1 and -3.4 or -4.4, 0)
			local t = Instance.new("Trail")
			t.Attachment0, t.Attachment1, t.Lifetime, t.LightEmission, t.LightInfluence, t.Brightness, t.Enabled = a0, a1, 0.2, 1, 0, 3, false
			t.Color, t.Transparency = FX.cseq(i == 1 and { c.main, c.deep } or { c.pale, c.main }), FX.seq({ i == 1 and 0.5 or 0.2, 1 })
			t.WidthScale = FX.seq({ 1, 0 })
			t.Parent = arm
			table.insert(set.trails[side], t)
		end
	end
	set.parts = {}
	for _, p in ipairs(model:GetDescendants()) do if p:IsA("BasePart") then set.parts[#set.parts + 1] = p end end
	set.bar = model.Head:FindFirstChild("HealthBarGui")
end
local active = workspace.Map:WaitForChild("ActiveMobs")
task.spawn(function() -- a boss far away is not here yet, and comes back as new pieces
	while true do
		local mood
		for _, m in ipairs(active:GetChildren()) do
			dress(m)
			if looks[m] and m:GetAttribute("Fight") and near(looks[m].torso.Position, 80) then mood = m:GetAttribute("BossKind") end
		end
		if mood ~= FX.moodName then -- the air changes while you fight one
			FX.moodName = mood
			FX.mood = mood == "Ice" and { tint = rgb(168, 194, 236), bright = -0.1, contrast = 0.16, sat = 0.06 } or mood == "Void" and { tint = rgb(226, 208, 255), bright = -0.05, contrast = 0.12 } or nil
			if not FX.toned and not Cinema.playing then FX.tone(1.5) end
		end
		task.wait(0.4)
	end
end)
active.ChildRemoved:Connect(function(m) looks[m] = nil if current[m] then current[m].stop() current[m] = nil end end)

RunService.RenderStepped:Connect(function()
	local cam, mine = workspace.CurrentCamera.CFrame.Position, me()
	for _, set in pairs(looks) do
		local to, close = set.torso.Position - cam, false -- does it stand between you and your camera? then look through it
		if not FX.cam and to.Magnitude < 40 then
			close = to.Magnitude < 9
			local ray = mine and mine.Position - cam
			if ray and ray.Magnitude > 3 then
				local along = to:Dot(ray.Unit)
				if along > -3 and along < ray.Magnitude - 2 and ((to - ray.Unit * along) * V3(1, 0.6, 1)).Magnitude < 5.5 then close = true end
			end
		end
		local see = set.hidden and 1 or close and 0.88 or 0
		if set.see ~= see then
			set.see = see
			for _, p in ipairs(set.parts or {}) do p.LocalTransparencyModifier = see end
			for _, e in ipairs(set.emit) do e.Enabled = see == 0 end
		end
		if set.hidden ~= set.was then
			set.was = set.hidden
			if set.bar then set.bar.Enabled = not set.hidden end
		end
	end
end)

task.spawn(function() -- have every shape and picture ready before the first fight
	local list = RS:WaitForChild("BossAssets"):GetChildren()
	for _, t in pairs(FX.Tex) do
		local i = Instance.new("ImageLabel")
		i.Image = t
		list[#list + 1] = i
	end
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
	-- a picture that is not in memory is drawn as a solid block at first, so one tiny buried beam keeps each of them there
	local a, b = FX.anchor(V3(0, -60, 0)), nil
	b = Instance.new("Attachment", a)
	b.Position = V3(0, 0.1, 0)
	local c = Instance.new("Attachment", a)
	for _, t in pairs(FX.Tex) do
		local m = Instance.new("Beam")
		m.Attachment0, m.Attachment1, m.Texture, m.Width0, m.Width1, m.Segments = b, c, t, 0.05, 0.05, 1
		m.Parent = a
	end
end)

------------------------------------------------------------ from the server
local ALONE = { Wave = true, Rift = true, StarHit = true, Hurt = true, Parried = true } -- these go on when the boss is stopped
RS:WaitForChild("Abilities"):WaitForChild("BossFX").OnClientEvent:Connect(function(name, model, t0, data)
	if name == "Finisher" then Cinema.finish(data, model) return end
	if name == "Slain" then -- it was you
		local function over() RS.Abilities.BossFX:FireServer() end
		if not Cinema.slay(data, model, over) then over() end
		return
	end
	if not model or not model.Parent or not model:GetAttribute("BossKind") then return end
	dress(model)
	local old = current[model]
	if name == "Stop" then
		if old and not old.firm then old.stop() end
		return
	end
	local cam = workspace.CurrentCamera.CFrame.Position
	local root = model:FindFirstChild("HumanoidRootPart")
	if not SHOW[name] or not root or (root.Position - cam).Magnitude > 230 then return end
	local c = begin(model, t0, name)
	if name == "Fall" and old then old.stop() FX.finish(old.scope) if old.over then old.over() end end
	if not ALONE[name] then current[model] = c end
	FX.within(c.scope, function() SHOW[name](c, data) end)
end)
