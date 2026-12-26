-- TrapMoves: what the Venus flytrap's abilities look like: the walking flytrap, the sentries and Digestive Dissolve. Only used on the player's own screen.
-- The rules (who is hit, how hard, how long) live in FlytrapHandler, FlytrapSentryHandler and AcidPuddleHandler; they announce what happens
-- through the TrapFX remote (TrapClient). What you do yourself starts at once with the key; the announcement a moment later only adds to it.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local UI = require(RS:WaitForChild("PlantUIKit"))
local Targets = require(RS:WaitForChild("CombatTargets"))
local bits = require(RS:WaitForChild("VineMoves")).bits
local V3, rgb, C, A = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles
local sin, cos, pi, rand, rad, exp = math.sin, math.cos, math.pi, math.random, math.rad, math.exp
local clamp, min, max = math.clamp, math.min, math.max
local UP, FLAT, ONE = V3(0, 1, 0), V3(1, 0, 1), V3(1, 1, 1)
local lp = Players.LocalPlayer
local M = {}
for k, n in pairs({ splat = "9114520455", squish = "9114631768", mush = "9113520310", chomp = "9125466770", chomp2 = "9125466525", munch = "9125466839", munch2 = "9125466992", gulp = "9114172114", burp = "9113415730", gurgle = "9113607507", bubbles = "9114887802", glug = "9120559256" }) do FX.Snd[k] = "rbxassetid://" .. n end

local Green = { tint = rgb(255, 255, 255), vine = V.Look.Garden, acid = rgb(140, 230, 44), acid2 = rgb(204, 255, 92), glow = rgb(170, 255, 90), drool = rgb(206, 246, 158), tongue = rgb(255, 124, 142), bright = rgb(196, 255, 92), ink = rgb(22, 62, 18), hurt = rgb(255, 96, 86), dead = rgb(170, 136, 84), leaf = rgb(104, 204, 58) }
local Shade = { tint = rgb(196, 92, 150), vine = V.Look.Shadow, acid = rgb(226, 58, 150), acid2 = rgb(255, 146, 210), glow = rgb(255, 120, 200), drool = rgb(255, 170, 220), tongue = rgb(255, 60, 120), bright = rgb(250, 110, 205), ink = rgb(70, 12, 50), hurt = rgb(255, 220, 240), dead = rgb(80, 40, 66), leaf = rgb(196, 34, 72) }
local function lookOf(shadow) return shadow and Shade or Green end

local function flat(d, other)
	d *= FLAT
	return d.Magnitude > 0.05 and d.Unit or other or V3(0, 0, -1)
end
local function rootOf(m) return m and m.Parent and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) end
local function curve(a, b, c, d, t)
	local q = 1 - t
	return a * (q * q * q) + b * (3 * q * q * t) + c * (3 * q * t * t) + d * (t * t * t)
end
local function ease(x, rate, dt) return 1 - exp(-rate * dt) * (1 - x) end -- how far to go this frame, x: at least
local function once(t, key) -- true the first time
	if t[key] then return false end
	t[key] = true
	return true
end

------------------------------------------------------------ poses (degrees, then studs)
local REST = { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 0, 0, 0 }, LeftShoulder = { 0, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } }
local POP = { dur = 0.62, fly = true, keys = { -- jumps out of the withering plant
	{ 0, { Waist = { -34, 0, 0 }, Neck = { -20, 0, 0 }, RightShoulder = { 40, 0, 6 }, LeftShoulder = { 40, 0, -6 }, RightElbow = { 110, 0, 0 }, LeftElbow = { 110, 0, 0 }, Root = { 0, 0, 0, 0, -1.6, 0 }, RightHip = { 110, 0, 6 }, LeftHip = { 110, 0, -6 }, RightKnee = { -120, 0, 0 }, LeftKnee = { -120, 0, 0 } } },
	{ 0.2, { Waist = { 22, 0, 0 }, Neck = { 16, 0, 0 }, RightShoulder = { 165, 0, 42 }, LeftShoulder = { 165, 0, -42 }, RightElbow = { 8, 0, 0 }, LeftElbow = { 8, 0, 0 }, Root = { 0, 0, 0, 0, 1.5, 0 }, RightHip = { -14, 0, 22 }, LeftHip = { 20, 0, -22 }, RightKnee = { -30, 0, 0 }, LeftKnee = { -20, 0, 0 } }, true },
	{ 0.42, { Waist = { -16, 0, 0 }, Neck = { 6, 0, 0 }, RightShoulder = { 50, 0, 50 }, LeftShoulder = { 50, 0, -50 }, Root = { 0, 0, 0, 0, -0.5, 0 }, RightHip = { 46, 0, 10 }, LeftHip = { 46, 0, -10 }, RightKnee = { -66, 0, 0 }, LeftKnee = { -66, 0, 0 } } },
	{ 0.62, REST },
} }
local SPEW = { dur = 0.62, keys = { -- a deep breath, then out with it
	{ 0, {} },
	{ 0.1, { Waist = { 30, 0, 0 }, Neck = { 34, 0, 0 }, RightShoulder = { -34, 0, 34 }, LeftShoulder = { -34, 0, -34 }, RightElbow = { 50, 0, 0 }, LeftElbow = { 50, 0, 0 }, Root = { 0, 0, 0, 0, -0.2, 0.3 }, LeftHip = { 30, 0, -8 }, LeftKnee = { -40, 0, 0 }, RightHip = { 4, 0, 10 }, RightKnee = { -34, 0, 0 } } },
	{ 0.17, { Waist = { -44, 0, 0 }, Neck = { 26, 0, 0 }, RightShoulder = { -66, 0, 40 }, LeftShoulder = { -66, 0, -40 }, RightElbow = { 10, 0, 0 }, LeftElbow = { 10, 0, 0 }, Root = { 0, 0, 0, 0, -0.45, -0.5 }, LeftHip = { 66, 0, -8 }, LeftKnee = { -60, 0, 0 }, RightHip = { -20, 0, 10 }, RightKnee = { -20, 0, 0 } }, true },
	{ 0.4, { Waist = { -40, 0, 0 } } },
	{ 0.62, REST },
} }
local SOW = { dur = 0.6, keys = { -- a seed from each hand, out to both sides
	{ 0, {} },
	{ 0.1, { Waist = { -20, 0, 0 }, Neck = { 12, 0, 0 }, RightShoulder = { 60, 0, -34 }, LeftShoulder = { 60, 0, 34 }, RightElbow = { 80, 0, 0 }, LeftElbow = { 80, 0, 0 }, Root = { 0, 0, 0, 0, -0.5, 0 }, RightHip = { 44, 0, 8 }, LeftHip = { 44, 0, -8 }, RightKnee = { -64, 0, 0 }, LeftKnee = { -64, 0, 0 } } },
	{ 0.2, { Waist = { 16, 0, 0 }, Neck = { 4, 0, 0 }, RightShoulder = { 76, 0, 82 }, LeftShoulder = { 76, 0, -82 }, RightElbow = { 4, 0, 0 }, LeftElbow = { 4, 0, 0 }, Root = { 0, 0, 0, 0, 0.05, 0 }, RightHip = { 6, 0, 14 }, LeftHip = { 6, 0, -14 }, RightKnee = { -8, 0, 0 }, LeftKnee = { -8, 0, 0 } }, true },
	{ 0.38, { Waist = { 18, 0, 0 } } },
	{ 0.6, REST },
} }
local FLUNG = { dur = 0.8, fly = true, keys = { -- spat out: tumbling, dripping
	{ 0, { Waist = { 20, 0, 0 }, Neck = { 20, 0, 0 }, RightShoulder = { 150, 0, 40 }, LeftShoulder = { 130, 0, -60 }, RightElbow = { 20, 0, 0 }, LeftElbow = { 10, 0, 0 }, Root = { 60, 0, 0 }, RightHip = { 50, 0, 14 }, LeftHip = { 20, 0, -16 }, RightKnee = { -30, 0, 0 }, LeftKnee = { -50, 0, 0 } } },
	{ 0.4, { Root = { 90, 0, 20 }, RightHip = { 10, 0, 14 }, LeftHip = { 60, 0, -16 } } },
	{ 0.8, REST },
} }
local FLINCH = { dur = 0.28, soft = true, keys = {
	{ 0, {} },
	{ 0.05, { Waist = { 20, 30, 0 }, Neck = { 18, 0, 0 }, RightShoulder = { 20, 0, 56 }, LeftShoulder = { 20, 0, -44 } }, true },
	{ 0.28, REST },
} }

