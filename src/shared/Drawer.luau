-- Drawer: the menu buttons on the left and on the right can be pushed off the screen. A small tab stays at the edge and brings them back.
-- Tap the tab or drag it; on a keyboard H does both sides. What you chose is remembered (QuestService saves it).
--   Drawer.frame(side, gui)       a layer as big as the screen: everything in it slides with that side
--   Drawer.tabIn(side, gui)       makes the tab
--   Drawer.place(side, w, y, k, far)   w: how far the buttons reach from the edge, y: the middle of the tab, k: its size, far: how far everything has to go
--   Drawer.peek(side)             Pip points at a button: open it for a moment. Drawer.peek() ends that
--   Drawer.room(side)             how many pixels are taken on that side
--   Drawer.mark(side, key, n)     something is waiting behind the tab: a red number while it is closed
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local UI = require(RS:WaitForChild("PlantUIKit"))
local P = UI.Palette
local lp = Players.LocalPlayer

local D = {}
local sides = {}
for name, sign in pairs({ Left = -1, Right = 1 }) do sides[name] = { name = name, sign = sign, t = 0, goal = 0, w = 80, y = 200, k = 1, frames = {}, marks = {} } end -- t: 0 open, 1 pushed away
local listeners, chosen = {}, false

local function draw(s)
	for _, f in ipairs(s.frames) do
		f.Position = UDim2.fromOffset(s.sign * math.floor(s.t * math.max(s.w + 30, s.far or 0)), 0)
		f.Visible = s.t < 0.97
	end
	if not s.tab then return end
	local x = (s.w + 4) * (1 - s.t)
	s.tab.Position = s.sign < 0 and UDim2.fromOffset(math.floor(x), s.y) or UDim2.new(1, -math.floor(x), 0, s.y)
	s.scale.Scale = s.k
	s.arrow.Rotation = (s.goal > 0.5 and -90 or 90) * -s.sign
	local n = 0
	for _, c in pairs(s.marks) do n += c end
	s.dot.Visible, s.dotText.Text = s.goal > 0.5 and n > 0, tostring(math.min(n, 99))
	s.hint.Text = (s.goal > 0.5 and "MENU" or "HIDE") .. "  [H]"
end
local moving
local function run()
	moving = moving or RunService.RenderStepped:Connect(function(dt)
		local busy = false
		for _, s in pairs(sides) do
			if not s.held and s.t ~= s.goal then
				s.t += (s.goal - s.t) * (1 - math.exp(-16 * dt))
				if math.abs(s.goal - s.t) < 0.005 then s.t = s.goal else busy = true end
				draw(s)
			end
		end
		if not busy then moving:Disconnect() moving = nil end
	end)
end

