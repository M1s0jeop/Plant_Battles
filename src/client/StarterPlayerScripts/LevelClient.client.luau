-- LevelClient: shows that you have reached a new level (a few words, a golden ring around you), and how many upgrade points are waiting (the number on the SKILLS button).
-- QuestService counts, the numbers are in Upgrades, the points are spent in the skills menu and in the weapon hall (UpgradeRows).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UI = require(RS:WaitForChild("PlantUIKit"))
local FX = require(RS:WaitForChild("BossFX"))
local Drawer = require(RS:WaitForChild("Drawer"))
local P = UI.Palette
local GOLD = Color3.fromRGB(255, 206, 70)
local player = Players.LocalPlayer
local LevelUp = RS:WaitForChild("QuestRemotes"):WaitForChild("LevelUp")

local win = Instance.new("Sound")
win.SoundId, win.Volume, win.PlaybackSpeed, win.Parent = "rbxassetid://9113520310", 0.6, 0.9, script
local function say(words, color, seconds) if _G.Say then _G.Say(words, color, seconds) end end

local function show()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	SoundService:PlayLocalSound(win)
	if not root then return end
	for i = 0, 1 do
		local ring = FX.disc("ring", CFrame.new(root.Position - Vector3.new(0, 2.6, 0)), 3, GOLD, { glow = 2.4, fade = 1 })
		task.delay(i * 0.16, function()
			FX.run(0.7, function(k)
				ring.part.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.6, 0))
				ring.set(3 + (17 - i * 5) * FX.out(k), 0.15 + 0.85 * k ^ 1.5)
			end, ring.kill)
		end)
	end
	FX.burst(root.Position - Vector3.new(0, 2, 0), 16, { tex = "glow", color = GOLD, size = { { 0, 0.5 }, { 1, 0 } }, life = { 0.6, 1.1 }, speed = { 5, 12 }, accel = Vector3.new(0, 9, 0), drag = 2, glow = 2.6 })
end
LevelUp.OnClientEvent:Connect(function(level, r)
	local gives = r.slot and "NEW ABILITY SLOT" or "+" .. r.points .. (r.points == 1 and " POINT" or " POINTS")
	say("LEVEL " .. level .. "!  " .. gives, P.GoldFace, 3)
	if r.pack or r.egg then say("+1 " .. string.upper(r.egg and r.egg .. " EGG" or r.pack .. " PACK"), P.EmeraldFace, 2.2) end
	show()
end)

------------------------------------------------------------ the number on the SKILLS button
local hud = player:WaitForChild("PlayerGui"):WaitForChild("NatureHUD")
local button
repeat button = hud:FindFirstChild("InvBtn", true) if not button then task.wait(0.2) end until button
local badge, words
local function make()
	badge, words = Instance.new("Frame"), Instance.new("TextLabel")
	badge.Name, badge.AnchorPoint, badge.Position, badge.BackgroundColor3, badge.BorderSizePixel, badge.ZIndex = "Points", Vector2.new(0.5, 0.5), UDim2.new(1, -4, 0, 5), P.EmeraldFace, 0, 20
	UI.addCorner(badge, 12)
	UI.addStroke(badge, 2.4, P.Ink)
	words.Size, words.BackgroundTransparency, words.Font, words.TextSize, words.TextColor3, words.ZIndex, words.Parent = UDim2.fromScale(1, 1), 1, UI.FontDisplay, 15, P.White, 21, badge
	UI.addTextStroke(words, 1.6, P.Ink)
	badge.Parent = button
end
local function count()
	if not badge or badge.Parent ~= button then make() end
	local n = player:GetAttribute("UpPoints") or 0
	badge.Visible, words.Text = n > 0, tostring(n)
	badge.Size = UDim2.fromOffset(#words.Text * 8 + 16, 24)
	Drawer.mark("Left", "points", n > 0 and 1 or 0)
end
player:GetAttributeChangedSignal("UpPoints"):Connect(count)
button.ChildRemoved:Connect(function(c) if c == badge then task.defer(count) end end) -- HUDClient dresses the button up and clears it first
count()

task.delay(14, function() -- once, for whoever comes back with points
	local n = player:GetAttribute("UpPoints") or 0
	if n > 0 and not _G.MenuOpen and not player:GetAttribute("DevMode") then say(n .. (n == 1 and " POINT" or " POINTS") .. " TO SPEND IN SKILLS", P.EmeraldFace, 3) end
end)
