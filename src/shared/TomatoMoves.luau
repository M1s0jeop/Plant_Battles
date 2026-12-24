-- TomatoMoves: what the tomato's abilities look like: Tomato, Ketchup Slick and Cherry Tomato Barrage. Only used on the player's own screen.
-- The rules live in TomatoHandler, KetchupHandler and CherryBarrageHandler (numbers in TomatoRules); they announce what happens through the
-- TomatoFX remote (TomatoFXClient). What you do yourself starts at once with the key. The first plant everybody gets: quick, clear and funny.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local bits = require(RS:WaitForChild("VineMoves")).bits
local plant = require(RS:WaitForChild("TrapMoves")).bits
local mouse = require(RS:WaitForChild("BananaMoves"))
local wet = require(RS:WaitForChild("MelonMoves")).bits
local Rules = require(RS:WaitForChild("TomatoRules"))
local V3, rgb, C, A = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles
local sin, cos, pi, rand, rad = math.sin, math.cos, math.pi, math.random, math.rad
local clamp, min, max = math.clamp, math.min, math.max
local UP, FLAT = V3(0, 1, 0), V3(1, 0, 1)
local lp = Players.LocalPlayer
local sound = wet.sound
local M = {}

local Fresh = { tint = rgb(255, 255, 255), juice = rgb(204, 26, 24), juice2 = rgb(255, 92, 58), sauce = rgb(255, 88, 52), glow = rgb(255, 112, 78), foam = rgb(255, 196, 160), bright = rgb(255, 226, 120), ink = rgb(112, 12, 22), vine = { leaf = rgb(122, 200, 66), leaf2 = rgb(62, 148, 48), petal = rgb(255, 222, 84) } }
local Shade = { tint = rgb(206, 84, 124), juice = rgb(134, 14, 52), juice2 = rgb(232, 62, 98), sauce = rgb(196, 34, 78), glow = rgb(255, 92, 128), foam = rgb(255, 150, 176), bright = rgb(255, 130, 160), ink = rgb(58, 12, 30), vine = V.Look.Shadow } -- the pomegranate's shadow clone
local function lookOf(shadow) return shadow and Shade or Fresh end
local function rootOf(m) return m and m.Parent and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) end
local function own(char) return char ~= nil and char == lp.Character end
local function inEyes(char) return own(char) and mouse.firstPerson() end
local function camera() return workspace.CurrentCamera.CFrame end
local function facing(pos, d) return CFrame.lookAt(pos, pos - d, math.abs(d.Unit.Y) > 0.98 and V3(1, 0, 0) or UP) end -- faces are on the +Z side
local function pointing(pos, d) return CFrame.lookAt(pos, pos + d, math.abs(d.Unit.Y) > 0.98 and V3(1, 0, 0) or UP) * A(-pi / 2, 0, 0) end -- long things point along +Y
local function hand(char) -- where the right hand holds something; low on the right when you look out of this body
	if inEyes(char) then return (camera() * C(1.55, -1.15, -2.7)).Position, 0.62 end
	return V.hand(char, "Right"), 1
end

