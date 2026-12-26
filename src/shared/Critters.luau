-- Critters: the creatures that live in only one biome. Their bodies, numbers and homes are here.
-- BiomeMobs (server) thinks for them, CritterClient moves their parts on every screen.

local V3, CF, rgb, A = Vector3.new, CFrame.new, Color3.fromRGB, CFrame.Angles
local WHITE = rgb(255, 255, 255)
local C = {}

-- pieces: { name, mesh (a number makes a ball), hangs on, where, scale, color, glows }
-- foot: how high the middle of the body is above the ground
C.KINDS = {
	-- meadow: steals your pollen and runs. Whatever is in the sack falls out when you catch it
	Thief = {
		title = "Dandy Thief", hp = 95, foot = 2.35, size = V3(2.4, 3.4, 2.4), bar = 3.6, accent = rgb(255, 214, 90), pollen = 4, nectar = 24, growth = 16, respawn = 18,
		pieces = {
			{ "Body", "dandyBody", "Root", CF(0, -0.95, 0), 1.15, WHITE },
			{ "Head", "dandyHead", "Body", CF(0, 1.8, 0), 1.05, WHITE },
			{ "Eyes", "mobEyes", "Head", CF(0, 0.02, -1.4), 0.95, WHITE },
			{ "Sack", "dandySack", "Body", CF(0, 0.3, 1.2), 0.85, WHITE },
			{ "FootL", 0.85, "Root", CF(-0.5, -1.93, 0), 1, rgb(74, 120, 60) },
			{ "FootR", 0.85, "Root", CF(0.5, -1.93, 0), 1, rgb(74, 120, 60) },
		},
	},
	-- woods: looks like a mushroom until you walk past
	Lurker = {
		title = "Lurkshroom", hp = 125, foot = 2.6, size = V3(3, 5, 3), bar = 4.6, accent = rgb(226, 90, 160), pollen = 4, nectar = 26, growth = 18, respawn = 20,
		pieces = {
			{ "Body", "lurkBody", "Root", CF(0, -2.6, 0), 1, WHITE },
			{ "Cap", "lurkCap", "Body", CF(0, 3.05, 0), 1, WHITE },
			{ "Eyes", "mobEyes", "Body", CF(0, 2.05, -1.3), 0.85, WHITE },
		},
	},
	-- frost: rolls at you in a straight line. Let it hit a wall
	Roller = {
		title = "Frostcone", hp = 130, foot = 2.35, size = V3(2.8, 3.6, 2.8), bar = 3.6, accent = rgb(130, 206, 255), pollen = 4, nectar = 28, growth = 18, respawn = 20,
		pieces = {
			{ "Body", "coneBody", "Root", CF(0, 0, 0), 1.05, WHITE },
			{ "Eyes", "mobEyes", "Body", CF(0, 0.3, -1.62), 0.95, WHITE },
			{ "Ball", "snowball", "Root", CF(0, 0, 0), 2.3, WHITE },
			{ "FootL", 0.85, "Root", CF(-0.62, -1.93, 0), 1, rgb(92, 64, 56) },
			{ "FootR", 0.85, "Root", CF(0.62, -1.93, 0), 1, rgb(92, 64, 56) },
		},
	},
	-- dunes: swims under the sand and comes up under your feet
	Snapper = {
		title = "Sandsnap", hp = 120, foot = 3, size = V3(3, 5.6, 3), bar = 5.4, accent = rgb(255, 176, 74), pollen = 4, nectar = 28, growth = 18, respawn = 20,
		pieces = {
			{ "Mound", "duneMound", "Root", CF(0, -3, 0), 1, rgb(206, 168, 100) },
			{ "Stalk", "snapStalk", "Root", CF(0, -2.9, 0), 1.35, WHITE },
			{ "Eyes", "mobEyes", "Stalk", CF(0, 1.35, -1.15), 0.95, WHITE },
			{ "JawF", "snapJaw", "Stalk", CF(0, 2.1, -0.2) * A(0.85, 0, 0), 1.1, WHITE },
			{ "JawB", "snapJaw", "Stalk", CF(0, 2.1, 0.2) * A(0, math.pi, 0) * A(0.85, 0, 0), 1.1, WHITE },
		},
	},
	-- mire: a lily pad with a very long tongue
	Bog = {
		title = "Lily Gulper", hp = 140, foot = 1.75, size = V3(3.6, 2.8, 3.6), bar = 3.8, accent = rgb(110, 232, 150), pollen = 5, nectar = 30, growth = 20, respawn = 20,
		pieces = {
			{ "Body", "bogBody", "Root", CF(0, 0, 0), 1.1, WHITE },
			{ "Pad", "lilyPad", "Body", CF(0, 1.5, 0.25), 0.5, rgb(92, 178, 84) },
			{ "Eyes", "mobEyes", "Body", CF(0, 0.85, -1.75), 1.15, WHITE },
			{ "Stalk", "bogStalk", "Body", CF(0, 1.5, -0.7), 1, WHITE },
			{ "Lure", 0.62, "Stalk", CF(0, 2.35, -2.2), 1, rgb(255, 226, 96), true },
		},
	},
	-- forge: a bulb with a short fuse. Hit it while it burns and it flies the other way
	Fuse = {
		title = "Fuseling", hp = 48, foot = 1.85, size = V3(2.4, 2.8, 2.4), bar = 3.4, accent = rgb(255, 138, 58), pollen = 2, nectar = 12, growth = 8, respawn = 16,
		pieces = {
			{ "Body", "fuseBody", "Root", CF(0, 0.15, 0), 1, WHITE },
			{ "Wick", "fuseWick", "Body", CF(0, 1.35, 0), 1, WHITE, true },
			{ "Eyes", "mobEyes", "Body", CF(0, 0.12, -1.42), 0.85, WHITE },
			{ "FootL", 0.8, "Root", CF(-0.55, -1.45, 0), 1, rgb(58, 46, 56) },
			{ "FootR", 0.8, "Root", CF(0.55, -1.45, 0), 1, rgb(58, 46, 56) },
		},
	},
	-- woods: only moves while nobody looks at it. If you stare for too long it blushes and pops up behind you
	Violet = {
		title = "Shy Violet", hp = 90, foot = 2.5, size = V3(2.4, 4, 2.4), bar = 4.4, accent = rgb(190, 130, 255), pollen = 4, nectar = 26, growth = 17, respawn = 20,
		pieces = {
			{ "Body", "vioBody", "Root", CF(0, -1.05, 0), 1.1, WHITE },
			{ "Head", "vioHead", "Body", CF(0, 1.95, -0.1), 1.02, WHITE },
			{ "Eyes", "softEyes", "Head", CF(0, 0.14, -0.62), 0.92, WHITE },
			{ "HandL", "vioHand", "Body", CF(-0.45, 0.85, -0.05) * A(0, 0, -0.75), 1, WHITE },
			{ "HandR", "vioHand", "Body", CF(0.45, 0.85, -0.05) * A(0, 0, 0.75), 1, WHITE },
			{ "FootL", 0.85, "Root", CF(-0.45, -2.08, 0), 1, rgb(64, 116, 66) },
			{ "FootR", 0.85, "Root", CF(0.45, -2.08, 0), 1, rgb(64, 116, 66) },
		},
	},
	-- woods: jumps at your leg and will not let go. Dash or hit it. When it misses it lies on its back
	Hound = {
		title = "Barkhound", hp = 85, foot = 1.9, size = V3(2.4, 2.8, 3.4), bar = 3.4, accent = rgb(178, 118, 236), pollen = 4, nectar = 24, growth = 16, respawn = 20,
		pieces = {
			{ "Body", "barkBody", "Root", CF(0, 0.2, 0), 1, WHITE },
			{ "Head", "barkHead", "Body", CF(0, 0.75, -1.6), 0.95, WHITE },
			{ "Jaw", "barkJaw", "Head", CF(0, -0.42, -0.55), 0.95, WHITE },
			{ "Eyes", "mobEyes", "Head", CF(0, 0.42, -0.86), 0.8, WHITE },
			{ "Tail", "barkTail", "Body", CF(0, 0.55, 1.45), 1, WHITE },
			{ "LegFL", "barkLeg", "Body", CF(-0.62, -0.6, -0.95), 1.42, WHITE },
			{ "LegFR", "barkLeg", "Body", CF(0.62, -0.6, -0.95), 1.42, WHITE },
			{ "LegBL", "barkLeg", "Body", CF(-0.62, -0.6, 0.95), 1.42, WHITE },
			{ "LegBR", "barkLeg", "Body", CF(0.62, -0.6, 0.95), 1.42, WHITE },
		},
	},
	-- woods: lobs plums from far away. Come close and it lifts its skirt and runs
	Stump = {
		title = "Grumpstump", hp = 140, foot = 2.2, size = V3(3.4, 4, 3.4), bar = 4.2, accent = rgb(150, 226, 204), pollen = 5, nectar = 30, growth = 20, respawn = 22,
		pieces = {
			{ "Body", "stumpBody", "Root", CF(0, -0.75, 0), 1.1, WHITE },
			{ "Eyes", "mobEyes", "Body", CF(0, 0.72, -1.52), 1.15, WHITE },
			{ "PlumA", "plum", "Body", CF(-0.55, 1.95, 0.15), 0.95, WHITE },
			{ "PlumB", "plum", "Body", CF(0.55, 1.9, 0.3), 0.95, WHITE },
			{ "PlumC", "plum", "Body", CF(0.05, 2.2, -0.45), 0.95, WHITE },
			{ "LegL", "stumpLeg", "Body", CF(-0.75, -1.05, 0), 1.1, WHITE },
			{ "LegR", "stumpLeg", "Body", CF(0.75, -1.05, 0), 1.1, WHITE },
		},
	},
	-- frost: walks in line behind its mother and slides at you on its belly, one after another. They bowl each other over
	Peng = {
		title = "Pengourd", hp = 60, foot = 1.55, size = V3(2.2, 3, 2.2), bar = 3.4, accent = rgb(130, 206, 255), pollen = 2, nectar = 13, growth = 9, respawn = 20,
		pieces = {
			{ "Body", "pengBody", "Root", CF(0, -0.3, 0), 0.92, WHITE },
			{ "Eyes", "softEyes", "Body", CF(0, 1.3, -0.76), 0.62, WHITE },
			{ "Beak", "pengBeak", "Body", CF(0, 1, -0.76), 0.95, WHITE },
			{ "WingL", "pengWing", "Body", CF(-0.95, 0.55, 0) * A(0, 0, -0.28), 0.95, WHITE },
			{ "WingR", "pengWing", "Body", CF(0.95, 0.55, 0) * A(0, 0, 0.28), 0.95, WHITE },
			{ "FootL", "pengFoot", "Root", CF(-0.5, -1.4, -0.15), 1, WHITE },
			{ "FootR", "pengFoot", "Root", CF(0.5, -1.4, -0.15), 1, WHITE },
		},
	},
	-- dunes: fires all its needles at once and is naked afterwards
	Prickle = {
		title = "Pricklepuff", hp = 130, foot = 2.4, size = V3(3, 4, 3), bar = 4, accent = rgb(255, 150, 176), pollen = 4, nectar = 28, growth = 18, respawn = 20,
		pieces = {
			{ "Body", "cactBody", "Root", CF(0, -0.3, 0), 1.1, WHITE },
			{ "Spikes", "cactSpikes", "Body", CF(0, 0, 0), 1.1, WHITE },
			{ "Pants", "cactPants", "Body", CF(0, 0, 0), 1.1, WHITE },
			{ "Eyes", "mobEyes", "Body", CF(0, 0.4, -1.6), 1.05, WHITE },
			{ "ArmL", "cactArm", "Body", CF(-1.4, 0.15, 0) * A(0, math.pi, 0), 1.05, WHITE },
			{ "ArmR", "cactArm", "Body", CF(1.4, 0.15, 0), 1.05, WHITE },
			{ "FootL", 0.95, "Root", CF(-0.62, -1.95, 0), 1, rgb(76, 132, 72) },
			{ "FootR", 0.95, "Root", CF(0.62, -1.95, 0), 1, rgb(76, 132, 72) },
		},
	},
	-- mire: blows bubbles. Get into one and it carries you off
	Burble = {
		title = "Burbler", hp = 130, foot = 2.6, size = V3(3, 4.4, 3), bar = 5, accent = rgb(120, 226, 236), pollen = 5, nectar = 30, growth = 20, respawn = 20,
		pieces = {
			{ "Body", "potBody", "Root", CF(0, -0.45, 0), 1.1, WHITE },
			{ "Eyes", "mobEyes", "Body", CF(0, 0.25, -1.68), 1.1, WHITE },
			{ "Lid", "potLid", "Body", CF(0, 1.95, 1.45) * A(0.75, 0, 0), 1.05, WHITE },
			{ "FootL", 1, "Root", CF(-0.68, -2.1, 0), 1, rgb(70, 140, 88) },
			{ "FootR", 1, "Root", CF(0.68, -2.1, 0), 1, rgb(70, 140, 88) },
		},
	},
	-- forge: breathes fire until it is too hot for itself. Then it runs around with a burning bottom
	Chili = {
		title = "Hothead", hp = 160, foot = 2.5, size = V3(3, 4.2, 3), bar = 4.6, accent = rgb(255, 120, 60), pollen = 5, nectar = 34, growth = 22, respawn = 20,
		pieces = {
			{ "Body", "chiliBody", "Root", CF(0, -0.3, 0), 1.1, WHITE },
			{ "Eyes", "mobEyes", "Body", CF(0, 0.6, -1.5), 1.1, WHITE },
			{ "Mouth", "chiliMouth", "Body", CF(0, -0.38, -1.58), 1, WHITE },
			{ "HandL", 0.9, "Body", CF(-1.75, -0.25, -0.25), 1, rgb(226, 74, 52) },
			{ "HandR", 0.9, "Body", CF(1.75, -0.25, -0.25), 1, rgb(226, 74, 52) },
			{ "Flame", "fuseWick", "Body", CF(0, -0.75, 1.45) * A(0.7, 0, 0), 1.25, WHITE, true },
			{ "FootL", 0.95, "Root", CF(-0.62, -2.03, 0), 1, rgb(60, 110, 62) },
			{ "FootR", 0.95, "Root", CF(0.62, -2.03, 0), 1, rgb(60, 110, 62) },
		},
	},
}

