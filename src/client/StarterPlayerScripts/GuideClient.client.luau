-- GuideClient: Pip the bee shows new players around. There is no fixed script: ten times a second think() looks at where the player really is
-- (which first quest, which window is open, what is in the bag) and says the next small thing. So nobody can break it by doing something else first.
--   what think() returns:  say = the words, at = a place in the world (Pip flies ahead, honey tiles lead there), gui = a button to press, keys = keys to try
-- Pip comes by himself for everybody who has not finished the first chapter. SKIP sends him away for good, GUIDE > CALL PIP brings him back;
-- after the first chapter he then leads to whatever quest is followed.
-- The attribute PipStep (1 to 9, 10 = after the first chapter) tells the other screens that he is here.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local SoundService = game:GetService("SoundService")
local Pathfinding = game:GetService("PathfindingService")

local UI = require(RS:WaitForChild("PlantUIKit"))
local Quests = require(RS:WaitForChild("Quests"))
local Prog = require(RS:WaitForChild("PlantProgression"))
local Plots = require(game:GetService("ReplicatedStorage"):WaitForChild("GardenPlots"))
local Bloom = require(RS:WaitForChild("Bloom"))
local Pip = require(RS:WaitForChild("Pip"))
local Drawer = require(RS:WaitForChild("Drawer"))
local P, rgb, V2, V3 = UI.Palette, Color3.fromRGB, Vector2.new, Vector3.new
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local Sync, PipRemote = RS:WaitForChild("QuestRemotes"):WaitForChild("Sync"), RS.QuestRemotes:WaitForChild("Pip")
local GardenSync = RS:WaitForChild("GardenRemotes"):WaitForChild("GardenSync")
local bloomState = RS:WaitForChild("BloomState")
local map = workspace:WaitForChild("Map")
local gardens, hives = map:WaitForChild("Gardens"), map:WaitForChild("Hives")
local SHOP = V3(-32, 28, 170) -- in front of Barnaby's counter

local state, garden = nil, { seeds = {}, plants = {}, unlocked = {} } -- what the server says
local root -- the player's body
local seen = {} -- lessons that only come once: name -> when they started
local awake, asleepAt = false, 0
local farewell -- the last words, when the first chapter is done

local touch = UIS.touch
local function press(what) return (touch() and "Tap " or "Click ") .. what end

------------------------------------------------------------ looking around
local function flat(a, b) return ((a - b) * V3(1, 0, 1)).Magnitude end
local function shown(o) -- is this button really on the screen?
	if not o then return false end
	local p = o
	while p and p ~= pg do
		if p:IsA("GuiObject") and not p.Visible and not p:GetAttribute("Side") or p:IsA("ScreenGui") and not p.Enabled then return false end
		p = p.Parent
	end
	return p ~= nil and o.AbsoluteSize.X > 4
end
local function find(gui, name)
	local g = pg:FindFirstChild(gui)
	local o = g and g:FindFirstChild(name, true)
	return shown(o) and o or nil
end
local function packs()
	for _, r in ipairs(Prog.PACK_ORDER) do if (player:GetAttribute("Pack" .. r) or 0) > 0 then return r end end
end
local function gold()
	local ls = player:FindFirstChild("leaderstats")
	return ls and ls:FindFirstChild("Gold") and ls.Gold.Value or 0
end
local function spot(x, z) -- a place in the player's own garden, the path behind the gate if nothing else is said
	return garden.index and Plots.toWorld(garden.index, x or 0, z or 6.5) or player:GetAttribute("GardenPosition")
end
local function soil() -- a free place in a bed
	local x, z = Plots.free(garden.plants, garden.rows, 3.4, Prog.getRadius, -11, 6.5, 1.4)
	return spot(x or -11, z or 6.5)
end
local function dryPlant() -- the closest plant that can be watered, and whether it is still wet
	local best, bestD, wet
	for _, pl in ipairs(garden.plants) do
		if pl.s and Prog.tierForGrowth(pl.plant, pl.growth or 0) < Prog.MAX_TIER then
			local at = spot(pl.s, pl.d)
			local isWet = (pl.wateredLeft or 0) - (os.clock() - garden.at) > 5 -- the server only tells us now and then
			local d = flat(at, root.Position) + (isWet and 1000 or 0)
			if not best or d < bestD then best, bestD, wet = at, d, isWet end
		end
	end
	return best, wet
end
local function crowd(p, r, not_) -- how many creatures live around a place
	local n = 0
	for _, m in ipairs(map:FindFirstChild("ActiveMobs") and map.ActiveMobs:GetChildren() or {}) do
		local body = m:FindFirstChild("HumanoidRootPart")
		if body and body ~= not_ and flat(body.Position, p) < r then n += 1 end
	end
	return n
