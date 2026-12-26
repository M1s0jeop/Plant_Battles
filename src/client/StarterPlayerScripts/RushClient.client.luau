-- RushClient: what a mob rush (MobRush on the server) looks and sounds like around the fight. Before it starts the ground there shakes
-- and spits out dirt, so everybody nearby sees where the creatures are going to come from; afterwards it rains petals.
-- The creatures are drawn by CritterClient, the marker, the counter and the words are in BloomHUD.

local RS = game:GetService("ReplicatedStorage")
local Perf = require(RS:WaitForChild("Perf"))
local Heavy = require(RS:WaitForChild("BossFX"))
local conf = workspace:WaitForChild("Map"):WaitForChild("MobRush")
local Event = RS:WaitForChild("Abilities"):WaitForChild("BloomEvent")
while not _G.BloomFX do task.wait() end
local FX = _G.BloomFX
local V3, rgb = Vector3.new, Color3.fromRGB
local sin, cos, rand, pi = math.sin, math.cos, math.random, math.pi
local DIRT = rgb(150, 112, 78)

local function far(at) return (workspace.CurrentCamera.CFrame.Position - at).Magnitude end

local function soon()
	local beat = 0
	while conf:GetAttribute("State") == "Soon" do
		local at = conf:GetAttribute("At")
		local left = (conf:GetAttribute("Ends") or 0) - workspace:GetServerTimeNow()
		if far(at) < 170 then
			for _ = 1, Perf.n(left < 6 and 3 or 1) do -- something digs its way up
				local a, r = rand() * pi * 2, 5 + rand() * 17
				local p = at + V3(cos(a) * r, 0.3, sin(a) * r)
				for i = 1, Perf.n(4) do
					local b = FX.ball(0.9 + rand() * 0.8, i % 2 == 0 and DIRT or DIRT:Lerp(rgb(255, 255, 255), 0.25), p)
					FX.tween(b, 0.5, { Position = p + V3((rand() - 0.5) * 3, 2 + rand() * 3, (rand() - 0.5) * 3), Size = V3(0.15, 0.15, 0.15) })
				end
			end
			beat += 1
			if beat % 4 == 1 then -- like steps coming closer
				Heavy.sound("sub", at, left < 8 and 0.55 or 0.3, 0.9)
				Heavy.shake(left < 8 and 0.2 or 0.1, at)
				FX.ring(at + V3(0, 0.3, 0), 22, conf:GetAttribute("Color") or DIRT, 0.7, 0.75)
			end
		end
		task.wait(left < 6 and 0.18 or 0.3)
	end
end
conf:GetAttributeChangedSignal("State"):Connect(function() if conf:GetAttribute("State") == "Soon" then soon() end end)

Event.OnClientEvent:Connect(function(what, news, won, at)
	if what ~= "Rush" then return end
	if news == "wave" and typeof(at) == "Vector3" and far(at) < 190 then
		Heavy.sound("impact", at, 0.35, 0.75)
		Heavy.shake(0.25, at)
	elseif news == "over" and won == true and far(at) < 170 then
		for i = 1, Perf.n(34) do -- petals
			task.delay(rand() * 1.2, function()
				local a, r = rand() * pi * 2, rand() * 24
				local p = at + V3(cos(a) * r, 15 + rand() * 6, sin(a) * r)
				local c = i % 3 == 0 and rgb(255, 214, 90) or i % 3 == 1 and rgb(255, 150, 190) or conf:GetAttribute("Color") or rgb(150, 226, 104)
				local b = FX.ball(1.1, c, p)
				b.Shape, b.Size = Enum.PartType.Block, V3(1.3, 0.12, 0.8)
				b.CFrame = CFrame.new(p) * CFrame.Angles(rand() * 6, rand() * 6, 0)
				FX.tween(b, 2.4 + rand(), { CFrame = CFrame.new(p.X + sin(a) * 4, at.Y + 0.2, p.Z + cos(a) * 4) * CFrame.Angles(rand() * 9, rand() * 9, rand() * 9) }, Enum.EasingStyle.Sine)
			end)
		end
	end
end)
if conf:GetAttribute("State") == "Soon" then soon() end
