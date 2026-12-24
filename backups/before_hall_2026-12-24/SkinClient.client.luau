-- SkinClient: the SKINS window (which look a plant wears: a turning plant on the left, the looks on the right), the nectar that flies into
-- the bar on the left when you earn some, and the fairy lights on the Christmas plants. The rules are in SkinHandler, the skins in PlantSkins.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Tags = game:GetService("CollectionService")

local UI = require(RS:WaitForChild("PlantUIKit"))
local Skins = require(RS:WaitForChild("PlantSkins"))
local PlantVisuals = require(RS:WaitForChild("PlantVisuals"))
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

------------------------------------------------------------ the window
local win = Instance.new("ScreenGui")
win.Name, win.ResetOnSpawn, win.IgnoreGuiInset, win.DisplayOrder, win.Enabled = "SkinWindow", false, true, 46, false
win.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
win.Parent = pg
local dim = Instance.new("TextButton", win)
dim.Size, dim.BackgroundColor3, dim.BackgroundTransparency, dim.BorderSizePixel, dim.AutoButtonColor, dim.Text = UDim2.fromScale(1, 1), rgb(10, 16, 13), 0.45, 0, false, ""
local modal = UI.makeModalWindow(dim, { name = "SkinModal", title = "SKINS", headerIcon = UI.Icons.skins, width = 700, height = 500, position = UDim2.fromScale(0.5, 0.5), headerFaceColor = FACE, headerLipColor = LIP, theme = "cream", maxScaleHeightMargin = 56, zIndex = 1 })
local shield = Instance.new("TextButton", modal.outer) -- clicks on the paper do not close it
shield.Size, shield.BackgroundTransparency, shield.Text, shield.ZIndex, shield.AutoButtonColor = UDim2.fromScale(1, 1), 1, "", 1, false
local page = holder(modal.body, UDim2.new(1, -36, 1, -58), UDim2.fromOffset(18, 48))
page.ZIndex = 5

local strip = Instance.new("ScrollingFrame", page) -- your plants
strip.Size, strip.BackgroundTransparency, strip.BorderSizePixel = UDim2.new(1, 0, 0, 84), 1, 0
strip.ScrollBarThickness, strip.ScrollingDirection = 5, Enum.ScrollingDirection.X
strip.CanvasSize, strip.AutomaticCanvasSize = UDim2.new(), Enum.AutomaticSize.X
strip.ScrollBarImageColor3 = SOFT
local row = Instance.new("UIListLayout", strip)
row.FillDirection, row.Padding, row.VerticalAlignment, row.SortOrder = Enum.FillDirection.Horizontal, UDim.new(0, 9), Enum.VerticalAlignment.Center, Enum.SortOrder.LayoutOrder
local edge = Instance.new("UIPadding", strip)
edge.PaddingLeft, edge.PaddingRight, edge.PaddingBottom = UDim.new(0, 5), UDim.new(0, 5), UDim.new(0, 4)

local stageShell, stage = plate(page, UDim2.new(0, 262, 1, -96), UDim2.fromOffset(2, 92), rgb(126, 204, 246), rgb(56, 124, 178), 16)
local hill = box(stage, UDim2.new(1, 0, 0.32, 0), UDim2.fromScale(0, 0.68), rgb(120, 200, 104), 16)
local vp = Instance.new("ViewportFrame")
vp.Size, vp.BackgroundTransparency, vp.Ambient, vp.LightColor, vp.LightDirection, vp.ZIndex = UDim2.fromScale(1, 1), 1, rgb(176, 176, 186), rgb(255, 250, 238), Vector3.new(-0.5, -1, -0.7), 4
vp.Parent = stage
local cam = Instance.new("Camera", vp)
cam.FieldOfView = 30
vp.CurrentCamera = cam
local nameTag = text(stage, "", UDim2.new(1, -16, 0, 26), UDim2.fromOffset(8, 8), 21, P.White, 2.4)
nameTag.ZIndex = 8
local list = holder(page, UDim2.new(1, -284, 1, -148), UDim2.fromOffset(280, 92))
local column = Instance.new("UIListLayout", list)
column.Padding, column.SortOrder = UDim.new(0, 12), Enum.SortOrder.LayoutOrder
local purse = holder(page, UDim2.new(1, -284, 0, 44), UDim2.new(0, 280, 1, -46))
local chip = box(purse, UDim2.fromOffset(112, 38), UDim2.new(0, 2, 0.5, 0), HONEY, 12, Vector2.new(0, 0.5))
UI.addStroke(chip, 2.6, P.Ink)
icon(chip, UI.Icons.nectar, 48, UDim2.new(0, 20, 0.5, -3))
local chipText = text(chip, "0", UDim2.new(1, -46, 1, 0), UDim2.fromOffset(44, 0), 20, P.White, 2.2, LEFT)
text(purse, "Quests, monsters and growing plants give nectar", UDim2.new(1, -128, 1, 0), UDim2.fromOffset(124, 0), 14, SOFT, nil, LEFT)
local flyers = holder(win, UDim2.fromScale(1, 1), UDim2.new())
flyers.ZIndex = 60

