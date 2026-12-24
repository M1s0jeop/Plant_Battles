-- WildSeedClient: Wild Seed tracker and messages, area names, bounce mushrooms and the gnome waddle.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local UI = require(RS:WaitForChild("PlantUIKit"))
local P = UI.Palette
local player = Players.LocalPlayer
local WildSeedEvent = RS:WaitForChild("Abilities"):WaitForChild("WildSeedEvent")
local seedStates = RS:WaitForChild("WildSeeds")

local rgb = Color3.fromRGB

local gui = Instance.new("ScreenGui")
gui.Name = "WildSeedHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 6
gui.Parent = player:WaitForChild("PlayerGui")

local function label(parent, size, pos, maxText, color, stroke)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size, l.Position = size, pos
	l.Font = UI.FontDisplay
	l.TextScaled = true
	l.TextColor3 = color or P.White
	l.Text = ""
	l.Parent = parent
	Instance.new("UITextSizeConstraint", l).MaxTextSize = maxText
	if stroke then UI.addTextStroke(l, stroke, P.Ink) end
	return l
end

------------------------------------------------------------ tracker at the top
local pill = Instance.new("Frame")
pill.Name = "SeedTracker"
pill.AnchorPoint = Vector2.new(0.5, 0)
pill.Position = UDim2.new(0.5, 0, 0, 12)
pill.Size = UDim2.fromOffset(300, 52)
pill.BackgroundColor3 = P.BarkTop
pill.BorderSizePixel = 0
pill.Visible = false
pill.Parent = gui
UI.addCorner(pill, 16)
UI.addStroke(pill, 2.8, P.Ink)
UI.makeIcon(pill, UI.Icons.seed_drop, UDim2.fromOffset(44, 44), UDim2.new(0, 30, 0.5, 0))
local pillTitle = label(pill, UDim2.new(1, -68, 0, 25), UDim2.fromOffset(56, 4), 20, P.White, 2)
local pillSub = label(pill, UDim2.new(1, -68, 0, 17), UDim2.fromOffset(56, 29), 15, P.CreamTop, 1.4)
pillTitle.TextXAlignment, pillSub.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Left

local introUntil = os.clock() + 14

------------------------------------------------------------ message toasts
local toastToken = 0
local toast = Instance.new("Frame")
toast.Name = "SeedToast"
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 134)
toast.Size = UDim2.fromOffset(440, 46)
toast.BackgroundColor3 = P.GoldFace
toast.BorderSizePixel = 0
toast.Visible = false
toast.Parent = gui
UI.addCorner(toast, 14)
UI.addStroke(toast, 2.8, P.Ink)
local toastScale = Instance.new("UIScale", toast)
local toastText = label(toast, UDim2.new(1, -28, 1, -12), UDim2.fromOffset(14, 6), 19, P.White, 2)

