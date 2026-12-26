-- QuestClient: the quest button on the right with a small card for the quest you follow, the arrow to it, and the quest window (J).
-- QuestService sends the whole state every time something changes; everything here is drawn from that.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local Keys = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- phone or not, and how big its screen is
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local UI = require(RS:WaitForChild("PlantUIKit"))
local Quests = require(RS:WaitForChild("Quests"))
local Bloom = require(RS:WaitForChild("Bloom"))
local P, rgb = UI.Palette, Color3.fromRGB
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local remotes = RS:WaitForChild("QuestRemotes")
local Sync, Claim, DevFinish = remotes:WaitForChild("Sync"), remotes:WaitForChild("Claim"), remotes:WaitForChild("DevFinish")

local DARK, SOFT, LEFT = rgb(60, 42, 38), rgb(134, 104, 84), Enum.TextXAlignment.Left
local PANEL = rgb(255, 250, 232)
local Eggs = require(RS:WaitForChild("WeaponRules")).Eggs
local PACK_ICON = { Common = "pack_common", Rare = "pack_rare", Legendary = "pack_legendary" }
local PACK_COLOR = { Common = P.EmeraldFace, Rare = P.SkyFace, Legendary = P.GoldFace }

local state -- what the server says
local follow, focus, focusUntil = "Hunt", nil, 0 -- the chain on the small card, and one that just moved
local render, refreshCard -- further down

------------------------------------------------------------ little helpers
local SOUNDS = { tick = { "9113929167", 0.22, 1.15 }, done = { "9113520310", 0.55, 0.95 }, claim = { "9114631768", 0.45, 0.9 }, paper = { "9114518577", 0.3, 1 } }
for _, s in pairs(SOUNDS) do
	local snd = Instance.new("Sound")
	snd.SoundId, snd.Volume, snd.PlaybackSpeed, snd.Parent = "rbxassetid://" .. s[1], s[2], s[3], script
	s.snd = snd
