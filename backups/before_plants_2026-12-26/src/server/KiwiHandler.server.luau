-- KiwiHandler (Kiwi Disengage): everybody around you is pushed away. Simple as it always was.
-- Your kiwi ball is shot off like a cannonball (KiwiTossHandler). The screens draw it (KiwiMoves) from the KiwiFX messages.
local RS = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Rules = require(RS:WaitForChild("KiwiRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Abilities = RS:WaitForChild("Abilities")
local KiwiDisengage, KiwiFX = Abilities:WaitForChild("KiwiDisengage"), Abilities:WaitForChild("KiwiFX")

local lastUsed = {}
local function push(body, root, char, player, shadow) -- body: who bursts the kiwi (the hero or the shadow clone)
	local pushed = {}
	for _, e in ipairs(CombatTargets.getAll(char)) do
		local d = e.root.Position - root.Position
		if d.Magnitude <= Rules.PUSH_RADIUS * Up.sp(player, "kiwi_disengage") and e.model ~= body then
			local dir = d * Vector3.new(1, 0, 1)
			dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, -1)
			if e.model.Name == "KiwiBall" then
				if _G.KiwiBallAPI then _G.KiwiBallAPI.cannon(e.model, player, dir) end
			else
				local bv = Instance.new("BodyVelocity")
				bv.Velocity = (dir + Vector3.new(0, 0.4, 0)).Unit * Rules.PUSH_FORCE * Up.dmg(player, "kiwi_disengage")
				bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				bv.Parent = e.root
				Debris:AddItem(bv, 0.25)
				pushed[#pushed + 1] = e.model
			end
		end
	end
	KiwiFX:FireAllClients("push", body, pushed, shadow)
end

KiwiDisengage.OnServerEvent:Connect(function(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end
	local now = os.clock()
	if lastUsed[player] and now - lastUsed[player] < Rules.PUSH_COOLDOWN * Up.cd(player, "kiwi_disengage") - 0.3 then return end
	lastUsed[player] = now
	push(char, root, char, player)
end)
game:GetService("Players").PlayerRemoving:Connect(function(p) lastUsed[p] = nil end)

_G.KiwiAPI = _G.KiwiAPI or {}
_G.KiwiAPI.push = push -- the pomegranate's shadow clone does it as well (PomegranateCloneMimic)
print("KiwiHandler loaded!")
