-- SprintClient: hold Shift to sprint (controller: click the left stick, phone: the shoe button). Draws the mana bar and the dust of everybody who runs.
-- Raises the speed only on this screen (see ManaService). The camera lock that Roblox puts on Shift is on Control instead.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UI = require(RS:WaitForChild("PlantUIKit"))
local Mana = require(RS:WaitForChild("Mana"))
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local Sprint = RS:WaitForChild("Abilities"):WaitForChild("Sprint")
local P, rgb, V3 = UI.Palette, Color3.fromRGB, Vector3.new
local player = Players.LocalPlayer
local char = script.Parent
local hum, root = char:WaitForChild("Humanoid"), char:WaitForChild("HumanoidRootPart")
local BLUE, BLUE2, PALE = rgb(74, 168, 255), rgb(132, 212, 255), rgb(150, 168, 190)

task.spawn(function() -- Shift belongs to sprinting now
	local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 20)
	local lock = module and module:WaitForChild("CameraModule", 10)
	lock = lock and lock:WaitForChild("MouseLockController", 10)
	local keys = lock and lock:WaitForChild("BoundKeys", 10)
	if keys then keys.Value = "LeftControl,RightControl" end
end)

------------------------------------------------------------ the bar, right under the health
local gui = player.PlayerGui:WaitForChild("CombatJuiceGui")
local cluster = gui:WaitForChild("CombatHudCluster")
local frame = Instance.new("Frame")
frame.Name, frame.Size, frame.AnchorPoint, frame.Position = "ManaBar", UDim2.fromOffset(444, 16), Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -109)
frame.BackgroundColor3, frame.BorderSizePixel, frame.ZIndex = P.ForestWell, 0, 10
UI.addCorner(frame, 8)
local stroke = UI.addStroke(frame, 2.6, P.Ink)
local track = Instance.new("Frame", frame)
track.Size, track.BackgroundTransparency, track.ClipsDescendants, track.ZIndex = UDim2.fromScale(1, 1), 1, true, 11
UI.addCorner(track, 8)
local fill = Instance.new("Frame", track)
fill.Size, fill.BackgroundColor3, fill.BorderSizePixel, fill.ZIndex = UDim2.fromScale(1, 1), P.White, 0, 13
UI.addCorner(fill, 8)
local tone = Instance.new("UIGradient", fill)
tone.Rotation, tone.Color = 90, UI.toneSeq(BLUE2, BLUE)
local need = Instance.new("Frame", track) -- from here on you can start to sprint
need.Size, need.Position, need.BackgroundColor3, need.BackgroundTransparency, need.BorderSizePixel, need.ZIndex = UDim2.new(0, 2, 1, 0), UDim2.fromScale(Mana.START / Mana.MAX, 0), P.Ink, 0.45, 0, 14
local label = Instance.new("TextLabel", frame)
label.Size, label.BackgroundTransparency, label.Font, label.TextSize, label.TextColor3, label.ZIndex = UDim2.fromScale(1, 1), 1, UI.FontDisplay, 12, P.White, 16
UI.addTextStroke(label, 1.8, P.Ink)
local drop = UI.makeIcon(frame, UI.Icons.mana, UDim2.fromOffset(27, 27), UDim2.new(0, 5, 0.5, -1), Vector2.new(0.5, 0.5), 17)
frame.Parent = cluster

------------------------------------------------------------ running
local held, toggled = false, false
local fast, base -- the speed we have set, and the one it was made from
local asked, askedAt = false, 0 -- what the server was told last
local tired = false -- the bar ran out: let go of the key first, or wait until there is enough again
local k, shown, puff = 0, 1, 0
local function wants() return held or toggled end
UIS.InputBegan:Connect(function(i, typing)
	if typing then return end
	if i.KeyCode == Enum.KeyCode.LeftShift or i.KeyCode == Enum.KeyCode.RightShift then held, tired = true, false
	elseif i.KeyCode == Enum.KeyCode.ButtonL3 then toggled, tired = not toggled, false end
end)
UIS.InputEnded:Connect(function(i)
	if i.KeyCode == Enum.KeyCode.LeftShift or i.KeyCode == Enum.KeyCode.RightShift then held = false end
end)
UIS.WindowFocusReleased:Connect(function() held = false end)

local shoe -- phones
if UIS.TouchEnabled and not UIS.KeyboardEnabled then
	shoe = Instance.new("ImageButton", gui)
	shoe.Name, shoe.AnchorPoint, shoe.Position = "SprintBtn", Vector2.new(0.5, 0.5), UDim2.new(1, -62, 1, -196)
	UI.styleSidebarTile(shoe, UI.Icons.sprint, "SPRINT", P.SkyFace, P.SkyLip, 1)
	shoe.Activated:Connect(function() toggled, tired = not toggled, false end)
end

