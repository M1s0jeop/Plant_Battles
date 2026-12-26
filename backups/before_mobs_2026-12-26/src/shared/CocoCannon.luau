-- CocoCannon: what Coconut Shield and Coconut Cannon look like, and the view while you aim the cannon.
-- The rules live in CoconutShieldHandler and CannonHandler, the numbers and the flight paths both sides need in CocoRules.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local FX = require(RS:WaitForChild("BossFX"))
local UI = require(RS:WaitForChild("PlantUIKit"))
local V = require(RS:WaitForChild("VineFX"))
local bits = require(RS:WaitForChild("VineMoves")).bits
local trap = require(RS:WaitForChild("TrapMoves")).bits
local mouse = require(RS:WaitForChild("BananaMoves"))
local Coco = require(RS:WaitForChild("CocoMoves"))
local Targets = require(RS:WaitForChild("CombatTargets"))
local Rules = require(RS:WaitForChild("CocoRules"))
local V3, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, pi, rad, rand, exp = math.sin, math.cos, math.pi, math.rad, math.random, math.exp
local min, max, clamp = math.min, math.max, math.clamp
local UP, FLAT = V3(0, 1, 0), V3(1, 0, 1)
local WHITE = rgb(255, 255, 255)
local Palm, Dark = Coco.bits.Palm, Coco.bits.Dark
local lp = Players.LocalPlayer
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local function wideOf(who) return Up.sp(who, "coconut_cannon") end -- the blast can be upgraded
local M = {}
local WORDS = { bright = rgb(255, 238, 170), ink = rgb(84, 46, 20) }

local function rootOf(char) return char and char:FindFirstChild("HumanoidRootPart") end
local function flat(d, other)
	d *= FLAT
	return d.Magnitude > 0.05 and d.Unit or other or V3(0, 0, -1)
end
local function lookOf(char) return Coco.bits.lookOf(char, char and char:GetAttribute("IsShadowClone")) end
local function ball(look, n) -- what the cannon shoots: a coconut in two halves, or a present
	if look.xmas then return { V.piece("xmGift" .. ((n or rand(3)) - 1) % 3 + 1) } end
	return { V.piece("ccShell", look.shell), V.piece("ccShell", look.shell) }
end
local function putBall(q, cf, s)
	if not q[2] then V.put(q[1], cf, s * 1.05) return end
	for h = 1, 2 do V.put(q[h], cf * A(h == 1 and -pi / 2 or pi / 2, 0, 0), s) end
end
local function killBall(q) for _, h in ipairs(q) do V.drop(h) end end
local function milk(look) return look == Dark and look.milk or WHITE end
local RING = 2.29 -- the ring picture has a rim: this times the radius is its real size
local function crown(pos, color, size, high, dur) -- a splash that stands up and falls back
	local q = V.piece("pmSplash", color)
	local cf = C(pos) * A(0, rand() * 6, 0)
	FX.run(dur, function(k)
		local up = k < 0.3 and FX.out(k / 0.3) or 1 - FX.inn((k - 0.3) / 0.7)
		local wide = size * (0.35 + 0.75 * FX.out(k))
		V.put(q, cf, V3(wide, high * up + 0.02, wide))
	end, function() V.drop(q) end)
end
local function puddle(pos, normal, color, size, life)
	local n = normal and normal.Y > 0.4 and normal or UP
	local q = V.piece("pmSplat", color)
	local cf = CFrame.fromMatrix(pos + n * 0.05, n:Cross(V3(0.31, 0.1, 0.94)).Unit, n) * A(0, rand() * 6, 0)
	FX.run(life, function(_, t)
		local s = (0.2 + 0.8 * FX.out(min(1, t / 0.2))) * (0.5 + 0.5 * (1 - FX.smooth((t - life + 0.6) / 0.6)))
		V.put(q, cf, V3(size * s, size * 0.35 * (1 - FX.smooth((t - life + 0.6) / 0.6)) + 0.01, size * s))
	end, function() V.drop(q) end)
end

