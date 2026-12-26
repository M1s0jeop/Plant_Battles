-- Build: makes every prop once, then runs the builders. Usage from the command bar: require(BasinKit.Build:Clone())(steps)
-- steps: a list out of protos, upload, ground, walls, border, water, arenas, home, play, nature, then the second pass: solid, shade, meadow, brush, hives
return function(steps)
	local kit = game.ServerStorage.BasinKit
	local K, F = require(kit.MeshKit:Clone()), require(kit.Field:Clone())
	local map = workspace.Map
	local world = map.WorldGeometry
	local backup = game.ServerStorage["MapBackup_2026-12-22"]
	local store = kit:FindFirstChild("Protos") or Instance.new("Folder", kit)
	store.Name = "Protos"
	local CF = Enum.CollisionFidelity
	local FID = { trunk = 3, trunkTwist = 3, palmTrunk = 3, cactus = 3, arch = 3, bridge = 3, pillarBroken = 3, crystal = 3, lampPost = 3, fence = 0, hedge = 0, pot = 3 }
	local function fid(name) local f = FID[name] return f == 3 and CF.PreciseConvexDecomposition or f == 0 and CF.Box or CF.Hull end
	local log = {}
	local function run(step)
		if step == "protos" then
			local n = 0
			for name, d in pairs(require(kit.Props:Clone())(K)) do -- only the missing ones: delete a proto to have it made again
				if store:FindFirstChild(name) then continue end
				local b = K.new(type(d) == "table" and d[1] or #name * 7 + name:byte(1));
				(type(d) == "table" and d[2] or d)(b)
				b:part(name, fid(name)).Parent = store
				n += 1
				if n % 6 == 0 then task.wait() end
			end
			return n
		elseif step == "upload" then
			local todo, n, busy = {}, 0, 4
			for _, folder in ipairs({ store, world.Ground, world:FindFirstChild("Merged"), map:FindFirstChild("Brush") }) do
				for _, p in ipairs(folder:GetDescendants()) do
					if p:IsA("MeshPart") and p.MeshId == "" and not p:GetAttribute("Uploaded") then todo[#todo + 1] = { p, folder == store and fid(p.Name) or folder == world.Ground and CF.PreciseConvexDecomposition or CF.Box } end
				end
			end
			for _ = 1, 4 do -- four at a time
				task.spawn(function()
					while #todo > 0 do
						local q = table.remove(todo)
						if K.upload(q[1], q[1].Name, q[2]) then n += 1 end
					end
					busy -= 1
				end)
			end
			while busy > 0 do task.wait(0.2) end
			return n
		elseif step == "ground" then
			local g = world:FindFirstChild("Ground") or Instance.new("Folder")
			g.Name = "Ground"
			g:ClearAllChildren()
			g.Parent = world
			local n = require(kit["01_ground"]:Clone())(K, F).build(g)
			for _, p in ipairs(g:GetChildren()) do p.CanCollide, p.CanQuery = true, true end
			return n
		end
		if step == "solid" or step == "shade" or step == "meadow" or step == "brush" or step == "hives" then
			local W = require(kit.World:Clone())(F, {}, map, backup)
			return require(kit.Polish:Clone())(K, F, require(kit["01_ground"]:Clone())(K, F), require(kit.Props:Clone())(K), map, W, store)[step]()
		end
		local protos = {}
		for _, p in ipairs(store:GetChildren()) do protos[p.Name] = p end
		local a, b = require(kit.World:Clone())(F, protos, map, backup)[step]()
		return tostring(a or "") .. " " .. tostring(b or "")
	end
	for _, s in ipairs(steps) do
		local t = os.clock()
		local r = run(s)
		log[#log + 1] = s .. " " .. tostring(r) .. string.format(" %.1fs", os.clock() - t)
	end
	return table.concat(log, "\n")
end