local function say(text, color)
	toastToken += 1
	local mine = toastToken
	toast.BackgroundColor3 = color
	toastText.Text = text
	toast.Visible = true
	toastScale.Scale = 0.6
	TweenService:Create(toastScale, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(3.8, function()
		if toastToken == mine then toast.Visible = false end
	end)
end

local NAMES = { Ember = "Ember Seed", Frost = "Frost Seed", Meadow = "Meadow Seed", Moss = "Moss Seed", Sun = "Sun Seed", Golden = "Golden Seed" }
local PLACES = { Ember = "Ember Crater", Frost = "Frostpeak" }
WildSeedEvent.OnClientEvent:Connect(function(what, kind, a, b, c, d, e)
	local seed = NAMES[kind] or "Wild Seed"
	if what == "Appeared" then
		say((kind == "Ember" and "An " or "A ") .. seed .. " dropped at " .. (PLACES[kind] or "a nest") .. "!", P.GoldLip)
	elseif what == "PickedUp" or what == "Stolen" then
		if b == player.UserId then
			say("You have the " .. seed .. "! Carry it to your garden", P.EmeraldLip)
		else
			say(a .. (what == "Stolen" and " stole the " or " picked up the ") .. seed .. "!", P.CrimsonFace)
		end
	elseif what == "Dropped" then
		say(a .. " dropped the " .. seed .. "!", P.GoldLip)
	elseif what == "GnomeStole" then
		say("A gnome grabbed the " .. seed .. "! Stop it", P.CrimsonFace)
	elseif what == "Lost" then
		say("The gnome got away with the " .. seed, P.SlateLip)
	elseif what == "Withered" then
		say(PLACES[kind] and "The " .. seed .. " withered away" or "The " .. seed .. " rolled back to its nest", P.SlateLip)
	elseif what == "Planted" then
		if b == player.UserId then
			say(string.format("Planted! +%d Nectar and a %s seed", e, c), P.EmeraldLip)
		else
			say(a .. " planted the " .. seed, P.TealLip)
		end
	elseif what == "Consolation" then
		say("+" .. a .. " Nectar for carrying the " .. seed, P.TealLip)
	end
end)

RS.Abilities:WaitForChild("WaterWash").OnClientEvent:Connect(function(lostSeed)
	say(lostSeed and "Too deep! The seed stayed on shore" or "Too deep! Use Grapple, Onion, Banana or Melon", P.TealLip)
end)

------------------------------------------------------------ markers in the world
local markers = {}
local function marker(key)
	local m = markers[key]
	if m then return m end
	local anchor = Instance.new("Part")
	anchor.Name = "SeedMarker"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency, anchor.Size = 1, Vector3.one
	anchor.Parent = workspace.CurrentCamera
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(120, 74)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.ClipsDescendants = false
	bb.Adornee = anchor
	bb.ResetOnSpawn = false
	local disc = Instance.new("Frame")
	disc.AnchorPoint = Vector2.new(0.5, 0)
	disc.Position, disc.Size = UDim2.fromScale(0.5, 0), UDim2.fromOffset(40, 40)
	disc.BorderSizePixel = 0
	disc.Parent = bb
	UI.addCorner(disc, 20)
	UI.addStroke(disc, 2.8, P.Ink)
	UI.makeIcon(disc, UI.Icons.seed_drop, UDim2.fromOffset(30, 30))
	local l = label(bb, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 47), 17, P.White, 2)
	bb.Parent = gui
	m = { part = anchor, gui = bb, disc = disc, label = l }
	markers[key] = m
	return m
end

------------------------------------------------------------ area names
local AREAS = {
	{ "OLD FARMYARD", "Fighting is on!", rgb(255, 118, 108), 95, 20, 72 },
	{ "EMBER CRATER", "Malakor guards the Ember Seed", rgb(255, 150, 66), -150, -395, 108 },
	{ "FROSTPEAK", "The Colossus guards the Frost Seed", rgb(150, 220, 255), 226, -318, 160 },
	{ "MUSHROOM WOODS", "Steal the Moss Seed from its nest", rgb(206, 150, 255), -345, -20, 185 },
	{ "REED MARSH", "Toads and krugs", rgb(100, 230, 176), -235, 335, 104 },
	{ "LOST ISLAND", "Home of the Golden Seed", rgb(255, 224, 90), 650, 130, 84 },
	{ "SUNNY SHORE", "Steal the Sun Seed from its nest", rgb(255, 212, 104), 372, 60, 95 },
	{ "SUNNY SHORE", "Steal the Sun Seed from its nest", rgb(255, 212, 104), 356, 230, 95 },
}
local areaTitle = label(gui, UDim2.new(0, 520, 0, 52), UDim2.new(0.5, -260, 0, 236), 46, P.White, 3)
local areaSub = label(gui, UDim2.new(0, 520, 0, 26), UDim2.new(0.5, -260, 0, 288), 21, P.CreamTop, 2)
areaTitle.Visible, areaSub.Visible = false, false
local areaToken, currentArea = 0, "GARDENS"
local function showArea(title, sub, color)
	areaToken += 1
	local mine = areaToken
	areaTitle.Text, areaTitle.TextColor3, areaSub.Text = title, color, sub
	areaTitle.Visible, areaSub.Visible = true, true
	task.delay(2.4, function()
		if areaToken == mine then areaTitle.Visible, areaSub.Visible = false, false end
	end)
