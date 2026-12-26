-- WalnutRamClient: Shellbreaker. Hold the key to brace behind the shield (the ground shows the way, and what will break lights up), let go to
-- charge, steer with the camera, press again to stop with a slam. Right mouse button while bracing: never mind.
local Players = game:GetService("Players")
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Rules = require(RS:WaitForChild("NutRules"))
local Moves = require(RS:WaitForChild("NutMoves"))
local WalnutRam = RS:WaitForChild("Abilities"):WaitForChild("WalnutRam")
local RAM, BOWL = Rules.RAM, Rules.BOWL
local V3, UP, FLAT = Vector3.new, Vector3.new(0, 1, 0), Vector3.new(1, 0, 1)

local me, char = Players.LocalPlayer, script.Parent
local root, hum = char:WaitForChild("HumanoidRootPart"), char:WaitForChild("Humanoid")
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do if id == "walnut_ram" then return KEYS[slot] end end
end
local COOLDOWN = RAM.cooldown
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("walnut_ram")):Connect(Up.live(myself, "walnut_ram", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed = -COOLDOWN
local held, since = nil, 0 -- the key that is down
local rush -- { dir, speed, till, mover, broken, from }
local ghosts = {} -- [part] = when: things that are about to break do not stop you
local tag, tagTill = nil, 0
local fov

local function giant() return char:GetAttribute("WalnutHelmetActive") == true end
local function stopped() return char:GetAttribute("VineRooted") or char:GetAttribute("RubyRooted") or char:GetAttribute("WalnutStunned") or char:GetAttribute("CombatStunned") or char:GetAttribute("CannonForm") or char:GetAttribute("FlytrapForm") or char:GetAttribute("SunForm") end
local function aim()
	local there = UIS.flat(char, 60) -- on a phone: where your finger pulls to, or the next enemy
	if there then return there end
	local d = workspace.CurrentCamera.CFrame.LookVector * FLAT
	return d.Magnitude > 0.01 and d.Unit or (root.CFrame.LookVector * FLAT).Unit
end
local function feet() return root.Position - UP * (hum.HipHeight + root.Size.Y / 2) end

------------------------------------------------------------ the way on the ground
local view
local function endView()
	if view then view.folder:Destroy() view = nil end
end
local function strip(name, color, clear)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = name, true, false, false, false, false
	p.Material, p.Color, p.Transparency, p.Size = Enum.Material.Neon, color, clear, V3(0.1, 0.1, 0.1)
	p.Parent = view.folder
	return p
end
local function startView()
	endView()
	view = { folder = Instance.new("Folder"), arrows = {}, nuts = {}, marks = {} }
	view.folder.Name = "WalnutRamAimPreview"
	view.folder.Parent = workspace
	for i = 1, 5 do view.arrows[i] = { strip("Arrow", Color3.fromRGB(255, 206, 110), 0.25), strip("Arrow", Color3.fromRGB(255, 206, 110), 0.25) } end
	view.left, view.right = strip("Edge", Color3.fromRGB(236, 168, 84), 0.35), strip("Edge", Color3.fromRGB(236, 168, 84), 0.35)
	for i = 1, 4 do view.nuts[i] = strip("Nut", Color3.fromRGB(255, 226, 130), 1) end
	for i = 1, 8 do
		local h = Instance.new("Highlight")
		h.FillColor, h.OutlineColor, h.FillTransparency, h.OutlineTransparency, h.DepthMode, h.Enabled = Color3.fromRGB(255, 150, 60), Color3.fromRGB(255, 236, 170), 0.62, 0, Enum.HighlightDepthMode.Occluded, false
		h.Parent = view.folder
		view.marks[i] = h
	end
end
local function drawView()
	local big = giant()
	local w = big and 1.35 or 1
	local dir, k = aim(), Rules.charge(os.clock() - since, big)
	local side = V3(-dir.Z, 0, dir.X)
	local from, dist = feet() + UP * 0.25, Rules.mix(RAM.dist, k) * Up.sp(myself, "walnut_ram")
	root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
	local mid = from + dir * dist / 2
	for s, p in pairs({ [-1] = view.left, [1] = view.right }) do
		p.Size = V3(0.22, 0.08, dist)
		p.CFrame = CFrame.lookAt(mid + side * s * 2.6 * w, mid + side * s * 2.6 * w + dir)
	end
	for i, a in ipairs(view.arrows) do -- arrows that run ahead
		local u = ((i - 1) / 5 + os.clock() * (0.5 + k)) % 1
		local at = from + dir * (2.5 + u * (dist - 2.5))
		for j, p in ipairs(a) do
			local s = j == 1 and 1 or -1
			p.Size = V3(0.34 * w, 0.08, 2.1 * w)
			p.CFrame = CFrame.lookAt(at, at + dir) * CFrame.Angles(0, s * math.rad(48), 0) * CFrame.new(0, 0, 1 * w)
			p.Transparency = 0.15 + 0.7 * math.abs(u * 2 - 1) ^ 3
			p.Color = Color3.fromRGB(255, 206, 110):Lerp(Color3.fromRGB(255, 110, 50), k)
		end
	end
	-- your own wall: where the nuts will go
	local wall, nuts, near = workspace:FindFirstChild("WalnutWall_" .. me.Name), {}, false
	for _, m in ipairs(wall and wall:GetChildren() or {}) do
		local p, h = m.PrimaryPart, m:FindFirstChildOfClass("Humanoid")
		if p and h and h.Health > 0 then
			nuts[#nuts + 1] = p.Position
			local along = math.clamp((p.Position - root.Position):Dot(dir), 0, dist)
			if (p.Position - root.Position - dir * along).Magnitude <= RAM.wallNear then near = true end
		end
	end
	table.sort(nuts, function(a, b) return a:Dot(side) > b:Dot(side) end)
	for i, p in ipairs(view.nuts) do
		local at = near and nuts[i]
		p.Transparency = at and 0.3 or 1
		if at then
			local d = CFrame.Angles(0, math.rad(BOWL.fan[i]), 0) * dir
			at = V3(at.X, from.Y, at.Z)
			p.Size, p.CFrame = V3(0.4, 0.08, BOWL.range), CFrame.lookAt(at + d * BOWL.range / 2, at + d * BOWL.range)
		end
	end
	-- what will break on the way
	if os.clock() > (view.look or 0) then
		view.look = os.clock() + 0.08
		local found = Rules.ahead(feet(), dir, dist + 3, 4.6 * w, 5 * w)
		for i, h in ipairs(view.marks) do h.Adornee, h.Enabled = found[i], found[i] ~= nil end
	end
end

------------------------------------------------------------ bracing, charging
local function cancel()
	if not held then return end
	held = nil
	endView()
	WalnutRam:FireServer("BraceCancel")
	Moves.unbrace(char)
end
local function release()
	if not held then return end
	if stopped() or hum.Health <= 0 then return cancel() end
	held = nil
	endView()
	local dir = aim()
	WalnutRam:FireServer("Rush", dir, Rules.charge(os.clock() - since, giant()))
	Moves.rush(char, dir, giant())
	local mine = os.clock()
	lastUsed = tick()
	task.delay(0.8, function() if not rush and tick() - lastUsed > 0.75 and os.clock() - mine < 1.2 and not held then Moves.unbrace(char) end end) -- the server has said no
end
local steady = 0 -- until then he keeps his feet
local FALLS = { Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll }
local function keepFeet(on) for _, s in ipairs(FALLS) do hum:SetStateEnabled(s, not on) end end
local function hardAhead(dir, reach, wide) -- how far it is to something that will not break
	local best
	for _, o in ipairs(Rules.PROBE) do
		for _ = 1, 6 do
			local hit = workspace:Raycast(feet() + UP * o[2] * wide + V3(-dir.Z, 0, dir.X) * o[1] * wide, dir * reach, rush.ray)
			if not hit then break end
			local m = hit.Instance:FindFirstAncestorOfClass("Model")
			if Rules.kind(hit.Instance) or ghosts[hit.Instance] then rush.ray:AddToFilter(hit.Instance)
			elseif m and m:FindFirstChildOfClass("Humanoid") and m.Name:sub(1, 6) ~= "Walnut" then rush.ray:AddToFilter(m)
			else
				if math.abs(hit.Normal.Y) < 0.65 and (o[1] == 0 or hit.Normal:Dot(dir) < -0.5) then best = math.min(best or hit.Distance, hit.Distance) end
				break
			end
		end
	end
	return best
end
local function endRush()
	if not rush then return end
	rush.mover:Destroy()
	rush = nil
	steady = os.clock() + 0.7
	root.AssemblyLinearVelocity = V3(0, math.min(0, root.AssemblyLinearVelocity.Y), 0)
	if fov then TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.25), { FieldOfView = fov }):Play() end
end
UIS.InputBegan:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.MouseButton2 and held then return cancel() end
	if processed or UIS:GetFocusedTextBox() or hum.Health <= 0 or not char.Parent or input.KeyCode == Enum.KeyCode.Unknown or input.KeyCode ~= myKey() then return end
	if rush then
		if os.clock() - rush.from > 0.15 then WalnutRam:FireServer("SlamCancel") end
		return
	end
	if held or tick() - lastUsed < COOLDOWN or stopped() then return end
	held, since = input.KeyCode, os.clock()
	startView()
	WalnutRam:FireServer("BraceStart")
	Moves.brace(char)
end)
UIS.InputEnded:Connect(function(input) if held and input.KeyCode == held then release() end end)
UIS.WindowFocusReleased:Connect(cancel)

