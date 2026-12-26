-- SunClient: draws what the server announces about the sunflower's abilities, for everybody nearby (SunMoves).
-- (Your own start at once with the key: SunflowerClient, SunflowerSpinClient and SunflareClient.)
local RS = game:GetService("ReplicatedStorage")
local Moves = require(RS:WaitForChild("SunMoves"))
local Abilities = RS:WaitForChild("Abilities")
local SunflareSeen = Abilities:WaitForChild("SunflareSeen")

local HANDLE = {
	tower = Moves.tower, aim = Moves.aim, fall = Moves.fall, melt = Moves.melt, -- Sunflower Beam
	spin = Moves.spin, petal = Moves.petal, sip = Moves.sip, -- Sunny Bloom
	shine = Moves.shine, dim = Moves.dim, dazed = Moves.dazed, -- Sunflare Flash
}
Moves.onBlind = function(body) SunflareSeen:FireServer(body) end -- your own screen went white
Abilities:WaitForChild("SunFX").OnClientEvent:Connect(function(kind, who, ...)
	if HANDLE[kind] and who then HANDLE[kind](who, ...) end -- somebody far away may not exist on this screen
end)
