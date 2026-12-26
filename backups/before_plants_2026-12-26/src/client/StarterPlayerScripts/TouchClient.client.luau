-- TouchClient: the buttons for phones and tablets, in an arc around the jump button. Each of them "presses" a key (Keys), the rest of the game
-- does not notice the difference. Tap an ability and it aims at the next enemy by itself; pull the button and you aim it like with a stick,
-- let go to fire, let go on the red X to change your mind.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Keys = require(RS:WaitForChild("Keys"))
local UI = require(RS:WaitForChild("PlantUIKit"))
local Weapons = require(RS:WaitForChild("WeaponRules"))
local Up = require(RS:WaitForChild("Upgrades"))
local P, rgb, V2, V3 = UI.Palette, Color3.fromRGB, Vector2.new, Vector3.new
local KC, MOUSE1, MOUSE2 = Enum.KeyCode, Enum.UserInputType.MouseButton1, Enum.UserInputType.MouseButton2
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

-- what the button of an ability does. hold: pressed as long as your finger is on it. aim: fires when you let go. Everything else: at once
local HOLD = { banana_boomerang = 80, pomegranate_clone = 55, ruby_rip = 54, walnut_ram = 60, petal_waltz = 52 }
local AIM = { vine_grapple = 90, tomato = 75, cherry_barrage = 75, kiwi_toss = 75, acid_puddle = 70, peel_trap = 60, puff_mine = 60, pomegranate = 80 }
local REACH = { thorn_slash = 30, rose_thorn = 20 }
local STAYS = { banana_boomerang = true } -- cannot be taken back once you have begun

------------------------------------------------------------ building blocks
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Enabled = "TouchPad", false, true, 9, false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = pg
local pad = Instance.new("Frame")
pad.Name, pad.Size, pad.BackgroundTransparency = "Pad", UDim2.fromScale(1, 1), 1
pad.Parent = gui

local function disc(parent, size, pos, color, z)
	local f = Instance.new("Frame")
	f.Size, f.Position, f.AnchorPoint, f.BackgroundColor3, f.BorderSizePixel, f.ZIndex = size, pos, V2(0.5, 0.5), color, 0, z or 1
	Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
	f.Parent = parent
	return f
end
local function label(parent, str, px, pos, z)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Font, l.Text, l.TextSize, l.TextColor3 = 1, UI.FontDisplay, str, px, P.White
	l.Size, l.AnchorPoint, l.Position, l.ZIndex = UDim2.new(1.5, 0, 0, px + 4), V2(0.5, 0.5), pos, z or 6
	l.Parent = parent
	UI.addTextStroke(l, 2, P.Ink)
	return l
end
local buttons = {}
local function button(name, px, face, lip, at) -- at: from the middle of the jump button, on a small phone
	local b = Instance.new("ImageButton")
	b.Name, b.AnchorPoint, b.Size, b.BackgroundTransparency, b.AutoButtonColor, b.Selectable = name, V2(0.5, 0.5), UDim2.fromOffset(px, px), 1, false, false
	b.Parent = pad
	local B = { b = b, px = px, at = at, name = name, scale = Instance.new("UIScale", b) }
	B.shell = disc(b, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), lip, 1)
	B.line = UI.addStroke(B.shell, 3, P.Ink)
	B.face = disc(B.shell, UDim2.new(1, 0, 1, -5), UDim2.new(0.5, 0, 0.5, -2.5), P.White, 2)
	B.tone = UI.addVerticalGradient(B.face, UI.lighten(face, 0.2), face)
	local shine = disc(B.face, UDim2.fromScale(0.62, 0.24), UDim2.fromScale(0.5, 0.17), P.White, 3)
	shine.BackgroundTransparency = 0.72
	B.icon = UI.makeIcon(B.face, "", UDim2.fromScale(0.74, 0.74), UDim2.fromScale(0.5, 0.45), nil, 4)
	B.word = label(B.face, "", px > 70 and 15 or 12, UDim2.new(0.5, 0, 1, -7), 6)
	B.shade = disc(B.face, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), rgb(14, 20, 18), 5)
	B.shadeCut = Instance.new("UIGradient", B.shade)
	B.shadeCut.Rotation, B.shade.Visible = 90, false
	B.time = label(B.face, "", px * 0.36, UDim2.fromScale(0.5, 0.45), 7)
	buttons[#buttons + 1] = B
	return B
end
local function paint(B, face, lip)
	if B.color == face then return end
	B.color = face
	B.tone.Color = UI.toneSeq(UI.lighten(face, 0.2), face)
	B.shell.BackgroundColor3 = lip or UI.darken(face, 0.56)
end
local function show(B, key, value) -- only what is new is written
	if B[key .. "Was"] == value then return end
	B[key .. "Was"] = value
	return true
end
local function wait(B, part, seconds) -- part of the pause that is left: the button fills up again from below
	part = part and part > 0 and math.ceil(part * 40) / 40 or 0
	if show(B, "part", part) then
		B.shade.Visible = part > 0
		if part > 0 then
			local k = math.clamp(part, 0.002, 0.997)
			B.shadeCut.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(k, 0.35), NumberSequenceKeypoint.new(k + 0.001, 1), NumberSequenceKeypoint.new(1, 1) })
		end
	end
	local str = part > 0 and seconds and (seconds >= 3 and tostring(math.ceil(seconds)) or string.format("%.1f", seconds)) or ""
	if show(B, "time", str) then B.time.Text = str end
