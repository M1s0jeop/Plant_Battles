-- WeaponCombat: what the main weapons do on the server. CombatCoreHandler decides whether somebody may attack at all and calls M.attack.
-- The numbers are in WeaponRules. Every client hears about it through CombatEvent:
--   "M1VFX" (body, direction, step, color, empowered, coconut gloves, weapon, charges left)
--   "Shot" (number, body, weapon, from, direction, empowered), "ShotEnd" (number, position, normal, body that was hit)
--   "Wand" (body, target or nil), "WandTick" (body, target)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("WeaponRules"))
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local GIANT = require(RS:WaitForChild("NutRules")).GIANT
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop what is shot
local CombatEvent = RS:WaitForChild("Abilities"):WaitForChild("CombatEvent")
local V3 = Vector3.new
local UP, FLAT = V3(0, 1, 0), V3(1, 0, 1)

local M = {}
local EMPOWER = 1.5
local WAND_EMPOWER = 4 -- a perfect parry charges the wand with one strong spark, because its hits are so small

local function hurt(player, entry, dmg, dir)
	local model = entry.model
	model:SetAttribute("LastHitByUserId", player.UserId)
	model:SetAttribute("LastHitAt", tick())
	model:SetAttribute("BladeHit", tick()) -- small hits of a weapon still count as real hits (CombatCoreHandler)
	if model.Name == "KiwiBall" then model:SetAttribute("Punch", dir) end -- the ball flies where you look
	entry.hum:TakeDamage(dmg)
end
local function push(entry, dir, knock)
	if knock and not entry.root.Anchored and not entry.model:GetAttribute("IsBoss") then entry.root.AssemblyLinearVelocity = dir * knock[1] + V3(0, knock[2], 0) end
end
local function wideOf(entry) -- a big ball is reached at its skin, not in the middle; giants are easier to hit
	return entry.model.Name == "KiwiBall" and entry.root.Size.X / 2 or entry.model:GetAttribute("GiantPower") and GIANT.wide or entry.model:GetAttribute("IsBoss") and 2 or 0
end

------------------------------------------------------------ blades and hammers
local function strike(player, char, root, dir, s, dmg, empowered, giant)
	local reach = giant and GIANT.reach or 0
	local middle = root.Position + (s.splash and dir * (s.ahead + reach * 0.5) or Vector3.zero)
	local range = (s.splash or s.range) + (empowered and 1.8 or 0) + reach
	local knock = s.knock or empowered and { 34, 18 }
	for _, e in ipairs(CombatTargets.getAll(char, true)) do
		local delta = e.root.Position - middle
		if delta.Y <= 8.5 + reach and delta.Y >= -8.5 then
			local flat = delta * FLAT
			local d, wide = flat.Magnitude, wideOf(e)
			if d <= range + wide and (s.splash or d <= 2.8 + wide or flat.Unit:Dot(dir) >= s.cone) then
				hurt(player, e, dmg, dir)
				if s.splash then
					local away = (e.root.Position - root.Position) * FLAT
					push(e, away.Magnitude > 0.5 and away.Unit or dir, knock)
				else
					push(e, dir, knock)
				end
			end
		end
	end
end

------------------------------------------------------------ the Thornbow
local shots = 0
local function victimOf(inst, char)
	local m = inst
	while m and m ~= workspace do
		m = m.Parent
		if m and m:IsA("Model") and m ~= char then
			local hum = m:FindFirstChildOfClass("Humanoid")
			if hum then return m, hum end
		end
	end
