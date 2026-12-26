-- RollingMelonHandler: Melon Rodeo (the ability id is still rolling_melon). A giant melon swells up under your feet and you ride on top of it.
--   * It is heavy: slow to start, slow to turn. It grows while it rolls, and whoever gets under it is flat as a pancake for a moment.
--   * Jump: high up into the air. The melon stays there for a few seconds: come down on it with the Watermelon Slam and it bursts, much harder.
--   * The key again: you kick it away. It rolls on, flattens and bursts at the first wall.
--   * After eight seconds it bursts under you.
-- The player's own screen moves the rider (RollingMelonClient). A melon without a rider is calculated here and on every screen the same way
-- (KiwiRules.step). The numbers are in MelonRules, the look in MelonMoves.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("MelonRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Ball = require(RS:WaitForChild("KiwiRules"))
local Combat = require(script.Parent:WaitForChild("MelonCombat"))
local Abilities = RS:WaitForChild("Abilities")
local Stop = Abilities:WaitForChild("RollingMelonStop")
local V3 = Vector3.new
local FLAT, UP = V3(1, 0, 1), V3(0, 1, 0)

local rides, loose, ready = {}, {}, {} -- [player] = the ride; the melons without a rider; [player]
local lastId = 0

local function foot(char, root)
	local h = char:FindFirstChildOfClass("Humanoid")
	return (h and h.HipHeight or 2) + root.Size.Y / 2
end
local function under(pos, r, e) -- does the melon touch this body?
	local d = e.root.Position - pos
	local wide, tall = math.max(e.root.Size.X, e.root.Size.Z) / 2, e.root.Size.Y / 2 + e.hum.HipHeight
	return (d * FLAT).Magnitude < r * 0.92 + wide and math.abs(d.Y) < r + tall
end
local function burst(L, smash)
	if L.over then return end
	L.over = true
	loose[L] = nil
	local pos, size = L.S.pos, L.size
	if not L.mute then Combat.tell("burst", L.id, pos, L.S.r, size, smash or false, L.shadow or false) end
	local reach = smash and Rules.SMASH_RADIUS or Rules.burstRadius(size)
	local amount = (smash and Rules.SMASH_DAMAGE or Rules.burstDamage(size)) * L.power * Up.dmg(L.owner, "rolling_melon")
	for _, e in ipairs(Combat.targets(L.owner, L.char)) do
		if (e.root.Position - pos).Magnitude <= reach + 1 and Combat.hurt(e, L.owner, amount) then Combat.up(e, Combat.away(pos, e), smash and Rules.SMASH_UP or Rules.BURST_UP) end
	end
end
-- o: owner, char (whose melon it is on the screens), pos, vel, r, size (0 to 1), kind ("jump", "fall", "kick"), shadow
local function free(o)
	lastId += 1
	local L = { id = lastId, owner = o.owner, char = o.owner.Character, S = { pos = o.pos, vel = o.vel, r = o.r }, size = o.size, kind = o.kind, shadow = o.shadow, power = o.shadow and 0.5 or 1, t = 0 }
	L.fuse = o.kind == "kick" and Rules.KICK_TIME or o.kind == "fall" and Rules.DROP_TIME or Rules.WAIT_TIME
	loose[L] = true
	Combat.tell("roll", L.id, o.char, o.pos, o.vel, o.r, o.kind, o.shadow or false)
	return L
end
_G.MelonAPI = _G.MelonAPI or {}
_G.MelonAPI.kick = function(owner, body, root, dir) -- the pomegranate's shadow clone only kicks one
	local r = Rules.radius(1)
	free({ owner = owner, char = body, pos = root.Position + dir * (r + 1) + UP * (r - 2.5), vel = dir * Rules.KICK_SPEED * 0.8, r = r, size = 0, kind = "kick", shadow = true })
end
_G.MelonAPI.smash = function(owner, pos) -- a slam came down here
	for L in pairs(loose) do
		if L.owner == owner and not L.shadow and L.kind ~= "kick" and ((pos - L.S.pos) * FLAT).Magnitude < L.S.r + Rules.SMASH_REACH and math.abs(pos.Y - L.S.pos.Y) < L.S.r + 8 then burst(L, true) end
	end
end

local function finish(player, kind, pos, vel)
	local R = rides[player]
	if not R then return end
	rides[player] = nil
	ready[player] = os.clock() + Rules.RIDE_COOLDOWN * Up.cd(player, "rolling_melon")
	R.died:Disconnect()
	if R.char.Parent then R.char:SetAttribute("MelonRide", nil) end
	local t = os.clock() - R.born
	if not R.mid then Combat.tell("off", R.char, "gone") return end
	if not Combat.vector(pos) or (pos - R.mid).Magnitude > 25 then pos = R.mid end
	if not Combat.vector(vel) then vel = Vector3.zero end
	local size, r = Rules.size(t), Rules.radius(t)
	if kind == "burst" then
		Combat.tellOthers(player, "off", R.char, "burst", pos, Vector3.zero, size)
		local L = { owner = player, char = R.char, S = { pos = pos, r = r }, size = size, power = 1, mute = true } -- everybody has drawn it already
		burst(L)
		return
	end
	local most = kind == "kick" and Rules.KICK_SPEED + 5 or 45
	if vel.Magnitude > most then vel = vel.Unit * most end
	free({ owner = player, char = R.char, pos = pos, vel = vel, r = r, size = size, kind = kind })
end

Abilities:WaitForChild("RollingMelonStart").OnServerEvent:Connect(function(player)
	local char = player.Character
	local root, hum = char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or rides[player] then return end
	if os.clock() < (ready[player] or 0) - 0.3 or Combat.busy(char, root) then Stop:FireClient(player) return end
	local R = { char = char, root = root, hum = hum, born = os.clock(), last = root.Position, speed = 0 }
	rides[player] = R
	R.died = hum.Died:Once(function() finish(player, "fall") end)
	char:SetAttribute("MelonRide", true)
	Combat.tellOthers(player, "ride", char)
end)
Stop.OnServerEvent:Connect(function(player, kind, pos, vel)
	if kind == "jump" or kind == "kick" or kind == "burst" or kind == "fall" then finish(player, kind, pos, vel) end
end)
Players.PlayerRemoving:Connect(function(player)
	if rides[player] then rides[player].died:Disconnect() Combat.tell("off", rides[player].char, "gone") end
	rides[player], ready[player] = nil, nil
	for L in pairs(loose) do if L.owner == player then L.over = true loose[L] = nil end end
end)

local wait = 0
RunService.Heartbeat:Connect(function(dt)
	for L in pairs(loose) do
		L.t += dt
		local left = math.min(dt, 0.1)
		while left > 0 and not L.over do
			local at, n, power = Ball.step(L.S, math.min(left, 1 / 60))
			left -= 1 / 60
			if L.kind == "kick" and at and n.Y < 0.6 and power > 20 and L.t > 0.12 then burst(L) end
		end
		if not L.over and L.t >= L.fuse then burst(L) end
	end
	wait += dt
	if wait < 0.05 then return end
	local pass = wait
	wait = 0
	for player, R in pairs(rides) do
		if not R.char.Parent or not R.root.Parent then finish(player, "gone") continue end
		local t = os.clock() - R.born
		if t > Rules.RIDE_TIME + 1.2 then finish(player, "burst") Stop:FireClient(player) continue end -- their screen should have done it
		local r = Rules.radius(t)
		R.mid = R.root.Position - UP * (foot(R.char, R.root) + r - 0.12)
		R.speed += (((R.root.Position - R.last) * FLAT).Magnitude / pass - R.speed) * 0.5
		R.last = R.root.Position
		if t > Rules.RISE and R.speed > Rules.ROLL_MIN_SPEED then
			for _, e in ipairs(Combat.targets(player, R.char)) do
				if under(R.mid, r, e) and Combat.flatten(e, player, Rules.rollDamage(Rules.size(t)) * Up.dmg(player, "rolling_melon")) then Combat.tell("juicy", R.char) end
			end
		end
	end
	for L in pairs(loose) do
		if L.kind == "kick" and (L.S.vel * FLAT).Magnitude > Rules.ROLL_MIN_SPEED then
			for _, e in ipairs(Combat.targets(L.owner, L.char)) do
				if under(L.S.pos, L.S.r, e) then Combat.flatten(e, L.owner, math.floor(Rules.rollDamage(L.size) * L.power) * Up.dmg(L.owner, "rolling_melon"), L.shadow) end
			end
		end
	end
end)