end

local attack = button("Attack", 86, rgb(255, 104, 96), rgb(168, 40, 48), V2(-92, 2))
local dash = button("Dash", 48, P.SkyFace, P.SkyLip, V2(-238, -12))
local block = button("Block", 48, P.GoldFace, P.GoldLip, V2(-217, -72))
local run = button("Run", 48, P.EmeraldFace, P.EmeraldLip, V2(-150, -121))
local slots = {}
for i, at in ipairs({ V2(-177, 18), V2(-158, -50), V2(-92, -88), V2(-20, -80) }) do slots[i] = button("Ability" .. i, 58, P.ForestRow, P.ForestWell, at) end
block.icon.Image, run.icon.Image = UI.Icons.shield, UI.Icons.sprint
run.word.Text, dash.word.Text = "RUN", "DASH"
for i = 0, 1 do -- two arrows for the dash
	for _, s in ipairs({ -1, 1 }) do
		local f = disc(dash.face, UDim2.fromOffset(16, 6), UDim2.new(0.5, i * 11 - 6, 0.42, s * 4.4), P.White, 4)
		f.Rotation = -s * 45
		UI.addStroke(f, 1.6, P.Ink)
	end
end
local cross = button("Cancel", 54, P.CrimsonFace, P.CrimsonLip, V2(-92, -186))
for _, r in ipairs({ 45, -45 }) do
	local f = disc(cross.face, UDim2.fromOffset(28, 8), UDim2.fromScale(0.5, 0.5), P.White, 4)
	f.Rotation = r
	UI.addStroke(f, 1.8, P.Ink)
end
cross.b.Visible, cross.b.Active = false, false
-- the stick that appears under your finger
local base = disc(pad, UDim2.fromOffset(130, 130), UDim2.new(), P.Ink, 8)
base.Name, base.BackgroundTransparency, base.Visible = "Stick", 0.72, false
UI.addStroke(base, 3, P.White, 0.35)
local knob = disc(base, UDim2.fromOffset(46, 46), UDim2.fromScale(0.5, 0.5), P.White, 9)
knob.BackgroundTransparency = 0.15
UI.addStroke(knob, 3, P.Ink)

------------------------------------------------------------ where everything is
local S = 1
local function place()
	local phone = Keys.touch()
	gui.Enabled = phone
	if not phone then return end
	local w, h
	S, w, h = Keys.screen()
	local tc = pg:FindFirstChild("TouchGui") and pg.TouchGui:FindFirstChild("TouchControlFrame")
	local jump = tc and tc:FindFirstChild("JumpButton")
	local mid = V2(w - 60, h - 55)
	if jump and jump.AbsoluteSize.X > 10 then mid = jump.AbsolutePosition + jump.AbsoluteSize / 2 - gui.AbsolutePosition end
	for _, B in ipairs(buttons) do
		B.mid = mid + B.at * S
		B.b.Position = UDim2.fromOffset(B.mid.X, B.mid.Y)
		B.scale.Scale = S
	end
	base.Size, knob.Size = UDim2.fromOffset(130 * S, 130 * S), UDim2.fromOffset(46 * S, 46 * S)
