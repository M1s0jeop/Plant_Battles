-- PlantLife: lets the garden plants live on this screen. Leaves and fruits (tag "PlantSway", from PlantVisuals) swing a little in the wind around the place
-- where they are held (attribute Hinge, in parts of the piece's size), and rainbow plants (tag "PlantRainbow") run through all colours.
-- Only what is near moves, and less often on slow devices (Perf). The server's plants stay where they are.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Tags = game:GetService("CollectionService")
local Perf = require(RS:WaitForChild("Perf"))

local NEAR, MOST, STEP = 75, 220, 1 / 24
local moving = {} -- [part] = { base, hinge, force, phase, link }

local function hinge(p) return p.CFrame * ((p:GetAttribute("Hinge") or Vector3.zero) * p.Size) end
local function start(p)
	local m = { base = p.CFrame, at = hinge(p), force = (p:GetAttribute("Sway") or 1) * 0.07 }
	m.phase = m.at.X * 0.35 + m.at.Z * 0.27 + m.at.Y * 0.4 -- the wind goes over the garden like a wave
	m.link = p:GetPropertyChangedSignal("Size"):Connect(function() m.fresh = true end) -- the plant grew, the server put the piece somewhere else
	moving[p] = m
end
local function stop(p)
	local m = moving[p]
	moving[p] = nil
	m.link:Disconnect()
	if p.Parent and not m.fresh then p.CFrame = m.base end
end

local function look() -- which pieces are near enough
	local eye, list = workspace.CurrentCamera.CFrame.Position, {}
	local far = NEAR * Perf.far
	for _, p in ipairs(Tags:GetTagged("PlantSway")) do
		if p:IsDescendantOf(workspace) then
			local d = ((moving[p] and moving[p].base or p.CFrame).Position - eye).Magnitude
			if d < far then list[#list + 1] = { p, d } end
		end
	end
	local most = math.floor(MOST * Perf.f)
	if #list > most then table.sort(list, function(a, b) return a[2] < b[2] end) end
	local keep = {}
	for i = 1, math.min(#list, most) do keep[list[i][1]] = true end
	for p in pairs(moving) do if not keep[p] then stop(p) end end
	for p in pairs(keep) do if not moving[p] then start(p) end end
end

local wait, search = 0, 0
local parts, out = {}, {}
RunService.PreRender:Connect(function(dt)
	wait += dt
	search += dt
	if search > 0.6 then search = 0 look() end
	if wait < STEP / Perf.far or not next(moving) then return end
	wait = 0
	table.clear(parts)
	table.clear(out)
	local t, n = os.clock(), 0
	local gust = 0.65 + 0.35 * math.sin(t * 0.37)
	for p, m in pairs(moving) do
		if m.fresh then m.fresh, m.base, m.at = nil, p.CFrame, hinge(p) end
		local a, f = t * 1.7 - m.phase, m.force * gust
		n += 1
		parts[n] = p
		out[n] = CFrame.new(m.at) * CFrame.Angles(math.sin(a) * f, 0, math.sin(a * 0.73 + 1) * f) * CFrame.new(-m.at) * m.base
	end
	workspace:BulkMoveTo(parts, out, Enum.BulkMoveMode.FireCFrameChanged)
end)

while true do
	task.wait(0.12)
	local list = Tags:GetTagged("PlantRainbow")
	if list[1] then
		local eye, t = workspace.CurrentCamera.CFrame.Position, os.clock() * 0.14
		for _, p in ipairs(list) do
			if p:IsDescendantOf(workspace) and (p.Position - eye).Magnitude < 130 then p.Color = Color3.fromHSV((t + (p:GetAttribute("N") or 0) * 0.13) % 1, 0.62, 1) end
		end
	end
end