------------------------------------------------------------ poses (degrees, then studs)
local REST = { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 0, 0, 0 }, LeftShoulder = { 0, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } }
local PITCH = { dur = 0.55, keys = { -- a baseball throw
	{ 0, {} },
	{ 0.08, { Waist = { 18, -46, 0 }, Neck = { 2, 36, 0 }, RightShoulder = { 160, 0, 40 }, RightElbow = { 100, 0, 0 }, LeftShoulder = { 92, 0, -8 }, LeftElbow = { 4, 0, 0 }, Root = { 0, 0, 0, 0, -0.1, 0.3 }, LeftHip = { 72, 0, -6 }, LeftKnee = { -70, 0, 0 }, RightHip = { -8, 0, 8 }, RightKnee = { -20, 0, 0 } } },
	{ 0.18, { Waist = { -34, 44, 0 }, Neck = { 16, -30, 0 }, RightShoulder = { 60, 0, -22 }, RightElbow = { 4, 0, 0 }, LeftShoulder = { -40, 0, -36 }, LeftElbow = { 50, 0, 0 }, Root = { 0, 0, 0, 0, -0.4, -0.45 }, LeftHip = { 50, 0, -6 }, LeftKnee = { -52, 0, 0 }, RightHip = { -40, 0, 6 }, RightKnee = { -18, 0, 0 } }, true },
	{ 0.34, { RightShoulder = { 24, 0, -34 }, Waist = { -38, 50, 0 } } },
	{ 0.55, REST },
} }
local AIM = { dur = 1.05, keys = { -- the bunch of cherries held out like a pistol
	{ 0, {} },
	{ 0.07, { Waist = { 4, -26, 0 }, Neck = { 0, 24, 0 }, RightElbow = { 0, 0, 0 }, RightShoulder = { 90, 0, 0 }, LeftShoulder = { 20, 0, -46 }, LeftElbow = { 84, 0, 0 }, Root = { 0, 0, 0, 0, -0.3, 0 }, LeftHip = { 34, 0, -10 }, LeftKnee = { -40, 0, 0 }, RightHip = { -20, 0, 12 }, RightKnee = { -24, 0, 0 } } },
	{ 0.85, {} },
	{ 1.05, REST },
} }
local SQUIRT = { dur = 0.8, keys = { -- both hands around the bottle, and squeeze
	{ 0, {} },
	{ 0.07, { Waist = { 20, 0, 0 }, Neck = { 6, 0, 0 }, RightShoulder = { 104, 0, -20 }, LeftShoulder = { 104, 0, 20 }, RightElbow = { 62, 0, 0 }, LeftElbow = { 62, 0, 0 }, Root = { 0, 0, 0, 0, 0, 0.2 }, LeftHip = { 30, 0, -10 }, LeftKnee = { -40, 0, 0 }, RightHip = { 0, 0, 12 }, RightKnee = { -30, 0, 0 } } },
	{ 0.15, { Waist = { -26, 0, 0 }, Neck = { 18, 0, 0 }, RightShoulder = { 66, 0, -22 }, LeftShoulder = { 66, 0, 22 }, RightElbow = { 22, 0, 0 }, LeftElbow = { 22, 0, 0 }, Root = { 0, 0, 0, 0, -0.6, -0.2 }, LeftHip = { 58, 0, -12 }, LeftKnee = { -74, 0, 0 }, RightHip = { 10, 0, 14 }, RightKnee = { -66, 0, 0 } }, true },
	{ 0.6, { Waist = { -30, 0, 0 } } },
	{ 0.8, REST },
} }
local SKATE = { dur = 9, fly = true, keys = { -- gliding over your own ketchup
	{ 0, {} },
	{ 0.14, { Waist = { -24, 0, 0 }, Neck = { 20, 0, 0 }, RightShoulder = { -20, 0, 46 }, LeftShoulder = { -20, 0, -46 }, RightElbow = { 24, 0, 0 }, LeftElbow = { 24, 0, 0 }, Root = { 0, 0, 0, 0, -0.45, 0 }, RightHip = { 26, 0, 8 }, LeftHip = { 26, 0, -8 }, RightKnee = { -48, 0, 0 }, LeftKnee = { -48, 0, 0 } } },
} }
local FLAIL = { dur = 0.7, fly = true, keys = { -- the feet are gone
	{ 0, {} },
	{ 0.07, { Waist = { 24, 0, 0 }, Neck = { -16, 0, 0 }, RightShoulder = { 140, 0, 66 }, LeftShoulder = { 116, 0, -78 }, RightElbow = { 12, 0, 0 }, LeftElbow = { 20, 0, 0 }, Root = { 24, 0, 0 }, RightHip = { 88, 0, 12 }, LeftHip = { 58, 0, -16 }, RightKnee = { -10, 0, 0 }, LeftKnee = { -36, 0, 0 } }, true },
	{ 0.48, { Root = { 14, 0, 0 } } },
	{ 0.7, REST },
} }

------------------------------------------------------------ juice
local function stain(at, n, color, size, life) -- a splat on whatever was hit; on a wall it slowly runs down
	local q = V.piece("pmSplat", color)
	q.p.Reflectance = 0.06
	local base = CFrame.fromMatrix(at + n * (0.04 + rand() * 0.05), n:Cross(V3(0.31, 0.1, 0.94)).Unit, n) * A(0, rand() * 6, 0)
	local wall = 1 - math.abs(n.Y)
	FX.run(life, function(_, t)
		local out = 0.2 + 0.8 * FX.back(min(1, t / 0.16))
		local dry = 1 - FX.smooth((t - life + 0.6) / 0.6)
		local wide = size * out * (0.4 + 0.6 * dry)
		V.put(q, base - UP * (wall * t * 0.45), V3(wide, size * 0.6 * dry + 0.01, wide))
	end, function() q.p:Destroy() end)
end
local function eyeballs(pos, look, push) -- the two eyes hop out, bounce, look around in surprise and are gone
	local g = V.ground(pos, 3, 18)
	local floor = g and g.Y or pos.Y - 60
	for s = -1, 1, 2 do
		local q = V.piece("tmEye", look.tint)
		local size = 0.62
		local at, v = pos + UP * 0.5, V3(rand() - 0.5, 0, rand() - 0.5) * 7 + camera().RightVector * s * 5 + push + UP * (24 + rand() * 9)
		local rot, spin, still = A(rand() * 6, rand() * 6, 0), V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 24, nil
		FX.run(2.3 + rand() * 0.3, function(k, t, dt)
			dt = min(dt, 0.05)
			if not still then
				v -= UP * 78 * dt
				at += v * dt
				rot *= A(spin.X * dt, spin.Y * dt, spin.Z * dt)
				if at.Y < floor + size / 2 and v.Y < 0 then
					at = V3(at.X, floor + size / 2, at.Z)
					v = V3(v.X * 0.45, -v.Y * 0.4, v.Z * 0.45)
					if v.Y < 5 then still = t end
				end
			else -- looks at you, then left and right
				local d = (camera().Position - at) * FLAT
				local w = t - still
				if d.Magnitude > 0.1 then rot = rot:Lerp((facing(Vector3.zero, d.Unit) * A(-0.35, sin(max(0, w - 0.3) * 9) * 0.7, 0)).Rotation, min(1, dt * 14)) end
			end
			local blink = still and math.abs(t - still - 0.75) < 0.07 and 0.15 or 1
			local z = size * (1 - FX.smooth((k - 0.88) / 0.12)) + 0.01
			V.put(q, C(at) * rot, V3(z, z * blink, z))
		end, function() q.p:Destroy() end)
	end
