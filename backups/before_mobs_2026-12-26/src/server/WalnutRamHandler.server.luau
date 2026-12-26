-- WalnutRamHandler: Shellbreaker. Hold to brace behind the siege shield, let go to charge, steer with the camera, press again to stop with a slam.
--   Enemies are carried along; against something that does not give way they are slammed and stunned.
--   Your own walnut wall breaks into bowling nuts. Trees, rocks, cacti, crystals and giant mushrooms break as well (MapBreaker) and their
--   pieces fly on. Everything broken makes the charge longer, faster and harder. A cliff stays, but rocks come down from it.
-- Only the rules are here (numbers in NutRules); every screen draws it (NutMoves, through NutFX). The player's own screen moves the hero.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("NutRules"))
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local Combat = require(script.Parent:WaitForChild("MelonCombat"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local MapBreaker = require(script.Parent:WaitForChild("MapBreaker"))
local function hurt(e, owner, amount) return Combat.hurt(e, owner, amount * Up.dmg(owner, "walnut_ram")) end
local Abilities = RS:WaitForChild("Abilities")
local WalnutRam, NutFX = Abilities:WaitForChild("WalnutRam"), Abilities:WaitForChild("NutFX")
local RAM, BOWL, CHUNK, SLIDE = Rules.RAM, Rules.BOWL, Rules.CHUNK, Rules.SLIDE
local V3 = Vector3.new
local FLAT, UP = V3(1, 0, 1), V3(0, 1, 0)
local states = {} -- [player]
local count = 0
local function newId() count += 1 return count end
local function flat(v, other)
	if typeof(v) == "Vector3" and v == v then
		v *= FLAT
		if v.Magnitude > 0.01 then return v.Unit end
	end
	return other or V3(0, 0, -1)
end
local function turned(dir, deg) return CFrame.Angles(0, math.rad(deg), 0) * dir end
local function toLine(p, a, b) -- how far a point is from the way
	local d = b - a
	local l = d:Dot(d)
	return (p - (l < 1e-6 and a or a + d * math.clamp((p - a):Dot(d) / l, 0, 1))).Magnitude
end
local function held(char) return char:GetAttribute("VineRooted") or char:GetAttribute("RubyRooted") or char:GetAttribute("WalnutStunned") or char:GetAttribute("CombatStunned") end

local function solids(owner, char, wall) -- what stops a charge or a nut: everything solid but bodies
	local skip = { char, wall, workspace:FindFirstChild("ShadowClones") }
	for _, e in ipairs(Combat.targets(owner, char)) do skip[#skip + 1] = e.model end
	for _, p in ipairs(Players:GetPlayers()) do skip[#skip + 1] = p.Character end
	for _, f in ipairs(workspace:GetChildren()) do if f.Name == "CloneWalnutWall" and f:GetAttribute("Owner") == owner.UserId then skip[#skip + 1] = f end end
	local r = RaycastParams.new()
	r.FilterType, r.RespectCanCollide, r.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, true, skip
	return r
end
local function floor(p, r)
	local hit = workspace:Raycast(p + UP * 6, UP * -40, r)
	return hit and hit.Position.Y or nil
end
local function nutOf(part) -- a nut of somebody's wall
	local m = part and part.Parent
	return m and m:IsA("Model") and m.Parent and m.Parent.Name:sub(1, 11) == "WalnutWall_" and m or nil
end

local function burstShadows(owner, from, to) -- the wall of his own shadow clone just breaks
	for _, f in ipairs(workspace:GetChildren()) do
		if f.Name == "CloneWalnutWall" and f:GetAttribute("Owner") == owner.UserId then
			for _, m in ipairs(f:GetChildren()) do
				if m.PrimaryPart and toLine(m.PrimaryPart.Position, from, to) < 5.5 then
					NutFX:FireAllClients("crumble", m.PrimaryPart.CFrame, m.PrimaryPart.Size, "broken", true)
					m:Destroy()
				end
			end
		end
	end
end

------------------------------------------------------------ stunned
local stuns, speeds = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local function stun(e, time)
	local m, hum = e.model, e.hum
	if hum.Health <= 0 or m:GetAttribute("IsBoss") then return end
	local id = (stuns[m] or 0) + 1
	stuns[m] = id
	if not held(m) then speeds[m] = hum.WalkSpeed > 0 and hum.WalkSpeed or 16 end
	m:SetAttribute("WalnutStunned", true)
	hum.WalkSpeed = 0
	if not e.root.Anchored then e.root.AssemblyLinearVelocity = Vector3.zero end
	NutFX:FireAllClients("stun", m, time)
	task.delay(time, function()
		if stuns[m] ~= id or not m.Parent then return end
		m:SetAttribute("WalnutStunned", nil)
		if hum.Parent and hum.Health > 0 and not held(m) then
			local base = m:GetAttribute("BaseWalkSpeed") or speeds[m] or 16
			hum.WalkSpeed = m:GetAttribute("VineThicketSlowed") and base / 2 or base
		end
	end)
end
local function throw(e, v)
	if e.root.Anchored or e.model:GetAttribute("IsBoss") or e.model:GetAttribute("VineRooted") or e.model:GetAttribute("RubyRooted") then return end
	e.root.AssemblyLinearVelocity = v
end

------------------------------------------------------------ nuts, logs and boulders that roll on
-- o: owner, char, what, at, dir, big, size, damage, speed, range, reach, blast, taken (shared count of hits), gold, color, shadow, wall
local function roll(o)
	local id, half = newId(), o.size / 2
	local r = solids(o.owner, o.char, o.wall)
	local pos, dir = o.at, o.dir
	pos = V3(pos.X, (floor(pos, r) or pos.Y - half) + half, pos.Z)
	NutFX:FireAllClients("roll", id, { what = o.what, at = o.at, dir = dir, size = o.size, speed = o.speed, time = o.range / o.speed, gold = o.gold, color = o.color, shadow = o.shadow })
	task.spawn(function()
		local gone, bounces, through, hit, blast = 0, 1, o.big and 1 or 0, {}, o.blast
		while gone < o.range do
			local dt = RunService.Heartbeat:Wait()
			local step = math.min(o.speed * dt, o.range - gone)
			local to = pos + dir * step
			local stop = workspace:Raycast(pos + UP * 0.4, dir * (step + half * 0.6), r)
			if stop and stop.Normal.Y > 0.7 then stop = nil end
			local y = floor(to, r)
			to = V3(to.X, y and (y > pos.Y - half - 3 and y or pos.Y - half - 60 * dt) + half or pos.Y, to.Z)
			if KiwiGuard.block(pos, to, half, o.char) then blast = nil pos = to break end -- it falls apart without its blast
			for _, e in ipairs(Combat.targets(o.owner, o.char)) do
				local m = e.model
				if not hit[m] and (not o.taken or (o.taken[m] or 0) < CHUNK.each) and math.min(toLine(e.root.Position, pos, to), toLine(e.root.Position - UP * 1.5, pos, to)) <= o.reach then
					hit[m] = true
					if o.taken then o.taken[m] = (o.taken[m] or 0) + 1 end
					if hurt(e, o.owner, o.damage) then
						throw(e, (dir + UP * 0.45).Unit * 32 + UP * 18)
						NutFX:FireAllClients("struck", m, o.what, o.gold, o.shadow)
					end
				end
			end
			gone += step
			if stop then
				local nut = nutOf(stop.Instance)
				if nut and nut.PrimaryPart and nut:FindFirstChildOfClass("Humanoid") then hurt({ model = nut, root = nut.PrimaryPart, hum = nut:FindFirstChildOfClass("Humanoid") }, o.owner, o.damage) end
				if through > 0 and Rules.kind(stop.Instance) then -- a big nut knocks a tree over like a pin
					through -= 1
					local what = MapBreaker.smash(stop.Instance)
					if what then NutFX:FireAllClients("smash", nil, what, dir, 0, o.shadow) end
				else
					local n = stop.Normal * FLAT
					if bounces < 1 or n.Magnitude < 0.05 then pos = V3(stop.Position.X, pos.Y, stop.Position.Z) break end
					bounces -= 1
					n = n.Unit
					dir = flat(dir - 2 * dir:Dot(n) * n, n)
					pos = V3(stop.Position.X, pos.Y, stop.Position.Z) + n * (half + 0.2)
					table.clear(hit)
					NutFX:FireAllClients("rebound", id, pos, dir)
					continue
				end
			end
			pos = to
		end
		NutFX:FireAllClients("crack", id, pos, blast and BOWL.blastRadius or nil)
		if blast then
			for _, e in ipairs(Combat.targets(o.owner, o.char)) do
				local d = e.root.Position - pos
				if (d * FLAT).Magnitude <= BOWL.blastRadius and math.abs(d.Y) <= 10 then hurt(e, o.owner, blast) end
			end
		end
	end)
end
local FLIES = { wood = "log", rock = "rock", crystal = "shard", green = "green", shroom = "shroom" }
local function pieces(o, what, dir) -- what is left of a tree flies on
	local tall = math.max(what.size.X, what.size.Y, what.size.Z)
	local big = tall > 6.5
	local from = V3(what.at.X, what.at.Y - what.size.Y / 2 + 1.5, what.at.Z)
	for i = 1, big and 3 or tall > 3 and 2 or 1 do
		local large = big and i == 1
		roll({ owner = o.owner, char = o.char, what = FLIES[what.kind], color = what.color, at = from + dir * 1.5, dir = turned(dir, (CHUNK.fan[i] + (math.random() - 0.5) * 8) * (big and 1 or i == 1 and -0.4 or 0.5)),
			size = large and CHUNK.bigSize or CHUNK.smallSize, damage = (large and CHUNK.big or CHUNK.small) * o.power, speed = CHUNK.speed * (0.9 + math.random() * 0.2), range = CHUNK.range, reach = CHUNK.reach, taken = o.taken, shadow = o.shadow, wall = o.wall })
	end
end
local function rockslide(owner, char, hit, power, gold) -- from the cliff he has run into
	local n = flat(hit.Normal, V3(0, 0, 1))
	local side = V3(-n.Z, 0, n.X)
	local r, spots, taken = solids(owner, char), {}, {}
	for i = 1, SLIDE.rocks do
		local at = hit.Position + n * (2.5 + math.random() * (SLIDE.out - 2.5)) + side * ((i - 0.5) / SLIDE.rocks * 2 - 1 + (math.random() - 0.5) * 0.2) * SLIDE.wide
		at = V3(at.X, floor(at + UP * 3, r) or at.Y - 3, at.Z)
		local wait = SLIDE.wait + ((i * 3) % SLIDE.rocks) * SLIDE.step
		spots[i] = { at = at, wait = wait, size = 2.6 + math.random() * 1.8 }
		task.delay(wait + SLIDE.fall, function()
			for _, e in ipairs(Combat.targets(owner, char)) do
				local d = e.root.Position - at
				if (d * FLAT).Magnitude <= SLIDE.radius and d.Y > -4 and d.Y < 12 and (taken[e.model] or 0) < SLIDE.each then
					taken[e.model] = (taken[e.model] or 0) + 1
					hurt(e, owner, SLIDE.damage * power)
				end
			end
		end)
	end
	NutFX:FireAllClients("slide", hit.Position, n, spots, hit.Instance.Color, gold)
end

------------------------------------------------------------ bracing
local function stateOf(player)
	states[player] = states[player] or { ready = 0 }
	return states[player]
end
local function unbrace(player, st, silent)
	if st.brace then
		st.brace:Disconnect()
		st.brace = nil
		local char, hum = st.char, st.hum
		if char.Parent and hum.Health > 0 and not held(char) then
			local base = char:GetAttribute("BaseWalkSpeed") or 16
			hum.WalkSpeed = char:GetAttribute("VineThicketSlowed") and base / 2 or base
		end
		if not silent then NutFX:FireAllClients("unbrace", char) end
	end
end
local function brace(player, st)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or st.brace or st.rush or os.clock() < st.ready - 0.15 or held(char) then return end
	st.char, st.hum, st.root, st.braced = char, hum, root, os.clock()
	hum.WalkSpeed = (char:GetAttribute("BaseWalkSpeed") or 16) * RAM.walk
	local last = hum.Health
	st.brace = hum.HealthChanged:Connect(function(h)
		local d = last - h
		last = h
		if d < 0.05 or (h <= 0 and d < 14) or tick() - (char:GetAttribute("HealthResetAt") or 0) < 0.12 then return end
		hum.Health = math.min(hum.MaxHealth, hum.Health + d * RAM.cut)
		NutFX:FireAllClients("parried", char)
	end)
	NutFX:FireAllClients("brace", char)
end

------------------------------------------------------------ the charge
local function rush(player, st, aim, alpha)
	local char, hum, root = st.char, st.hum, st.root
	if not st.brace then return end
	unbrace(player, st, true)
	if not char.Parent or char ~= player.Character or hum.Health <= 0 or held(char) or st.rush then
		NutFX:FireAllClients("unbrace", char)
		return
	end
	local giant = char:GetAttribute("WalnutHelmetActive") == true
	alpha = math.clamp(type(alpha) == "number" and alpha == alpha and alpha or 0, 0, Rules.charge(os.clock() - st.braced + 0.25, giant))
	local wide = giant and 1.35 or 1
	local dir = flat(aim, flat(root.CFrame.LookVector))
	local S = { dist = Rules.mix(RAM.dist, alpha) * Up.sp(player, "walnut_ram"), speed = Rules.mix(RAM.speed, alpha), broken = 0, hits = 0, taken = {} }
	st.rush = S
	st.ready = os.clock() + RAM.cooldown * Up.cd(player, "walnut_ram")
	S.stopFrom, S.start = os.clock() + 0.15, os.clock()
	local wallName = "WalnutWall_" .. player.Name
	WalnutRam:FireClient(player, "RushStart", dir, S.speed, S.dist, giant)
	NutFX:FireAllClients("rush", char, dir, giant)

	local seen, carried, tag = {}, {}, nil
	local last, gone, stuck = root.Position, 0, 0
	local function power() return 1 + RAM.harder * S.broken end
	local function more(extra) -- something gave way
		S.broken = math.min(RAM.most, S.broken + 1)
		if S.counted ~= S.broken then
			S.counted = S.broken
			S.dist += extra or RAM.more
			S.speed *= 1 + RAM.faster
		end
		WalnutRam:FireClient(player, "More", S.broken, S.speed, S.dist - gone)
	end
	local function finish(hit)
		if st.rush ~= S then return end
		st.rush = nil
		S.conn:Disconnect()
		local at = root.Parent and root.Position or last
		local targets = Combat.targets(player, char)
		if hit then
			at = hit.Position
			local nut = nutOf(hit.Instance)
			if nut then -- somebody else's wall
				for _, m in ipairs(nut.Parent:GetChildren()) do
					local h = m:FindFirstChildOfClass("Humanoid")
					if h and h.Health > 0 and m.PrimaryPart then hurt({ model = m, root = m.PrimaryPart, hum = h }, player, RAM.siege * power()) end
				end
			elseif Rules.cliff(hit.Instance) then rockslide(player, char, hit, power(), giant) end
			local got = {}
			for _, list in ipairs({ carried, targets }) do
				for _, e in ipairs(list) do
					local d = e.root.Position - at
					if not got[e.model] and e.model.Parent and (list == carried or ((d * FLAT).Magnitude <= RAM.slamRadius and math.abs(d.Y) <= 12)) then
						got[e.model] = true
						if hurt(e, player, RAM.slam * power()) then
							stun(e, RAM.stun)
							if not seen[e.model] then S.hits += 1 end
						end
					end
				end
			end
			NutFX:FireAllClients("slam", char, at, hit.Normal, nut and "nut" or "wall", S.broken, giant, next(got) ~= nil)
		elseif S.stopped then
			for _, e in ipairs(targets) do
				local d = e.root.Position - at
				if (d * FLAT).Magnitude <= RAM.stopRadius * wide and math.abs(d.Y) <= 10 and hurt(e, player, RAM.stop + RAM.stopMore * S.broken) then
					throw(e, dir * 18 + UP * (20 + 4 * S.broken))
					if not seen[e.model] then S.hits += 1 end
				end
			end
			NutFX:FireAllClients("slam", char, at, dir, "stop", S.broken, giant)
		else
			for _, e in ipairs(carried) do if e.model.Parent and e.hum.Health > 0 then throw(e, dir * 28 + UP * 14) end end
			NutFX:FireAllClients("slam", char, at, dir, "end", S.broken, giant)
		end
		if giant then
			if _G.WalnutHelmetAPI then _G.WalnutHelmetAPI.extend(player, RAM.giantMore) end
			if S.hits >= 2 or S.wall then
				st.ready -= RAM.giantBack
				tag = tag or "-2.5s GIANT!"
			end
		end
		WalnutRam:FireClient(player, "RushEnd", math.max(0, st.ready - os.clock()), tag, hit and flat(hit.Normal, -dir) or nil)
	end
	S.finish = finish

	S.conn = RunService.Heartbeat:Connect(function(dt)
		if st.rush ~= S then return end
		if not char.Parent or not root.Parent or hum.Health <= 0 or held(char) then return finish() end
		local at = root.Position
		local move = (at - last) * FLAT
		if move.Magnitude > 0.25 then dir = flat(dir:Lerp(move.Unit, 0.5), dir) end -- the player steers, on their own screen
		gone += math.min(move.Magnitude, S.speed * dt * 2.5)
		stuck = move.Magnitude < S.speed * dt * 0.12 and stuck + dt or 0
		if gone < 2 then stuck = math.min(stuck, os.clock() - S.start - 0.7) end -- with a slow connection it takes a while until he starts
		local from = last
		last = at
		local feet = V3(at.X, at.Y - hum.HipHeight - root.Size.Y / 2, at.Z)
		local o = { owner = player, char = char, power = power(), taken = S.taken }

		-- his own wall: the nuts become bowling balls
		local wall = workspace:FindFirstChild(wallName)
		if wall and not S.wall then
			local nuts, near = {}, false
			for _, m in ipairs(wall:GetChildren()) do
				local h = m:FindFirstChildOfClass("Humanoid")
				if m.PrimaryPart and h and h.Health > 0 then
					nuts[#nuts + 1] = { at = m.PrimaryPart.Position, big = m.Name == "WalnutBig" }
					if toLine(m.PrimaryPart.Position, from, at) <= RAM.wallNear then near = true end
				end
			end
			if near then
				S.wall = true
				st.ready -= RAM.wallBack
				tag = "-3s BOWLING!"
				local right = V3(-dir.Z, 0, dir.X)
				table.sort(nuts, function(a, b) return (a.at - at):Dot(right) > (b.at - at):Dot(right) end)
				wall:Destroy()
				more(RAM.wallMore)
				NutFX:FireAllClients("bowling", char, at + dir * 3, dir, giant)
				for i, n in ipairs(nuts) do
					roll({ owner = player, char = char, what = "nut", at = n.at, dir = turned(dir, BOWL.fan[i] or 0), big = n.big, size = n.big and BOWL.bigSize or BOWL.smallSize, damage = (n.big and BOWL.big or BOWL.small) * power(),
						speed = BOWL.speed, range = BOWL.range, reach = n.big and BOWL.reachBig or BOWL.reachSmall, blast = n.big and BOWL.blast * power() or nil, gold = giant })
				end
			end
		end

		burstShadows(player, from, at + dir * 4 * wide)

		-- trees, rocks and whatever else stands in the way
		for _, p in ipairs(Rules.ahead(feet, dir, 3.5 * wide + S.speed * 0.07, 4.6 * wide, 5 * wide)) do
			local what = MapBreaker.smash(p)
			if what then
				more()
				NutFX:FireAllClients("smash", char, what, dir, S.broken)
				pieces(o, what, dir)
			end
		end

		-- enemies are taken along
		local front = at + dir * 2 * wide
		for _, e in ipairs(Combat.targets(player, char)) do
			if not seen[e.model] and math.abs(e.root.Position.Y - at.Y) <= RAM.high and toLine(e.root.Position, from + dir * 1.5, front) <= RAM.plow * wide then
				seen[e.model] = true
				S.hits += 1
				if hurt(e, player, Rules.mix(RAM.damage, alpha) * power()) then
					NutFX:FireAllClients("struck", e.model, "ram", giant)
					if not (e.root.Anchored or e.model:GetAttribute("IsBoss") or e.model:GetAttribute("VineRooted") or e.model:GetAttribute("RubyRooted")) then carried[#carried + 1] = e end
				end
			end
		end
		local r = solids(player, char, workspace:FindFirstChild(wallName))
		local reach = 4.5 * wide
		local wallAt = workspace:Raycast(feet + UP * 2.2 * wide, dir * (reach + 1.5), r)
		if wallAt and wallAt.Normal.Y < 0.65 and not Rules.kind(wallAt.Instance) then reach = math.max(2, wallAt.Distance - 1.5) end -- nobody is pushed into the rock
		local hold = at + dir * reach
		for _, e in ipairs(carried) do
			if e.model.Parent and e.root.Parent and e.hum.Health > 0 then
				if Players:GetPlayerFromCharacter(e.model) then
					e.root.AssemblyLinearVelocity = dir * S.speed + UP * 2
					if ((hold - e.root.Position) * FLAT).Magnitude > 3.5 then e.root.CFrame = CFrame.new(hold.X, e.root.Position.Y, hold.Z) * e.root.CFrame.Rotation end
				else
					e.root.AssemblyLinearVelocity = Vector3.zero
					e.root.CFrame = CFrame.new(hold.X, feet.Y + (e.hum.HipHeight > 0 and e.hum.HipHeight or 2) + e.root.Size.Y / 2 + 0.3, hold.Z) * e.root.CFrame.Rotation
				end
			end
		end

		-- something that does not give way
		for _, o in ipairs(Rules.PROBE) do -- as wide as he is; the outer ones do not count when he only brushes past
			local hit = workspace:Raycast(feet + UP * o[2] * wide + V3(-dir.Z, 0, dir.X) * o[1] * wide, dir * (4.4 * wide), r)
			if hit and math.abs(hit.Normal.Y) < 0.65 and (o[1] == 0 or hit.Normal:Dot(dir) < -0.5) and not Rules.kind(hit.Instance) then return finish(hit) end
		end
		if S.stopped or gone >= S.dist or stuck > 0.3 or os.clock() - S.start > (S.dist + 16) / S.speed + 0.9 then finish() end
	end)
end

WalnutRam.OnServerEvent:Connect(function(player, action, a, b)
	local st = stateOf(player)
	if action == "BraceStart" then brace(player, st)
	elseif action == "BraceCancel" then unbrace(player, st)
	elseif action == "Rush" then rush(player, st, a, b)
	elseif action == "SlamCancel" then if st.rush and os.clock() >= st.rush.stopFrom then st.rush.stopped = true end end
end)

------------------------------------------------------------ the pomegranate's shadow clone
_G.WalnutRamAPI = {
	fireCloneRam = function(owner, st, aim)
		local body, root, char = st.model, st.root, owner.Character
		if not root or not root.Parent then return end
		local dir = flat(aim, flat(root.CFrame.LookVector))
		local r = solids(owner, char)
		r:AddToFilter(body)
		local o = { owner = owner, char = char, power = 0.7, taken = {}, shadow = true }
		NutFX:FireAllClients("rush", body, dir, false, true)
		local from, gone, high = root.Position, 0, root.Position.Y - (floor(root.Position, r) or root.Position.Y - 3)
		local broken = 0
		while gone < RAM.shadowDist and root.Parent do
			gone = math.min(RAM.shadowDist, gone + 90 * RunService.Heartbeat:Wait())
			local at = from + dir * gone
			local y = floor(at, r) or at.Y - high
			if y > root.Position.Y - high + 3 then break end
			at = V3(at.X, y + high, at.Z)
			burstShadows(owner, at, at + dir * 4)
			for _, p in ipairs(broken < 2 and Rules.ahead(at - UP * high, dir, 6, 4.6, 5) or {}) do
				local what = MapBreaker.smash(p)
				if what then
					broken += 1
					NutFX:FireAllClients("smash", nil, what, dir, 0, true)
					pieces(o, what, dir)
				end
			end
			if workspace:Raycast(root.Position, dir * 4, r) then break end
			root.CFrame = CFrame.lookAt(at, at + dir)
		end
		if not root.Parent then return end
		NutFX:FireAllClients("slam", body, root.Position, dir, "stop", 0, false, true, true)
		for _, e in ipairs(Combat.targets(owner, char)) do
			local d = e.root.Position - root.Position
			if (d * FLAT).Magnitude <= RAM.shadowRadius and math.abs(d.Y) <= 10 and hurt(e, owner, RAM.shadowDamage) then throw(e, dir * 20 + UP * 16) end
		end
	end,
}

------------------------------------------------------------ cleaning up
local function watch(player)
	player.CharacterRemoving:Connect(function()
		local st = stateOf(player)
		unbrace(player, st)
		if st.rush then st.rush.finish() end
	end)
end
for _, p in ipairs(Players:GetPlayers()) do watch(p) end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(function(player)
	local st = states[player]
	if st and st.rush then st.rush.conn:Disconnect() end
	if st and st.brace then st.brace:Disconnect() end
	states[player] = nil
end)
print("WalnutRamHandler loaded!")
