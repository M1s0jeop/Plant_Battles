-- SkinClient: the skin hall (every plant and its three abilities on a turntable you drag, the looks to try, buy and wear), the nectar that flies into
-- the bar on the left when you earn some, and the fairy lights on the Christmas plants. The rules are in SkinHandler, the skins in PlantSkins,
-- the turntable in Showcase, the places in ShowScenes, the models of the abilities in AbilityExhibits.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Tags = game:GetService("CollectionService")

local UI = require(RS:WaitForChild("PlantUIKit"))
local Skins = require(RS:WaitForChild("PlantSkins"))
local PlantVisuals = require(RS:WaitForChild("PlantVisuals"))
local Prog = require(RS:WaitForChild("PlantProgression"))
local Showcase = require(RS:WaitForChild("Showcase"))
local Exhibits = require(RS:WaitForChild("AbilityExhibits"))
local P, rgb = UI.Palette, Color3.fromRGB
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local remotes = RS:WaitForChild("SkinRemotes")
local Get, Pick = remotes:WaitForChild("Get"), remotes:WaitForChild("Pick")

local DARK, SOFT, LEFT = rgb(60, 42, 38), rgb(134, 104, 84), Enum.TextXAlignment.Left
local PANEL, FACE, LIP = rgb(255, 250, 232), rgb(255, 118, 150), rgb(176, 42, 88)
local HONEY, HONEY2 = rgb(255, 172, 66), rgb(190, 100, 20)
local SEASON = { Christmas = "santa_hat" } -- the picture on the card

------------------------------------------------------------ little helpers
local SOUNDS = { tick = { "9113929167", 0.22, 1.15 }, buy = { "9114631768", 0.5, 0.85 }, wear = { "9113520310", 0.4, 1 }, paper = { "9114518577", 0.3, 1 }, no = { "9113929167", 0.35, 0.7 }, drop = { "9114631768", 0.16, 1.05 } }
for _, s in pairs(SOUNDS) do
	local snd = Instance.new("Sound")
	snd.SoundId, snd.Volume, snd.PlaybackSpeed, snd.Parent = "rbxassetid://" .. s[1], s[2], s[3], script
	s.snd = snd
