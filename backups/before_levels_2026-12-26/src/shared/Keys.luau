-- Keys: one door for everything you can press. Real keys and the buttons on a phone (TouchClient) come out of the same two events,
-- so an ability does not have to know what it was pressed with. It also says where you aim: with the mouse, or on a phone at the
-- enemy it picks for you, or at the spot your finger pulls to.
-- Use it instead of UserInputService: Keys.InputBegan, Keys.InputEnded, Keys:IsKeyDown(), Keys.ray(), Keys.flat().
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Targets = require(RS:WaitForChild("CombatTargets"))
local lp = Players.LocalPlayer
local V3 = Vector3.new
local UP, FLAT = V3(0, 1, 0), V3(1, 0, 1)

local K = {}
------------------------------------------------------------ pressing
-- The events belong to the caller: what a script connects ends with that script
local began, ended, changed = Instance.new("BindableEvent"), Instance.new("BindableEvent"), Instance.new("BindableEvent")
K.InputBegan, K.InputEnded, K.WindowFocusReleased, K.JumpRequest = began.Event, ended.Event, UIS.WindowFocusReleased, UIS.JumpRequest
K.Changed = changed.Event -- phone or not, or the size of the screen
UIS.InputBegan:Connect(function(input, processed) began:Fire(input, processed) end)
UIS.InputEnded:Connect(function(input, processed) ended:Fire(input, processed) end)
local down = {}
local function info(k)
	if k.EnumType == Enum.UserInputType then return { UserInputType = k, KeyCode = Enum.KeyCode.Unknown } end
	return { UserInputType = Enum.UserInputType.Keyboard, KeyCode = k }
end
function K.press(k)
	if down[k] then return end
	down[k] = true
	began:Fire(info(k), false)
end
function K.release(k)
	if not down[k] then return end
	down[k] = nil
	ended:Fire(info(k), false)
end
function K.releaseAll() for k in pairs(table.clone(down)) do K.release(k) end end
function K:IsKeyDown(k) return down[k] == true or UIS:IsKeyDown(k) end
function K:GetFocusedTextBox() return UIS:GetFocusedTextBox() end

------------------------------------------------------------ phone or not
function K.touch() return UIS.PreferredInput == Enum.PreferredInput.Touch end
function K.screen() -- how much bigger than on a small phone things may be, and the size of the screen
	local v = workspace.CurrentCamera.ViewportSize
	return math.clamp(math.min(v.Y / 381, v.X / 700), 0.8, 1.6), v.X, v.Y
end
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	if not K.touch() then K.releaseAll() end
	changed:Fire()
end)
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() changed:Fire() end)

------------------------------------------------------------ aiming
K.pull = nil -- while a finger pulls at an ability button: Vector2, right and up, at most 1 long
K.reach = 60 -- how far away the thing you do now can be
local function firstPerson(char)
	local head, cam = char:FindFirstChild("Head"), workspace.CurrentCamera
	if not head then return false end
	if (cam.CFrame.Position - head.Position).Magnitude < 1.5 then return true end
	return cam.CameraType == Enum.CameraType.Custom and (cam.CFrame.Position - cam.Focus.Position).Magnitude < 0.8 and (cam.CFrame.Position - head.Position).Magnitude < 7
end
local function ahead() -- where the camera looks, flat
	local d = workspace.CurrentCamera.CFrame.LookVector * FLAT
	return d.Magnitude > 0.01 and d.Unit or V3(0, 0, -1)
