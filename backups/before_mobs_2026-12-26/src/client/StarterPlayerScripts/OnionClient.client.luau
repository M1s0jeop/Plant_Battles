-- OnionClient: draws what the server announces about the spring onion's abilities, and what the stink does to your own eyes.
-- (Your own bounce, breath and meditation are drawn at once by the key scripts. The look is in OnionMoves.)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Onion = require(RS:WaitForChild("OnionMoves"))
local UI = require(RS:WaitForChild("PlantUIKit"))
local FX = require(RS:WaitForChild("BossFX"))
local Abilities = RS:WaitForChild("Abilities")
local lp = Players.LocalPlayer
local rgb, rand, sin, cos, pi, clamp = Color3.fromRGB, math.random, math.sin, math.cos, math.pi, math.clamp

Abilities:WaitForChild("OnionFX").OnClientEvent:Connect(function(kind, a, ...)
	if kind == "cloud" then Onion.cloud(a, ...)
	elseif kind == "choke" then Onion.choke(a)
	elseif kind == "drop" then Onion.drop(a, ...)
	elseif kind == "splat" then Onion.splat(a, ...)
	elseif not a then return -- too far away to be loaded
	elseif kind == "storm" then Onion.storm(a, ...)
	elseif kind == "stormHit" then Onion.stormHit(a)
	elseif kind == "stormEnd" then Onion.stormEnd(a)
	elseif a == lp.Character then return
	elseif kind == "bounce" then Onion.bounce(a, ...)
	elseif kind == "breath" then Onion.breath(a, ...) end
end)

------------------------------------------------------------ YOUR EYES IN THE STINK
-- While you stand in an enemy's stink the server keeps pinging (OnionStink). Everything goes soft, green fog creeps in from the edges of the
-- screen the longer you stay, tears run down, the eyes squeeze shut and the head sways. When the pings stop it clears within a second.
local BLUR, BLUR_MORE = 13, 6 -- at once, and after a few seconds in it
local HAZE = 0.24
local SWAY, ROLL, FOV_WOBBLE = 0.4, 0.05, 4
local STINK = { rgb(170, 200, 88), rgb(134, 170, 70), rgb(204, 224, 124) }

local stinkUntil = 0
Abilities:WaitForChild("OnionStink").OnClientEvent:Connect(function(ttl)
	stinkUntil = math.max(stinkUntil, os.clock() + (typeof(ttl) == "number" and ttl or 1))
end)
lp.CharacterAdded:Connect(function() stinkUntil = 0 end)

local blur = Instance.new("BlurEffect")
blur.Name, blur.Size, blur.Enabled, blur.Parent = "OnionStinkBlur", 0, false, Lighting
local depth = Instance.new("DepthOfFieldEffect") -- what is far away disappears first
depth.Name, depth.Enabled, depth.FocusDistance, depth.InFocusRadius, depth.NearIntensity, depth.FarIntensity, depth.Parent = "OnionStinkDepth", false, 6, 14, 0, 0, Lighting
local grade = Instance.new("ColorCorrectionEffect")
grade.Name, grade.Enabled, grade.Parent = "OnionStinkGrade", false, Lighting

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Enabled = "OnionStinkGui", false, true, 40, false
gui.Parent = lp:WaitForChild("PlayerGui")
local function frame(color, z)
	local f = Instance.new("Frame")
	f.BackgroundColor3, f.BorderSizePixel, f.BackgroundTransparency, f.AnchorPoint, f.ZIndex, f.Parent = color, 0, 1, Vector2.new(0.5, 0.5), z, gui
	return f
end
local haze = frame(rgb(158, 194, 84), 1)
haze.Size, haze.Position = UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5)

local fog = {}
for i = 1, 14 do -- lumps of fog all around the edge; the middle stays open, only blurred
	local l = Instance.new("ImageLabel")
	l.BackgroundTransparency, l.AnchorPoint, l.Image, l.ImageColor3, l.ImageTransparency, l.ZIndex = 1, Vector2.new(0.5, 0.5), FX.Tex.smoke, STINK[i % 3 + 1], 1, 2
	l.Parent = gui
	fog[i] = { l = l, a = i / 14 * 2 * pi, size = 0.5 + rand() * 0.24, ph = rand() * 6, turn = (rand() - 0.5) * 16 }
end
local lids = {}
for i = 1, 2 do -- the eyelids: two big round shapes above and below the picture
	local f = frame(rgb(46, 58, 22), 6)
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(1, 0), f
	f.BackgroundTransparency = 0.05
	lids[i] = f
end
local tears = {}
for i = 1, 4 do
	local f = frame(rgb(214, 242, 255), 4)
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(1, 0), f
	f.BackgroundTransparency = 0
	local g = Instance.new("UIGradient")
	g.Rotation, g.Transparency, g.Parent = 90, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.75, 0.8), NumberSequenceKeypoint.new(1, 0.5) }), f
	f.Visible = false
	tears[i] = { f = f, t = 9, wait = i * 0.3 }
end

