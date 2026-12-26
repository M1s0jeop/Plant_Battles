-- PackClient: slashing seed packs open.
-- _G.OpenPackScene(rarity, done) shows a pack from the bag. It stays in the bag until the first slash; that slash asks the server
-- (PackHandler), which decides everything at once: `cuts` = one true or false per slash, true = it turned into the next rarity.
-- Everything is drawn on `stage`, whose middle is the middle of the pack. Things that fly around are `bits`.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")

local UI = require(RS:WaitForChild("PlantUIKit"))
local Prog = require(RS:WaitForChild("PlantProgression"))
local Drawer = require(RS:WaitForChild("Drawer"))
local P, rgb, V2 = UI.Palette, Color3.fromRGB, Vector2.new
local player = Players.LocalPlayer
local remotes = RS:WaitForChild("PackRemotes")
local OpenPack, ClaimReward = remotes:WaitForChild("OpenPack"), remotes:WaitForChild("ClaimReward")

local TIER = {
	Common = { face = P.EmeraldFace, lip = P.EmeraldLip, glow = rgb(222, 255, 170), art = "open_common" },
	Rare = { face = P.SkyFace, lip = P.SkyLip, glow = rgb(196, 238, 255), art = "open_rare" },
	Legendary = { face = P.GoldFace, lip = P.GoldLip, glow = rgb(255, 244, 180), art = "open_legendary" },
}
local NIGHT = rgb(12, 14, 26)
local PACK = 390 -- size of the pack picture
local GLOW = "rbxassetid://104363467226263"

------------------------------------------------------------ sounds: only soft ones, and the highs are cut
local group = Instance.new("SoundGroup")
group.Name = "PackSounds"
local eq = Instance.new("EqualizerSoundEffect")
eq.HighGain, eq.MidGain, eq.LowGain, eq.Parent = -14, -1, 3, group
group.Parent = SoundService
local SOUNDS = {
	swish = { "9120723767", 0.5, 1 }, cut = { "9114631768", 0.8, 0.8 }, thud = { "9113929167", 0.7, 0.75 }, paper = { "9114518577", 0.6, 0.9 },
	rise = { "1837834264", 0.35, 1 }, boom = { "1841354529", 0.5, 1 }, splat = { "9114520455", 0.6, 0.8 }, snap = { "9113929167", 0.55, 1 }, win = { "9113520310", 0.9, 0.9 },
}
for _, s in pairs(SOUNDS) do
	local snd = Instance.new("Sound")
	snd.SoundId, snd.Volume, snd.PlaybackSpeed, snd.SoundGroup, snd.Parent = "rbxassetid://" .. s[1], s[2], s[3], group, script
	s.snd = snd
end
local function sound(n, speed)
	local s = SOUNDS[n]
	s.snd.PlaybackSpeed = s[3] * (speed or 1)
	s.snd:Play()
end

