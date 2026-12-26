-- PodClient: two reasons to come back tomorrow.
-- 1. The Surprise Pod next to your garden gate. It ripens in real time (Quests.POD_TIME); when it is ripe you press E, it bursts and a new one starts.
--    Only the owner sees it. What is inside: Quests.Pod, counted and paid by QuestService. The attribute PodPosition tells Pip where it stands.
-- 2. The WELCOME BACK window: what your plants did while you were gone (GardenService.growWhileAway).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local UI = require(RS:WaitForChild("PlantUIKit"))
local Quests = require(RS:WaitForChild("Quests"))
local Prog = require(RS:WaitForChild("PlantProgression"))
local Eggs = require(RS:WaitForChild("WeaponRules")).Eggs
local Pip = require(RS:WaitForChild("Pip"))
local Looks = require(RS:WaitForChild("PlantLooks"))
local P, rgb, V2, V3 = UI.Palette, Color3.fromRGB, Vector2.new, Vector3.new
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local quests = RS:WaitForChild("QuestRemotes")
local Sync, Claim, Dev = quests:WaitForChild("Sync"), quests:WaitForChild("Claim"), quests:WaitForChild("DevFinish")
local gardenRemotes = RS:WaitForChild("GardenRemotes")
local gardens = workspace:WaitForChild("Map"):WaitForChild("Gardens")
local DARK, SOFT, PANEL = rgb(60, 42, 38), rgb(134, 104, 84), rgb(255, 250, 232)
local PINK, PINK2 = rgb(255, 118, 160), rgb(182, 44, 98)
local PACK_ICON = { Common = "pack_common", Rare = "pack_rare", Legendary = "pack_legendary" }

local pod -- { n = how many were opened, ready = when the next one is ripe }
local mine -- number of the player's garden

