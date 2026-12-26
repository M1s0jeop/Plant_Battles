-- WeatherClient: Smooth gently-dimmed atmospheric lighting, camera-following weather VFX,
-- top-right Classic Cartoon x Botanical Weather HUD pill, and slide-down weather event toasts.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera
local UI = require(RS:WaitForChild("PlantUIKit"))
local P = UI.Palette

local WeatherRemotes = RS:WaitForChild("WeatherRemotes")
local WeatherSync = WeatherRemotes:WaitForChild("WeatherSync")
local CycleWeather = WeatherRemotes:WaitForChild("CycleWeather")

-- Capture exact baseline lighting & post-FX so Clear Skies restores studio defaults cleanly
local atmo = Lighting:FindFirstChild("FantasyAtmosphere")
local cc = Lighting:FindFirstChild("FantasyCC")
local sunRays = Lighting:FindFirstChild("FantasySunRays")
local bloom = Lighting:FindFirstChild("FantasyBloom")

local BASE = {
	Brightness = Lighting.Brightness,
	ClockTime = Lighting.ClockTime,
	Ambient = Lighting.Ambient,
	OutdoorAmbient = Lighting.OutdoorAmbient,
	ColorShift_Top = Lighting.ColorShift_Top,
	ExposureCompensation = Lighting.ExposureCompensation,
	AtmoDensity = atmo and atmo.Density or 0.27,
	AtmoOffset = atmo and atmo.Offset or 0.22,
	AtmoColor = atmo and atmo.Color or Color3.fromRGB(182, 204, 235),
	AtmoDecay = atmo and atmo.Decay or Color3.fromRGB(126, 144, 180),
	AtmoHaze = atmo and atmo.Haze or 2.15,
	AtmoGlare = atmo and atmo.Glare or 0.15,
	CCBrightness = cc and cc.Brightness or 0.02,
	CCContrast = cc and cc.Contrast or 0.08,
	CCSaturation = cc and cc.Saturation or 0.12,
	CCTint = cc and cc.TintColor or Color3.fromRGB(255, 255, 255),
	SunRaysIntensity = sunRays and sunRays.Intensity or 0.06,
	BloomIntensity = bloom and bloom.Intensity or 0.32,
}

