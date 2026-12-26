-- BossFX: building blocks for boss effects, used only on the player's own screen (BossClient, BossCinema).
-- Everything it makes lives in one folder, never collides, and is cleaned up by itself.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local V3, rgb = Vector3.new, Color3.fromRGB
local UI = require(RS:WaitForChild("PlantUIKit"))
local Perf = require(RS:WaitForChild("Perf")) -- fewer bits on a slow device

local FX = {}
local GLOW = 0.5 -- one knob for how hot all the light is
local function id(n) return "rbxassetid://" .. n end
FX.Tex = {
	glow = id("104363467226263"), flare = id("140177085272658"), streak = id("125047522187723"), smoke = id("96192941871223"), ring = id("95839188089203"),
	disc = id("73305692575182"), galaxy = id("102449637406645"), ink = id("86825823963677"), rush = id("99978316980835"), ribbon = id("71725690073459"),
	bolt = id("95488640460499"), sigil = id("120596624553063"), flake = id("115920546587904"), runes = id("87825996246331"), frost = id("108899494417231"), veil = id("131557856210519"),
	snowdisc = id("100383964401603"), -- a round patch of snow with frost in it (tools/xmas/make_snowdisc.py)
	strand = id("122288512996316"), horizon = id("85219927179341"), nebula = id("134583110789691"), puff = id("106247179809851"), needles = id("134145285061867"), inkburst = id("74060318279232"), halo = id("73947709584083"), aurora = id("79447831713795"), -- for the films
}
FX.Snd = {
	boom = id("9125484526"), boom2 = id("9113435861"), freeze = id("9125611312"), shatter = id("9114863539"), drone = id("9114353534"), sub = id("9112879951"),
	swell = id("9039934086"), reverse = id("1837834264"), roar = id("9113980319"), roar2 = id("9113987603"), whoosh = id("9120723767"), pass = id("9119418093"), impact = id("1841354529"),
}

local folder = Instance.new("Folder")
folder.Name = "BossEffects"
folder.Parent = workspace
FX.folder = folder
local assets = RS:WaitForChild("BossAssets")

