-- BananaMoves: what the banana's abilities look like: the Bananarang, Banana Surf and the Peel Trap. Only used on the player's own screen.
-- The rules (who is hit, how hard, how long) live in BoomerangHandler, BananaHandler and PeelTrapHandler; they announce what happens through
-- the BananaFX remote (BananaFXClient). Paths and speeds come from BananaPath, so a flight is calculated here, not sent.
-- Your own throws and rides start at once with the key; when the server announces them a moment later they are not started again.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local UI = require(RS:WaitForChild("PlantUIKit"))
local Path = require(RS:WaitForChild("BananaPath"))
local bits = require(RS:WaitForChild("VineMoves")).bits
local V3, rgb, A = Vector3.new, Color3.fromRGB, CFrame.Angles
local sin, cos, pi, rand, rad = math.sin, math.cos, math.pi, math.random, math.rad
local clamp = math.clamp
local UP, FLAT = V3(0, 1, 0), V3(1, 0, 1)
local lp = Players.LocalPlayer
local M = {}
for k, n in pairs({ splat = "9114520455", squish = "9114631768", mush = "9113520310", knock = "9113929167", spin = "9118720518", slide = "9119198140" }) do FX.Snd[k] = "rbxassetid://" .. n end

local Ripe = { skin = rgb(255, 255, 255), cream = rgb(255, 240, 176), bright = rgb(255, 226, 70), glow = rgb(255, 222, 92), hot = rgb(255, 170, 40), leaf = rgb(104, 204, 58), leaf2 = rgb(58, 150, 52), petal = rgb(255, 240, 150), dead = rgb(120, 84, 46), ink = rgb(110, 66, 12) }
local Shade = { skin = rgb(198, 84, 150), cream = rgb(240, 150, 200), bright = rgb(250, 110, 205), glow = rgb(255, 130, 215), hot = rgb(180, 30, 120), leaf = rgb(150, 28, 106), leaf2 = rgb(88, 14, 66), petal = rgb(240, 160, 220), dead = rgb(60, 24, 50), ink = rgb(70, 12, 50) }
local function lookOf(shadow) return shadow and Shade or Ripe end
local function flat(d, other)
	d *= FLAT
	return d.Magnitude > 0.05 and d.Unit or other or V3(0, 0, -1)
end
local function rootOf(m) return m and m.Parent and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) end
local function alive(m)
	local h = m and m.Parent and m:FindFirstChildOfClass("Humanoid")
	return h and h.Health > 0
end
local function firstPerson()
	local head, cam = lp.Character and lp.Character:FindFirstChild("Head"), workspace.CurrentCamera
	if not head then return false end
	if (cam.CFrame.Position - head.Position).Magnitude < 1.5 then return true end
	return cam.CameraType == Enum.CameraType.Custom and (cam.CFrame.Position - cam.Focus.Position).Magnitude < 0.8 and (cam.CFrame.Position - head.Position).Magnitude < 7 -- also when he ducks, or is a giant
end
M.firstPerson = firstPerson