-- Gently dimmed, atmospheric, readable presets (minimum Brightness >= 1.68)
local PRESETS = {
	Clear = {
		lip = P.GoldLip,
		top = UI.lighten(P.GoldFace, 0.16),
		bot = P.GoldFace,
		light = BASE,
	},
	SunshowerRain = {
		lip = Color3.fromRGB(36, 98, 152),
		top = Color3.fromRGB(98, 198, 255),
		bot = Color3.fromRGB(52, 142, 212),
		light = {
			Brightness = 2.4,
			ClockTime = 14.4,
			Ambient = Color3.fromRGB(104, 116, 134),
			OutdoorAmbient = Color3.fromRGB(146, 162, 180),
			ColorShift_Top = Color3.fromRGB(204, 224, 248),
			ExposureCompensation = 0.22,
			AtmoDensity = 0.36,
			AtmoOffset = 0.20,
			AtmoColor = Color3.fromRGB(158, 184, 212),
			AtmoDecay = Color3.fromRGB(116, 136, 164),
			AtmoHaze = 2.6,
			AtmoGlare = 0.08,
			CCBrightness = -0.03,
			CCContrast = 0.08,
			CCSaturation = 0.04,
			CCTint = Color3.fromRGB(228, 240, 255),
			SunRaysIntensity = 0.02,
			BloomIntensity = 0.34,
		},
	},
	GoldenSunbeam = {
		lip = Color3.fromRGB(168, 108, 22),
		top = Color3.fromRGB(255, 222, 108),
		bot = Color3.fromRGB(244, 168, 42),
		light = {
			Brightness = 2.15,
			ClockTime = 16.4,
			Ambient = Color3.fromRGB(108, 92, 72),
			OutdoorAmbient = Color3.fromRGB(152, 134, 108),
			ColorShift_Top = Color3.fromRGB(255, 228, 178),
			ExposureCompensation = 0.08,
			AtmoDensity = 0.33,
			AtmoOffset = 0.24,
			AtmoColor = Color3.fromRGB(242, 206, 154),
			AtmoDecay = Color3.fromRGB(196, 152, 102),
			AtmoHaze = 2.4,
			AtmoGlare = 0.28,
			CCBrightness = 0.00,
			CCContrast = 0.10,
			CCSaturation = 0.18,
			CCTint = Color3.fromRGB(255, 240, 216),
			SunRaysIntensity = 0.14,
			BloomIntensity = 0.42,
		},
	},
	Frostfall = {
		lip = Color3.fromRGB(48, 118, 166),
		top = Color3.fromRGB(152, 232, 255),
		bot = Color3.fromRGB(88, 182, 232),
		light = {
			Brightness = 2.4,
			ClockTime = 14.6,
			Ambient = Color3.fromRGB(110, 124, 142),
			OutdoorAmbient = Color3.fromRGB(152, 170, 188),
			ColorShift_Top = Color3.fromRGB(214, 238, 255),
			ExposureCompensation = 0.24,
			AtmoDensity = 0.38,
			AtmoOffset = 0.22,
			AtmoColor = Color3.fromRGB(176, 214, 244),
			AtmoDecay = Color3.fromRGB(126, 158, 196),
			AtmoHaze = 2.75,
			AtmoGlare = 0.12,
			CCBrightness = -0.04,
			CCContrast = 0.08,
			CCSaturation = 0.02,
			CCTint = Color3.fromRGB(224, 242, 255),
			SunRaysIntensity = 0.04,
			BloomIntensity = 0.38,
		},
	},
	TwilightBloom = {
		lip = Color3.fromRGB(96, 44, 142),
		top = Color3.fromRGB(214, 138, 255),
		bot = Color3.fromRGB(146, 78, 212),
		light = {
			Brightness = 2.2,
			ClockTime = 16.4,
			Ambient = Color3.fromRGB(116, 98, 142),
			OutdoorAmbient = Color3.fromRGB(158, 138, 184),
			ColorShift_Top = Color3.fromRGB(228, 188, 255),
			ExposureCompensation = 0.34,
			AtmoDensity = 0.37,
			AtmoOffset = 0.20,
			AtmoColor = Color3.fromRGB(168, 134, 204),
			AtmoDecay = Color3.fromRGB(122, 96, 158),
			AtmoHaze = 2.6,
			AtmoGlare = 0.18,
			CCBrightness = -0.04,
			CCContrast = 0.10,
			CCSaturation = 0.16,
			CCTint = Color3.fromRGB(236, 218, 255),
			SunRaysIntensity = 0.05,
			BloomIntensity = 0.45,
		},
	},
}

-- Camera-following Weather VFX Rig
local oldRig = workspace:FindFirstChild("_WeatherVFX")
if oldRig then oldRig:Destroy() end
local oldGround = workspace:FindFirstChild("_WeatherGroundVFX")
if oldGround then oldGround:Destroy() end
local oldRainPool = workspace:FindFirstChild("_WeatherRainPool")
if oldRainPool then oldRainPool:Destroy() end

local vfxPart = Instance.new("Part")
vfxPart.Name = "_WeatherVFX"
vfxPart.Size = Vector3.new(56, 2, 56)
vfxPart.Transparency = 1
vfxPart.Anchored = true
vfxPart.CanCollide = false
vfxPart.CanQuery = false
vfxPart.CanTouch = false
vfxPart.CastShadow = false
vfxPart.Parent = workspace

-- Pooled 3D stylized rain streaks + ground ripples (single BulkMoveTo per frame)
local RAIN_COUNT = 110
local RIPPLE_COUNT = 20
local WIND_X = 6
local WIND_Z = 3
local RAIN_HALF_SPAN = 30
local RAIN_MIN_H = 0.5
local RAIN_MAX_H = 34
local RAIN_TILT = CFrame.lookAt(Vector3.zero, Vector3.new(WIND_X, -64, WIND_Z)) * CFrame.Angles(math.rad(-90), 0, 0)
local RIPPLE_FLAT_ROT = CFrame.Angles(0, 0, math.rad(90))
local PARK_CF = CFrame.new(0, -500, 0)