end
local prey -- the creature Pip is leading to
local function creature() -- a close and weak one
	local mobs = map:FindFirstChild("ActiveMobs")
	local best, bestScore
	for _, m in ipairs(mobs and mobs:GetChildren() or {}) do
		local hum, body = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
		if hum and body and hum.Health > 0 and hum.MaxHealth <= 160 and not m:GetAttribute("BossKind") and not m:GetAttribute("Rush") and (m:GetAttribute("Critter") or m:GetAttribute("MobType")) then
			local d = flat(body.Position, root.Position)
			-- weak ones, no packs, and no changing his mind all the time. Thieves leave you alone while you have no pollen: just right for the first fight, a pest later
			local thief = m:GetAttribute("Critter") == "Thief" and (state.First.s == 5 and -70 or 60) or 0
			local score = d + hum.MaxHealth * 0.5 + thief - (body == prey and 25 or 0) + (d < 190 and 12 * crowd(body.Position, 20, body) or 0)
			if d < 190 and (not best or score < bestScore) then best, bestScore = body, score end
		end
	end
	prey = best
	if best then return best.Position, flat(best.Position, root.Position) end
	local at
	for i = 2, #Quests.PLACES.Meadow do
		local p = Quests.PLACES.Meadow[i]
		if not at or flat(p, root.Position) < flat(at, root.Position) then at = p end
	end
	return at, flat(at, root.Position)
end
local poured -- the hive Pip is leading to
local function hive()
	local best, bestScore -- not too far, and not past a pack of raptors
	for i in ipairs(Bloom.HIVES) do
		local m = bloomState:GetAttribute("Hive" .. i) and hives:FindFirstChild("Hive" .. i)
		local at = m and m:GetAttribute("Center")
		if at then
			local d = flat(at, root.Position)
			local score = d - (at == poured and 60 or 0)
			for k = 1, 4 do score += 14 * crowd(root.Position:Lerp(at, k / 4), 26) end
			if not best or score < bestScore then best, bestScore = at, score end
		end
	end
	poured = best
	return best
end
local function gate() -- the closest garden nobody has
	local best
	for i = 1, 6 do
		local plot = gardens:FindFirstChild("Garden_" .. i)
		local a = plot and plot:FindFirstChild("ClaimAnchor")
		if a and not (garden.claimedGardens and garden.claimedGardens[i]) and (not best or flat(a.Position, root.Position) < flat(best, root.Position)) then best = a.Position end
	end
	return best
end

------------------------------------------------------------ the lessons
local used = {} -- keys that were tried
local KEYS = { { "CLICK", "hit" }, { "Q", "ability" }, { "C", "dash" } }

local function openPack()
	if find("SeedsInventoryGui", "SeedVaultModal") then return { say = "Slash it open!", gui = find("SeedsInventoryGui", packs() .. "Pack") } end
	return { say = "You have a seed pack! Open your SEEDS bag.", gui = find("NatureHUD", "SeedsBtn") }
end
local function shopWindow()
	local layer = pg:FindFirstChild("NatureHUD") and pg.NatureHUD:FindFirstChild("WindowsLayer")
	local w = layer and layer:FindFirstChild("ShopWindow")
	return shown(w) and w or nil
end
local function buyPack()
	if shopWindow() then
		local card = find("NatureHUD", "CommonPackCard")
		local open = card and card:FindFirstChild("OpenPackBtn", true)
		if shown(open) then return { say = "It is yours! Now open it.", gui = open } end
		return { say = "Every pack hides a plant. Start with the green one!", gui = card and card:FindFirstChild("BuyPackBtn", true) }
	end
	if packs() then return openPack() end
	if gold() < Prog.PACKS.Common.price then
		if os.clock() - (seen.broke or -9) > 4 then seen.broke = os.clock() PipRemote:FireServer("broke") end
	end
	return { say = "Barnaby sells seed packs. Come on, let's buy one!", at = SHOP }
end
local function equip() -- a new ability that is not on the bar yet
	if seen.bored then return end
	if seen.taught and state.First.s < 8 then -- one is enough for now
		return _G.MenuOpen and { say = "Great! " .. (touch() and "Close this" or "Press M") .. " and try it out." } or nil
	end
	local on, free = _G.EquippedAbilities or {}, false
	for _, id in pairs(on) do if id == seen.lesson then seen.taught, seen.equip, seen.lesson = true, nil, nil return end end
	for i = 1, require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")).open(player) do if not on[i] then free = true end end
	if not free then return end
	local new
	for _, ab in ipairs(_G.AbilityRegistry or {}) do
		if garden.unlocked[ab.id] then
			local has = false
			for _, id in pairs(on) do has = has or id == ab.id end
			if not has then new = ab break end
		end
	end
	if not new then return end
	seen.equip, seen.lesson = seen.equip or os.clock(), new.id
	if os.clock() - seen.equip > 45 then seen.bored = true return end -- not interested, that is fine too
	if _G.MenuOpen then
		return { say = press(new.name .. " to put it on your bar!"), gui = find("AbilityMenuGui", "Ability_" .. new.id) }
	end
	return { say = "Your plant taught you " .. new.name .. "! Open SKILLS.", gui = find("NatureHUD", "InvBtn") }