WalnutRam.OnClientEvent:Connect(function(what, a, b, c)
	if what == "RushStart" then
		endRush()
		local mover = Instance.new("BodyVelocity")
		mover.Name, mover.MaxForce, mover.P, mover.Velocity, mover.Parent = "WalnutRamVelocity", V3(1e6, 0, 1e6), 15000, a * b, root
		local ray = RaycastParams.new()
		ray.FilterType, ray.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
		local own = { char, workspace:FindFirstChild("WalnutWall_" .. me.Name) }
		for _, f in ipairs(workspace:GetChildren()) do
			if f.Name == "CloneWalnutWall" and f:GetAttribute("Owner") == me.UserId then
				own[#own + 1] = f
				for _, p in ipairs(f:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false ghosts[p] = os.clock() end end
			end
		end
		ray.FilterDescendantsInstances = own
		rush = { dir = a, speed = b, till = os.clock() + c / b + 0.8, mover = mover, broken = 0, from = os.clock(), ray = ray }
		keepFeet(true)
		lastUsed = tick()
		local cam = workspace.CurrentCamera
		fov = fov or cam.FieldOfView
		TweenService:Create(cam, TweenInfo.new(0.12), { FieldOfView = math.min(fov + 11, 95) }):Play()
	elseif what == "More" and rush then -- something has given way: further and faster
		rush.broken, rush.speed, rush.till = a, b, os.clock() + math.max(0, c) / b + 0.8
	elseif what == "RushEnd" then
		endRush()
		if c and hum.Health > 0 then root.AssemblyLinearVelocity = c * 15 + UP * 16 end -- bounces off the rock
		lastUsed = tick() - (COOLDOWN - a)
		if b then tag, tagTill = "[" .. b .. "]", tick() + 1.6 end
	end
end)

RunService.RenderStepped:Connect(function(dt)
	if held then
		if stopped() or hum.Health <= 0 then cancel() else drawView() end
	elseif rush then
		if os.clock() > rush.till then endRush() else
			local want, most = aim(), math.rad(RAM.turn) * dt
			local off = math.atan2(rush.dir:Cross(want).Y, math.clamp(rush.dir:Dot(want), -1, 1))
			rush.dir = (CFrame.Angles(0, math.clamp(off, -most, most), 0) * rush.dir * FLAT).Unit
			root.CFrame = CFrame.lookAt(root.Position, root.Position + rush.dir)
			local w = giant() and 1.35 or 1
			local wall = hardAhead(rush.dir, 3.2 * w + rush.speed * math.max(dt, 1 / 60) * 3, w)
			local pace = wall and math.clamp((wall - 3.2 * w) / math.max(dt, 1 / 60) / 1.5, 0, rush.speed) or rush.speed -- stops at a wall instead of running up it
			rush.mover.Velocity = rush.dir * pace
			if wall then root.AssemblyLinearVelocity = V3(rush.dir.X * pace, math.min(root.AssemblyLinearVelocity.Y, 4), rush.dir.Z * pace) end
			for _, p in ipairs(Rules.ahead(feet(), rush.dir, 5 + rush.speed * 0.13, 5 * w, 5 * w)) do
				if p.CanCollide then
					p.CanCollide = false
					ghosts[p] = os.clock()
				end
			end
		end
	end
	if not rush and steady > 0 then
		local v = root.AssemblyLinearVelocity
		if os.clock() > steady then steady = 0 keepFeet(false)
		elseif (v * FLAT).Magnitude > 24 then root.AssemblyLinearVelocity = (v * FLAT).Unit * 24 + UP * math.min(v.Y, 20) end
		root.AssemblyAngularVelocity = Vector3.zero
	end
	for p, t in pairs(ghosts) do
		if os.clock() - t > 1.6 then
			ghosts[p] = nil
			if p.Parent and not p:GetAttribute("NutBroken") then p.CanCollide = true end
		end
	end
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	local show = { lastUsed = lastUsed, cd = COOLDOWN, stackText = tick() < tagTill and tag or nil }
	if held then show = { lastUsed = tick(), cd = 0, stackText = string.format(giant() and "[GIANT %d%%]" or "[CHARGE %d%%]", Rules.charge(os.clock() - since, giant()) * 100) }
	elseif rush then show = { lastUsed = tick(), cd = 0, stackText = rush.broken > 0 and "[x" .. rush.broken .. " SLAM!]" or "[SLAM!]" } end
	_G.AbilityCooldowns["walnut_ram"] = show
end)
hum.Died:Connect(function() held = nil endView() endRush() end)
char.AncestryChanged:Connect(function(_, parent) if not parent then endView() end end)