end
local function areaAt(p)
	if math.abs(p.X) < 138 and p.Z > 140 and p.Z < 370 and p.Y > 20 then return "GARDENS", "Safe zone", rgb(140, 232, 104) end
	for _, a in ipairs(AREAS) do
		if (p.X - a[4]) ^ 2 + (p.Z - a[5]) ^ 2 < a[6] ^ 2 and p.Y > 7 then return a[1], a[2], a[3] end
	end
end

------------------------------------------------------------ update loop
task.spawn(function()
	while true do
		task.wait(0.1)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local here = root and root.Position
		local used = {}
		-- the "claim a garden" banner sits at the very top until you own one
		-- and on narrow screens the weather pill reaches the middle
		local narrow = gui.AbsoluteSize.X < 820
		local top = not player:GetAttribute("GardenPosition") and 112 or (narrow and 104 or 12)
		pill.Position = UDim2.new(0.5, 0, 0, top)
		toast.Position = UDim2.new(0.5, 0, 0, math.max(134, top + 66))
		local best, nest
		for _, cfg in ipairs(seedStates:GetChildren()) do
			local pos = cfg:GetAttribute("Position")
			if pos and cfg:GetAttribute("State") == "Nest" then
				-- only the closest nest gets a marker; the island one shows once you are at the water
				local d = here and (pos - here).Magnitude or 0
				if (cfg.Name ~= "Golden" or (here and here.X > 330)) and (not nest or d < nest.dist) then nest = { cfg = cfg, pos = pos, dist = d } end
			elseif pos then
				local mine = cfg:GetAttribute("CarrierId") == player.UserId
				local color = cfg:GetAttribute("Color")
				local target, name = pos + Vector3.new(0, 7, 0), cfg:GetAttribute("Title")
				if mine then
					local home = player:GetAttribute("GardenPosition")
					target, name = home and home + Vector3.new(0, 12, 0) or Vector3.new(0, 44, 200), home and "HOME" or "PICK A GARDEN"
					color = P.EmeraldFace
				end
				local dist = here and math.floor((target - here).Magnitude / 1) or 0
				local m = marker(cfg.Name)
				used[cfg.Name] = true
				m.part.Position = target
				m.disc.BackgroundColor3 = color
				m.label.Text = name .. " " .. dist
				m.gui.Enabled = dist > 14
				if not best or mine then
					best = { cfg = cfg, mine = mine, dist = dist, color = color, home = player:GetAttribute("GardenPosition") }
				end
			end
		end
		if nest and not (best and best.mine) then
			local m = marker(nest.cfg.Name)
			used[nest.cfg.Name] = true
			m.part.Position = nest.pos + Vector3.new(0, 7, 0)
			m.disc.BackgroundColor3 = nest.cfg:GetAttribute("Color")
			m.label.Text = "STEAL " .. math.floor(nest.dist)
			m.gui.Enabled = nest.dist > 30
		end
		for key, m in pairs(markers) do
			if not used[key] then
				m.part:Destroy()
				m.gui:Destroy()
				markers[key] = nil
			end
		end

		if best then
			local title, who = best.cfg:GetAttribute("Title"), best.cfg:GetAttribute("CarrierName")
			pill.Visible = true
			pill.BackgroundColor3 = best.mine and P.EmeraldLip or (who ~= "" and P.CrimsonLip or P.BarkTop)
			if best.mine then
				pillTitle.Text = "Carry the " .. title .. " home"
				pillSub.Text = best.home and (best.dist .. " studs to your garden") or "Claim a free garden to plant it"
			elseif who ~= "" then
				pillTitle.Text = who .. " has it!"
				pillSub.Text = title .. ", " .. best.dist .. " studs away"
			else
				pillTitle.Text = title .. " is up for grabs"
				pillSub.Text = best.dist .. " studs away"
			end
		elseif os.clock() < introUntil then
			pill.Visible = true
			pill.BackgroundColor3 = P.BarkTop
			pillTitle.Text = "Steal a Wild Seed from a nest"
			pillSub.Text = "Then carry it home to your garden"
		elseif nest then
			pill.Visible = true
			pill.BackgroundColor3 = P.BarkTop
			pillTitle.Text = "Steal the " .. nest.cfg:GetAttribute("Title")
			pillSub.Text = math.floor(nest.dist) .. " studs away, carry it home"
		else
			pill.Visible = false
		end

		if here then
			local title, sub, color = areaAt(here)
			if title and title ~= currentArea then
				currentArea = title
				showArea(title, sub, color)
			end
		end
	end
end)