end
Keys.Changed:Connect(place)
task.spawn(function() -- the jump button comes a little later
	local tg = pg:WaitForChild("TouchGui", 30)
	local tc = tg and tg:WaitForChild("TouchControlFrame", 30)
	local jump = tc and tc:WaitForChild("JumpButton", 30)
	if jump then
		jump:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
		jump:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	end
	place()
end)
place()

------------------------------------------------------------ the spot on the ground while you aim
local spot
local function drop() if spot then spot.f:Destroy() spot = nil end end
local function part(shape, folder)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Material, p.Shape = true, false, false, false, false, Enum.Material.Neon, shape
	p.Parent = folder
	return p
end
local function draw(char)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local at, body = nil, nil
	if root and Keys.pull and Keys.pull.Magnitude > 0.2 then at, body = Keys.point(char) end
	if not at then drop() return end
	if not spot then
		spot = { f = Instance.new("Folder") }
		spot.f.Name, spot.f.Parent = "TouchAim", workspace
		spot.ring, spot.dot, spot.way = part(Enum.PartType.Cylinder, spot.f), part(Enum.PartType.Cylinder, spot.f), part(Enum.PartType.Block, spot.f)
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local feet = root.Position - V3(0, (hum and hum.HipHeight or 2) + root.Size.Y / 2 - 0.15, 0)
	local size = 6
	if body then
		local r, h = body:FindFirstChild("HumanoidRootPart") or body.PrimaryPart, body:FindFirstChildOfClass("Humanoid")
		at = r.Position - V3(0, h.HipHeight + r.Size.Y / 2 - 0.15, 0)
		size = math.max(6, math.max(r.Size.X, r.Size.Z) + 3)
	else at += V3(0, 0.15, 0) end
	local color = body and rgb(255, 92, 84) or rgb(255, 236, 150)
	local flat = CFrame.Angles(0, 0, math.rad(90))
	size += math.sin(os.clock() * 9) * 0.3
	spot.ring.Size, spot.ring.CFrame, spot.ring.Color, spot.ring.Transparency = V3(0.1, size, size), CFrame.new(at) * flat, color, 0.62
	spot.dot.Size, spot.dot.CFrame, spot.dot.Color, spot.dot.Transparency = V3(0.16, size * 0.4, size * 0.4), CFrame.new(at) * flat, color, 0.2
	local d = at - feet
	local long = d.Magnitude - size / 2 - 2
	spot.way.Transparency = long > 1 and 0.55 or 1
	if long > 1 then
		spot.way.Size, spot.way.Color = V3(0.5, 0.08, long), color
		spot.way.CFrame = CFrame.lookAt(feet + d.Unit * (2 + long / 2), at)
	end
end

------------------------------------------------------------ fingers
local fingers = {} -- by InputObject
local pressed = {} -- by button
local form -- what the buttons mean now: "plain", "cannon", "grapple", "other", "seed"
local SLOT = { KC.Q, KC.E, KC.R, KC.F }
local function squish(B, on) TweenService:Create(B.scale, TweenInfo.new(on and 0.06 or 0.22, on and Enum.EasingStyle.Quad or Enum.EasingStyle.Back), { Scale = S * (on and 0.88 or 1) }):Play() end
local function tap(key)
	Keys.press(key)
	task.delay(0.06, Keys.release, key)
end
local puller -- the finger that aims
local function overCross(p) return cross.b.Visible and (p - cross.mid).Magnitude < 44 * S end
local function endPull()
	puller, base.Visible, cross.b.Visible = nil, false, false
	drop()
	local was = Keys.pull
	task.delay(0.25, function() if Keys.pull == was and not puller then Keys.pull, Keys.reach = nil, 60 end end) -- the ability still reads it in this moment
