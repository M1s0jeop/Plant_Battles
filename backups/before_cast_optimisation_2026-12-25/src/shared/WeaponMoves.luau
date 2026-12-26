-- WeaponMoves: what the main weapons look like in everybody's hands, their swings, bolts and fireflies, and the sprint of every player. Only on the player's own screen.
-- The numbers are in WeaponRules, the poses in WeaponPoses, the hits in WeaponCombat (server). CombatCoreClient passes on what the server says and the mouse button (M.control).
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local bits = require(RS:WaitForChild("VineMoves")).bits
local mouse = require(RS:WaitForChild("BananaMoves"))
local sound = require(RS:WaitForChild("MelonMoves")).bits.sound
local Rules = require(RS:WaitForChild("WeaponRules"))
local Poses = require(RS:WaitForChild("WeaponPoses"))
local Targets = require(RS:WaitForChild("CombatTargets"))
local V3, rgb, C, A = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles
local sin, cos, pi, rand, rad = math.sin, math.cos, math.pi, math.random, math.rad
local clamp, min, max = math.clamp, math.min, math.max
local UP, FLAT = V3(0, 1, 0), V3(1, 0, 1)
local lp = Players.LocalPlayer
local M = {}

-- arc: the cut in the air, edge: its bright rim, glow: sparks
local L = {
	sword = { arc = rgb(214, 232, 246), edge = rgb(255, 255, 255), glow = rgb(190, 240, 150), pitch = 1.08 },
	thornsteel = { arc = rgb(236, 96, 128), edge = rgb(255, 214, 222), glow = rgb(255, 120, 150), pitch = 1, petal = rgb(214, 40, 78) },
	twins = { arc = rgb(255, 176, 120), edge = rgb(255, 240, 222), glow = rgb(255, 170, 110), pitch = 1.42, quiet = 0.7 },
	katana = { arc = rgb(152, 220, 120), edge = rgb(240, 255, 220), glow = rgb(176, 240, 110), pitch = 0.92 },
	maul = { arc = rgb(255, 148, 50), edge = rgb(255, 214, 120), glow = rgb(255, 170, 60), pitch = 0.62 },
	stinger = { arc = rgb(255, 190, 40), edge = rgb(255, 248, 190), glow = rgb(255, 214, 70), pitch = 1.24, quiet = 0.85 },
	thornbow = { arc = rgb(255, 110, 134), edge = rgb(255, 214, 222), glow = rgb(255, 120, 150), pitch = 1 },
	wand = { arc = rgb(255, 240, 150), edge = rgb(255, 255, 230), glow = rgb(255, 236, 120), pitch = 1 },
}
M.Look = L
local GOLD = { arc = rgb(255, 206, 76), edge = rgb(255, 250, 210), glow = rgb(255, 214, 90) } -- the blow after a perfect parry
local FLY = { rgb(255, 240, 130), rgb(214, 255, 120) }

local function rootOf(m) return m and m.Parent and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) end
local function own(char) return char ~= nil and char == lp.Character end
local function inEyes(char) return own(char) and mouse.firstPerson() end
local function camera() return workspace.CurrentCamera.CFrame end
local function handOf(char, side) return char:FindFirstChild(side .. "Hand") or char:FindFirstChild(side .. " Arm") end

------------------------------------------------------------ the shapes: { mesh, hand (1 right, 2 left), place on the weapon, size }
local SHAPE = {
	sword = { { "wpSword" } }, thornsteel = { { "wpThornsteel" } }, katana = { { "wpKatana" } }, maul = { { "wpMaul" } },
	twins = { { "wpTrowel" }, { "wpTrowel", hand = 2 } },
	thornbow = { { "wpBow" }, { "wpThorn", at = C(0, 1.05, -0.17), size = 0.9, bolt = true } },
	wand = { { "wpWand" }, { "wpLamp", at = C(0, 2.62, 0.12), lamp = true } },
	stinger = { { "wpStinger" } },
}
for i = 1, 5 do SHAPE.stinger[i + 1] = { "wpCell", at = C(0, 0.9 + i * 0.52, 0.02 + 0.05 * i) * A(0, 0, -pi / 2), size = 0.42, cell = i } end
M.Length = { sword = 3.9, thornsteel = 4.3, katana = 5.8, twins = 2.3, maul = 4.4, thornbow = 1.5, wand = 2.7, stinger = 4.3 }
local FULL, EMPTY = rgb(255, 236, 150), rgb(74, 54, 50)