local rainPoolFolder = Instance.new("Folder")
rainPoolFolder.Name = "_WeatherRainPool"
rainPoolFolder.Parent = workspace

local rainRng = Random.new()
local rainParts = table.create(RAIN_COUNT)
local rainCFrames = table.create(RAIN_COUNT)
local rainData = table.create(RAIN_COUNT)

for i = 1, RAIN_COUNT do
	local length = rainRng:NextNumber(2.2, 3.6)
	local baseTrans = rainRng:NextNumber(0.46, 0.68)
	local drop = Instance.new("Part")
	drop.Name = "RainDrop"
	drop.Size = Vector3.new(0.055, length, 0.055)
	drop.Material = (i % 3 == 0) and Enum.Material.Neon or Enum.Material.SmoothPlastic
	drop.Color = (i % 2 == 0) and Color3.fromRGB(186, 224, 255) or Color3.fromRGB(224, 242, 255)
	drop.Transparency = 1
	drop.Anchored = true
	drop.CanCollide = false
	drop.CanQuery = false
	drop.CanTouch = false
	drop.CastShadow = false
	drop.CFrame = PARK_CF
	drop.Parent = rainPoolFolder

	rainParts[i] = drop
	rainCFrames[i] = PARK_CF
	rainData[i] = {
		x = 0,
		y = -500,
		z = 0,
		speed = rainRng:NextNumber(56, 74),
		baseTrans = baseTrans,
	}
end

local ripples = table.create(RIPPLE_COUNT)
local rippleCursor = 1
local rippleRayParams = RaycastParams.new()
rippleRayParams.FilterType = Enum.RaycastFilterType.Exclude
rippleRayParams.IgnoreWater = false

for i = 1, RIPPLE_COUNT do
	local ring = Instance.new("Part")
	ring.Name = "RainRipple"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.05, 0.3, 0.3)
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(204, 236, 255)
	ring.Transparency = 1
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.CFrame = PARK_CF
	ring.Parent = rainPoolFolder

	ripples[i] = {
		part = ring,
		active = false,
		age = 0,
		life = 0.42,
		pos = Vector3.new(0, -500, 0),
	}
end

local Perf = require(game:GetService("ReplicatedStorage"):WaitForChild("Perf")) -- lighter on a slow device
local rainN = RAIN_COUNT -- how many drops fall just now
local rainActive = false
local lastRippleSpawn = 0

local function getRainFocus()
	local cf = camera and camera.CFrame or CFrame.new(0, 12, 0)
	local fwdFlat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
	if fwdFlat.Magnitude < 0.05 then
		fwdFlat = Vector3.new(0, 0, -1)
	else
		fwdFlat = fwdFlat.Unit
	end
	local cx = cf.Position.X + fwdFlat.X * 14
	local cz = cf.Position.Z + fwdFlat.Z * 14
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local groundY = hrp and (hrp.Position.Y - 2.95) or (cf.Position.Y - 7)
	return cx, cz, groundY, char
end

local function spawnRipple(rx, rz, approxGroundY, char)
	if char then
		rippleRayParams.FilterDescendantsInstances = { rainPoolFolder, char }
	else
		rippleRayParams.FilterDescendantsInstances = { rainPoolFolder }
	end
	local hit = workspace:Raycast(Vector3.new(rx, approxGroundY + 12, rz), Vector3.new(0, -24, 0), rippleRayParams)
	if not hit then return end
	local r = ripples[rippleCursor]
	rippleCursor = (rippleCursor % RIPPLE_COUNT) + 1
	r.active = true
	r.age = 0
	r.life = rainRng:NextNumber(0.32, 0.48)
	r.pos = hit.Position + Vector3.new(0, 0.04, 0)
	r.part.Size = Vector3.new(0.05, 0.25, 0.25)
	r.part.Transparency = 0.48
	r.part.CFrame = CFrame.new(r.pos) * RIPPLE_FLAT_ROT
