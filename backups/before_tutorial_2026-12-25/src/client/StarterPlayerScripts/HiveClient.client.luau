-- HiveClient: shows which honey hives are awake. Awake: glowing windows, bees and a ring. Pollen flies in while someone pours.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Bloom = require(RS:WaitForChild("Bloom"))
local state, assets = RS:WaitForChild("BloomState"), RS:WaitForChild("BasinAssets")
local map = workspace:WaitForChild("Map")
local folder = map:WaitForChild("Hives")
while not _G.BloomFX do task.wait() end
local FX = _G.BloomFX
local rgb, V3 = Color3.fromRGB, Vector3.new
local player = Players.LocalPlayer
local GOLD, GREEN, RED, DARK = rgb(255, 200, 70), rgb(110, 255, 130), rgb(255, 90, 80), rgb(96, 70, 48)

local hives = {}
local function show(h)
	local awake = state:GetAttribute("Hive" .. h.id) == true
	if awake == h.awake then return end
	h.awake = awake
	h.glow.Material = awake and Enum.Material.Neon or Enum.Material.SmoothPlastic
	TweenService:Create(h.glow, TweenInfo.new(0.8), { Color = awake and rgb(255, 186, 56) or DARK }):Play()
	h.light.Enabled = awake
	for _, p in ipairs(h.extra) do p.Transparency = awake and 0 or 1 end
	h.woke = os.clock()
	if awake then FX.puff(h.at + V3(0, 6, 0), GOLD, 12, 7, 1.2) end
end
for i in ipairs(Bloom.HIVES) do
	local m = folder:WaitForChild("Hive" .. i)
	local h = { id = i, at = m:GetAttribute("Center"), body = m:WaitForChild("Body"), glow = m:WaitForChild("Glow"), extra = {}, bees = {}, woke = 0 }
	h.rest, h.glowRest = h.body.CFrame, h.glow.CFrame
	h.ring = FX.ghost(assets.zoneRing:Clone())
	h.ring.Material, h.ring.Color = Enum.Material.Neon, GOLD
	h.ring.Size = assets.zoneRing.Size * V3(Bloom.HIVE_RADIUS / 10, 1, Bloom.HIVE_RADIUS / 10)
	h.ring.Transparency = 1
	h.ring.Parent = FX.folder
	h.extra[1] = h.ring
	for k = 1, 5 do
		local b = FX.ghost(assets.bee:Clone())
		b.Transparency = 1
		b.Parent = FX.folder
		h.bees[k], h.extra[k + 1] = b, b
	end
	h.light = Instance.new("PointLight")
	h.light.Color, h.light.Range, h.light.Brightness, h.light.Enabled = rgb(255, 190, 80), 20, 1.4, false
	h.light.Parent = h.glow
	hives[i] = h
	show(h)
	state:GetAttributeChangedSignal("Hive" .. i):Connect(function() show(h) end)
end

local nextDrop, nextLook, beat = 0, 0, 0
local fighters = {} -- who is pouring, looked up ten times a second
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	beat += 1
	if t > nextLook then
		nextLook = t + 0.1
		table.clear(fighters)
		for _, plr in ipairs(Players:GetPlayers()) do if plr:GetAttribute("Pour") then fighters[#fighters + 1] = { plr.Character, plr == player } end end
		for _, m in ipairs(workspace:GetChildren()) do if m:GetAttribute("RivalId") and m:GetAttribute("Pour") then fighters[#fighters + 1] = { m } end end
	end
	local drop = t > nextDrop
	if drop then nextDrop = t + 0.09 end
	for _, h in ipairs(hives) do
		local every = h.awake and FX.pace(h.at, 90, 200) or 0
		if every > 0 and (every == 1 or drop or (beat + h.id) % every == 0) then
			local busy, mine = 0, false
			for _, f in ipairs(fighters) do
				local root = f[1] and f[1]:FindFirstChild("HumanoidRootPart")
				if root and (root.Position - h.at).Magnitude < 16 then
					busy += 1
					mine = mine or f[2] == true
					if drop then
						local b = FX.ball(0.6, GOLD, root.Position + V3(math.random(-10, 10) / 10, 1, math.random(-10, 10) / 10), true)
						FX.tween(b, 0.35, { Position = h.at + V3(0, 4.2, 0), Size = V3(0.2, 0.2, 0.2) })
					end
				end
			end
			h.ring.Color = busy > 1 and RED or mine and GREEN or GOLD
			local floor = math.max(h.at.Y, (map:GetAttribute("WaterLevel") or 19.5) - 0.2) -- floats when the river rises
			h.ring.CFrame = CFrame.new(h.at.X, floor + 0.45 + math.sin(t * 2.4) * 0.08, h.at.Z) * CFrame.Angles(0, t * 0.3, 0)
			for k, b in ipairs(h.bees) do
				local a = t * (1.3 + k * 0.17) + k * 1.26
				local r = 4.6 + math.sin(t * 0.9 + k * 2) * 1.2
				local at = h.at + V3(math.cos(a) * r, 5.4 + math.sin(t * 2.2 + k * 1.7) * 1.7, math.sin(a) * r)
				b.CFrame = CFrame.lookAt(at, at + V3(-math.sin(a), 0, math.cos(a))) * CFrame.Angles(0, 0, math.sin(t * 40 + k) * 0.18)
			end
			local wob = math.max(0, 1 - (t - h.woke) * 1.4) * 0.12 + busy * 0.03
			local turn = CFrame.new(h.at) * CFrame.Angles(math.sin(t * 17) * wob, 0, math.cos(t * 14) * wob) * CFrame.new(-h.at)
			h.body.CFrame, h.glow.CFrame = turn * h.rest, turn * h.glowRest
		end
	end
end)
