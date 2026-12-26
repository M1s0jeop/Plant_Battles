-- BloomHUD: pollen meter with live seed odds, Heartbloom timer, kill feed, messages, area names and markers.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = require(RS:WaitForChild("PlantUIKit"))
local Bloom = require(RS:WaitForChild("Bloom"))
local P = UI.Palette
local rgb = Color3.fromRGB
local player = Players.LocalPlayer
local BloomEvent = RS:WaitForChild("Abilities"):WaitForChild("BloomEvent")
local state = RS:WaitForChild("BloomState")
local Eggs = require(RS:WaitForChild("WeaponRules")).Eggs
local eggFolder = workspace:WaitForChild("Map"):WaitForChild("WeaponEggs") -- EggDrops
local hives = workspace:WaitForChild("Map"):WaitForChild("Hives")
local rush = workspace:WaitForChild("Map"):WaitForChild("MobRush") -- MobRush
local CRITTER = require(RS:WaitForChild("Quests")).CRITTER_ICONS

local RARITY = { Common = P.EmeraldFace, Rare = P.SkyFace, Legendary = P.GoldFace }

local gui = Instance.new("ScreenGui")
gui.Name = "BloomHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 6
gui.Parent = player:WaitForChild("PlayerGui")

local Keys = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- phone or not, and how big its screen is
local fit = Instance.new("Frame") -- everything but the markers: a little smaller on a phone
fit.Name, fit.BackgroundTransparency, fit.Size = "Fit", 1, UDim2.fromScale(1, 1)
fit.Parent = gui
local Drawer = require(game:GetService("ReplicatedStorage"):WaitForChild("Drawer")) -- the buttons can be pushed off the screen
local fitScale = Instance.new("UIScale", fit)
local small -- how small, on a phone
local function resize()
	small = Keys.touch() and 0.58 * Keys.screen() or nil
	fitScale.Scale, fit.Size = small or 1, UDim2.fromScale(1 / (small or 1), 1 / (small or 1))
end
Keys.Changed:Connect(resize)
resize()