end
local function fight(far, near)
	local at, d = creature()
	if d > 26 then return { say = far, at = at + V3(0, 1, 0) } end
	local all = used.CLICK and used.Q and used.C
	if not all and touch() then -- one button after the other
		local name = (_G.EquippedAbilities or {})[1]
		if not used.CLICK then return { say = "Tap the red button to hit! It aims by itself.", at = at + V3(0, 1, 0), high = 8, gui = find("TouchPad", "Attack"), touch = true } end
		if not used.Q and name then return { say = "Now tap your ability! Pull it to aim.", at = at + V3(0, 1, 0), high = 8, gui = find("TouchPad", "Ability1"), touch = true } end
		if not used.C then return { say = "Dash away when they strike!", at = at + V3(0, 1, 0), high = 8, gui = find("TouchPad", "Dash"), touch = true } end
	end
	return { say = near, at = at + V3(0, 1, 0), high = 8, keys = not all and not touch() and KEYS or nil }
end

local LESSON
LESSON = {
	function() -- claim a garden
		if garden.index then return { say = "It is yours!" } end
		seen.hello = seen.hello or os.clock()
		if os.clock() - seen.hello < 4 then return { say = (state.First.s > 1 or state.chest) and "Welcome back! Let's pick a garden for your plants." or "Hi, I'm Pip! Let's find you a garden." } end
		local at = gate()
		if not at then return { say = "All gardens are taken right now. Wait a moment!" } end
		if flat(at, root.Position) > 15 then return { say = "Follow me! This one is still free.", at = at } end
		return { say = touch() and "Tap the sign to make it yours!" or "Press E to make it yours!", at = at, high = 6 }
	end,
	buyPack,
	function() -- plant a seed
		if not next(garden.seeds) then return packs() and openPack() or buyPack() end
		if flat(spot(), root.Position) > 40 then return { say = "You have a seed! Let's plant it at home.", at = spot() } end
		if pg:FindFirstChild("PlaceHint") then return { say = press("your soil to plant it!"), at = soil(), high = 7 } end
		if find("SeedsInventoryGui", "SeedVaultModal") then return { say = "Pick your seed!", gui = find("SeedsInventoryGui", "SeedCard") } end
		return { say = "Open your SEEDS bag.", gui = find("NatureHUD", "SeedsBtn") }
	end,
	function() -- water it
		local at = dryPlant()
		if not at then return LESSON[3]() end -- a full-grown plant needs no water: another one, then
		if flat(at, root.Position) > 11 then return { say = "It is thirsty! Walk up to your plant.", at = at } end
		return { say = touch() and "Tap WATER. Wet plants grow twice as fast!" or "Press E to water it. Wet plants grow twice as fast!", at = at, high = 7 }
	end,
	function() -- the pod, a new ability, then the first fight
		local pod = player:GetAttribute("PodPosition")
		if pod and not seen.podDone and Bloom.inHome(root.Position) then
			local close = flat(pod, root.Position) < 15
			if close then seen.pod = seen.pod or os.clock() else seen.podWalk = seen.podWalk or os.clock() end
			if seen.pod and os.clock() - seen.pod > 6 or os.clock() - (seen.podWalk or os.clock()) > 25 then seen.podDone = true end
			return { say = close and "This is your Surprise Pod. It opens tomorrow with a present inside!" or "One more thing. Look what grows at your gate!", at = pod, high = 9 }
		end
		return Bloom.inHome(root.Position) and equip() or fight("Time for a little pest control. Follow me!", "Get it! Beaten creatures drop gold and pollen.")
	end,
	function() return fight("See the golden pollen? Creatures drop it. Let's find more!", "Walk over the golden pollen to pick it up!") end,
	function() -- pour it into a hive
		if (player:GetAttribute("Pollen") or 0) < Bloom.POUR_MIN and not player:GetAttribute("Pour") then
			return fight("You need " .. Bloom.POUR_MIN .. " pollen for the hive. Let's get some more!", "You need " .. Bloom.POUR_MIN .. " pollen for the hive. Get it!")
		end
		local at = hive()
		if not at then return { say = "The hives are waking up. One moment!" } end
		if flat(at, root.Position) < 19 and flat(at, root.Position) > Bloom.HIVE_RADIUS then return { say = "Step into the glowing ring!", at = at, high = 13 } end
		if flat(at, root.Position) > Bloom.HIVE_RADIUS then return { say = "Bring your pollen to a glowing hive. You get a seed pack for it!", at = at } end
		return { say = "Stay in the ring and don't get hit!", at = at, high = 13 }
	end,
	function() -- grow it to stage 2
		if Bloom.inHome(root.Position) then
			local e = equip()
			if e then return e end
		end
		local at, wet = dryPlant()
		if not at then return LESSON[3]() end
		if not wet then
			if flat(at, root.Position) > 11 then return { say = "Your plant is dry again. Let's water it!", at = at } end
			return { say = touch() and "Tap WATER!" or "Press E to water it!", at = at, high = 7 }
		end
		return fight("It grows all by itself, even while you sleep. Fighting makes it faster!", "Every hit makes your plants grow!")
	end,
}

