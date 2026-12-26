-- RoseFXClient: draws what the server announces about the rose's abilities, for everybody nearby (RoseMoves).
-- (Your own cuts, stabs and throws start at once in ThornSlashClient, RoseThornClient and PetalWaltzClient.)
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Moves = require(RS:WaitForChild("RoseMoves"))
local HANDLE = {
	slash = Moves.slash, struck = Moves.struck, -- Thorn Slash
	stab = Moves.stab, stabbed = Moves.stabbed, -- Rose Thorn
	throw = Moves.throw, land = Moves.land, mark = Moves.mark, unmark = Moves.unmark, blossom = Moves.blossom, wilt = Moves.wilt, -- Crimson Waltz
	step = Moves.step, storm = Moves.storm, petals = Moves.petals, petalsOff = Moves.petalsOff, bloom = Moves.bloom,
}
RS:WaitForChild("Abilities"):WaitForChild("RoseFX").OnClientEvent:Connect(function(kind, ...)
	if HANDLE[kind] then HANDLE[kind](...) end
end)
local function watch(player)
	local function on(char) char:GetAttributeChangedSignal("RoseVeil"):Connect(function() Moves.veil(char) end) end
	player.CharacterAdded:Connect(on)
	if player.Character then on(player.Character) end
end
Players.PlayerAdded:Connect(watch)
for _, p in ipairs(Players:GetPlayers()) do watch(p) end
-- load the models now, or a petal would be missing for a moment the first time
local early = {}
for _, m in ipairs(RS:WaitForChild("AbilityAssets"):GetChildren()) do if m.Name:sub(1, 2) == "ro" then early[#early + 1] = m end end
game:GetService("ContentProvider"):PreloadAsync(early)
