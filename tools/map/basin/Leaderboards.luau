-- Leaderboards: builds the four boards at the end of the path behind the gardens, in front of the rock wall. Run in Edit: require(this)()
-- LeaderboardClient draws on the front of every "Panel".
return function()
	local rgb = Color3.fromRGB
	local map = workspace.Map
	local old = map:FindFirstChild("Leaderboards")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "Leaderboards"
	local WOOD, DARK, STONE, WHITE = rgb(96, 60, 44), rgb(70, 42, 34), rgb(176, 184, 196), rgb(250, 246, 236)
	local CREAM, FLOOR, LOOK = rgb(255, 243, 212), 28, Vector3.new(0, 0, 310)
	for _, b in ipairs({
		{ "damage", 25.5, 358.5, rgb(236, 78, 74) }, { "kills", 8.5, 361, rgb(76, 164, 240) },
		{ "nectar", -8.5, 361, rgb(255, 176, 46) }, { "pollen", -25.5, 358.5, rgb(84, 196, 72) },
	}) do
		local m = Instance.new("Model")
		m.Name = b[1]
		m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		local at = Vector3.new(b[2], FLOOR, b[3])
		local root = CFrame.lookAt(at, Vector3.new(LOOK.X, FLOOR, LOOK.Z))
		local function part(name, size, cf, color, solid, shadow)
			local p = Instance.new("Part")
			p.Name, p.Size, p.CFrame, p.Color = name, size, root * cf, color
			p.Material = Enum.Material.SmoothPlastic
			p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, solid == true, false, shadow == true
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			p.Parent = m
			return p
		end
		m.PrimaryPart = part("Panel", Vector3.new(12, 12, 0.5), CFrame.new(0, 7.5, 0), CREAM, true, true)
		part("Back", Vector3.new(12.9, 12.9, 0.5), CFrame.new(0, 7.5, 0.4), WOOD, true)
		for _, s in ipairs({ -1, 1 }) do
			part("Post", Vector3.new(1.1, 15, 1.1), CFrame.new(s * 6.7, 7.5, 0.3), DARK, true, true)
			part("Foot", Vector3.new(2, 1.3, 2), CFrame.new(s * 6.7, 0.65, 0.3), STONE, true)
		end
		part("Beam", Vector3.new(15.4, 0.9, 0.9), CFrame.new(0, 14.4, 0.3), DARK, false)
		for i = 1, 7 do -- the striped roof, like on the stalls
			local x = (i - 4) * 2.25
			local w = 2.25
			part("Roof", Vector3.new(w, 0.45, 4.4), CFrame.new(x, 14.9, -0.9) * CFrame.Angles(math.rad(-20), 0, 0), i % 2 == 1 and b[4] or WHITE, false, true)
			part("Fringe", Vector3.new(w, 1.1, 0.35), CFrame.new(x, 13.65, -2.95), i % 2 == 1 and b[4] or WHITE, false)
		end
		m.Parent = folder
	end
	folder.Parent = map
	return #folder:GetDescendants()
end
