-- SpringOnionHandler: tells everybody else that somebody bounces. The jump itself is in SpringOnionClient, the look in OnionMoves.
local Players = game:GetService("Players")
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Abilities = game:GetService("ReplicatedStorage"):WaitForChild("Abilities")
local OnionFX = Abilities:WaitForChild("OnionFX")

local COOLDOWN = 8
local lastUsed = {}
Abilities:WaitForChild("SpringOnionBounce").OnServerEvent:Connect(function(player)
	local char = player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then return end
	local now = os.clock()
	if lastUsed[player] and now - lastUsed[player] < COOLDOWN * Up.cd(player, "spring_onion") - 0.5 then return end
	lastUsed[player] = now
	OnionFX:FireAllClients("bounce", char)
end)
Players.PlayerRemoving:Connect(function(player) lastUsed[player] = nil end)
