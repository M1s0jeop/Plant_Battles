-- MapWeather: the weather changes the battlefield.
--   Rain      the river slowly climbs over the lowlands; bridges, lily pads and the island stay dry
--   Frostfall the river freezes: a fast flat road right through the map
--   Sunbeam   the river dries up and leaves pollen crystals on its bed
--   Twilight  bouncy mushrooms pop out of the ground
-- It also runs the lava, the tall grass and the plants you can use (Boom Cones launch you, Honeyfruit heals you).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Bloom = require(RS:WaitForChild("Bloom"))
local map = workspace:WaitForChild("Map")
local world = map:WaitForChild("WorldGeometry")
local water = map:WaitForChild("Water")
local sheet, sea, pads = water:WaitForChild("WaterSheet"), water:WaitForChild("Sea"), water:WaitForChild("LilyPads")
while not _G.Bloom do task.wait() end
local B = _G.Bloom
local assets = RS:WaitForChild("BasinAssets")

local NORMAL = 19.5
local LEVELS = { SunshowerRain = 22.35, GoldenSunbeam = 17.3 }
local RISE, FALL = 0.075, 0.13 -- studs per second

local level = NORMAL
local sheetDY, seaDY = sheet.Position.Y - NORMAL, sea.Position.Y - NORMAL
map:SetAttribute("WaterLevel", level)
map:SetAttribute("Frozen", false)

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { world }
local function ground(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -60, 0), groundParams)
	return hit and hit.Position.Y or 26
end

local function setLevel(y)
	level = y
	map:SetAttribute("WaterLevel", y)
	sheet.Position = Vector3.new(sheet.Position.X, y + sheetDY, sheet.Position.Z)
	sea.Position = Vector3.new(sea.Position.X, y + seaDY, sea.Position.Z)
	for _, p in ipairs(pads:GetChildren()) do
		local want = math.max(p:GetAttribute("Rest"), y + 0.05 + p:GetAttribute("Float"))
		if y < NORMAL then want = p:GetAttribute("Rest") end
		if math.abs(p.Position.Y - want) > 0.005 then p.Position = Vector3.new(p.Position.X, want, p.Position.Z) end
	end
end

------------------------------------------------------------ frozen river
local ice = Instance.new("Part")
ice.Name = "IceFloor"
ice.Size = Vector3.new(646, 1, 366)
ice.Anchored = true
ice.Color = Color3.fromRGB(186, 214, 226)
ice.Material = Enum.Material.SmoothPlastic
ice.Reflectance = 0.08
ice.Transparency = 1
ice.CanCollide, ice.CanQuery, ice.CanTouch, ice.CastShadow = false, false, false, false
ice.Position = Vector3.new(0, NORMAL - 0.05, -20)
ice.Parent = water

local function freeze()
	if map:GetAttribute("Frozen") then return end
	-- lift anyone standing in the river so the ice does not close over them
	for _, f in ipairs(B.fighters()) do
		local root = B.rootOf(f)
		if root and root.Position.Y < level + 3.2 and not Bloom.inHome(root.Position) then
			root.CFrame += Vector3.new(0, level + 3.6 - root.Position.Y, 0)
		end
	end
	ice.Position = Vector3.new(0, level - 0.05, -20)
	ice.CanCollide, ice.CanQuery = true, true
	TweenService:Create(ice, TweenInfo.new(1.6), { Transparency = 0.18 }):Play()
	map:SetAttribute("Frozen", true)
end
local function thaw()
	if not map:GetAttribute("Frozen") then return end
	map:SetAttribute("Frozen", false)
	ice.CanCollide, ice.CanQuery = false, false
	TweenService:Create(ice, TweenInfo.new(1), { Transparency = 1 }):Play()
end

------------------------------------------------------------ things that only exist in some weathers
local extras = Instance.new("Folder")
extras.Name = "WeatherExtras"
extras.Parent = map

local function piece(name, cf, scale, color, parent)
	local proto = assets[name]
	local p = proto:Clone()
	p.Size = proto.Size * scale
	p.CFrame = cf * CFrame.new(proto:GetAttribute("Offset") * scale)
	p.Color = color
	p.Parent = parent
	return p
end

local CRYSTALS = { { 0, 4 }, { 41, -14 }, { -41, -96 }, { 0, -114 }, { -58, -40 }, { 58, -70 }, { -96, 18 }, { -146, 42 }, { -190, 56 }, { -212, 36 }, { -230, 84 }, { 98, -110 }, { 152, -135 }, { 214, -140 }, { 262, -126 } }
local function growCrystals()
	for i, q in ipairs(CRYSTALS) do
		local cf = CFrame.new(q[1], ground(q[1], q[2]) - 0.2, q[2]) * CFrame.Angles(0, i, 0)
		local c = piece("crystal", cf, 0.75, Color3.fromRGB(255, 190, 60), extras)
		c.Name = "SunCrystal"
		c.Material = Enum.Material.Neon
		for k = 0, 1 do
			local at = cf.Position + Vector3.new(math.cos(i + k * 3.1) * 3.4, 1.9, math.sin(i + k * 3.1) * 3.4)
			B.dropOrb(cf.Position, at, 3, 80)
		end
	end
end

