-- CocoClient: draws what the server announces about the coconut palm: Coconut Slam (casts, enemies thrown up, the shadow clone), Coconut Shield and Coconut Cannon.
-- (Your own cast, shield and cannon are drawn at once by the key scripts, the punches by CombatCoreClient.)
local RS = game:GetService("ReplicatedStorage")
local Coco = require(RS:WaitForChild("CocoMoves"))
local Cannon = require(RS:WaitForChild("CocoCannon"))

RS:WaitForChild("Abilities"):WaitForChild("CoconutFX").OnClientEvent:Connect(function(kind, char, a, b, shadow, ...)
	if kind == "hits" then Coco.hits(char, a, b, shadow)
	elseif kind == "shell" then Cannon.shell(char, a, b, shadow, ...)
	elseif kind == "shellGone" then Cannon.shellGone(char, a)
	elseif kind == "blast" then Cannon.blast(char, a, b, shadow)
	elseif not char then return -- too far away to be loaded
	elseif kind == "cast" then Coco.cast(char, { secs = a })
	elseif kind == "clone" then Coco.clone(char)
	elseif kind == "shield" then Cannon.shield(char, a)
	elseif kind == "shieldHit" then Cannon.shieldEnd(char, true)
	elseif kind == "shieldOver" then Cannon.shieldEnd(char, false)
	elseif kind == "cannon" then Cannon.cannon(char, a)
	elseif kind == "launch" then Cannon.launch(char, a, b, shadow, ...) end
end)
