-- SunflowerHandler: Sunflower Beam. You grow into a tall sunflower, rooted to the spot, and burn one target from far away: the beam winds up
-- like an inferno tower. The longer it stays on, the hotter it gets. The numbers are in SunRules: far away it is easy to hold and heats up fast,
-- close by it hardly focuses, and somebody who runs up to you cools it down again.
-- What it looks like is drawn on every player's own screen (SunFX -> SunClient -> SunMoves).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Rules = require(RS:WaitForChild("SunRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Path = require(RS:WaitForChild("BananaPath"))
local Abilities = RS:WaitForChild("Abilities")
local SunFX = Abilities:WaitForChild("SunFX")

local VICTIM_SLOW, SLOW_LINGER = 0.7, 0.4 -- whoever is burning is a little slower
local TICK, SCAN, SEND = 0.2, 0.08, 1 / 12 -- seconds between hits, between looks for a target, between messages to the screens
local LOST = 0.55 -- heat lost a second when there is nothing in the beam
local STRAY = 7 -- pushed or pulled further than this: the roots tear

local towers = {} -- [body] = state
local ready = {} -- [player] = when the next one may grow

local sizes = setmetatable({}, { __mode = "k" })
local function sizeOf(model)
	if not sizes[model] then
		local s = model:GetExtentsSize()
		sizes[model] = math.clamp((s.X + s.Y + s.Z) / 3, 2, 16)
	end
	return sizes[model]
end
local function isWall(e) return e.model.Parent and e.model.Parent:IsA("Folder") and e.model.Parent.Name:sub(1, 11) == "WalnutWall_" end
local function visible(S, from, e)
	return Path.cast(from, e.root.Position - from, { S.body }) == nil or Path.cast(from, e.root.Position + Vector3.new(0, sizeOf(e.model) * 0.4, 0) - from, { S.body }) == nil
end
local function pick(S) -- who is in the beam?
	local from = Rules.muzzle(S.root)
	local best, score
	local list = CombatTargets.getAll(S.char, true)
	for _, e in ipairs(list) do
		local v = e.root.Position - from
		local d = v.Magnitude
		if d > 1 and d < Rules.RANGE and e.model ~= S.body and e.model:GetAttribute("Owner") ~= S.owner.UserId then
			local size = sizeOf(e.model)
			local off = math.acos(math.clamp(v.Unit:Dot(S.aim), -1, 1)) - math.atan(size * 0.35 / d)
			local same = S.target and S.target.model == e.model
			local slack = Rules.cone(d) * (same and 1.6 or 1)
			local s = math.max(0, off) / slack + d * 0.0004 - (same and 0.6 or 0)
			if off < slack and (not score or s < score) and visible(S, from, e) then best, score = e, s end
		end
	end
	if best then -- a walnut in between takes it
		local v = best.root.Position - from
		local far = v.Magnitude
		for _, e in ipairs(list) do
			if e ~= best and isWall(e) then
				local w = e.root.Position - from
				local along = w:Dot(v.Unit)
				if along > 0 and along < far and (w - v.Unit * along).Magnitude < sizeOf(e.model) * 0.5 then best, far = e, along end
			end
		end
	end
	return best
end

local function unslow(S, model)
	local w = S.slowed[model]
	S.slowed[model] = nil
	local function back() if w.hum.Parent and w.hum.WalkSpeed == w.set and w.set > 0 then w.hum.WalkSpeed = w.was end end -- unless somebody else has changed it
	back()
	if w.hum.WalkSpeed ~= w.was then task.delay(3, back) end -- a stun in the meantime gives the slow speed back when it ends
end
local function finish(S)
	if S.over then return end
	S.over = true
	towers[S.body] = nil
	for model in pairs(S.slowed) do unslow(S, model) end
	SunFX:FireAllClients("fall", S.body)
	if S.shadow then
		if S.onEnd then S.onEnd() end
		return
	end
	ready[S.owner] = os.clock() + Rules.BEAM_COOLDOWN * Up.cd(S.owner, "sunflower_beam")
	local char, hum = S.char, S.hum
	if not char.Parent then return end
	char:SetAttribute("SunForm", nil)
	char:SetAttribute("SunUntil", nil)
	hum.JumpPower, hum.JumpHeight = S.power, S.height
	if not (char:GetAttribute("VineRooted") or char:GetAttribute("RubyRooted") or char:GetAttribute("WalnutStunned") or char:GetAttribute("CombatStunned")) then
		hum.WalkSpeed = char:GetAttribute("VineThicketSlowed") and 8 or 16
	end
end