local SHROOMS = { { -60, 30 }, { 62, 22 }, { -26, 70 }, { 30, 74 }, { -60, -140 }, { 62, -140 }, { -128, -74 }, { 134, -48 }, { -206, -64 }, { 214, -56 }, { -206, -190 }, { 158, -196 }, { -140, 104 }, { 158, 92 }, { 0, -196 } }
local function growShrooms()
	for i, q in ipairs(SHROOMS) do
		local base = Vector3.new(q[1], ground(q[1], q[2]) - 0.1, q[2])
		local m = Instance.new("Model")
		m.Name = "BounceShroom"
		m:SetAttribute("Center", base)
		m.Parent = extras
		local cf = CFrame.new(base) * CFrame.Angles(0, i, 0) * CFrame.new(0, -1.9, 0)
		local color = i % 2 == 0 and Color3.fromRGB(214, 82, 190) or Color3.fromRGB(72, 170, 206)
		piece("mushStem", cf, 0.8, Color3.fromRGB(196, 180, 200), m)
		piece("mushCap", cf, 0.95, color, m).Name = "Cap"
		piece("mushSpots", cf, 0.95, Color3.fromRGB(236, 220, 255), m).Material = Enum.Material.Neon
	end
end

------------------------------------------------------------ react to the weather
local weather
local function onWeather()
	local id = RS:GetAttribute("CurrentWeather") or "Clear"
	if id == weather then return end
	weather = id
	extras:ClearAllChildren()
	if id ~= "Frostfall" then thaw() end
	if id == "Frostfall" then
		task.delay(7, function() if weather == "Frostfall" then freeze() end end)
	elseif id == "GoldenSunbeam" then
		task.delay(14, function() if weather == "GoldenSunbeam" then growCrystals() end end)
	elseif id == "TwilightBloom" then
		task.delay(2, function() if weather == "TwilightBloom" then growShrooms() end end)
	end
end
RS:GetAttributeChangedSignal("CurrentWeather"):Connect(onWeather)
onWeather()

task.spawn(function()
	while true do
		local dt = task.wait(0.2)
		if not map:GetAttribute("Frozen") then
			local want = LEVELS[weather] or NORMAL
			if math.abs(want - level) > 0.004 then
				setLevel(want > level and math.min(want, level + RISE * dt) or math.max(want, level - FALL * dt))
			end
		end
	end
end)

------------------------------------------------------------ lava
local lava = {}
for _, d in ipairs(world:GetDescendants()) do
	if d.Name == "Lava" and d:IsA("BasePart") then lava[#lava + 1] = { d.Position, d:GetAttribute("Radius") } end
end
task.spawn(function()
	while true do
		task.wait(0.5)
		for _, f in ipairs(B.fighters()) do
			local root, hum = B.rootOf(f)
			for _, l in ipairs(root and lava or {}) do
				local d = root.Position - l[1]
				if d.X * d.X + d.Z * d.Z < l[2] ^ 2 and d.Y < 4.4 then
					root.Parent:SetAttribute("NoCredit", os.clock())
					hum:TakeDamage(7)
				end
			end
		end
	end
end)

------------------------------------------------------------ tall grass hides you; attacking gives you away
local brush = {}
for _, m in ipairs(map:WaitForChild("Brush"):GetChildren()) do brush[#brush + 1] = { m.Name, m:GetAttribute("Center"), m:GetAttribute("Radius") } end
task.spawn(function()
	while true do
		task.wait(0.15)
		for _, f in ipairs(B.fighters()) do
			local root = B.rootOf(f)
			if root then
				local inside
				for _, b in ipairs(brush) do
					local d = root.Position - b[2]
					if d.X * d.X + d.Z * d.Z < (b[3] - 0.6) ^ 2 and d.Y < 7 then inside = b[1] break end
				end
				local char = root.Parent
				if char:GetAttribute("InBrush") ~= inside then char:SetAttribute("InBrush", inside) end
			end
		end
	end
end)
local function reveal(plr)
	local char = typeof(plr) == "Instance" and plr:IsA("Player") and plr.Character
	if char then char:SetAttribute("RevealUntil", workspace:GetServerTimeNow() + 2) end
end
local function hookRemote(r)
	if r:IsA("RemoteEvent") and r.Name ~= "MapPlant" then r.OnServerEvent:Connect(reveal) end
end
for _, r in ipairs(RS.Abilities:GetChildren()) do hookRemote(r) end
RS.Abilities.ChildAdded:Connect(hookRemote)

------------------------------------------------------------ plants you can use
local MapPlant = Instance.new("RemoteEvent")
MapPlant.Name = "MapPlant"
MapPlant.Parent = RS.Abilities
local plants = map:WaitForChild("MapPlants")
for _, m in ipairs(plants:GetChildren()) do m:SetAttribute("Ready", true) end

local function using(m, seconds)
	m:SetAttribute("Ready", false)
	task.delay(seconds, function() m:SetAttribute("Ready", true) end)
end
-- the player's own client starts the jump (it owns its character), this only checks and shares it
MapPlant.OnServerEvent:Connect(function(plr, m)
	local root = B.rootOf(plr)
	if root and typeof(m) == "Instance" and m.Parent == plants and m.Name == "BoomCone" and m:GetAttribute("Ready")
		and (root.Position - m:GetAttribute("Center")).Magnitude < 40 then
		using(m, 10)
		B.event:FireAllClients("Boom", m)
	end
end)
task.spawn(function()
	while true do
		task.wait(0.2)
		for _, m in ipairs(plants:GetChildren()) do
			if m.Name == "HoneyFruit" and m:GetAttribute("Ready") then
				for _, f in ipairs(B.fighters()) do
					local root, hum = B.rootOf(f)
					if root and hum.Health < hum.MaxHealth - 4 and (root.Position - m:GetAttribute("Center")).Magnitude < 6.5 then
						hum.Health = math.min(hum.MaxHealth, hum.Health + 40)
						using(m, 22)
						B.event:FireAllClients("Honey", m, root.Parent)
						break
					end
				end
			end
		end
	end
end)

print("MapWeather loaded")
