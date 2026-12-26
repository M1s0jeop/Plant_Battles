-- BloomService: the fighting loop.
-- Kills drop pollen. Carrying it makes you bloom: you slowly heal, but everybody can see how much you hold.
-- Die and all of it falls out for whoever gets there first. Pour it into an awake honey hive and it turns into gold, growth and a seed pack;
-- the more you bring in one go, the rarer the seed. A used hive falls asleep and another one wakes up somewhere else.
-- Every few minutes the Heartbloom opens on the middle island and pours out pollen for whoever holds it alone.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Bloom = require(RS:WaitForChild("Bloom"))
local Weapons = require(RS:WaitForChild("WeaponRules"))
local map = workspace:WaitForChild("Map")
local world = map:WaitForChild("WorldGeometry")

-- meshes the clients and the rivals need while playing
local assets = Instance.new("Folder")
assets.Name = "BasinAssets"
for _, n in ipairs({ "pollen", "zoneRing", "crownLeaves", "crownFlowers", "wings", "sproutHead", "sproutPetals", "sproutBody", "crystal", "mushStem", "mushCap", "mushSpots", "bee", "plum", "needle" }) do
	ServerStorage.BasinKit.Protos[n]:Clone().Parent = assets
end
assets.Parent = RS

local Remotes = RS:WaitForChild("Abilities")
local BloomEvent = Remotes:FindFirstChild("BloomEvent") or Instance.new("RemoteEvent")
BloomEvent.Name = "BloomEvent"
BloomEvent.Parent = Remotes

local state = Instance.new("Configuration") -- what everyone's screen needs to know
state.Name = "BloomState"
state:SetAttribute("Heart", "Closed")
state:SetAttribute("HeartNext", workspace:GetServerTimeNow() + 75)
state.Parent = RS

local orbFolder = Instance.new("Folder")
orbFolder.Name = "Pollen"
orbFolder.Parent = map

local rng = Random.new()
local orbs, bots = {}, {} -- bots: AI rival models, filled by RivalBots
local lastKill = {} -- killer .. victim -> time, so nobody can farm a friend

