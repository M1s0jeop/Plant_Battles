-- WeaponClient: the weapon hall (every main weapon on the turntable, how it fights, the eggs and hatching them), the two buttons on the right (WEAPONS, SKINS)
-- and the egg that flies into the button when you find one. The rules are in WeaponRules, WeaponHandler gives them out, the models are in WeaponExhibits, the turntable in Showcase.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local UI = require(RS:WaitForChild("PlantUIKit"))
local Rules = require(RS:WaitForChild("WeaponRules"))
local Showcase = require(RS:WaitForChild("Showcase"))
local Exhibits = require(RS:WaitForChild("WeaponExhibits"))
local UpRows = require(RS:WaitForChild("UpgradeRows"))
local P, rgb = UI.Palette, Color3.fromRGB
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local remotes = RS:WaitForChild("WeaponRemotes")
local Get, Pick, Hatch, Egg = remotes:WaitForChild("Get"), remotes:WaitForChild("Pick"), remotes:WaitForChild("Hatch"), remotes:WaitForChild("Egg")

local DARK, SOFT, LEFT = rgb(60, 42, 38), rgb(134, 104, 84), Enum.TextXAlignment.Left
local PANEL, PANEL2, FACE, LIP = rgb(255, 250, 232), rgb(206, 184, 150), rgb(120, 206, 96), rgb(48, 124, 66)
local STEEL, STEEL2 = rgb(132, 158, 206), rgb(62, 82, 132)
local TINT = UI.Rarity

------------------------------------------------------------ little helpers
local SOUNDS = { tick = { "9113929167", 0.22, 1.15 }, wear = { "9113520310", 0.4, 1 }, paper = { "9114518577", 0.3, 1 }, no = { "9113929167", 0.35, 0.7 }, crack = { "9113929167", 0.5, 0.85 }, shell = { "9118616114", 0.55, 1.1 }, found = { "9114631768", 0.5, 0.85 }, drop = { "9114631768", 0.25, 1 } }
for _, s in pairs(SOUNDS) do
	local snd = Instance.new("Sound")
	snd.SoundId, snd.Volume, snd.PlaybackSpeed, snd.Parent = "rbxassetid://" .. s[1], s[2], s[3], script
	s.snd = snd
end
do -- the big moments of an egg: deep and soft, the highs are cut
	local group, eq = Instance.new("SoundGroup"), Instance.new("EqualizerSoundEffect")
	group.Name, eq.HighGain, eq.MidGain, eq.LowGain, eq.Parent = "EggSounds", -14, -1, 3, group
	group.Parent = SoundService
	for n, s in pairs({ rise = { "1837834264", 0.35, 1 }, boom = { "1841354529", 0.55, 1 }, beat = { "9113929167", 0.8, 0.75 }, win = { "9113520310", 0.9, 0.85 }, deep = { "9112879951", 0.5, 1 } }) do
		local snd = Instance.new("Sound")
		snd.SoundId, snd.Volume, snd.PlaybackSpeed, snd.SoundGroup, snd.Parent = "rbxassetid://" .. s[1], s[2], s[3], group, script
		s.snd, s.own = snd, true
		SOUNDS[n] = s
	end
end
local function sound(n, speed)
	local s = SOUNDS[n]
	s.snd.PlaybackSpeed = s[3] * (speed or 1)
	if s.own then s.snd:Play() else SoundService:PlayLocalSound(s.snd) end
