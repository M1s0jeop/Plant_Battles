-- PerfClient: watches how smoothly the game runs. If it stutters for some seconds, the effects get lighter (Perf), and lighter once more if that
-- was not enough. If it runs well for a while they come back, but only once: no going back and forth.
-- SETTINGS > Light Effects keeps them light all the time.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Perf = require(RS:WaitForChild("Perf"))
local UI = require(RS:WaitForChild("PlantUIKit"))
local lp = Players.LocalPlayer

local WINDOW = 2 -- seconds for one look
local slow, awful, fine = 42, 25, 55 -- frames per second
local auto, bad, good, wait = 1, 0, 0, 6 -- wait: looks to skip, the first seconds are always rough
local tried, before = {}, nil -- tried[level]: it came back to this one and it was too much

local shadows = Lighting.GlobalShadows
local function lights() -- light rays and glow cost a slow graphics chip a lot, shadows even more
	for _, name in ipairs({ "FantasySunRays", "FantasyBloom" }) do
		local e = Lighting:FindFirstChild(name)
		if e and Perf.level > 1 and e.Enabled then e.Enabled = false e:SetAttribute("PerfOff", true)
		elseif e and Perf.level == 1 and e:GetAttribute("PerfOff") then e.Enabled = true e:SetAttribute("PerfOff", nil) end
	end
	Lighting.GlobalShadows = shadows and Perf.level < 3
end
local function apply()
	Perf.set(math.max(auto, UI.getSettings().lightEffects and 2 or 1))
	lp:SetAttribute("EffectLevel", Perf.level)
	lights()
end
UI.onSettingsChanged(apply)
apply()

local function look(fps)
	if wait > 0 then wait -= 1 before = before or fps return end
	if before and auto > 1 and fps < 31.5 and fps > 28.5 and before < 31.5 and before > 28.5 then -- exactly 30 before and after: the device does not want more (saving battery). Then nothing is gained by it
		slow, fine, auto, before, bad = awful, 28, 1, nil, 0
		apply()
		return
	end
	before = nil
	bad = fps < awful and bad + 1.5 or fps < slow and bad + 1 or math.max(0, bad - 1)
	good = fps >= fine and good + 1 or 0
	if bad >= 3 and auto < 3 then
		if good == 0 and tried[auto] == false then tried[auto] = true end
		auto += 1
		bad, good, wait, before = 0, 0, 2, fps
		apply()
	elseif good >= 25 and auto > 1 and not tried[auto - 1] then
		auto -= 1
		tried[auto] = false -- one more chance
		good, wait = 0, 2
		apply()
	end
end
local n, t, away = 0, 0, false
UIS.WindowFocusReleased:Connect(function() away = true end)
UIS.WindowFocused:Connect(function() away = false n, t = 0, 0 end)
RunService.RenderStepped:Connect(function(dt)
	if away or dt > 0.5 or lp:GetAttribute("InScene") then return end -- loading, or the player is somewhere else
	n += 1
	t += dt
	if t >= WINDOW then
		look(n / t)
		n, t = 0, 0
		if Perf.level > 1 then lights() end
	end
end)
