-- The faceted ground: one jittered grid of triangles, cut into tiles. Small tiles keep the invisible footing true to what you see.
return function(K, F)
	local V, V2 = Vector3.new, Vector2.new
	local C, X0, Z0, NX, NZ, T = 9, -324, -342, 72, 82, 6
	local G, P, cells = {}, {}, {}
	local rng = Random.new(77)
	for i = 0, NX do
		P[i] = {}
		for k = 0, NZ do
			local x, z = X0 + i * C, Z0 + k * C
			if i > 0 and i < NX and k > 0 and k < NZ then x += (rng:NextNumber() - 0.5) * 5 z += (rng:NextNumber() - 0.5) * 5 end
			local h = F.height(x, z)
			local quiet = (V2(x, z) - F.H).Magnitude < 52 or (math.abs(x) < 139 and z > 140)
			P[i][k] = V(x, h + (quiet and 0 or math.noise(x / 11, z / 11, 4.4) * 0.4), z)
		end
		if i % 12 == 0 then task.wait() end
	end

	-- the two triangles of a grid cell: { a, b, c, colour, normal }
	function G.tris(i, k)
		if i < 0 or k < 0 or i >= NX or k >= NZ then return {} end
		local id = i * 1000 + k
		if cells[id] then return cells[id] end
		local list = {}
		local function add(a, c, d)
			local n = (c - a):Cross(d - a).Unit
			if n.Y < 0 then c, d, n = d, c, -n end
			local g = (a + c + d) / 3
			list[#list + 1] = { a, c, d, F.color(g.X, g.Z, g.Y, n.Y), n }
		end
		local a, c, d, e = P[i][k], P[i + 1][k], P[i + 1][k + 1], P[i][k + 1]
		-- cut along the diagonal that follows the slope better
		if math.abs(a.Y - d.Y) < math.abs(c.Y - e.Y) or (math.abs(a.Y - d.Y) == math.abs(c.Y - e.Y) and (i + k) % 2 == 0) then add(a, c, d) add(a, d, e) else add(a, c, e) add(c, d, e) end
		cells[id] = list
		return list
	end

	-- the exact visible surface at a spot: height, facet colour, facet normal
	function G.surface(x, z)
		local i0, k0 = math.floor((x - X0) / C), math.floor((z - Z0) / C)
		for _, o in ipairs({ { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 } }) do
			for _, t in ipairs(G.tris(i0 + o[1], k0 + o[2])) do
				local a, b, c = t[1], t[2], t[3]
				local d = (b.Z - c.Z) * (a.X - c.X) + (c.X - b.X) * (a.Z - c.Z)
				local u = ((b.Z - c.Z) * (x - c.X) + (c.X - b.X) * (z - c.Z)) / d
				local v = ((c.Z - a.Z) * (x - c.X) + (a.X - c.X) * (z - c.Z)) / d
				if u >= -1e-4 and v >= -1e-4 and u + v <= 1.0001 then return u * a.Y + v * b.Y + (1 - u - v) * c.Y, t[4], t[5] end
			end
		end
	end

	function G.build(parent)
		local n = 0
		for ti = 0, NX - 1, T do
			for tk = 0, NZ - 1, T do
				local seen = false -- nobody ever sees or reaches the far corners
				for x = ti, ti + T, 3 do for z = tk, tk + T, 3 do seen = seen or F.inside(X0 + x * C, Z0 + z * C) > -45 end end
				if seen then
					local b = K.new(ti * 100 + tk)
					b.jit = 0.035
					for i = ti, math.min(ti + T, NX) - 1 do for k = tk, math.min(tk + T, NZ) - 1 do for _, t in ipairs(G.tris(i, k)) do b:tri(t[1], t[2], t[3], t[4]) end end end
					local p = b:part("Ground_" .. ti / T .. "_" .. tk / T, Enum.CollisionFidelity.PreciseConvexDecomposition)
					p.CastShadow = false
					p.Parent = parent
					n += 1
				end
				task.wait()
			end
		end
		return n
	end
	return G
end