------------------------------------------------------------ bounce mushrooms
local lastBounce = 0
local function hookPad(pad)
	if not pad:IsA("BasePart") or pad.Name ~= "BouncePad" then return end
	pad.Touched:Connect(function(hit)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 or hit.Parent ~= char then return end
		if os.clock() - lastBounce < 0.5 or root.AssemblyLinearVelocity.Y > 30 then return end
		lastBounce = os.clock()
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X, pad:GetAttribute("Power") or 110, v.Z)
		local cap = pad.Parent:FindFirstChild("Cap")
		if cap then
			local size = cap:GetAttribute("BaseSize") or cap.Size
			cap:SetAttribute("BaseSize", size)
			cap.Size = Vector3.new(size.X * 1.2, size.Y * 0.55, size.Z * 1.2)
			TweenService:Create(cap, TweenInfo.new(0.6, Enum.EasingStyle.Elastic), { Size = size }):Play()
		end
		for i = 1, 7 do
			local a = i / 7 * math.pi * 2
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Ball
			p.Size = Vector3.one * 1.6
			p.Color = i % 2 == 0 and rgb(255, 250, 240) or rgb(255, 150, 140)
			p.Material = Enum.Material.SmoothPlastic
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Position = pad.Position + Vector3.new(0, 1, 0)
			p.Parent = workspace.CurrentCamera
			TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = p.Position + Vector3.new(math.cos(a) * 9, 3, math.sin(a) * 9), Size = Vector3.one * 0.2 }):Play()
			Debris:AddItem(p, 0.55)
		end
	end)
end
task.spawn(function()
	local pads = workspace:WaitForChild("Map"):WaitForChild("BouncePads", 30)
	if not pads then return end
	for _, d in ipairs(pads:GetDescendants()) do hookPad(d) end
	pads.DescendantAdded:Connect(hookPad)
end)

------------------------------------------------------------ windmill, and melons that float
task.spawn(function()
	local map = workspace:WaitForChild("Map")
	local water = map:WaitForChild("Water")
	local world = map:WaitForChild("WorldGeometry")
	local floats = false
	RunService.Heartbeat:Connect(function(dt)
		local blades = world:FindFirstChild("WindmillBlades")
		if blades and blades.PrimaryPart then blades:PivotTo(blades:GetPivot() * CFrame.Angles(dt * 0.7, 0, 0)) end
		-- Rolling Melon rolls on top of the sea; only this player's own copy of the water turns solid
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local rolling = root ~= nil and root:FindFirstChild("MelonVelocity") ~= nil and root.Position.Y > 9
		if rolling ~= floats then
			floats = rolling
			for _, p in ipairs(water:GetChildren()) do if p.Name == "Sea" then p.CanCollide = rolling end end
		end
	end)
end)

------------------------------------------------------------ gnome waddle, seed wobble
RunService.PreSimulation:Connect(function()
	local map = workspace:FindFirstChild("Map")
	local mobs = map and map:FindFirstChild("ActiveMobs")
	if not mobs then return end
	local t = os.clock()
	for _, m in ipairs(mobs:GetChildren()) do
		if m:GetAttribute("RivalGnome") then
			local root = m:FindFirstChild("HumanoidRootPart")
			local joint = root and root:FindFirstChild("Waddle")
			if joint then
				local moving = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 2
				local swing = m:GetAttribute("Swing")
				if swing ~= joint:GetAttribute("Seen") then
					joint:SetAttribute("Seen", swing)
					joint:SetAttribute("At", t)
				end
				local lunge = math.max(0, 1 - (t - (joint:GetAttribute("At") or -9)) * 3)
				local s = math.sin(t * 13)
				joint.Transform = CFrame.new(0, moving and math.abs(s) * 0.5 or 0, -lunge * 1.4) * CFrame.Angles(-lunge * 0.8, 0, moving and s * 0.22 or 0)
			end
		end
	end
end)
