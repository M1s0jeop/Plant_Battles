-- BloomWorld: everything that moves in the basin, drawn on each player's own screen:
-- pollen, blooming characters, the Heartbloom petals, wading and ice, tall grass, launch cones, rivals and their attacks.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Bloom = require(RS:WaitForChild("Bloom"))
local UI = require(RS:WaitForChild("PlantUIKit"))
local Perf = require(RS:WaitForChild("Perf"))
local rgb, V3 = Color3.fromRGB, Vector3.new
local player = Players.LocalPlayer
local Remotes = RS:WaitForChild("Abilities")
local BloomEvent, MapPlant = Remotes:WaitForChild("BloomEvent"), Remotes:WaitForChild("MapPlant")
local state, assets = RS:WaitForChild("BloomState"), RS:WaitForChild("BasinAssets")
local map = workspace:WaitForChild("Map")
local world, water = map:WaitForChild("WorldGeometry"), map:WaitForChild("Water")
local pollenFolder = map:WaitForChild("Pollen")

local fx = Instance.new("Folder")
fx.Name = "BloomFX"
fx.Parent = workspace.CurrentCamera

local function ghost(p) p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false return p end
local function ball(size, color, pos, neon)
	local p = ghost(Instance.new("Part"))
	p.Shape = Enum.PartType.Ball
	p.Size, p.Color, p.Position = V3(size, size, size), color, pos
	p.Material = neon and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.Parent = fx
	return p
end
local function tween(p, t, props, style, dir) TweenService:Create(p, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props):Play() Debris:AddItem(p, t + 0.05) end
local function puff(pos, color, n, reach, size)
	n = Perf.n(n)
	for i = 1, n do
		local a = i / n * math.pi * 2
		local b = ball(size or 1.5, i % 2 == 0 and color or color:Lerp(rgb(255, 255, 255), 0.45), pos)
		tween(b, 0.5, { Position = pos + V3(math.cos(a) * reach, (i % 3) * reach * 0.3, math.sin(a) * reach), Size = V3(0.15, 0.15, 0.15) })
	end
end
local function ring(pos, radius, color, seconds, from)
	local p = ghost(assets.zoneRing:Clone())
	p.Color, p.Material = color, Enum.Material.Neon
	local k = radius / 10
	p.Size = assets.zoneRing.Size * V3((from or 0.1) * k, 1, (from or 0.1) * k)
	p.Position = pos
	p.Parent = fx
	tween(p, seconds, { Size = assets.zoneRing.Size * V3(k, 1, k), Transparency = 0.4 })
	return p
end
local function me()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = root and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then return root, hum, char end
end

-- how often something has to move: 1 every frame, 2 every other frame ... 0 not at all. Far away and behind you nobody sees the difference
local eyeAt, eyeLook = Vector3.zero, V3(0, 0, -1) -- the camera, read once in every frame
local function pace(at, near, reach)
	local d = at - eyeAt
	local m = d.Magnitude
	if m > reach * Perf.far then return 0 end
	if m > 35 and d:Dot(eyeLook) < m * 0.2 then return 4 end
	return m > near * Perf.far and 2 or 1
end

_G.BloomFX = { pace = pace, folder = fx, ghost = ghost, ball = ball, tween = tween, puff = puff, ring = ring, me = me } -- shared with CritterClient and HiveClient

------------------------------------------------------------ pollen on the ground
local orbs = {}
local function addOrb(p)
	if not p:IsA("BasePart") then return end
	orbs[p] = { at = p.Position, from = p:GetAttribute("From") or p.Position, born = os.clock(), spin = math.random() * 6 }
end
for _, p in ipairs(pollenFolder:GetChildren()) do addOrb(p) end
pollenFolder.ChildAdded:Connect(addOrb)
pollenFolder.ChildRemoved:Connect(function(p) orbs[p] = nil end)

------------------------------------------------------------ blooming: what you carry shows on your body
local worn = {} -- character -> pieces
local function clearWorn(char)
	local w = worn[char]
	if not w then return end
	for _, p in ipairs(w.parts) do p:Destroy() end
	if w.gui then w.gui:Destroy() end
	worn[char] = nil