end
local function movePull(F, p)
	local d = (p - F.B.mid) / (60 * S)
	if d.Magnitude > 1 then d = d.Unit end
	F.far = F.far or (p - F.from).Magnitude > 13 * S
	if not F.far then return end
	Keys.pull = V2(d.X, -d.Y)
	base.Visible, base.Position = true, UDim2.fromOffset(F.B.mid.X, F.B.mid.Y)
	knob.Position = UDim2.fromScale(0.5 + d.X * 0.46, 0.5 + d.Y * 0.46)
	cross.b.Visible = not STAYS[F.id]
	cross.scale.Scale = S * (overCross(p) and 1.22 or 1)
end
local function begin(B, input)
	if pressed[B] then return end
	local F = { B = B, from = V2(input.Position.X, input.Position.Y) - gui.AbsolutePosition }
	F.at = F.from
	pressed[B], fingers[input] = F, F
	squish(B, true)
	if B == attack then
		F.key = MOUSE1
		Keys.press(MOUSE1)
	elseif B == dash then tap(KC.C)
	elseif B == run then tap(KC.ButtonL3)
	elseif B == block then
		if form == "seed" then if _G.StopPlacing then _G.StopPlacing() end
		elseif form == "cannon" then tap(KC.Space)
		elseif form == "grapple" then tap(MOUSE2)
		else F.key = KC.V Keys.press(KC.V) end
	else
		local i = table.find(slots, B)
		local id = i and (_G.EquippedAbilities or {})[i]
		if not id then
			if i and _G.ToggleAbilityMenu then _G.ToggleAbilityMenu() end
			return
		end
		F.id = id
		if not puller then Keys.pull, Keys.reach = nil, HOLD[id] or AIM[id] or REACH[id] or 60 end
		if HOLD[id] then
			F.key = SLOT[i]
			if not puller then puller, F.pulls = F, true end
			Keys.press(SLOT[i])
		elseif AIM[id] then
			F.fire = SLOT[i]
			if not puller then puller, F.pulls = F, true end
		else tap(SLOT[i]) end
	end
end
local function finish(input, lost)
	local F = fingers[input]
	if not F then return end
	fingers[input], pressed[F.B] = nil, nil
	squish(F.B, false)
	local no = lost or F.pulls and overCross(F.at)
	if F.key then
		if no and F.id and not STAYS[F.id] then -- the other mouse button takes it back
			Keys.press(MOUSE2)
			Keys.release(MOUSE2)
		end
		Keys.release(F.key)
	elseif F.fire and not no then tap(F.fire) end
	if F.pulls then endPull() end
end
local function loseAll() for input in pairs(table.clone(fingers)) do finish(input, true) end Keys.releaseAll() end
for _, B in ipairs(buttons) do
	if B ~= cross then
		B.b.InputBegan:Connect(function(input)
			if input.UserInputState ~= Enum.UserInputState.Begin then return end -- a finger that only slides over it
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == MOUSE1 then begin(B, input) end
		end)
	end
end
UIS.InputChanged:Connect(function(input)
	local F = fingers[input]
	if not F and input.UserInputType == Enum.UserInputType.MouseMovement then
		for i, f in pairs(fingers) do if i.UserInputType == MOUSE1 then F = f end end
	end
	if not F then return end
	F.at = V2(input.Position.X, input.Position.Y) - gui.AbsolutePosition
	if F.pulls then movePull(F, F.at) end
end)
UIS.InputEnded:Connect(function(input) finish(input) end)
UIS.WindowFocusReleased:Connect(loseAll)
player.CharacterAdded:Connect(loseAll)

------------------------------------------------------------ what they look like now
local abilities = {}
local function ability(id)
	if not abilities[id] then for _, ab in ipairs(_G.AbilityRegistry or {}) do abilities[ab.id] = ab end end
	return abilities[id]
end
local function covered() -- a window is open
	if _G.MenuOpen or player:GetAttribute("InScene") then return true end
	for _, n in ipairs({ "QuestWindow", "SettingsGui", "ControlsGuideGui", "PodWindow", "AwayWindow", "WeaponHall", "SkinHall" }) do
		local g = pg:FindFirstChild(n)
		if g and g.Enabled then return true end
	end
	local seeds, hud = pg:FindFirstChild("SeedsInventoryGui"), pg:FindFirstChild("NatureHUD")
	for _, holder in ipairs({ seeds or false, hud and hud:FindFirstChild("WindowsLayer") or false }) do
		for _, w in ipairs(holder and holder:GetChildren() or {}) do if w:IsA("GuiObject") and w.Visible then return true end end
	end
	return false