end

local function setRainActive(active)
	if active == rainActive then return end
	rainActive = active
	if active then
		rainN = Perf.n(RAIN_COUNT)
		local cx, cz, groundY = getRainFocus()
		for i = 1, rainN do
			local d = rainData[i]
			d.x = cx + rainRng:NextNumber(-RAIN_HALF_SPAN, RAIN_HALF_SPAN)
			d.z = cz + rainRng:NextNumber(-RAIN_HALF_SPAN, RAIN_HALF_SPAN)
			d.y = groundY + rainRng:NextNumber(RAIN_MIN_H, RAIN_MAX_H)
			rainParts[i].Transparency = d.baseTrans
			rainCFrames[i] = CFrame.new(d.x, d.y, d.z) * RAIN_TILT
		end
		workspace:BulkMoveTo(rainParts, rainCFrames, Enum.BulkMoveMode.FireCFrameChanged)
	else
		for i = 1, RAIN_COUNT do
			rainParts[i].Transparency = 1
			rainCFrames[i] = PARK_CF
			rainData[i].y = -500
		end
		workspace:BulkMoveTo(rainParts, rainCFrames, Enum.BulkMoveMode.FireCFrameChanged)
		for i = 1, RIPPLE_COUNT do
			local r = ripples[i]
			r.active = false
			r.part.Transparency = 1
			r.part.CFrame = PARK_CF
		end
	end
end

local sunEmitter = Instance.new("ParticleEmitter", vfxPart)
sunEmitter.Name = "SunbeamEmitter"
sunEmitter.Rate = 26
sunEmitter.Speed = NumberRange.new(1, 3)
sunEmitter.Lifetime = NumberRange.new(2.6, 4.0)
sunEmitter.EmissionDirection = Enum.NormalId.Bottom
sunEmitter.SpreadAngle = Vector2.new(45, 45)
sunEmitter.Size = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.35, 0.32),
	NumberSequenceKeypoint.new(0.8, 0.24),
	NumberSequenceKeypoint.new(1, 0),
})
sunEmitter.LightEmission = 0.9
sunEmitter.Color = ColorSequence.new(Color3.fromRGB(255, 232, 118), Color3.fromRGB(255, 200, 68))
sunEmitter.Enabled = false

local snowEmitter = Instance.new("ParticleEmitter", vfxPart)
snowEmitter.Name = "SnowEmitter"
snowEmitter.Rate = 48
snowEmitter.Speed = NumberRange.new(5, 10)
snowEmitter.Lifetime = NumberRange.new(3.2, 4.6)
snowEmitter.EmissionDirection = Enum.NormalId.Bottom
snowEmitter.SpreadAngle = Vector2.new(28, 28)
snowEmitter.Size = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.24),
	NumberSequenceKeypoint.new(0.8, 0.22),
	NumberSequenceKeypoint.new(1, 0),
})
snowEmitter.LightEmission = 0.55
snowEmitter.Color = ColorSequence.new(Color3.fromRGB(238, 248, 255), Color3.fromRGB(184, 228, 255))
snowEmitter.Enabled = false

local twilightEmitter = Instance.new("ParticleEmitter", vfxPart)
twilightEmitter.Name = "TwilightEmitter"
twilightEmitter.Rate = 26
twilightEmitter.Speed = NumberRange.new(2, 5)
twilightEmitter.Lifetime = NumberRange.new(2.4, 3.8)
twilightEmitter.EmissionDirection = Enum.NormalId.Top
twilightEmitter.SpreadAngle = Vector2.new(35, 35)
twilightEmitter.Size = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.3, 0.30),
	NumberSequenceKeypoint.new(0.8, 0.20),
	NumberSequenceKeypoint.new(1, 0),
})
twilightEmitter.LightEmission = 0.95
twilightEmitter.Color = ColorSequence.new(Color3.fromRGB(218, 128, 255), Color3.fromRGB(255, 134, 198))
twilightEmitter.Enabled = false