end
local function wear(char, asset, to, cf, scale, color)
	local p = assets[asset]:Clone()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, false, true
	p.Size *= scale
	p.Color = color
	p.CFrame = to.CFrame * cf
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = to, p
	w.Parent = p
	p.Parent = fx
	return p
end
local function dress(char, n)
	local s, def = Bloom.stage(n)
	local w = worn[char]
	local rival = char:GetAttribute("RivalId")
	if not w or w.stage ~= s then
		clearWorn(char)
		if s == 0 then return end
		local root = char:FindFirstChild("HumanoidRootPart")
		if not root then return end
		w = { stage = s, parts = {}, color = def.color, orbit = {} }
		worn[char] = w
		if s >= 3 then w.parts[#w.parts + 1] = wear(char, "wings", root, CFrame.new(0, 0.7, rival and 1.1 or 0.75), s >= 5 and 1.35 or 1.05, def.color) end
		if s >= 4 then
			for i = 1, s >= 5 and 5 or 3 do local o = ball(0.42, def.color, root.Position, true) w.parts[#w.parts + 1] = o w.orbit[i] = o end
			local g = ghost(assets.zoneRing:Clone())
			g.Material, g.Color, g.Transparency = Enum.Material.Neon, def.color, 0.35
			g.Size = assets.zoneRing.Size * V3(0.42, 0.6, 0.42)
			g.Parent = fx
			w.parts[#w.parts + 1], w.halo = g, g
		end
		local bb = Instance.new("BillboardGui")
		bb.Size, bb.StudsOffsetWorldSpace, bb.MaxDistance, bb.LightInfluence = UDim2.fromOffset(74, 30), V3(0, rival and 5.2 or 4.6, 0), 130, 0
		bb.Adornee = root
		bb.ResetOnSpawn = false
		local f = Instance.new("Frame", bb)
		f.Size, f.BackgroundColor3, f.BorderSizePixel = UDim2.new(1, -6, 1, -6), def.color:Lerp(rgb(40, 30, 40), 0.35), 0
		f.Position = UDim2.fromOffset(3, 3)
		UI.addCorner(f, 11)
		UI.addStroke(f, 2.2, UI.Palette.Ink)
		UI.makeIcon(f, UI.Icons.plant_sunflower, UDim2.fromOffset(22, 22), UDim2.new(0, 14, 0.5, 0))
		local l = Instance.new("TextLabel", f)
		l.BackgroundTransparency, l.Font, l.TextSize, l.TextColor3 = 1, UI.FontDisplay, 18, rgb(255, 255, 255)
		l.Size, l.Position, l.ZIndex = UDim2.new(1, -30, 1, 0), UDim2.fromOffset(26, 0), 6
		UI.addTextStroke(l, 1.6, UI.Palette.Ink)
		bb.Enabled = char ~= player.Character
		bb.Parent = player.PlayerGui
		w.gui, w.text = bb, l
	end
	w.text.Text = tostring(n)
end

local rivals = {}
workspace.ChildAdded:Connect(function(m) task.defer(function() if m:GetAttribute("RivalId") then rivals[m] = true end end) end)
for _, m in ipairs(workspace:GetChildren()) do if m:GetAttribute("RivalId") then rivals[m] = true end end

------------------------------------------------------------ tall grass
local hidden = {}
local function setHidden(char, on)
	if (hidden[char] or false) == on then return end
	hidden[char] = on or nil
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") then d.LocalTransparencyModifier = on and 1 or 0
		elseif d:IsA("Decal") then d.LocalTransparencyModifier = on and 1 or 0 end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then hum.DisplayDistanceType = on and Enum.HumanoidDisplayDistanceType.None or Enum.HumanoidDisplayDistanceType.Viewer end
	local w = worn[char]
	if w then
		for _, p in ipairs(w.parts) do p.LocalTransparencyModifier = on and 1 or 0 end
		w.gui.Enabled = not on and char ~= player.Character
	end
end
local brushSeen
local function fadeBrush(name)
	if name == brushSeen then return end
	for _, q in ipairs({ { brushSeen, 0 }, { name, 0.55 } }) do
		local m = q[1] and map.Brush:FindFirstChild(q[1])
		for _, p in ipairs(m and m:GetChildren() or {}) do TweenService:Create(p, TweenInfo.new(0.25), { Transparency = q[2] }):Play() end
	end
	brushSeen = name
end

local beam
task.spawn(function()
	while true do
		task.wait(0.12)
		local seen = {}
		local _, _, mine = me()
		local myRoot = mine and mine.HumanoidRootPart
		local myGrass = mine and mine:GetAttribute("InBrush")
		fadeBrush(myGrass)
		local function look(char, n)
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = root and char:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then return end
			seen[char] = true
			dress(char, n)
			if char ~= mine then
				local grass = char:GetAttribute("InBrush")
				local hide = grass ~= nil and grass ~= myGrass and myRoot ~= nil and (myRoot.Position - root.Position).Magnitude > 12
					and (char:GetAttribute("RevealUntil") or 0) < workspace:GetServerTimeNow()
				setHidden(char, hide)
			end
		end
		for _, plr in ipairs(Players:GetPlayers()) do look(plr.Character, plr:GetAttribute("Pollen") or 0) end
		for m in pairs(rivals) do if m.Parent then look(m, m:GetAttribute("Pollen") or 0) else rivals[m] = nil end end
		for char in pairs(worn) do if not seen[char] then clearWorn(char) end end
		for char in pairs(hidden) do if not char.Parent then hidden[char] = nil end end

		-- a beam of light over the most wanted
		local wanted = state:GetAttribute("BountyId")
		local target
		for char in pairs(seen) do
			local plr = Players:GetPlayerFromCharacter(char)
			if wanted and (plr and plr.UserId or char:GetAttribute("RivalId")) == wanted and not hidden[char] then target = char end
		end
		if target and not beam then
			beam = ghost(Instance.new("Part"))
			beam.Shape, beam.Material, beam.Color, beam.Transparency = Enum.PartType.Cylinder, Enum.Material.Neon, rgb(255, 96, 90), 0.62
			beam.Size = V3(120, 1.3, 1.3)
			beam.Parent = fx
		elseif not target and beam then
			beam:Destroy()
			beam = nil
		end
		if beam then beam:SetAttribute("On", target.Name) beam.CFrame = CFrame.new(target.HumanoidRootPart.Position + V3(0, 64, 0)) * CFrame.Angles(0, 0, math.pi / 2) end
	end
end)

------------------------------------------------------------ rivals: hop, slap, throw, slam
local swing = {}
local limbs, turnNo = setmetatable({}, { __mode = "k" }), 0 -- the joints of every rival
RunService.PreSimulation:Connect(function()
	local t = os.clock()
	turnNo += 1
	for m in pairs(rivals) do
		local L = limbs[m]
		if not L or not L.waist.Parent or not L.neck.Parent or not L.feet[1] or not L.feet[-1] then
			local root = m:FindFirstChild("HumanoidRootPart")
			local body = m:FindFirstChild("Body")
			local waist, neck = root and root:FindFirstChild("Waist"), body and body:FindFirstChild("Neck")
			L = waist and neck and { root = root, waist = waist, neck = neck, id = m:GetAttribute("RivalId") or 0, feet = { [1] = root:FindFirstChild("FootL"), [-1] = root:FindFirstChild("FootR") } } or nil
			limbs[m] = L
		end
		local every = L and pace(L.root.Position, 110, 260) or 0
		if every > 0 and turnNo % every == 0 then
			local root, waist, neck = L.root, L.waist, L.neck
			local v = root.AssemblyLinearVelocity
			local moving = V3(v.X, 0, v.Z).Magnitude > 2
			local s = math.sin(t * 12 + L.id)
			local hit = math.max(0, 1 - (t - (swing[m] or -9)) * 3.2)
			waist.Transform = CFrame.new(0, moving and math.abs(s) * 0.45 or math.sin(t * 2.4) * 0.05, -hit * 0.9) * CFrame.Angles(-hit * 0.85, 0, moving and s * 0.2 or 0)
			neck.Transform = CFrame.Angles(hit * 0.5 + (moving and 0.1 or 0), 0, moving and -s * 0.16 or math.sin(t * 1.7) * 0.06)
			for side, foot in pairs(L.feet) do
				if foot.Parent then foot.Transform = moving and CFrame.new(0, math.max(0, s * side) * 0.7, -math.cos(t * 12) * side * 0.6) or CFrame.identity end
			end
		end
	end
end)

------------------------------------------------------------ the Heartbloom and the portal
local heart = world:WaitForChild("Heartbloom")
local petals, core = {}, heart:WaitForChild("Core")
for _, p in ipairs(heart:GetChildren()) do
	if p.Name == "Petal" then petals[#petals + 1] = { p = p, ring = p:GetAttribute("Ring"), base = p:GetAttribute("Base"), off = CFrame.new(p:GetAttribute("Offset")), clear = 0 } end
end
local openness, zone = 0, nil
local baseSheet = water:WaitForChild("WaterSheet")
local portal = world.ForgeTerrace:FindFirstChild("Portal")

local beat, waited, spun = 0, 0, 0
local LIFT = CFrame.Angles(0.35, 0, 0)
RunService.Heartbeat:Connect(function(dt)
	local t = os.clock()
	local eye = workspace.CurrentCamera.CFrame
	local cam, ahead = eye.Position, eye.LookVector
	eyeAt, eyeLook = cam, ahead
	beat += 1
	local list, places, n = {}, {}, 0
	for p, o in pairs(orbs) do
		local d = o.at - cam
		local m = d.Magnitude
		if m < 170 and (m < 80 or beat % 2 == 0) and (m < 25 or d:Dot(ahead) > m * 0.2 or t - o.born < 0.6) then
			local k = math.min((t - o.born) / 0.45, 1)
			local pos = k < 1 and o.from:Lerp(o.at, k) + V3(0, math.sin(k * math.pi) * 6, 0) or o.at
			n += 1
			list[n], places[n] = p, LIFT * CFrame.Angles(0, t * 2 + o.spin, 0) + pos + V3(0, math.sin(t * 2.6 + o.spin) * 0.28, 0)
		end
	end
	if n > 0 then workspace:BulkMoveTo(list, places, Enum.BulkMoveMode.FireCFrameChanged) end
	-- nothing of it in front of your own eyes in first person
	local own = player.Character and worn[player.Character]
	if own then
		local head = player.Character:FindFirstChild("Head")
		local inside = head ~= nil and (cam - head.Position).Magnitude < 1.5
		if inside ~= (own.inside or false) then
			own.inside = inside
			for _, p in ipairs(own.parts) do p.LocalTransparencyModifier = inside and 1 or 0 end
		end
	end
	for char, w in pairs(worn) do
		if w.halo and char.PrimaryPart then
			local at = char.PrimaryPart.Position
			w.halo.CFrame = CFrame.new(at - V3(0, 2.7, 0)) * CFrame.Angles(0, t * 1.2, 0)
			for i, o in ipairs(w.orbit) do
				local a = t * 2.2 + i / #w.orbit * math.pi * 2
				o.Position = at + V3(math.cos(a) * 2.7, math.sin(t * 3 + i) * 0.7 + 0.4, math.sin(a) * 2.7)
			end
		end
	end

	local phase = state:GetAttribute("Heart")
	local want = phase == "Open" and 1 or phase == "Opening" and 0.4 or 0
	openness += (want - openness) * math.min(1, dt * 1.1)
	local mine = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local close = mine ~= nil and (mine.Position - Bloom.HEART).Magnitude < 24 -- see-through while you fight under them
	waited += dt
	local every = math.abs(want - openness) > 0.01 and 1 or pace(Bloom.HEART, 130, 420) -- closed and calm it only breathes
	if every > 0 and beat % every == 0 then
		local parts, places = table.create(#petals), table.create(#petals)
		for i, q in ipairs(petals) do
			local up = -72 - q.ring * 5 + math.sin(t * 1.3 + i) * 1.6
			local down = q.ring == 1 and -40 or -54 -- opens like a cup, so the ring around it stays clear
			local clear = q.clear + ((close and 0.62 or 0) - q.clear) * math.min(1, waited * 6)
			if math.abs(clear - q.clear) > 0.0005 then q.clear = clear q.p.LocalTransparencyModifier = clear end
			parts[i], places[i] = q.p, q.base * CFrame.Angles(math.rad(up + (down - up) * openness), 0, 0) * q.off
		end
		workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		waited = 0
	end
	if phase ~= "Closed" and not zone then
		zone = ghost(assets.zoneRing:Clone())
		zone.Material = Enum.Material.Neon
		zone.Size = assets.zoneRing.Size * V3(Bloom.HEART_RADIUS / 10, 1.4, Bloom.HEART_RADIUS / 10)
		zone.Parent = fx
	elseif phase == "Closed" and zone then
		zone:Destroy()
		zone = nil
	end
	if zone then
		zone.CFrame = CFrame.new(Bloom.HEART + V3(0, 0.35 + math.sin(t * 3) * 0.1, 0)) * CFrame.Angles(0, t * 0.35, 0)
		zone.Color = state:GetAttribute("HeartHolderId") == player.UserId and rgb(110, 255, 130) or state:GetAttribute("HeartContested") and rgb(255, 80, 78) or rgb(255, 200, 90)
	end
	if portal then
		spun += dt
		local often = pace(portal.Position, 90, 260)
		if often > 0 and beat % often == 0 then portal.CFrame *= CFrame.Angles(0, 0, -spun * 0.7) spun = 0 end
	end
end)

------------------------------------------------------------ wading is slow, ice is fast
local splashAt, slide = 0, nil
local function underWater(root, hum) -- how far the feet are below the surface
	local level = map:GetAttribute("WaterLevel") or 19.5
	return level - (root.Position.Y - hum.HipHeight - root.Size.Y / 2), level
end
-- wading: the same as pushing a thumbstick only part of the way, so abilities and dashes keep their full speed
RunService:BindToRenderStep("BloomWade", Enum.RenderPriority.Input.Value + 5, function()
	local root, hum = me()
	if not root or map:GetAttribute("Frozen") or hum.FloorMaterial == Enum.Material.Air then return end
	local dir = hum.MoveDirection
	local under, level = underWater(root, hum)
	if dir.Magnitude < 0.05 or under < 0.7 or Bloom.inHome(root.Position) then return end
	hum:Move(dir.Unit * math.min(dir.Magnitude, 1 - math.clamp(under / 3.6, 0.25, 1) * 0.46))
	if os.clock() - splashAt > 0.22 then
		splashAt = os.clock()
		local at = V3(root.Position.X, level + 0.12, root.Position.Z)
		ring(at, 2.3, rgb(190, 226, 246), 0.45, 0.3)
		for _ = 1, 3 do
			local d = ball(0.5, rgb(190, 228, 250), at)
			tween(d, 0.4, { Position = at + V3(math.random(-20, 20) / 10, 1.6, math.random(-20, 20) / 10), Size = V3(0.1, 0.1, 0.1) })
		end
	end
end)
-- ice: faster, and you slide a little when you turn or stop
RunService.PreSimulation:Connect(function(dt)
	local root, hum = me()
	if not root or not map:GetAttribute("Frozen") or hum.FloorMaterial == Enum.Material.Air or root.Anchored or root:FindFirstChildWhichIsA("BodyMover") then slide = nil return end
	local v = root.AssemblyLinearVelocity
	local flat = v * V3(1, 0, 1)
	if math.abs(underWater(root, hum) + 0.45) > 0.7 or flat.Magnitude > 36 then slide = nil return end
	if not slide or (flat - slide).Magnitude > 16 then slide = flat end -- a hit or a wall changes your course
	slide = slide:Lerp(hum.MoveDirection * hum.WalkSpeed * 1.4, 1 - math.exp(-dt * 3.2))
	root.AssemblyLinearVelocity = V3(slide.X, v.Y, slide.Z)
end)

------------------------------------------------------------ launch cones, honeyfruit, bounce mushrooms
local plants = map:WaitForChild("MapPlants")
local lastLaunch = 0
local flight
local function launch(root, hum, up, dir, speed)
	lastLaunch = os.clock()
	hum:ChangeState(Enum.HumanoidStateType.Freefall)
	root.AssemblyLinearVelocity = dir * speed + V3(0, up, 0)
	flight = { v = dir * speed, speed = speed, at = os.clock() }
end
-- characters brake in the air on their own, so keep the speed up until landing (you can steer, and any ability takes over)
RunService.PreSimulation:Connect(function(dt)
	if not flight then return end
	local root, hum = me()
	local age = os.clock() - flight.at
	if not root or age > 2.4 or (age > 0.25 and hum.FloorMaterial ~= Enum.Material.Air) or root:FindFirstChildWhichIsA("BodyMover") then flight = nil return end
	local v = root.AssemblyLinearVelocity
	local flat = v * V3(1, 0, 1)
	if age > 0.12 and (flat.Magnitude < flight.v.Magnitude * 0.35 or (flat - flight.v).Magnitude > 32) then flight = nil return end -- a wall or a hit
	if hum.MoveDirection.Magnitude > 0.1 then flight.v = flight.v:Lerp(hum.MoveDirection * flight.speed, math.min(1, dt * 1.6)) end
	root.AssemblyLinearVelocity = V3(flight.v.X, v.Y, flight.v.Z)
end)
local function show(m)
	local ready = m:GetAttribute("Ready") ~= false
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and (m.Name == "BoomCone" or p.Name == "Fruit") then
			local size = p:GetAttribute("Full") or p.Size
			p:SetAttribute("Full", size)
			if ready then
				p.Transparency = 0
				p.Size = size * 0.2
				TweenService:Create(p, TweenInfo.new(0.7, Enum.EasingStyle.Back), { Size = size }):Play()
			else
				p.Transparency = 1
			end
		end
	end
end
for _, m in ipairs(plants:GetChildren()) do m:GetAttributeChangedSignal("Ready"):Connect(function() show(m) end) end

task.spawn(function()
	while true do
		task.wait(0.05)
		local root, hum = me()
		if root and os.clock() - lastLaunch > 0.7 then
			for _, m in ipairs(plants:GetChildren()) do
				if m.Name == "BoomCone" and m:GetAttribute("Ready") ~= false then
					local d = root.Position - m:GetAttribute("Center")
					if d.X * d.X + d.Z * d.Z < 14 and d.Y < 7 then
						local dir = hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection or root.CFrame.LookVector
						launch(root, hum, 98, dir, 60)
						MapPlant:FireServer(m)
						break
					end
				end
			end
			local extras = map:FindFirstChild("WeatherExtras")
			for _, m in ipairs(extras and extras:GetChildren() or {}) do
				if m.Name == "BounceShroom" and root.AssemblyLinearVelocity.Y < 12 then
					local d = root.Position - m:GetAttribute("Center")
					if d.X * d.X + d.Z * d.Z < 17 and d.Y < 9 then
						launch(root, hum, 108, hum.MoveDirection, 34)
						local cap = m:FindFirstChild("Cap")
						if cap then
							local size = cap:GetAttribute("Full") or cap.Size
							cap:SetAttribute("Full", size)
							cap.Size = size * V3(1.2, 0.5, 1.2)
							TweenService:Create(cap, TweenInfo.new(0.6, Enum.EasingStyle.Elastic), { Size = size }):Play()
							puff(cap.Position, cap.Color, 8, 8)
						end
						break
					end
				end
			end
		end
	end
end)

------------------------------------------------------------ effects sent by the server
local SHOW = {}
function SHOW.Pick(pos, char, amount, nectar)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or (pos - workspace.CurrentCamera.CFrame.Position).Magnitude > 160 then return end
	local b = ball(0.9 + math.min(amount, 10) * 0.06, nectar and rgb(255, 142, 22) or rgb(255, 206, 60), pos, true)
	local t0 = os.clock()
	local con
	con = RunService.Heartbeat:Connect(function()
		local k = (os.clock() - t0) / 0.22
		if k >= 1 or not root.Parent then con:Disconnect() b:Destroy() return end
		b.Position = pos:Lerp(root.Position, k * k) + V3(0, math.sin(k * math.pi) * 2.5, 0)
	end)
end
function SHOW.Banked(_, _, n, _, rarity, hive)
	local color = rarity == "Legendary" and rgb(255, 200, 60) or rarity == "Rare" and rgb(100, 190, 255) or rgb(130, 230, 100)
	ring(hive + V3(0, 0.8, 0), 16, color, 0.9)
	for i = 1, math.clamp(n, 8, 34) do
		local a = i * 2.4
		local b = ball(0.9, i % 3 == 0 and rgb(255, 255, 255) or color, hive + V3(0, 5, 0), true)
		tween(b, 0.7 + (i % 5) * 0.12, { Position = hive + V3(math.cos(a) * (6 + i % 7 * 2.4), 8 + i % 5 * 3, math.sin(a) * (6 + i % 7 * 2.4)), Size = V3(0.1, 0.1, 0.1) })
	end
end
function SHOW.Boom(m)
	local at = m:GetAttribute("Center")
	puff(at + V3(0, 2, 0), rgb(255, 140, 50), 14, 11, 2)
	ring(at + V3(0, 0.5, 0), 11, rgb(255, 180, 70), 0.4)
end
function SHOW.Honey(m, char)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then puff(root.Position, rgb(255, 170, 60), 10, 5, 0.9) end
end
function SHOW.HeartOpen()
	puff(Bloom.HEART + V3(0, 8, 0), rgb(255, 150, 180), 22, 26, 2.2)
	ring(Bloom.HEART + V3(0, 0.6, 0), 40, rgb(255, 150, 180), 1)
end
SHOW.HeartClosed = SHOW.HeartOpen
function SHOW.RivalSlap(m)
	swing[m] = os.clock()
	local root = m and m:FindFirstChild("HumanoidRootPart")
	if not root then return end
	for i = -3, 3 do
		local d = (root.CFrame * CFrame.Angles(0, i * 0.24, 0)).LookVector
		local b = ball(1.1 - math.abs(i) * 0.14, m.Petals.Color, root.Position + d * 3)
		tween(b, 0.24, { Position = root.Position + d * 6.4, Size = V3(0.1, 0.1, 0.1) })
	end
end
function SHOW.RivalShot(m, from, aim, t, color)
	swing[m] = os.clock()
	local b = ball(1.3, color, from, true)
	TweenService:Create(b, TweenInfo.new(t, Enum.EasingStyle.Linear), { Position = aim }):Play()
	task.delay(t, function() puff(aim, color, 7, 3.6, 0.9) b:Destroy() end)
end
function SHOW.RivalSlam(_, spot, t, color)
	local warn = ghost(assets.zoneRing:Clone()) -- shows where it will land
	warn.Color, warn.Material, warn.Transparency = rgb(255, 70, 60), Enum.Material.Neon, 0.15
	warn.Size = assets.zoneRing.Size * V3(0.8, 1, 0.8)
	warn.Position = spot + V3(0, 0.3, 0)
	warn.Parent = fx
	task.delay(t, function()
		warn:Destroy()
		ring(spot + V3(0, 0.4, 0), 9, color, 0.35, 0.4)
		puff(spot + V3(0, 0.6, 0), color, 14, 8, 1.7)
	end)
end
function SHOW.RivalSpawn(_, at, color) puff(at, color, 12, 6) end
function SHOW.RivalHome(_, at, color) puff(at, color, 12, 6) end
function SHOW.RivalDown(m, at, color)
	puff(at, color, 16, 9, 1.8)
	for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then TweenService:Create(p, TweenInfo.new(0.5), { Transparency = 1 }):Play() end end
end
BloomEvent.OnClientEvent:Connect(function(what, ...)
	local f = SHOW[what]
	if f then f(...) end
end)

------------------------------------------------------------ rolling melon stays on top of the river
local sea, floats = water:WaitForChild("Sea"), false
RunService.Heartbeat:Connect(function()
	local root = me()
	local rolling = root ~= nil and root:FindFirstChild("MelonVelocity") ~= nil and root.Position.Y > (map:GetAttribute("WaterLevel") or 19.5) + 0.8
	if rolling ~= floats then floats = rolling sea.CanCollide = rolling end
end)