local strength, soaked = 0, 0 -- how strong right now, how long you have been in it (0 to 1)
local on, baseFov, baseOffset, hum = false, 70, Vector3.zero, nil
local blinkAt, blinkT = 0, 9
local function clear()
	on = false
	blur.Enabled, depth.Enabled, grade.Enabled, gui.Enabled = false, false, false, false
	workspace.CurrentCamera.FieldOfView = baseFov
	if hum and hum.Parent then hum.CameraOffset = baseOffset end
	hum = nil
end
RunService:BindToRenderStep("OnionEyes", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local now = os.clock()
	local inside = now < stinkUntil
	strength += ((inside and 1 or 0) - strength) * math.min(1, dt * (inside and 7 or 3))
	soaked = clamp(soaked + (inside and dt / 3 or -dt / 1.2), 0, 1)
	if not inside and strength < 0.012 then
		strength, soaked = 0, 0
		if on then clear() end
		return
	end
	local cam = workspace.CurrentCamera
	local s, d = strength, soaked
	if not on then
		on, baseFov = true, cam.FieldOfView
		blinkAt = now + 0.35
		blur.Enabled, depth.Enabled, grade.Enabled, gui.Enabled = true, true, true, true
	end
	-- soft, pale and green
	local pulse = 0.5 + 0.5 * sin(now * 2.6)
	blur.Size = s * (BLUR + BLUR_MORE * d - 4 * pulse)
	depth.FarIntensity, depth.InFocusRadius = 0.9 * s, 16 - 9 * d
	grade.TintColor = Color3.new(1, 1, 1):Lerp(rgb(222, 244, 164), s)
	grade.Saturation, grade.Contrast = -0.22 * s, -0.12 * s
	haze.BackgroundTransparency = 1 - s * HAZE * (0.85 + 0.15 * pulse)
	local wide = cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y)
	for _, f in ipairs(fog) do
		local a = f.a + now * 0.09
		local w = f.size * (1 + 0.1 * sin(now * 0.9 + f.ph)) * (1 + 0.15 * d)
		local r = 0.78 - 0.14 * s - 0.09 * d + 0.03 * sin(now * 1.3 + f.ph) -- creeps in from outside
		f.l.Position, f.l.Size = UDim2.fromScale(0.5 + cos(a) * r, 0.5 + sin(a) * r), UDim2.fromScale(w / wide * 1.35, w)
		f.l.Rotation, f.l.ImageTransparency = now * f.turn, 1 - 0.85 * s
	end
	-- the eyes water
	for _, q in ipairs(tears) do
		q.t += dt
		if q.t > q.wait and inside and d > 0.12 then
			q.t, q.wait, q.x, q.w, q.speed, q.long = 0, 0.9 + rand() * 1.1, 0.06 + rand() * 0.88, 0.012 + rand() * 0.012, 0.7 + rand() * 0.5, 0.2 + rand() * 0.2
		end
		local k = q.x and q.t * q.speed or 9
		q.f.Visible = k < 1.5
		if k < 1.5 then
			local slip = k * k * 0.75 + 0.06 * sin(k * 9) -- sticks, then runs
			q.f.Size, q.f.Position = UDim2.fromScale(q.w / wide * 1.6, q.long * (0.4 + k * 0.6)), UDim2.fromScale(q.x + 0.006 * sin(k * 7), slip - q.long * 0.3)
			q.f.BackgroundTransparency = 1 - s * clamp((1.5 - k) * 2, 0, 1)
		end
	end
	-- and squeeze shut again and again
	blinkT += dt
	if now > blinkAt and inside then
		blinkT, blinkAt = 0, now + 1.5 + rand() * 1.1 - 0.5 * d
	end
	local blink = blinkT < 0.3 and sin(blinkT / 0.3 * pi) or 0
	local high, across = cam.ViewportSize.Y + 80, math.max(cam.ViewportSize.X, cam.ViewportSize.Y) * 1.7
	local shut = high * (s * (0.03 * d + 0.4 * blink) - 0.04)
	for i, f in ipairs(lids) do
		f.Size = UDim2.fromOffset(across, across)
		f.Position = UDim2.new(0.5, 0, i == 1 and 0 or 1, i == 1 and shut - across / 2 or across / 2 - shut)
	end
	-- the head sways, gently and without jitter
	local calm = UI.getSettings().screenShake == false
	local char = lp.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	if h ~= hum then
		hum, baseOffset = h, h and h.CameraOffset or Vector3.zero
	end
	local m = calm and 0 or s
	if hum and not char:GetAttribute("FlytrapForm") then hum.CameraOffset = baseOffset + Vector3.new(math.noise(now * 1.7, 3), math.noise(now * 2.1, 11) * 0.7, math.noise(now * 1.5, 23)) * SWAY * 2 * m end
	if cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.FieldOfView = baseFov + sin(now * 2.9) * FOV_WOBBLE * m
		cam.CFrame *= CFrame.Angles(0, 0, (sin(now * 1.9) + 0.4 * sin(now * 3.1)) * ROLL * m)
	end
end)