local BLOCKED = { [Enum.HumanoidStateType.Climbing] = true, [Enum.HumanoidStateType.Seated] = true, [Enum.HumanoidStateType.Physics] = true, [Enum.HumanoidStateType.Dead] = true }
local function able()
	return hum.Health > 0 and hum.MoveDirection.Magnitude > 0.1 and (base or 0) >= Mana.SLOWEST and not root.Anchored and not hum.PlatformStand and not BLOCKED[hum:GetState()]
end
char:GetAttributeChangedSignal("Sprinting"):Connect(function()
	if not char:GetAttribute("Sprinting") and asked then -- the server says it is over
		asked, tired, toggled = false, true, false
		if Mana.now(player) < 1 then
			TweenService:Create(stroke, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 2, true), { Color = rgb(255, 90, 90) }):Play()
			FX.sound("whoosh", root, 0.25, 0.6)
		end
	end
end)

local wide = 0 -- the view gets a little wider. Only while the picture is made: whoever reads the camera in between sees the real value
local real
RunService:BindToRenderStep("SprintView", Enum.RenderPriority.Last.Value + 5, function()
	if wide < 0.05 or FX.cam or player:GetAttribute("Scoped") then return end
	local cam = workspace.CurrentCamera
	real = cam.FieldOfView
	cam.FieldOfView = math.min(real + wide, 110)
end)
RunService.PreAnimation:Connect(function()
	if real then workspace.CurrentCamera.FieldOfView, real = real, nil end
end)

local function dust(r, h) -- small puffs behind the heels
	local g = h.FloorMaterial ~= Enum.Material.Air and V.ground(r.Position, 1, 8)
	if not g then return end
	local back = r.CFrame.LookVector
	FX.burst(g + V3(0, 0.3, 0) - back * 1.1, 3, { tex = "smoke", color = rgb(236, 232, 214), size = { { 0, 0.5 }, { 0.4, 1.5 }, { 1, 2.1 } }, fade = { { 0, 0.45 }, { 0.5, 0.75 }, { 1, 1 } }, life = { 0.3, 0.6 }, speed = { 2, 5 }, spread = Vector2.new(60, 60), drag = 3, accel = V3(0, 3, 0), add = 0, lit = 1, glow = 1.6 })
end

local step = 0
local lastFill, lastLow, lastNumber, lastDrop, lastShoe -- only what is new is written to the screen
local loop = RunService.Heartbeat:Connect(function(dt)
	-- whatever is not our own number was set by somebody else, and is the speed to come back to
	local now = hum.WalkSpeed
	if fast and math.abs(now - fast) > 0.01 then
		base = now
		fast = nil
	elseif not fast then base = now end
	local have = Mana.now(player)
	local on = wants() and not tired and able() and (asked or have >= Mana.START)
	if on ~= asked and os.clock() - askedAt > 0.08 then
		asked, askedAt = on, os.clock()
		Sprint:FireServer(on)
	end
	if asked and on then
		local want = base * Mana.SPEED + 0.0137 -- a number nobody else uses
		if not fast or math.abs(now - want) > 0.01 then
			hum.WalkSpeed = want
			fast = hum.WalkSpeed
		end
	elseif fast then
		hum.WalkSpeed = base
		fast = nil
	end
	k += ((asked and 1 or 0) - k) * (1 - math.exp(-8 * dt))
	wide = 8 * k
	-- the bar
	shown += (have / Mana.MAX - shown) * (1 - math.exp(-16 * dt))
	local long = math.floor(shown * 1000 + 0.5)
	if long ~= lastFill then
		lastFill = long
		fill.Size, fill.Visible = UDim2.fromScale(math.max(shown, 0.001), 1), shown > 0.006
	end
	local low = have < Mana.START and not asked
	if low ~= lastLow then
		lastLow = low
		tone.Color = low and UI.toneSeq(UI.lighten(PALE, 0.2), PALE) or UI.toneSeq(BLUE2, BLUE)
	end
	local number = math.floor(have + 0.5)
	if number ~= lastNumber then
		lastNumber = number
		label.Text = string.format("%d / %d MANA", number, Mana.MAX)
	end
	local s = math.floor(27 * (1 + 0.12 * k + 0.05 * k * math.sin(os.clock() * 16)) * 4 + 0.5) / 4
	if s ~= lastDrop then
		lastDrop = s
		drop.Size = UDim2.fromOffset(s, s)
	end
	if shoe and asked ~= lastShoe then
		lastShoe = asked
		shoe.Shell.BackgroundColor3 = asked and P.EmeraldLip or P.SkyLip
	end
	-- everybody's dust
	step += dt
	if step < 0.17 then return end
	step = 0
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		local r, h = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
		if r and h and c:GetAttribute("Sprinting") and (r.Position - eye).Magnitude < 100 and (r.AssemblyLinearVelocity * V3(1, 0, 1)).Magnitude > 14 then dust(r, h) end
	end
end)
script.Destroying:Connect(function() -- with the character
	loop:Disconnect()
	RunService:UnbindFromRenderStep("SprintView")
	if real then workspace.CurrentCamera.FieldOfView, real = real, nil end
end)
