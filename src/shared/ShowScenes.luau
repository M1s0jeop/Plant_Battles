-- ShowScenes: the places behind the turntable of Showcase. One scene can serve every skin (or weapon) with that theme.
-- A new theme needs an entry here: light (what Lighting looks like there), build(K) and table(K). The camera always looks from +Z towards -Z,
-- so only what is behind and beside the middle can be seen. Everything within 13 studs of the middle stays free.
local RS = game:GetService("ReplicatedStorage")
local Tags = game:GetService("CollectionService")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local assets = RS:WaitForChild("HallAssets")
local V3, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, pi, rad = math.sin, math.cos, math.pi, math.rad
local WHITE = rgb(255, 255, 255)
local LIGHTS = { rgb(255, 74, 66), rgb(255, 196, 72), rgb(84, 220, 112), rgb(86, 166, 255) }

local M = { Scenes = {} }

------------------------------------------------------------ the kit a scene is built with (O: the middle of the floor)
local function kit(O, folder)
	local K = { O = O, folder = folder, rng = Random.new(11) }
	local function own(p) p.Parent = folder return p end
	function K.prop(name, x, z, yaw, scale, colors) -- something from the map. colors(part): another colour, or nil
		local m = assets:WaitForChild(name):Clone()
		if scale then m:ScaleTo(scale) end
		m:PivotTo(C(O + V3(x, 0, z)) * A(0, rad(yaw or 0), 0))
		for _, p in ipairs(m:GetDescendants()) do if colors and p:IsA("BasePart") then p.Color = colors(p) or p.Color end end
		return own(m)
	end
	function K.piece(name, color, cf, s) -- one of the shapes the abilities are made of
		local q = V.piece(name, color)
		V.put(q, C(O) * cf, s)
		own(q.p)
		return q
	end
	function K.part(size, cf, color, neon, shape, clear)
		local p = FX.part(size, C(O) * cf, color, neon, shape, clear)
		p.CastShadow = not neon
		return own(p)
	end
	function K.floor(color, r) return K.part(V3(2, r * 2, r * 2), C(0, -1, 0) * A(0, 0, pi / 2), color, false, Enum.PartType.Cylinder) end
	function K.disc(color, x, z, r, y) local p = K.part(V3(0.1, r * 2, r * 2), C(x, y or 0.01, z) * A(0, 0, pi / 2), color, false, Enum.PartType.Cylinder) p.CastShadow = false return p end
	function K.air(o, cf, size) local p = own(FX.part(size, C(O) * cf, WHITE, false, nil, 1)) return FX.emitter(p, o) end
	function K.glow(cf, color, range, power) -- a small lamp
		local p = own(FX.part(0.2, C(O) * cf, WHITE, false, nil, 1))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = color, range, power, false
		l.Parent = p
	end
	function K.fairy(at, n) -- a fairy light; SkinClient lets them take turns
		local p = K.part(0.62, C(at), LIGHTS[n % 4 + 1], true, Enum.PartType.Ball)
		p:SetAttribute("N", n)
		Tags:AddTag(p, "FairyLight")
		return p
	end
	function K.cane(x, z, high, side) -- a candy cane stuck in the snow; its hook points to the side (1 or -1)
		local v = V.vine({ n = 16, r = high * 0.055, look = V.Look.Christmas, cane = 1 })
		v:draw(function(u)
			local stem = math.min(1, u / 0.62)
			local p = O + V3(x, high * 0.74 * stem - 0.2, z)
			if u > 0.62 then local a = (u - 0.62) / 0.38 * 3.5 p += V3(side * (1 - cos(a)) * high * 0.17, sin(a) * high * 0.2, 0) end
			return p
		end, 1)
		for _, p in ipairs(v.parts) do own(p) end
	end
	function K.hills(list, color) for _, h in ipairs(list) do K.piece("vnMound", color, C(h[1], -1, h[2]) * A(0, h[5] or 0, 0), V3(h[3], h[4], h[3] * 0.8)) end end
	return K
end
M.kit = kit

