-- CritterClient: moves the parts of the biome creatures and draws their tricks. The server only says what they are doing (attribute Act).

local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Critters = require(RS:WaitForChild("Critters"))
local assets = RS:WaitForChild("BasinAssets")
local map = workspace:WaitForChild("Map")
local active = map:WaitForChild("ActiveMobs")
local Event = RS:WaitForChild("Abilities"):WaitForChild("CritterFX")
while not _G.BloomFX do task.wait() end
local FX = _G.BloomFX
local rgb, V3, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, abs, clamp = math.sin, math.cos, math.abs, math.clamp
local ID = CFrame.identity
local FLAT = V3(1, 0, 1)
local SNOW, SAND, EMBER = rgb(236, 244, 252), rgb(214, 176, 106), rgb(255, 150, 60)

local rigs = {}
local function add(model)
	local kind = model:GetAttribute("Critter")
	if not kind then return end
	local def = Critters.KINDS[kind]
	local root, hum
	for _ = 1, 40 do -- its parts arrive one after another
		root, hum = model:FindFirstChild("HumanoidRootPart"), model:FindFirstChildOfClass("Humanoid")
		local all = root and hum
		for _, q in ipairs(def.pieces) do all = all and model:FindFirstChild(q[1]) end
		if all then break end
		task.wait(0.1)
		if not model.Parent then return end
	end
	if not root or not hum then return end
	local r = { model = model, kind = kind, def = def, root = root, hum = hum, j = {}, size = {}, seed = math.random() * 6, hurtAt = -9, last = hum.Health, extra = {} }
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") then r.j[d.Name] = d end
		if d:IsA("BasePart") then r.size[d.Name] = d.Size end
	end
	for _, q in ipairs(def.pieces) do if not r.j[q[1]] then return end end
	hum.HealthChanged:Connect(function(hp)
		if hp < r.last - 0.5 then
			r.hurtAt = os.clock()
			if hp > 0 then FX.puff(root.Position + V3(0, 0.8, 0), def.accent, 5, 3.4, 0.6) end
		end
		r.last = hp
	end)
	rigs[model] = r
end
for _, m in ipairs(active:GetChildren()) do task.spawn(add, m) end
active.ChildAdded:Connect(function(m) task.delay(0.05, add, m) end)
local function drop(r) for _, p in pairs(r.extra) do p:Destroy() end rigs[r.model] = nil end
active.ChildRemoved:Connect(function(m) if rigs[m] then drop(rigs[m]) end end)

local function part(r, name, make) -- pieces that only exist on this screen, made when first needed
	local p = r.extra[name]
	if not p then p = make() p.Parent = FX.folder r.extra[name] = p end
	return p
end
local function gone(r, name) local p = r.extra[name] if p then p:Destroy() r.extra[name] = nil end end
local function floorAt(r) -- the ground under it, or the water on top of that
	local p = r.root.Position
	return V3(p.X, math.max(p.Y - r.def.foot, map:GetAttribute("WaterLevel") or 19.5) + 0.3, p.Z)
end
local function warning(r, radius, k) -- a red ring that fills up until the hit comes
	local p = part(r, "warn", function() local q = FX.ghost(assets.zoneRing:Clone()) q.Material, q.Color = Enum.Material.Neon, rgb(255, 80, 66) return q end)
	local s = radius / 10 * (0.35 + 0.65 * clamp(k, 0, 1))
	p.Size = assets.zoneRing.Size * V3(s, 1, s)
	p.CFrame = CF(floorAt(r))
end
local function out(t, time) t = clamp(t / time, 0, 1) return 1 - (1 - t) ^ 3 end
local function pop(t, time) t = clamp(t / time, 0, 1) local c = 1.9 return 1 + (c + 1) * (t - 1) ^ 3 + c * (t - 1) ^ 2 end