local function step(S, dt)
	local now = os.clock()
	local t = now - S.born
	local m = S.body
	if not m.Parent or S.hum and S.hum.Health <= 0 or t > Rules.GROW + S.time		or not S.shadow and ((S.root.Position - S.spot).Magnitude > STRAY or m:GetAttribute("CombatStunned") or m:GetAttribute("WalnutStunned")) then
		finish(S)
		return
	end
	if t < Rules.GROW then return end
	if now >= S.scanAt then
		S.scanAt = now + SCAN
		local e = pick(S)
		if e and S.last and S.last ~= e.model then S.heat *= 0.5 end -- a new target has to be heated up
		if e then S.last = e.model end
		S.target = e
	end
	local e = S.target
	if e and e.model.Parent and e.hum.Health > 0 then
		local d = (e.root.Position - S.root.Position).Magnitude
		local cap = Rules.heatCap(d)
		if S.heat > cap then S.heat = math.max(cap, S.heat - 0.9 * dt) else S.heat = math.min(cap, S.heat + Rules.focusRate(d) * S.focus * dt) end
		S.lost = now + Rules.grace(d)
		S.owed += Rules.dps(S.heat, e.hum.MaxHealth) * S.power1 * dt
		if now >= S.tickAt and S.owed >= 1 then
			S.tickAt = now + TICK
			local whole = math.floor(S.owed)
			S.owed -= whole
			if not e.model:GetAttribute("CombatInvuln") then
				e.model:SetAttribute("LastHitByUserId", S.owner.UserId)
				e.model:SetAttribute("LastHitAt", tick())
				e.hum:TakeDamage(whole)
				if e.hum.Health <= 0 then
					SunFX:FireAllClients("melt", S.body, e.model)
					S.target = nil
				end
			end
		end
		local w = S.slowed[e.model]
		if not w then
			w = { hum = e.hum, was = e.hum.WalkSpeed, set = e.hum.WalkSpeed * VICTIM_SLOW }
			S.slowed[e.model] = w
			e.hum.WalkSpeed = w.set
			w.set = e.hum.WalkSpeed -- as it was rounded
		end
		w.till = now + SLOW_LINGER
	else
		S.owed = 0
		if now > S.lost then S.heat = math.max(0, S.heat - LOST * dt) end
	end
	for model, w in pairs(S.slowed) do
		if now > w.till then unslow(S, model) end
	end
	if now >= S.sendAt then
		S.sendAt = now + SEND
		SunFX:FireAllClients("aim", S.body, S.aim, S.heat, S.target and S.target.model or nil)
	end
end
RunService.Heartbeat:Connect(function(dt)
	for _, S in pairs(towers) do step(S, dt) end
end)

local function direction(v) return typeof(v) == "Vector3" and v == v and v.Magnitude > 0.01 and v.Magnitude < 1e6 and v.Unit or nil end
-- o: owner (player), char (the owner's character), body (what stands there: the character or its shadow clone), root, hum (a shadow has none), shadow, onEnd
local function grow(o)
	local S = {
		owner = o.owner, char = o.char, body = o.body, root = o.root, hum = o.hum, shadow = o.shadow, onEnd = o.onEnd,
		born = os.clock(), time = Rules.BEAM_TIME, power1 = (o.shadow and 0.5 or 1) * Up.dmg(o.owner, "sunflower_beam"), focus = Up.sp(o.owner, "sunflower_beam"), spot = o.root.Position, power = o.hum and o.hum.JumpPower, height = o.hum and o.hum.JumpHeight,
		aim = o.root.CFrame.LookVector, heat = 0, owed = 0, lost = 0, scanAt = 0, tickAt = 0, sendAt = 0, slowed = {},
	}
	if towers[S.body] then finish(towers[S.body]) end
	towers[S.body] = S
	SunFX:FireAllClients("tower", S.body, S.shadow, S.aim)
	return { aim = function(dir) S.aim = direction(dir) or S.aim end, stop = function() finish(S) end }
end
_G.SunAPI = _G.SunAPI or {}
_G.SunAPI.tower = grow -- for the pomegranate's shadow clone

local mine = {} -- [player] = the handle of the own tower
Abilities:WaitForChild("SunflowerStart").OnServerEvent:Connect(function(player)
	local char = player.Character
	local root, hum = char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or towers[char] or os.clock() < (ready[player] or 0) - 0.15 then return end
	if root.Anchored or char:GetAttribute("SunForm") or char:GetAttribute("FlytrapForm") or char:GetAttribute("CombatStunned") or char:GetAttribute("WalnutStunned") or char:GetAttribute("CannonForm") or root:FindFirstChild("SwallowWeld") then return end
	mine[player] = grow({ owner = player, char = char, body = char, root = root, hum = hum })
	hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = 0, 0, 0
	char:SetAttribute("SunUntil", workspace:GetServerTimeNow() + Rules.GROW + Rules.BEAM_TIME)
	char:SetAttribute("SunForm", "tower")
end)
Abilities:WaitForChild("SunflowerAim").OnServerEvent:Connect(function(player, dir)
	if player.Character and towers[player.Character] then mine[player].aim(dir) end
end)
Abilities:WaitForChild("SunflowerStop").OnServerEvent:Connect(function(player)
	if player.Character and towers[player.Character] then mine[player].stop() end
end)
Players.PlayerRemoving:Connect(function(player)
	ready[player], mine[player] = nil, nil
	for _, S in pairs(towers) do if S.owner == player then finish(S) end end
	ready[player] = nil
end)