------------------------------------------------------------ Garden: the ordinary look of every plant
M.Scenes.Garden = {
	fade = rgb(255, 250, 232),
	puff = { tex = "glow", color = { rgb(255, 244, 170), rgb(150, 224, 110) } },
	light = {
		Lighting = { Brightness = 2.7, ClockTime = 14.6, Ambient = rgb(104, 104, 112), OutdoorAmbient = rgb(136, 146, 150), ExposureCompensation = 0.1, ColorShift_Top = rgb(255, 244, 214), ColorShift_Bottom = rgb(120, 130, 120) },
		FantasyAtmosphere = { Density = 0.26, Offset = 0.1, Color = rgb(196, 222, 240), Decay = rgb(140, 170, 200), Glare = 0, Haze = 1.2 },
		FantasyCC = { Brightness = 0.01, Contrast = 0.08, Saturation = 0.14, TintColor = rgb(255, 252, 244) },
		FantasyBloom = { Intensity = 0.3 },
		FantasySunRays = { Intensity = 0.03 },
	},
	build = function(K)
		K.floor(rgb(120, 170, 80), 900)
		for _, d in ipairs({ { -17, -13, 11 }, { 20, -20, 14 }, { 3, -34, 17 }, { -34, -30, 15 }, { 14, 9, 9 }, { -12, 12, 8 } }) do K.disc(rgb(130, 182, 88), d[1], d[2], d[3]) end
		K.hills({ { -96, -190, 62, 60, 0 }, { 20, -240, 80, 78, 1 }, { 118, -186, 56, 54, 2 } }, rgb(116, 172, 104))
		K.hills({ { -46, -128, 34, 26, 1 }, { 52, -132, 40, 30, 0.5 }, { -104, -120, 36, 30, 2 }, { 112, -122, 36, 28, 2.6 } }, rgb(112, 170, 82))
		-- a path from the turntable through the arch to the house
		for i, s in ipairs({ { 0.4, 10.4, 1.7 }, { -1, 14.4, 1.5 }, { -0.8, -11, 1.7 }, { 0.6, -14.6, 1.6 }, { -0.5, -18.2, 1.8 }, { 0.7, -22, 1.6 }, { -0.4, -26, 1.8 }, { 0.6, -30.4, 1.7 }, { -0.4, -35, 1.8 }, { 0.5, -39.6, 1.8 }, { -0.3, -44.4, 1.8 }, { -1.6, -49.6, 1.9 }, { -4.6, -55, 2 }, { -8.6, -60, 2 } }) do K.disc(i % 2 == 0 and rgb(206, 196, 172) or rgb(218, 208, 184), s[1], s[2], s[3], 0.05) end
		K.prop("arch", 0, -46, 0, 1.05)
		for i, l in ipairs({ { -10.2, 3, 0.5 }, { -11.6, 7, 1.6 }, { -9, 10.6, 2.2 }, { 10.4, 4, -0.6 }, { 11.5, 8.4, -1.4 }, { 8, 12.4, -2 }, { -4, 13.7, 0.3 }, { 3, 13.8, 0.8 }, { -11.8, 1, 0.9 }, { 12, 1.4, -0.4 } }) do -- ivy on the arch
			K.piece("vnLeaf", i % 2 == 0 and rgb(96, 172, 70) or rgb(122, 196, 82), C(l[1], l[2], -43.2) * A(0.5, 0, l[3]), 3.4)
			if i % 3 == 0 then K.piece("vnFlower", rgb(255, 150, 190), C(l[1] + 1, l[2] + 1, -42.7) * A(pi / 2, 0, 0), 1.7) end
		end
		K.prop("cottage", -24, -80, -72, 1.1)
		K.prop("hive", 25, -40, -20, 0.9)
		K.prop("tree1", -25, -29, 30) K.prop("oak1", 28, -28, 100, 0.95) K.prop("tree3", 34, -52, 0, 1.2) K.prop("oak2", -42, -44, 60, 1.2)
		K.prop("tree2", 13, -72, 10, 1.3) K.prop("tree1", 52, -72, 200, 1.4) K.prop("tree3", -58, -78, 120, 1.4) K.prop("oak1", 24, -86, 20, 1.5) K.prop("tree2", 0, -104, 80, 1.5) K.prop("oak2", 78, -92, 0, 1.4) K.prop("tree1", -86, -96, 90, 1.5)
		for i, x in ipairs({ -24.5, -15, 15, 24.5 }) do K.prop("hedge", x * 1.02, -46.5, i % 2 * 180, 0.95) end
		K.prop("lamp", -9, -30, 0) K.prop("lamp", 9, -30, 180)
		K.prop("pot", -15, -8, 0, 0.9) K.prop("pot", 15.4, -9, 40, 0.8) K.prop("bush1", -15, -14, 60) K.prop("bush2", 17, -14.5, 0) K.prop("bush3", 26, -13, 140) K.prop("bush2", -26, -12, 220)
		K.prop("log", 27, -20, 70, 0.9) K.prop("stump", -23.5, -7, 0, 0.8) K.prop("rock2", 21, -5, 30, 0.8) K.prop("rock1", -19, -2, 90, 0.7)
		for _, p in ipairs({ { -15, -8, 0.9 }, { 15.4, -9, 0.8 } }) do -- flowers in the pots
			for i = 1, 6 do local a = i * 1.05 K.piece("vnLeaf", i % 2 == 0 and rgb(96, 172, 70) or rgb(122, 196, 82), C(p[1], 3.4 * p[3], p[2]) * A(0, a, 0) * A(0.7, 0, 0), 2.6 * p[3]) end
			for i = 1, 4 do local a = i * 1.6 K.piece("vnFlower", ({ rgb(255, 214, 90), rgb(255, 128, 168), rgb(250, 246, 255), rgb(255, 128, 168) })[i], C(p[1] + sin(a) * 1.1, (4.6 + i * 0.3) * p[3], p[2] + cos(a) * 1.1) * A(0.6, a, 0), 1.25 * p[3]) end
		end
		local paint = { rgb(255, 214, 90), rgb(255, 146, 178), rgb(250, 248, 255), rgb(178, 142, 240) }
		for i = 1, 46 do -- a meadow
			local x, z = K.rng:NextNumber(-34, 34), K.rng:NextNumber(-27, 6)
			if x * x + z * z > 150 and math.abs(x) > 3.4 then
				local s = K.rng:NextNumber(0.5, 0.9)
				K.piece("vnFlower", paint[i % 4 + 1], C(x, 0.75 * s, z) * A(K.rng:NextNumber(-0.3, 0.5), i, 0), s)
				K.piece("vnLeaf", rgb(104, 178, 74), C(x, 0, z) * A(0, i, 0) * A(0.35, 0, 0), s * 1.1)
			end
		end
		K.air({ tex = "glow", color = rgb(255, 246, 190), size = { { 0, 0 }, { 0.3, 0.26 }, { 0.8, 0.2 }, { 1, 0 } }, life = { 5, 9 }, rate = 7, speed = { 0.4, 1.4 }, spread = 180, accel = V3(0.25, 0.08, 0), glow = 1.6 }, C(0, 7, -9), V3(46, 13, 26))
	end,
	-- the turntable: cylinders and what lies on its rim. add(q, angle, how far out (1: the rim), height, size, turn)
	table = function(T)
		T.ring(1.12, 0.9, 1.1, rgb(172, 164, 150)) T.ring(1.17, 0.35, 1.7, rgb(148, 140, 128)) T.ring(1.03, 0.28, 0.2, rgb(128, 184, 88))
		local n = 22
		for i = 1, n do
			local a = i / n * 2 * pi
			if i % 3 == 0 then T.add("vnFlower", ({ rgb(255, 214, 90), rgb(255, 146, 178), rgb(250, 248, 255) })[i / 3 % 3 + 1], a, 0.965, 0.32, 0.62, A(0.3, 0, 0)) end
			T.add("vnLeaf", i % 2 == 0 and rgb(104, 178, 74) or rgb(130, 200, 88), a, 0.99, -0.02, 0.8 + (i % 4) * 0.12, A(0.5, 0, 0))
		end
	end,
}

