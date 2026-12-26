-- PuffMineHandler: a mushroom mine that slowly swells; the bigger it is, the wider it notices enemies and the wider it bursts.
-- It bursts when an enemy comes near, or when anybody (you too) damages it. On bursting:
--   * enemies around it are hurt, marked with a red outline (also through invisibility) and their picture turns;
--   * a cloud of spores drifts away in a random direction for four seconds and does the same, a little weaker, to whoever it meets.
-- Only the rules are here (numbers in MushRules); the server gives the mine a body that can be hit, every screen draws it (MushMoves).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local CollectionService = game:GetService("CollectionService")
local Rules = require(RS:WaitForChild("MushRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Combat = require(script.Parent:WaitForChild("TomatoCombat"))
local Abilities = RS:WaitForChild("Abilities")
local PlacePuffMine, PuffMineDistort, MushFX = Abilities:WaitForChild("PlacePuffMine"), Abilities:WaitForChild("PuffMineDistort"), Abilities:WaitForChild("MushFX")
local MINE = Rules.MINE
local UP = Vector3.yAxis

local playerCharges = {} -- [player] = { charges, lastRegen }
local playerMines = {} -- [player] = { [mine] = true }

local function isAlly(a, b)
	if a == b or a.Neutral or b.Neutral then return a == b end
	return a.Team ~= nil and a.Team == b.Team
end
local function around(owner, pos, radius, skip, mines) -- the enemies there; mines: other mines too, so they set each other off
	local params, found, out = OverlapParams.new(), {}, {}
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { owner.Character, skip }
	for _, part in ipairs(workspace:GetPartBoundsInRadius(pos, radius, params)) do
		local e = Combat.victim(part, owner)
		if e and not found[e.model] then
			found[e.model] = true
			local p = Players:GetPlayerFromCharacter(e.model)
			if not (p and isAlly(owner, p)) and (mines or not e.model:GetAttribute("MineOwner")) then out[#out + 1] = e end
		end
	end
	return out
end
local function mark(character) -- seen through walls and through invisibility
	local old = character:FindFirstChild("PuffMineMark")
	if old then old:Destroy() end
	local h = Instance.new("Highlight")
	h.Name, h.FillColor, h.FillTransparency = "PuffMineMark", Color3.fromRGB(255, 30, 30), 0.55
	h.OutlineColor, h.OutlineTransparency, h.DepthMode = Color3.fromRGB(255, 20, 20), 0, Enum.HighlightDepthMode.AlwaysOnTop
	h.Adornee, h.Parent = character, character
	Debris:AddItem(h, MINE.mark)
	if character:GetAttribute("SporeHidden") then MushFX:FireAllClients("marked", character) end
end
local function strike(e, owner, damage, secs)
	if not Combat.hurt(e, owner, damage * Up.dmg(owner, "puff_mine")) or e.model:GetAttribute("MineOwner") then return end
	mark(e.model)
	local p = Players:GetPlayerFromCharacter(e.model)
	if p and p ~= owner then PuffMineDistort:FireClient(p, secs) end
end

local function drift(owner, from, radius, shadow) -- the cloud in the wind
	local a, far = math.random() * math.pi * 2, math.random(22, 34)
	local to = from + Vector3.new(math.cos(a) * far, 1.5, math.sin(a) * far)
	local reach = radius * 0.35 + 3
	MushFX:FireAllClients("mist", from, to, reach, MINE.mistTime, shadow)
	task.spawn(function()
		local start, last = os.clock(), {}
		while owner.Parent do
			local t = os.clock() - start
			if t > MINE.mistTime then return end
			for _, e in ipairs(around(owner, from:Lerp(to, t / MINE.mistTime) + UP * 2, reach)) do
				if t - (last[e.hum] or -9) >= 1 then
					last[e.hum] = t
					strike(e, owner, MINE.mist, MINE.dizzy)
				end
			end
			task.wait(0.1)
		end
	end)
end
local function pop(owner, mine, k, shadow)
	if not mine.Parent then return end
	local pos = mine:GetAttribute("At")
	local radius = (shadow and MINE.shadowBlast or Rules.blast(k)) * Up.sp(owner, "puff_mine")
	mine.Parent = nil
	MushFX:FireAllClients("boom", pos, radius, k, shadow)
	for _, e in ipairs(around(owner, pos + UP, radius, mine, true)) do strike(e, owner, MINE.damage, shadow and 3.5 or MINE.dizzy) end
	if not shadow then drift(owner, pos + UP, radius, shadow) end
	mine:Destroy()
end

local function place(owner, ground, shadow)
	local mine = Instance.new("Model")
	mine.Name = "PuffMine_" .. owner.Name
	local function part(name, shape, size, cf)
		local p = Instance.new("Part")
		p.Name, p.Shape, p.Size, p.CFrame, p.Transparency, p.Anchored, p.CanCollide, p.CastShadow = name, shape, size, cf, 1, true, false, false
		p.Parent = mine
		return p
	end
	local stalk = part("Stalk", Enum.PartType.Cylinder, Vector3.new(1.4, 1.4, 1.4), CFrame.new(ground + UP * 0.7) * CFrame.Angles(0, 0, math.rad(90)))
	local cap = part("Cap", Enum.PartType.Ball, Vector3.new(2.2, 2.2, 2.2), CFrame.new(ground + UP * 1.6))
	mine.PrimaryPart = stalk
	local hum = Instance.new("Humanoid") -- so that every ability and weapon can hit it
	hum.MaxHealth, hum.Health, hum.BreakJointsOnDeath = MINE.health, MINE.health, false
	hum.DisplayDistanceType, hum.EvaluateStateMachine = Enum.HumanoidDisplayDistanceType.None, false
	hum.Parent = mine
	local born = workspace:GetServerTimeNow()
	mine:SetAttribute("At", ground)
	mine:SetAttribute("Born", born)
	mine:SetAttribute("MineOwner", owner.UserId)
	mine:SetAttribute("Shadow", shadow or nil)
	mine.Parent = workspace
	CollectionService:AddTag(mine, "PuffMine")
	local function swell() return Rules.swell(workspace:GetServerTimeNow() - born) end
	hum.HealthChanged:Connect(function(health)
		if health < MINE.health then pop(owner, mine, swell(), shadow) end
	end)
	task.spawn(function()
		local sized = 0
		while mine.Parent do
			task.wait(0.1)
			if not mine.Parent then return end
			local k = swell()
			if k - sized > 0.05 or (k >= 1 and sized < 1) then -- the body for hits grows with it
				sized = k
				local s = 1 + 1.5 * k
				stalk.Size, stalk.CFrame = Vector3.one * 1.4 * s, CFrame.new(ground + UP * 0.7 * s) * CFrame.Angles(0, 0, math.rad(90))
				cap.Size, cap.CFrame = Vector3.one * 2.2 * s, CFrame.new(ground + UP * 1.4 * s)
			end
			if shadow and workspace:GetServerTimeNow() - born > MINE.shadowLife then mine:Destroy() return end
			if #around(owner, ground, shadow and MINE.shadowTrigger or Rules.trigger(k), mine) > 0 then pop(owner, mine, k, shadow) return end
		end
	end)
	return mine
end
_G.MushAPI = _G.MushAPI or {}
_G.MushAPI.mine = place -- for the pomegranate's shadow clone

local function chargesOf(player) -- one more every ten seconds, three at most
	local c, now = playerCharges[player], tick()
	local wait = MINE.recharge * Up.cd(player, "puff_mine")
	if not c then
		c = { charges = MINE.charges, lastRegen = now }
		playerCharges[player] = c
	end
	while c.charges < MINE.charges and now - c.lastRegen >= wait do
		c.charges += 1
		c.lastRegen += wait
	end
	if c.charges == MINE.charges then c.lastRegen = now end
	return c
end
PlacePuffMine.OnServerEvent:Connect(function(player, target)
	if not Combat.vector(target) then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or (target - root.Position).Magnitude > MINE.reach + 5 then return end
	local c = chargesOf(player)
	if c.charges <= 0 then return end
	local rp = RaycastParams.new()
	rp.FilterType, rp.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { char }
	local hit = workspace:Raycast(target + UP * 5, UP * -30, rp)
	for _ = 1, 4 do -- never on somebody's head
		local m = hit and hit.Instance:FindFirstAncestorOfClass("Model")
		if not (m and m:FindFirstChildOfClass("Humanoid")) then break end
		rp:AddToFilter(m)
		hit = workspace:Raycast(target + UP * 5, UP * -30, rp)
	end
	c.charges -= 1

	local mines, count, oldest = playerMines[player] or {}, 0, nil
	playerMines[player] = mines
	for m in pairs(mines) do
		if m.Parent then
			count += 1
			if not oldest or m:GetAttribute("Born") < oldest:GetAttribute("Born") then oldest = m end
		else mines[m] = nil end
	end
	if count >= MINE.most then
		mines[oldest] = nil
		pop(player, oldest, 1, false)
	end
	local ground = hit and hit.Position or target
	MushFX:FireAllClients("sow", char, ground, false)
	mines[place(player, ground, false)] = true
end)
Players.PlayerRemoving:Connect(function(p)
	playerCharges[p] = nil
	for m in pairs(playerMines[p] or {}) do if m.Parent then m:Destroy() end end
	playerMines[p] = nil
end)
print("PuffMineHandler loaded!")