------------------------------------------------------------ how each one moves: r rig, a act, t seconds in it, c clock, v speed
local POSE = {}
local function feet(r, c, v, rate, lift)
	local on = v > 1.5
	local s = sin(c * rate)
	r.j.FootL.Transform = on and CF(0, math.max(0, s) * lift, -cos(c * rate) * lift) or ID
	r.j.FootR.Transform = on and CF(0, math.max(0, -s) * lift, cos(c * rate) * lift) or ID
	return on and s or 0
end

function POSE.Thief(r, a, t, c, v)
	local s = feet(r, c, v, v > 14 and 17 or 11, 0.6)
	local body = CF(0, abs(s) * 0.4, 0) * A(v > 14 and -0.28 or 0, 0, s * 0.13)
	local head = A(sin(c * 2.3) * 0.05, sin(c * 1.1) * 0.25, -s * 0.12)
	if a == "Grab" then local k = sin(clamp(t / 0.35, 0, 1) * math.pi) body = CF(0, 0.2, -1.5 * k) * A(-0.7 * k, 0, 0)
	elseif a == "Pant" then local k = sin(c * 13) body = CF(0, -0.12 + k * 0.08, 0) * A(-0.3, 0, 0) head = A(0.35 + k * 0.12, 0, 0) end
	r.j.Body.Transform, r.j.Head.Transform = body, head
	r.j.Sack.Transform = A(s * 0.16, 0, -s * 0.2)
	local carry = r.model:GetAttribute("Carry") or 0
	if carry ~= r.carry then r.carry = carry r.model.Sack.Size = r.size.Sack * (0.62 + math.min(carry, 40) / 40 * 1.15) end
end

function POSE.Lurker(r, a, t, c, v)
	local y, lean, cap = 0, 0, CF(0, sin(c * 2) * 0.05, 0)
	local s = v > 1.5 and sin(c * 9) or 0
	if a == "Hide" then y = -2.62 * out(t, 0.5) cap = ID
	elseif a == "Pop" then y = -2.62 * (1 - pop(t, 0.32))
	elseif a == "Puff" then warning(r, 11, t / 0.8) cap = CF(sin(c * 46) * 0.1, -0.7 * out(t, 0.6), 0)
	elseif a == "Bite" then lean = -0.62 * sin(clamp(t / 0.42, 0, 1) * math.pi) end
	if a ~= "Puff" then gone(r, "warn") end
	r.j.Body.Transform = CF(0, y + abs(s) * 0.25, lean * 1.2) * A(lean, 0, s * 0.14)
	r.j.Cap.Transform = cap * A(0, 0, -s * 0.12)
	r.model.Eyes.LocalTransparencyModifier = y < -2 and 1 or 0
end

function POSE.Roller(r, a, t, c, v)
	local s = feet(r, c, v, 12, 0.5)
	local body, grow = CF(0, abs(s) * 0.2, 0) * A(0, 0, s * 0.2), 0
	if a == "Aim" then
		body = CF(sin(c * 50) * 0.08, 0, 0.5 * out(t, 0.4)) * A(0.35 * out(t, 0.4), 0, 0)
		local dir = r.model:GetAttribute("Dir") or r.root.CFrame.LookVector
		local line = part(r, "line", function()
			local p = FX.ghost(Instance.new("Part"))
			p.Material, p.Color, p.Transparency = Enum.Material.Neon, rgb(255, 80, 66), 0.55
			return p
		end)
		local long = 52 * out(t, 0.8)
		local from = floorAt(r)
		line.Size = V3(1.1, 0.14, long)
		line.CFrame = CFrame.lookAt(from, from + dir) * CF(0, 0, -long / 2 - 2)
	else
		gone(r, "line")
	end
	if a == "Roll" then
		grow = 0.45 + 0.75 * clamp(t / 0.7, 0, 1)
		body = CF(0, 0.4, 0) * A(-t * 15, 0, 0)
		if c > (r.dust or 0) then r.dust = c + 0.05 local b = FX.ball(1.3, SNOW, r.root.Position - V3(0, 1.8, 0)) FX.tween(b, 0.5, { Position = b.Position + V3(math.random(-20, 20) / 10, 2, math.random(-20, 20) / 10), Size = V3(0.1, 0.1, 0.1) }) end
	elseif a == "Skid" then grow = 1.2 * (1 - out(t, 0.4)) body = A(0.3 * (1 - out(t, 0.6)), 0, 0)
	elseif a == "Bonk" then body = CF(0, 0, -1.2 * sin(clamp(t / 0.4, 0, 1) * math.pi)) * A(-0.5 * sin(clamp(t / 0.4, 0, 1) * math.pi), 0, 0) end
	r.j.Body.Transform = body
	local ball = r.model.Ball
	ball.Transparency = grow > 0.05 and 0 or 1
	if grow > 0.05 then
		ball.Size = r.size.Ball * grow
		r.j.Ball.Transform = CF(0, 0.5, 0) * A(-t * 15, 0, 0)
	end
