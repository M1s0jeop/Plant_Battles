-- CherryBarrageHandler: six small fast cherry tomatoes, one after the other. Little damage each, but every hit makes the victim stagger
-- (so the next ones and a heavy ability land), and they bite through the nuts of the Walnut Wall.
-- Only the rules are here (numbers in TomatoRules); every screen draws it (TomatoMoves, through TomatoFX).
local RS = game:GetService("ReplicatedStorage")
local Rules = require(RS:WaitForChild("TomatoRules"))
local Combat = require(script.Parent:WaitForChild("TomatoCombat"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local CherryBarrage = RS:WaitForChild("Abilities"):WaitForChild("CherryBarrage")
local CHERRY = Rules.CHERRY
local lastUsed = setmetatable({}, { __mode = "k" })

local function shoot(owner, body, root, target, i, ignore, shadow)
	local from = root.Position + root.CFrame.LookVector * 1.5 + Vector3.new(0, 1.5, 0)
	local d = target - from
	d = d.Magnitude > 0.5 and d.Unit or root.CFrame.LookVector
	local function off() return (math.random() - 0.5) * 2 * CHERRY.spread end
	local v = (CFrame.lookAt(Vector3.zero, d) * CFrame.Angles(off(), off(), 0)).LookVector * CHERRY.speed
	local id = Combat.id()
	Combat.tell("cherry", body, id, i, from, v, shadow)
	Combat.fly(owner, from, v, CHERRY, ignore, 0.34, function(pos, normal, e)
		local shield = e ~= nil and e.model.Name:find("Walnut") ~= nil
		Combat.tell("pop", id, pos, normal, e and e.model, shield, shadow)
		if e and Combat.hurt(e, owner, (shield and CHERRY.shred or CHERRY.damage) * Up.dmg(owner, "cherry_barrage")) and not shield and not shadow then Combat.slow(e.hum, CHERRY.slow, CHERRY.slowTime * Up.sp(owner, "cherry_barrage")) end
	end)
end
local function barrage(owner, body, root, target, ignore, shadow)
	Combat.tell("bunch", body, target, shadow)
	local hum = body:FindFirstChildOfClass("Humanoid")
	task.spawn(function()
		for i = 1, CHERRY.count do
			if not root.Parent or not body.Parent or (not shadow and hum and hum.Health <= 0) then return end
			shoot(owner, body, root, target, i, ignore, shadow)
			task.wait(CHERRY.gap)
		end
	end)
end
_G.TomatoAPI = _G.TomatoAPI or {}
_G.TomatoAPI.barrage = barrage

CherryBarrage.OnServerEvent:Connect(function(player, target)
	local now = os.clock()
	if now - (lastUsed[player] or -99) < CHERRY.cooldown * Up.cd(player, "cherry_barrage") - 0.1 or not Combat.vector(target) then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or (target - root.Position).Magnitude > Rules.RANGE + 50 then return end
	lastUsed[player] = now
	barrage(player, char, root, target, { char }, false)
end)
print("CherryBarrageHandler loaded!")
