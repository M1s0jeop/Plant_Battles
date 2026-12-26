-- RoseCombat: what the rose's three abilities share on the server: announcing what everybody has to see, the slash charges, and the veil that hides
-- you after a backstab. Used by ThornSlashHandler, RoseThornHandler and PetalWaltzHandler.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Rules = require(RS:WaitForChild("RoseRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Melon = require(script.Parent:WaitForChild("MelonCombat"))
local Abilities = RS:WaitForChild("Abilities")
local RoseFX = Abilities:WaitForChild("RoseFX")
local FLAT = Vector3.new(1, 0, 1)
local M = { hurt = Melon.hurt, busy = Melon.busy, targets = Melon.targets, vector = Melon.vector }

function M.tell(...) RoseFX:FireAllClients(...) end
function M.others(player, ...) -- the player has drawn it already
	for _, p in ipairs(Players:GetPlayers()) do if p ~= player then RoseFX:FireClient(p, ...) end end
end
function M.living(player)
	local char = player.Character
	local root, hum = char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then return char, root, hum end
	return nil
end
function M.round(player, char, pos, radius, high) -- everybody around a point
	local out = {}
	for _, e in ipairs(M.targets(player, char)) do
		local d = e.root.Position - pos
		if (d * FLAT).Magnitude <= radius and math.abs(d.Y) <= high then out[#out + 1] = e end
	end
	return out
end
function M.charge() end -- (player, count): ThornSlashHandler puts it in

------------------------------------------------------------ the veil: hardly to be seen, and quick. Whatever you do next ends it
local veils = {} -- [character]
function M.unveil(char)
	local W = veils[char]
	if not W then return end
	veils[char] = nil
	char:SetAttribute("RoseVeil", nil)
	local hum = W.hum
	local function back() if hum.Parent and hum.WalkSpeed == W.fast then hum.WalkSpeed = W.speed end end
	back()
	if hum.Parent and hum.WalkSpeed ~= W.speed then for _, t in ipairs({ 1.5, 4 }) do task.delay(t, back) end end -- somebody has changed it and might give the quick one back
end
function M.veil(char, hum)
	M.unveil(char)
	local T = Rules.THORN
	local long = T.veil * Up.sp(char, "rose_thorn")
	local W = { hum = hum, start = os.clock(), speed = hum.WalkSpeed }
	veils[char] = W
	char:SetAttribute("RoseVeil", workspace:GetServerTimeNow() + long) -- creatures and rivals lose you (BiomeMobs, RivalBots), screens fade you (RoseMoves)
	if W.speed > 0 then hum.WalkSpeed = W.speed * T.speed end
	W.fast = hum.WalkSpeed
	task.delay(long, function() if veils[char] == W then M.unveil(char) end end)
end
local function acted(player)
	local W = veils[player.Character]
	if W and os.clock() - W.start > 0.25 then M.unveil(player.Character) end
end
local QUIET = { SunflowerAim = true, CannonAim = true, WatermelonMachinegunAim = true, BoomerangReturn = true, CombatEvent = true }
local function listen(r)
	if not r:IsA("RemoteEvent") or QUIET[r.Name] or r.Name:sub(-2) == "FX" then return end
	r.OnServerEvent:Connect(function(player, action) if r.Name ~= "CombatAction" or action == "M1" then acted(player) end end)
end
for _, r in ipairs(Abilities:GetChildren()) do listen(r) end
Abilities.ChildAdded:Connect(listen)
return M