end

function POSE.Snapper(r, a, t, c, v)
	local down, open, lean, shake = 0, -0.25 + sin(c * 2.4) * 0.12, 0, 0
	if a == "Under" then
		down = 8.6
		if v > 3 and c > (r.dust or 0) then
			r.dust = c + 0.13
			local b = FX.ball(1.5, SAND, r.root.Position - V3(math.random(-12, 12) / 10, r.def.foot - 0.3, 0))
			FX.tween(b, 0.6, { Position = b.Position + V3(0, 1.8, 0), Size = V3(0.2, 0.2, 0.2) })
		end
	elseif a == "Rumble" then down = 8.6 - 1.5 * out(t, 0.8) shake = 0.22 warning(r, 7, t / 0.8)
	elseif a == "Dig" then down = 8.6 * out(t, 0.5) ^ 2 open = 0.5
	else
		if a == "Up" and r.was == "Rumble" then r.rose = c end
		down = 8.6 * (1 - pop(c - (r.rose or 0), 0.3))
		if a == "Snap" then local k = clamp(t / 0.34, 0, 1) open = k < 0.6 and -0.55 or 0.62 lean = k < 0.6 and 0.2 or -0.6 end
	end
	r.was = a
	if a ~= "Rumble" then gone(r, "warn") end
	r.j.Mound.Transform = CF(sin(c * 60) * shake, (a == "Under" and v > 3 and sin(c * 11) * 0.16 or 0) - 0.1, cos(c * 53) * shake)
	r.j.Stalk.Transform = CF(0, -down, 0) * A(lean + sin(c * 1.7) * 0.05, 0, sin(c * 1.3) * 0.08)
	r.j.JawF.Transform, r.j.JawB.Transform = A(open, 0, 0), A(open, 0, 0)
end

function POSE.Bog(r, a, t, c, v)
	local level = map:GetAttribute("WaterLevel") or 19.5
	local swim = math.max(0, level + 0.35 - r.root.Position.Y) -- floats up when the river rises
	local under = math.min(swim, level + 0.14 - r.root.Position.Y - 1.5) -- only the lily pad on the surface
	local y, tilt = swim, 0
	if a == "Float" then y = swim + (under - swim) * out(t, 0.8)
	elseif a == "Rise" then y = under + (swim - under) * pop(t, 0.45)
	elseif a == "Aim" then tilt = 0.34 * out(t, 0.4)
	elseif a == "Lick" then tilt = -0.2 * (1 - out(t, 0.6))
	elseif a == "Bite" then tilt = -0.7 * sin(clamp(t / 0.4, 0, 1) * math.pi) end
	r.j.Body.Transform = CF(0, y + (a == "Float" and 0 or sin(c * 2.2) * 0.1), 0) * A(tilt, 0, sin(c * 1.6) * 0.04)
	r.j.Stalk.Transform = A(sin(c * 2.6) * 0.14, sin(c * 1.4) * 0.3, 0)
	local hidden = a == "Float" and t > 0.5 and 1 or 0
	for _, n in ipairs({ "Stalk", "Lure", "Eyes" }) do r.model[n].LocalTransparencyModifier = hidden end
