-- WildSeedService: Wild Seeds sit in nests around the map, and bosses drop them. Steal one and carry it home.
-- Anyone can knock the carrier out and take it. With nobody around to fight, rival gnomes come after it.
-- MobSpawnerHandler calls _G.DropWildSeed(kind, position) when a boss dies.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Prog = require(RS:WaitForChild("PlantProgression"))

local rgb = Color3.fromRGB
local KINDS = {
	Ember = { name = "Ember Seed", color = rgb(255, 122, 44), light = rgb(255, 214, 92), nectar = 300, legendary = 1 },
	Frost = { name = "Frost Seed", color = rgb(84, 184, 255), light = rgb(214, 244, 255), nectar = 220, legendary = 0.35 },
	-- these wait in Map.SeedNests/Nest_<kind> for anyone to steal; back = seconds until the nest fills again
	Meadow = { name = "Meadow Seed", color = rgb(120, 220, 84), light = rgb(230, 255, 170), nectar = 80, legendary = 0.03, back = 30 },
	Moss = { name = "Moss Seed", color = rgb(178, 112, 255), light = rgb(236, 208, 255), nectar = 130, legendary = 0.08, back = 40 },
	Sun = { name = "Sun Seed", color = rgb(255, 190, 50), light = rgb(255, 244, 176), nectar = 130, legendary = 0.08, back = 40 },
	Golden = { name = "Golden Seed", color = rgb(255, 214, 40), light = rgb(255, 255, 220), nectar = 350, legendary = 1, back = 90 },
}
local SEA_LEVEL = 8
local CARRY_SPEED = 15
local PICKUP_RANGE, NEST_RANGE = 7, 11 -- a nest can be robbed from the ground next to it
local LOOSE_LIFETIME = 45
local DROP_LOCKOUT = 2          -- the player who dropped it has to wait this long
local PLANT_RANGE = 30          -- distance from your own soil bed that counts as home
local GROWTH_BONUS = 900        -- goes through AddCombatGrowth, about 90 seconds of growing
local CONSOLATION = 60
local BLOOM_TIME, BLOOM_TICK, BLOOM_PAY = 240, 5, 10
local GNOME_RANGE, GNOME_DAMAGE, GNOME_COOLDOWN = 5.5, 9, 1.3
local GNOME_MAX, GNOME_WAVE = 3, 13
local BURROWS = { Vector3.new(-300, 0, 20), Vector3.new(-205, 0, -150), Vector3.new(34, 0, -120), Vector3.new(190, 0, -84), Vector3.new(240, 0, 60), Vector3.new(250, 0, 300), Vector3.new(-150, 0, 330), Vector3.new(180, 0, -240), Vector3.new(630, 0, 176) }

local map = workspace:WaitForChild("Map")
local activeMobs = map:WaitForChild("ActiveMobs", 30)
local Abilities = RS:WaitForChild("Abilities")

local WildSeedEvent = Abilities:FindFirstChild("WildSeedEvent") or Instance.new("RemoteEvent")
WildSeedEvent.Name = "WildSeedEvent"
WildSeedEvent.Parent = Abilities

-- one Configuration per live seed; clients read it, so it works even when the seed itself is streamed out
local stateFolder = RS:FindFirstChild("WildSeeds") or Instance.new("Folder")
stateFolder.Name = "WildSeeds"
stateFolder.Parent = RS

local seedFolder = Instance.new("Folder")
seedFolder.Name = "WildSeedModels"
seedFolder.Parent = workspace

local seeds = {} -- [kind] = seed
local gnomes = {} -- [model] = gnome
local blooms = {} -- [player] = bloom
local nests = {} -- [kind] = { pos, label, readyAt }

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain, map:WaitForChild("WorldGeometry"), map:WaitForChild("Gardens") }

local function ground(p)
	local hit = workspace:Raycast(p + Vector3.new(0, 5, 0), Vector3.new(0, -260, 0), groundParams)
	return hit and hit.Position
end

local function living(plr)
	local char = plr and plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then return char, root, hum end
end

local function onGardens(p)
	return math.abs(p.X) < 139 and p.Z > 139 and p.Z < 371 and p.Y > 20
end