------------------------------------------------------------ time
local jobs = {}
RunService.RenderStepped:Connect(function(dt)
	for job in pairs(jobs) do
		job.t += dt
		local k = math.min(job.t / job.dur, 1)
		local ok, err = pcall(job.fn, k, job.t, dt)
		if not ok then warn("BossFX: " .. tostring(err)) end
		if k >= 1 or not ok or job.stop then
			jobs[job] = nil
			if job.done then job.done() end
		end
	end
	if FX.flush then FX.flush() end -- VineFX moves its loose pieces all together, after everybody has said where they go
end)
function FX.run(dur, fn, done) -- fn(k from 0 to 1, seconds, dt) every frame
	local job = { dur = dur, fn = fn, done = done, t = 0 }
	local s = FX.scope
	if s then
		if s.over then if done then done() end return job end
		s.jobs[#s.jobs + 1] = job
	end
	jobs[job] = true
	return job
end
-- everything a move starts belongs to its scope { jobs = {} }, also what it starts later, so all of it can be ended at once
function FX.within(scope, fn)
	local was = FX.scope
	FX.scope = scope
	local ok, err = pcall(fn)
	FX.scope = was
	if not ok then warn("BossFX: " .. tostring(err)) end
end
function FX.finish(scope)
	scope.over = true
	for _, j in ipairs(scope.jobs) do j.stop = true end
end
function FX.after(t, fn)
	local s = FX.scope
	return task.delay(t, s and function() FX.within(s, fn) end or fn)
end
function FX.out(k) return 1 - (1 - k) ^ 3 end
function FX.inn(k) return k * k * k end
function FX.smooth(k) k = math.clamp(k, 0, 1) return k * k * (3 - 2 * k) end
function FX.back(k) local c = 1.9 return 1 + (c + 1) * (k - 1) ^ 3 + c * (k - 1) ^ 2 end
function FX.tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
function FX.gone(o, t) Debris:AddItem(o, t) return o end

------------------------------------------------------------ parts
local info = setmetatable({}, { __mode = "k" })
function FX.place(p, cf, scale) -- put a mesh with its own origin at cf
	local q = info[p]
	if scale then
		q.scale = typeof(scale) == "Vector3" and scale or V3(scale, scale, scale)
		p.Size = q.size * q.scale
	end
	p.CFrame = cf * CFrame.new(q.off * q.scale)
end
function FX.mesh(name, cf, scale, color, neon, transparency, parent)
	local p = assets[name]:Clone()
	info[p] = { size = p.Size, off = p:GetAttribute("Offset") or Vector3.zero, scale = Vector3.one }
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	if color then p.Color = color end
	if neon then p.Material = Enum.Material.Neon end
	p.Transparency = transparency or 0
	FX.place(p, cf, scale or 1)
	p.Parent = parent or folder
	if FX.track then table.insert(FX.track, p) end
	return p
end
function FX.part(size, cf, color, neon, shape, transparency)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Shape = shape or Enum.PartType.Block
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size = typeof(size) == "number" and V3(size, size, size) or size
	p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	p.Color, p.Material, p.Transparency = color, neon and Enum.Material.Neon or Enum.Material.SmoothPlastic, transparency or 0
	p.Parent = folder
	if FX.track then table.insert(FX.track, p) end -- a scene collects what it makes, to clear it all at once
	return p
end
function FX.ball(size, pos, color, neon, transparency) return FX.part(size, pos, color, neon ~= false, Enum.PartType.Ball, transparency) end
function FX.anchor(pos) return FX.part(0.2, pos, rgb(255, 255, 255), false, nil, 1) end

-- a picture lying flat (or in any plane): sigils, rings, the disc of the black hole. Glows by itself.
function FX.disc(tex, cf, size, color, o)
	o = o or {}
	local p = FX.part(V3(size, 0.05, size), cf, rgb(0, 0, 0), false, nil, 1)
	local d = { part = p, img = {} }
	for _, face in ipairs(o.both and { Enum.NormalId.Top, Enum.NormalId.Bottom } or { Enum.NormalId.Top }) do
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.CanvasSize = face, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(512, 512)
		g.LightInfluence, g.Brightness, g.ZOffset, g.MaxDistance, g.ClipsDescendants = 0, (o.glow or 2.5) * GLOW, o.z or 0, 0, false
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency, i.Size, i.Position, i.AnchorPoint = 1, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)
		i.Image, i.ImageColor3, i.ImageTransparency = FX.Tex[tex], color or rgb(255, 255, 255), o.fade or 0
		i.Parent = g
		g.Adornee = p
		g.Parent = p
		d.img[#d.img + 1] = i
	end
	function d.set(size2, fade, turn)
		if size2 then p.Size = V3(size2, 0.05, size2) end
		for n, i in ipairs(d.img) do
			if fade then i.ImageTransparency = fade end
			if turn then i.Rotation = n == 1 and turn or -turn end
		end
	end
	function d.kill() p:Destroy() end
	return d
end

------------------------------------------------------------ particles
local function seq(v) -- 3, {1, 0} or {{0, 1}, {0.5, 3}, {1, 0}}
	if type(v) == "number" then return NumberSequence.new(v) end
	if type(v[1]) == "number" then return NumberSequence.new(v[1], v[2]) end
	local k = {}
	for i, q in ipairs(v) do k[i] = NumberSequenceKeypoint.new(q[1], q[2], q[3] or 0) end
	return NumberSequence.new(k)
end
local function cseq(v)
	if typeof(v) == "Color3" then return ColorSequence.new(v) end
	local k = {}
	for i, c in ipairs(v) do k[i] = ColorSequenceKeypoint.new((i - 1) / (#v - 1), c) end
	return ColorSequence.new(k)
end
FX.seq, FX.cseq = seq, cseq
function FX.emitter(parent, o)
	local e = Instance.new("ParticleEmitter")
	e.Texture = FX.Tex[o.tex or "glow"]
	e.Color, e.Size, e.Transparency = cseq(o.color or rgb(255, 255, 255)), seq(o.size or { 1, 0 }), seq(o.fade or { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } })
	e.Lifetime = NumberRange.new(o.life and o.life[1] or 0.5, o.life and o.life[2] or o.life and o.life[1] or 1)
	e.Speed = NumberRange.new(o.speed and o.speed[1] or 0, o.speed and o.speed[2] or 0)
	e.SpreadAngle = typeof(o.spread) == "Vector2" and o.spread or Vector2.new(o.spread or 180, o.spread or 180)
	e.Acceleration, e.Drag = o.accel or Vector3.zero, o.drag or 0
	e.Rotation, e.RotSpeed = NumberRange.new(o.rot and o.rot[1] or 0, o.rot and o.rot[2] or 360), NumberRange.new(o.spin and o.spin[1] or 0, o.spin and o.spin[2] or 0)
	if o.straight then e.Rotation = NumberRange.new(o.tex == "streak" and 90 or 0) end -- the streak picture lies down, its flight is up
	e.LightEmission, e.LightInfluence, e.Brightness = o.add or 1, o.lit or 0, (o.glow or 2) * GLOW * 1.3
	e.Rate, e.ZOffset, e.LockedToPart = (o.rate or 0) * Perf.f, o.z or 0, o.locked or false
	if o.orient then e.Orientation = Enum.ParticleOrientation[o.orient] end
	if o.squash then e.Squash = seq(o.squash) end
	if o.face then e.EmissionDirection = o.face end
	if o.shape then e.Shape, e.ShapeStyle, e.ShapeInOut = Enum.ParticleEmitterShape[o.shape], o.surface and Enum.ParticleEmitterShapeStyle.Surface or Enum.ParticleEmitterShapeStyle.Volume, o.inward and Enum.ParticleEmitterShapeInOut.Inward or Enum.ParticleEmitterShapeInOut.Outward end
	e.Enabled = (o.rate or 0) > 0
	e.Parent = parent
	return e
end
function FX.burst(at, n, o) -- a single puff at a point or CFrame
	local a = FX.part(o.box or 0.2, at, rgb(255, 255, 255), false, nil, 1)
	local e = FX.emitter(a, o)
	e:Emit(Perf.n(n))
	FX.gone(a, (o.life and (o.life[2] or o.life[1]) or 1) + 0.3)
	return a
end
function FX.stopEmit(root, wait)
	for _, e in ipairs(root:GetDescendants()) do if e:IsA("ParticleEmitter") then e.Enabled = false end end
	FX.gone(root, wait or 2)
end

------------------------------------------------------------ light
function FX.light(at, color, range, power, dur, fadeIn)
	local a = typeof(at) == "Instance" and at or FX.anchor(at)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, math.min(range, 60), 0, false
	l.Enabled = Perf.level < 3
	l.Parent = a
	FX.run(dur, function(k) l.Brightness = power * (k < (fadeIn or 0.08) and k / (fadeIn or 0.08) or (1 - k) ^ 1.5) end, function() l:Destroy() if a ~= at then a:Destroy() end end)
	return l
end
function FX.flare(pos, color, size, dur) -- short star of light
	FX.burst(pos, 1, { tex = "flare", color = color, size = { { 0, size * 0.3 }, { 0.2, size }, { 1, 0 } }, life = { dur, dur }, fade = { { 0, 0 }, { 0.5, 0.1 }, { 1, 1 } }, straight = true, glow = 4, z = 2 })
end
function FX.beam(p0, p1, tex, color, w0, w1, o)
	o = o or {}
	local a, b = FX.anchor(p0), FX.anchor(p1)
	local a0, a1 = Instance.new("Attachment", a), Instance.new("Attachment", b)
	local m = Instance.new("Beam")
	m.Attachment0, m.Attachment1, m.Texture, m.Color, m.Width0, m.Width1 = a0, a1, FX.Tex[tex], cseq(color), w0, w1
	m.LightEmission, m.LightInfluence, m.Brightness, m.FaceCamera = 1, 0, (o.glow or 3) * GLOW, o.flat ~= true
	m.TextureMode, m.TextureLength, m.TextureSpeed, m.Transparency = Enum.TextureMode.Stretch, o.len or 1, o.speed or 0, seq(o.fade or 0)
	m.CurveSize0, m.CurveSize1, m.Segments = o.c0 or 0, o.c1 or 0, o.seg or 10
	m.Parent = a
	return { beam = m, a = a, b = b, kill = function() a:Destroy() b:Destroy() end }
end
function FX.bolt(p0, p1, color, width, dur) -- lightning
	for i = 1, 2 do
		local w = width * (i == 1 and 2.2 or 1.4) -- the picture has room around the line
		local b = FX.beam(p0, p1, "bolt", color, w, w * (i == 1 and 1 or -1), { glow = 5 })
		FX.run(dur, function(k) b.beam.Transparency = NumberSequence.new(math.clamp(k + (math.random() < 0.3 and 0.5 or 0), 0, 1)) end, b.kill)
	end
end
-- a ribbon of light drawn by a point that moves: at(seconds) gives the position
function FX.ribbon(at, dur, color, width, life, o)
	o = o or {}
	local p = FX.anchor(at(0))
	local a0, a1 = Instance.new("Attachment", p), Instance.new("Attachment", p)
	a0.Position, a1.Position = V3(0, width / 2, 0), V3(0, -width / 2, 0)
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1, t.Lifetime, t.Color = a0, a1, life, cseq(color)
	t.Texture, t.TextureMode, t.LightEmission, t.LightInfluence, t.Brightness = FX.Tex[o.tex or "ribbon"], Enum.TextureMode.Stretch, 1, 0, (o.glow or 3) * GLOW * 0.7
	t.Transparency, t.WidthScale, t.FaceCamera, t.MinLength = seq({ { 0, o.fade or 0 }, { 0.6, 0.35 }, { 1, 1 } }), seq({ { 0, 1 }, { 1, 0 } }), true, 0.05
	t.Parent = p
	return FX.run(dur, function(_, s) p.CFrame = CFrame.new(at(s)) end, function() FX.gone(p, life + 0.1) end), p
end

------------------------------------------------------------ flying bits
function FX.shatter(pos, n, o) -- pieces that fly, fall and shrink
	o = o or {}
	for _ = 1, Perf.n(n) do
		local s = (o.size or 1) * (0.5 + math.random())
		local d = V3(math.random() - 0.5, (o.up or 0.5) + math.random() * 0.7, math.random() - 0.5).Unit
		local v = d * (o.power or 28) * (0.5 + math.random() * 0.8)
		local spin = V3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 22
		local at = pos + d * (o.from or 1)
		local p = FX.mesh(o.mesh or "chip", CFrame.new(at), s, o.color, o.neon, o.clear)
		local r = CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		FX.run((o.life or 0.9) * (0.7 + math.random() * 0.6), function(k, t, dt)
			v += V3(0, -(o.fall or 70), 0) * dt
			at += v * dt * (o.slow and o.slow(t) or 1)
			r = r * CFrame.Angles(spin.X * dt, spin.Y * dt, spin.Z * dt)
			FX.place(p, CFrame.new(at) * r, s * (1 - math.max(0, k - 0.6) / 0.4) + 0.01)
		end, function() p:Destroy() end)
	end
end

------------------------------------------------------------ sound
function FX.sound(name, at, volume, speed, seconds)
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed = FX.Snd[name], volume or 0.7, (speed or 1) * (0.97 + math.random() * 0.06)
	local a
	if at then
		a = typeof(at) == "Instance" and at or FX.anchor(at)
		s.RollOffMinDistance, s.RollOffMaxDistance = 25, 190
	end
	s.Parent = a or folder
	s:Play()
	if seconds then FX.after(seconds, function() if s.Parent then FX.tween(s, 0.5, { Volume = 0 }) end end) end
	FX.gone(typeof(at) == "Vector3" and a or s, (seconds and seconds + 0.6) or 9)
	return s
end

------------------------------------------------------------ the camera and the screen
local trauma = 0
function FX.shake(x, at)
	if at then x *= math.clamp(1.25 - (workspace.CurrentCamera.CFrame.Position - at).Magnitude / 110, 0, 1) end
	trauma = math.min(1.2, math.max(trauma, x))
end
-- FX.cam(real) can return another view and field of view. The player's own camera goes on underneath and is where it was afterwards
local saved, fov
RunService:BindToRenderStep("BossCamBefore", Enum.RenderPriority.Camera.Value - 1, function()
	if saved then workspace.CurrentCamera.CFrame = saved saved = nil end
end)
RunService:BindToRenderStep("BossCamAfter", Enum.RenderPriority.Last.Value, function(dt)
	local cam = workspace.CurrentCamera
	trauma = math.max(0, trauma - dt * 1.5)
	local shaking = trauma > 0.01 and UI.getSettings().screenShake
	if not FX.cam and fov then cam.FieldOfView = fov fov = nil end
	if not FX.cam and not shaking then return end
	saved = cam.CFrame
	local cf = saved
	if FX.cam then
		fov = fov or cam.FieldOfView
		local f
		cf, f = FX.cam(saved, fov)
		cam.FieldOfView = f or fov
		cam.Focus = cf * CFrame.new(0, 0, -12) -- the engine only draws what is around the focus
	end
	if shaking then
		local s, t = trauma * trauma, os.clock() * 28
		cf *= CFrame.new(math.noise(t, 1) * s * 1.3, math.noise(t, 7) * s * 1.3, 0) * CFrame.Angles(math.noise(t, 13) * s * 0.05, math.noise(t, 19) * s * 0.05, math.noise(t, 27) * s * 0.07)
	end
	cam.CFrame = cf
end)

local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "BossGrade"
cc.Parent = Lighting
local blur = Instance.new("BlurEffect")
blur.Name, blur.Size = "BossBlur", 0
blur.Parent = Lighting
FX.grade = cc
function FX.tone(t, o) -- o empty: back to the mood of the place (FX.mood), or to normal
	FX.toned = o ~= nil
	o = o or FX.mood or {}
	FX.tween(cc, t, { TintColor = o.tint or rgb(255, 255, 255), Brightness = o.bright or 0, Contrast = o.contrast or 0, Saturation = o.sat or 0 })
	FX.tween(blur, t, { Size = o.blur or 0 })
end

local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "BossScreen", true, false, 60
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
FX.gui = gui
function FX.flash(color, dur, from)
	local f = Instance.new("Frame")
	f.Size, f.BackgroundColor3, f.BorderSizePixel, f.BackgroundTransparency, f.ZIndex = UDim2.fromScale(1, 1), color, 0, from or 0, 50
	f.Parent = gui
	FX.tween(f, dur, { BackgroundTransparency = 1 })
	FX.gone(f, dur + 0.05)
end
function FX.overlay(tex, color, fade, z) -- picture over the whole screen, returns the ImageLabel
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency, i.Size, i.Position, i.AnchorPoint = 1, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)
	i.Image, i.ImageColor3, i.ImageTransparency, i.ZIndex = FX.Tex[tex], color or rgb(255, 255, 255), fade or 0, z or 5
	i.Parent = gui
	return i
end
function FX.title(text, sub, color, dur, y) -- big letters that slide apart
	local function label(str, size, at, col, stroke)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency, l.AnchorPoint, l.Position, l.Size = 1, Vector2.new(0.5, 0.5), at, UDim2.new(0.92, 0, 0, size)
		l.Font, l.Text, l.TextScaled, l.TextColor3, l.TextTransparency, l.ZIndex = UI.FontDisplay, str, true, col, 1, 31
		local s = Instance.new("UIStroke")
		s.Color, s.Thickness, s.Transparency = stroke, 3, 1
		s.Parent = l
		l.Parent = gui
		return l, s
	end
	local a, sa = label(text, 62, UDim2.fromScale(0.5, y or 0.24), rgb(255, 255, 255), color)
	local b, sb = label(sub or "", 26, UDim2.new(0.5, 0, y or 0.24, 48), color:Lerp(rgb(255, 255, 255), 0.55), rgb(14, 10, 24))
	FX.run(dur, function(k, t)
		local show = math.min(FX.smooth(t / 0.35), FX.smooth((dur - t) / 0.4))
		a.TextTransparency, sa.Transparency, b.TextTransparency, sb.Transparency = 1 - show, 1 - show, 1 - show, 1 - show
		a.Size = UDim2.new(0.92, 0, 0, 62 + 26 * (1 - FX.out(math.min(1, t / 0.5))) + 5 * k)
	end, function() a:Destroy() b:Destroy() end)
end
function FX.edge(tex, color, dur, strength) -- something creeping in from the edges, then gone
	local i = FX.overlay(tex, color, 1, 4)
	FX.run(dur, function(k) i.ImageTransparency = 1 - (strength or 0.8) * math.min(1, math.min(k / 0.15, (1 - k) / 0.45)) end, function() i:Destroy() end)
	return i
end
return FX