-- Classic Cartoon x Botanical Weather HUD Pill (top-right)
local oldHud = pg:FindFirstChild("WeatherHUDGui")
if oldHud then oldHud:Destroy() end
local Keys = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- phone or not, and how big its screen is
local hudGui = Instance.new("ScreenGui")
hudGui.Name = "WeatherHUDGui"
hudGui.IgnoreGuiInset = true
hudGui.ResetOnSpawn = false
hudGui.DisplayOrder = Keys.touch() and 5 or 45 -- on a phone below the windows
hudGui.Parent = pg

local shell = Instance.new("Frame", hudGui)
shell.Name = "WeatherPill"
shell.AnchorPoint = Vector2.new(1, 0)
shell.Position = UDim2.new(1, -16, 0, 14)
shell.Size = UDim2.new(0, 224, 0, 44)
shell.BackgroundColor3 = P.GoldLip
shell.BorderSizePixel = 0
UI.addCorner(shell, 13)
UI.addStroke(shell, 2.8, P.Ink)

local face = Instance.new("Frame", shell)
face.Size = UDim2.new(1, 0, 1, -5)
face.BackgroundColor3 = P.White
face.BorderSizePixel = 0
UI.addCorner(face, 13)
local faceGrad = UI.addVerticalGradient(face, P.ForestBodyTop, P.ForestBodyBot)
UI.addGloss(face, 0.34, 0.72, 13)

local titleLbl = Instance.new("TextLabel", face)
titleLbl.Name = "Title"
titleLbl.Size = UDim2.new(1, -66, 0, 24)
titleLbl.Position = UDim2.new(0, 12, 0, 7)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "☀️ Clear Skies"
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.TextScaled = true
titleLbl.Font = UI.FontDisplay
titleLbl.TextColor3 = P.White
titleLbl.ZIndex = 4
UI.addTextStroke(titleLbl, 1.8, P.Ink)
Instance.new("UITextSizeConstraint", titleLbl).MaxTextSize = 15

local timerLbl = Instance.new("TextLabel", face)
timerLbl.Name = "Timer"
timerLbl.Size = UDim2.new(0, 48, 0, 20)
timerLbl.AnchorPoint = Vector2.new(1, 0)
timerLbl.Position = UDim2.new(1, -10, 0, 9)
timerLbl.BackgroundColor3 = P.ForestWell
timerLbl.BorderSizePixel = 0
timerLbl.Text = "0:45"
timerLbl.TextSize = 12
timerLbl.Font = UI.FontDisplay
timerLbl.TextColor3 = P.CreamText
timerLbl.ZIndex = 4
UI.addCorner(timerLbl, 6)
UI.addStroke(timerLbl, 1.6, P.Ink)

local gardenLbl = Instance.new("TextLabel", face)
gardenLbl.Name = "GardenBoost"
gardenLbl.Size = UDim2.new(1, -24, 0, 18)
gardenLbl.Position = UDim2.new(0, 12, 0, 35)
gardenLbl.BackgroundTransparency = 1
gardenLbl.Text = ""
gardenLbl.TextXAlignment = Enum.TextXAlignment.Left
gardenLbl.TextScaled = true
gardenLbl.Font = UI.FontDisplay
gardenLbl.TextColor3 = Color3.fromRGB(168, 255, 178)
gardenLbl.Visible = false
gardenLbl.ZIndex = 4
UI.addTextStroke(gardenLbl, 1.4, P.Ink)
Instance.new("UITextSizeConstraint", gardenLbl).MaxTextSize = 12

local biomeLbl = Instance.new("TextLabel", face)
biomeLbl.Name = "BiomeBoost"
biomeLbl.Size = UDim2.new(1, -24, 0, 18)
biomeLbl.Position = UDim2.new(0, 12, 0, 55)
biomeLbl.BackgroundTransparency = 1
biomeLbl.Text = ""
biomeLbl.TextXAlignment = Enum.TextXAlignment.Left
biomeLbl.TextScaled = true
biomeLbl.Font = UI.FontBody
biomeLbl.TextColor3 = Color3.fromRGB(255, 232, 138)
biomeLbl.Visible = false
biomeLbl.ZIndex = 4
UI.addTextStroke(biomeLbl, 1.3, P.Ink)
Instance.new("UITextSizeConstraint", biomeLbl).MaxTextSize = 11

