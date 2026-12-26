-- Showcase: a turntable in a place of its own, far above the map. Whatever stands on it stays in place and turns when you drag it.
-- It knows nothing about plants or skins: SkinClient puts the plants and their abilities on it, and a weapon hall can use it in the same way.
--   Showcase.open{ gui, pad, scene, room = function() return left, right, top, bottom end, closed }   gui: your own ScreenGui. pad: the full-screen button that is dragged.
--     room: how many pixels at the edges are covered by buttons (the object stands in the middle of what is left)
--   Showcase.show(exhibit)   exhibit: { high, wide, pitch, draw = function(R, t, dt) end, kill = function() end }. R: the table top, the front is +Z
--     pitch: how far from above the camera looks at first (radians, 0.14 if left out)
--   Showcase.place(name)     another scene from ShowScenes
--   Showcase.dim(k, seconds) the place goes dark (0 to 1), what glows stays bright. Showcase.near(k): the camera goes closer (below 1) or away. Both end with the next show()
--   Showcase.close()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local Tags = game:GetService("CollectionService")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local Scenes = require(RS:WaitForChild("ShowScenes"))
local lp = Players.LocalPlayer
local V3, C, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, exp, clamp, sin, abs, max, min = math.pi, math.exp, math.clamp, math.sin, math.abs, math.max, math.min
local O = V3(0, 3000, 0) -- where it all stands
local FOV = 32
local TOP = 1.9 -- how high the table is

local S = { isOpen = false, dragged = false }
local o -- what open() was given
local kept, scene, sceneName = {}, nil, nil
local ex, exT = nil, 0
local yaw, spin, pitch, pitchTo, zoom, zoomTo, dist, mid, side = 0, 0, 0.14, 0.14, 1, 1, 30, 5, Vector2.zero
local fresh, holding, last, idle = 1, nil, nil, 0
local rad2 = 6 -- the turntable's size at the moment
local veil

------------------------------------------------------------ the light of the place. Whatever the weather changes meanwhile is remembered and comes back afterwards
local watch = {}
local function lightUp(def)
	for _, w in ipairs(watch) do w.goal = nil end
	for name, list in pairs(def.light) do
		local inst = name == "Lighting" and Lighting or Lighting:FindFirstChild(name)
		for key, v in pairs(inst and list or {}) do
			local w
			for _, x in ipairs(watch) do if x.inst == inst and x.key == key then w = x end end
			if not w then w = { inst = inst, key = key, outside = inst[key] } watch[#watch + 1] = w end
			w.goal, w.base = v, v
		end
	end
end
local function holdLight()
	for _, w in ipairs(watch) do
		local now = w.inst[w.key]
		if w.last == nil or now ~= w.last then
			if w.last ~= nil then w.outside = now end -- somebody else wrote it
			w.inst[w.key] = w.goal == nil and w.outside or w.goal
			w.last = w.inst[w.key]
		elseif w.goal ~= w.set then
			w.inst[w.key] = w.goal == nil and w.outside or w.goal
			w.last = w.inst[w.key]
		end
		w.set = w.goal
	end
end
-- a dark moment: the light goes down and a black curtain hides the place behind the table
local dimK, dimTo, dimRate, near, curtain = 0, 0, 1, 1, nil
local NIGHT = Color3.fromRGB(30, 20, 46)
function S.dim(k, dur) dimTo, dimRate = k, 1 / max(dur or 0.4, 0.05) end
function S.near(k) near = k end
local function dimmer(dt)
	if dimK == dimTo then return end
	dimK = dimK < dimTo and min(dimTo, dimK + dt * dimRate) or max(dimTo, dimK - dt * dimRate)
	for _, w in ipairs(watch) do
		if w.goal ~= nil and w.base ~= nil and w.inst == Lighting then
			if w.key == "Brightness" then w.goal = w.base * (1 - 0.8 * dimK)
			elseif w.key == "Ambient" or w.key == "OutdoorAmbient" then w.goal = w.base:Lerp(NIGHT, 0.85 * dimK) end
		end
	end
	if scene then -- the small lamps of the place as well
		if not scene.lamps then
			scene.lamps = {}
			for _, l in ipairs(scene.folder:GetDescendants()) do if l:IsA("PointLight") then scene.lamps[l] = l.Brightness end end
		end
		for l, b in pairs(scene.lamps) do l.Brightness = b * (1 - 0.92 * dimK) end
	end
	if not curtain then
		curtain = Instance.new("Part")
		curtain.Name, curtain.Anchored, curtain.CanCollide, curtain.CanQuery, curtain.CanTouch, curtain.CastShadow = "HallCurtain", true, false, false, false, false
		curtain.Size, curtain.Transparency = V3(260, 100, 0.2), 1
		curtain.CFrame = C(O + V3(0, 50, -17)) * CFrame.Angles(0, math.pi, 0) -- its front looks at the table
		local g, f, fade = Instance.new("SurfaceGui"), Instance.new("Frame"), Instance.new("UIGradient")
		g.Name, g.Face, g.SizingMode, g.CanvasSize, g.LightInfluence, g.MaxDistance = "Night", Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(260, 100), 0, 0
		f.Name, f.Size, f.BorderSizePixel, f.BackgroundColor3 = "Dark", UDim2.fromScale(1, 1), 0, Color3.fromRGB(12, 7, 20)
		fade.Rotation, fade.Transparency = 90, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.95, 0), NumberSequenceKeypoint.new(0.995, 1), NumberSequenceKeypoint.new(1, 1) }) -- softer where it meets the floor
		fade.Parent, f.Parent, g.Adornee, g.Parent = f, g, curtain, curtain
	end
	curtain.Night.Dark.BackgroundTransparency = 1 - 0.94 * dimK
	curtain.Parent = dimK > 0 and workspace or nil