-- the shop would stand in the way of everything that comes after the pack
local function leaveShop(p)
	local w = p and p.at and p.at ~= SHOP and shopWindow()
	if not w then return p end
	return { say = p.say, gui = w:FindFirstChild("CloseBtn", true) or w:FindFirstChild("CloseButton", true) }
end
local BUSY = { "PackOpening", "SkinHall", "WeaponHall", "ControlsGuideGui", "SettingsGui", "AwayWindow", "PodWindow" }
local function busy()
	if player:GetAttribute("InScene") or find("SeedsInventoryGui", "Ask") then return true end
	for _, n in ipairs(BUSY) do
		local g = pg:FindFirstChild(n)
		if g and g:IsA("ScreenGui") and g.Enabled then return true end
	end
	return false
end
local function think()
	if farewell then
		if pg:FindFirstChild("QuestWindow") and pg.QuestWindow.Enabled then return nil end
		local i = math.floor((os.clock() - farewell) / 5) + 1
		local line = ({ "You did it! QUESTS always has something new for you.", "Two giant bosses sleep at the far end of the map. Bring friends!", "And don't forget your Surprise Pod tomorrow. Bye!" })[i]
		return line and { say = line, happy = true } or nil
	end
	if not garden.index then return LESSON[1]() end -- everybody picks a garden again on every visit
	if state.chest then -- called back later: he leads to the quest that is followed
		local q, p = nil, nil
		if _G.QuestFollowing then q, p = _G.QuestFollowing() end
		if not q then return { say = "Pick a quest and press FOLLOW. I will show you the way!", gui = find("QuestHUD", "QuestBtn") } end
		if p.v >= q.need then return { say = "Done! Get your reward.", gui = find("QuestHUD", "QuestCard") } end
		local at
		if q.where == "Garden" then at = spot()
		elseif q.where == "Hive" then at = hive()
		elseif q.where == "Heart" then at = Bloom.HEART
		elseif q.where then
			for i = 2, #Quests.PLACES[q.where] do
				local c = Quests.PLACES[q.where][i]
				if not at or flat(c, root.Position) < flat(at, root.Position) then at = c end
			end
		end
		return { say = q.task or q.title, at = at }
	end
	local q = Quests.First.steps[state.First.s]
	local win = pg:FindFirstChild("QuestWindow")
	if not q or state.First.v >= q.need then
		if state.First.s == 2 and not seen.left and not busy() and shopWindow() then
			seen.left = true
			if _G.CloseShopWindow then _G.CloseShopWindow() end
		end
		if win and win.Enabled then return { say = q and "Take it, you earned it!" or "Open it! There is a lot inside.", gui = find("QuestWindow", "Collect") } end
		return { say = q and "Well done! " .. press("here for your reward.") or "You finished your first chapter! Open your chest!", gui = find("QuestHUD", "QuestCard"), happy = true }
	end
	if win and win.Enabled then return nil end
	return leaveShop(LESSON[state.First.s]())
end

------------------------------------------------------------ his speech bubble
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Enabled = "PipGuide", false, true, 72, false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = pg
local function box(parent, size, pos, color, radius, anchor)
	local f = Instance.new("Frame")
	f.Size, f.Position, f.BackgroundColor3, f.BorderSizePixel, f.AnchorPoint = size, pos, color, 0, anchor or V2()
	f.Parent = parent
	if radius then UI.addCorner(f, radius) end
	return f
