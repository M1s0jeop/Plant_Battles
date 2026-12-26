-- MapBreaker: trees, rocks, cacti, crystals and giant mushrooms can be smashed. They are only hidden and grow back after a while.
-- M.smash(part) gives back what it was: { kind, at, size, color, parts }, or nil if it is not something that breaks. The screens draw it (NutMoves).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Rules = require(RS:WaitForChild("NutRules"))
local M = {}
local FLAT = Vector3.new(1, 0, 1)
local world = workspace:WaitForChild("Map"):WaitForChild("WorldGeometry")
local groups -- [part] = { main, parts }: a trunk and its leaves belong together

local STANDS = { trunk = true, trunkTwist = true, palmTrunk = true, mushStem = true }
local ON_TOP = { canopyA = "trunk", canopyB = "trunk", canopyC = "trunk", palmLeaves = "palmTrunk", pine = "trunk", pineSnow = "trunk", mushCap = "mushStem", mushSpots = "mushStem" }
local function build() -- the leaves are separate parts: they belong to the nearest trunk
	groups = {}
	local cells = {}
	local function key(p, x, z) return math.floor(p.X / 12) + x .. "," .. math.floor(p.Z / 12) + z end
	for _, p in ipairs(world:GetDescendants()) do
		if p:IsA("BasePart") and STANDS[p.Name] then
			local k = key(p.Position, 0, 0)
			cells[k] = cells[k] or {}
			table.insert(cells[k], p)
			groups[p] = { main = p, parts = { p } }
		end
	end
	for _, t in ipairs(world:GetDescendants()) do
		local on = t:IsA("BasePart") and ON_TOP[t.Name]
		if on then
			local best, near = nil, 9
			for x = -1, 1 do for z = -1, 1 do
				for _, p in ipairs(cells[key(t.Position, x, z)] or {}) do
					local d = ((p.Position - t.Position) * FLAT).Magnitude
					if d < near and (on == "mushStem") == (p.Name == "mushStem") and p.Position.Y < t.Position.Y + 1 then best, near = p, d end
				end
			end end
			if best then
				table.insert(groups[best].parts, t)
				groups[t] = groups[best]
			end
		end
	end
end
task.spawn(build)

local function free(G) -- nobody stands where it wants to grow
	local reach = math.max(G.main.Size.X, G.main.Size.Z) / 2 + 3
	local function there(m)
		local r = m and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart)
		return r and ((r.Position - G.main.Position) * FLAT).Magnitude < reach and math.abs(r.Position.Y - G.main.Position.Y) < G.main.Size.Y / 2 + 6
	end
	for _, p in ipairs(Players:GetPlayers()) do if there(p.Character) then return false end end
	local mobs = workspace.Map:FindFirstChild("ActiveMobs")
	for _, m in ipairs(mobs and mobs:GetChildren() or {}) do if m:IsA("Model") and there(m) then return false end end
	return true
end
function M.smash(part)
	local kind = Rules.kind(part)
	if not kind then return nil end
	if not groups then build() end
	local G = groups[part] or { main = part, parts = { part } }
	if G.was then return nil end
	groups[part] = G
	G.was = {}
	for _, p in ipairs(G.parts) do
		G.was[p] = { p.Transparency, p.CanCollide, p.CanQuery, p.CanTouch }
		p:SetAttribute("NutBroken", true)
		p.Transparency, p.CanCollide, p.CanQuery, p.CanTouch = 1, false, false, false
	end
	task.delay(Rules.CHUNK.regrow, function()
		for _ = 1, 20 do if free(G) then break end task.wait(2) end
		RS.Abilities.NutFX:FireAllClients("regrow", G.parts)
		task.wait(0.8)
		for p, w in pairs(G.was) do
			p.Transparency, p.CanCollide, p.CanQuery, p.CanTouch = w[1], w[2], w[3], w[4]
			p:SetAttribute("NutBroken", nil)
		end
		G.was = nil
	end)
	return { kind = kind, at = G.main.Position, size = G.main.Size, color = G.main.Color, parts = G.parts }
end
return M
