-- BossCinema: the two kinds of film in a boss fight, both only on your own screen.
--   lock    the first ultimate of a boss: the camera takes a low angle for about three seconds. You can still move, and nothing hits you in that time
--   finish  a boss ability killed you: a short scene on its own black stage, while your real body is already on its way home. Click or press a key to skip
-- "Boss Cutscenes" in the settings turns both off.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local FX = require(RS:WaitForChild("BossFX"))
local Poses = require(RS:WaitForChild("BossPoses"))
local UI = require(RS:WaitForChild("PlantUIKit"))
local V3, rgb, A = Vector3.new, Color3.fromRGB, CFrame.Angles
local cos, sin, pi, rand = math.cos, math.sin, math.pi, math.random
local WHITE, BLACK = rgb(255, 255, 255), rgb(0, 0, 0)
local lp = Players.LocalPlayer

local Cinema = { playing = false }

------------------------------------------------------------ black bars, and everything else off the screen
local bars, hidden, core = {}, nil, nil
for i = 1, 2 do
	local f = Instance.new("Frame")
	f.BackgroundColor3, f.BorderSizePixel, f.AnchorPoint, f.Position, f.Size, f.ZIndex = BLACK, 0, Vector2.new(0, i - 1), UDim2.fromScale(0, i - 1), UDim2.fromScale(1, 0), 30
	f.Parent = FX.gui
	bars[i] = f
end
local function letterbox(h, t) for _, f in ipairs(bars) do FX.tween(f, t, { Size = UDim2.fromScale(1, h) }, Enum.EasingStyle.Cubic) end end
RunService.Heartbeat:Connect(function()
	if not hidden then return end
	for _, g in ipairs(lp.PlayerGui:GetChildren()) do -- also what comes back with a new body
		if g:IsA("ScreenGui") and g ~= FX.gui and g.Enabled then hidden[g] = true g.Enabled = false end
	end
end)
local function clean(on)
	lp:SetAttribute("InScene", on or nil)
	if on and not hidden then
		hidden, core = {}, {}
		for _, k in ipairs({ "PlayerList", "Chat", "Backpack", "Health" }) do
			local ok, was = pcall(StarterGui.GetCoreGuiEnabled, StarterGui, Enum.CoreGuiType[k])
			if ok and was then core[k] = true pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType[k], false) end
		end
	elseif not on and hidden then
		for g in pairs(hidden) do if g.Parent then g.Enabled = true end end
		for k in pairs(core) do pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType[k], true) end
		hidden, core = nil, nil
	end
end

------------------------------------------------------------ the camera lock of an ultimate
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Include
function Cinema.lock(c, centre, m)
	if Cinema.playing or not UI.getSettings().bossScenes then return end
	local char = lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or hum.Health <= 0 or (root.Position - centre).Magnitude > 72 then return end
	Cinema.playing = true
	sight.FilterDescendantsInstances = { workspace.Map.WorldGeometry }
	local away = (root.Position - centre) * V3(1, 0, 1)
	away = away.Magnitude > 1 and away.Unit or V3(0, 0, 1)
	-- low in front of the boss, on your side of the arena, sliding sideways and looking further up
	local void = c.kind == "Void"
	local function view(k)
		local e = FX.smooth(k)
		local dir = A(0, math.rad(34 - 22 * e), 0) * away
		local from = centre + dir * (void and 20 + 15 * e or 19 + 11 * e) + V3(0, void and 2.4 + 1.4 * e or 2.2 + 2.6 * e, 0)
		local look = centre + V3(0, void and 8 + 7.5 * e or 7.5 + 4 * e, 0)
		local hit = workspace:Raycast(look, from - look, sight)
		if hit then from = hit.Position + (look - from).Unit * 1.5 end
		return CFrame.lookAt(from, look) * A(0, 0, math.rad(-4 + 5 * e)), 72 - 8 * e
	end
	letterbox(0.1, 0.45)
	clean(true)
	local t0 = os.clock()
	local span = m.lock
	FX.cam = function(real, fov)
		local t = os.clock() - t0
		local w = math.min(FX.smooth(t / 0.45), FX.smooth((span - t) / 0.5))
		local cf, f = view(math.clamp(t / span, 0, 1))
		return real:Lerp(cf, w), fov + (f - fov) * w
	end
	FX.after(span - 0.5, function() letterbox(0, 0.45) end)
	FX.after(span, function() FX.cam = nil clean(false) Cinema.playing = false end)
end

------------------------------------------------------------ the scene when it kills you
local air = nil
local function space(on) -- no weather, no haze, no sunshine up on the stage
	local L = game:GetService("Lighting")
	if on and not air then
		air = {}
		for _, e in ipairs(L:GetChildren()) do
			if e:IsA("Atmosphere") then air[e] = "out" e.Parent = nil
			elseif (e:IsA("ColorCorrectionEffect") or e:IsA("SunRaysEffect")) and e.Name ~= "BossGrade" and e.Enabled then air[e] = "off" e.Enabled = false end
		end
	elseif not on and air then
		for e, how in pairs(air) do if how == "out" then e.Parent = L else e.Enabled = true end end
		air = nil
	end