-- one weapon as an object: draw(cf right, cf left, size, state). Also used by the hall
function M.make(id)
	local W = { id = id, q = {} }
	for _, s in ipairs(SHAPE[id]) do
		local q = V.piece(s[1], s.cell and FULL or nil)
		if s.lamp or s.cell then q.p.Material = Enum.Material.Neon q.p.CastShadow = false end
		W.q[#W.q + 1] = { q = q, s = s }
	end
	function W.draw(right, left, size, o)
		o = o or {}
		for _, e in ipairs(W.q) do
			local s, k = e.s, size
			if s.bolt then k *= o.loaded or 1 end
			if s.lamp then k *= 1 + 0.08 * sin(os.clock() * 5) + 0.5 * (o.flash or 0) end
			if s.cell then
				local full = clamp((o.cells or 5) - s.cell + 1, 0, 1)
				k *= 0.72 + 0.28 * full + 0.4 * (o.pop == s.cell and o.flash or 0)
				if e.full ~= full then e.full = full e.q.p.Color = EMPTY:Lerp(FULL, full ^ 2) end
			end
			local cf = s.hand == 2 and left or right
			if s.at then cf *= C(s.at.Position * size) * s.at.Rotation end
			V.put(e.q, cf, max(0.01, k * (s.size or 1)))
		end
	end
	function W.kill() for _, e in ipairs(W.q) do e.q.p:Destroy() end end
	return W
end

------------------------------------------------------------ where the hand holds it
local ALONG = { thornbow = A(0, 0, pi) } -- the crossbow lies along the arm, its top is up
local function gripThird(char, side, id, turn)
	local h = handOf(char, side)
	if not h then local r = rootOf(char) return r and r.CFrame or C() end
	return h.CFrame * C(0, -h.Size.Y * (h.Name:find("Hand") and 0.2 or 0.42), 0) * (ALONG[id] or A(rad(-152), 0, 0)) * turn
end
M.grip = gripThird
-- first person: light, to the side and low, so that nothing hangs in front of the eyes
local REST1 = { sword = C(1.3, -1.32, -1.95) * A(rad(-52), rad(8), rad(-4)), maul = C(1.45, -1.55, -1.7) * A(rad(-30), rad(10), rad(-10)), thornbow = C(0.92, -0.95, -1.35) * A(rad(-90), 0, 0) * A(0, pi, 0), wand = C(1.25, -1.35, -1.9) * A(rad(-38), rad(6), rad(-6)) }
local function wave1(p, dir) -- across the lower part of the view
	local w = dir * (FX.out(p) * 2 - 1)
	return C(0.95 - 0.75 * w, -1.3 - 0.05 * (1 - w * w), -1.75) * A(0, w * 0.95 - 0.1, 0) * A(rad(-66), 0, 0) * A(0, dir * pi / 2, 0)
end
local FP = {
	[1] = function(p) return wave1(p, 1) end, [-1] = function(p) return wave1(p, -1) end,
	up = function(p) local k = FX.out(p) return C(1.35 - 0.75 * k, -1.7 + 0.55 * k, -1.7) * A(rad(-96 + 62 * k), rad(24 * k), 0) * A(0, pi, 0) end,
	down = function(p) local k = p < 0.35 and 0 or FX.out((p - 0.35) / 0.65) return C(1.05 - 0.4 * k, -0.95 - 0.5 * k, -1.7 - 0.3 * k) * A(rad(8 - 104 * k), rad(10), 0) end,
	slam = function(p) local k = p < 0.6 and 0 or FX.out((p - 0.6) / 0.4) local up = FX.smooth(p / 0.4) return C(1.25 - 0.45 * k, -1.35 + 0.35 * up - 1 * k, -1.7 - 0.3 * k) * A(rad(-30 + 44 * up - 112 * k), rad(8), 0) end,
	stab = function(p) local k = p < 0.25 and -0.5 * p * 4 or FX.out((p - 0.25) / 0.75) return C(1.1 - 0.4 * max(k, 0), -1.15, -1.6 - 1.1 * k) * A(rad(-82), 0, 0) end,
	shoot = function(p) local k = 1 - FX.out(p) return REST1.thornbow * C(0, -0.45 * k, -0.06 * k) * A(rad(-9 * k), 0, 0) end,
	point = function() return C(0.95, -1.25, -2.1) * A(rad(-64), rad(6), 0) end,
}
local function gripFirst(H, side)
	local id = H.id
	local rest = REST1[id] or REST1.sword
	local s, t = H.fp, os.clock()
	local cf = rest
	if s then
		local p, after = clamp((t - s.at) / s.snap, 0, 1), t - s.at - s.snap - s.stay
		if (s.hand or 1) == side or s.hand == 3 or side == 1 and s.hand == nil then cf = FP[s.kind](p) end
		if side == 2 and (s.hand == 2 or s.hand == 3) then cf = FP[type(s.kind) == "number" and -s.kind or s.kind](p) end
		if after > 0 then cf = cf:Lerp(rest, FX.smooth(after / 0.18)) end
		if after > 0.2 and s.kind ~= "point" then H.fp = nil end
	end
	local run = H.run or 0
	cf = C(sin(t * 1.7) * 0.012 + cos(H.phase) * 0.05 * run, sin(t * 2.1) * 0.015 - 0.18 * run + math.abs(sin(H.phase)) * 0.07 * run, 0) * cf * A(rad(-14 * run), 0, 0)
	if side == 2 then local x, y, z = cf:ToOrientation() cf = C(-cf.X, cf.Y, cf.Z) * CFrame.fromOrientation(x, -y, -z) end -- the other hand is its mirror image
	return camera() * cf
end

------------------------------------------------------------ everybody's weapon and stance
local held = {} -- [character]
M.held = held
local ARMS = { RightShoulder = 0.78, RightElbow = 0.94, LeftShoulder = 0.7, LeftElbow = 0.9 }
local RUNS = { Root = 1, Waist = 0.95, Neck = 0.8, RightHip = 1, LeftHip = 1, RightKnee = 1, LeftKnee = 1, RightAnkle = 0.8, LeftAnkle = 0.8, RightShoulder = 1, LeftShoulder = 1, RightElbow = 1, LeftElbow = 1 }
local LEGS = { Root = true, Waist = true, RightHip = true, LeftHip = true, RightKnee = true, LeftKnee = true, RightAnkle = true, LeftAnkle = true }
local function away(char, hum) -- is something else in the hands, or is there no body to see?
	if not hum or hum.Health <= 0 then return true end
	if char:GetAttribute("CannonForm") or char:GetAttribute("FlytrapForm") or char:GetAttribute("SunForm") or char:GetAttribute("WatermelonMachinegunActive") then return true end
	if workspace:GetServerTimeNow() < (char:GetAttribute("CoconutFists") or 0) then return true end
	if own(char) and lp:GetAttribute("InScene") then return true end
	local h = V.posing(char)
	if h and not h.weapon and not h.def.soft and not h.ending then return true end -- an ability needs the hands
	local p = handOf(char, "Right")
	return not p or p.Transparency > 0.9 or not own(char) and p.LocalTransparencyModifier > 0.9
end
local function stance(H)
	local char = H.char
	return function(dt)
		local hum, root = H.hum, rootOf(char)
		if not root or not hum or not hum.Parent then return {}, {} end
		local v = root.AssemblyLinearVelocity * FLAT
		local on = char:GetAttribute("Sprinting") and v.Magnitude > 10 and hum.Health > 0 and not H.busy
		H.run = H.run + ((on and 1 or 0) - H.run) * (1 - math.exp(-9 * dt))
		if H.run < 0.004 then H.run = 0 end
		local air = hum.FloorMaterial == Enum.Material.Air
		H.air = H.air + ((air and 1 or 0) - H.air) * (1 - math.exp(-14 * dt))
		local ahead = v:Dot(root.CFrame.LookVector) >= -2 and 1 or -1
		H.phase += v.Magnitude * ahead * dt / 13 * 2 * pi
		local hold, show = Poses.Hold[H.id], H.show
		local run = H.run > 0 and Poses.run(H.phase, show > 0.5 and H.id or nil)
		local pose, much = H.pose, H.much
		table.clear(pose) table.clear(much)
		for name, k in pairs(ARMS) do
			local a, b = hold[name], run and run[name]
			k = a and k * show or 0
			pose[name] = a and b and a:Lerp(b, H.run) or a or b or CFrame.identity
			much[name] = k + (1 - k) * H.run
		end
		for name, k in pairs(RUNS) do
			if not ARMS[name] then
				pose[name] = run and run[name] or CFrame.identity
				much[name] = run and k * H.run * (LEGS[name] and 1 - 0.75 * H.air or 1) or 0
			end
		end
		H.blade = (hold.Blade or CFrame.identity):Lerp(run and run.Blade or CFrame.identity, run and H.run or 0)
		H.blade2 = (hold.Blade2 or CFrame.identity):Lerp(run and run.Blade2 or CFrame.identity, run and H.run or 0)
		return pose, much
	end
end
local function drop(char)
	local H = held[char]
	if not H then return end
	held[char] = nil
	if H.W then H.W.kill() end
	V.stance(char, nil)
end
local function take(char, id)
	drop(char)
	local H = { char = char, id = id, hum = char:FindFirstChildOfClass("Humanoid"), show = 0, run = 0, air = 0, phase = 0, flash = 0, loaded = 1, pose = {}, much = {}, blade = CFrame.identity, blade2 = CFrame.identity, W = M.make(id), next = 0 }
	held[char] = H
	V.stance(char, stance(H))
	return H
end
local function update(H, dt)
	local char = H.char
	H.busy = away(char, H.hum)
	H.show = clamp(H.show + dt / (H.busy and -0.1 or 0.16), 0, 1)
	H.flash = max(0, H.flash - dt / 0.25)
	if H.show <= 0 then
		if not H.gone then H.gone = true H.W.draw(C(0, -400, 0), C(0, -400, 0), 0.01) end
		return
	end
	H.gone = false
	local fp = inEyes(char)
	local size = FX.back(H.show) * (fp and (H.id == "maul" and 0.42 or 0.5) or 1)
	local right, left
	if fp then
		right = gripFirst(H, 1)
		left = H.id == "twins" and gripFirst(H, 2) or right
	else
		local h = V.posing(char)
		local k = h and h.blades and (h.weapon and h.w or 0) or 0
		right = gripThird(char, "Right", H.id, k > 0 and h.blades.Blade and H.blade:Lerp(h.blades.Blade, k) or H.blade)
		left = H.id == "twins" and gripThird(char, "Left", H.id, k > 0 and h.blades.Blade2 and H.blade2:Lerp(h.blades.Blade2, k) or H.blade2) or right
	end
	H.right, H.left, H.size = right, left, size
	if H.id == "thornbow" then H.loaded = clamp((os.clock() - (H.shotAt or -9) - 0.38) / 0.22, 0, 1) end
	local cells
	if H.id == "stinger" then
		local n, part = Rules.charges(Rules.Weapons.stinger, H.charges, tick())
		cells = n >= 5 and 5 or n + part * 0.6
		if n >= 5 and H.full == false and own(char) then H.flash, H.pop = 1, 5 sound("knock", rootOf(char), 0.12, 1.5) end
		H.full = n >= 5
	end
	H.W.draw(right, left, size, { loaded = H.loaded, flash = H.flash, cells = cells, pop = H.pop })
	if os.clock() > H.next then
		H.next = os.clock() + 0.13
		local len = M.Length[H.id] * size
		if char:GetAttribute("ParryEmpowered") then -- the next blow is a strong one: gold runs along the blade
			FX.burst((right * C(0, len * (0.3 + rand() * 0.7), 0)).Position, 2, { tex = "glow", color = GOLD.glow, size = { { 0, fp and 0.12 or 0.34 }, { 1, 0 } }, life = { 0.3, 0.6 }, speed = { 0.5, 2 }, accel = V3(0, 3, 0), glow = 3 })
		elseif H.id == "wand" and rand() < 0.5 then
			FX.burst((right * C(0, 2.62 * size, 0.12)).Position, 1, { tex = "glow", color = FLY, size = { { 0, 0 }, { 0.3, fp and 0.09 or 0.24 }, { 1, 0 } }, life = { 0.6, 1.2 }, speed = { 0.6, 1.6 }, spread = 180, accel = V3(0, 1, 0), glow = 3 })
		end
	end
end
local look, beat = 0, 0
RunService:BindToRenderStep("Weapons", Enum.RenderPriority.Camera.Value + 12, function(dt)
	look -= dt
	if look <= 0 then
		look = 0.25
		local eye = camera().Position
		local seen = {}
		for _, p in ipairs(Players:GetPlayers()) do
			local char = p.Character
			local root = rootOf(char)
			if root and char:FindFirstChildOfClass("Humanoid") and (p == lp or (root.Position - eye).Magnitude < 170) then
				seen[char] = true
				local id = Rules.of(p)
				if not held[char] or held[char].id ~= id then
					local new = held[char] == nil
					local H = take(char, id)
					if p == lp and not new then sound("rustle", root, 0.2, 1.1) end
					H.hum = char:FindFirstChildOfClass("Humanoid")
				end
			end
		end
		for char in pairs(held) do if not seen[char] then drop(char) end end
	end
	beat += 1
	for char, H in pairs(held) do -- somebody out of the picture: every 4th frame
		H.missed = (H.missed or 0) + dt
		if H.busy == nil or beat % 4 == 0 or not V.hidden(char) then update(H, H.missed) H.missed = 0 end
	end
end)
function M.tip(char, k) -- a point on the blade
	local H = held[char]
	if H and H.right and H.show > 0 then return (H.right * C(0, M.Length[H.id] * H.size * (k or 1), 0)).Position end
	local r = rootOf(char)
	return r and (r.CFrame * C(0.8, 0.6, -2)).Position
end

------------------------------------------------------------ the cut in the air
-- at(): its -Z is the middle. o: radius, dir (1 from right to left), tilt, wide (how far it turns), thin, clear
local function arc(at, look2, o)
	local a, e = V.piece("roArc", look2.arc), V.piece("roEdge", look2.edge)
	a.p.CastShadow, e.p.CastShadow, e.p.Material = false, false, Enum.Material.Neon
	local R, dir, thin = o.radius, o.dir or 1, o.thin or 1
	FX.run(o.dur or 0.28, function(k, t)
		local go = FX.out(min(1, t / (o.sweep or 0.11)))
		local fade = FX.smooth((k - 0.35) / 0.65)
		local cf = at() * A(rad(o.lift or 0), 0, 0) * A(0, 0, rad(o.tilt or 0)) * A(0, dir * ((go - 1) * (o.wide or 2) + fade * 0.14), 0)
		local r2 = R * (0.68 + 0.32 * go) * (1 + 0.05 * fade)
		V.put(a, cf, V3(r2, r2 * 2 * thin * (1 - 0.8 * fade), r2))
		V.put(e, cf, V3(r2 * 1.004, r2 * thin, r2 * 1.004))
		local clear = o.clear or 0.42
		a.p.Transparency, e.p.Transparency = clear + (1 - clear) * fade, 0.1 + 0.9 * fade
	end, function() a.p:Destroy() e.p:Destroy() end)
end
M.arc = arc
local function sting(from, dir, look2, reach) -- a thrust: a long thin light
	local b = FX.beam(from, from + dir, "streak", look2.edge, 1.5, 0.3, { glow = 3 })
	FX.run(0.2, function(k)
		local go = FX.out(min(1, k * 2.2))
		b.a.CFrame, b.b.CFrame = C(from + dir * reach * max(0, k - 0.35)), C(from + dir * reach * go)
		b.beam.Transparency = NumberSequence.new(FX.smooth((k - 0.3) / 0.7))
	end, b.kill)
end
local function splash(char, dir, s, look2, huge) -- the pumpkin meets the ground
	local root = rootOf(char)
	if not root then return end
	local g = V.ground(root.Position + dir * s.ahead, 4, 14)
	if not g then return end
	bits.wave(g, look2.glow, 1, s.splash * 2.1, huge and 0.42 or 0.32, 2.2)
	V.dirt(g, huge and 1.7 or 1, huge and 9 or 5)
	V.fling("wpEggBot", rgb(255, 140, 40), g + UP * 0.6, huge and 7 or 4, { size = huge and 0.75 or 0.5, power = huge and 24 or 17, up = 0.7, life = 0.6 })
	sound("thud", g, huge and 0.75 or 0.55, huge and 0.72 or 0.9)
	sound("dirt", g, huge and 0.6 or 0.4, 0.9)
	FX.shake(huge and 0.42 or 0.22, g)
end

------------------------------------------------------------ one blow
local steer = {} -- the body turns to where the blow goes: standing the whole body, running only from the waist up
local function turned(char, dir, h)
	return function(name, c)
		if name ~= "Root" and name ~= "Waist" then return end
		local root = rootOf(char)
		if not root then return end
		local l = root.CFrame:VectorToObjectSpace(dir)
		local yaw = math.atan2(-l.X, -l.Z)
		local legs = h[1] and h[1].legs or 1
		if name == "Root" then return A(0, yaw, 0) * c end
		return A(0, clamp(yaw, -1.15, 1.15) * (1 - legs), 0) * c
	end
end
function M.swing(char, dir, step, id, power, left)
	local root = rootOf(char)
	local def = Rules.stats(id)
	local acts = Poses.Act[id] or Poses.Act.sword
	local act = acts[(step - 1) % #acts + 1]
	if not root or bits.far(root.Position, 230) or def.kind == "tick" then return end
	local H = held[char]
	local look2 = power and GOLD or L[id] or L.sword
	local s = def.steps and def.steps[step] or def.shot
	local box = {}
	box[1] = V.pose(char, act.pose, turned(char, dir, box))
	box[1].weapon = true
	steer[char] = box[1]
	if H then
		local keys = act.pose.keys
		H.fp = { kind = act.fp, at = os.clock(), snap = keys[#keys - 1][1] + (act.fp == "slam" and 0 or 0.04), stay = 0.07, hand = act.hand }
		if left then H.charges, H.pop, H.flash = { n = left, t = tick(), wait = def.refill * 0.35 }, left + 1, 1 end
	end
	local fp = inEyes(char)
	local face = CFrame.lookAt(Vector3.zero, dir).Rotation
	local function at() return C((rootOf(char) or root).Position + UP * (fp and -0.9 or -0.35)) * face * C(0, 0, 0.8) end
	local vol = (look2.quiet or L[id].quiet or 1) * (own(char) and 1 or 0.7)
	if def.kind == "shot" then
		if H then H.shotAt = os.clock() end
		sound("whoosh", root, 0.4 * vol, 1.5)
		sound("creak2", root, 0.22 * vol, 1.35, 0.25)
		return
	end
	sound("whoosh", root, (act.big and 0.5 or 0.4) * vol, L[id].pitch * (act.big and 0.86 or 1 + (step % 2) * 0.1))
	local reach = (s.range or 0) * 0.92 + (power and 1.8 or 0)
	for _, a in ipairs({ act.arc or false, act.arc2 or false }) do
		if a then FX.after(a.late or 0.025, function()
			if rootOf(char) then arc(at, look2, { radius = reach * (math.abs(a.tilt) > 35 and 0.82 or 1), lift = fp and 0 or 13, dir = a.dir, tilt = a.tilt, wide = a.wide, thin = (a.thin or 0.85) * (act.big and 1.25 or 1), dur = act.big and 0.36 or 0.26 }) end
		end) end
	end
	if act.stab then FX.after(act.big and 0.05 or 0.02, function() if rootOf(char) then sting(root.Position + dir * 1.5 + UP * (fp and -0.8 or 0.3), dir, look2, reach) end end) end
	if s.splash then
		FX.after(s.late, function() splash(char, dir, s, look2, act.huge) end)
	elseif act.big then
		FX.after(0.1, function()
			local r2 = rootOf(char)
			if not r2 then return end
			local p = r2.Position + dir * reach * 0.6
			if id == "thornsteel" then V.fling("roPetal", L.thornsteel.petal, p, 6, { size = 0.5, power = 12, fall = 18, life = 0.8, push = dir * 6 })
			elseif id == "stinger" then FX.burst(p, 9, { tex = "glow", color = L.stinger.glow, size = { { 0, 0.4 }, { 1, 0 } }, life = { 0.25, 0.55 }, speed = { 6, 18 }, drag = 4, glow = 3 })
			else V.leaves(p, id == "katana" and 5 or 4, { size = id == "katana" and 0.45 or 0.6, power = 9, push = dir * 8 }) end
			local g = id ~= "twins" and V.ground(p, 2, 9)
			if g then bits.wave(g, look2.glow, 0.5, id == "katana" and 5 or 7, 0.28, 1.6) end
		end)
	end
	if act.line then FX.after(0.09, function() if rootOf(char) then sting(root.Position + dir * 2 + UP * (fp and -0.9 or -0.3), dir, look2, s.range) end end) end
end
-- one of your blows has hit: it stops for a blink, a dull thud, a few sparks
function M.hit(char, pos, strong)
	local H = held[char]
	local h = steer[char]
	if h and V.posing(char) == h then h.freeze = os.clock() + (strong and 0.085 or 0.045) end
	local look2 = H and L[H.id] or L.sword
	sound(strong and "thud" or "knock", pos, strong and 0.5 or 0.3, strong and 1.05 or 1.15 + rand() * 0.15)
	FX.flare(pos, look2.edge, strong and 5 or 3, 0.14)
	FX.burst(pos, strong and 8 or 4, { tex = "glow", color = { look2.edge, look2.glow }, size = { { 0, strong and 0.5 or 0.34 }, { 1, 0 } }, life = { 0.18, 0.4 }, speed = { 8, strong and 26 or 18 }, drag = 5, accel = V3(0, -20, 0), glow = 3 })
end

------------------------------------------------------------ the Thornbow's bolt
local bolts = {}
local function burst(pos, normal, look2)
	V.fling("roPetal", rgb(214, 44, 84), pos + normal * 0.2, 4, { size = 0.42, power = 9, fall = 16, life = 0.7, push = normal * 5 })
	FX.burst(pos, 5, { tex = "glow", color = look2.glow, size = { { 0, 0.4 }, { 1, 0 } }, life = { 0.2, 0.4 }, speed = { 5, 14 }, drag = 5, glow = 3 })
end
function M.shot(id, char, weapon, from, dir, power)
	if bits.far(from, 320) then return end
	local look2, speed = power and GOLD or L.thornbow, Rules.Weapons.thornbow.shot.speed
	local tip = M.tip(char, 1) or from
	local off = tip - from
	if off.Magnitude > 7 then off = Vector3.zero end
	local B = { q = V.piece("wpThorn"), from = from, dir = dir, gone = 0 }
	bolts[id] = B
	local rot = CFrame.lookAt(Vector3.zero, dir, math.abs(dir.Y) > 0.98 and V3(1, 0, 0) or UP) * A(-pi / 2, 0, 0)
	local pos = tip
	local trail = FX.ribbon(function() return pos - dir * 0.8 end, 1.2, { look2.edge, look2.glow }, power and 0.9 or 0.5, 0.16, { glow = 2.4, fade = 0.2 })
	B.job = FX.run(1.2, function(_, t, dt)
		B.gone += speed * dt
		local stop = B.stop and (B.stop - from):Dot(dir)
		if stop and B.gone >= stop - 0.6 then B.job.stop = true return end
		pos = from + dir * B.gone + off * max(0, 1 - t / 0.14)
		V.put(B.q, C(pos) * rot * A(0, t * 14, 0), power and 1.35 or 1.05)
	end, function()
		bolts[id] = nil
		trail.stop = true
		if not B.stop then B.q.p:Destroy() return end
		burst(B.stop, B.normal, look2)
		sound(B.model and "thud" or "knock", B.stop, 0.34, B.model and 1.3 or 0.95)
		local body = rootOf(B.model)
		local place = C(B.stop - dir * 0.55) * rot
		local rel = body and body.CFrame:ToObjectSpace(place)
		FX.run(body and 0.9 or 1.5, function(k, t) -- it stays in there for a moment and trembles
			if rel and not body.Parent then V.put(B.q, C(0, -400, 0), 0.01) return end
			V.put(B.q, (rel and body.CFrame * rel or place) * A(rad(7) * sin(t * 60) * max(0, 1 - t * 5), 0, 0), 1.05 * (1 - FX.smooth((k - 0.75) * 4)) + 0.01)
		end, function() B.q.p:Destroy() end)
	end)
end
function M.shotEnd(id, at, normal, model)
	local B = bolts[id]
	if B then B.stop, B.normal, B.model = at, normal, model end
end

------------------------------------------------------------ the fireflies: they fly from the lantern to the enemy as long as the spell holds
local spells = {}
local function middle(model) local r = rootOf(model) return r and r.Position end
function M.wand(char, target)
	local S = spells[char]
	if S then
		if target then S.target = target return end
		S.over = true
		spells[char] = nil
		return
	end
	local root = rootOf(char)
	if not target or not root or bits.far(root.Position, 230) then return end
	S = { target = target, last = middle(target) or root.Position, flies = {}, k = 0 }
	spells[char] = S
	for i = 1, 7 do
		local q = V.piece("wpLamp", FLY[i % 2 + 1])
		q.p.Material, q.p.CastShadow = Enum.Material.Neon, false
		S.flies[i] = { q = q, u = i / 7, a = i * 2.4, s = 0.75 + rand() * 0.5 }
	end
	local from = M.tip(char, 1)
	local b = FX.beam(from, S.last, "strand", { FLY[1], FLY[2] }, 0.5, 1.1, { glow = 2, seg = 14, fade = 0.35, speed = 1.5 })
	local h = V.pose(char, Poses.Act.wand[1].pose, function(name, c)
		if name == "RightShoulder" and S.last then return V.aim(char, "Right", S.last):Lerp(c, 0.25) end
	end, true)
	h.weapon = true
	local H = held[char]
	if H then H.fp = { kind = "point", at = os.clock(), snap = 0.12, stay = 1e6 } end
	sound("rustle", root, 0.22, 1.35, 0.3)
	local job
	job = FX.run(9999, function(_, t, dt)
		S.k = clamp(S.k + dt / (S.over and -0.25 or 0.14), 0, 1)
		if S.over and S.k <= 0 or not rootOf(char) then job.stop = true return end
		local p = middle(S.target)
		if p then S.last = S.last:Lerp(p, 1 - math.exp(-18 * dt)) end
		local a = M.tip(char, 1) or S.last
		local d = S.last - a
		local bow = a + d * 0.5 + UP * min(4, d.Magnitude * 0.16) + V3(sin(t * 1.9), 0, cos(t * 2.3)) * 0.8
		local side = d.Magnitude > 0.1 and d.Unit:Cross(UP) or V3(1, 0, 0)
		b.a.CFrame, b.b.CFrame = C(a), C(S.last)
		b.a:FindFirstChildOfClass("Attachment").WorldAxis = (bow - a).Magnitude > 0.05 and (bow - a).Unit or UP
		b.b:FindFirstChildOfClass("Attachment").WorldAxis = (S.last - bow).Magnitude > 0.05 and (S.last - bow).Unit or UP
		b.beam.CurveSize0, b.beam.CurveSize1 = (bow - a).Magnitude * 0.6, (S.last - bow).Magnitude * 0.6
		b.beam.Transparency = NumberSequence.new(1 - 0.5 * S.k)
		for _, f in ipairs(S.flies) do
			f.u = (f.u + dt * 1.25 * f.s) % 1
			local u = f.u
			local at = a:Lerp(bow, u):Lerp(bow:Lerp(S.last, u), u)
			local w = sin(u * pi)
			at += (side * sin(t * 7 + f.a) + UP * cos(t * 6 + f.a)) * 0.55 * w
			V.put(f.q, C(at), 0.62 * f.s * min(1, w * 4) * S.k * (0.8 + 0.3 * sin(t * 11 + f.a)) + 0.01)
		end
	end, function()
		b.kill()
		h.stop()
		if H and H.fp and H.fp.kind == "point" then H.fp.stay = os.clock() - H.fp.at - H.fp.snap end
		for _, f in ipairs(S.flies) do f.q.p:Destroy() end
	end)
end
function M.wandTick(char, target, power)
	local p, H = middle(target), held[char]
	if H then H.flash = 1 end
	if not p or bits.far(p, 230) then return end
	FX.burst(p, power and 16 or 6, { tex = "glow", color = power and GOLD.glow or FLY, size = { { 0, power and 0.8 or 0.45 }, { 1, 0 } }, life = { 0.3, 0.6 }, speed = { 5, power and 26 or 13 }, drag = 4, accel = V3(0, 5, 0), glow = 3 })
	FX.flare(p, FLY[1], power and 7 or 2.6, 0.16)
	sound("knock", p, power and 0.4 or 0.16, power and 1 or 1.45 + rand() * 0.15)
end

------------------------------------------------------------ the mouse button of the player. busy(): may not fight now. It counts in the same way as the server, so the blow is there the moment you click
local function ray() -- the line you point along
	local cam = workspace.CurrentCamera
	local at = cam.ViewportSize / 2
	if not mouse.firstPerson() and UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter and UIS.MouseEnabled and UIS:GetLastInputType() ~= Enum.UserInputType.Gamepad1 then at = UIS:GetMouseLocation() end
	local r = cam:ViewportPointToRay(at.X, at.Y)
	return r.Origin, r.Direction
end
function M.control(char, o) -- o: dir(), color(), busy(), power()
	local action = RS:WaitForChild("Abilities"):WaitForChild("CombatAction")
	local K = { step = 0, last = -9, ready = 0, want = -9, held = false, told = 0 }
	local function near(def, model, limit) -- how far the mouse is away from somebody, or nil
		local root, me = rootOf(model), rootOf(char)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not root or not me or not hum or hum.Health <= 0 or model.Name == "KiwiBall" then return end
		if (root.Position - me.Position).Magnitude > def.range + max(root.Size.X, root.Size.Z) / 2 then return end
		local from, dir = ray()
		if (root.Position - from):Dot(dir) < 0 then return end
		local d = Rules.nearLine(from, dir, root.Position) - max(root.Size.X, root.Size.Z) / 2
		return d <= limit and d or nil
	end
	local function choose(def)
		local best, bestD
		for _, e in ipairs(Targets.getAll(char)) do
			local d = near(def, e.model, def.near)
			if d and (not bestD or d < bestD) then best, bestD = e.model, d end
		end
		return best
	end
	local function letGo()
		if K.target then K.target = nil action:FireServer("WandOff") end
	end
	function K.press() K.held, K.want = true, os.clock() end
	function K.release() K.held = false end
	function K.stop() K.held, K.want = false, -9 letGo() end
	function K.update()
		local id = Rules.of(lp)
		local def = Rules.stats(id)
		local now = os.clock()
		if K.id ~= id then letGo() K.id, K.step, K.ready, K.charges, K.want = id, 0, 0, nil, -9 end
		if o.busy() then letGo() return end
		local want = K.held or now - K.want < 0.26
		if workspace:GetServerTimeNow() < (char:GetAttribute("CoconutFists") or 0) then -- the gloves count for themselves
			letGo()
			if want and now > K.told + 0.09 then K.told = now action:FireServer("M1", o.dir(), o.color()) end
			return
		end
		if def.kind == "tick" then
			local t = def.tick
			if K.target then
				if near(t, K.target, t.keep) then K.seen = now
				elseif now - K.seen > t.grace then letGo() end
			end
			if want and now > (K.look or 0) then -- a click means whoever is next to the mouse now
				K.look = now + 0.1
				local new = (not K.target or now - K.want < 0.06) and choose(t)
				if new and new ~= K.target then K.target, K.seen, K.told = new, now, 0 K.want = -9
				elseif not new and not K.target and now - K.want < 0.06 then
					K.want = -9
					local tip = M.tip(char, 1)
					if tip then FX.burst(tip, 6, { tex = "glow", color = FLY, size = { { 0, 0.3 }, { 1, 0 } }, life = { 0.3, 0.6 }, speed = { 3, 8 }, drag = 3, glow = 3 }) end
				end
			end
			if K.target and now > K.told + 0.25 then K.told = now action:FireServer("M1", o.dir(), o.color(), K.target) end
			return
		end
		local clock = tick()
		if not want or clock < K.ready then return end
		local dir, left = o.dir(), nil
		if def.kind == "shot" then
			K.ready, K.want = clock + def.shot.cd, -9
			local me = rootOf(char)
			local aim, kind, body = mouse.aim(char)
			if kind == "body" and not mouse.firstPerson() and rootOf(body) then aim = aim:Lerp(rootOf(body).Position, 0.6) end
			local flat = me and (aim - me.Position) * FLAT
			if flat and flat.Magnitude > 1 then dir = flat.Unit end
			M.swing(char, dir, 1, id, o.power())
			action:FireServer("M1", dir, o.color(), aim)
			return
		end
		if def.kind == "charge" then
			local c = Rules.spend(def, K.charges, clock)
			if not c then return end
			K.charges, left = c, c.n
		end
		if clock - K.last > (def.rest or Rules.RESET) or K.step >= #def.steps then K.step = 1 else K.step += 1 end
		K.last, K.ready, K.want = clock, clock + def.steps[K.step].cd, -9
		M.swing(char, dir, K.step, id, o.power(), left)
		action:FireServer("M1", dir, o.color())
	end
	function K.info() -- for the button at the bottom: what it says, and how far along the pause is (0 to 1, nil: ready)
		local id = Rules.of(lp)
		local def = Rules.stats(id)
		if def.kind == "charge" then local n, part = Rules.charges(def, K.charges, tick()) return "STING " .. n, n < def.charges and part or nil end
		if def.kind == "tick" then return K.target and "LOCKED" or "SPELL" end
		if def.kind == "shot" then local left = K.ready - tick() return left > 0 and "RELOAD" or "SHOOT", left > 0 and 1 - left / def.shot.cd or nil end
		return "COMBO"
	end
	return K
end
return M
