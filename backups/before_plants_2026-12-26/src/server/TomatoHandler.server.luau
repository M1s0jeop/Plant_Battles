-- TomatoHandler: lob a tomato in a slow arc to the point you aim at. A direct hit hurts, slows for a moment and covers the victim's screen in tomato.
-- Only the rules are here (numbers in TomatoRules); every screen draws it (TomatoMoves, through TomatoFX).
-- The hero and the shadow clone throw the same tomato (_G.TomatoAPI, used by PomegranateCloneMimic).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Rules = require(RS:WaitForChild("TomatoRules"))
local Combat = require(script.Parent:WaitForChild("TomatoCombat"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Abilities = RS:WaitForChild("Abilities")
local TomatoThrow, TomatoSplat = Abilities:WaitForChild("TomatoThrow"), Abilities:WaitForChild("TomatoSplat")
local THROW = Rules.THROW
local lastUsed = setmetatable({}, { __mode = "k" })

local function throw(owner, body, root, target, ignore, shadow)
	local from = root.Position + root.CFrame.LookVector * 1.5 + Vector3.new(0, 2, 0)
	local d = target - from
	-- a flight time from the distance, then the speed that lands exactly on the point
	local t = math.clamp(d.Magnitude / THROW.speed, 0.45, 2.2)
	local v = d / t + Vector3.new(0, THROW.gravity * t / 2, 0)
	local id = Combat.id()
	Combat.tell("throw", body, id, from, v, shadow)
	Combat.fly(owner, from, v, THROW, ignore, 1, function(pos, normal, e)
		Combat.tell("splat", id, pos, normal, e and e.model, shadow)
		if e and Combat.hurt(e, owner, THROW.damage * Up.dmg(owner, "tomato")) then
			Combat.slow(e.hum, THROW.slow, THROW.slowTime * Up.sp(owner, "tomato"))
			local victim = Players:GetPlayerFromCharacter(e.model)
			if victim then TomatoSplat:FireClient(victim) end
		end
	end)
end
_G.TomatoAPI = _G.TomatoAPI or {}
_G.TomatoAPI.throw = throw

TomatoThrow.OnServerEvent:Connect(function(player, target)
	local now = os.clock()
	if now - (lastUsed[player] or -99) < THROW.cooldown * Up.cd(player, "tomato") - 0.1 or not Combat.vector(target) then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or (target - root.Position).Magnitude > Rules.RANGE + 50 then return end
	lastUsed[player] = now
	throw(player, char, root, target, { char }, false)
end)
print("TomatoHandler loaded!")
