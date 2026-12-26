-- SunflowerSpinHandler: Sunny Bloom. A ring of petals opens around you and goes round once. Everybody in reach is cut once; three of the petals
-- are special: each one that sweeps over an enemy cuts again, and gives you the damage it did as health. So stay close to them for the whole turn.
-- Where the petals are comes from SunRules (the same on every screen); SunMoves draws them.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Rules = require(RS:WaitForChild("SunRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Abilities = RS:WaitForChild("Abilities")
local SunFX = Abilities:WaitForChild("SunFX")

local FLAT, TAU = Vector3.new(1, 0, 1), 2 * math.pi
local BEFORE, AFTER = math.rad(22), math.rad(8) -- a petal is as wide as that
local lastUsed = {} -- [player] = os.clock()

local function dodges(model) return model:GetAttribute("CombatInvuln") or model:GetAttribute("CombatParryWindow") end
local function hurt(o, e, amount)
	e.model:SetAttribute("LastHitByUserId", o.owner.UserId)
	e.model:SetAttribute("LastHitAt", tick())
	local before = e.hum.Health
	e.hum:TakeDamage(amount)
	return before
end

-- o: owner (player), char (the owner's character), body (the character or its shadow clone), root, shadow
local function spin(o)
	local start = Rules.angleOf(o.root.CFrame.LookVector * FLAT)
	local cut, swept = {}, { {}, {}, {} }
	local power, heal = (o.shadow and 0.5 or 1) * Up.dmg(o.owner, "sunflower_orbs"), Up.sp(o.owner, "sunflower_orbs")
	SunFX:FireAllClients("spin", o.body, start, o.shadow)
	local born, was = os.clock(), 0
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - born
		local own = o.char:FindFirstChildOfClass("Humanoid")
		if t > Rules.SPIN_OPEN + Rules.SPIN_TIME + 0.05 or not o.body.Parent or not o.root.Parent or not own or own.Health <= 0 then
			conn:Disconnect()
			return
		end
		if t < Rules.SPIN_OPEN then return end
		local turn = Rules.spinTurn(t)
		local at = o.root.Position
		for _, e in ipairs(CombatTargets.getAll(o.char)) do
			local d = e.root.Position - at
			local size = e.root.Size
			local wide = math.clamp(math.max(size.X, size.Z) * 0.5, 0.8, 5)
			if e.model ~= o.body and (d * FLAT).Magnitude < Rules.SPIN_RADIUS + wide and math.abs(d.Y) < Rules.SPIN_HEIGHT + size.Y * 0.5 and e.model:GetAttribute("Owner") ~= o.owner.UserId and not dodges(e.model) then
				if not cut[e.model] then
					cut[e.model] = true
					hurt(o, e, Rules.SPIN_DAMAGE * power)
				end
				for i = 1, 3 do
					local pass = (Rules.petalAngle(start, i, 0) - Rules.angleOf(d)) % TAU -- how far the ring has turned when petal i is there
					local over = pass > was - BEFORE and pass < turn + AFTER or pass - TAU > was - BEFORE
					if over and not swept[i][e.model] and e.hum.Health > 0 then
						swept[i][e.model] = true
						local amount = Rules.PETAL_DAMAGE * power
						local before = hurt(o, e, amount)
						SunFX:FireAllClients("petal", o.body, e.model, i)
						task.delay(0.05, function() -- blocked hits are given back by then
							local got = math.clamp(before - math.max(0, e.hum.Health), 0, amount)
							if got < 0.5 or own.Health <= 0 or not own.Parent then return end
							own.Health = math.min(own.MaxHealth, own.Health + got * heal)
							SunFX:FireAllClients("sip", o.char, e.model, math.floor(got * heal + 0.5))
						end)
					end
				end
			end
		end
		was = turn
	end)
end
_G.SunAPI = _G.SunAPI or {}
_G.SunAPI.spin = spin -- for the pomegranate's shadow clone

Abilities:WaitForChild("SunflowerSpin").OnServerEvent:Connect(function(player)
	local char = player.Character
	local root, hum = char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or os.clock() - (lastUsed[player] or -99) < Rules.SPIN_COOLDOWN * Up.cd(player, "sunflower_orbs") - 0.15 then return end
	if char:GetAttribute("SunForm") == "tower" or char:GetAttribute("FlytrapForm") or root:FindFirstChild("SwallowWeld") then return end
	lastUsed[player] = os.clock()
	spin({ owner = player, char = char, body = char, root = root })
end)
Players.PlayerRemoving:Connect(function(player) lastUsed[player] = nil end)