end

function POSE.Fuse(r, a, t, c, v)
	local s = feet(r, c, v, 15, 0.5)
	r.j.Body.Transform = CF(0, abs(s) * 0.45, 0) * A(v > 12 and -0.2 or 0, 0, s * 0.14)
	local k = 1
	if a == "Lit" then
		k = 1 + clamp(t / 1.3, 0, 1) * 0.3 + sin(t * (14 + t * 22)) * 0.07
		warning(r, 10.5, t / 1.3)
		r.model.Body.Color = sin(t * (14 + t * 22)) > 0 and rgb(255, 170, 120) or rgb(255, 255, 255)
		if c > (r.dust or 0) then r.dust = c + 0.06 local b = FX.ball(0.5, EMBER, r.model.Wick.Position, true) FX.tween(b, 0.35, { Position = b.Position + V3(math.random(-20, 20) / 10, 2.4, math.random(-20, 20) / 10), Size = V3(0.05, 0.05, 0.05) }) end
	else
		gone(r, "warn")
	end
	r.model.Body.Size = r.size.Body * k
	r.j.Wick.Transform = CF(0, (k - 1) * 1.5, 0) * A(sin(c * 9) * 0.12, c * 2, cos(c * 7) * 0.12)
	r.model.Wick.Size = r.size.Wick * (a == "Lit" and 1.5 or 0.85 + sin(c * 12) * 0.1)
end

local function farewell(r, a)
	r.over = true
	local pos = r.root.Position
	if a == "Dead" then
		FX.puff(pos, r.def.accent, 14, 8, 1.4)
		for _, p in ipairs(r.model:GetChildren()) do
			if p:IsA("BasePart") and p ~= r.root then TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = p.Size * 0.05, Transparency = 1 }):Play() end
		end
	else
		for _, p in ipairs(r.model:GetChildren()) do if p:IsA("BasePart") then p.Transparency = 1 end end
	end
	for k in pairs(r.extra) do gone(r, k) end
end

local beat = 0
RunService.PreSimulation:Connect(function()
	local c, now = os.clock(), workspace:GetServerTimeNow()
	beat += 1
	for model, r in pairs(rigs) do
		if not model.Parent then drop(r) continue end
		if r.over then continue end
		local every = FX.pace(r.root.Position, 100, 210) -- far away and behind you less often
		if every == 0 or beat % every ~= 0 then continue end
		local a = model:GetAttribute("Act")
		if a == "Dead" or a == "Gone" then farewell(r, a) continue end
		local v = (r.root.AssemblyLinearVelocity * FLAT).Magnitude
		local t = math.max(0, now - (model:GetAttribute("ActAt") or now))
		POSE[r.kind](r, a, t, c + r.seed, v)
		local first = r.def.pieces[r.kind == "Snapper" and 2 or 1][1]
		if a == "Dizzy" then
			r.j[first].Transform *= A(sin(c * 6) * 0.2, 0, cos(c * 6) * 0.2)
			for i = 1, 3 do
				local star = part(r, "star" .. i, function() return FX.ball(0.55, rgb(255, 222, 80), r.root.Position, true) end)
				local q = c * 5 + i * 2.09
				star.Position = r.root.Position + V3(cos(q) * 1.9, r.def.bar - 0.7, sin(q) * 1.9)
			end
		else
			if r.extra.star1 then for i = 1, 3 do gone(r, "star" .. i) end end
		end
		local hurt = 1 - (c - r.hurtAt) * 5
		if hurt > 0 then r.j[first].Transform *= A(hurt * 0.3, 0, sin(c * 50) * hurt * 0.12) end
	end
end)

------------------------------------------------------------ what the server tells everybody
local SHOW = {}
local flung, slow
function SHOW.Shove(v, hold)
	local root, hum = FX.me()
	if not root then return end
	hum:ChangeState(Enum.HumanoidStateType.Freefall)
	root.AssemblyLinearVelocity = v
	flung = { v = v * FLAT, till = os.clock() + hold }
