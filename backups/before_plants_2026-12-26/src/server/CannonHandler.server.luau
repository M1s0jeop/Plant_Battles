-- CannonHandler: Coconut Cannon. You stand behind a palm-wood cannon (rooted, 500 health), aim far away and fire three coconuts.
-- Hitting somebody with the inner ring (a bullseye) hurts more, throws them up and wins one more coconut. With the ability key you are the last cannonball yourself.
-- The rules are here; the screens draw it (CocoCannon) from the CoconutFX messages and the attributes CannonForm ("up", "fly"), CannonAim and CannonAmmo.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local KiwiGuard = require(script.Parent:WaitForChild("KiwiGuard")) -- circling kiwis stop projectiles
local CombatTargets = require(RS:WaitForChild("CombatTargets"))
local Rules = require(RS:WaitForChild("CocoRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Abilities = RS:WaitForChild("Abilities")
local CoconutFX = Abilities:WaitForChild("CoconutFX")
local UP, FLAT = Vector3.new(0, 1, 0), Vector3.new(1, 0, 1)

local sessions, readyAt, lastId = {}, {}, 0
local function point(v) return typeof(v) == "Vector3" and v == v and v.Magnitude < 1e5 end
local function tell(...) CoconutFX:FireAllClients(...) end

-- o: radius, damage, bull (radius), bullDamage, height, bullHeight. Returns whether it was a bullseye
local function blast(at, caster, char, o)
	local bull = false
	local api = _G.CombatCoreAPI
	local power, wide = Up.dmg(caster, "coconut_cannon"), o.radius * Up.sp(caster, "coconut_cannon")
	for _, e in ipairs(CombatTargets.getAll(char)) do
		local d = e.root.Position - at
		local boss = e.model:GetAttribute("IsBoss") and 3 or 0
		if d.Magnitude <= wide + boss and e.model:GetAttribute("Owner") ~= caster.UserId then
			local flat = d * FLAT
			local center = o.bull and flat.Magnitude <= o.bull + boss
			e.model:SetAttribute("LastHitByUserId", caster.UserId)
			e.model:SetAttribute("LastHitAt", tick())
			e.hum:TakeDamage((center and o.bullDamage or o.damage) * power)
			if center and not e.model:GetAttribute("NoCredit") then bull = true end
			if api and e.hum.Health > 0 and not e.root.Anchored then
				api.launch(e, flat.Magnitude > 0.1 and flat.Unit or Vector3.zero, center and o.bullHeight or o.height, e.root.Position.Y, center and 2 or Rules.DRIFT)
			end
		end
	end
	return bull
end
local COCONUT = { radius = Rules.RADIUS, damage = Rules.DAMAGE, bull = Rules.BULL, bullDamage = Rules.BULL_DAMAGE, height = Rules.HOP, bullHeight = Rules.BULL_HEIGHT }
local HERO = { radius = Rules.SELF_RADIUS, damage = Rules.SELF_DAMAGE, height = Rules.SELF_HEIGHT }

local function shell(caster, char, body, from, to, shadow, hit)
	lastId += 1
	local id, start = lastId, workspace:GetServerTimeNow()
	local time, high = Rules.arc(from, to)
	tell("shell", body, id, from, to, start, caster.UserId, shadow)
	local was, conn = from, nil
	conn = RunService.Heartbeat:Connect(function()
		local k = math.min((workspace:GetServerTimeNow() - start) / time, 1)
		local at = Rules.point(from, to, high, k)
		if not caster.Parent then conn:Disconnect() return end
		if KiwiGuard.block(was, at, 1, caster) then
			conn:Disconnect()
			tell("shellGone", id, at)
		elseif k >= 1 then
			conn:Disconnect()
			local bull = blast(to, caster, char, COCONUT)
			tell("blast", id, to, bull and hit and hit() or false, bull)
		end
		was = at
	end)
end

------------------------------------------------------------ in and out
local function finish(player, S, how)
	if sessions[player] ~= S then return end
	sessions[player] = nil
	readyAt[player] = os.clock() + Rules.COOLDOWN * Up.cd(player, "coconut_cannon")
	local char, hum, root = S.char, S.hum, S.root
	if char.Parent then
		for _, a in ipairs({ "CannonForm", "CannonAim", "CannonAmmo" }) do char:SetAttribute(a, nil) end
		root.Anchored = false
	end
	if hum.Parent and hum.Health > 0 then
		local left = math.clamp(hum.Health / Rules.HEALTH, 0, 1) -- damage counts in proportion
		char:SetAttribute("HealthResetAt", tick())
		hum.MaxHealth = S.max
		hum.Health = math.max(1, math.ceil(S.health * left))
		hum.WalkSpeed, hum.JumpPower = 16, 50
	end
	if how then tell("pack", char) end
end

Abilities:WaitForChild("CannonStart").OnServerEvent:Connect(function(player, aim)
	if sessions[player] or os.clock() < (readyAt[player] or 0) - 0.3 then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or root.Anchored or root:FindFirstChild("SwallowWeld") then return end
	if char:GetAttribute("FlytrapForm") or char:GetAttribute("SunForm") or char:GetAttribute("CombatStunned") or char:GetAttribute("WalnutStunned") then return end
	if _G.WalnutHelmetAPI then _G.WalnutHelmetAPI.shrink(player) end -- a giant does not fit in
	if _G.CocoAPI and _G.CocoAPI.dropShield then _G.CocoAPI.dropShield(player) end
	local base = Rules.ground(root.Position, 2) or root.Position - UP * 3
	local S = { char = char, root = root, hum = hum, base = base, health = hum.Health, max = hum.MaxHealth, ammo = Rules.AMMO, won = 0, shotAt = 0, start = os.clock() }
	S.aim = Rules.clampAim(base, point(aim) and aim or root.Position + root.CFrame.LookVector * 30)
	sessions[player] = S
	root.Anchored = true
	hum.WalkSpeed, hum.JumpPower = 0, 0
	char:SetAttribute("HealthResetAt", tick())
	hum.MaxHealth, hum.Health = Rules.HEALTH, Rules.HEALTH
	char:SetAttribute("CannonAim", S.aim)
	char:SetAttribute("CannonAmmo", S.ammo)
	char:SetAttribute("CannonForm", "up")
	tell("cannon", char, base)
	task.spawn(function()
		while sessions[player] == S do
			if not char.Parent or hum.Health <= 0 or (S.form ~= "fly" and os.clock() - S.start > Rules.TIME) then finish(player, S, true) end
			task.wait(0.2)
		end
	end)
end)

local function setAim(S, at)
	if point(at) then
		at = Rules.clampAim(S.base, at)
		S.aim = Rules.ground(at) or at
		S.char:SetAttribute("CannonAim", S.aim)
	end
end
Abilities:WaitForChild("CannonAim").OnServerEvent:Connect(function(player, at)
	local S = sessions[player]
	if S and S.form ~= "fly" then setAim(S, at) end
end)

local function launch(player, S) -- the hero is the cannonball
	S.form = "fly"
	S.char:SetAttribute("CannonForm", "fly")
	local _, _, _, from = Rules.barrel(S.base, S.aim)
	local to = S.aim + UP * math.max(2, S.root.Position.Y - S.base.Y)
	local time = Rules.arc(from, to)
	tell("launch", S.char, from, to, workspace:GetServerTimeNow() + Rules.LOAD, S.aim)
	task.wait(Rules.LOAD - 0.1)
	if sessions[player] ~= S then return end
	S.root.Anchored = false
	pcall(function() S.root:SetNetworkOwner(player) end) -- their own screen flies them
	task.wait(time + 0.1)
	if sessions[player] ~= S or S.hum.Health <= 0 then return end
	blast(S.aim, player, S.char, HERO)
	tell("slam", S.char, S.aim)
	finish(player, S)
end
Abilities:WaitForChild("CannonFire").OnServerEvent:Connect(function(player, what, at)
	local S = sessions[player]
	if not S or S.form == "fly" or S.hum.Health <= 0 then return end
	setAim(S, at)
	local now = os.clock()
	if what == "me" then
		if now - S.start > 0.5 then launch(player, S) end
		return
	end
	if S.ammo <= 0 or now - S.shotAt < Rules.GAP - 0.08 then return end
	S.shotAt = now
	S.ammo -= 1
	S.char:SetAttribute("CannonAmmo", S.ammo)
	local _, _, _, from = Rules.barrel(S.base, S.aim)
	shell(player, S.char, S.char, from, S.aim, nil, function() -- a bullseye
		if sessions[player] ~= S or S.form == "fly" or S.won >= Rules.BONUS then return false end
		S.won += 1
		S.ammo += 1
		S.char:SetAttribute("CannonAmmo", S.ammo)
		return true
	end)
end)
Abilities:WaitForChild("CannonStop").OnServerEvent:Connect(function(player)
	local S = sessions[player]
	if S and S.form ~= "fly" then finish(player, S, true) end
end)
Players.PlayerRemoving:Connect(function(p)
	if sessions[p] then finish(p, sessions[p]) end
	readyAt[p] = nil
end)

_G.CocoAPI = _G.CocoAPI or {}
_G.CocoAPI.shell = shell -- the pomegranate's shadow clone has a cannon too
print("CannonHandler loaded!")