------------------------------------------------------------ Coconut Shield: a big coconut on legs
local shields = {} -- [character]
local SNAP = 0.17 -- the two halves are shut
function M.shield(char, secs, look)
	local root, hum = rootOf(char), char:FindFirstChildOfClass("Humanoid")
	if not root or shields[char] then return end -- the shadow clone has no humanoid
	look = look or lookOf(char)
	local S = { root = root, look = look, halves = {}, tuft = {}, t = 0, own = char == lp.Character }
	shields[char] = S
	local _, tall = bits.sizeOf(char, root)
	S.size = clamp(tall, 4.6, 7) * 0.96
	local xmas = look.xmas -- a snowman with a hat and a scarf
	for i = 1, 2 do S.halves[i] = xmas and V.piece(i == 1 and "xmBall" or "xmFace") or V.piece("ccShell", look.shell) end
	if xmas then S.hat, S.scarf = V.piece("xmHat"), V.vine({ n = 16, r = 0.36, tip = 0.95, look = look, bare = true, lights = 12, thorn = 0.75 }) end
	for i = 1, xmas and 0 or 5 do S.tuft[i] = V.piece("ccFrond", i % 2 == 0 and look.leaf or look.leaf2, look) end
	FX.sound("whoosh", root, 0.45, 1.1)
	local lean, shut = Vector3.zero, false
	S.job = FX.run(secs + 1.5, function(_, t, dt)
		S.t = t
		if not char.Parent or not root.Parent or (hum and hum.Health <= 0) then S.job.stop = true return end
		local v = root.AssemblyLinearVelocity * FLAT
		lean = lean:Lerp(v.Magnitude > 60 and v.Unit * 60 or v, 1 - exp(-9 * dt))
		local walk = min(1, lean.Magnitude / 14)
		local rel = root.CFrame:VectorToObjectSpace(lean)
		local since = t - SNAP
		local squash = since > 0 and 0.2 * exp(-9 * since) * cos(since * 34) or 0
		local late = clamp((t - secs + 1.3) / 1.3, 0, 1)
		local shaky = late > 0 and sin(t * 46) * 0.05 * late or 0
		local mid = root.CFrame * C(0, 0.75 + sin(t * 12) * 0.1 * walk, 0) * A(rel.Z * 0.007, 0, -rel.X * 0.007 + sin(t * 6) * 0.05 * walk + shaky)
		local far = (1 - FX.smooth(t / SNAP)) * 6
		local own = S.own and (mouse.firstPerson() and 1 or 0) or 0 -- from the inside you see nothing of it
		for i, q in ipairs(S.halves) do -- back and front (with the face)
			local s = i == 1 and -1 or 1
			V.put(q, mid * C(0, far * 0.25, -far * s) * A(s * (pi / 2 + far * 0.16), 0, 0), V3(S.size * (1 + squash * 0.6), S.size * (1 - squash) * 1.02, S.size * (1 + squash * 0.6)))
			q.p.LocalTransparencyModifier = own
		end
		local grow = FX.back(clamp((t - SNAP) / 0.25, 0, 1))
		for i, q in ipairs(S.tuft) do
			V.put(q, mid * C(0, S.size * 0.47, 0) * A(0, i / 5 * 2 * pi, 0) * A(rad(38 + i % 2 * 16) + sin(t * 8 + i) * 0.08 + walk * 0.1, 0, 0), S.size * 0.42 * grow + 0.01)
			q.p.LocalTransparencyModifier = own
		end
		if xmas then
			V.put(S.hat, mid * C(0, S.size * 0.41, 0) * A(sin(t * 8) * 0.04 - 0.1, pi, sin(t * 7) * 0.05 * (1 + walk)), S.size * 0.66 * grow + 0.01)
			S.hat.p.LocalTransparencyModifier = own
			S.scarf:draw(function(u)
				local a = u * 2 * pi
				return mid * V3(sin(a) * S.size * 0.44, S.size * (-0.29 + 0.012 * sin(a * 3 + t * 5)), cos(a) * S.size * 0.44)
			end, own == 1 and 0.001 or clamp((t - SNAP) / 0.3, 0.001, 1))
		end
		if not shut and t >= SNAP then
			shut = true
			FX.sound("knock", root, 1, 0.62)
			FX.sound("thud", root, 0.7, 0.95)
			if own == 0 then
				local ring = mid.Position
				V.fling({ "ccDrop", look }, milk(look), ring, 8, { size = 0.5, power = 21, life = 0.5, from = S.size * 0.5 })
				V.leaves(ring + UP * S.size * 0.5, 4, { look = look, power = 11, size = 0.7 })
			end
			local g = V.ground(root.Position, 2, 10)
			if g then bits.wave(g, look.glow, 3, 13, 0.35, 2) end
			if S.own then FX.shake(0.22) FX.edge("veil", look.glow, 0.5, 0.2) end
		end
	end, function()
		if shields[char] == S then shields[char] = nil end
		for _, q in ipairs(S.halves) do V.drop(q) end
		for _, q in ipairs(S.tuft) do V.drop(q) end
		if S.hat then V.drop(S.hat) S.scarf:kill() end
	end)
end
-- hit: it took the blow and bursts. Otherwise the time is up and the halves drop off
function M.shieldEnd(char, hit)
	local S = shields[char]
	if not S then return end
	shields[char] = nil
	S.job.stop = true
	local root, look, size = S.root, S.look, S.size
	if not root.Parent then return end
	local inside = S.own and mouse.firstPerson()
	local mid = root.CFrame * C(0, 0.75, 0)
	local at = mid.Position
	if look.xmas and not inside then V.fling("xmHat", nil, at + UP * size * 0.5, 1, { size = size * 0.6, power = hit and 34 or 14, life = 1.1, up = 1 }) end
	for i = 1, inside and 0 or 2 do -- the two halves tumble away
		local s = i == 1 and -1 or 1
		local q = look.xmas and V.piece(i == 1 and "xmBall" or "xmFace") or V.piece("ccShell", look.shell)
		local cf = mid * A(s * pi / 2, 0, 0)
		local v = mid:VectorToWorldSpace(V3((rand() - 0.5) * 12, hit and 24 or 6, -s * (hit and 34 or 11)))
		local pos, turn = at, cf.Rotation
		local axis, g = mid.RightVector, V.ground(at, 0, 30)
		local floor = (g and g.Y or at.Y - 20) + size * 0.2
		local dur = hit and 0.95 or 0.8
		FX.run(dur, function(k, _, dt)
			v += V3(0, -85 * dt, 0)
			pos += v * dt
			if pos.Y < floor and v.Y < 0 then pos, v = V3(pos.X, floor, pos.Z), V3(v.X * 0.5, -v.Y * 0.35, v.Z * 0.5) end
			turn = CFrame.fromAxisAngle(axis, s * (hit and 11 or 4) * dt * (1 - k)) * turn
			V.put(q, C(pos) * turn, size * (1 - FX.smooth((k - 0.6) / 0.4)) + 0.01)
		end, function() V.drop(q) end)
	end
	if not hit then
		FX.sound("rustle", root, 0.6, 0.9, 0.4)
		FX.sound("knock", root, 0.4, 0.8)
		return
	end
	FX.sound("nutcrack", root, 1, 0.75, 0.9)
	FX.sound("thud", root, 1, 0.8)
	FX.sound("splat", root, 0.6, 0.8)
	trap.shout("BLOCKED!", at, size * 0.75, WORDS, 210)
	if S.own then FX.shake(0.6) FX.edge("veil", look.milk, 0.5, 0.35) else FX.shake(0.3, at) end
	local n = inside and 0.4 or 1
	if not inside then
		FX.flare(at, look.glow, 12, 0.24)
	end
	V.fling({ "ccChip", look }, look.shell, at, math.floor(14 * n), { size = 0.95, power = 36, life = 0.95, from = size * 0.5 })
	V.fling({ "ccDrop", look }, milk(look), at, math.floor(18 * n), { size = 0.8, power = 32, life = 0.75, up = 0.3, from = size * 0.5 })
	V.leaves(at + UP * 2, 7, { look = look, power = 24 })
	local g, nrm = V.ground(root.Position, 2, 12)
	if g then
		if not inside then crown(g, milk(look), size * 0.62, size * 0.5, 0.45) end
		puddle(g, nrm, milk(look), 4.4, 1.8)
		bits.wave(g, look.glow, 2, 22, 0.42, 2.6)
	end
