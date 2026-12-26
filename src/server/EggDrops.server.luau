-- EggDrops: weapon eggs out in the world. A boss drops one, and every few minutes a big one floats down on Heartbloom Island.
-- Touch it and you carry it on your back. It is only yours once you have brought it to your own garden. Until then everybody sees roughly
-- where you are, and if you are beaten it lies there for the next one. The numbers are in WeaponRules (World, Drops), the looks in EggClient.
-- What everybody can read: Map.WeaponEggs has one Configuration per egg with the attributes
--   Kind, State ("Sky", "Ground", "Carried"), At (carried: only roughly), From (where it jumped out), Since, Ends (server time), Holder (UserId), Big
-- _G.BossEgg(boss, position), _G.SkyEgg(), attribute CarryEgg on whoever carries one

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Rules = require(RS:WaitForChild("WeaponRules"))
local Bloom = require(RS:WaitForChild("Bloom"))
while not _G.Bloom do task.wait() end
local B = _G.Bloom
local W = Rules.World
local V3 = Vector3.new
local map = workspace:WaitForChild("Map")
local rng = Random.new()

local folder = Instance.new("Folder")
folder.Name = "WeaponEggs"
folder.Parent = map

local eggs = {} -- what is out there: { conf, kind, state, at, ready, plr, safe, rough }
local function now() return workspace:GetServerTimeNow() end
local function tell(what, e, plr, at) B.event:FireAllClients("Egg", what, e.kind, plr and plr.DisplayName, plr and plr.UserId, at) end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { map:WaitForChild("WorldGeometry"), map:WaitForChild("Gardens") }
local function floor(p) -- where an egg can lie below p; nil over lava and nothing
	local hit = workspace:Raycast(p + V3(0, 2, 0), V3(0, -120, 0), params)
	if not hit or hit.Instance.Name == "lavaPool" then return end
	return V3(p.X, Bloom.inHome(p) and hit.Position.Y or math.max(hit.Position.Y, B.waterLevel()), p.Z)
end

local function set(e, state, at, seconds, more)
	e.state, e.at = state, at
	local c = e.conf
	for k, v in pairs({ From = false, Holder = false }) do if not more or more[k] == nil then c:SetAttribute(k, nil) end end
	for k, v in pairs(more or {}) do c:SetAttribute(k, v) end
	c:SetAttribute("At", at)
	c:SetAttribute("Since", now())
	c:SetAttribute("Ends", seconds and now() + seconds or nil)
	c:SetAttribute("State", state)