------------------------------------------------------------ Christmas: a snowy evening
M.Scenes.Christmas = {
	fade = rgb(238, 246, 255),
	puff = { tex = "flake", color = WHITE },
	light = {
		Lighting = { Brightness = 1.25, ClockTime = 16.7, Ambient = rgb(104, 112, 156), OutdoorAmbient = rgb(108, 122, 178), ExposureCompensation = -0.08, ColorShift_Top = rgb(255, 206, 178), ColorShift_Bottom = rgb(120, 130, 180) },
		FantasyAtmosphere = { Density = 0.36, Offset = 0, Color = rgb(150, 160, 214), Decay = rgb(108, 104, 176), Glare = 0, Haze = 1.8 },
		FantasyCC = { Brightness = 0, Contrast = 0.1, Saturation = 0.12, TintColor = rgb(238, 240, 255) },
		FantasyBloom = { Intensity = 0.34 },
		FantasySunRays = { Intensity = 0 },
	},
	build = function(K)
		local SNOW, SNOW2 = rgb(212, 224, 246), rgb(196, 212, 240)
		K.floor(SNOW, 900)
		K.hills({ { -96, -190, 62, 62, 0 }, { 20, -240, 80, 84, 1 }, { 118, -186, 56, 58, 2 } }, rgb(176, 192, 232))
		K.hills({ { -46, -128, 34, 26, 1 }, { 52, -132, 40, 30, 0.5 }, { -104, -120, 36, 30, 2 }, { 112, -122, 36, 28, 2.6 } }, SNOW2)
		K.hills({ { -30, -16, 5, 2.2, 0 }, { 31, -20, 6, 2.6, 1 }, { -17, -33, 5, 2.4, 2 }, { 17, -36, 6, 2.6, 0 }, { -36, -46, 9, 4, 1 }, { 40, -58, 10, 4.5, 3 } }, rgb(232, 240, 255)) -- drifts
		for i, s in ipairs({ { -0.8, -11, 1.6 }, { 0.6, -14.6, 1.5 }, { -0.5, -18.2, 1.7 }, { 0.7, -22, 1.5 }, { -0.4, -26, 1.7 }, { 0.6, -30.4, 1.6 }, { 0, -35, 1.7 }, { -0.8, -39.6, 1.7 }, { 0.4, -44, 1.7 }, { -0.4, -48.6, 1.7 }, { 0.3, -53, 1.7 } }) do K.disc(i % 2 == 0 and rgb(176, 188, 220) or rgb(186, 198, 228), s[1], s[2], s[3], 0.05) end
		K.prop("cottage", 0, -70, -90, 1.15, function(p) return p.Size.X > 15 and p.Size.Y > 9 and rgb(196, 150, 122) or p.Material == Enum.Material.Neon and rgb(255, 196, 96) end) -- the house at the end of the path, with snow on the roof
		for _, s in ipairs({ -1, 1 }) do
			K.part(V3(12.4, 0.9, 25), C(0, 18.7, -70 + s * 5) * A(s * 0.67, 0, 0) * A(0, pi / 2, 0), rgb(240, 246, 255))
		end
		local function pine(name, x, z, yaw, scale, lit) -- a fir with a chain of lights winding round it
			K.prop(name, x, z, yaw, scale)
			if not lit then return end
			local h, r = (name == "pine3" and 14 or 18.6) * scale, (name == "pine3" and 5.6 or 8) * scale
			for i = 1, lit do
				local u = i / (lit + 1)
				local a = u * 5.2 * 2 * pi
				local out = r * (1 - u) * 0.98 + 0.35
				K.fairy(V3(x + sin(a) * out, h * (0.2 + 0.76 * u), z + cos(a) * out), i)
			end
			K.piece("xmStar", nil, C(x, h * 1 - 0.2, z), 2.4 * scale)
			K.glow(C(x, h * 0.4, z + r + 2), rgb(255, 190, 120), 20, 0.7)
		end
		pine("pine1", -19, -27, 20, 1, 34) pine("pine2", 20, -30, 80, 1.05, 34) pine("pine3", 30, -14, 0, 0.9, 22) pine("pine3", -30.5, -17, 140, 0.95, 22)
		pine("pine2", -38, -48, 0, 1.25) pine("pine1", 40, -52, 200, 1.3) pine("pine1", -18, -78, 90, 1.4) pine("pine2", 24, -84, 30, 1.5) pine("pine3", -58, -70, 0, 1.7) pine("pine1", 64, -80, 70, 1.6) pine("pine2", -84, -92, 10, 1.7) pine("pine3", 48, -96, 40, 1.8) pine("pine1", 92, -100, 0, 1.6) pine("pine3", -44, -104, 0, 1.9)
		for i, l in ipairs({ { -9.5, -17, 0 }, { 9.5, -17, 180 }, { -9.5, -44, 0 }, { 9.5, -44, 180 } }) do
			K.prop("lamp", l[1], l[2], l[3])
			K.piece("xmMound", nil, C(l[1] - (l[3] == 0 and 0.2 or -0.2), 9.2, l[2]), V3(1.7, 1.1, 0.8))
			K.glow(C(l[1] + (l[3] == 0 and 1.2 or -1.2), 6.9, l[2] + 0.4), rgb(255, 184, 104), 18, 0.9)
		end
		for i = 0, 4 do for _, s in ipairs({ -1, 1 }) do K.cane(s * 4.8, -17 - i * 7, 4.8, s) end end -- candy canes along the path
		-- the snowman, and presents
		local sm = C(-16.5, 0, -9) * A(0, 0.55, 0)
		K.piece("xmBall", nil, sm * C(0, 1.9, 0) * A(pi / 2, 0, 0), 4.6) K.piece("xmBall", nil, sm * C(0, 1.9, 0) * A(-pi / 2, 0, 0), 4.6)
		K.piece("xmBall", nil, sm * C(0, 5, 0) * A(-pi / 2, 0, 0), 3.4) K.piece("xmFace", nil, sm * C(0, 5, 0) * A(pi / 2, 0, 0), 3.4) K.piece("xmHat", nil, sm * C(0, 6.3, 0) * A(-0.1, pi, 0.05), 2.3)
		for i, g in ipairs({ { 15.4, -9.4, 3 }, { 18.6, -8, 2.3 }, { 16.6, -6, 1.9 }, { 21.4, -11, 2.7 }, { -23, -20, 2.6 }, { -20.6, -18.6, 2 }, { 24, -25, 2.8 }, { 21.4, -20.6, 2.1 } }) do K.piece("xmGift" .. (i % 3 + 1), nil, C(g[1], g[3] * 0.45, g[2]) * A(0, i * 0.8, 0), g[3]) end
		K.prop("log", -27, -9, 60, 0.9) K.piece("xmMound", nil, C(-27, 2.2, -9) * A(0, rad(60), 0), V3(1, 0.8, 3))
		-- it snows
		local fall = { tex = "flake", color = WHITE, size = { { 0, 0.34 }, { 1, 0.28 } }, fade = { { 0, 1 }, { 0.1, 0.05 }, { 0.9, 0.15 }, { 1, 1 } }, life = { 7, 9 }, rate = 26, speed = { 2.4, 3.6 }, spread = 14, face = Enum.NormalId.Bottom, spin = { -50, 50 }, add = 0.3, glow = 1.7 }
		K.air(fall, C(0, 24, -20), V3(76, 0.2, 50))
		K.air({ tex = "glow", color = WHITE, size = 0.17, fade = { { 0, 1 }, { 0.1, 0.1 }, { 0.9, 0.2 }, { 1, 1 } }, life = { 6, 8 }, rate = 34, speed = { 3, 4.4 }, spread = 12, face = Enum.NormalId.Bottom, add = 0.4, glow = 1.6 }, C(0, 24, -8), V3(56, 0.2, 40))
	end,
	table = function(T)
		T.ring(1.12, 0.9, 1.1, rgb(196, 44, 58)) T.ring(1.17, 0.35, 1.7, rgb(236, 242, 255)) T.ring(1.05, 0.36, 0.2, rgb(240, 246, 255))
		local n = 18
		for i = 1, n do
			local a = i / n * 2 * pi
			T.add("xmMound", nil, a, 1.05, -0.2, V3(0.95, 0.8 + (i % 3) * 0.25, 0.7), C())
			T.fairy(a + pi / n, 1.135, -0.72, i)
		end
	end,
}
------------------------------------------------------------ Armory: the weapon workshop, a wooden hall with a forge in the evening
M.Scenes.Armory = {
	fade = rgb(74, 48, 36),
	puff = { tex = "glow", color = { rgb(255, 196, 96), rgb(255, 128, 56) } },
	light = {
		Lighting = { Brightness = 1.7, ClockTime = 14.6, Ambient = rgb(118, 110, 112), OutdoorAmbient = rgb(126, 118, 120), ExposureCompensation = 0.08, ColorShift_Top = rgb(255, 236, 214), ColorShift_Bottom = rgb(120, 112, 112) },
		FantasyAtmosphere = { Density = 0.12, Offset = 0, Color = rgb(220, 170, 130), Decay = rgb(120, 80, 70), Glare = 0, Haze = 0.4 },
		FantasyCC = { Brightness = 0, Contrast = 0.06, Saturation = 0.02, TintColor = rgb(255, 248, 238) },
		FantasyBloom = { Intensity = 0.2 },
		FantasySunRays = { Intensity = 0 },
	},
	build = function(K)
		local Weapons = require(RS:WaitForChild("WeaponMoves"))
		local BEAM, BOARD, IRON, STONE, STONE2, GOLD = rgb(82, 62, 50), rgb(94, 72, 58), rgb(66, 66, 78), rgb(122, 116, 122), rgb(100, 95, 104), rgb(236, 180, 72)
		K.floor(rgb(98, 68, 50), 900)
		for i = -10, 10 do -- floor boards, and the planks of the back wall
			K.part(V3(5.9, 0.1, 74), C(i * 6, 0.02, -8), ({ rgb(148, 118, 90), rgb(138, 109, 83), rgb(156, 126, 97) })[i % 3 + 1]).CastShadow = false
			K.part(V3(5.9, 46, 2), C(i * 6, 23, -32), ({ rgb(140, 110, 86), rgb(128, 100, 78), rgb(134, 105, 82) })[i % 3 + 1])
		end
		for _, s in ipairs({ -1, 1 }) do
			for i = 0, 6 do K.part(V3(2, 46, 5.9), C(s * 48, 23, -28 + i * 6), i % 2 == 0 and rgb(124, 97, 76) or rgb(134, 106, 83)) end
			for i, x in ipairs({ 7.6, 23.4, 39 }) do K.part(V3(1.9, 46, 1.9), C(s * x, 23, -30.4), BEAM) end
		end
		for i = 0, 15 do K.part(V3(5.7, 2.4 + (i % 3) * 0.3, 1.4), C(-45 + i * 6, 1.2, -30.6), i % 2 == 0 and STONE or STONE2) end -- stones at the foot of the wall
		K.part(V3(100, 2, 2.4), C(0, 21, -30), BEAM)
		for i = 1, 26 do -- ivy along the beam
			local x = -39 + i * 3
			K.piece("vnLeaf", i % 2 == 0 and rgb(96, 172, 70) or rgb(122, 196, 82), C(x, 20.6 - (i % 3) * 0.7, -28.5) * A(0.5, 0, 2.6 + (i % 5) * 0.3), 2.6)
		end
		-- a round window with the evening sun in it
		local function round(d, thick, z, color, neon) K.part(V3(thick, d, d), C(0, 12, z) * A(0, pi / 2, 0), color, neon, Enum.PartType.Cylinder) end
		round(12.6, 0.8, -30.8, BEAM) round(10.8, 0.8, -30.6, rgb(232, 178, 132), true)
		K.part(V3(0.7, 11, 0.5), C(0, 12, -30), BEAM) K.part(V3(11, 0.7, 0.5), C(0, 12, -30), BEAM)
		K.glow(C(0, 12, -25), rgb(255, 186, 110), 30, 1.1)
		-- the weapons themselves, on two boards and in a barrel
		local function weapon(id, a, size, b)
			local list, was = {}, V.track
			V.track = list
			local ok, W = pcall(Weapons.make, id)
			V.track = was
			if ok then W.draw(C(K.O) * a, C(K.O) * (b or a), size, { cells = 5 }) end
			for _, p in ipairs(list) do p.Parent = K.folder end
		end
		local function hang(id, x, y, size, tilt) weapon(id, C(x, y, -28.9) * A(0, 0, tilt or 0) * A(0, pi / 2, 0), size) end
		for _, s in ipairs({ -1, 1 }) do
			K.part(V3(13.6, 13.4, 0.6), C(s * 15.5, 10.6, -30.4), BOARD)
			for _, y in ipairs({ 4, 17.2 }) do K.part(V3(14.4, 0.8, 1), C(s * 15.5, y, -30.2), BEAM) end
			for _, x in ipairs({ -4.3, 0, 4.3 }) do K.part(V3(1.5, 0.5, 1.6), C(s * 15.5 + x, 8.3, -29.6), IRON) end
			K.part(V3(5, 11, 0.3), C(s * 31, 12.6, -30.4), s < 0 and rgb(64, 140, 78) or rgb(186, 62, 66)) -- banners
			K.part(V3(5.8, 0.6, 0.8), C(s * 31, 18.2, -30.2), GOLD)
			K.piece("vnFlower", rgb(255, 222, 130), C(s * 31, 12.6, -29.8) * A(pi / 2, 0, 0), 3.4)
		end
		hang("sword", -19.8, 7.6, 1.75) hang("katana", -15.5, 7, 1.5, 0.04) hang("stinger", -11.2, 7.4, 1.65)
		hang("maul", 11.2, 6.6, 1.5) hang("thornsteel", 15.5, 7.6, 1.75)
		weapon("twins", C(18.4, 8, -28.9) * A(0, 0, -0.35) * A(0, pi / 2, 0), 2.3, C(21, 8, -28.6) * A(0, 0, 0.35) * A(0, pi / 2, 0))
		local function barrel(x, z)
			K.part(V3(5, 4.4, 4.4), C(x, 2.5, z) * A(0, 0, pi / 2), rgb(150, 100, 62), false, Enum.PartType.Cylinder)
			for _, y in ipairs({ 1, 4 }) do K.part(V3(0.6, 4.7, 4.7), C(x, y, z) * A(0, 0, pi / 2), IRON, false, Enum.PartType.Cylinder) end
		end
		barrel(24.5, -22) barrel(-30, -23)
		for i, w in ipairs({ { "sword", 0.5, 0.2 }, { "katana", -0.7, -0.24 }, { "thornsteel", 0.1, -0.05 } }) do weapon(w[1], C(24.5 + w[2], 6.6 + i * 0.3, -22 + (i - 2) * 0.8) * A(0.1 * (i - 2), i, pi + w[3]), 1.2) end
		weapon("wand", C(-30.5, 4.4, -23) * A(0, 0.4, 0.2), 1.8)
		-- the forge
		local fx, fz = -20, -18
		K.part(V3(9, 4, 7), C(fx, 2, fz), STONE2) K.part(V3(9.8, 0.8, 7.8), C(fx, 4.2, fz), STONE)
		K.part(V3(7, 0.7, 5), C(fx, 4.6, fz), rgb(255, 112, 40), true)
		for i = 1, 9 do K.part(V3(1.3, 0.9, 1.3), C(fx - 2.7 + (i % 5) * 1.35, 4.9, fz - 1.4 + (i % 3) * 1.4) * A(i, i * 2, 0), i % 3 == 0 and rgb(255, 178, 72) or rgb(62, 48, 50), i % 3 == 0) end
		for _, s in ipairs({ -1, 1 }) do K.part(V3(1, 5.4, 1), C(fx + s * 3.9, 7.2, fz - 2.8), IRON) end
		K.part(V3(9.4, 2, 7), C(fx, 10.6, fz - 0.4), STONE) K.part(V3(6.4, 3, 5), C(fx, 13, fz - 0.8), STONE2) K.part(V3(3.6, 34, 3.6), C(fx, 31, fz - 1.2), STONE)
		K.glow(C(fx, 7, fz + 2.5), rgb(255, 128, 52), 26, 2)
		K.air({ tex = "glow", color = { rgb(255, 208, 104), rgb(255, 104, 40) }, size = { { 0, 0.34 }, { 1, 0 } }, life = { 1.2, 2.6 }, rate = 12, speed = { 2, 5 }, spread = 24, face = Enum.NormalId.Top, accel = V3(0.6, 1, 0.8), glow = 3 }, C(fx, 5.2, fz), V3(6, 0.2, 4))
		-- the anvil, with a blade that is not finished yet
		local a = C(16.4, 0, -13) * A(0, -0.35, 0)
		K.part(V3(2.4, 4.4, 4.4), a * C(0, 1.2, 0) * A(0, 0, pi / 2), rgb(136, 92, 60), false, Enum.PartType.Cylinder)
		K.part(V3(3.2, 0.7, 2.2), a * C(0, 2.7, 0), IRON) K.part(V3(1.9, 1.2, 1.3), a * C(0, 3.5, 0), IRON) K.part(V3(5, 1.2, 2), a * C(0, 4.6, 0), rgb(84, 84, 98)) K.part(V3(1.6, 0.7, 1.2), a * C(-3.1, 4.8, 0), rgb(84, 84, 98))
		K.part(V3(4.6, 0.22, 0.7), a * C(0.7, 5.3, 0.1) * A(0, 0.3, 0), rgb(255, 150, 70), true)
		-- lanterns
		for i, l in ipairs({ { -7.6, 14.5, -26 }, { 7.6, 14.5, -26 }, { 30, 13, -20 } }) do
			K.part(V3(0.2, 12, 0.2), C(l[1], l[2] + 7.4, l[3]), IRON)
			K.part(V3(2, 0.4, 2), C(l[1], l[2] + 1.4, l[3]), IRON) K.part(V3(1.3, 2.2, 1.3), C(l[1], l[2], l[3]), rgb(236, 186, 124), true) K.part(V3(2, 0.4, 2), C(l[1], l[2] - 1.3, l[3]), IRON)
			K.glow(C(l[1], l[2] - 1, l[3] + 2), rgb(255, 188, 110), 20, 0.8)
		end
		K.prop("pot", 11, -23, 20, 0.7) K.prop("log", 30, -11, 60, 0.8)
		K.air({ tex = "glow", color = rgb(255, 224, 170), size = { { 0, 0 }, { 0.3, 0.2 }, { 0.8, 0.16 }, { 1, 0 } }, life = { 5, 9 }, rate = 5, speed = { 0.3, 1 }, spread = 180, glow = 1.4 }, C(0, 8, -12), V3(44, 13, 20)) -- dust in the light
	end,
	table = function(T)
		T.ring(1.12, 0.9, 1.1, rgb(104, 100, 112)) T.ring(1.17, 0.35, 1.7, rgb(74, 72, 86)) T.ring(1.05, 0.36, 0.2, rgb(74, 72, 86)) T.ring(0.97, 0.3, 0.13, rgb(172, 120, 80))
		for i = 1, 16 do T.add("xmBall", rgb(240, 186, 76), i / 16 * 2 * pi, 1.115, -1.1, 0.62, A(-pi / 2, 0, 0)) end
	end,
}
function M.get(name) return M.Scenes[name or "Garden"] or M.Scenes.Garden end
return M