end
local list, listAt = {}, -1
local function enemies(char)
	if os.clock() - listAt > 0.08 then
		list, listAt = {}, os.clock()
		for _, e in ipairs(Targets.getAll(char)) do
			if e.model:GetAttribute("Owner") ~= lp.UserId and e.model.Name ~= "KiwiBall" then list[#list + 1] = e end
		end
	end
	return list
end
local last, lastAt -- whom it chose before: it does not jump back and forth between two
function K.enemy(char, reach) -- the one you most likely mean: near, and rather in front of the camera than behind it
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local look, best, least = ahead(), nil, nil
	for _, e in ipairs(enemies(char)) do
		if e.model.Parent and e.hum.Health > 0 then
			local d = e.root.Position - root.Position
			local far = (d * FLAT).Magnitude - math.min(e.root.Size.X, e.root.Size.Z) / 2
			if far <= reach and math.abs(d.Y) < 45 then
				local front = far > 1 and (d * FLAT).Unit:Dot(look) or 1
				local score = math.max(far, 1) * (1.5 - 0.5 * front)
				if e.model == last and os.clock() - lastAt < 1.5 then score *= 0.75 end
				if not least or score < least then best, least = e, score end
			end
		end
	end
	if best then last, lastAt = best.model, os.clock() end
	return best
end
local ray = RaycastParams.new()
ray.FilterType, ray.IgnoreWater = Enum.RaycastFilterType.Exclude, true
local function ground(char, p, y) -- the floor there, not a roof far above you
	local skip = { char }
	for _, e in ipairs(enemies(char)) do skip[#skip + 1] = e.model end
	for _ = 1, 6 do
		ray.FilterDescendantsInstances = skip
		local r = workspace:Raycast(V3(p.X, y + 16, p.Z), V3(0, -70, 0), ray)
		if not r then break end
		if r.Instance.CanCollide or r.Instance.Name == "Sea" then return r.Position end
		skip[#skip + 1] = r.Instance
	end
	return V3(p.X, y - 3, p.Z)
end
function K.point(char) -- on a phone: the point you mean, and the enemy that stands there
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local pull = K.pull
	if pull and pull.Magnitude > 0.2 then
		local f = ahead()
		local d = V3(-f.Z, 0, f.X) * pull.X + f * pull.Y
		local p = root.Position + d * K.reach
		local best, least
		for _, e in ipairs(enemies(char)) do -- a finger is not exact: it holds on to whoever is close
			if e.model.Parent then
				local off = ((e.root.Position - p) * FLAT).Magnitude - math.min(e.root.Size.X, e.root.Size.Z) / 2
				if off < 6 and math.abs(e.root.Position.Y - root.Position.Y) < 45 and (not least or off < least) then best, least = e, off end
			end
		end
		if best then return best.root.Position, best.model end
		return ground(char, p, root.Position.Y)
	end
	if firstPerson(char) then return end
	local e = K.enemy(char, K.reach)
	if e then return e.root.Position, e.model end
	return ground(char, root.Position + ahead() * math.min(28, K.reach), root.Position.Y)
end
function K.ray(char, centre) -- the line you point along: from the camera through the mouse. centre: through the middle of the screen, like a crosshair
	local cam = workspace.CurrentCamera
	local at = cam.ViewportSize / 2
	if char and K.touch() then
		if not lp:GetAttribute("Scoped") then
			local pull, p = K.pull, nil
			if centre and not (pull and pull.Magnitude > 0.2) then -- only somebody who is close to the crosshair already
				local e = K.enemy(char, K.reach)
				local to = e and (e.root.Position - cam.CFrame.Position)
				if to and to.Unit:Dot(cam.CFrame.LookVector) > 0.955 then p = e.root.Position end
			else p = K.point(char) end
			if p then -- it begins shortly before that point: a tree between the camera and it does not matter
				local to = p - cam.CFrame.Position
				return p - to.Unit * math.min(to.Magnitude, 12), to.Unit
			end
		end
	elseif not centre and UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter and UIS.MouseEnabled and UIS:GetLastInputType() ~= Enum.UserInputType.Gamepad1 and not (char and firstPerson(char)) then
		at = UIS:GetMouseLocation()
	end
	local r = cam:ViewportPointToRay(at.X, at.Y)
	return r.Origin, r.Direction
end
function K.flat(char, reach) -- on a phone: the direction to strike in, or nil: then do what you do with a mouse
	if not K.touch() then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or firstPerson(char) and not K.pull then return end
	local d
	if K.pull and K.pull.Magnitude > 0.2 then d = K.point(char) - root.Position
	else
		local e = K.enemy(char, reach)
		if e then d = e.root.Position - root.Position
		else
			local hum = char:FindFirstChildOfClass("Humanoid")
			d = hum and hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection or root.CFrame.LookVector
		end
	end
	d *= FLAT
	return d.Magnitude > 0.05 and d.Unit or nil
end
return K
