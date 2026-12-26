-- BossCinema: the films in a boss fight, all of them only on your own screen.
--   lock    the first ultimate of a boss: the camera takes a low angle for about three seconds. You can still move, and nothing hits you in that time
--   finish  a boss ability killed you: a scene on its own dark stage, while your real body is already on its way home
--   slay    you killed a boss: the same stage, and this time it is your scene. The server keeps you safe and holds the pollen back until it is over
-- The long scenes are in BossFilms. SPACE or a tap skips them, "Boss Cutscenes" in the settings turns all of it off.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CAS = game:GetService("ContextActionService")
local FX = require(RS:WaitForChild("BossFX"))
local Poses = require(RS:WaitForChild("BossPoses"))
local Stage = require(RS:WaitForChild("BossStage"))
local Films = require(RS:WaitForChild("BossFilms"))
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

------------------------------------------------------------ the long scenes (BossFilms)
local pace = 1 / 60 -- how long a frame takes on this machine
RunService.RenderStepped:Connect(function(dt) pace += (math.min(dt, 0.2) - pace) * 0.02 end)
local function slowMachine()
	local ok, level = pcall(function() return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value end)
	return pace > 1 / 38 or ok and level > 0 and level <= 3
end
local HOLD = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.F, Enum.KeyCode.R, Enum.KeyCode.Space, Enum.UserInputType.MouseButton1, Enum.UserInputType.MouseButton2, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonL2, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonA }
local function hands(off) -- nobody fights or walks blind while the film runs
	local controls
	pcall(function() controls = require(lp.PlayerScripts.PlayerModule):GetControls() end)
	if off then
		if controls then controls:Disable() end
		CAS:BindActionAtPriority("BossFilm", function() return Enum.ContextActionResult.Sink end, false, 4000, table.unpack(HOLD))
	else
		CAS:UnbindAction("BossFilm")
		if controls then controls:Enable() end
	end
