-- Writes the Seaside Valley terrain and the water. Clears whatever terrain is there.
return function(K)
	local T = workspace.Terrain
	T:Clear()
	for i, n in ipairs(K.Slots) do T:SetMaterialSlot(22 + i, Enum.Material.Snow, "", K.C[n]) end
	local X0, Z0, Y0, NX, NZ, NY = -608, -608, -20, 344, 292, 54
	local H = {}
	for i = 0, NX + 1 do
		local col = table.create(NZ + 2)
		for k = 0, NZ + 1 do col[k + 1] = K.raw(X0 + (i - .5) * 4, Z0 + (k - .5) * 4) end
		H[i] = col
		if i % 24 == 0 then task.wait() end
	end
	local CH = 48
	for cx = 0, NX - 1, CH do
		for cz = 0, NZ - 1, CH do
			local nx, nz = math.min(CH, NX - cx), math.min(CH, NZ - cz)
			local mi, oc = table.create(nx), table.create(nx)
			for x = 1, nx do
				local mx, ox = table.create(NY), table.create(NY)
				for y = 1, NY do mx[y] = table.create(nz, 0) ox[y] = table.create(nz, 0) end
				for z = 1, nz do
					local i, k = cx + x, cz + z
					local h = H[i][k + 1]
					local slope = math.sqrt((H[i + 1][k + 1] - H[i - 1][k + 1]) ^ 2 + (H[i][k + 2] - H[i][k]) ^ 2) / 8
					local si = K.SlotOf[K.slotAt(X0 + (i - .5) * 4, Z0 + (k - .5) * 4, h, slope)]
					for y = 1, NY do
						local o = (h - 2 - (Y0 + (y - 1) * 4)) / 4
						if o <= 0 then break end
						ox[y][z] = math.min(o, 1) mx[y][z] = si
					end
				end
				mi[x], oc[x] = mx, ox
			end
			local a = Vector3.new(X0 + cx * 4, Y0, Z0 + cz * 4)
			T:WriteVoxelChannels(Region3.new(a, a + Vector3.new(nx * 4, NY * 4, nz * 4)), 4, { SolidMaterialIndex = mi, SolidOccupancy = oc })
			task.wait()
		end
	end
	local map = workspace.Map
	if map:FindFirstChild("Water") then map.Water:Destroy() end
	local w = Instance.new("Folder") w.Name = "Water"
	for i = -2, 1 do
		for k = -2, 1 do
			local at = Vector3.new(100 + i * 2048 + 1024, 0, k * 2048 + 1024)
			local s = K.P(w, CFrame.new(at + Vector3.new(0, K.SEA - .5, 0)), Vector3.new(2048, 1, 2048), Color3.fromRGB(40, 136, 196), { t = .22, n = "Sea", ns = true })
			s.CanCollide = false -- stays hittable by rays so a banana can surf on it
			K.P(w, CFrame.new(at + Vector3.new(0, -8.5, 0)), Vector3.new(2048, 1, 2048), Color3.fromRGB(26, 96, 160), { n = "SeaBed", nc = true, ns = true })
		end
	end
	K.disc(w, Vector3.new(K.Marsh.x, K.Marsh.water, K.Marsh.z), 104, .5, Color3.fromRGB(84, 182, 170), { nc = true, ns = true, t = .22, n = "MarshWater" })
	local r = K.River
	for i = 1, #r - 1 do
		local a, b = r[i], r[i + 1]
		if a.Y > K.Marsh.water + .2 then
			K.P(w, CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -.55, 0), Vector3.new(20, .4, (b - a).Magnitude + 5), Color3.fromRGB(58, 160, 206), { nc = true, ns = true, t = .2, n = "River" })
		end
	end
	w.Parent = map
end
