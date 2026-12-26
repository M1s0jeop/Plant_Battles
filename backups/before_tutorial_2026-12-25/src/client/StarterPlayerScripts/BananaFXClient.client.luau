-- BananaFXClient: draws what the server announces about the banana's abilities, for everybody nearby (BananaMoves).
-- (Your own throws and rides start at once in BoomerangClient, BananaClient and PeelTrapClient.)
local RS = game:GetService("ReplicatedStorage")
local Moves = require(RS:WaitForChild("BananaMoves"))
local Abilities = RS:WaitForChild("Abilities")

local HANDLE = {
	rang = Moves.rang, cut = Moves.cut, clank = Moves.clank, -- the Bananarang
	ride = Moves.ride, ram = Moves.ram, kick = Moves.kick, burst = Moves.burst, fall = Moves.fall, -- Banana Surf
	peel = Moves.peel, land = Moves.land, wilt = Moves.wilt, -- the Peel Trap
}
Abilities:WaitForChild("BananaFX").OnClientEvent:Connect(function(kind, ...)
	if HANDLE[kind] then HANDLE[kind](...) end
end)
Abilities:WaitForChild("PeelSlip").OnClientEvent:Connect(Moves.slip)