end
local function juicy(pos, look, n, power, size, push) -- pieces of tomato and drops
	V.fling("tmChunk", look.tint, pos, math.ceil(n * 0.6), { size = size, power = power, life = 0.95, up = 0.6, push = push })
	V.fling("tmSlice", look.tint, pos, math.ceil(n * 0.3), { size = size * 0.9, power = power * 0.9, life = 1, up = 0.7, push = push })
	V.fling("ccDrop", look.juice, pos, n + 2, { size = size * 0.42, power = power * 1.05, life = 0.6, up = 0.5, push = push })
end

-- sauce that sticks to somebody. face: over the whole face, otherwise a spot where they were hit
local stuck = {} -- [model] = { list of spots, how long }
local function smear(model, look, secs, at, size)
	local root = rootOf(model)
	if not root or inEyes(model) then return end
	local S = stuck[model]
	if not S then
		S = { list = {}, drip = 0, last = root.Position }
		stuck[model] = S
		S.job = FX.run(30, function(_, t, dt)
			S.t = t
			if not root.Parent or #S.list == 0 then S.job.stop = true return end
			for i = #S.list, 1, -1 do
				local s = S.list[i]
				s.t += dt
				local k = FX.back(min(1, s.t / 0.12)) * (1 - FX.smooth((s.t - s.life + 0.35) / 0.35))
				if s.t > s.life or not s.part.Parent then s.q.p:Destroy() table.remove(S.list, i) else
					local z = max(0.01, s.size * k)
					V.put(s.q, s.part.CFrame * C(0, -0.22 * s.t, 0) * s.off, V3(z, z * 0.7, z * (1 + 0.12 * s.t)))
				end
			end
			S.drip -= dt
			if S.drip < 0 and S.big and t < S.big then
				S.drip = 0.16
				local h = model:FindFirstChild("Head") or root
				V.fling("ccDrop", look.juice, h.Position - UP * 0.5, 1, { size = 0.3, power = 3, life = 0.5, up = 0, fall = 50 })
				if (root.Position - S.last).Magnitude > 2.6 then S.last = root.Position wet.splat(root.Position, look.juice, 0.7 + rand() * 0.5, 1.3) end
			end
		end, function()
			for _, s in ipairs(S.list) do s.q.p:Destroy() end
			stuck[model] = nil
		end)
	end
	local head = model:FindFirstChild("Head")
	local part, off = root, nil
	if at then -- where it was hit, a little out of the body
		local d = (at - root.Position)
		d = d.Magnitude > 0.1 and d.Unit or root.CFrame.LookVector
		off = root.CFrame:ToObjectSpace(pointing(at + d * 0.1, d)) * A(0, rand() * 6, 0)
	else
		part = head or root
		off = C(0, part == head and 0.1 or 0.5, -part.Size.Z / 2 - 0.03) * A(-pi / 2, 0, 0) * A(0, rand() * 6, 0)
		S.big = (S.t or 0) + secs
	end
	if #S.list > 7 then S.list[1].t = 99 end
	S.list[#S.list + 1] = { q = V.piece("pmSplat", at and look.sauce or look.juice), part = part, off = off, t = 0, life = secs, size = size }
end

------------------------------------------------------------ 1. TOMATO: it has a face, and it does not want to fly
local function newTomato(look)
	return { body = V.piece("tmTomato", look.tint), eyes = { V.piece("tmEye", look.tint), V.piece("tmEye", look.tint) }, mouth = V.piece("tmMouth", look.tint) }
end
local function drawTomato(T, cf, s, t, fear, flat) -- fear: 0 grumpy in the hand, 1 screaming; flat: pressed against what it has hit
	local w = 1 + 0.07 * sin(t * 24) + 0.4 * (flat or 0)
	V.put(T.body, cf, V3(s * w, s * (2 - w), s * w))
	for i, e in ipairs(T.eyes) do
		local side = i == 1 and -1 or 1
		local z = s * (0.27 + 0.05 * fear + 0.02 * sin(t * 31 + i * 2))
		V.put(e, cf * C(0.17 * s * side, 0.12 * s, 0.41 * s) * A(sin(t * 27 + i) * 0.16 * fear, side * 0.12 + sin(t * 19 + i * 3) * 0.2 * fear, 0), z)
	end
	V.put(T.mouth, cf * C(0, -0.15 * s, 0.475 * s) * A(0.22, 0, 0), V3(s * 0.4, s * (0.12 + 0.42 * fear * (0.85 + 0.15 * sin(t * 38))), s))
end
local function killTomato(T)
	T.body.p:Destroy() T.mouth.p:Destroy()
	for _, e in ipairs(T.eyes) do e.p:Destroy() end
end

local held, flying, acted = {}, {}, setmetatable({}, { __mode = "k" })
local function fresh(char, what) -- your own move starts with the key; when the server announces it a moment later it is not started again
	local a = acted[char]
	if a and a[1] == what and os.clock() - a[2] < 1 then return false end
	acted[char] = { what, os.clock() }
	return true
end
function M.toss(char)
	acted[char] = { "toss", os.clock() }
	V.pose(char, PITCH)
	if held[char] then held[char].over = true end
	local H = { T = newTomato(Fresh) }
	held[char] = H
	sound("whoosh", rootOf(char), 0.35, 1.2)
	H.job = FX.run(1.2, function(_, t)
		if H.taken or H.over or not char.Parent then H.job.stop = true return end
		local at, near = hand(char)
		H.pos = at + UP * 0.45 * near
		if near < 1 then near = 0.42 end
		drawTomato(H.T, facing(H.pos, camera().Position - H.pos), 1.5 * near * FX.back(clamp(t / 0.12, 0.02, 1)), t, 0.4)
	end, function()
		if not H.taken then killTomato(H.T) end
		if held[char] == H then held[char] = nil end
	end)
end
function M.fly(char, id, from, v, shadow) -- the same arc as the one the server calculates
	local look = lookOf(shadow)
	local H = char and held[char]
	if char and not H then V.pose(char, PITCH) end
	local F = { T = H and H.T or newTomato(look), pos = H and H.pos or char and V.hand(char, "Right") or from }
	if H then H.taken = true end
	flying[id] = F
	local mine, eyes = own(char), inEyes(char)
	local gap, drip = F.pos - from, 0
	local G = V3(0, -Rules.THROW.gravity, 0)
	local ray = RaycastParams.new()
	ray.FilterDescendantsInstances = { V.folder, FX.folder, char or V.folder, lp.Character or V.folder, workspace:FindFirstChild("ShadowClones") }
	local last, hit = F.pos, nil
	F.job = FX.run(Rules.THROW.time + 0.2, function(_, t)
		if F.over then F.job.stop = true return end
		if hit then -- it is there; the server's word comes a moment later
			drawTomato(F.T, F.cf, 1.95, t, 1, min(1, (t - hit) / 0.07))
			if t - hit > 0.45 then F.over, F.trail.stop = true, true end
			return
		end
		F.pos = from + v * t + G * (t * t / 2) + gap * (1 - FX.smooth(t / 0.16))
		local r = t > 0.1 and F.pos ~= last and workspace:Raycast(last, F.pos - last, ray)
		if r then
			hit = t
			F.pos = r.Position + r.Normal * 0.6
		end
		last = F.pos
		-- you see its face looking back at you; everybody else sees it coming
		local d = mine and camera().Position - F.pos or v + G * t
		F.cf = facing(F.pos, d) * A(0, sin(t * 7) * 0.35, sin(t * 13) * 0.3)
		drawTomato(F.T, F.cf, (1.6 + 0.35 * min(1, t * 3)) * (eyes and 0.4 + 0.6 * min(1, t / 0.3) or 1), t, 1) -- small right in front of the eyes
		if t > drip then
			drip = t + 0.055
			if not bits.far(F.pos, 150) then V.fling("ccDrop", look.juice, F.pos, 1, { size = 0.32, power = 3, life = 0.45, fall = 40 }) end
		end
	end, function()
		killTomato(F.T)
		flying[id] = nil
	end)
	F.trail = FX.ribbon(function() return F.pos end, Rules.THROW.time + 0.2, { look.juice2, look.juice }, 1.2, 0.24, { glow = 1.5, fade = 0.2 })
	sound("whoosh", from, 0.5, 0.85)
end
function M.splat(id, pos, n, model, shadow)
	local look = lookOf(shadow)
	local F = flying[id]
	if F then F.over, F.trail.stop = true, true end
	if bits.far(pos, 260) then return end
	juicy(pos + n * 0.4, look, 8, 24, 0.95, n * 9)
	wet.spray(pos + n * 0.3, look, 12, 26, 0.6)
	wet.mist(pos + n * 0.4, look, 4, 2.6, 9)
	V.leaves(pos + n * 0.4, 5, { look = look.vine, power = 17, size = 0.6, up = 0.6 })
	eyeballs(pos + n * 0.7, look, n * FLAT * 6)
	sound("splat", pos, 0.9, 0.9)
	sound("squish", pos, 0.7, 0.85)
	FX.shake(0.22, pos)
	local root = rootOf(model)
	if root then
		wet.splat(root.Position, look.juice, 2.1, 1.8)
		bits.wave(pos, look.foam, 1, 8, 0.25, 2)
		smear(model, look, Rules.THROW.slowTime + 0.2, nil, 0.95)
		sound("mush", root, 0.6, 0.8)
		plant.flinch(model)
		if not own(model) then
			local _, tall = bits.sizeOf(model, root)
			plant.shout("SPLAT!", root, tall * 0.5 + 2, look, 170, true)
		end
	else
		stain(pos, n, look.juice, 2.4, 2.3)
		for i = 1, 4 do
			local a = i * 1.9 + rand()
			local side = n:Cross(V3(0.31, 0.1, 0.94)).Unit
			stain(pos + (side * cos(a) + n:Cross(side) * sin(a)) * (2.8 + rand() * 1.2), n, look.juice, 0.35 + rand() * 0.45, 2)
		end
		if n.Y > 0.6 then
			wet.crown(pos, look.juice, 1.9, 2.3, 0.45)
			bits.wave(pos, look.glow, 1, 9, 0.28, 2)
		end
	end
end

------------------------------------------------------------ hit yourself: tomato all over the screen
function M.blind()
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "TomatoSplatGui", true, false, 100
	local tint = Instance.new("Frame")
	tint.Size, tint.BackgroundColor3, tint.BorderSizePixel, tint.Parent = UDim2.fromScale(1, 1), rgb(196, 24, 18), 0, gui
	local view = Instance.new("ViewportFrame")
	view.Size, view.BackgroundTransparency, view.Ambient, view.LightColor, view.LightDirection = UDim2.fromScale(1, 1), 1, rgb(170, 160, 160), rgb(255, 250, 240), V3(-0.4, -0.7, -1)
	view.Parent = gui
	local cam = Instance.new("Camera")
	cam.FieldOfView, cam.CFrame = 10, C(0, 0, 5 / math.tan(rad(5))) -- the screen is 10 high there
	cam.Parent, view.CurrentCamera = view, cam
	gui.Parent = lp:WaitForChild("PlayerGui")
	local size = workspace.CurrentCamera.ViewportSize
	local w = 5 * size.X / size.Y
	local assets = RS:WaitForChild("AbilityAssets")
	local list = {}
	local function add(name, color, o)
		local src = assets:FindFirstChild(name)
		if not src then return end
		local p = src:Clone()
		if color then p.Color = color end
		p.Parent = view
		o.p, o.size, o.off = p, src.Size, src:GetAttribute("Offset") or Vector3.zero
		list[#list + 1] = o
	end
	local facingYou = A(pi / 2, 0, 0)
	for i, q in ipairs({ { -0.62, 0.46, 2.6 }, { 0.6, 0.52, 3 }, { -0.3, -0.55, 2 }, { 0.72, -0.45, 2.3 }, { 0.1, 0.2, 1.7 }, { -0.9, -0.35, 1.8 } }) do
		local x, y, s = (q[1] + (rand() - 0.5) * 0.16) * w, (q[2] + (rand() - 0.5) * 0.16) * 5, q[3] * (0.85 + rand() * 0.3)
		add("pmSplat", i % 2 == 0 and rgb(214, 30, 24) or rgb(188, 22, 22), { x = x, y = y, z = i * 0.4, s = s, wait = (i - 1) * 0.035, slide = 0.7 + rand() * 0.8, rot = facingYou * A(0, rand() * 6, 0), thin = 0.5 })
		for d = 1, 3 do -- little ones all around
			local a, far = rand() * 6, s * (1.05 + rand() * 0.45)
			add("pmSplat", rgb(204, 28, 24), { x = x + cos(a) * far, y = y + sin(a) * far, z = i * 0.4 + 0.05, s = s * (0.1 + rand() * 0.13), wait = 0.05 + (i - 1) * 0.035, slide = 0.5 + rand(), rot = facingYou * A(0, rand() * 6, 0), thin = 0.5 })
		end
		for d = 1, 2 do add("ccDrop", rgb(196, 24, 22), { x = x + (d - 1.5) * s * 0.9, y = y - s * 0.55, z = i * 0.4 + 0.1, s = s * (0.42 + rand() * 0.25), wait = 0.2 + rand() * 0.3, slide = 1.6 + rand() * 1.4, rot = CFrame.identity, tall = 1.5 }) end
	end
	for s = -1, 1, 2 do add("tmEye", nil, { x = (0.12 + s * 0.09) * w, y = 1.2 + s * 0.3, z = 4, s = 1.15, wait = 0.05, slide = 1.3 + rand() * 0.6, rot = CFrame.identity, eye = s }) end
	FX.run(2.5, function(k, t)
		tint.BackgroundTransparency = 0.62 + 0.38 * FX.out(k)
		view.ImageTransparency = FX.smooth((t - 2) / 0.5)
		for _, o in ipairs(list) do
			local a = t - o.wait
			local s = o.s * (a > 0 and FX.back(min(1, a / 0.13)) or 0) + 0.001
			local down = o.slide * max(0, a - 0.25) ^ 1.6 * 0.7
			local S = V3(s, s * (o.thin or o.tall or 1), s)
			o.p.Size = (o.size * S):Max(V3(0.05, 0.05, 0.05))
			o.p.CFrame = C(o.x, o.y - down, o.z) * (o.eye and A(sin(t * 6 + o.eye) * 0.45, sin(t * 4.3 + o.eye * 2) * 0.6, 0) or o.rot) * C(o.off * S)
		end
	end, function() gui:Destroy() end)
	FX.shake(0.45)
end

------------------------------------------------------------ 2. KETCHUP SLICK
function M.squirt(char) -- the bottle; on your own screen it starts with the key
	if not fresh(char, "squirt") then return end
	local root = rootOf(char)
	V.pose(char, SQUIRT)
	local q = V.piece("tmBottle")
	local a = FX.anchor(root.Position)
	local jet = FX.emitter(a, { tex = "glow", color = { Fresh.juice2, Fresh.juice }, size = { { 0, 0.5 }, { 0.6, 0.9 }, { 1, 0.3 } }, fade = { { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }, life = { 0.25, 0.4 }, speed = { 44, 62 }, spread = 7, accel = V3(0, -40, 0), add = 0.05, glow = 1.5, face = Enum.NormalId.Front })
	sound("squish", root, 0.8, 0.7)
	sound("glug", root, 0.5, 0.9, 0.5)
	FX.run(0.78, function(_, t)
		if not root.Parent then return end
		local d = root.CFrame.LookVector
		local mid, s = nil, 3.4
		if inEyes(char) then mid, s = (camera() * C(0.95, -1.35, -2.4)).Position, 1.5 else mid = (V.hand(char, "Right") + V.hand(char, "Left")) / 2 end
		local press = t > 0.12 and t < 0.58
		local squeeze = press and 0.16 + 0.12 * sin(t * 44) or 0
		s *= FX.back(clamp(t / 0.09, 0.02, 1)) * (1 - FX.smooth((t - 0.66) / 0.12))
		local cf = pointing(mid - d * s * 0.22, d - UP * 0.35) * A(0, t * 2, 0)
		V.put(q, cf, V3(s * (1 + squeeze), s, s * (1 - squeeze * 1.6)))
		a.CFrame = CFrame.lookAt(cf * V3(0, s, 0), cf * V3(0, s * 2, 0))
		jet.Rate, jet.Enabled = press and 90 or 0, press
	end, function()
		q.p:Destroy()
		FX.stopEmit(a, 0.6)
	end)
end
local function patchCF(S, along, side, lift)
	local p = S.start + S.dir * along + S.right * side
	local _, _, y = Rules.onSlick(S, p)
	local _, _, y2 = Rules.onSlick(S, p + S.dir)
	local f = (S.dir + UP * clamp(along < 1 and 0 or y2 - y, -1.2, 1.2)).Unit
	local n = S.right:Cross(f)
	return CFrame.fromMatrix(V3(p.X, y, p.Z) + n * lift, S.right, n)
end
function M.slick(char, start, dir, heights, shadow)
	local look = lookOf(shadow)
	if char and not shadow then M.squirt(char) end
	local S = { start = start, dir = dir, right = V3(-dir.Z, 0, dir.X), heights = heights }
	if bits.far(start, 320) then return end
	local rule = Rules.SLICK
	local L = (#heights - 1) * rule.step
	local patches = {}
	local function patch(along, side, x, z)
		local q = V.piece("pmSplat", look.juice)
		q.p.Reflectance = 0.08
		patches[#patches + 1] = { q = q, cf = patchCF(S, along, side, 0.03 + (#patches % 4) * 0.022) * A(0, rand() < 0.5 and pi or 0, 0) * A(0, (rand() - 0.5) * 0.3, 0), t = along / L * rule.grow, x = x, z = z }
	end
	for i = 0, #heights - 1 do patch(i * rule.step, (rand() - 0.5) * 0.5, rule.width / 2 * (0.98 + rand() * 0.16), 2.6 + rand() * 0.6) end
	for i = 1, 9 do patch((i - rand()) / 9 * L, (i % 2 * 2 - 1) * (3.8 + rand() * 1.1), 0.4 + rand() * 0.5, 0.4 + rand() * 0.5) end
	-- the squiggle on top, like on a hot dog
	local rope = V.vine({ n = 66, r = 0.36, tip = 0.92, bare = true, look = { deep = look.sauce, mid = look.sauce, tip = look.sauce, leaf = look.sauce, leaf2 = look.sauce } })
	for _, p in ipairs(rope.parts) do p.Reflectance = 0.06 end
	local function path(u)
		local along = 0.6 + u * (L - 1.2)
		return patchCF(S, along, sin(along * 0.95) * 2.3 * min(1, along / 3), 0.3).Position
	end
	local root, skate, splash, last = rootOf(char), nil, 0, nil
	local done = false
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local job
	job = FX.run(rule.time + 0.6, function(_, t)
		local g = min(1, t / rule.grow)
		local gone = FX.smooth((t - rule.time + 0.1) / 0.7)
		if t < rule.grow + 0.35 or gone > 0 then
			for _, p in ipairs(patches) do
				local k = clamp((t - p.t) / 0.16, 0, 1)
				local z = (k > 0 and FX.back(k) or 0) * (1 - gone) + 0.002
				V.put(p.q, p.cf, V3(p.x * z, 0.9 * min(1, z), p.z * z))
			end
		end
		if not done or gone > 0 then rope:draw(path, g, gone > 0 and function() return max(0.02, 1 - gone) end or nil) end
		if g >= 1 then done = true end
		if g < 1 and rand() < 0.5 then
			local at = patchCF(S, g * L, 0, 0.5).Position
			V.fling("ccDrop", look.juice, at, 1, { size = 0.5, power = 13, up = 0.8, life = 0.5 })
			if t - (last or -1) > 0.12 then last = t sound("squish", at, 0.35, 0.8 + rand() * 0.3, 0.3) end
		end
		-- the hero skates on it
		if not shadow and hum and root and root.Parent then
			local on = t < rule.time and hum.Health > 0 and hum.MoveDirection.Magnitude > 0.1 and hum.FloorMaterial ~= Enum.Material.Air and Rules.isOn(S, root.Position, t)
			if on and not skate then
				skate = V.pose(char, SKATE, function(name, c, s) -- pushes off with one leg after the other
					local k = sin(s * 8)
					if name == "RightHip" then return c * A(-0.75 * max(0, k), 0, 0.3 * max(0, k)) elseif name == "LeftHip" then return c * A(-0.75 * max(0, -k), 0, -0.3 * max(0, -k)) end
					if name == "RightShoulder" then return c * A(-0.7 * k, 0, 0) elseif name == "LeftShoulder" then return c * A(0.7 * k, 0, 0) end
					if name == "Waist" then return c * A(0, 0.25 * k, 0.08 * k) end
				end, true)
				splash = t
			elseif skate and not on then
				skate.stop()
				skate = nil
			end
			if on and t > splash then
				splash = t + 0.09
				local foot = root.Position - UP * (hum.HipHeight + root.Size.Y / 2 - 0.3)
				V.fling("ccDrop", look.sauce, foot, 2, { size = 0.42, power = 12, up = 0.7, life = 0.45, push = -root.CFrame.LookVector * 9 })
				if rand() < 0.22 then sound("mush", root, 0.25, 1 + rand() * 0.3, 0.3) end
			end
		end
	end, function()
		if skate then skate.stop() end
		rope:kill()
		for _, p in ipairs(patches) do p.q.p:Destroy() end
	end)
end
local slipped = setmetatable({}, { __mode = "k" })
function M.slip(model, dir, shadow) -- somebody else is on it
	local root = rootOf(model)
	if not root or bits.far(root.Position, 200) then return end
	local look = lookOf(shadow)
	local _, tall = bits.sizeOf(model, root)
	local foot = root.Position - UP * tall * 0.42
	V.fling("ccDrop", look.sauce, foot, 6, { size = 0.5, power = 18, up = 0.7, life = 0.55, push = -dir * 7 })
	sound("slide", root, 0.35, 0.8, 0.4)
	sound("squish", root, 0.6, 0.85)
	smear(model, look, 1.6, foot + UP * tall * (0.2 + rand() * 0.4) + V3(rand() - 0.5, 0, rand() - 0.5) * 1.6, 0.5)
	if model:FindFirstChild("UpperTorso") and not model:GetAttribute("IsBoss") then
		local ph = rand() * 6
		V.pose(model, FLAIL, function(name, c, t)
			if name:find("Shoulder") then return c * A(sin(t * 26 + ph + #name * 2) * 0.7, 0, 0) end
			if name:find("Hip") then return c * A(sin(t * 22 + ph + #name * 2) * 0.4, 0, 0) end
		end)
	end
	local now = os.clock()
	if now - (slipped[model] or 0) > 2.4 then
		slipped[model] = now
		plant.shout("SLIP!", root, tall * 0.5 + 1.8, look, 150, true)
	end
end

------------------------------------------------------------ 3. CHERRY TOMATO BARRAGE
local bunches, cherries = {}, {}
local function place(i, z) return C((i % 2 == 0 and 1 or -1) * 0.2 * z, (0.23 + (i - 1) * 0.145) * z, 0) end -- where the ith cherry hangs
function M.bunch(char, at, shadow) -- at: what it is aimed at
	if not fresh(char, "bunch") and bunches[char] then bunches[char].at = at return end
	local look = lookOf(shadow)
	local root = rootOf(char)
	if not root then return end
	if bunches[char] then bunches[char].over = true end
	local B = { stalk = V.piece("tmTruss", look.tint), fruit = {}, kick = 0, at = at }
	for i = 1, 6 do B.fruit[i] = V.piece("tmCherry", look.tint) end
	bunches[char] = B
	V.pose(char, AIM, function(name, c, t)
		if name == "RightShoulder" and t > 0.03 and t < 0.86 then return V.aim(char, "Right", B.at) * A(0.35 * B.kick, 0, 0) end
	end)
	sound("rustle", root, 0.5, 1, 0.3)
	B.job = FX.run(1.05, function(_, t, dt)
		if B.over or not root.Parent then B.job.stop = true return end
		B.kick *= math.exp(-dt * 16)
		local p, near = hand(char)
		local d = B.at - p
		d = d.Magnitude > 0.5 and d.Unit or root.CFrame.LookVector
		local s = 2.7 * near * FX.back(clamp(t / 0.1, 0.02, 1)) * (1 - FX.smooth((t - 0.93) / 0.12)) + 0.01
		B.cf = pointing(p - d * (0.3 + 0.5 * B.kick) * near, d) * A(0, sin(t * 18) * 0.12, B.kick * 0.2)
		B.s = s
		V.put(B.stalk, B.cf, s)
		for i, q in pairs(B.fruit) do
			local at2 = (B.cf * place(i, s)).Position
			local look2 = own(char) and camera().Position - at2 or d
			V.put(q, facing(at2, look2) * A(0, 0, sin(t * 30 + i * 2) * 0.16), 0.72 * near * min(1, s) * (1 + 0.06 * sin(t * 26 + i)))
		end
	end, function()
		B.stalk.p:Destroy()
		for _, q in pairs(B.fruit) do q.p:Destroy() end
		if bunches[char] == B then bunches[char] = nil end
	end)
end
function M.cherry(char, id, i, from, v, shadow) -- the ith shot
	local look = lookOf(shadow)
	local B = char and bunches[char]
	local n = 7 - i -- the outermost one first
	local start = from
	if B and B.cf then
		start = (B.cf * place(n, B.s)).Position
		local q = B.fruit[n]
		if q then B.fruit[n] = nil q.p:Destroy() end
		B.kick = 1
		V.fling("ccDrop", look.juice, start, 2, { size = 0.26, power = 11, up = 0.4, life = 0.35, push = v.Unit * 8 })
	end
	local F = { q = V.piece("tmCherry", look.tint), pos = start }
	cherries[id] = F
	local gap, G = start - from, V3(0, -Rules.CHERRY.gravity, 0)
	F.job = FX.run(Rules.CHERRY.time + 0.05, function(_, t)
		if F.over then F.job.stop = true return end
		F.pos = from + v * t + G * (t * t / 2) + gap * (1 - FX.smooth(t / 0.12))
		V.put(F.q, facing(F.pos, v) * A(0, 0, t * 15 * (i % 2 == 0 and 1 or -1)), 0.8 + 0.25 * min(1, t * 8))
	end, function()
		F.q.p:Destroy()
		cherries[id] = nil
	end)
	F.trail = FX.ribbon(function() return F.pos end, Rules.CHERRY.time + 0.05, { look.juice2, look.juice }, 0.7, 0.13, { glow = 1.7, fade = 0.15 })
	sound("knock", from, 0.45, 0.8 + i * 0.05)
	sound("mush", from, 0.3, 1.1 + i * 0.05, 0.3)
	if own(char) then FX.shake(0.1) end
end
function M.pop(id, pos, n, model, shield, shadow)
	local look = lookOf(shadow)
	local F = cherries[id]
	if F then F.over, F.trail.stop = true, true end
	if bits.far(pos, 200) then return end
	V.fling("ccDrop", look.juice, pos + n * 0.2, 5, { size = 0.36, power = 17, up = 0.45, life = 0.5, push = n * 7 })
	V.fling("tmChunk", look.tint, pos + n * 0.2, 2, { size = 0.5, power = 15, up = 0.6, life = 0.7, push = n * 6 })
	wet.spray(pos + n * 0.2, look, 5, 15, 0.42)
	sound("splat", pos, 0.42, 1.12)
	if shield then -- it bites into the shell
		FX.shatter(pos, 4, { color = rgb(148, 98, 56), size = 0.5, power = 22, life = 0.7, from = 0.3 })
		sound("knock", pos, 0.6, 0.65)
	end
	if rootOf(model) then
		smear(model, look, 1.5, pos, 0.42 + rand() * 0.16)
		if not shield then plant.flinch(model) end
	else stain(pos, n, look.juice, 0.95 + rand() * 0.4, 1.7) end
end
M.bits = { newTomato = newTomato, drawTomato = drawTomato, place = place, Fresh = Fresh } -- for AbilityExhibits
return M