------------------------------------------------------------ sound: wet and dull, the sharp highs taken away
local soft = Instance.new("SoundGroup")
soft.Name = "TrapSounds"
local dull = Instance.new("EqualizerSoundEffect")
dull.HighGain, dull.MidGain, dull.LowGain = -15, -1, 2
dull.Parent = soft
soft.Parent = game:GetService("SoundService")
task.spawn(function()
	local bank = {}
	for _, n in ipairs({ "splat", "squish", "mush", "chomp", "chomp2", "munch", "munch2", "gulp", "burp", "gurgle", "bubbles", "glug", "whoosh", "dirt", "thud", "rustle", "creak", "creak2", "boom2" }) do
		local s = Instance.new("Sound")
		s.Name, s.SoundId, s.Parent = n, FX.Snd[n], soft
		bank[#bank + 1] = s
	end
	game:GetService("ContentProvider"):PreloadAsync(bank)
end)
local PART = { -- these recordings start with silence
	squish = NumberRange.new(0.72, 2.05), whoosh = NumberRange.new(0.42, 3), gulp = NumberRange.new(0.54, 1), gurgle = NumberRange.new(0.3, 0.98),
	rustle = NumberRange.new(0.72, 4.7), bubbles = NumberRange.new(0.4, 17.5), glug = NumberRange.new(0.25, 10.8),
}
local function begin(s, name)
	s.SoundGroup = soft
	if PART[name] then s.PlaybackRegionsEnabled, s.PlaybackRegion, s.LoopRegion = true, PART[name], PART[name] end
	s:Play()
	return s
end
local function sound(name, at, volume, speed, seconds) return begin(FX.sound(name, at, volume, speed, seconds), name) end
local function loop(name, part, volume, speed)
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed, s.Looped, s.RollOffMinDistance, s.RollOffMaxDistance = FX.Snd[name], volume, speed, true, 20, 150
	s.Parent = part
	return begin(s, name)
end
local function hush(s, t)
	if not s then return end
	FX.tween(s, t or 0.3, { Volume = 0 })
	FX.gone(s, (t or 0.3) + 0.1)
end

------------------------------------------------------------ small things
local function splat(pos, color, size, life)
	local g, n = V.ground(pos, 3, 12)
	if not g then return end
	n = n or UP
	local q = V.piece("pmSplat", color)
	local cf = CFrame.fromMatrix(g + n * (0.03 + rand() * 0.05), n:Cross(V3(0.31, 0.1, 0.94)).Unit, n) * A(0, rand() * 6, 0)
	FX.run(life, function(_, t)
		local out = 0.2 + 0.8 * FX.out(min(1, t / 0.2))
		local dry = 1 - FX.smooth((t - life + 0.5) / 0.5)
		V.put(q, cf, V3(size * out * (0.55 + 0.45 * dry), size * 0.5 * dry + 0.01, size * out * (0.55 + 0.45 * dry)))
	end, function() q.p:Destroy() end)
end
local function splash(pos, color, size, dur)
	local q = V.piece("pmSplash", color)
	local cf = C(pos) * A(0, rand() * 6, 0)
	FX.run(dur or 0.44, function(k)
		local up = k < 0.32 and FX.out(k / 0.32) or 1 - FX.inn((k - 0.32) / 0.68)
		local wide = size * (0.35 + 0.75 * FX.out(k))
		V.put(q, cf, V3(wide, size * 1.25 * up + 0.02, wide))
	end, function() q.p:Destroy() end)
end
local function drops(pos, color, n, size, power, push) V.fling("ccDrop", color, pos, n, { size = size, power = power, life = 0.6, up = 0.45, fall = 84, push = push }) end
local function drip(pos, color, size) -- one drop that simply falls
	local q = V.piece("ccDrop", color)
	local g = V.ground(pos, 0, 20)
	local v, y = 0, pos.Y
	FX.run(0.9, function(k, _, dt)
		v += 70 * dt
		y -= v * dt
		if g and y < g.Y then y = g.Y - 50 end
		V.put(q, C(pos.X, y, pos.Z), V3(size, size * (1 + v * 0.02), size) * min(1, k * 8))
	end, function() q.p:Destroy() end)
end
local function puff(pos, color, n, size, o) -- a soft little cloud
	o = o or {}
	FX.burst(pos, n, { tex = "smoke", color = color, size = { { 0, size * 0.4 }, { 0.4, size }, { 1, size * 1.4 } }, fade = { { 0, 0.4 }, { 0.5, 0.66 }, { 1, 1 } }, life = { 0.5, 1 }, speed = { 2, o.speed or 7 }, spread = 60, drag = 3, accel = V3(0, o.lift or 5, 0), spin = { -60, 60 }, add = 0.2, lit = 0.8, glow = 1.6 })
end
local function shout(words, on, high, look, width, small) -- in the game's own letters
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Size, gui.AlwaysOnTop, gui.StudsOffsetWorldSpace = "TrapShout", UDim2.fromOffset(width, small and 34 or 54), true, V3(0, high, 0)
	local a = typeof(on) == "Vector3" and FX.anchor(on) or nil
	gui.Adornee = a or on
	local text, line = Instance.new("TextLabel"), Instance.new("UIStroke")
	text.BackgroundTransparency, text.AnchorPoint, text.Position, text.Size = 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	text.Font, text.TextScaled, text.Text, text.TextColor3 = UI.FontDisplay, true, words, look.bright
	line.Thickness, line.Color, line.Parent = small and 3 or 4, look.ink, text
	text.Parent = gui
	gui.Parent = FX.gui
	local tilt = rand() < 0.5 and -8 or 8
	FX.run(small and 0.8 or 1.05, function(k, t)
		local s = t < 0.16 and FX.back(t / 0.16) or 1
		text.Size, text.Rotation = UDim2.fromScale(s, s), tilt * (1 - FX.out(min(1, t / 0.35))) + sin(t * 18) * 5 * (1 - k)
		gui.StudsOffsetWorldSpace = V3(0, high + 2 * k, 0)
		local fade = FX.smooth((k - 0.72) / 0.28)
		text.TextTransparency, line.Transparency = fade, fade
	end, function() gui:Destroy() if a then a:Destroy() end end)
end
local function flinch(model)
	if model and model:FindFirstChild("UpperTorso") and not model:GetAttribute("IsBoss") then V.pose(model, FLINCH) end
end

------------------------------------------------------------ out of sight: the hero inside the plant, the enemy inside the mouth
local hidden = {}
local function hide(model)
	if model and not hidden[model] then hidden[model] = { parts = {}, next = 0 } end
end
local function show(model)
	local h = model and hidden[model]
	if not h then return end
	hidden[model] = nil
	for _, p in ipairs(h.parts) do if p.Parent then p.LocalTransparencyModifier = 0 end end
end
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for model, h in pairs(hidden) do
		if not model.Parent then
			hidden[model] = nil
		else
			if now >= h.next then
				h.next, h.parts = now + 0.4, {}
				for _, d in ipairs(model:GetDescendants()) do if d:IsA("BasePart") or d:IsA("Decal") then h.parts[#h.parts + 1] = d end end
			end
			for _, p in ipairs(h.parts) do p.LocalTransparencyModifier = 1 end
		end
	end
end)

------------------------------------------------------------ the doll: a copy of the caught enemy that can be shaken, chewed and swallowed
local Doll = {}
Doll.__index = Doll
local function newDoll(model, fit) -- fit: the longest it may be
	local root = rootOf(model)
	if not root then return nil end
	local was = model.Archivable
	model.Archivable = true
	local ok, c = pcall(model.Clone, model)
	model.Archivable = was
	if not ok or not c then return nil end
	local mid = root.CFrame
	local self = setmetatable({ model = c, list = {}, parts = {}, cfs = {}, k = 1, shown = 1 }, Doll)
	local pivots, lo, hi = {}, 1e9, -1e9
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") then
			if d.Transparency > 0.98 or d.Name == "HumanoidRootPart" then
				d.Transparency = 1
			else
				local rel, name = mid:ToObjectSpace(d.CFrame), d.Name:lower()
				local side = name:find("left") and "L" or name:find("right") and "R" or ""
				local limb = side ~= "" and ((name:find("leg") or name:find("foot")) and "leg" .. side or (name:find("arm") or name:find("hand")) and "arm" .. side) or nil
				local mesh = d:FindFirstChildOfClass("SpecialMesh")
				self.list[#self.list + 1] = { p = d, rel = rel, size = d.Size, limb = limb, mesh = mesh and mesh.MeshType == Enum.MeshType.FileMesh and mesh or nil, scale = mesh and mesh.Scale }
				self.parts[#self.parts + 1] = d
				local top = (rel * C(0, d.Size.Y / 2, 0)).Position
				if limb and (not pivots[limb] or top.Y > pivots[limb].Y) then pivots[limb] = top end
				lo, hi = min(lo, rel.Position.Y - d.Size.Y / 2), max(hi, top.Y)
			end
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.LocalTransparencyModifier = true, false, false, false, 0
		elseif d:IsA("Humanoid") then -- stays, the clothes need it
			d.EvaluateStateMachine, d.RequiresNeck, d.BreakJointsOnDeath = false, false, false
			d.DisplayDistanceType, d.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
		elseif d:IsA("Decal") then
			d.LocalTransparencyModifier = 0
		elseif d:IsA("JointInstance") or d:IsA("Constraint") or d:IsA("WeldConstraint") or d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("LayerCollector") or d:IsA("Highlight") or d:IsA("BodyMover") or d:IsA("ForceField") or d:IsA("Folder") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then
			task.defer(d.Destroy, d)
		end
	end
	if #self.list == 0 then c:Destroy() return nil end
	self.pivots, self.tall = pivots, max(hi - lo, 1)
	self.fit = min(1, fit / self.tall)
	c.Name = "Doll"
	c.Parent = V.folder
	return self
end
function Doll:pose(cf, k, kick, t) -- k: size on top of the fit, kick: how wildly the limbs go
	if self.dead then return end
	k = max(0.05, k * self.fit)
	if math.abs(k - self.k) > 0.02 then
		self.k = k
		for _, e in ipairs(self.list) do
			e.p.Size = e.size * k
			if e.mesh then e.mesh.Scale = e.scale * k end
		end
	end
	local turn = {}
	for limb, at in pairs(self.pivots) do
		local leg, s = limb:sub(1, 3) == "leg", limb:sub(4) == "L" and 0 or pi
		local pv = C(at * self.k)
		turn[limb] = pv * A((leg and sin(t * 23 + s) * 0.8 or sin(t * 19 + s) * 0.6) * kick, 0, (s == 0 and -1 or 1) * (leg and 0.12 or 0.5 + 0.3 * sin(t * 15)) * kick) * pv:Inverse()
	end
	for i, e in ipairs(self.list) do
		local rel = C(e.rel.Position * self.k) * e.rel.Rotation
		if e.limb and turn[e.limb] then rel = turn[e.limb] * rel end
		self.cfs[i] = cf * rel
	end
	workspace:BulkMoveTo(self.parts, self.cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
function Doll:kill()
	if self.dead then return end
	self.dead = true
	self.model:Destroy()
end

------------------------------------------------------------ the plant itself: bulb, leaves, neck and the big mouth
local Trap = {}
Trap.__index = Trap
-- s: length of the head. o: legs (how many), links, leaves on the neck
local function newTrap(look, s, o)
	o = o or {}
	local T = setmetatable({ look = look, s = s, q = {}, legs = {}, rosette = {}, hurt = 0, dry = 0 }, Trap)
	local function p(name)
		local q = V.piece(name, look.tint)
		T.q[#T.q + 1] = q
		return q
	end
	T.top, T.low, T.collar, T.bulb = p("ftJawTop"), p("ftJawLow"), p("ftCollar"), p("ftBulb")
	T.tongue = V.piece("pmAril", look.tongue)
	T.neck = V.vine({ n = o.links or 10, r = s * 0.125, tip = 0.82, look = look.vine, bare = true, leaves = o.leaves or 3, leaf = s * 0.22, thorns = 5, thorn = s * 0.15, bitsTo = 0.8 })
	for i = 1, 6 do T.rosette[i] = { q = p("ftLeaf"), a = i / 6 * 2 * pi + rand() * 0.3, len = 0.86 + rand() * 0.28, ph = rand() * 6 } end
	for i = 1, o.legs or 0 do T.legs[i] = { a = (i - 0.5) / o.legs * 2 * pi, v = V.vine({ n = 6, r = s * 0.075, tip = 0.42, look = look.vine, thorns = 2, thorn = s * 0.08, bitsTo = 0.5 }) } end
	return T
end
-- base: the ground it stands on (looks along -Z). head: the hinge of the jaws (looks along -Z).
-- o: open (angle of the mouth), grow (body 0 to 1), head (size of the head 0 to 1), lift (bulb above the ground), sq (squash), swell (bulb), gulp (0 to 1 down the neck), tongue (0 to 1), droop (leaves)
function Trap:draw(base, head, o)
	if self.dead then return end
	local s, open, grow, look = self.s, o.open or 0.2, o.grow or 1, self.look
	local h, sq = s * (o.head or 1), o.sq or ONE
	V.put(self.top, head * A(open * 0.6, 0, 0), sq * h)
	V.put(self.low, head * A(-open * 0.4, 0, 0) * A(0, 0, pi), sq * h)
	V.put(self.collar, head * C(0, 0, 0.22 * h) * A(-pi / 2, 0, 0), h * 0.56)
	local out = o.tongue or 0
	V.put(self.tongue, head * A(-open * 0.4, 0, 0) * C(0, -0.03 * h, -(0.52 + 0.34 * out) * h) * A(-pi / 2 - 0.12 - out * (0.35 + 0.12 * sin(os.clock() * 9)), 0, 0), V3(0.42, 0.72 + 0.3 * out, 0.14) * h)
	local b, lift = s * 0.52 * grow * (o.swell or 1), (o.lift or 0) * grow
	V.put(self.bulb, base * C(0, lift - 0.08 * b, 0), V3(b, b * (2 - (o.swell or 1)), b) + V3(0.01, 0.01, 0.01))
	local t = os.clock()
	for _, l in ipairs(self.rosette) do
		V.put(l.q, base * A(0, l.a, 0) * C(0, lift + 0.2 * b, 0.34 * b) * A(rad(-26 + (o.droop or 0) * 50) + sin(t * 2.1 + l.ph) * 0.07, 0, 0), s * 0.56 * grow * l.len)
	end
	local p0, p3 = (base * C(0, lift + b * 0.84, 0)).Position, (head * C(0, 0, 0.14 * h)).Position
	local far = (p3 - p0).Magnitude
	local p1 = p0 + base.UpVector * far * 0.5 - base.LookVector * far * 0.3
	local p2 = p3 - head.LookVector * far * 0.62
	local g = o.gulp
	self.neck:draw(function(u) return curve(p0, p1, p2, p3, u) end, max(0.02, min(1, grow * 1.05)), g and function(k) return 1 + 1.15 * exp(-((k - (1 - g)) / 0.13) ^ 2) end or nil)
	-- colour: red for a moment when it is hit, brown when it withers
	local hurt, dry = math.floor(self.hurt * 8 + 0.5) / 8, math.floor((o.dry or 0) * 8 + 0.5) / 8
	if self.was ~= hurt + dry * 10 then
		self.was = hurt + dry * 10
		for _, q in ipairs(self.q) do q.p.Color = look.tint:Lerp(look.dead, dry):Lerp(look.hurt, hurt) end
		self.neck:tint(hurt > 0 and look.hurt or look.dead, max(hurt, dry) * 0.8)
	end
end
function Trap:kill()
	if self.dead then return end
	self.dead = true
	for _, q in ipairs(self.q) do q.p:Destroy() end
	self.tongue.p:Destroy()
	self.neck:kill()
	for _, l in ipairs(self.legs) do l.v:kill() end
end
local function mouth(head, h, deep) return head * C(0, 0, -deep * h) end

------------------------------------------------------------ 1. THE WALKING FLYTRAP
local SIZE = 6.2 -- length of the hero's head as a plant
local RADIUS = 7 -- CATCH_RADIUS in FlytrapHandler
local live = {} -- [character] = state
local mine = { bite = -9, spew = -9 }

-- the camera steps back while you are a plant, and is where it was afterwards
local zoom
local function camOut(hum, dist, lift) -- how far back and up, if not as for the flytrap
	dist, lift = dist or 17, lift or 2.6
	if zoom then return end
	local cam = workspace.CurrentCamera
	zoom = { low = lp.CameraMinZoomDistance, high = lp.CameraMaxZoomDistance, was = (cam.CFrame.Position - cam.Focus.Position).Magnitude, off = hum.CameraOffset, hum = hum, lift = lift, dist = dist }
	local from = max(zoom.was, zoom.low)
	FX.run(0.4, function(k)
		if not zoom then return end
		lp.CameraMinZoomDistance = min(from + (max(dist, from) - from) * FX.smooth(k), zoom.high)
		hum.CameraOffset = V3(0, lift * FX.smooth(k), 0)
	end)
end
local function camBack()
	local z = zoom
	if not z then return end
	zoom = nil
	lp.CameraMinZoomDistance = z.low
	FX.run(0.35, function(k) if not zoom and z.hum.Parent then z.hum.CameraOffset = V3(0, z.lift * (1 - FX.smooth(k)), 0):Lerp(z.off, k) end end)
	if z.was < z.dist - 1 then
		lp.CameraMaxZoomDistance = max(z.was, z.low)
		task.delay(0.12, function() lp.CameraMaxZoomDistance = z.high end)
	end
end

local function footOf(S)
	if S.still then
		if (S.root.Position - S.stillAt).Magnitude > 1 then S.stillAt, S.still = S.root.Position, V.ground(S.root.Position, 2, 12) or S.root.Position - UP * 3 end -- a shadow clone changes places with its hero
		return S.still
	end
	local r, h = S.root, S.hum
	return r.Position - UP * (r.Size.Y / 2 + (h and h.RigType == Enum.HumanoidRigType.R15 and h.HipHeight or 2))
end
local function clearDig(S)
	for _, q in ipairs(S.soil or {}) do q.p:Destroy() end
	S.soil = nil
	for _, q in ipairs(S.stakes or {}) do q.p:Destroy() end
	S.stakes = nil
	if S.ring then S.ring.kill() S.ring = nil end
	hush(S.rumble, 0.2)
	S.rumble = nil
end
local function drop(S)
	if live[S.char] == S then live[S.char] = nil end
	if S.gone then return end
	S.gone = true
	if S.job then S.job.stop = true end
	clearDig(S)
	if S.trap then S.trap:kill() end
	if S.food then
		if S.food.doll then S.food.doll:kill() end
		if not S.food.eaten then show(S.food.model) end
		S.food = nil
	end
	if S.hurtConn then S.hurtConn:Disconnect() end
	show(S.char)
	if S.mine then camBack() end
end

local function dirtSpray(p, side, power) -- two fans of earth, left and right of the way
	for s = -1, 1, 2 do FX.shatter(p + side * s * 0.9, 1, { color = V.Dirt[rand(1, 3)], size = 0.5, power = power * (0.7 + rand() * 0.5), fall = 60, up = 0.9, life = 0.6, from = 0.3 }) end
end

local function stepDig(S, dt)
	local p = footOf(S)
	local t, look = S.t, S.look
	local moved = (p - S.last) * FLAT
	S.last = p
	S.speed += (min(moved.Magnitude / max(dt, 1e-3), 60) - S.speed) * ease(0, 10, dt)
	S.dir = S.dir:Lerp(moved.Magnitude > 0.03 and moved.Unit or flat(S.root.CFrame.LookVector), ease(0, 9, dt))
	S.dir = flat(S.dir)
	local run = clamp(S.speed / 30, 0, 1)
	local side = V3(-S.dir.Z, 0, S.dir.X)
	local up = FX.back(min(1, t / 0.3))
	local shiver = sin(t * 31) * 0.05 * (0.4 + run)
	local face = CFrame.lookAt(p, p + S.dir)
	local lump, top, low, collar, fin1, fin2 = table.unpack(S.soil)
	V.put(lump, face * C(shiver, -0.12, 0.35 + run * 0.5) * A(0, sin(t * 3) * 0.2, 0), V3(1.75, 1.7 + shiver * 4 + run * 0.5, 2.15 + run * 0.7) * up)
	-- the snout: looks out of the earth like the fin of a shark, sniffs, and snaps when there is something to eat
	if S.mine and t > (S.lookAt or 0) then
		S.lookAt = t + 0.08
		S.prey = false
		for _, e in ipairs(Targets.getAll(S.char, false)) do
			local d = e.root.Position - S.root.Position
			if (d * FLAT).Magnitude <= RADIUS and math.abs(d.Y) <= 9 then S.prey = true break end
		end
	end
	S.want = S.want + ((S.prey and 1 or 0) - S.want) * ease(0, 12, dt)
	local open = (0.28 + 0.14 * sin(t * 7)) * (1 - S.want) + (0.25 + 0.65 * math.abs(sin(t * 15))) * S.want
	local s = 3.1 * up
	local head = CFrame.lookAt(p, p + S.dir) * C(sin(t * 4.3) * 0.18, -0.55 + sin(t * 9) * 0.12 * (0.5 + run) + S.want * 0.35, -0.2 - run * 0.4) * A(rad(46 - run * 14 + sin(t * 5) * 5), sin(t * 2.6) * 0.28 * (1 - run), 0)
	V.put(top, head * A(open * 0.6, 0, 0), s)
	V.put(low, head * A(-open * 0.4, 0, 0) * A(0, 0, pi), s)
	V.put(collar, head * C(0, 0, 0.27 * s) * A(-pi / 2, 0, 0), s * 0.62)
	for i, fin in ipairs({ fin1, fin2 }) do
		local k = i == 1 and -1 or 1
		V.put(fin, face * C(k * 0.9, 0.1, 0.7) * A(0, k * (0.9 - run * 0.5), 0) * A(rad(-30 + 14 * sin(t * 12 + i)), 0, 0), 2.1 * up)
	end
	-- the way it takes: earth heaves up and settles again
	S.path += moved.Magnitude
	if S.path > 1.25 then
		S.path = 0
		bits.mound(p - S.dir * 1.6 + side * (rand() - 0.5) * 0.8 - UP * 0.15, 0.75 + rand() * 0.45, 1.1, look.vine)
		dirtSpray(p, side, 15)
		if rand() < 0.35 then FX.burst(p + UP * 0.3, 2, { tex = "smoke", color = rgb(150, 116, 84), size = { { 0, 0.8 }, { 1, 3 } }, fade = { { 0, 0.5 }, { 1, 1 } }, life = { 0.4, 0.8 }, speed = { 2, 5 }, drag = 2, add = 0, lit = 1, glow = 1.6 }) end
	elseif run < 0.1 and t > (S.fidget or 0.6) then
		S.fidget = t + 0.5 + rand() * 0.5
		dirtSpray(p, side, 9)
	end
	if S.rumble then S.rumble.Volume, S.rumble.PlaybackSpeed = 0.12 + 0.4 * run, 0.75 + 0.2 * run end
	if S.ring then -- only you see how far the jaws reach
		local col = rgb(255, 92, 70):Lerp(look.glow, S.want)
		S.ring.part.CFrame = C(p + UP * 0.22)
		S.ring.set((RADIUS * 2.12) * up * (1 + 0.025 * sin(t * (6 + 8 * S.want))), 0.22, t * 30)
		for _, i in ipairs(S.ring.img) do i.ImageColor3 = col end
		for i, q in ipairs(S.stakes) do
			local a = i / #S.stakes * 2 * pi + t * 0.5
			local out = V3(cos(a), 0, sin(a))
			local at = p + out * RADIUS * up
			V.put(q, CFrame.lookAt(at - UP * 0.1, at - UP * 0.1 - out) * A(-0.15 - 0.55 * S.want - 0.1 * sin(t * 9 + i), 0, 0), V3(0.85, 1.25 + 0.65 * S.want, 0.85) * up)
		end
	end
end

local function act(S, kind, o)
	o = o or {}
	o.kind, o.t = kind, 0
	S.act = o
	return o
end

local function stepLegs(S, base, dt, grow, air)
	local T = S.trap
	local s = T.s
	local lead = S.vel * 0.13
	local b = s * 0.52 * grow
	for i, l in ipairs(T.legs) do
		local a = l.a
		local out = base:VectorToWorldSpace(V3(cos(a), 0, sin(a)))
		local want = base.Position + out * s * 0.5 * grow + lead
		if not l.foot or (l.foot - base.Position).Magnitude > s * 1.6 then l.foot = want end
		if air then
			l.foot = l.foot:Lerp(base.Position + out * s * 0.3 - UP * 0.4, ease(0, 14, dt))
			l.go = nil
		elseif not l.go and ((l.foot - want) * FLAT).Magnitude > s * 0.2 and (S.lastLeg ~= i) and S.t > (S.nextLeg or 0) then
			S.nextLeg, S.lastLeg = S.t + 0.055, i
			local g = V.ground(want, 3, 7)
			l.go, l.from, l.to = 0, l.foot, g or want
		end
		if l.go then
			l.go = min(1, l.go + dt / 0.17)
			l.foot = l.from:Lerp(l.to + lead * 0.4, FX.smooth(l.go)) + UP * sin(l.go * pi) * s * 0.16
			if l.go >= 1 then
				l.go, l.foot = nil, l.to
				if rand() < 0.5 then puff(l.to, rgb(150, 120, 90), 1, 1.3, { speed = 3, lift = 2 }) end
				sound("thud", l.to, 0.07, 1.5)
			end
		end
		local p0 = (base * C(0, (S.lift or 0) + b * 0.42, 0)).Position + out * b * 0.36
		local p2 = l.foot - UP * 0.15
		local knee = p0:Lerp(p2, 0.55) + UP * s * 0.2 * grow + out * s * 0.1
		l.v:draw(function(u) local q = 1 - u return p0 * q * q + knee * 2 * q * u + p2 * u * u end, max(0.02, grow))
	end
end

local function feed(S, model, how) -- the caught one: hidden, and its doll takes its place
	if S.food or not model or not model.Parent then return end
	local F = { model = model, how = how, t = 0, eaten = how == "gulp" }
	if how == "bite" then return end
	F.doll = newDoll(model, SIZE * 0.92)
	local r = rootOf(model)
	local g = footOf(S)
	F.from = C((r and (r.Position - g).Magnitude < 9 and V3(r.Position.X, 0, r.Position.Z) or V3(g.X, 0, g.Z)) + UP * (g.Y + 3)) * CFrame.lookAt(Vector3.zero, -flat(S.aim)).Rotation
	S.food = F
	hide(model)
	if F.eaten then task.delay(9, show, model) end
	if model == lp.Character then
		FX.edge("veil", rgb(120, 20, 40), 1.2, 0.8)
		FX.shake(0.9)
	end
end

local function stepUp(S, dt)
	local T, t = S.trap, S.t
	local look = S.look
	local g = footOf(S)
	local vel = (g - S.last) / max(dt, 1e-3)
	S.last = g
	S.vel = S.vel:Lerp(vel.Magnitude < 60 and vel * FLAT or Vector3.zero, ease(0, 12, dt))
	local speed = S.vel.Magnitude
	S.walk += speed * dt * 0.62
	local a = S.act
	if a then a.t += dt end
	S.body = flat(S.body:Lerp(flat(S.root.CFrame.LookVector), ease(0, 8, dt)), S.body)
	local aim = a and a.dir or (S.aimFn and S.aimFn()) or flat(S.root.CFrame.LookVector)
	S.aim = flat(S.aim:Lerp(aim, ease(0, a and a.dir and 30 or 11, dt)), aim)
	local side = V3(-S.aim.Z, 0, S.aim.X)
	local base = CFrame.lookAt(g, g + S.body)
	local rise = FX.smooth((t - 0.27) / 0.4)
	local grow = t < 0.2 and 0 or FX.back(min(1, (t - 0.2) / 0.42))
	local stride = min(1, speed / 7)

	-- how it stands
	local at = UP * (7.1 + sin(S.walk * 2) * 0.28 * stride + sin(t * 1.9) * 0.16) + S.aim * 2.1 + side * (sin(t * 1.3) * 0.32 + sin(S.walk) * 0.4 * stride)
	local pitch, yaw, roll = -0.1 + sin(t * 1.7) * 0.05, sin(t * 0.9) * 0.08, sin(S.walk) * 0.07 * stride
	local open, tongue, sq, swell, gulp = 0.24 + 0.07 * sin(t * 2.3), 0, ONE, 1 + 0.025 * sin(t * 3), nil
	local push = Vector3.zero
	local size = 1
	local F = S.food
	if F then
		F.t += dt
		if not F.eaten or F.held then open, pitch = 0.46, pitch + 0.14 end
	end

	-- out of the ground: straight up around the prey, then shut
	if t < 0.27 then
		local up = FX.out(min(1, t / 0.15))
		at, pitch, yaw, roll = UP * (-6.5 + 6.7 * up), pi / 2, 0, 0
		size = 1.34
		open = t < 0.16 and 0.5 + 1.6 * FX.smooth(t / 0.13) or 2.1 + ((F and 0.4 or 0.02) - 2.1) * FX.inn(min(1, (t - 0.16) / 0.08))
		S.pos, S.v = g + at, Vector3.zero
	elseif rise < 1 then
		at = (UP * 0.2):Lerp(at, rise)
		pitch = pi / 2 + (pitch - pi / 2) * rise
		size = 1.34 - 0.34 * rise
	end
	if t >= 0.235 and once(S, "bang") then
		local p = g + UP * 6
		sound("chomp", p, 1, 0.62) sound("mush", p, 0.7, 0.7) sound("boom2", p, 0.35, 1.3)
		shout("CHOMP!", S.root, 8, look, 230)
		FX.shake(0.95, g)
		bits.wave(g, look.glow, 5, 24, 0.45)
		drops(p + UP * 1.5, look.drool, 12, 0.55, 26)
		V.leaves(g + UP * 2, 10, { look = look.vine, power = 26, up = 0.5 })
	end

	if a then
		local k = a.t
		if a.kind == "munch" then
			if k < 0.1 then
				local m = FX.smooth(k / 0.1)
				open, pitch = open + 0.55 * m, pitch + 0.26 * m
			elseif k < 0.15 then
				local m = (k - 0.1) / 0.05
				open, pitch = 1.01 - 0.85 * m, pitch + 0.26 - 0.5 * m
			else
				local m = FX.smooth((k - 0.15) / 0.26)
				open, pitch, yaw = 0.16 + (open - 0.16) * m, pitch - 0.24 * (1 - m), yaw + sin((k - 0.15) * 36) * 0.34 * exp(-(k - 0.15) * 6.5)
				local q = sin(min(1, (k - 0.13) / 0.2) * pi)
				sq = V3(1 + 0.1 * q, 1 - 0.16 * q, 1 + 0.05 * q)
			end
			if k > 0.13 and once(a, "crunch") then
				local p = mouth(S.head, SIZE, 0.75).Position
				sound(a.n % 2 == 0 and "munch" or "munch2", p, 0.8, 0.66 + a.n * 0.03) sound("squish", p, 0.45, 0.8 + rand() * 0.2)
				drops(p, look.drool, 6, 0.4, 17)
				splat(p, look.drool, 1.1 + rand() * 0.8, 3)
				FX.shake(0.28, p)
				if F and F.model == lp.Character then FX.edge("veil", rgb(170, 20, 44), 0.4, 0.75) FX.shake(0.6) end
			end
			if k > 0.5 then S.act = nil end
		elseif a.kind == "bite" then
			if a.to and a.to.Parent and k < 0.19 then -- somebody is there: the jaws close around them, not behind them
				local d = (a.to.Position - g) * FLAT
				a.dir, a.far = flat(d, a.dir), clamp(d.Magnitude - 2.1 - SIZE * 0.6, -1.5, 4.6)
			end
			local far = a.far or 4.6
			if k < 0.09 then
				local m = FX.smooth(k / 0.09)
				push, open, pitch = -S.aim * 1.7 * m + UP * 0.7 * m, open + 1.15 * m, pitch + 0.3 * m
			elseif k < 0.175 then
				local m = FX.inn((k - 0.09) / 0.085)
				push, open, pitch, tongue = (-S.aim * 1.7 + UP * 0.7):Lerp(S.aim * far - UP * 3.1, m), 1.4, pitch + 0.3 - 0.34 * m, 0.7
			else
				local m = FX.smooth((k - 0.24) / 0.3)
				push = (S.aim * far - UP * 3.1) * (1 - m)
				open = k < 0.215 and 1.4 * (1 - (k - 0.175) / 0.04) or 0.02 + (open - 0.02) * m
				yaw += sin((k - 0.2) * 40) * 0.16 * exp(-(k - 0.2) * 9)
				local q = sin(clamp((k - 0.19) / 0.16, 0, 1) * pi)
				sq = V3(1 + 0.12 * q, 1 - 0.15 * q, 1 + 0.08 * q)
			end
			if k > 0.09 and once(a, "swing") then sound("whoosh", S.root, 0.5, 0.75) end
			if k > 0.2 and once(a, "snap") then
				local p = mouth(S.head, SIZE, 0.7).Position
				sound(rand() < 0.5 and "chomp" or "chomp2", p, 0.8, 0.68) sound("mush", p, 0.35, 0.9)
				drops(p, look.drool, 5, 0.42, 16, S.aim * 8)
				FX.shake(0.4, p)
				FX.burst(p, 1, { tex = "ring", color = look.bright, size = { { 0, 1 }, { 1, 6 } }, fade = { { 0, 0.2 }, { 1, 1 } }, life = { 0.2, 0.2 }, glow = 2 })
			end
			if k > 0.56 then S.act = nil end
		elseif a.kind == "gulp" then -- down in one piece
			local up = FX.smooth((k - 0.06) / 0.2) * (1 - FX.smooth((k - 0.62) / 0.25))
			pitch, open = pitch + 1.05 * up, k < 0.07 and 0.8 or 0.03 + 0.12 * math.abs(sin(k * 26)) * (k < 0.4 and 1 or 0)
			push = UP * 0.8 * up - S.aim * 0.6 * up
			if k > 0.32 and k < 0.86 then gulp = (k - 0.32) / 0.5 end
			swell += 0.3 * sin(clamp((k - 0.76) / 0.34, 0, 1) * pi)
			if k > 0.06 and once(a, "shut") then
				local p = mouth(S.head, SIZE, 0.7).Position
				sound("chomp", p, 0.9, 0.62) drops(p, look.drool, 8, 0.45, 20) FX.shake(0.5, p)
			end
			if k > 0.34 and once(a, "gulp") then
				sound("gulp", S.root, 1.7, 0.8) shout("GULP!", S.root, 8, look, 190)
				if F and F.doll then F.doll:kill() end
			end
			if k > 1.0 and k < 1.42 then -- and the burp after it
				local m = sin((k - 1.0) / 0.42 * pi)
				open, pitch, tongue, yaw = 0.24 + 0.75 * m, pitch + 0.3 * m, m, yaw + sin(k * 50) * 0.03 * m
				if once(a, "burp") then
					local p = mouth(S.head, SIZE, 0.9)
					sound("burp", p.Position, 2.4, 0.95)
					puff(p.Position, look.glow, 6, 2.6, { speed = 9 })
					V.fling("ftBone", nil, p.Position, 2, { size = 1.3, power = 17, up = 0.8, life = 1.2, push = S.aim * 9 })
				end
			end
			if k > 1.45 then S.act, S.food = nil, nil end
		elseif a.kind == "ptooey" then -- spits the enemy out
			local m = k < 0.07 and FX.out(k / 0.07) or 1 - FX.smooth((k - 0.2) / 0.3)
			push, open, tongue, pitch = S.aim * 2.6 * m, 0.3 + 1.05 * m, m, pitch + 0.1 * m
			sq = V3(1 - 0.1 * m, 1 - 0.1 * m, 1 + 0.14 * m)
			if k > 0.5 then S.act = nil end
		elseif a.kind == "spew" then -- Digestive Dissolve out of the big mouth
			local m = k < 0.1 and -FX.smooth(k / 0.1) or k < 0.17 and -1 + 2.2 * (k - 0.1) / 0.07 or 1.2 * (1 - FX.smooth((k - 0.26) / 0.3))
			push, open, pitch, tongue = S.aim * 2 * m, 0.3 + max(0, m), pitch + 0.32 * max(0, -m) + 0.2 * max(0, m), max(0, m)
			if k > 0.6 then S.act = nil end
		end
	end

	-- the end of it: the plant withers, the hero jumps out
	local sink, droop, dry = 0, 0, 0
	if S.ending then
		S.ending += dt
		local e = S.ending
		local m = FX.smooth(e / 0.42)
		sink, droop, dry = 3.4 * FX.inn(min(1, e / 0.6)), m, m
		grow *= 1 - FX.smooth((e - 0.2) / 0.4)
		size *= 1 - 0.8 * FX.smooth((e - 0.24) / 0.36)
		at = at:Lerp(UP * 1.2 + S.aim * 4.4, m)
		pitch, open = pitch - 0.7 * m, 0.24 + 0.5 * m
		tongue = m
		if e > 0.1 and once(S, "out") then
			show(S.char)
			if not S.still then V.pose(S.char, POP) end
			V.leaves(g + UP * 3, 14, { look = look.vine, power = 24, up = 0.6 })
			V.dirt(g, 1.1, 4)
			sound("rustle", S.root, 1.3, 0.9) sound("squish", S.root, 0.5, 1)
			if S.mine then camBack() end
		end
		if e > 0.62 then drop(S) return end
	end

	-- the head hangs on a spring, so it lags behind and swings through
	local goal = g + at - UP * sink
	if t >= 0.27 then
		local n = dt > 0.022 and 2 or 1
		for _ = 1, n do
			local h = min(dt / n, 0.03)
			S.v += ((goal - S.pos) * 190 - S.v * 19) * h
			S.pos += S.v * h
		end
		if (S.pos - goal).Magnitude > 9 then S.pos, S.v = goal, Vector3.zero end
	end
	S.head = CFrame.lookAt(S.pos + push, S.pos + push + S.aim) * A(pitch, yaw, roll)
	S.lift = 0.75 + math.abs(sin(S.walk * 2)) * 0.22 * stride
	T.hurt = max(0, T.hurt - dt * 6)
	base = base * C(0, -sink, 0) * A(0.05 * stride, 0, sin(S.walk) * 0.05 * stride)
	T:draw(base, S.head, { open = open, grow = grow, head = size, lift = S.lift, sq = sq, swell = swell, gulp = gulp, tongue = tongue, droop = droop, dry = dry })
	stepLegs(S, base, dt, max(0, min(1.05, grow)), S.hum and not S.still and S.hum.FloorMaterial == Enum.Material.Air and t > 0.6)

	-- the enemy in the mouth
	if F and F.doll and not F.doll.dead then
		if not F.model.Parent and not F.eaten then F.eaten = true end
		local h = SIZE * size
		local deep = 0
		if a and a.kind == "gulp" then deep = FX.smooth((a.t - 0.1) / 0.24) end
		local lie = CFrame.fromMatrix((S.head * C(0, 0.01 * h, -(0.84 - 0.8 * deep) * h)).Position, S.head.RightVector, -S.head.LookVector, -S.head.UpVector)
		lie *= A(sin(F.t * 13) * 0.1 * (1 - deep), 0, sin(F.t * 17) * 0.12 * (1 - deep))
		local k = FX.smooth((t - 0.24) / 0.2)
		if k < 1 then -- thrown up between the jaws first, so that they really close around it
			local mid = CFrame.new(g + UP * 4.6) * F.from.Rotation * A(0.5, 0, 0.45)
			lie = F.from:Lerp(mid, FX.smooth(F.t / 0.15)):Lerp(lie, k)
		end
		F.doll:pose(lie, 1 - 0.75 * deep, t < 0.24 and 0.5 or 1, F.t)
	end
	if t > (S.drool or 1) then
		S.drool = t + 0.35 + rand() * 0.7
		if not S.ending and not bits.far(g, 90) then drip(mouth(S.head * A(-open * 0.4, 0, 0), SIZE, 0.9).Position + side * (rand() - 0.5) * 3, look.drool, 0.45) end
	end
end

local function step(S, dt)
	S.t += dt
	if not S.char.Parent or not S.root.Parent then drop(S) return end
	if S.phase == "dig" then stepDig(S, dt) else stepUp(S, dt) end
end

-- o: aim (function that gives the direction the head looks in), shadow, still (does not walk)
function M.dig(char, o)
	o = o or {}
	local S = live[char]
	if S then
		if not S.ending then return S end
		drop(S)
	end
	local root = rootOf(char)
	if not root then return end
	local look = lookOf(o.shadow)
	S = { char = char, root = root, hum = char:FindFirstChildOfClass("Humanoid"), look = look, mine = char == lp.Character, phase = "dig", t = 0, aimFn = o.aim, speed = 0, path = 0, want = 0, walk = 0, vel = Vector3.zero, body = flat(root.CFrame.LookVector), aim = flat(root.CFrame.LookVector) }
	if o.still then S.stillAt, S.still = root.Position, V.ground(root.Position, 2, 12) or root.Position - UP * 3 end
	S.dir, S.last = S.body, footOf(S)
	S.soil = { V.piece("vnMound", o.shadow and rgb(150, 110, 120) or nil), V.piece("ftJawTop", look.tint), V.piece("ftJawLow", look.tint), V.piece("ftCollar", look.tint), V.piece("ftLeaf", look.tint), V.piece("ftLeaf", look.tint) }
	if S.mine then
		S.ring = FX.disc("ring", C(S.last), 1, look.glow, { glow = 2.4 })
		S.stakes = {}
		for i = 1, 14 do S.stakes[i] = V.piece("vnThorn", look.glow) end
	end
	live[char] = S
	hide(char)
	V.dirt(S.last, 1.5, 9)
	V.leaves(S.last + UP * 1.5, 7, { look = look.vine, power = 20 })
	bits.mound(S.last - UP * 0.1, 1.5, 1.3, look.vine)
	sound("dirt", root, 0.8, 0.95) sound("rustle", root, 1, 0.9)
	S.rumble = loop("dirt", root, 0.1, 0.8)
	S.job = FX.run(40, function(_, _, dt) step(S, dt) end, function() drop(S) end)
	return S
end

-- breaks out of the ground. how: "eat" (chewed), "gulp" (swallowed whole), "bite" (too big to be lifted), nil (nobody there)
function M.burst(char, model, how, o)
	local S = live[char]
	if not S then S = M.dig(char, o) end
	if not S then return end
	if S.phase ~= "up" then
		local g = footOf(S)
		clearDig(S)
		S.phase, S.t, S.last = "up", 0, g
		S.trap = newTrap(S.look, SIZE, { legs = 5 })
		S.pos, S.v, S.head = g - UP * 6, Vector3.zero, C(g - UP * 6)
		S.aim = S.aimFn and S.aimFn() or S.aim
		V.dirt(g, 2.4, 14)
		bits.mound(g - UP * 0.2, 2.9, 1.6, S.look.vine)
		for i = 1, 6 do local a = i / 6 * 2 * pi bits.mound(g + V3(cos(a), 0, sin(a)) * 3.6 - UP * 0.15, 0.9 + rand() * 0.5, 1.4, S.look.vine) end
		sound("dirt", g + UP, 1, 0.8) sound("creak2", g + UP, 0.5, 0.8)
		FX.shake(0.5, g)
		if S.mine then camOut(S.hum) end
		if S.hum then
			local hp = S.hum.Health
			S.hurtConn = S.hum.HealthChanged:Connect(function(h)
				if h < hp - 0.8 and S.trap and not S.ending then S.trap.hurt = 1 end
				hp = h
			end)
		end
	end
	if model then
		feed(S, model, how)
		if how == "gulp" and S.food then FX.after(max(0, 0.3 - S.t), function() if not S.gone and not S.ending then act(S, "gulp") end end) end
	end
end
function M.munch(char, n)
	local S = live[char]
	if S and S.phase == "up" and not S.ending then act(S, "munch", { n = n or 1 }) end
end
function M.spitOut(char, model, dir) -- the server has let go of the enemy: here it comes
	local S = live[char]
	if S and S.phase == "up" then
		act(S, "ptooey", { dir = dir and flat(dir) or nil })
		local F = S.food
		S.food = nil
		if F then
			if F.doll then F.doll:kill() end
			model = model or F.model
		end
		local p = mouth(S.head, SIZE, 0.9).Position
		local d = dir and flat(dir) or S.aim
		drops(p, S.look.drool, 14, 0.55, 20, d * 22)
		puff(p, S.look.drool, 4, 2)
		sound("splat", p, 0.8, 0.85) sound("squish", p, 0.6, 0.7)
		FX.shake(0.4, p)
	end
	if model then
		show(model)
		V.pose(model, FLUNG)
		local r = rootOf(model)
		if r then
			local e = FX.emitter(r, { tex = "smoke", color = Green.drool, size = { 0.7, 0.1 }, life = { 0.3, 0.6 }, rate = 26, speed = { 0, 2 }, add = 0.3, lit = 0.6 })
			task.delay(0.8, function() e.Enabled = false end)
			FX.gone(e, 1.6)
			FX.after(0.55, function() if r.Parent then splat(r.Position, Green.drool, 2, 3.5) end end)
		end
	end
end
function M.gulp(char, model) -- bitten off or chewed to the end: swallowed
	local S = live[char]
	if not S or S.phase ~= "up" or S.ending then
		return
	end
	if S.food and S.food.model ~= model then
		if S.food.doll then S.food.doll:kill() end
		S.food = nil
	end
	feed(S, model, "gulp")
	if S.food then
		S.food.eaten, S.food.held = true, true
		task.delay(9, show, model)
	end
	local was = S.act
	act(S, "gulp", { dir = was and was.dir })
end
function M.bite(char, dir, own)
	local S = live[char]
	if not S or S.phase ~= "up" or S.ending then return end
	if S.mine and not own and os.clock() - mine.bite < 0.7 then return end
	if own then mine.bite = os.clock() end
	if S.act and S.act.kind == "gulp" then return end
	dir = flat(dir, S.aim)
	local root = S.root
	local to, near = nil, 7 -- who is it for? The nearest one in the circle in front (BITE_AHEAD, BITE_WIDE in FlytrapHandler)
	local owner = Players:GetPlayerFromCharacter(char)
	for _, e in ipairs(Targets.getAll(char, true)) do
		local d = ((e.root.Position - root.Position) * FLAT - dir * 5.5).Magnitude
		if d < near and not (owner and e.model:GetAttribute("Owner") == owner.UserId) and math.abs(e.root.Position.Y - root.Position.Y) < 9 then to, near = e.root, d end
	end
	act(S, "bite", { dir = dir, to = to })
	if S.mine then -- the whole plant throws itself forward
		local v = to and clamp((((to.Position - root.Position) * FLAT).Magnitude - 6) / 0.13, 0, 27) or 27
		FX.run(0.2, function(_, t) if t > 0.07 and root.Parent then root.AssemblyLinearVelocity = V3(dir.X * v, root.AssemblyLinearVelocity.Y, dir.Z * v) end end)
	end
end
function M.bit(char, models) -- somebody was really hit
	local S = live[char]
	local look = S and S.look or Green
	for i, m in ipairs(models) do
		local r = rootOf(m)
		if r and i <= 5 then
			flinch(m)
			splash(r.Position - UP * 0.5, look.drool, 1.7)
			drops(r.Position, look.drool, 5, 0.4, 18)
			FX.flare(r.Position, look.bright, 5, 0.16)
			if m == lp.Character then FX.edge("veil", rgb(170, 20, 44), 0.45, 0.8) FX.shake(0.7) end
		end
	end
end
function M.finish(char)
	local S = live[char]
	if not S or S.ending then return end
	if S.phase == "dig" then -- never came up
		V.dirt(footOf(S), 1.2, 5)
		drop(S)
		return
	end
	if S.food then
		if S.food.doll then S.food.doll:kill() end
		if not S.food.eaten then show(S.food.model) end
		S.food = nil
	end
	S.act, S.ending = nil, 0
	sound("creak", S.root, 0.4, 1)
end
function M.drop(char) if live[char] then drop(live[char]) end end
function M.isTrap(char) return live[char] ~= nil and live[char].phase == "up" and not live[char].ending end

------------------------------------------------------------ 2. THE SENTRIES
local sentries = {} -- [model] = state
local HOME = 5.6 -- how high the head hangs
local function lifeBar(root, look) -- in the look of the rest of the UI
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Size, gui.StudsOffsetWorldSpace, gui.AlwaysOnTop, gui.MaxDistance = "LifeBar", UDim2.fromOffset(78, 15), V3(0, 2.6, 0), true, 90
	gui.Adornee = root
	local shade = Instance.new("Frame")
	shade.Size, shade.Position, shade.BackgroundColor3, shade.BorderSizePixel = UDim2.fromScale(1, 1), UDim2.fromOffset(2, 3), look.ink, 0
	UI.addCorner(shade, 8)
	shade.Parent = gui
	local bg = Instance.new("Frame")
	bg.Size, bg.BackgroundColor3, bg.BorderSizePixel, bg.ZIndex = UDim2.fromScale(1, 1), rgb(26, 44, 24), 0, 2
	UI.addCorner(bg, 8)
	UI.addStroke(bg, 2.4, look.ink)
	bg.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size, fill.Position, fill.BackgroundColor3, fill.BorderSizePixel, fill.ZIndex = UDim2.new(1, -4, 1, -4), UDim2.fromOffset(2, 2), rgb(255, 255, 255), 0, 3
	UI.addCorner(fill, 6)
	local tone = Instance.new("UIGradient")
	tone.Rotation, tone.Parent = 90, fill
	fill.Parent = bg
	gui.Parent = FX.gui
	return { gui = gui, set = function(k)
		fill.Size = UDim2.new(k, -4, 1, -4)
		local a, b = rgb(188, 255, 110), rgb(84, 196, 60)
		if k < 0.25 then a, b = rgb(255, 140, 120), rgb(216, 48, 52) elseif k < 0.5 then a, b = rgb(255, 232, 110), rgb(236, 170, 40) end
		tone.Color = UI.toneSeq(a, b)
	end }
end
local function endSentry(N, dead) -- withers, or is knocked over
	if N.over then return end
	N.over, N.dead = 0, dead
	N.act = nil
	N.bar.gui:Destroy()
	local p = N.at + UP * 2
	V.leaves(p + UP, dead and 14 or 8, { look = N.look.vine, power = dead and 26 or 14 })
	sound(dead and "splat" or "creak", p, 0.6, 0.9)
	if dead then drops(p + UP * 2, N.look.drool, 10, 0.45, 22) puff(p, N.look.glow, 5, 2.4) FX.shake(0.25, p) end
end
local function stepSentry(N, dt)
	N.t += dt
	local t, model, T = N.t, N.model, N.trap
	local gone = not model.Parent
	if not N.over and (gone or model:GetAttribute("Gone")) then endSentry(N, model:GetAttribute("Gone") == "dead") end
	if N.over then
		N.over += dt
		if N.over > 0.75 then
			T:kill()
			N.job.stop = true
			sentries[model] = nil
			return
		end
	end
	if workspace.CurrentCamera and bits.far(N.at, 190) then return end
	-- whom it looks at
	if t > N.nextLook and not N.over then
		N.nextLook = t + 0.2
		local best, near = nil, 26
		for _, e in ipairs(Targets.getAll(N.ownerChar and N.ownerChar(), false)) do
			if e.model.Name ~= "FlytrapSentry" then
				local d = (e.root.Position - N.at).Magnitude
				if d < near then best, near = e.root, d end
			end
		end
		N.prey, N.near = best, near
	end
	local want = N.prey and N.prey.Parent and flat(N.prey.Position - N.at) or flat(V3(cos(N.ph + t * 0.5 + sin(t * 0.7)), 0, sin(N.ph + t * 0.5 + sin(t * 0.7))))
	N.dir = flat(N.dir:Lerp(want, ease(0, N.prey and 9 or 2.5, dt)), want)
	local side = V3(-N.dir.Z, 0, N.dir.X)
	local fed = model:GetAttribute("Bites") or 0
	N.size += (1 + min(fed, 10) * 0.04 - N.size) * ease(0, 4, dt)
	local born = FX.back(clamp(t / 0.5, 0, 1))
	local grow, eager = born * N.size, N.prey and clamp((22 - N.near) / 12, 0, 1) or 0
	local at = N.at + UP * (HOME * N.size + sin(t * 2.1 + N.ph) * 0.22) + N.dir * (1.1 + eager * 0.8) + side * sin(t * 1.5 + N.ph) * (0.55 - 0.3 * eager)
	local pitch, yaw, open, sq, tongue, gulp = -0.12 - eager * 0.12 + sin(t * 1.7 + N.ph) * 0.07, 0, 0.3 + 0.1 * sin(t * 2.7 + N.ph) + 0.3 * eager * math.abs(sin(t * 5)), ONE, 0, nil
	local head = 1
	if t < 0.5 then at = (N.at + UP * 0.6):Lerp(at, FX.smooth(t / 0.45)) pitch += 1.2 * (1 - FX.smooth(t / 0.5)) end
	local left = N.diesAt() - V.now()
	local dry = clamp(1 - left / 3, 0, 1) * 0.65
	if dry > 0 and not N.over then pitch -= 0.5 * dry at -= UP * 1.3 * dry end
	local a = N.act
	if a then
		a.t += dt
		local k = a.t
		local r = a.root and a.root.Parent and a.root.Position or a.last
		a.last = r
		local d = flat(r - N.at, N.dir)
		N.dir = d
		local hit = r - d * T.s * N.size * 0.6
		local back = at - d * 1.6 + UP * 1.2
		if k < 0.1 then
			local m = FX.smooth(k / 0.1)
			at, open, pitch = at:Lerp(back, m), open + (1.5 - open) * m, pitch + 0.35 * m
		elseif k < 0.17 then
			at, open, pitch, tongue = back:Lerp(hit, FX.inn((k - 0.1) / 0.07)), 1.5, -0.1, 0.8
		elseif k < 0.3 then -- holds on and tugs
			at, open, yaw, pitch = hit - d * (k - 0.17) * 5 + UP * sin((k - 0.17) * 40) * 0.25, k < 0.2 and 1.5 * (1 - (k - 0.17) / 0.03) or 0.1, sin(k * 60) * 0.22, 0.1
			local q = sin(clamp((k - 0.18) / 0.12, 0, 1) * pi)
			sq = V3(1 + 0.12 * q, 1 - 0.16 * q, 1 + 0.06 * q)
		else -- chews on the way back
			local m = FX.smooth((k - 0.3) / 0.2)
			at, pitch = (hit - d * 0.65):Lerp(at, m), 0.1 + (pitch - 0.1) * m
			open = 0.04 + 0.34 * math.abs(sin((k - 0.3) * 15)) * (1 - FX.smooth((k - 0.8) / 0.2))
			gulp = k > 0.78 and k < 1.12 and (k - 0.78) / 0.32 or nil
		end
		if k > 0.17 and once(a, "snap") then
			sound(rand() < 0.5 and "chomp2" or "munch", r, 0.6, 0.9) sound("squish", r, 0.3, 1)
			drops(r, N.look.drool, 5, 0.34, 15)
			flinch(a.model)
			if a.model == lp.Character then FX.edge("veil", rgb(170, 20, 44), 0.35, 0.6) FX.shake(0.4) end
		end
		if k > 1.14 then N.act = nil end
	end
	if N.over then
		local m = FX.smooth(N.over / 0.45)
		at = at:Lerp(N.at + N.dir * 3 + UP * 0.6, N.dead and FX.inn(min(1, N.over / 0.3)) or m)
		pitch, dry, open = pitch - 1.0 * m, 1, 0.5 * m
		grow *= 1 - FX.smooth((N.over - 0.3) / 0.45)
		head = 1 - 0.95 * FX.smooth((N.over - 0.35) / 0.4)
	end
	local n = dt > 0.022 and 2 or 1
	for _ = 1, n do
		local h = min(dt / n, 0.03)
		N.v += ((at - N.pos) * (a and 900 or 160) - N.v * (a and 46 or 17)) * h
		N.pos += N.v * h
	end
	if (N.pos - at).Magnitude > 12 then N.pos, N.v = at, Vector3.zero end
	T.hurt = max(0, T.hurt - dt * 6)
	T:draw(N.base, CFrame.lookAt(N.pos, N.pos + N.dir) * A(pitch, yaw, 0), { open = open, grow = grow, head = head * clamp(t / 0.35, 0.05, 1) * N.size, sq = sq, tongue = tongue, gulp = gulp, dry = dry, droop = dry, swell = 1 + 0.03 * sin(t * 3) })
	if not N.over then
		N.bar.gui.StudsOffsetWorldSpace = V3(0, 2.4 + N.size * 1.1, 0)
		N.bar.set(clamp(left / N.span, 0.04, 1))
		if t > N.drool then
			N.drool = t + 0.8 + rand() * 1.4
			if eager > 0.2 and not bits.far(N.at, 70) then drip(N.pos + N.dir * T.s * 0.8 - UP * 0.4, N.look.drool, 0.32) end
		end
	end
end
function M.sentry(model) -- a new one has appeared (tag FlytrapSentry)
	if sentries[model] then return end
	local root = model:WaitForChild("HumanoidRootPart", 5)
	local at = model:GetAttribute("Foot")
	if not root or not at or model:GetAttribute("Gone") then return end
	local look = lookOf(model:GetAttribute("Shadow"))
	local owner = model:GetAttribute("Owner")
	local N = { model = model, at = at, look = look, t = 0, ph = rand() * 6, nextLook = 0, size = 1, v = Vector3.zero, drool = 1, span = model:GetAttribute("Span") or 12, near = 99 }
	sentries[model] = N
	function N.diesAt() return model:GetAttribute("DiesAt") or V.now() + 9 end
	function N.ownerChar() local p = owner and Players:GetPlayerByUserId(owner) return p and p.Character end
	local from = model:GetAttribute("From")
	N.dir = flat(from and at - from or V3(rand() - 0.5, 0, rand() - 0.5))
	N.base = CFrame.lookAt(at, at + N.dir)
	N.pos = at + UP * 0.4
	local function sprout()
		if not model.Parent then sentries[model] = nil return end
		N.trap = newTrap(look, 3.7, { links = 9, leaves = 2 })
		N.bar = lifeBar(root, look)
		N.bar.set(1)
		V.dirt(at, 1.3, 7)
		bits.mound(at - UP * 0.12, 1.5, 2, look.vine)
		V.leaves(at + UP, 6, { look = look.vine, power = 18 })
		bits.wave(at, look.glow, 1, 9, 0.4)
		sound("dirt", at + UP, 0.6, 1.05) sound("creak2", at + UP, 0.35, 1.1) sound("rustle", at + UP, 0.7, 1)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum then
			local hp = hum.Health
			hum.HealthChanged:Connect(function(h)
				if h < hp - 0.8 and N.trap then N.trap.hurt = 1 sound("squish", at + UP * 3, 0.3, 1.1) end
				hp = h
			end)
		end
		N.job = FX.run(600, function(_, _, dt) stepSentry(N, dt) end, function()
			if N.trap then N.trap:kill() end
			if N.bar then N.bar.gui:Destroy() end
			sentries[model] = nil
		end)
	end
	local flight = (model:GetAttribute("Lands") or 0) - V.now()
	if from and flight > 0.08 then -- the seed flies first
		local q = V.piece("ftBulb", look.tint)
		local tall = 4 + (at - from).Magnitude * 0.12
		FX.run(min(flight, 0.6), function(k, t)
			V.put(q, C(from:Lerp(at, k) + UP * sin(k * pi) * tall) * A(t * 17, t * 9, 0), 0.95)
		end, function() q.p:Destroy() sprout() end)
		sound("whoosh", from, 0.3, 1)
	else
		sprout()
	end
end
function M.sow(char) V.pose(char, SOW) end
function M.nip(model, target, eater) -- a sentry bites; what it eats does the caster good
	local N = sentries[model]
	if not N or not N.trap or N.over then return end
	local r = rootOf(target)
	if not r then return end
	N.act = { t = 0, root = r, model = target, last = r.Position }
	local er = rootOf(eater)
	if not er then return end
	FX.after(0.3, function()
		if bits.far(N.at, 150) then return end
		for i = 1, 3 do
			local a, side = N.pos, V3(rand() - 0.5, 0.5 + rand() * 0.5, rand() - 0.5) * 9
			local dur = 0.42 + i * 0.07
			local q = V.piece("pmAril", rgb(150, 255, 120))
			FX.ribbon(function(s)
				local k = min(1, s / dur)
				local b = er.Parent and er.Position or a
				local p = curve(a, a + side, b + UP * 4, b, k * k * (2 - k))
				V.put(q, C(p) * A(s * 9, s * 7, 0), 0.42)
				return p
			end, dur, N.look.glow, 0.5, 0.22)
			task.delay(dur, function() q.p:Destroy() end)
		end
		FX.after(0.6, function()
			if not er.Parent then return end
			V.sparkle(er.Position, N.look, 6, 0.6)
			if eater == lp.Character then shout("+" .. (model:GetAttribute("Heal") or 8), er, 3.5, Green, 90, true) end
		end)
	end)
end

------------------------------------------------------------ 3. DIGESTIVE DISSOLVE
local POOL = 11 -- PUDDLE_RADIUS in AcidPuddleHandler
local pools, waiting = {}, nil
local function stepPool(P, dt)
	P.t += dt
	local t, look, c = P.t, P.look, P.center
	local grow = FX.back(min(1, t / 0.42))
	-- the trap around it: only the tips of its teeth look out, until it closes
	local rise = -3.1 + 0.95 * FX.smooth(t / 0.6)
	local angle, squeeze, shut, sink = 0, 1, 0, 0
	if P.snap then
		local s = t - P.snap.at
		local warn = P.snap.wait
		if s < warn then
			local k = FX.smooth(s / (warn * 0.8))
			rise += (0.15 - rise) * k
			angle = 0.13 * k + sin(t * 60) * 0.012 * k
			if once(P.snap, "warn") then
				sound("creak2", c, 0.9, 0.75) sound("gurgle", c, 0.7, 0.8)
				for i = 1, 12 do local a = i / 12 * 2 * pi V.dirt(c + V3(cos(a), 0, sin(a)) * POOL, 0.7, 2) end
				FX.shake(0.35, c)
			end
		else
			shut = min(1, (s - warn) / 0.1)
			local after = s - warn - 0.1
			rise = 0.15
			angle = 0.13 + 1.36 * FX.inn(shut)
			if after > 0 then angle += sin(after * 44) * 0.07 * exp(-after * 9) end
			squeeze = 1 - 0.93 * shut
			if shut >= 1 and once(P.snap, "bang") then
				local top = c + UP * 8
				sound("chomp", top, 1, 0.5) sound("mush", c, 0.9, 0.55) sound("boom2", c, 0.5, 1.1)
				shout("SNAP!", c + UP * 6, 9, look, 230)
				FX.shake(1, c)
				bits.wave(c, look.glow, 8, 38, 0.5)
				splash(c + UP * 7, look.acid2, 6, 0.6)
				V.fling("ccDrop", look.acid, c + UP * 10, 26, { size = 0.8, power = 36, up = 0.7, life = 0.9, fall = 90 })
				for _ = 1, 7 do local a = rand() * 6.3 splat(c + V3(cos(a), 0, sin(a)) * (5 + rand() * 9) + UP * 2, look.acid, 1.4 + rand() * 1.6, 3.5) end
				if P.steam then P.steam.Enabled = false end
				hush(P.hum, 0.2) hush(P.hum2, 0.2)
				for _, b in ipairs(P.bubbles) do b.q.p:Destroy() end
				for _, b in ipairs(P.junk) do b.q.p:Destroy() end
				P.bubbles, P.junk = {}, {}
			end
			if after > 0.42 then
				sink = FX.inn(min(1, (after - 0.42) / 0.55)) * 15
				if once(P.snap, "leave") then V.leaves(c + UP * 5, 18, { look = look.vine, power = 26, size = 1.3 }) sound("rustle", c, 1.3, 0.8) sound("dirt", c, 0.6, 0.8) end
				if after > 1.0 then P.job.stop = true return end
			end
		end
	end
	local wide = V3(19.6, 8.4, 11.7)
	for i, q in ipairs(P.lobes) do
		V.put(q, C(c + UP * (rise - sink)) * A(0, P.yaw + (i == 2 and pi or 0), 0) * A(angle, 0, 0) * A(0, 0, pi), wide * min(1, 0.4 + 0.6 * grow))
	end
	local r = POOL * grow * (1 + 0.012 * sin(t * 5))
	local fade = P.dying and 1 - FX.smooth((t - P.dying) / 0.6) or 1
	if P.dying and fade <= 0 then P.job.stop = true return end
	local flatCf = C(c + UP * 0.1) * A(0, P.yaw, 0)
	V.put(P.pool, flatCf, V3(r * fade, 3.4 * (0.4 + 0.6 * squeeze), r * squeeze * fade))
	V.put(P.film, flatCf * C(0, 0.13, 0) * A(0, squeeze < 1 and 0 or -t * 0.22, 0), V3(r * 0.76 * fade, 1.5, r * 0.76 * squeeze * fade))
	if shut > 0 then return end
	for _, b in ipairs(P.bubbles) do
		b.t += dt
		if b.t > b.dur then
			if b.dur > 0 and not bits.far(c, 80) then drops(b.p + UP * 0.3, look.acid2, 2, 0.28, 9) end
			local a, d = rand() * 2 * pi, math.sqrt(rand()) * POOL * 0.84 * min(1, grow)
			b.p, b.t, b.dur, b.s = c + V3(cos(a) * d, 0.2, sin(a) * d), 0, 0.5 + rand() * 0.8, 0.7 + rand() * 1.7
		end
		local k = b.t / b.dur
		V.put(b.q, C(b.p), V3(b.s, b.s * (0.75 + 0.35 * k), b.s) * FX.out(min(1, k * 1.6)) * fade)
	end
	for i, j in ipairs(P.junk) do -- what is left of the last meal, going round
		local a = j.a + t * 0.24
		V.put(j.q, C(c + V3(cos(a) * j.d, 0.32 + sin(t * 2.2 + i) * 0.12, sin(a) * j.d)) * A(sin(t * 1.7 + i) * 0.3, a + j.turn, sin(t * 1.3 + i) * 0.35 + 0.2), j.s * min(1, grow) * fade)
	end
	-- whoever stands in it hisses and drips
	if t > P.nextLook then
		P.nextLook = t + 0.3
		local n = 0
		for _, e in ipairs(Targets.getAll(P.owner, true)) do
			local d = e.root.Position - c
			if (d * FLAT).Magnitude <= POOL and math.abs(d.Y) <= 6 and n < 6 then
				n += 1
				local foot = V3(e.root.Position.X, c.Y + 0.3, e.root.Position.Z)
				puff(foot + UP * (0.5 + rand() * 2), look.glow, 2, 1.7, { speed = 4, lift = 9 })
				drops(foot + UP * 0.4, look.acid2, 2, 0.34, 13)
				if e.model == lp.Character then FX.edge("veil", look.acid, 0.5, 0.5) end
			end
		end
	end
end
local function openPool(P)
	P.t, P.nextLook, P.yaw = 0, 0.2, rand() * 6
	P.center += UP * ((P.look == Shade and 0.16 or 0) + rand() * 0.08) -- two pools on the same spot must not flicker
	local look, c = P.look, P.center
	P.pool, P.film = V.piece("ftPool", look.acid), V.piece("ftPool", look.acid2)
	P.lobes = { V.piece("ftJawTop", look.tint), V.piece("ftJawLow", look.tint) }
	P.bubbles, P.junk = {}, {}
	for i = 1, 11 do P.bubbles[i] = { q = V.piece("ftBubble", i % 3 == 0 and look.acid or look.acid2), t = 1, dur = 0, p = c, s = 1 } end
	for i = 1, 4 do P.junk[i] = { q = V.piece(i == 4 and "vnLeaf" or "ftBone", i == 4 and look.dead or nil), a = i * 1.7 + rand(), d = 3 + i * 1.5, turn = rand() * 6, s = i == 4 and 1.5 or 1.5 + rand() * 0.8 } end
	local hold = FX.part(V3(17, 0.4, 17), c + UP * 0.6, rgb(255, 255, 255), false, nil, 1)
	P.hold = hold
	P.steam = FX.emitter(hold, { tex = "smoke", color = look.glow, size = { { 0, 0.8 }, { 0.5, 2.6 }, { 1, 3.8 } }, fade = { { 0, 1 }, { 0.25, 0.8 }, { 1, 1 } }, life = { 0.9, 1.7 }, rate = 13, speed = { 3, 6 }, spread = 14, face = Enum.NormalId.Top, spin = { -50, 50 }, add = 0.4, lit = 0.5, glow = 1.6 })
	P.hum, P.hum2 = loop("bubbles", hold, 0.4, 0.8), loop("glug", hold, 0.3, 0.7)
	FX.light(c + UP * 3, look.glow, 26, 1.1, 8.5, 0.05)
	splash(c, look.acid2, 6.5, 0.6)
	drops(c + UP, look.acid, 16, 0.7, 30)
	bits.wave(c, look.glow, 4, 27, 0.5)
	sound("splat", c, 0.95, 0.7) sound("mush", c, 0.6, 0.75)
	FX.shake(0.4, c)
	P.job = FX.run(30, function(_, _, dt)
		if not P.snap and not P.dying and P.t > 9 then P.dying = P.t end -- the announcement never came
		stepPool(P, dt)
	end, function()
		for _, q in ipairs({ P.pool, P.film, P.lobes[1], P.lobes[2] }) do q.p:Destroy() end
		for _, b in ipairs(P.bubbles) do b.q.p:Destroy() end
		for _, b in ipairs(P.junk) do b.q.p:Destroy() end
		hush(P.hum, 0.2) hush(P.hum2, 0.2)
		FX.stopEmit(hold, 2)
		if P.id then pools[P.id] = nil end
	end)
end
-- char spits a ball of acid that lands at center after flight seconds. id comes from the server, your own key has none yet
function M.spew(char, center, flight, id, o)
	o = o or {}
	if id and waiting and char == lp.Character then
		local P = waiting
		waiting = nil
		P.id, P.center = id, center
		pools[id] = P
		return
	end
	local root = rootOf(char)
	if not root then return end
	local P = { char = char, owner = o.owner or char, center = center, id = id, look = lookOf(o.shadow) }
	if id then pools[id] = P else waiting = P task.delay(3, function() if waiting == P then waiting = nil end end) end
	local S = live[char]
	local big = S and M.isTrap(char)
	if big then act(S, "spew", { dir = flat(center - root.Position) }) elseif not o.shadow then V.pose(char, SPEW) end
	sound("gurgle", root, 0.6, 0.9)
	FX.after(0.1, function()
		local headPart = char:FindFirstChild("Head")
		local from = big and S.head and mouth(S.head, SIZE, 0.9).Position or headPart and headPart.Position + flat(center - root.Position) * 1 or root.Position + UP * 1.5
		local size = big and 2.6 or 1.7
		local q, q2 = V.piece("pmAril", P.look.acid), V.piece("ftBubble", P.look.acid2)
		local tall = 4 + (center - from).Magnitude * 0.13
		local pos, trail = from, 0
		sound("splat", from, 0.5, 1) sound("whoosh", from, 0.35, 0.8)
		drops(from, P.look.acid2, 7, 0.4, 12, flat(center - from) * 14)
		local job job = FX.run(max(0.15, flight - 0.1), function(k, t, dt)
			if P.lost then job.stop = true return end
			local e = P.center
			local p = from:Lerp(e, k) + UP * sin(k * pi) * tall
			local d = p - pos
			pos = p
			if d.Magnitude > 0.01 then
				local cf = CFrame.lookAt(p, p + d) * A(-pi / 2, 0, 0)
				local w = 1 + 0.12 * sin(t * 40)
				V.put(q, cf, V3(size * w, size * 1.5, size * w))
				V.put(q2, C(p) * A(t * 14, t * 9, 0) * C(0, size * 0.2, 0), size * 0.7)
			end
			trail += dt
			if trail > 0.03 then
				trail = 0
				drops(p, k < 0.5 and P.look.acid or P.look.acid2, 1, 0.42, 5, d / max(dt, 1e-3) * 0.25)
			end
		end, function()
			q.p:Destroy() q2.p:Destroy()
			if P.lost then drops(P.lost, P.look.acid2, 10, 0.5, 18) return end
			openPool(P)
		end)
	end)
end
function M.fizzle(id, at) -- a circling kiwi was in the way
	local P = pools[id]
	if P then P.lost, pools[id] = at, nil end
end
function M.snap(id, wait) -- closes after that many seconds
	local P = pools[id]
	if not P or P.snap then return end
	if not P.job then FX.after(0.3, function() M.snap(id, max(0, wait - 0.3)) end) return end
	P.snap = { at = P.t, wait = wait }
end
M.live, M.pools, M.sentries = live, pools, sentries
M.bits = { curve = curve, ease = ease, once = once, hush = hush, drops = drops, puff = puff, shout = shout, flinch = flinch, hide = hide, show = show, camOut = camOut, camBack = camBack, stepLegs = stepLegs, POP = POP, newDoll = newDoll, newTrap = newTrap, Green = Green } -- also used by SunMoves, OnionMoves, MelonMoves and AbilityExhibits
return M
