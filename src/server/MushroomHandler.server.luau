-- MushroomHandler: a ring of spores around the spot where you stand (Akali W style). Inside the ring (not in the hole in the middle) the
-- caster is invisible (but can still take damage) and faster, and enemies are poisoned bit by bit. Mushrooms on heads ripen faster in it.
-- Only the rules are here (numbers in MushRules); every screen draws it (MushMoves, through MushFX).
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("MushRules"))
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"))
local Combat = require(script.Parent:WaitForChild("TomatoCombat"))
local Abilities = RS:WaitForChild("Abilities")
local MushroomCloud, MushFX = Abilities:WaitForChild("MushroomCloud"), Abilities:WaitForChild("MushFX")
local CLOUD = Rules.CLOUD
local lastUsed, active = {}, {} -- [player]; active[player] = the middles of their clouds

local function inRing(pos, center)
	local d = ((pos - center) * Vector3.new(1, 0, 1)).Magnitude
	return d >= CLOUD.inner and d <= CLOUD.outer
end
local function setInvisible(char, invisible, store)
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then
			if invisible then
				if store[d] == nil then store[d] = d.Transparency end
				d.Transparency = 1
			elseif store[d] ~= nil then
				d.Transparency = store[d]
			end
		end
	end
	if not invisible then table.clear(store) end
	char:SetAttribute("SporeHidden", invisible or nil)
end
local function poison(owner, center, shadow) -- everybody inside, once
	local hit = {}
	for _, e in ipairs(Combat.targets(owner, owner.Character)) do
		if e.root.Name == "HumanoidRootPart" and inRing(e.root.Position, center) and Combat.hurt(e, owner, CLOUD.damage * Up.dmg(owner, "mushroom_cloud")) then hit[#hit + 1] = e.model end
	end
	if #hit > 0 then MushFX:FireAllClients("cough", hit, shadow) end
end

local function open(owner, body, root, secs, shadow)
	local id, center = Combat.id(), root.Position
	secs *= Up.sp(owner, "mushroom_cloud")
	active[owner] = active[owner] or {}
	active[owner][id] = center
	MushFX:FireAllClients("cloud", id, body, center, secs, shadow)
	local store, hidden, origWS, acc, t = {}, false, nil, 0, 0
	local hum = body:FindFirstChildOfClass("Humanoid")
	local nameShown = hum and hum.DisplayDistanceType
	local conn
	local function show()
		hidden = false
		setInvisible(body, false, store)
		if hum then
			hum.DisplayDistanceType = nameShown
			if origWS then hum.WalkSpeed = origWS end
		end
		MushFX:FireAllClients("veil", body, false, shadow)
	end
	conn = RunService.Heartbeat:Connect(function(dt)
		t += dt
		if t > secs or not owner.Parent or not body.Parent or not root.Parent or (not shadow and (not hum or hum.Health <= 0)) then
			conn:Disconnect()
			if active[owner] then active[owner][id] = nil end
			if hidden then show() end
			if t <= secs then MushFX:FireAllClients("cloudEnd", id) end
			return
		end
		if not shadow then
			local inside = inRing(root.Position, center)
			if inside and not hidden then
				hidden = true
				setInvisible(body, true, store)
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				origWS = origWS or hum.WalkSpeed
				hum.WalkSpeed = CLOUD.speed
				MushFX:FireAllClients("veil", body, true, shadow)
			elseif hidden and not inside then show() end
		end
		acc += dt
		if acc >= CLOUD.every then
			acc -= CLOUD.every
			poison(owner, center, shadow)
		end
	end)
end
_G.MushAPI = _G.MushAPI or {}
_G.MushAPI.cloud = open -- for the pomegranate's shadow clone
_G.MushAPI.inCloud = function(owner, pos)
	for _, center in pairs(active[owner] or {}) do if inRing(pos, center) then return true end end
	return false
end

MushroomCloud.OnServerEvent:Connect(function(player)
	local now = os.clock()
	if now - (lastUsed[player] or -99) < CLOUD.cooldown * Up.cd(player, "mushroom_cloud") - 0.1 then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end
	lastUsed[player] = now
	open(player, char, root, CLOUD.time, false)
end)
game:GetService("Players").PlayerRemoving:Connect(function(player) lastUsed[player], active[player] = nil, nil end)
print("MushroomHandler loaded!")
