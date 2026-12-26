-- PetalWaltzHandler: Crimson Waltz. First a rose is thrown: it marks the enemy it hits, or takes root where it lands. Then you step to it:
-- behind the marked enemy (everybody around is cut, and petals cling to the target: the next real hit makes them bloom), or to the blossom, in a storm of petals.
-- Only the rules are here (numbers in RoseRules); every screen draws it (RoseMoves, through RoseFX).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("RoseRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Combat = require(script.Parent:WaitForChild("RoseCombat"))
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local PetalWaltz = RS:WaitForChild("Abilities"):WaitForChild("PetalWaltz")
local function hurt(e, player, amount) return Combat.hurt(e, player, amount * Up.dmg(player, "petal_waltz")) end
local W = Rules.WALTZ
local V3 = Vector3.new
local UP, FLAT = V3(0, 1, 0), V3(1, 0, 1)
local states = {} -- [player] = { ends: when it is ready again, win: what the rose has found }

local function stateOf(player)
	states[player] = states[player] or { ends = 0 }
	return states[player]
end
local function left(st) return math.max(0, st.ends - tick()) end

------------------------------------------------------------ the world without its fighters
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
local function world(player, char)
	local skip = { workspace:FindFirstChild("ShadowClones"), workspace:FindFirstChild("RubyArils") }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then skip[#skip + 1] = p.Character end end
	local mobs = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("ActiveMobs")
	if mobs then skip[#skip + 1] = mobs end
	for _, e in ipairs(Combat.targets(player, char)) do skip[#skip + 1] = e.model end
	ray.FilterDescendantsInstances = skip
	return ray
end
local function ground(p, params)
	local r = workspace:Raycast(p + UP * 8, UP * -45, params)
	return r and r.Position.Y
end
local function standAt(p, high, other, drop, params) -- high: root above the feet; not down a cliff
	local y = ground(p, params)
	if not y or other - (y + high) > drop then return V3(p.X, other, p.Z) end
	return V3(p.X, y + high, p.Z)
end
local function heightOf(char, root)
	local hum = char:FindFirstChildOfClass("Humanoid")
	return root.Size.Y / 2 + (hum and hum.HipHeight > 0 and hum.HipHeight or 2) + 0.1
end

------------------------------------------------------------ the rose in the air
local function near(p, a, b) -- distance from the way a-b, and how far along it
	local d = b - a
	local l = d:Dot(d)
	local t = l < 1e-6 and 0 or math.clamp((p - a):Dot(d) / l, 0, 1)
	return (p - a - d * t).Magnitude, t
end
local function fly(o) -- o: player, char, from, dir, who (threw it), hit(e, pos), miss(pos)
	local params = world(o.player, o.char)
	task.spawn(function()
		local pos, gone = o.from, 0
		while gone < W.range do
			local far = math.min(W.speed * RunService.Heartbeat:Wait(), W.range - gone)
			local to = pos + o.dir * far
			if KiwiGuard.block(pos, to, 0.8, o.who) then return o.miss(to) end -- the same as a wall
			local wall = workspace:Raycast(pos, to - pos, params)
			local stop = wall and wall.Position or to
			local best, when = nil, 2
			for _, e in ipairs(Combat.targets(o.player, o.char)) do
				local d1, t1 = near(e.root.Position, pos, stop)
				local d2, t2 = near(e.root.Position + UP * 1.2, pos, stop)
				if math.min(d1, d2) <= W.radius then
					local t = d1 <= d2 and t1 or t2
					if t < when then best, when = e, t end
				end
			end
			if best then return o.hit(best, pos:Lerp(stop, when)) end
			if wall then return o.miss(wall.Position + wall.Normal * 0.4) end
			pos, gone = to, gone + far
		end
		o.miss(pos)
	end)
end

------------------------------------------------------------ what it leaves: a mark or a blossom
local function close(st, how) -- how: "used" or "over"
	local win = st.win
	if not win then return end
	st.win = nil
	if win.model then Combat.tell("unmark", win.model, how) else Combat.tell("wilt", win.char, how) end
end
local function open(player, st, win, time)
	close(st, "over")
	st.win = win
	win.till = tick() + time
	task.spawn(function()
		while st.win == win do
			if tick() >= win.till or win.model and (not win.root:IsDescendantOf(workspace) or win.hum.Health <= 0) then
				close(st, "over")
				PetalWaltz:FireClient(player, "Expired", left(st))
				return
			end
			task.wait(0.06)
		end
	end)
end
local function plant(player, st, char, pos, armed)
	local params = world(player, char)
	pos = V3(pos.X, ground(pos, params) or pos.Y, pos.Z)
	local long = W.blossom * Up.sp(player, "petal_waltz")
	open(player, st, { char = char, pos = pos, armed = armed }, long)
	Combat.tell("blossom", char, pos, long)
	PetalWaltz:FireClient(player, "Blossom", pos, long)
end
local function throw(player, st, target, dir)
	local char, root = Combat.living(player)
	if not char or st.win or st.air or tick() < st.ends - 0.1 or Combat.busy(char, root) then return PetalWaltz:FireClient(player, "Expired", left(st)) end
	if not Combat.vector(target) then target = nil end
	dir = Rules.flat(Combat.vector(dir) and dir or target and target - root.Position or root.CFrame.LookVector)
	local now = tick()
	st.ends, st.air = now + W.cooldown * Up.cd(player, "petal_waltz"), true
	local from = root.Position + dir * 2.2 + UP
	if target then -- up or down a little
		local d = target - from
		local flat = (d * FLAT).Magnitude
		if flat > 1 and math.abs(d.Y) < flat * 0.75 and Rules.flat(d):Dot(dir) > 0.7 then dir = d.Unit end
	end
	Combat.others(player, "throw", char, from, dir)
	fly({ player = player, char = char, from = from, dir = dir, who = player,
		hit = function(e, pos)
			st.air = nil
			if player.Character ~= char then return end
			local alive = hurt(e, player, W.damage)
			Combat.tell("land", char, pos, e.model)
			if not alive or e.hum.Health <= 0 then return plant(player, st, char, pos, now + W.arm) end
			local long = W.mark * Up.sp(player, "petal_waltz")
			open(player, st, { model = e.model, root = e.root, hum = e.hum, char = char, armed = now + W.arm }, long)
			Combat.tell("mark", char, e.model, long)
			PetalWaltz:FireClient(player, "Marked", e.model, long)
		end,
		miss = function(pos)
			st.air = nil
			Combat.tell("land", char, pos)
			if player.Character == char then plant(player, st, char, pos, now + W.arm) end
		end,
	})
end

------------------------------------------------------------ the petals on the target: its next real hit makes them bloom
local clinging = {} -- [model] = stop
local function bloom(player, char, st, pos, drop)
	local damage = drop >= W.heavy and W.bloomHeavy or W.bloom
	Combat.tell("bloom", pos)
	for _, e in ipairs(Combat.round(player, char, pos, W.bloomRadius, 12)) do hurt(e, player, damage) end
	st.ends -= W.refund
	if player.Parent then PetalWaltz:FireClient(player, "Refund", left(st)) end
end
local function cling(player, char, st, win)
	if clinging[win.model] then clinging[win.model]() end
	local hum, model, armed, last, watch = win.hum, win.model, tick() + W.petalsArm, win.hum.Health, nil
	local function stop(how)
		if not watch then return end
		watch:Disconnect()
		watch, clinging[model] = nil, nil
		if model.Parent then model:SetAttribute("PetalResonated", nil) end
		Combat.tell("petalsOff", model, how)
	end
	clinging[model] = stop
	model:SetAttribute("PetalResonated", true)
	Combat.tell("petals", model, W.petals)
	watch = hum.HealthChanged:Connect(function(health)
		local drop = last - health
		last = health
		if not watch or tick() < armed or drop < W.least then return end
		local pos = win.root.Parent and win.root.Position or char:GetPivot().Position
		stop("bloom")
		bloom(player, char, st, pos, drop)
	end)
	task.delay(W.petals, function() if clinging[model] == stop then stop() end end)
end

------------------------------------------------------------ the step
local function blink(player, st)
	local char, root = Combat.living(player)
	local win = st.win
	if not char or not win or tick() < win.armed - 0.05 or root.Anchored then return end
	local params = world(player, char)
	local high, from = heightOf(char, root), root.Position
	local goal = win.root and win.root.Position or win.pos
	if (goal - from).Magnitude > W.far + 6 then return end
	local dest
	if win.model then
		local back = -Rules.flat(win.root.CFrame.LookVector)
		local gap = W.behind + math.max(0, (win.root.Size.Z - 1.5) / 2)
		local wall = workspace:Raycast(goal + UP, back * (gap + 2.2), params)
		if wall then gap = math.max(0.8, wall.Distance - 2) end
		local p = standAt(goal + back * gap, high, goal.Y, 10, params)
		dest = CFrame.lookAt(p, V3(goal.X, p.Y, goal.Z))
	else
		local p = standAt(goal + UP * 2, high, goal.Y + high, 8, params)
		dest = CFrame.lookAt(p, p + Rules.flat(goal - from, Rules.flat(root.CFrame.LookVector)))
	end
	close(st, "used")
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	root.CFrame = dest
	PetalWaltz:FireClient(player, "Blinked", dest, left(st))
	Combat.tell("step", char, from, dest, win.model)
	Combat.charge(player, W.charge)
	local pos, models = dest.Position, {}
	if win.model then
		cling(player, char, st, win) -- before the cut, which does not count yet
		for _, e in ipairs(Combat.round(player, char, pos, W.stepRadius, 10)) do
			if hurt(e, player, W.stepDamage) then models[#models + 1] = e.model end
		end
	else
		for _, e in ipairs(Combat.round(player, char, pos, W.stormRadius, 10)) do
			if hurt(e, player, W.storm) then
				models[#models + 1] = e.model
				if not e.root.Anchored and not e.model:GetAttribute("IsBoss") then e.root.AssemblyLinearVelocity = Rules.flat(e.root.Position - pos, dest.LookVector) * 14 + UP * 22 end
			end
		end
	end
	if #models > 0 then Combat.tell("struck", models, "step") end
end
PetalWaltz.OnServerEvent:Connect(function(player, action, target, dir)
	if action == "Throw" then throw(player, stateOf(player), target, dir) elseif action == "Blink" then blink(player, stateOf(player)) end
end)

------------------------------------------------------------ the pomegranate's shadow clone: a rose that only hurts, and the storm on the spot
_G.PetalWaltzAPI = {
	fireCloneRose = function(player, clone, aim)
		local root = clone.root
		if not root or not root.Parent then return end
		local from = root.Position + root.CFrame.LookVector * 1.8 + UP
		local d = typeof(aim) == "Vector3" and aim - from or Vector3.zero
		local dir = d.Magnitude > 0.1 and d.Unit or root.CFrame.LookVector
		Combat.tell("throw", clone.model, from, dir, true)
		fly({ player = player, char = player.Character, from = from, dir = dir, who = player.Character,
			hit = function(e, pos) hurt(e, player, W.shadow) Combat.tell("land", clone.model, pos, e.model, true) end,
			miss = function(pos) Combat.tell("land", clone.model, pos, nil, true) end,
		})
	end,
	fireCloneCyclone = function(player, clone)
		local root = clone.root
		if not root or not root.Parent then return end
		local pos, models = root.Position, {}
		Combat.tell("storm", clone.model, true)
		for _, e in ipairs(Combat.round(player, player.Character, pos, W.stormRadius, 10)) do
			if hurt(e, player, W.shadowStorm) then
				models[#models + 1] = e.model
				if not e.root.Anchored and not e.model:GetAttribute("IsBoss") then e.root.AssemblyLinearVelocity = Rules.flat(e.root.Position - pos) * 10 + UP * 16 end
			end
		end
		if #models > 0 then Combat.tell("struck", models, "step", true) end
	end,
}

------------------------------------------------------------ a new body starts without a rose
local function watch(player)
	player.CharacterAdded:Connect(function() local st = stateOf(player) close(st, "over") st.air = nil end)
end
Players.PlayerAdded:Connect(watch)
for _, p in ipairs(Players:GetPlayers()) do watch(p) end
Players.PlayerRemoving:Connect(function(player)
	if states[player] then close(states[player], "over") end
	states[player] = nil
end)
