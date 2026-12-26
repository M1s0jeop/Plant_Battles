-- PetalWaltzClient: Crimson Waltz. Hold to aim (right mouse button cancels) or tap: a leap back, and the rose flies to what the mouse points at.
-- Press again to step to it: behind the marked enemy or to the blossom (PetalWaltzHandler).
local Players = game:GetService("Players")
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Rules = require(RS:WaitForChild("RoseRules"))
local Moves = require(RS:WaitForChild("RoseMoves"))
local mouse = require(RS:WaitForChild("BananaMoves"))
local PetalWaltz = RS:WaitForChild("Abilities"):WaitForChild("PetalWaltz")

local lp = Players.LocalPlayer
local char = script.Parent
local root, hum = char:WaitForChild("HumanoidRootPart"), char:WaitForChild("Humanoid")
local W = Rules.WALTZ
local ID = "petal_waltz"
local V3 = Vector3.new
local UP, FLAT = V3(0, 1, 0), V3(1, 0, 1)
local COOLDOWN = W.cooldown
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("petal_waltz")):Connect(Up.live(myself, "petal_waltz", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed, thrown = -COOLDOWN, 0
local flying, win = false, nil -- win = { model or pos, till }
local waiting, tooFar, refund = 0, 0, 0
local aim -- while the key is held: { folder, line, shadow }
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do if id == ID then return KEYS[slot] end end
end

------------------------------------------------------------ aiming
local function target() -- where the rose goes: the point, the way over the ground, and whether it is an enemy
	local at, kind, body = mouse.aim(char)
	local from = root.Position + UP
	if kind == "body" and body:FindFirstChild("HumanoidRootPart") then at = body.HumanoidRootPart.Position end
	if kind == "ground" then at += UP * 1.2 end
	local d = at - from
	local dir = Rules.flat(d, Rules.flat(root.CFrame.LookVector))
	if math.abs(d.Y) > (d * FLAT).Magnitude * 0.75 then d = dir * (d * FLAT).Magnitude end
	if d.Magnitude < 6 then d = dir * 6 end
	local locked = kind == "body" and d.Magnitude <= W.range + W.radius
	return from + d.Unit * math.min(d.Magnitude, W.range), dir, locked
end
local function clone() -- the shadow clone throws one too
	local f = workspace:FindFirstChild("ShadowClones")
	local m = f and f:FindFirstChild(lp.Name .. "_ShadowClone")
	return m and m:FindFirstChild("HumanoidRootPart")
end
local function cancel()
	if not aim then return end
	aim.line.kill()
	if aim.shadow then aim.shadow.kill() end
	aim.folder:Destroy()
	aim = nil
end
local function hold(key)
	cancel()
	local f = Instance.new("Folder")
	f.Name = "PetalWaltzAimPreview" -- CombatCoreClient looks for it: no basic hits while aiming
	f.Parent = workspace
	aim = { folder = f, line = Moves.newLine(), key = key }
end
local function release()
	local to, dir = target()
	cancel()
	if Moves.busy(char) then return end
	lastUsed, thrown, flying = tick(), tick(), true
	root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
	local from = root.Position + dir * 2.2 + UP
	PetalWaltz:FireServer("Throw", to, dir)
	Moves.throw(char, from, (to - from).Magnitude > 1 and (to - from).Unit or dir)
	if Moves.lunge(char, -dir, W.hopBack, W.hopTime) then -- only a push would be braked by the walking legs at once
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
		root.AssemblyLinearVelocity = -dir * W.hopBack + UP * W.hopUp
	end
	local mine = thrown
	task.delay(1.3, function() if thrown == mine then flying = false end end)
end

------------------------------------------------------------ the step
local function wider() -- the view opens for a moment
	local cam = workspace.CurrentCamera
	local base = cam.FieldOfView
	TweenService:Create(cam, TweenInfo.new(0.08), { FieldOfView = math.min(base + 9, 92) }):Play()
	task.delay(0.08, function() TweenService:Create(cam, TweenInfo.new(0.24), { FieldOfView = base }):Play() end)
end
local function turnView(dir) -- look at the back you are standing behind
	RunService:BindToRenderStep("RoseTurn", Enum.RenderPriority.Camera.Value - 1, function()
		RunService:UnbindFromRenderStep("RoseTurn")
		local cam = workspace.CurrentCamera
		if cam.CameraType ~= Enum.CameraType.Custom then return end
		local pitch = math.clamp(math.asin(cam.CFrame.LookVector.Y), -0.5, 0.2)
		local far = (cam.CFrame.Position - cam.Focus.Position).Magnitude
		cam.CFrame = CFrame.lookAt(root.Position + UP * 1.5, root.Position + UP * 1.5 + dir) * CFrame.Angles(pitch, 0, 0) * CFrame.new(0, 0, far)
	end)
end
local function where() -- where the mark or the blossom is now
	local r = win.model and (win.model:FindFirstChild("HumanoidRootPart") or win.model.PrimaryPart)
	if r then win.pos = r.Position end
	return win.pos
end
UIS.InputBegan:Connect(function(input, processed)
	if processed or UIS:GetFocusedTextBox() then return end
	if input.UserInputType == Enum.UserInputType.MouseButton2 then return cancel() end
	if input.KeyCode ~= myKey() or hum.Health <= 0 then return end
	local now = tick()
	if win and now < win.till then
		if now < thrown + W.arm or now < waiting then return end
		if (where() - root.Position).Magnitude > W.far then tooFar = now + 0.65 return end
		waiting = now + 0.35
		PetalWaltz:FireServer("Blink")
	elseif not flying and not aim and now - lastUsed >= COOLDOWN and not Moves.busy(char) then
		hold(input.KeyCode)
	end
end)
UIS.InputEnded:Connect(function(input) if aim and input.KeyCode == aim.key then release() end end)
UIS.WindowFocusReleased:Connect(cancel)
hum.Died:Connect(function() cancel() win, flying = nil, false end)
script.Destroying:Connect(cancel)

PetalWaltz.OnClientEvent:Connect(function(what, a, b)
	local now = tick()
	if what == "Marked" then
		flying, win = false, { model = a, pos = root.Position, till = now + b }
	elseif what == "Blossom" then
		flying, win = false, { pos = a, till = now + b }
	elseif what == "Blinked" then
		local behind = win and win.model
		win, waiting = nil, 0
		root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		root.CFrame = a
		if behind then turnView(Rules.flat(a.LookVector)) end
		wider()
		lastUsed = now - (COOLDOWN - b)
	elseif what == "Refund" then
		lastUsed, refund = now - (COOLDOWN - a), now + 1.2
	elseif what == "Expired" then
		win, flying, waiting = nil, false, 0
		lastUsed = now - (COOLDOWN - a)
	end
end)

RunService.RenderStepped:Connect(function()
	local now = tick()
	if aim then
		local to, _, locked = target()
		local from = root.Position + UP * (mouse.firstPerson() and -0.4 or 1)
		aim.line.draw(from, to, locked)
		local c = clone()
		if c then
			aim.shadow = aim.shadow or Moves.newLine()
			local d = to - c.Position - UP
			aim.shadow.draw(c.Position + UP, c.Position + UP + d.Unit * math.min(d.Magnitude, W.range), locked, true)
		elseif aim.shadow then
			aim.shadow.kill()
			aim.shadow = nil
		end
	end
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	local show
	if win and now < win.till then
		local far = now < tooFar or (where() - root.Position).Magnitude > W.far
		show = { lastUsed = now, cd = 0, stackText = far and "TOO FAR" or string.format("STEP %.1f", win.till - now) }
	elseif flying then
		show = { lastUsed = now, cd = 0, stackText = "..." }
	else
		show = { lastUsed = lastUsed, cd = COOLDOWN, stackText = now < refund and "-3.5s" or nil }
	end
	_G.AbilityCooldowns[ID] = show
end)