end

------------------------------------------------------------ poses at the cannon (degrees, then studs)
local PUSH = { Waist = { -16, 0, 0 }, Neck = { 18, 0, 0 }, RightShoulder = { 76, 0, 4 }, LeftShoulder = { 76, 0, -4 }, RightElbow = { 14, 0, 0 }, LeftElbow = { 14, 0, 0 }, Root = { 0, 0, 0, 0, -0.25, -0.2 }, RightHip = { -20, 0, 5 }, RightKnee = { -16, 0, 0 }, LeftHip = { 40, 0, -5 }, LeftKnee = { -44, 0, 0 } }
local STAND = { dur = 0.35, fly = true, keys = { { 0, {} }, { 0.3, PUSH } } }
local EARS = { Waist = { 12, 0, 0 }, Neck = { -20, 0, 0 }, RightShoulder = { 62, 0, 74 }, LeftShoulder = { 62, 0, -74 }, RightElbow = { 142, 0, 0 }, LeftElbow = { 142, 0, 0 }, Root = { 0, 0, 0, 0, -0.55, 0.35 }, RightHip = { 30, 0, 8 }, RightKnee = { -54, 0, 0 }, LeftHip = { 38, 0, -8 }, LeftKnee = { -60, 0, 0 } }
local BANG = { dur = 0.55, fly = true, keys = { { 0, EARS }, { 0.05, EARS }, { 0.26, EARS }, { 0.5, PUSH } } } -- hands over the ears
local TUCK = { dur = 0.4, fly = true, keys = { { 0, {} }, { 0.12, { Waist = { -30, 0, 0 }, RightShoulder = { 120, 0, 20 }, LeftShoulder = { 120, 0, -20 }, RightElbow = { 40, 0, 0 }, LeftElbow = { 40, 0, 0 }, RightHip = { 100, 0, 0 }, LeftHip = { 100, 0, 0 }, RightKnee = { -110, 0, 0 }, LeftKnee = { -110, 0, 0 }, Neck = { 0, 0, 0 } } }, { 0.36, { Waist = { 0, 0, 0 }, RightShoulder = { 178, 0, 6 }, LeftShoulder = { 178, 0, -6 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } } } } }
local HERO = { dur = 0.3, fly = true, keys = { { 0, { Waist = { 6, 0, 0 }, Neck = { 40, 0, 0 }, RightShoulder = { 176, 0, 4 }, LeftShoulder = { -14, 0, -16 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 10, 0, 0 }, RightHip = { -8, 0, 4 }, LeftHip = { 12, 0, -4 }, RightKnee = { -8, 0, 0 }, LeftKnee = { -34, 0, 0 } } }, { 0.3, { Neck = { 44, 0, 0 } } } } }
local SLAM = { dur = 0.6, fly = true, keys = {
	{ 0, { Waist = { -46, 0, 0 }, Neck = { 30, 0, 0 }, RightShoulder = { 58, 0, 20 }, LeftShoulder = { -40, 0, -50 }, RightElbow = { 6, 0, 0 }, LeftElbow = { 20, 0, 0 }, Root = { 0, 0, 0, 0, -1.25, 0 }, RightHip = { 4, 0, 14 }, RightKnee = { -96, 0, 0 }, LeftHip = { 92, 0, -12 }, LeftKnee = { -92, 0, 0 } } },
	{ 0.32, {} },
	{ 0.6, { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 0, 0, 0 }, LeftShoulder = { 0, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } } },
} }

