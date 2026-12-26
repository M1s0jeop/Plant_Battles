-- MelonClient: draws what the server announces about the watermelon's abilities, for everybody nearby (MelonMoves).
-- (Your own slam, ride and gun start at once in WatermelonClient, RollingMelonClient and WatermelonMachinegunClient.)
local RS = game:GetService("ReplicatedStorage")
local Moves = require(RS:WaitForChild("MelonMoves"))

local HANDLE = {
	dive = Moves.dive, slam = Moves.slam, -- Watermelon Slam
	ride = Moves.ride, off = Moves.rideEnd, roll = Moves.roll, burst = Moves.burst, juicy = Moves.juicy, flat = Moves.flat, -- Melon Rodeo
	gun = Moves.gun, gunEnd = Moves.gunEnd, grow = Moves.grow, pop = Moves.pop, -- Watermelon Minigun
}
local WHERE = { roll = true, burst = true, pop = true, slam = true } -- these know the place even if the body is not loaded here
RS:WaitForChild("Abilities"):WaitForChild("MelonFX").OnClientEvent:Connect(function(kind, a, ...)
	if HANDLE[kind] and (a or WHERE[kind]) then
		if kind == "gun" then Moves.gun(a, (...)) else HANDLE[kind](a, ...) end
	end
end)