-- where they live: { kind, x, z, how many }. Keep them 50 or more away from a hive, or nobody can pour in peace (Lurkshrooms may stand closer)
C.HOMES = {
	{ "Thief", -44, 50, 1 }, { "Thief", 66, 58, 1 }, { "Thief", -34, -112, 1 },
	{ "Lurker", -178, -113, 2 }, { "Lurker", -229, -192, 2 }, { "Lurker", -127, -222, 1 },
	{ "Roller", 158, -175, 1 }, { "Roller", 233, -109, 1 }, { "Roller", 196, -196, 1 },
	{ "Snapper", 212, -22, 1 }, { "Snapper", 174, 110, 1 }, { "Snapper", 242, 70, 1 },
	{ "Bog", -183, 71, 1 }, { "Bog", -145, 42, 1 }, { "Bog", -228, 82, 1 },
	{ "Fuse", 34, -236, 2 }, { "Fuse", -34, -236, 2 },
	{ "Violet", -256, -92, 2 }, { "Violet", -212, -178, 2 },
	{ "Hound", -148, -100, 2 },
	{ "Stump", -236, -212, 1 }, { "Stump", -160, -188, 1 },
	{ "Peng", 262, -172, 3 }, { "Peng", 262, -52, 3 },
	{ "Prickle", 244, 10, 1 }, { "Prickle", 212, 122, 1 },
	{ "Burble", -258, 50, 1 }, { "Burble", -175, 112, 1 },
	{ "Chili", -50, -272, 1 }, { "Chili", 50, -272, 1 },
}