------------------------------------------------------------ the screen
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Enabled = "PackOpening", false, true, 150, false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function tween(o, t, goal, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end
local function holder(parent, size, pos, z)
	local f = Instance.new("Frame")
	f.BackgroundTransparency, f.Size, f.Position, f.AnchorPoint, f.ZIndex, f.Parent = 1, size or UDim2.new(), pos or UDim2.new(), V2(0.5, 0.5), z or 1, parent
	return f
end
local function img(parent, id, w, h, pos, color, transparency, z)
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency, i.Image, i.Size, i.Position, i.AnchorPoint = 1, UI.Icons[id] or id, UDim2.fromOffset(w, h), pos or UDim2.new(), V2(0.5, 0.5)
	i.ImageColor3, i.ImageTransparency, i.ZIndex, i.Parent = color or P.White, transparency or 0, z or 1, parent
	if id == "open_cut" then i.ImageRectOffset, i.ImageRectSize = V2(0, 210), V2(512, 92) end -- only the blade, without the empty space around it
	return i
end
local function text(parent, words, px, y, color, stroke, z)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Font, l.Text, l.TextSize, l.TextColor3 = 1, UI.FontDisplay, words, px, color or P.White
	l.Size, l.Position, l.AnchorPoint, l.ZIndex, l.Parent = UDim2.fromOffset(660, px + 12), UDim2.fromOffset(0, y), V2(0.5, 0.5), z or 1, parent
	UI.addTextStroke(l, stroke or 2.6, P.Ink)
	return l
end
local function scaleOf(o) return o:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", o) end
local function pop(o, from, t)
	local s = scaleOf(o)
	s.Scale = from
	tween(s, t or 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
end

local back = Instance.new("TextButton") -- takes every click, and frees the mouse in first person
back.Name, back.Text, back.AutoButtonColor, back.Modal, back.BorderSizePixel, back.Size = "Back", "", false, true, 0, UDim2.fromScale(1, 1)
back.Parent = gui
local stage = holder(back, nil, UDim2.fromScale(0.5, 0.47), 2)
local fitScale = Instance.new("UIScale", stage)
local rays = img(stage, "open_rays", 1100, 1100, nil, P.White, 1, 1) -- only for the big moments
local halo = img(stage, GLOW, 760, 760, nil, P.White, 0.45, 2)
local pack = holder(stage, UDim2.fromOffset(PACK, PACK), nil, 5)
local packScale = Instance.new("UIScale", pack)
local shadow = img(pack, "open_white", PACK, PACK, UDim2.new(0.5, 12, 0.5, 20), P.Ink, 0.6, 1)
local art = img(pack, "open_common", PACK, PACK, UDim2.fromScale(0.5, 0.5), nil, 0, 2)
local cutsOn = holder(pack, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 3)
local white = img(pack, "open_white", PACK, PACK, UDim2.fromScale(0.5, 0.5), P.White, 1, 4)

local air = holder(stage, nil, nil, 8) -- bits, blade flashes, rings
local words = holder(stage, nil, nil, 9)
local title = text(words, "", 40, -262, P.White, 3.4)
local odds = text(words, "", 20, 292, P.White, 2.2)
local pips = holder(words, UDim2.fromOffset(200, 50), UDim2.fromOffset(0, 246))
local list = Instance.new("UIListLayout", pips)
list.FillDirection, list.HorizontalAlignment, list.VerticalAlignment, list.Padding = Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center, UDim.new(0, 12)
local pip = {}
for i = 1, Prog.SLASHES do
	local f = holder(pips, UDim2.fromOffset(42, 42))
	f.LayoutOrder = i
	local dot = Instance.new("Frame")
	dot.Size, dot.Position, dot.AnchorPoint, dot.BackgroundColor3, dot.BorderSizePixel, dot.Parent = UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5), P.Ink, 0, f
	UI.addCorner(dot, 21)
	UI.addStroke(dot, 3, P.Ink)
	local mark = img(dot, "sickle", 32, 32, UDim2.fromScale(0.5, 0.5), nil, 0, 2)
	pip[i] = { dot = dot, mark = mark }
end
local endOn = holder(stage, nil, nil, 10) -- the result and its buttons
local sickle = img(back, "sickle", 92, 92, nil, nil, 0, 20)
sickle.AnchorPoint, sickle.Visible = V2(0.8, 0.3), false

local later = UI.makeButton({ name = "Later", parent = back, size = UDim2.fromOffset(150, 40), position = UDim2.new(1, -18, 0, 18), anchorPoint = V2(1, 0), text = "KEEP IT", textSize = 18, faceColor = P.CrimsonFace, lipColor = P.CrimsonLip, zIndex = 15 })

------------------------------------------------------------ state
local bag = {} -- rarity -> packs that are left
local state = "closed" -- closed, busy, ready (waiting for a slash), over
local rarity, result, step, plain, whenDone
local taught = false -- the first pack of the day shows how to slash
local fast = false -- a click while things are being shown speeds them up
local bits, spin, tremble, kick, kickV, squash, squashV = {}, 1, 0, 0, 0, 0, 0
local press, moved -- the slash that is being drawn: where it began, whether it is more than a tap
local path = {} -- and where it went in the last half second
local spent -- direction of the slash this pull already made; the next one needs a new pull or a turn
local trail = {}

local function wait(t) task.wait(t * (fast and 0.4 or 1)) end
local function throw(o, x, y, vx, vy, life, turn, fall)
	if #bits > 90 then o:Destroy() return end
	bits[#bits + 1] = { o = o, x = x, y = y, vx = vx, vy = vy, t = 0, life = life, turn = turn or 0, fall = fall or 1500 }
end
local function scraps(n, x, y, power, colors)
	for i = 1, n do
		local a = math.random() * math.pi * 2
		local v = power * (0.4 + math.random() * 0.8)
		local o
		if i % 4 == 0 then
			o = img(air, "seed_drop", 30, 30)
		elseif i % 4 == 1 then
			o = img(air, "open_spark", 26, 26, nil, colors[3] or P.White)
		else
			o = Instance.new("Frame")
			o.Size, o.AnchorPoint, o.BackgroundColor3, o.BorderSizePixel, o.Parent = UDim2.fromOffset(math.random(10, 20), math.random(8, 14)), V2(0.5, 0.5), colors[i % 2 + 1], 0, air
			UI.addCorner(o, 3)
			UI.addStroke(o, 2, P.Ink)
		end
		o.Rotation = math.random(0, 360)
		throw(o, x, y, math.cos(a) * v, math.sin(a) * v - power * 0.45, 0.7 + math.random() * 0.4, math.random(-500, 500))
	end
end
local function ring(size, t, color)
	local f = holder(air, UDim2.fromOffset(60, 60))
	UI.addCorner(f, 999)
	local s = Instance.new("UIStroke", f)
	s.Thickness, s.Color = 26, color
	tween(f, t, { Size = UDim2.fromOffset(size, size) }, Enum.EasingStyle.Quart)
	tween(s, t, { Thickness = 0 }).Completed:Once(function() f:Destroy() end)
end
local function flash(k, t) white.ImageTransparency = 1 - k tween(white, t, { ImageTransparency = 1 }) end
local DIM, DARK = 0.42, 0.12 -- how much of the world still shows: normally, and in the moment before an upgrade
local function sky(through, t) tween(back, t or 0.35, { BackgroundTransparency = through }) end
local function sun(k, t) tween(rays, t or 0.35, { ImageTransparency = 1 - k }) end
local function glowIn(color, k, t) tween(halo, t or 0.3, { ImageColor3 = color, ImageTransparency = 1 - k }) tween(rays, t or 0.3, { ImageColor3 = color }) end

local function showPips()
	for i, p in ipairs(pip) do
		local used = i <= plain
		p.dot.BackgroundColor3 = used and P.Ink or TIER[rarity].face
		p.mark.ImageTransparency = used and 0.65 or 0
	end
end
local function showWords()
	local pk = Prog.PACKS[rarity]
	title.Text = string.upper(rarity) .. " PACK"
	odds.Text = pk.into and string.format("Every slash: %d%% chance to turn %s", math.round(pk.upgrade * 100), pk.into:upper()) or "The best pack there is!"
	showPips()
end
local function dress() -- the pack in the colours of its rarity
	art.Image = UI.Icons[TIER[rarity].art]
	cutsOn:ClearAllChildren()
end

------------------------------------------------------------ one slash
local function blade(mid, deg, long)
	local glow = img(air, "open_cut", 0, 90, UDim2.fromOffset(mid.X, mid.Y), TIER[rarity].glow, 0.35, 3)
	local core = img(air, "open_cut", 0, 40, UDim2.fromOffset(mid.X, mid.Y), P.White, 0, 4)
	glow.Rotation, core.Rotation = deg, deg
	tween(glow, 0.09, { Size = UDim2.fromOffset(long, 90) })
	tween(core, 0.09, { Size = UDim2.fromOffset(long, 40) })
	task.delay(0.11, function()
		tween(core, 0.2, { Size = UDim2.fromOffset(long * 1.1, 0) })
		tween(glow, 0.24, { Size = UDim2.fromOffset(long * 1.1, 0), ImageTransparency = 1 }).Completed:Once(function() glow:Destroy() core:Destroy() end)
	end)
end
local function gash(mid, deg) -- stays in the pack, light comes out of it
	local turn = math.rad(-pack.Rotation)
	local x, y = mid.X * math.cos(turn) - mid.Y * math.sin(turn), mid.X * math.sin(turn) + mid.Y * math.cos(turn)
	local pos = UDim2.new(0.5, math.clamp(x, -36, 36), 0.5, math.clamp(y, -80, 80))
	local flat = math.abs(math.cos(math.rad(deg - pack.Rotation)))
	local long = 290 - 60 * flat -- it is taller than wide
	for i, d in ipairs({ { 34, P.Ink, 0 }, { 20, TIER[rarity].face, 0 }, { 14, TIER[rarity].glow, 0 } }) do
		local c = img(cutsOn, "open_cut", long, 0, pos, d[2], d[3], i)
		c.Rotation = deg - pack.Rotation
		tween(c, 0.16, { Size = UDim2.fromOffset(long - i * 8, d[1]) }, Enum.EasingStyle.Back)
	end
	local g = img(cutsOn, GLOW, long, 130, pos, TIER[rarity].glow, 0.5, 5)
	g.Rotation = deg - pack.Rotation
end
local function burst(o, k) -- short jolt: turns and squashes, springs back
	kickV += (math.random() < 0.5 and -1 or 1) * 260 * k
	squashV += 5 * k
end

------------------------------------------------------------ the last slash: the pack tears open right under the blade
-- Two halves turn around the tip of the cut, like paper behind scissors. Everything here is measured on the pack, from its middle.
-- a, dir: the line of the cut   t0, t1: where it runs into the pack and out again   goal: how far the hand is (0 to 1)   at: how far the cut is
local tear
local HALF = V2(142, 176)
local function toPack(p)
	local d, r = p - V2(pack.Position.X.Offset, pack.Position.Y.Offset), math.rad(-pack.Rotation)
	return V2(d.X * math.cos(r) - d.Y * math.sin(r), d.X * math.sin(r) + d.Y * math.cos(r))
end
local function fromPack(p)
	local r = math.rad(pack.Rotation)
	return V2(p.X * math.cos(r) - p.Y * math.sin(r) + pack.Position.X.Offset, p.X * math.sin(r) + p.Y * math.cos(r) + pack.Position.Y.Offset)
end
local function chord(a, dir) -- nothing if it only takes off a corner
	local t0, t1 = -math.huge, math.huge
	for _, k in ipairs({ "X", "Y" }) do
		if math.abs(dir[k]) < 1e-4 then
			if math.abs(a[k]) > HALF[k] then return end
		else
			local p, q = (-HALF[k] - a[k]) / dir[k], (HALF[k] - a[k]) / dir[k]
			t0, t1 = math.max(t0, math.min(p, q)), math.min(t1, math.max(p, q))
		end
	end
	if t1 - t0 > 170 then return t0, t1 end
end
local function aim(p) -- the hand moved
	local t = tear
	local d = p - t.a
	if d.Magnitude > 24 and t.goal < 0.5 then
		local t0, t1 = chord(t.a, d.Unit)
		if t0 then t.dir, t.t0, t.t1 = d.Unit, t0, t1 end
	end
	t.goal = math.max(t.goal, math.clamp(((p - t.a):Dot(t.dir) - t.t0) / (t.t1 - t.t0), 0, 1))
	if t.goal > 0.88 then t.goal = 1 end
end
local function drawTear()
	local t = tear
	local dir = t.dir
	local n = V2(-dir.Y, dir.X)
	local shift = t.a:Dot(dir)
	local base = t.a - dir * shift -- the point of the line that is closest to the middle
	local deg = math.deg(math.atan2(dir.Y, dir.X))
	local from, long = t.t0 + shift, t.t1 - t.t0
	local cut = long * (t.at + (1 - t.at) * 0.55 * math.min(1, t.at * 3)) -- it rips a little ahead of the blade
	local tip = base + dir * (from + cut)
	local k = 0.5 + t.a:Dot(n) / (PACK * (math.abs(n.X) + math.abs(n.Y)))
	for _, h in ipairs(t.halves) do
		local turn = -h.side * (1 + 10 * t.at ^ 1.4) * math.min(1, t.at * 6)
		local r = math.rad(turn)
		local c = tip + V2(-tip.X * math.cos(r) + tip.Y * math.sin(r), -tip.X * math.sin(r) - tip.Y * math.cos(r)) + n * h.side * 3 * t.at
		h.at, h.turn = c, turn
		h.f.Position, h.f.Rotation = UDim2.new(0.5, c.X, 0.5, c.Y), turn
		h.grad.Rotation = deg + 90
		local first, second = h.side < 0 and 0 or 1, h.side < 0 and 1 or 0
		local e = math.clamp(k - h.side * 0.0015, 0.01, 0.98)
		h.grad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, first), NumberSequenceKeypoint.new(e, first), NumberSequenceKeypoint.new(e + 0.002, second), NumberSequenceKeypoint.new(1, second) })
		-- the torn edge
		local mid = base + dir * (from + cut / 2)
		h.edge.Size, h.edge.Position, h.edge.Rotation = UDim2.fromOffset(math.max(0, cut - 4), 14), UDim2.new(0.5, mid.X, 0.5, mid.Y), deg
	end
	t.tip = base + dir * (from + long * t.at)
	t.light.Position, t.light.Rotation = UDim2.new(0.5, t.tip.X - dir.X * long * t.at / 2, 0.5, t.tip.Y - dir.Y * long * t.at / 2), deg
	t.light.Size = UDim2.fromOffset(long * t.at * 1.5, 60 + 260 * t.at)