------------------------------------------------------------ the cannon
local guns = {} -- [character]
M.guns = guns
local LONG = 5.4 -- how big the barrel is
function M.cannon(char, base, own)
	local root = rootOf(char)
	if not root or guns[char] then return guns[char] end
	local look = lookOf(char)
	local tint = look == Dark and look.shell or nil
	local S = { char = char, root = root, base = base, look = look, own = own, t = 0, kick = -9, fat = 0, aim = char:GetAttribute("CannonAim") or base + flat(root.CFrame.LookVector) * 30 }
	guns[char] = S
	local cart, barrel = V.piece("ccCart", tint, look), V.piece("ccBarrel", tint, look)
	local wheels = { V.piece("ccWheel", tint, look), V.piece("ccWheel", tint, look) }
	local pile, tuft = {}, {}
	for i = 1, Rules.AMMO do pile[i] = ball(look, i) pile[i].k = 0 end
	for i = 1, 6 do tuft[i] = V.piece("ccFrond", i % 2 == 0 and look.leaf or look.leaf2, look) end
	local pose = V.pose(char, STAND, nil, true)
	S.dir = flat(S.aim - base, flat(root.CFrame.LookVector))
	S.dist = ((S.aim - base) * FLAT).Magnitude
	S.y = S.aim.Y
	local roll = 0
	local spot = base + S.dir * Rules.OUT
	V.dirt(spot, 1.4, 6, look)
	bits.mound(spot, 1.7, 1, Coco.bits.ground(look))
	V.leaves(spot + UP, 7, { look = look, power = 18 })
	FX.sound("creak2", spot, 0.6, 1.2)
	FX.sound("dirt", spot, 0.7, 1)
	function S.shoot(big)
		S.kick, S.power = S.t, big and 1.7 or 1
		if not big then pose = V.pose(char, BANG, nil, true) end
		local _, dir, _, mouth = Rules.barrel(base, S.aim)
		FX.sound("knock", root, 1, big and 0.5 or 0.6)
		FX.sound("boom2", root, big and 0.75 or 0.5, big and 1.15 or 1.45, 0.7)
		FX.sound("thud", root, 1, 0.7)
		FX.flare(mouth, look.glow, big and 15 or 10, 0.2)
		FX.light(mouth, look.glow, 24, 3, 0.22)
		trap.puff(mouth + dir, look.xmas and WHITE or rgb(244, 232, 208), big and 12 or 7, big and 6 or 4.4, { speed = 15 })
		V.fling({ "ccDrop", look }, milk(look), mouth, big and 14 or 8, { size = 0.6, power = 16, life = 0.55, push = dir * 26, up = 0.2 })
		V.leaves(mouth, big and 9 or 5, { look = look, power = 12, push = dir * 22 })
		local g = V.ground(base + S.dir * Rules.OUT, 3, 12)
		if look.xmas then V.fling("xmSweet", nil, mouth, 4, { size = 0.6, power = 14, life = 0.8, push = dir * 24, up = 0.3 }) end
		if g then trap.puff(g, look.xmas and rgb(226, 238, 252) or rgb(170, 136, 98), 6, 5, { speed = 14 }) end
		FX.shake(own and (big and 0.75 or 0.5) or 0.35, mouth)
	end
	S.job = FX.run(60, function(_, t, dt)
		S.t = t
		local form = char.Parent and root.Parent and char:GetAttribute("CannonForm")
		if form == "up" then S.seen = true end
		if not S.over and (not char.Parent or (S.seen and not form) or (not S.seen and t > 1.5)) then S.over = t end
		if S.boomAt and t > S.boomAt + 0.9 and not S.over then S.over = t end
		local gone = S.over and t - S.over or -1
		if gone > 0.32 then S.job.stop = true return end
		if gone >= 0 and not S.left then
			S.left = true
			pose.stop()
			V.dirt(spot, 1, 4, look)
			V.leaves(base + S.dir * Rules.OUT + UP * 2, 9, { look = look, power = 17 })
			V.fling({ "ccChip", look }, look.shell, base + S.dir * Rules.OUT + UP * 2, 6, { size = 0.6, power = 20, life = 0.7 })
			FX.sound("creak2", spot, 0.5, 1.5, 0.4)
		end
		if not S.aimed then -- the owner's own view moves it at once, the others follow the attribute
			local a = char:GetAttribute("CannonAim") or S.aim
			local want = flat(a - base, S.dir)
			local e = 1 - exp(-13 * dt)
			S.dir = flat(S.dir:Lerp(want, e), want)
			S.dist += (((a - base) * FLAT).Magnitude - S.dist) * e
			S.y += (a.Y - S.y) * e
			S.aim = V3(base.X, S.y, base.Z) + S.dir * S.dist
		end
		local pivot, dir, d = Rules.barrel(base, S.aim)
		local turned = S.was and S.was:Cross(d).Y or 0
		S.was = d
		local s = t - S.kick
		local p = S.power or 1
		local back = s < 9 and s >= 0 and p * exp(-7 * s) * cos(s * 15) or 0 -- jumps back and rolls forward again
		local squash = s < 9 and s >= 0 and p * exp(-10 * s) * cos(s * 26) * 0.24 or 0
		local grow = FX.back(clamp((t - 0.03) / 0.28, 0, 1)) * (gone > 0 and 1 - FX.smooth(gone / 0.3) or 1) + 0.001
		local frame = CFrame.lookAt(pivot - UP * 2.6, pivot - UP * 2.6 + d) * C(0, max(0, back) * 0.35, back * 1.15) * A(max(0, back) * 0.12, 0, 0)
		V.put(cart, frame * C(0, 1.5 * grow, 0), 4 * grow)
		for i, w in ipairs(wheels) do
			local x = i == 1 and -1 or 1
			roll += turned * x * 0.7
			V.put(w, frame * C(x * 1.75 * grow, 1.35 * grow, -0.2) * A(-back * 0.8 + turned + (i == 1 and roll or -roll), 0, 0) * A(0, 0, pi / 2), 2.8 * grow)
		end
		local up = frame:PointToWorldSpace(V3(0, 2.6, 0))
		local swell = S.fat * (0.12 + 0.05 * sin(t * 50))
		local bcf = CFrame.fromMatrix(up, d:Cross(UP), dir) * C(0, -1.8 - back * 0.9, 0)
		local late = clamp((t - 0.12) / 0.3, 0, 1)
		local b = LONG * FX.back(late) * (gone > 0 and 1 - FX.smooth(gone / 0.3) or 1) + 0.01
		V.put(barrel, bcf, V3(b * (1 + squash * 0.7 + swell), b * (1 - squash - swell * 0.6), b * (1 + squash * 0.7 + swell)))
		for i, q in ipairs(tuft) do -- leaves around the breech
			V.put(q, bcf * C(0, 0.35 * grow, 0) * A(0, i / 6 * 2 * pi, 0) * C(0, 0, 1.15) * A(rad(62) + sin(t * 5 + i) * 0.06 - squash * 1.6, 0, 0), 1.9 * grow)
		end
		local ammo = char:GetAttribute("CannonAmmo") or Rules.AMMO
		for i, n in ipairs(pile) do -- the coconuts that are left lie beside it
			n.k += ((i <= ammo and gone < 0 and 1 or 0) - n.k) * (1 - exp(-11 * dt))
			local x = i == 3 and 0 or i == 1 and -0.72 or 0.72
			local c = frame * C(-3.5, i == 3 and 1.9 or 0.72, 1.2 + x) * A(0, i * 1.9 + pi / 2, 0)
			putBall(n, look.xmas and frame * C(-3.5, i == 3 and 1.95 or 0.72, 1.2 + x) * A(0, i * 0.5, 0) or c, 1.45 * n.k + 0.01)
		end
		if form == "up" and root.Anchored and not S.flying then root.CFrame = CFrame.lookAt(root.Position, root.Position + d) end
	end, function()
		if guns[char] == S then guns[char] = nil end
		pose.stop()
		V.drop(cart) V.drop(barrel)
		for _, w in ipairs(wheels) do V.drop(w) end
		for _, q in ipairs(tuft) do V.drop(q) end
		for _, n in ipairs(pile) do killBall(n) end
	end)
	return S