end
local function lightBack()
	for _, w in ipairs(watch) do
		local now = w.inst[w.key]
		if w.last ~= nil and now == w.last then w.inst[w.key] = w.outside end
	end
	table.clear(watch)
end
local depth = Instance.new("DepthOfFieldEffect")
depth.Name, depth.Enabled, depth.NearIntensity, depth.FarIntensity, depth.InFocusRadius = "HallDepth", false, 0, 0.3, 26
depth.Parent = Lighting

------------------------------------------------------------ building a scene, once
local function make(name)
	local def = Scenes.get(name)
	local folder = Instance.new("Folder")
	folder.Name = "Hall_" .. name
	local K = Scenes.kit(O, folder)
	def.build(K)
	local s = { def = def, folder = folder, rings = {}, rim = {} }
	local T = {} -- the turntable
	function T.ring(r, h, y, color) -- r: compared with the table's radius. y: how far its middle is under the top
		local p = K.part(V3(h, 1, 1), C(), color, false, Enum.PartType.Cylinder)
		s.rings[#s.rings + 1] = { p = p, r = r, h = h, y = y }
	end
	function T.add(piece, color, a, r, y, size, turn)
		local q = V.piece(piece, color)
		q.p.Parent = folder
		s.rim[#s.rim + 1] = { q = q, a = a, r = r, y = y, size = size, turn = turn or C() }
	end
	function T.fairy(a, r, y, n)
		local p = K.fairy(V3(0, 0, 0), n)
		p.Size = V3(0.42, 0.42, 0.42)
		s.rim[#s.rim + 1] = { p = p, a = a, r = r, y = y }
	end
	def.table(T)
	return s
end
local function drawTable(s, base, r)
	for _, g in ipairs(s.rings) do
		local size = V3(g.h, g.r * r * 2, g.r * r * 2)
		if (g.p.Size - size).Magnitude > 0.02 then g.p.Size = size end
		g.p.CFrame = base * C(0, -g.y, 0) * A(0, 0, pi / 2)
	end
	for _, q in ipairs(s.rim) do
		local cf = base * A(0, q.a, 0) * C(0, q.y, q.r * r)
		if q.p then q.p.CFrame = cf else V.put(q.q, cf * q.turn, q.size) end
	end
end
function S.place(name)
	name = Scenes.Scenes[name or 0] and name or "Garden"
	if name == sceneName then return end
	if scene then scene.folder.Parent = nil end
	sceneName = name
	kept[name] = kept[name] or make(name)
	scene = kept[name]
	scene.folder.Parent = workspace
	lightUp(scene.def)
	if veil and S.isOpen then -- a soft cut between two places
		veil.BackgroundColor3, veil.BackgroundTransparency = scene.def.fade, 0
		FX.tween(veil, 0.5, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
	end
end

------------------------------------------------------------ the thing on the table
function S.show(new)
	if ex then ex.kill() end
	ex, exT, fresh = new, 0, 0
	yaw, spin, idle = -1.5, 0, 0
	zoomTo, pitchTo = 1, new and new.pitch or 0.14
	S.dragged = false
	S.dim(0, 0.45)
	near = 1
	if new and scene then
		local p = scene.def.puff
		FX.burst(C(O + V3(0, TOP + 0.4, 0)), 22, { tex = p.tex, color = p.color, box = V3(new.wide * 1.5, 0.3, new.wide * 1.5), size = { { 0, 0.2 }, { 0.25, 0.7 }, { 1, 0 } }, life = { 0.5, 1 }, speed = { 4, 11 }, spread = 60, face = Enum.NormalId.Top, accel = V3(0, -8, 0), drag = 2, spin = { -120, 120 } })
	end
end

------------------------------------------------------------ everything else steps aside
local hidden, core = {}, {}
local STAY = { BossScreen = true, HallVeil = true }
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.F, Enum.KeyCode.R, Enum.KeyCode.C, Enum.KeyCode.V, Enum.KeyCode.Space, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonL2, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonY }
local function aside(on)
	local controls
	pcall(function() controls = require(lp.PlayerScripts.PlayerModule):GetControls() end)
	if on then
		for _, g in ipairs(lp.PlayerGui:GetChildren()) do
			if g:IsA("ScreenGui") and g.Enabled and g ~= o.gui and not STAY[g.Name] then hidden[g] = true g.Enabled = false end
		end
		for _, k in ipairs({ "PlayerList", "Chat", "Backpack", "Health" }) do
			local ok, was = pcall(StarterGui.GetCoreGuiEnabled, StarterGui, Enum.CoreGuiType[k])
			if ok and was then core[k] = true pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType[k], false) end
		end
		if controls then controls:Disable() end
		CAS:BindActionAtPriority("Hall", function() return Enum.ContextActionResult.Sink end, false, 4000, table.unpack(KEYS))
		CAS:BindActionAtPriority("HallBack", function(_, st) if st == Enum.UserInputState.Begin then task.defer(S.close) end return Enum.ContextActionResult.Sink end, false, 4001, Enum.KeyCode.ButtonB, Enum.KeyCode.Backspace)
	else
		CAS:UnbindAction("Hall") CAS:UnbindAction("HallBack")
		if controls then controls:Enable() end
		for g in pairs(hidden) do if g.Parent then g.Enabled = true end end
		for k in pairs(core) do pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType[k], true) end
		table.clear(hidden) table.clear(core)
	end
end

------------------------------------------------------------ the camera
local function view()
	local cam = workspace.CurrentCamera
	local size = cam.ViewportSize
	local center = O + V3(0, TOP + mid, 0)
	local cf = C(center) * A(-pitch, 0, 0) * C(-side.X * dist, side.Y * dist, dist)
	if cf.Y < O.Y + 1 then cf += V3(0, O.Y + 1 - cf.Y, 0) end
	return cf, FOV, size
end
local lines, links = {}, {}
local function step(dt)
	dt = min(dt, 0.05)
	for _, g in ipairs(lp.PlayerGui:GetChildren()) do -- some switch themselves on again
		if g:IsA("ScreenGui") and g.Enabled and g ~= o.gui and not STAY[g.Name] then hidden[g] = true g.Enabled = false end
	end
	dimmer(dt)
	holdLight()
	exT += dt
	fresh = min(1, fresh + dt / 0.55)
	-- turning: the hand, then a little swing of its own, and before the first touch it shows itself from both sides
	local keys = (UIS:IsKeyDown(Enum.KeyCode.Right) or UIS:IsKeyDown(Enum.KeyCode.D)) and 1 or (UIS:IsKeyDown(Enum.KeyCode.Left) or UIS:IsKeyDown(Enum.KeyCode.A)) and -1 or 0
	if S.stick then keys = S.stick.X pitchTo = clamp(pitchTo - S.stick.Y * dt * 0.9, 0.02, 0.75) end
	if keys ~= 0 then S.dragged = true spin += (keys * 2.4 - spin) * (1 - exp(-10 * dt)) end
	if not holding then
		if S.dragged then
			yaw += spin * dt
			spin *= exp(-3.2 * dt)
		else
			idle += dt
			local goal = sin(idle * 0.55) * 0.55 - 0.1
			yaw += (goal - yaw) * (1 - exp(-4.5 * dt))
		end
	end
	pitch += (pitchTo - pitch) * (1 - exp(-12 * dt))
	zoom += (zoomTo - zoom) * (1 - exp(-10 * dt))
	-- how far away: the whole thing fits into the free part of the screen
	local size = workspace.CurrentCamera.ViewportSize
	local l, r, t, b = 0, 0, 0, 0
	if o.room then l, r, t, b = o.room() end
	local tan = math.tan(math.rad(FOV / 2))
	local freeW, freeH = max(80, size.X - l - r), max(80, size.Y - t - b)
	local high, wide = ex and ex.high or 8, ex and ex.wide or 4
	local tip = ex and ex.pitch or 0.14 -- seen from above the table itself needs more room
	local goal = max((high / 2 * math.cos(tip) + wide * 1.15 * sin(tip) + 0.9) / (tan * freeH / size.Y), (wide * 1.12 + 0.4) / (tan * freeW / size.Y)) + wide * 0.5
	local k = fresh == 1 and 1 - exp(-8 * dt) or 1 - exp(-14 * dt)
	dist += (goal * zoom * near - dist) * k
	mid += (high * 0.5 - 0.5 - mid) * k
	local shift = Vector2.new(((l + size.X - r) / 2 - size.X / 2) / (size.Y / 2) * tan, ((t + size.Y - b) / 2 - size.Y / 2) / (size.Y / 2) * tan)
	side += (shift - side) * k
	rad2 += (wide + 0.5 - rad2) * k
	depth.FocusDistance, depth.InFocusRadius = dist, 16 + wide
	local drop = (1 - FX.back(fresh)) * 2.2
	local base = C(O + V3(0, TOP, 0)) * A(0, yaw, 0)
	if scene then drawTable(scene, base, rad2) end
	if ex then ex.draw(base * C(0, max(0, drop), 0), exT, dt) end
end

------------------------------------------------------------ hands
local touches = {}
local function begin(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if input.UserInputType == Enum.UserInputType.Touch then touches[input] = true end
		if holding then return end
		holding, last, spin = input, input.Position, 0
	end
end
local function moved(input)
	if not holding then return end
	if holding.UserInputType == Enum.UserInputType.Touch and input ~= holding then return end
	if holding.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
	local n = 0
	for _ in pairs(touches) do n += 1 end
	local d = input.Position - last
	last = input.Position
	if n > 1 then return end -- two fingers: that is zooming
	if d.Magnitude > 0 then S.dragged = true end
	local k = 6.2 / max(400, workspace.CurrentCamera.ViewportSize.Y) -- across the height of the screen: once around
	yaw += d.X * k
	spin = spin * 0.6 + d.X * k * 60 * 0.4
	S.movedAt = os.clock()
	pitchTo = clamp(pitchTo + d.Y * k * 0.45, 0.02, 0.75)
end
local function ended(input)
	touches[input] = nil
	if input == holding or holding and holding.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1 then
		holding = nil
		if os.clock() - (S.movedAt or 0) > 0.08 then spin = 0 end -- it was held still before letting go
		spin = clamp(spin, -9, 9)
	end
end
function S.zoomBy(n) zoomTo = clamp(zoomTo * (1 - n * 0.09), 0.5, 1.35) end

------------------------------------------------------------ open and close
function S.busy() -- not while a film, a pack or a fight needs the screen
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return FX.cam ~= nil or lp:GetAttribute("InScene") or lp:GetAttribute("Slashing") or not hum or hum.Health <= 0
end
function S.open(opts)
	if S.isOpen or S.busy() then return false end
	o = opts
	S.isOpen, S.dragged, holding, touches = true, false, nil, {}
	lp:SetAttribute("InHall", true)
	if not veil then
		local g = Instance.new("ScreenGui")
		g.Name, g.IgnoreGuiInset, g.ResetOnSpawn, g.DisplayOrder = "HallVeil", true, false, 45
		veil = Instance.new("Frame", g)
		veil.Size, veil.BorderSizePixel = UDim2.fromScale(1, 1), 0
		g.Parent = lp.PlayerGui
	end
	sceneName = nil
	S.place(o.scene)
	aside(true)
	local hum = lp.Character:FindFirstChildOfClass("Humanoid")
	local health = hum.Health
	links = {
		hum.HealthChanged:Connect(function(h) if h < health - 0.5 then S.close() end health = h end), -- somebody hits you: back at once
		lp.CharacterRemoving:Connect(function() S.close() end),
		lp:GetAttributeChangedSignal("InScene"):Connect(function() if lp:GetAttribute("InScene") then S.close() end end),
		RunService.RenderStepped:Connect(step),
		o.pad.InputBegan:Connect(begin),
		o.pad.MouseWheelForward:Connect(function() S.zoomBy(1) end),
		o.pad.MouseWheelBackward:Connect(function() S.zoomBy(-1) end),
		UIS.InputChanged:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.Thumbstick2 then
				local p = input.Position
				S.stick = p.Magnitude > 0.18 and Vector2.new(p.X, p.Y) or nil
			else moved(input) end
		end),
		UIS.InputEnded:Connect(ended),
	}
	local pinch
	links[#links + 1] = UIS.TouchPinch:Connect(function(_, scale, _, state)
		if state == Enum.UserInputState.Begin then pinch = zoomTo end
		if pinch then zoomTo = clamp(pinch / max(scale, 0.2), 0.5, 1.35) end
	end)
	depth.Enabled = true
	step(0)
	FX.cam = view
	S.mine = view
	return true
end
function S.close()
	if not S.isOpen then return end
	S.isOpen = false
	for _, l in ipairs(links) do l:Disconnect() end
	links = {}
	S.stick, holding = nil, nil
	if FX.cam == view then FX.cam = nil end
	if ex then ex.kill() ex = nil end
	if scene then scene.folder.Parent = nil end
	dimK, dimTo, near = 0, 0, 1
	if scene and scene.lamps then for l, b in pairs(scene.lamps) do l.Brightness = b end end
	if curtain then curtain.Parent = nil end
	depth.Enabled = false
	veil.BackgroundTransparency = 1
	lightBack()
	aside(false)
	lp:SetAttribute("InHall", nil)
	if o.closed then task.spawn(o.closed) end
end
return S
