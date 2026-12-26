-- NutMoves: what the walnut's abilities look like: Walnut Wall, Walnut Helmet (the giant) and Shellbreaker. Only used on the player's own screen.
-- The rules live in WalnutHandler, WalnutHelmetHandler, WalnutRamHandler and MapBreaker (numbers in NutRules); they announce what happens through
-- the NutFX remote (NutFXClient). A nut of the wall is a tagged model the server only gives a body for hits; its shell is put on here.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local bits = require(RS:WaitForChild("VineMoves")).bits
local plant = require(RS:WaitForChild("TrapMoves")).bits
local mouse = require(RS:WaitForChild("BananaMoves"))
local sound = require(RS:WaitForChild("MelonMoves")).bits.sound
local Rules = require(RS:WaitForChild("NutRules"))
local V3, rgb, C, A = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles
local sin, cos, pi, rand, rad = math.sin, math.cos, math.pi, math.random, math.rad
local clamp, min, max, exp = math.clamp, math.min, math.max, math.exp
local UP, FLAT = V3(0, 1, 0), V3(1, 0, 1)
local lp = Players.LocalPlayer
local M = {}

local Fresh = { tint = rgb(255, 255, 255), iron = rgb(136, 146, 164), hot = rgb(255, 118, 44), glow = rgb(255, 214, 130), dust = rgb(196, 160, 118), chip = rgb(255, 255, 255), bright = rgb(255, 222, 140), ink = rgb(66, 36, 16) }
local Gold = { tint = rgb(255, 246, 214), iron = rgb(255, 192, 66), hot = rgb(255, 118, 44), glow = rgb(255, 224, 120), dust = rgb(206, 170, 118), chip = rgb(255, 236, 180), bright = rgb(255, 214, 84), ink = rgb(84, 44, 10) } -- as a giant
local Shade = { tint = rgb(196, 84, 118), iron = rgb(112, 26, 56), hot = rgb(255, 92, 128), glow = rgb(255, 92, 128), dust = rgb(120, 50, 74), chip = rgb(196, 84, 118), bright = rgb(255, 130, 160), ink = rgb(58, 12, 30) } -- the pomegranate's shadow clone
local function lookOf(shadow, gold) return shadow and Shade or gold and Gold or Fresh end
local function rootOf(m) return m and m.Parent and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) end
local function own(char) return char ~= nil and char == lp.Character end
local function inEyes(char) return own(char) and mouse.firstPerson() end
local function eye() return workspace.CurrentCamera.CFrame.Position end
local function flat(d, other)
	d *= FLAT
	return d.Magnitude > 0.05 and d.Unit or other or V3(0, 0, -1)
end
local function scaleOf(char) local r = rootOf(char) return r and r.Size.X / 2 or 1 end
local function feetOf(char)
	local r, h = rootOf(char), char:FindFirstChildOfClass("Humanoid")
	return r.Position - UP * ((h and h.HipHeight > 0 and h.HipHeight or 2) + r.Size.Y / 2)
end
local acted = setmetatable({}, { __mode = "k" })
local function fresh(char, what) -- your own move starts with the key; when the server announces it a moment later it is not started again
	local a = acted[char]
	if a and a[1] == what and os.clock() - a[2] < 1 then return false end
	acted[char] = { what, os.clock() }
	return true
end