end
local function skipList(char)
	local list = { char }
	for _, n in ipairs({ "CombatCoreFX", "ShadowClones", "Bloom", "Effects" }) do list[#list + 1] = workspace:FindFirstChild(n) end
	return list
end
local function closest(a, b, p)
	local d = b - a
	local l = d:Dot(d)
	return l < 1e-6 and a or a + d * math.clamp((p - a):Dot(d) / l, 0, 1)
end
local function shoot(player, char, root, dir, aim, s, dmg, empowered)
	local from = root.Position + V3(0, 0.6, 0)
	if typeof(aim) == "Vector3" and aim == aim and aim.Magnitude < 1e5 and (aim - from).Magnitude > 1.5 then dir = (aim - from).Unit end
	shots += 1
	local id = shots
	CombatEvent:FireAllClients("Shot", id, char, player:GetAttribute("Weapon"), from, dir, empowered)
	local params = RaycastParams.new()
	params.FilterType, params.IgnoreWater = Enum.RaycastFilterType.Exclude, true
	local skip = skipList(char)
	params.FilterDescendantsInstances = skip
	local pos, gone = from, 0
	local bodies = CombatTargets.getAll(char, true)
	local function over(at, normal, model) CombatEvent:FireAllClients("ShotEnd", id, at, normal or UP, model) end
	while gone < s.range do
		local step = dir * math.min(s.speed * RunService.Heartbeat:Wait(), s.range - gone)
		local to = pos + step
		local blocked, at = KiwiGuard.block(pos, to, 0.4, player, 1)
		if blocked then over(at) return end
		local wall
		for _ = 1, 8 do -- only solid things of the map stop it
			wall = workspace:Raycast(pos, to - pos, params)
			if not wall then break end
			if victimOf(wall.Instance, char) or not wall.Instance.CanCollide then
				skip[#skip + 1] = wall.Instance
				params.FilterDescendantsInstances = skip
				wall = nil
			else break end
		end
		if wall then to = wall.Position end
		local best, bestD, bestAt
		for _, e in ipairs(bodies) do
			if e.root.Parent and e.hum.Health > 0 and not e.model:GetAttribute("PvPSafe") then
				local tall = e.hum.HipHeight + e.root.Size.Y
				local p = closest(pos, to, e.root.Position)
				local off = p - e.root.Position
				local wide = math.max(e.root.Size.X, e.root.Size.Z) / 2 + s.size + (e.model:GetAttribute("GiantPower") and GIANT.wide or 0)
				if (off * FLAT).Magnitude <= wide and math.abs(off.Y) <= math.max(tall * 0.75, wide) then
					local d = (p - pos).Magnitude
					if not bestD or d < bestD then best, bestD, bestAt = e, d, p end
				end
			end
		end
		if best then
			hurt(player, best, dmg, (dir * FLAT).Magnitude > 0.05 and (dir * FLAT).Unit or dir)
			push(best, dir * FLAT, empowered and { 34, 16 } or s.knock)
			over(bestAt, -dir, best.model)
			return
		end
		if wall then over(wall.Position, wall.Normal) return end
		pos = to
		gone += step.Magnitude
	end
	over(pos)
end

------------------------------------------------------------ the Firefly Wand. The screen says whom the mouse means and repeats it; here it is checked and hurt
local wands = {} -- [player] = { target, char, heard, seen, power }
local function rootOf(m) return m and m.Parent and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) end
local function allowed(char, model)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or model == char or model.Name == "KiwiBall" then return end
	for _, e in ipairs(CombatTargets.getAll(char, true)) do if e.model == model then return e end end
end
local function clear(char, from, e) -- nothing solid of the map in between
	local params = RaycastParams.new()
	params.FilterType, params.IgnoreWater = Enum.RaycastFilterType.Exclude, true
	local skip = skipList(char)
	skip[#skip + 1] = e.model
	for _ = 1, 8 do
		params.FilterDescendantsInstances = skip
		local hit = workspace:Raycast(from, e.root.Position - from, params)
		if not hit then return true end
		if hit.Instance.CanCollide and not victimOf(hit.Instance, char) then return false end
		skip[#skip + 1] = hit.Instance
	end
	return true
end
function M.wandOff(player)
	local w = wands[player]
	if not w then return end
	wands[player] = nil
	CombatEvent:FireAllClients("Wand", w.char, nil)
end
local function wand(player, st, char, model, def, busy, takePower)
	local w = wands[player]
	if w and w.target.model == model then w.heard = os.clock() return end
	local e = allowed(char, model)
	local root = rootOf(char)
	if not e or not root or (e.root.Position - root.Position).Magnitude > def.tick.range + 3 + wideOf(e) then return end
	if w then w.target, w.heard, w.seen = e, os.clock(), os.clock() CombatEvent:FireAllClients("Wand", char, e.model) return end
	w = { target = e, char = char, heard = os.clock(), seen = os.clock() }
	wands[player] = w
	CombatEvent:FireAllClients("Wand", char, e.model)
	task.spawn(function()
		local t = def.tick
		local wait = math.max(0, (st.wandNext or 0) - os.clock()) -- letting go and starting again is not faster
		task.wait(math.max(0.12, wait))
		while wands[player] == w do
			local now = os.clock()
			local e2, r = w.target, rootOf(char)
			if not r or not char.Parent or e2.hum.Health <= 0 or not e2.root.Parent or now - w.heard > 0.8 or busy() or Rules.of(player) ~= "wand" or e2.model:GetAttribute("PvPSafe") then break end
			local near = (e2.root.Position - r.Position).Magnitude <= t.range + 3 + wideOf(e2)
			if near and clear(char, r.Position + UP, e2) then w.seen = now end
			if now - w.seen > t.grace then break end
			if now - w.seen < 0.05 then
				local power = takePower()
				local dir = ((e2.root.Position - r.Position) * FLAT)
				hurt(player, e2, t.dmg * (power and WAND_EMPOWER or 1), dir.Magnitude > 0.05 and dir.Unit or V3(0, 0, -1))
				CombatEvent:FireAllClients("WandTick", char, e2.model, power)
				st.wandNext = now + t.every
			end
			task.wait(t.every)
		end
		if wands[player] == w then M.wandOff(player) end
	end)
end

------------------------------------------------------------ one press of the button. ctx: busy() = may not fight now, power() = uses up the perfect parry and says whether there was one
function M.attack(player, st, char, root, dir, color, extra, ctx)
	local id = Rules.of(player)
	local def = Rules.stats(id, player)
	local now = tick()
	if def.kind == "tick" then wand(player, st, char, extra, def, ctx.busy, ctx.power) return end
	if now < st.m1CooldownUntil - Rules.GRACE then return end
	local from = math.max(now, st.m1CooldownUntil) -- arriving early does not make it faster in the long run
	if from - now > Rules.GRACE then from = now end
	local giant = char:GetAttribute("GiantPower") ~= nil

	if def.kind == "shot" then
		st.m1CooldownUntil = from + def.shot.cd
		local power = ctx.power()
		CombatEvent:FireAllClients("M1VFX", char, dir, 1, color, power, false, id)
		task.delay(def.shot.late, shoot, player, char, root, dir, extra, def.shot, def.shot.dmg * (power and EMPOWER or 1), power)
		return
	end

	local left
	if def.kind == "charge" then
		local c = Rules.spend(def, st.charges, now + Rules.GRACE)
		if not c then return end
		st.charges, left = c, c.n
	end
	if now - st.lastM1At > (def.rest or Rules.RESET) or st.m1Step >= #def.steps or st.m1Weapon ~= id then st.m1Step = 1 else st.m1Step += 1 end
	st.m1Weapon, st.lastM1At = id, now
	local s = def.steps[st.m1Step]
	st.m1CooldownUntil = from + s.cd
	local power = ctx.power()
	local dmg = power and math.round(s.dmg * EMPOWER) or s.dmg
	CombatEvent:FireAllClients("M1VFX", char, dir, st.m1Step, color, power, false, id, left)
	if s.late then
		task.delay(s.late, function()
			if char.Parent and root.Parent and not ctx.busy() then strike(player, char, root, dir, s, dmg, power, giant) end
		end)
	else
		strike(player, char, root, dir, s, dmg, power, giant)
	end
end
Players.PlayerRemoving:Connect(function(p) wands[p] = nil end)
return M
