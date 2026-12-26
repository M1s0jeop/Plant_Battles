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
}

-- where they live: { kind, x, z, how many }. Keep them 50 or more away from a hive, or nobody can pour in peace (Lurkshrooms may stand closer)
C.HOMES = {
	{ "Thief", -44, 50, 1 }, { "Thief", 66, 58, 1 }, { "Thief", -34, -112, 1 },
	{ "Lurker", -178, -113, 2 }, { "Lurker", -229, -192, 2 }, { "Lurker", -127, -222, 1 },
	{ "Roller", 158, -175, 1 }, { "Roller", 233, -109, 1 }, { "Roller", 196, -196, 1 },
	{ "Snapper", 212, -22, 1 }, { "Snapper", 174, 110, 1 }, { "Snapper", 242, 70, 1 },
	{ "Bog", -183, 71, 1 }, { "Bog", -145, 42, 1 }, { "Bog", -228, 82, 1 },
	{ "Fuse", 34, -236, 2 }, { "Fuse", -34, -236, 2 },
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
