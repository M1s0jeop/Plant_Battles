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
local hives = workspace:WaitForChild("Map"):WaitForChild("Hives")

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

------------------------------------------------------------ pollen meter
local top = Instance.new("Frame")
top.Name = "Top"
top.BackgroundTransparency = 1
top.AnchorPoint = Vector2.new(0.5, 0)
top.Size = UDim2.fromOffset(340, 100)
top.Parent = fit

local pill = box(top, UDim2.fromOffset(340, 66), UDim2.fromScale(0, 0), P.BarkTop, 18)
pill.Name = "PollenMeter"
UI.addStroke(pill, 2.8, P.Ink)
local pillScale = Instance.new("UIScale", pill)
local icon = UI.makeIcon(pill, UI.Icons.plant_sunflower, UDim2.fromOffset(52, 52), UDim2.new(0, 34, 0.5, 0))
local count = label(pill, UDim2.fromOffset(66, 40), UDim2.fromOffset(62, 5), 34, P.White, 2.4, LEFT)
local stageName = label(pill, UDim2.fromOffset(196, 22), UDim2.fromOffset(132, 7), 18, P.CreamTop, 1.8, LEFT)
local bar = box(pill, UDim2.fromOffset(196, 12), UDim2.fromOffset(132, 31), P.BarkLip, 6)
UI.addStroke(bar, 1.8, P.Ink)
local fill = box(bar, UDim2.fromScale(0, 1), UDim2.fromScale(0, 0), P.GoldFace, 6)
local odds = label(pill, UDim2.new(1, -72, 0, 16), UDim2.fromOffset(64, 46), 14, P.White, 1.4, LEFT)
odds.RichText = true

------------------------------------------------------------ Heartbloom chip under it
local chip = box(top, UDim2.fromOffset(250, 30), UDim2.new(0.5, 0, 0, 72), P.BerryLip, 11, Vector2.new(0.5, 0))
chip.Name = "HeartChip"
UI.addStroke(chip, 2.4, P.Ink)
local chipText = label(chip, UDim2.new(1, -16, 1, -8), UDim2.fromOffset(8, 4), 16, P.White, 1.6)