end
function SHOW.Slow(seconds) slow = os.clock() + seconds end
function SHOW.Spores(at, radius)
	FX.ring(at, radius, rgb(214, 96, 176), 0.5, 0.2)
	for i = 1, 20 do
		local a, q = i * 2.4, math.sqrt(i / 20) * radius
		local b = FX.ball(1.5, i % 3 == 0 and rgb(250, 226, 170) or rgb(206, 92, 170), at + V3(0, 1, 0))
		b.Transparency = 0.15
		FX.tween(b, 0.9 + i % 4 * 0.12, { Position = at + V3(cos(a) * q, 1 + i % 5 * 0.9, sin(a) * q), Size = V3(2.6, 2.6, 2.6), Transparency = 1 })
	end
end
function SHOW.Crash(at)
	FX.puff(at, SNOW, 16, 9, 2)
	FX.ring(at - V3(0, 1.6, 0), 8, SNOW, 0.35, 0.3)
end
function SHOW.Sand(at)
	FX.ring(at + V3(0, 0.4, 0), 8, SAND, 0.4, 0.3)
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		local b = FX.ball(1.7, i % 2 == 0 and SAND or rgb(190, 146, 82), at)
		FX.tween(b, 0.6, { Position = at + V3(cos(a) * (3 + i % 3 * 2), 3 + i % 4 * 2, sin(a) * (3 + i % 3 * 2)), Size = V3(0.2, 0.2, 0.2) })
	end
end
function SHOW.Boom(at)
	FX.puff(at, EMBER, 18, 11, 2.4)
	FX.ring(at - V3(0, 1.4, 0), 10.5, rgb(255, 190, 80), 0.35, 0.3)
	local b = FX.ball(4, rgb(255, 232, 160), at, true)
	FX.tween(b, 0.28, { Size = V3(17, 17, 17), Transparency = 1 })
end
function SHOW.Lick(model, target, miss) -- the tongue shoots out, sticks and comes back with you
	local mouth = model and model:FindFirstChild("Body")
	if not mouth then return end
	local p = FX.ghost(Instance.new("Part"))
	p.Color, p.Material = rgb(236, 110, 140), Enum.Material.SmoothPlastic
	p.Parent = FX.folder
	local tip = FX.ball(1.2, rgb(244, 132, 158), mouth.Position)
	Debris:AddItem(p, 0.8)
	Debris:AddItem(tip, 0.8)
	local t0, con = os.clock(), nil
	con = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		if t > 0.62 or not p.Parent or not mouth.Parent then con:Disconnect() p:Destroy() tip:Destroy() return end
		local from = (mouth.CFrame * CF(0, -0.1, -1.7)).Position
		local to = target and target.Parent and target.Position or miss or from
		local k = target and math.min(t / 0.1, 1) or sin(math.min(t / 0.5, 1) * math.pi)
		local stop = from:Lerp(to, k)
		local d = (stop - from).Magnitude
		if d < 0.3 then return end
		p.Size = V3(0.62, 0.32, d)
		p.CFrame = CFrame.lookAt(from:Lerp(stop, 0.5), stop)
		tip.Position = stop
	end)
end
Event.OnClientEvent:Connect(function(what, ...) if SHOW[what] then SHOW[what](...) end end)

RunService.PreSimulation:Connect(function()
	if not flung then return end
	local root = FX.me()
	if not root or os.clock() > flung.till then flung = nil return end
	root.AssemblyLinearVelocity = V3(flung.v.X, root.AssemblyLinearVelocity.Y, flung.v.Z)
end)
RunService:BindToRenderStep("CritterSlow", Enum.RenderPriority.Input.Value + 6, function()
	if not slow then return end
	local _, hum = FX.me()
	if not hum or os.clock() > slow then slow = nil return end
	local dir = hum.MoveDirection
	if dir.Magnitude > 0.05 then hum:Move(dir.Unit * math.min(dir.Magnitude, 0.55)) end
end)
