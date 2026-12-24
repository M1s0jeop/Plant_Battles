-- CocoClient: draws what the server announces about Coconut Slam: other players' casts, every enemy that is thrown up, and the shadow clone.
-- (Your own cast is drawn at once by CoconutClient, the punches by CombatCoreClient.)
local RS = game:GetService("ReplicatedStorage")
local Coco = require(RS:WaitForChild("CocoMoves"))

RS:WaitForChild("Abilities"):WaitForChild("CoconutFX").OnClientEvent:Connect(function(kind, char, a, b, shadow)
	if kind == "hits" then Coco.hits(char, a, b, shadow)
	elseif not char then return -- too far away to be loaded
	elseif kind == "cast" then Coco.cast(char, { secs = a })
	elseif kind == "clone" then Coco.clone(char) end
end)