function D.closed(side) return sides[side].goal > 0.5 end
function D.onChange(fn) listeners[#listeners + 1] = fn end
function D.set(side, closed, quiet) -- quiet: not chosen by the player just now
	local s = sides[side]
	local goal = closed and 1 or 0
	local new = goal ~= s.goal
	s.goal = goal
	draw(s)
	run()
	if not new then return end
	for _, fn in ipairs(listeners) do task.spawn(fn, side, closed) end
	if quiet then return end
	s.deny, s.peeked = s.peeked and closed or nil, nil -- closed by hand although Pip wanted it: then it stays closed
	chosen = true
	RS.QuestRemotes.Pip:FireServer("menus", D.closed("Left"), D.closed("Right"))
end
function D.peek(side)
	for name, s in pairs(sides) do
		if name == side then
			if s.goal > 0.5 and not s.deny then
				D.set(name, false, true)
				s.peeked = true
			end
		else
			s.deny = nil
			if s.peeked then s.peeked = nil D.set(name, true, true) end
		end
	end
end
function D.frame(side, gui)
	local f = Instance.new("Frame")
	f.Name, f.Size, f.BackgroundTransparency = "Drawer", UDim2.fromScale(1, 1), 1
	f:SetAttribute("Side", side)
	f.Parent = gui
	table.insert(sides[side].frames, f)
	draw(sides[side])
	return f
end
function D.place(side, w, y, k, far)
	local s = sides[side]
	s.w, s.y, s.k, s.far = w, math.floor(y), k, far
	draw(s)
end
function D.mark(side, key, n)
	sides[side].marks[key] = n
	draw(sides[side])
end
function D.room(side) -- how much of the screen the buttons and the tab take on that side
	local s = sides[side]
	return (s.w + 4) * (1 - s.goal) + 28 * s.k
end

function D.tabIn(side, gui)
	local s = sides[side]
	local b = Instance.new("TextButton")
	b.Name, b.Text, b.AutoButtonColor, b.Size, b.AnchorPoint = "MenuTab", "", false, UDim2.fromOffset(28, 58), Vector2.new(s.sign < 0 and 0 or 1, 0.5)
	b.BackgroundColor3, b.BorderSizePixel, b.ZIndex = P.ForestWell, 0, 1
	UI.addCorner(b, 11)
	UI.addStroke(b, 2.8, P.Ink)
	local face = Instance.new("Frame", b)
	face.Size, face.BackgroundColor3, face.BorderSizePixel, face.ZIndex = UDim2.new(1, 0, 1, -5), P.White, 0, 41
	UI.addCorner(face, 11)
	UI.addVerticalGradient(face, UI.lighten(P.EmeraldFace, 0.18), P.EmeraldFace)
	local arrow = Instance.new("TextLabel", face)
	arrow.Size, arrow.Position, arrow.AnchorPoint = UDim2.fromOffset(28, 28), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)
	arrow.BackgroundTransparency, arrow.Font, arrow.Text, arrow.TextSize, arrow.TextColor3, arrow.ZIndex = 1, UI.FontDisplay, "▼", 19, P.White, 42
	UI.addTextStroke(arrow, 2, P.Ink)
	local dot = Instance.new("Frame", b)
	dot.Size, dot.Position, dot.AnchorPoint, dot.BackgroundColor3, dot.BorderSizePixel, dot.ZIndex = UDim2.fromOffset(24, 24), UDim2.new(s.sign < 0 and 1 or 0, 0, 0, 0), Vector2.new(0.5, 0.5), P.CrimsonFace, 0, 43
	UI.addCorner(dot, 12)
	UI.addStroke(dot, 2.4, P.Ink)
	local num = Instance.new("TextLabel", dot)
	num.Size, num.BackgroundTransparency, num.Font, num.TextSize, num.TextColor3, num.ZIndex = UDim2.fromScale(1, 1), 1, UI.FontDisplay, 14, P.White, 44
	UI.addTextStroke(num, 1.6, P.Ink)
	local hint = Instance.new("TextLabel", b)
	hint.Size, hint.AnchorPoint, hint.Position = UDim2.fromOffset(90, 24), Vector2.new(s.sign < 0 and 0 or 1, 0.5), UDim2.new(s.sign < 0 and 1 or 0, -8 * s.sign, 0.5, 0)
	hint.BackgroundColor3, hint.BorderSizePixel, hint.Font, hint.TextSize, hint.TextColor3, hint.ZIndex, hint.Visible = P.ForestWell, 0, UI.FontDisplay, 14, P.White, 45, false
	UI.addCorner(hint, 8)
	UI.addStroke(hint, 2.2, P.Ink)
	local wide = Instance.new("TextButton", b) -- a thumb is wider than the tab
	wide.Name, wide.Text, wide.BackgroundTransparency, wide.Size, wide.Position, wide.AnchorPoint, wide.ZIndex = "Touch", "", 1, UDim2.new(1, 16, 1, 16), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), 46
	s.tab, s.arrow, s.dot, s.dotText, s.hint, s.scale = b, arrow, dot, num, hint, Instance.new("UIScale", b)
	b.Parent = gui
	draw(s)

	wide.MouseEnter:Connect(function() hint.Visible = UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse end)
	wide.MouseLeave:Connect(function() hint.Visible = false end)
	wide.InputBegan:Connect(function(input)
		if s.held or input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local mouse = input.UserInputType == Enum.UserInputType.MouseButton1
		local from, t0, dx = input.Position.X, s.t, 0
		s.held = true
		local a, z
		a = UIS.InputChanged:Connect(function(other)
			if other ~= input and not (mouse and other.UserInputType == Enum.UserInputType.MouseMovement) then return end
			dx = other.Position.X - from
			s.t = math.clamp(t0 + dx * s.sign / s.w, 0, 1)
			draw(s)
		end)
		z = UIS.InputEnded:Connect(function(other)
			if other ~= input and not (mouse and other.UserInputType == Enum.UserInputType.MouseButton1) then return end
			a:Disconnect()
			z:Disconnect()
			s.held = nil
			if math.abs(dx) < 10 then D.set(side, s.goal < 0.5) else D.set(side, dx * s.sign > 0) end
			run()
		end)
	end)
	return b
end

UIS.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= Enum.KeyCode.H or UIS:GetFocusedTextBox() then return end
	local close = not (D.closed("Left") and D.closed("Right"))
	D.set("Left", close)
	D.set("Right", close)
end)
local function remembered()
	local v = lp:GetAttribute("MenusHidden")
	if chosen or type(v) ~= "string" then return end
	D.set("Left", v:find("L") ~= nil, true)
	D.set("Right", v:find("R") ~= nil, true)
end
lp:GetAttributeChangedSignal("MenusHidden"):Connect(remembered)
remembered()
return D