end
local function new(kind)
	local c = Instance.new("Configuration")
	c.Name = "Egg"
	c:SetAttribute("Kind", kind)
	local e = { conf = c, kind = kind }
	eggs[#eggs + 1] = e
	return e
end
local function remove(e)
	table.remove(eggs, table.find(eggs, e))
	e.conf:Destroy()
end
local function lay(e, at, from)
	e.ready = os.clock() + 1.3 -- it jumps out first
	set(e, "Ground", at, W.life, { From = from })
end

function _G.BossEgg(boss, at)
	local kind = Rules.pick(Rules.Drops.boss[boss] or Rules.Drops.boss.Ice)
	local e = new(kind)
	lay(e, floor(at) or at, at + V3(0, 7, 0))
	e.conf.Parent = folder
	tell("boss", e, nil, at)
end
function _G.SkyEgg(kind)
	if #Players:GetPlayers() == 0 then return end
	for _, e in ipairs(eggs) do if e.state == "Sky" then return end end
	local a, S = rng:NextNumber() * math.pi * 2, W.sky
	local p = Bloom.HEART + V3(math.cos(a) * S.radius, 6, math.sin(a) * S.radius)
	local at = floor(p) or p - V3(0, 6, 0)
	local e = new(kind or Rules.pick(Rules.Drops.sky))
	e.conf:SetAttribute("Big", true)
	set(e, "Sky", at, S.fall)
	e.conf.Parent = folder
	tell("sky", e, nil, at)
end

local function take(e, plr)
	e.plr, e.safe, e.rough = plr, e.at, 0
	plr:SetAttribute("CarryEgg", e.kind)
	set(e, "Carried", e.at, nil, { Holder = plr.UserId })
	tell("taken", e, plr, e.at)
end
local function lose(e)
	local plr, at = e.plr, e.safe
	e.plr = nil
	plr:SetAttribute("CarryEgg", nil)
	lay(e, at, at + V3(0, 3, 0))
	tell("lost", e, plr, at)
end
local function home(plr, p) -- in the own garden, a little around the bed counts as well
	local _, bed = _G.GetPlayerGarden(plr)
	if not bed then return false end
	local d = bed.CFrame:PointToObjectSpace(p)
	return math.abs(d.X) < bed.Size.X / 2 + 3 and math.abs(d.Z) < bed.Size.Z / 2 + 3 and math.abs(d.Y) < 30
end

task.spawn(function()
	while true do
		task.wait(0.1)
		local list
		B.skyEgg = nil
		for i = #eggs, 1, -1 do
			local e = eggs[i]
			if e.state == "Carried" then
				local plr = e.plr
				local root = plr.Parent and B.rootOf(plr)
				if not root then lose(e) continue end -- beaten, gone, or left the game
				local at = root.Position
				e.safe = floor(at) or e.safe
				if _G.GetPlayerGarden and _G.WeaponData and _G.WeaponData(plr) and home(plr, at) then
					plr:SetAttribute("CarryEgg", nil)
					_G.AddEgg(plr, e.kind, at + V3(0, 2, 0))
					if _G.AddXP then _G.AddXP(plr, 40) end
					if _G.QuestSave then task.delay(1, _G.QuestSave, plr) end
					tell("home", e, plr, at)
					remove(e)
				elseif os.clock() > e.rough then
					e.rough = os.clock() + W.every
					local a, r = rng:NextNumber() * math.pi * 2, W.rough * math.sqrt(rng:NextNumber())
					e.conf:SetAttribute("At", at + V3(math.cos(a) * r, 0, math.sin(a) * r))
				end
			elseif now() >= e.conf:GetAttribute("Ends") then
				if e.state == "Sky" then
					lay(e, e.at)
					e.ready = os.clock() + 0.4
					tell("landed", e, nil, e.at)
				else
					tell("gone", e, nil, e.at)
					remove(e)
				end
			else
				if e.conf:GetAttribute("Big") then B.skyEgg = e.at end
				if e.state == "Ground" and os.clock() > e.ready then
					if not list then
						list = {}
						for _, plr in ipairs(Players:GetPlayers()) do
							local root = not plr:GetAttribute("CarryEgg") and not plr:GetAttribute("InScene") and B.rootOf(plr)
							if root then list[#list + 1] = { plr, root } end
						end
					end
					local best, near
					for _, p in ipairs(list) do
						local d = p[2].Position - e.at
						local flat = d.X * d.X + d.Z * d.Z
						if flat < W.reach ^ 2 and d.Y > -4 and d.Y < 9 and (not near or flat < near) and not p[1]:GetAttribute("CarryEgg") then best, near = p[1], flat end
					end
					if best then
						e.conf:SetAttribute("Big", nil)
						take(e, best)
					end
				end
			end
		end
	end
end)

if game:GetService("RunService"):IsStudio() then -- to try it out: folder attribute Test = "Sky", "Ice", "Void"
	folder:GetAttributeChangedSignal("Test"):Connect(function()
		local what = folder:GetAttribute("Test")
		if not what then return end
		folder:SetAttribute("Test", nil)
		local at = folder:GetAttribute("TestAt") or V3(0, 30, -20)
		if what == "Sky" then _G.SkyEgg(folder:GetAttribute("TestKind"))
		else _G.BossEgg(what, at) _G.DropNectar(at, 40) end
	end)
end
print("EggDrops loaded")