end
local function sound(n) SoundService:PlayLocalSound(SOUNDS[n].snd) end
local function tween(ob, t, goal, style, dir)
	local tw = TweenService:Create(ob, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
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
local function plate(parent, size, pos, face, lip, radius, anchor)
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
local function icon(parent, image, px, pos, anchor) return UI.makeIcon(parent, image, UDim2.fromOffset(px, px), pos, anchor) end
local function pop(ob, from, t)
	local s = ob:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", ob)
	s.Scale = from
	tween(s, t or 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
end
local function jar() return player:GetAttribute("NectarJar") or 0 end

------------------------------------------------------------ the hall: buttons around the turntable
local win = Instance.new("ScreenGui")
win.Name, win.ResetOnSpawn, win.IgnoreGuiInset, win.DisplayOrder, win.Enabled = "SkinHall", false, true, 46, false
win.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
win.Parent = pg
local pad = Instance.new("TextButton", win) -- the whole screen: drag it
pad.Name, pad.Size, pad.BackgroundTransparency, pad.Text, pad.AutoButtonColor, pad.Modal, pad.Selectable = "Pad", UDim2.fromScale(1, 1), 1, "", false, true, false

local groups = {} -- the four sides of the screen: they slide in, and get smaller on small screens
local function group(name, size, anchor, rest, away)
	local f = holder(win, size, away, anchor)
	f.Name = name
	local s = Instance.new("UIScale", f)
	groups[#groups + 1] = { f = f, s = s, rest = rest, away = away }
	return f
end
local LEFT_W, RIGHT_W, BOTTOM_H, TOP_H = 158, 306, 178, 78
local left = group("Plants", UDim2.new(0, LEFT_W, 1, 0), Vector2.new(0, 0), UDim2.new(), UDim2.fromOffset(-240, 0))
local right = group("Looks", UDim2.new(0, RIGHT_W, 1, 0), Vector2.new(1, 0), UDim2.fromScale(1, 0), UDim2.new(1, 380, 0, 0))
local bottom = group("Things", UDim2.fromOffset(560, BOTTOM_H), Vector2.new(0.5, 1), UDim2.fromScale(0.5, 1), UDim2.new(0.5, 0, 1, 230))
local top = group("Name", UDim2.fromOffset(520, TOP_H), Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0), UDim2.new(0.5, 0, 0, -120))

local sign, signFace = plate(left, UDim2.fromOffset(142, 46), UDim2.fromOffset(12, 12), FACE, LIP, 13)
UI.addGloss(signFace, 0.44, 0.65, 13)
icon(signFace, UI.Icons.skins, 46, UDim2.new(0, 24, 0.5, -1)).Rotation = -8
text(signFace, "SKINS", UDim2.new(1, -50, 1, 0), UDim2.fromOffset(46, 0), 23, P.White, 2.4, LEFT)
local shelfShell, shelf = plate(left, UDim2.fromOffset(142, 483), UDim2.fromOffset(12, 70), PANEL, rgb(206, 184, 150), 15)
local strip = Instance.new("ScrollingFrame", shelf) -- all plants
strip.Size, strip.Position, strip.BackgroundTransparency, strip.BorderSizePixel = UDim2.new(1, 0, 1, -8), UDim2.fromOffset(0, 4), 1, 0
strip.ScrollBarThickness, strip.ScrollingDirection, strip.ScrollBarImageColor3 = 4, Enum.ScrollingDirection.Y, SOFT
strip.CanvasSize, strip.AutomaticCanvasSize = UDim2.new(), Enum.AutomaticSize.Y
local grid = Instance.new("UIGridLayout", strip)
grid.CellSize, grid.CellPadding, grid.SortOrder, grid.HorizontalAlignment = UDim2.fromOffset(58, 58), UDim2.fromOffset(8, 8), Enum.SortOrder.LayoutOrder, Enum.HorizontalAlignment.Center
local edge = Instance.new("UIPadding", strip)
edge.PaddingTop, edge.PaddingBottom = UDim.new(0, 5), UDim.new(0, 6)

local nameTag = text(top, "", UDim2.new(1, 0, 0, 38), UDim2.fromOffset(0, 12), 33, P.White, 3)
local subTag = text(top, "", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 50), 17, rgb(255, 236, 190), 2.2)

local shut = UI.makeButton({ name = "Close", parent = right, size = UDim2.fromOffset(46, 46), anchorPoint = Vector2.new(1, 0), position = UDim2.new(1, -14, 0, 12), text = "X", textSize = 23, maxTextSize = 23, faceColor = P.CrimsonFace, lipColor = P.CrimsonLip, cornerRadius = 12, lipHeight = 4 })
local chipShell, chip = plate(right, UDim2.fromOffset(124, 44), UDim2.new(1, -72, 0, 13), HONEY, HONEY2, 13, Vector2.new(1, 0))
icon(chip, UI.Icons.nectar, 50, UDim2.new(0, 21, 0.5, -3))
local chipText = text(chip, "0", UDim2.new(1, -52, 1, 0), UDim2.fromOffset(48, 0), 21, P.White, 2.2, LEFT)
local list = holder(right, UDim2.new(1, -28, 1, -100), UDim2.new(0, 14, 0, 76))
list.Name, strip.Name = "List", "Shelf"
local column = Instance.new("UIListLayout", list)
column.Padding, column.SortOrder, column.VerticalAlignment = UDim.new(0, 12), Enum.SortOrder.LayoutOrder, Enum.VerticalAlignment.Center

local infoShell, info = plate(bottom, UDim2.fromOffset(520, 60), UDim2.new(0.5, 0, 0, 2), PANEL, rgb(206, 184, 150), 15, Vector2.new(0.5, 0))
local infoName = text(info, "", UDim2.new(1, -28, 0, 24), UDim2.fromOffset(16, 5), 19, DARK, nil, LEFT)
local infoLine = text(info, "", UDim2.new(1, -28, 0, 18), UDim2.fromOffset(16, 29), 14, SOFT, nil, LEFT)
local grown = holder(info, UDim2.fromOffset(170, 44), UDim2.new(1, -10, 0.5, 0), Vector2.new(1, 0.5)) -- how far the plant has grown
local tiles = holder(bottom, UDim2.fromOffset(4 * 92 + 26, 94), UDim2.new(0.5, 0, 1, -12), Vector2.new(0.5, 1))
tiles.Name = "Row"
local flyers = holder(win, UDim2.fromScale(1, 1), UDim2.new())
flyers.ZIndex, flyers.Active = 60, false
local hint = holder(win, UDim2.fromOffset(220, 40), UDim2.new(), Vector2.new(0.5, 0.5)) -- until you have done it once
local hintShell, hintFace = plate(hint, UDim2.fromScale(1, 1), UDim2.new(), rgb(255, 255, 255), rgb(206, 214, 224), 20)
text(hintFace, "◀  DRAG TO TURN  ▶", UDim2.fromScale(1, 1), UDim2.new(), 17, DARK)
local hintScale = Instance.new("UIScale", hint)

local state, plant, look -- what the server says, the plant in front, and the look you are trying on (false: the ordinary one)
local thing, tier, shownKey, knows = 0, 3, nil, false -- 0: the plant itself, 1 to 3: its abilities
local all = {}
local function owns(name) return table.find(state.plants, name) ~= nil end

------------------------------------------------------------ the plant itself on the turntable
local tall = {} -- how big it is when it is grown up
local function plantExhibit(name, stage, skin)
	local model = PlantVisuals.build(name, stage, Vector3.zero, skin or nil)
	local key = name .. tostring(skin)
	local function measure(m)
		local cf, size = m:GetBoundingBox()
		return cf.Y + size.Y / 2, math.max(math.abs(cf.X) + size.X / 2, math.abs(cf.Z) + size.Z / 2)
	end
	if not tall[key] then
		local m = stage == 3 and model or PlantVisuals.build(name, 3, Vector3.zero, skin or nil)
		tall[key] = { measure(m) }
		if m ~= model then m:Destroy() end
	end
	local size = math.clamp(10 / tall[key][1], 0.42, 2.2) -- small plants stand closer
	model:ScaleTo(size)
	local high, wide = measure(model)
	model.Name, model.Parent = "HallPlant", workspace
	local parts, rel, out = {}, {}, {}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			Tags:RemoveTag(p, "PlantSway") -- the turntable moves it
			parts[#parts + 1], rel[#rel + 1] = p, p.CFrame p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false end
	end
	return {
		high = math.max(high, tall[key][1] * size * 0.55), wide = math.clamp(math.max(wide, tall[key][2] * size * 0.5), 2.6, 9),
		draw = function(R, t)
			local base = R * CFrame.Angles(math.sin(t * 1.3) * 0.012, 0, math.cos(t * 1.1) * 0.012)
			for i, c in ipairs(rel) do out[i] = base * c end
			workspace:BulkMoveTo(parts, out, Enum.BulkMoveMode.FireCFrameChanged)
		end,
		kill = function() model:Destroy() end,
	}
end
local function show() -- puts on the table what is chosen
	local key = plant .. tostring(look) .. thing .. (thing == 0 and tier or "")
	if key == shownKey then return end
	shownKey = key
	local skin = look and Skins.find(plant, look)
	Showcase.place(skin and skin.scene or "Garden")
	local id = thing > 0 and Prog.PLANTS[plant].abilities[thing]
	Showcase.show(id and Exhibits.build(id, plant, look or nil, player.Character) or plantExhibit(plant, tier, look))
end

local render
local function confetti(from) -- something new: the season's things jump out of the button
	local zero = flyers.AbsolutePosition
	from -= zero
	for i = 1, 16 do
		local names = { "gift", "holly", "snowflake", "candy_cane" }
		local ic = icon(flyers, UI.Holiday[names[i % 4 + 1]], 34 + i % 3 * 8, UDim2.fromOffset(from.X, from.Y))
		local a = i * 2.4
		local out = from + Vector2.new(math.cos(a) * (90 + i % 4 * 38), math.sin(a) * 90 - 70)
		ic.Rotation = math.random(-40, 40)
		tween(ic, 0.45, { Position = UDim2.fromOffset(out.X, out.Y), Rotation = ic.Rotation + math.random(-90, 90) }, Enum.EasingStyle.Quint)
		task.delay(0.45, function()
			tween(ic, 0.7, { Position = UDim2.fromOffset(out.X, out.Y + 260), ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.72)
			ic:Destroy()
		end)
	end
end
local busy = false
local function choose(id, button)
	if busy then return end
	busy = true
	local before, at = state, button.AbsolutePosition + button.AbsoluteSize / 2
	local ok, now = pcall(function() return Pick:InvokeServer(plant, id) end)
	busy = false
	if not ok or not now then return end
	state, look = now, id
	local new = id and not table.find(before.owned[plant] or {}, id) and table.find(now.owned[plant] or {}, id)
	sound(new and "buy" or "wear")
	if new then confetti(at) end
	if win.Enabled then render() end
end

local uiSize = 1 -- the buttons compared with a normal screen
local function px(n) return math.round(n * math.max(1, uiSize)) end -- limits of scaled text do not grow by themselves
local sure -- the price has to be clicked twice
local short -- there was not enough nectar for this one just now
local function card(order, id, title, line, picture, face, lip, price)
	local here = owns(plant)
	local worn = here and (state.worn[plant] or false) == id
	local mine = not id or table.find(state.owned[plant] or {}, id) ~= nil
	local trying = look == id
	local b = Instance.new("TextButton", list)
	b.Name, b.Size, b.BackgroundTransparency, b.Text, b.AutoButtonColor, b.LayoutOrder = "Look" .. order, UDim2.new(1, 0, 0, 108), 1, "", false, order
	local shell, f = plate(b, UDim2.new(1, 0, 1, 0), UDim2.new(), trying and PANEL or rgb(240, 230, 208), trying and face or rgb(206, 184, 150), 15)
	local pic = box(f, UDim2.fromOffset(80, 80), UDim2.new(0, 11, 0.5, 0), face, 13, Vector2.new(0, 0.5))
	UI.addStroke(pic, 2.6, P.Ink)
	icon(pic, picture, 76)
	text(f, title, UDim2.new(1, -110, 0, 24), UDim2.fromOffset(102, 8), 19, DARK, nil, LEFT)
	local l = text(f, line, UDim2.new(1, -110, 0, 18), UDim2.fromOffset(102, 32), 13, SOFT, nil, LEFT)
	l.TextScaled = true
	Instance.new("UITextSizeConstraint", l).MaxTextSize = px(13)
	local can = mine or jar() >= price
	local words = not here and "NO SEED YET" or worn and (trying and "WEARING" or "GO BACK") or mine and "WEAR" or sure == plant .. id and "SURE?" or short == plant .. id and not can and (price - jar()) .. " MORE" or tostring(price)
	local grey = not here or worn and trying -- a look you wear while you try on another one: its button brings you back
	local btn = UI.makeButton({ name = "Pick", parent = f, size = UDim2.fromOffset(150, 40), position = UDim2.fromOffset(102, 55), text = words, textSize = 17, maxTextSize = px(17), iconImage = not here and UI.Icons.lock or not mine and UI.Icons.nectar or worn and trying and UI.Icons.check or nil, iconSize = 28,
		faceColor = grey and rgb(150, 158, 160) or mine and P.EmeraldFace or can and HONEY or rgb(168, 160, 150), lipColor = grey and rgb(96, 104, 108) or mine and P.EmeraldLip or can and HONEY2 or rgb(112, 104, 98), cornerRadius = 11, lipHeight = 4 })
	btn.root.MouseButton1Click:Connect(function()
		if worn then
			if look ~= id then look = id sound("tick") render() end
			return
		end
		if not here then
			sound("no")
			pop(btn.root, 0.9)
			if look ~= id then look = id render() end
			return
		end
		if mine then choose(id, btn.root) return end
		look = id
		if not can then
			short = plant .. id
			sound("no")
			render()
			task.delay(2.6, function() if short == plant .. id then short = nil if win.Enabled then render() end end end)
			return
		end
		if sure == plant .. id then sure = nil choose(id, btn.root) return end
		sure = plant .. id
		sound("tick")
		render()
		task.delay(2.6, function() if sure == plant .. id then sure = nil if win.Enabled then render() end end end)
	end)
	b.MouseButton1Click:Connect(function() -- try it on
		if look == id then return end
		look = id
		sound("tick")
		render()
	end)
end
local function tile(order, picture, name, face, lip) -- one of the things of this plant
	local on = thing == order
	local b = Instance.new("TextButton", tiles)
	b.Name, b.Size, b.BackgroundTransparency, b.Text = name, UDim2.fromOffset(82, 82), 1, ""
	b.Position = UDim2.fromOffset(order * 92 + (order > 0 and 22 or 4), on and 2 or 10)
	local _, f = plate(b, UDim2.fromScale(1, 1), UDim2.new(), on and face or face:Lerp(PANEL, 0.5), lip, 16)
	icon(f, picture, 70)
	if order > 0 then
		local n = box(f, UDim2.fromOffset(24, 24), UDim2.new(1, -3, 0, 3), on and P.White or face, 12, Vector2.new(0.5, 0.5))
		n.ZIndex = 9
		UI.addStroke(n, 2.2, P.Ink)
		text(n, tostring(order), UDim2.fromScale(1, 1), UDim2.new(), 15, on and DARK or P.White).ZIndex = 10
	end
	b.MouseButton1Click:Connect(function()
		if thing == order then return end
		thing = order
		sound("tick")
		render()
	end)
	if on then pop(b, 0.86) end
end

function render()
	chipText.Text = tostring(jar())
	for _, parent in ipairs({ strip, list, tiles, grown }) do for _, c in ipairs(parent:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end end
	for i, name in ipairs(all) do
		local on, here = name == plant, owns(name)
		local b = Instance.new("TextButton", strip)
		b.Name, b.BackgroundTransparency, b.Text, b.LayoutOrder = name, 1, "", i
		local f = UI.rarityTile(b, Prog.PLANTS[name].rarity, on, not here)
		local ic = icon(f, UI.PlantIcons[name], 50)
		if not here then
			if not on then ic.ImageTransparency = 0.4 end
			icon(f, UI.Icons.lock, 24, UDim2.new(1, -8, 1, -8)).ZIndex = 9
		end
		if Skins.Skins[name] then
			local dot = icon(f, UI.Holiday[SEASON[Skins.Skins[name][1].id]], 27, UDim2.new(1, -6, 0, 7))
			dot.ZIndex, dot.Rotation = 9, 14
		end
		b.MouseButton1Click:Connect(function()
			if plant == name then return end
			plant, look, thing, tier = name, state.worn[name] or false, 0, 3
			sound("tick")
			render()
		end)
	end
	local skin = look and Skins.find(plant, look)
	nameTag.Text = skin and skin.name or plant
	subTag.Text = (skin and plant .. "  -  " or "") .. Prog.PLANTS[plant].rarity
	card(1, false, "Original", "The way it grows in the wild.", UI.PlantIcons[plant], P.EmeraldFace, P.EmeraldLip, 0)
	for i, s in ipairs(Skins.Skins[plant] or {}) do card(i + 1, s.id, s.name, s.line, UI.Holiday[SEASON[s.id]], s.face, s.lip, s.price) end
	local ids = Prog.PLANTS[plant].abilities
	local tint = UI.Rarity[Prog.PLANTS[plant].rarity]
	tile(0, UI.PlantIcons[plant], "Plant", tint[1], tint[2])
	for i, id in ipairs(ids) do tile(i, UI.AbilityIcons[id], id, tint[1], tint[2]) end
	local about = thing > 0 and Exhibits.Info[ids[thing]] or { plant, skin and skin.line or "This is how it stands in your garden." }
	infoName.Text, infoLine.Text = about[1], about[2]
	infoLine.Size = UDim2.new(1, thing == 0 and -200 or -28, 0, 18)
	grown.Visible = thing == 0
	text(grown, "GROWTH", UDim2.fromOffset(58, 44), UDim2.fromOffset(-8, 0), 12, SOFT, nil, Enum.TextXAlignment.Right)
	for i = 1, 3 do
		local on = tier == i
		local b = Instance.new("TextButton", grown)
		b.Size, b.Position, b.BackgroundTransparency, b.Text = UDim2.fromOffset(34, 34), UDim2.fromOffset(20 + i * 38, 5), 1, ""
		local _, f = plate(b, UDim2.fromScale(1, 1), UDim2.new(), on and P.EmeraldFace or rgb(246, 236, 212), on and P.EmeraldLip or rgb(206, 184, 150), 10)
		text(f, tostring(i), UDim2.fromScale(1, 1), UDim2.new(), 17, on and P.White or SOFT, on and 2 or nil)
		b.MouseButton1Click:Connect(function() if tier ~= i then tier = i sound("tick") render() end end)
	end
	show()
end

------------------------------------------------------------ in and out
local function room() return LEFT_W * uiSize, RIGHT_W * uiSize, TOP_H * uiSize, BOTTOM_H * uiSize end
local function fit()
	local v = win.AbsoluteSize
	uiSize = math.clamp(math.min(v.X / 1180, v.Y / 700), 0.42, 1.5)
	for _, g in ipairs(groups) do g.s.Scale = uiSize end
	shelfShell.Size = UDim2.fromOffset(142, math.min(483, v.Y / uiSize - 84)) -- the list ends where the plants end
	left.Size, right.Size = UDim2.new(0, LEFT_W, 1 / uiSize, 0), UDim2.new(0, RIGHT_W, 1 / uiSize, 0)
	local l, r = room()
	local x = (l + v.X - r) / 2
	groups[3].rest, groups[4].rest = UDim2.new(0, x, 1, 0), UDim2.fromOffset(x, 0)
	hintScale.Scale = uiSize
	for _, c in ipairs(shut.root:GetDescendants()) do if c:IsA("UITextSizeConstraint") then c.MaxTextSize = px(23) end end
	hint.Position = UDim2.new(0, x, 1, -(BOTTOM_H + 28) * uiSize)
end
win:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	fit()
	if not Showcase.isOpen then return end
	for _, g in ipairs(groups) do g.f.Position = g.rest end
	if state then render() end
end)
local meshesReady = false
local function preload(all3)
	if meshesReady then return end
	meshesReady = all3
	local want = {}
	for _, m in ipairs(RS:WaitForChild("AbilityAssets"):GetChildren()) do if all3 or m.Name:sub(1, 2) == "xm" then want[#want + 1] = m end end
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(want) end)
end
task.delay(12, preload, false) -- the shapes the looks are made of, so that the first try-on is there at once
local loading = false
local function setOpen(on)
	if on == Showcase.isOpen or loading then return end
	if not on then Showcase.close() return end
	loading = true
	local ok, now = pcall(function() return Get:InvokeServer() end)
	loading = false
	if not ok or not now or not now.plants[1] or Showcase.busy() then return end -- still loading, or something else needs the screen
	state = now
	if not plant then plant = state.plants[1] end
	look, thing, tier, shownKey = owns(plant) and state.worn[plant] or false, 0, 3, nil
	table.clear(all)
	for _, n in ipairs(state.plants) do all[#all + 1] = n end
	local rest, rank = {}, { Common = 1, Rare = 2, Legendary = 3 }
	for n in pairs(Prog.PLANTS) do if not owns(n) then rest[#rest + 1] = n end end
	table.sort(rest, function(a, b)
		local sa, sb = Skins.Skins[a] ~= nil, Skins.Skins[b] ~= nil
		if sa ~= sb then return sa end
		local ra, rb = rank[Prog.PLANTS[a].rarity] or 9, rank[Prog.PLANTS[b].rarity] or 9
		if ra ~= rb then return ra < rb end
		return a < b
	end)
	for _, n in ipairs(rest) do all[#all + 1] = n end
	if _G.CloseShopWindow then _G.CloseShopWindow() end
	win.Enabled = true
	fit()
	local skin = look and Skins.find(plant, look)
	if not Showcase.open({ gui = win, pad = pad, room = room, scene = skin and skin.scene, closed = function()
		win.Enabled, sure = false, nil
		sound("paper")
	end }) then win.Enabled = false return end
	render()
	sound("paper")
	hint.Visible = not knows
	for i, g in ipairs(groups) do
		g.f.Position = g.away
		task.delay(0.12 + i * 0.05, function() if Showcase.isOpen then tween(g.f, 0.42, { Position = g.rest }, Enum.EasingStyle.Back) end end)
	end
	task.spawn(preload, true)
end
_G.ToggleSkins = function() setOpen(not Showcase.isOpen) end
shut.root.MouseButton1Click:Connect(function() setOpen(false) end)
player:GetAttributeChangedSignal("NectarJar"):Connect(function() if win.Enabled and not busy then render() end end)
RunService.RenderStepped:Connect(function()
	if not win.Enabled or not hint.Visible then return end
	hint.Rotation = math.sin(os.clock() * 3) * 2
	if Showcase.dragged then knows = true hint.Visible = false end
end)

------------------------------------------------------------ earned nectar flies into the bar
local hudGui = Instance.new("ScreenGui")
hudGui.Name, hudGui.ResetOnSpawn, hudGui.IgnoreGuiInset, hudGui.DisplayOrder = "NectarDrops", false, true, 31
hudGui.Parent = pg
local sky = holder(hudGui, UDim2.fromScale(1, 1), UDim2.new())
local flying = 0
RS:WaitForChild("QuestRemotes"):WaitForChild("Nectar").OnClientEvent:Connect(function(n, _, at)
	local nature = pg:FindFirstChild("NatureHUD")
	local bar = nature and nature.Enabled and nature.Currencies:FindFirstChild("NectarJar")
	if not bar or flying > 14 then return end
	local size = hudGui.AbsoluteSize
	local from = Vector2.new(size.X / 2, size.Y * 0.45)
	if at then
		local v, on = workspace.CurrentCamera:WorldToViewportPoint(at)
		if on then from = Vector2.new(v.X, v.Y) end
	end
	local to = bar.AbsolutePosition - hudGui.AbsolutePosition + Vector2.new(20, 21)
	local words = text(sky, "+" .. n, UDim2.fromOffset(90, 30), UDim2.fromOffset(from.X - 20, from.Y - 40), 24, rgb(255, 206, 120), 2.4)
	tween(words, 0.9, { Position = UDim2.fromOffset(from.X - 20, from.Y - 84) })
	task.delay(0.6, function() words:Destroy() end)
	for i = 1, math.clamp(n, 1, 6) do
		flying += 1
		task.spawn(function()
			local ic = icon(sky, UI.Icons.nectar, 38, UDim2.fromOffset(from.X, from.Y))
			local a = i * 2.4 + n
			local out = from + Vector2.new(math.cos(a) * 46, math.sin(a) * 30 - 16)
			tween(ic, 0.26, { Position = UDim2.fromOffset(out.X, out.Y) }, Enum.EasingStyle.Back)
			task.wait(0.3 + i * 0.06)
			tween(ic, 0.5, { Position = UDim2.fromOffset(to.X, to.Y), Size = UDim2.fromOffset(24, 24) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.5)
			ic:Destroy()
			flying -= 1
			if i == 1 then sound("drop") end
		end)
	end
end)

------------------------------------------------------------ the fairy lights take turns
task.spawn(function()
	local step = 0
	while true do
		task.wait(0.42)
		step += 1
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, p in ipairs(Tags:GetTagged("FairyLight")) do
			if (p.Position - eye).Magnitude < 110 then
				local base = p:GetAttribute("Lit")
				if not base then base = p.Color p:SetAttribute("Lit", base) end
				p.Color = (step + (p:GetAttribute("N") or 0)) % 3 == 0 and base:Lerp(rgb(40, 24, 30), 0.55) or base
			end
		end
	end
end)
