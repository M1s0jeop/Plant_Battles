-- WaterHazard: the sea is too deep to wade. Anyone who sinks is washed back to the last mainland spot they stood on,
-- so Lost Island can only be reached by crossing over the water (Vine Grapple, Spring Onion, Banana Surf, Rolling Melon).

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local SEA_LEVEL = 8
local DEEP = 3.6 -- water deeper than this pulls you under
local ISLAND_X = 440 -- everything east of this is sea or island
local HOME = Vector3.new(0, 32, 160)

local WaterWash = RS:WaitForChild("Abilities"):FindFirstChild("WaterWash") or Instance.new("RemoteEvent")
WaterWash.Name = "WaterWash"
WaterWash.Parent = RS.Abilities

local map = workspace:WaitForChild("Map")
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace.Terrain, map:WaitForChild("WorldGeometry"), map:WaitForChild("Gardens") }

local lastDry = {}

local function splash(p)
	local at = Vector3.new(p.X, SEA_LEVEL + 0.2, p.Z)
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		local d = Instance.new("Part")
		d.Shape = Enum.PartType.Ball
		d.Size = Vector3.one * 1.8
		d.Color = i % 2 == 0 and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(120, 206, 246)
		d.Material = Enum.Material.SmoothPlastic
		d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
		d.Position = at
		d.Parent = workspace
		TweenService:Create(d, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = at + Vector3.new(math.cos(a) * 6, 4 + i % 3, math.sin(a) * 6), Size = Vector3.one * 0.3 }):Play()
		Debris:AddItem(d, 0.6)
	end
end

Players.PlayerRemoving:Connect(function(plr)
	lastDry[plr] = nil
end)

while true do
	task.wait(0.15)
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			local p = root.Position
			local hit = workspace:Raycast(p + Vector3.new(0, 2, 0), Vector3.new(0, -60, 0), params)
			local floor = hit and hit.Position.Y
			if floor and floor > SEA_LEVEL + 0.4 and p.Y - floor < 5 and p.X < ISLAND_X then
				lastDry[plr] = p + Vector3.new(0, 1.5, 0)
			elseif p.Y < -40 or (p.Y < SEA_LEVEL + 1.4 and (not floor or floor < SEA_LEVEL - DEEP)) then
				splash(p)
				local lost = _G.SinkCarriedSeed and _G.SinkCarriedSeed(plr) or false
				hum.Sit = false
				root.AssemblyLinearVelocity = Vector3.zero
				char:PivotTo(CFrame.new(lastDry[plr] or HOME) * root.CFrame.Rotation)
				WaterWash:FireClient(plr, lost)
			end
		end
	end
end
