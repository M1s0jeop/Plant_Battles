-- TrapClient: draws what the server announces about the Venus flytrap's abilities, for everybody nearby (TrapMoves).
-- (Your own start at once with the key: FlytrapClient and AcidPuddleClient.)
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Moves = require(RS:WaitForChild("TrapMoves"))

local HANDLE = {
	dig = Moves.dig, burst = Moves.burst, munch = Moves.munch, spit = Moves.spitOut, gulp = Moves.gulp, bite = Moves.bite, bit = Moves.bit, ["end"] = Moves.finish, -- the walking flytrap
	sow = Moves.sow, nip = Moves.nip, -- the sentries
	spew = Moves.spew, snap = Moves.snap, fizzle = Moves.fizzle, -- Digestive Dissolve
}
RS:WaitForChild("Abilities"):WaitForChild("TrapFX").OnClientEvent:Connect(function(kind, who, ...)
	if HANDLE[kind] and who then HANDLE[kind](who, ...) end -- somebody far away may not exist on this screen
end)

local function grown(model) task.spawn(Moves.sentry, model) end
CollectionService:GetInstanceAddedSignal("FlytrapSentry"):Connect(grown)
for _, m in ipairs(CollectionService:GetTagged("FlytrapSentry")) do grown(m) end
