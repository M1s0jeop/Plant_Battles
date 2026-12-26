-- ThicketHandler: slam the ground and erupt a massive circular thicket of
-- wild vines around you. Enemies (players and ActiveMobs) caught in the zone
-- are weighed down - jump nearly removed and movement speed cut in half. The caster is immune.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))

local Abilities = RS:WaitForChild("Abilities")
local VineThicket = Abilities:WaitForChild("VineThicket")
local VineFX = Abilities:WaitForChild("VineFX")

-- Config
local COOLDOWN = 12
local DURATION = 7
local RADIUS = 16
local WEIGHED_JUMPPOWER = 5    -- from default 50: barely a hop
local WEIGHED_JUMPHEIGHT = 1   -- R15 JumpHeight equivalent

local lastUsed = {}

local function horizontalDist(a, b)
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function getLivingModels(casterChar)
	local results = {}
	local seen = {}

	local function collect(container)
		if not container then return end
		for _, model in ipairs(container:GetChildren()) do
			if model:IsA("Model") and model ~= casterChar and model.Name ~= "Gardener" and not model:GetAttribute("PvPSafe") and not seen[model] then
				seen[model] = true
				local root = model:FindFirstChild("HumanoidRootPart")
				local hum = model:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 then
					table.insert(results, { model = model, root = root, hum = hum })
				end
			end
		end
	end

	collect(workspace)
	local mapFolder = workspace:FindFirstChild("Map")
	collect(mapFolder and mapFolder:FindFirstChild("ActiveMobs"))

	return results
end

local function groundY(pos, ignore)
	local ignoreList = {}
	for _, inst in ipairs(ignore) do
		table.insert(ignoreList, inst)
	end
	local mapFolder = workspace:FindFirstChild("Map")
	local activeMobs = mapFolder and mapFolder:FindFirstChild("ActiveMobs")
	if activeMobs then
		table.insert(ignoreList, activeMobs)
	end

	local rp = RaycastParams.new()
	rp.FilterDescendantsInstances = ignoreList
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local res = workspace:Raycast(pos + Vector3.new(0, 8, 0), Vector3.new(0, -50, 0), rp)
	return res and res.Position.Y or pos.Y
end

VineThicket.OnServerEvent:Connect(function(caster)
	local now = tick()
	if lastUsed[caster] and now - lastUsed[caster] < COOLDOWN * Up.cd(caster, "vine_thicket") - 0.1 then return end

	local char = caster.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end

	lastUsed[caster] = now

	local center = root.Position
	local baseY = groundY(center, {char})

	-- the leap, the slam and the vines are drawn on every player's screen (VineMoves)
	local hold, slow = DURATION * Up.dmg(caster, "vine_thicket"), 2 * Up.sp(caster, "vine_thicket")
	VineFX:FireAllClients("thicket", char, { hold = hold, center = Vector3.new(center.X, baseY, center.Z), start = workspace:GetServerTimeNow(), skin = require(game:GetService("ReplicatedStorage"):WaitForChild("PlantSkins")).of(char, "Vine Plant") })

	-- zone effect: weigh down every enemy inside
	local affected = {} -- [model] = {hum, origWS, origJP, origJH}
	local startTime = tick()

	local function release(model)
		local d = affected[model]
		if not d then return end
		affected[model] = nil

		local stillRooted = (model and model.Parent and model:GetAttribute("VineRooted") == true)
		if model and model.Parent then
			model:SetAttribute("VineThicketSlowed", nil)
			model:SetAttribute("ThicketOrigWS", nil)
		end

		if d.hum and d.hum.Parent and not stillRooted then
			d.hum.WalkSpeed = d.origWS
			d.hum.JumpPower = d.origJP
			d.hum.JumpHeight = d.origJH
		end
	end

	local conn
	conn = RunService.Heartbeat:Connect(function()
		if tick() - startTime > hold then
			conn:Disconnect()
			for model in pairs(affected) do release(model) end
			return
		end

		for _, entry in ipairs(getLivingModels(caster.Character)) do
			local model = entry.model
			local mRoot = entry.root
			local mHum = entry.hum

			local inside = horizontalDist(mRoot.Position, center) <= RADIUS
				and math.abs(mRoot.Position.Y - baseY) <= 10
			local data = affected[model]

			if inside and not data then
				local isRooted = (model:GetAttribute("VineRooted") == true)
				local baseWS = model:GetAttribute("BaseWalkSpeed")
				if not baseWS then
					if isRooted then
						baseWS = (Players:GetPlayerFromCharacter(model) ~= nil) and 16 or mHum.WalkSpeed
					else
						baseWS = mHum.WalkSpeed
					end
				end

				affected[model] = {
					hum = mHum,
					origWS = baseWS,
					origJP = mHum.JumpPower,
					origJH = mHum.JumpHeight,
				}
				model:SetAttribute("VineThicketSlowed", true)
				model:SetAttribute("ThicketOrigWS", baseWS)

				if not isRooted then
					mHum.WalkSpeed = baseWS / slow -- cut in half, or more
				end
				mHum.JumpPower = WEIGHED_JUMPPOWER
				mHum.JumpHeight = WEIGHED_JUMPHEIGHT
			elseif not inside and data then
				release(model)
			end
		end
	end)
end)

print("ThicketHandler loaded!")