------------------------------------------------------------ poses (degrees, then studs)
local REST = { Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 0, 0, 0 }, LeftShoulder = { 0, 0, 0 }, RightElbow = { 0, 0, 0 }, LeftElbow = { 0, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 0, 0, 0 }, LeftHip = { 0, 0, 0 }, RightKnee = { 0, 0, 0 }, LeftKnee = { 0, 0, 0 } }
local WOUND = { Waist = { 6, -48, 0 }, Neck = { 2, 40, 0 }, RightShoulder = { -26, 0, 74 }, RightElbow = { 40, 0, 0 }, LeftShoulder = { 78, 0, -14 }, LeftElbow = { 10, 0, 0 }, Root = { 0, 0, 0, 0, -0.3, 0.15 }, LeftHip = { 40, 0, -8 }, LeftKnee = { -44, 0, 0 }, RightHip = { -8, 0, 12 }, RightKnee = { -34, 0, 0 } }
local WIND = { dur = 9, keys = { { 0, {} }, { 0.14, WOUND } } } -- turned away, the arm far back, the free hand points at the target
local HURL = { dur = 0.5, keys = { -- a flat throw from the side, the whole body goes round
	{ 0, WOUND },
	{ 0.09, { Waist = { -14, 50, 0 }, Neck = { 6, -38, 0 }, RightShoulder = { 86, 0, -30 }, RightElbow = { 2, 0, 0 }, LeftShoulder = { -40, 0, -44 }, LeftElbow = { 44, 0, 0 }, Root = { 0, 0, 0, 0, -0.45, -0.4 }, LeftHip = { 50, 0, -8 }, LeftKnee = { -56, 0, 0 }, RightHip = { -36, 0, 10 }, RightKnee = { -14, 0, 0 } }, true },
	{ 0.24, { Waist = { -16, 58, 0 }, RightShoulder = { 70, 0, -48 } } },
	{ 0.5, REST },
} }
local CATCH = { dur = 0.46, keys = { -- up goes the hand, the pull turns the shoulder
	{ 0, { Waist = { 8, 14, 0 }, Neck = { 14, -8, 0 }, RightShoulder = { 134, 0, 6 }, RightElbow = { 6, 0, 0 } } },
	{ 0.09, { Waist = { 12, -40, 0 }, Neck = { 4, 30, 0 }, RightShoulder = { 96, 0, 58 }, RightElbow = { 66, 0, 0 }, LeftShoulder = { 30, 0, -34 }, LeftElbow = { 40, 0, 0 } }, true },
	{ 0.22, { Waist = { 12, -44, 0 } } },
	{ 0.46, REST },
} }
local LOB = { dur = 0.6, keys = { -- the big peel swings up from below
	{ 0, {} },
	{ 0.1, { Waist = { -24, -44, 0 }, Neck = { 16, 34, 0 }, RightShoulder = { -58, 0, 34 }, RightElbow = { 14, 0, 0 }, LeftShoulder = { 60, 0, -20 }, LeftElbow = { 20, 0, 0 }, Root = { 0, 0, 0, 0, -0.75, 0.2 }, LeftHip = { 62, 0, -8 }, LeftKnee = { -78, 0, 0 }, RightHip = { 8, 0, 12 }, RightKnee = { -70, 0, 0 } } },
	{ 0.2, { Waist = { 20, 34, 0 }, Neck = { 0, -24, 0 }, RightShoulder = { 152, 0, -8 }, RightElbow = { 0, 0, 0 }, LeftShoulder = { -30, 0, -40 }, LeftElbow = { 30, 0, 0 }, Root = { 0, 0, 0, 0, 0.1, -0.25 }, LeftHip = { 24, 0, -8 }, LeftKnee = { -20, 0, 0 }, RightHip = { -30, 0, 8 }, RightKnee = { -30, 0, 0 } }, true },
	{ 0.36, { Waist = { 24, 38, 0 }, RightShoulder = { 164, 0, -4 } } },
	{ 0.6, REST },
} }
local SURF = { dur = 20, fly = true, keys = { -- side on, knees bent, arms out
	{ 0, { Waist = { -20, 0, 0 }, RightShoulder = { 30, 0, 40 }, LeftShoulder = { 30, 0, -40 }, RightElbow = { 40, 0, 0 }, LeftElbow = { 40, 0, 0 }, Root = { 0, -40, 0, 0, 0.5, 0 }, RightHip = { 70, 0, 10 }, LeftHip = { 70, 0, -10 }, RightKnee = { -96, 0, 0 }, LeftKnee = { -96, 0, 0 } } },
	{ 0.22, { Waist = { -26, 6, 0 }, Neck = { 6, 58, 0 }, RightShoulder = { 40, 0, 74 }, LeftShoulder = { 52, 0, -72 }, RightElbow = { 24, 0, 0 }, LeftElbow = { 18, 0, 0 }, RightWrist = { 0, 0, 0 }, LeftWrist = { 0, 0, 0 }, Root = { 0, -74, 0, 0, -0.72, 0 }, RightHip = { 46, 0, 30 }, LeftHip = { 46, 0, -30 }, RightKnee = { -70, 0, 0 }, LeftKnee = { -70, 0, 0 }, RightAnkle = { 22, 0, -22 }, LeftAnkle = { 22, 0, 22 } } },
	{ 0.42, { Root = { 0, -74, 0, 0, -0.5, 0 }, Waist = { -16, 8, 0 }, RightHip = { 34, 0, 30 }, LeftHip = { 34, 0, -30 }, RightKnee = { -52, 0, 0 }, LeftKnee = { -52, 0, 0 } } },
} }
local FLIP = { dur = 0.72, fly = true, keys = { -- kicks it away and goes over backwards
	{ 0, { Waist = { -10, 0, 0 }, RightShoulder = { 30, 0, 50 }, LeftShoulder = { 30, 0, -50 }, Root = { 0, 0, 0, 0, -0.5, 0 }, RightHip = { 60, 0, 6 }, LeftHip = { 60, 0, -6 }, RightKnee = { -90, 0, 0 }, LeftKnee = { -90, 0, 0 } } },
	{ 0.1, { Waist = { 22, 0, 0 }, Neck = { 18, 0, 0 }, RightShoulder = { 170, 0, 20 }, LeftShoulder = { 170, 0, -20 }, RightElbow = { 6, 0, 0 }, LeftElbow = { 6, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 74, 0, 4 }, LeftHip = { 40, 0, -4 }, RightKnee = { -4, 0, 0 }, LeftKnee = { -20, 0, 0 } }, true },
	{ 0.3, { Waist = { -30, 0, 0 }, Neck = { -10, 0, 0 }, RightShoulder = { 70, 0, 10 }, LeftShoulder = { 70, 0, -10 }, RightElbow = { 70, 0, 0 }, LeftElbow = { 70, 0, 0 }, RightHip = { 100, 0, 6 }, LeftHip = { 100, 0, -6 }, RightKnee = { -110, 0, 0 }, LeftKnee = { -110, 0, 0 } } },
	{ 0.54, { Waist = { 8, 0, 0 }, Neck = { 0, 0, 0 }, RightShoulder = { 60, 0, 80 }, LeftShoulder = { 60, 0, -80 }, RightElbow = { 10, 0, 0 }, LeftElbow = { 10, 0, 0 }, RightHip = { 20, 0, 10 }, LeftHip = { 6, 0, -10 }, RightKnee = { -30, 0, 0 }, LeftKnee = { -20, 0, 0 } } },
	{ 0.72, REST },
} }
local BONK = { dur = 0.8, fly = true, keys = { -- met a wall
	{ 0, { Waist = { -30, 0, 0 }, Neck = { -30, 0, 0 }, RightShoulder = { 110, 0, 60 }, LeftShoulder = { 110, 0, -60 }, RightElbow = { 30, 0, 0 }, LeftElbow = { 30, 0, 0 }, Root = { 0, 0, 0 }, RightHip = { 50, 0, 16 }, LeftHip = { 30, 0, -16 }, RightKnee = { -30, 0, 0 }, LeftKnee = { -20, 0, 0 } } },
	{ 0.12, { Waist = { 30, 0, 0 }, Neck = { 30, 0, 0 }, RightShoulder = { 60, 0, 90 }, LeftShoulder = { 60, 0, -90 }, RightHip = { 70, 0, 20 }, LeftHip = { 50, 0, -20 } }, true },
	{ 0.55, { Root = { 20, 0, 0 } } },
	{ 0.8, REST },
} }
local SLIP = { dur = 0.95, fly = true, keys = { -- both feet leave first
	{ 0, {} },
	{ 0.07, { Waist = { 26, 0, 0 }, Neck = { -18, 0, 0 }, RightShoulder = { 150, 0, 60 }, LeftShoulder = { 120, 0, -80 }, RightElbow = { 10, 0, 0 }, LeftElbow = { 20, 0, 0 }, Root = { 40, 0, 0 }, RightHip = { 98, 0, 12 }, LeftHip = { 74, 0, -16 }, RightKnee = { -8, 0, 0 }, LeftKnee = { -34, 0, 0 } }, true },
	{ 0.75, { Root = { 24, 0, 0 } } },
	{ 0.95, REST },
} }
local FLINCH = { dur = 0.28, keys = {
	{ 0, {} },
	{ 0.05, { Waist = { 20, 30, 0 }, Neck = { 18, 0, 0 }, RightShoulder = { 20, 0, 56 }, LeftShoulder = { 20, 0, -44 } }, true },
	{ 0.28, REST },
} }

------------------------------------------------------------ small things
local function splat(pos, look, size, life)
	local g, n = V.ground(pos, 3, 9)
	if not g then return end
	n = n or UP
	local q = V.piece("pmSplat", look.cream)
	local cf = CFrame.fromMatrix(g + n * (0.03 + rand() * 0.05), n:Cross(V3(0.31, 0.1, 0.94)).Unit, n) * A(0, rand() * 6, 0)
	FX.run(life, function(_, t)
		local out = 0.2 + 0.8 * FX.out(math.min(1, t / 0.2))
		local dry = 1 - FX.smooth((t - life + 0.5) / 0.5)
		V.put(q, cf, V3(size * out * (0.55 + 0.45 * dry), size * 0.5 * dry + 0.01, size * out * (0.55 + 0.45 * dry)))
	end, function() q.p:Destroy() end)
end
local function splash(pos, look, size) -- cream that jumps up and falls back
	local q = V.piece("pmSplash", look.cream)
	local cf = CFrame.new(pos) * A(0, rand() * 6, 0)
	FX.run(0.44, function(k)
		local up = k < 0.32 and FX.out(k / 0.32) or 1 - FX.inn((k - 0.32) / 0.68)
		local wide = size * (0.35 + 0.75 * FX.out(k))
		V.put(q, cf, V3(wide, size * 1.25 * up + 0.02, wide))
	end, function() q.p:Destroy() end)
end
local function slices(pos, look, n, size, power, push) V.fling("bnSlice", look.skin, pos, n, { size = size, power = power, life = 0.8, up = 0.5, push = push }) end
local function drops(pos, look, n, size, power) V.fling("ccDrop", look.cream, pos, n, { size = size, power = power, life = 0.55, up = 0.5, fall = 84 }) end
local function ringAt(pos, normal, color, from, to, dur) -- a ring of light against any surface
	local side = normal:Cross(V3(0.31, 0.1, 0.94)).Unit
	local d = FX.disc("ring", CFrame.fromMatrix(pos + normal * 0.25, side, normal), from, color, { glow = 3, both = true })
	FX.run(dur, function(k) d.set(from + (to - from) * FX.out(k), k ^ 1.5) end, d.kill)
