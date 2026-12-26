-- LeaderboardClient: draws the four boards at the back of the gardens. What stands on them comes from LeaderboardService,
-- the last line is always your own.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local TopLists = require(RS:WaitForChild("TopLists"))
local UI = require(RS:WaitForChild("PlantUIKit"))
local Sync = RS:WaitForChild("TopRemotes"):WaitForChild("Sync")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local P, rgb = UI.Palette, Color3.fromRGB

local W, H = 600, 600 -- pixels, 50 for a stud
local CREAM, CREAM2, INK = rgb(255, 243, 212), rgb(247, 228, 186), P.Ink
local MEDALS = { { rgb(255, 200, 46), rgb(226, 118, 26) }, { rgb(206, 218, 236), rgb(120, 138, 172) }, { rgb(232, 148, 88), rgb(158, 82, 44) } }

local function box(parent, x, y, w, h, color, corner)
	local f = Instance.new("Frame")
	f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	f.BackgroundColor3, f.BorderSizePixel, f.BackgroundTransparency = color or CREAM, 0, color and 0 or 1
	if corner then UI.addCorner(f, corner) end
	f.Parent = parent
	return f
end
local function text(parent, str, x, y, w, h, px, color, align, stroke)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Font, l.Text, l.TextSize, l.TextColor3 = 1, UI.FontDisplay, str, px, color
	l.Position, l.Size, l.TextXAlignment = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), align or Enum.TextXAlignment.Center
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	if stroke then UI.addTextStroke(l, stroke, INK) end
	return l
end

local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local function row(parent, y, h, back, place) -- one line: place, face, name, number
	local r = { frame = box(parent, 16, y, W - 32, h, back, 12) }
	local first = place == 1
	local px = first and 32 or 26
	local medal = place and MEDALS[place]
	if medal then
		local m = box(r.frame, 8, (h - 34) / 2, 34, 34, medal[1], 17)
		UI.addStroke(m, 2.4, INK)
		text(m, tostring(place), 0, 0, 34, 34, 24, P.White, nil, 1.8)
	else
		r.place = text(r.frame, place and tostring(place) or "", 4, 0, 42, h, place and 24 or 22, place and rgb(140, 100, 66) or P.White, nil, not place and 1.8)
	end
	local s = h - (first and 10 or 6)
	r.face = Instance.new("ImageLabel")
	r.face.BackgroundColor3, r.face.BorderSizePixel = rgb(196, 226, 170), 0
	r.face.Position, r.face.Size = UDim2.fromOffset(54, (h - s) / 2), UDim2.fromOffset(s, s)
	UI.addCorner(r.face, 9)
	r.face.Parent = r.frame
	r.name = text(r.frame, "", 62 + s, 0, 330 - s, h, px, place and rgb(74, 46, 34) or P.White, LEFT, not place and 2)
	r.value = text(r.frame, "", W - 32 - 190, 0, 178, h, px, place and rgb(74, 46, 34) or P.White, RIGHT, not place and 2)
	return r
end
local function fill(r, e, listFace, back)
	r.face.Visible = e ~= nil
	r.name.Text, r.value.Text = e and e.name or "", e and TopLists.number(e.v) or ""
	r.face.Image = e and ("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48"):format(math.max(e.id, 1)) or ""
	r.frame.BackgroundColor3 = e and e.id == player.UserId and listFace:Lerp(CREAM, 0.55) or back
end

local boards = {}
local function board(list, model)
	local L = TopLists.Lists[list]
	local gui = Instance.new("SurfaceGui")
	gui.Name, gui.ResetOnSpawn, gui.Adornee, gui.Face = "Board_" .. list, false, model:WaitForChild("Panel"), Enum.NormalId.Front
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 50
	gui.LightInfluence, gui.MaxDistance, gui.ClipsDescendants, gui.Active = 0.25, 120, true, false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local bg = box(gui, 0, 0, W, H, CREAM)
	local head = box(bg, 0, 0, W, 86, L.face)
	box(head, 0, 72, W, 14, L.lip)
	box(head, 0, 86, W, 5, INK)
	UI.makeIcon(head, UI.Icons[L.icon], UDim2.fromOffset(78, 78), UDim2.fromOffset(50, 38), Vector2.new(0.5, 0.5))
	text(head, L.title, 96, 0, W - 112, 72, 42, P.White, LEFT, 3)
	local b = { rows = {}, L = L }
	for i = 1, TopLists.SHOWN do
		local y, h = i == 1 and 98 or 150 + (i - 2) * 41, i == 1 and 48 or 38
		local back = i % 2 == 1 and CREAM2 or CREAM
		b.rows[i] = row(bg, y, h, back, i)
		b.rows[i].back = back
		fill(b.rows[i], nil, L.face, back)
	end
	b.crown = UI.makeIcon(b.rows[1].frame, UI.Icons.crown, UDim2.fromOffset(34, 34), UDim2.fromOffset(60, 3), Vector2.new(0.5, 0.5), 5)
	b.crown.Rotation, b.crown.Visible = -18, false
	b.empty = text(bg, "Nobody yet. Be the first!", 0, 290, W, 60, 34, rgb(140, 100, 66))
	box(bg, 0, 526, W, 5, INK)
	local foot = box(bg, 0, 531, W, H - 531, L.lip)
	b.me = row(foot, 8, 52, L.face)
	UI.addStroke(b.me.frame, 2.4, INK)
	b.me.name.Text, b.me.value.Text = "You", "..."
	b.me.face.Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48"):format(math.max(player.UserId, 1))
	gui.Parent = pg
	boards[list] = b
end

local folder = workspace:WaitForChild("Map"):WaitForChild("Leaderboards")
for _, list in ipairs(TopLists.Order) do board(list, folder:WaitForChild(list)) end

local shown = {} -- your numbers, to let them jump when they grow
Sync.OnClientEvent:Connect(function(lists, me)
	for list, b in pairs(boards) do
		if lists then
			local rows = lists[list] or {}
			for i, r in ipairs(b.rows) do fill(r, rows[i], b.L.face, r.back) end
			b.crown.Visible, b.empty.Visible = rows[1] ~= nil, rows[1] == nil
		end
		local m = me and me[list]
		if m then
			b.me.place.Text = m.rank and "#" .. m.rank or "-"
			b.me.value.Text = TopLists.number(m.v)
			if shown[list] and m.v > shown[list] then
				b.me.value.TextSize = 34
				TweenService:Create(b.me.value, TweenInfo.new(0.4, Enum.EasingStyle.Back), { TextSize = 26 }):Play()
			end
			shown[list] = m.v
		end
	end
end)
Sync:FireServer()
