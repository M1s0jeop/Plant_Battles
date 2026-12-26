-- ThornSlashHandler: the rose blade. Up to three charges that fill up by themselves (faster with every enemy hit) and can be used in quick succession:
-- a cut, a cut back, and the finisher: a spin, a dash and a second spin that throws everybody around you up.
-- Only the rules are here (numbers in RoseRules); every screen draws it (RoseMoves, through RoseFX). The player's own screen moves the hero.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Rules = require(RS:WaitForChild("RoseRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Combat = require(script.Parent:WaitForChild("RoseCombat"))
local ThornSlash = RS:WaitForChild("Abilities"):WaitForChild("ThornSlash")
local S = Rules.SLASH
local FLAT = Vector3.new(1, 0, 1)
local states = {} -- [player] = { n charges, since: when the one that is filling up began, step, till: how long the combo waits, ready, seq }

local function stateOf(player)
	local st = states[player]
	if not st then st = { n = S.charges, since = 0, step = 1, till = 0, ready = 0, seq = 0 } states[player] = st end
	st.recharge, st.back = S.recharge * Up.cd(player, "thorn_slash"), S.back * Up.sp(player, "thorn_slash")
	return st
end
local function fill(st, now)
	while st.n < S.charges and now - st.since >= st.recharge do st.n += 1 st.since += st.recharge end
end
local function sync(player, st, step, hits) -- the player's own screen counts along; this puts it right
	local now = os.clock()
	fill(st, now)
	ThornSlash:FireClient(player, st.seq, st.n, st.n < S.charges and st.recharge - (now - st.since) or 0, st.step, math.max(0, st.till - now), step, hits)
end
local function sooner(st, hits) st.since -= st.back * hits end
function Combat.charge(player, count)
	local st = stateOf(player)
	fill(st, os.clock())
	st.n = math.min(S.charges, st.n + count)
	sync(player, st, "gift")
end

local function cutHits(player, char, pos, dir, damage) -- in front
	local models = {}
	for _, e in ipairs(Combat.targets(player, char)) do
		local d = e.root.Position - pos
		local far = (d * FLAT).Magnitude - math.max(0, (math.min(e.root.Size.X, e.root.Size.Z) - 2) / 2)
		if far <= S.reach and math.abs(d.Y) <= S.high and (far <= S.near or Rules.flat(d):Dot(dir) >= S.cone) and Combat.hurt(e, player, damage * Up.dmg(player, "thorn_slash")) then models[#models + 1] = e.model end
	end
	return models
end
local function spinHits(player, char, pos, damage, throw, dir) -- all around
	local models = {}
	for _, e in ipairs(Combat.round(player, char, pos, S.radius, S.spinHigh)) do
		if Combat.hurt(e, player, damage * Up.dmg(player, "thorn_slash")) then
			models[#models + 1] = e.model
			if throw and not e.root.Anchored and not e.model:GetAttribute("IsBoss") then
				e.root.AssemblyLinearVelocity = Rules.flat(e.root.Position - pos, dir) * S.out + Vector3.new(0, S.up, 0)
			end
		end
	end
	return models
end
local function struck(models, kind, shadow) if #models > 0 then Combat.tell("struck", models, kind, shadow) end end

local function second(player, st) -- the second spin, where the dash has ended
	local F = st.finish
	if not F then return end
	st.finish = nil
	local char, root = Combat.living(player)
	if char ~= F.char then return end
	local models = spinHits(player, char, root.Position, S.spin[2], true, F.dir)
	struck(models, "spin2")
	sooner(st, #models)
	sync(player, st, 4, #models)
end
ThornSlash.OnServerEvent:Connect(function(player, dir, what, seq, wanted)
	local st = stateOf(player)
	if what == "PostDash" then return second(player, st) end
	if not Combat.vector(dir) or type(seq) ~= "number" or seq ~= seq then return end
	st.seq = seq
	local now = os.clock()
	local char, root = Combat.living(player)
	fill(st, now + 0.15) -- a little patience with the way through the net
	if not char or st.n < 1 or now < st.ready - 0.12 or st.finish or Combat.busy(char, root) then return sync(player, st) end
	if st.n == S.charges then st.since = now end
	st.n -= 1
	local step = now < st.till + 0.25 and wanted ~= 1 and st.step or 1
	st.ready = now + S.gap[step]
	dir = Rules.flat(dir)
	Combat.others(player, "slash", char, step, dir)
	if step < 3 then
		st.step, st.till = step + 1, now + S.window
		local models = cutHits(player, char, root.Position, dir, S.damage[step])
		struck(models, step)
		sooner(st, #models)
		sync(player, st, step, #models)
	else
		st.step, st.till = 1, 0
		local F = { char = char, dir = dir }
		st.finish = F
		local models = spinHits(player, char, root.Position, S.spin[1], false, dir)
		struck(models, "spin1")
		sooner(st, #models)
		sync(player, st, step, #models)
		task.delay(S.late, function() if st.finish == F then second(player, st) end end)
	end
end)
Players.PlayerRemoving:Connect(function(player) states[player] = nil end)

------------------------------------------------------------ the pomegranate's shadow clone cuts along, on the spot
_G.RoseAPI = _G.RoseAPI or {}
function _G.RoseAPI.cloneSlash(player, st, what) -- returns how the clone moves
	local char, root = player.Character, st.root
	local now = os.clock()
	local dir = Rules.flat(root.CFrame.LookVector)
	if what == "PostDash" then
		if not st.roseSpin then return nil end
		st.roseSpin = nil
		struck(spinHits(player, char, root.Position, S.spin[2], true, dir), "spin2", true)
		return "spin360"
	end
	if now < (st.roseReady or 0) - 0.1 then return nil end
	local step = now < (st.roseTill or 0) and st.roseStep or 1
	st.roseReady, st.roseStep, st.roseTill = now + S.gap[step], step % 3 + 1, step < 3 and now + S.window or 0
	Combat.tell("slash", st.model, step, dir, true)
	if step == 3 then
		st.roseSpin = true
		struck(spinHits(player, char, root.Position, S.spin[1], false, dir), "spin1", true)
		return "spin360"
	end
	struck(cutHits(player, char, root.Position, dir, S.damage[step]), step, true)
	return "slash"
end