end
-- o: rims { me, foe }, tint, ability, done
local function film(name, kind, boss, o)
	if not dolls.me or not dolls[kind] then Cinema.prepare(boss) end
	if not dolls.me or not dolls[kind] then return false end
	Cinema.playing = true
	local me, beast = dolls.me, dolls[kind]
	dolls.me, dolls[kind] = nil, nil
	for _, t in ipairs(me:GetChildren()) do if t:IsA("Tool") then t:Destroy() end end -- empty hands
	local ICE = kind == "Ice"
	local O = V3(0, 1500, 0)
	local made, scope, alive, step, S, length = {}, { jobs = {} }, true, nil, nil, 0
	local t, begun = 0, false

	-- in the real world: one hard frame, then the stage
	clean(true)
	hands(true)
	letterbox(0.115, 0.2)
	FX.sound("impact", nil, 0.9, 0.9)
	FX.tone(0.05, { sat = -1, contrast = 1.2, tint = o.rims[1] })
	local rush = FX.overlay("rush", WHITE, 0.05, 6)
	rush.Size = UDim2.fromScale(1.2, 1.2)
	FX.tween(rush, 0.35, { Size = UDim2.fromScale(1.75, 1.75), Rotation = 14 })
	FX.shake(1)
	local skip = Instance.new("TextLabel")
	skip.BackgroundTransparency, skip.AnchorPoint, skip.Position, skip.Size, skip.ZIndex = 1, Vector2.new(1, 1), UDim2.new(1, -18, 1, -14), UDim2.fromOffset(220, 22), 40
	skip.Font, skip.TextSize, skip.TextColor3, skip.Text, skip.TextXAlignment, skip.TextTransparency = UI.FontDisplay, 15, rgb(190, 190, 205), UIS.TouchEnabled and "Tap to skip" or "SPACE to skip", Enum.TextXAlignment.Right, 0.35

	local con
	local function finish(glass)
		if not alive then return end
		alive = false
		if con then con:Disconnect() end
		FX.cam = nil
		FX.finish(scope)
		for _, p in ipairs(made) do p:Destroy() end
		me:Destroy() beast:Destroy() rush:Destroy() skip:Destroy()
		letterbox(0, 0.4)
		space(false)
		if glass then task.delay(0.6, function() if not Cinema.playing then clean(false) end end) else clean(false) end -- the buttons wait for the last piece of glass
		hands(false)
		FX.tone(0.5)
		if not glass then FX.flash(ICE and rgb(230, 247, 255) or WHITE, 0.6, 0.25) end
		Cinema.playing = false
		if o.done then o.done() end
		task.defer(Cinema.prepare, boss)
	end
	local function inside(fn, ...) -- what is made in here belongs to the film. A broken film ends at once, nobody is left stuck in it
		local args = table.pack(...)
		local ok, err
		FX.track = made
		FX.within(scope, function() ok, err = pcall(fn, table.unpack(args, 1, args.n)) end)
		FX.track = nil
		if not ok then warn("BossFilms: " .. tostring(err)) finish() end
	end

	local function build()
		local cast = Instance.new("Model")
		cast.Name = "Scene"
		cast.Parent = FX.folder
		made[#made + 1] = cast
		local root = beast:FindFirstChild("HumanoidRootPart")
		root.Anchored = true
		local actor = Stage.actor(me)
		me.Parent, beast.Parent = cast, cast
		local lights = Instance.new("Model")
		lights.Name = "Lights"
		lights.Parent = cast
		for _, n in ipairs({ "mkEyes", "mkCore", "mkHalo", "coEyes", "coCore" }) do -- what glows burns through the shadow
			local p = beast:FindFirstChild(n)
			if p then p.Parent = lights end
		end
		local meRim, foeRim = rim(me, o.rims[1]), rim(beast, o.rims[2], rgb(4, 3, 10), 0.1)
		local joints = {}
		for _, j in ipairs(beast:GetDescendants()) do if j:IsA("Motor6D") then joints[j.Name] = { j, j:GetAttribute("Base") or j.C0 } end end
		local scale, foot = beast:GetAttribute("MobScale") or 2.1, beast:GetAttribute("FootDrop") or 7
		local spin, facing = 0, V3(0, 0, 1)
		local s = { O = O, me = actor, foe = beast, foot = foot, low = slowMachine(), tint = o.tint, ability = o.ability }
		function s.act(pose, at, dt)
			local p, fast = Poses.pose(kind, os.clock(), 0, pose, at, 9, scale)
			spin += (0.4 + fast) * dt
			if not ICE then p.HaloJoint = (p.HaloJoint or CFrame.identity) * A(0, 0, spin) end
			for n, q in pairs(p) do local j = joints[n] if j then j[1].C0 = j[2] * q end end
		end
		function s.place(p, dir, turn) -- p: where the feet are
			facing = dir or facing
			root.CFrame = CFrame.lookAt(p + V3(0, foot, 0), p + V3(0, foot, 0) + facing) * (turn or CFrame.identity)
		end
		s.stand = s.place
		function s.freeze(k) -- the cold gets into him
			foeRim.FillColor, foeRim.FillTransparency, foeRim.OutlineColor = rgb(4, 3, 10):Lerp(rgb(18, 74, 168), k), 0.1 + 0.08 * k, o.rims[2]:Lerp(WHITE, k)
		end
		local solid = {}
		for _, m in ipairs({ beast, lights }) do for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") and p.Transparency < 1 then solid[#solid + 1] = p end end end
		function s.fadeFoe(k)
			for _, p in ipairs(solid) do p.Transparency = k end
			foeRim.FillTransparency, foeRim.OutlineTransparency = 0.18 + 0.82 * k, k
		end
		function s.alive() return alive end
		function s.finish() finish(true) end
		s.place(O + V3(0, 0, -30), V3(0, 0, 1))
		actor.set(CFrame.new(O), nil)
		s.sky = FX.mesh(ICE and "skyIce" or "skyVoid", CFrame.new(O), 9, nil, true)
		length, step, S = Films[name](s)
		s.meTwin = Stage.twin(S, me)
		s.foeTwin = Stage.twin(S, beast)
		local shine = Stage.twin(S, lights)
		local foeStep, foeHide = s.foeTwin.step, s.foeTwin.hide
		s.foeTwin.step = function() foeStep() shine.step() end
		s.foeTwin.hide = function() foeHide() shine.hide() end
	end
	FX.run(60, function(_, clock, dt)
		if not alive then return end
		if clock < 0.32 then
			if not step and clock > 0.04 then inside(build) end -- built while the screen stands still
			return
		end
		if not step then return finish() end
		if not begun then
			begun = true
			rush.ImageTransparency = 1
			space(true)
			FX.flash(BLACK, 0.5, 0)
			skip.Parent = FX.gui
			FX.tone(0.05, { contrast = 0.08, sat = ICE and 0.02 or 0.12 })
			FX.cam = function() return S.cf, S.fov end
			con = UIS.InputBegan:Connect(function(i)
				if t > 0.7 and (i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.Return or i.KeyCode == Enum.KeyCode.ButtonA) then finish() end
			end)
		else
			t += math.min(dt, 1 / 12) -- a hiccup slows the film down, it never jumps
		end
		inside(step, t, dt)
		if t > length + 1.5 then finish() end
	end, function() finish() end)
	return true
end
-- the ability you threw at it last: the last slot key that really did something
local SLOT = { [Enum.KeyCode.Q] = 1, [Enum.KeyCode.E] = 2, [Enum.KeyCode.R] = 3, [Enum.KeyCode.F] = 4 }
local pressed, pressedAt = nil, 0
require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")).InputBegan:Connect(function(i, processed)
	local id = not processed and SLOT[i.KeyCode] and (_G.EquippedAbilities or {})[SLOT[i.KeyCode]]
	if not id then return end
	local c = (_G.AbilityCooldowns or {})[id]
	local since = type(c) == "table" and tick() - (c.lastUsed or 0) or 1e9
	if type(c) ~= "table" or c.stackText or (c.charges or 0) > 0 or since >= (c.cd or 0) - 0.1 or since < 0.2 then pressed, pressedAt = id, tick() end
end)
local function lastAbility()
	if tick() - pressedAt > 10 then return end
	for _, ab in ipairs(_G.AbilityRegistry or {}) do if ab.id == pressed then return ab end end