------------------------------------------------------------ fighters: players and AI rivals work the same way
local function rootOf(f)
	local char = f:IsA("Player") and f.Character or f
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = root and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then return root, hum end
end
local function fighters()
	local list = Players:GetPlayers()
	for b in pairs(bots) do list[#list + 1] = b end
	return list
end
local function nameOf(f) return f:IsA("Player") and f.DisplayName or f:GetAttribute("Title") end
local function idOf(f) return f:IsA("Player") and f.UserId or f:GetAttribute("RivalId") end
local function pollenOf(f) return f:GetAttribute("Pollen") or 0 end
local function setPollen(f, n)
	f:SetAttribute("Pollen", n)
	local ls = f:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild("Pollen")
	if v then v.Value = n end
end

------------------------------------------------------------ orbs on the ground
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { world }
local function ground(x, z, y)
	local hit = workspace:Raycast(Vector3.new(x, y, z), Vector3.new(0, -60, 0), groundParams)
	return hit and hit.Position.Y, hit
end
local function waterLevel() return map:GetAttribute("WaterLevel") or 19.5 end

local orbId = 0
local function dropOrb(from, at, amount, life, nectar) -- nectar: a drop of nectar instead of pollen, only for players
	orbId += 1
	local p = (nectar and RS.AbilityAssets.ccDrop or assets.pollen):Clone()
	p.Name = "Orb" .. orbId
	p.Size *= nectar and 2.3 or 1.25 + math.min(amount, 12) * 0.12
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Color = nectar and Color3.fromRGB(240, 104, 0) or amount >= 5 and Color3.fromRGB(255, 120, 170) or Color3.fromRGB(255, 196, 40)
	p.Material = Enum.Material.Neon
	p.CastShadow = false
	p:SetAttribute("From", from)
	p:SetAttribute("Amount", amount)
	p.CFrame = CFrame.new(at)
	p.Parent = orbFolder
	orbs[p] = { pos = at, amount = amount, born = os.clock(), dies = os.clock() + (life or 45), nectar = nectar }
	return p
end

-- burst `total` pollen out of a point
local function burst(from, total, spread, nectar)
	if total <= 0 then return end
	local each = nectar and 5 or total > 80 and 8 or total > 36 and 5 or total > 14 and 3 or total > 5 and 2 or 1
	local n = math.min(math.ceil(total / each), 24)
	each = total / n
	local left = total
	for i = 1, n do
		local amount = i == n and left or math.floor(each * i + 0.5) - math.floor(each * (i - 1) + 0.5)
		left -= amount
		local a = i * 2.4 + rng:NextNumber()
		local r = 2 + math.sqrt(i / n) * (spread or 9)
		local x, z = from.X + math.cos(a) * r, from.Z + math.sin(a) * r
		local y = ground(x, z, from.Y + 14) or from.Y - 3
		if y > from.Y + 6 then x, z, y = from.X, from.Z, from.Y - 3 end -- would land up on a cliff
		if amount > 0 then dropOrb(from, Vector3.new(x, math.max(y, waterLevel()) + 1.7, z), amount, nil, nectar) end
	end
end

local function give(f, n, why)
	if n <= 0 then return end
	local before = Bloom.stage(pollenOf(f))
	setPollen(f, pollenOf(f) + n)
	local after = Bloom.stage(pollenOf(f))
	if f:IsA("Player") then
		BloomEvent:FireClient(f, "Got", n, why, after > before and after or nil)
		if _G.TopAdd then _G.TopAdd(f, "pollen", n) end -- leaderboard
		if _G.QuestEvent then
			_G.QuestEvent(f, "pollen", n)
			_G.QuestEvent(f, "carry", pollenOf(f))
			if why == "Heart" then _G.QuestEvent(f, "heart", n) end
		end
	end
end

------------------------------------------------------------ deaths
-- Rivals sign their hits (RivalHitBy), mobs and lava mark theirs with NoCredit. Player abilities do not say who dealt a blow,
-- so any other hit counts for the closest player outside the gardens.
local lastHit = setmetatable({}, { __mode = "k" }) -- character -> { fighter, time }
local function watch(char, hum)
	local last = hum.Health
	hum.HealthChanged:Connect(function(h)
		if h < last - 0.5 then
			local now, by = os.clock(), nil
			if now - (char:GetAttribute("RivalHitAt") or -9) < 0.1 then
				for b in pairs(bots) do if b:GetAttribute("RivalId") == char:GetAttribute("RivalHitBy") then by = b end end
			elseif tick() - (char:GetAttribute("LastHitAt") or 0) < 0.35 then -- normal attacks do say who it was
				by = Players:GetPlayerByUserId(char:GetAttribute("LastHitByUserId") or 0)
			elseif now - (char:GetAttribute("NoCredit") or -9) >= 0.1 then
				local bestD = 120
				for _, plr in ipairs(Players:GetPlayers()) do
					local root = plr.Character ~= char and rootOf(plr)
					local d = root and not Bloom.inHome(root.Position) and (root.Position - hum.RootPart.Position).Magnitude
					if d and d < bestD then by, bestD = plr, d end
				end
			end
			if by then lastHit[char] = { by, now } end
		end
		last = h
	end)
end

local function died(victim, pos)
	local carried = pollenOf(victim)
	setPollen(victim, 0)
	if Bloom.inHome(pos) then return end
	local hit = lastHit[victim:IsA("Player") and victim.Character or victim]
	local killer = hit and os.clock() - hit[2] < 12 and hit[1].Parent and hit[1]
	burst(pos, carried, 8)
	if not killer then return end
	local key = idOf(killer) .. ">" .. idOf(victim)
	local fresh = os.clock() - (lastKill[key] or -999) > 60
	lastKill[key] = os.clock()
	local wanted = state:GetAttribute("BountyId") == idOf(victim)
	local base = (fresh and 10 or 2) + (wanted and 10 or 0)
	give(killer, base, wanted and "Bounty" or "Kill")
	if killer:IsA("Player") and _G.QuestEvent and (fresh or not victim:IsA("Player")) then -- the same friend only counts once a minute
		_G.QuestEvent(killer, "rival")
		if _G.TopAdd then _G.TopAdd(killer, "kills", 1) end
		if wanted then _G.QuestEvent(killer, "wanted") end
	end
	BloomEvent:FireAllClients("Kill", nameOf(killer), idOf(killer), nameOf(victim), idOf(victim), carried, wanted)
end

local function hookPlayer(plr)
	plr:SetAttribute("Pollen", 0)
	task.spawn(function()
		local ls = plr:WaitForChild("leaderstats", 20)
		if ls and not ls:FindFirstChild("Pollen") then
			local v = Instance.new("IntValue")
			v.Name = "Pollen"
			v.Parent = ls
		end
	end)
	local function onChar(char)
		local hum = char:WaitForChild("Humanoid", 10)
		if not hum then return end
		watch(char, hum)
		hum.Died:Once(function()
			local root = char:FindFirstChild("HumanoidRootPart")
			if root then died(plr, root.Position) else setPollen(plr, 0) end
		end)
	end
	if plr.Character then task.spawn(onChar, plr.Character) end
	plr.CharacterAdded:Connect(onChar)
end
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerAdded:Connect(hookPlayer)
Players.PlayerRemoving:Connect(function(plr) -- leaving in the middle of a fight does not save your pollen
	local root = rootOf(plr)
	if root and not Bloom.inHome(root.Position) then burst(root.Position, pollenOf(plr), 8) end
end)

------------------------------------------------------------ turning pollen into a seed pack
local function bank(plr, at)
	local n = pollenOf(plr)
	setPollen(plr, 0)
	local nectar = n * Bloom.NECTAR_PER_POLLEN
	local ls = plr:FindFirstChild("leaderstats")
	if ls and ls:FindFirstChild("Gold") then ls.Gold.Value += nectar end
	if _G.AddCombatGrowth then _G.AddCombatGrowth(plr, n * 2, false, true, 1) end
	local _, tier = Bloom.tier(n)
	local rarity
	if tier then
		local r = math.random()
		rarity = r < tier.odds.Legendary and "Legendary" or r < tier.odds.Legendary + tier.odds.Rare and "Rare" or "Common"
		_G.AddPack(plr, rarity, 1)
	end
	local egg = Weapons.fromHive(n) -- the bees have found one
	if egg and _G.AddEgg then _G.AddEgg(plr, egg, at) end
	BloomEvent:FireAllClients("Banked", plr.DisplayName, plr.UserId, n, nectar, rarity, at)
	if _G.QuestEvent then _G.QuestEvent(plr, "pour", 1, { pollen = n }) end
end

------------------------------------------------------------ honey hives
local hives = {}
for i in ipairs(Bloom.HIVES) do
	local m = map:WaitForChild("Hives"):WaitForChild("Hive" .. i)
	hives[i] = { id = i, pos = m:GetAttribute("Center"), door = m:GetAttribute("Door"), awake = false, since = 0 }
	state:SetAttribute("Hive" .. i, false)
end
local function setHive(h, awake)
	h.awake, h.since = awake, os.clock()
	state:SetAttribute("Hive" .. h.id, awake)
end
local function wakeAnother(after) -- a random one, but rather far away from the others
	local pool = {}
	for _, h in ipairs(hives) do
		if not h.awake and h ~= after then
			local near = 400
			for _, o in ipairs(hives) do if o.awake or o == after then near = math.min(near, (o.pos - h.pos).Magnitude) end end
			pool[#pool + 1] = { h, near + rng:NextNumber() * 60 }
		end
	end
	table.sort(pool, function(a, b) return a[2] > b[2] end)
	local h = pool[rng:NextInteger(1, math.min(3, #pool))][1]
	setHive(h, true)
	return h
end
local function moveHive(h)
	setHive(h, false)
	BloomEvent:FireAllClients("HiveMoved", h.id, wakeAnother(h).id)
end
for i = 1, Bloom.HIVES_AWAKE do wakeAnother().since -= i * 25 end

local pour = {} -- fighter -> { hive, seconds, health }
local function pouring(f)
	local root, hum = rootOf(f)
	if not root or pollenOf(f) < Bloom.POUR_MIN then return end
	for _, h in ipairs(hives) do
		local d = root.Position - h.pos
		if h.awake and d.X * d.X + d.Z * d.Z < Bloom.HIVE_RADIUS ^ 2 and math.abs(d.Y) < 9 then
			local p = pour[f]
			if not p or p.hive ~= h or hum.Health < p.hp - 0.5 then return { hive = h, t = 0, hp = hum.Health } end -- a hit starts it over
			p.t += 0.1
			p.hp = hum.Health
			return p
		end
	end
end
task.spawn(function()
	while true do
		task.wait(0.1)
		for f in pairs(pour) do if not f.Parent then pour[f] = nil end end
		for _, f in ipairs(fighters()) do
			local p = pouring(f)
			pour[f] = p
			local k = p and math.min(p.t / Bloom.POUR_TIME, 1) or nil
			if f:GetAttribute("Pour") ~= k then f:SetAttribute("Pour", k) end
			if k == 1 then
				pour[f] = nil
				f:SetAttribute("Pour", nil)
				if f:IsA("Player") then
					bank(f, p.hive.pos)
				else
					BloomEvent:FireAllClients("Banked", nameOf(f), idOf(f), pollenOf(f), 0, nil, p.hive.pos)
					setPollen(f, 0)
				end
				moveHive(p.hive)
			end
		end
		for _, h in ipairs(hives) do
			if h.awake and os.clock() - h.since > Bloom.HIVE_SHIFT then
				local wanted = false -- never move away from somebody who is nearly there
				for _, f in ipairs(fighters()) do
					local root = rootOf(f)
					if root and pollenOf(f) >= Bloom.POUR_MIN and (root.Position - h.pos).Magnitude < 70 then wanted = true end
				end
				if not wanted then moveHive(h) end
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.25)
		for _, plr in ipairs(Players:GetPlayers()) do
			local _, bed = nil, nil
			if _G.GetPlayerGarden then _, bed = _G.GetPlayerGarden(plr) end
			local at = bed and bed.Position
			if plr:GetAttribute("GardenPosition") ~= at then plr:SetAttribute("GardenPosition", at) end
		end
	end
end)

------------------------------------------------------------ picking up, healing, the most wanted
task.spawn(function()
	local t = 0
	while true do
		task.wait(0.1)
		t += 1
		local now, list = os.clock(), {}
		for _, f in ipairs(fighters()) do
			local root, hum = rootOf(f)
			if root then list[#list + 1] = { f = f, root = root, hum = hum } end
		end
		for p, o in pairs(orbs) do
			if now > o.dies then
				orbs[p] = nil
				p:Destroy()
			elseif now - o.born > 0.45 then
				for _, e in ipairs(list) do
					local d = e.root.Position - o.pos
					if d.X * d.X + d.Z * d.Z < 42 and math.abs(d.Y) < 9 and (not o.nectar or e.f:IsA("Player")) then
						orbs[p] = nil
						BloomEvent:FireAllClients("Pick", o.pos, e.root.Parent, o.amount, o.nectar)
						p:Destroy()
						if o.nectar then if _G.AddNectar then _G.AddNectar(e.f, o.amount, "drop", o.pos) end else give(e.f, o.amount) end
						break
					end
				end
			end
		end
		if t % 5 == 0 then
			local top, topN, cur, curN
			for _, e in ipairs(list) do
				local n = pollenOf(e.f)
				if n >= 25 and not Bloom.inHome(e.root.Position) then
					if not topN or n > topN then top, topN = e.f, n end
					if state:GetAttribute("BountyId") == idOf(e.f) then cur, curN = e.f, n end
				end
				local s = Bloom.stage(n)
				local char = e.root.Parent
				local hp = e.hum.Health
				if hp < (char:GetAttribute("BloomHP") or 0) - 0.5 then char:SetAttribute("BloomHurt", now) end
				if s > 0 and hp < e.hum.MaxHealth and now - (char:GetAttribute("BloomHurt") or 0) > 4 then
					e.hum.Health = math.min(e.hum.MaxHealth, hp + s * 0.75)
				end
				char:SetAttribute("BloomHP", e.hum.Health)
			end
			if cur and topN < curN + 10 then top, topN = cur, curN end -- so it does not flicker between two people
			local id = top and idOf(top)
			if state:GetAttribute("BountyId") ~= id then
				state:SetAttribute("BountyId", id)
				if top then BloomEvent:FireAllClients("Wanted", nameOf(top), id, topN) end
			end
		end
	end
end)

------------------------------------------------------------ a little loose pollen lying around
task.spawn(function()
	task.wait(4)
	while true do
		local loose = 0
		for _, o in pairs(orbs) do if o.loose then loose += 1 end end
		for _ = 1, math.min(3, 18 - loose) do
			local x, z = rng:NextNumber(-250, 250), rng:NextNumber(-250, 125)
			local y, hit = ground(x, z, 60)
			if y and hit.Instance.Parent.Name == "Ground" and y > 25 and y < 27.5 then
				local at = Vector3.new(x, y + 1.7, z)
				local p = dropOrb(at, at, 1, 180)
				orbs[p].loose = true
			end
		end
		task.wait(3)
	end
end)

------------------------------------------------------------ the Heartbloom
task.spawn(function()
	local H = Bloom.HEART
	local function phase(name, seconds)
		state:SetAttribute("HeartNext", workspace:GetServerTimeNow() + seconds)
		state:SetAttribute("Heart", name)
	end
	task.wait(75)
	local round = 0
	while true do
		phase("Opening", 15)
		BloomEvent:FireAllClients("HeartOpening")
		task.wait(15)
		phase("Open", 45)
		BloomEvent:FireAllClients("HeartOpen")
		for _ = 1, 45 do
			local inside = {}
			for _, f in ipairs(fighters()) do
				local root = rootOf(f)
				if root then
					local d = root.Position - H
					if d.X * d.X + d.Z * d.Z < Bloom.HEART_RADIUS ^ 2 and math.abs(d.Y) < 16 then inside[#inside + 1] = f end
				end
			end
			local holder = #inside == 1 and inside[1]
			state:SetAttribute("HeartHolder", holder and nameOf(holder) or nil)
			state:SetAttribute("HeartHolderId", holder and idOf(holder) or nil)
			state:SetAttribute("HeartContested", #inside > 1)
			if holder then give(holder, 1, "Heart") end
			task.wait(1)
		end
		state:SetAttribute("HeartHolder", nil)
		state:SetAttribute("HeartHolderId", nil)
		state:SetAttribute("HeartContested", false)
		phase("Closed", 135)
		burst(H + Vector3.new(0, 8, 0), 26, 26)
		BloomEvent:FireAllClients("HeartClosed")
		round += 1
		local sky = Weapons.World.sky
		if round % sky.rounds == 1 % sky.rounds then task.delay(sky.wait, function() if _G.SkyEgg then _G.SkyEgg() end end) end -- EggDrops
		task.wait(135)
	end
end)

_G.Bloom = { bots = bots, hives = hives, ground = ground, died = died, watch = watch, give = give, burst = burst, dropOrb = dropOrb, orbs = orbs, state = state, fighters = fighters, rootOf = rootOf, pollenOf = pollenOf, setPollen = setPollen, event = BloomEvent, waterLevel = waterLevel }
-- mobs and bosses
_G.DropNectar = function(pos, amount) burst(pos + Vector3.new(0, 2, 0), amount, 11, true) end
_G.DropPollen = function(pos, amount) burst(pos + Vector3.new(0, 2, 0), amount, amount > 20 and 14 or 5) end

print("BloomService loaded")