end
local function clearTear()
	if not tear then return end
	for _, h in ipairs(tear.halves) do if h.f.Parent == pack then h.f:Destroy() end end
	tear.inside:Destroy()
	tear.light:Destroy()
	tear = nil
	art.Visible, cutsOn.Visible = true, true
end
local function startTear(a, p) -- false if that line would miss the pack
	local dir = (p - a).Unit
	local t0, t1 = chord(a, dir)
	if not t0 then return false end
	state = "tearing"
	local tier = TIER[rarity]
	local t = { a = a, dir = dir, t0 = t0, t1 = t1, goal = 0, at = 0, spark = 0, halves = {}, home = pack.Position }
	t.inside = img(pack, "open_white", PACK * 0.86, PACK * 0.86, UDim2.fromScale(0.5, 0.5), tier.glow, 0, 2)
	t.light = img(pack, GLOW, 0, 0, nil, tier.glow, 0.1, 5)
	for i, side in ipairs({ -1, 1 }) do
		local f = Instance.new("CanvasGroup")
		f.BackgroundTransparency, f.Size, f.AnchorPoint, f.Position, f.ZIndex = 1, UDim2.fromOffset(PACK, PACK), V2(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 3
		img(f, tier.art, PACK, PACK, UDim2.fromScale(0.5, 0.5), nil, 0, 1)
		local cuts = cutsOn:Clone()
		cuts.Size, cuts.ZIndex, cuts.Parent = UDim2.fromScale(1, 1), 2, f
		local edge = Instance.new("Frame")
		edge.BackgroundColor3, edge.BorderSizePixel, edge.AnchorPoint, edge.Size, edge.ZIndex, edge.Parent = P.Ink, 0, V2(0.5, 0.5), UDim2.new(), 3, f
		local grad = Instance.new("UIGradient", f)
		f.Parent = pack
		t.halves[i] = { f = f, side = side, edge = edge, grad = grad }
	end
	tear = t
	drawTear()
	art.Visible, cutsOn.Visible = false, false
	sound("swish", 0.8)
	sound("paper")
	return true
end

local hidden = {} -- the other screens, while a pack is being opened
local endScreen, reveal -- further down
local tornOpen
local function stepTear(dt) -- every frame
	local t = tear
	if t.over then return end
	if t.back then
		t.at = math.max(0, t.at - dt * 6)
		if t.at == 0 then clearTear() state = "ready" return end
	else
		t.at += math.min(t.goal - t.at, dt * 7)
		local tier = TIER[rarity]
		while t.at > t.spark do -- it spills out behind the blade
			t.spark += 0.12
			local at = fromPack(t.tip)
			scraps(3, at.X, at.Y, 420, { tier.face, tier.lip, tier.glow })
			if t.spark % 0.36 < 0.12 then sound("cut", 0.8 + t.spark * 0.4) end
		end
	end
	halo.ImageTransparency = 0.45 - 0.35 * t.at
	rays.ImageTransparency = 1 - 0.3 * t.at
	local shake = 2 + 7 * t.at
	pack.Position = t.home + UDim2.fromOffset((math.random() - 0.5) * shake, (math.random() - 0.5) * shake)
	drawTear()
	if t.at >= 0.999 then
		t.over = true
		task.spawn(tornOpen)
	end
end
local function upgrade()
	local old = TIER[rarity]
	rarity = Prog.PACKS[rarity].into
	local new = TIER[rarity]
	-- everything goes dark and the pack starts to glow in the new colour
	sound("rise")
	sky(DARK, 0.3)
	sun(0.3, 0.5)
	glowIn(new.glow, 0.75, 0.5)
	tween(words, 0.2, { Position = UDim2.fromOffset(0, 0) })
	title.Visible, odds.Visible, pips.Visible = false, false, false
	tremble, spin = 5, 6
	tween(white, 0.6, { ImageColor3 = new.glow, ImageTransparency = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(packScale, 0.62, { Scale = 0.72 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	wait(0.62)
	tremble, spin = 0, 0.3
	wait(0.13) -- one quiet moment
	dress()
	sound("boom")
	sound("splat")
	packScale.Scale = 1.35
	tween(packScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	white.ImageColor3 = P.White
	flash(1, 0.45)
	sky(DIM, 0.5)
	ring(1500, 0.7, new.glow)
	ring(900, 0.5, P.White)
	scraps(26, 0, 0, 900, { old.face, old.lip, new.glow })
	burst(pack, 1.4)
	spin = 4
	local shout = text(words, "TURNED " .. rarity:upper() .. "!", 58, -266, new.face, 4.6)
	shout.Rotation = -4
	pop(shout, 2.4, 0.28)
	wait(0.75)
	shout:Destroy()
	spin = 1
	sun(0)
	plain = 0
	title.Visible, odds.Visible, pips.Visible = true, true, true
	showWords()
	pop(title, 0.7)
	pop(pips, 0.5)
end

local function slash(a, b)
	if state ~= "ready" then return end
	state, moved = "busy", true
	local mid, d = (a + b) / 2, b - a
	local deg = math.deg(math.atan2(d.Y, d.X))
	if step == 0 then
		later.root.Visible = false
		taught = true
		for _, h in ipairs(words:GetChildren()) do if h.Name == "Hint" then h:Destroy() end end
		local rolled = rarity
		result = nil
		task.spawn(function()
			local ok, r = pcall(function() return OpenPack:InvokeServer(rolled) end)
			if ok and r then r.first = rolled end -- what it was before any upgrade: the next pack is of the same kind
			result = ok and r or false
		end)
	end
	step += 1
	sound("swish", 0.95 + math.random() * 0.12)
	blade(mid * 0.7, deg, 640)
	task.wait(0.05)
	sound("cut", 0.94 + math.random() * 0.12)
	sound("thud", 0.9)
	flash(0.85, 0.16)
	burst(pack, 1)
	scraps(9, mid.X * 0.6, mid.Y * 0.6, 620, { TIER[rarity].face, TIER[rarity].lip, TIER[rarity].glow })
	gash(mid, deg)
	local t = os.clock()
	while result == nil and os.clock() - t < 8 do tremble = 3 task.wait() end -- the first one waits for the server
	tremble = 0
	if not result then _G.ClosePackScene() return end
	bag = result.left or bag
	if result.cuts[step] then
		wait(0.12)
		upgrade()
	else
		plain += 1
		showPips()
		pop(pip[plain].dot, 1.5, 0.25)
		tremble = plain * 0.55
		glowIn(TIER[rarity].glow, 0.5 + plain * 0.12)
		task.wait(0.1)
	end
	state = "ready"
end
function tornOpen() -- the last cut went all the way through
	state = "busy"
	step += 1
	sound("thud", 0.9)
	if result.cuts[step] then -- not yet: it closes again and gets better
		local t = tear
		while t.at > 0 do
			t.at = math.max(0, t.at - task.wait() * 7)
			drawTear()
		end
		clearTear()
		flash(1, 0.2)
		upgrade()
		state = "ready"
		return
	end
	plain += 1
	reveal()
end
local function lastCut() return plain == Prog.SLASHES - 1 and result ~= nil end
local function strike(from, to) -- a whole slash at once
	if state ~= "ready" then return end
	if not lastCut() then slash(from, to) return end
	local a, b = toPack(from), toPack(to)
	if not startTear(a, b) then
		local dir = (b - a).Unit -- through the middle then
		startTear(dir * -200, dir * 200)
	end
	tear.goal = 1
end

------------------------------------------------------------ it falls apart, and what was inside
function reveal()
	local tier, res = TIER[rarity], result
	title.Visible, odds.Visible, pips.Visible = false, false, false
	player:SetAttribute("Slashing", nil)
	task.wait(0.05) -- a short stop, then both halves fly off the way they were turning
	tremble = 0
	local t = tear
	local dir = (fromPack(t.dir) - fromPack(V2(0, 0))).Unit
	local n = V2(-dir.Y, dir.X)
	local deg = math.deg(math.atan2(dir.Y, dir.X))
	local mid = fromPack(t.a + t.dir * (t.t0 + t.t1) / 2)
	for _, h in ipairs(t.halves) do
		local c = fromPack(h.at)
		h.f.Parent, h.f.Rotation, h.f.ZIndex = air, pack.Rotation + h.turn, 3
		h.f.Position = UDim2.fromOffset(c.X, c.Y)
		local v = n * h.side * 760 + dir * 260
		throw(h.f, c.X, c.Y, v.X, v.Y * 0.8 - 420, 1.1, -h.side * 230, 2300)
	end
	clearTear()
	art.Visible, cutsOn.Visible, shadow.Visible, white.ImageTransparency = false, false, false, 1
	sound("splat")
	sound("boom")
	local seamGlow = img(air, "open_cut", 700, 150, UDim2.fromOffset(mid.X, mid.Y), tier.glow, 0, 1)
	local seam = img(air, "open_cut", 700, 60, UDim2.fromOffset(mid.X, mid.Y), P.White, 0, 2)
	seam.Rotation, seamGlow.Rotation = deg, deg
	tween(seamGlow, 0.3, { Size = UDim2.fromOffset(1500, 520), ImageTransparency = 1 }).Completed:Once(function() seamGlow:Destroy() end)
	tween(seam, 0.25, { Size = UDim2.fromOffset(1500, 0) }).Completed:Once(function() seam:Destroy() end)
	ring(1500, 0.7, P.White)
	ring(800, 0.5, tier.glow)
	scraps(32, 0, 0, 1000, { tier.face, tier.lip, tier.glow })
	glowIn(tier.glow, 0.7)
	sun(0.2)
	spin = 3

	-- the plant as a picture made of pieces: the old ones are in it, the new ones fly in
	local info = Prog.PLANTS[res.plant]
	local need, have = info.pieces, res.before
	local SIZE, Y = 250, -46
	local card = holder(endOn, UDim2.fromOffset(SIZE, SIZE), UDim2.fromOffset(0, Y), 2)
	local puzzle, tiles = UI.makePieces(card, res.plant, need, have, info.color, SIZE, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5), 1)
	UI.addStroke(puzzle, 3.4, P.Ink)
	pop(card, 0.1, 0.4)
	local name = text(endOn, res.plant, 38, Y + 158, P.White, 3.4, 3)
	local count = text(endOn, need > 1 and (have .. " / " .. need .. " pieces") or "", 24, Y + 194, tier.glow, 2.4, 3)
	pop(name, 0.4)
	wait(0.4)
	local flying = {}
	for i = 1, res.pieces do
		local slot = (have + i - 1) % need + 1
		local made, all = UI.makePieces(endOn, res.plant, need, need, info.color, SIZE, UDim2.fromOffset(0, 0), V2(0.5, 0.5), 5)
		local f = all[slot].frame
		f.Parent, f.Position, f.ZIndex, f.Rotation = endOn, UDim2.fromOffset(0, Y), 6, math.random(-180, 180)
		made:Destroy()
		UI.addStroke(f, 3, P.Ink)
		local s = scaleOf(f)
		s.Scale = 0.1
		tween(s, 0.35, { Scale = need > 2 and 0.85 or 0.5 }, Enum.EasingStyle.Back) -- one or two pieces are big ones
		tween(f, 0.42, { Position = UDim2.fromOffset((i - (res.pieces + 1) / 2) * 150, Y - (need > 2 and 214 or 204)), Rotation = math.random(-14, 14) }, Enum.EasingStyle.Back)
		flying[i] = { f = f, s = s, slot = slot }
		sound("paper", 1 + i * 0.04)
		wait(0.12)
	end
	wait(0.45)
	local full = false
	for i, p in ipairs(flying) do
		local to = tiles[p.slot]
		if full then -- one too many: it waits for the next seed of this plant
			tween(p.s, 0.25, { Scale = 0 }).Completed:Once(function() p.f:Destroy() end)
		else
			local at = UDim2.fromOffset(to.at.X, Y + to.at.Y)
			tween(p.f, 0.2, { Position = at, Rotation = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tween(p.s, 0.2, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			wait(0.2)
			p.f:Destroy()
			to.set(true)
			sound("snap", 0.86 + (have + i) / need * 0.2)
			if need > 1 then count.Text = have + i .. " / " .. need .. " pieces" end
			pop(card, 1.12, 0.25)
			pop(count, 1.3, 0.2)
			scraps(5, to.at.X, Y + to.at.Y, 380, { info.color, P.White, tier.glow })
			full = have + i >= need
			wait(0.16)
		end
	end
	if full then
		-- the pieces melt together into a seed
		wait(0.15)
		local glow = img(card, GLOW, 620, 620, UDim2.fromScale(0.5, 0.5), P.White, 0, 0)
		tween(glow, 0.9, { ImageTransparency = 0.45 })
		puzzle:Destroy()
		local plate = Instance.new("Frame")
		plate.Size, plate.BackgroundColor3, plate.BorderSizePixel, plate.Parent = UDim2.fromScale(1, 1), UI.lighten(info.color, 0.45), 0, card
		UI.addCorner(plate, 30)
		UI.addStroke(plate, 3.4, P.Ink)
		local pic = img(plate, UI.PlantIcons[res.plant] or "", 212, 212, UDim2.fromScale(0.5, 0.5), nil, 0, 2)
		pop(pic, 1.5, 0.45)
		pop(card, 1.4, 0.45)
		sound("win")
		sound("boom", 1.1)
		ring(1300, 0.7, info.color)
		ring(800, 0.5, P.White)
		scraps(34, 0, Y, 980, { info.color, P.GoldFace, P.White })
		local shout = text(endOn, "NEW SEED!", 60, Y - 176, P.GoldFace, 4.8, 7)
		shout.Rotation = -4
		pop(shout, 2.4, 0.3)
		local rest = have + res.pieces - need
		count.Text = rest > 0 and ("in your SEEDS bag, and " .. rest .. (rest > 1 and " pieces" or " piece") .. " for the next one") or "It is in your SEEDS bag"
	else
		local missing = need - have - res.pieces
		count.Text = have + res.pieces .. " / " .. need .. " pieces, " .. missing .. " more for a seed"
	end
	count.TextSize = 22
	wait(0.35)
	ClaimReward:FireServer()
	endScreen()
end

local function nextRarity()
	if (bag[result and result.first or rarity] or 0) > 0 then return result and result.first or rarity end
	for _, r in ipairs(Prog.PACK_ORDER) do if (bag[r] or 0) > 0 then return r end end
end
local setUp
function endScreen()
	state = "over"
	local r = nextRarity()
	local done = UI.makeButton({ parent = endOn, size = UDim2.fromOffset(r and 150 or 220, 52), position = UDim2.fromOffset(r and -136 or 0, 226), anchorPoint = V2(0.5, 0.5), text = "DONE", textSize = 22, faceColor = P.SlateFace, lipColor = P.SlateLip, zIndex = 8 })
	done.root.MouseButton1Click:Connect(function() _G.ClosePackScene() end)
	pop(done.root, 0.4)
	if r then
		local more = UI.makeButton({ parent = endOn, size = UDim2.fromOffset(250, 52), position = UDim2.fromOffset(78, 226), anchorPoint = V2(0.5, 0.5), text = "NEXT PACK  x" .. bag[r], textSize = 22, iconImage = UI.Icons["pack_" .. r:lower()], iconSize = 34, faceColor = TIER[r].face, lipColor = TIER[r].lip, zIndex = 8 })
		more.root.MouseButton1Click:Connect(function() if state == "over" then setUp(r) end end)
		pop(more.root, 0.4)
	end
end

------------------------------------------------------------ start and end
function setUp(r)
	state, rarity, result, step, plain, fast = "busy", r, nil, 0, 0, false
	clearTear()
	for _, b in ipairs(bits) do b.o:Destroy() end
	table.clear(bits)
	air:ClearAllChildren()
	endOn:ClearAllChildren()
	for _, h in ipairs(words:GetChildren()) do if h.Name == "Hint" then h:Destroy() end end
	kick, kickV, squash, squashV, tremble, spin = 0, 0, 0, 0, 0, 1
	press, spent = nil, nil
	table.clear(path)
	dress()
	art.Visible, cutsOn.Visible, shadow.Visible, white.ImageTransparency, packScale.Scale = true, true, true, 1, 1
	title.Visible, odds.Visible, pips.Visible, later.root.Visible = true, true, true, true
	showWords()
	sky(DIM, 0.3)
	sun(0)
	glowIn(TIER[r].glow, 0.5)
	-- it drops in
	pack.Position = UDim2.fromOffset(0, -760)
	sound("paper", 0.8)
	tween(pack, 0.34, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	pop(title, 0.5)
	pop(pips, 0.5)
	task.wait(0.34)
	if not gui.Enabled then return end
	sound("thud", 0.8)
	squashV += 8
	kickV += 90
	scraps(6, 0, 170, 420, { TIER[r].face, TIER[r].lip, TIER[r].glow })
	player:SetAttribute("Slashing", true)
	state = "ready"
	if taught then return end -- show how it is done
	local hint = holder(words, nil, nil, 4)
	hint.Name = "Hint"
	local how = text(hint, "HOLD AND SLASH!", 44, 132, P.GoldFace, 4.2, 2)
	how.Rotation = -7
	pop(how, 0.3)
	local ghost = img(hint, "sickle", 110, 110, UDim2.fromOffset(-190, 90), nil, 0, 3)
	task.spawn(function()
		while hint.Parent do
			ghost.Position, ghost.Rotation, ghost.ImageTransparency = UDim2.fromOffset(-200, 110), -30, 0
			tween(ghost, 0.32, { Position = UDim2.fromOffset(210, -110), Rotation = 40 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.34)
			if not hint.Parent then return end
			tween(ghost, 0.2, { ImageTransparency = 1 })
			task.wait(0.9)
		end
	end)
end

local STAY = { PackOpening = true, PackPictures = true, QuestWindow = true } -- the quest window closes and opens by itself
function _G.ClosePackScene()
	if state == "closed" then return end
	state = "closed"
	gui.Enabled = false
	sickle.Visible = false
	player:SetAttribute("Slashing", nil)
	for g in pairs(hidden) do if g.Parent then g.Enabled = true end end
	table.clear(hidden)
	local fn = whenDone
	whenDone = nil
	if fn then task.spawn(fn) end
end
function _G.OpenPackScene(r, done)
	if state ~= "closed" or not Prog.PACKS[r] then return false end
	local t = os.clock()
	while (bag[r] or 0) < 1 do -- a pack you just got may still be on its way
		if os.clock() - t > 1.5 then return false end
		task.wait()
	end
	if state ~= "closed" then return false end
	if _G.CloseShopWindow then _G.CloseShopWindow() end
	whenDone = done
	for _, g in ipairs(player.PlayerGui:GetChildren()) do -- only you, the pack and the world
		if g:IsA("ScreenGui") and g.Enabled and not STAY[g.Name] then hidden[g] = true g.Enabled = false end
	end
	back.BackgroundColor3, back.BackgroundTransparency = NIGHT, 1
	gui.Enabled = true
	setUp(r)
	return true
end
later.root.MouseButton1Click:Connect(function() if step == 0 then _G.ClosePackScene() end end)

------------------------------------------------------------ the hand: hold and pull across the pack. A tap on the pack cuts too
local function toStage(pos) return (V2(pos.X, pos.Y) - stage.AbsolutePosition) / fitScale.Scale end
local function onPack(p) return math.abs(p.X) < 150 and math.abs(p.Y) < 190 end
local function crosses(a, b) -- long enough, and somewhere over the pack
	local d = b - a
	if d.Magnitude < 130 then return false end
	return onPack(a + d * math.clamp(-a:Dot(d) / d:Dot(d), 0, 1))
end
local function tapCut(p)
	local a = math.rad(({ -38, 32, -18, 48, 12 })[step % 5 + 1])
	local d = V2(math.cos(a), math.sin(a)) * 170
	strike(p * 0.4 - d, p * 0.4 + d)
end
local function mouse(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
back.InputBegan:Connect(function(i)
	if not mouse(i) then return end
	if state == "busy" then fast = result ~= nil and step > 0 and plain >= Prog.SLASHES end
	press, moved = toStage(i.Position), false
	table.clear(path)
	path[1], spent = { p = press, t = os.clock() }, nil
end)
UIS.InputChanged:Connect(function(i)
	if state == "closed" or i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local p = toStage(i.Position)
	sickle.Position = UDim2.fromOffset(i.Position.X - back.AbsolutePosition.X, i.Position.Y - back.AbsolutePosition.Y)
	if not press then return end
	trail[#trail + 1] = { p = p, t = os.clock() }
	if (p - press).Magnitude > 16 then moved = true end
	if state == "tearing" then
		if tear and not tear.back then aim(toPack(p)) end
		return
	end
	local now = os.clock()
	local last = path[#path]
	if spent and last then
		if (p - last.p):Dot(spent) >= 0 then last.p = p return end -- still the same pull
		spent = nil
		path = { { p = last.p, t = now } }
	end
	path[#path + 1] = { p = p, t = now }
	while now - path[1].t > 0.5 do table.remove(path, 1) end
	local from = path[1].p
	if state == "ready" and lastCut() and (p - from).Magnitude > 24 and (onPack(p) or crosses(from, p)) then
		if startTear(toPack(from), toPack(p)) then
			spent = p - from
			aim(toPack(p))
		end
	elseif state == "ready" and not lastCut() and crosses(from, p) then
		spent, press = p - from, p
		path = { { p = p, t = now } }
		task.spawn(slash, from, p)
	end
end)
UIS.InputEnded:Connect(function(i)
	if state == "closed" or not mouse(i) or not press then return end
	local from, to = press, toStage(i.Position)
	local still = not moved and (to - press).Magnitude < 16
	press = nil
	if state == "tearing" and tear and not tear.back then -- let go in the middle: more than half is enough, otherwise it closes again
		aim(toPack(to))
		if tear.goal > 0.5 then tear.goal = 1 else tear.back = true sound("paper", 0.8) end
		return
	end
	if state ~= "ready" or spent then return end
	if crosses(from, to) then task.spawn(strike, from, to) -- a flick that was over within one frame
	elseif still and onPack(to) then task.spawn(tapCut, to) end
end)
UIS.InputBegan:Connect(function(i) -- gamepad
	if i.KeyCode ~= Enum.KeyCode.ButtonA and i.KeyCode ~= Enum.KeyCode.ButtonR2 then return end
	if state == "ready" then task.spawn(tapCut, V2(0, 0))
	elseif state == "over" then
		local r = nextRarity()
		if r then setUp(r) else _G.ClosePackScene() end
	end
end)

------------------------------------------------------------ every frame
local ribbon = {}
for i = 1, 14 do
	local f = Instance.new("Frame")
	f.BorderSizePixel, f.AnchorPoint, f.BackgroundColor3, f.Visible, f.ZIndex, f.Parent = 0, V2(0.5, 0.5), P.White, false, 12, stage
	UI.addCorner(f, 99)
	ribbon[i] = f
end
local clock = 0
RunService.RenderStepped:Connect(function(dt)
	if not gui.Enabled then return end
	dt = math.min(dt, 0.05)
	clock += dt
	for g in pairs(hidden) do if g.Enabled then g.Enabled = false end end -- some switch themselves on again
	local vp = gui.AbsoluteSize
	fitScale.Scale = math.clamp(math.min(vp.X / 700, vp.Y / 720), 0.4, 1.5)
	rays.Rotation = (rays.Rotation + dt * 9 * spin) % 360

	-- the pack: floats, leans to the mouse, jolts and springs back
	kickV += (-420 * kick - 13 * kickV) * dt
	kick += kickV * dt
	squashV += (-520 * squash - 15 * squashV) * dt
	squash += squashV * dt
	local x, y = 0, math.sin(clock * 2) * 7
	if tremble > 0 then x += (math.random() - 0.5) * tremble * 2.4 y += (math.random() - 0.5) * tremble * 2.4 end
	if tear then
		stepTear(dt)
	else
		if state ~= "closed" and pack.Position.Y.Offset > -40 then pack.Position = UDim2.fromOffset(x, y) end
		pack.Rotation = kick + math.sin(clock * 1.3) * 2
	end
	art.Size = UDim2.fromOffset(PACK * (1 + squash), PACK * (1 - squash))
	white.Size, cutsOn.Size = art.Size, UDim2.fromScale(1 + squash, 1 - squash)

	for i = #bits, 1, -1 do
		local b = bits[i]
		b.t += dt
		if b.t >= b.life or not b.o.Parent then
			b.o:Destroy()
			table.remove(bits, i)
		else
			b.vy += b.fall * dt
			b.x += b.vx * dt
			b.y += b.vy * dt
			b.o.Position = UDim2.fromOffset(b.x, b.y)
			b.o.Rotation += b.turn * dt
			if b.life - b.t < 0.2 then scaleOf(b.o).Scale = (b.life - b.t) / 0.2 end
		end
	end

	-- the sickle and the light it leaves behind
	sickle.Visible = player:GetAttribute("Slashing") == true and (UIS.MouseEnabled or press ~= nil)
	sickle.Rotation += ((press and 24 or -8) - sickle.Rotation) * math.min(1, dt * 18)
	while trail[1] and (not sickle.Visible or os.clock() - trail[1].t > 0.13 or #trail > 15) do table.remove(trail, 1) end
	for i, f in ipairs(ribbon) do
		local a, b = trail[i], trail[i + 1]
		f.Visible = a ~= nil and b ~= nil
		if f.Visible then
			local d = b.p - a.p
			local w = 3 + 15 * i / math.max(#trail, 1)
			f.Size, f.Position, f.Rotation = UDim2.fromOffset(d.Magnitude + w, w), UDim2.fromOffset((a.p.X + b.p.X) / 2, (a.p.Y + b.p.Y) / 2), math.deg(math.atan2(d.Y, d.X))
			f.BackgroundTransparency = 0.15
		end
	end
end)

------------------------------------------------------------ what is in the bag, and the number on the SEEDS button
local badge
local function showBadge()
	local n = 0
	for _, c in pairs(bag) do n += c end
	Drawer.mark("Left", "packs", n)
	local hud = player.PlayerGui:FindFirstChild("NatureHUD")
	local side = hud and hud:FindFirstChild("Sidebar", true)
	local btn = side and side:FindFirstChild("SeedsBtn")
	if not btn then return end
	if not badge or badge.Parent ~= btn then
		badge = Instance.new("TextLabel")
		badge.Name, badge.Size, badge.Position, badge.AnchorPoint = "PackBadge", UDim2.fromOffset(24, 24), UDim2.new(1, 2, 0, -2), V2(0.5, 0.5)
		badge.BackgroundColor3, badge.Font, badge.TextSize, badge.TextColor3, badge.ZIndex = P.CrimsonFace, UI.FontDisplay, 14, P.White, 30
		UI.addCorner(badge, 12)
		UI.addStroke(badge, 2.4, P.Ink)
		badge.Parent = btn
	end
	badge.Visible, badge.Text = n > 0, tostring(math.min(n, 99))
end
for _, r in ipairs(Prog.PACK_ORDER) do
	local key = "Pack" .. r
	bag[r] = player:GetAttribute(key) or 0
	player:GetAttributeChangedSignal(key):Connect(function()
		local n = player:GetAttribute(key) or 0
		local more = n > (bag[r] or 0)
		bag[r] = n
		showBadge()
		if more and badge then pop(badge, 1.8, 0.35) end
	end)
end
task.spawn(function()
	while true do task.wait(2) showBadge() end -- the button is redrawn now and then
end)
do -- a picture needs a moment the first time it is shown: keep them ready, tiny and unseen
	local keepGui = Instance.new("ScreenGui")
	keepGui.Name, keepGui.ResetOnSpawn, keepGui.Parent = "PackPictures", false, player.PlayerGui
	for _, n in ipairs({ "open_common", "open_rare", "open_legendary", "open_white", "open_rays", "open_cut", "open_spark", "sickle" }) do img(keepGui, n, 4, 4, UDim2.fromOffset(2, 2), nil, 0.999) end
end