local function part(parent, name, size, cf, color, shape, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
	if shape == "Cylinder" then
		p.Shape = Enum.PartType.Cylinder
	elseif shape == "Sphere" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	p.Parent = parent
	return p
end

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = a, b
	w.Parent = b
end

------------------------------------------------------------ seed model

local function buildSeed(kind, pos)
	local def = KINDS[kind]
	local m = Instance.new("Model")
	m.Name = "WildSeed_" .. kind
	local cf = CFrame.new(pos)
	local core = part(m, "Core", Vector3.new(3.6, 4.6, 3.6), cf, def.color, "Sphere")
	local bits = {
		part(m, "Band", Vector3.new(3.74, 1.5, 3.74), cf * CFrame.new(0, 0.1, 0), def.light, "Sphere"),
		part(m, "Tip", Vector3.new(1.7, 2, 1.7), cf * CFrame.new(0, 2, 0), def.light, "Sphere"),
		part(m, "Leaf", Vector3.new(2.6, 0.5, 1.3), cf * CFrame.new(1.2, 3.1, 0) * CFrame.Angles(0, 0, 0.6), rgb(104, 214, 84), "Sphere"),
		part(m, "Leaf", Vector3.new(2.6, 0.5, 1.3), cf * CFrame.new(-1.2, 3.1, 0) * CFrame.Angles(0, 0, -0.6), rgb(78, 184, 70), "Sphere"),
		part(m, "Beam", Vector3.new(240, 2.2, 2.2), cf * CFrame.new(0, 124, 0) * CFrame.Angles(0, 0, math.pi / 2), def.color, "Cylinder", Enum.Material.Neon),
	}
	bits[5].Transparency = 0.55
	bits[5].CastShadow = false
	for _, b in ipairs(bits) do weld(core, b) end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = def.color, 18, 1
	light.Parent = core
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(def.light, def.color)
	pe.LightEmission = 0.8
	pe.Rate = 16
	pe.Lifetime = NumberRange.new(0.7, 1.3)
	pe.Speed = NumberRange.new(2, 5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new(0.7, 0)
	pe.Parent = core
	m.PrimaryPart = core
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	core.Anchored = true
	m.Parent = seedFolder
	return m, core
end

local function publish(seed)
	local cfg = seed.cfg
	cfg:SetAttribute("State", seed.state)
	cfg:SetAttribute("CarrierId", seed.carrier and seed.carrier.UserId or 0)
	cfg:SetAttribute("CarrierName", seed.carrier and seed.carrier.DisplayName or (seed.gnome and "A rival gnome") or "")
	cfg:SetAttribute("Position", seed.core.Position)
end

local function onLand(p) -- ground under p that is not under water
	local g = ground(p)
	return g and g.Y > SEA_LEVEL + 0.3 and g or nil
end

local function detach(seed)
	if seed.weld then seed.weld:Destroy() seed.weld = nil end
	if seed.carrier then
		local char, _, hum = living(seed.carrier)
		if seed.carrier.Character then seed.carrier.Character:SetAttribute("CarryingWildSeed", nil) end
		if char and hum.WalkSpeed > 0 and hum.WalkSpeed <= CARRY_SPEED then hum.WalkSpeed = 16 end
	end
	for _, c in ipairs(seed.conns) do c:Disconnect() end
	seed.conns = {}
	seed.carrier, seed.gnome = nil, nil
end

local function attach(seed, root, height)
	seed.core.Anchored = false
	seed.model:ScaleTo(0.6) -- smaller while carried so it does not block the view
	seed.model:PivotTo(root.CFrame * CFrame.new(0, height, 0))
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = root, seed.core
	w.C0 = CFrame.new(0, height, 0)
	w.Parent = seed.core
	seed.weld = w
end

local function removeSeed(seed)
	detach(seed)
	seeds[seed.kind] = nil
	if nests[seed.kind] then nests[seed.kind].readyAt = os.clock() + KINDS[seed.kind].back end
	seed.cfg:Destroy()
	seed.model:Destroy()
end

local function dropSeed(seed, pos, fromPlayer)
	detach(seed)
	local g = onLand(pos) or seed.lastDry or onLand(Vector3.new(pos.X, 200, pos.Z)) or Vector3.new(0, 28, 120)
	seed.core.Anchored = true
	seed.core.AssemblyLinearVelocity = Vector3.zero
	seed.model:ScaleTo(1)
	seed.model:PivotTo(CFrame.new(g + Vector3.new(0, 3.6, 0)))
	seed.state = "Loose"
	seed.looseUntil = os.clock() + LOOSE_LIFETIME
	if fromPlayer then
		seed.lockout[fromPlayer] = os.clock() + DROP_LOCKOUT
		WildSeedEvent:FireAllClients("Dropped", seed.kind, fromPlayer.DisplayName)
	end
	publish(seed)
end

local function pickUp(seed, plr)
	local char, root, hum = living(plr)
	if not char or char:GetAttribute("CarryingWildSeed") then return end
	local stolenFrom = seed.lastCarrier
	local fromNest = seed.state == "Nest"
	seed.lastDry = onLand(root.Position) or seed.lastDry
	seed.state = "Carried"
	seed.carrier = plr
	seed.pickedAt = os.clock()
	seed.lastCarrier = plr
	attach(seed, root, 4.7)
	char:SetAttribute("CarryingWildSeed", seed.kind)
	table.insert(seed.conns, hum.Died:Connect(function()
		if seed.carrier == plr then dropSeed(seed, root.Position, plr) end
	end))
	table.insert(seed.conns, char.AncestryChanged:Connect(function(_, parent)
		if not parent and seed.carrier == plr then dropSeed(seed, seed.lastPos or Vector3.new(0, 28, 120), plr) end
	end))
	seed.nextWave = os.clock() + (fromNest and 1.2 or 4) -- taking it from a nest wakes the gnomes
	publish(seed)
	WildSeedEvent:FireAllClients((stolenFrom and stolenFrom ~= plr) and "Stolen" or "PickedUp", seed.kind, plr.DisplayName, plr.UserId)
end

------------------------------------------------------------ planting

local function bloomFlower(plr, kind, index, bed)
	local def = KINDS[kind]
	if blooms[plr] then blooms[plr].model:Destroy() end
	local side = bed.Position.X < 0 and -1 or 1
	local base = ground(Vector3.new(side * 42, bed.Position.Y + 10, bed.Position.Z + 15)) or Vector3.new(side * 42, 28, bed.Position.Z + 15)
	local m = Instance.new("Model")
	m.Name = "WildBloom"
	local function fixed(...) local p = part(m, ...) p.Anchored = true return p end
	fixed("Mound", Vector3.new(9, 3, 9), CFrame.new(base), rgb(118, 76, 50), "Sphere")
	fixed("Stem", Vector3.new(16, 1.7, 1.7), CFrame.new(base + Vector3.new(0, 8, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(70, 170, 72), "Cylinder")
	for s = -1, 1, 2 do fixed("Leaf", Vector3.new(7, 1, 3), CFrame.new(base + Vector3.new(3.4 * s, 5 + s, 0)) * CFrame.Angles(0, 0, 0.5 * s), rgb(92, 196, 84), "Sphere") end
	local head = CFrame.new(base + Vector3.new(0, 17, 0))
	for i = 0, 15 do
		local inner = i >= 8
		fixed("Petal", inner and Vector3.new(5, 1.2, 2.6) or Vector3.new(7.4, 1.2, 3.8), head * CFrame.Angles(0, i * math.pi / 4 + (inner and 0.4 or 0), inner and 0.95 or 0.4) * CFrame.new(inner and 2.8 or 4.2, 0, 0), inner and def.light or def.color, "Sphere")
	end
	local eye = fixed("Eye", Vector3.new(4, 3.4, 4), head * CFrame.new(0, 1.2, 0), def.light, "Sphere", Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = def.color, 28, 1.6
	light.Parent = eye
	local bb = Instance.new("BillboardGui")
	bb.Size, bb.StudsOffset, bb.MaxDistance = UDim2.fromOffset(220, 46), Vector3.new(0, 6, 0), 130
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency, lbl.Size, lbl.Font, lbl.TextSize = 1, UDim2.fromScale(1, 1), Enum.Font.FredokaOne, 19
	lbl.TextColor3 = def.light
	local st = Instance.new("UIStroke")
	st.Color, st.Thickness = rgb(23, 26, 38), 3
	st.Parent = lbl
	lbl.Parent = bb
	bb.Parent = eye
	m.PrimaryPart = eye
	m.Parent = seedFolder
	local bloom = { model = m, label = lbl, left = BLOOM_TIME, name = plr.DisplayName .. "'s Wild Bloom" }
	blooms[plr] = bloom
	lbl.Text = bloom.name
	task.spawn(function()
		for i = 1, 14 do
			if not m.Parent then return end
			m:ScaleTo(math.max(0.08, 0.6 * TweenService:GetValue(i / 14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)))
			m:PivotTo(CFrame.new(base + Vector3.new(0, 18.2 * m:GetScale(), 0)))
			task.wait(0.04)
		end
	end)
end

local function addNectar(plr, n)
	local ls = plr:FindFirstChild("leaderstats")
	local nectar = ls and ls:FindFirstChild("Nectar")
	if nectar then nectar.Value += n end
end

local function rollSeed(rarity)
	local pool, total = Prog.PACKS[rarity].plants, 0
	for _, e in ipairs(pool) do total += e.weight or 10 end
	local r = math.random() * total
	for _, e in ipairs(pool) do
		r -= e.weight or 10
		if r <= 0 then return e.plant end
	end
	return pool[1].plant
end

local function plantSeed(seed, plr, index, bed)
	local def = KINDS[seed.kind]
	local rarity = math.random() <= def.legendary and "Legendary" or "Rare"
	local plant = rollSeed(rarity)
	addNectar(plr, def.nectar)
	if _G.GrantPlantSeed then _G.GrantPlantSeed(plr, plant) end
	if _G.AddCombatGrowth then _G.AddCombatGrowth(plr, GROWTH_BONUS, false, false, 1) end
	bloomFlower(plr, seed.kind, index, bed)
	WildSeedEvent:FireAllClients("Planted", seed.kind, plr.DisplayName, plr.UserId, plant, rarity, def.nectar)
	for other, held in pairs(seed.heldFor) do
		if other ~= plr and other.Parent and held >= 4 then
			addNectar(other, CONSOLATION)
			WildSeedEvent:FireClient(other, "Consolation", seed.kind, CONSOLATION)
		end
	end
	removeSeed(seed)
end

------------------------------------------------------------ rival gnomes

local function puff(pos, color)
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		local p = part(workspace, "GnomePuff", Vector3.one * 2.2, CFrame.new(pos), color, "Sphere")
		p.Anchored = true
		TweenService:Create(p, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pos + Vector3.new(math.cos(a) * 4, 1.5, math.sin(a) * 4), Size = Vector3.one * 0.3, Transparency = 0.5 }):Play()
		Debris:AddItem(p, 0.5)
	end
end

local function buildGnome(pos)
	local m = Instance.new("Model")
	m.Name = "Rival Gnome"
	m:SetAttribute("RivalGnome", true)
	local cf = CFrame.new(pos + Vector3.new(0, 2.6, 0))
	local hrp = part(m, "HumanoidRootPart", Vector3.new(2, 2, 2), cf, rgb(255, 255, 255))
	hrp.Transparency, hrp.CanCollide, hrp.CanQuery, hrp.Massless = 1, true, true, false
	local body = part(m, "Body", Vector3.new(3, 3, 2.8), cf * CFrame.new(0, -0.3, 0), rgb(74, 132, 232), "Sphere")
	body.CanQuery = true
	local joint = Instance.new("Motor6D")
	joint.Name, joint.Part0, joint.Part1 = "Waddle", hrp, body
	joint.C0 = CFrame.new(0, -0.3, 0)
	joint.Parent = hrp
	local function on(name, size, off, color, shape) weld(body, part(m, name, size, cf * off, color, shape or "Sphere")) end
	on("Belt", Vector3.new(0.5, 3, 3), CFrame.new(0, -0.7, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(84, 52, 38), "Cylinder")
	on("Beard", Vector3.new(2, 2.6, 1.4), CFrame.new(0, 0.7, -1), rgb(255, 250, 240))
	on("Nose", Vector3.new(0.7, 0.7, 0.7), CFrame.new(0, 1.7, -1.4), rgb(255, 160, 130))
	for s = -1, 1, 2 do
		on("Boot", Vector3.new(1.2, 1, 1.8), CFrame.new(0.75 * s, -2, -0.2), rgb(96, 60, 42))
		on("Hand", Vector3.new(0.9, 0.9, 0.9), CFrame.new(1.7 * s, 0, -0.5), rgb(255, 250, 240))
		on("Eye", Vector3.new(0.36, 0.5, 0.3), CFrame.new(0.5 * s, 2.15, -1.15), rgb(28, 24, 36))
	end
	for i = 0, 4 do
		local r = 2.5 * (1 - i / 5) + 0.3
		on("Hat", Vector3.new(0.8, r, r), CFrame.new(0, 2.8 + i * 0.7, 0.1 + i * 0.08) * CFrame.Angles(0, 0, math.pi / 2), i % 2 == 0 and rgb(234, 66, 62) or rgb(214, 52, 54), "Cylinder")
	end
	local head = part(m, "Head", Vector3.new(2.3, 2.1, 2.2), cf * CFrame.new(0, 1.8, 0), rgb(255, 204, 168), "Sphere")
	weld(body, head)
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.RequiresNeck = false
	hum.HipHeight = 1.6
	hum.MaxHealth, hum.Health = 45, 45
	hum.WalkSpeed = 16.5
	hum.DisplayName = "Rival Gnome"
	hum.HealthDisplayDistance = 60
	hum.Parent = m
	m.PrimaryPart = hrp
	m:ScaleTo(0.8)
	hum.HipHeight = 1.3
	m.Parent = activeMobs
	pcall(function() hrp:SetNetworkOwner(nil) end)
	return m, hum, hrp
end

local function removeGnome(g)
	if not gnomes[g.model] then return end
	gnomes[g.model] = nil
	if g.root.Parent then puff(g.root.Position, rgb(255, 250, 240)) end
	g.model:Destroy()
end

local function spawnGnome(seed, target)
	-- try a few spots around the carrier and keep the one closest to their height
	local g, bestDy
	for _ = 1, 10 do
		local a = math.random() * math.pi * 2
		local spot = ground(target + Vector3.new(math.cos(a), 0, math.sin(a)) * math.random(22, 36) + Vector3.new(0, 14, 0))
		if spot and spot.Y > SEA_LEVEL + 0.5 and not onGardens(spot) then
			local dy = math.abs(spot.Y - target.Y)
			if dy < 24 and (not bestDy or dy < bestDy) then g, bestDy = spot, dy end
		end
	end
	if not g then return end
	puff(g + Vector3.new(0, 2, 0), rgb(134, 88, 58))
	local model, hum, root = buildGnome(g)
	local gn = { model = model, hum = hum, root = root, seed = seed, nextHit = 0, born = os.clock() }
	gnomes[model] = gn
	hum.Died:Connect(function()
		if seed.gnome == gn then dropSeed(seed, root.Position) end
		task.delay(0.25, removeGnome, gn)
	end)
end

local function hurt(hum, amount) -- PvPShield does not stop mobs, a real spawn ForceField does
	for _, c in ipairs(hum.Parent:GetChildren()) do
		if c:IsA("ForceField") and c.Name ~= "PvPShield" then return end
	end
	hum.Health = math.max(0, hum.Health - amount)
end

local function stepGnome(g, now)
	local seed = g.seed
	if g.hum.Health <= 0 then return end
	if seeds[seed.kind] ~= seed or now - g.born > 60 then return removeGnome(g) end
	if g.model:GetAttribute("VineRooted") or g.model:GetAttribute("RubyRooted") or g.model:GetAttribute("WalnutStunned") or g.model:GetAttribute("CombatStunned") then return end

	if seed.gnome == g then -- running for a burrow with the seed
		local best, bd
		for _, b in ipairs(BURROWS) do
			local d = ((b - g.root.Position) * Vector3.new(1, 0, 1)).Magnitude
			if not bd or d < bd then best, bd = b, d end
		end
		g.hum.WalkSpeed = 12
		g.hum:MoveTo(Vector3.new(best.X, g.root.Position.Y, best.Z))
		if bd < 7 or now - g.stoleAt > 30 then
			WildSeedEvent:FireAllClients("Lost", seed.kind)
			removeSeed(seed)
			removeGnome(g)
		end
	elseif seed.state == "Loose" then
		g.hum:MoveTo(seed.core.Position)
		if (seed.core.Position - g.root.Position).Magnitude < 5.5 and seed.looseUntil - now < LOOSE_LIFETIME - 1.5 then
			seed.state = "Carried"
			seed.gnome = g
			g.stoleAt = now
			attach(seed, g.root, 6.6)
			publish(seed)
			WildSeedEvent:FireAllClients("GnomeStole", seed.kind)
		end
	elseif seed.carrier then
		local _, root, hum = living(seed.carrier)
		if not root or onGardens(root.Position) then return removeGnome(g) end
		local d = (root.Position - g.root.Position).Magnitude
		if d > 110 then return removeGnome(g) end
		-- run at the carrier but stop at arm's length instead of standing on them
		local away = (g.root.Position - root.Position) * Vector3.new(1, 0, 1)
		away = away.Magnitude > 0.1 and away.Unit * 3.6 or Vector3.new(3.6, 0, 0)
		g.hum:MoveTo(root.Position + root.AssemblyLinearVelocity * 0.25 + away)
		if root.Position.Y - g.root.Position.Y > 3 and d < 26 then g.hum.Jump = true end
		if d <= GNOME_RANGE and now >= g.nextHit then
			g.nextHit = now + GNOME_COOLDOWN
			g.model:SetAttribute("Swing", now)
			hurt(hum, GNOME_DAMAGE)
		end
	end
end

------------------------------------------------------------ main

_G.DropWildSeed = function(kind, pos)
	if not KINDS[kind] or seeds[kind] then return false end
	local model, core = buildSeed(kind, pos + Vector3.new(0, 4, 0))
	local cfg = Instance.new("Configuration")
	cfg.Name = kind
	cfg:SetAttribute("Title", KINDS[kind].name)
	cfg:SetAttribute("Color", KINDS[kind].color)
	local seed = { kind = kind, model = model, core = core, cfg = cfg, conns = {}, lockout = {}, heldFor = {} }
	seeds[kind] = seed
	dropSeed(seed, pos)
	cfg.Parent = stateFolder
	WildSeedEvent:FireAllClients("Appeared", kind)
	return true
end

-- WaterHazard calls this when a carrier falls in the sea: the seed stays behind on dry land
_G.SinkCarriedSeed = function(plr)
	for _, seed in pairs(seeds) do
		if seed.carrier == plr then dropSeed(seed, seed.lastDry or Vector3.new(0, 28, 120), plr) return true end
	end
	return false
end

for _, model in ipairs(map:WaitForChild("SeedNests"):GetChildren()) do
	local kind = model.Name:sub(6)
	local straw = model:WaitForChild("Straw")
	if KINDS[kind] then
		local bb = Instance.new("BillboardGui")
		bb.Size, bb.StudsOffsetWorldSpace, bb.MaxDistance = UDim2.fromOffset(230, 50), Vector3.new(0, 10, 0), 150
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency, l.Size, l.Font, l.TextSize = 1, UDim2.fromScale(1, 1), Enum.Font.FredokaOne, 20
		l.TextColor3 = KINDS[kind].light
		local st = Instance.new("UIStroke")
		st.Color, st.Thickness = rgb(23, 26, 38), 3
		st.Parent = l
		l.Parent = bb
		bb.Parent = straw
		nests[kind] = { pos = straw.Position + Vector3.new(0, 0.4, 0), label = l, readyAt = 0 }
	end
end

local function fillNest(kind, nest)
	local model, core = buildSeed(kind, nest.pos + Vector3.new(0, 2.4, 0))
	local cfg = Instance.new("Configuration")
	cfg.Name = kind
	cfg:SetAttribute("Title", KINDS[kind].name)
	cfg:SetAttribute("Color", KINDS[kind].color)
	local seed = { kind = kind, model = model, core = core, cfg = cfg, conns = {}, lockout = {}, heldFor = {}, state = "Nest" }
	seeds[kind] = seed
	publish(seed)
	cfg.Parent = stateFolder
	nest.label.Text = KINDS[kind].name .. "\nWalk up to steal it!"
end

local STEP = 0.15
local bloomClock = 0
while true do
	local dt = task.wait(STEP)
	local now = os.clock()

	for _, plr in ipairs(Players:GetPlayers()) do -- the tracker points carriers to their own garden
		local index, bed = nil, nil
		if _G.GetPlayerGarden then index, bed = _G.GetPlayerGarden(plr) end
		local at = bed and bed.Position or nil
		if plr:GetAttribute("GardenPosition") ~= at then plr:SetAttribute("GardenPosition", at) end
	end

	for kind, nest in pairs(nests) do
		if not seeds[kind] then
			if now >= nest.readyAt then fillNest(kind, nest) else nest.label.Text = string.format("%s\nBack in %ds", KINDS[kind].name, math.ceil(nest.readyAt - now)) end
		elseif seeds[kind].state ~= "Nest" then
			nest.label.Text = KINDS[kind].name .. "\nStolen!"
		end
	end

	for kind, seed in pairs(table.clone(seeds)) do
		if seed.state == "Loose" or seed.state == "Nest" then
			local best, bd
			for _, plr in ipairs(Players:GetPlayers()) do
				local char, root = living(plr)
				if char and now >= (seed.lockout[plr] or 0) then
					local d = (root.Position - seed.core.Position).Magnitude
					if d <= (seed.state == "Nest" and NEST_RANGE or PICKUP_RANGE) and (not bd or d < bd) then best, bd = plr, d end
				end
			end
			if best then
				pickUp(seed, best)
			elseif seed.state == "Loose" and now > seed.looseUntil then
				WildSeedEvent:FireAllClients("Withered", kind)
				removeSeed(seed)
				if nests[kind] then nests[kind].readyAt = now + 3 end
			end
		elseif seed.carrier then
			local plr = seed.carrier
			local _, root, hum = living(plr)
			if not root or not plr.Parent then
				dropSeed(seed, seed.lastPos or Vector3.new(0, 28, 120))
			else
				seed.lastPos = root.Position
				local dry = onLand(root.Position)
				if dry and root.Position.Y - dry.Y < 6 then seed.lastDry = dry end
				seed.heldFor[plr] = (seed.heldFor[plr] or 0) + dt
				if hum.WalkSpeed > CARRY_SPEED then hum.WalkSpeed = CARRY_SPEED end
				local index, bed = nil, nil
				if _G.GetPlayerGarden then index, bed = _G.GetPlayerGarden(plr) end
				if bed then
					local d = (root.Position - bed.Position) * Vector3.new(1, 0, 1)
					if d.Magnitude <= PLANT_RANGE and math.abs(root.Position.Y - bed.Position.Y) < 14 then
						plantSeed(seed, plr, index, bed)
						continue
					end
				end
				-- nobody nearby to fight over it? send gnomes
				if now >= (seed.nextWave or 0) and not onGardens(root.Position) then
					seed.nextWave = now + GNOME_WAVE
					local rivals, count = false, 0
					for _, other in ipairs(Players:GetPlayers()) do
						local _, r = living(other)
						if other ~= plr and r and (r.Position - root.Position).Magnitude < 160 then rivals = true end
					end
					for _, g in pairs(gnomes) do if g.seed == seed then count += 1 end end
					if not rivals then
						for _ = 1, math.min(2, GNOME_MAX - count) do spawnGnome(seed, root.Position) end
					end
				end
			end
		end
		if seeds[kind] == seed then publish(seed) end
	end

	for _, g in pairs(table.clone(gnomes)) do stepGnome(g, now) end

	bloomClock += dt
	if bloomClock >= BLOOM_TICK then
		bloomClock = 0
		for plr, bloom in pairs(table.clone(blooms)) do
			bloom.left -= BLOOM_TICK
			if not plr.Parent or bloom.left <= 0 then
				bloom.model:Destroy()
				blooms[plr] = nil
			else
				addNectar(plr, BLOOM_PAY)
				bloom.label.Text = string.format("%s\n+%d every %ds, %d:%02d left", bloom.name, BLOOM_PAY, BLOOM_TICK, bloom.left // 60, bloom.left % 60)
			end
		end
	end
end