end
local NOFEET = { "FlytrapForm", "SunForm" }
local function meaning(char)
	if workspace:FindFirstChild("PlantGhost") then return "seed" end
	if char:GetAttribute("CannonForm") then return "cannon" end
	if _G.GrappleActive then return "grapple" end
	for _, a in ipairs(NOFEET) do if char:GetAttribute(a) then return "other" end end
	return "plain"
end
local WORDS = { cannon = { "SHOOT", "OUT" }, grapple = { "FLY", "PULL" }, seed = { "", "STOP" }, other = { "", "" }, plain = { "", "BLOCK" } }
local function look()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local on = hum ~= nil and hum.Health > 0 and not covered()
	if on ~= pad.Visible then
		pad.Visible = on
		if not on then loseAll() end
	end
	if not on then return end
	local now = meaning(char)
	if now ~= form then
		form = now
		dash.b.Visible = now == "plain" or now == "grapple"
		run.b.Visible = dash.b.Visible
		block.b.Visible = now ~= "other"
		attack.b.Visible = now ~= "seed"
		for _, B in ipairs(slots) do B.b.Visible = now ~= "seed" end
		block.word.Text = WORDS[now][2]
		block.icon.Image = (now == "plain") and UI.Icons.shield or now == "grapple" and UI.AbilityIcons.vine_grapple or ""
		paint(block, now == "plain" and P.GoldFace or now == "grapple" and P.EmeraldFace or P.CrimsonFace)
	end
	local fight = _G.Fight or {}
	local weapon = UI.Icons["w_" .. Weapons.of(player)] or UI.Icons.weapons
	if show(attack, "icon", weapon) then attack.icon.Image = weapon end
	local word = WORDS[now][1]
	if word == "" and now == "plain" and fight.says ~= "COMBO" then word = fight.says or "" end
	if fight.strong and now == "plain" then word = "STRONG!" end
	if show(attack, "word", word) then attack.word.Text = word end
	paint(attack, fight.strong and P.GoldFace or rgb(255, 104, 96))
	wait(attack, now == "plain" and fight.says == "RELOAD" and fight.wait and 1 - fight.wait or 0)
	wait(dash, fight.dash or 0)
	paint(run, char:GetAttribute("SprintOn") and P.GoldFace or P.EmeraldFace)
	local clock = tick()
	local open = player:GetAttribute("Level") and Up.open(player) or 4
	for i, B in ipairs(slots) do
		local shut = i > open
		local id = not shut and (_G.EquippedAbilities or {})[i]
		local ab = id and ability(id)
		if show(B, "id", shut and "shut" or ab and id or false) then
			paint(B, ab and ab.color or P.ForestRow, not ab and P.ForestWell or nil)
			B.icon.Image = shut and UI.Icons.lock or ab and (UI.AbilityIcons[id] or "") or ""
			B.time.Text, B.timeWas = ab and "" or "+", ab and "" or "+"
			B.shell.BackgroundTransparency, B.face.BackgroundTransparency = ab and 0 or 0.4, ab and 0 or 0.4
			if not ab then wait(B, 0) B.word.Text, B.wordWas, B.time.Text, B.timeWas = shut and "LV " .. Up.SLOTS[i] or "", "", shut and "" or "+", shut and "" or "+" end
		end
		if ab then
			local c = (_G.AbilityCooldowns or {})[id]
			local left = c and c.cd - (clock - c.lastUsed) or 0
			wait(B, c and c.cd > 0 and math.clamp(left / c.cd, 0, 1) or 0, left)
			local str = c and (c.stackText or c.charges ~= nil and c.charges .. "/3") or ""
			if show(B, "word", str) then B.word.Text = str end
		end
	end
end
local nextLook = 0
RunService.RenderStepped:Connect(function()
	if not gui.Enabled then return end
	if puller and Keys.pull then draw(player.Character) end
	if os.clock() < nextLook then return end
	nextLook = os.clock() + 0.05
	look()
end)