end
local function text(parent, str, size, pos, px, color, stroke, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Font, l.Text, l.TextSize, l.TextColor3 = 1, UI.FontDisplay, str, px, color
	l.Size, l.Position, l.TextXAlignment, l.TextWrapped = size, pos, align or Enum.TextXAlignment.Center, true
	l.Parent = parent
	if stroke then UI.addTextStroke(l, stroke, P.Ink) end
	return l
end
local bubble = box(gui, UDim2.fromOffset(540, 86), UDim2.new(0.5, 24, 0, 18), rgb(232, 176, 74), 20, V2(0.5, 0))
bubble.Name = "Bubble"
UI.addStroke(bubble, 3, P.Ink)
local bubbleScale = Instance.new("UIScale", bubble)
local paper = box(bubble, UDim2.new(1, 0, 1, -6), UDim2.new(), rgb(255, 250, 232), 20)
local ring = box(bubble, UDim2.fromOffset(92, 92), UDim2.new(0, 0, 0, 38), P.SkyFace, 46, V2(0.5, 0.5))
ring.ZIndex = 3
UI.addStroke(ring, 3, P.Ink)
Pip.portrait(ring, 4)
local words = text(paper, "", UDim2.new(1, -86, 0, 58), UDim2.fromOffset(62, 11), 22, rgb(60, 42, 38), nil, Enum.TextXAlignment.Left)
words.TextScaled = true
Instance.new("UITextSizeConstraint", words).MaxTextSize = 22
local keyRow = box(bubble, UDim2.new(1, -70, 0, 40), UDim2.fromOffset(62, 76), P.White, nil)
keyRow.BackgroundTransparency, keyRow.ZIndex = 1, 4
local caps = {}
for i, k in ipairs(KEYS) do
	local wide = i == 1 and 78 or 40
	local f = box(keyRow, UDim2.fromOffset(wide + 78, 38), UDim2.fromOffset(({ 0, 172, 302 })[i], 0), P.ForestBodyTop, 12)
	UI.addStroke(f, 2.4, P.Ink)
	local cap = box(f, UDim2.fromOffset(wide, 28), UDim2.fromOffset(5, 5), P.GoldFace, 8)
	UI.addStroke(cap, 2, P.Ink)
	text(cap, k[1], UDim2.fromScale(1, 1), UDim2.new(), 17, P.White, 2)
	text(f, k[2], UDim2.new(1, -wide - 10, 1, 0), UDim2.fromOffset(wide + 8, 0), 16, P.White, 1.8)
	caps[i] = { f = f, cap = cap }
end
local skip = UI.makeButton({ name = "SkipPip", parent = bubble, size = UDim2.fromOffset(64, 28), position = UDim2.new(1, 6, 0, -8), anchorPoint = V2(1, 0), text = "SKIP", textSize = 13, faceColor = P.SlateFace, lipColor = P.SlateLip, cornerRadius = 9, lipHeight = 3, strokeThickness = 2.2, zIndex = 6 })

local tick = Instance.new("Sound")
tick.SoundId, tick.Volume, tick.PlaybackSpeed, tick.Parent = "rbxassetid://9113929167", 0.16, 0.95, script
local told, toldAt = nil, 0
local wide = 540 -- the bubble, narrower between the buttons of a small phone
local function speak(line, keys)
	bubble.Size = UDim2.fromOffset(wide, 86)
	keyRow.Visible = keys ~= nil
	if keys then for i, k in ipairs(keys) do caps[i].cap.BackgroundColor3 = used[k[1]] and P.EmeraldFace or P.GoldFace end end
	if line == told then return end
	told, toldAt = line, os.clock()
	words.Text, words.MaxVisibleGraphemes = line, 0
	TweenService:Create(words, TweenInfo.new(math.clamp(#line * 0.018, 0.2, 1), Enum.EasingStyle.Linear), { MaxVisibleGraphemes = #line }):Play()
	bubbleScale.Scale = bubbleScale:GetAttribute("Fit") * 0.86
	TweenService:Create(bubbleScale, TweenInfo.new(0.32, Enum.EasingStyle.Back), { Scale = bubbleScale:GetAttribute("Fit") }):Play()
	SoundService:PlayLocalSound(tick)
end
local function fit()
	local s = touch() and 0.56 * UIS.screen() or math.clamp((gui.AbsoluteSize.X - 60) / 900, 0.55, 1)
	bubbleScale:SetAttribute("Fit", s)
	bubbleScale.Scale = s
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
UIS.Changed:Connect(fit)
fit()

local halo = box(gui, UDim2.new(), UDim2.new(), P.GoldFace, 16) -- around the button that is meant
halo.BackgroundTransparency, halo.Visible = 1, false
local haloLine = UI.addStroke(halo, 5, P.GoldFace)
local arrow = text(gui, "▼", UDim2.fromOffset(60, 60), UDim2.new(), 54, P.GoldFace, 4)
arrow.AnchorPoint, arrow.Visible, arrow.ZIndex = V2(0.5, 0.5), false, 5
local edge = box(gui, UDim2.fromOffset(58, 58), UDim2.new(), P.GoldFace, 29, V2(0.5, 0.5)) -- where Pip is when you look the other way
edge.Visible = false
UI.addStroke(edge, 3, P.Ink)
Pip.portrait(edge, 2)
local edgeScale = Instance.new("UIScale", edge)
local edgeText = text(edge, "", UDim2.fromOffset(90, 20), UDim2.new(0.5, -45, 1, 3), 15, P.White, 2)

------------------------------------------------------------ the way: a line of points, recalculated now and then
local way, wayTo, wayAt, asking = nil, nil, 0, false
local rayDown = RaycastParams.new()
rayDown.FilterType = Enum.RaycastFilterType.Exclude
local function ground(p)
	local hit = workspace:Raycast(p + V3(0, 6, 0), V3(0, -40, 0), rayDown)
	return hit and hit.Position or p
end
local function askWay(to)
	if asking then return end
	asking = true
	task.spawn(function()
		local from = root.Position
		local points
		if flat(from, to) < 400 then
			local path = Pathfinding:CreatePath({ AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 8 })
			local ok = pcall(path.ComputeAsync, path, from, ground(to))
			if ok and path.Status == Enum.PathStatus.Success then
				points = {}
				for _, w in ipairs(path:GetWaypoints()) do points[#points + 1] = w.Position end
			end
		end
		points = points and #points > 1 and points or { from, to }
		local len = { 0 }
		for i = 2, #points do len[i] = len[i - 1] + (points[i] - points[i - 1]).Magnitude end
		way, wayTo, wayAt = { points = points, len = len, total = len[#len], floor = {} }, to, os.clock()
		asking = false
	end)
end
local function onWay(d) -- the point after d studs
	for i = 2, #way.points do
		if d <= way.len[i] then
			local a, b = way.len[i - 1], way.len[i]
			return way.points[i - 1]:Lerp(way.points[i], b > a and (d - a) / (b - a) or 0)
		end
	end
	return way.points[#way.points]
end
local function myPlace() -- how far along the way the player is, and how far off it
	local best, off = 0, math.huge
	for i = 2, #way.points do
		local a, b = way.points[i - 1] * V3(1, 0, 1), way.points[i] * V3(1, 0, 1)
		local me, ab = root.Position * V3(1, 0, 1), b - a
		local k = ab.Magnitude > 0.01 and math.clamp((me - a):Dot(ab) / ab:Dot(ab), 0, 1) or 0
		local d = (a + ab * k - me).Magnitude
		if d < off then best, off = way.len[i - 1] + (way.len[i] - way.len[i - 1]) * k, d end
	end
	return best, off
end

local folder = Instance.new("Folder")
folder.Name = "PipWorld"
folder.Parent = workspace
local TILES, STEP = 13, 4.4
local tiles = {}
for i = 1, TILES do
	local t = RS:WaitForChild("AbilityAssets"):WaitForChild("wpCell"):Clone()
	t.Anchored, t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow = true, false, false, false, false
	t.Size, t.Color, t.Material, t.Transparency = t.Size * V3(1.9, 1.6, 1.9), rgb(255, 196, 52), Enum.Material.Neon, 1
	t.Parent = folder
	tiles[i] = t
end
local function hideTiles() for _, t in ipairs(tiles) do if t.Transparency < 1 then t.Transparency = 1 end end end
local function drawTiles(now, me)
	local first = math.max(1, math.ceil((me + 5) / STEP))
	for i, t in ipairs(tiles) do
		local k = first + i - 1
		local d = k * STEP
		if d > way.total - 2 then
			if t.Transparency < 1 then t.Transparency = 1 end
		else
			local f = way.floor[k]
			if not f then
				local p, q = onWay(d), onWay(d + 1)
				local g = ground(p)
				local dir = (q - p) * V3(1, 0, 1)
				f = CFrame.lookAt(g, g + (dir.Magnitude > 0.05 and dir or V3(0, 0, -1)))
				way.floor[k] = f
			end
			local wave = math.max(0, math.sin(now * 5 - k * 0.7)) -- a ripple that runs towards the goal
			t.CFrame = f * CFrame.new(0, 0.18 + wave * 0.35, 0)
			t.Transparency = math.clamp(0.42 - wave * 0.3 + (i / TILES) ^ 2 * 0.5, 0.05, 0.95)
		end
	end
end

------------------------------------------------------------ Pip himself
local bee, beeCF, plan, leaving = nil, nil, nil, nil
local function wake()
	if awake then return end
	awake, leaving = true, nil
	told = nil
	if not bee then
		bee = Pip.new(folder, 0.82)
		beeCF = nil
	end
end
local function sleep()
	if not awake then return end
	awake, plan, way = false, nil, nil
	gui.Enabled, halo.Visible, arrow.Visible, edge.Visible = false, false, false, false
	hideTiles()
	player:SetAttribute("PipStep", nil)
	leaving = os.clock()
end
local function wanted()
	if not state then return false end
	if farewell then return os.clock() - farewell < 15 end
	if state.chest then return state.pip == "on" end
	return state.pip ~= "off"
end
skip.root.MouseButton1Click:Connect(function()
	state.pip = "off"
	farewell = nil
	PipRemote:FireServer("off")
	sleep()
end)
function _G.TogglePip()
	if not state then return end
	local on = not awake
	state.pip, farewell = on and "on" or "off", nil
	PipRemote:FireServer(state.pip)
	if on then wake() else sleep() end
end

UIS.InputBegan:Connect(function(input, typed)
	if typed or not plan or not (plan.keys or plan.touch) then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then used.CLICK = true
	elseif input.KeyCode == Enum.KeyCode.Q then used.Q = true
	elseif input.KeyCode == Enum.KeyCode.C then used.C = true end
end)

Sync.OnClientEvent:Connect(function(new)
	if state and state.chest == false and new.chest and awake and not farewell then farewell = os.clock() new.pip = "off" PipRemote:FireServer("off") end
	state = new
end)
GardenSync.OnClientEvent:Connect(function(data)
	if not data or data.openPicker then return end
	garden = { seeds = data.seeds or {}, plants = data.plants or {}, unlocked = data.unlocked or {}, index = data.garden, rows = data.rows or 1, at = os.clock(), claimedGardens = data.claimedGardens }
end)

local function drawPointer(now)
	local o = plan and plan.gui
	local on = o ~= nil and o.Parent ~= nil and shown(o)
	local d = on and o:FindFirstAncestor("Drawer")
	if d and Drawer.closed(d:GetAttribute("Side")) then on = false end
	halo.Visible, arrow.Visible = on, on
	if not on then return end
	local scroll = o:FindFirstAncestorOfClass("ScrollingFrame")
	if scroll and (o.AbsolutePosition.Y < scroll.AbsolutePosition.Y or o.AbsolutePosition.Y + o.AbsoluteSize.Y > scroll.AbsolutePosition.Y + scroll.AbsoluteSize.Y) then -- bring it into view
		scroll.CanvasPosition = V2(0, scroll.CanvasPosition.Y + o.AbsolutePosition.Y - scroll.AbsolutePosition.Y - 20)
	end
	local p, s = o.AbsolutePosition - gui.AbsolutePosition, o.AbsoluteSize
	local beat = math.sin(now * 6) * 3
	halo.Position, halo.Size = UDim2.fromOffset(p.X - 6 - beat, p.Y - 6 - beat), UDim2.fromOffset(s.X + 12 + beat * 2, s.Y + 12 + beat * 2)
	haloLine.Color = P.GoldFace:Lerp(P.White, 0.25 + beat / 12)
	local hop = math.abs(math.sin(now * 5)) * 14
	if p.X < 130 and not touch() then -- on the left edge: from the right
		arrow.Rotation, arrow.Position = 90, UDim2.fromOffset(p.X + s.X + 40 + hop, p.Y + s.Y / 2)
	elseif p.X + s.X > gui.AbsoluteSize.X - 130 and s.X < 330 then
		arrow.Rotation, arrow.Position = -90, UDim2.fromOffset(p.X - 40 - hop, p.Y + s.Y / 2)
	else
		arrow.Rotation, arrow.Position = 0, UDim2.fromOffset(p.X + s.X / 2, p.Y - 36 - hop)
	end
end
local inWindow
local function drawEdge(cam)
	local goal = plan and plan.at
	if not goal or touch() and inWindow() then edge.Visible = false return end
	local v, on = cam:WorldToViewportPoint(beeCF.Position)
	if on then edge.Visible = false return end
	local size = gui.AbsoluteSize
	local mid = size / 2
	local d = V2(v.X, v.Y) - mid
	if v.Z < 0 then d = -d end
	if d.Magnitude < 1 then d = V2(0, 1) end
	local half = V2(mid.X - 130, mid.Y - 190)
	if touch() then -- between the buttons
		local k = UIS.screen()
		mid, half = V2(math.min(mid.X - 70 * k, size.X - 455 * k), mid.Y + 40 * k), V2(110, 40) * k
		edgeScale.Scale = 0.8 * k
	end
	local at = mid + d / math.max(math.abs(d.X) / half.X, math.abs(d.Y) / half.Y)
	edge.Visible, edge.Position = true, UDim2.fromOffset(at.X, at.Y)
	edgeText.Text = tostring(math.floor(flat(goal, root.Position)))
end

function inWindow()
	return shopWindow() ~= nil or find("SeedsInventoryGui", "SeedVaultModal") ~= nil or find("QuestWindow", "Collect") ~= nil or _G.MenuOpen == true
end

RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	if not awake and not leaving then return end
	if not bee then return end
	if leaving then -- up and away
		local k = now - leaving
		if k > 1.6 or not beeCF then
			leaving = nil
			bee.destroy()
			bee = nil
			return
		end
		beeCF *= CFrame.new(math.sin(k * 7) * 6 * dt, (6 + k * 26) * dt, -k * 22 * dt)
		bee.pose(beeCF, now, 1)
		return
	end
	if not root or not root.Parent then return end
	local cam = workspace.CurrentCamera
	local hide = not gui.Enabled
	if hide then hideTiles() edge.Visible = false end

	local at = plan and plan.at
	local goal, face = nil, root.Position
	if at then
		local d = flat(at, root.Position)
		if way and way.points and d > 14 then
			local me = myPlace()
			local ahead = onWay(math.min(me + 13, way.total))
			goal = ahead + V3(0, 6.2, 0)
			if root.AssemblyLinearVelocity.Magnitude > 6 then face = onWay(math.min(me + 24, way.total)) + V3(0, 5, 0) end
			if not hide then drawTiles(now, me) end
		else
			goal = at + V3(0, plan.high or 6, 0)
			hideTiles()
		end
	else
		hideTiles()
		local look, right = cam.CFrame.LookVector * V3(1, 0, 1), cam.CFrame.RightVector
		look = look.Magnitude > 0.05 and look.Unit or V3(0, 0, -1)
		goal = root.Position + look * 7 + right * 6 + V3(0, 3.4, 0)
		if plan and plan.happy then goal += V3(math.cos(now * 4) * 2.4, math.sin(now * 8) * 0.8, math.sin(now * 4) * 2.4) end
	end
	goal += V3(0, math.sin(now * 2.6) * 0.45, 0)
	if not beeCF then beeCF = CFrame.new(root.Position + V3(0, 26, 0)) end -- he comes from above
	if (beeCF.Position - goal).Magnitude > 140 then beeCF = CFrame.new(goal + V3(0, 14, 0)) end
	local pos = beeCF.Position:Lerp(goal, 1 - math.exp(-dt * 4.5))
	local flatFace = (face - pos) * V3(1, 0.35, 1)
	local want = flatFace.Magnitude > 0.5 and CFrame.lookAt(pos, pos + flatFace) or CFrame.new(pos) * beeCF.Rotation
	beeCF = CFrame.new(pos) * beeCF.Rotation:Lerp(want.Rotation, 1 - math.exp(-dt * 7))
	bee.pose(beeCF, now, now - toldAt < 0.7 and 1 or plan and plan.happy and 0.6 or 0)
	if not hide then
		drawPointer(now)
		drawEdge(cam)
	end
end)

task.spawn(function()
	while true do
		local dt = task.wait(0.1)
		if farewell and (busy() or pg:FindFirstChild("QuestWindow") and pg.QuestWindow.Enabled) then farewell += dt end -- he waits until you can see him
		local char = player.Character
		root = char and char:FindFirstChild("HumanoidRootPart")
		if wanted() and root then wake() elseif not wanted() then sleep() farewell = nil end
		if awake and root then
			player:SetAttribute("PipStep", state.chest and 10 or state.First.s)
			rayDown.FilterDescendantsInstances = { char, folder, map:FindFirstChild("ActiveMobs"), map:FindFirstChild("Brush") }
			local ok, new = pcall(think)
			if not ok then warn("[Guide] " .. tostring(new)) new = nil end
			plan = new
			local d = new and new.gui and new.gui:FindFirstAncestor("Drawer") -- the button he means is pushed away
			Drawer.peek(d and not busy() and d:GetAttribute("Side") or nil)
			local show = plan ~= nil and not busy()
			gui.Enabled = show
			if show then
				wide = 540
				if inWindow() then -- below the open window, so its title stays readable
					bubble.AnchorPoint, bubble.Position = V2(0.5, 1), UDim2.new(0.5, 24, 1, -12)
				elseif touch() then -- between the buttons on both sides, his picture stands out on the left
					local k, s = UIS.screen(), bubbleScale:GetAttribute("Fit")
					local x0, x1 = Drawer.room("Left") + 6 * k + 50 * s, gui.AbsoluteSize.X - Drawer.room("Right") - 8 * k
					wide = math.clamp((x1 - x0) / s, 330, 540)
					local x = math.clamp(gui.AbsoluteSize.X / 2 + 33 * k, x0 + wide * s / 2, math.max(x0 + wide * s / 2, x1 - wide * s / 2))
					bubble.AnchorPoint, bubble.Position = V2(0.5, 0), UDim2.fromOffset(x, 64 * k)
				else
					bubble.AnchorPoint, bubble.Position = V2(0.5, 0), UDim2.new(0.5, 24, 0, 18) -- BloomHUD moves its meter below
				end
				speak(plan.say, plan.keys)
				if plan.at and flat(plan.at, root.Position) > 14 then
					local moved = not wayTo or (wayTo - plan.at).Magnitude > 8
					local off = 0
					if way then _, off = myPlace() end
					if not way or moved and os.clock() - wayAt > 0.8 or off > 9 and os.clock() - wayAt > 0.8 or os.clock() - wayAt > 6 then askWay(plan.at) end
				end
			end
		end
	end
end)
task.wait(1.2)
Sync:FireServer()
RS.GardenRemotes:WaitForChild("RequestGarden"):FireServer()