end
local function sound(n) SoundService:PlayLocalSound(SOUNDS[n].snd) end
local function tween(o, t, goal, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end
local function box(parent, size, pos, color, radius, anchor)
	local f = Instance.new("Frame")
	f.Size, f.Position, f.BackgroundColor3, f.BorderSizePixel, f.AnchorPoint = size, pos, color, 0, anchor or Vector2.zero
	f.Parent = parent
	if radius then UI.addCorner(f, radius) end
	return f
end
local function holder(parent, size, pos, anchor)
	local f = box(parent, size, pos, P.White, nil, anchor)
	f.BackgroundTransparency = 1
	return f
end
local function plate(parent, size, pos, face, lip, radius, anchor) -- two-tone card, returns the shell and the face to put things on
	local shell = box(parent, size, pos, lip, radius, anchor)
	UI.addStroke(shell, 2.8, P.Ink)
	return shell, box(shell, UDim2.new(1, 0, 1, -5), UDim2.new(), face, radius)
end
local function text(parent, str, size, pos, px, color, stroke, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Font, l.Text, l.TextSize, l.TextColor3 = 1, UI.FontDisplay, str, px, color or P.White
	l.Size, l.Position, l.TextXAlignment, l.TextWrapped = size, pos, align or Enum.TextXAlignment.Center, true
	l.Parent = parent
	if stroke then UI.addTextStroke(l, stroke, P.Ink) end
	return l
end
local function fit(l, px) -- shrinks when the words get too long
	l.TextScaled = true
	Instance.new("UITextSizeConstraint", l).MaxTextSize = px
	return l
end
local function icon(parent, name, px, pos, anchor)
	return UI.makeIcon(parent, UI.Icons[name], UDim2.fromOffset(px, px), pos, anchor)
end
local function bar(parent, size, pos, k, color, words)
	local well = box(parent, size, pos, rgb(196, 164, 122), 8)
	UI.addStroke(well, 2, P.Ink)
	local fill = box(well, UDim2.fromScale(math.clamp(k, 0, 1), 1), UDim2.new(), color, 8)
	fill.Visible = k > 0.02
	local l = text(well, words, UDim2.fromScale(1, 1), UDim2.new(), math.min(15, size.Y.Offset - 3), P.White, 1.8)
	return fill, l
end
local function pop(o, from, t)
	local s = o:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", o)
	s.Scale = from or 0.7
	tween(s, t or 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	return s
end
local function clock(sec) sec = math.max(0, math.ceil(sec)) return string.format("%d:%02d", sec // 60, sec % 60) end

------------------------------------------------------------ reading the state
local function questOf(slot)
	if not state then return end
	if slot == "First" then
		return Quests.First.steps[state.First.s], state.First, Quests.First
	elseif Quests[slot] and state.chest then
		return Quests.at(slot, state[slot].s), state[slot], Quests[slot]
	end
	local i = tonumber(slot:match("^Day(%d)$"))
	if i and state.Daily then
		local p = state.Daily.q[i]
		if not p.got then return Quests.byId[state.Daily.ids[i]], p, { name = "TODAY", face = P.SkyFace, lip = P.SkyLip } end
	end
end
local function chestReady() return state and not state.chest and not Quests.First.steps[state.First.s] end
local function dayReady()
	if not state or not state.Daily or state.Daily.chest then return false end
	for _, q in ipairs(state.Daily.q) do if not q.got then return false end end
	return true
end
local SLOTS = { "First", "Hunt", "Grow", "Turf", "Day1", "Day2", "Day3" }
local function ready() -- everything that can be collected
	local t = {}
	if chestReady() then t[1] = "Chest" end
	for _, s in ipairs(SLOTS) do
		local q, p = questOf(s)
		if q and p.v >= q.need then t[#t + 1] = s end
	end
	if dayReady() then t[#t + 1] = "DailyChest" end
	return t
end
local function placeName(where) return where and (Quests.DYNAMIC[where] or Quests.PLACES[where][1]) end
local function amount(q, p)
	if q.kind == "heart" then return p.v .. " / " .. q.need .. " s" end
	return p.v .. " / " .. q.need
end

------------------------------------------------------------ the button and the small card, on the right
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "QuestHUD", false, true, 7
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui.Parent = pg

local Drawer = require(game:GetService("ReplicatedStorage"):WaitForChild("Drawer")) -- the buttons can be pushed off the screen
local rail = holder(Drawer.frame("Right", gui), UDim2.fromOffset(320, 66), UDim2.new(1, -16, 0.62, 0), Vector2.new(1, 0.5))
local btn = Instance.new("ImageButton")
btn.Name, btn.AnchorPoint, btn.Position = "QuestBtn", Vector2.new(0.5, 0.5), UDim2.new(1, -29, 0.5, 0)
btn.Parent = rail
UI.styleSidebarTile(btn, UI.Icons.quest, "QUESTS", rgb(255, 146, 60), rgb(190, 74, 24), 1)
local btnScale = Instance.new("UIScale", btn)
local badge = box(btn, UDim2.fromOffset(24, 24), UDim2.new(1, -2, 0, 2), P.CrimsonFace, 12, Vector2.new(0.5, 0.5))
badge.ZIndex = 20
UI.addStroke(badge, 2.4, P.Ink)
local badgeText = text(badge, "1", UDim2.fromScale(1, 1), UDim2.new(), 15, P.White, 1.6)
badgeText.ZIndex = 21
badge.Visible = false

local card = UI.makeButton({ name = "QuestCard", parent = rail, size = UDim2.fromOffset(238, 64), position = UDim2.new(1, -72, 0.5, 0), anchorPoint = Vector2.new(1, 0.5), text = "", faceColor = P.ForestBodyTop, lipColor = P.ForestWell, cornerRadius = 14 })
card.root.Visible = false
local cardScale = Instance.new("UIScale", card.root)
local face = card.face
local cIcon = icon(face, "quest", 42, UDim2.new(0, 27, 0.5, 0))
local cTask = fit(text(face, "", UDim2.new(1, -58, 0, 31), UDim2.fromOffset(52, 4), 15, P.White, 1.8, LEFT), 15)
local cWell = box(face, UDim2.new(1, -62, 0, 15), UDim2.fromOffset(52, 38), P.ForestWell, 7)
UI.addStroke(cWell, 2, P.Ink)
local cFill = box(cWell, UDim2.fromScale(0, 1), UDim2.new(), P.GoldFace, 7)
local cCount = text(cWell, "", UDim2.fromScale(1, 1), UDim2.new(), 13, P.White, 1.6)
local cClaim = text(face, "COLLECT!", UDim2.new(1, -60, 0, 20), UDim2.fromOffset(52, 34), 16, P.White, 2, LEFT)
for _, o in ipairs({ cIcon, cTask, cWell, cClaim }) do o.ZIndex = 9 end
cFill.ZIndex, cCount.ZIndex = 10, 11
local shown -- the slot on the card

local railScale = Instance.new("UIScale", rail)
local function layout()
	local h = gui.AbsoluteSize.Y
	local phone = Keys.touch()
	railScale.Scale = 1
	card.root.Position = UDim2.new(1, phone and 0 or -72, 0.5, phone and 64 or 0)
	if phone then -- in the upper right corner, the card below: the thumb needs the rest
		local k = Keys.screen()
		railScale.Scale = 0.72 * k
		rail.Position = UDim2.new(1, -8 * k, 0, 64 * k + 21 * k)
		player:SetAttribute("QuestRailY", 85 * k)
		return
	end
	-- under the combo counter, above the corner button
	local y = math.floor(math.min(math.max(h * 0.44 + 92, h * 0.6), h - 118))
	rail.Position = UDim2.new(1, -16, 0, y)
	player:SetAttribute("QuestRailY", y)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
Keys.Changed:Connect(layout)

function refreshCard()
	local open = ready()
	badge.Visible, badgeText.Text = #open > 0, tostring(#open)
	Drawer.mark("Right", "quests", #open)
	local slot
	if focus and os.clock() < focusUntil and (questOf(focus) or focus == "Chest") then slot = focus
	elseif open[1] then slot = open[1]
	elseif questOf("First") then slot = follow and "First"
	elseif follow and questOf(follow) then slot = follow end
	if slot ~= shown and slot then pop(card.root, 0.86, 0.25) end
	shown = slot
	card.root.Visible = slot ~= nil
	if not slot then return end
	local q, p, c = questOf(slot)
	local full = not q or p.v >= q.need
	local i = q and q.icon or slot == "Chest" and "pack_rare" or "calendar"
	cIcon.Image = UI.Icons[i]
	cTask.Text = q and (q.task or q.title) or slot == "Chest" and "First Sprouts is done!" or "All of today is done!"
	cWell.Visible, cClaim.Visible = not full, full
	card:setTheme(full and P.EmeraldFace or c.lip:Lerp(c.face, 0.35), full and P.EmeraldLip or UI.darken(c.lip, 0.6))
	if not full then
		cCount.Text = amount(q, p)
		cFill.BackgroundColor3 = P.GoldFace
		tween(cFill, 0.35, { Size = UDim2.fromScale(math.max(p.v / q.need, 0.001), 1) })
		cFill.Visible = p.v > 0
	end
end

------------------------------------------------------------ the arrow to where the quest is
local mark = holder(gui, UDim2.fromOffset(150, 76), UDim2.new(), Vector2.new(0.5, 0.3))
local markScale = Instance.new("UIScale", mark)
mark.Name, mark.Visible = "QuestMark", false -- BloomHUD keeps its markers off this one
local disc = box(mark, UDim2.fromOffset(44, 44), UDim2.fromScale(0.5, 0), P.GoldFace, 22, Vector2.new(0.5, 0))
UI.addStroke(disc, 2.8, P.Ink)
local markIcon = icon(disc, "quest", 34)
local markText = text(mark, "", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 50), 15, P.White, 2)
local bloomState = RS:WaitForChild("BloomState")
local function target(where, from) -- the closest spot, how near you have to be for the arrow to go away
	if where == "Garden" then return player:GetAttribute("GardenPosition"), 34 end
	if where == "Heart" then return bloomState:GetAttribute("Heart") == "Closed" and Bloom.HEART + Vector3.new(0, 14, 0) or nil, 40 end
	local list = Quests.PLACES[where] -- glowing hives have their own markers (BloomHUD)
	local best, bestD
	for i = 2, #(list or {}) do
		local d = (list[i] - from).Magnitude
		if not best or d < bestD then best, bestD = list[i], d end
	end
	return best, (where == "Ice" or where == "Void") and 80 or 40
end
local function drawMark()
	if player:GetAttribute("PipStep") then mark.Visible = false return end -- Pip shows the way (GuideClient)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local slot = questOf("First") and follow and "First" or follow
	local q, p, c = nil, nil, nil
	if slot then q, p, c = questOf(slot) end
	local at, near
	if q and root and q.where and p.v < q.need then at, near = target(q.where, root.Position) end
	local dist = at and (at - root.Position).Magnitude or 0
	mark.Visible = at ~= nil and dist > near
	if not mark.Visible then return end
	disc.BackgroundColor3, markIcon.Image, markText.Text = c.face, UI.Icons[q.icon], (Keys.touch() and "" or placeName(q.where) .. " ") .. math.floor(dist)
	local size = gui.AbsoluteSize
	local phone = Keys.touch()
	markScale.Scale = phone and 0.72 * Keys.screen() or 1
	local from, to = Vector2.new(130, 250), size - Vector2.new(96, 205)
	if phone then
		local k = Keys.screen()
		from, to = Vector2.new(150, 128) * k, size - Vector2.new(350, 130) * k
	end
	local mid, half = (from + to) / 2, (to - from) / 2
	local v = workspace.CurrentCamera:WorldToViewportPoint(at)
	local d = Vector2.new(v.X, v.Y) - mid
	if v.Z < 0 then d = -d.Unit * 5000 end
	local over = math.max(math.abs(d.X) / half.X, math.abs(d.Y) / half.Y, 1)
	local x, y = mid.X + d.X / over, mid.Y + d.Y / over
	if not phone and x > size.X - 390 and math.abs(y - rail.Position.Y.Offset) < 86 then y = rail.Position.Y.Offset - 86 end -- not on top of the card
	if not phone and x > size.X - 160 and y > rail.Position.Y.Offset - 200 and y < rail.Position.Y.Offset then x = size.X - 160 end -- and not on the two buttons above it
	mark.Position = UDim2.fromOffset(x, y)
end

------------------------------------------------------------ the window
local win = Instance.new("ScreenGui")
win.Name, win.ResetOnSpawn, win.IgnoreGuiInset, win.DisplayOrder, win.Enabled = "QuestWindow", false, true, 46, false
win.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
win.Parent = pg
local dim = Instance.new("TextButton", win)
dim.Size, dim.BackgroundColor3, dim.BackgroundTransparency, dim.BorderSizePixel, dim.AutoButtonColor, dim.Text = UDim2.fromScale(1, 1), rgb(10, 16, 13), 0.45, 0, false, ""
local modal = UI.makeModalWindow(dim, { name = "QuestModal", title = "QUESTS", headerIcon = UI.Icons.quest, width = 806, height = 588, position = UDim2.fromScale(0.5, 0.5), headerFaceColor = rgb(255, 146, 60), headerLipColor = rgb(190, 74, 24), theme = "cream", maxScaleHeightMargin = 56, zIndex = 1 })
local shield = Instance.new("TextButton", modal.outer) -- clicks on the paper do not close it
shield.Size, shield.BackgroundTransparency, shield.Text, shield.ZIndex, shield.AutoButtonColor = UDim2.fromScale(1, 1), 1, "", 1, false
local page = holder(modal.body, UDim2.new(1, -36, 1, -58), UDim2.fromOffset(18, 48))
page.ZIndex = 5
local flyers = holder(win, UDim2.fromScale(1, 1), UDim2.new())
flyers.ZIndex = 60

-- Barnaby's head, looking out of a round window
local function portrait(parent, pos)
	local ring = box(parent, UDim2.fromOffset(58, 58), pos, P.SkyFace, 29)
	UI.addStroke(ring, 2.8, P.Ink)
	local shop = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("GardenerShop")
	local npc = shop and shop:FindFirstChild("Gardener")
	if npc and npc:FindFirstChild("Head") then
		local vp = Instance.new("ViewportFrame")
		vp.Size, vp.BackgroundTransparency, vp.Ambient, vp.LightColor, vp.ZIndex = UDim2.fromScale(1, 1), 1, rgb(210, 210, 210), rgb(255, 255, 255), 2
		UI.addCorner(vp, 29)
		local w = Instance.new("Model", vp)
		for _, n in ipairs(npc:GetChildren()) do if n:IsA("BasePart") and n.Name ~= "HumanoidRootPart" then n:Clone().Parent = w end end
		local cam = Instance.new("Camera", vp)
		local head = npc.Head.CFrame
		cam.FieldOfView = 34
		cam.CFrame = CFrame.lookAt((head * CFrame.new(0.9, 0.35, -6.4)).Position, head.Position + Vector3.new(0, 0.05, 0))
		vp.CurrentCamera = cam
		vp.Parent = ring
	else
		icon(ring, "quest", 44)
	end
end

local function chips(parent, r, pos, align) -- what you get
	local row = holder(parent, UDim2.new(1, -16, 0, 34), pos)
	local l = Instance.new("UIListLayout", row)
	l.FillDirection, l.Padding, l.VerticalAlignment, l.SortOrder = Enum.FillDirection.Horizontal, UDim.new(0, 6), Enum.VerticalAlignment.Center, Enum.SortOrder.LayoutOrder
	l.HorizontalAlignment = align or Enum.HorizontalAlignment.Center
	local egg = Eggs[r.egg]
	for i, e in ipairs({ { r.pack and PACK_ICON[r.pack], r.pack, PACK_COLOR[r.pack] }, { egg and egg.icon, r.egg, egg and egg.face }, { r.gold and "coin", r.gold, P.GoldFace }, { r.nectar and "nectar", r.nectar, rgb(255, 172, 66) } }) do
		if e[1] then
			local words = tostring(e[2])
			local c = box(row, UDim2.fromOffset(40 + #words * 8.6, 28), UDim2.new(), e[3], 10)
			c.LayoutOrder = i
			UI.addStroke(c, 2.2, P.Ink)
			icon(c, e[1], 32, UDim2.new(0, 14, 0.5, -1))
			text(c, words, UDim2.new(1, -34, 1, 0), UDim2.fromOffset(31, 0), 15, P.White, 1.8, LEFT)
		end
	end
	return row
end

local busy, held = false, false -- held: an animation is showing something that must not be redrawn yet
local wantPack
local function setOpen(on)
	if on == win.Enabled then return end
	win.Enabled = on
	sound("paper")
	if on then
		if _G.CloseShopWindow then _G.CloseShopWindow() end
		held = false
		render(true)
		local ts = modal.fitScale()
		modal.scale.Scale = ts * 0.78
		tween(modal.scale, 0.24, { Scale = ts }, Enum.EasingStyle.Back)
	end
end
_G.ToggleQuests = function() setOpen(not win.Enabled) end

-- the rewards jump out of the button and fly to where they are kept
local function fly(from, r)
	local size, zero = flyers.AbsoluteSize, flyers.AbsolutePosition
	from -= zero
	local n = 0
	local function one(img, to, count)
		for i = 1, count do
			local ic = icon(flyers, img, 44, UDim2.fromOffset(from.X, from.Y))
			ic.ZIndex = 61
			n += 1
			local a = n * 2.4
			local out = from + Vector2.new(math.cos(a), math.sin(a) * 0.7) * (46 + (n % 3) * 18)
			tween(ic, 0.26, { Position = UDim2.fromOffset(out.X, out.Y) }, Enum.EasingStyle.Back)
			task.delay(0.3 + i * 0.05, function()
				tween(ic, 0.42, { Position = UDim2.fromOffset(to.X, to.Y), Size = UDim2.fromOffset(24, 24) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				task.wait(0.42)
				ic:Destroy()
			end)
		end
	end
	if r.egg then
		local b = pg:FindFirstChild("SideHUD") and pg.SideHUD:FindFirstChild("WeaponsBtn")
		one(Eggs[r.egg].icon, b and b.AbsolutePosition + b.AbsoluteSize / 2 - zero or Vector2.new(size.X - 45, size.Y * 0.7), 1)
	end
	if r.gold then one("coin", Vector2.new(36, size.Y - 140), math.clamp(r.gold // 40, 3, 8)) end
	if r.nectar then
		local jar = page:FindFirstChild("NectarChip", true)
		local bar = pg:FindFirstChild("NatureHUD") and pg.NatureHUD.Currencies:FindFirstChild("NectarJar")
		jar = win.Enabled and jar or bar
		local to = jar and jar.AbsolutePosition + Vector2.new(20, jar.AbsoluteSize.Y / 2) - zero or Vector2.new(60, size.Y - 90)
		one("nectar", to, math.clamp(r.nectar // 5, 1, 5))
	end
end
local function collect(slot, from, plateOf, quiet) -- quiet: a pack goes into the bag instead of opening right away
	if busy then return end
	busy = true
	local ok, got = pcall(function() return Claim:InvokeServer(slot) end)
	if ok and got then
		sound("claim")
		if focus == slot then focus = nil end
		flyers.Parent = win.Enabled and win or gui
		fly(from, got)
		local wasOpen = win.Enabled
		if plateOf and wasOpen then
			held = true
			local stamp = text(plateOf, "DONE!", UDim2.fromOffset(210, 60), UDim2.fromScale(0.5, 0.45), 46, P.EmeraldFace, 3.4)
			stamp.AnchorPoint, stamp.Rotation, stamp.ZIndex = Vector2.new(0.5, 0.5), -12, 40
			local s = Instance.new("UIScale", stamp)
			s.Scale = 2.4
			tween(s, 0.22, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		task.wait(got.pack and 0.85 or 0.8)
		held = false
		if got.pack and not quiet and _G.OpenPackScene and _G.OpenPackScene(got.pack, function() if wasOpen then setOpen(true) end end) then
			win.Enabled = false -- slash it open right away, or keep it for later
		else
			render(true)
		end
	end
	busy = false
end

-- one quest, big enough to read at a glance
local function questCard(parent, slot, size, pos)
	local q, p, c = questOf(slot)
	local full = p.v >= q.need
	local shell, f = plate(parent, size, pos, c.face, c.lip, 16)
	shell.Name = slot
	icon(f, c.icon, 36, UDim2.fromOffset(24, 19))
	text(f, c.name, UDim2.new(1, -96, 0, 30), UDim2.fromOffset(46, 4), 18, P.White, 2.2, LEFT)
	text(f, math.min(p.s, #c.steps + 1) > #c.steps and "ALL DONE" or p.s .. "/" .. #c.steps, UDim2.fromOffset(80, 30), UDim2.new(1, -90, 0, 4), 15, P.White, 1.8, Enum.TextXAlignment.Right)
	local inner = box(f, UDim2.new(1, -14, 0, 218), UDim2.fromOffset(7, 38), PANEL, 12)
	UI.addStroke(inner, 2, P.Ink)
	local art = icon(inner, q.icon, 62, UDim2.fromOffset(38, 38))
	if full then pop(art, 0.6, 0.5) end
	fit(text(inner, q.title, UDim2.new(1, -82, 0, 24), UDim2.fromOffset(74, 6), 18, DARK, nil, LEFT), 18)
	fit(text(inner, q.task, UDim2.new(1, -82, 0, 38), UDim2.fromOffset(74, 30), 15, SOFT, nil, LEFT), 15).TextYAlignment = Enum.TextYAlignment.Top
	bar(inner, UDim2.new(1, -20, 0, 20), UDim2.fromOffset(10, 78), p.v / q.need, full and P.EmeraldFace or c.face, full and "DONE" or amount(q, p))
	if q.kind == "types" then -- who is still missing
		local n = math.min(#q.who, 7) -- two rows when there are more than seven
		local two = #q.who > 7
		for i, w in ipairs(q.who) do
			local row = math.floor((i - 1) / n)
			local inRow = math.min(n, #q.who - row * n)
			local on = p.set and p.set[w]
			local ic = icon(inner, Quests.CRITTER_ICONS[w], two and 20 or 32, UDim2.new(((i - 1) % n + 0.5 + (n - inRow) / 2) / n, 0, 0, two and 108 + row * 19 or 117))
			if not on then ic.ImageColor3, ic.ImageTransparency = rgb(90, 70, 70), 0.45 end
		end
	else
		local where = placeName(q.where)
		text(inner, q.within and "Time: " .. clock(q.within) .. " from the first hit" or where and "At: " .. where or "Anywhere", UDim2.new(1, -16, 0, 20), UDim2.fromOffset(8, 105), 14, SOFT)
	end
	chips(inner, q.reward, UDim2.fromOffset(8, 136))
	local on = follow == slot
	local b = UI.makeButton({
		name = full and "Collect" or "Go", parent = inner, size = UDim2.new(1, -40, 0, 38), position = UDim2.new(0.5, 0, 1, -7), anchorPoint = Vector2.new(0.5, 1), text = full and "COLLECT!" or on and "FOLLOWING" or "FOLLOW",
		textSize = 19, faceColor = full and P.EmeraldFace or on and P.GoldFace or P.SlateFace, lipColor = full and P.EmeraldLip or on and P.GoldLip or P.SlateLip, cornerRadius = 11,
	})
	if full then
		local s = Instance.new("UIScale", b.root)
		TweenService:Create(s, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.05 }):Play()
	end
	b.root.MouseButton1Click:Connect(function()
		if full then
			collect(slot, b.root.AbsolutePosition + b.root.AbsoluteSize / 2, inner)
		else
			follow = follow ~= slot and slot or nil
			focus = nil
			sound("tick")
			render(true)
			refreshCard()
		end
	end)
	if state.dev and not full then
		local d = UI.makeButton({ parent = f, size = UDim2.fromOffset(64, 22), position = UDim2.new(1, -8, 1, -6), anchorPoint = Vector2.new(1, 1), text = "DEV: DO IT", textSize = 11, faceColor = P.SlateFace, lipColor = P.SlateLip, cornerRadius = 7, lipHeight = 3, strokeThickness = 2, zIndex = 8 })
		d.root.MouseButton1Click:Connect(function() DevFinish:FireServer(slot) end)
	end
	local after = c.steps[p.s + 1] or c.loop
	if after then
		icon(f, "lock", 24, UDim2.new(0, 20, 1, -17))
		local l = fit(text(f, after == q and "Then a fresh one" or "Next: " .. after.title, UDim2.new(1, state.dev and -112 or -44, 0, 20), UDim2.new(0, 36, 1, -27), 14, P.White, 1.6, LEFT), 14)
		l.TextWrapped = false
	end
	return shell
end

local function topRow() -- Barnaby has something to say about the quest you follow
	local slot = questOf("First") and "First" or follow or "Hunt"
	local q = questOf(slot)
	local line = chestReady() and "Look at you! Your thumb is turning green." or q and q.line or "Pick whatever you like."
	portrait(page, UDim2.fromOffset(2, 2))
	local bubble = box(page, UDim2.new(1, -240, 0, 44), UDim2.fromOffset(76, 9), P.White, 14)
	UI.addStroke(bubble, 2.4, P.Ink)
	local tail = box(page, UDim2.fromOffset(14, 14), UDim2.fromOffset(76, 31), P.White, 2, Vector2.new(0.5, 0.5))
	tail.Rotation, tail.ZIndex = 45, 2
	bubble.ZIndex = 1
	fit(text(page, "\"" .. line .. "\"", UDim2.new(1, -268, 0, 40), UDim2.fromOffset(90, 11), 18, DARK, nil, LEFT), 18).ZIndex = 3
	local jar = box(page, UDim2.fromOffset(142, 40), UDim2.new(1, -144, 0, 11), rgb(255, 172, 66), 13)
	jar.Name = "NectarChip"
	UI.addStroke(jar, 2.6, P.Ink)
	icon(jar, "nectar", 50, UDim2.new(0, 22, 0.5, -3))
	text(jar, tostring(state.nectar), UDim2.new(1, -54, 0, 24), UDim2.fromOffset(50, 2), 21, P.White, 2.2, LEFT)
	text(jar, "NECTAR", UDim2.new(1, -54, 0, 12), UDim2.fromOffset(50, 24), 11, P.White, 1.4, LEFT)
end

local function firstChapter()
	local C = Quests.First
	local _, f = plate(page, UDim2.new(1, 0, 0, 96), UDim2.fromOffset(0, 72), C.face, C.lip, 16)
	text(f, "FIRST SPROUTS", UDim2.fromOffset(300, 24), UDim2.fromOffset(16, 6), 20, P.White, 2.4, LEFT)
	local n = #C.steps + 1
	text(f, math.min(state.First.s, n) .. " of " .. n .. " stamps", UDim2.fromOffset(240, 24), UDim2.new(1, -256, 0, 6), 17, P.White, 2, Enum.TextXAlignment.Right)
	local w = 668 / n
	local line = box(f, UDim2.fromOffset(w * (n - 1) + 40, 8), UDim2.fromOffset(16 + w / 2, 58), C.lip, 4)
	line.ZIndex = 1
	for i = 1, n do -- the first stamp is a present, so nobody starts at zero
		local got, now = i <= state.First.s, i == state.First.s + 1
		local s = box(f, UDim2.fromOffset(48, 48), UDim2.fromOffset(16 + w * (i - 0.5), 61), got and P.GoldFace or now and P.White or UI.darken(C.face, 0.72), 24, Vector2.new(0.5, 0.5))
		s.ZIndex = 2
		UI.addStroke(s, 2.6, P.Ink)
		local ic = icon(s, i == 1 and "leaf_sprig" or C.steps[i - 1].icon, 36)
		if not got and not now then ic.ImageColor3, ic.ImageTransparency = rgb(40, 60, 40), 0.35 end
		if got then icon(s, "check", 26, UDim2.fromScale(0.92, 0.9)).ZIndex = 5 end
		if i == state.First.s and i > 1 then pop(s, 0.4, 0.4) end
	end
	icon(f, "pack_rare", 66, UDim2.new(1, -36, 0, 60)).ZIndex = 4

	if chestReady() then
		local _, g = plate(page, UDim2.new(1, 0, 0, 232), UDim2.fromOffset(0, 184), P.GoldFace, P.GoldLip, 16)
		local art = icon(g, "pack_rare", 150, UDim2.new(0, 120, 0.5, -2))
		TweenService:Create(art, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 6 }):Play()
		text(g, "CHAPTER DONE!", UDim2.fromOffset(470, 44), UDim2.fromOffset(250, 24), 36, P.White, 3)
		text(g, "Three quest lines and a few small ones every day are waiting behind this.", UDim2.fromOffset(430, 40), UDim2.fromOffset(270, 70), 17, DARK)
		chips(g, C.chest, UDim2.fromOffset(0, 116)).Size = UDim2.fromOffset(968, 34)
		local b = UI.makeButton({ name = "Collect", parent = g, size = UDim2.fromOffset(260, 48), position = UDim2.fromOffset(485, 212), anchorPoint = Vector2.new(0.5, 1), text = "OPEN IT!", textSize = 24, faceColor = P.EmeraldFace, lipColor = P.EmeraldLip })
		b.root.MouseButton1Click:Connect(function() collect("Chest", b.root.AbsolutePosition + b.root.AbsoluteSize / 2) end)
	else
		-- the step you are on, wide
		local q, p = questOf("First")
		local full = p.v >= q.need
		local shell, g = plate(page, UDim2.new(1, 0, 0, 232), UDim2.fromOffset(0, 184), PANEL, rgb(214, 180, 132), 16)
		local sun = box(g, UDim2.fromOffset(170, 170), UDim2.new(0, 112, 0.5, 0), UI.lighten(C.face, 0.55), 85, Vector2.new(0.5, 0.5))
		UI.addStroke(sun, 2.6, P.Ink)
		pop(icon(sun, q.icon, 132), 0.7, 0.4)
		text(g, q.title, UDim2.fromOffset(500, 34), UDim2.fromOffset(222, 14), 30, DARK, nil, LEFT)
		local place = placeName(q.where)
		text(g, q.task .. (place and not q.task:lower():find(place:lower(), 1, true) and "   (" .. place .. ")" or ""), UDim2.fromOffset(500, 24), UDim2.fromOffset(222, 50), 19, SOFT, nil, LEFT)
		bar(g, UDim2.fromOffset(500, 26), UDim2.fromOffset(222, 84), p.v / q.need, full and P.EmeraldFace or P.GoldFace, full and "DONE" or amount(q, p))
		text(g, "You get", UDim2.fromOffset(80, 34), UDim2.fromOffset(222, 124), 17, SOFT, nil, LEFT)
		chips(g, q.reward, UDim2.fromOffset(296, 124), Enum.HorizontalAlignment.Left)
		local b = UI.makeButton({ name = full and "Collect" or "Go", parent = g, size = UDim2.fromOffset(240, 46), position = UDim2.fromOffset(222, 168), text = full and "COLLECT!" or follow and "FOLLOWING" or "SHOW ME", textSize = 22, faceColor = full and P.EmeraldFace or follow and P.GoldFace or P.SkyFace, lipColor = full and P.EmeraldLip or follow and P.GoldLip or P.SkyLip })
		if full then
			local s = Instance.new("UIScale", b.root)
			TweenService:Create(s, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.05 }):Play()
		end
		b.root.MouseButton1Click:Connect(function()
			if full then
				collect("First", b.root.AbsolutePosition + b.root.AbsoluteSize / 2, g)
			else
				follow = not follow and "Hunt" or nil
				sound("tick")
				render(true)
				refreshCard()
			end
		end)
		if state.dev and not full then
			local d = UI.makeButton({ parent = g, size = UDim2.fromOffset(110, 32), position = UDim2.fromOffset(480, 175), text = "DEV: DO IT", textSize = 14, faceColor = P.SlateFace, lipColor = P.SlateLip })
			d.root.MouseButton1Click:Connect(function() DevFinish:FireServer("First") end)
		end
	end
	-- what is waiting behind it
	local names = { Quests.Hunt, Quests.Grow, Quests.Turf, { name = "EVERY DAY", icon = "calendar", face = P.SkyFace, lip = P.SkyLip } }
	for i, c in ipairs(names) do
		local shell, g = plate(page, UDim2.new(0.25, -9, 0, 76), UDim2.new((i - 1) / 4, (i - 1) * 3, 0, 432), c.face:Lerp(rgb(120, 116, 110), 0.55), c.lip:Lerp(rgb(80, 76, 72), 0.55), 14)
		icon(g, c.icon, 50, UDim2.new(0, 34, 0.5, 0)).ImageTransparency = 0.25
		text(g, c.name, UDim2.new(1, -66, 0, 22), UDim2.fromOffset(62, 14), 16, P.White, 2, LEFT)
		text(g, "after the chest", UDim2.new(1, -66, 0, 18), UDim2.fromOffset(62, 36), 13, P.White, 1.4, LEFT)
		icon(shell, "lock", 30, UDim2.new(1, -8, 0, 8)).ZIndex = 6
	end
end

local dayClock
local function daily(y)
	local D = state.Daily
	local _, f = plate(page, UDim2.new(1, 0, 0, 122), UDim2.fromOffset(0, y), P.SkyFace, P.SkyLip, 16)
	icon(f, "calendar", 58, UDim2.fromOffset(52, 40))
	text(f, "TODAY", UDim2.fromOffset(94, 22), UDim2.fromOffset(6, 66), 18, P.White, 2.2)
	dayClock = text(f, "", UDim2.fromOffset(98, 16), UDim2.fromOffset(4, 90), 12, P.White, 1.4)
	for i = 1, 3 do
		local q, p = Quests.byId[D.ids[i]], D.q[i]
		local full = p.v >= q.need
		local g = box(f, UDim2.fromOffset(176, 98), UDim2.fromOffset(106 + (i - 1) * 184, 9), p.got and UI.lighten(P.EmeraldFace, 0.55) or PANEL, 12)
		UI.addStroke(g, 2.2, P.Ink)
		icon(g, q.icon, 40, UDim2.fromOffset(26, 25))
		fit(text(g, q.title, UDim2.new(1, -56, 0, 38), UDim2.fromOffset(50, 6), 15, DARK, nil, LEFT), 15)
		if p.got then
			icon(g, "check", 42, UDim2.new(0.5, 0, 0, 70))
		elseif full then
			local b = UI.makeButton({ parent = g, size = UDim2.new(1, -20, 0, 36), position = UDim2.new(0.5, 0, 1, -8), anchorPoint = Vector2.new(0.5, 1), text = "COLLECT!", textSize = 16, faceColor = P.EmeraldFace, lipColor = P.EmeraldLip, cornerRadius = 10 })
			b.root.MouseButton1Click:Connect(function() collect("Day" .. i, b.root.AbsolutePosition + b.root.AbsoluteSize / 2, g) end)
		else
			bar(g, UDim2.new(1, -16, 0, 17), UDim2.fromOffset(8, 48), p.v / q.need, P.SkyFace, amount(q, p))
			local r = chips(g, q.reward, UDim2.fromOffset(8, 68), Enum.HorizontalAlignment.Left)
			Instance.new("UIScale", r).Scale = 0.82
			if state.dev then
				local d = UI.makeButton({ parent = g, size = UDim2.fromOffset(44, 20), position = UDim2.new(1, -6, 1, -5), anchorPoint = Vector2.new(1, 1), text = "DEV", textSize = 11, faceColor = P.SlateFace, lipColor = P.SlateLip, cornerRadius = 7, lipHeight = 3, strokeThickness = 2 })
				d.root.MouseButton1Click:Connect(function() DevFinish:FireServer("Day" .. i) end)
			end
		end
	end
	local n = 0
	for _, q in ipairs(D.q) do if q.got then n += 1 end end
	local can = dayReady()
	local art = icon(f, PACK_ICON[Quests.DailyChest.pack], 70, UDim2.new(1, -72, 0, 38))
	local egg = icon(f, Eggs[Quests.DailyChest.egg].icon, 50, UDim2.new(1, -34, 0, 46))
	egg.ZIndex = art.ZIndex + 1
	if D.chest then
		art.ImageTransparency, egg.ImageTransparency = 0.5, 0.5
		icon(f, "check", 46, UDim2.new(1, -50, 0, 46)).ZIndex = 6
		text(f, "See you tomorrow", UDim2.fromOffset(110, 30), UDim2.new(1, -112, 0, 80), 14, P.White, 1.8)
	elseif can then
		local b = UI.makeButton({ parent = f, size = UDim2.fromOffset(100, 36), position = UDim2.new(1, -56, 1, -8), anchorPoint = Vector2.new(0.5, 1), text = "OPEN!", textSize = 18, faceColor = P.EmeraldFace, lipColor = P.EmeraldLip, cornerRadius = 10 })
		b.root.MouseButton1Click:Connect(function() collect("DailyChest", b.root.AbsolutePosition + b.root.AbsoluteSize / 2) end)
	else
		text(f, n .. " / 3", UDim2.fromOffset(100, 22), UDim2.new(1, -106, 0, 72), 19, P.White, 2.2)
		text(f, "all three", UDim2.fromOffset(100, 16), UDim2.new(1, -106, 0, 93), 12, P.White, 1.4)
	end
end

function render(force)
	if not win.Enabled or not state or held and not force then return end
	page:ClearAllChildren()
	dayClock = nil
	topRow()
	if not state.chest then
		firstChapter()
	else
		for i, slot in ipairs(Quests.ORDER) do questCard(page, slot, UDim2.fromOffset(248, 298), UDim2.fromOffset((i - 1) * 261, 72)) end
		if state.Daily then daily(386) end
	end
end

-- what the player is following, for Pip
function _G.QuestFollowing()
	local slot = questOf("First") and "First" or follow
	if slot then return questOf(slot) end
end

------------------------------------------------------------ input
btn.MouseButton1Click:Connect(_G.ToggleQuests)
modal.closeBtn.MouseButton1Click:Connect(function() setOpen(false) end)
dim.MouseButton1Click:Connect(function() setOpen(false) end)
card.root.MouseButton1Click:Connect(function()
	local slot = shown
	if not slot then return end
	local q, p = questOf(slot)
	if slot == "Chest" or slot == "DailyChest" or not q then
		setOpen(true) -- chests are opened in the window, that is half the fun
	elseif p.v >= q.need then
		collect(slot, card.root.AbsolutePosition + Vector2.new(40, 30))
	else
		setOpen(true)
	end
end)
UIS.InputBegan:Connect(function(input, typing)
	if typing then return end
	if input.KeyCode == Enum.KeyCode.J and gui.Enabled then setOpen(not win.Enabled) end
end)

------------------------------------------------------------ news from the server
Sync.OnClientEvent:Connect(function(new)
	local old = state
	state = new
	gui.Enabled = true
	if follow and not questOf(follow) and state.chest then follow = "Hunt" end
	if old then
		local moved, done
		for _, s in ipairs(SLOTS) do
			local q, p = questOf(s)
			local i = s:match("^Day(%d)$")
			local before = i and old.Daily and state.Daily and old.Daily.ends == state.Daily.ends and old.Daily.q[tonumber(i)] or not i and old[s]
			if q and before and (i or before.s == p.s) and p.v > before.v then
				if p.v >= q.need then done = s else moved = moved or s end
			end
		end
		if done or moved then
			focus, focusUntil = done or moved, os.clock() + (done and 6 or 3.5)
			sound(done and "done" or "tick")
			cardScale.Scale = done and 1.22 or 1.08
			tween(cardScale, done and 0.5 or 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
	refreshCard()
	render()
end)

RunService.RenderStepped:Connect(drawMark)
task.spawn(function() -- slow things: the boss clock, the time until tomorrow, a wobble when something waits
	local t, waits = 0, 0
	while true do
		task.wait(0.1)
		t += 1
		if state and gui.Enabled then
			if focus and os.clock() > focusUntil then focus = nil refreshCard() end
			-- while Pip is around nobody gets stuck on a reward they did not click
			local fq, fp = questOf("First")
			waits = player:GetAttribute("PipStep") and fq and fp.v >= fq.need and not win.Enabled and not busy and waits + 1 or 0
			if waits > 65 then
				waits = 0
				task.spawn(collect, "First", card.root.AbsolutePosition + Vector2.new(40, 30), nil, true)
			end
			local q, p = questOf("Hunt")
			local start = player:GetAttribute("QuestClock")
			if q and q.within and start and p.v < q.need then
				local left = q.within - (workspace:GetServerTimeNow() - start)
				if shown ~= "Hunt" or focus ~= "Hunt" then focus = "Hunt" focusUntil = os.clock() + 1.5 refreshCard() end
				focusUntil = os.clock() + 1.5
				cIcon.Image = UI.Icons.clock
				cCount.Text = left > 0 and clock(left) or "Too slow! Let it heal first"
				cFill.Visible, cFill.Size = left > 0, UDim2.fromScale(math.clamp(left / q.within, 0.001, 1), 1)
				cFill.BackgroundColor3 = left < 20 and P.CrimsonFace or P.GoldFace
			end
			if dayClock and dayClock.Parent then
				local s = math.max(0, state.Daily.ends - workspace:GetServerTimeNow())
				dayClock.Text = s > 3600 and string.format("new in %d h", math.ceil(s / 3600)) or string.format("new in %d min", math.ceil(s / 60))
			end
			if badge.Visible and t % 26 == 0 and not win.Enabled then
				btnScale.Scale = 1.14
				tween(btnScale, 0.6, { Scale = 1 }, Enum.EasingStyle.Elastic)
			end
		end
	end
end)

layout()
do -- a picture needs a moment the first time it is shown: keep them all ready, tiny and unseen
	local keep = holder(gui, UDim2.fromOffset(4, 4), UDim2.new(), Vector2.zero)
	for _, n in ipairs({ "quest", "nectar", "paw", "water", "hive", "shield", "clock", "duel", "crown", "calendar", "check", "mob_thief", "mob_lurker", "mob_roller", "mob_snapper", "mob_gulper", "mob_fuse", "mob_raptor", "mob_krug", "mob_violet", "mob_hound", "mob_stump", "mob_peng", "mob_prickle", "mob_burble", "mob_chili", "boss_ice", "boss_void", "pack_common", "pack_rare", "pack_legendary" }) do
		if UI.Icons[n] then icon(keep, n, 4, UDim2.fromOffset(2, 2)).ImageTransparency = 0.999 end
	end
end
task.wait(1)
Sync:FireServer()