local function label(parent, size, pos, maxText, color, stroke, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size, l.Position = size, pos
	l.Font = UI.FontDisplay
	l.TextScaled = true
	l.TextColor3 = color or P.White
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	l.Text = ""
	l.Parent = parent
	Instance.new("UITextSizeConstraint", l).MaxTextSize = maxText
	if stroke then UI.addTextStroke(l, stroke, P.Ink) end
	return l
end
local function box(parent, size, pos, color, radius, anchor)
	local f = Instance.new("Frame")
	f.Size, f.Position, f.BackgroundColor3, f.BorderSizePixel = size, pos, color, 0
	f.AnchorPoint = anchor or Vector2.zero
	f.Parent = parent
	UI.addCorner(f, radius)
	return f
end
local LEFT = Enum.TextXAlignment.Left

------------------------------------------------------------ messages
-- Few words, only as wide as they are, and never two at once: below the row of bars on a phone, in the upper right corner on a PC.
-- The garden and the weather talk through it as well. Nothing may stand in the middle of the screen
local toast = box(fit, UDim2.fromOffset(200, 36), UDim2.new(), P.GoldLip, 14, Vector2.new(1, 0))
toast.Name = "BloomToast"
toast.Visible = false
UI.addStroke(toast, 2.8, P.Ink)
local toastScale = Instance.new("UIScale", toast)
local toastText = label(toast, UDim2.new(1, -28, 1, -12), UDim2.fromOffset(14, 6), 20, P.White, 2)
local function early() return (player:GetAttribute("PipStep") or 10) < 10 end -- the first chapter: Pip shows the way, the big arena can wait
local alerts, talking = {}, false
local function tell(text, color, seconds)
	for _, a in ipairs(alerts) do if a[1] == text then return end end
	if alerts[2] then table.remove(alerts, 1) end
	alerts[#alerts + 1] = { text, color, seconds or 2.2 }
	if talking then return end
	talking = true
	task.spawn(function()
		while alerts[1] do
			local a = table.remove(alerts, 1)
			local wide = game:GetService("TextService"):GetTextSize(a[1], 20, UI.FontDisplay, Vector2.new(2000, 40)).X
			toast.Size = UDim2.fromOffset(math.min(wide + 34, 470), 36)
			toast.BackgroundColor3, toastText.Text, toast.Visible = a[2], a[1], true
			toastScale.Scale = 0.6
			TweenService:Create(toastScale, TweenInfo.new(0.24, Enum.EasingStyle.Back), { Scale = small and 1 or 0.85 }):Play()
			local t = 0
			repeat t += task.wait(0.1) until t >= (alerts[1] and math.min(1.2, a[3]) or a[3])
			toast.Visible = false
		end
		talking = false
	end)
end
_G.Say = tell
local function say(text, color, always) -- always: also in the first chapter
	if always or not early() then tell(text, color) end
end

------------------------------------------------------------ pollen and Heartbloom: two small counters, behind the gold on a phone, below the weather on a PC
local function counter(name, image)
	local f = box(gui, UDim2.fromOffset(96, 42), UDim2.new(), P.ForestWell, 14)
	f.Name, f.Visible = name, false
	UI.addStroke(f, 3, P.Ink)
	local s = Instance.new("UIScale", f)
	UI.makeIcon(f, image, UDim2.fromOffset(46, 46), UDim2.new(0, 20, 0.5, 0))
	local l = label(f, UDim2.new(1, -50, 0, 28), UDim2.fromOffset(46, 5), 22, P.White, 2, LEFT)
	return f, s, l
end
local mini, miniScale, miniText = counter("PollenCount", UI.Icons.plant_sunflower)
local miniBar = box(mini, UDim2.new(1, -54, 0, 5), UDim2.new(0, 45, 1, -9), P.BarkLip, 3)
local miniFill = box(miniBar, UDim2.fromScale(0, 1), UDim2.new(), P.GoldFace, 3)
local heartMini, heartScale, heartText = counter("HeartCount", UI.Icons.heart)
local rushMini, rushScale, rushText = counter("RushCount", UI.Icons.mob_hound) -- how many are left of this wave, or the health of the giant
rushMini.Size = UDim2.fromOffset(112, 42)
local miniBump = 1
-- the details, only while the mouse is on a counter
local tip = box(gui, UDim2.fromOffset(200, 28), UDim2.new(), P.ForestWell, 9, Vector2.new(1, 0))
tip.Name, tip.Visible = "Details", false
UI.addStroke(tip, 2.2, P.Ink)
local tipText = label(tip, UDim2.new(1, -20, 1, -10), UDim2.fromOffset(10, 5), 15, P.White, 1.5)
tipText.RichText = true
local over -- "pollen" or "heart"
for f, what in pairs({ [mini] = "pollen", [heartMini] = "heart", [rushMini] = "rush" }) do
	f.MouseEnter:Connect(function() over = not small and what or nil end)
	f.MouseLeave:Connect(function() if over == what then over = nil end end)
end
local function near(pos, reach)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root and (root.Position - pos).Magnitude < reach
end

-- small "+10" numbers next to the counter
local function pop(text, color)
	local at = mini.Position
	local l = label(gui, UDim2.fromOffset(120, 20), small and at + UDim2.fromOffset(0, 42 * miniScale.Scale + 2) or at + UDim2.fromOffset(-128, 7), 15, color, 1.8, small and LEFT or Enum.TextXAlignment.Right)
	l.Text = text
	task.delay(0.8, function() TweenService:Create(l, TweenInfo.new(0.3), { TextTransparency = 1 }):Play() end)
	task.delay(1.15, function() l:Destroy() end)
	miniBump = 1.14
end

------------------------------------------------------------ kill feed, under the weather
local feed = Instance.new("Frame")
feed.Name = "KillFeed"
feed.BackgroundTransparency = 1
feed.AnchorPoint = Vector2.new(1, 0)
feed.Position = UDim2.new(1, -16, 0, 150)
feed.Size = UDim2.fromOffset(280, 130)
feed.Parent = fit
local list = Instance.new("UIListLayout", feed)
list.Padding = UDim.new(0, 5)
list.HorizontalAlignment = Enum.HorizontalAlignment.Right
local feedN = 0
local function feedLine(text, color)
	if early() then return end
	feedN += 1
	local f = box(feed, UDim2.fromOffset(0, 26), UDim2.new(), color, 9)
	f.LayoutOrder = -feedN
	f.AutomaticSize = Enum.AutomaticSize.X
	UI.addStroke(f, 2, P.Ink)
	Instance.new("UIPadding", f).PaddingLeft = UDim.new(0, 10)
	f.UIPadding.PaddingRight = UDim.new(0, 10)
	local l = Instance.new("TextLabel", f)
	l.BackgroundTransparency, l.Font, l.TextSize, l.TextColor3, l.Text = 1, UI.FontDisplay, 15, P.White, text
	l.Size, l.AutomaticSize = UDim2.new(0, 0, 1, 0), Enum.AutomaticSize.X
	UI.addTextStroke(l, 1.5, P.Ink)
	local lines = {}
	for _, c in ipairs(feed:GetChildren()) do if c:IsA("Frame") then lines[#lines + 1] = c end end
	table.sort(lines, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
	for i = small and 2 or 3, #lines do lines[i]:Destroy() end -- a third line would lie on the buttons of a phone
	task.delay(4, function() if f.Parent then f:Destroy() end end)
end

------------------------------------------------------------ the seed pack you got for banking
local function showCard(nectar, rarity)
	tell((rarity and rarity .. " pack!  +" or "+") .. nectar .. " gold", rarity == "Legendary" and P.GoldLip or rarity == "Rare" and P.SkyLip or P.EmeraldLip, 2.6)
end

-- weapon eggs out in the world. who, id: whom it is about, at: where
local function eggNews(what, kind, who, id, at)
	local E = Eggs[kind]
	local mine, name = id == player.UserId, E.name
	if what == "sky" then say("An egg falls from the sky!", E.lip)
	elseif what == "boss" then if near(at, 260) then say("It dropped a " .. name .. "!", E.lip) else feedLine("A boss dropped a " .. name, E.lip) end
	elseif what == "landed" then if near(at, 200) then say("Grab the " .. name .. "!", E.lip) else feedLine("The " .. name .. " has landed", E.lip) end
	elseif what == "taken" then
		if mine then tell(player:GetAttribute("GardenPosition") and "Bring it to your garden!" or "Claim a garden for it!", E.lip, 3.2) else feedLine(who .. " has a " .. name, E.lip) end
	elseif what == "lost" then
		if mine then tell("You lost the egg!", P.CrimsonLip) elseif near(at, 130) then say("Grab the " .. name .. "!", E.lip) else feedLine(who .. " lost the " .. name, E.lip) end
	elseif what == "home" then
		if not mine then feedLine(who .. " brought home a " .. name, E.lip) end
	elseif what == "gone" and near(at, 130) then feedLine("The egg is gone", P.SlateLip) end
end

-- a mob rush. a: what it is about (see MobRush)
local function rushNews(what, a, b, c)
	if what == "soon" then say("Mob rush: " .. a .. "!", P.CrimsonLip)
	elseif what == "wave" and near(b, 95) then say(a == 1 and "Here they come!" or "Wave " .. a .. " of 3", P.CrimsonLip, true)
	elseif what == "giant" then if near(b, 130) then say(a .. " is coming!", P.CrimsonLip, true) else feedLine(a .. " has come out", P.CrimsonLip) end
	elseif what == "paid" then
		tell("Rush over: " .. c .. " beaten!", P.CrimsonLip, 1.8)
		tell("+" .. a .. " nectar" .. (b and "  and a " .. b .. " pack!" or ""), b == "Legendary" and P.GoldLip or b == "Rare" and P.SkyLip or P.EmeraldLip, 2.8)
	elseif what == "over" and not player:GetAttribute("RushKills") then feedLine(a and "The rush was beaten" or "The mob rush is over", P.SlateLip) end
end

local WHY = { Kill = "KILL", Bounty = "BOUNTY!", Heart = "" }
BloomEvent.OnClientEvent:Connect(function(what, a, b, c, d, e, f, g)
	if what == "Got" then
		pop("+" .. a .. (WHY[b] and WHY[b] ~= "" and " " .. WHY[b] or ""), b == "Bounty" and P.CrimsonFace or P.GoldFace)
		if c then
			local s = Bloom.STAGES[c]
			say(string.upper(s.name) .. "!", s.color:Lerp(P.Ink, 0.25), true)
		end
	elseif what == "Egg" then eggNews(a, b, c, d, e)
	elseif what == "Rush" then rushNews(a, b, c, d)
	elseif what == "Kill" then
		local mine, me = b == player.UserId, d == player.UserId
		feedLine(a .. "  beat  " .. c, mine and P.EmeraldLip or me and P.CrimsonLip or P.SlateLip)
		if me then say(e > 0 and ("You dropped " .. e .. " pollen") or (a .. " beat you"), P.CrimsonLip, e > 0) end
		if mine and e >= 15 then say("Grab " .. e .. " pollen!", P.GoldLip, true) end
	elseif what == "Banked" then
		if b == player.UserId then showCard(d, e)
		elseif c >= 25 then feedLine(a .. " banked " .. c .. (e and (": " .. e .. " pack") or ""), P.TealLip) end
	elseif what == "HiveMoved" then
		if (player:GetAttribute("Pollen") or 0) >= Bloom.POUR_MIN then say(Bloom.HIVES[b] .. " hive woke up", P.GoldLip)
		else feedLine(Bloom.HIVES[b] .. " hive woke up", P.GoldLip) end
	elseif what == "Stolen" then say("Thief! -" .. a .. " pollen", P.CrimsonLip, true)
	elseif what == "Wanted" then
		if b == player.UserId then say("You are hunted!", P.CrimsonLip, true)
		else feedLine(a .. " is wanted  " .. c .. " pollen", P.CrimsonLip) end
	elseif what == "HeartOpening" then say("Heartbloom opens!", P.BerryLip)
	elseif (what == "HeartOpen" or what == "HeartClosed") and not near(Bloom.HEART, 160) then feedLine(what == "HeartOpen" and "Heartbloom is open" or "The Heartbloom burst", P.BerryLip) -- far away it is only news
	elseif what == "HeartOpen" then say("Stand in the ring alone", P.BerryLip)
	elseif what == "HeartClosed" then say("Pollen everywhere!", P.GoldLip)
	elseif what == "BossDown" then say(a .. " is down!", P.GoldLip)
	elseif what == "Honey" and b == player.Character then pop("+40 HP", P.EmeraldFace) end
end)

------------------------------------------------------------ markers: over the place itself, or at the edge of the screen when you look the other way
local markers = {}
local function marker(key)
	local m = markers[key]
	if m then return m end
	local f = Instance.new("Frame")
	f.Name = "BloomMarker"
	f.BackgroundTransparency, f.Size, f.AnchorPoint, f.Visible = 1, UDim2.fromOffset(150, 74), Vector2.new(0.5, 0.3), false
	local disc = box(f, UDim2.fromOffset(40, 40), UDim2.fromScale(0.5, 0), P.GoldFace, 20, Vector2.new(0.5, 0))
	UI.addStroke(disc, 2.8, P.Ink)
	local ic = UI.makeIcon(disc, UI.Icons.seed_drop, UDim2.fromOffset(30, 30))
	local l = label(f, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 46), 16, P.White, 2)
	Instance.new("UIScale", f).Scale = small and 0.72 * Keys.screen() or 0.85
	f.Parent = gui
	m = { frame = f, pos = Vector3.zero, on = false, disc = disc, icon = ic, label = l }
	markers[key] = m
	return m
end
local questMark
game:GetService("RunService").RenderStepped:Connect(function()
	local cam, size = workspace.CurrentCamera, gui.AbsoluteSize
	local from, to = Vector2.new(130, 96), size - Vector2.new(80, 205) -- the part of the screen without buttons
	if small then
		local k = Keys.screen()
		from, to = Vector2.new(150, 128) * k, size - Vector2.new(350, 130) * k
	end
	local mid, half = (from + to) / 2, (to - from) / 2
	local taken = {} -- markers that meet in one spot stand next to each other
	questMark = questMark and questMark.Parent and questMark or gui.Parent:FindFirstChild("QuestMark", true)
	local quest = questMark
	if quest and quest.Visible then taken[1] = quest.Position end
	for _, m in pairs(markers) do
		m.frame.Visible = m.on
		if m.on then
			local v = cam:WorldToViewportPoint(m.pos)
			local d = Vector2.new(v.X, v.Y) - mid
			if v.Z < 0 then d = -d.Unit * 5000 end
			local over = math.max(math.abs(d.X) / half.X, math.abs(d.Y) / half.Y, 1)
			local x, y = mid.X + d.X / over, mid.Y + d.Y / over
			local rail = player:GetAttribute("QuestRailY") -- the quest card on the right: go above it
			if small or Drawer.closed("Right") then rail = nil end
			if not small and x > size.X - 330 and y < feed.Position.Y.Offset + 60 then y = feed.Position.Y.Offset + 60 end -- below the messages in the corner
			if rail and x > size.X - 390 and math.abs(y - rail) < 86 then y = rail - 86 end
			if rail and x > size.X - 160 and y > rail - 200 and y < rail then x = size.X - 160 end -- and next to the two buttons above it
			do
				local w, tries = small and 46 * Keys.screen() or 62, 0
				local side = x > mid.X and -1 or 1
				local i = 1
				while i <= #taken and tries < 6 do
					local o = taken[i]
					if math.abs(o.X.Offset - x) < w - 1 and math.abs(o.Y.Offset - y) < w * 0.6 then x, i, tries = o.X.Offset + side * w, 1, tries + 1 else i += 1 end
				end
				taken[#taken + 1] = UDim2.fromOffset(x, y)
			end
			m.frame.Position = UDim2.fromOffset(x, y)
		end
	end
end)

local function modelById(id)
	local plr = Players:GetPlayerByUserId(id)
	if plr then return plr.Character end
	for _, m in ipairs(workspace:GetChildren()) do if m:GetAttribute("RivalId") == id then return m end end
end

local wasPouring = false
local currentArea = "GARDENS"
local function areaAt(p)
	if Bloom.inHome(p) then return "GARDENS", "Safe zone. Plant your seeds here", rgb(150, 236, 112) end
	for _, a in ipairs(Bloom.AREAS) do if (p.X - a[4]) ^ 2 + (p.Z - a[5]) ^ 2 < a[6] ^ 2 then return a[1], a[2], a[3] end end
end
local function oddsText(tier)
	local t = {}
	for _, r in ipairs({ "Legendary", "Rare", "Common" }) do
		local v = tier.odds[r]
		if v > 0 then t[#t + 1] = string.format('<font color="#%s">%s %d%%</font>', RARITY[r]:Lerp(P.White, 0.25):ToHex(), r, math.floor(v * 100 + 0.5)) end
	end
	return table.concat(t, "  ")
end

task.spawn(function() -- the server could not load the garden: nothing is lost, but this visit is not kept
	while true do
		if player:GetAttribute("SaveOff") then
			tell("Garden not loaded. Please rejoin", P.CrimsonLip, 5)
			task.wait(45)
		end
		task.wait(1)
	end
end)

while true do
	task.wait(0.1)
	local n = player:GetAttribute("Pollen") or 0
	local _, stage = Bloom.stage(n)
	local _, tier, nextTier = Bloom.tier(n)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local here = root and root.Position
	local home = player:GetAttribute("GardenPosition")

	local hud = gui.Parent:FindFirstChild("NatureHUD")
	local bars = hud and hud.Enabled and hud:FindFirstChild("Currencies")
	local seeds = bars and bars:FindFirstChild("Seeds")
	mini.Visible = seeds ~= nil and n > 0
	local raid, raidAt = rush:GetAttribute("State"), rush:GetAttribute("At")
	rushMini.Visible = seeds ~= nil and (raid == "Fight" or raid == "Giant") and raidAt ~= nil and near(raidAt, 95) or false
	heartMini.Visible = seeds ~= nil and state:GetAttribute("Heart") ~= "Closed" and not early() and not rushMini.Visible
	local second = rushMini.Visible and rushMini or heartMini -- they share one place
	miniBump = 1 + (miniBump - 1) * 0.6
	if small then -- in one row with the gold
		local k = 0.66 * Keys.screen()
		miniScale.Scale, heartScale.Scale, rushScale.Scale = k * miniBump, k, k
		if seeds then
			local x, y = seeds.AbsolutePosition.X - gui.AbsolutePosition.X + 96 * k + 8 * k, seeds.AbsolutePosition.Y - gui.AbsolutePosition.Y
			mini.Position, heartMini.Position = UDim2.fromOffset(x, y), UDim2.fromOffset(mini.Visible and x + 104 * k or x, y)
			rushMini.Position = heartMini.Position
		end
		local pip, planting, claim = player:GetAttribute("PipStep"), gui.Parent:FindFirstChild("PlaceHint"), gui.Parent:FindFirstChild("ClaimHint")
		local garden = planting and planting.Enabled or claim and claim.Enabled -- the garden says something in the same place
		toast.AnchorPoint = Vector2.new(0.5, 0)
		toast.Position = UDim2.new(0.5, 57, 0, pip and 212 or garden and 178 or 104) -- between the buttons on the left and on the right
		feed.Position = UDim2.new(1, -16, 0, 268)
	else -- in the corner below the weather: first the counters, then a message, then the news
		local y, right = 68, gui.AbsoluteSize.X - 16
		local sky = gui.Parent:FindFirstChild("WeatherHUDGui")
		for _, name in ipairs({ "WeatherPill", "DevCycleWeatherBtn" }) do
			local o = sky and sky.Enabled and sky:FindFirstChild(name)
			if o and o.Visible then y = math.max(y, o.AbsolutePosition.Y - gui.AbsolutePosition.Y + o.AbsoluteSize.Y + 10) end
		end
		miniScale.Scale, heartScale.Scale, rushScale.Scale = 0.8 * miniBump, 0.8, 0.8
		mini.Position, heartMini.Position = UDim2.fromOffset(right - 77, y), UDim2.fromOffset(mini.Visible and right - 162 or right - 77, y)
		rushMini.Position = heartMini.Position - UDim2.fromOffset(13, 0)
		tip.Position = UDim2.fromOffset(math.min(mini.Visible and right - 77 or right, second.Visible and second.Position.X.Offset or right) - 8, y + 3)
		if mini.Visible or second.Visible then y += 42 end
		toast.AnchorPoint, toast.Position = Vector2.new(1, 0), UDim2.new(1, -16, 0, y)
		if talking then y += 38 end
		local rail = not Drawer.closed("Right") and player:GetAttribute("QuestRailY")
		feed.Position = UDim2.new(1, -16, 0, rail and y + 62 > rail - 165 and rail + 46 or y) -- no room above the buttons on the right: below them
	end

	miniText.Text = tostring(n)
	local prev = tier and tier.at or 0
	local goal = nextTier and nextTier.at or 100
	miniFill.Size = UDim2.fromScale(nextTier and math.clamp((n - prev) / (goal - prev), 0, 1) or 1, 1)
	miniFill.BackgroundColor3 = stage and stage.color or P.GoldFace
	local poured = player:GetAttribute("Pour")
	if poured then miniFill.Size, miniFill.BackgroundColor3 = UDim2.fromScale(poured, 1), P.EmeraldFace end
	mini.BackgroundColor3 = poured and P.EmeraldLip or P.ForestWell
	if poured and not wasPouring then say("Stay in the ring", P.EmeraldLip) end
	wasPouring = poured ~= nil

	-- Heartbloom
	local heart = state:GetAttribute("Heart")
	local left = math.max(0, math.ceil((state:GetAttribute("HeartNext") or 0) - workspace:GetServerTimeNow()))
	local clock = string.format("%d:%02d", left // 60, left % 60)
	local holder, contested = state:GetAttribute("HeartHolder"), state:GetAttribute("HeartContested")
	local mine = state:GetAttribute("HeartHolderId") == player.UserId
	heartText.Text = heart == "Opening" and tostring(left) or clock
	heartMini.BackgroundColor3 = heart == "Opening" and P.BerryFace or mine and P.EmeraldLip or contested and P.CrimsonLip or P.GoldLip

	-- mob rush
	local raidLeft = rush:GetAttribute("Left") or 0
	if rushMini.Visible then
		rushText.Text = raid == "Giant" and raidLeft .. "%" or tostring(raidLeft)
		rushMini.BackgroundColor3 = raid == "Giant" and P.CrimsonLip or P.ForestWell
		local pic = rushMini:FindFirstChildWhichIsA("ImageLabel", true)
		local want = UI.Icons[CRITTER[rush:GetAttribute("Icon")] or "mob_hound"]
		if pic and pic.Image ~= want then pic.Image = want end
	end

	tip.Visible = over == "pollen" and mini.Visible or over == "heart" and heartMini.Visible or over == "rush" and rushMini.Visible
	if tip.Visible then
		tipText.Text = over == "rush" and (raid == "Giant" and "Health of the giant" or "Wave " .. (rush:GetAttribute("Wave") or 1) .. " of 3: this many are left") .. "  -  you beat " .. (player:GetAttribute("RushKills") or 0)
			or over == "heart" and (heart == "Opening" and "The Heartbloom opens" or mine and "You hold the Heartbloom!" or holder and holder .. " holds the Heartbloom" or contested and "Fight for the Heartbloom!" or "Nobody holds the Heartbloom")
			or tier and oddsText(tier) .. (nextTier and string.format("  (%d more: better)", nextTier.at - n) or "") or "Bring 10 to a glowing hive for a seed pack"
		local plain = string.gsub(tipText.Text, "<[^>]+>", "")
		tip.Size = UDim2.fromOffset(game:GetService("TextService"):GetTextSize(plain, 15, UI.FontDisplay, Vector2.new(2000, 40)).X + 32, 28)
	end

	-- markers
	local used = {}
	local function mark(key, pos, color, image, near, text)
		local dist = here and math.floor((pos - here).Magnitude) or 0
		local m = marker(key)
		used[key] = true
		m.pos = pos
		m.disc.BackgroundColor3 = color
		m.icon.Image = image
		m.label.Text = text or tostring(dist) -- the picture says the rest
		m.on = dist > near
	end
	local closest
	for i in ipairs(n >= Bloom.POUR_MIN and not early() and Bloom.HIVES or {}) do
		local m = state:GetAttribute("Hive" .. i) and hives:FindFirstChild("Hive" .. i)
		local at = m and m:GetAttribute("Center") + Vector3.new(0, 14, 0)
		if at and here and (not closest or (at - here).Magnitude < (closest - here).Magnitude) then closest = at end
	end
	if closest then mark("hive", closest, P.GoldFace, UI.Icons.seeds, 16) end -- only the nearest one
	if heart ~= "Closed" and not early() then mark("heart", Bloom.HEART + Vector3.new(0, 20, 0), P.BerryFace, UI.Icons.heart, 40) end
	if raid and raidAt and not early() then
		local s = math.max(0, math.ceil((rush:GetAttribute("Ends") or 0) - workspace:GetServerTimeNow()))
		mark("rush", raidAt + Vector3.new(0, 14, 0), P.CrimsonFace, UI.Icons[CRITTER[rush:GetAttribute("Icon")] or "mob_hound"], raid == "Soon" and 0 or 60, raid == "Soon" and string.format("%d:%02d", s // 60, s % 60) or nil)
	end
	local wanted = state:GetAttribute("BountyId")
	if wanted and wanted ~= player.UserId and not early() then
		local m = modelById(wanted)
		local r = m and m:FindFirstChild("HumanoidRootPart")
		if r then mark("wanted", r.Position + Vector3.new(0, 7, 0), P.CrimsonFace, UI.Icons.plant_sunflower, 24) end
	end
	for _, c in ipairs(eggFolder:GetChildren()) do
		local E, at, how = Eggs[c:GetAttribute("Kind")], c:GetAttribute("At"), c:GetAttribute("State")
		if E and at then
			local icon = UI.Icons[E.icon]
			if c:GetAttribute("Holder") == player.UserId then -- mine: the way home
				if home then mark("eggHome", home + Vector3.new(0, 9, 0), P.EmeraldFace, icon, 0, here and "HOME " .. math.floor((home - here).Magnitude)) end
			elseif early() then continue
			elseif how == "Sky" then
				local s = math.max(0, math.ceil((c:GetAttribute("Ends") or 0) - workspace:GetServerTimeNow()))
				mark(c, at + Vector3.new(0, 12, 0), E.face, icon, 0, string.format("%d:%02d", s // 60, s % 60))
			elseif how == "Ground" then mark(c, at + Vector3.new(0, 7, 0), E.face, icon, 20)
			else mark(c, at + Vector3.new(0, 8, 0), P.CrimsonFace, icon, 45, here and "~" .. math.max(10, math.floor((at - here).Magnitude / 10 + 0.5) * 10)) end -- only roughly: the place is off, and so is the number
		end
	end
	for key, m in pairs(markers) do
		if not used[key]  then
			m.frame:Destroy()
			markers[key] = nil
		end
	end

	if here then
		local title, sub, color = areaAt(here)
		if title and title ~= currentArea then
			currentArea = title
			if not talking then tell(title, color:Lerp(P.Ink, 0.45), 1.3) end
		end
	end
end