local state, plant, look -- what the server says, the plant in front, and the look you are trying on (false: the ordinary one)
local shownKey, middle, far, zoom, turn = nil, Vector3.zero, 10, 1, 0.5
local function showPlant()
	local key = plant .. tostring(look)
	if key == shownKey then return end
	shownKey = key
	for _, c in ipairs(vp:GetChildren()) do if c:IsA("Model") then c:Destroy() end end
	local model = PlantVisuals.build(plant, 3, Vector3.zero, look or nil)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Light") then d:Destroy() end
	end
	model.Parent = vp
	local cf, size = model:GetBoundingBox()
	middle, far = cf.Position, math.max(size.Y * 1.16, size.X, size.Z) / (2 * math.tan(math.rad(15))) * 1.08 + size.Z * 0.2
	zoom = 1.35
	local skin = look and Skins.find(plant, look)
	nameTag.Text = skin and skin.name or plant
	local snow = look == "Christmas"
	tween(hill, 0.3, { BackgroundColor3 = snow and rgb(238, 246, 255) or rgb(120, 200, 104) })
	tween(stage, 0.3, { BackgroundColor3 = snow and rgb(92, 140, 214) or rgb(126, 204, 246) })
	stageShell.BackgroundColor3 = snow and rgb(40, 74, 140) or rgb(56, 124, 178)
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
	local before = state
	local ok, now = pcall(function() return Pick:InvokeServer(plant, id) end)
	busy = false
	if not ok or not now then return end
	state, look = now, id
	local new = id and not table.find(before.owned[plant] or {}, id) and table.find(now.owned[plant] or {}, id)
	sound(new and "buy" or "wear")
	if new then confetti(button.AbsolutePosition + button.AbsoluteSize / 2) end
	if win.Enabled then render() pop(stageShell, 0.94) end
end