-- Dev-only Weather Cycle button directly underneath pill
local devBtn = UI.makeButton({
	name = "DevCycleWeatherBtn",
	parent = hudGui,
	size = UDim2.new(0, 168, 0, 30),
	position = UDim2.new(1, -16, 0, 66),
	anchorPoint = Vector2.new(1, 0),
	text = "⚡ NEXT WEATHER",
	textSize = 12,
	maxTextSize = 12,
	faceColor = P.GoldFace,
	lipColor = P.GoldLip,
	cornerRadius = 9,
	lipHeight = 3,
	strokeThickness = 2.2,
	textStrokeThickness = 1.6,
	zIndex = 5,
})
devBtn.root.Visible = (player:GetAttribute("DevMode") == true)
devBtn.root.MouseButton1Click:Connect(function()
	CycleWeather:FireServer()
end)

local shellScale, toastSize = Instance.new("UIScale", shell), Instance.new("UIScale")
local function repositionDevBtn()
	local pillH = shell.Size.Y.Offset
	devBtn.root.Position = UDim2.new(1, -16, 0, 14 + pillH + 8)
	local k = Keys.touch() and Keys.screen() or nil -- smaller on a phone, and right in the corner
	shellScale.Scale, toastSize.Scale = k and 0.68 * k or 1, k and 0.74 * k or 1
	shell.Position = k and UDim2.new(1, -8 * k, 0, 8) or UDim2.new(1, -16, 0, 14)
	devBtn.root.Visible = player:GetAttribute("DevMode") == true and not k
end
Keys.Changed:Connect(function() repositionDevBtn() end)

player:GetAttributeChangedSignal("DevMode"):Connect(function()
	devBtn.root.Visible = (player:GetAttribute("DevMode") == true)
	repositionDevBtn()
end)
repositionDevBtn()

-- Weather Alert Toast (top-center, below ClaimHint slot)
local toastToken = 0
local toastShell = Instance.new("Frame", hudGui)
toastShell.Name = "WeatherToast"
toastSize.Parent = toastShell
toastShell.AnchorPoint = Vector2.new(0.5, 0)
toastShell.Position = UDim2.new(0.5, 0, 0, -90)
toastShell.Size = UDim2.new(0, 480, 0, 50)
toastShell.BackgroundColor3 = P.GoldLip
toastShell.BorderSizePixel = 0
toastShell.Visible = false
toastShell.ZIndex = 20
UI.addCorner(toastShell, 14)
UI.addStroke(toastShell, 2.8, P.Ink)

local toastFace = Instance.new("Frame", toastShell)
toastFace.Size = UDim2.new(1, 0, 1, -5)
toastFace.BackgroundColor3 = P.White
toastFace.BorderSizePixel = 0
toastFace.ZIndex = 21
UI.addCorner(toastFace, 14)
local toastGrad = UI.addVerticalGradient(toastFace, P.GoldFace, P.GoldLip)
UI.addGloss(toastFace, 0.36, 0.72, 14)

local toastLbl = Instance.new("TextLabel", toastFace)
toastLbl.Size = UDim2.new(1, -28, 1, 0)
toastLbl.Position = UDim2.new(0, 14, 0, 0)
toastLbl.BackgroundTransparency = 1
toastLbl.Text = ""
toastLbl.TextScaled = true
toastLbl.Font = UI.FontDisplay
toastLbl.TextColor3 = P.White
toastLbl.ZIndex = 22
UI.addTextStroke(toastLbl, 2, P.Ink)
Instance.new("UITextSizeConstraint", toastLbl).MaxTextSize = 15