end

------------------------------------------------------------ a coconut in the air, and where it comes down
local shells = {} -- [id]
local function impact(at, look, big, own, wide)
	wide = Rules.RADIUS * (wide or 1)
	if bits.far(at, 260) then return end
	local g, n = V.ground(at, 4, 12)
	g = g or at
	local near = mouse.firstPerson() and (workspace.CurrentCamera.CFrame.Position - at).Magnitude < 14 -- nothing big right in front of your own eyes
	local w = near and 0.35 or 1
	FX.sound("nutcrack", at, 1, 0.65, 1)
	FX.sound("boom2", at, 0.55, 1.3, 0.8)
	FX.sound("splat", at, 0.8, 0.7)
	if not near then FX.flare(at + UP * 1.5, look.glow, 17, 0.24) end
	FX.light(at + UP * 3, look.glow, 34, 3, 0.3)
	crown(g, milk(look), (big and 5.6 or 6.4) * w, (big and 4.5 or 8.5) * w, 0.55)
	crown(g, look.glow, (big and 3.4 or 3.2) * w, (big and 3 or 11) * w, 0.42)
	puddle(g, n, milk(look), 7.5, 2.4)
	for i = 1, 5 do -- blobs that landed further out
		local a, r = i * 1.257 + rand(), 6.5 + rand() * 3.5
		local q, qn = V.ground(g + V3(cos(a) * r, 0, sin(a) * r), 5, 12)
		if q then puddle(q, qn, milk(look), 1.2 + rand() * 1.1, 1.8 + rand() * 0.6) end
	end
	bits.wave(g, look.glow, 3, wide * RING, 0.42, 3)
	V.dirt(g, 2.4 * w, 9, look)
	if look.xmas then -- the present is open: baubles, sweets and small presents everywhere, and it snows for a moment
		for i = 1, 4 do V.fling("xmBauble" .. i, nil, g + UP, 1, { size = 1.15 * w, power = 38, life = 1.1, up = 1 }) end
		for i = 1, 3 do V.fling("xmGift" .. i, nil, g + UP, 1, { size = 1 * w, power = 34, life = 1.1, up = 1.1 }) end
		V.snowfall(g, wide * 0.8, 9, 1.1, 34)
	else V.fling("ccShell", look.shell, g + UP, 3, { size = 1.7 * w, power = 36, life = 1, up = 0.9 }) end
	V.fling({ "ccChip", look }, look.shell, g + UP, 9, { size = 0.95, power = 40, life = 0.95, up = 0.6 })
	V.fling({ "ccDrop", look }, milk(look), g + UP, 14, { size = 1 * w, power = 38, life = 0.85, up = 0.7 })
	V.leaves(g + UP, 6, { look = look, power = 28 })
	FX.shake(own and 0.55 or 0.45, at)
