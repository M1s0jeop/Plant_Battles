-- KiwiTossHandler (Kiwi Ball): a thrown kiwi swells up to a big ball that belongs to nobody and to everybody.
--   * Whatever hits it, a fist or any ability of any player, drives it away. Every hit loads it (up to five times): bigger, faster, harder.
--   * Whoever hit it last owns it: it hurts and throws aside that player's enemies. So a ball can be stolen and sent back.
--   * After it hit somebody it flies back in an arc and lands in front of its owner, ready for the next hit.
--   * It soaks up the juice of the plant that hit it (KiwiRules.PLANT): Blast, Thorn, Snare, Heavy, Stink, Slick.
--   * The thrower's key lets it burst. If somebody else owns it at that moment there is little power left in it.
-- To all other abilities it is simply an enemy: a model with a Humanoid. What they do to its health becomes a kick.
-- The screens calculate the same flight (KiwiRules.step) and draw it (KiwiMoves); they are told through KiwiFX what changes.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Rules = require(RS:WaitForChild("KiwiRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Guard = require(script.Parent:WaitForChild("KiwiGuard"))
local Abilities = RS:WaitForChild("Abilities")
local KiwiToss, KiwiFX = Abilities:WaitForChild("KiwiToss"), Abilities:WaitForChild("KiwiFX")
local V3 = Vector3.new
local FLAT, UP = V3(1, 0, 1), V3(0, 1, 0)
local HP = 100000

local balls, byModel, mine = {}, {}, {} -- all of them; mine[body] = the one it threw
local readyAt = {} -- [player]
local clouds = {}
local lastId = 0

local function flat(d, other)
	d *= FLAT
	return d.Magnitude > 0.05 and d.Unit or other
end
local function rootOf(p) return p and p.Character and p.Character:FindFirstChild("HumanoidRootPart") end
local function held(m) return m:GetAttribute("VineRooted") or m:GetAttribute("RubyRooted") or m:GetAttribute("VineCaged") end
local function tell(B, kind, ...) KiwiFX:FireAllClients(kind, B.id, ...) end

------------------------------------------------------------ who did that, and with which plant
local casts = {}
for name, juice in pairs(Rules.PLANT) do
	task.spawn(function()
		local remote = Abilities:WaitForChild(name, 30)
		if remote then remote.OnServerEvent:Connect(function(p) casts[p] = { juice = juice, t = os.clock() } end) end
	end)
end
local function hitter(B, punch) -- punch: CombatCoreHandler writes on the ball where a basic hit was aimed
	local now, m, p = os.clock(), B.model, nil
	if tick() - (m:GetAttribute("LastHitAt") or 0) < 0.15 then p = Players:GetPlayerByUserId(m:GetAttribute("LastHitByUserId") or 0) end
	local signed = p ~= nil
	if not p then -- most abilities do not sign: then it was the last one who used one
		local best = now - 8
		for q, c in pairs(casts) do
			local r = rootOf(q)
			if c.t > best and r and (r.Position - B.S.pos).Magnitude < 260 then p, best = q, c.t end
		end
	end
	if not p then return nil end
	if signed and punch then
		return p, workspace:GetServerTimeNow() < (p.Character and p.Character:GetAttribute("CoconutFists") or 0) and "Heavy" or nil
	end
	return p, casts[p] and now - casts[p].t < 8 and casts[p].juice or nil
end

------------------------------------------------------------ the end of it
local function gone(B)
	if B.over then return end
	B.over = true
	balls[B.id] = nil
	if mine[B.body] == B then mine[B.body] = nil end
	if B.model then
		byModel[B.model] = nil
		B.model:Destroy()
	end
	if not B.shadow and B.thrower.Parent then
		local wait = Rules.BALL_COOLDOWN * Up.cd(B.thrower, "kiwi_toss")
		readyAt[B.thrower] = os.clock() + wait
		B.thrower:SetAttribute("KiwiBallReady", workspace:GetServerTimeNow() + wait)
		B.thrower:SetAttribute("KiwiBall", nil)
	end
end

------------------------------------------------------------ what it does to somebody
local function hurt(e, p, amount)
	e.model:SetAttribute("LastHitByUserId", p.UserId)
	e.model:SetAttribute("LastHitAt", tick())
	e.hum:TakeDamage(amount * Up.dmg(p, "kiwi_toss"))
end
local function shove(e, dir, speed, up)
	if e.model:GetAttribute("IsBoss") or e.root.Anchored or held(e.model) then return end
	local bv = Instance.new("BodyVelocity")
	bv.Velocity, bv.MaxForce = (dir + UP * (up or 0.4)).Unit * speed, V3(1e5, 1e5, 1e5)
	bv.Parent = e.root
	Debris:AddItem(bv, 0.2)
end
local function poison(e, p, share)
	task.spawn(function()
		for _ = 1, Rules.STINK_TICKS do
			task.wait(0.5)
			if not e.model.Parent or e.hum.Health <= 0 then return end
			hurt(e, p, Rules.STINK_DAMAGE * share)
		end
	end)
end
local function treat(B, e, dir, speed, p) -- the push, and what the juice adds to it
	local api = _G.CombatCoreAPI
	if B.juice == "Heavy" and api then
		api.launch(e, dir, Rules.HEAVY_HEIGHT, e.root.Position.Y, 12)
	else
		shove(e, dir, B.juice == "Snare" and speed * 0.4 or speed)
	end
	if B.juice == "Snare" and api and not e.model:GetAttribute("IsBoss") then api.applyStun(e.model, Rules.SNARE_TIME, Color3.fromRGB(120, 220, 80)) end
	if B.juice == "Stink" then poison(e, p, B.share) end
end
local function enemies(p) -- everybody but that player, their own things and other balls
	local out = {}
	for _, e in ipairs(CombatTargets.getAll(p.Character)) do
		if e.model.Name ~= "KiwiBall" and e.model:GetAttribute("Owner") ~= p.UserId then out[#out + 1] = e end
	end
	return out
end
local function strike(B, e, list)
	local S, p = B.S, B.owner
	B.hits[e.model] = os.clock()
	local dir = flat(S.vel, flat(e.root.Position - S.pos, V3(0, 0, -1)))
	local amount = (Rules.ballDamage(B.charges) + (B.juice == "Thorn" and Rules.THORN_EXTRA or 0)) * B.share
	hurt(e, p, amount)
	treat(B, e, dir, 42 + 6 * B.charges, p)
	if B.juice == "Blast" then
		for _, o in ipairs(list) do
			local d = o.root.Position - S.pos
			if o ~= e and d.Magnitude < Rules.BLAST_RADIUS then
				hurt(o, p, amount * Rules.BLAST_SHARE)
				shove(o, flat(d, dir), 40)
			end
		end
	end
	if B.juice ~= "Thorn" then -- it bounces on
		local n = flat(S.pos - e.root.Position, -dir)
		local along = S.vel:Dot(n)
		if along < 0 then S.vel -= n * along * 1.8 end
		local v = flat(S.vel, n) * math.max((S.vel * FLAT).Magnitude * 0.85, 24)
		S.vel = V3(v.X, math.max(S.vel.Y, 16), v.Z)
		local own = rootOf(p)
		if own and (own.Position - S.pos).Magnitude < Rules.BALL_HOME then
			S.vel = Rules.home(S.pos, own.Position + flat(S.pos - own.Position, own.CFrame.LookVector) * (S.r + 3) + own.AssemblyLinearVelocity * FLAT * 0.4)
			B.home = true
		end
	end
	tell(B, "bonk", e.model, S.pos, S.vel, dir, amount)
	B.sent = os.clock()
end

------------------------------------------------------------ a hit on the ball
local function kick(B, p, dir, o) -- o: juice, loads, speed, up, cannon, idle (nobody pressed anything: it lives no longer for that)
	local now, S = os.clock(), B.S
	B.lastHit, B.home = now, nil
	B.owner = p or B.owner
	B.charges = math.min(Rules.BALL_CHARGES, B.charges + (o.loads or 1))
	B.juice = o.juice or B.juice
	S.slick = B.juice == "Slick"
	if not o.idle then B.ends = math.min(B.born + Rules.BALL_MAX_LIFE * Up.sp(B.thrower, "kiwi_toss"), B.ends + Rules.BALL_HIT_LIFE) end
	table.clear(B.hits)
	local speed = Rules.ballSpeed(B.charges) * (o.speed or 1) * (S.slick and Rules.SLICK_SPEED or 1)
	local up = o.up or (B.juice == "Heavy" and 30 or B.juice == "Thorn" and 7 or 15)
	S.vel = dir * speed + UP * up
	B.model:SetAttribute("BallOwner", B.owner.UserId)
	tell(B, "hit", S.pos, S.vel, B.charges, B.juice, B.owner.UserId, p and p.Character, o.cannon)
	B.sent = now
end
local function helped(B, p, dir) -- nearly in line with an enemy: then straight at them
	local best, most = nil, 0.976
	for _, e in ipairs(enemies(p)) do
		local d = (e.root.Position - B.S.pos) * FLAT
		if d.Magnitude > 3 and d.Magnitude < 60 then
			local near = d.Unit:Dot(dir)
			if near > most then best, most = d.Unit, near end
		end
	end
	return best or dir
end
local function struck(B)
	local punch = B.model:GetAttribute("Punch")
	if punch then B.model:SetAttribute("Punch", nil) end
	if B.over or os.clock() - B.lastHit < Rules.BALL_CHARGE_PAUSE then return end
	local p, juice = hitter(B, punch)
	local root = rootOf(p)
	local dir = V3(math.random() - 0.5, 0, math.random() - 0.5).Unit
	if root then
		local away = flat(B.S.pos - root.Position, root.CFrame.LookVector)
		local look = flat(punch or root.CFrame.LookVector, away)
		dir = away
		if (punch or (B.S.pos - root.Position).Magnitude < 14) and look:Dot(away) > 0 then -- a basic hit goes where you look, an ability from close up where your body points
			dir = (look * (punch and 0.9 or 0.65) + away * (punch and 0.15 or 0.45)).Unit
		end
		dir = helped(B, p, dir)
	end
	kick(B, p, dir, { juice = juice })
end

------------------------------------------------------------ from the throw to the big ball
local function swell(B)
	B.stage, B.born, B.ends = "live", os.clock(), os.clock() + Up.sp(B.thrower, "kiwi_toss") * (B.shadow and Rules.BALL_LIFE * 0.6 or Rules.BALL_LIFE)
	B.S.vel *= V3(0.4, 0, 0.4)
	B.S.vel += V3(0, 12, 0)
	local m, r, h = Instance.new("Model"), Instance.new("Part"), Instance.new("Humanoid")
	m.Name = "KiwiBall"
	r.Name, r.Shape, r.Size, r.Transparency = "HumanoidRootPart", Enum.PartType.Ball, V3(1, 1, 1) * B.S.r * 2, 1
	r.Anchored, r.CanCollide, r.CanTouch, r.CastShadow = true, false, false, false
	r.CFrame = CFrame.new(B.S.pos)
	r.Parent = m
	m.PrimaryPart = r
	h.RequiresNeck, h.BreakJointsOnDeath, h.EvaluateStateMachine = false, false, false
	h.MaxHealth, h.Health = HP, HP
	h.DisplayDistanceType, h.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
	h.Parent = m
	m:SetAttribute("BallOwner", B.owner.UserId)
	m:SetAttribute("NoCredit", math.huge) -- hitting a fruit earns nothing
	B.model, B.root, B.hp = m, r, HP
	byModel[m] = B
	m.Parent = workspace
	h.HealthChanged:Connect(function(new)
		if new >= B.hp then return end
		m:SetAttribute("HealthResetAt", tick())
		h.Health = HP
		struck(B)
	end)
	tell(B, "swell", m, B.S.pos, B.S.vel)
	B.sent = os.clock()
end
local function throw(player, body, root, point, shadow)
	local from = root.Position + root.CFrame.LookVector * 1.6 + V3(0, 1.8, 0)
	lastId += 1
	local B = { id = lastId, thrower = player, owner = player, body = body, shadow = shadow, share = shadow and 0.5 or 1, stage = "fly", charges = 0, hits = {}, lastHit = -9, sent = 0, t = 0, S = { pos = from, vel = Rules.throw(from, point), r = Rules.BALL_SMALL } }
	balls[B.id], mine[body] = B, B
	if not shadow then player:SetAttribute("KiwiBall", true) end
	KiwiFX:FireAllClients("toss", B.id, body, from, B.S.vel, player.UserId, shadow)
end

local function burst(B)
	if B.over or B.stage ~= "live" then return end
	local p, S = B.thrower, B.S
	local stolen = B.owner ~= p
	local c = stolen and 0 or B.charges
	local radius = Rules.burstRadius(c) * (B.juice == "Blast" and 1.3 or 1)
	local amount = (Rules.burstDamage(c) + (B.juice == "Thorn" and Rules.THORN_EXTRA or 0)) * B.share
	for _, e in ipairs(enemies(p)) do
		local d = e.root.Position - S.pos
		if d.Magnitude <= radius + (e.model:GetAttribute("IsBoss") and 3 or 0) then
			hurt(e, p, amount)
			treat(B, e, flat(d, V3(0, 0, -1)), B.juice == "Slick" and 85 or 58, p)
		end
	end
	local own = rootOf(p)
	if own and not B.shadow then -- standing close you ride the blast: no harm, but off you go
		local d = own.Position - S.pos
		if d.Magnitude <= radius * 0.8 and not held(p.Character) then
			Abilities.CritterFX:FireClient(p, "Shove", flat(d, V3(0, 0, 0)) * 38 + V3(0, 74, 0), 0.15)
		end
	end
	if B.juice == "Stink" then clouds[#clouds + 1] = { pos = S.pos, owner = p, ends = os.clock() + Rules.STINK_LIFE, radius = Rules.STINK_RADIUS * 1.5, share = B.share } end
	tell(B, "burst", S.pos, radius, c, B.juice, stolen)
	gone(B)
end
local function limp(B)
	tell(B, "limp", B.S.pos)
	gone(B)
end

------------------------------------------------------------ every frame
local function fly(B, dt)
	local S, was = B.S, B.S.pos
	B.t += dt
	local at = Rules.step(S, dt)
	if Guard.block(was, S.pos, S.r, B.thrower) then
		tell(B, "gone", S.pos)
		gone(B)
		return
	end
	for _, e in ipairs(enemies(B.thrower)) do
		local d = e.root.Position - S.pos
		if V3(d.X, math.max(0, math.abs(d.Y) - 2), d.Z).Magnitude < 2.4 + (e.model:GetAttribute("IsBoss") and 3 or 0) then
			hurt(e, B.thrower, Rules.DIRECT_DAMAGE * B.share)
			shove(e, flat(S.vel, V3(0, 0, -1)), 30)
			tell(B, "bonk", e.model, S.pos, S.vel, flat(S.vel, V3(0, 0, -1)), Rules.DIRECT_DAMAGE * B.share)
			S.vel *= -0.4
			B.hits[e.model] = os.clock()
			at = S.pos
			break
		end
	end
	if at or B.t > 2.5 then swell(B) end
end
local function roll(B, dt, now)
	local S = B.S
	local pull = B.root:FindFirstChildOfClass("BodyVelocity")
	if pull and pull.MaxForce.X < 5e5 then pull = nil end -- the push every ability gives its victims: here a hit is already a kick. Only the grapple is that strong
	if held(B.model) then
		S.vel = Vector3.zero -- a vine holds it
	elseif pull then
		S.vel, B.pulled = pull.Velocity, true -- somebody pulls or pushes it the usual way
	elseif B.pulled then
		B.pulled = nil
		S.vel *= 0.12 -- and there it stays
	end
	S.r += (Rules.ballRadius(B.charges) - S.r) * math.min(1, dt * 9)
	if not held(B.model) then Rules.step(S, dt) end
	if B.home and S.ground then -- back again: it hops on the spot
		B.home, B.sent = nil, 0
		S.vel *= V3(0.15, 1, 0.15)
	end
	local speed = S.vel.Magnitude

	-- the circling kiwis: your own ones bat it away, those of an enemy save their owner from it
	local o, i, at = Guard.meets(S.pos, S.r)
	if o and now - B.lastHit > Rules.BALL_CHARGE_PAUSE then
		local out = flat(S.pos - o.root.Position, V3(0, 0, -1))
		if o.owner == B.owner then
			local spin = V3(-out.Z, 0, out.X)
			kick(B, o.owner, (out + spin * 0.7).Unit, { loads = B.charges < 2 and 1 or 0, idle = true }) -- they keep it going, but the power comes from you
		elseif speed > Rules.BALL_MIN_SPEED then
			o.pop(i, at)
			kick(B, o.owner, out, { loads = 0, idle = true })
		end
	end

	if speed > Rules.BALL_MIN_SPEED then
		local list = enemies(B.owner)
		for _, e in ipairs(list) do
			local d = e.root.Position - S.pos
			local reach = S.r + 1.4 + (e.model:GetAttribute("IsBoss") and 3 or 0)
			if V3(d.X, math.max(0, math.abs(d.Y) - 2), d.Z).Magnitude < reach and now - (B.hits[e.model] or -9) > Rules.BALL_AGAIN then strike(B, e, list) break end
		end
	end
	if speed < 26 and now - B.lastHit > 0.35 then -- walk into it and it rolls along in front of you
		for _, p in ipairs(Players:GetPlayers()) do
			local r = rootOf(p)
			local d = r and S.pos - r.Position
			if d and math.abs(d.Y) < S.r + 3 and (d * FLAT).Magnitude < S.r + 1.2 then
				local dir = flat(d, r.CFrame.LookVector)
				local walk = r.AssemblyLinearVelocity:Dot(dir)
				local want = walk > 2 and walk * 1.3 + 5 or 1
				local has = S.vel:Dot(dir)
				if has < want then S.vel += dir * (want - has) end
			end
		end
	end
	if B.juice == "Stink" and speed > 8 and now - (B.cloudAt or 0) > 0.4 then
		B.cloudAt = now
		clouds[#clouds + 1] = { pos = S.pos, owner = B.owner, ends = now + Rules.STINK_LIFE, radius = Rules.STINK_RADIUS, share = B.share }
	end

	if not B.root.Anchored then B.root.Anchored = true end -- a grapple that lets go would drop it
	if (B.root.Position - S.pos).Magnitude > 0.05 then B.root.CFrame = CFrame.new(S.pos) end
	if math.abs(B.root.Size.X - S.r * 2) > 0.06 then B.root.Size = V3(1, 1, 1) * S.r * 2 end
	if now - B.sent > 0.12 and (not B.told or (B.told - S.pos).Magnitude > 0.15) then
		B.sent, B.told = now, S.pos
		tell(B, "roll", S.pos, S.vel)
	end
end
local cloudTick = 0
RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	dt = math.min(dt, 0.1)
	for _, B in pairs(balls) do
		if not B.thrower.Parent or not B.owner.Parent then
			limp(B)
		else
			local n = math.ceil(dt / 0.02) -- small steps: it is fast
			for _ = 1, n do
				if B.over then break end
				if B.stage == "fly" then fly(B, dt / n) else roll(B, dt / n, now) end
			end
			if not B.over and (B.S.pos.Y < -60 or (B.stage == "live" and now > B.ends)) then limp(B) end
		end
	end
	if #clouds > 0 and now > cloudTick then
		cloudTick = now + 0.5
		local done = {} -- two clouds do not hurt twice
		for i = #clouds, 1, -1 do
			local c = clouds[i]
			if now > c.ends or not c.owner.Parent then
				table.remove(clouds, i)
			else
				for _, e in ipairs(enemies(c.owner)) do
					if not done[e.model] and (e.root.Position - c.pos).Magnitude < c.radius then
						done[e.model] = true
						hurt(e, c.owner, Rules.STINK_DAMAGE * c.share)
					end
				end
			end
		end
	end
end)

------------------------------------------------------------ the key
local function press(player, body, root, point, shadow) -- the first time it throws, after that it lets the ball burst
	local B = mine[body]
	if B then
		if B.stage == "live" then burst(B) end
		return
	end
	throw(player, body, root, point, shadow)
end
KiwiToss.OnServerEvent:Connect(function(player, point)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end
	local old = mine[char]
	if not old then
		for _, B in pairs(balls) do if B.thrower == player and not B.shadow then mine[char] = B B.body = char old = B end end -- thrown before you died
	end
	if not old and (typeof(point) ~= "Vector3" or point ~= point or os.clock() < (readyAt[player] or 0) - 0.3) then return end
	press(player, char, root, point)
end)
Players.PlayerRemoving:Connect(function(p)
	for _, B in pairs(balls) do if B.thrower == p or B.owner == p then limp(B) end end
	readyAt[p], casts[p] = nil, nil
end)

_G.KiwiBallAPI = {
	press = press, -- the pomegranate's shadow clone throws a smaller one (PomegranateCloneMimic)
	cannon = function(model, player, dir) -- Kiwi Disengage shoots it off
		local B = byModel[model]
		if B and not B.over then kick(B, player, helped(B, player, dir), { loads = 2, speed = 1.35, up = 11, cannon = true }) end
	end,
}
print("KiwiTossHandler loaded!")
