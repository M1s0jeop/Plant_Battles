-- Polish: second pass over the finished basin. Every tree and rock stays where it is.
--   solid   whatever looks like rock also holds you
--   shade   no shadows from things too small or too flat to miss them
--   meadow  new grass whose roots take the colour of the ground, melted together with the small plants on the floor
--   brush   the tall grass you can hide in
--   hives   the honey hives where pollen is brought
-- The loose originals of what was melted are kept in BasinKit.Loose, so meadow can be run again after a change.
local V, V2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
return function(K, F, G, D, map, World, store)
	local world, kit = map.WorldGeometry, store.Parent
	local W = {}
	local UP = V(0, 1, 0)
	local function lift(c, k, add) return Color3.new(math.clamp(c.R * k + add, 0, 1), math.clamp(c.G * k + add, 0, 1), math.clamp(c.B * k + add * 0.6, 0, 1)) end

	function W.solid()
		local n = 0
		for _, p in ipairs(world:GetDescendants()) do
			if p:IsA("MeshPart") and (p.Name:match("^mesaTop") or p.Name == "rockA" or p.Name == "rockB") and not p.CanCollide then
				p.CanCollide, p.CanQuery = true, true
				n += 1
			end
		end
		return n
	end

	function W.shade()
		local n = 0
		for _, root in ipairs({ map.Water, map.Gardens, map.GardenerShop }) do
			for _, p in ipairs(root:GetDescendants()) do
				if p:IsA("BasePart") and p.CastShadow and (p.Name == "LilyPad" or p.Size.Magnitude < 3) then p.CastShadow = false n += 1 end
			end
		end
		return n
	end

	------------------------------------------------------------ melting pieces together
	local shapes = {}
	local function shape(name) -- triangles of a prop around its own origin
		if not shapes[name] then
			local d = D[name]
			local b = K.new(type(d) == "table" and d[1] or #name * 7 + name:byte(1));
			(type(d) == "table" and d[2] or d)(b)
			shapes[name] = b.t
		end
		return shapes[name]
	end
	local function tint(a, b) return Color3.new(a.R * b.R, a.G * b.G, a.B * b.B) end
	local THIN = { fern = true } -- single leaves, need a back side
	local function melt(into, name, cf, scale, color)
		for _, t in ipairs(shape(name)) do
			local a, b, c, col = cf * (t[1] * scale), cf * (t[2] * scale), cf * (t[3] * scale), tint(t[4], color)
			into.t[#into.t + 1] = { a, b, c, col }
			if THIN[name] then into.t[#into.t + 1] = { a, c, b, col } end
		end
	end

	-- Only the small things on the floor are melted. Treetops, bushes and mountains stay single parts on purpose: Roblox draws
	-- copies of one mesh together and skips the ones out of view. Melted, the map drew twice as many triangles (measured).
	local MELT = { flowers = true, fern = true, grass = true, stone = true }
	local LOW = { bush = true, reeds = true, mushSpots = true } -- would stand in the way at a hive
	local function hived(at) for _, q in ipairs(F.Hives) do if (q[1] - V2(at.X, at.Z)).Magnitude < 9 then return true end end return false end

	local function footprints() -- where grass must not grow: gardens, shop, cottages
		local list = {}
		local function add(root)
			local lo, hi = V(1e9, 0, 1e9), V(-1e9, 0, -1e9)
			for _, p in ipairs(root:GetDescendants()) do
				if p:IsA("BasePart") then local r = p.Size.Magnitude / 2 if r < 60 then lo, hi = lo:Min(p.Position - V(r, 0, r) * 0.7), hi:Max(p.Position + V(r, 0, r) * 0.7) end end
			end
			list[#list + 1] = { lo, hi }
		end
		for _, g in ipairs(map.Gardens:GetChildren()) do add(g) end
		add(map.GardenerShop)
		for _, m in ipairs(world.Home:GetChildren()) do if m:IsA("Model") then add(m) end end
		return list
	end

	function W.meadow()
		local rng = Random.new(31)
		local function folder(name, parent)
			local f = parent:FindFirstChild(name) or Instance.new("Folder")
			f.Name = name
			f.Parent = parent
			return f
		end
		local loose, trees = folder("Loose", kit), folder("Trees", world)
		local function stored(p) return p:IsA("MeshPart") and (MELT[p.Name] or LOW[p.Name] and hived(p.Position)) end
		for i, p in ipairs(world:GetDescendants()) do -- take the small pieces off the map and keep them
			if stored(p) then p.Parent = loose end
			if i % 500 == 0 then task.wait() end
		end
		for i, p in ipairs(loose:GetChildren()) do
			if not stored(p) then p.Parent = trees end
			if i % 200 == 0 then task.wait() end
		end
		local out = world:FindFirstChild("Merged") or Instance.new("Folder")
		out.Name = "Merged"
		out:ClearAllChildren()
		out.Parent = world
		local bins = {}
		local function bin(x, z) -- small enough that what is behind you is skipped
			local key = "Plants_" .. math.floor((x + 325) / 65.05) .. "_" .. math.floor((z + 345) / 62)
			if not bins[key] then bins[key] = K.new(1) end
			return bins[key]
		end

		local near = {} -- trunks and rocks, grass likes to grow around them
		for _, p in ipairs(world:GetDescendants()) do
			if p.Name == "trunk" or p.Name == "trunkTwist" or p.Name == "palmTrunk" or p.Name == "cactus" or p.Name:match("^rock") or p.Name == "stump" or p.Name == "log" then
				local key = math.floor(p.Position.X / 8) * 1000 + math.floor(p.Position.Z / 8)
				near[key] = near[key] or {}
				table.insert(near[key], { V2(p.Position.X, p.Position.Z), math.min(p.Size.X, p.Size.Z) / 2 })
			end
		end
		local function around(x, z)
			local best = 9
			for i = -1, 1 do for k = -1, 1 do for _, q in ipairs(near[(math.floor(x / 8) + i) * 1000 + math.floor(z / 8) + k] or {}) do best = math.min(best, (q[1] - V2(x, z)).Magnitude - q[2]) end end end
			return best
		end

		-- everything that was already there
		local stones, count = {}, 0
		for _, p in ipairs(loose:GetChildren()) do
			local proto = store[p.Name]
			local scale = p.Size / proto.Size
			local cf = p.CFrame * CFrame.new(-proto:GetAttribute("Offset") * scale)
			local at = cf.Position
			if p.Name == "stone" then -- flat stepping stones, set into the lane
				local r = scale.X * 2
				local y, _, n = G.surface(at.X, at.Z)
				local ok = y ~= nil and n.Y > 0.985
				for _, s in ipairs(stones) do ok = ok and (s[1] - at).Magnitude > s[2] + r + 0.7 end
				if ok then
					stones[#stones + 1] = { at, r }
					local side = n:Cross(V(math.cos(at.X), 0, math.sin(at.X))).Unit
					melt(bin(at.X, at.Z), "stone", CFrame.fromMatrix(V(at.X, y - 0.06, at.Z), side, n), V(scale.X, 0.5, scale.Z), p.Color)
				end
			elseif MELT[p.Name] and p.Name ~= "grass" and not hived(at) then
				if p.Name == "flowers" then scale *= 0.86 end
				melt(bin(at.X, at.Z), p.Name, cf, scale, p.Color)
			end
			count += 1
			if count % 40 == 0 then task.wait() end
		end

		-- the grass: soft patches, thicker along lanes, walls, trunks and rocks
		local no = footprints()
		local tufts, STEP = 0, 2.5
		for gx = -300, 300, STEP do
			for gz = -312, 372, STEP do
				local x, z = gx + (rng:NextNumber() - 0.5) * STEP, gz + (rng:NextNumber() - 0.5) * STEP
				local inside = F.inside(x, z)
				if inside > 2 then
					local p = V2(x, z)
					local dp, dw = F.path(p) + math.noise(x / 9, z / 9, 5) * 1.6, F.wall(p)
					local want = math.noise(x / 19, z / 19, 2.2) * 1.15 + math.noise(x / 5, z / 5, 8.1) * 0.35 - 0.30
					if dp > 0 and dp < 3.5 then want += 0.24 end
					if dw > -1 and dw < 4 then want += 0.32 end
					if inside < 14 then want += 0.24 end
					if around(x, z) < 2.2 then want += 0.5 end
					if z > 139 then want -= 0.06 end
					if want > rng:NextNumber() * 0.22 and dp > 0.2 and (p - F.H).Magnitude > 47 and F.forge(x, z) > 3 and (p - F.Pit).Magnitude > 27 and (p - V2(0, 164)).Magnitude > 16 then
						local ok = true
						for _, q in ipairs(F.Hives) do ok = ok and (q[1] - p).Magnitude > 9.5 end
						for _, b in ipairs(no) do ok = ok and not (x > b[1].X - 1 and x < b[2].X + 1 and z > b[1].Z - 1 and z < b[2].Z + 1) end
						local y, root = G.surface(x, z)
						if ok and y and y > 20.15 then
							local b = bin(x, z)
							local tip = lift(root, 1.2, 0.045)
							local big = (0.8 + math.clamp(want, 0, 0.8) * 0.9) * (rng:NextNumber() < 0.07 and 1.5 or 1)
							for i = 1, rng:NextInteger(5, 7) do
								local a = rng:NextNumber() * 6.283
								local d = V(math.cos(a), 0, math.sin(a))
								local s = V(-d.Z, 0, d.X) * (0.15 + rng:NextNumber() * 0.07) * (0.8 + big * 0.3)
								local foot = V(x, y - 0.12, z) + d * rng:NextNumber() * 0.75
								local top = foot + d * (0.12 + rng:NextNumber() * 0.42) * big + V(0, (0.75 + rng:NextNumber() * 0.75) * big, 0)
								b:blade(foot - s, foot + s, top, root, root, tip:Lerp(root, rng:NextNumber() * 0.35), UP)
							end
							tufts += 1
						end
					end
				end
			end
			if gx % 10 == 0 then task.wait() end
		end

		local parts, tris = 0, 0
		for key, b in pairs(bins) do
			for from = 1, #b.t, 18000 do -- a mesh holds 20000 triangles at most
				local c = K.new(1)
				table.move(b.t, from, math.min(#b.t, from + 17999), 1, c.t)
				local p = c:part(key)
				p.CastShadow = false
				p.DoubleSided = false
				p.Parent = out
				parts += 1
				tris += #c.t
			end
			task.wait()
		end
		return parts .. " pieces, " .. tris .. " triangles, " .. tufts .. " tufts, " .. #stones .. " stones, was " .. #loose:GetChildren() .. " parts"
	end

	------------------------------------------------------------ honey hives
	function W.hives()
		local f = map:FindFirstChild("Hives") or Instance.new("Folder")
		f.Name = "Hives"
		f:ClearAllChildren()
		for i, h in ipairs(F.Hives) do
			local m = Instance.new("Model")
			m.Name = "Hive" .. i
			local y = G.surface(h[1].X, h[1].Y)
			local cf = CFrame.new(h[1].X, y - 0.1, h[1].Y) * CFrame.Angles(0, h[2], 0)
			for name, proto in pairs({ Body = "hive", Glow = "hiveGlow" }) do
				local p = store[proto]:Clone()
				p.Name = name
				p.CFrame = cf * CFrame.new(p:GetAttribute("Offset"))
				for k in pairs(p:GetAttributes()) do p:SetAttribute(k, nil) end
				p.CanCollide, p.CanQuery = name == "Body", name == "Body"
				p.CastShadow = name == "Body"
				p.Color = name == "Glow" and rgb(96, 70, 48) or rgb(255, 255, 255)
				p.Parent = m
			end
			m:SetAttribute("Center", cf.Position)
			m:SetAttribute("Door", cf.LookVector)
			m.PrimaryPart = m.Body
			m.Parent = f
		end
		f.Parent = map
		return #F.Hives
	end

	------------------------------------------------------------ tall grass: a soft mound of long blades instead of a block of spikes
	function W.brush()
		local total = 0
		for i, m in ipairs(map.Brush:GetChildren()) do
			local rng = Random.new(i * 13)
			local c, r = m:GetAttribute("Center"), m:GetAttribute("Radius")
			local st = World.STYLE[F.biome(c.X, c.Z)]
			local b = K.new(i)
			for k = 1, 230 do
				local a, u = k * 2.39996, math.sqrt((k - 0.5) / 230)
				local d = V(math.cos(a), 0, math.sin(a))
				local x, z = c.X + d.X * u * r + (rng:NextNumber() - 0.5), c.Z + d.Z * u * r + (rng:NextNumber() - 0.5)
				local y, root = G.surface(x, z)
				local tall = (1 - u ^ 3 * 0.62) * (4.6 + rng:NextNumber() * 1.9)
				local shade = 0.9 + rng:NextNumber() * 0.2
				local mid = lift(root:Lerp(st.low[1], 0.5), shade, 0)
				local tip = lift(mid, 1.16, 0.035)
				root = lift(root, 0.93, 0)
				local lean = (d * u * 0.9 + V(rng:NextNumber() - 0.5, 0, rng:NextNumber() - 0.5) * 1.1)
				local face = rng:NextNumber() * 6.283
				local s = V(math.cos(face), 0, math.sin(face)) * (0.34 + rng:NextNumber() * 0.16)
				local foot = V(x, y - 0.2, z)
				local bend = foot + lean * 0.35 + V(0, tall * 0.55, 0)
				local top = foot + lean * 1.5 + V(0, tall, 0)
				local n = (UP + d * u * 0.35).Unit
				b:blade(foot, bend + s, bend - s, root, mid, mid, n)
				b:blade(bend - s, bend + s, top, mid, mid, tip, n)
				if k % 13 == 0 then -- a few seed heads, so you can tell it from a lawn
					local col = lift(st.bloom[1 + k % #st.bloom], 1.05, 0.03)
					for q = 0, 3 do
						local e, f = V(math.cos(q * 1.571), 0, math.sin(q * 1.571)) * 0.26, V(math.cos(q * 1.571 + 1.571), 0, math.sin(q * 1.571 + 1.571)) * 0.26
						b.t[#b.t + 1] = { top + e, top + V(0, 1.15, 0), top + f, col, (UP + e * 2).Unit }
						b.t[#b.t + 1] = { top + e, top + f, top - V(0, 0.4, 0), lift(col, 0.86, 0), (UP + e * 2).Unit }
					end
				end
			end
			m:ClearAllChildren()
			local p = b:part("brush")
			p.CastShadow, p.DoubleSided = false, false
			p.Parent = m
			total += #b.t
			task.wait()
		end
		return total .. " triangles"
	end
	return W
end
