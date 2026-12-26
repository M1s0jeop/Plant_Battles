-- TomatoFXClient: draws what the server announces about the tomato's abilities, for everybody nearby (TomatoMoves).
-- (Your own throw, bottle and bunch start at once in TomatoClient, KetchupClient and CherryBarrageClient.)
local RS = game:GetService("ReplicatedStorage")
local Moves = require(RS:WaitForChild("TomatoMoves"))
local Abilities = RS:WaitForChild("Abilities")

local HANDLE = {
	throw = Moves.fly, splat = Moves.splat, -- Tomato
	slick = Moves.slick, slip = Moves.slip, -- Ketchup Slick
	bunch = function(char, ...) if char then Moves.bunch(char, ...) end end, cherry = Moves.cherry, pop = Moves.pop, -- Cherry Tomato Barrage
}
Abilities:WaitForChild("TomatoFX").OnClientEvent:Connect(function(kind, ...)
	if HANDLE[kind] then HANDLE[kind](...) end
end)
Abilities:WaitForChild("TomatoSplat").OnClientEvent:Connect(Moves.blind) -- a direct hit on yourself
