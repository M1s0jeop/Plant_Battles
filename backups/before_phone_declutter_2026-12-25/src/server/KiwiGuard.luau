-- KiwiGuard: the kiwis that circle around somebody stop what is thrown at them. Every projectile in the game asks here on its way:
--   if KiwiGuard.block(from, to, size, who, weight) then (the projectile is gone) end
-- who threw it: a player, a body (hero, shadow clone, creature) or nil. Your own things fly past your own kiwis.
-- weight: 1 destroys a kiwi (if left out), the little ones of a volley do less, so it takes several of them.
-- KiwiOrbitHandler puts the kiwis in: orbit = { root, owner = player, phase, start, alive = { 1, 1, 1 } (what is left of each), pop = function(i, at), chip = the same }
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Rules = require(RS:WaitForChild("KiwiRules"))
local G = { orbits = {} }

local function personOf(who) -- the player behind it, if there is one
	if typeof(who) ~= "Instance" then return nil end
	if who:IsA("Player") then return who end
	return Players:GetPlayerFromCharacter(who) or Players:GetPlayerByUserId(who:GetAttribute("OwnerUserId") or who:GetAttribute("Owner") or 0)
end
local function friends(a, b) return a == b or (a and b and not a.Neutral and not b.Neutral and a.Team ~= nil and a.Team == b.Team) end
local function near(a, b, p) -- the closest point on the way from a to b
	local d = b - a
	local l = d:Dot(d)
	return l < 1e-6 and a or a + d * math.clamp((p - a):Dot(d) / l, 0, 1)
end
local function find(from, to, reach, person, skipOwn)
	if not next(G.orbits) then return nil end
	local now = workspace:GetServerTimeNow()
	for o in pairs(G.orbits) do
		if o.root.Parent and not (skipOwn and friends(o.owner, person)) and (near(from, to, o.root.Position) - o.root.Position).Magnitude < Rules.ORBIT_RADIUS + reach + 1 then
			for i in pairs(o.alive) do
				local k = Rules.orbitPoint(o.root.Position, i, o.phase, now - o.start)
				if (near(from, to, k) - k).Magnitude <= reach then return o, i, k end
			end
		end
	end
	return nil
end

function G.block(from, to, size, who, weight)
	local o, i, at = find(from, to, Rules.ORBIT_BLOCK + (size or 0), personOf(who), true)
	if not o then return false end
	o.alive[i] -= weight or 1
	if o.alive[i] < 0.05 then o.pop(i, near(from, to, at)) else o.chip(i, near(from, to, at)) end
	return true, at
end
function G.meets(pos, r) return find(pos, pos, Rules.ORBIT_SIZE / 2 + r, nil, false) end -- the big kiwi ball bumps into one: whose, which, where
return G