end
function M.shell(char, id, from, to, start, userId, shadow)
	local look = Coco.bits.lookOf(userId, shadow)
	local own = userId == lp.UserId
	local S = guns[char]
	local wide = wideOf(Players:GetPlayerByUserId(userId))
	if S and not (own and not shadow) then S.shoot() end
	local time, high = Rules.arc(from, to)
	local q = ball(look)
	local g, n = V.ground(to, 4, 12)
	local ring = FX.disc("ring", C((g or to) + UP * 0.35), Rules.RADIUS * wide * RING, own and look.glow or rgb(255, 120, 70), { glow = 2.2, fade = 1 })
	local dot = FX.disc("disc", C((g or to) + UP * 0.3), 1, rgb(60, 36, 20), { glow = 0.4, fade = 1 })
	local job
	local function at(k) return Rules.point(from, to, high, clamp(k, 0, 1)) end
	job = FX.run(time + 1, function(_, t)
		local k = (V.now() - start) / time
		if k >= 1 then job.stop = true return end
		local p, way = at(k), Rules.slope(from, to, high, clamp(k, 0, 1)).Unit
		local s = 2.5 * (0.7 + 0.3 * min(1, t / 0.1))
		local cf = CFrame.lookAt(p, p + way) * A(-t * 13, 0, 0)
		putBall(q, cf, s)
		ring.set(Rules.RADIUS * wide * RING * (1 + 0.8 * (1 - k)), 0.85 - 0.6 * k, k * 90)
		dot.set(3 + 5 * k, 0.9 - 0.5 * k)
	end, function()
		killBall(q) ring.kill() dot.kill()
		if not (shells[id] and shells[id].gone) then impact(to, look, false, own, wide) end
		task.delay(3, function() shells[id] = nil end)
	end)
	shells[id] = { job = job, look = look, own = own }
	FX.ribbon(function() return at((V.now() - start) / time) end, time - (V.now() - start), { milk(look), look.glow }, 1.7, 0.35, { glow = 2.2 })
	FX.after(max(0, time - 0.55), function() if not (shells[id] and shells[id].gone) then FX.sound("whoosh", to, 0.7, 0.75) end end)
end
function M.shellGone(id, at) -- an orbiting kiwi caught it
	local s = shells[id]
	if s then s.gone = true s.job.stop = true end
	local look = s and s.look or Palm
	V.fling({ "ccChip", look }, look.shell, at, 7, { size = 0.7, power = 26, life = 0.8 })
	V.fling({ "ccDrop", look }, WHITE, at, 9, { size = 0.6, power = 24, life = 0.6 })
	FX.sound("nutcrack", at, 0.8, 1, 0.6)
end
function M.blast(id, at, won, bull) -- the server knows who was hit
	local s = shells[id]
	if not bull then return end
	local look = s and s.look or Palm
	for _, e in ipairs(Targets.getAll(nil)) do -- a palm throws up whoever stood in the middle
		if ((e.root.Position - at) * FLAT).Magnitude < Rules.BULL + 3 and math.abs(e.root.Position.Y - at.Y) < 14 and e.model ~= lp.Character then Coco.spring(e.model, e.root, true, look) break end
	end
	FX.sound("knock", at, 1, 0.85)
	if s and s.own then
		trap.shout(won and "BULLSEYE! +1" or "BULLSEYE!", at, 9, WORDS, 280)
		if won then FX.sound("knock", nil, 0.5, 1.2) end
	end
end

------------------------------------------------------------ the hero is the last cannonball
local view
function M.launch(char, from, to, start, aim)
	local root, hum = rootOf(char), char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end
	local own = char == lp.Character
	local S = guns[char] or M.cannon(char, Rules.ground(root.Position, 2) or root.Position - UP * 3)
	S.flying = true
	if view and own then view.fly = true end
	local look = S.look
	local time, high = Rules.arc(from, to)
	local home = root.CFrame
	local _, dir, d = Rules.barrel(S.base, aim)
	local pose = V.pose(char, TUCK, nil, true)
	FX.sound("whoosh", root, 0.5, 1.4)
	local hat = look.xmas and V.piece("xmHat") or V.piece("ccShell", look.shell) -- safety first
	local job
	local function body(way) return CFrame.lookAt(Vector3.zero, way, UP) * A(-pi / 2, 0, 0) end
	job = FX.run(time + Rules.LOAD + 1.2, function(_, tt)
		if not char.Parent or not root.Parent or hum.Health <= 0 then job.stop = true return end
		local head = char:FindFirstChild("Head")
		local t = V.now() - start
		if head then V.put(hat, head.CFrame * C(0, head.Size.Y * 0.32, 0) * (look.xmas and A(0.15, pi, 0) or A(pi, 0, 0)), head.Size.Y * (look.xmas and 1.35 or 1.5) * FX.back(clamp(tt / 0.15, 0, 1))) end
		if t < 0 then -- up in a bow, then feet first into the barrel
			local k = clamp(1 + t / Rules.LOAD, 0, 1)
			local top = from + dir * 3.2
			local cf
			if k < 0.55 then
				local a = FX.smooth(k / 0.55)
				cf = (home.Rotation:Lerp(body(dir), a) + home.Position:Lerp(top, a) + UP * sin(a * pi) * 3)
			else
				cf = body(dir) + top:Lerp(from - dir * 2.4, FX.inn((k - 0.55) / 0.45))
				S.fat = (k - 0.55) / 0.45
			end
			root.CFrame = cf
			return
		end
		if not S.boomed then
			S.boomed, S.boomAt, S.fat = true, S.t, 0
			S.shoot(true)
			pose = V.pose(char, HERO, nil, true)
			if own then hum.PlatformStand = true end
			FX.ribbon(function() return root.Position - root.CFrame.UpVector * 2 end, time, { milk(look), look.glow }, 2.6, 0.45, { glow = 2.4 })
			FX.after(max(0, time - 0.5), function() FX.sound("whoosh", root, 0.8, 0.7) end)
		end
		local k = min(1, t / time)
		if own then
			local way = Rules.slope(from, to, high, k)
			local up = FX.smooth((k - 0.86) / 0.14) -- turns over and lands on the feet
			root.CFrame = (body(way.Unit) * A(0, 0, 0)):Lerp(CFrame.lookAt(Vector3.zero, d), up) + Rules.point(from, to, high, k)
			root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = way / time, Vector3.zero
		end
		if k >= 1 then job.stop = true end
	end, function()
		V.drop(hat)
		if own and root.Parent then
			hum.PlatformStand = false
			root.AssemblyLinearVelocity = Vector3.zero
			if hum.Health > 0 then hum:ChangeState(Enum.HumanoidStateType.GettingUp) end
		end
		if not char.Parent or hum.Health <= 0 then pose.stop() return end
		V.pose(char, SLAM)
		impact(aim, look, true, own)
		if view and own then view.close(0.45) end
	end)
