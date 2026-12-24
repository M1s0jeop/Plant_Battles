-- WalnutHelmetHandler: Equip a fortified walnut shell helmet for 7 seconds.
-- Completely blocks and destroys any projectile that hits or nears your head.
-- Grants 50% damage reduction across your entire body while active.
-- Shatters into flying walnut chips when the 7-second duration expires.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Abilities = RS:WaitForChild("Abilities")
local WalnutHelmet = Abilities:FindFirstChild("WalnutHelmet")
if not WalnutHelmet then
	WalnutHelmet = Instance.new("RemoteEvent")
	WalnutHelmet.Name = "WalnutHelmet"
	WalnutHelmet.Parent = Abilities
end

-- ===== Tuning & Config =====
local DURATION         = 7.0    -- active time in seconds
local COOLDOWN         = 16     -- cooldown in seconds
local DAMAGE_REDUCTION = 0.50   -- 50% damage reduction
local HEAD_RADIUS      = 2.3    -- projectile interception radius around head

local SHELL_COLOR      = Color3.fromRGB(152, 108, 60)
local SEAM_COLOR       = Color3.fromRGB(95, 62, 34)
local TRIM_COLOR       = Color3.fromRGB(125, 86, 48)

local lastUsed = {}
local activeHelmets = {} -- [player] = session

local function isAlly(a, b)
	if not a or not b or a == b then return false end
	if a.Neutral or b.Neutral then return false end
	return a.Team ~= nil and a.Team == b.Team
end

-- Check if an incoming part is an enemy projectile
local function isEnemyProjectile(inst, casterChar)
	if not inst or not inst.Parent then return false end
	if inst:IsDescendantOf(casterChar) then return false end

	local name = inst.Name:lower()
	if name:find("tomato") or name:find("kiwi") or name:find("mortar")
		or name:find("cherry") or name:find("pomegranate") or name:find("banana")
		or name:find("projectile") or name:find("bullet") or name:find("spore")
		or name:find("peel") or name:find("seed") or name:find("onion")
		or name:find("acid") then

		-- Exclude environment / allies
		local creator = inst:GetAttribute("Creator") or inst:GetAttribute("Owner")
		if creator and typeof(creator) == "number" then
			local p = Players:GetPlayerByUserId(creator)
			local casterPlr = Players:GetPlayerFromCharacter(casterChar)
			if p and isAlly(casterPlr, p) then
				return false
			end
		end
		return true
	end
	return false
end

-- Burst of flying walnut chips
local function spawnChips(pos, count)
	for i = 1, count do
		local chip = Instance.new("Part")
		local s = math.random(22, 48) * 0.01
		chip.Size = Vector3.new(s, s, s * 0.6)
		chip.Color = (i % 2 == 0) and SHELL_COLOR or SEAM_COLOR
		chip.Material = Enum.Material.Wood
		chip.CFrame = CFrame.new(pos) * CFrame.Angles(math.random() * math.pi, math.random() * math.pi, math.random() * math.pi)
		chip.AssemblyLinearVelocity = Vector3.new(math.random(-18, 18), math.random(10, 24), math.random(-18, 18))
		chip.CanCollide = false
		chip.CanQuery = false
		chip.Parent = workspace
		Debris:AddItem(chip, 0.9)
		TweenService:Create(chip, TweenInfo.new(0.9), { Transparency = 1 }):Play()
	end
end

-- Ricochet deflection spark on blocking a headshot projectile
local function ricochetVfx(pos)
	local part = Instance.new("Part")
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.Position = pos
	part.Parent = workspace

	-- Golden ricochet sparks
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 230, 140), Color3.fromRGB(220, 160, 60))
	sparks.Size = NumberSequence.new(0.35, 0.05)
	sparks.Transparency = NumberSequence.new(0.1, 1)
	sparks.Lifetime = NumberRange.new(0.15, 0.35)
	sparks.Speed = NumberRange.new(6, 14)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Rate = 0
	sparks.Parent = part
	sparks:Emit(15)

	Debris:AddItem(part, 0.6)
	spawnChips(pos, 4)
end

-- Build 3D Walnut Helmet attached to player's Head
local function createWalnutHelmet(head)
	local model = Instance.new("Model")
	model.Name = "WalnutHelmetModel"

	-- Main rounded shell dome
	local dome = Instance.new("Part")
	dome.Name = "HelmetDome"
	dome.Shape = Enum.PartType.Ball
	dome.Size = Vector3.new(2.4, 1.6, 2.4)
	dome.Color = SHELL_COLOR
	dome.Material = Enum.Material.Wood
	dome.CanCollide = false
	dome.CanQuery = true  -- Allows raycast detection
	dome.CanTouch = true  -- Allows touched events
	dome.Massless = true
	dome.CFrame = head.CFrame * CFrame.new(0, 0.55, 0)
	dome.Parent = model

	local domeWeld = Instance.new("WeldConstraint")
	domeWeld.Part0 = head
	domeWeld.Part1 = dome
	domeWeld.Parent = dome

	-- Protective brow visor rim
	local brow = Instance.new("Part")
	brow.Name = "BrowRim"
	brow.Size = Vector3.new(2.45, 0.4, 2.45)
	brow.Color = TRIM_COLOR
	brow.Material = Enum.Material.Wood
	brow.CanCollide = false
	brow.CanQuery = true
	brow.CanTouch = true
	brow.Massless = true
	brow.CFrame = head.CFrame * CFrame.new(0, 0.3, 0)
	brow.Parent = model

	local browWeld = Instance.new("WeldConstraint")
	browWeld.Part0 = head
	browWeld.Part1 = brow
	browWeld.Parent = brow

	-- Center walnut seam ridge (front-to-back crest)
	local seam = Instance.new("Part")
	seam.Name = "CenterSeam"
	seam.Size = Vector3.new(0.32, 1.7, 2.45)
	seam.Color = SEAM_COLOR
	seam.Material = Enum.Material.Wood
	seam.CanCollide = false
	seam.CanQuery = true
	seam.CanTouch = true
	seam.Massless = true
	seam.CFrame = head.CFrame * CFrame.new(0, 0.6, 0)
	seam.Parent = model

	local seamWeld = Instance.new("WeldConstraint")
	seamWeld.Part0 = head
	seamWeld.Part1 = seam
	seamWeld.Parent = seam

	model.PrimaryPart = dome
	model.Parent = head.Parent

	return model, dome
