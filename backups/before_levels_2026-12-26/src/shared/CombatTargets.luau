-- CombatTargets: Unified target discovery across workspace actors and Map.ActiveMobs.
-- Ensures every combat ability and M1 attack hits players, Dummies, Sentries,
-- bosses, and all biome mobs while ignoring non-combat NPCs ("Gardener") and Shadow Clones.

local CombatTargets = {}

local function isCombatCandidateModel(model)
	if not model or not model:IsA("Model") then return false end
	if model.Name == "Gardener" then return false end
	if model:GetAttribute("IsShadowClone") then return false end
	if model:GetAttribute("PvPSafe") then return false end -- player outside a fight zone (PvPZones)
	return true
end

-- Returns an array of combat-eligible Models in workspace and workspace.Map.ActiveMobs
function CombatTargets.getModels()
	local models = {}
	local seen = {}

	local function collect(container)
		if not container then return end
		for _, child in ipairs(container:GetChildren()) do
			if isCombatCandidateModel(child) and not seen[child] then
				seen[child] = true
				table.insert(models, child)
			end
		end
	end

	collect(workspace)
	local mapFolder = workspace:FindFirstChild("Map")
	collect(mapFolder and mapFolder:FindFirstChild("ActiveMobs"))

	return models
end

-- Includes WalnutWall_* folder nuts alongside normal combat models (for AoE/wall-shred abilities)
function CombatTargets.getModelsWithWalls()
	local models = CombatTargets.getModels()
	for _, child in ipairs(workspace:GetChildren()) do
		if child:IsA("Folder") and string.sub(child.Name, 1, 11) == "WalnutWall_" then
			for _, sub in ipairs(child:GetChildren()) do
				if sub:IsA("Model") then
					table.insert(models, sub)
				end
			end
		end
	end
	return models
end

-- Returns { { model = Model, root = BasePart, hum = Humanoid }, ... } for living non-caster targets
function CombatTargets.getAll(casterChar, includeWalls)
	local results = {}
	local list = includeWalls and CombatTargets.getModelsWithWalls() or CombatTargets.getModels()
	for _, m in ipairs(list) do
		if m ~= casterChar then
			local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
			local hum = m:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				table.insert(results, { model = m, root = root, hum = hum })
			end
		end
	end
	return results
end

return CombatTargets
