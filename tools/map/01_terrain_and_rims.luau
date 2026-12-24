-- Writes the terrain height field and builds the terrace walls. Returns nothing.
return function(K)
	local T = workspace.Terrain
	local Y0, NY, nx = -20, 27, 32
	for cx = -256, 255, 64 do
		for cz = -256, 255, 64 do
			local x0, z0 = cx * 2, cz * 2
			local r = Region3.new(Vector3.new(x0, Y0, z0), Vector3.new(x0 + nx * 4, Y0 + NY * 4, z0 + nx * 4))
			local mi, oc = table.create(nx), table.create(nx)
			for x = 1, nx do
				local mx, ox = table.create(NY), table.create(NY)
				for y = 1, NY do mx[y] = table.create(nx, 0) ox[y] = table.create(nx, 0) end
				for z = 1, nx do
					local wx, wz = x0 + (x - .5) * 4, z0 + (z - .5) * 4
					if wx * wx + wz * wz < 500 * 500 then
						local h, s = K.height(wx, wz)
						local si = K.SlotOf[s]
						for y = 1, NY do
							local o = (h - 2 - (Y0 + (y - 1) * 4)) / 4
							if o > 0 then ox[y][z] = math.min(o, 1) mx[y][z] = si end
						end
					end
				end
				mi[x], oc[x] = mx, ox
			end
			T:WriteVoxelChannels(r, 4, { SolidMaterialIndex = mi, SolidOccupancy = oc })
			task.wait()
		end
	end
	local wg = workspace.Map.WorldGeometry
	local rng = Random.new(7)
	for _, t in ipairs(K.Terraces) do
		if t.id ~= "Stump" then
			local f = Instance.new("Folder")
			f.Name = "Terrace_" .. t.id
			K.rim(f, t, rng)
			f.Parent = wg
			task.wait()
		end
	end
end
