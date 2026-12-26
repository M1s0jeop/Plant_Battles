-- PlantSkinVisuals: how the plants in the garden look when they wear a skin (see PlantSkins). PlantVisuals hands over its building tools.
-- Fairy lights carry the tag "FairyLight"; SkinClient lets them take turns.
local RS = game:GetService("ReplicatedStorage")
local Tags = game:GetService("CollectionService")
local V3, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, pi, rad = math.sin, math.cos, math.pi, math.rad

return function(kit)
	local block, ambient = kit.block, kit.ambient
	local WHITE, SNOW, GOLD = rgb(255, 255, 255), rgb(236, 244, 255), rgb(255, 210, 80)
	local HOLLY, HOLLY2 = rgb(46, 158, 82), rgb(24, 108, 60)
	local LIGHTS = { rgb(255, 74, 66), rgb(255, 196, 72), rgb(84, 220, 112), rgb(86, 166, 255) }
	local function mesh(model, pivot, name, cf, size, color, shadow) -- one of the Christmas shapes, its own origin at cf
		local s = kit.scale()
		local p = RS:WaitForChild("AbilityAssets"):WaitForChild(name):Clone()
		size = (typeof(size) == "Vector3" and size or V3(size, size, size)) * s
		local off = p:GetAttribute("Offset") or Vector3.zero
		p.Size *= size
		if color then p.Color = color end
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, shadow == true
		p.CFrame = pivot * C(cf.Position * s) * cf.Rotation * C(off * size)
		p.Parent = model
		return p
	end
	local function along(a, b, z) -- Y points from a to b
		local d = (b - a).Unit
		local x = d:Cross(z or V3(0, 0, 1))
		x = x.Magnitude > 0.05 and x.Unit or V3(1, 0, 0)
		return CFrame.fromMatrix(a, x, d, x:Cross(d))
	end
	local function cane(model, pivot, pts, r, tip, shadow) -- a candy cane through these points
		local p
		for i = 1, #pts - 1 do p = mesh(model, pivot, "xmCane", along(pts[i], pts[i + 1]), V3(r, (pts[i + 1] - pts[i]).Magnitude, r), nil, shadow) end
		if tip then mesh(model, pivot, "xmTip", along(pts[#pts - 1], pts[#pts]).Rotation + pts[#pts], V3(r, r * 1.1, r)) end
		return p
	end
	local function bulb(model, pivot, pos, out, i, s)
		local p = mesh(model, pivot, "xmBulb", along(pos, pos + out, V3(0.2, 0.1, 1)), s, LIGHTS[i % 4 + 1])
		p.Material = Enum.Material.Neon
		p:SetAttribute("N", i)
		Tags:AddTag(p, "FairyLight")
	end
	local function garland(model, pivot, path, n, r, lights, bulbSize) -- fir twigs along path(u), with fairy lights in it
		for i = 1, n do
			local a, b = path((i - 1) / n), path(i / n)
			mesh(model, pivot, "xmFir", along(a, b), V3(r, (b - a).Magnitude, r), nil, i % 3 == 0)
		end
		for i = 1, lights do
			local p = path((i - 0.5) / lights)
			local out = p * V3(1, 0, 1)
			bulb(model, pivot, p, (out.Magnitude > 0.05 and out.Unit or V3(0, 0, 1)) + V3(0, 0.2, 0), i, bulbSize)
		end
	end
	local function bauble(model, pivot, pos, i, s) -- hangs from a golden thread
		block(model, pivot, C(pos + V3(0, s * 0.12, 0)), V3(0.05, s * 0.36, 0.05), GOLD, { name = "Thread" })
		mesh(model, pivot, "xmBauble" .. i, C(pos) * A(pi, i, 0), s, nil, true)
	end
	local function holly(model, pivot, pos, yaw, s, i) mesh(model, pivot, "xmHolly", C(pos) * A(0, rad(yaw), 0) * A(rad(-62), 0, 0), s, i % 2 == 0 and HOLLY or HOLLY2) end
	local function snow(model, pivot, r, h) mesh(model, pivot, "xmMound", C(0, 0.02, 0), V3(r, h, r)) end
	local function flakes(at, rate)
		ambient(at, WHITE, rgb(214, 234, 255), { name = "Snowfall", rate = rate, speed = NumberRange.new(0.5, 1.6), accel = V3(0, -1.6, 0), lifetime = NumberRange.new(2, 3.4) })
		local e = at:FindFirstChild("Snowfall")
		e.Texture, e.Rotation, e.RotSpeed = "rbxassetid://115920546587904", NumberRange.new(0, 360), NumberRange.new(-60, 60)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.15, 0.5), NumberSequenceKeypoint.new(1, 0.35) })
	end
	local function hook(x, h, r, way, n) -- a post that ends in a hook of radius r towards way
		local pts = { V3(x, 0.1, 0) }
		local parts = math.max(2, math.floor(h / 0.75))
		for i = 1, parts do pts[#pts + 1] = V3(x, 0.1 + (h - 0.1) * i / parts, 0) end
		for i = 1, n do local a = i / n * pi * 1.12 pts[#pts + 1] = V3(x + way * r * (1 - cos(a)), h + sin(a) * r, 0) end
		return pts
	end

	-------------------------------------------------------- Vine Plant: a candy cane trellis with a fir garland
	local function vine1(m, p)
		snow(m, p, 1.0, 0.75)
		cane(m, p, hook(-0.12, 1.45, 0.34, 1, 6), 0.13, true, true)
		garland(m, p, function(u) local a = u * 6.6 + 0.6 return V3(-0.12 + cos(a) * 0.27, 0.32 + u * 1.15, sin(a) * 0.27) end, 9, 0.17, 5, 0.26)
		bauble(m, p, V3(0.54, 1.12, 0), 1, 0.42)
		holly(m, p, V3(0.3, 0.42, 0.3), 200, 0.62, 1)
		holly(m, p, V3(-0.4, 0.42, 0.28), 150, 0.62, 2)
	end
	local function vine2(m, p)
		snow(m, p, 1.25, 0.85)
		cane(m, p, hook(-0.72, 3.55, 0.36, 1, 6), 0.17, true, true)
		cane(m, p, hook(0.72, 3.55, 0.36, -1, 6), 0.17, true, true)
		for _, y in ipairs({ 1.5, 2.8 }) do block(m, p, C(0, y, 0), V3(1.4, 0.16, 0.16), GOLD, { name = "Rung" }) end
		garland(m, p, function(u) local a = u * 13 + 2.6 return V3(cos(a) * 0.86, 0.35 + u * 3.35, sin(a) * 0.36) end, 24, 0.22, 11, 0.36)
		bauble(m, p, V3(-0.32, 2.62, 0.16), 1, 0.5)
		bauble(m, p, V3(0.34, 1.32, 0.18), 2, 0.46)
		mesh(m, p, "xmFlower", C(0.72, 3.0, 0.34) * A(rad(66), 0, 0.3), 0.46)
		mesh(m, p, "xmBow", C(0, 3.72, 0.3) * A(0, pi, 0), 0.62)
		for i, l in ipairs({ { V3(-0.76, 1.7, 0.34), 160 }, { V3(0.78, 2.3, 0.34), 200 } }) do holly(m, p, l[1], l[2], 0.72, i) end
	end
	local function vine3(m, p)
		snow(m, p, 1.6, 1)
		cane(m, p, hook(-0.98, 5.1, 0.49, 1, 7), 0.22, true, true)
		cane(m, p, hook(0.98, 5.1, 0.49, -1, 7), 0.22, true, true)
		for _, y in ipairs({ 1.5, 2.8, 4.1 }) do block(m, p, C(0, y, 0), V3(1.9, 0.18, 0.18), GOLD, { name = "Rung" }) end
		garland(m, p, function(u) local a = u * 12.4 + 2.6 return V3(cos(a) * 1.18, 0.35 + u * 4.9, sin(a) * 0.46) end, 26, 0.27, 13, 0.46)
		garland(m, p, function(u) local a = -u * 12.4 - 0.5 return V3(cos(a) * 1.16, 0.35 + u * 4.9, sin(a) * 0.46) end, 26, 0.23, 9, 0.42)
		local star = mesh(m, p, "xmStar", C(0, 5.55, 0), 1.05, nil, true)
		mesh(m, p, "xmBow", C(0, 5.35, 0.34) * A(0, pi, 0), 0.82)
		for i, b in ipairs({ V3(-0.48, 3.92, 0.2), V3(0.5, 3.92, 0.2), V3(0.02, 2.6, 0.24), V3(-0.55, 1.32, 0.22) }) do bauble(m, p, b, i, i == 3 and 0.72 or 0.56) end
		for _, f in ipairs({ { V3(-1.05, 2.4, 0.5), 0.3 }, { V3(1.1, 3.4, 0.5), -0.3 }, { V3(0.98, 1.5, 0.52), 0 } }) do mesh(m, p, "xmFlower", C(f[1]) * A(rad(66), 0, f[2]), 0.56) end
		for i, l in ipairs({ { V3(-1.04, 1.7, 0.42), 160 }, { V3(1.06, 2.35, 0.42), 200 }, { V3(-1.06, 3.6, 0.4), 158 }, { V3(1.04, 4.4, 0.4), 202 }, { V3(-0.94, 4.8, 0.36), 165 } }) do holly(m, p, l[1], l[2], 0.82, i) end
		mesh(m, p, "xmGift1", C(1.0, 0.68, 0.72) * A(0, 0.5, 0), 0.72, nil, true)
		mesh(m, p, "xmGift2", C(-0.86, 0.62, 0.86) * A(0, -0.4, 0), 0.56, nil, true)
		flakes(star, 5)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = rgb(255, 214, 140), 9, 0.9, false, star
	end

	-------------------------------------------------------- Coconut Palm: a candy cane trunk with snowy fir fronds and baubles
	local function crown(m, p, at, n, len, tilt)
		for i = 1, n do mesh(m, p, "xmFrond", C(at) * A(0, i / n * 2 * pi + 0.2, 0) * C(0, -0.05, 0.1) * A(rad(tilt + i % 2 * 12), 0, 0), V3(len * 1.15, len, len), nil, true) end
	end
	local function lightsAround(m, p, pts, n, r, turns, s) -- a string of lights that winds up the trunk
		for i = 1, n do
			local u = i / (n + 1) * (#pts - 1)
			local k = math.floor(u)
			local a = i / n * turns * 2 * pi
			local out = V3(cos(a), 0, sin(a))
			bulb(m, p, pts[k + 1]:Lerp(pts[k + 2], u - k) + out * r(i / n), out, i, s)
		end
	end
	local function man(m, p, pos, yaw, s) -- a little snowman
		local cf = C(pos) * A(0, rad(yaw), 0)
		mesh(m, p, "xmSnow", cf * C(0, 0.34 * s, 0), 1.15 * s, nil, true)
		mesh(m, p, "xmFace", cf * C(0, 1.06 * s, 0) * A(pi / 2, 0, 0), 0.72 * s)
		mesh(m, p, "xmBall", cf * C(0, 1.06 * s, 0) * A(-pi / 2, 0, 0), 0.72 * s, nil, true)
		mesh(m, p, "xmHat", cf * C(0, 1.34 * s, 0) * A(-0.1, 0, 0), 0.58 * s)
	end
	local function palm1(m, p)
		snow(m, p, 1.12, 0.8)
		mesh(m, p, "xmShell", C(0, 0.72, 0) * A(0.12, 0, 0), 0.95, nil, true)
		crown(m, p, V3(0, 0.78, 0), 4, 1.25, 26)
		bulb(m, p, V3(0.5, 0.5, 0.45), V3(0.6, 0.6, 0.5), 1, 0.3)
		bulb(m, p, V3(-0.5, 0.5, 0.45), V3(-0.6, 0.6, 0.5), 2, 0.3)
	end
	local function palm2(m, p)
		snow(m, p, 1.5, 0.95)
		local pts = { V3(0, 0.1, 0), V3(0.2, 1.05, 0.05), V3(0.45, 2.0, 0.1), V3(0.74, 2.95, 0.14), V3(0.94, 3.9, 0.14), V3(1.08, 4.75, 0.12) }
		cane(m, p, pts, 0.36, false, true)
		lightsAround(m, p, pts, 11, function() return 0.34 end, 2.6, 0.42)
		crown(m, p, pts[6], 6, 2.6, 58)
		crown(m, p, pts[6] + V3(0, 0.12, 0), 4, 1.8, 28)
		bauble(m, p, V3(1.5, 4.35, 0.5), 1, 0.72)
		bauble(m, p, V3(0.62, 4.35, 0.44), 2, 0.66)
		mesh(m, p, "xmStar", C(pts[6] + V3(0, 0.5, 0)), 0.8)
		mesh(m, p, "xmGift3", C(-0.86, 0.62, 0.6) * A(0, 0.5, 0), 0.62, nil, true)
	end
	local function palm3(m, p)
		snow(m, p, 1.95, 1.1)
		local pts = { V3(0, 0.1, 0), V3(0.14, 1.25, 0.05), V3(0.36, 2.45, 0.1), V3(0.62, 3.65, 0.16), V3(0.92, 4.85, 0.2), V3(1.18, 6.05, 0.24), V3(1.38, 7.25, 0.25), V3(1.52, 8.45, 0.25), V3(1.6, 9.55, 0.25), V3(1.65, 10.55, 0.25) }
		cane(m, p, pts, 0.56, false, true)
		lightsAround(m, p, pts, 24, function() return 0.54 end, 5, 0.52)
		crown(m, p, pts[10], 8, 4, 62)
		crown(m, p, pts[10] + V3(0, 0.15, 0), 6, 2.9, 30)
		for i, b in ipairs({ V3(0.72, -0.62, 0.5), V3(-0.66, -0.6, 0.46), V3(0.05, -0.7, -0.72), V3(0.78, -0.5, -0.4) }) do bauble(m, p, pts[10] + b, i, 0.98) end
		local star = mesh(m, p, "xmStar", C(pts[10] + V3(0, 0.75, 0)), 1.35, nil, true)
		mesh(m, p, "xmBow", C(0.3, 1.9, 0.62) * A(0, pi, -0.12), 0.72)
		mesh(m, p, "xmGift1", C(1.22, 0.78, 0.7) * A(0, 0.5, 0), 0.86, nil, true)
		mesh(m, p, "xmGift2", C(0.7, 0.7, 1.3) * A(0, -0.3, 0), 0.62, nil, true)
		mesh(m, p, "xmGift3", C(1.2, 1.44, 0.72) * A(0, 0.1, 0), 0.5, nil, true)
		man(m, p, V3(-1.12, 0.35, 0.8), 160, 0.85)
		flakes(star, 7)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = rgb(255, 214, 140), 12, 1, false, star
	end

	return {
		Christmas = {
			["Vine Plant"] = { sizeScale = 0.85, topOffsets = { 2.3, 4.6, 7.0 }, stages = { vine1, vine2, vine3 } },
			["Coconut Palm"] = { sizeScale = 1.54, topOffsets = { 3.8, 10.8, 20.4 }, stages = { palm1, palm2, palm3 } },
		},
	}
end
