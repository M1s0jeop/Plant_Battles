-- WalnutHandler: a wall of four walnuts in front of you. Two big ones on the sides (full cover), two small ones in the middle that you can shoot over.
-- Each nut is a small unit of its own with a Humanoid and a HumanoidRootPart, so every ability hurts it by itself.
-- Only the rules are here (numbers in NutRules). The body is invisible: every screen draws the nut on it (NutMoves finds it by its tag).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Rules = require(RS:WaitForChild("NutRules"))
local Abilities = RS:WaitForChild("Abilities")
local WalnutWall, NutFX = Abilities:WaitForChild("WalnutWall"), Abilities:WaitForChild("NutFX")
local WALL = Rules.WALL
local BODY = RS:WaitForChild("AbilityAssets"):WaitForChild("ntBody")
local lastUsed, walls = {}, {} -- [player]

local function bar(nut, hum)
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Size, gui.StudsOffsetWorldSpace, gui.MaxDistance = "NutHealth", UDim2.fromOffset(80, 14), Vector3.new(0, nut.Size.Y / 2 + 1.3, 0), 120
	local back, fill, line = Instance.new("Frame"), Instance.new("Frame"), Instance.new("UIStroke")
	back.Size, back.BackgroundColor3, back.BorderSizePixel = UDim2.new(1, -6, 1, -6), Color3.fromRGB(66, 42, 26), 0
	back.Position = UDim2.fromOffset(3, 3)
	line.Thickness, line.Color, line.Parent = 2.5, Color3.fromRGB(28, 22, 34), back
	Instance.new("UICorner", back).CornerRadius = UDim.new(0, 5)
	fill.Name, fill.Size, fill.BorderSizePixel, fill.BackgroundColor3, fill.Parent = "Fill", UDim2.fromScale(1, 1), 0, Color3.fromRGB(102, 224, 92), back
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 5)
	back.Parent = gui
	gui.Parent = nut
	hum.HealthChanged:Connect(function(h)
		local k = math.clamp(h / hum.MaxHealth, 0, 1)
		fill.Size = UDim2.fromScale(k, 1)
		fill.BackgroundColor3 = k > 0.5 and Color3.fromRGB(102, 224, 92) or k > 0.25 and Color3.fromRGB(255, 196, 60) or Color3.fromRGB(240, 82, 62)
	end)
end
local function makeNut(cf, size, name, order, shadow, health)
	local model = Instance.new("Model")
	model.Name = name
	local nut = BODY:Clone()
	nut.Name = "HumanoidRootPart" -- so that every ability finds it
	nut.Size, nut.CFrame, nut.Transparency = size, cf, 1
	nut.Anchored, nut.CanCollide, nut.CanQuery, nut.CanTouch, nut.CastShadow = true, true, true, true, false
	nut.Parent = model
	model.PrimaryPart = nut
	model:SetAttribute("NutSize", size)
	model:SetAttribute("Order", order)
	model:SetAttribute("NutShadow", shadow or nil)
	if not shadow then
		local hum = Instance.new("Humanoid")
		hum.MaxHealth, hum.Health = health, health
		hum.RequiresNeck, hum.BreakJointsOnDeath, hum.EvaluateStateMachine = false, false, false
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.Parent = model
		bar(nut, hum)
		hum.HealthChanged:Connect(function(h)
			if h > 0 or not model.Parent then return end
			NutFX:FireAllClients("crumble", nut.CFrame, size, "broken")
			model:Destroy()
		end)
	end
	CollectionService:AddTag(model, "WalnutNut")
	return model
end
local function crumble(folder, shadow)
	for _, m in ipairs(folder:GetChildren()) do
		if m.PrimaryPart then NutFX:FireAllClients("crumble", m.PrimaryPart.CFrame, m.PrimaryPart.Size, "old", shadow) end
	end
	folder:Destroy()
end
local ray = RaycastParams.new()
ray.FilterType, ray.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
local function place(char, root, name, shadow, health)
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
	local right = Vector3.new(-look.Z, 0, look.X)
	local folder = Instance.new("Folder")
	folder.Name = name
	local skip = { char, workspace:FindFirstChild("ShadowClones") }
	for _, p in ipairs(Players:GetPlayers()) do skip[#skip + 1] = p.Character end
	ray.FilterDescendantsInstances = skip
	for i, l in ipairs(Rules.LAYOUT) do
		local size = WALL[l[2]]
		local at = root.Position + look * WALL.ahead + right * l[1]
		local hit = workspace:Raycast(at + Vector3.new(0, 8, 0), Vector3.new(0, -60, 0), ray)
		at = Vector3.new(at.X, (hit and hit.Position.Y or at.Y - 3) + size.Y / 2 - 0.15, at.Z)
		makeNut(CFrame.lookAt(at, at - look), size, l[2] == "big" and "WalnutBig" or "WalnutSmall", i, shadow, health or WALL.health).Parent = folder
	end
	folder.Parent = workspace
	return folder
end

WalnutWall.OnServerEvent:Connect(function(player)
	local now = os.clock()
	if now - (lastUsed[player] or -99) < WALL.cooldown * Up.cd(player, "walnut_wall") - 0.1 then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end
	lastUsed[player] = now
	if walls[player] and walls[player].Parent then crumble(walls[player]) end -- a new wall replaces the old one
	NutFX:FireAllClients("raise", char)
	local folder = place(char, root, "WalnutWall_" .. player.Name, false, WALL.health * Up.dmg(player, "walnut_wall"))
	walls[player] = folder
	task.delay(WALL.life * Up.sp(player, "walnut_wall"), function()
		if folder.Parent then crumble(folder) end
		if walls[player] == folder then walls[player] = nil end
	end)
end)
_G.NutAPI = _G.NutAPI or {}
_G.NutAPI.shadowWall = function(st, owner) -- the pomegranate's shadow clone: only cover
	local folder = place(st.model, st.root, "CloneWalnutWall", true)
	folder:SetAttribute("Owner", owner and owner.UserId)
	task.delay(WALL.shadowLife, function() if folder.Parent then crumble(folder, true) end end)
end
Players.PlayerRemoving:Connect(function(player)
	if walls[player] then walls[player]:Destroy() end
	walls[player], lastUsed[player] = nil, nil
end)
print("WalnutHandler loaded!")