------------------------------------------------------------ little helpers
local SOUNDS = { boom = { "1841354529", 0.45, 1 }, win = { "9113520310", 0.7, 0.9 }, paper = { "9114518577", 0.3, 1 }, tick = { "9113929167", 0.25, 0.9 }, rustle = { "9114518577", 0.5, 0.8 } }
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
	f.Size, f.Position, f.BackgroundColor3, f.BorderSizePixel, f.AnchorPoint = size, pos, color, 0, anchor or V2()
	f.Parent = parent
	if radius then UI.addCorner(f, radius) end
	return f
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
local function pop(o, from, t)
	local s = o:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", o)
	s.Scale = from
	tween(s, t or 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end
local function left() return pod and math.max(0, pod.ready - workspace:GetServerTimeNow()) or math.huge end
local function clock(s)
	s = math.ceil(s)
	if s >= 3600 then return string.format("%dh %02dm", s // 3600, s % 3600 // 60) end
	return string.format("%dm %02ds", s // 60, s % 60)
end
local function window(name, title, headIcon, w, h, face, lip)
	local win = Instance.new("ScreenGui")
	win.Name, win.ResetOnSpawn, win.IgnoreGuiInset, win.DisplayOrder, win.Enabled = name, false, true, 48, false
	win.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	win.Parent = pg
	local dim = Instance.new("TextButton", win)
	dim.Size, dim.BackgroundColor3, dim.BackgroundTransparency, dim.BorderSizePixel, dim.AutoButtonColor, dim.Text = UDim2.fromScale(1, 1), rgb(10, 16, 13), 0.45, 0, false, ""
	local modal = UI.makeModalWindow(dim, { name = name .. "Modal", title = title, headerIcon = headIcon, width = w, height = h, position = UDim2.fromScale(0.5, 0.5), headerFaceColor = face, headerLipColor = lip, theme = "cream", maxScaleHeightMargin = 60, zIndex = 1 })
	local page = box(modal.body, UDim2.new(1, -36, 1, -62), UDim2.fromOffset(18, 50), P.White)
	page.BackgroundTransparency, page.ZIndex = 1, 5
	local me = { gui = win, page = page }
	function me.show(on)
		if win.Enabled == on then return end
		win.Enabled = on
		sound("paper")
		if on then
			if _G.CloseShopWindow then _G.CloseShopWindow() end
			local s = modal.fitScale()
			modal.scale.Scale = s * 0.78
			tween(modal.scale, 0.24, { Scale = s }, Enum.EasingStyle.Back)
		end
	end
	modal.closeBtn.MouseButton1Click:Connect(function() me.show(false) end)
	return me
end

------------------------------------------------------------ the seven pods, drawn as a row
local podWin = window("PodWindow", "SURPRISE POD", UI.Icons.leaf_sprig, 778, 400, PINK, PINK2)
local podClock
local function rewards(parent, r, y) -- one or two pictures with their amounts
	local list = {}
	if r.pack then list[#list + 1] = { UI.Icons[PACK_ICON[r.pack]], string.upper(r.pack) } end
	if r.egg then list[#list + 1] = { UI.Icons[Eggs[r.egg].icon], "EGG" } end
	if r.nectar then list[#list + 1] = { UI.Icons.nectar, r.nectar } end
	if r.gold then list[#list + 1] = { UI.Icons.coin, r.gold } end
	local px = #list > 2 and 33 or 54
	for i, e in ipairs(list) do
		local at = y + (i - 0.5) * (150 / #list)
		icon(parent, e[1], px, UDim2.new(0.5, 0, 0, at - 9))
		text(parent, tostring(e[2]), UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 0, at + px * 0.36 - 5), 14, P.White, 1.8).ZIndex = 4
	end
end
local function drawPods(just) -- just: the reward that jumped out a moment ago
	local page = podWin.page
	page:ClearAllChildren()
	podClock = nil
	local week, now = pod.n // #Quests.Pod, pod.n % #Quests.Pod + 1
	if just and now == 1 then week, now = week - 1, #Quests.Pod + 1 end -- the seventh was just opened: show the full row once
	text(page, just and "Here is your present!" or left() <= 0 and "It is ready! Go to your gate and open it." or "A present grows next to your gate. Every one is better than the last!", UDim2.new(1, 0, 0, 28), UDim2.fromOffset(0, 0), 20, DARK)
	for i, r in ipairs(Quests.Pod) do
		local got, next_ = i < now, i == now
		local face = got and P.EmeraldFace or next_ and P.GoldFace or i == #Quests.Pod and PINK or rgb(196, 170, 134)
		local shell = box(page, UDim2.fromOffset(98, 206), UDim2.fromOffset((i - 1) * 107 + 1, 38), UI.darken(face, 0.6), 14)
		UI.addStroke(shell, next_ and 4 or 2.6, P.Ink)
		local f = box(shell, UDim2.new(1, 0, 1, -5), UDim2.new(), face, 14)
		text(f, "DAY " .. (week * #Quests.Pod + i), UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 5), 18, P.White, 2.2)
		rewards(f, r, 40)
		if got then
			local c = icon(shell, UI.Icons.check, 44, UDim2.new(1, -12, 1, -12))
			c.ZIndex = 6
			if just and i == now - 1 then pop(shell, 0.6, 0.5) pop(c, 2.4, 0.35) end
		end
	end
	local foot = box(page, UDim2.new(1, -250, 0, 62), UDim2.fromOffset(0, 258), PANEL, 14)
	UI.addStroke(foot, 2.4, P.Ink)
	icon(foot, UI.Icons.clock, 46, UDim2.fromOffset(34, 31))
	podClock = text(foot, "", UDim2.new(1, -74, 0, 28), UDim2.fromOffset(66, 6), 21, DARK, nil, Enum.TextXAlignment.Left)
	text(foot, "It keeps growing while you are away, and it waits for you.", UDim2.new(1, -74, 0, 20), UDim2.fromOffset(66, 34), 14, SOFT, nil, Enum.TextXAlignment.Left)
	local pack = just and just.pack
	local b = UI.makeButton({ parent = page, size = UDim2.fromOffset(230, 58), position = UDim2.new(1, 0, 0, 260), anchorPoint = V2(1, 0), text = pack and "SLASH THE PACK!" or "OK", textSize = 21, faceColor = P.EmeraldFace, lipColor = P.EmeraldLip })
	b.root.MouseButton1Click:Connect(function()
		podWin.show(false)
		if pack and _G.OpenPackScene then _G.OpenPackScene(pack) end
	end)
	if player:GetAttribute("DevMode") and left() > 0 then
		local d = UI.makeButton({ parent = page, size = UDim2.fromOffset(120, 26), position = UDim2.new(1, 0, 0, 0), anchorPoint = V2(1, 0), text = "DEV: RIPEN", textSize = 12, faceColor = P.SlateFace, lipColor = P.SlateLip, cornerRadius = 7, lipHeight = 3, strokeThickness = 2 })
		d.root.MouseButton1Click:Connect(function() Dev:FireServer("Pod") podWin.show(false) end)
	end
end

------------------------------------------------------------ the pod in the world
local folder = Instance.new("Folder")
folder.Name = "PodWorld"
folder.Parent = workspace
local plant, place, prompt, sign, signText -- the model, where it stands, its key
local opening -- while it bursts: when that began
local bits = {}

local function burst(at)
	local colors = { rgb(255, 128, 170), rgb(240, 92, 146), rgb(255, 214, 74), rgb(112, 208, 70), rgb(120, 214, 255) }
	local mesh = RS:WaitForChild("AbilityAssets"):WaitForChild("roPetal")
	for i = 1, 26 do
		local p = mesh:Clone()
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size, p.Color, p.Material = V3(0.55, 0.7, 0.15) * (0.7 + math.random() * 0.8), colors[i % #colors + 1], Enum.Material.SmoothPlastic
		p.Parent = folder
		local a, out = math.random() * math.pi * 2, 5 + math.random() * 11
		bits[#bits + 1] = { p = p, at = at + V3(0, 3, 0), v = V3(math.cos(a) * out, 16 + math.random() * 16, math.sin(a) * out), spin = V3(math.random(-9, 9), math.random(-9, 9), 0), born = os.clock(), size = p.Size }
	end
end

local function open()
	if opening or not pod then return end
	if left() > 0 then drawPods() podWin.show(true) return end
	opening = os.clock()
	sound("rustle")
	local ok, got
	task.spawn(function() ok, got = pcall(function() return Claim:InvokeServer("Pod") end) end)
	task.wait(0.9)
	local t = os.clock()
	while ok == nil and os.clock() - t < 6 do task.wait() end
	if not ok or not got then opening = nil return end
	sound("boom")
	burst(place.Position)
	task.wait(0.9)
	sound("win")
	drawPods(got)
	podWin.show(true)
	task.wait(0.4)
	opening = nil
end

local function build()
	if plant then plant.destroy() plant = nil end
	if prompt then prompt.Parent:Destroy() prompt, sign = nil, nil end
	player:SetAttribute("PodPosition", nil)
	local plot = mine and gardens:FindFirstChild("Garden_" .. mine)
	local anchor = plot and plot:FindFirstChild("ClaimAnchor")
	if not anchor then return end
	local side = anchor.Position.X < 0 and 1 or -1 -- towards the middle of the map
	local at = V3(anchor.Position.X + side * 5, anchor.Position.Y, anchor.Position.Z + 10)
	local ray = RaycastParams.new()
	ray.FilterDescendantsInstances, ray.FilterType = { folder, player.Character }, Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(at + V3(0, 8, 0), V3(0, -30, 0), ray)
	place = CFrame.new(hit and hit.Position or at)
	plant = Pip.pod(folder)
	local body = Instance.new("Part")
	body.Name, body.Size, body.CFrame, body.Transparency, body.Anchored, body.CanCollide, body.CanQuery, body.CanTouch = "PodSpot", V3(1, 1, 1), place * CFrame.new(0, 2.5, 0), 1, true, false, false, false
	body.Parent = folder
	prompt = Instance.new("ProximityPrompt")
	prompt.Name, prompt.ObjectText, prompt.ActionText, prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = "PodPrompt", "Surprise Pod", "Look", 0, 9, false
	prompt.Parent = body
	prompt.Triggered:Connect(open)
	sign = Instance.new("BillboardGui")
	sign.Size, sign.StudsOffsetWorldSpace, sign.MaxDistance, sign.LightInfluence, sign.Adornee = game:GetService("UserInputService").TouchEnabled and UDim2.fromOffset(92, 17) or UDim2.fromOffset(130, 24), V3(0, 4.4, 0), 45, 0, body
	signText = Instance.new("TextLabel", sign)
	signText.Size, signText.BackgroundTransparency, signText.Font, signText.TextScaled, signText.TextColor3 = UDim2.fromScale(1, 1), 1, UI.FontDisplay, true, P.White
	signText.RichText, signText.Text = true, ""
	UI.addTextStroke(signText, 2, P.Ink)
	sign.Parent = body
	player:SetAttribute("PodPosition", place.Position)
end

local slow, wasRipe = 0, nil
RunService.Heartbeat:Connect(function(dt)
	for i = #bits, 1, -1 do
		local b = bits[i]
		local age = os.clock() - b.born
		if age > 1.7 then
			b.p:Destroy()
			table.remove(bits, i)
		else
			b.v = b.v * (1 - dt * 1.4) + V3(0, -34 * dt, 0)
			b.at += b.v * dt
			b.p.CFrame = CFrame.new(b.at) * CFrame.Angles(b.spin.X * age, b.spin.Y * age, 0)
			if age > 1.2 then b.p.Size = b.size * math.max(0.05, (1.7 - age) / 0.5) end
		end
	end
	if not plant or not pod then return end
	local now, rest = os.clock(), left()
	slow += dt
	if slow > 0.5 then
		slow = 0
		local ripe = rest <= 0
		signText.Text = opening and "" or ripe and "READY!" or "Opens in " .. clock(rest)
		signText.TextColor3 = ripe and rgb(255, 224, 96) or P.White
		prompt.ActionText = ripe and "Open" or "Look"
		prompt.Enabled = not opening
		if podClock and podClock.Parent then podClock.Text = ripe and "Ready to open!" or "Next one opens in " .. clock(rest) end
	end
	local cam = workspace.CurrentCamera.CFrame.Position
	if (cam - place.Position).Magnitude > 160 then return end
	if opening then
		local k = now - opening
		if k < 0.9 then
			plant.pose(place * CFrame.Angles(math.sin(k * 44) * 0.13 * k, 0, math.cos(k * 39) * 0.13 * k), now, 1 + k * 0.22, true, 0)
		else
			plant.pose(place, now, 1.1, true, math.min(1, (k - 0.9) / 0.25))
		end
	else
		local grown = 1 - math.clamp(rest / Quests.POD_TIME, 0, 1)
		plant.pose(place, now, rest <= 0 and 1 or 0.42 + 0.45 * grown, rest <= 0, 0)
	end
end)

------------------------------------------------------------ WELCOME BACK
local awayWin = window("AwayWindow", "WELCOME BACK!", UI.Icons.leaf_sprig, 640, 504, P.EmeraldFace, P.EmeraldLip)
local function along(plant_, growth) -- 0 = just planted, 0.5 = stage 2, 1 = stage 3
	local t = Prog.getThresholds(plant_)
	if growth >= t[3] then return 1 elseif growth >= t[2] then return 0.5 + 0.5 * (growth - t[2]) / (t[3] - t[2]) end
	return 0.5 * growth / t[2]
end
local function ability(plant_, stage)
	local id = Prog.PLANTS[plant_].abilities[stage]
	for _, ab in ipairs(_G.AbilityRegistry or {}) do if ab.id == id then return ab.name end end
	return "a new ability"
end
local function welcome(report)
	local page = awayWin.page
	page:ClearAllChildren()
	local ripe = left() <= 0
	local ring = box(page, UDim2.fromOffset(76, 76), UDim2.fromOffset(0, 0), P.SkyFace, 38)
	UI.addStroke(ring, 3, P.Ink)
	Pip.portrait(ring, 2)
	local h = math.floor(report.away / 3600)
	text(page, #report.plants > 0 and "Look what your plants did while you were gone!" or "Good to see you again!", UDim2.new(1, -92, 0, 34), UDim2.fromOffset(90, 6), 22, DARK, nil, Enum.TextXAlignment.Left)
	local sub = h > 0 and h .. (h == 1 and " hour" or " hours") or math.floor(report.away / 60) .. " minutes"
	text(page, sub .. " away" .. (report.nectar > 0 and "   +" .. report.nectar .. " nectar" or ""), UDim2.new(1, -92, 0, 22), UDim2.fromOffset(90, 44), 16, SOFT, nil, Enum.TextXAlignment.Left)
	table.sort(report.plants, function(a, b) -- new stages first, then the ones that moved most
		local sa, sb = Prog.tierForGrowth(a.plant, a.to) - Prog.tierForGrowth(a.plant, a.from), Prog.tierForGrowth(b.plant, b.to) - Prog.tierForGrowth(b.plant, b.from)
		if sa ~= sb then return sa > sb end
		return along(a.plant, a.to) - along(a.plant, a.from) > along(b.plant, b.to) - along(b.plant, b.from)
	end)
	local rows = math.min(#report.plants, ripe and 3 or 4)
	local y = 90
	for i = 1, rows do
		local e = report.plants[i]
		local info = Prog.PLANTS[e.plant]
		local was, is = Prog.tierForGrowth(e.plant, e.from), Prog.tierForGrowth(e.plant, e.to)
		local f = box(page, UDim2.new(1, 0, 0, 58), UDim2.fromOffset(0, y), PANEL, 13)
		UI.addStroke(f, 2.4, P.Ink)
		icon(f, UI.PlantIcons[e.plant] or UI.Icons.seeds, 50, UDim2.fromOffset(34, 29))
		text(f, Looks.title(e.size, e.shiny, e.plant), UDim2.fromOffset(180, 22), UDim2.fromOffset(66, 5), 17, DARK, nil, Enum.TextXAlignment.Left)
		local note = text(f, is > was and "NEW: " .. ability(e.plant, is) or is >= 3 and "Fully grown" or Prog.formatDuration(Prog.timeRemaining(e.plant, e.to)) .. " to stage " .. is + 1, UDim2.new(1, -260, 0, 22), UDim2.new(0, 248, 0, 5), 15, is > was and rgb(24, 128, 56) or SOFT, nil, Enum.TextXAlignment.Right)
		note.TextTruncate = Enum.TextTruncate.AtEnd
		local well = box(f, UDim2.new(1, -80, 0, 16), UDim2.fromOffset(66, 32), rgb(196, 164, 122), 8)
		UI.addStroke(well, 2, P.Ink)
		local bar = box(well, UDim2.fromScale(math.max(0.02, along(e.plant, e.from)), 1), UDim2.new(), info.color, 8)
		local half = box(well, UDim2.new(0, 3, 1, 0), UDim2.fromScale(0.5, 0), P.Ink, nil, V2(0.5, 0))
		half.ZIndex = 3
		task.delay(0.35 + i * 0.18, function()
			if not bar.Parent then return end
			tween(bar, 0.9, { Size = UDim2.fromScale(math.max(0.02, along(e.plant, e.to)), 1) }, Enum.EasingStyle.Quart)
			sound("tick")
			if is > was then task.wait(0.7) if f.Parent then pop(f, 1.06, 0.4) end end
		end)
		y += 66
	end
	if #report.plants > rows then text(page, "and " .. #report.plants - rows .. " more", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, y - 6), 14, SOFT) y += 14 end
	if ripe then
		local f = box(page, UDim2.new(1, 0, 0, 58), UDim2.fromOffset(0, y), PINK, 13)
		UI.addStroke(f, 2.8, P.Ink)
		icon(f, UI.Icons.gift, 52, UDim2.fromOffset(34, 28))
		text(f, "Your Surprise Pod is ready at your gate!", UDim2.new(1, -80, 1, 0), UDim2.fromOffset(68, 0), 20, P.White, 2.4, Enum.TextXAlignment.Left)
	end
	local b = UI.makeButton({ name = "LetsGo", parent = page, size = UDim2.fromOffset(250, 48), position = UDim2.new(0.5, 0, 1, 0), anchorPoint = V2(0.5, 1), text = "LET'S GO!", textSize = 23, faceColor = P.EmeraldFace, lipColor = P.EmeraldLip })
	b.root.MouseButton1Click:Connect(function() awayWin.show(false) end)
	awayWin.show(true)
end
gardenRemotes:WaitForChild("Away").OnClientEvent:Connect(function(report)
	local t = os.clock()
	while not pod or not player:GetAttribute("GoldReady") or player:GetAttribute("InScene") do
		if os.clock() - t > 25 then return end
		task.wait(0.2)
	end
	task.wait(1)
	if #report.plants > 0 or left() <= 0 then welcome(report) end
end)

------------------------------------------------------------ news from the server
Sync.OnClientEvent:Connect(function(state) pod = state.pod end)
gardenRemotes:WaitForChild("GardenSync").OnClientEvent:Connect(function(data)
	if not data or data.openPicker or data.garden == mine then return end
	mine = data.garden
	build()
end)
task.wait(1.4)
Sync:FireServer()
gardenRemotes:WaitForChild("RequestGarden"):FireServer()