local function showWeatherToast(data, preset)
	if not data or data.id == "Clear" then return end
	if Keys.touch() and _G.PhoneSay then _G.PhoneSay((data.icon or "") .. " " .. data.name, preset.lip, 1.8) return end -- the pill in the corner says the rest
	toastToken += 1
	local myToken = toastToken
	toastShell.BackgroundColor3 = preset.lip
	toastGrad.Color = UI.toneSeq(preset.top, preset.bot)
	toastLbl.Text = string.format("%s %s! %s", data.icon or "✨", string.upper(data.name), data.biomeDesc or data.gardenDesc or "")
	toastShell.Visible = true
	toastShell.Position = UDim2.new(0.5, 0, 0, -90)
	local targetY = Keys.touch() and 64 or 74
	TweenService:Create(toastShell, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, targetY),
	}):Play()
	task.delay(3.6, function()
		if toastToken ~= myToken then return end
		local tw = TweenService:Create(toastShell, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, 0, 0, -90),
		})
		tw:Play()
		tw.Completed:Connect(function()
			if toastToken == myToken then toastShell.Visible = false end
		end)
	end)
end

-- Smooth Lighting Tween
local currentWeather = { id = "Clear", name = "Clear Skies", icon = "☀️", endsAt = workspace:GetServerTimeNow() + 45 }
local lastWeatherId = "Clear"

