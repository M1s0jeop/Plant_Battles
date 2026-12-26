-- KiwiFXClient: draws what the server announces about the kiwi's abilities, for everybody nearby (KiwiMoves).
-- (Your own start at once with the key: KiwiClient, KiwiOrbitClient and KiwiTossClient.)
local RS = game:GetService("ReplicatedStorage")
local Moves = require(RS:WaitForChild("KiwiMoves"))

local BODY = { push = Moves.push, knock = Moves.knock } -- these need the body: somebody far away may not exist on this screen
local HANDLE = {
	orbit = Moves.orbit, unorbit = Moves.unorbit, pop = Moves.pop, chip = Moves.chip, -- Kiwi Orbit
	toss = Moves.toss, swell = Moves.swell, hit = Moves.hit, roll = Moves.roll, bonk = Moves.bonk, burst = Moves.burst, limp = Moves.limp, gone = Moves.gone, -- the Kiwi Ball
}
RS:WaitForChild("Abilities"):WaitForChild("KiwiFX").OnClientEvent:Connect(function(kind, who, ...)
	if BODY[kind] then
		if who then BODY[kind](who, ...) end
	elseif HANDLE[kind] then
		HANDLE[kind](who, ...)
	end
end)