-- puts a body together. Every joint is a Motor6D, so a screen can move the pieces with Transform
function C.build(name, assets, at)
	local def = C.KINDS[name]
	local m = Instance.new("Model")
	m.Name = def.title
	local root = Instance.new("Part")
	root.Name, root.Size, root.Transparency, root.CFrame, root.CastShadow = "HumanoidRootPart", def.size, 1, at, false
	root.Parent = m
	m.PrimaryPart = root
	local frames, parts, offsets = { Root = at }, { Root = root }, { Root = Vector3.zero }
	for _, q in ipairs(def.pieces) do
		local id, mesh, on, c0, scale, color, glow = table.unpack(q)
		local p
		if type(mesh) == "number" then
			p = Instance.new("Part")
			p.Shape, p.Size, p.Material = Enum.PartType.Ball, V3(mesh, mesh, mesh), Enum.Material.SmoothPlastic
			offsets[id] = Vector3.zero
		else
			p = assets[mesh]:Clone()
			offsets[id] = p:GetAttribute("Offset") * scale
			p.Size *= scale
			for k in pairs(p:GetAttributes()) do p:SetAttribute(k, nil) end
		end
		p.Name, p.Color = id, color
		if glow then p.Material = Enum.Material.Neon end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.CastShadow = false, false, false, true, true, id == "Body" or id == "Cap"
		frames[id] = frames[on] * c0
		p.CFrame = frames[id] * CF(offsets[id])
		p.Parent = m
		local j = Instance.new("Motor6D")
		j.Name, j.Part0, j.Part1 = id, parts[on], p
		j.C0, j.C1 = CF(-offsets[on]) * c0, CF(-offsets[id])
		j.Parent = parts[on]
		parts[id] = p
	end
	return m, root, def
end

return C
