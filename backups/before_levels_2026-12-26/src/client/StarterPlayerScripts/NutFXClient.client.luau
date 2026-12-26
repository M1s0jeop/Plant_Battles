-- NutFXClient: draws what the server announces about the walnut's abilities, for everybody nearby (NutMoves).
-- (Your own wall, helmet, bracing and charge start at once in WalnutClient, WalnutHelmetClient and WalnutRamClient.)
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Moves = require(RS:WaitForChild("NutMoves"))
local Abilities = RS:WaitForChild("Abilities")
local HANDLE = {
	raise = Moves.raise, crumble = Moves.crumble, -- Walnut Wall
	giant = Moves.giant, small = Moves.small, clang = Moves.clang, ping = Moves.ping, -- Walnut Helmet
	brace = Moves.brace, unbrace = Moves.unbrace, parried = Moves.parried, rush = Moves.rush, slam = Moves.slam, smash = Moves.smash, regrow = Moves.regrow, -- Shellbreaker
	roll = Moves.roll, rebound = Moves.rebound, crack = Moves.crack, bowling = Moves.bowling, struck = Moves.struck, stun = Moves.stun, slide = Moves.slide,
}
Abilities:WaitForChild("NutFX").OnClientEvent:Connect(function(kind, ...)
	if HANDLE[kind] then HANDLE[kind](...) end
end)
CollectionService:GetInstanceAddedSignal("WalnutNut"):Connect(Moves.nut)
for _, m in ipairs(CollectionService:GetTagged("WalnutNut")) do task.spawn(Moves.nut, m) end
-- load the models now, or a cracked shell would be missing for a moment the first time
local early = {}
for _, m in ipairs(RS:WaitForChild("AbilityAssets"):GetChildren()) do if m.Name:sub(1, 2) == "nt" then early[#early + 1] = m end end
game:GetService("ContentProvider"):PreloadAsync(early)