end
local function shout(words, on, high, look, width) -- in the game's own letters
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Size, gui.AlwaysOnTop, gui.StudsOffsetWorldSpace = "BananaShout", UDim2.fromOffset(width, 50), true, V3(0, high, 0)
	local a = typeof(on) == "Vector3" and FX.anchor(on) or nil
	gui.Adornee = a or on
	local text, line = Instance.new("TextLabel"), Instance.new("UIStroke")
	text.BackgroundTransparency, text.AnchorPoint, text.Position, text.Size = 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	text.Font, text.TextScaled, text.Text, text.TextColor3 = UI.FontDisplay, true, words, look.bright
	line.Thickness, line.Color, line.Parent = 4, look.ink, text
	text.Parent = gui
	gui.Parent = FX.gui
	local tilt = rand() < 0.5 and -8 or 8
	FX.run(1.05, function(k, t)
		local s = t < 0.16 and FX.back(t / 0.16) or 1
		text.Size, text.Rotation = UDim2.fromScale(s, s), tilt * (1 - FX.out(math.min(1, t / 0.35))) + sin(t * 18) * 5 * (1 - k)
		gui.StudsOffsetWorldSpace = V3(0, high + 2 * k, 0)
		local fade = FX.smooth((k - 0.72) / 0.28)
		text.TextTransparency, line.Transparency = fade, fade
	end, function() gui:Destroy() if a then a:Destroy() end end)
end
local function flinch(model, root)
	if model:FindFirstChild("UpperTorso") and not model:GetAttribute("IsBoss") then V.pose(model, FLINCH) end
