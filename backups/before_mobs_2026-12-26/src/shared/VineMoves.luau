-- VineMoves: what the three vine abilities look like. Vine Grapple, Vine Cage and Wild Thicket.
-- The rules (who is hit, how long, how far) live in the server handlers; the numbers below only have to match them.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local V3, rgb, A = Vector3.new, Color3.fromRGB, CFrame.Angles
local sin, cos, pi, rand, rad = math.sin, math.cos, math.pi, math.random, math.rad
local clamp = math.clamp
local UP, FLAT = V3(0, 1, 0), V3(1, 0, 1)
local M = {}
local lp = Players.LocalPlayer

local function lookOf(o, char) return o and o.shadow and V.Look.Shadow or char and V.skin(char, "Vine Plant") or o and V.Look[o.skin or 0] or V.Look.Garden end
local function far(pos, d) return (workspace.CurrentCamera.CFrame.Position - pos).Magnitude > d end
local function wave(pos, color, from, to, dur, glow)
	local d = FX.disc("ring", CFrame.new(pos + V3(0, 0.3, 0)), from, color, { glow = glow or 3 })
	FX.run(dur, function(k) d.set(from + (to - from) * FX.out(k), k ^ 1.5) end, d.kill)
end
local function readier(list) -- many vines at once would be a hitch: call it every frame, and it makes the next few of them ready before they grow
	local i = 0
	return function(count)
		while count > 0 and list[i + 1] do
			i += 1
			if not list[i].built then list[i]:build() count -= 1 end
		end
	end
end
local function flatDir(d, other)
	d *= FLAT
	return d.Magnitude > 0.05 and d.Unit or other or V3(0, 0, -1)
end