------------------------------------------------------------ poses (degrees, then studs)
local REST = { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 0, 0, 0 }, LeftShoulder = { 0, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } }
local HEAVE = { dur = 0.95, keys = { -- hands under the ground, and up with it
	{ 0, {} },
	{ 0.09, { Waist = { -52, 0, 0 }, Neck = { 26, 0, 0 }, RightShoulder = { 70, 0, 18 }, LeftShoulder = { 70, 0, -18 }, RightElbow = { 10, 0, 0 }, LeftElbow = { 10, 0, 0 }, Root = { 0, 0, 0, 0, -0.95, 0 }, RightHip = { 74, 0, 14 }, LeftHip = { 74, 0, -14 }, RightKnee = { -98, 0, 0 }, LeftKnee = { -98, 0, 0 } } },
	{ 0.3, { Waist = { 16, 0, 0 }, Neck = { 12, 0, 0 }, RightShoulder = { 164, 0, 22 }, LeftShoulder = { 164, 0, -22 }, RightElbow = { 22, 0, 0 }, LeftElbow = { 22, 0, 0 }, Root = { 0, 0, 0, 0, 0.1, 0 }, RightHip = { 0, 0, 14 }, LeftHip = { 0, 0, -14 }, RightKnee = { -8, 0, 0 }, LeftKnee = { -8, 0, 0 } }, true },
	{ 0.62, { Waist = { 12, 0, 0 } } },
	{ 0.95, REST },
} }
local GROW = { dur = 1.35, keys = { -- the helmet shuts, he curls up... and bursts out of his own size
	{ 0, {} },
	{ 0.2, { Waist = { -34, 0, 0 }, Neck = { -20, 0, 0 }, RightShoulder = { 46, 0, -26 }, LeftShoulder = { 46, 0, 26 }, RightElbow = { 118, 0, 0 }, LeftElbow = { 118, 0, 0 }, Root = { 0, 0, 0, 0, -0.8, 0 }, RightHip = { 66, 0, 12 }, LeftHip = { 66, 0, -12 }, RightKnee = { -86, 0, 0 }, LeftKnee = { -86, 0, 0 } } },
	{ 0.42, { Waist = { -18, 0, 0 }, Root = { 0, 0, 0, 0, -0.5, 0 } } },
	{ 0.7, { Waist = { 20, 0, 0 }, Neck = { 18, 0, 0 }, RightShoulder = { 34, 0, 74 }, LeftShoulder = { 34, 0, -74 }, RightElbow = { 72, 0, 0 }, LeftElbow = { 72, 0, 0 }, Root = { 0, 0, 0, 0, 0, 0 }, RightHip = { 0, 0, 20 }, LeftHip = { 0, 0, -20 }, RightKnee = { -10, 0, 0 }, LeftKnee = { -10, 0, 0 } }, true },
	{ 1.05, { Waist = { 24, 0, 0 } } },
	{ 1.35, REST },
} }
local SHRINK = { dur = 0.7, keys = {
	{ 0, { Waist = { -24, 0, 0 }, Neck = { 20, 0, 0 }, RightShoulder = { 30, 0, 60 }, LeftShoulder = { 30, 0, -60 }, RightElbow = { 20, 0, 0 }, LeftElbow = { 20, 0, 0 }, Root = { 0, 0, 0, 0, -0.6, 0 }, RightHip = { 50, 0, 16 }, LeftHip = { 50, 0, -16 }, RightKnee = { -66, 0, 0 }, LeftKnee = { -66, 0, 0 } } },
	{ 0.3, { Waist = { -10, 14, 6 }, Neck = { 6, -18, -8 } } },
	{ 0.48, { Waist = { -6, -12, -6 }, Neck = { 6, 16, 8 } } },
	{ 0.7, REST },
} }
local BRACE = { dur = 99, keys = { -- behind the shield, shoulder against it
	{ 0, {} },
	{ 0.12, { Waist = { -22, -22, 0 }, Neck = { 14, 18, 0 }, RightShoulder = { 88, 0, -8 }, LeftShoulder = { 70, 0, 12 }, RightElbow = { 46, 0, 0 }, LeftElbow = { 70, 0, 0 }, Root = { 0, 0, 0, 0, -0.75, 0 }, LeftHip = { 72, 0, -8 }, LeftKnee = { -84, 0, 0 }, RightHip = { -22, 0, 10 }, RightKnee = { -48, 0, 0 } } },
} }
local CHARGE = { dur = 99, fly = true, keys = { -- bent double, running (the legs: see running)
	{ 0, {} },
	{ 0.08, { Waist = { -34, -16, 0 }, Neck = { 40, 12, 0 }, RightShoulder = { 100, 0, -8 }, LeftShoulder = { 84, 0, 12 }, RightElbow = { 30, 0, 0 }, LeftElbow = { 56, 0, 0 }, Root = { -10, 0, 0, 0, -0.35, 0 }, LeftHip = { 20, 0, -4 }, LeftKnee = { -40, 0, 0 }, RightHip = { 20, 0, 4 }, RightKnee = { -40, 0, 0 } }, true },
} }
local PLANT = { dur = 0.95, fly = true, keys = { -- the shield is rammed into the ground
	{ 0, { Waist = { 24, 0, 0 }, RightShoulder = { 156, 0, 8 }, LeftShoulder = { 156, 0, -8 }, RightElbow = { 20, 0, 0 }, LeftElbow = { 20, 0, 0 }, Root = { 0, 0, 0, 0, 0.6, 0 }, LeftHip = { 50, 0, -8 }, LeftKnee = { -70, 0, 0 }, RightHip = { 0, 0, 8 }, RightKnee = { -50, 0, 0 } } },
	{ 0.1, { Waist = { -44, 0, 0 }, Neck = { 26, 0, 0 }, RightShoulder = { 60, 0, 4 }, LeftShoulder = { 60, 0, -4 }, RightElbow = { 6, 0, 0 }, LeftElbow = { 6, 0, 0 }, Root = { 0, 0, 0, 0, -1, 0 }, LeftHip = { 86, 0, -10 }, LeftKnee = { -96, 0, 0 }, RightHip = { -4, 0, 10 }, RightKnee = { -84, 0, 0 } }, true },
	{ 0.55, { Waist = { -40, 0, 0 } } },
	{ 0.95, REST },
} }
local CRASH = { dur = 0.75, fly = true, keys = { -- into something hard: the whole body carries on
	{ 0, { Waist = { -50, -10, 0 }, Neck = { -20, 0, 0 }, RightShoulder = { 92, 0, 10 }, LeftShoulder = { 92, 0, -10 }, RightElbow = { 96, 0, 0 }, LeftElbow = { 96, 0, 0 }, Root = { 0, 0, 0, 0, 0.2, 0 }, LeftHip = { -30, 0, -10 }, RightHip = { -46, 0, 10 }, LeftKnee = { -40, 0, 0 }, RightKnee = { -60, 0, 0 } } },
	{ 0.2, { Waist = { 16, 0, 0 }, Neck = { 10, 0, 0 }, RightShoulder = { 60, 0, 30 }, LeftShoulder = { 60, 0, -30 }, RightElbow = { 30, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { 0, 0, 0, 0, -0.5, 0.4 }, LeftHip = { 50, 0, -8 }, RightHip = { 10, 0, 8 }, LeftKnee = { -60, 0, 0 }, RightKnee = { -50, 0, 0 } } },
	{ 0.75, REST },
} }
local DIZZY = { dur = 9, keys = {
	{ 0, { Waist = { -14, 0, 0 }, Neck = { -10, 0, 0 }, RightShoulder = { 10, 0, 12 }, LeftShoulder = { 10, 0, -12 }, RightElbow = { 20, 0, 0 }, LeftElbow = { 20, 0, 0 }, RightHip = { 14, 0, 8 }, LeftHip = { 14, 0, -8 }, RightKnee = { -24, 0, 0 }, LeftKnee = { -24, 0, 0 }, Root = { 0, 0, 0, 0, -0.2, 0 } } },
} }

------------------------------------------------------------ dust, chips, cracks
local function atEyes(pos) return mouse.firstPerson() and (eye() - pos).Magnitude < 9 end -- right in front of your own eyes everything stays small and low
local function chips(pos, look, n, power, size, push)
	if atEyes(pos) then pos, n, size, power = pos - UP * 2.2, math.ceil(n / 2), (size or 0.8) * 0.45, power * 0.6 end
	V.fling("ntChip", look.chip, pos, n, { size = size or 0.8, power = power or 22, life = 0.8, up = 0.5, fall = 70, push = push })
end
local function dust(pos, look, n, size, speed, color)
	FX.burst(pos, n, { tex = "smoke", color = color or look.dust, size = { { 0, size * 0.35 }, { 0.4, size }, { 1, size * 1.45 } }, fade = { { 0, 0.42 }, { 0.5, 0.7 }, { 1, 1 } }, life = { 0.45, 0.95 }, speed = { speed * 0.35, speed }, spread = Vector2.new(78, 180), drag = 3.2, accel = V3(0, 2.5, 0), spin = { -60, 60 }, add = 0, lit = 1, glow = 1.6 })
end
local function sparks(pos, look, n, speed, size)
	FX.burst(pos, n, { tex = "glow", color = { look.glow, look.iron }, size = { { 0, size }, { 1, 0 } }, life = { 0.2, 0.5 }, speed = { speed * 0.3, speed }, spread = 180, drag = 2, accel = V3(0, -40, 0), glow = 3 })
end
local function thud(at, volume, speed) sound("thud", at, volume, speed or 1) end
local function cracks(cf, size, life, color, n) -- dark zigzags that run out from a point; cf: its Y axis stands on the surface
	local W = {}
	local off = rand() * 6
	for i = 1, n or 8 do
		local a, from = off + i / (n or 8) * 2 * pi + (rand() - 0.5) * 0.4, 0.15
		local at = V3(cos(a), 0, sin(a)) * size * 0.08
		local w = size * 0.05 * (0.7 + rand() * 0.6)
		for s = 1, 3 do
			a += (rand() - 0.5) * 1.1
			local to = at + V3(cos(a), 0, sin(a)) * size * (0.2 - s * 0.03) * (0.7 + rand() * 0.6)
			local p = FX.part(V3(0.1, 0.1, 0.1), cf, color or rgb(46, 30, 26), false)
			W[#W + 1] = { p = p, a = at, b = to, w = w * (1.25 - s * 0.32), from = from }
			at, from = to, from + 0.25
		end
	end
	FX.run(life, function(_, t)
		local gone = 1 - FX.smooth((t - life + 0.6) / 0.6)
		for _, c in ipairs(W) do
			local k = clamp((t / 0.16 - c.from) * 2.2, 0.01, 1)
			local to = c.a:Lerp(c.b, k)
			local mid = (c.a + to) / 2
			c.p.Size = V3(max(0.03, c.w * gone), 0.09, max(0.03, (to - c.a).Magnitude + c.w * 0.5))
			c.p.CFrame = cf * CFrame.lookAt(mid, mid + (c.b - c.a))
		end
	end, function() for _, c in ipairs(W) do c.p:Destroy() end end)
end
local function standing(pos, n) return CFrame.fromMatrix(pos, n:Cross(math.abs(n.Y) > 0.9 and V3(0.3, 0.1, 0.95) or UP).Unit, n) end
local function floor(pos, down) return V.ground(pos, 3, down or 14) end

------------------------------------------------------------ a walnut: two shells and the kernel
local function newNut(look, cracked)
	local kind = cracked and "ntHalfB" or "ntHalf"
	return { a = V.piece(kind, look.tint), b = V.piece(kind, look.tint), core = cracked and V.piece("ntKernel", look.tint) or nil, look = look }
end
local function drawNut(N, cf, size, open) -- open: how far the halves lean apart (radians)
	local down, up = C(0, -size.Y / 2, 0), C(0, size.Y / 2, 0)
	V.put(N.a, cf * down * A(0, 0, -open) * up, size)
	V.put(N.b, cf * down * A(0, 0, open) * up * A(0, pi, 0), size)
	if N.core then V.put(N.core, cf * C(0, -size.Y * 0.03, 0), size * 0.8) end
end
M.bits = { newNut = newNut, drawNut = drawNut, Fresh = Fresh, Gold = Gold } -- for AbilityExhibits
local function killNut(N)
	N.a.p:Destroy() N.b.p:Destroy()
	if N.core then N.core.p:Destroy() end
end
local function burstNut(cf, size, look, power, push) -- the halves fly apart, the kernel bursts out
	local pos = cf.Position
	for s = -1, 1, 2 do
		local q = V.piece(rand() < 0.5 and "ntHalf" or "ntHalfB", look.tint)
		local side = cf.RightVector * s
		local v = side * power * (0.7 + rand() * 0.4) + UP * power * (0.7 + rand() * 0.4) + (push or Vector3.zero)
		local at, turn = pos, cf.Rotation * A(0, s < 0 and pi or 0, 0)
		local ax = V3(rand() - 0.5, rand() - 0.5, -s * 1.5).Unit
		FX.run(1.1, function(k, _, dt)
			v += UP * (-72 * dt)
			at += v * dt
			turn = CFrame.fromAxisAngle(ax, dt * 8) * turn
			V.put(q, C(at) * turn, size * (1 - FX.smooth((k - 0.65) / 0.35)) + V3(0.01, 0.01, 0.01))
		end, function() q.p:Destroy() end)
	end
	V.fling("ntKernel", look.tint, pos, 4, { size = min(size.X, size.Z) * 0.42, power = power * 0.9, life = 0.9, up = 0.6, push = push })
	chips(pos, look, 9, power * 1.3, size.Z * 0.32, push)
	dust(pos, look, 7, size.Z * 0.9, 12)
end

------------------------------------------------------------ 1. WALNUT WALL
function M.raise(char)
	if not char or not fresh(char, "raise") then return end
	V.pose(char, HEAVE)
	local r = rootOf(char)
	if not r then return end
	local at = feetOf(char) + flat(r.CFrame.LookVector) * Rules.WALL.ahead
	sound("dirt", at, 0.8, 0.8, 1.2)
	sound("creak", at, 0.4, 0.7, 1)
	if own(char) then FX.shake(0.28) end
end
function M.nut(model) -- a nut of the wall, found by its tag
	local body = model:WaitForChild("HumanoidRootPart", 5)
	if not body or not model.Parent then return end
	local look, size = lookOf(model:GetAttribute("NutShadow")), model:GetAttribute("NutSize") or body.Size
	local cf, hum = body.CFrame, model:FindFirstChildOfClass("Humanoid")
	local order, foot = model:GetAttribute("Order") or 1, body.Position - UP * size.Y / 2
	local stage = 0
	local function stageOf() return not hum and 0 or hum.Health <= hum.MaxHealth * Rules.WALL.cracks[2] and 2 or hum.Health <= hum.MaxHealth * Rules.WALL.cracks[1] and 1 or 0 end
	local OPEN = { [0] = 0, 0.035, 0.13 }
	local N = newNut(look)
	local rest, open, hitAt, hitDir, busy, gone = cf, 0, -9, 1, false, false
	drawNut(N, cf - UP * size.Y * 1.2, size, 0)
	task.delay(({ 0.05, 0.12, 0.17, 0.08 })[order] or 0.05, function()
		if gone then return end
		V.dirt(foot + UP * 0.2, size.Y > 5 and 1.7 or 1.1, size.Y > 5 and 8 or 5)
		bits.mound(foot, size.X * 0.95, 1.4)
		sound("dirt", foot, 0.45, size.Y > 5 and 0.75 or 1.05, 0.8)
		busy = true
		FX.run(0.62, function(k, t)
			if gone then return end
			local up = t < 0.3 and FX.back(t / 0.3) or 1
			local s = t < 0.26 and 0 or sin((t - 0.26) * 26) * exp(-(t - 0.26) * 9) * 0.1 -- lands a little heavy
			local z = V3(size.X * (1 + s), size.Y * (1 - s), size.Z * (1 + s))
			drawNut(N, rest * C(0, -size.Y * 1.1 * (1 - up) - size.Y * s / 2, 0) * A(0, 0, sin(t * 21) * exp(-t * 7) * 0.09 * (order % 2 == 0 and 1 or -1)), z, 0)
		end, function() busy = false if not gone then drawNut(N, rest, size, open) end end)
	end)
	local function wobble()
		if busy then return end
		busy = true
		FX.run(3, function(_, t)
			local age = os.clock() - hitAt
			if gone or age > 0.75 then return end
			local w = exp(-age * 6.5)
			drawNut(N, rest * C(0, -size.Y / 2, 0) * A(-0.1 * w * cos(age * 27), 0, hitDir * 0.12 * w * sin(age * 24)) * C(0, size.Y / 2, 0), size, open + 0.05 * w * math.abs(sin(age * 20)))
		end, function() busy = false if not gone then drawNut(N, rest, size, open) end end)
	end
	local conn
	if hum then
		local last = hum.Health
		conn = hum.HealthChanged:Connect(function(h)
			local lost = last - h
			last = h
			if lost < 0.5 or h <= 0 or gone then return end
			local now = os.clock()
			if now - hitAt < 0.07 then return end
			hitAt, hitDir = now, rand() < 0.5 and -1 or 1
			local face = body.Position + flat(eye() - body.Position) * size.Z * 0.5 + UP * (rand() - 0.4) * size.Y * 0.5
			chips(face, look, lost > 20 and 4 or 2, 16, 0.6)
			sound("knock", body, 0.5, 0.62 + rand() * 0.1)
			local s = stageOf()
			if s > stage then -- a loud crack: the shell gives
				stage, open = s, OPEN[s]
				killNut(N)
				N = newNut(look, s == 2)
				if s == 1 then N.b.p:Destroy() N.b = V.piece("ntHalfB", look.tint) end
				drawNut(N, rest, size, open)
				chips(body.Position + UP * size.Y * 0.2, look, s * 6, 24, 0.95)
				dust(body.Position, look, 6, size.Z * 0.8, 9)
				sound("creak2", body, 0.55, 1.15, 0.7)
				thud(body, 0.6, 1.1)
			end
			wobble()
		end)
	end
	local function stop()
		if gone then return end
		gone = true
		if conn then conn:Disconnect() end
		killNut(N)
	end
	model.AncestryChanged:Connect(function() if not model:IsDescendantOf(workspace) then stop() end end)
	if not model:IsDescendantOf(workspace) then stop() end
end
function M.crumble(cf, size, how, shadow)
	local look, foot = lookOf(shadow), cf.Position - UP * size.Y / 2
	if how == "broken" then
		burstNut(cf, size, look, 17)
		bits.wave(foot, look.glow, 2, size.X * 2.4, 0.4, 1.4)
		thud(cf.Position, 0.9, 0.85)
		sound("creak2", cf.Position, 0.6, 1.3, 0.6)
		FX.shake(0.25, cf.Position)
		return
	end
	-- its time is up: it falls open like a book and sinks away
	local N = newNut(look, true)
	sound("creak", cf.Position, 0.4, 0.95, 1)
	FX.run(1.35, function(_, t)
		local fall = min(1, t / 0.5)
		local s = 1 - FX.smooth((t - 0.8) / 0.5)
		drawNut(N, cf * C(0, -size.Y * 0.35 * FX.smooth((t - 0.7) / 0.6), 0), size * max(0.02, s), 1.35 * fall * fall * (1 + 0.06 * sin(t * 30) * exp(-max(0, t - 0.5) * 9)))
	end, function() killNut(N) end)
	FX.after(0.48, function() dust(foot, look, 7, size.Z * 0.8, 12) thud(foot, 0.4, 1.15) chips(foot + UP, look, 4, 12, 0.7) end)
end

------------------------------------------------------------ 2. WALNUT HELMET: the giant
local giants = {} -- [character]
local nearest, farthest = lp.CameraMinZoomDistance, lp.CameraMaxZoomDistance
local function zoom(k) -- a giant wants to be seen from further away
	if mouse.firstPerson() then return end
	local cam = workspace.CurrentCamera
	local want = clamp((cam.CFrame.Position - cam.Focus.Position).Magnitude * k, nearest, farthest)
	if k > 1 then lp.CameraMinZoomDistance = want else lp.CameraMaxZoomDistance = max(want, 8) end
	task.delay(0.3, function() lp.CameraMinZoomDistance, lp.CameraMaxZoomDistance = nearest, farthest end)
end
local function dropShells(H, power) -- helmet and pads fly off
	for i, q in ipairs(H.all) do
		q.p.LocalTransparencyModifier = 0
		local cf, s = q.at or q.p.CFrame, q.wide or 1
		local v = (V3(rand() - 0.5, 0, rand() - 0.5) * 1.4 + (i == 1 and cf.RightVector or i == 2 and -cf.RightVector or UP)) * power + UP * power * 0.8
		local at, turn = cf.Position, cf.Rotation
		FX.run(1.1, function(k, _, dt)
			v += UP * (-75 * dt)
			at += v * dt
			turn *= A(dt * 7, dt * 4, dt * 8)
			V.put(q, C(at) * turn, s * (1 - FX.smooth((k - 0.6) / 0.4)) + 0.01)
		end, function() q.p:Destroy() end)
	end
end
function M.giant(char, time, shadow)
	if not char or not char.Parent or not fresh(char, "giant") then return end
	local head = char:FindFirstChild("Head")
	if not head then return end
	local look = lookOf(shadow, true)
	local old = giants[char]
	if old then old.over = true for _, q in ipairs(old.all) do q.p:Destroy() end end
	local H = { char = char, shadow = shadow, all = {}, hit = -9, t0 = os.clock(), last = nil, walked = 0 }
	giants[char] = H
	for i = 1, 2 do H.all[i] = V.piece("ntHelm", lookOf(shadow).tint) end
	for i = 3, 4 do H.all[i] = V.piece("ntHalf", lookOf(shadow).tint) end
	if not shadow then V.pose(char, GROW) end
	sound("whoosh", head, 0.4, 0.8, 0.5)
	local me = own(char)
	local function each(t, fn) FX.after(t, function() if giants[char] == H and char.Parent and rootOf(char) then fn() end end) end
	each(0.2, function() -- clap
		thud(head, 0.9, 0.95)
		sound("knock", head, 0.8, 0.55)
		chips(head.Position + UP * 0.6, look, 6, 16, 0.5)
		FX.flare(head.Position + UP * 0.8, look.glow, 5, 0.25)
		if me then FX.shake(0.3) end
	end)
	if not shadow then
		for i, g in ipairs(Rules.GIANT.grow) do
			if i % 2 == 1 then
				each(g[1] + 0.03, function()
					local foot = feetOf(char)
					local size = 5 + i * 3.4
					bits.wave(foot, look.glow, 2, size * 1.7, 0.45, 1.6)
					dust(foot + UP * 0.4, look, 6 + i, 2 + i * 0.5, 14 + i * 4)
					thud(foot, 0.7 + i * 0.12, 1.05 - i * 0.09)
					if i == 5 then
						sound("boom", foot, 0.5, 0.7, 1.4)
						sound("roar2", foot, 0.28, 0.75, 1.2)
						cracks(standing(foot + UP * 0.05, UP), 11, 2.2)
						V.dirt(foot, 1.6, 9)
						plant.shout("GIANT!", rootOf(char), 6.5, look, 240)
					end
					FX.shake(0.2 + i * 0.09, foot)
				end)
			end
		end
		if me then each(0.3, function() zoom(1.4) end) end
	end
	H.job = FX.run(time + 6, function(_, t, dt)
		if H.over then return end
		local root = rootOf(char)
		if not root or not head.Parent then H.over = true for _, q in ipairs(H.all) do q.p:Destroy() end return end
		local hide = inEyes(char) and 1 or 0
		local till = char:GetAttribute("GiantUntil")
		local left = shadow and time - t or till and till - V.now() or 9
		-- the two halves come from the sides and shut
		local k = clamp(t / 0.2, 0, 1)
		local out = (1 - k * k) * 3.4
		local since = os.clock() - H.hit
		local sq = (t > 0.2 and t < 0.6 and sin((t - 0.2) * 32) * exp(-(t - 0.2) * 9) * 0.2 or 0) + (since < 0.5 and sin(since * 34) * exp(-since * 9) * 0.16 or 0)
		local shiver = left < 2 and (2 - left) * 0.035 or 0
		local w = max(head.Size.Y, head.Size.Z, head.Size.X) * 1.62
		local base = head.CFrame * C(0, head.Size.Y * 0.1, 0) * A(rand() * shiver - shiver / 2, 0, rand() * shiver - shiver / 2)
		local z = V3(w * (1 + sq), w * 1.02 * (1 - sq), w * (1 + sq)) * min(1, 0.4 + t * 5)
		for i = 1, 2 do
			local s = i == 1 and 1 or -1
			local q = H.all[i]
			q.at, q.wide = base * C(s * out, out * 0.3, 0) * A(0, i == 2 and pi or 0, 0) * A(0, 0, -out * 0.35), w
			V.put(q, q.at, z)
			q.p.LocalTransparencyModifier = hide
		end
		-- shoulder pads
		for i = 3, 4 do
			local arm, q = char:FindFirstChild(i == 3 and "RightUpperArm" or "LeftUpperArm"), H.all[i]
			if arm then
				local s = i == 3 and 1 or -1
				local pop = FX.back(clamp((t - (shadow and 0.25 or 0.55)) / 0.2, 0.001, 1))
				local b = max(arm.Size.X, arm.Size.Z) * 1.75
				q.at, q.wide = arm.CFrame * C(s * arm.Size.X * 0.12, arm.Size.Y * 0.36, 0) * A(0, 0, pi / 2 - s * 0.5), b
				if hide == 1 then q.at -= UP * 60 end
				V.put(q, q.at, V3(b * 0.95, b, b * 1.1) * max(0.001, pop) * (1 + sq))
				q.p.LocalTransparencyModifier = hide
			end
		end
		-- heavy steps
		if not shadow and t > 0.8 then
			local v = root.AssemblyLinearVelocity
			if H.last and math.abs(v.Y) < 6 then
				H.walked += ((root.Position - H.last) * FLAT).Magnitude
				if H.walked > 6.2 then
					H.walked, H.foot = 0, not H.foot
					local foot = feetOf(char) + root.CFrame.RightVector * (H.foot and 1 or -1)
					dust(foot + UP * 0.2, look, 4, 1.7, 8)
					sound("thud", foot, 0.42, 0.7 + rand() * 0.06, 0.5)
					FX.shake(me and 0.12 or 0.2, foot)
				end
				if H.fell and H.fell < -28 then -- down from a jump
					local foot = feetOf(char)
					bits.wave(foot, look.glow, 2, 13, 0.4, 1.3)
					dust(foot + UP * 0.3, look, 9, 2.6, 18)
					thud(foot, 0.8, 0.65)
					FX.shake(0.4, foot)
				end
				H.fell = nil
			elseif v.Y < 0 then H.fell = min(H.fell or 0, v.Y) end
			H.last = root.Position
		end
		-- about to break
		if left < 2 and t > 1 and os.clock() > (H.nextChip or 0) then
			H.nextChip = os.clock() + 0.28
			chips(head.Position + UP * w * 0.4, look, 1, 9, 0.45)
			sound("creak2", head, 0.16, 1.2 + rand() * 0.2, 0.3)
		end
		if shadow and t > time then M.small(char, "over") end
	end, function() if giants[char] == H then giants[char] = nil end if not H.over then for _, q in ipairs(H.all) do q.p:Destroy() end end end)
end
function M.small(char, how)
	local H = char and giants[char]
	if not H then return end
	giants[char], H.over = nil, true
	local look = lookOf(H.shadow, true)
	local root = rootOf(char)
	if inEyes(char) then for _, q in ipairs(H.all) do q.p:Destroy() end else dropShells(H, 15) end
	if not root then return end
	local pos = root.Position
	if inEyes(char) then pos -= UP * 2.5 end
	chips(pos + UP * 2, look, 14, 26, 0.9)
	dust(pos, look, 12, 3.4, 16, rgb(240, 232, 216))
	thud(pos, 0.7, 1.2)
	sound("creak2", pos, 0.5, 1.25, 0.6)
	sound("whoosh", pos, 0.35, 1.05, 0.5)
	if own(char) then FX.shake(0.25) if not H.shadow then zoom(1 / 1.4) end end
	if how ~= "dead" and not H.shadow then V.pose(char, SHRINK) end
end
function M.clang(char) -- the shell has taken a part of the hit
	local H = char and giants[char]
	local head = char and char:FindFirstChild("Head")
	if not H or not head or os.clock() - H.hit < 0.12 then return end
	H.hit = os.clock()
	chips(head.Position + UP * 0.5, Gold, 2, 14, 0.45)
	sound("knock", head, 0.45, 0.6)
end
function M.ping(char, pos) -- a projectile bounces off
	local H = char and giants[char]
	if H then H.hit = os.clock() end
	FX.flare(pos, Gold.glow, 4.5, 0.2)
	sparks(pos, Gold, 10, 22, 0.5)
	chips(pos, Gold, 3, 18, 0.45)
	sound("knock", pos, 0.8, 0.8)
end

------------------------------------------------------------ 3. SHELLBREAKER: the shield
local shields = {} -- [character]
local function newShield(char, look)
	local S = shields[char]
	if S then return S end
	S = { char = char, look = look, half = V.piece("ntHalf", look.tint), ram = V.piece("ntRam", look.iron), t0 = os.clock(), k = 0, broken = 0, hit = -9, mode = "brace" }
	shields[char] = S
	S.job = FX.run(12, function(_, t, dt)
		if S.over then return end
		local root = rootOf(char)
		if not root then S.over = true S.half.p:Destroy() S.ram.p:Destroy() if shields[char] == S then shields[char] = nil end return end
		local sc = scaleOf(char)
		local pop = FX.back(clamp((os.clock() - S.t0) / 0.2, 0.02, 1))
		local since = os.clock() - S.hit
		local kick = since < 0.4 and sin(since * 30) * exp(-since * 9) or 0
		local cf
		if inEyes(char) then -- in first person only its upper rim is in sight, at the bottom of the picture
			local bob = S.mode == "rush" and math.abs(sin(t * 23)) * 0.16 or S.k * S.k * (rand() - 0.5) * 0.05
			cf = workspace.CurrentCamera.CFrame * C(0, (-5.05 + bob) * sc, (-4.1 + kick * 0.5) * sc)
		elseif S.mode == "brace" then
			local shiver = S.k * S.k * 0.05
			cf = root.CFrame * C(0, -0.35 * sc, (-2.15 + kick * 0.4) * sc) * A(rad(9) + (rand() - 0.5) * shiver, (rand() - 0.5) * shiver, (rand() - 0.5) * shiver)
		else
			cf = root.CFrame * C(sin(t * 23) * 0.12 * sc, (math.abs(sin(t * 23)) * 0.22 - 0.1) * sc, (-2.5 + kick * 0.6) * sc) * A(rad(-7), 0, sin(t * 23) * 0.035)
		end
		S.at = cf
		local size = 5.2 * sc * pop * (1 + kick * 0.06)
		local f = cf * A(0, pi, 0) -- the dome looks away from him
		V.put(S.half, f * A(0, -pi / 2, 0), V3(size * 0.8, size * 1.14, size))
		V.put(S.ram, f, V3(size, size * 1.14, size * 0.8))
		local heat = S.mode == "rush" and S.broken / Rules.RAM.most or S.k * 0.25
		local clear = S.mode == "brace" and sc > 1.3 and own(char) and not inEyes(char) and 0.55 * clamp((os.clock() - S.t0 - 0.15) / 0.3, 0, 1) or 0 -- a giant's shield is in the way of his own eyes
		S.half.p.LocalTransparencyModifier, S.ram.p.LocalTransparencyModifier = clear, clear * 0.7
		S.ram.p.Color = look.iron:Lerp(look.hot, clamp(heat * (0.8 + 0.2 * sin(t * 20)), 0, 1))
		S.ram.p.Material = heat > 0.45 and Enum.Material.Neon or Enum.Material.SmoothPlastic
	end, function() if shields[char] == S then shields[char] = nil end if not S.over then S.over = true S.half.p:Destroy() S.ram.p:Destroy() end end)
	return S
end
local function putAway(char, how) -- how: nil folds up, "break" bursts
	local S = shields[char]
	if not S or S.over then return end
	shields[char], S.over = nil, true
	if S.pose then S.pose.stop() end
	if inEyes(char) then S.half.p:Destroy() S.ram.p:Destroy() return end
	local at = S.at or (rootOf(char) and rootOf(char).CFrame) or C(0, -400, 0)
	local size = 5.2 * scaleOf(char)
	if how == "break" then
		S.half.p:Destroy()
		chips(at.Position, S.look, 12, 30, 1.1, at.LookVector * -8)
	end
	local v, pos, turn = at.LookVector * -10 + UP * 24, at.Position, at.Rotation * A(0, pi, 0)
	FX.run(how == "break" and 0.9 or 0.22, function(k, _, dt)
		if how == "break" then
			v += UP * (-75 * dt)
			pos += v * dt
			turn *= A(dt * 9, dt * 3, 0)
			V.put(S.ram, C(pos) * turn, V3(size, size * 1.14, size * 0.8) * (1 - FX.smooth((k - 0.6) / 0.4)) + V3(0.01, 0.01, 0.01))
		else
			local s = max(0.01, 1 - k * k)
			V.put(S.half, C(pos) * turn * A(0, -pi / 2, 0), V3(size * 0.8, size * 1.14, size) * s)
			V.put(S.ram, C(pos) * turn, V3(size, size * 1.14, size * 0.8) * s)
		end
	end, function() S.half.p:Destroy() S.ram.p:Destroy() end)
end
function M.brace(char, shadow)
	if not char or not rootOf(char) or not fresh(char, "brace") then return end
	local giant = char:GetAttribute("WalnutHelmetActive") == true
	local S = newShield(char, lookOf(shadow, giant))
	S.mode, S.k = "brace", 0
	S.pose = V.pose(char, BRACE, nil, true)
	local foot = feetOf(char) + flat(rootOf(char).CFrame.LookVector) * 2.4 * scaleOf(char)
	thud(foot, 0.7, 0.9)
	sound("creak", foot, 0.3, 0.9, 0.8)
	dust(foot + UP * 0.3, S.look, 6, 2, 9)
	local began, full, nextPuff = os.clock(), false, 0
	FX.run(10, function(_, t)
		if S.over or S.mode ~= "brace" then return end
		S.k = Rules.charge(os.clock() - began, giant)
		if S.k > 0.3 and t > nextPuff then -- the ground gives way under his feet
			nextPuff = t + 0.22 - 0.1 * S.k
			local r = rootOf(char)
			if r then dust(feetOf(char) - flat(r.CFrame.LookVector) * 1.4 + UP * 0.2, S.look, 2, 1.3 + S.k, 7) end
		end
		if S.k >= 1 and not full then
			full = true
			local at = S.at and S.at.Position or rootOf(char).Position
			if not inEyes(char) then
				FX.flare(at + (S.at and S.at.LookVector or UP) * 2, S.look.glow, 8, 0.3)
				sparks(at, S.look, 14, 24, 0.6)
			end
			sound("knock", at, 0.8, 0.5)
			S.hit = os.clock()
			if own(char) then FX.shake(0.22) end
		end
	end)
end
function M.unbrace(char)
	if not char or not shields[char] then return end
	acted[char] = nil
	putAway(char)
	if rootOf(char) then sound("creak", rootOf(char), 0.2, 1.2, 0.4) end
end
function M.parried(char)
	local S = char and shields[char]
	if not S or not S.at then return end
	S.hit = os.clock()
	chips(S.at.Position + S.at.LookVector * 2, S.look, 3, 16, 0.55)
	sound("knock", S.at.Position, 0.5, 0.7)
end
local LEG = { RightHip = { 1, 0 }, LeftHip = { 1, pi }, RightKnee = { 2, 0 }, LeftKnee = { 2, pi } }
local function running(name, c, t)
	local l = LEG[name]
	if not l then return c end
	local a = t * 24 + l[2]
	return l[1] == 1 and c * A(rad(46 * sin(a)), 0, 0) or c * A(rad(-34 * max(0, cos(a))), 0, 0)
end
function M.rush(char, dir, giant, shadow)
	if not char or not rootOf(char) or not fresh(char, "rush") then return end
	local S = newShield(char, lookOf(shadow, giant))
	S.mode, S.broken, S.hit = "rush", 0, os.clock()
	S.pose = V.pose(char, CHARGE, running, true)
	local sc, root = scaleOf(char), rootOf(char)
	local foot = feetOf(char)
	thud(foot, 0.9, 0.8)
	sound("whoosh", root, 0.6, 0.7, 1)
	V.dirt(foot, 1.3 * sc, 7)
	dust(foot + UP * 0.4, S.look, 9, 2.6 * sc, 16)
	if own(char) then FX.shake(0.3) end
	for i = -1, 1, 2 do
		local last = root.Position
		FX.ribbon(function()
			if not S.over and S.at then last = (S.at * C(i * 2.7 * sc, i * 0.6, 0.4)).Position end
			return last
		end, 1.7, { S.look.glow, S.look.dust }, 1.1 * sc, 0.24, { tex = "streak", glow = 1.6 })
	end
	local nextDust, side = 0, 1
	FX.run(3, function(_, t)
		if S.over or t < nextDust or not rootOf(char) then return end
		nextDust, side = t + 0.055, -side
		local r = rootOf(char)
		local f = feetOf(char) + r.CFrame.RightVector * side * 0.9 * sc
		dust(f + UP * 0.3, S.look, 2, 1.9 * sc, 8)
		if rand() < 0.4 then V.fling("vnMound", nil, f, 1, { size = 0.5 * sc, power = 14, life = 0.5, up = 0.9 }) end
		if S.broken >= 3 and S.at then sparks(S.at.Position + S.at.LookVector * 1.5, S.look, 3, 16, 0.7) end
	end)
end
function M.slam(char, at, n, how, broken, giant, hit, shadow)
	broken = broken or 0
	local look = lookOf(shadow, giant)
	local sc = char and rootOf(char) and scaleOf(char) or 1
	if char then acted[char] = nil end
	if how == "wall" or how == "nut" then
		if char then putAway(char, "break") V.pose(char, CRASH) end
		local face = standing(at + n * 0.08, n)
		if how == "wall" then cracks(face, 9 + broken, 3, nil, 9) end -- a nut may be gone, they would hang in the air
		dust(at + n, look, 14, 3.6, 24)
		chips(at + n, look, 12, 34, 1.1, n * 14)
		V.fling("ntLump", rgb(150, 130, 116), at + n, 8, { size = 1.1, power = 26, life = 0.9, up = 0.4, push = n * 14 })
		if not (char and inEyes(char)) then FX.flare(at + n * 1.5, look.glow, 13, 0.32) end
		local g = floor(at + n * 2) or at
		bits.wave(g, look.glow, 3, Rules.RAM.slamRadius * 2, 0.5, 2)
		sound("boom2", at, 0.75, 0.75, 1.6)
		thud(at, 1, 0.6)
		FX.shake(0.75, at)
		if hit then plant.shout("CRUNCH!", at, 4, look, 260) end
	elseif how == "stop" then
		if char then putAway(char, "break") if not shadow then V.pose(char, PLANT) end end
		local g = floor(at) or at - UP * 3
		local r = Rules.RAM.stopRadius * (giant and 1.35 or 1)
		cracks(standing(g + UP * 0.05, UP), r * (0.9 + broken * 0.06), 2.4, nil, 10)
		bits.wave(g, look.glow, 2, r * 2, 0.45, 2 + broken * 0.3)
		if broken >= 3 then FX.after(0.09, function() bits.wave(g, look.hot, 2, r * 2.2, 0.55, 2) end) end
		dust(g + UP * 0.4, look, 14, 3.2, 26)
		V.dirt(g, 1.6 + broken * 0.25, 9)
		chips(g + UP, look, 6 + broken * 2, 30, 0.9)
		sound("boom", g, 0.5 + broken * 0.05, 0.85, 1.4)
		thud(g, 1, 0.7)
		FX.shake(0.5 + broken * 0.07, at)
	else
		if char then putAway(char) end
		dust((floor(at) or at - UP * 3) + UP * 0.4, look, 8, 2.4 * sc, 14)
		thud(at, 0.4, 1)
	end
end

------------------------------------------------------------ the landscape breaks
local LEAF = { canopyA = true, canopyB = true, canopyC = true, palmLeaves = true, pine = true, pineSnow = true, bush = true }
local function leavesOf(color) return { leaf = color, leaf2 = color:Lerp(rgb(0, 0, 0), 0.25), petal = color:Lerp(rgb(255, 255, 255), 0.35) } end
local function tumble(src, dir, v, spin, life, done) -- a copy of a piece of the map flies off
	local p = src:Clone()
	p:ClearAllChildren()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 0
	p.Parent = V.folder
	local cf, size = src.CFrame, src.Size
	local at, turn = cf.Position, cf.Rotation
	local axis = UP:Cross(dir)
	axis = axis.Magnitude > 0.05 and axis.Unit or V3(1, 0, 0)
	axis = (axis + V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 0.5).Unit
	FX.run(life, function(k, _, dt)
		v += UP * (-80 * dt)
		at += v * dt
		turn = CFrame.fromAxisAngle(axis, spin * dt) * turn
		p.CFrame = C(at) * turn
		if k > 0.6 then p.Size = size * max(0.02, 1 - FX.smooth((k - 0.6) / 0.4)) end
		p.LocalTransparencyModifier = clamp(1 - ((at - eye()).Magnitude - size.Magnitude * 0.3) / 6, 0, 0.85) -- never right in front of your eyes
	end, function() p:Destroy() if done then done(at) end end)
end
function M.smash(char, what, dir, broken, shadow)
	local S = char and shields[char]
	if S then S.broken, S.hit = broken, os.clock() end
	local look = lookOf(shadow, char and char:GetAttribute("WalnutHelmetActive"))
	local at, size, color = what.at, what.size, what.color
	local big = clamp(max(size.X, size.Y, size.Z) / 8, 0.35, 1.5)
	local foot = at - UP * size.Y / 2
	local hit = foot + UP * min(size.Y * 0.4, 3)
	for _, p in pairs(what.parts) do
		if typeof(p) == "Instance" and p:IsA("BasePart") then
			if LEAF[p.Name] then
				local top = p.Position
				V.leaves(top, 7, { look = leavesOf(p.Color), size = 1.3 * big, power = 24, push = dir * 10 })
				tumble(p, dir, dir * (20 + rand() * 12) + UP * (20 + rand() * 10), 3.5, 0.95, function(e) V.leaves(e, 5, { look = leavesOf(p.Color), size = 1.1 * big, power = 15 }) end)
			elseif p.Name ~= "mushSpots" and (what.kind == "wood" or what.kind == "shroom" or what.kind == "green") then
				tumble(p, dir, dir * (30 + rand() * 10) + UP * (24 + rand() * 8), 8, 0.85)
			end
		end
	end
	if what.kind == "wood" then
		V.fling("ntLog", nil, hit, 5, { size = 1.5 * big, power = 28, life = 0.8, up = 0.6, push = dir * 16 })
		chips(hit, look, 5, 26, 0.7, dir * 12)
		sound("creak2", hit, 0.7, 1.05, 0.7)
		thud(hit, 0.95, 0.85)
	elseif what.kind == "crystal" then
		V.fling("ntShard", color, hit, 9, { size = 1.7 * big, power = 28, life = 0.85, up = 0.6, push = dir * 14 })
		FX.flare(hit, color, 9 * big, 0.3)
		thud(hit, 0.9, 1)
		sound("shatter", hit, 0.22, 0.62, 0.6)
	elseif what.kind == "rock" then
		V.fling("ntLump", color, hit, 9, { size = 1.5 * big, power = 27, life = 0.85, up = 0.6, push = dir * 14 })
		thud(hit, 1, 0.7)
		sound("dirt", hit, 0.5, 0.8, 0.6)
	else
		V.fling("ntLump", color, hit, 8, { size = 1.2 * big, power = 26, life = 0.8, up = 0.6, push = dir * 14 })
		V.leaves(hit, 6, { look = leavesOf(color), size = 0.9, power = 20 })
		sound("squish", hit, 0.6, 0.8, 0.5)
		thud(hit, 0.7, 1)
	end
	dust(hit, look, 8, 2.8 * big, 18)
	bits.wave(foot, look.glow, 2, 11 * big, 0.35, 1.5)
	FX.shake(0.22 + 0.05 * (broken or 0), hit)
	if broken and broken > 0 and char and rootOf(char) then
		plant.shout(broken == 1 and "SMASH!" or broken >= Rules.RAM.most and "MAX SMASH!" or "SMASH x" .. broken, hit, 4.5, broken >= 3 and { bright = look.hot, ink = look.ink } or look, 150 + broken * 18, broken < 3)
	end
end
function M.regrow(parts) -- pops out of the ground again
	local low, W = nil, {}
	for _, p in pairs(parts) do
		if typeof(p) == "Instance" and p:IsA("BasePart") then
			local q = p:Clone()
			q:ClearAllChildren()
			q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.Transparency = true, false, false, false, 0
			q.Parent = V.folder
			W[#W + 1] = { q = q, size = p.Size, cf = p.CFrame }
			local y = p.Position.Y - p.Size.Y / 2
			if not low or y < low.Y then low = V3(p.Position.X, y, p.Position.Z) end
		end
	end
	if not low then return end
	if (eye() - low).Magnitude < 160 then dust(low + UP * 0.3, Fresh, 5, 1.8, 9) sound("rustle", low, 0.35, 0.8, 0.7) end
	FX.run(1, function(_, t)
		local s = max(0.02, FX.back(min(1, t / 0.7)))
		for _, w in ipairs(W) do
			w.q.Size = w.size * s
			w.q.CFrame = C(low + (w.cf.Position - low) * s) * w.cf.Rotation
		end
	end, function() for _, w in ipairs(W) do w.q:Destroy() end end)
end

------------------------------------------------------------ what rolls on: nuts, logs, boulders
local rolling = {} -- [id]
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
local function floorY(p)
	local map = workspace:FindFirstChild("Map")
	ground.FilterDescendantsInstances = { map and map:FindFirstChild("WorldGeometry") or workspace }
	ground.RespectCanCollide = true
	local r = workspace:Raycast(p + UP * 5, UP * -40, ground)
	return r and r.Position.Y
end
function M.roll(id, o)
	local look, half = lookOf(o.shadow, o.gold), o.size / 2
	local R = { pos = o.at, dir = o.dir, look = look, size = o.size, what = o.what, color = o.color }
	rolling[id] = R
	local N, q
	if o.what == "nut" then N = newNut(look) else q = V.piece(o.what == "log" and "ntLog" or o.what == "shard" and "ntShard" or "ntLump", o.what ~= "log" and o.color or nil) end
	local spin, fall, nextDust, hop = rand() * 6, 0, 0, 0
	local y = o.at.Y
	FX.ribbon(function() return R.pos end, o.time + 0.2, { look.glow, look.dust }, o.size * 0.8, 0.22, { glow = 1.3 })
	FX.run(o.time + 1.2, function(_, t, dt)
		if R.over then return end
		R.pos += R.dir * o.speed * dt
		local g = floorY(V3(R.pos.X, y, R.pos.Z))
		fall += 95 * dt
		y -= fall * dt
		if g and y < g + half then
			if fall > 14 then hop = fall * 0.32 fall = -hop else fall = 0 end
			y = g + half
		end
		R.pos = V3(R.pos.X, y, R.pos.Z)
		spin += dt * o.speed / half * 0.55
		local cf = CFrame.lookAt(R.pos, R.pos + R.dir) * A(-spin, 0, 0)
		if N then drawNut(N, cf, V3(o.size, o.size * 1.12, o.size), 0)
		elseif o.what == "log" then V.put(q, cf * A(0, 0, pi / 2), V3(o.size * 1.5, o.size * 1.35, o.size * 1.5))
		else V.put(q, cf, o.what == "shard" and o.size * 1.5 or o.size) end
		if t > nextDust then
			nextDust = t + 0.08
			dust(R.pos - UP * half, look, 2, o.size * 0.55, 6)
		end
	end, function()
		if N then killNut(N) else q.p:Destroy() end
		rolling[id] = nil
	end)
	if N then sound("roll", o.at, 0.5, 1.1, o.time) end
end
function M.rebound(id, pos, dir)
	local R = rolling[id]
	if R then R.pos, R.dir = pos, dir end
	chips(pos, R and R.look or Fresh, 5, 22, 0.7)
	sound("knock", pos, 0.8, 0.6)
	thud(pos, 0.5, 1)
	FX.shake(0.15, pos)
end
function M.crack(id, pos, radius)
	local R = rolling[id]
	if not R then return end
	R.over = true
	local look = R.look
	if R.what == "nut" then
		burstNut(CFrame.lookAt(pos, pos + R.dir), V3(1, 1.12, 1) * R.size, look, 15)
		sound("creak2", pos, 0.5, 1.3, 0.5)
	else
		V.fling(R.what == "log" and "ntLog" or R.what == "shard" and "ntShard" or "ntLump", R.what ~= "log" and R.color or nil, pos, 5, { size = R.size * 0.4, power = 20, life = 0.7, up = 0.6 })
		dust(pos, look, 4, R.size * 0.7, 10)
	end
	thud(pos, radius and 0.9 or 0.45, radius and 0.75 or 1.1)
	if radius then
		local g = floor(pos) or pos
		bits.wave(g, look.glow, 2, radius * 2, 0.38, 2)
		dust(g + UP * 0.4, look, 9, 2.8, 20)
		FX.flare(pos, look.glow, 9, 0.25)
		FX.shake(0.35, pos)
	end
end
function M.bowling(char, at, dir, gold) -- the own wall has burst
	local look = lookOf(false, gold)
	local S = char and shields[char]
	if S then S.hit = os.clock() end
	chips(at, look, 16, 34, 1.1, dir * 18)
	dust(at, look, 14, 3.6, 24)
	if not inEyes(char) then FX.flare(at + UP, look.glow, 15, 0.3) end
	bits.wave(floor(at) or at, look.glow, 3, 24, 0.45, 2.4)
	thud(at, 1, 0.6)
	sound("boom", at, 0.5, 1, 1)
	sound("creak2", at, 0.7, 1.1, 0.7)
	FX.shake(0.6, at)
	plant.shout("BOWLING!", at, 7, look, 300)
end
function M.struck(model, what, gold, shadow)
	local root = rootOf(model)
	if not root then return end
	local look = lookOf(shadow, gold)
	local at = root.Position + UP * 0.6
	local k = atEyes(at) and 0.3 or 1
	FX.flare(at, look.glow, 6 * k, 0.2)
	sparks(at, look, 7, 22, 0.55 * k)
	if what == "nut" or what == "ram" then chips(at, look, 4, 22, 0.6) end
	thud(at, 0.7, what == "ram" and 0.8 or 1)
	plant.flinch(model)
end
function M.stun(model, time) -- little kernels circle around the head
	local root = rootOf(model)
	if not root then return end
	local W = {}
	for i = 1, 3 do W[i] = V.piece("ntKernel") end
	local head = model:FindFirstChild("Head")
	local pose = model:FindFirstChild("UpperTorso") and V.pose(model, DIZZY, function(name, c, t)
		if name == "Waist" or name == "Neck" then return c * A(sin(t * 5) * 0.1, 0, cos(t * 5) * 0.16) end
	end, true)
	FX.run(time, function(_, t)
		if not root.Parent then return end
		local top = head and head.Parent and head.Position + UP * head.Size.Y * 0.95 or root.Position + UP * (root.Size.Y / 2 + 2)
		for i, q in ipairs(W) do
			local a = t * 6 + i / 3 * 2 * pi
			local s = 0.72 * FX.back(clamp(t / 0.15, 0.02, 1)) * (1 - FX.smooth((t - time + 0.15) / 0.15)) + 0.01
			V.put(q, C(top + V3(cos(a) * 1.7, sin(t * 7 + i) * 0.18, sin(a) * 1.7)) * A(t * 5, a, 0), s)
		end
	end, function()
		for _, q in ipairs(W) do q.p:Destroy() end
		if pose then pose.stop() end
	end)
end

------------------------------------------------------------ rocks come down from the cliff
function M.slide(at, n, spots, color, gold)
	local look, tint = lookOf(false, gold), color:Lerp(rgb(255, 255, 255), 0.18)
	local SL = Rules.SLIDE
	sound("boom2", at, 0.5, 0.6, 2)
	sound("dirt", at, 0.8, 0.6, 1.6)
	plant.shout("ROCKSLIDE!", at + UP * 5, 5, look, 290)
	dust(at + UP * 9, look, 10, 4, 10)
	for _, s in ipairs(spots) do
		local from = s.at - n * 5 + V3(rand() - 0.5, 0, rand() - 0.5) * 3 + UP * SL.high
		local d = FX.disc("disc", C(s.at + UP * 0.12), 1, rgb(40, 24, 20), { glow = 1, fade = 1 })
		local q = V.piece("ntLump", tint)
		local turn, land = A(rand() * 6, rand() * 6, 0), false
		FX.run(s.wait + SL.fall + 1.1, function(_, t)
			local k = clamp((t - s.wait) / SL.fall, 0, 1)
			local warn = clamp(t / (s.wait + SL.fall), 0, 1)
			if not land then d.set(Rules.SLIDE.radius * 1.7 * (0.4 + 0.6 * warn), 0.85 - 0.4 * warn) end
			local e = t - s.wait - SL.fall
			if e < 0 then
				V.put(q, C(from:Lerp(s.at + UP * s.size * 0.3, k * k)) * turn * A(k * 5, k * 3, 0), s.size * min(1, 0.05 + k * 6))
			else
				if not land then
					land = true
					d.kill()
					dust(s.at + UP * 0.4, look, 9, 2.8, 20)
					V.dirt(s.at, 1.2, 5)
					V.fling("ntLump", tint, s.at + UP, 5, { size = 1, power = 22, life = 0.8, up = 0.7 })
					bits.wave(s.at, look.glow, 2, SL.radius * 2, 0.35, 1.4)
					thud(s.at, 0.8, 0.65 + rand() * 0.15)
					FX.shake(0.4, s.at)
				end
				V.put(q, C(s.at + UP * (s.size * 0.3 + math.abs(sin(e * 9)) * exp(-e * 7) * 1.6 - FX.smooth((e - 0.6) / 0.5) * s.size)) * turn * A(5 + min(e, 0.4) * 2, 3, 0), s.size)
			end
		end, function() q.p:Destroy() if not land then d.kill() end end)
	end
end
return M