local sure -- the price has to be clicked twice
local function card(order, id, title, line, picture, face, lip, price)
	local worn = (state.worn[plant] or false) == id
	local mine = not id or table.find(state.owned[plant] or {}, id) ~= nil
	local trying = look == id
	local b = Instance.new("TextButton", list)
	b.Size, b.BackgroundTransparency, b.Text, b.AutoButtonColor, b.LayoutOrder = UDim2.new(1, -4, 0, 104), 1, "", false, order
	local _, f = plate(b, UDim2.new(1, 0, 1, 0), UDim2.new(), trying and PANEL or rgb(246, 236, 212), trying and face or rgb(206, 184, 150), 15)
	local pic = box(f, UDim2.fromOffset(76, 76), UDim2.new(0, 11, 0.5, 0), face, 13, Vector2.new(0, 0.5))
	UI.addStroke(pic, 2.6, P.Ink)
	icon(pic, picture, 74)
	text(f, title, UDim2.new(1, -106, 0, 24), UDim2.fromOffset(98, 9), 19, DARK, nil, LEFT)
	local l = text(f, line, UDim2.new(1, -106, 0, 16), UDim2.fromOffset(98, 33), 13, SOFT, nil, LEFT)
	l.TextScaled = true
	Instance.new("UITextSizeConstraint", l).MaxTextSize = 13
	local can = mine or jar() >= price
	local words = worn and "WEARING" or mine and "WEAR" or sure == plant .. id and "SURE?" or tostring(price)
	local btn = UI.makeButton({ name = "Pick", parent = f, size = UDim2.fromOffset(136, 38), position = UDim2.fromOffset(98, 54), text = words, textSize = 18, iconImage = not mine and UI.Icons.nectar or worn and UI.Icons.check or nil, iconSize = 28,
		faceColor = worn and rgb(150, 158, 160) or mine and P.EmeraldFace or can and HONEY or rgb(168, 160, 150), lipColor = worn and rgb(96, 104, 108) or mine and P.EmeraldLip or can and HONEY2 or rgb(112, 104, 98), cornerRadius = 11, lipHeight = 4 })
	btn.root.MouseButton1Click:Connect(function()
		if worn then return end
		if mine then choose(id, btn.root) return end
		if look ~= id then look = id showPlant() end
		if not can then
			btn:setText((price - jar()) .. " MORE")
			sound("no")
			pop(btn.root, 0.9)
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

function render()
	chipText.Text = tostring(jar())
	for _, c in ipairs(strip:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	for _, c in ipairs(list:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	for i, name in ipairs(state.plants) do
		local on = name == plant
		local b = Instance.new("TextButton", strip)
		b.Size, b.BackgroundTransparency, b.Text, b.LayoutOrder = UDim2.fromOffset(68, 68), 1, "", i
		local shell, f = plate(b, UDim2.fromScale(1, 1), UDim2.new(), on and FACE or PANEL, on and LIP or rgb(206, 184, 150), 14)
		shell.Active = false
		icon(f, UI.PlantIcons[name], 58)
		if Skins.Skins[name] then
			local dot = icon(f, UI.Holiday[SEASON[Skins.Skins[name][1].id]], 30, UDim2.new(1, -7, 0, 8))
			dot.ZIndex, dot.Rotation = 9, 14
		end
		b.MouseButton1Click:Connect(function()
			if plant == name then return end
			plant, look = name, state.worn[name] or false
			sound("tick")
			render()
		end)
	end
	card(1, false, "Original", "The way it grows in the wild.", UI.PlantIcons[plant], P.EmeraldFace, P.EmeraldLip, 0)
	for i, s in ipairs(Skins.Skins[plant] or {}) do card(i + 1, s.id, s.name, s.line, UI.Holiday[SEASON[s.id]], s.face, s.lip, s.price) end
	if not Skins.Skins[plant] then
		local t = text(list, "No other looks for this one yet.", UDim2.new(1, 0, 0, 40), UDim2.new(), 15, SOFT)
		t.LayoutOrder = 2
	end
	showPlant()
end

task.delay(12, function() -- the shapes the looks are made of, so that the first try-on is there at once
	local list = {}
	for _, m in ipairs(RS:WaitForChild("AbilityAssets"):GetChildren()) do if m.Name:sub(1, 2) == "xm" then list[#list + 1] = m end end
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
end)
local loading = false
local function setOpen(on)
	if on == win.Enabled or loading then return end
	if not on then win.Enabled = false sure = nil sound("paper") return end
	loading = true
	local ok, now = pcall(function() return Get:InvokeServer() end)
	loading = false
	if not ok or not now or not now.plants[1] then return end -- still loading
	state = now
	if not plant or not table.find(state.plants, plant) then plant = state.plants[1] end
	look = state.worn[plant] or false
	if _G.CloseShopWindow then _G.CloseShopWindow() end
	render()
	win.Enabled = true
	sound("paper")
	local ts = modal.fitScale()
	modal.scale.Scale = ts * 0.78
	tween(modal.scale, 0.24, { Scale = ts }, Enum.EasingStyle.Back)
end
_G.ToggleSkins = function() setOpen(not win.Enabled) end
modal.closeBtn.MouseButton1Click:Connect(function() setOpen(false) end)
dim.MouseButton1Click:Connect(function() setOpen(false) end)
player:GetAttributeChangedSignal("NectarJar"):Connect(function() if win.Enabled and not busy then render() end end)
RunService.RenderStepped:Connect(function(dt)
	if not win.Enabled or not shownKey then return end
	turn += dt * 0.55
	zoom += (1 - zoom) * (1 - math.exp(-9 * dt))
	local a = math.sin(turn) * 0.75 -- swings to and fro, so you mostly see the front
	cam.CFrame = CFrame.lookAt(middle + Vector3.new(math.sin(a), 0.16, math.cos(a)) * far * zoom, middle)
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
			if p:IsDescendantOf(vp) or (p.Position - eye).Magnitude < 110 then
				local base = p:GetAttribute("Lit")
				if not base then base = p.Color p:SetAttribute("Lit", base) end
				p.Color = (step + (p:GetAttribute("N") or 0)) % 3 == 0 and base:Lerp(rgb(40, 24, 30), 0.55) or base
			end
		end
	end
end)