end

------------------------------------------------------------ the view of whoever fires
local function sight() -- the bow through the air, the two rings on the ground and the keys
	local Z = { dots = {}, k = 0 }
	for i = 1, 15 do Z.dots[i] = V.piece("ccDrop", WHITE) Z.dots[i].p.Material = Enum.Material.Neon end
	Z.wide = FX.disc("ring", C(0, -500, 0), Rules.RADIUS * RING, Palm.milk, { glow = 3, fade = 1 })
	Z.bull = FX.disc("ring", C(0, -500, 0), Rules.BULL * RING, Palm.glow, { glow = 4, fade = 1 })
	Z.spot = FX.disc("disc", C(0, -500, 0), 2, Palm.glow, { glow = 3, fade = 1 })
	for _, d in ipairs({ Z.wide, Z.bull, Z.spot }) do d.part:FindFirstChildOfClass("SurfaceGui").AlwaysOnTop = true end
	local text, line = Instance.new("TextLabel"), Instance.new("UIStroke")
	text.BackgroundTransparency, text.AnchorPoint, text.Position, text.Size = 1, Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.13, 0), UDim2.fromOffset(620, 30)
	if UIS.PreferredInput == Enum.PreferredInput.Touch then text.Position, text.Size = UDim2.new(0.42, 0, 0.27, 0), UDim2.fromOffset(330, 20) end -- on a phone below the bars
	text.Font, text.TextScaled, text.TextColor3, text.TextTransparency = UI.FontDisplay, true, WORDS.bright, 1
	line.Thickness, line.Color, line.Transparency, line.Parent = 3, WORDS.ink, 1, text
	text.Parent = FX.gui
	local color = Palm.milk
	function Z.draw(S, show, hot, dt, words)
		local pivot, _, _, mouth = Rules.barrel(S.base, S.aim)
		local _, high = Rules.arc(pivot, S.aim)
		local t = os.clock()
		color = color:Lerp(hot == 2 and rgb(255, 140, 50) or hot == 1 and Palm.glow or Palm.milk, 1 - exp(-14 * dt))
		for i, q in ipairs(Z.dots) do
			local k = ((i + t * 1.6) % 15) / 15
			local p = Rules.point(mouth, S.aim, high, k)
			local way = Rules.slope(mouth, S.aim, high, k).Unit
			q.p.Color = color
			V.put(q, CFrame.lookAt(p, p + way, V3(0.1, 1, 0)) * A(-pi / 2, 0, 0), (0.55 + S.dist * 0.006) * show * min(1, k * 8, (1 - k) * 8) + 0.01)
		end
		local g = C(S.aim + UP * 0.35)
		Z.wide.part.CFrame, Z.bull.part.CFrame, Z.spot.part.CFrame = g, g + UP * 0.05, g
		local beat = hot == 2 and 1 + 0.12 * sin(t * 18) or 1
		for _, d in ipairs({ { Z.wide, Rules.RADIUS * wideOf(lp) * RING, 0.25, t * 14 }, { Z.bull, Rules.BULL * RING * beat, 0.05, -t * 40 }, { Z.spot, 1.4 * beat, 0.2, 0 } }) do
			d[1].set(d[2], 1 - (1 - d[3]) * show, d[4])
			d[1].img[1].ImageColor3 = color
		end
		text.Text = words
		text.TextTransparency, line.Transparency = 1 - show, 1 - show
	end
	function Z.kill()
		for _, q in ipairs(Z.dots) do V.drop(q) end
		Z.wide.kill() Z.bull.kill() Z.spot.kill() text:Destroy()
	end
	return Z