local function applyVisualPreset(id)
	local preset = PRESETS[id] or PRESETS.Clear
	local l = preset.light
	local ti = TweenInfo.new(3.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	TweenService:Create(Lighting, ti, {
		Brightness = l.Brightness,
		ClockTime = l.ClockTime,
		Ambient = l.Ambient,
		OutdoorAmbient = l.OutdoorAmbient,
		ColorShift_Top = l.ColorShift_Top,
		ExposureCompensation = l.ExposureCompensation,
	}):Play()
	if atmo then
		TweenService:Create(atmo, ti, {
			Density = l.AtmoDensity,
			Offset = l.AtmoOffset,
			Color = l.AtmoColor,
			Decay = l.AtmoDecay,
			Haze = l.AtmoHaze,
			Glare = l.AtmoGlare,
		}):Play()
	end
	if cc then
		TweenService:Create(cc, ti, {
			Brightness = l.CCBrightness,
			Contrast = l.CCContrast,
			Saturation = l.CCSaturation,
			TintColor = l.CCTint,
		}):Play()
	end
	if sunRays then
		TweenService:Create(sunRays, ti, { Intensity = l.SunRaysIntensity }):Play()
	end
	if bloom then
		TweenService:Create(bloom, ti, { Intensity = l.BloomIntensity }):Play()
	end

	setRainActive(id == "SunshowerRain")
	sunEmitter.Enabled = (id == "GoldenSunbeam")
	snowEmitter.Enabled = (id == "Frostfall")
	twilightEmitter.Enabled = (id == "TwilightBloom")
end

local function updateHUD(data)
	local preset = PRESETS[data.id] or PRESETS.Clear
	local isSpecial = data.id ~= "Clear"
	shell.BackgroundColor3 = preset.lip
	if isSpecial then
		faceGrad.Color = UI.toneSeq(UI.darken(preset.bot, 0.35), Color3.fromRGB(22, 30, 28))
		shell.Size = UDim2.new(0, 266, 0, Keys.touch() and 44 or 84) -- a phone has no room for the two lines, the big message says it anyway
		gardenLbl.Text = "🌱 " .. (data.gardenDesc or "")
		biomeLbl.Text = "⚔️ " .. (data.biomeDesc or "")
		gardenLbl.Visible = not Keys.touch()
		biomeLbl.Visible = not Keys.touch()
	else
		faceGrad.Color = UI.toneSeq(P.ForestBodyTop, P.ForestBodyBot)
		shell.Size = UDim2.new(0, 224, 0, 44)
		gardenLbl.Visible = false
		biomeLbl.Visible = false
	end
	titleLbl.Text = (data.icon or "☀️") .. " " .. (data.name or "Clear Skies")
	repositionDevBtn()
end

WeatherSync.OnClientEvent:Connect(function(data)
	if not data or not data.id then return end
	local changed = (data.id ~= lastWeatherId)
	currentWeather = data
	lastWeatherId = data.id
	updateHUD(data)
	applyVisualPreset(data.id)
	if changed and data.id ~= "Clear" then
		showWeatherToast(data, PRESETS[data.id] or PRESETS.Clear)
	end
end)

-- Camera-following emitter rig, pooled 3D rain updater, + live countdown timer
local lastTimerTick = 0
RunService.RenderStepped:Connect(function(dt)
	local clampedDt = math.min(dt, 0.05)
	local id = currentWeather and currentWeather.id or "Clear"
	local now = os.clock()

	if id ~= "Clear" and id ~= "SunshowerRain" and camera and not game.Players.LocalPlayer:GetAttribute("InScene") and not game.Players.LocalPlayer:GetAttribute("InHall") then
		local cf = camera.CFrame
		local fwdFlat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		if fwdFlat.Magnitude < 0.05 then fwdFlat = Vector3.new(0, 0, -1) else fwdFlat = fwdFlat.Unit end
		local yOff = (id == "TwilightBloom") and -4 or 26
		vfxPart.CFrame = CFrame.new(cf.Position + fwdFlat * 14 + Vector3.new(0, yOff, 0))
	end

	if rainActive and camera then
		local cx, cz, groundY, char = getRainFocus()
		local span = RAIN_HALF_SPAN * 2
		for i = 1, rainN do
			local d = rainData[i]
			d.x += WIND_X * clampedDt
			d.y -= d.speed * clampedDt
			d.z += WIND_Z * clampedDt

			if d.y < groundY + RAIN_MIN_H or d.y > groundY + RAIN_MAX_H + 4 then
				if d.y < groundY + RAIN_MIN_H and now - lastRippleSpawn >= 0.045 then
					lastRippleSpawn = now
					spawnRipple(d.x, d.z, groundY, char)
				end
				d.x = cx + rainRng:NextNumber(-RAIN_HALF_SPAN, RAIN_HALF_SPAN)
				d.z = cz + rainRng:NextNumber(-RAIN_HALF_SPAN, RAIN_HALF_SPAN)
				d.y = groundY + rainRng:NextNumber(RAIN_MAX_H - 6, RAIN_MAX_H)
			else
				if d.x < cx - RAIN_HALF_SPAN then
					d.x += span
				elseif d.x > cx + RAIN_HALF_SPAN then
					d.x -= span
				end
				if d.z < cz - RAIN_HALF_SPAN then
					d.z += span
				elseif d.z > cz + RAIN_HALF_SPAN then
					d.z -= span
				end
			end

			rainCFrames[i] = CFrame.new(d.x, d.y, d.z) * RAIN_TILT
		end
		workspace:BulkMoveTo(rainParts, rainCFrames, Enum.BulkMoveMode.FireCFrameChanged)

		for i = 1, RIPPLE_COUNT do
			local r = ripples[i]
			if r.active then
				r.age += clampedDt
				local t = r.age / r.life
				if t >= 1 then
					r.active = false
					r.part.Transparency = 1
					r.part.CFrame = PARK_CF
				else
					local diam = 0.25 + (1.45 - 0.25) * t
					r.part.Size = Vector3.new(0.05, diam, diam)
					r.part.Transparency = 0.48 + (1 - 0.48) * t
				end
			end
		end
	end

	if now - lastTimerTick >= 0.25 then
		lastTimerTick = now
		local rem = math.max(0, math.ceil((currentWeather.endsAt or 0) - workspace:GetServerTimeNow()))
		timerLbl.Text = string.format("%d:%02d", math.floor(rem / 60), rem % 60)
	end
end)

local RATES = { [sunEmitter] = sunEmitter.Rate, [snowEmitter] = snowEmitter.Rate, [twilightEmitter] = twilightEmitter.Rate }
local function lighter()
	for e, rate in pairs(RATES) do e.Rate = rate * Perf.f end
	if rainActive then setRainActive(false) setRainActive(true) end
end
Perf.changed:Connect(lighter)
lighter()

print("WeatherClient loaded!")
