-- SunflareHandler: Sunflare Flash. You become a shining sunflower for a few seconds. Whoever looks at you for a moment is blinded.
-- Players: every screen judges for itself where its own eyes are (SunMoves) and reports when it went white.
-- Creatures: judged here. Blinded ones (attribute Dazed, their own thinking stops) stagger about without aim until they can see again.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Rules = require(RS:WaitForChild("SunRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Path = require(RS:WaitForChild("BananaPath"))
local Abilities = RS:WaitForChild("Abilities")
local SunFX = Abilities:WaitForChild("SunFX")
local SunflareShine = Abilities:WaitForChild("SunflareShine")

local FLAT, UP = Vector3.new(1, 0, 1), Vector3.new(0, 1, 0)
local LOOKING = math.cos(math.rad(65)) -- a creature sees what is in front of it
local MOB_STARE = 1.1 -- seconds a creature has to look
local shining = {} -- [body] = state
local ready = {} -- [player] = when it may shine again
local rng = Random.new()

------------------------------------------------------------ blinded creatures
local function held(m) return m:GetAttribute("VineRooted") or m:GetAttribute("RubyRooted") or m:GetAttribute("WalnutStunned") or m:GetAttribute("CombatStunned") end
local function free(m, root, dir) -- is there ground that way, and nothing in between?
	local from = root.Position
	if Path.cast(from, dir * 5, { m }) then return false end
	local g = Path.cast(from + dir * 5 + UP * 2, UP * -(root.Size.Y / 2 + 14), { m })
	return g ~= nil and g.Instance.Name ~= "Sea"
end
local function daze(model, hum, root, seconds)
	local was, home = model:GetAttribute("BaseWalkSpeed") or held(model) and 12 or hum.WalkSpeed, root.Position
	local lent = model:GetAttribute("BaseWalkSpeed") == nil and was > 0
	if lent then model:SetAttribute("BaseWalkSpeed", was) end -- a stun that ends in the meantime gives the real speed back
	model:SetAttribute("Dazed", true)
	SunFX:FireAllClients("dazed", model, seconds)
	task.spawn(function()
		local slow = math.clamp((was > 0 and was or 13) * 0.5, 4.5, 8)
		local a, till = rng:NextNumber(0, 2 * math.pi), os.clock() + seconds
		while os.clock() < till and model.Parent and hum.Health > 0 do
			if not held(model) and not root.Anchored then
				hum.WalkSpeed = slow
				if rng:NextNumber() < 0.18 then
					hum:MoveTo(root.Position) -- stops and sways
				else
					a += rng:NextNumber(-1.9, 1.9)
					for _ = 1, 4 do
						if free(model, root, Vector3.new(math.cos(a), 0, math.sin(a))) then break end
						a += math.pi * 0.6
					end
					hum:MoveTo(root.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * 9)
				end
			end
			task.wait(rng:NextNumber(0.28, 0.6))
		end
		if not model.Parent then return end
		model:SetAttribute("Dazed", nil)
		if lent then model:SetAttribute("BaseWalkSpeed", nil) end
		if hum.Health <= 0 then return end
		if not held(model) then hum.WalkSpeed = was end
		hum:MoveTo(root.Position)
		if model.Name == "Dummy" and not root.Anchored then -- finds its way back to its place
			hum.WalkSpeed = 10
			local stop = os.clock() + 4
			while model.Parent and hum.Health > 0 and not model:GetAttribute("Dazed") and not held(model) and os.clock() < stop and ((root.Position - home) * FLAT).Magnitude > 1 do
				hum:MoveTo(home)
				task.wait(0.2)
			end
			if model.Parent and not model:GetAttribute("Dazed") and not held(model) then
				hum:MoveTo(root.Position)
				hum.WalkSpeed = was
			end
		end
	end)
end

------------------------------------------------------------ the shining sunflower
local function finish(S)
	if S.over then return end
	S.over = true
	shining[S.body] = nil
	SunFX:FireAllClients("dim", S.body)
	if S.shadow then return end
	ready[S.owner] = os.clock() + Rules.SHINE_COOLDOWN * Up.cd(S.owner, "sunflower_flash")
	local char, hum = S.char, S.hum
	if not char.Parent then return end
	char:SetAttribute("SunForm", nil)
	char:SetAttribute("SunUntil", nil)
	if hum.WalkSpeed == Rules.SHINE_SPEED then hum.WalkSpeed = 16 end
end
local function look(S, dt) -- which creatures are staring?
	local at = S.root.Position + UP * Rules.SHINE_HEAD
	for _, e in ipairs(CombatTargets.getAll(S.char)) do
		local m = e.model
		local d = (e.root.Position - at).Magnitude
		if m ~= S.body and d < Rules.MOB_RANGE and not Players:GetPlayerFromCharacter(m) and not S.burnt[m] and not m:GetAttribute("Dazed") and m.Name ~= "FlytrapSentry" and m:GetAttribute("Owner") ~= S.owner.UserId then
			local to = (at - e.root.Position) * FLAT
			local sees = m.Name == "Dummy" or to.Magnitude < 2 or e.root.CFrame.LookVector:Dot(to.Unit) > LOOKING
			if sees and Path.cast(at, e.root.Position + UP * 0.5 - at, { m, S.body }) then sees = false end
			local k = math.max(0, (S.stare[m] or 0) + (sees and dt / MOB_STARE * (1.15 - 0.5 * d / Rules.MOB_RANGE) or -dt * 0.8))
			S.stare[m] = k
			if k >= 1 then
				S.burnt[m] = true
				if not m:GetAttribute("CombatInvuln") then
					m:SetAttribute("LastHitByUserId", S.owner.UserId)
					m:SetAttribute("LastHitAt", tick())
					e.hum:TakeDamage(Rules.SHINE_DAMAGE * Up.dmg(S.owner, "sunflower_flash"))
				end
				if e.hum.Health > 0 then daze(m, e.hum, e.root, (m:GetAttribute("IsBoss") and Rules.DAZE_BOSS or Rules.DAZE) * Up.sp(S.owner, "sunflower_flash")) end
			end
		end
	end
end
-- o: owner (player), char (the owner's character), body (the character or its shadow clone), root, hum (a shadow has none), shadow
local function shine(o)
	local S = { owner = o.owner, char = o.char, body = o.body, root = o.root, hum = o.hum, shadow = o.shadow, born = os.clock(), stare = {}, burnt = {} }
	if shining[S.body] then finish(shining[S.body]) end
	shining[S.body] = S
	SunFX:FireAllClients("shine", S.body, S.shadow, S.owner.UserId)
	task.spawn(function()
		while not S.over do
			local dt = task.wait(0.1)
			local t = os.clock() - S.born
			if S.over then return end
			if not S.body.Parent or S.hum and S.hum.Health <= 0 or t > Rules.SHINE_OPEN + Rules.SHINE_TIME then finish(S) return end
			if t > Rules.SHINE_OPEN then look(S, dt) end
		end
	end)
	return { stop = function() finish(S) end }
end
_G.SunAPI = _G.SunAPI or {}
_G.SunAPI.shine = shine -- for the pomegranate's shadow clone

SunflareShine.OnServerEvent:Connect(function(player, on)
	local char = player.Character
	local root, hum = char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
	if not root then return end
	if on == false then -- enough
		if shining[char] then finish(shining[char]) end
		return
	end
	if not hum or hum.Health <= 0 or shining[char] or os.clock() < (ready[player] or 0) - 0.15 then return end
	if char:GetAttribute("SunForm") or char:GetAttribute("FlytrapForm") or char:GetAttribute("CombatStunned") or char:GetAttribute("WalnutStunned") or char:GetAttribute("CannonForm") or root:FindFirstChild("SwallowWeld") then return end
	if hum.WalkSpeed == 16 then hum.WalkSpeed = Rules.SHINE_SPEED end
	char:SetAttribute("SunUntil", workspace:GetServerTimeNow() + Rules.SHINE_OPEN + Rules.SHINE_TIME)
	char:SetAttribute("SunForm", "shine")
	shine({ owner = player, char = char, body = char, root = root, hum = hum })
end)

local seenAt = {} -- [player] = when their own screen last went white
Abilities:WaitForChild("SunflareSeen").OnServerEvent:Connect(function(player, body) -- shown to everybody, so that you know who cannot see you
	local S = typeof(body) == "Instance" and shining[body]
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not S or S.owner == player or not root or os.clock() - (seenAt[player] or -9) < 2 or (root.Position - S.root.Position).Magnitude > Rules.SHINE_RANGE + 40 then return end
	seenAt[player] = os.clock()
	SunFX:FireAllClients("dazed", char, 3)
end)
Players.PlayerRemoving:Connect(function(player)
	for _, S in pairs(shining) do if S.owner == player then finish(S) end end
	ready[player], seenAt[player] = nil, nil
end)