end

-- Activate Walnut Helmet
WalnutHelmet.OnServerEvent:Connect(function(player)
	local now = tick()
	if lastUsed[player] and now - lastUsed[player] < COOLDOWN - 0.1 then return end
	if activeHelmets[player] then return end

	local char = player.Character
	if not char then return end
	local head = char:FindFirstChild("Head")
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not head or not root or not hum or hum.Health <= 0 then return end

	lastUsed[player] = now

	-- Apply attributes
	char:SetAttribute("WalnutHelmetActive", true)
	char:SetAttribute("DamageReduction", DAMAGE_REDUCTION)

	-- Equip Helmet 3D Model
	local helmetModel, dome = createWalnutHelmet(head)

	local session = {
		startTime = tick(),
		cleanedUp = false,
		dome = dome,
	}
	activeHelmets[player] = session

	-- Cleanup function
	local function cleanup()
		if session.cleanedUp then return end
		session.cleanedUp = true
		activeHelmets[player] = nil

		local c = player.Character
		if c then
			c:SetAttribute("WalnutHelmetActive", nil)
			c:SetAttribute("DamageReduction", nil)
		end

		-- Walnut shell crumble on expire
		if head and head.Parent then
			spawnChips(head.Position + Vector3.new(0, 0.6, 0), 12)
		end

		if helmetModel and helmetModel.Parent then
			helmetModel:Destroy()
		end

		lastUsed[player] = tick()
	end

	-- 1. 50% Damage Reduction Hook
	local lastHealth = hum.Health
	local healthConn = hum.HealthChanged:Connect(function(newHealth)
		if newHealth < lastHealth then
			local dmg = lastHealth - newHealth
			local refunded = dmg * DAMAGE_REDUCTION
			local targetHP = math.clamp(newHealth + refunded, 1, hum.MaxHealth)
			lastHealth = targetHP
			hum.Health = targetHP

			-- Defensive shell sheen on hit
			if dome and dome.Parent then
				TweenService:Create(dome, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Color = Color3.fromRGB(220, 180, 110)
				}):Play()
				task.delay(0.12, function()
					if dome and dome.Parent then
						TweenService:Create(dome, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
							Color = SHELL_COLOR
						}):Play()
					end
				end)
			end
		else
			lastHealth = newHealth
		end
	end)

	local diedConn
	diedConn = hum.Died:Connect(function()
		diedConn:Disconnect()
		if healthConn then healthConn:Disconnect() end
		cleanup()
	end)

	-- 2. Projectile Blocking: Touched event on helmet parts
	for _, part in ipairs(helmetModel:GetChildren()) do
		if part:IsA("BasePart") then
			part.Touched:Connect(function(other)
				if session.cleanedUp then return end
				if isEnemyProjectile(other, char) then
					local pos = other.Position
					other:Destroy()
					ricochetVfx(pos)
				end
			end)
		end
	end

	-- 3. Projectile Blocking: Proximity sweep around Head on Heartbeat
	local heartbeatConn
	heartbeatConn = RunService.Heartbeat:Connect(function()
		if session.cleanedUp or (tick() - session.startTime >= DURATION) then
			heartbeatConn:Disconnect()
			if healthConn then healthConn:Disconnect() end
			cleanup()
			return
		end

		local c = player.Character
		local h = c and c:FindFirstChild("Head")
		local currentHum = c and c:FindFirstChildOfClass("Humanoid")
		if not h or not currentHum or currentHum.Health <= 0 then
			heartbeatConn:Disconnect()
			if healthConn then healthConn:Disconnect() end
			cleanup()
			return
		end

		local overlap = OverlapParams.new()
		overlap.FilterType = Enum.RaycastFilterType.Exclude
		overlap.FilterDescendantsInstances = { c, helmetModel }

		local nearby = workspace:GetPartBoundsInRadius(h.Position, HEAD_RADIUS, overlap)
		for _, part in ipairs(nearby) do
			if isEnemyProjectile(part, c) then
				local pos = part.Position
				part:Destroy()
				ricochetVfx(pos)
			end
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	lastUsed[player] = nil
	if activeHelmets[player] then
		activeHelmets[player].cleanedUp = true
		activeHelmets[player] = nil
	end
end)

_G.WalnutHelmetAPI = {
	extend = function(player, extraSeconds)
		local session = activeHelmets[player]
		if not session or session.cleanedUp then return false end
		session.startTime = math.min(tick(), session.startTime + (extraSeconds or 2.0))
		if session.dome and session.dome.Parent then
			TweenService:Create(session.dome, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Color = Color3.fromRGB(255, 210, 95),
			}):Play()
			task.delay(0.35, function()
				if session.dome and session.dome.Parent then
					TweenService:Create(session.dome, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
						Color = SHELL_COLOR,
					}):Play()
				end
			end)
		end
		return true
	end,
}

print("WalnutHelmetHandler loaded!")
