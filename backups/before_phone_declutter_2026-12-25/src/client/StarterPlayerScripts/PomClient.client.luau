-- PomClient: draws what the server announces about the pomegranate's abilities, for everybody nearby (PomMoves).
-- (Your own throwing poses start at once in PomegranateClient, PomegranateCloneClient and RubyRipClient.)
local RS = game:GetService("ReplicatedStorage")
local Moves = require(RS:WaitForChild("PomMoves"))

local HANDLE = {
	throw = Moves.fly, split = Moves.split, pop = Moves.pop, -- the grenade
	shadow = Moves.shadow, swap = Moves.swap, -- Pomegranate Shadow
	volley = Moves.volley, plant = Moves.plant, anchor = Moves.anchor, recall = Moves.recall, wither = Moves.wither, lost = Moves.lost, -- Ruby Rip
	hit = Moves.ripHit, prison = Moves.prison, rush = Moves.rush,
}
RS:WaitForChild("Abilities"):WaitForChild("PomFX").OnClientEvent:Connect(function(kind, ...)
	if HANDLE[kind] then HANDLE[kind](...) end
end)