end
local LOW, FLATTEST, NEAR = -58, -8, 8 -- how far you look down is how far it shoots
local cast = RaycastParams.new()
cast.FilterType, cast.IgnoreWater = Enum.RaycastFilterType.Exclude, true
local function clear(from, way) -- how much of the way a camera can go before a wall
	local skip = { V.folder, FX.folder }
	for _ = 1, 8 do
		cast.FilterDescendantsInstances = skip
		local r = workspace:Raycast(from, way, cast)
		if not r then return 1 end
		local m = r.Instance:FindFirstAncestorOfClass("Model")
		if r.Instance.CanCollide and r.Instance.Parent.Name ~= "Nature" and not (m and m:FindFirstChildOfClass("Humanoid")) then return max(0.25, r.Distance / way.Magnitude - 0.08) end
		skip[#skip + 1] = r.Instance
	end
	return 1
end
-- o.send(aim) up to 20 times a second, o.words() the line of text
function M.open(char, o)
	if view or FX.cam then return end
	local root, hum = rootOf(char), char:FindFirstChildOfClass("Humanoid")
	local base = Rules.ground(root.Position, 2) or root.Position - UP * 3
	local eyes = workspace.CurrentCamera
	local p, _, enemy = mouse.aim(char)
	p = rootOf(enemy) and rootOf(enemy).Position or p
	local first = Rules.clampAim(base, p)
	local far = ((first - base) * FLAT).Magnitude
	if ((p - base) * FLAT).Magnitude > Rules.RANGE then far = 60 end -- the sky: something sensible
	local d0 = flat(first - base)
	local pitch = rad(LOW + (FLATTEST - LOW) * (far - NEAR) / (Rules.RANGE - NEAR))
	eyes.CFrame = CFrame.lookAt(eyes.CFrame.Position, eyes.CFrame.Position + d0 * cos(pitch) + UP * sin(pitch))
	local first2 = base + d0 * far
	local S = M.cannon(char, base, true)
	S.aimed, S.dir, S.dist = true, d0, far
	S.aim = Rules.ground(first2) or first2
	S.y = S.aim.Y
	local Z = { k = 0, to = 1, last = os.clock(), sens = UIS.MouseDeltaSensitivity, sight = sight(), sendAt = 0, hotAt = 0, hot = 0, free = 1, freeAt = 0, eye = nil, at = nil, slow = 0.35 }
	view = Z
	lp:SetAttribute("Scoped", true)
	trap.camOut(hum)
	local function shut()
		if view ~= Z then return end
		view = nil
		if FX.cam == Z.cam then FX.cam = nil end
		UIS.MouseDeltaSensitivity, UIS.MouseBehavior = Z.sens, Enum.MouseBehavior.Default
		lp:SetAttribute("Scoped", nil)
		Z.sight.kill()
		trap.camBack()
	end
	Z.shut = shut
	function Z.close(slow)
		Z.to, Z.slow = 0, slow or 0.35
		if FX.cam ~= Z.cam then shut() end -- a boss film has taken over
	end
	Z.cam = function(real, fov)
		local now = os.clock()
		local dt = min(0.1, now - Z.last)
		Z.last = now
		Z.k = clamp(Z.k + (Z.to == 1 and dt or -dt) / Z.slow, 0, 1)
		if not char.Parent or hum.Health <= 0 or (Z.k <= 0 and Z.to == 0) then shut() return real, fov end
		if Z.to == 1 and UIS.MouseEnabled then UIS.MouseBehavior = Enum.MouseBehavior.LockCenter UIS.MouseDeltaSensitivity = Z.sens * 0.6 end
		if Z.to == 0 then UIS.MouseDeltaSensitivity, UIS.MouseBehavior = Z.sens, Enum.MouseBehavior.Default end
		local show = FX.smooth(Z.k)
		local eye, at
		if Z.fly then -- behind the flying hero
			local r = root.Position
			eye, at = r - S.dir * 15 + UP * 6.5, r + S.dir * 7 - UP
		else
			local lv = real.LookVector
			local e = 1 - exp(-16 * dt)
			local want = flat(lv, S.dir)
			local down = math.deg(math.asin(clamp(lv.Y, -1, 1)))
			local dist = NEAR + (Rules.RANGE - NEAR) * clamp((down - LOW) / (FLATTEST - LOW), 0, 1)
			S.dir = flat(S.dir:Lerp(want, e), want)
			S.dist += (dist - S.dist) * e
			local spot = base + S.dir * S.dist
			S.aim = Rules.ground(spot) or V3(spot.X, S.y, spot.Z)
			S.y += (S.aim.Y - S.y) * (1 - exp(-4 * dt))
			if o.send and now > Z.sendAt then Z.sendAt = now + 0.05 o.send(S.aim) end
			eye = base - S.dir * (13 + S.dist * 0.2) + UP * (12 + S.dist * 0.27 + max(0, S.y - base.Y) * 0.5)
			at = base + S.dir * (8 + S.dist * 0.5) + UP * (S.y - base.Y) * 0.5
			if now > Z.freeAt then Z.freeAt = now + 0.1 Z.goal = clear(base + UP * 7, eye - base - UP * 7) end
			Z.free += ((Z.goal or 1) - Z.free) * (1 - exp(-7 * dt))
			eye = (base + UP * 7):Lerp(eye, Z.free)
		end
		local e = 1 - exp((Z.fly and -9 or -18) * dt)
		Z.eye, Z.at = Z.eye and Z.eye:Lerp(eye, e) or eye, Z.at and Z.at:Lerp(at, e) or at
		if now > Z.hotAt then -- is somebody in the rings?
			Z.hotAt, Z.hot = now + 0.08, 0
			for _, t in ipairs(Targets.getAll(char, true)) do
				local off = ((t.root.Position - S.aim) * FLAT).Magnitude
				if math.abs(t.root.Position.Y - S.aim.Y) < 14 and off <= Rules.RADIUS * wideOf(lp) then Z.hot = max(Z.hot, off <= Rules.BULL and 2 or 1) end
			end
		end
		Z.lit = clamp((Z.lit or 0) + ((Z.to == 1 and not Z.fly) and dt or -dt) / 0.2, 0, 1)
		Z.sight.draw(S, FX.smooth(Z.lit), Z.hot, dt, o.words())
		return real:Lerp(CFrame.lookAt(Z.eye, Z.at), show), fov
	end
	FX.cam = Z.cam
	return S
end
function M.close() if view then view.close() end end
function M.aiming() return view ~= nil and not view.fly and view.to == 1 end
return M
