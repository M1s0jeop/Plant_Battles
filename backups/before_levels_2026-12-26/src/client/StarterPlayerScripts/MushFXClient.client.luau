-- MushFXClient: draws what the server announces about the mushroom's abilities, for everybody nearby (MushMoves).
-- (Your own stomp, slash, sign and throw start at once in MushroomClient, SporeGuillotineClient and PuffMineClient.)
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Moves = require(RS:WaitForChild("MushMoves"))
local Abilities = RS:WaitForChild("Abilities")

local HANDLE = {
	cloud = Moves.cloud, cloudEnd = Moves.cloudEnd, veil = Moves.veil, cough = Moves.cough, -- Mushroom Cloud
	slash = function(char, ...) if char then Moves.slash(char, ...) end end, sprout = Moves.sprout, ripen = Moves.ripen, wilt = Moves.wilt, chop = Moves.chop, cut = Moves.cut, -- Spore Guillotine
	sow = function(char, ...) if char then Moves.sow(char, ...) end end, boom = Moves.boom, mist = Moves.mist, marked = Moves.marked, -- Puff Mine
}
Abilities:WaitForChild("MushFX").OnClientEvent:Connect(function(kind, ...)
	if HANDLE[kind] then HANDLE[kind](...) end
end)
Abilities:WaitForChild("PuffMineDistort").OnClientEvent:Connect(Moves.dizzy) -- you have breathed it in yourself
CollectionService:GetInstanceAddedSignal("PuffMine"):Connect(Moves.mine)
for _, m in ipairs(CollectionService:GetTagged("PuffMine")) do task.spawn(Moves.mine, m) end
