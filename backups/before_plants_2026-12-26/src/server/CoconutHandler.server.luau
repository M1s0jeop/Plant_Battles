-- CoconutHandler: Coconut Slam smashes a coconut into two gloves. While they last, every basic hit (M1) throws the enemy into the air.
-- The throwing itself happens in CombatCoreHandler, which looks at the CoconutFists attribute set here. CocoMoves draws it.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local CoconutSlam = RS.Abilities:WaitForChild("CoconutSlam")
local CoconutFX = RS.Abilities:WaitForChild("CoconutFX")

-- Config (CoconutClient has the same numbers)
local BUFF_TIME = 5
local CAST_TIME = 0.36 -- until the gloves are on; does not eat into the 5 seconds
local COOLDOWN = 10

local lastUsed = setmetatable({}, { __mode = "k" }) -- [character] = when: a new life starts fresh

CoconutSlam.OnServerEvent:Connect(function(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or not char:FindFirstChild("HumanoidRootPart") then return end
	local now = os.clock()
	if lastUsed[char] and now - lastUsed[char] < COOLDOWN * Up.cd(player, "coconut_slam") - 0.3 then return end -- a little slack for the connection
	lastUsed[char] = now
	local long = BUFF_TIME * Up.sp(player, "coconut_slam")
	char:SetAttribute("CoconutFists", workspace:GetServerTimeNow() + CAST_TIME + long)
	for _, other in ipairs(Players:GetPlayers()) do -- your own is already on your screen
		if other ~= player then CoconutFX:FireClient(other, "cast", char, long) end
	end
end)
print("CoconutHandler loaded!")
