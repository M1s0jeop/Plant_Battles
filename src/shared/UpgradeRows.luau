-- UpgradeRows: the three upgrade boxes of an ability or a main weapon: what the row does, how far it is, and the green button that puts a point into it.
-- Used by the skills menu (AbilityMenu, next to each other) and the weapon hall (WeaponClient, below each other). The rules are in Upgrades.
--   local rows = Rows.build(parent, { size, places = { UDim2, UDim2, UDim2 }, z, face, ink, soft, flat, changed })
--   rows.show(id, mine)   which ability or weapon, and whether it is yours
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local UI = require(RS:WaitForChild("PlantUIKit"))
local Up = require(RS:WaitForChild("Upgrades"))
local P, rgb = UI.Palette, Color3.fromRGB
local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left
local GREY, GREY2 = rgb(150, 158, 160), rgb(96, 104, 108)
local M = {}

local function noise(id, volume, speed)
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed = "rbxassetid://" .. id, volume, speed
	return s
end
local BOUGHT, NOPE = noise("9113520310", 0.42, 1.12), noise("9113929167", 0.35, 0.7)

function M.build(parent, o)
	local z = o.z or 1
	local face, ink, soft = o.face or P.CreamTop, o.ink or rgb(60, 42, 38), o.soft or rgb(134, 104, 84)
	local id, mine, busy = nil, false, false
	local rows, api = {}, {}
	local function label(box, size, pos, px, color, align)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency, l.Font, l.TextSize, l.TextColor3, l.TextXAlignment = 1, UI.FontDisplay, px, color, align or LEFT
		l.Size, l.Position, l.RichText, l.ZIndex, l.Text = size, pos, true, z + 2, ""
		l.Parent = box
		return l
	end
	local function draw(i, fresh)
		local R = rows[i]
		if not id then return end
		local row, n = Up.Rows[id][i], Up.lv(player, id, i)
		local full, points = n >= Up.MAX, player:GetAttribute("UpPoints") or 0
		R.name.Text = row.name
		local g = "<font color=\"#%s\">%s</font>"
		if os.clock() < (R.says or 0) then R.value.Text = mine and "Level up for points" or "Not yours yet"
		elseif full then R.value.Text = string.format(g, "e08a10", Up.text(id, i, n))
		else R.value.Text = Up.text(id, i, n) .. " > " .. string.format(g, "2f9a4c", Up.text(id, i, n + 1)) end
		for k, pip in ipairs(R.pips) do
			pip.BackgroundColor3 = k <= n and (full and P.GoldFace or P.EmeraldFace) or rgb(214, 196, 166)
			if fresh and k == n then
				local s = pip:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", pip)
				s.Scale = 2.2
				TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
		end
		local can = mine and not full and points > 0
		R.button:setText(full and "MAX" or "+")
		R.button.label.UITextSizeConstraint.MaxTextSize = full and 12 or o.flat and 24 or 28
		if full then R.button:setTheme(P.GoldFace, P.GoldLip) elseif can then R.button:setTheme(P.EmeraldFace, P.EmeraldLip) else R.button:setTheme(GREY, GREY2) end
	end
	local function buy(i)
		if not id or busy then return end
		local R = rows[i]
		if Up.lv(player, id, i) >= Up.MAX then return end
		if not mine or (player:GetAttribute("UpPoints") or 0) < 1 then
			SoundService:PlayLocalSound(NOPE)
			R.says = os.clock() + 1.4
			draw(i)
			task.delay(1.45, draw, i)
			return
		end
		busy = true
		local ok, done = pcall(function() return RS.QuestRemotes.Upgrade:InvokeServer(id, i) end)
		busy = false
		if ok and done then SoundService:PlayLocalSound(BOUGHT) end
	end
	for i = 1, 3 do
		local box = Instance.new("Frame")
		box.Name, box.Size, box.Position, box.BackgroundColor3, box.BorderSizePixel, box.ZIndex = "Upgrade" .. i, o.size, o.places[i], face, 0, z
		box.Parent = parent
		UI.addCorner(box, 10)
		UI.addStroke(box, 2.2, P.Ink)
		local R = { box = box, pips = {} }
		rows[i] = R
		if o.flat then
			R.name = label(box, UDim2.new(1, -140, 0, 17), UDim2.fromOffset(8, 2), 14, ink)
			R.value = label(box, UDim2.new(1, -58, 0, 18), UDim2.fromOffset(0, 2), 13, soft, Enum.TextXAlignment.Right)
		else
			R.name = label(box, UDim2.new(1, -58, 0, 17), UDim2.fromOffset(9, 3), 14, ink)
			R.value = label(box, UDim2.new(1, -58, 0, 16), UDim2.fromOffset(9, 19), 13, soft)
		end
		for k = 1, Up.MAX do
			local pip = Instance.new("Frame")
			pip.Size, pip.Position, pip.BorderSizePixel, pip.ZIndex = UDim2.fromOffset(o.flat and 24 or 25, 7), UDim2.new(0, 10 + (k - 1) * (o.flat and 30 or 31), 1, -13), 0, z + 2
			pip.Parent = box
			UI.addCorner(pip, 3)
			UI.addStroke(pip, 1.6, P.Ink)
			R.pips[k] = pip
		end
		R.button = UI.makeButton({ name = "Put", parent = box, size = UDim2.new(0, 44, 1, o.flat and -6 or -10), anchorPoint = Vector2.new(1, 0.5), position = UDim2.new(1, -5, 0.5, 0), text = "+", textSize = 28, faceColor = GREY, lipColor = GREY2,
			cornerRadius = 9, lipHeight = 4, strokeThickness = 2.4, textStrokeThickness = 2, zIndex = z + 2 })
		R.button.root.MouseButton1Click:Connect(function() buy(i) end)
	end
	local seen = {}
	local function all(fresh)
		for i = 1, 3 do
			local n = id and Up.lv(player, id, i) or 0
			draw(i, fresh and n > (seen[i] or 0))
			seen[i] = n
		end
		if o.changed then o.changed(id) end
	end
	local own -- the attribute of what is shown
	function api.show(what, yours)
		if what ~= id then
			if own then own:Disconnect() end
			id = what
			own = id and player:GetAttributeChangedSignal(Up.key(id)):Connect(function() all(true) end)
		end
		mine = yours and true or false
		for i = 1, 3 do rows[i].says = nil end
		all(false)
	end
	local points = player:GetAttributeChangedSignal("UpPoints"):Connect(function()
		for i = 1, 3 do draw(i) end
		if o.changed then o.changed(id) end
	end)
	rows[1].box.Destroying:Connect(function()
		points:Disconnect()
		if own then own:Disconnect() end
	end)
	api.rows = rows
	return api
end
return M