end
------------------------------------------------------------ sound: soft and squashy. Everything goes through one group that takes the sharp highs away
local soft = Instance.new("SoundGroup")
soft.Name = "BananaSounds"
local dull = Instance.new("EqualizerSoundEffect")
dull.HighGain, dull.MidGain, dull.LowGain = -16, -1, 1
dull.Parent = soft
soft.Parent = game:GetService("SoundService")
task.spawn(function() -- loaded and kept, so that the first squash is as quick as every other
	local bank = {}
	for _, n in ipairs({ "splat", "squish", "mush", "knock", "spin", "slide", "whoosh", "pass", "thud", "boom2" }) do
		local s = Instance.new("Sound")
		s.Name, s.SoundId, s.Parent = n, FX.Snd[n], soft
		bank[#bank + 1] = s
	end
	game:GetService("ContentProvider"):PreloadAsync(bank)
end)
local PART = { squish = NumberRange.new(0.72, 2.05), whoosh = NumberRange.new(0.42, 3), spin = NumberRange.new(0.66, 2.5), pass = NumberRange.new(0.95, 2.7) } -- these recordings start with silence
local function begin(s, name)
	s.SoundGroup = soft
	if PART[name] then s.PlaybackRegionsEnabled, s.PlaybackRegion, s.LoopRegion = true, PART[name], PART[name] end
	s:Play()
	return s
end
local function sound(name, at, volume, speed, seconds) return begin(FX.sound(name, at, volume, speed, seconds), name) end
local function loop(name, part, volume, speed) -- goes on until it is stopped
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed, s.Looped, s.RollOffMinDistance, s.RollOffMaxDistance = FX.Snd[name], volume, speed, true, 20, 150
	s.Parent = part
	return begin(s, name)
end

------------------------------------------------------------ aiming: what the mouse points at
-- Seen from the camera, not from the hero: in third person the two look in different directions.
-- Returns the point, what is there ("body", "ground", "wall" or "sky"), and the body.
local ray = RaycastParams.new()
ray.FilterType, ray.IgnoreWater = Enum.RaycastFilterType.Exclude, true
function M.aim(char)
	local cam = workspace.CurrentCamera
	local at = cam.ViewportSize / 2
	if not firstPerson() and UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter and UIS.MouseEnabled and UIS:GetLastInputType() ~= Enum.UserInputType.Gamepad1 then at = UIS:GetMouseLocation() end
	local r0 = cam:ViewportPointToRay(at.X, at.Y)
	local root = rootOf(char)
	local own = root and (root.Position - r0.Origin).Magnitude or 0
	local skip = { char, V.folder, FX.folder, workspace:FindFirstChild("ShadowClones") }
	for _ = 1, 10 do
		ray.FilterDescendantsInstances = skip
		local r = workspace:Raycast(r0.Origin, r0.Direction * 500, ray)
		if not r then break end
		local body = Path.actor(r.Instance)
		if body then
			if alive(body) then return r.Position, "body", body end
		elseif r.Instance.CanCollide or r.Instance.Name == "Sea" then
			local ground = r.Normal.Y > 0.6
			if ground or r.Distance > own * 0.9 then return r.Position, ground and "ground" or "wall" end -- a trunk between you and the camera does not count
		end
		skip[#skip + 1] = body or r.Instance
	end
	return r0.Origin + r0.Direction * 300, "sky"
end
function M.throwDir(char) -- where the Bananarang has to go to pass that point
	local root = rootOf(char)
	local at, kind, body = M.aim(char)
	local hand = Path.hand(root)
	if kind == "body" and not firstPerson() then at = Path.hand(rootOf(body)) end -- through the middle, not down into the grass behind
	if kind == "ground" and not firstPerson() then at += UP * (hand.Y - root.Position.Y + root.Size.Y / 2 + char:FindFirstChildOfClass("Humanoid").HipHeight) end -- at the height of somebody standing there, so it skims over the ground
	local d = at - hand
	if d.Magnitude < 2 then d = root.CFrame.LookVector end
	return d.Unit, at
end

------------------------------------------------------------ 1. THE BANANARANG
local held, flights = {}, {}
local mine = { rang = -9, ride = -9, kick = -9, lob = -9 } -- when you started one yourself
local function grip(char) -- where it is held
	if char == lp.Character and firstPerson() then return workspace.CurrentCamera.CFrame * CFrame.new(1.7, -1.05, -2.7) * A(0.5, 0.4, 0) end
	local root = rootOf(char)
	return CFrame.new(V.hand(char, "Right")) * root.CFrame.Rotation
end
function M.charge(char) -- while the key is down. Set H.k from 0 to 1, M.drop(char) if nothing comes of it
	M.drop(char)
	local H = { q = V.piece("bnRang", Ripe.skin), k = 0, pos = V.hand(char, "Right") }
	held[char] = H
	H.pose = V.pose(char, WIND, function(name, c, t)
		if name == "Waist" then return c * A(0, rad(-16 * H.k + sin(t * 44) * 1.6 * H.k), 0) end
		if name == "RightShoulder" then return c * A(rad(-14 * H.k), 0, rad(sin(t * 50) * 2 * H.k)) end
	end, true)
	sound("squish", rootOf(char), 0.3, 0.85, 0.4)
	local nextBit, spin = 0, 0
	H.job = FX.run(60, function(_, t, dt)
		if H.taken or H.over or not alive(char) then H.job.stop = true return end
		local cf = grip(char)
		local near = char == lp.Character and firstPerson() and 0.3 or 1 -- light right in front of the eyes stays small
		H.pos = cf.Position
		spin += dt * (1.5 + 16 * H.k * H.k)
		local pop = H.full and 0.5 * math.exp(-10 * (t - H.full)) or 0
		H.size = (2.5 + 1.1 * H.k + pop) * FX.back(math.min(1, t / 0.14))
		V.put(H.q, cf * A(0, spin, 0), H.size * (char == lp.Character and firstPerson() and 0.68 or 1)) -- smaller right in front of the eyes
		H.q.p.Color = Ripe.skin:Lerp(rgb(255, 236, 150), H.k * (0.5 + 0.5 * sin(t * 20)) * 0.6)
		if H.k >= 1 and not H.full then -- as far as it goes
			H.full = t
			FX.flare(H.pos, Ripe.glow, near < 1 and 2 or 5, 0.25)
			sound("mush", rootOf(char), 0.22, 1.05)
			V.sparkle(H.pos, Ripe, 9, 0.6 * near)
		end
		if t > nextBit then
			nextBit = t + 0.16 - 0.1 * H.k
			if H.k > 0.15 then V.sparkle(H.pos, Ripe, 1, (0.3 + 0.35 * H.k) * near) end
		end
	end, function()
		if not H.taken then H.q.p:Destroy() end
		if held[char] == H then held[char] = nil end
	end)
	return H
end
function M.drop(char)
	local H = held[char]
	if H then
		H.over = true
		held[char] = nil
		H.pose.stop()
	end
end

-- the line it will take, drawn while you charge: little bananas that hurry along it and a ring where it turns
function M.rangAim()
	local P = { dots = {} }
	for i = 1, 14 do P.dots[i] = V.piece("bnBoard", Ripe.skin) end
	local ring = FX.disc("ring", CFrame.new(0, -400, 0), 5, Ripe.glow, { glow = 2.6, both = true })
	local line = FX.beam(Vector3.zero, UP, "ribbon", { Ripe.glow, Ripe.bright }, 0.12, 0.5, { glow = 1.8, fade = { { 0, 1 }, { 0.12, 0.55 }, { 1, 0.35 } } })
	function P.set(from, dir, dist, wall)
		local to = from + dir * dist
		local t = os.clock()
		local size = firstPerson() and 0 or 1.7 -- from your own eyes they would only cover the crosshair
		line.a.CFrame, line.b.CFrame = CFrame.new(from + dir * math.min(2.5, dist)), CFrame.new(to)
		for i, q in ipairs(P.dots) do
			local k = (i / #P.dots + t * 0.55) % 1
			local at = from + dir * (2.5 + (dist - 2.5) * k)
			V.put(q, CFrame.lookAt(at, at + dir) * A(0, 0, t * 5 + i), size * math.min(1, k * 6, (1 - k) * 6) + 0.01)
		end
		local n = wall or UP
		ring.part.CFrame = CFrame.fromMatrix(to + n * 0.2, n:Cross(V3(0.31, 0.1, 0.94)).Unit, n)
		ring.set(4.6 + sin(t * 7) * 0.5, wall and 0.05 or 0.25)
	end
	function P.kill()
		ring.kill() line.kill()
		for _, q in ipairs(P.dots) do q.p:Destroy() end
	end
	return P
end

local function caught(char, look, pos, mineOwn)
	local root = rootOf(char)
	if not char:FindFirstChild("UpperTorso") then return end
	if not held[char] then V.pose(char, CATCH) end
	FX.flare(pos, look.glow, 5, 0.18)
	ringAt(pos, (workspace.CurrentCamera.CFrame.Position - pos).Unit, look.glow, 1, 6, 0.24)
	V.sparkle(pos, look, 6, 0.5)
	sound("mush", root, 0.3, 0.9)
	sound("knock", root, 0.35, 0.8)
	if mineOwn then FX.shake(0.16, pos) end
	-- it turns once more in the hand and is put away
	local q = V.piece("bnRang", look.skin)
	FX.run(0.3, function(k)
		if not char.Parent or not root.Parent then return end
		V.put(q, grip(char) * A(0, k * 9, 0), 3.6 * (1 - FX.inn(k)) + 0.01)
	end, function() q.p:Destroy() end)
end
-- the whole flight, there and back. id nil: your own, started with the key
local flying = {}
function M.clank(char, pos, spent) if flying[char] and not spent then flying[char].clank = pos end end
function M.rang(id, char, from, dir, dist, wall, shadow)
	local own = char == lp.Character
	if own and id and os.clock() - mine.rang < 1.5 then return end -- already flying
	if own then mine.rang = os.clock() end
	local root, look = rootOf(char), lookOf(shadow)
	if not root then return end
	local H = held[char]
	if H then H.taken = true held[char] = nil end
	if not shadow then V.pose(char, HURL) end
	local F = { q = H and H.q or V.piece("bnRang", look.skin), pos = H and H.pos or V.hand(char, "Right") }
	F.q.p.Color = look.skin
	local size0 = H and H.size or 2.5
	local gap = F.pos - from
	local turn, outTime = from + dir * dist, Path.outTime(dist, wall)
	local side = dir:Cross(UP)
	side = side.Magnitude > 0.05 and side.Unit or V3(1, 0, 0)
	local level = flat(dir, flat(root.CFrame.LookVector))
	local base = CFrame.lookAt(Vector3.zero, level)
	local spin, way, tilt, homeDist, nextBit = 0, 1, 0.34, nil, 0
	local rim = CFrame.new(F.pos)
	local disc = FX.disc("ring", CFrame.new(F.pos), 6, look.bright, { glow = 1.7, fade = 0.55, both = true })
	loop("spin", disc.part, 0.14, 0.5) -- only a low flutter
	local function tip(s) return function(t) return rim * V3(s * (2.3 + 0.4 * sin(t * 13)), 0, 0) end end -- on the edge of the disc, not on the spinning tips: those draw corners
	local tails = {}
	local function tail(at, ...)
		local job, p = FX.ribbon(at, 9, ...)
		tails[#tails + 1] = { job = job, p = p, at = at }
	end
	tail(tip(1), { look.bright, look.glow, look.hot }, 0.95, 0.19, { glow = 1.9, fade = 0.1 })
	tail(tip(-1), { look.bright, look.glow, look.leaf }, 0.95, 0.19, { glow = 1.7, fade = 0.15 })
	tail(function() return F.pos end, { look.bright, look.hot }, 1.5, 0.24, { glow = 1, fade = 0.5 })
	sound("whoosh", from, 0.5, 0.95)
	sound("squish", from, 0.3, 0.8, 0.4)
	FX.flare(F.pos, look.glow, 4, 0.16)
	flying[char] = F
	F.job = FX.run(9, function(_, t, dt)
		if F.clank and t < outTime then turn, outTime, wall = F.clank, t, -level end -- a circling kiwi was in the way: straight home
		F.clank = nil
		if not root.Parent or not alive(char) then -- nobody to come back to
			slices(F.pos, look, 5, 0.9, 15)
			V.leaves(F.pos, 3, { look = look, power = 12, size = 0.7 })
			F.job.stop = true
			return
		end
		local done
		if t < outTime then
			F.pos = from + dir * Path.out(t, dist, wall) + gap * (1 - FX.smooth(t / 0.13))
		else
			if not homeDist then
				homeDist = math.max((Path.hand(root) - turn).Magnitude, 6)
				if wall then
					way, tilt = -1, -tilt
					ringAt(turn, wall, look.glow, 1.5, 9, 0.3)
					FX.flare(turn, look.glow, 6, 0.18)
					V.fling("bnSlice", look.skin, turn, 4, { size = 0.7, power = 16, life = 0.7, push = wall * 10 })
					V.dirt(turn, 0.6, 3)
					sound("knock", turn, 0.9, 0.85) -- the dull hit
					sound("thud", turn, 0.5, 1.1)
					sound("mush", turn, 0.22, 0.8)
					if own then FX.shake(0.2, turn) end
				else
					V.sparkle(turn, look, 6, 0.6)
					sound("whoosh", turn, 0.25, 0.8)
				end
			end
			local f = Path.home(t - outTime, homeDist)
			local target = Path.hand(root):Lerp(V.hand(char, "Right"), FX.smooth((f - 0.6) / 0.4))
			F.pos = Path.back(turn, target, side, f, homeDist)
			if not wall then tilt = 0.34 - 0.68 * FX.smooth(f / 0.35) end
			done = f >= 1
		end
		if done then
			caught(char, look, F.pos, own)
			F.job.stop = true
			return
		end
		spin += dt * 31 * way
		rim = CFrame.new(F.pos) * base * A(0, 0, tilt)
		local grown = FX.smooth(t / 0.16)
		V.put(F.q, rim * A(0, spin, 0), size0 + (5.4 - size0) * grown)
		disc.part.CFrame = rim
		for _, x in ipairs(tails) do x.p.CFrame = CFrame.new(x.at(t)) end -- in the same frame as the banana, never one behind
		disc.set(6.4 * grown + sin(t * 40) * 0.2, 0.5, spin * 50)
		if t > nextBit then
			nextBit = t + 0.09
			if not bits.far(F.pos, 160) then V.sparkle(F.pos, look, 1, 0.55) end
		end
	end, function()
		if flying[char] == F then flying[char] = nil end
		F.q.p:Destroy()
		disc.kill()
		for _, x in ipairs(tails) do x.job.stop = true end
		if own then mine.rang = os.clock() - 1.1 end -- a late announcement of a very short throw
	end)
end
function M.cut(model, pos, dir, char, shadow) -- it went through somebody
	local root, look = rootOf(model), lookOf(shadow)
	if not root or bits.far(pos, 220) then return end
	local at = root.Position:Lerp(pos, 0.3)
	FX.flare(at, look.glow, 7, 0.18)
	local side = dir:Cross(UP)
	side = side.Magnitude > 0.05 and side.Unit or V3(1, 0, 0)
	for i = -1, 1, 2 do -- two quick strokes across
		local b = FX.beam(at - dir * 4 + side * i * 1.4 + UP * i, at + dir * 4.5 - side * i * 1.4 - UP * i * 0.6, "streak", { look.cream, look.bright }, 1.5, 0.4, { glow = 4 })
		FX.run(0.17, function(k) b.beam.Transparency = NumberSequence.new(k) b.beam.Width0 = 1.5 * (1 - k) end, b.kill)
	end
	slices(at, look, 4, 0.75, 17, dir * 12)
	drops(at, look, 5, 0.5, 18)
	sound("mush", root, 0.38, 0.85)
	sound("knock", root, 0.7, 0.95)
	if char == lp.Character or model == lp.Character then FX.shake(0.24, at) end
	flinch(model, root)
end

------------------------------------------------------------ 2. BANANA SURF
local rides, kicks = {}, {}
local BOARD = 9.5
local groundRay = RaycastParams.new()
groundRay.FilterType = Enum.RaycastFilterType.Exclude
function M.riding(char) return rides[char] end
function M.ride(char, now) -- now: your own, started with the key
	local own = char == lp.Character
	if own and not now and (rides[char] or os.clock() - mine.ride < 1.5) then return end
	if own then mine.ride = os.clock() end
	local root, hum = rootOf(char), char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end
	M.unride(char)
	local look = Ripe
	local foot = hum.HipHeight + root.Size.Y / 2
	local R = { q = V.piece("bnBoard", look.skin), speed = 0, lean = 0, land = -9, turn = 0, cf = root.CFrame }
	rides[char] = R
	local g0 = V.ground(root.Position, 2, 12)
	if g0 then
		V.dirt(g0, 1.3, 6)
		bits.wave(g0, look.glow, 2, 15, 0.4, 2.4)
	end
	V.leaves(root.Position - UP * 2, 7, { look = look, power = 20 })
	slices(root.Position - UP * 2, look, 4, 0.8, 18)
	sound("mush", root, 0.32, 0.75)
	sound("squish", root, 0.5, 0.75, 0.6)
	sound("whoosh", root, 0.35, 0.8)
	local function balance(name, c, t)
		local k = clamp(R.speed / 120, 0, 1)
		local air = R.air and 1 or 0
		local dip = math.exp(-7 * (os.clock() - R.land)) -- knees take the landing
		if name == "RightShoulder" then return c * A(rad(sin(t * 5.1) * 5), 0, rad(R.lean * 34 + sin(t * 6.3) * 5 + air * 24)) end
		if name == "LeftShoulder" then return c * A(rad(sin(t * 4.7) * 5), 0, rad(R.lean * 34 + sin(t * 5.7) * 5 - air * 24)) end
		if name == "Waist" then return c * A(rad(-12 * k - 14 * dip), 0, rad(R.lean * -14 + sin(t * 9) * 1.5)) end
		if name == "Root" then return c * CFrame.new(0, -0.45 * dip + 0.25 * air, 0) end
		if name:find("Knee") then return c * A(rad(-34 * dip - 16 * air), 0, 0) end
		if name:find("Hip") then return c * A(rad(24 * dip + 12 * air), 0, 0) end
	end
	R.pose = V.pose(char, SURF, balance, true)
	local poseT, stale = -1, 0

	local anchor = FX.anchor(root.Position)
	local dust = FX.emitter(anchor, { tex = "smoke", color = rgb(170, 150, 110), size = { { 0, 0.8 }, { 0.4, 2.6 }, { 1, 4 } }, fade = { { 0, 0.35 }, { 0.5, 0.7 }, { 1, 1 } }, life = { 0.4, 0.8 }, speed = { 8, 22 }, spread = Vector2.new(34, 18), drag = 3, accel = V3(0, 5, 0), spin = { -80, 80 }, add = 0, lit = 1, glow = 1.6, rate = 1, face = Enum.NormalId.Back })
	local wind = loop("spin", anchor, 0, 0.4)
	local tails = {}
	for i, s in ipairs({ -1, 1 }) do
		tails[i] = FX.ribbon(function() return (R.cf * CFrame.new(s * 0.95, 0.5, BOARD * 0.36)).Position end, 13, { look.cream, look.bright, look.hot }, 0.75, 0.38, { glow = 2, fade = 0.2 })
	end
	tails[3] = FX.ribbon(function() return (R.cf * CFrame.new(0, 2.3, BOARD * 0.5)).Position end, 13, { rgb(255, 255, 255), look.bright }, 0.55, 0.5, { glow = 1.6, fade = 0.3 })
	local rush = own and FX.overlay("rush", look.cream, 1, 3) or nil
	local fov = own and workspace.CurrentCamera.FieldOfView or nil
	local dir, water, onGround, sampled, nextBit, nextRing, top = flat(root.CFrame.LookVector), false, true, 0, 0.3, 0, false
	R.job = FX.run(13, function(_, t, dt)
		if R.over or not root.Parent or hum.Health <= 0 then R.job.stop = true return end
		stale = R.pose.t == poseT and stale + dt or 0
		poseT = R.pose.t
		if stale > 0.6 then R.pose, stale = V.pose(char, SURF, balance, true), 0 end -- another ability moved the arms: back on the board
		local v = root.AssemblyLinearVelocity * FLAT
		R.speed += (v.Magnitude - R.speed) * math.min(1, dt * 10)
		local k = clamp(R.speed / 120, 0, 1)
		local new = flat(root.CFrame.LookVector, dir)
		local bend = dir:Cross(new).Y / math.max(dt, 1 / 240) -- radians a second, left is positive
		dir = new
		R.turn += (clamp(bend, -1.5, 1.5) - R.turn) * math.min(1, dt * 6)
		R.lean = clamp(R.turn / 0.45, -1, 1) -- it only turns a little, so even that shows
		-- the board under the feet
		local s = BOARD * FX.back(math.min(1, t / 0.24)) + 0.01
		local dip = math.exp(-7 * (os.clock() - R.land))
		local tired = FX.smooth((t - (Path.RIDE_TIME - 1.3)) / 1.3) -- it gets overripe and starts to shake
		local cf = root.CFrame * CFrame.new(0, -(foot + 0.98) - (1 - FX.out(math.min(1, t / 0.2))) * 2 + sin(t * 7) * 0.05, 0.1)
		cf *= A(rad(sin(t * 5) * 1.4 + 7 * dip + (R.air and 9 or 0)), rad(R.lean * 9), rad(sin(t * 3.7) * 1.5))
		if tired > 0 then
			cf *= CFrame.new(sin(t * 61) * 0.12 * tired, cos(t * 53) * 0.08 * tired, 0) * A(0, sin(t * 47) * 0.04 * tired, 0)
			R.q.p.Color = look.skin:Lerp(rgb(206, 140, 90), tired * (0.6 + 0.4 * sin(t * 22)))
		elseif t < 0.3 then R.q.p.Color = rgb(255, 250, 200):Lerp(look.skin, t / 0.3) end
		R.cf = cf
		V.put(R.q, cf, V3(s * (1 + 0.1 * dip), s * (1 - 0.16 * dip), s))
		-- what is underneath: dust in its colour, or spray on water
		if t - sampled > 0.07 then
			sampled = t
			groundRay.FilterDescendantsInstances = { char, V.folder, FX.folder }
			local hit = workspace:Raycast(cf.Position + UP * 1.5, V3(0, -7, 0), groundRay)
			onGround = hit ~= nil
			local high = not hit or cf.Position.Y - hit.Position.Y > 3 -- a hop, or over an edge
			if t > 0.4 and high ~= (R.air or false) then M.hop(char, high) end
			if hit then
				water = hit.Instance.Name == "Sea"
				local c = water and rgb(226, 244, 255) or (hit.Instance:IsA("Terrain") and rgb(170, 140, 100) or hit.Instance.Color):Lerp(rgb(255, 246, 224), 0.35)
				dust.Color = FX.cseq(c)
				R.ground = hit.Position
			end
			dust.Rate = onGround and (6 + 44 * k + 26 * math.abs(R.lean)) or 0
			wind.Volume, wind.PlaybackSpeed = 0.05 + 0.15 * k, 0.4 + 0.2 * k
		end
		anchor.CFrame = CFrame.lookAt((cf * CFrame.new(0, -0.9, BOARD * 0.36)).Position, (cf * CFrame.new(0, -1.6, -BOARD)).Position)
		if t > nextBit and not bits.far(cf.Position, 170) then
			nextBit = t + 0.16 - 0.08 * k
			local tail = cf * V3(-R.lean * 0.8, -0.7, BOARD * 0.3)
			if onGround and k > 0.12 then
				if water then drops(tail, { cream = rgb(206, 236, 255) }, 2, 0.6, 14 + 10 * k)
				else FX.shatter(tail, 1, { color = dust.Color.Keypoints[1].Value:Lerp(rgb(80, 60, 40), 0.35), size = 0.45, power = 14 + 10 * k, fall = 62, up = 0.7, life = 0.55, from = 0.3 }) end
			end
			if rand() < 0.25 + 0.4 * k then V.sparkle(cf.Position + V3(rand() - 0.5, 0.4, rand() - 0.5) * 3, look, 1, 0.5) end
			if rand() < 0.12 then slices(tail, look, 1, 0.6, 12) end
		end
		if water and onGround and t > nextRing then
			nextRing = t + 0.13
			bits.wave(R.ground, rgb(226, 246, 255), 2, 9, 0.5, 1.8)
		end
		if k > 0.94 and not top then -- as fast as it gets
			top = true
			ringAt(cf.Position, dir, look.glow, 2, 17, 0.4)
			FX.flare(cf * V3(0, 1, -BOARD * 0.5), look.glow, 9, 0.25)
			sound("pass", root, 0.35, 0.9)
			if own then FX.shake(0.3) end
		end
		if own then
			rush.ImageTransparency = 1 - 0.34 * FX.smooth((k - 0.45) / 0.55) * (0.85 + 0.15 * sin(t * 30))
			rush.Rotation = (math.floor(t * 18) % 4) * 90
			local cam = workspace.CurrentCamera
			cam.FieldOfView += (fov + 15 * k * k - cam.FieldOfView) * math.min(1, dt * 6)
		end
	end, function()
		if not R.taken then R.q.p:Destroy() end
		dust.Enabled = false
		wind:Stop()
		FX.gone(anchor, 1)
		for _, j in ipairs(tails) do j.stop = true end
		if own then
			rush:Destroy()
			local cam, from = workspace.CurrentCamera, workspace.CurrentCamera.FieldOfView
			FX.run(0.35, function(k) cam.FieldOfView = from + (fov - from) * FX.out(k) end)
		end
		if rides[char] == R then rides[char] = nil end
		R.pose.stop()
	end)
	return R
end
function M.hop(char, up) -- up: it leaves the ground, else it comes down again
	local R = rides[char]
	if not R then return end
	local pos = R.cf.Position
	if up then
		R.air = true
		sound("squish", rootOf(char), 0.3, 0.9, 0.4)
		bits.wave(pos - UP, Ripe.glow, 1, 9, 0.3, 2)
	else
		R.air, R.land = false, os.clock()
		sound("thud", rootOf(char), 0.35, 0.9)
		sound("mush", rootOf(char), 0.2, 0.8)
		if R.ground then V.dirt(R.ground, 0.9, 4) bits.wave(R.ground, Ripe.glow, 1.5, 11, 0.32, 2) end
		slices(pos, Ripe, 2, 0.6, 14)
		if char == lp.Character then FX.shake(0.22) end
	end
end
function M.clang(char, pos, normal) -- scraped along a wall
	ringAt(pos, normal, Ripe.glow, 1, 6, 0.24)
	slices(pos, Ripe, 3, 0.6, 14, normal * 8)
	sound("knock", rootOf(char), 0.45, 0.85)
	sound("mush", rootOf(char), 0.25, 0.85)
	FX.shake(0.16)
end
function M.unride(char)
	local R = rides[char]
	if R then
		R.over = true
		rides[char] = nil
	end
	return R
end
function M.ram(model, dir, char, shadow) -- somebody was in the way
	local root, look = rootOf(model), lookOf(shadow)
	if not root or bits.far(root.Position, 220) then return end
	local at = root.Position - dir
	FX.flare(at, look.glow, 9, 0.2)
	ringAt(at, dir, look.glow, 2, 12, 0.28)
	slices(at, look, 7, 0.95, 26, dir * 14)
	drops(at, look, 8, 0.6, 26)
	splat(root.Position, look, 2.2, 1.6)
	sound("mush", root, 0.5, 0.7)
	sound("splat", root, 0.4, 0.6, 0.7)
	sound("thud", root, 0.7, 0.8)
	if char == lp.Character or model == lp.Character then FX.shake(0.5, at) end
	if model:FindFirstChild("UpperTorso") and not model:GetAttribute("IsBoss") then V.pose(model, SLIP) end
end
-- the banana goes on alone. id nil: your own, started with the key; char nil: the shadow clone's
function M.kick(id, char, from, dir, speed, shadow)
	local own = char ~= nil and char == lp.Character
	if own and id and os.clock() - mine.kick < 1.5 then
		kicks[id], kicks.own = kicks.own, nil
		return
	end
	local look = lookOf(shadow)
	local R = char and M.unride(char)
	local K = { q = R and R.q or V.piece("bnBoard", look.skin), pos = R and R.cf.Position or from }
	if R then R.taken = true end
	if own then mine.kick = os.clock() end
	kicks[own and not id and "own" or id] = K
	K.q.p.Color = look.skin
	if char and rootOf(char) then
		V.pose(char, FLIP, function(name, c, t)
			if name == "Root" then return c * A(2 * pi * FX.smooth((t - 0.06) / 0.5), 0, 0) end -- once over backwards
		end)
		sound("whoosh", rootOf(char), 0.4, 0.85)
		FX.ribbon(function() local r = rootOf(char) return r and V.hand(char, "Right") or K.pos end, 0.5, { look.cream, look.bright }, 0.8, 0.22, { glow = 2, fade = 0.2 })
	end
	bits.wave(K.pos - UP, look.glow, 2, 13, 0.34, 2.6)
	sound("squish", K.pos, 0.5, 0.8, 0.5)
	sound("pass", K.pos, 0.3, 0.9)
	local skip = { char or V.folder, V.folder, FX.folder }
	local tail = FX.ribbon(function() return K.pos end, 1.4, { look.cream, look.bright, look.hot }, 2.4, 0.3, { glow = 2.4, fade = 0.1 })
	local t0, high = 0, from.Y
	K.job = FX.run(1.4, function(_, t, dt)
		if K.over then K.job.stop = true return end
		if t < Path.KICK_TIME + (shadow and 0.25 or 0) then K.pos += dir * speed * dt end -- there it waits for the server's word
		if t - t0 > 0.03 then
			t0 = t
			local g = Path.cast(K.pos + UP * 4, V3(0, -14, 0), skip)
			if g then high = g.Position.Y + 1.5 end
			if g and not bits.far(K.pos, 170) then FX.shatter(g.Position, 1, { color = rgb(150, 116, 84), size = 0.5, power = 16, fall = 62, up = 0.7, life = 0.5 }) end
		end
		K.pos = V3(K.pos.X, K.pos.Y + (high - K.pos.Y) * math.min(1, dt * 16), K.pos.Z)
		local grow = shadow and FX.back(math.min(1, t / 0.15)) * 0.7 or 1
		V.put(K.q, CFrame.lookAt(K.pos, K.pos + dir) * A(rad(-8), 0, t * 21), BOARD * grow + 0.01)
	end, function()
		K.q.p:Destroy()
		tail.stop = true
		for i, o in pairs(kicks) do if o == K then kicks[i] = nil end end
	end)
	return K
end
-- it bursts. power 0 to 1; char: it met a wall under its rider
function M.burst(id, pos, power, shadow, char)
	local K = id and kicks[id] or not id and char and kicks.own
	if K then K.over = true end
	if char then
		if char == lp.Character and id == nil and os.clock() - mine.kick < 1.5 then return end -- seen already
		M.unride(char)
		V.pose(char, BONK)
		if char == lp.Character then mine.kick = os.clock() end
	end
	if bits.far(pos, 260) then return end
	local look = lookOf(shadow)
	local size = 0.75 + 0.5 * power
	splash(pos - UP, look, 4.2 * size)
	splash(pos - UP, look, 2.4 * size)
	splat(pos, look, 5.4 * size, 2.4)
	for i = 1, 6 do -- the peel flies in all directions
		local a = i / 6 * 2 * pi
		V.fling("bnStrip", look.skin, pos, 1, { size = 4.4 * size, power = 24, life = 1.05, up = 0.7, push = V3(cos(a), 0, sin(a)) * 14, fall = 64 })
	end
	slices(pos, look, 12, 1.35 * size, 32)
	drops(pos, look, 12, 0.8, 32)
	V.leaves(pos, 6, { look = look, power = 26, size = 1 })
	local g = V.ground(pos, 3, 10)
	if g then
		bits.wave(g, look.glow, 3, 24, 0.45, 3)
		bits.wave(g, rgb(255, 255, 255), 2, 15, 0.3, 2.4)
		V.dirt(g, 1.6, 6)
	end
	FX.burst(pos, 12, { tex = "glow", color = { rgb(255, 255, 240), look.glow, look.hot }, size = { { 0, 2.4 }, { 0.25, 4.6 }, { 1, 0 } }, life = { 0.3, 0.6 }, speed = { 10, 34 }, drag = 5, glow = 2.4 })
	FX.flare(pos, look.glow, 15 * size, 0.26)
	FX.light(pos, look.glow, 30, 2.6, 0.4)
	sound("boom2", pos, 0.35, 1.2, 0.8)
	sound("mush", pos, 0.55, 0.6)
	sound("splat", pos, 0.6, 0.55, 1.2)
	sound("squish", pos, 0.6, 0.65, 0.8)
	FX.shake(0.45 + 0.3 * power, pos)
	if not shadow then shout("BANANA SPLIT!", pos, 4.5, look, 250) end
end
function M.fall(char) -- knocked off, or gone
	local R = M.unride(char)
	if not R then return end
	local pos = R.cf.Position
	for i = 1, 5 do V.fling("bnStrip", Ripe.skin, pos, 1, { size = 3.6, power = 17, life = 0.9, up = 0.6 }) end
	slices(pos, Ripe, 6, 1, 20)
	drops(pos, Ripe, 5, 0.6, 18)
	sound("mush", pos, 0.38, 0.75)
	sound("splat", pos, 0.35, 0.65, 0.7)
end

------------------------------------------------------------ 3. THE PEEL TRAP
local peels = {}
local function newPeel(look)
	local P = { stem = V.piece("bnStem", look.skin), strips = {}, look = look }
	for i = 1, 5 do P.strips[i] = { q = V.piece("bnStrip", look.skin), a = i / 5 * 2 * pi + 0.3, ph = i * 2.5, len = 0.98 + rand() * 0.05 } end
	-- tilt: 0 it lies there, below 0 the ends stand up, above 0 they hang down; flap: how much they move
	function P.draw(cf, size, tilt, flap, t, thick)
		for _, s in ipairs(P.strips) do
			local k = size * s.len
			V.put(s.q, cf * A(0, s.a, 0) * CFrame.new(0, 0, 0.07 * size) * A(tilt + sin(t * 15 + s.ph) * flap, 0, sin(t * 11 + s.ph) * flap * 0.4), V3(k, k * (thick or 1), k))
		end
		V.put(P.stem, cf * A(sin(t * 9) * flap * 0.5, 0, 0.12), size * 0.42)
	end
	function P.tint(c, k)
		for _, s in ipairs(P.strips) do s.q.p.Color = look.skin:Lerp(c, k) end
		P.stem.p.Color = look.skin:Lerp(c, k)
	end
	function P.kill()
		for _, s in ipairs(P.strips) do s.q.p:Destroy() end
		P.stem.p:Destroy()
	end
	return P
end
function M.lob(char) -- your own arm starts with the key
	if char == lp.Character then mine.lob = os.clock() end
	V.pose(char, LOB)
	sound("squish", rootOf(char), 0.35, 0.9, 0.4)
end
function M.peel(id, char, from, v, g, flight, shadow)
	local look = lookOf(shadow)
	if not shadow and not (char == lp.Character and os.clock() - mine.lob < 1.2) then M.lob(char) end
	local P = newPeel(look)
	peels[id] = P
	P.pos = rootOf(char) and V.hand(char, "Right") or from
	local gap = P.pos - from
	local axis = flat(v)
	local turn = V3(axis.Z, 0, -axis.X)
	local dizzy, nextBit = 0, 0
	P.trail = FX.ribbon(function() return P.pos end, 3, { look.cream, look.bright }, 1.5, 0.28, { glow = 2, fade = 0.25 })
	sound("whoosh", from, 0.25, 0.8)
	P.job = FX.run(flight + 2.5, function(_, t, dt)
		if P.landed or P.gone then P.job.stop = true return end
		local u = math.min(t, flight)
		P.pos = from + v * u + g * (u * u / 2) + gap * (1 - FX.smooth(t / 0.2))
		dizzy += dt * 10
		-- it whirls like a skirt: the faster it falls, the higher the ends stand
		local fall = clamp((v.Y + g.Y * u) / 40, -1, 1)
		P.draw(CFrame.new(P.pos) * CFrame.fromAxisAngle(turn, sin(t * 6) * 0.4) * A(0, dizzy, 0), 1.6 + 3.2 * FX.smooth(t / 0.3), 0.35 * fall - 0.35, 0.09, t)
		if t > nextBit then
			nextBit = t + 0.08
			if not bits.far(P.pos, 150) then V.sparkle(P.pos, look, 1, 0.5) end
		end
	end, function()
		P.trail.stop = true
		if not P.landed and not P.gone then P.kill() peels[id] = nil end
	end)
end
function M.land(id, pos, normal, shadow, life)
	local look = lookOf(shadow)
	local P = peels[id]
	if not P then P = newPeel(look) peels[id] = P end
	P.landed = true
	normal = normal.Y > 0.4 and normal or UP
	local size = 5
	local base = CFrame.fromMatrix(pos + normal * 0.33 * size, normal:Cross(V3(0.31, 0.1, 0.94)).Unit, normal) * A(0, rand() * 6, 0)
	P.pos, P.base, P.size = pos, base, size
	bits.wave(pos, look.glow, 2, 13, 0.36, 2.6)
	splash(pos, look, 1.8)
	slices(pos, look, 3, 0.7, 14)
	V.leaves(pos + UP, 3, { look = look, power = 12, size = 0.7 })
	sound("mush", pos, 0.32, 0.8)
	sound("squish", pos, 0.3, 0.75, 0.5)
	local glint = 1.2 + rand()
	P.lie = FX.run(life + 1, function(_, t)
		if P.gone then P.lie.stop = true return end
		-- flops down, bounces once, then lies in wait; a slow breath and a glint now and then
		local flop = math.exp(-7 * t) * cos(t * 22)
		local breath = sin(t * 2.1) * 0.03
		local old = FX.smooth((t - life + 1.2) / 1.2)
		P.draw(base * CFrame.new(0, -0.28 * size * old, 0), size * (1 + 0.1 * flop) * (1 - 0.45 * old), -0.75 * flop + breath - 0.35 * old, 0.012, t, 1 + 0.2 * flop - 0.5 * old)
		if old > 0 then P.tint(look.dead, old * 0.9) end
		if t > glint then
			glint = t + 1.8 + rand() * 1.4
			if not bits.far(pos, 120) then
				local at = base * V3(rand() - 0.5, 0.05, rand() - 0.5) * 1
				FX.flare(base.Position + (at - base.Position) * 3 + UP * 0.3, look.glow, 2.2, 0.3)
			end
		end
	end, function()
		if not P.gone then P.kill() peels[id] = nil end
	end)
end
function M.wilt(id) -- nobody came
	local P = peels[id]
	if not P then return end
	if not P.base then -- stopped in the air
		P.gone = true
		peels[id] = nil
		slices(P.pos, P.look, 5, 0.8, 16)
		splash(P.pos, P.look, 1.6)
		sound("mush", P.pos, 0.3, 0.8)
		P.kill()
		return
	end
	P.gone = true
	peels[id] = nil
	local size = P.size
	V.leaves(P.pos + UP * 0.5, 3, { look = { leaf = P.look.dead, leaf2 = P.look.dead, petal = P.look.dead }, power = 8, size = 0.6 })
	FX.run(0.3, function(k, t) P.draw(P.base * CFrame.new(0, -0.3 * size, 0), size * 0.55 * (1 - k) + 0.01, -0.35, 0, t, 0.5) end, P.kill)
end
function M.slip(id, model, dir, pos) -- somebody stepped on it
	local P = peels[id]
	local look = P and P.look or Ripe
	if P then
		P.gone = true
		peels[id] = nil
		-- the peel shoots out from under the foot
		local at, v = pos + UP, -dir * 16 + V3((rand() - 0.5) * 10, 30, (rand() - 0.5) * 10)
		local turn = V3(dir.Z, 0, -dir.X)
		FX.run(0.95, function(k, t, dt)
			v += V3(0, -72, 0) * dt
			at += v * dt
			P.draw(CFrame.new(at) * CFrame.fromAxisAngle(turn, -t * 13) * A(0, t * 5, 0), 4.6 * (1 - FX.smooth((k - 0.7) / 0.3)) + 0.01, 0.3, 0.2, t)
		end, P.kill)
	end
	local root = rootOf(model)
	if not root or bits.far(pos, 220) then return end
	local _, tall = bits.sizeOf(model, root)
	splash(pos, look, 2.6)
	bits.wave(pos, look.glow, 2, 15, 0.36, 2.8)
	FX.flare(pos + UP, look.glow, 6, 0.2)
	slices(pos + UP, look, 5, 0.8, 20)
	sound("slide", root, 0.45, 0.9)
	sound("squish", root, 0.6, 0.8, 0.6)
	sound("mush", root, 0.28, 0.95)
	if model == lp.Character then FX.shake(0.5) end
	shout("WOOPS!", root, tall * 0.5 + 2.2, look, 170)
	if model:FindFirstChild("UpperTorso") and not model:GetAttribute("IsBoss") then
		local ph = rand() * 6
		V.pose(model, SLIP, function(name, c, t)
			if name:find("Shoulder") then return c * A(sin(t * 24 + ph + #name * 2) * 0.7, 0, 0) end
			if name:find("Hip") then return c * A(sin(t * 20 + ph + #name * 2) * 0.35, 0, 0) end
		end)
	end
	-- a smear of banana behind them, and slices that go round their head
	local last, stars = root.Position, {}
	for i = 1, 3 do stars[i] = V.piece("bnSlice", look.skin) end
	FX.ribbon(function() return root.Parent and root.Position - UP * tall * 0.35 or last end, 0.9, { look.cream, look.bright }, 1.7, 0.45, { glow = 1.4, fade = 0.3 })
	FX.run(1.7, function(k, t)
		if not root.Parent then return end
		if t < 0.95 and (root.Position - last).Magnitude > 3.2 then
			last = root.Position
			splat(last, look, 1.5 + rand(), 1.3)
		end
		local head = model:FindFirstChild("Head")
		local c = head and head.Position + UP * (head.Size.Y * 0.5 + 0.7) or root.Position + UP * tall * 0.6
		for i, q in ipairs(stars) do
			local a = t * 7 + i / 3 * 2 * pi
			V.put(q, CFrame.new(c + V3(cos(a) * 1.5, sin(t * 9 + i) * 0.2, sin(a) * 1.5)) * A(0.5, -a, 0.4), 0.75 * math.min(1, t * 6, (1 - k) * 5) + 0.01)
		end
	end, function() for _, q in ipairs(stars) do q.p:Destroy() end end)
end
M.bits = { newPeel = newPeel, Ripe = Ripe } -- for AbilityExhibits
return M