end
local dolls = {}
local function copy(model)
	if not model then return end
	local was = model.Archivable
	model.Archivable = true
	local q = model:Clone()
	model.Archivable = was
	if not q then return end
	for _, d in ipairs(q:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("BillboardGui") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Light") or d:IsA("Highlight") or d:IsA("ForceField") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery, d.LocalTransparencyModifier = false, false, false, false, 0
		end
	end
	return q
end
local warm = {}
function Cinema.prepare(boss) -- copies made while everybody is in one piece
	local kindOf = boss and boss.Parent and boss:GetAttribute("BossKind")
	if kindOf and not warm[kindOf] then -- a tiny buried sky, so that the big one is drawn from the first frame
		warm[kindOf] = FX.mesh(kindOf == "Ice" and "skyIce" or "skyVoid", boss:GetPivot() * CFrame.new(0, -40, 0), 0.05, nil, true)
	end
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then dolls.me = copy(char) end
	if boss and boss.Parent and boss:GetAttribute("BossKind") then dolls[boss:GetAttribute("BossKind")] = copy(boss) end
end

local function rim(model, color, fill, solid) -- a dark figure with light around it
	local h = Instance.new("Highlight")
	h.FillColor, h.FillTransparency, h.OutlineColor, h.OutlineTransparency, h.DepthMode = fill or rgb(4, 3, 10), solid or 0.06, color, 0, Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = model
	return h
end

function Cinema.finish(kind, boss)
	if not UI.getSettings().bossScenes then return end
	if not dolls.me or not dolls[kind] then Cinema.prepare(boss) end
	if not dolls.me or not dolls[kind] then return end
	if Cinema.playing then FX.cam = nil end
	Cinema.playing = true
	local victim, beast = dolls.me, dolls[kind]
	dolls.me, dolls[kind] = nil, nil
	local ICE = kind == "Ice"
	local main, pale = ICE and rgb(110, 210, 255) or rgb(176, 84, 255), ICE and rgb(222, 247, 255) or rgb(236, 214, 255)
	local O = V3(0, 1500, 0) -- the stage, high above everything
	local made, jobs, alive, cleanup = {}, {}, true, nil
	local gone = {} -- pictures on the screen that must go when the scene is skipped
	local function make(fn) -- everything made in here belongs to the scene
		if not alive then return end
		FX.track = made
		local ok, a, b = pcall(fn)
		FX.track = nil
		if not ok then -- never leave anybody stuck in a broken scene
			warn("BossCinema: " .. tostring(a))
			FX.after(0, function() cleanup() end)
		end
		return a, b
	end
	local function run(dur, fn, done) local j = FX.run(dur, fn, done) jobs[#jobs + 1] = j return j end
	local function at(t, fn) FX.after(t, function() if alive then make(fn) end end) end
	local function kill(...) for _, p in ipairs({ ... }) do if typeof(p) == "Instance" then p:Destroy() else p.kill() end end end

	------------------------------------------------ in the real world: one hard frame, then the cut
	clean(true)
	letterbox(0.115, 0.2)
	FX.sound("impact", nil, 0.9, 0.9)
	FX.tone(0.05, { sat = -1, contrast = 1.2, tint = pale })
	local rush = FX.overlay("rush", WHITE, 0.05, 6)
	rush.Size = UDim2.fromScale(1.2, 1.2)
	FX.tween(rush, 0.3, { Size = UDim2.fromScale(1.7, 1.7), Rotation = 14 })
	FX.shake(1)

	local CUT = 0.32
	local skip = Instance.new("TextLabel")
	skip.BackgroundTransparency, skip.AnchorPoint, skip.Position, skip.Size, skip.ZIndex = 1, Vector2.new(1, 1), UDim2.new(1, -18, 1, -14), UDim2.fromOffset(220, 22), 40
	skip.Font, skip.TextSize, skip.TextColor3, skip.Text, skip.TextXAlignment, skip.TextTransparency = UI.FontDisplay, 15, rgb(190, 190, 205), UIS.TouchEnabled and "Tap to skip" or "SPACE to skip", Enum.TextXAlignment.Right, 0.35

	local shot = nil -- camera of the running shot: function(seconds) -> CFrame, field of view
	local shotAt = os.clock()
	local function cut(fn) shot, shotAt = fn, os.clock() end
	local function look(from, to, roll) return CFrame.lookAt(O + from, O + to) * A(0, 0, math.rad(roll or 0)) end

	function cleanup(fade)
		if not alive then return end
		alive = false
		FX.cam = nil
		for _, j in ipairs(jobs) do j.stop, j.done = true, nil end
		for _, p in ipairs(made) do p:Destroy() end
		for _, g in pairs(gone) do g:Destroy() end
		victim:Destroy() beast:Destroy() rush:Destroy() skip:Destroy()
		letterbox(0, 0.4)
		space(false)
		clean(false)
		FX.tone(0.5)
		FX.flash(ICE and rgb(230, 247, 255) or WHITE, 0.7, fade or 0.25)
		Cinema.playing = false
		Cinema.prepare(boss)
	end

	local function start()
		if not alive then return end
		rush.ImageTransparency = 1
		space(true)
		FX.flash(BLACK, 0.4, 0)
		skip.Parent = FX.gui
		FX.tone(0.05, { contrast = 0.08, sat = ICE and -0.05 or 0.15 })
		FX.cam = function(real, fov)
			if not shot then return real, fov end
			return shot(os.clock() - shotAt)
		end
		local cast = Instance.new("Model")
		cast.Name = "Scene"
		cast.Parent = FX.folder
		made[#made + 1] = cast
		-- the two of them
		local vr, br = victim:FindFirstChild("HumanoidRootPart"), beast:FindFirstChild("HumanoidRootPart")
		vr.Anchored, br.Anchored = true, true
		local vh = victim:FindFirstChildOfClass("Humanoid")
		vh.DisplayDistanceType, vh.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
		vh.EvaluateStateMachine = false
		victim.Parent, beast.Parent = cast, cast
		local lights = Instance.new("Model")
		lights.Name = "Lights"
		lights.Parent = cast
		for _, n in ipairs({ "mkEyes", "mkCore", "mkHalo", "coEyes", "coCore" }) do -- what glows burns through the shadow
			local p = beast:FindFirstChild(n)
			if p then p.Parent = lights end
		end
		local vRim, bRim = rim(victim, pale), rim(beast, main, rgb(4, 3, 10), 0.12)
		local an = vh:FindFirstChildOfClass("Animator") or Instance.new("Animator", vh)
		local track
		pcall(function()
			local a = Instance.new("Animation")
			a.AnimationId = vh.RigType == Enum.HumanoidRigType.R15 and "rbxassetid://507767968" or "rbxassetid://180436148" -- falling
			track = an:LoadAnimation(a)
			track.Priority = Enum.AnimationPriority.Action4
			track:Play(0)
			track:AdjustSpeed(0.35)
		end)
		local joints = {}
		for _, j in ipairs(beast:GetDescendants()) do if j:IsA("Motor6D") then joints[j.Name] = { j, j:GetAttribute("Base") or j.C0 } end end
		local scale, foot = beast:GetAttribute("MobScale") or 2.1, beast:GetAttribute("FootDrop") or 7
		local spin = 0
		local function act(name, t, dt)
			local p, fast = Poses.pose(kind, os.clock(), 0, name, t, 9, scale)
			spin += (0.4 + fast) * (dt or 0)
			if not ICE then p.HaloJoint = (p.HaloJoint or CFrame.identity) * A(0, 0, spin) end
			for n, q in pairs(p) do local j = joints[n] if j then j[1].C0 = j[2] * q end end
		end
		local function stand(p, dir) br.CFrame = CFrame.lookAt(O + p + V3(0, foot, 0), O + p + V3(0, foot, 0) + dir) end
		local function float(p, rot) vr.CFrame = CFrame.new(O + p) * rot end

		-- the stage: black sky with a thin line of light, mirror-dark floor, stars
		local sky = FX.mesh(ICE and "skyIce" or "skyVoid", CFrame.new(O), 9, nil, true)
		local floor = FX.part(V3(1700, 1, 1700), CFrame.new(O - V3(0, 0.6, 0)), ICE and rgb(6, 14, 28) or rgb(4, 3, 9), false)
		floor.Material, floor.Reflectance = Enum.Material.SmoothPlastic, 0
		local dust = FX.part(V3(130, 60, 130), O + V3(0, 26, 0), WHITE, false, nil, 1)
		FX.emitter(dust, { tex = ICE and "flake" or "glow", color = pale, size = { { 0, 0 }, { 0.3, ICE and 0.6 or 0.35 }, { 1, 0 } }, life = { 2, 4 }, speed = { 0.4, 2 }, rate = 160, shape = "Box", glow = 3, spin = { -50, 50 } }):Emit(260)
		local stars = FX.part(V3(10, 10, 10), O + V3(0, 40, 0), WHITE, false, nil, 1)
		FX.emitter(stars, { tex = "glow", color = { WHITE, pale }, size = { 3.4, 3.4 }, fade = { { 0, 1 }, { 0.1, 0.1 }, { 1, 0.2 } }, life = { 9, 9 }, speed = { 0, 0 }, shape = "Sphere", surface = true, glow = 3 })
		stars.Size = V3(620, 620, 620)
		stars:FindFirstChildOfClass("ParticleEmitter"):Emit(190)
		if ICE then Cinema.ice(O, V3(0, 0, 0), { make = make, run = run, at = at, cut = cut, look = look, act = act, stand = stand, float = float, main = main, pale = pale, victim = victim, beast = beast, joints = joints, vRim = vRim, bRim = bRim, track = track, cleanup = function(f) cleanup(f) end, kill = kill, floor = floor })
		else Cinema.void(O, V3(0, 0, 0), { trashGui = gone, lights = lights, make = make, run = run, at = at, cut = cut, look = look, act = act, stand = stand, float = float, main = main, pale = pale, victim = victim, beast = beast, joints = joints, vRim = vRim, bRim = bRim, track = track, cleanup = function(f) cleanup(f) end, kill = kill, floor = floor }) end
	end
	FX.after(CUT, function() make(start) end)
	FX.after(CUT + 0.9, function() -- not by clicking: everybody is still clicking from the fight
		local con
		con = UIS.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.Return or i.KeyCode == Enum.KeyCode.ButtonA then con:Disconnect() cleanup() end
		end)
		FX.after(9, function() con:Disconnect() end)
	end)
	FX.after(11, function() cleanup() end) -- whatever happens, the game comes back
end

------------------------------------------------------------ Malakor: he pours you out into his black hole
function Cinema.void(O, _, s)
	local cut, look, run, at = s.cut, s.look, s.run, s.at
	local you, him = V3(-9, 9, 0), V3(13, 0, 0)
	FX.sound("drone", nil, 0.9, 0.7, 6) FX.sound("swell", nil, 0.7, 1.1, 5)
	s.stand(him, V3(-1, 0, 0))
	-- the ink of part 3 is hung up now, almost invisible, so that it is there on its first frame
	local ink, ink2 = FX.overlay("ink", BLACK, 0.99, 6), FX.overlay("ink", WHITE, 0.99, 7)
	for _, i in ipairs({ ink, ink2 }) do
		i.SizeConstraint = Enum.SizeConstraint.RelativeXX
		i.Size = UDim2.fromScale(2.6, 2.6)
		Instance.new("UICorner", i).CornerRadius = UDim.new(0.5, 0) -- round, so no corners show while it shrinks
		FX.gone(i, 6)
	end

	-- 1: from the side. Your light streams out of you into his hand, and the hand is full of stars
	local size = workspace.CurrentCamera.ViewportSize
	local far = math.clamp(1.55 / (size.X / math.max(1, size.Y)), 1, 2) -- narrow screens stand further back
	s.trashGui.ink, s.trashGui.ink2 = ink, ink2
	cut(function(t) return s.look(V3(1.6 - t * 1.2, 5 + t * 0.3, (35 - t * 2.6) * far), V3(1.6, 10.6, 0), -3 + t * 2), 46 end)
	local chest = O + you + V3(0, 0.6, 0)
	local palm = O + him + V3(-6.5, 11.5, 0)
	local cone = FX.part(V3(1.6, 2.2, 1.6), CFrame.lookAt(chest, palm), WHITE, false, nil, 1)
	local blue = rgb(70, 120, 255)
	local e1 = FX.emitter(cone, { tex = "smoke", color = { rgb(70, 130, 255), rgb(24, 60, 230), rgb(70, 16, 170) }, size = { { 0, 0.8 }, { 0.5, 4 }, { 1, 1.6 } }, fade = { { 0, 0.5 }, { 0.6, 0.72 }, { 1, 1 } }, life = { 0.8, 1.1 }, speed = { 15, 20 }, spread = 11, face = Enum.NormalId.Front, rate = 60, spin = { -80, 80 }, glow = 1.1 })
	local e2 = FX.emitter(cone, { tex = "glow", color = { WHITE, s.pale }, size = { { 0, 0.15 }, { 0.6, 0.45 }, { 1, 0 } }, life = { 0.7, 1.2 }, speed = { 13, 24 }, spread = 12, face = Enum.NormalId.Front, rate = 200, glow = 3, z = 1 })
	local e3 = FX.emitter(cone, { tex = "flare", color = { WHITE, s.pale }, size = { { 0, 0 }, { 0.5, 1.8 }, { 1, 0 } }, life = { 0.6, 1 }, speed = { 12, 20 }, spread = 11, face = Enum.NormalId.Front, rate = 9, glow = 4 })
	local e4 = FX.emitter(cone, { tex = "streak", color = { WHITE, blue }, size = { 0.9, 0.3 }, squash = 4, life = { 0.4, 0.7 }, speed = { 30, 40 }, spread = 8, face = Enum.NormalId.Front, rate = 26, orient = "VelocityParallel", straight = true, glow = 3 })
	for _, e in ipairs({ e1, e2, e3, e4 }) do e:Emit(math.floor(e.Rate * 0.3)) end
	local ball = FX.ball(0.2, palm, BLACK)
	local ballDisc = FX.disc("disc", CFrame.new(palm) * A(0.5, 0, 0.35), 0.2, WHITE, { glow = 3.4, both = true })
	local ballLens = FX.disc("disc", CFrame.new(palm) * A(pi / 2, 0, 0), 0.2, WHITE, { glow = 2.6, both = true, fade = 0.15 })
	local lamp = Instance.new("PointLight", ball)
	lamp.Color, lamp.Range, lamp.Brightness = s.main, 40, 4
	run(1.95, function(k, t, dt)
		s.act("Rifts", 0.45, dt)
		s.float(you + V3(-t * 0.5, sin(t * 2) * 0.3 + t * 0.7, 0), A(0, -pi / 2, 0) * A(math.rad(-34 - 26 * k), 0, math.rad(8 * sin(t * 3))))
		local arm = s.beast:FindFirstChild("Right Arm")
		local p = arm and (arm.CFrame * CFrame.new(0, -7.6, -1)).Position or palm
		local q = 2.6 * FX.back(math.min(1, t / 0.7)) + 0.06 * sin(t * 40)
		ball.Size, ball.CFrame = V3(q, q, q), CFrame.new(p)
		ballDisc.part.CFrame, ballLens.part.CFrame = CFrame.new(p) * A(0.5, 0, 0.35), CFrame.new(p) * A(pi / 2, 0, 0)
		ballDisc.set(q * 4, nil, t * 400) ballLens.set(q * 2.5, nil, -t * 300)
		cone.CFrame = CFrame.lookAt(s.victim.HumanoidRootPart.Position + V3(0.8, 0.6, 0), p)
	end, function() s.kill(cone, ball, ballDisc, ballLens) end)

	-- 2: from below, behind him. The hole opens over the horizon and the whole sky turns around it
	local hole = V3(0, 63, -70)
	at(1.95, function()
		FX.sound("impact", nil, 0.9, 0.7) FX.sound("roar2", nil, 0.6, 0.55)
		FX.shake(0.7)
		s.stand(V3(0, 0, 12), V3(0, 0, -1))
		cut(function(t) return s.look(V3(-6 + t * 2.2, 2.2, 54 - t * 2.2), V3(0, 21 + t * 1.6, -12), 5 - t * 4), 64 + t * 3 end)
		local P = O + hole
		local black = FX.ball(1, P, BLACK)
		local facing = function(p) return CFrame.lookAt(p, workspace.CurrentCamera.CFrame.Position) * A(pi / 2, 0, 0) end
		local disc = FX.disc("disc", CFrame.new(P) * A(math.rad(20), 0, math.rad(-14)), 1, WHITE, { glow = 4, both = true })
		local lens = FX.disc("disc", facing(P), 1, WHITE, { glow = 3, both = true })
		local gal = FX.disc("galaxy", facing(P + V3(0, 0, -16)), 1, rgb(205, 190, 255), { glow = 2.4, both = true, fade = 0.1 })
		local gal2 = FX.disc("galaxy", facing(P + V3(0, 0, -20)), 1, rgb(110, 140, 255), { glow = 1.6, both = true, fade = 0.35 })
		local halo = FX.disc("glow", facing(P + V3(0, 0, -24)), 1, s.main, { glow = 1.6, both = true, fade = 0.3 })
		local span = 2.55
		for i = 0, 8 do -- star trails bent into circles
			FX.ribbon(function(t) local r, a = 26 + i * 6.5 - t * 3, i * 2.4 + t * (2.2 - i * 0.13) return P + V3(cos(a) * r, sin(a) * r * 0.92, -6 + i) end, span, i % 2 == 0 and { WHITE, s.main } or { s.pale, rgb(80, 110, 255) }, 0.5 + i % 3 * 0.35, 0.65, { glow = 4 })
		end
		local suck = FX.part(V3(90, 50, 40), O + V3(0, 14, 6), WHITE, false, nil, 1)
		FX.emitter(suck, { tex = "streak", color = { WHITE, s.main }, size = { { 0, 0 }, { 0.4, 1.5 }, { 1, 0 } }, squash = 4, life = { 0.8, 1.4 }, speed = { 2, 4 }, accel = (hole - V3(0, 14, 6)).Unit * 60, rate = 120, orient = "VelocityParallel", straight = true, shape = "Box", glow = 4 })
		for i = 1, 16 do
			local a, r, sz = rand() * 6.28, 10 + rand() * 26, 0.6 + rand() * 1.8
			local rock = FX.mesh("debris", CFrame.new(O), sz, rgb(20, 14, 30))
			run(span, function(k, t) FX.place(rock, CFrame.new((O + V3(cos(a) * r, 1 + t * (4 + i % 5 * 2), sin(a) * r - 6)):Lerp(P, FX.inn(k) * 0.8)) * A(t * 2 + i, t, 0), sz * (1 - k ^ 4)) end, function() rock:Destroy() end)
		end
		local thread = FX.beam(O, P, "ribbon", { WHITE, s.main }, 1.2, 5, { glow = 4, speed = 5, fade = { 0.1, 0.4 } })
		s.vRim.OutlineColor = WHITE
		run(span, function(k, t, dt)
			s.act("EventHorizon", 2 + t * 0.6, dt)
			local g = FX.back(math.min(1, t / 0.5)) * (1 + 0.35 * k)
			local q = 15 * g
			black.Size = V3(q, q, q)
			disc.set(q * 4.6, nil, t * 220) lens.set(q * 2.4, nil, -t * 150) gal.set(q * 8, nil, -t * 34) gal2.set(q * 11, nil, -t * 18) halo.set(q * 9)
			local e = FX.inn(math.clamp((t - 0.35) / (span - 0.45), 0, 1))
			local from = V3(4, 13, -2)
			local p = from:Lerp(hole, e) + V3(cos(t * 5), sin(t * 5), 0) * 3 * (1 - e)
			s.float(p, A(t * 2.4, t * 1.4, t * 3.1))
			thread.a.Position = O + p
		end, function() thread.kill() s.kill(black, disc, lens, gal, gal2, halo, suck) end)
	end)

	-- 3: right at the hole. White turns to black and all of it rushes into one point
	at(4.5, function()
		FX.sound("reverse", nil, 1, 0.9)
		FX.tone(0.04, { sat = -1, contrast = 1.4 })
		local P = O + hole
		cut(function(t) return CFrame.lookAt(P + V3(0, 0, 60 - 40 * FX.inn(math.min(1, t / 0.75))), P) * A(0, 0, t * 1.4), 70 + 34 * math.min(1, t / 0.75) end)
		s.beast.Parent, s.lights.Parent = nil, nil
		local paper = Instance.new("Frame")
		paper.Size, paper.BackgroundColor3, paper.BorderSizePixel, paper.ZIndex = UDim2.fromScale(1, 1), WHITE, 0, 5
		paper.Parent = FX.gui
		ink.ImageTransparency = 0
		run(0.8, function(k)
			local e = FX.inn(k)
			local z = 2.6 - 2.5 * e
			ink.Size, ink.Rotation = UDim2.fromScale(z, z), k * 250
			ink2.Size, ink2.Rotation = UDim2.fromScale(z * 1.5, z * 1.5), -k * 330
			ink2.ImageTransparency = 1 - k * 0.8
			paper.BackgroundColor3 = k < 0.34 and WHITE or BLACK -- one single turn, no flicker
			ink.ImageColor3 = k < 0.34 and BLACK or WHITE
			ink.ImageTransparency = math.max(0, k - 0.85) / 0.15
		end, function() paper:Destroy() ink:Destroy() ink2:Destroy() end)
		s.trashGui.paper = paper
	end)

	-- 4: silence, then the burst
	at(5.3, function()
		FX.tone(0.05, { contrast = 0.1, sat = 0.1 })
		local P = O + hole
		cut(function(t) return CFrame.lookAt(P + V3(0, 0, 90 + t * 26), P) * A(0, 0, math.rad(-6 + t * 8)), 74 end)
		local dot = FX.ball(1.2, P, WHITE)
		at(0.28, function()
			FX.sound("boom", nil, 1, 0.6) FX.sound("impact", nil, 1, 0.8)
			FX.shake(1.1)
			FX.flash(WHITE, 0.6, 0.15)
			local star, g1 = FX.disc("flare", CFrame.new(P) * A(pi / 2, 0, 0), 1, WHITE, { glow = 6, both = true }), FX.disc("galaxy", CFrame.new(P + V3(0, 0, -3)) * A(pi / 2 - 0.5, 0, 0.3), 1, WHITE, { glow = 4, both = true })
			local r1, r2 = FX.disc("ring", CFrame.new(P) * A(pi / 2 - 0.5, 0, 0.3), 1, s.pale, { glow = 5, both = true }), FX.disc("ring", CFrame.new(P) * A(pi / 2, 0, 0), 1, s.main, { glow = 4, both = true })
			FX.burst(P, 170, { tex = "glow", color = { WHITE, s.main }, size = { { 0, 2.4 }, { 1, 0 } }, life = { 0.8, 1.8 }, speed = { 30, 130 }, drag = 1.6, glow = 5 })
			FX.burst(P, 70, { tex = "streak", color = { WHITE, s.pale }, size = { 5, 1 }, squash = 4, life = { 0.5, 1.1 }, speed = { 90, 190 }, orient = "VelocityParallel", straight = true, glow = 5 })
			run(1.4, function(k, t)
				local e = FX.out(k)
				star.set(20 + 130 * e, k, t * 20) g1.set(10 + 190 * e, k ^ 2, t * 120) r1.set(260 * e + 1, k) r2.set(180 * e + 1, k)
				dot.Size = V3(1, 1, 1) * (1.2 + 26 * e * (1 - k))
				dot.Transparency = k
			end)
			FX.title("CONSUMED", "Malakor drinks another star", s.main, 1.9, 0.5)
		end)
	end)
	at(7.2, function() s.lights:Destroy() s.cleanup(0) end)
end

------------------------------------------------------------ the Colossus: frozen, lifted up, shattered
function Cinema.ice(O, _, s)
	local cut, run, at = s.cut, s.run, s.at
	local you = V3(0, 4.6, 0)
	FX.sound("freeze", nil, 1, 0.8) FX.sound("swell", nil, 0.7, 1.2, 4)
	s.stand(V3(3, 0, -46), V3(0, 0, 1))
	local tomb = FX.mesh("iceTomb", CFrame.new(O + you), 0.01, rgb(150, 220, 255), false, 0.45)
	local feet = {}
	-- 1: close and low. Ice climbs up on you while something heavy comes nearer
	cut(function(t) return s.look(V3(-6.5 + t * 1.1, 2.0 + t * 0.5, 11.5 - t * 0.3), V3(0.4, 5.2, -4), -4 + t * 1.6), 52 end)
	local back = FX.disc("sigil", CFrame.new(O + V3(0, 26, -120)) * A(pi / 2, 0, 0), 1, s.main, { glow = 2, both = true })
	local aura = FX.disc("galaxy", CFrame.new(O + V3(0, 26, -126)) * A(pi / 2, 0, 0), 1, rgb(130, 215, 255), { glow = 1.8, both = true })
	local lift = 0
	local bigT = 0
	run(5.2, function(_, t) bigT = t back.set(20 + 118 * FX.out(math.min(1, t / 2.6)), 0.25, t * 16) aura.set(40 + 190 * FX.out(math.min(1, t / 2.6)), 0.2, -t * 12) end)
	local breath = FX.anchor(O + you)
	FX.emitter(breath, { tex = "smoke", color = s.pale, size = { 1.6, 4 }, fade = { 0.65, 1 }, life = { 0.8, 1.4 }, speed = { 1, 4 }, rate = 22, add = 0.5, glow = 1 })
	FX.emitter(breath, { tex = "flake", color = WHITE, size = { 0.5, 0.2 }, life = { 0.6, 1.4 }, speed = { 3, 9 }, rate = 50, spin = { -150, 150 }, glow = 3 })
	for i = 1, 7 do -- spikes close in around the feet
		at(0.15 + i * 0.16, function()
			local a = pi + i / 7.5 * pi * 1.25 - 0.5 -- behind and beside, the front stays open for the camera
			local p = O + V3(cos(a) * 4.8, 0, sin(a) * 4.8)
			local m, sz = FX.mesh("iceSpike", CFrame.new(p), 0.01), 0.24 + i % 3 * 0.09
			feet[#feet + 1] = m
			run(0.2, function(k) FX.place(m, CFrame.new(p - V3(0, 9 * sz * (1 - FX.back(k)), 0)) * A(0, -a, 0) * A(0, 0, math.rad(20)), sz) end)
		end)
	end
	run(1.9, function(k, t, dt)
		s.float(you, A(0, pi + 0.5, 0) * A(math.rad(-10 - 8 * k), 0, 0))
		if s.track then s.track:AdjustSpeed(0.35 * (1 - k)) end
		FX.place(tomb, CFrame.new(O + you + V3(0, -4 * (1 - FX.out(k)), 0)), V3(1.15, math.max(0.02, FX.out(k)) * 1.1, 1.15) * (0.9 + 0.1 * k))
		s.vRim.FillColor, s.vRim.FillTransparency = rgb(4, 3, 10):Lerp(rgb(40, 120, 200), k), 0.06 + 0.4 * k -- the cold gets into you
		local z = -46 + 30 * k -- it walks up
		s.stand(V3(3 * (1 - k), 0, z), V3(0, 0, 1))
		local p = Poses.base("Ice", t * 1.25, 9, s.beast:GetAttribute("MobScale") or 2.05)
		for n, q in pairs(p) do local j = s.joints[n] if j then j[1].C0 = j[2] * q end end
	end)
	for i = 1, 3 do at(i * 0.55, function() FX.shake(0.45) FX.sound("boom2", nil, 0.5 + i * 0.12, 0.8) end) end

	-- 2: from your feet up. The fist rises in front of the great snowflake
	at(1.9, function()
		FX.sound("roar", nil, 0.8, 0.65)
		s.stand(V3(0, 0, -13), V3(0, 0, 1))
		cut(function(t) return s.look(V3(5.5 - t * 1.4, 1.3, 15 + t * 0.8), V3(-0.4, 9.5 + t * 1.2, -10), 6 - t * 5), 66 - t * 5 end)
		s.vRim.FillTransparency = 0.35
		local glow = FX.anchor(O)
		FX.emitter(glow, { tex = "streak", color = { WHITE, s.main }, size = { 0.3, 1.5 }, squash = 3, life = { 0.3, 0.45 }, speed = { 26, 32 }, shape = "Sphere", surface = true, inward = true, rate = 150, orient = "VelocityParallel", straight = true, glow = 4 })
		glow.Size = V3(20, 20, 20)
		local star = FX.anchor(O)
		FX.emitter(star, { tex = "flare", color = s.pale, size = { 6, 8 }, life = { 0.1, 0.1 }, rate = 30, locked = true, fade = 0.2, glow = 4 })
		run(1.35, function(k, t, dt)
			s.act("Glacier", 0.1 + 0.7 * math.min(1, t / 0.9), dt)
			local arm = s.beast:FindFirstChild("Right Arm")
			if arm then local p = (arm.CFrame * CFrame.new(0, -4.5, 0)).Position glow.Position, star.Position = p, p end
			FX.shake(0.12 + 0.2 * k)
		end, function() s.kill(glow, star) end)
	end)

	-- 3: the blow. One frozen drawing, then slow motion
	at(3.25, function()
		s.act("Glacier", 0.9, 0)
		cut(function(t) return s.look(V3(9, 4.5, 9 + t * 4), V3(0, 5, -3), 8), 58 end)
		FX.tone(0.03, { sat = -1, contrast = 1.5, tint = rgb(210, 240, 255) })
		FX.sound("impact", nil, 1, 0.9)
		local r = FX.overlay("rush", WHITE, 0, 6)
		r.Size = UDim2.fromScale(1.5, 1.5)
		local f = FX.overlay("flare", WHITE, 0, 7)
		f.SizeConstraint = Enum.SizeConstraint.RelativeXX
		run(0.24, function(k) r.Size, r.Rotation = UDim2.fromScale(1.5 - 0.3 * k, 1.5 - 0.3 * k), k * 8 f.Size = UDim2.fromScale(0.5 + 1.6 * k, 0.5 + 1.6 * k) end, function() r:Destroy() f:Destroy() end)
	end)
	at(3.49, function()
		FX.tone(0.5, { contrast = 0.12, sat = 0 })
		FX.sound("boom", nil, 1, 0.8) FX.sound("shatter", nil, 1, 0.75) FX.sound("shatter", nil, 0.8, 0.5)
		FX.shake(1.2)
		FX.flash(rgb(200, 232, 255), 0.35, 0.4)
		s.kill(tomb, breath)
		s.victim.Parent = nil
		for _, m in ipairs(feet) do m:Destroy() end
		cut(function(t) return s.look(V3(9 + t * 1.5, 4.5 + t * 2.4, 13 + t * 2.2), V3(0, 6 + t * 1.4, -2), 8 - t * 7), 62 end)
		local slow = function(t) return t < 0.12 and 1.7 or 0.16 + 0.1 * t end -- bursts, then almost hangs in the air
		FX.shatter(O + you, 46, { size = 1.5, power = 40, up = 0.25, fall = 9, life = 2.3, color = rgb(205, 240, 255), from = 1.5, slow = slow })
		FX.shatter(O + you, 16, { mesh = "iceShard", size = 0.42, power = 34, up = 0.25, fall = 9, life = 2.3, from = 1.5, slow = slow })
		FX.shatter(O + you, 30, { size = 0.5, power = 60, up = 0.25, fall = 9, life = 2.3, neon = true, color = s.main, from = 1.5, slow = slow })
		local r1, r2, g = FX.disc("ring", CFrame.new(O + you), 1, s.pale, { glow = 5, both = true }), FX.disc("ring", CFrame.new(O + you) * A(1.1, 0, 0.4), 1, s.main, { glow = 4, both = true }), FX.disc("flare", CFrame.new(O + you), 1, s.pale, { glow = 2.4, both = true })
		local crack = FX.mesh("crack", CFrame.new(O + V3(0, 0.05, 0)), 2.6, s.main, true)
		run(1.9, function(k)
			local e = FX.out(k)
			r1.set(90 * e + 1, k) r2.set(64 * e + 1, k) g.set(40 * e + 1, math.min(1, k * 2))
			g.part.CFrame = CFrame.lookAt(O + you, workspace.CurrentCamera.CFrame.Position) * A(pi / 2, 0, 0)
			crack.Transparency = k ^ 2
		end)
		FX.burst(O + you, 120, { tex = "glow", color = { WHITE, s.main }, size = { { 0, 0.5 }, { 1, 0 } }, life = { 1, 2.2 }, speed = { 14, 70 }, drag = 4, glow = 4 })
		FX.burst(O + you, 34, { tex = "flake", color = WHITE, size = { 1.1, 0.4 }, life = { 1.4, 2.4 }, speed = { 8, 44 }, drag = 4, spin = { -200, 200 }, glow = 3 })
		FX.burst(O + you, 12, { tex = "smoke", color = s.main, size = { 4, 12 }, fade = { 0.72, 1 }, life = { 0.8, 1.5 }, speed = { 14, 34 }, drag = 3, add = 0.4, glow = 0.8 })
		run(1.9, function(_, t, dt) s.act("Glacier", 0.9 + math.min(0.5, t * 0.3), dt) end)
		at(0.35, function() FX.title("SHATTERED", "The Colossus keeps the pieces", s.main, 1.7, 0.24) end)
	end)
	at(5.5, function() s.cleanup(0.05) end)
end
return Cinema
