-- WatermelonMachinegunHandler: Watermelon Minigun. Run and gun: every seed that hits stays stuck and a melon grows out of the enemy.
-- With enough seeds in it (MelonRules.SEEDS) it is ripe and bursts: it hurts everybody around and throws them up. Without new seeds it bursts early.
-- The kick of the gun, which lifts you in the air, happens on the player's own screen (WatermelonMachinegunClient).
-- The seeds here are only calculated; every screen draws its own (MelonMoves.gun).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("MelonRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local Combat = require(script.Parent:WaitForChild("MelonCombat"))
local Abilities = RS:WaitForChild("Abilities")
local Start, Aim, Stop = Abilities:WaitForChild("WatermelonMachinegunStart"), Abilities:WaitForChild("WatermelonMachinegunAim"), Abilities:WaitForChild("WatermelonMachinegunStop")
local V3 = Vector3.new

local guns, seeds, ready = {}, {}, {} -- [body]; the ones in the air; [player]
local grown = {} -- [owner] = { [enemy model] = the melon on it }

------------------------------------------------------------ the melon on the enemy
local function pop(owner, model)
	local G = grown[owner][model]
	grown[owner][model] = nil
	if not next(grown[owner]) then grown[owner] = nil end
	local e = G.e
	if not model.Parent or not e.root.Parent then return end
	local at, k = e.root.Position, G.n / Rules.SEEDS
	Combat.tell("pop", model, at, G.n, G.shadow)
	if k < 1 then
		if e.hum.Health > 0 then Combat.hurt(e, owner, math.floor(Rules.POP_DAMAGE * 0.7 * k * G.power + 0.5)) end
		return
	end
	if e.hum.Health > 0 and Combat.hurt(e, owner, Rules.POP_DAMAGE * G.power) then Combat.up(e, Combat.away(at, e), Rules.POP_UP, 0) end
	for _, o in ipairs(Combat.targets(owner, owner.Character)) do
		if o.model ~= model and (o.root.Position - at).Magnitude <= Rules.POP_RADIUS and Combat.hurt(o, owner, Rules.POP_SPLASH * G.power) then Combat.up(o, Combat.away(at, o), Rules.POP_UP * 0.8) end
	end
end
local function stick(owner, e, power, shadow)
	if not Combat.hurt(e, owner, Rules.SEED_DAMAGE * power) then return end
	local mine = grown[owner] or {}
	grown[owner] = mine
	local G = mine[e.model]
	if not G then G = { e = e, n = 0, power = power, shadow = shadow } mine[e.model] = G end
	G.n += 1
	G.at = os.clock()
	if G.n >= Rules.SEEDS or e.hum.Health <= 0 then pop(owner, e.model)
	elseif G.n % 2 == 1 then Combat.tell("grow", e.model, G.n, shadow) end
end

------------------------------------------------------------ the gun
local function finish(S)
	if S.over then return end
	S.over = true
	guns[S.body] = nil
	Combat.tell("gunEnd", S.body)
	if S.onEnd then S.onEnd() end
	if S.shadow then return end
	ready[S.owner] = os.clock() + Rules.GUN_COOLDOWN * Up.cd(S.owner, "watermelon_machinegun")
	S.body:SetAttribute("WatermelonMachinegunActive", nil)
	S.body:SetAttribute("MelonAim", nil)
	local char, hum = S.body, S.hum
	if not hum.Parent or hum.Health <= 0 then return end
	if hum.WalkSpeed == S.set then
		hum.WalkSpeed = char:GetAttribute("VineThicketSlowed") and S.was / 2 or S.was
	else -- somebody else holds it (a stun): it gives the gun's speed back when it ends
		task.delay(3, function() if hum.Parent and hum.WalkSpeed == S.set and not guns[char] then hum.WalkSpeed = S.was end end)
	end
end
-- o: owner (player), body (the character or its shadow clone), root, hum (a shadow has none), shadow, onEnd
local function open(o)
	local S = { owner = o.owner, body = o.body, root = o.root, hum = o.hum, shadow = o.shadow, onEnd = o.onEnd, power = (o.shadow and 0.5 or 1) * Up.dmg(o.owner, "watermelon_machinegun"), long = Rules.GUN_TIME * Up.sp(o.body, "watermelon_machinegun"), born = os.clock(), next = Rules.GUN_OPEN, aim = o.root.CFrame.LookVector, told = 0 }
	if guns[S.body] then finish(guns[S.body]) end
	guns[S.body] = S
	local ray = RaycastParams.new()
	ray.FilterType, ray.IgnoreWater = Enum.RaycastFilterType.Exclude, true
	ray.FilterDescendantsInstances = { S.owner.Character, S.body, workspace:FindFirstChild("ShadowClones") }
	S.ray = ray
	return { aim = function(dir)
		if not Combat.vector(dir) or dir.Magnitude < 0.01 then return end
		S.aim = dir.Unit
		if os.clock() - S.told > 0.07 then S.told = os.clock() S.body:SetAttribute("MelonAim", S.aim) end
	end, stop = function() finish(S) end }
end
_G.MelonAPI = _G.MelonAPI or {}
_G.MelonAPI.gun = function(o) -- for the pomegranate's shadow clone
	local h = open(o)
	Combat.tell("gun", o.body, true)
	return h
end

local function entry(inst) -- whose body part is it?
	local m = inst:FindFirstAncestorOfClass("Model")
	while m do
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum then return { model = m, hum = hum, root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart } end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return nil
end
RunService.Heartbeat:Connect(function(dt)
	for body, S in pairs(guns) do
		local t = os.clock() - S.born
		if not body.Parent or not S.root.Parent or t > S.long or S.hum and (S.hum.Health <= 0 or Combat.busy(body, S.root)) then finish(S) continue end
		while t >= S.next do
			S.next = math.max(S.next + Rules.interval(t), t - 0.1)
			local d = (S.aim + V3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * Rules.SEED_SPREAD).Unit
			seeds[#seeds + 1] = { S = S, pos = S.root.Position + V3(0, 0.2, 0), dir = d, left = Rules.SEED_RANGE }
		end
	end
	for i = #seeds, 1, -1 do
		local q = seeds[i]
		local S = q.S
		local way = math.min(Rules.SEED_SPEED * dt, q.left)
		local to = q.pos + q.dir * way
		local hit = workspace:Spherecast(q.pos, 0.35, q.dir * way, S.ray)
		local over = KiwiGuard.block(q.pos, hit and hit.Position or to, 0.2, S.owner, 0.125)
		if hit and not over then
			local e = entry(hit.Instance)
			if not e and not hit.Instance.CanCollide then hit = nil -- grass and other things you can walk through
			elseif e and e.root and e.hum.Health > 0 and e.model.Name ~= "Gardener" and not e.model:GetAttribute("PvPSafe") and e.model:GetAttribute("Owner") ~= S.owner.UserId then
				stick(S.owner, e, S.power, S.shadow)
			end
		end
		q.pos = to
		q.left -= way
		if over or hit or q.left <= 0 then
			seeds[i] = seeds[#seeds]
			seeds[#seeds] = nil
		end
	end
	local now = os.clock()
	for owner, mine in pairs(grown) do
		for model, G in pairs(mine) do
			if now - G.at > Rules.SPROUT_TIME or not model.Parent then pop(owner, model) end
		end
	end
end)

local mine = {} -- [player] = the handle of the own gun
Start.OnServerEvent:Connect(function(player)
	local char = player.Character
	local root, hum = char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or guns[char] then return end
	if os.clock() < (ready[player] or 0) - 0.3 or Combat.busy(char, root) then Stop:FireClient(player) return end
	mine[player] = open({ owner = player, body = char, root = root, hum = hum })
	local S = guns[char]
	S.was = math.max(hum.WalkSpeed, 1)
	hum.WalkSpeed = math.min(Rules.GUN_WALK, hum.WalkSpeed)
	S.set = hum.WalkSpeed
	char:SetAttribute("WatermelonMachinegunActive", true)
	Combat.tellOthers(player, "gun", char)
end)
Aim.OnServerEvent:Connect(function(player, dir) if player.Character and guns[player.Character] and mine[player] then mine[player].aim(dir) end end)
Stop.OnServerEvent:Connect(function(player) if player.Character and guns[player.Character] and mine[player] then mine[player].stop() end end)
Players.PlayerRemoving:Connect(function(player)
	for _, S in pairs(guns) do if S.owner == player then finish(S) end end
	grown[player], ready[player], mine[player] = nil, nil, nil
end)