------------------------------------------------------------ poses (degrees, then studs)
local WHIP = { dur = 9, keys = {
	{ 0, {} },
	{ 0.06, { Waist = { 4, -38, 0 }, Neck = { 0, 28, 0 }, RightShoulder = { 150, 0, 42 }, RightElbow = { 95, 0, 0 }, LeftShoulder = { 62, 0, -24 }, LeftElbow = { 30, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { -14, 0, 6 }, LeftHip = { 20, 0, -6 }, RightKnee = { -22, 0, 0 }, LeftKnee = { -20, 0, 0 } } },
	{ 0.15, { Waist = { -14, 30, 0 }, Neck = { 8, -24, 0 }, RightElbow = { 0, 0, 0 }, LeftShoulder = { -42, 0, -28 }, LeftElbow = { 50, 0, 0 }, Root = { 0, 0, 0, 0, -0.18, -0.2 }, LeftHip = { 44, 0, -6 }, LeftKnee = { -44, 0, 0 }, RightHip = { -26, 0, 6 }, RightKnee = { -8, 0, 0 } }, true },
	-- both hands on the vine, leaning back against it
	{ 0.42, { Waist = { 13, 18, 0 }, Neck = { -4, -14, 0 }, RightElbow = { 14, 0, 0 }, LeftElbow = { 46, 0, 0 }, Root = { 6, 0, 0, 0, -0.34, 0.12 }, LeftHip = { 52, 0, -10 }, LeftKnee = { -38, 0, 0 }, RightHip = { 2, 0, 12 }, RightKnee = { -46, 0, 0 } } },
} }
local FLY = { dur = 0.6, fly = true, keys = {
	{ 0, { Waist = { 10, 0, 0 }, Neck = { 20, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftShoulder = { -30, 0, -26 }, LeftElbow = { 34, 0, 0 }, RightHip = { -12, 0, 4 }, RightKnee = { -30, 0, 0 }, LeftHip = { 62, 0, -4 }, LeftKnee = { -88, 0, 0 }, RightAnkle = { -40, 0, 0 }, Root = { -1, 0, 0 } } },
	{ 0.6, { LeftHip = { 40, 0, -4 }, RightKnee = { -14, 0, 0 } } },
} }
local LAND = { dur = 0.34, fly = true, keys = {
	{ 0, { Waist = { -24, 0, 0 }, RightShoulder = { 60, 0, 34 }, RightElbow = { 40, 0, 0 }, LeftShoulder = { -36, 0, -46 }, LeftElbow = { 20, 0, 0 }, LeftHip = { 74, 0, -8 }, LeftKnee = { -82, 0, 0 }, RightHip = { 0, 0, 8 }, RightKnee = { -74, 0, 0 }, Root = { -6, 0, 0, 0, -0.85, 0 } } },
	{ 0.34, { Root = { 0, 0, 0, 0, -0.2, 0 }, LeftKnee = { -30, 0, 0 }, LeftHip = { 25, 0, 0 }, RightKnee = { -20, 0, 0 } } },
} }
local YANK = { dur = 0.72, keys = {
	{ 0, { Waist = { -16, 14, 0 }, Neck = { 6, 0, 0 }, RightShoulder = { 92, 0, -10 }, LeftShoulder = { 92, 0, 14 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 8, 0, 0 }, Root = { 0, 0, 0, 0, -0.2, -0.2 }, LeftHip = { 40, 0, -8 }, LeftKnee = { -50, 0, 0 }, RightHip = { -16, 0, 8 }, RightKnee = { -16, 0, 0 } } },
	{ 0.09, { Waist = { -26, 22, 0 } } },
	{ 0.24, { Waist = { 26, -40, 0 }, Neck = { -8, 32, 0 }, RightShoulder = { 28, 0, 34 }, RightElbow = { 118, 0, 0 }, LeftShoulder = { 66, 0, 40 }, LeftElbow = { 88, 0, 0 }, Root = { 10, 0, 0, 0, -0.42, 0.25 }, LeftHip = { 62, 0, -10 }, LeftKnee = { -34, 0, 0 }, RightHip = { 6, 0, 14 }, RightKnee = { -70, 0, 0 } }, true },
	{ 0.56, { Waist = { 20, -34, 0 } } },
	{ 0.72, { Waist = { 4, -8, 0 }, RightShoulder = { 12, 0, 12 }, RightElbow = { 30, 0, 0 }, LeftShoulder = { 14, 0, -8 }, LeftElbow = { 24, 0, 0 }, Root = { 0, 0, 0 }, LeftHip = { 10, 0, 0 }, LeftKnee = { -10, 0, 0 }, RightKnee = { -10, 0, 0 } } },
} }
local CAUGHT = { dur = 9, keys = { { 0, { Waist = { -6, 0, 0 }, Neck = { 14, 0, 0 }, RightShoulder = { 6, 0, -9 }, RightElbow = { 22, 0, 0 }, LeftShoulder = { 6, 0, 9 }, LeftElbow = { 22, 0, 0 }, RightHip = { 0, 0, -3 }, LeftHip = { 0, 0, 3 }, RightKnee = { -6, 0, 0 }, LeftKnee = { -6, 0, 0 } } } } }
local KNEEL = { LeftHip = { 92, 0, -8 }, LeftKnee = { -92, 0, 0 }, RightHip = { 14, 0, 10 }, RightKnee = { -104, 0, 0 }, RightAnkle = { -30, 0, 0 } }
local function with(t, legs) for k, v in pairs(legs) do t[k] = v end return t end
local RAISE = { dur = 2.25, keys = { -- hands into the soil, pull the cage up, close the fists
	{ 0, {} },
	{ 0.09, { Waist = { 16, 0, 0 }, Neck = { 8, 0, 0 }, RightShoulder = { 164, 0, 22 }, LeftShoulder = { 164, 0, -22 }, RightElbow = { 40, 0, 0 }, LeftElbow = { 40, 0, 0 }, Root = { 0, 0, 0, 0, 0.35, 0 }, LeftHip = { 30, 0, -4 }, LeftKnee = { -30, 0, 0 }, RightHip = { 5, 0, 4 }, RightKnee = { -30, 0, 0 }, RightAnkle = { 0, 0, 0 } } },
	{ 0.2, with({ Waist = { -46, 0, 0 }, Neck = { 34, 0, 0 }, RightShoulder = { 84, 0, 12 }, LeftShoulder = { 84, 0, -12 }, RightElbow = { 6, 0, 0 }, LeftElbow = { 6, 0, 0 }, RightWrist = { 50, 0, 0 }, LeftWrist = { 50, 0, 0 }, Root = { -8, 0, 0, 0, -1.05, 0 } }, KNEEL), true },
	{ 0.5, { Waist = { -42, 0, 0 } } },
	{ 1.45, { Waist = { 14, 0, 0 }, Neck = { 12, 0, 0 }, RightShoulder = { 152, 0, 30 }, LeftShoulder = { 152, 0, -30 }, RightElbow = { 30, 0, 0 }, LeftElbow = { 30, 0, 0 }, RightWrist = { -30, 0, 0 }, LeftWrist = { -30, 0, 0 }, Root = { 4, 0, 0, 0, -0.12, 0 }, LeftHip = { 24, 0, -14 }, LeftKnee = { -24, 0, 0 }, RightHip = { 0, 0, 16 }, RightKnee = { -18, 0, 0 }, RightAnkle = { 0, 0, 0 } } },
	{ 1.72, { Waist = { -14, 0, 0 }, Neck = { 4, 0, 0 }, RightShoulder = { 78, 0, -24 }, LeftShoulder = { 78, 0, 24 }, RightElbow = { 88, 0, 0 }, LeftElbow = { 88, 0, 0 }, RightWrist = { 0, 0, 0 }, LeftWrist = { 0, 0, 0 }, Root = { 0, 0, 0, 0, -0.3, 0 }, LeftKnee = { -36, 0, 0 }, LeftHip = { 34, 0, -14 }, RightKnee = { -34, 0, 0 } }, true },
	{ 2.25, { Waist = { -8, 0, 0 } } },
} }
local SLAM = { dur = 1.15, keys = { -- a leap, both fists into the ground
	{ 0, {} },
	{ 0.13, { Waist = { 24, 0, 0 }, Neck = { -6, 0, 0 }, RightShoulder = { 196, 0, -8 }, LeftShoulder = { 196, 0, 8 }, RightElbow = { 46, 0, 0 }, LeftElbow = { 46, 0, 0 }, Root = { 6, 0, 0, 0, 1.9, 0 }, LeftHip = { 66, 0, -8 }, LeftKnee = { -92, 0, 0 }, RightHip = { 14, 0, 8 }, RightKnee = { -70, 0, 0 }, RightAnkle = { -30, 0, 0 } } },
	{ 0.24, with({ Waist = { -56, 0, 0 }, Neck = { 30, 0, 0 }, RightShoulder = { 88, 0, 6 }, LeftShoulder = { 88, 0, -6 }, RightElbow = { 4, 0, 0 }, LeftElbow = { 4, 0, 0 }, Root = { -10, 0, 0, 0, -1.1, 0 } }, KNEEL), true },
	{ 0.72, { Waist = { -50, 0, 0 }, Neck = { 40, 0, 0 } } },
	{ 1.15, { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 10, 0, 12 }, LeftShoulder = { 10, 0, -12 }, RightElbow = { 14, 0, 0 }, LeftElbow = { 14, 0, 0 }, Root = { 0, 0, 0 }, LeftHip = { 8, 0, 0 }, LeftKnee = { -8, 0, 0 }, RightHip = { 0, 0, 0 }, RightKnee = { -6, 0, 0 }, RightAnkle = { 0, 0, 0 } } },
} }

-- small earth mounds where something breaks through
local function mound(pos, size, life, look)
	local q = V.piece("vnMound", look == V.Look.Shadow and rgb(150, 110, 120) or nil, look)
	local cf = CFrame.new(pos) * A(0, rand() * 6, 0)
	FX.run(life, function(k, t)
		local s = size * FX.out(math.min(1, t / 0.18)) * (1 - FX.smooth((t - life + 0.5) / 0.5))
		V.put(q, cf, V3(s, s * 0.8, s) + V3(0.02, 0.02, 0.02))
	end, function() V.drop(q) end)
end

------------------------------------------------------------ 1. VINE GRAPPLE
local lines = {} -- [character] = the vine it is holding
local function sizeOf(model, root)
	local e = model:GetExtentsSize()
	local x, z = clamp(e.X * 0.5 + 0.12, 1.15, 6), clamp(e.Z * 0.5 + 0.35, 1, 6)
	return (x + z) / 2, clamp(e.Y, 3.4, 14), x, z
end
-- a point on the oval around a body, a = angle, grow = how loose
local function around(root, x, z, a, grow, y)
	local r = root.CFrame.RightVector * FLAT
	r = r.Magnitude > 0.05 and r.Unit or V3(1, 0, 0)
	return root.Position + r * (cos(a) * x * grow) + V3(-r.Z, 0, r.X) * (sin(a) * z * grow) + V3(0, y, 0)
end
local function facing(root, x, z, to) -- the angle on that oval that looks at a point
	local r = root.CFrame.RightVector * FLAT
	r = r.Magnitude > 0.05 and r.Unit or V3(1, 0, 0)
	local d = to - root.Position
	return math.atan2(d:Dot(V3(-r.Z, 0, r.X)) / z, d:Dot(r) / x)
end

-- target = { model = , root = } or { point = , normal = }; o = { shadow, still = no body pose, quick = lets go by itself }
function M.grapple(char, target, o)
	o = o or {}
	M.release(char, "drop")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local look = lookOf(o, char)
	local L = { char = char, phase = "fly", at = 0, t = 0 }
	lines[char] = L
	local tr = target.root
	local thick, tall, wide, deep = 1.2, 5, 1.2, 1.2
	if tr then thick, tall, wide, deep = sizeOf(target.model, tr) end
	local function goal(hand)
		if not tr then return target.point end
		return around(tr, wide, deep, facing(tr, wide, deep, hand), 0.95, tall * 0.06)
	end
	local g0 = goal(root.Position)
	L.flight = M.flight(root.Position, g0)

	local main = V.vine({ n = 20, r = 0.2, tip = 0.8, look = look, leaves = 9, leaf = 0.95, thorns = 7, thorn = 0.42, flowers = 2, flower = 0.55, bare = true, cane = 0.8 })
	local wrap = V.vine({ n = 30, r = 0.085, tip = 0.8, look = look, bare = true, lights = 12, thorn = 0.34 })
	wrap:tint(look.tip, 0.55)
	local sleeve = V.vine({ n = 12, r = 0.13, tip = 0.4, look = look, leaves = 3, leaf = 0.6 })
	local bud = V.piece("vnBud", look == V.Look.Shadow and look.tip or nil, look)
	local claws = {}
	for i = 1, 4 do claws[i] = V.piece("vnClaw", look == V.Look.Shadow and look.tip or nil, look) end
	local coil, roots, caught, bow = nil, {}, nil, nil
	local tip, dir = root.Position, (g0 - root.Position).Unit
	local grip = CFrame.lookAt(g0, g0 + dir)

	-- the arm throws, then holds on to the vine
	local pose
	if not o.still then
		pose = V.pose(char, WHIP, function(name, c, t)
			if name == "RightShoulder" then return c:Lerp(V.aim(char, "Right", tip) * A(0, 0, 0), clamp((t - 0.07) / 0.06, 0, 1)) end
			if name == "LeftShoulder" and t > 0.15 then return c:Lerp(V.aim(char, "Left", V.hand(char, "Right") + dir * 0.6), clamp((t - 0.15) / 0.2, 0, 1)) end
			if name == "Waist" and t > 0.4 then return c * A(rad(sin(t * 31) * 0.9), rad(sin(t * 23) * 1.1), 0) end
		end, true)
	end
	FX.sound("whip", root, 0.8, 1)

	local function onHit()
		L.phase, L.at, L.hit = "hold", L.t, L.t
		FX.sound("crackWhip", tip, 0.55, 1.15, 0.5)
		FX.shake(0.32, tip)
		if tr then
			FX.sound("creak2", tr, 0.7, 1.05)
			V.leaves(tip, 9, { look = look, power = 17, push = dir * 6 })
			V.sparkle(tip, look, 10, 0.8)
			coil = V.vine({ n = 30, r = clamp(thick * 0.12, 0.17, 0.42), tip = 0.45, look = look, leaves = 7, leaf = clamp(thick * 0.55, 0.8, 2), thorns = 6, lights = 9, thorn = clamp(thick * 0.26, 0.4, 1), flowers = 4, flower = clamp(thick * 0.42, 0.6, 1.6) })
			if look.xmas then bow = V.piece("xmBow") end -- gift-wrapped
			local below = V.ground(tr.Position, 1, 14) or tr.Position - V3(0, tall / 2, 0)
			for i = 1, 5 do
				local a = i / 5 * 2 * pi + rand()
				local out = V3(cos(a), 0, sin(a))
				local base = below + out * thick * (1.5 + rand() * 0.5)
				roots[i] = { v = V.vine({ n = 7, r = 0.2 * thick ^ 0.6, tip = 0.3, look = look, leaves = 1, leaf = 0.7 }), base = V.ground(base, 3, 9) or base, out = out, up = tall * (0.16 + rand() * 0.14), ph = rand() * 6 }
				if i % 2 == 1 then V.dirt(roots[i].base, 0.6, 2, look) end
				mound(roots[i].base, 0.5, 0.9, look)
			end
			if target.model:FindFirstChild("UpperTorso") and target.model ~= char then
				caught = V.pose(target.model, CAUGHT, function(name, c, t) -- struggling
					local s = sin(t * 13) * (0.6 + 0.4 * sin(t * 3.7))
					if name == "Waist" then return c * A(rad(s * 5), rad(sin(t * 9) * 9), rad(s * 6)) end
					if name == "Neck" then return c * A(0, rad(-sin(t * 9 + 0.6) * 12), rad(s * 5)) end
					if name:find("Shoulder") then return c * A(rad(s * 5), 0, 0) end
				end, true)
			end
		else
			FX.sound("dirt", tip, 0.8, 1.1)
			V.dirt(tip, 1.1, 6, look)
			mound(tip - (target.normal or UP) * 0.1, 0.9, 1.4, look)
			V.leaves(tip, 5, { look = look, power = 14 })
			V.sparkle(tip, look, 6, 0.7)
		end
	end
	L.go = function(phase)
		if L.phase == "gone" or L.phase == phase then return end
		if not L.hit and phase ~= "drop" then L.next = phase return end
		L.phase, L.at = phase, L.t
		if phase == "reel" then
			FX.sound("whoosh", root, 0.8, 1.35)
			if not o.still then
				pose = V.pose(char, FLY, function(name, c)
					if name == "RightShoulder" then return V.aim(char, "Right", tip) end
					if name == "Root" then -- lie along the vine
						local d = root.CFrame:VectorToObjectSpace(tip - root.Position)
						return A(-clamp(math.atan2(math.max(0, -d.Z), d.Y + 0.4), 0, 1.45) * 0.86, 0, 0)
					end
				end, true)
			end
			for i = 1, 3 do -- wind
				local off = V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 3.2
				FX.ribbon(function() return root.Position + off end, 0.45, { rgb(255, 255, 255), look.glow }, 0.3, 0.22, { glow = 1.6, fade = 0.35 })
			end
		elseif phase == "yank" then
			FX.sound("creak", root, 0.8, 1.25)
			FX.after(0.1, function() FX.sound("whip", root, 0.9, 0.8) end)
			if not o.still then pose = V.pose(char, YANK) end
			for _, r in ipairs(roots) do V.dirt(r.base, 0.7, 2, look) r.torn = L.t end
			if tr then V.leaves(tr.Position - V3(0, tall * 0.35, 0), 6, { look = look, power = 20 }) end
		elseif phase == "slack" then
			if pose then pose.stop() end
			FX.sound("rustle", root, 0.5, 1.3, 0.5)
		end
	end
	local function burst() -- let go: leaves fly, the hero lands
		if L.phase == "burst" or L.phase == "gone" then return end
		local was = L.phase
		L.phase, L.at = "burst", L.t
		if was == "reel" then
			if not o.still then V.pose(char, LAND) end
			if tr then FX.sound("thud", root, 0.6, 1.1) FX.shake(0.4, root.Position) V.leaves(tip, 14, { look = look, power = 26, size = 1 }) V.sparkle(tip, look, 12, 0.9)
			else V.leaves(tip, 6, { look = look, power = 15 }) end
		elseif was == "yank" then
			if tr then
				V.leaves(tr.Position, 12, { look = look, power = 22 })
				local g = V.ground(tr.Position, 1, 12)
				if g then V.dirt(g, 1, 4, look) wave(g, look.glow, 1, 9, 0.35, 2.2) end
				FX.sound("thud", tr, 0.8, 0.95) FX.shake(0.4, tr.Position)
			end
		end
		if pose and was ~= "reel" and was ~= "yank" then pose.stop() end
	end

	L.job = FX.run(8, function(_, t, dt)
		L.t = t
		local since = t - L.at
		local hand = V.hand(char, "Right")
		if not char.Parent or not root.Parent or (tr and not tr.Parent) or L.phase == "drop" then L.job.stop = true return end
		local over = tr and target.model:FindFirstChildOfClass("Humanoid")
		if over and over.Health <= 0 and (L.phase == "hold" or L.phase == "fly") then L.hit = L.hit or t L.go("slack") end
		local aim = goal(hand)
		local len = (aim - hand).Magnitude
		dir = len > 0.1 and (aim - hand) / len or dir
		local side = dir:Cross(UP)
		side = side.Magnitude > 0.05 and side.Unit or V3(1, 0, 0)
		local up = side:Cross(dir)

		local whipA, sag, turn, open, shown = 0, 0, 0, 0, 1
		if L.phase == "fly" then
			local k = math.min(1, t / L.flight)
			tip = hand:Lerp(aim, k)
			whipA, open, turn = 2.5 * (1 - k * 0.45), 0.95, t * 16
			if k >= 1 then onHit() if L.next then L.go(L.next) end end
		else
			tip = aim
			local h = t - L.hit
			whipA = 1.38 * math.exp(-7.5 * h)
			open = -0.12 + 0.8 * math.exp(-26 * h)
			turn = L.flight * 16
			sag = L.phase == "hold" and 0.12 * len / 20 or 0
		end
		if L.phase == "reel" then
			if len < (tr and 4.6 or 4) or since > 0.62 then burst() end
		elseif L.phase == "yank" then
			if len < 5 and since > 0.15 or since > 1.1 then burst() end
			whipA = 0.7 * math.exp(-6 * since)
		elseif L.phase == "hold" and o.quick and since > o.quick then L.go("slack")
		elseif L.phase == "hold" and since > 3.4 then L.go("slack") end
		since = t - L.at
		if L.phase == "slack" or L.phase == "burst" then
			local dur = L.phase == "slack" and 0.42 or 0.2
			shown = 1 - FX.smooth(since / dur)
			sag = (L.phase == "slack" and 2.4 or 0.5) * math.min(1, since / 0.15)
			main:tint(look.dead, math.min(0.6, since * 2))
			if since >= dur + 0.12 then L.job.stop = true return end
		end

		local waves = clamp(len / 9, 1.2, 5)
		local env = math.min(1, len / 10)
		local function path(u)
			local e = sin(pi * u) ^ 0.7 * whipA * env
			local ph = u * waves * 2 * pi - t * 46
			return hand:Lerp(tip, u) + side * (sin(ph) * e) + up * (cos(ph * 0.8) * e * 0.6 - sin(pi * u) * sag)
		end
		local pull = L.phase ~= "fly" and L.phase ~= "slack"
		local beat = (t * (L.phase == "hold" and 1.5 or 3.2)) % 1.25
		main:draw(path, shown, pull and function(k) return 1 + 0.75 * math.exp(-((k - beat) * 13) ^ 2) end or nil) -- a swelling runs along it
		local spin = clamp(len * 0.42, 3, 20)
		wrap:draw(function(u)
			local a = u * spin * 2 - t * 5
			return path(u) + (side * cos(a) + up * sin(a)) * 0.25
		end, shown)

		-- a sleeve of vine around the throwing arm
		local arm = char:FindFirstChild("RightLowerArm") or char:FindFirstChild("Right Arm")
		if arm then
			local cf, h, w = arm.CFrame, arm.Size.Y, arm.Size.X * 0.62
			sleeve:draw(function(u)
				local a = u * 13
				return cf * V3(cos(a) * w, h * (0.75 - 1.25 * u), sin(a) * w)
			end, math.min(1, t / 0.12) * shown)
		end

		-- the claw
		local s = (L.phase == "burst" or L.phase == "slack") and math.max(0.02, shown) or math.min(1, t / 0.08)
		if tr then s *= clamp(thick * 0.5, 0.8, 1.7) end
		if L.phase ~= "slack" then grip = CFrame.fromMatrix(tip, side, dir) * A(0, turn, 0) else grip = CFrame.new(path(shown)) * grip.Rotation end
		V.put(bud, grip * CFrame.new(0, -0.35 * s, 0), s * 0.62)
		for i, q in ipairs(claws) do V.put(q, grip * A(0, i / 4 * 2 * pi, 0) * CFrame.new(-0.28 * s, -0.1 * s, 0) * A(0, 0, open), s * 0.72) end

		-- the coil around the enemy and the roots at its feet
		if coil then
			local h = t - L.hit
			local grow = math.min(1, h / 0.26)
			local loose = 1
			if L.phase == "burst" or L.phase == "slack" then loose = 1 + since * 3.4 grow = shown end
			local tight = (1 + 0.5 * (1 - FX.back(math.min(1, h / 0.34)))) * loose * (1 + sin(h * 9) * 0.035)
			local a0 = facing(tr, wide, deep, hand)
			coil:draw(function(u)
				local a = a0 - u * 2.7 * 2 * pi
				return around(tr, wide, deep, a, (0.98 + 0.1 * sin(u * 5)) * tight, tall * (0.2 - 0.5 * u))
			end, grow)
			if bow then
				local head = target.model:FindFirstChild("Head")
				local top = head and head:IsA("BasePart") and head.CFrame * CFrame.new(0, head.Size.Y * 0.5, 0) or tr.CFrame * CFrame.new(0, tall * 0.5, 0)
				V.put(bow, top * A(0, sin(h * 9) * 0.12, sin(h * 13) * 0.1 * math.exp(-2 * h)), clamp(thick * 0.75, 0.9, 2.6) * FX.back(clamp((h - 0.12) / 0.25, 0, 1)) * (shown < 1 and shown or 1) + 0.01)
			end
			for _, r in ipairs(roots) do
				local g = FX.out(clamp((h - 0.05) / 0.24, 0, 1))
				if r.torn then g *= 1 - FX.smooth((t - r.torn) / 0.22) end
				if L.phase == "burst" or L.phase == "slack" then g = math.min(g, shown) end
				local feet = tr.Position - V3(0, tall * 0.42, 0)
				local tw = V3(-r.out.Z, 0, r.out.X)
				r.v:draw(function(u)
					local reach = feet + r.out * thick * 0.7 + V3(0, r.up, 0)
					return r.base:Lerp(reach, u) + UP * sin(pi * u) * thick * 0.7 + tw * sin(u * 5 + r.ph + h * 5) * 0.14 * thick * u - V3(0, 0.2 * (1 - u), 0)
				end, g)
			end
		end
	end, function()
		L.phase = "gone"
		if lines[char] == L then lines[char] = nil end
		if pose then pose.stop() end
		if caught then caught.stop() end
		main:kill() wrap:kill() sleeve:kill()
		if coil then coil:kill() end
		if bow then V.drop(bow) end
		for _, r in ipairs(roots) do r.v:kill() end
		V.drop(bud)
		for _, q in ipairs(claws) do V.drop(q) end
	end)
	return L
end
function M.flight(from, to) return clamp((to - from).Magnitude / 620, 0.07, 0.17) end -- how long the vine is in the air
function M.release(char, decision) -- "LEFT" pulls the hero in, "RIGHT" the enemy; anything else lets go
	local L = lines[char]
	if not L or not L.go then return end
	if decision == "drop" then L.phase = "drop" lines[char] = nil return end
	L.go(decision == "LEFT" and "reel" or decision == "RIGHT" and "yank" or "slack")
end

------------------------------------------------------------ 2. VINE CAGE (numbers as in VineCageHandler)
local BARS, RADIUS, STEP, RISE, LIFE = 18, 11, 0.07, 0.5, 8
local cages = {}
function M.cagePose(char)
	V.pose(char, RAISE, function(name, c, t)
		if t > 0.45 and t < 1.72 and (name:find("Shoulder") or name == "Waist") then return c * A(rad(sin(t * 44) * 1.6), rad(sin(t * 37) * 1.3), 0) end
	end)
end
-- o = { center, start (server time), from = where the caster stands, id, shadow, quick = all bars at once }
function M.cage(o)
	local center, look = o.center, lookOf(o)
	if far(center, 420) then return end
	local step, rise = o.quick and 0.02 or STEP, o.quick and 0.35 or RISE
	local formed = o.quick and 0.75 or BARS * STEP + RISE
	local ending = o.quick and LIFE or formed + (o.life or LIFE)
	local late = clamp(V.now() - o.start, 0, 1.5)
	local bars, braids = {}, {}
	local shown = not far(center, 190)
	for i = 1, BARS do
		local a = i / BARS * 2 * pi
		local out = V3(cos(a), 0, sin(a))
		local p = center + out * RADIUS
		local g = V.ground(p) or p
		bars[i] = { a = a, out = out, along = V3(-out.Z, 0, out.X), y = g.Y - center.Y, at = (i - 1) * step, ph = rand() * 6, kick = 0, vel = 0, flash = 0, twist = i % 2 == 0 and 1 or -1, reach = 0.9 + rand() * 0.16,
			v = V.vine({ lazy = true, n = 14, r = 0.64 + rand() * 0.18, tip = 0.26, look = look, leaves = shown and 4 or 0, leaf = 1.9, thorns = shown and 4 or 0, thorn = 1.15, flowers = shown and i % 3 == 0 and 2 or 0, flower = 1.2, cane = 0.62 }) }
		if i % 2 == 0 and shown then bars[i].w = V.vine({ lazy = true, n = 13, r = 0.2, tip = 0.5, look = look, leaves = 2, leaf = 1.1, lights = 7, thorn = 0.62 }) bars[i].w:tint(look.tip, 0.5) end
	end
	for i = 1, 2 do braids[i] = V.vine({ lazy = true, n = 72, r = 0.34 - i * 0.03, tip = 0.8, look = look, leaves = shown and 11 or 0, leaf = 1.5, flowers = shown and (look.xmas and 14 or 5) or 0, flower = look.xmas and 1.35 or 1, leafFrom = 0.04, lights = shown and 16 or 0, thorn = 0.7 }) end
	local order = {}
	for i, b in ipairs(bars) do
		if i == 6 or i == 7 then order[#order + 1] = braids[i - 5] end
		order[#order + 1] = b.v
		if b.w then order[#order + 1] = b.w end
	end
	local ready = readier(order)
	local snow = look.xmas and { V.snowfall(center, RADIUS - 1, 15, ending - late, 30), FX.disc("snowdisc", CFrame.new(center + V3(0, 0.14, 0)), 1, nil, { glow = 1.5, fade = 1 }) }
	local crown = V.bloom(look)
	local top = center + V3(0, 17.3, 0)
	local C = { center = center, bars = bars }
	cages[o.id or C] = C

	-- roots race from the caster's hands to the ring
	local runners = {}
	if o.from then
		local d = flatDir(center - o.from)
		local side = V3(-d.Z, 0, d.X)
		for i = -1, 1 do
			local a = V.ground(o.from + d * 1.6 + side * i * 0.8) or o.from
			local e = center - d * (RADIUS - 0.4 - math.abs(i) * 1.4) + side * i * 5.4
			runners[#runners + 1] = { v = V.vine({ n = 12, r = 0.42, tip = 0.45, look = look, leaves = 4, leaf = 1, thorns = 3, thorn = 0.7 }), a = a, b = V.ground(e) or e, side = side, ph = i * 2 }
		end
		if late < 0.3 then V.dirt(o.from + d * 1.6 - V3(0, 2.4, 0), 1, 4, look) end
	end
	FX.sound("creak", center, 1, 0.75)
	FX.sound("rustle", center, 0.9, 0.9, formed)

	local function bar(b) -- up, then over to the middle
		return function(u, k)
			local r, y
			if u < 0.52 then local q = u / 0.52 r, y = RADIUS + 0.55 * sin(q * pi), 11.8 * q
			else local q = (u - 0.52) / 0.48 * pi / 2 r, y = 1.2 + (RADIUS - 1.2) * cos(q), 11.8 + 5.4 * b.reach * sin(q) end
			local t = os.clock()
			local bend = sin(math.min(1, u * 1.3) * pi)
			local tw = b.twist * (sin(u * 7 + b.ph) * 0.92 + sin(t * 1.3 + b.ph) * 0.1) * math.min(1, u * 5)
			return center + b.out * (r + b.kick * bend) + b.along * tw + V3(0, b.y * (1 - u) + y - 0.5 * (1 - u), 0)
		end
	end
	local lastHit, opened, ended, frame = {}, false, false, 0
	FX.run(ending + 1.4 - late, function(_, t0, dt)
		local t = t0 + late
		ready(1)
		if far(center, 420) and t > formed and t < ending then return end
		local wither = t > ending and (t - ending) or 0
		frame += 1
		local calm = t > formed + 0.8 and wither == 0 -- once it stands, it only sways: a third of it moves each frame
		local kicked = false
		for i, b in ipairs(bars) do
			local g = clamp((t - b.at) / (rise + 0.16), 0, 1)
			if g > 0 and not b.up then
				b.up = true
				local p = center + b.out * RADIUS + V3(0, b.y, 0)
				if shown then
					V.dirt(p, 1.15, i % 2 == 0 and 3 or 2, look)
					if i % 3 == 1 then FX.sound("dirt", p, 0.55, 0.85 + rand() * 0.4) end
					FX.shake(0.16, p)
				end
				mound(p, 1.5, ending + 0.8 - t, look)
			end
			b.vel += (-b.kick * 320 - b.vel * 9) * dt
			b.kick += b.vel * dt
			local grow = 1 - (1 - g) ^ 2.4
			if wither > 0 then grow = 1 - FX.inn(clamp((wither - 0.22 - (i % 3) * 0.05) / 0.6, 0, 1)) end
			local close = t > formed - 0.25 and 0.22 * math.exp(-5 * math.max(0, t - formed + 0.25)) * sin((t - formed) * 26) or 0 -- a shiver as it closes
			b.kick += close * dt * 8
			local path = bar(b)
			local still = calm and math.abs(b.kick) < 0.02 and (frame + i) % 3 ~= 0
			kicked = kicked or math.abs(b.kick) >= 0.02
			if not still then b.v:draw(path, grow) end
			if b.w and not still then
				b.w:draw(function(u, k)
					local a = u * 15 + b.ph
					return path(u, k) + (b.out * cos(a) + b.along * sin(a)) * (0.95 - 0.45 * u)
				end, math.max(0, grow - 0.06))
			end
			if wither > 0 then
				local k = math.min(1, wither / 0.35)
				b.v:tint(look.dead, k)
				if b.w then b.w:tint(look.dead, k) end
			elseif b.flash > 0 then
				b.flash = math.max(0, b.flash - dt * 3.4)
				b.v:tint(rgb(255, 246, 214), FX.smooth(b.flash) * 0.75)
			end
		end
		for i, v in ipairs(braids) do -- weaves in and out between the bars, just behind the newest one
			local g = clamp((t - 0.3 - i * 0.1) / (formed - 0.35), 0, 1)
			if wither > 0 then g = 1 - FX.smooth(wither / 0.45) v:tint(look.dead, math.min(1, wither / 0.3)) end
			if not calm or kicked or (frame + i) % 3 == 0 then v:draw(function(u)
				local a = u * 2 * pi * 1.03 + (i - 1) * 0.35
				local n = a / (2 * pi) * BARS
				local b = bars[(math.floor(n + 0.5) - 1) % BARS + 1]
				return center + V3(cos(a), 0, sin(a)) * (RADIUS + 0.5 + cos(n * pi + i * pi) * 0.95 + b.kick * 0.8) + V3(0, (i == 1 and 4.3 or 9.4) + sin(a * 3 + i) * 0.8, 0)
			end, g) end
		end
		for i, r in ipairs(runners) do
			local g = FX.out(clamp((t + 0.05) / 0.3, 0, 1))
			if wither > 0 then g = 1 - FX.smooth(wither / 0.4) r.v:tint(look.dead, math.min(1, wither / 0.3)) end
			if not calm then r.v:draw(function(u) return r.a:Lerp(r.b, u) + r.side * sin(u * 8 + r.ph) * 0.55 * sin(pi * u) + V3(0, 0.12 + math.abs(sin(u * 9 + r.ph)) * 0.34 - 0.4 * u ^ 8, 0) end, g) end
		end
		if snow then snow[2].set(RADIUS * 2.5 * FX.out(clamp(t / formed, 0, 1)), 1 - 0.75 * clamp(t / formed, 0, 1) * (1 - math.min(1, wither / 0.8))) end
		-- the crown blossom: closes the cage, opens, and falls apart at the end
		if not ended then
			local k = clamp((t - formed + 0.28) / 0.55, 0, 1)
			local size = 6.6 * FX.back(clamp((t - formed + 0.42) / 0.4, 0, 1))
			crown:draw(CFrame.new(top + V3(0, -0.4 + sin(t * 1.6) * 0.12, 0)) * A(0, t * 0.22, 0), math.max(size, 0.02), k * k * (3 - 2 * k) * (0.94 + 0.06 * sin(t * 2.2)))
			if k > 0.35 and not opened then
				opened = true
				if t < formed + 1 then
					FX.sound("creak2", center, 1, 0.8)
					FX.sound("sub", center, 0.5, 1.5)
					FX.shake(0.42, center)
					wave(center + V3(0, 0.1, 0), look.glow, RADIUS * 1.7, RADIUS * 2.9, 0.5, 2.4)
					V.sparkle(top, look, 26, 1.3)
					V.leaves(top, 14, { look = look, power = 24, size = 1.5, up = 0.1 })
					FX.light(top, look.petal, 34, 2.2, 0.7)
				end
			end
			if wither > 0 then
				ended = true
				crown:fall(9)
				FX.sound("creak", center, 0.8, 0.7)
				FX.sound("rustle", center, 0.9, 1, 1)
				for i = 1, BARS, 3 do V.leaves(center + bars[i].out * RADIUS * 0.8 + V3(0, 9 + rand() * 5, 0), 3, { look = look, power = 7, size = 1.3, life = 1.5 }) end
			end
		end
		-- somebody tries to get out: the server hurts them there, the vines push back here
		if t > 0.4 and wither == 0 then
			for _, m in ipairs(M.victims(center, RADIUS + 3, "VineCaged")) do
				local d = (m.root.Position - center) * FLAT
				if (d.Magnitude > RADIUS - 2.15 or m.root.Position.Y > center.Y + 12.8) and t - (lastHit[m.model] or -9) > 0.55 then
					lastHit[m.model] = t
					M.strike(C, m.root.Position, look)
				end
			end
		end
	end, function()
		cages[o.id or C] = nil
		for _, b in ipairs(bars) do b.v:kill() if b.w then b.w:kill() end end
		for _, v in ipairs(braids) do v:kill() end
		for _, r in ipairs(runners) do r.v:kill() end
		crown:kill()
		if snow then snow[1]:Destroy() snow[2].kill() end
	end)
end
function M.strike(C, pos, look)
	local d = flatDir(pos - C.center)
	for _, b in ipairs(C.bars) do
		local near = b.out:Dot(d)
		if near > 0.86 then
			b.vel += 24 * (near - 0.8) / 0.2
			b.flash = math.max(b.flash, (near - 0.8) / 0.2)
		end
	end
	local at = C.center + d * (RADIUS - 0.8) + V3(0, pos.Y - C.center.Y, 0)
	V.leaves(at, 7, { look = look, power = 16, push = -d * 8 })
	FX.burst(at, 7, { tex = "streak", color = { rgb(255, 255, 255), look.glow }, size = { 1.3, 0 }, squash = { { 0, 2 }, { 1, 3 } }, life = { 0.18, 0.36 }, speed = { 10, 30 }, drag = 3, orient = "VelocityParallel", straight = true, glow = 3 })
	FX.sound("whip", at, 0.7, 1.1)
	FX.sound("creak2", at, 0.6, 1.3)
	FX.shake(0.3, at)
end
local found, bodies, lookedAt = {}, {}, -1 -- bodies: everybody there is, looked up a few times a second
function M.victims(center, radius, attribute) -- whoever is inside and marked by the server
	if os.clock() - lookedAt > 0.12 then
		lookedAt = os.clock()
		table.clear(bodies)
		local function look(where)
			for _, m in ipairs(where:GetChildren()) do
				local r = m:IsA("Model") and m:FindFirstChild("HumanoidRootPart")
				if r then bodies[#bodies + 1] = { model = m, root = r } end
			end
		end
		look(workspace)
		local mobs = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("ActiveMobs")
		if mobs then look(mobs) end
	end
	table.clear(found)
	for _, m in ipairs(bodies) do
		if m.model.Parent and m.model:GetAttribute(attribute) and ((m.root.Position - center) * FLAT).Magnitude < radius then found[#found + 1] = m end
	end
	return found
end

------------------------------------------------------------ 3. WILD THICKET (numbers as in ThicketHandler)
local REACH, HOLD, DOWN = 16, 7, 0.235 -- DOWN: when the fists land
function M.thicketPose(char) V.pose(char, SLAM) M.leapt = os.clock() end
-- o = { center (on the ground), start (server time), shadow, wait = time until the fists land }
function M.thicket(o)
	local HOLD = o.hold or HOLD
	local center, look = o.center, lookOf(o)
	if far(center, 420) then return end
	local late = clamp(V.now() - o.start, 0, 1)
	local down = math.max(o.wait or DOWN, late)
	local near = not far(center, 170)
	local rng = Random.new(math.floor(center.X * 7 + center.Z * 13) % 99999)
	local function r01() return rng:NextNumber() end
	local list = {}
	local function spot(a, r)
		local p = center + V3(cos(a) * r, 0, sin(a) * r)
		return V.ground(p, 8, 24) or p
	end
	local function erupt(r) return down + 0.03 + r / REACH * 0.36 end
	local frame = 0
	-- roots that tear outwards through the ground
	for i = 1, 9 do
		local a = i / 9 * 2 * pi + r01() * 0.4
		local len = REACH - 1.5 + r01() * 1.5
		local mid, e = spot(a + 0.12, len * 0.5), spot(a, len)
		list[#list + 1] = { kind = 1, at = down, time = 0.4, r = len, ph = r01() * 6, a = center, m = mid, b = e, side = V3(-sin(a), 0, cos(a)), v = V.vine({ lazy = true, n = 12, r = 0.5, tip = 0.4, look = look, leaves = near and 3 or 0, leaf = 1.2, thorns = near and 4 or 0, lights = near and 9 or 0, thorn = 0.9 }) }
	end
	-- big curling tentacles
	for i = 1, 9 do
		local r = 8.6 + (i % 3) * 2.3 + r01() * 1.2
		local a = i * 2.399 + r01() * 0.5
		list[#list + 1] = { kind = 2, at = erupt(r), time = 0.5, r = r, ph = r01() * 6, p = spot(a, r), h = 4.2 + r01() * 2.6, out = V3(cos(a), 0, sin(a)), side = V3(-sin(a), 0, cos(a)) * (r01() < 0.5 and 1 or -1), lean = Vector3.zero, v = V.vine({ lazy = true, n = 20, r = 0.56 + r01() * 0.14, tip = 0.14, look = look, leaves = near and 5 or 0, leaf = 1.6, bitsTo = 0.52, thorns = near and 4 or 0, thorn = 0.95, flowers = near and 1 or 0, flower = 1.3, cane = 0.8 }) }
	end
	-- thorny shoots between them
	for i = 1, 17 do
		local r = math.sqrt(r01()) * (REACH - 3.4) + 2.8
		local a = i * 2.399 + 1.1 + r01() * 0.4
		list[#list + 1] = { kind = 3, at = erupt(r) + 0.04 + r01() * 0.08, time = 0.32, r = r, ph = r01() * 6, p = spot(a, r), h = (2 + r01() * 2) * (look.xmas and 1.35 or 1), out = V3(cos(a), 0, sin(a)), side = V3(-sin(a), 0, cos(a)) * (r01() < 0.5 and 1 or -1), lean = Vector3.zero, v = V.vine({ lazy = true, n = 9, r = (0.27 + r01() * 0.1) * (look.xmas and 3.6 or 1), tree = 0.7, lights = near and 7 or 0, tip = 0.2, bitsTo = 0.55, look = look, leaves = near and 2 or 0, leaf = 1.1, leafFrom = 0.05, thorns = near and 2 or 0, thorn = 0.6, flowers = near and i % 4 == 0 and 1 or 0, flower = 1.1 }) }
	end
	local order = table.clone(list)
	table.sort(order, function(a, b) return a.at < b.at end)
	for i, w in ipairs(order) do order[i] = w.v end
	local ready = readier(order)
	local rim, rim2, frost
	local struck, held = false, {}
	local total = HOLD + 0.8
	FX.run(total - late, function(_, t0, dt)
		local t = t0 + late
		local clock = os.clock()
		frame += 1
		ready(2)
		if t >= down and not struck then
			struck = true
			FX.sound("boom2", center, 0.55, 1.3)
			FX.sound("dirt", center, 1, 0.8)
			FX.sound("rustle", center, 1, 0.8, 1.2)
			FX.sound("creak", center, 0.9, 0.85)
			FX.shake(0.62, center)
			V.dirt(center, 2.1, 10, look)
			if look.xmas then
				frost = FX.disc("snowdisc", CFrame.new(center + V3(0, 0.18, 0)) * A(0, rand() * 6, 0), 4, nil, { glow = 1.5, fade = 1 })
				V.snowfall(center, REACH - 2, 13, HOLD - 0.6, 28)
			end
			V.leaves(center + V3(0, 1, 0), near and 18 or 6, { look = look, power = 34, size = 1.25, up = 0.35 })
			wave(center, look.glow, 3, REACH * 2.35, 0.5, 3)
			wave(center, rgb(255, 255, 255), 2, REACH * 1.5, 0.32, 2.4)
			FX.light(center + V3(0, 3, 0), look.glow, 30, 2.4, 0.5)
			local c = FX.mesh("crack", CFrame.new(center + V3(0, 0.12, 0)) * A(0, rand() * 6, 0), V3(1.25, 1, 1.25), look.xmas and rgb(150, 190, 232) or rgb(58, 38, 26))
			FX.run(HOLD - 0.4, function(k) c.Transparency = clamp((k - 0.85) / 0.15, 0, 1) end, function() c:Destroy() end)
			rim = FX.disc("ring", CFrame.new(center + V3(0, 0.2, 0)), 4, look.glow, { glow = 1.6 })
			rim2 = FX.disc("glow", CFrame.new(center + V3(0, 0.16, 0)), 4, look.mid, { glow = 1.2, fade = 1 })
		end
		local wither = math.max(0, t - HOLD)
		if rim then
			local g = FX.out(clamp((t - down) / 0.45, 0, 1))
			local fade = wither > 0 and math.min(1, wither / 0.4) or 0
			rim.set(REACH * 2.12 * g, 1 - (0.42 + 0.1 * sin(t * 3)) * (1 - fade), t * 9)
			rim2.set(REACH * 2.5 * g, 1 - 0.34 * (1 - fade))
			if frost then frost.set(REACH * 2.5 * g, 1 - 0.85 * (1 - fade)) end
		end
		local caught = t > down and wither == 0 and M.victims(center, REACH + 0.5, "VineThicketSlowed") or nil
		for i, w in ipairs(list) do
			local g = clamp((t - w.at) / w.time, 0, 1)
			if g > 0 or w.up then
				if not w.up then
					w.up = true
					if w.kind ~= 1 then
						if near and (w.kind == 2 or i % 2 == 0) then V.dirt(w.p, w.kind == 2 and 1.3 or 0.7, w.kind == 2 and 4 or 2, look) end
						mound(w.p, w.kind == 2 and 1.4 or 0.75, HOLD + 0.6 - t, look)
						if w.kind == 2 and i % 3 == 0 then FX.sound("dirt", w.p, 0.5, 1 + rand() * 0.4) end
					end
				end
				local grow = w.kind == 1 and FX.out(g) or 1 - (1 - g) ^ 2.6
				if wither > 0 then
					grow = 1 - FX.inn(clamp((wither - (i % 4) * 0.05) / 0.55, 0, 1))
					w.v:tint(look.dead, math.min(1, wither / 0.3))
				end
				if w.kind ~= 1 and wither == 0 and t > w.at + 1.3 and (frame + i) % 2 == 0 then continue end -- every other frame is enough to sway
				if w.kind == 1 then
					if g < 1 or wither > 0 or not w.laid then -- lies still once it is there
						w.laid = g >= 1
						w.v:draw(function(u)
							local p = w.a:Lerp(w.m, u):Lerp(w.m:Lerp(w.b, u), u)
							return p + w.side * sin(u * 9 + w.ph) * 0.9 * sin(pi * math.min(1, u * 1.1)) + V3(0, 0.1 + math.abs(sin(u * 10 + w.ph)) * 0.75 * (1 - u * 0.5) - 0.5 * u ^ 9, 0)
						end, grow)
					end
				else
					-- they lean towards whoever is stuck nearby
					local want = Vector3.zero
					if caught then
						local best = w.kind == 2 and 8.5 or 5
						for _, m in ipairs(caught) do
							local d = (m.root.Position - w.p) * FLAT
							if d.Magnitude < best then best = d.Magnitude want = d * 0.62 end
						end
					end
					w.lean += (want - w.lean) * math.min(1, dt * (t > w.at + 1.3 and 8 or 4))
					local over = 1 + 0.5 * math.exp(-7 * (t - w.at)) * sin((t - w.at) * 17) -- springs up and settles
					local sway = sin(clock * 1.9 + w.ph)
					local big = w.kind == 2
					local h, curl = w.h, w.h * (big and 0.27 or 0.22)
					local lead = w.lean.Magnitude > 0.5 and (w.out + w.lean).Unit or w.out
					w.v:draw(function(u)
						if look.xmas then -- a candy cane, or a little fir tree
							local stem = big and math.min(1, u / 0.6) or u
							local p = w.p + V3(0, h * stem - 0.5 * (1 - math.min(1, u * 6)), 0) + w.out * stem * stem * h * (big and 0.1 or 0.04) * over + (w.lean * 0.8 + w.side * sway * 0.35) * stem * stem
							if big and u > 0.6 then local a = (u - 0.6) / 0.4 * 3.5 p += lead * ((1 - cos(a)) * curl * 1.05) + V3(0, sin(a) * curl * 1.05, 0) end
							return p
						end
						-- a stem that rises, bends, and rolls its end up
						local stem = math.min(1, u / 0.48)
						local p = w.p + V3(0, h * sin(stem * 1.38) - 0.5 * (1 - math.min(1, u * 6)), 0)
						local bend = stem * stem
						p += w.out * bend * h * 0.2 * over + w.side * (sin(stem * 4 + w.ph) * (big and 0.95 or 0.4) * stem + sway * 0.45 * bend) + w.lean * bend
						if u > 0.48 then
							local q = (u - 0.48) / 0.52
							local a = q * (big and 7.4 or 5)
							local rr = curl * (1 - q) ^ 0.75 + 0.02
							p += lead * (sin(a) * rr) + V3(0, cos(a) * rr - curl, 0) + w.side * q * 0.45
						end
						return p
					end, grow)
				end
			end
		end
		-- little vines wind around the legs of everybody who is slowed
		if caught then
			for _, m in ipairs(caught) do
				if not held[m.model] and #held < 7 then
					local thick, tall, wide, deep = sizeOf(m.model, m.root)
					local q = { wide = wide * 0.78, deep = deep, root = m.root, model = m.model, at = t, thick = thick, tall = tall, v = {} }
					for i = 1, 2 do q.v[i] = V.vine({ n = 15, r = clamp(thick * 0.1, 0.14, 0.34), tip = 0.35, look = look, leaves = 3, leaf = clamp(thick * 0.5, 0.7, 1.6), flowers = i == 1 and 1 or 0, flower = 0.7, lights = 5, thorn = 0.5 }) end
					held[m.model] = q
					held[#held + 1] = q
					V.dirt(V.ground(m.root.Position, 1, 14) or m.root.Position, 0.7, 3, look)
					FX.sound("creak2", m.root, 0.45, 1.2)
				end
			end
		end
		for i = #held, 1, -1 do
			local q = held[i]
			local still = q.root.Parent and wither == 0 and q.model:GetAttribute("VineThicketSlowed")
			if not still and not q.off then q.off = t if q.root.Parent then V.leaves(q.root.Position - V3(0, q.tall * 0.3, 0), 5, { look = look, power = 13 }) end end
			local g = FX.out(clamp((t - q.at) / 0.35, 0, 1)) * (q.off and 1 - clamp((t - q.off) / 0.22, 0, 1) or 1)
			if q.off and t - q.off > 0.22 or not q.root.Parent then
				for _, v in ipairs(q.v) do v:kill() end
				held[q.model] = nil
				table.remove(held, i)
			else
				local loose = q.off and 1 + (t - q.off) * 4 or 1
				for n, v in ipairs(q.v) do
					v:draw(function(u)
						local a = n * pi + u * 9 * (n == 1 and 1 or -1) + sin(t * 2 + n) * 0.15
						return around(q.root, q.wide, q.deep, a, (1.3 - 0.4 * u + 0.05 * sin(t * 7 + n)) * loose, -q.tall * 0.5 + q.tall * 0.42 * u)
					end, g)
				end
			end
		end
	end, function()
		for _, w in ipairs(list) do w.v:kill() end
		for _, q in ipairs(held) do for _, v in ipairs(q.v) do v:kill() end end
		if rim then rim.kill() rim2.kill() end
		if frost then frost.kill() end
	end)
end
M.bits = { mound = mound, wave = wave, sizeOf = sizeOf, far = far } -- also used by CocoMoves
return M