------------------------------------------------------------ messages
local toastToken = 0
local toast = box(fit, UDim2.fromOffset(470, 48), UDim2.new(0.5, 0, 0, 190), P.GoldLip, 14, Vector2.new(0.5, 0))
toast.Name = "BloomToast"
toast.Visible = false
UI.addStroke(toast, 2.8, P.Ink)
local toastScale = Instance.new("UIScale", toast)
local toastText = label(toast, UDim2.new(1, -28, 1, -12), UDim2.fromOffset(14, 6), 20, P.White, 2)
local function early() return (player:GetAttribute("PipStep") or 10) < 10 end -- the first chapter: Pip shows the way, the big arena can wait
-- on a phone: few words, only as wide as they are, and never two at once. The garden and the weather talk through it as well
local alerts, talking = {}, false
local function phoneSay(text, color, seconds)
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
			TweenService:Create(toastScale, TweenInfo.new(0.24, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			local t = 0
			repeat t += task.wait(0.1) until t >= (alerts[1] and math.min(1.2, a[3]) or a[3])
			toast.Visible = false
		end
		talking = false
	end)
end
_G.PhoneSay = phoneSay
local function say(text, color, seconds, short) -- short: what a phone says instead
	if early() and not (text:find("garden", 1, true) or text:find("[Yy]ou") or text:find("Grab", 1, true) or text:find("Thief", 1, true)) then return end
	if small then phoneSay(short or text, color) return end
	toast.Size = UDim2.fromOffset(470, 48)
	toastToken += 1
	local mine = toastToken
	toast.BackgroundColor3, toastText.Text, toast.Visible = color, text, true
	toastScale.Scale = 0.6
	TweenService:Create(toastScale, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(seconds or 3.6, function() if toastToken == mine then toast.Visible = false end end)
end

------------------------------------------------------------ on a phone: no meter, only two small counters behind the gold, the nectar and the seeds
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
local miniBump = 1
local function near(pos, reach)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root and (root.Position - pos).Magnitude < reach
end

-- small "+10" numbers next to the meter
local function pop(text, color)
	if small then
		local l = label(gui, UDim2.fromOffset(120, 20) , UDim2.fromOffset(mini.Position.X.Offset, mini.Position.Y.Offset + 42 * miniScale.Scale + 2), 15, color, 1.8, LEFT)
		l.Text = text
		task.delay(0.8, function() TweenService:Create(l, TweenInfo.new(0.3), { TextTransparency = 1 }):Play() end)
		task.delay(1.15, function() l:Destroy() end)
		miniBump = 1.14
		return
	end
	local l = label(top, UDim2.fromOffset(130, 30), UDim2.fromOffset(-138, 14), 26, color, 2.2, Enum.TextXAlignment.Right)
	l.Text = text
	TweenService:Create(l, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(-138, -8) }):Play()
	task.delay(0.6, function() TweenService:Create(l, TweenInfo.new(0.3), { TextTransparency = 1 }):Play() end)
	task.delay(0.95, function() l:Destroy() end)
	pillScale.Scale = 1.08
	TweenService:Create(pillScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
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
	for i = small and 2 or 4, #lines do lines[i]:Destroy() end -- a third line would lie on the buttons of a phone
	task.delay(small and 4 or 7, function() if f.Parent then f:Destroy() end end)
end

------------------------------------------------------------ the seed pack you got for banking
local cardToken = 0
local card = box(fit, UDim2.fromOffset(300, 128), UDim2.new(0.5, 0, 0, 190), P.ForestBodyTop, 20, Vector2.new(0.5, 0))
card.Name = "BankCard"
card.Visible = false
UI.addStroke(card, 3.2, P.Ink)
local cardScale = Instance.new("UIScale", card)
local cardTop = label(card, UDim2.new(1, -24, 0, 28), UDim2.fromOffset(12, 8), 24, P.White, 2.2)
local cardIcon = UI.makeIcon(card, "", UDim2.fromOffset(74, 74), UDim2.new(0, 58, 0, 80))
local cardName = label(card, UDim2.new(1, -112, 0, 28), UDim2.fromOffset(102, 44), 22, P.White, 2, LEFT)
local cardSub = label(card, UDim2.new(1, -112, 0, 22), UDim2.fromOffset(102, 78), 17, P.CreamTop, 1.6, LEFT)
local function showCard(n, nectar, rarity)
	if small then phoneSay((rarity and rarity .. " pack!  +" or "+") .. nectar .. " gold", rarity == "Legendary" and P.GoldLip or rarity == "Rare" and P.SkyLip or P.EmeraldLip, 2.6) return end
	cardToken += 1
	local mine = cardToken
	card.BackgroundColor3 = rarity == "Legendary" and P.GoldLip or rarity == "Rare" and P.SkyLip or P.EmeraldLip
	cardTop.Text = "Banked " .. n .. " pollen!"
	cardIcon.Image = rarity and UI.Icons["pack_" .. rarity:lower()] or UI.Icons.coin
	cardName.Text = rarity and (string.upper(rarity) .. " PACK") or ("+" .. nectar .. " gold")
	cardSub.Text = rarity and ("in your SEEDS bag  +" .. nectar .. " gold") or ""
	card.Visible, toast.Visible = true, false
	cardScale.Scale = 0.3
	TweenService:Create(cardScale, TweenInfo.new(0.42, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(4.4, function()
		if cardToken ~= mine then return end
		TweenService:Create(cardScale, TweenInfo.new(0.2), { Scale = 0.2 }):Play()
		task.wait(0.2)
		if cardToken == mine then card.Visible = false end
	end)
end

local WHY = { Kill = "KILL", Bounty = "BOUNTY!", Heart = "" }
BloomEvent.OnClientEvent:Connect(function(what, a, b, c, d, e, f, g)
	if what == "Got" then
		pop("+" .. a .. (WHY[b] and WHY[b] ~= "" and " " .. WHY[b] or ""), b == "Bounty" and P.CrimsonFace or P.GoldFace)
		if c then
			local s = Bloom.STAGES[c]
			say(c >= 4 and (string.upper(s.name) .. "! Everyone can see you now") or (string.upper(s.name) .. "! You heal while you carry pollen"), s.color:Lerp(P.Ink, 0.25), nil, string.upper(s.name) .. "!")
		end
	elseif what == "Kill" then
		local mine, me = b == player.UserId, d == player.UserId
		feedLine(a .. "  beat  " .. c .. (e > 0 and not small and ("   " .. e .. " pollen spilled") or ""), mine and P.EmeraldLip or me and P.CrimsonLip or P.SlateLip)
		if me then say(e > 0 and ("You dropped " .. e .. " pollen. Get it back!") or (a .. " beat you"), P.CrimsonLip, nil, e > 0 and ("You dropped " .. e .. " pollen") or nil) end
		if mine and e >= 15 then say("Grab it! " .. c .. " dropped " .. e .. " pollen", P.GoldLip, nil, "Grab " .. e .. " pollen!") end
	elseif what == "Banked" then
		if b == player.UserId then showCard(c, d, e)
		elseif c >= 25 then feedLine(a .. " banked " .. c .. (e and (": " .. e .. " pack") or ""), P.TealLip) end
	elseif what == "HiveMoved" then
		if (player:GetAttribute("Pollen") or 0) >= Bloom.POUR_MIN then say(Bloom.HIVES[a] .. " hive fell asleep. " .. Bloom.HIVES[b] .. " hive woke up!", P.GoldLip, nil, Bloom.HIVES[b] .. " hive woke up")
		else feedLine(Bloom.HIVES[b] .. " hive woke up", P.GoldLip) end
	elseif what == "Stolen" then say("A Dandy Thief took " .. a .. " pollen. Catch it!", P.CrimsonLip, nil, "Thief! -" .. a .. " pollen")
	elseif what == "Wanted" then
		if b == player.UserId then say("You carry the most pollen. They are coming for you!", P.CrimsonLip, nil, "You are hunted!")
		elseif small then feedLine(a .. " is wanted  " .. c .. " pollen", P.CrimsonLip)
		else say(a .. " is MOST WANTED with " .. c .. " pollen", P.CrimsonLip) end
	elseif what == "HeartOpening" then say("The Heartbloom is opening. Get to the island!", P.BerryLip, 4.5, "Heartbloom opens!")
	elseif small and (what == "HeartOpen" or what == "HeartClosed") and not near(Bloom.HEART, 160) then feedLine(what == "HeartOpen" and "Heartbloom is open" or "The Heartbloom burst", P.BerryLip) -- far away it is only news
	elseif what == "HeartOpen" then say("Stand inside the ring ALONE to drink its pollen", P.BerryLip, 4.5, "Stand in the ring alone")
	elseif what == "HeartClosed" then say("The Heartbloom burst! Pollen everywhere", P.GoldLip, nil, "Pollen everywhere!")
	elseif what == "BossDown" then say(a .. " is down! 60 pollen on the ground", P.GoldLip, 4.5, a .. " is down!")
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
	if small then Instance.new("UIScale", f).Scale = 0.72 * Keys.screen() end
	f.Parent = gui
	m = { frame = f, pos = Vector3.zero, on = false, disc = disc, icon = ic, label = l }
	markers[key] = m
	return m
end
game:GetService("RunService").RenderStepped:Connect(function()
	local cam, size = workspace.CurrentCamera, gui.AbsoluteSize
	local from, to = Vector2.new(130, top.Position.Y.Offset + 178), size - Vector2.new(80, 205) -- the part of the screen without buttons
	if small then
		local k = Keys.screen()
		from, to = Vector2.new(150, 128) * k, size - Vector2.new(350, 130) * k
	end
	local mid, half = (from + to) / 2, (to - from) / 2
	local taken = {} -- on a phone markers behind you meet in one spot: they stand next to each other there
	local quest = small and gui.Parent:FindFirstChild("QuestMark", true)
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
			if rail and x > size.X - 390 and math.abs(y - rail) < 86 then y = rail - 86 end
			if rail and x > size.X - 160 and y > rail - 200 and y < rail then x = size.X - 160 end -- and next to the two buttons above it
			if small then
				local w, tries = 46 * Keys.screen(), 0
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

local areaTitle = label(fit, UDim2.fromOffset(560, 52), UDim2.new(0.5, -280, 0, 246), 44, P.White, 3)
local areaSub = label(fit, UDim2.fromOffset(560, 26), UDim2.new(0.5, -280, 0, 298), 20, P.CreamTop, 2)
areaTitle.Visible, areaSub.Visible = false, false
local wasPouring = false
local areaToken, currentArea = 0, "GARDENS"
local function areaAt(p)
	if Bloom.inHome(p) then return "GARDENS", "Safe zone. Plant your seeds here", rgb(150, 236, 112) end
	for _, a in ipairs(Bloom.AREAS) do if (p.X - a[4]) ^ 2 + (p.Z - a[5]) ^ 2 < a[6] ^ 2 then return a[1], a[2], a[3] end end
end
local function showArea(title, sub, color)
	if small then if not talking then phoneSay(title, color:Lerp(P.Ink, 0.45), 1.3) end return end
	areaToken += 1
	local mine = areaToken
	areaTitle.Text, areaTitle.TextColor3, areaSub.Text = title, color, sub
	areaTitle.Visible, areaSub.Visible = true, true
	task.delay(2.2, function() if areaToken == mine then areaTitle.Visible, areaSub.Visible = false, false end end)
end

local function oddsText(tier)
	local t = {}
	for _, r in ipairs({ "Legendary", "Rare", "Common" }) do
		local v = tier.odds[r]
		if v > 0 then t[#t + 1] = string.format('<font color="#%s">%s %d%%</font>', RARITY[r]:Lerp(P.White, 0.25):ToHex(), r, math.floor(v * 100 + 0.5)) end
	end
	return table.concat(t, "  ")
end

task.delay(5, function() if not player:GetAttribute("PipStep") and not small then say("Fight for pollen, then bring it to a glowing hive", P.EmeraldLip, 6) end end)
task.spawn(function() -- the server could not load the garden: nothing is lost, but this visit is not kept
	while true do
		if player:GetAttribute("SaveOff") then
			say("Your garden is safe but did not load. Please rejoin!", P.CrimsonLip, 12, "Garden not loaded. Please rejoin")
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

	-- the "claim a garden" banner sits at the very top until you own one, and on narrow screens the weather pill reaches the middle
	local pip = player:GetAttribute("PipStep") -- Pip does not explain pollen before the sixth quest: until then the meter would only confuse
	top.Visible = not pip or pip > 5 or n > 0
	local said, planting, claim = gui.Parent:FindFirstChild("GardenClaimToastGui"), gui.Parent:FindFirstChild("PlaceHint"), gui.Parent:FindFirstChild("ClaimHint")
	local garden = small and (said and said.Enabled or planting and planting.Enabled or claim and claim.Enabled) -- the garden says something in the same place
	local meter = top.Visible
	if small then top.Visible = false end
	do -- the two counters stand in one row with the gold
		local hud = gui.Parent:FindFirstChild("NatureHUD")
		local bars = hud and hud.Enabled and hud:FindFirstChild("Currencies")
		local seeds = bars and bars:FindFirstChild("Seeds")
		local open = state:GetAttribute("Heart") ~= "Closed"
		mini.Visible = small ~= nil and seeds ~= nil and meter and n > 0
		heartMini.Visible = small ~= nil and seeds ~= nil and open and not early()
		if small and seeds then
			local k = 0.66 * Keys.screen()
			local x, y = seeds.AbsolutePosition.X - gui.AbsolutePosition.X + 96 * k + 8 * k, seeds.AbsolutePosition.Y - gui.AbsolutePosition.Y
			miniBump = 1 + (miniBump - 1) * 0.6
			miniScale.Scale, heartScale.Scale = k * miniBump, k
			mini.Position, heartMini.Position = UDim2.fromOffset(x, y), UDim2.fromOffset(mini.Visible and x + 104 * k or x, y)
		end
	end
	chip.Visible = not early()
	local y = pip and 138 or not home and 112 or (gui.AbsoluteSize.X < 900 and 104 or 12) -- Pip's bubble is above it
	if small then y = pip and 212 or garden and 178 or 104 end -- below the row of bars, and below what stands there
	top.Position = UDim2.new(0.5, 0, 0, y)
	toast.Position = UDim2.new(0.5, small and 57 or 0, 0, y + (top.Visible and 108 or 0)) -- on a phone between the buttons on the left and on the right
	card.Position = toast.Position
	areaTitle.Position = UDim2.new(0.5, -280, 0, y + (top.Visible and 162 or 54))
	areaSub.Position = UDim2.new(0.5, -280, 0, y + (top.Visible and 212 or 104))
	feed.Position = UDim2.new(1, -16, 0, small and 268 or gui.AbsoluteSize.X < 1060 and (player:GetAttribute("QuestRailY") or 330) + 46 or 150) -- on small screens below the combo counter and the quest card

	count.Text, miniText.Text = tostring(n), tostring(n)
	stageName.Text = stage and stage.name or "No pollen yet"
	pill.BackgroundColor3 = stage and stage.color:Lerp(rgb(60, 44, 40), 0.42) or P.BarkTop
	local prev = tier and tier.at or 0
	local goal = nextTier and nextTier.at or 100
	fill.Size = UDim2.fromScale(nextTier and math.clamp((n - prev) / (goal - prev), 0, 1) or 1, 1)
	fill.BackgroundColor3 = stage and stage.color or P.GoldFace
	local poured = player:GetAttribute("Pour")
	if poured then
		stageName.Text, odds.Text = "Pouring...", "Stay in the ring and don't get hit!"
		fill.Size = UDim2.fromScale(poured, 1)
		fill.BackgroundColor3 = P.EmeraldFace
	elseif tier then odds.Text = oddsText(tier) .. (nextTier and string.format("  (%d more: better)", nextTier.at - n) or "")
	else odds.Text = "Bring 10 to a glowing hive for a seed pack" end

	miniFill.Size, miniFill.BackgroundColor3 = fill.Size, fill.BackgroundColor3
	mini.BackgroundColor3 = poured and P.EmeraldLip or P.ForestWell
	if small and poured and not wasPouring then say("Stay in the ring", P.EmeraldLip) end
	wasPouring = poured ~= nil

	-- Heartbloom
	local heart = state:GetAttribute("Heart")
	local left = math.max(0, math.ceil((state:GetAttribute("HeartNext") or 0) - workspace:GetServerTimeNow()))
	local clock = string.format("%d:%02d", left // 60, left % 60)
	if heart == "Closed" then
		chip.BackgroundColor3 = P.BerryLip
		chipText.Text = "Heartbloom opens in " .. string.format("%d:%02d", (left + 15) // 60, (left + 15) % 60)
	elseif heart == "Opening" then
		chip.BackgroundColor3 = P.BerryFace
		chipText.Text = "HEARTBLOOM OPENS IN " .. left
	else
		local holder = state:GetAttribute("HeartHolder")
		local mine = state:GetAttribute("HeartHolderId") == player.UserId
		chip.BackgroundColor3 = mine and P.EmeraldLip or state:GetAttribute("HeartContested") and P.CrimsonLip or P.GoldLip
		chipText.Text = (mine and "YOU HOLD IT!" or holder and (holder .. " holds it") or state:GetAttribute("HeartContested") and "CONTESTED! Fight!" or "Nobody holds it") .. "  " .. clock
	end

	heartText.Text = heart == "Opening" and tostring(left) or clock
	heartMini.BackgroundColor3 = chip.BackgroundColor3

	-- markers
	local used = {}
	local function mark(key, pos, color, image, text, near)
		local dist = here and math.floor((pos - here).Magnitude) or 0
		local m = marker(key)
		used[key] = true
		m.pos = pos
		m.disc.BackgroundColor3 = color
		m.icon.Image = image
		m.label.Text = small and tostring(dist) or text .. " " .. dist -- the picture says the rest
		m.on = dist > near
	end
	local closest
	for i, name in ipairs(n >= Bloom.POUR_MIN and not early() and Bloom.HIVES or {}) do
		local m = state:GetAttribute("Hive" .. i) and hives:FindFirstChild("Hive" .. i)
		local at = m and m:GetAttribute("Center") + Vector3.new(0, 14, 0)
		if at and not small then mark("hive" .. i, at, P.GoldFace, UI.Icons.seeds, name, 16)
		elseif at and here and (not closest or (at - here).Magnitude < (closest - here).Magnitude) then closest = at end
	end
	if closest then mark("hive", closest, P.GoldFace, UI.Icons.seeds, "", 16) end -- on a phone only the nearest one
	if heart ~= "Closed" and not early() then mark("heart", Bloom.HEART + Vector3.new(0, 20, 0), P.BerryFace, UI.Icons.heart, "HEARTBLOOM", 40) end
	local wanted = state:GetAttribute("BountyId")
	if wanted and wanted ~= player.UserId and not early() then
		local m = modelById(wanted)
		local r = m and m:FindFirstChild("HumanoidRootPart")
		if r then mark("wanted", r.Position + Vector3.new(0, 7, 0), P.CrimsonFace, UI.Icons.plant_sunflower, "WANTED", 24) end
	end
	for key, m in pairs(markers) do
		if not used[key] then
			m.frame:Destroy()
			markers[key] = nil
		end
	end

	if here then
		local title, sub, color = areaAt(here)
		if title and title ~= currentArea then
			currentArea = title
			showArea(title, sub, color)
		end
	end
end