end
function Cinema.slay(kind, boss, done) -- false: no film, go on playing
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if Cinema.playing or not UI.getSettings().bossScenes or not hum or hum.Health <= 0 then return false end
	local ab = lastAbility()
	local tint = ab and ab.color or rgb(255, 214, 120)
	local ICE = kind == "Ice"
	return film(ICE and "iceSlay" or "voidSlay", kind, boss, { rims = ICE and { rgb(222, 247, 255), rgb(110, 210, 255) } or { rgb(255, 232, 196), rgb(255, 170, 90) }, tint = tint:Lerp(WHITE, 0.12), ability = ab and ab.name, done = done })
end

------------------------------------------------------------ the Colossus kills you
function Cinema.finish(kind, boss)
	if not UI.getSettings().bossScenes then return end
	if kind ~= "Ice" then
		FX.cam = nil
		film("voidKill", kind, boss, { rims = { rgb(236, 214, 255), rgb(176, 84, 255) } })
		return
	end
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
		Cinema.ice(O, V3(0, 0, 0), { make = make, run = run, at = at, cut = cut, look = look, act = act, stand = stand, float = float, main = main, pale = pale, victim = victim, beast = beast, joints = joints, vRim = vRim, bRim = bRim, track = track, cleanup = function(f) cleanup(f) end, kill = kill, floor = floor })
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