end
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
local function count(parent, n, pos) -- a small red number
	local b = box(parent, UDim2.fromOffset(#tostring(n) * 8 + 16, 24), pos, P.CrimsonFace, 12, Vector2.new(0.5, 0.5))
	b.ZIndex = 20
	UI.addStroke(b, 2.4, P.Ink)
	local l = text(b, tostring(n), UDim2.fromScale(1, 1), UDim2.new(), 15, P.White, 1.6)
	l.ZIndex = 21
	return b, l
end

------------------------------------------------------------ the two buttons on the right, around the quests
local side = Instance.new("ScreenGui")
side.Name, side.ResetOnSpawn, side.IgnoreGuiInset, side.DisplayOrder = "SideHUD", false, true, 7
side.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
side.Parent = pg
local Drawer = require(game:GetService("ReplicatedStorage"):WaitForChild("Drawer")) -- the buttons can be pushed off the screen
local drawer = Drawer.frame("Right", side)
Drawer.tabIn("Right", side)
local function sideButton(name, image, label, face, lip, press)
	local b = Instance.new("ImageButton", drawer)
	b.Name, b.AnchorPoint = name, Vector2.new(0.5, 0.5)
	UI.styleSidebarTile(b, image, label, face, lip, 1)
	local s = Instance.new("UIScale", b)
	b.MouseButton1Click:Connect(press)
	b.MouseEnter:Connect(function() tween(s, 0.12, { Scale = (b:GetAttribute("Size") or 1) * 1.06 }) end)
	b.MouseLeave:Connect(function() tween(s, 0.12, { Scale = b:GetAttribute("Size") or 1 }) end)
	return b, s
end
local weaponBtn, weaponScale = sideButton("WeaponsBtn", UI.Icons.weapons, "WEAPONS", STEEL, STEEL2, function() _G.ToggleWeapons() end)
local skinsBtn, skinsScale = sideButton("SkinsBtn", UI.Icons.skins, "SKINS", rgb(255, 118, 150), rgb(176, 42, 88), function() if _G.ToggleSkins then _G.ToggleSkins() end end)
local badge, badgeText = count(weaponBtn, 0, UDim2.new(1, -2, 0, 2))
local Keys = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- phone or not, and how big its screen is
local function sideLayout()
	local h = side.AbsoluteSize.Y
	if Keys.touch() then -- in one row with the quests
		local k = Keys.screen()
		weaponBtn:SetAttribute("Size", 0.72 * k) skinsBtn:SetAttribute("Size", 0.72 * k)
		weaponScale.Scale, skinsScale.Scale = 0.72 * k, 0.72 * k
		weaponBtn.Position, skinsBtn.Position = UDim2.new(1, -127 * k, 0, 85 * k), UDim2.new(1, -78 * k, 0, 85 * k)
		Drawer.place("Right", 151 * k, 85 * k, 0.72 * k, 200 * k) -- far: the quest card reaches further than the buttons
		player:SetAttribute("SideWidth", Drawer.closed("Right") and 14 * k or 190 * k)
		return
	end
	local y = player:GetAttribute("QuestRailY") or math.floor(math.min(math.max(h * 0.44 + 92, h * 0.6), h - 118))
	local small = y < 320 -- no room for two above each other (phones): next to each other
	local s = small and 0.72 or 1
	weaponBtn:SetAttribute("Size", s) skinsBtn:SetAttribute("Size", s)
	weaponScale.Scale, skinsScale.Scale = s, s
	weaponBtn.Position = small and UDim2.new(1, -88, 0, y - 57) or UDim2.new(1, -45, 0, y - 134)
	skinsBtn.Position = small and UDim2.new(1, -38, 0, y - 57) or UDim2.new(1, -45, 0, y - 68)
	Drawer.place("Right", small and 116 or 78, small and y - 57 or y - 101, s, 360)
	player:SetAttribute("SideWidth", Drawer.closed("Right") and 40 or small and 150 or 120) -- the combo counter stays left of the buttons
end
side:GetPropertyChangedSignal("AbsoluteSize"):Connect(sideLayout)
Keys.Changed:Connect(sideLayout)
Drawer.onChange(sideLayout)
player:GetAttributeChangedSignal("QuestRailY"):Connect(sideLayout)
sideLayout()
local function eggCount()
	local n = player:GetAttribute("EggCount") or 0
	badge.Visible, badgeText.Text = n > 0, tostring(n)
	Drawer.mark("Right", "eggs", n)
	badge.Size = UDim2.fromOffset(#badgeText.Text * 8 + 16, 24)
end
player:GetAttributeChangedSignal("EggCount"):Connect(eggCount)
eggCount()

------------------------------------------------------------ the hall
local win = Instance.new("ScreenGui")
win.Name, win.ResetOnSpawn, win.IgnoreGuiInset, win.DisplayOrder, win.Enabled = "WeaponHall", false, true, 46, false
win.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
win.Parent = pg
local pad = Instance.new("TextButton", win) -- the whole screen: drag it, tap the egg
pad.Name, pad.Size, pad.BackgroundTransparency, pad.Text, pad.AutoButtonColor, pad.Modal, pad.Selectable = "Pad", UDim2.fromScale(1, 1), 1, "", false, true, false

local groups = {}
local function group(name, size, anchor, rest, away)
	local f = holder(win, size, away, anchor)
	f.Name = name
	groups[#groups + 1] = { f = f, s = Instance.new("UIScale", f), rest = rest, away = away }
	return f
end
local LEFT_W, RIGHT_W, BOTTOM_H, TOP_H = 158, 306, 178, 78
local left = group("Weapons", UDim2.new(0, LEFT_W, 1, 0), Vector2.new(0, 0), UDim2.new(), UDim2.fromOffset(-240, 0))
local right = group("About", UDim2.new(0, RIGHT_W, 1, 0), Vector2.new(1, 0), UDim2.fromScale(1, 0), UDim2.new(1, 380, 0, 0))
local bottom = group("Things", UDim2.fromOffset(560, BOTTOM_H), Vector2.new(0.5, 1), UDim2.fromScale(0.5, 1), UDim2.new(0.5, 0, 1, 230))
local top = group("Name", UDim2.fromOffset(520, TOP_H), Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0), UDim2.new(0.5, 0, 0, -120))

local _, signFace = plate(left, UDim2.fromOffset(142, 46), UDim2.fromOffset(12, 12), STEEL, STEEL2, 13)
UI.addGloss(signFace, 0.44, 0.65, 13)
icon(signFace, UI.Icons.weapons, 42, UDim2.new(0, 22, 0.5, -1)).Rotation = -8
text(signFace, "WEAPONS", UDim2.new(1, -44, 1, 0), UDim2.fromOffset(42, 0), 18, P.White, 2.4, LEFT)
local function shelf(y, h, columns)
	local shell, f = plate(left, UDim2.fromOffset(142, h), UDim2.fromOffset(12, y), PANEL, PANEL2, 15)
	local g = holder(f, UDim2.new(1, 0, 1, -8), UDim2.fromOffset(0, 9))
	local l = Instance.new("UIGridLayout", g)
	l.CellSize, l.CellPadding, l.SortOrder, l.HorizontalAlignment, l.FillDirectionMaxCells = UDim2.fromOffset(58, 58), UDim2.fromOffset(8, 8), Enum.SortOrder.LayoutOrder, Enum.HorizontalAlignment.Center, columns
	return g, shell
end
local rack = shelf(68, 282, 2)
local nestShelf = shelf(362, 150, 2)

local nameTag = text(top, "", UDim2.new(1, 0, 0, 38), UDim2.fromOffset(0, 12), 33, P.White, 3)
local subTag = text(top, "", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 50), 17, rgb(255, 236, 190), 2.2)
local shut = UI.makeButton({ name = "Close", parent = right, size = UDim2.fromOffset(46, 46), anchorPoint = Vector2.new(1, 0), position = UDim2.new(1, -14, 0, 12), text = "X", textSize = 23, maxTextSize = 23, faceColor = P.CrimsonFace, lipColor = P.CrimsonLip, cornerRadius = 12, lipHeight = 4 })
local cardShell, card = plate(right, UDim2.fromOffset(278, 404), UDim2.new(0, 14, 0.5, 26), PANEL, PANEL2, 18, Vector2.new(0, 0.5))
local _, info = plate(bottom, UDim2.fromOffset(470, 44), UDim2.new(0.5, 0, 0, 12), PANEL, PANEL2, 15, Vector2.new(0.5, 0))
local infoLine = text(info, "", UDim2.new(1, -24, 1, 0), UDim2.fromOffset(12, 0), 16, DARK)
local tiles = holder(bottom, UDim2.fromOffset(182, 94), UDim2.new(0.5, 0, 1, -12), Vector2.new(0.5, 1))
local hint = holder(win, UDim2.fromOffset(220, 40), UDim2.new(), Vector2.new(0.5, 0.5))
local _, hintFace = plate(hint, UDim2.fromScale(1, 1), UDim2.new(), P.White, rgb(206, 214, 224), 20)
local hintText = text(hintFace, "◀  DRAG TO TURN  ▶", UDim2.fromScale(1, 1), UDim2.new(), 17, DARK)
local hintScale = Instance.new("UIScale", hint)

local state -- what the server says: owned, worn, eggs, dev
local kind, at, mode, shownKey = "weapon", Rules.START, 0, nil -- kind "weapon" or "egg", at: which one, mode 1: in action
local knows = false
local ex -- on the table
local hatching -- { egg, taps, got, open }
local render
local uiSize = 1
local function px(n) return math.round(n * math.max(1, uiSize)) end
local function owns(id) return table.find(state.owned, id) ~= nil end
local function eggs(e) return state.eggs[e] or 0 end

local function show()
	local key = kind .. at .. (kind == "weapon" and mode or "")
	if key == shownKey then return end
	shownKey = key
	ex = kind == "egg" and Exhibits.egg(at) or mode == 1 and Exhibits.action(at, player.Character) or Exhibits.weapon(at)
	Showcase.show(ex)
end
local function pill(parent, words, face, pos, size)
	local b = box(parent, size or UDim2.fromOffset(#words * 9.5 + 26, 26), pos, face, 13)
	UI.addStroke(b, 2.4, P.Ink)
	text(b, words, UDim2.fromScale(1, 1), UDim2.new(), 15, P.White, 1.9)
	return b
end
local function button(words, y, face, lip, image, press)
	local b = UI.makeButton({ name = "Do", parent = card, size = UDim2.new(1, -32, 0, 50), position = UDim2.fromOffset(16, y), text = words, textSize = 21, maxTextSize = px(21), iconImage = image, iconSize = 34, faceColor = face, lipColor = lip, cornerRadius = 13, lipHeight = 5 })
	b.root.MouseButton1Click:Connect(function() press(b) end)
	return b
end
local busy = false
local function wear(b)
	if busy or state.worn == at then return end
	busy = true
	local ok, now = pcall(function() return Pick:InvokeServer(at) end)
	busy = false
	if not ok or not now then return end
	state = now
	sound("wear")
	if win.Enabled then render() end
end
local function harm(id) -- how much it does, in one line, with the upgrades
	local d = Rules.stats(id, player)
	local function n(v) return (string.format("%.1f", v):gsub("%.0$", "")) end
	if d.kind == "tick" then return n(d.tick.dmg) .. " damage, again and again" end
	if d.kind == "shot" then return n(d.shot.dmg) .. " damage a shot" end
	local t = {}
	for i, s in ipairs(d.steps) do t[i] = tostring(math.floor(s.dmg + 0.5)) end
	return table.concat(t, " - ") .. " damage"
end
local HOW = { -- the line under the turntable: how to use it
	sword = "Hold the button to keep swinging. The fourth hit is the strong one.",
	thornsteel = "Hold the button to keep swinging. The fourth hit is the strong one.",
	twins = "Get close and hold the button. Every hit is small, but there are many.",
	katana = "Stay at the tip of the blade, where they cannot reach you.",
	maul = "Hits everybody around the spot where it lands.",
	thornbow = "Aim with the mouse. Walls stop the thorn.",
	wand = "Click near somebody and keep the mouse close. It never misses.",
	stinger = "Five quick hits. It loads up again while you do not swing.",
}
local GREY = { rgb(150, 158, 160), rgb(96, 104, 108) }
local begin
local function weaponCard()
	local d, mine = Rules.Weapons[at], owns(at)
	local c = TINT[d.rarity]
	pill(card, string.upper(d.rarity), c[1], UDim2.fromOffset(16, 13))
	local spare = pill(card, "00 POINTS", P.EmeraldFace, UDim2.new(1, -118, 0, 13), UDim2.fromOffset(102, 26))
	text(card, d.style, UDim2.new(1, -32, 0, 20), UDim2.fromOffset(16, 43), 17, DARK, nil, LEFT)
	text(card, d.line, UDim2.new(1, -32, 0, 32), UDim2.fromOffset(16, 63), 13, SOFT, nil, LEFT).TextYAlignment = Enum.TextYAlignment.Top
	for i, b in ipairs({ { "POWER", "power", P.CrimsonFace }, { "SPEED", "speed", P.GoldFace }, { "REACH", "reach", P.SkyFace }, { "CROWD", "crowd", P.EmeraldFace } }) do
		local y = 74 + i * 23
		text(card, b[1], UDim2.fromOffset(62, 18), UDim2.fromOffset(16, y), 14, DARK, nil, LEFT)
		local well = box(card, UDim2.new(1, -98, 0, 14), UDim2.fromOffset(82, y + 2), rgb(222, 204, 172), 7)
		UI.addStroke(well, 2.2, P.Ink)
		local fill = box(well, UDim2.fromScale(0.02, 1), UDim2.new(), b[3], 7)
		tween(fill, 0.45, { Size = UDim2.fromScale(math.max(Rules.Bars[at][b[2]], 0.1), 1) }, Enum.EasingStyle.Back)
	end
	local id, says = at, text(card, "", UDim2.new(1, -24, 0, 18), UDim2.fromOffset(12, 191), 14, SOFT)
	UpRows.build(card, { size = UDim2.new(1, -24, 0, 36), places = { UDim2.fromOffset(12, 213), UDim2.fromOffset(12, 254), UDim2.fromOffset(12, 295) }, flat = true, face = P.White, ink = DARK, soft = SOFT,
		changed = function()
			says.Text = harm(id)
			local n = player:GetAttribute("UpPoints") or 0
			spare.Visible = n > 0
			spare:FindFirstChildOfClass("TextLabel").Text = n .. (n == 1 and " POINT" or " POINTS")
		end }).show(id, mine or state.dev)
	local worn = state.worn == at
	if worn then button("EQUIPPED", 341, GREY[1], GREY[2], UI.Icons.check, function() sound("tick") end)
	elseif mine then button("EQUIP", 341, P.EmeraldFace, P.EmeraldLip, nil, wear)
	elseif state.dev then button("TRY (DEV)", 341, P.GoldFace, P.GoldLip, nil, wear)
	else button("FIND IT IN EGGS", 341, GREY[1], GREY[2], UI.Icons.lock, function()
		sound("tick")
		local best -- the egg you have, or the one with the best chance
		for _, e in ipairs(Rules.EGG_ORDER) do if Rules.Eggs[e].odds[d.rarity] > 0 and (not best or eggs(e) > 0 and eggs(best) == 0 or (eggs(e) > 0) == (eggs(best) > 0) and Rules.Eggs[e].odds[d.rarity] > Rules.Eggs[best].odds[d.rarity]) then best = e end end
		kind, at, mode = "egg", best, 0
		render()
	end) end
end
local function eggCard()
	local E, n = Rules.Eggs[at], eggs(at)
	text(card, "WHAT IS INSIDE", UDim2.new(1, -32, 0, 24), UDim2.fromOffset(16, 14), 19, DARK, nil, LEFT)
	local y = 46
	for _, rarity in ipairs({ "Common", "Rare", "Legendary" }) do
		if E.odds[rarity] > 0 then
			pill(card, rarity, TINT[rarity][1], UDim2.fromOffset(16, y), UDim2.fromOffset(110, 26))
			text(card, E.odds[rarity] .. "%", UDim2.fromOffset(90, 26), UDim2.new(1, -106, 0, y), 21, TINT[rarity][2], nil, Enum.TextXAlignment.Right)
			local x = 16
			for _, id in ipairs(Rules.ORDER) do
				if id ~= Rules.START and Rules.Weapons[id].rarity == rarity then
					local cell = box(card, UDim2.fromOffset(44, 44), UDim2.fromOffset(x, y + 31), rgb(240, 230, 208), 10)
					UI.addStroke(cell, 2, P.Ink)
					local ic = icon(cell, UI.Icons["w_" .. id], 40)
					if owns(id) then icon(cell, UI.Icons.check, 22, UDim2.new(1, -4, 1, -4)).ZIndex = 9 else ic.ImageTransparency = 0.35 end
					x += 52
				end
			end
			y += 78
		end
	end
	local l = text(card, "New weapons come first. Doubles turn into nectar.", UDim2.new(1, -32, 0, 32), UDim2.fromOffset(16, 298), 13, SOFT)
	l.TextYAlignment = Enum.TextYAlignment.Center
	if E.into then text(card, "Every tap: " .. E.up .. "% to turn " .. Rules.Eggs[E.into].short, UDim2.new(1, -24, 0, 20), UDim2.fromOffset(12, y - 1), 15, Rules.Eggs[E.into].lip) end
	if n > 0 then button("HATCH", 332, P.EmeraldFace, P.EmeraldLip, UI.Icons[E.icon], function() begin() end)
	else button("NONE YET", 332, GREY[1], GREY[2], UI.Icons.lock, function(b) sound("no") pop(b.root, 0.92) end) end
end
local function tile(order, picture, name) -- the weapon, or how it fights
	local on = mode == order
	local b = Instance.new("TextButton", tiles)
	b.Name, b.Size, b.BackgroundTransparency, b.Text = name, UDim2.fromOffset(82, 82), 1, ""
	b.Position = UDim2.fromOffset(order * 94 + 3, on and 2 or 10)
	local _, f = plate(b, UDim2.fromScale(1, 1), UDim2.new(), on and STEEL or PANEL, on and STEEL2 or PANEL2, 16)
	icon(f, picture, 58, UDim2.new(0.5, 0, 0.5, -9))
	text(f, name, UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 1, -20), 13, on and P.White or DARK, on and 1.8 or nil).ZIndex = 9
	b.MouseButton1Click:Connect(function()
		if mode == order then return end
		mode = order
		sound("tick")
		render()
	end)
	if on then pop(b, 0.86) end
end
function render()
	for _, parent in ipairs({ rack, nestShelf, tiles, card }) do for _, c in ipairs(parent:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end end
	for i, id in ipairs(Rules.ORDER) do
		local on, mine = kind == "weapon" and at == id, owns(id)
		local b = Instance.new("TextButton", rack)
		b.Name, b.BackgroundTransparency, b.Text, b.LayoutOrder = id, 1, "", i
		local f = UI.rarityTile(b, Rules.Weapons[id].rarity, on, not mine)
		local ic = icon(f, UI.Icons["w_" .. id], 50)
		if not mine then
			if not on then ic.ImageTransparency = 0.4 end
			icon(f, UI.Icons.lock, 24, UDim2.new(1, -8, 1, -8)).ZIndex = 9
		elseif state.worn == id then icon(f, UI.Icons.check, 24, UDim2.new(1, -7, 0, 8)).ZIndex = 9 end
		b.MouseButton1Click:Connect(function()
			if on then return end
			kind, at = "weapon", id
			sound("tick")
			render()
		end)
	end
	for i, e in ipairs(Rules.EGG_ORDER) do
		local on, E, n = kind == "egg" and at == e, Rules.Eggs[e], eggs(e)
		local b = Instance.new("TextButton", nestShelf)
		b.Name, b.BackgroundTransparency, b.Text, b.LayoutOrder = e, 1, "", i
		local _, f = plate(b, UDim2.fromScale(1, 1), UDim2.new(), on and E.face or n > 0 and rgb(255, 255, 250) or rgb(226, 214, 190), on and E.lip or PANEL2, 13)
		local ic = icon(f, UI.Icons[E.icon], 52)
		if n > 0 then count(b, n, UDim2.new(1, -5, 0, 6)) elseif not on then ic.ImageTransparency = 0.4 end
		b.MouseButton1Click:Connect(function()
			if on then return end
			kind, at, mode = "egg", e, 0
			sound("tick")
			render()
		end)
	end
	if kind == "weapon" then
		nameTag.Text, subTag.Text = Rules.Weapons[at].name, Rules.Weapons[at].style
		infoLine.Text = HOW[at] 
		weaponCard()
		tile(0, UI.Icons["w_" .. at], "LOOK")
		tile(1, UI.Icons.weapons, "IN ACTION")
	else
		nameTag.Text, subTag.Text = Rules.Eggs[at].name, eggs(at) == 1 and "You have one" or "You have " .. eggs(at)
		infoLine.Text = "From: " .. Rules.Eggs[at].from
		eggCard()
	end
	show()
end

------------------------------------------------------------ hatching: everything steps aside, three taps, and out it comes. Every tap can turn the egg into a better one
local function slide(on)
	for i, g in ipairs(groups) do if on or g.f ~= top then tween(g.f, on and 0.4 or 0.28, { Position = on and g.rest or g.away }, on and Enum.EasingStyle.Back or Enum.EasingStyle.Quad, on and Enum.EasingDirection.Out or Enum.EasingDirection.In) end end
end
local result = holder(win, UDim2.fromOffset(440, 150), UDim2.new(), Vector2.new(0.5, 1))
result.Visible = false
local resultScale = Instance.new("UIScale", result)
local function finish() -- back to the hall
	hatching = nil
	result.Visible = false
	shownKey = nil
	slide(true)
	if win.Enabled then render() end
end
local function shout(words, color, secs) -- big letters over the egg
	local l = text(win, words, UDim2.new(1, 0, 0, 70 * uiSize), UDim2.new(0.5, 0, 0, 92 * uiSize), 56 * uiSize, color, 4.4)
	l.AnchorPoint, l.Rotation, l.ZIndex = Vector2.new(0.5, 0), -3, 70
	pop(l, 2.4, 0.28)
	task.delay(secs, function()
		tween(l, 0.25, { TextTransparency = 1 })
		local s = l:FindFirstChildOfClass("UIStroke")
		if s then tween(s, 0.12, { Transparency = 1 }) end
		task.wait(0.3)
		l:Destroy()
	end)
end
local function reveal(H)
	local d = Rules.Weapons[H.got.id]
	local c = TINT[d.rarity]
	local big = d.rarity == "Legendary"
	if big then shout("LEGENDARY!", c[1], 1.5) end
	nameTag.Text, subTag.Text = d.name, string.upper(d.rarity) .. (H.got.new and "  -  NEW!" or "")
	pop(nameTag, 0.5, 0.4)
	hint.Visible = false
	task.wait(big and 1.7 or 0.75)
	if hatching ~= H or not win.Enabled then return end
	result:ClearAllChildren()
	resultScale = Instance.new("UIScale", result)
	resultScale.Scale = uiSize
	local _, f = plate(result, UDim2.fromScale(1, 1), UDim2.new(), PANEL, c[2], 20)
	if H.got.new then text(f, d.style, UDim2.new(1, -30, 0, 26), UDim2.fromOffset(15, 14), 20, DARK)
	else
		icon(f, UI.Icons.nectar, 40, UDim2.new(0.5, -66, 0, 30))
		text(f, "+" .. H.got.nectar .. " NECTAR", UDim2.fromOffset(170, 30), UDim2.new(0.5, -42, 0, 12), 21, rgb(200, 112, 20), nil, LEFT)
	end
	text(f, H.got.new and d.line or "You have this one already.", UDim2.new(1, -30, 0, 22), UDim2.fromOffset(15, 42), 14, SOFT)
	local worn = state.worn == H.got.id
	local ok = UI.makeButton({ name = "Ok", parent = f, size = UDim2.fromOffset(180, 50), position = UDim2.fromOffset(28, 76), text = eggs(H.egg) > 0 and "NEXT EGG" or "OK", textSize = 20, maxTextSize = px(20), faceColor = P.SkyFace, lipColor = P.SkyLip, cornerRadius = 13, lipHeight = 5 })
	ok.root.MouseButton1Click:Connect(function() sound("tick") finish() end)
	local take = UI.makeButton({ name = "Take", parent = f, size = UDim2.fromOffset(180, 50), position = UDim2.new(1, -208, 0, 76), text = worn and "EQUIPPED" or "EQUIP", textSize = 20, maxTextSize = px(20), faceColor = worn and GREY[1] or P.EmeraldFace, lipColor = worn and GREY[2] or P.EmeraldLip, cornerRadius = 13, lipHeight = 5 })
	take.root.MouseButton1Click:Connect(function()
		if worn or busy then return end
		kind, at, mode = "weapon", H.got.id, 0
		wear()
		finish()
	end)
	result.Visible = true
	local to = result.Position
	result.Position = to + UDim2.fromOffset(0, 60)
	tween(result, 0.35, { Position = to }, Enum.EasingStyle.Back)
end
local function tap()
	local H = hatching
	if not H or H.open or not H.got or os.clock() < H.wait then return end
	H.wait = os.clock() + 0.16
	H.n += 1
	H.taps = ex.tap()
	sound("crack", 0.9 + H.taps * 0.12)
	pop(hint, 0.85, 0.2)
	if H.got.ups[H.n] then -- it turns into the next egg, and the taps start again
		H.wait = math.huge
		hint.Visible = false
		H.now = Rules.Eggs[H.now].into
		local E = Rules.Eggs[H.now]
		local function on() return hatching == H and win.Enabled end
		task.delay(0.16, function()
			if not on() then return end
			ex.upgrade(H.now, function()
				if not on() then return end
				nameTag.Text = E.name
				pop(nameTag, 0.5, 0.4)
				shout("TURNED " .. E.short .. "!", E.face, E.into and 0.75 or 1.4)
			end, function()
				if not on() then return end
				H.taps, H.wait = 0, os.clock() + 0.1
				hintText.Text, hint.Visible = "TAP THE EGG!", true
				pop(hint, 0.6, 0.3)
			end)
		end)
		return
	end
	if H.taps < Rules.TAPS then hintText.Text = H.taps == Rules.TAPS - 1 and "ONE MORE!" or "AGAIN!" return end
	H.open = true
	hint.Visible = false
	task.delay(0.22, function()
		if hatching ~= H or not win.Enabled then return end
		ex.hatch(H.got.id, function() if hatching == H and win.Enabled then task.spawn(reveal, H) end end)
	end)
end
function begin()
	if busy or hatching then return end
	busy = true
	local ok, got = pcall(function() return Hatch:InvokeServer(at) end)
	busy = false
	if not ok or not got then sound("no") return end
	state = got.state
	if not win.Enabled then return end
	hatching = { egg = at, now = at, n = 0, taps = 0, got = got, wait = os.clock() + 0.25 }
	shownKey = nil
	show()
	ex.cue = sound
	slide(false)
	tween(top, 0.4, { Position = UDim2.fromScale(0.5, 0) })
	sound("paper")
	subTag.Text = ""
	hintText.Text, hint.Visible = "TAP THE EGG!", true
	pop(hint, 0.6, 0.3)
end
pad.InputBegan:Connect(function(i)
	if hatching and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.ButtonA) then tap() end
end)

------------------------------------------------------------ in and out
local function room()
	if hatching then return 0, 0, TOP_H * uiSize, 200 * uiSize end
	return LEFT_W * uiSize, RIGHT_W * uiSize, TOP_H * uiSize, BOTTOM_H * uiSize
end
local function fit()
	local v = win.AbsoluteSize
	uiSize = math.clamp(math.min(v.X / 1180, v.Y / 700), 0.42, 1.5)
	for _, g in ipairs(groups) do g.s.Scale = uiSize end
	left.Size, right.Size = UDim2.new(0, LEFT_W, 1 / uiSize, 0), UDim2.new(0, RIGHT_W, 1 / uiSize, 0)
	local x = (LEFT_W * uiSize + v.X - RIGHT_W * uiSize) / 2
	groups[3].rest, groups[4].rest = UDim2.new(0, x, 1, 0), UDim2.fromOffset(x, 0)
	hintScale.Scale, resultScale.Scale = uiSize, uiSize
	for _, c in ipairs(shut.root:GetDescendants()) do if c:IsA("UITextSizeConstraint") then c.MaxTextSize = px(23) end end
	result.Position = UDim2.new(0.5, 0, 1, -22 * uiSize)
end
win:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	fit()
	if not Showcase.isOpen or not win.Enabled then return end
	for _, g in ipairs(groups) do g.f.Position = not hatching and g.rest or g.f == top and UDim2.fromScale(0.5, 0) or g.away end
	if state and not hatching then render() end
end)
local meshesReady = false
task.delay(8, function() -- the shapes, so that nobody holds nothing
	if meshesReady then return end
	meshesReady = true
	local want = {}
	for _, m in ipairs(RS:WaitForChild("AbilityAssets"):GetChildren()) do if m.Name:sub(1, 2) == "wp" then want[#want + 1] = m end end
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(want) end)
end)
local loading = false
local function setOpen(on)
	if loading then return end
	if not on then if win.Enabled then Showcase.close() end return end
	if Showcase.isOpen then return end
	loading = true
	local ok, now = pcall(function() return Get:InvokeServer() end)
	loading = false
	if not ok or not now or Showcase.busy() then return end
	state = now
	kind, at, mode, shownKey, hatching = "weapon", state.worn, 0, nil, nil
	for i = #Rules.EGG_ORDER, 1, -1 do if eggs(Rules.EGG_ORDER[i]) > 0 then kind, at = "egg", Rules.EGG_ORDER[i] break end end -- something to hatch comes first
	if _G.CloseShopWindow then _G.CloseShopWindow() end
	win.Enabled = true
	fit()
	if not Showcase.open({ gui = win, pad = pad, room = room, scene = "Armory", closed = function()
		win.Enabled, hatching, ex = false, nil, nil
		result.Visible = false
		sound("paper")
	end }) then win.Enabled = false return end
	render()
	sound("paper")
	hintText.Text, hint.Visible = "◀  DRAG TO TURN  ▶", not knows
	for i, g in ipairs(groups) do
		g.f.Position = g.away
		task.delay(0.12 + i * 0.05, function() if Showcase.isOpen and win.Enabled then tween(g.f, 0.42, { Position = g.rest }, Enum.EasingStyle.Back) end end)
	end
end
_G.ToggleWeapons = function() setOpen(not Showcase.isOpen) end
shut.root.MouseButton1Click:Connect(function() setOpen(false) end)
RunService.RenderStepped:Connect(function()
	if not win.Enabled or not hint.Visible then return end
	local v = win.AbsoluteSize
	local x = hatching and v.X / 2 or (LEFT_W * uiSize + v.X - RIGHT_W * uiSize) / 2
	hint.Position = UDim2.fromOffset(x, v.Y - (hatching and 90 or BOTTOM_H + 28) * uiSize)
	hint.Rotation = math.sin(os.clock() * 3) * 2
	if not hatching and Showcase.dragged then knows = true hint.Visible = false end
end)

------------------------------------------------------------ an egg was found: it flies into the button
local sky = holder(side, UDim2.fromScale(1, 1), UDim2.new())
sky.ZIndex, sky.Active = 30, false
Egg.OnClientEvent:Connect(function(egg, pos)
	local E = Rules.Eggs[egg]
	if not E then return end
	task.wait(0.4) -- a boss: its film starts now, the egg waits until it is over. The same for the halls and the packs
	local waited = false
	while player:GetAttribute("InScene") or not side.Enabled do waited = true task.wait(0.25) end
	if waited then pos = nil task.wait(0.5) end
	while sky:FindFirstChildWhichIsA("ImageLabel") do task.wait(0.2) end -- one after the other
	local size = side.AbsoluteSize
	local from = Vector2.new(size.X / 2, size.Y * 0.45)
	if pos then
		local v, on = workspace.CurrentCamera:WorldToViewportPoint(pos)
		if on then from = Vector2.new(v.X, v.Y) end
	end
	local ic = icon(sky, UI.Icons[E.icon], 20, UDim2.fromOffset(from.X, from.Y))
	ic.ZIndex = 31
	tween(ic, 0.35, { Size = UDim2.fromOffset(96, 96), Position = UDim2.fromOffset(from.X, from.Y - 50) }, Enum.EasingStyle.Back)
	sound("found")
	local words = text(sky, string.upper(E.name) .. "!", UDim2.fromOffset(260, 34), UDim2.fromOffset(from.X - 130, from.Y + 2), 25, rgb(255, 240, 190), 2.8)
	words.ZIndex = 31
	pop(words, 0.5, 0.35)
	task.wait(1.25)
	words:Destroy()
	local to = weaponBtn.AbsolutePosition + weaponBtn.AbsoluteSize / 2 - side.AbsolutePosition
	tween(ic, 0.55, { Position = UDim2.fromOffset(to.X, to.Y), Size = UDim2.fromOffset(30, 30), Rotation = 200 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.55)
	ic:Destroy()
	sound("drop")
	weaponScale.Scale = (weaponBtn:GetAttribute("Size") or 1) * 1.25
	tween(weaponScale, 0.35, { Scale = weaponBtn:GetAttribute("Size") or 1 }, Enum.EasingStyle.Back)
end)
print("WeaponClient loaded")
