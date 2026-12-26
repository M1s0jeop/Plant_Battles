-- BoomerangHandler: a banana boomerang. Hold to charge -> flies farther, but a farther throw takes longer to come back.
-- It PIERCES enemies (damaging each), and BOUNCES back early if it hits terrain/walls. Returns to the caster's hand.
-- The only cooldown is waiting for it to return (one out at a time per player).
-- Here are only the rules. The flight itself is calculated by BananaPath, the same here and on every screen (BananaMoves draws it).

local RS = game:GetService("ReplicatedStorage")
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Path = require(RS:WaitForChild("BananaPath"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))

local Abilities = RS:WaitForChild("Abilities")
local BoomerangThrow = Abilities:WaitForChild("BoomerangThrow")
local BoomerangReturn = Abilities:WaitForChild("BoomerangReturn")
local BananaFX = Abilities:WaitForChild("BananaFX")

-- Config
local DAMAGE = 18            -- per enemy hit
local HIT_COOLDOWN = 0.4     -- same enemy can't be re-hit faster than this (per pass)
local HIT_REACH = 4.5

local active = {} -- [player] = true while a boomerang is out
local lastId = 0

local function nearest(a, b, p) -- distance from p to the way flown this frame
	local d = b - a
	local k = d.Magnitude > 0.01 and math.clamp((p - a):Dot(d) / d:Dot(d), 0, 1) or 0
	return (a + d * k - p).Magnitude
end

-- o = { char, root, dir, range, skip, owner = who is not hit, shadow, damage, reach, done }; the shadow clone throws with it too (_G.BananaAPI)
local function throw(o)
	lastId += 1
	local char, root, dir = o.char, o.root, o.dir
	local from = Path.hand(root)
	local dist, wall = Path.reach(from, dir, o.range, o.skip)
	BananaFX:FireAllClients("rang", lastId, char, from, dir, dist, wall, o.shadow)

	local turn, outTime = from + dir * dist, Path.outTime(dist, wall)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local t, pos, homeDist, side = 0, from, nil, nil
	local fast = o.shadow and 1 or 1 / Up.cd(char, "banana_boomerang") -- as in BananaMoves.rang
	local damage = (o.damage or DAMAGE) * Up.dmg(o.owner or char, "banana_boomerang")
	local spent = false -- a kiwi stopped it on the way back: it hurts nobody any more
	local hitTimes = {} -- [humanoid] = last hit (re-damage on the return pass)
	local conn
	local function finish()
		conn:Disconnect()
		if o.done then o.done() end
	end
	conn = RunService.Heartbeat:Connect(function(dt)
		if not char.Parent or not root.Parent or (hum and hum.Health <= 0) then finish() return end
		t += dt * fast
		local new, f
		if t < outTime then
			new = from + dir * Path.out(t, dist, wall)
		else
			local hand = Path.hand(root)
			if not homeDist then
				homeDist = math.max((hand - turn).Magnitude, 6)
				side = dir:Cross(Vector3.yAxis)
				side = side.Magnitude > 0.05 and side.Unit or Vector3.xAxis
			end
			f = Path.home(t - outTime, homeDist)
			new = Path.back(turn, hand, side, f, homeDist)
		end
		if not spent and KiwiGuard.block(pos, new, 1, o.owner or char) then
			if t < outTime then turn, outTime = new, t else spent = true end -- on the way out it bounces off and comes straight home
			BananaFX:FireAllClients("clank", char, new, spent)
		end
		-- PIERCE: damage every enemy in contact, no stopping
		for _, e in ipairs(spent and {} or CombatTargets.getAll(o.owner or char)) do
			local size = e.model:GetAttribute("IsBoss") and 3 or 0 -- a boss is much wider than its root
			if nearest(pos, new, e.root.Position) <= (o.reach or HIT_REACH) + size then
				local last = hitTimes[e.hum]
				if not last or os.clock() - last > HIT_COOLDOWN then
					hitTimes[e.hum] = os.clock()
					e.hum:TakeDamage(damage)
					BananaFX:FireAllClients("cut", e.model, new, homeDist and -dir or dir, char, o.shadow)
				end
			end
		end
		pos = new
		if f and f >= 1 then finish() end -- caught!
	end)
end

BoomerangThrow.OnServerEvent:Connect(function(caster, dir, chargeFrac)
	if active[caster] then return end -- one out at a time = the "cooldown"
	if typeof(dir) ~= "Vector3" or dir ~= dir then return end
	chargeFrac = math.clamp(tonumber(chargeFrac) or 0, 0, 1)
	local char = caster.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then BoomerangReturn:FireClient(caster) return end

	active[caster] = true
	if dir.Magnitude < 0.01 then dir = root.CFrame.LookVector end
	throw({ char = char, root = root, dir = dir.Unit, range = Path.range(chargeFrac) * Up.sp(caster, "banana_boomerang"), skip = { char }, done = function()
		active[caster] = nil
		if caster.Parent then BoomerangReturn:FireClient(caster) end
	end })
end)

Players.PlayerRemoving:Connect(function(p) active[p] = nil end)
_G.BananaAPI = _G.BananaAPI or {}
_G.BananaAPI.rang = throw

print("BoomerangHandler loaded!")
