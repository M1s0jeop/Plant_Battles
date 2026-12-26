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
local Heavy = require(RS:WaitForChild("BossFX")) -- sound and shaking for the giant of a mob rush
local rgb, V3, CF, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, abs, clamp = math.sin, math.cos, math.abs, math.clamp
local ID = CFrame.identity
local FLAT = V3(1, 0, 1)
local SNOW, SAND, EMBER = rgb(236, 244, 252), rgb(214, 176, 106), rgb(255, 150, 60)

-- a creature of another size (MobRush): the poses go on moving a joint as if it were normal, this makes the distances fit
local function sized(joint, s)
	local now = ID
	return setmetatable({}, {
		__index = function(_, k) if k == "Transform" then return now end return joint[k] end,
		__newindex = function(_, _, cf) now = cf joint.Transform = cf.Rotation + cf.Position * s end,
	})
end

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
	local s = model:GetAttribute("MobScale") or 1
	if s ~= 1 then
		def = table.clone(def)
		def.foot, def.bar = def.foot * s, def.bar * s
	end
	local r = { s = s, model = model, kind = kind, def = def, root = root, hum = hum, j = {}, size = {}, seed = math.random() * 6, hurtAt = -9, last = hum.Health, extra = {} }
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") then r.j[d.Name] = s ~= 1 and sized(d, s) or d end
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
	local s = radius * r.s / 10 * (0.35 + 0.65 * clamp(k, 0, 1))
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
		line.Size = V3(1.1 * r.s, 0.14, long)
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

-- a red line on the ground: this is where it is going to go
local function aimLine(r, on, t, long, wide)
	if not on then gone(r, "line") return end
	local dir = r.model:GetAttribute("Dir") or r.root.CFrame.LookVector
	local line = part(r, "line", function()
		local p = FX.ghost(Instance.new("Part"))
		p.Material, p.Color, p.Transparency = Enum.Material.Neon, rgb(255, 80, 66), 0.55
		return p
	end)
	long *= out(t, 0.5)
	local from = floorAt(r)
	line.Size = V3(wide, 0.14, long)
	line.CFrame = CFrame.lookAt(from, from + dir) * CF(0, 0, -long / 2 - 1.5)
end
local function dust(r, c, every, color, size, up, at, neon)
	if c < (r.dust or 0) then return end
	r.dust = c + every
	local b = FX.ball(size, color, at or r.root.Position - V3(0, r.def.foot - 0.4, 0), neon)
	FX.tween(b, 0.5, { Position = b.Position + V3(math.random(-15, 15) / 10, up, math.random(-15, 15) / 10), Size = V3(0.1, 0.1, 0.1) })
end
local function hump(t, time) return sin(clamp(t / time, 0, 1) * math.pi) end

local UP = 2.9 -- how far a leaf hand has to turn to reach the eyes
function POSE.Violet(r, a, t, c, v)
	local s = feet(r, c, v, v > 14 and 18 or 10, 0.55)
	local body, head = CF(0, abs(s) * 0.35, 0) * A(0, 0, s * 0.12), A(0, sin(c * 1.2) * 0.2, sin(c * 1.9) * 0.08)
	local armL, armR = sin(c * 2) * 0.1, -sin(c * 2) * 0.1
	local arm, spread, push, up = 0, 0, 0, 0 -- 0: hanging, UP: on the eyes
	local blush = 0
	if a == "Rush" then body *= A(-0.24, 0, 0) arm, push = 1.7, 0.1
	elseif a == "Shy" then
		blush = clamp(((r.model:GetAttribute("Blush") or 0) + t) / 3.2, 0, 1)
		local k = out(t, 0.12)
		arm, push, up = UP * k, 0.8 * k, 0.4 * k
		if sin(c * 1.9) > 0.82 then spread = 0.5 end -- peeks through its fingers
		head = A(0.16, 0, sin(c * (20 + blush * 30)) * 0.05 * blush)
		body = CF(sin(c * 44) * 0.07 * blush, -0.12, 0)
	elseif a == "Slap" then local k = clamp(t / 0.3, 0, 1) arm = k < 0.6 and 3 or 0.7 body *= A(k < 0.6 and 0.3 or -0.4, k < 0.6 and 0.5 or -0.5, 0)
	elseif a == "Giggle" then arm, push = 2, 0.3 body *= CF(0, abs(sin(c * 17)) * 0.2, 0) * A(-0.1, 0, 0) head = A(-0.15, 0, sin(c * 17) * 0.14)
	elseif a == "Poof" then blush = 1 body = CF(0, -0.3 - t * 2, 0) * A(0, t * 40, 0) arm, push, up = UP, 0.8, 0.4 end
	r.j.Body.Transform, r.j.Head.Transform = body, head
	r.j.HandL.Transform = A(0, 0, arm > 0 and 0.75 or 0) * CF(0, up, -push) * A(0, 0, spread) * A(arm, 0, armL)
	r.j.HandR.Transform = A(0, 0, arm > 0 and -0.75 or 0) * CF(0, up, -push) * A(0, 0, -spread) * A(arm, 0, armR)
	local big = arm == UP and 1.3 or 1
	if big ~= r.big then r.big = big r.model.HandL.Size, r.model.HandR.Size = r.size.HandL * big, r.size.HandR * big end
	local red = math.floor(blush * 8)
	if red ~= r.red then r.red = red r.model.Head.Color = Color3.new(1, 1, 1):Lerp(rgb(255, 96, 120), red / 8) end
end

function POSE.Hound(r, a, t, c, v)
	local run = v > 1.5
	local rate = v > 13 and 15 or 10
	local s, q = run and sin(c * rate) or 0, run and cos(c * rate) or 0
	local body = CF(0, abs(s) * 0.3, 0) * A(q * 0.12, 0, s * 0.05)
	local head, jaw = A(-q * 0.12, sin(c * 1.3) * (run and 0.05 or 0.35), 0), -0.12 - abs(sin(c * 6)) * 0.12
	local wag = sin(c * 13) * 0.5
	local fl, fr, bl, br = s * 0.7, -s * 0.7, -s * 0.7, s * 0.7
	aimLine(r, a == "Aim", t, 30, 1.4)
	if a == "Aim" then
		local k = out(t, 0.35)
		body = CF(0, -0.45 * k, 0.5 * k) * A(-0.16 * k, 0, sin(c * 16) * 0.09) -- bottom up, wiggles before it jumps
		wag = sin(c * 26) * 0.7
		fl, fr = 0.7 * k, 0.7 * k
	elseif a == "Leap" then body = A(clamp(0.35 - t, -0.4, 0.4), 0, 0) fl, fr, bl, br, jaw = 1.2, 1.2, -1.1, -1.1, -0.9
	elseif a == "Latch" then
		local id = r.model:GetAttribute("Prey")
		local plr = id and game:GetService("Players"):GetPlayerByUserId(id)
		local prey = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		local goal = prey and prey.CFrame * CF(0.7, -1.3, 2.5) * A(0.15, sin(c * 24) * 0.25, sin(c * 19) * 0.18) or r.root.CFrame
		body = (r.root.CFrame * r.j.Body.C0):ToObjectSpace(goal)
		head, jaw = A(0.1, 0, sin(c * 24) * 0.3), -0.35 - abs(sin(c * 12)) * 0.35
		fl, fr, bl, br = 1 + s * 0.2, 1.2, sin(c * 18) * 0.8, -sin(c * 18) * 0.8
	elseif a == "Flop" then
		local k = out(t, 0.25) - out(t - 1.65, 0.3)
		body = CF(0, -0.5 * k, 0) * A(0, 0, math.pi * k + sin(c * 9) * 0.12 * k)
		head = A(0.35 * k, sin(c * 5) * 0.3, 0)
		fl, fr, bl, br = sin(c * 15) * 0.8, -sin(c * 15) * 0.8, cos(c * 15) * 0.8, -cos(c * 15) * 0.8
	end
	r.j.Body.Transform, r.j.Head.Transform, r.j.Jaw.Transform = body, head, A(jaw, 0, 0)
	r.j.Tail.Transform = A(0, 0, wag)
	r.j.LegFL.Transform, r.j.LegFR.Transform, r.j.LegBL.Transform, r.j.LegBR.Transform = A(fl, 0, 0), A(fr, 0, 0), A(bl, 0, 0), A(br, 0, 0)
end

local PLUMS = { "PlumA", "PlumB", "PlumC" }
function POSE.Stump(r, a, t, c, v)
	local up, body = 0, A(0, 0, sin(c * 1.5) * 0.03)
	local s = 0
	if a == "Load" then local k = out(t, 0.4) body = CF(0, -0.15 * k, 0) * A(0.3 * k, 0, sin(c * 34) * 0.05)
	elseif a == "Lob" then local k = (t % 0.3) / 0.3 body = CF(0, t < 0.9 and 0.5 * (1 - k) or 0, 0) * A(t < 0.9 and -0.25 * (1 - k) or 0, 0, 0)
	elseif a == "Scoot" or a == "Home" then
		up = 1.25 * out(t, 0.2)
		s = sin(c * (a == "Scoot" and 22 or 14))
		body = CF(0, abs(s) * 0.25, 0) * A(a == "Scoot" and -0.2 or 0, 0, s * 0.14)
	elseif a == "Pant" then body = CF(0, sin(c * 9) * 0.08, 0) * A(0.18 + sin(c * 9) * 0.05, 0, 0)
	elseif a == "Stomp" then up = 1.6 * hump(t, 0.62) warning(r, 8, t / 0.6) end
	if a ~= "Stomp" then gone(r, "warn") end
	r.up = (r.up or 0) + (up - (r.up or 0)) * 0.4
	r.j.Body.Transform = CF(0, r.up, 0) * body
	r.j.LegL.Transform = CF(0, 1.6 * (1 - r.up / 1.25), 0) * A(s * 0.9, 0, 0)
	r.j.LegR.Transform = CF(0, 1.6 * (1 - r.up / 1.25), 0) * A(-s * 0.9, 0, 0)
	for i, n in ipairs(PLUMS) do -- they fly off one by one and grow back
		if a == "Lob" and t > (i - 1) * 0.3 and (r["shot" .. i] or 0) < c - 1.5 then r["shot" .. i] = c end
		local k = clamp((c - (r["shot" .. i] or -9) - 1.2) / 1.2, 0, 1)
		if k ~= r[n] then r[n] = k r.model[n].Size = r.size[n] * math.max(k, 0.02) end
		r.j[n].Transform = a == "Load" and CF(0, abs(sin(c * 24 + i)) * 0.25, 0) or ID
	end
end

function POSE.Peng(r, a, t, c, v)
	local s = feet(r, c, v, 12, 0.35)
	local body, wing = CF(0, abs(s) * 0.12, 0) * A(0, s * 0.12, s * 0.24), 0.25 + abs(s) * 0.35
	local flat = false
	aimLine(r, a == "Aim", t, 46, 1.6)
	if a == "Aim" then local k = out(t, 0.4) body = CF(0, 0, 0.3 * k) * A(0.32 * k, 0, sin(c * 30) * 0.06) wing = 0.9 + sin(c * 38) * 0.6
	elseif a == "Slide" then
		flat = true
		body = CF(0, -0.55 + abs(sin(c * 20)) * 0.1, 0) * A(-1.22 * out(t, 0.12), 0, sin(c * 9) * 0.12)
		wing = 1.3
		dust(r, c, 0.04, SNOW, 1.2, 1.6)
	elseif a == "Flail" then
		flat = true
		local k = 1 - out(t - 1.15, 0.35) ^ 2 * (t > 1.15 and 1 or 0)
		body = CF(0, -0.55 * k, 0) * A(-1.22 * k, 0, sin(c * 14) * 0.2 * k)
		wing = 0.9 + sin(c * 26) * 0.7
	end
	r.j.Body.Transform = body
	r.j.WingL.Transform, r.j.WingR.Transform = A(0, 0, -wing), A(0, 0, wing)
	if flat then -- the feet stick out behind
		r.j.FootL.Transform = CF(0, 0.35, 1.2) * A(-1.3 + sin(c * 18) * 0.4, 0, 0)
		r.j.FootR.Transform = CF(0, 0.35, 1.2) * A(-1.3 - sin(c * 18) * 0.4, 0, 0)
	end
	r.j.Eyes.Transform = flat and CF(0, 1, 0.2) * A(0.95, 0, 0) or ID -- it looks where it slides
	r.j.Beak.Transform = flat and CF(0, 0.95, 0) * A(0.8, 0, 0) or ID
end

function POSE.Prickle(r, a, t, c, v)
	local s = feet(r, c, v, v > 14 and 17 or 11, 0.5)
	local body, grow, spikes = CF(0, abs(s) * 0.3, 0) * A(v > 13 and -0.12 or 0, 0, s * 0.13), 1, 1
	local arm, inward = sin(c * 3) * 0.15, 0
	if a == "Puff" then
		grow = 1 + 0.36 * out(t, 0.8) + sin(t * (16 + t * 26)) * 0.03
		spikes = grow * 1.06
		warning(r, 14, t / 0.95)
		arm = 0.7
	elseif a == "Spray" then grow = 1.36 - 0.42 * out(t, 0.15) + 0.06 * out(t - 0.2, 0.2) spikes = 0
	elseif a == "Bald" then
		spikes = 0
		body *= A(0.12, 0, 0) -- bent over, both hands in front of its underpants
		arm, inward = -0.5, 1
		dust(r, c, 0.16, rgb(170, 220, 250), 0.4, 2, r.root.Position + V3(0, 2, 0))
	elseif a == "Grow" then spikes = pop(t, 0.5) body = CF(0, 0, 0) * A(0, t * 11, 0) end
	if a ~= "Puff" then gone(r, "warn") end
	r.j.Body.Transform = body
	r.j.ArmL.Transform = CF(-0.5 * inward, -1.35 * inward, 1.2 * inward) * A(0, -inward * 2.2, 0) * A(0, 0, arm) -- its frame looks backwards
	r.j.ArmR.Transform = CF(-0.5 * inward, -1.35 * inward, -1.2 * inward) * A(0, inward * 2.2, 0) * A(0, 0, arm)
	r.j.Eyes.Transform = CF(0, 0, -(grow - 1) * 1.5)
	if grow ~= r.grow then r.grow = grow r.model.Body.Size = r.size.Body * grow end
	if spikes ~= r.spikes then
		r.spikes = spikes
		r.model.Spikes.Size = r.size.Spikes * math.max(spikes, 0.02)
		r.model.Spikes.Transparency = spikes > 0 and 0 or 1
	end
	local bare = a == "Bald" or a == "Spray" or a == "Dizzy" and r.spikes == 0
	if bare ~= r.bare then
		r.bare = bare
		r.model.Pants.Transparency = bare and 0 or 1
		r.model.Body.Color = bare and rgb(255, 214, 200) or rgb(255, 255, 255)
	end
end

function POSE.Burble(r, a, t, c, v)
	local s = feet(r, c, v, 10, 0.5)
	local body, lid, fat = CF(0, abs(s) * 0.25, 0) * A(0, 0, s * 0.13), sin(c * 2.1) * 0.12, 1
	if a == "Blow" then
		if t < 0.4 then local k = out(t, 0.35) body, lid, fat = A(0.22 * k, 0, 0), -0.75 * k, 1 + 0.16 * k -- takes a deep breath
		else local k = ((t - 0.45) % 0.32) / 0.32 body, lid = A(-0.62, 0, 0), 0.4 fat = t < 1.4 and 0.94 + 0.1 * k or 1 end
	elseif a == "Bonk" then body = CF(0, 0, -1.1 * hump(t, 0.42)) * A(-0.8 * hump(t, 0.42), 0, 0) lid = -0.7 end
	r.j.Body.Transform, r.j.Lid.Transform = body, A(lid, 0, 0)
	if fat ~= r.fat then r.fat = fat r.model.Body.Size = r.size.Body * V3(fat, 2 - fat, fat) end
end

function POSE.Chili(r, a, t, c, v)
	local s = feet(r, c, v, v > 18 and 21 or 12, 0.55)
	local body, mouth, hands = CF(0, abs(s) * 0.3, 0) * A(v > 18 and -0.18 or 0, 0, s * 0.13), 0.42, sin(c * 3) * 0.15
	local heat = r.model:GetAttribute("Heat") or 0
	local burning = 0
	if a == "Inhale" then
		local k = out(t, 0.6)
		body, mouth, hands = A(0.34 * k, 0, 0), 0.42 + k * 0.5, 0.5 * k
		for i = -1, 1 do -- three red lines: stay out of there
			local p = part(r, "fan" .. i, function() local q = FX.ghost(Instance.new("Part")) q.Material, q.Color, q.Transparency = Enum.Material.Neon, rgb(255, 80, 66), 0.5 return q end)
			local long = 17 * k * r.s
			p.Size = V3(i == 0 and 0.5 or 0.9, 0.14, long)
			p.CFrame = CF(floorAt(r)) * r.root.CFrame.Rotation * A(0, i * 0.42, 0) * CF(0, 0, -long / 2 - 1)
		end
	elseif a == "Fire" then
		body, mouth, hands = A(-0.12 + sin(c * 50) * 0.03, 0, 0), 1.25, -0.6
		if c > (r.dust or 0) then
			r.dust = c + 0.028
			local from = (r.model.Mouth.CFrame * CF(0, 0, -0.5)).Position
			local dir = (r.root.CFrame * A(math.random(-9, 6) / 100, math.random(-40, 40) / 100, 0)).LookVector
			local b = FX.ball(0.8, math.random() < 0.4 and rgb(255, 226, 110) or math.random() < 0.6 and EMBER or rgb(236, 74, 40), from, true)
			b.Transparency = 0.1
			FX.tween(b, 0.42, { Position = from + dir * 16 * r.s, Size = V3(3.4, 3.4, 3.4) * r.s, Transparency = 0.9 }, Enum.EasingStyle.Linear)
		end
	elseif a == "Panic" then
		burning, mouth = 1, 1.1 + sin(c * 20) * 0.15
		hands = 1.6 + sin(c * 24) * 0.5
		body *= A(0, sin(c * 11) * 0.25, 0)
		dust(r, c, 0.05, EMBER, 0.8, 3, r.root.Position - r.root.CFrame.LookVector * 1.8, true)
	elseif a == "Steam" then
		body, mouth = CF(0, -0.35, 0) * A(-0.14 + sin(c * 7) * 0.05, 0, 0), 0.5
		dust(r, c, 0.12, rgb(226, 230, 238), 1.3, 4.5, r.root.Position + V3(0, 2.4, 0))
	elseif heat > 0 then dust(r, c, 0.55 / heat, rgb(226, 230, 238), 0.8, 3, r.root.Position + V3(0, 2.8, 0)) end
	if a ~= "Inhale" and r.extra.fan0 then for i = -1, 1 do gone(r, "fan" .. i) end end
	r.j.Body.Transform = body
	r.j.HandL.Transform, r.j.HandR.Transform = CF(0, hands, 0), CF(0, a == "Panic" and 2.6 - hands or hands, 0)
	r.model.Mouth.Size = r.size.Mouth * V3(1, mouth, 1)
	if burning ~= r.burning then r.burning = burning r.model.Flame.Transparency = 1 - burning end
	if burning > 0 then r.model.Flame.Size = r.size.Flame * (1.1 + sin(c * 21) * 0.25) end
	local hot = a == "Steam" and 4 or a == "Panic" and 3 or heat
	if hot ~= r.hot then r.hot = hot r.model.Body.Color = hot == 4 and rgb(170, 150, 150) or hot == 3 and rgb(255, 255, 255) or rgb(214, 200, 200):Lerp(rgb(255, 235, 235), hot / 3) end
end

local eye = workspace.CurrentCamera
local seeing = RaycastParams.new()
seeing.FilterType = Enum.RaycastFilterType.Include
seeing.FilterDescendantsInstances = { map:WaitForChild("WorldGeometry") }
task.spawn(function() -- a Shy Violet has to know whether you look at it
	while true do
		task.wait(0.1)
		for model, r in pairs(rigs) do
			if r.kind ~= "Violet" or r.over or not model.Parent then continue end
			eye = workspace.CurrentCamera
			local from, to = eye.CFrame.Position, r.root.Position + V3(0, 1, 0)
			local p, on = eye:WorldToViewportPoint(to)
			on = on and p.Z < 75 and not workspace:Raycast(from, (to - from) * 0.97, seeing)
			if on ~= r.looked or on and os.clock() > (r.lookAt or 0) then
				r.looked, r.lookAt = on, os.clock() + 0.7
				Event:FireServer("Look", model, on)
			end
		end
	end
end)

-- what only happens in a mob rush, on top of the normal pose. Returns how the whole body moves
local ARRIVE = 0.7
local function rush(r, a, t, c)
	local foot = r.def.foot / r.s
	if a == "Emerge" then -- pops out of the ground
		if not r.popped then r.popped = true FX.puff(floorAt(r), r.model:GetAttribute("Dirt") or rgb(150, 112, 78), 9, 5, 1.6) end
		return CF(0, -foot * 2.2 * (1 - pop(t, ARRIVE * 0.8)), 0) * A(0, (1 - out(t, ARRIVE)) * 7, 0)
	elseif a == "Land" then -- comes down from the sky
		local k = clamp(t / 1.2, 0, 1)
		return CF(0, 95 / r.s * (1 - k * k), 0) * A((1 - k) * 2.4, 0, 0)
	elseif a == "Nip" then -- wiggles, then jumps
		if t < 0.4 then local k = out(t, 0.3) return CF(sin(c * 60) * 0.1, -0.35 * k, 0.55 * k) * A(0.4 * k, 0, 0) end
		local k = hump(t - 0.4, 0.4)
		return CF(0, 0.2 * k, -0.7 * k) * A(-0.75 * k, 0, 0)
	elseif a == "Scared" then return CF(0, abs(sin(c * 22)) * 0.7, 0) * A(-0.25, sin(c * 17) * 0.35, sin(c * 22) * 0.2)
	elseif a == "Crouch" then local k = out(t, 0.5) return CF(sin(c * 55) * 0.05 * k, -0.7 * k, 0) * A(-0.2 * k, 0, 0)
	elseif a == "Jump" then return CF(0, 0.3, 0) * A(-0.35 + t * 0.9, sin(t * 6) * 0.2, 0)
	elseif a == "Slam" then return CF(0, -0.75 * (1 - out(t, 0.45)), 0) * A(0.5 * (1 - out(t, 0.45)), 0, 0) end
end

local function farewell(r, a)
	r.over = true
	local pos = r.root.Position
	if a == "Dead" and r.s > 1 then -- the giant swells up and bursts
		local body = r.model:FindFirstChild("Body")
		for _, p in ipairs(r.model:GetChildren()) do
			if p:IsA("BasePart") and p ~= r.root then TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = p.Size * (p == body and 1.55 or 1.2) }):Play() end
		end
		task.delay(0.52, function()
			for _, p in ipairs(r.model:GetChildren()) do if p:IsA("BasePart") then p.Transparency = 1 end end
			FX.puff(pos, r.def.accent, 26, 17, 3.4)
			FX.puff(pos + V3(0, 3, 0), rgb(255, 214, 90), 16, 11, 2)
			FX.ring(floorAt(r), 20, r.def.accent, 0.45, 0.2)
		end)
	elseif a == "Dead" then
		FX.puff(pos, r.def.accent, r.s < 1 and 7 or 14, 8 * r.s, 1.4 * r.s)
		for _, p in ipairs(r.model:GetChildren()) do
			if p:IsA("BasePart") and p ~= r.root then TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = p.Size * 0.05, Transparency = 1 }):Play() end
		end
	else
		for _, p in ipairs(r.model:GetChildren()) do if p:IsA("BasePart") then p.Transparency = 1 end end
	end
	for k in pairs(r.extra) do gone(r, k) end
end

local FEET = { "FootL", "FootR" } -- the only parts that do not hang on the body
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
		if r.s ~= 1 then
			local whole = rush(r, a, t, c + r.seed)
			if whole then
				r.j[first].Transform = whole * r.j[first].Transform
				for _, n in ipairs(FEET) do if r.j[n] then r.j[n].Transform = whole * r.j[n].Transform end end
			end
		end
		if a == "Dizzy" then
			r.j[first].Transform *= A(sin(c * 6) * 0.2, 0, cos(c * 6) * 0.2)
			for i = 1, 3 do
				local star = part(r, "star" .. i, function() return FX.ball(0.55, rgb(255, 222, 80), r.root.Position, true) end)
				local q = c * 5 + i * 2.09
				star.Position = r.root.Position + V3(cos(q) * 1.9 * r.s, r.def.bar - 0.7, sin(q) * 1.9 * r.s)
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
function SHOW.Boom(at, s)
	s = s or 1
	FX.puff(at, EMBER, 18 * math.min(s, 1), 11 * s, 2.4 * s)
	FX.ring(at - V3(0, 1.4 * s, 0), 10.5 * s, rgb(255, 190, 80), 0.35, 0.3)
	local b = FX.ball(4 * s, rgb(255, 232, 160), at, true)
	FX.tween(b, 0.28, { Size = V3(17, 17, 17) * s, Transparency = 1 })
end
function SHOW.Poof(at, color, s) FX.puff(at, color, 6, 4 * s, 1.3 * s) end
function SHOW.Mark(at, radius, time) -- a red ring that fills up until something heavy comes down
	local p = FX.ghost(assets.zoneRing:Clone())
	p.Material, p.Color = Enum.Material.Neon, rgb(255, 80, 66)
	p.CFrame = CF(at + V3(0, 0.3, 0))
	p.Parent = FX.folder
	local k = radius / 10
	p.Size = assets.zoneRing.Size * V3(k * 0.25, 1, k * 0.25)
	FX.tween(p, time, { Size = assets.zoneRing.Size * V3(k, 1, k) }, Enum.EasingStyle.Linear)
end
function SHOW.Slam(at, radius, color)
	FX.ring(at + V3(0, 0.3, 0), radius, color, 0.35, 0.25)
	FX.ring(at + V3(0, 0.6, 0), radius * 1.5, rgb(255, 255, 255), 0.5, 0.2)
	FX.puff(at + V3(0, 1, 0), rgb(170, 132, 96), 20, radius, 2.6)
	Heavy.shake(0.55, at)
	Heavy.sound("boom", at, 0.55, 0.8)
	Heavy.sound("sub", at, 0.6, 1)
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
function SHOW.Petals(at)
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		local b = FX.ball(1.5, i % 3 == 0 and rgb(255, 170, 196) or i % 2 == 0 and rgb(160, 104, 230) or rgb(206, 160, 250), at + V3(0, 1, 0))
		FX.tween(b, 0.55, { Position = at + V3(cos(a) * 5, i % 4 * 1.3, sin(a) * 5), Size = V3(0.15, 0.15, 0.15) })
	end
end
local flying = {} -- things on their way: every one is a function of time, false when it is over
local function fly(f) flying[#flying + 1] = { t = os.clock(), f = f } end
RunService.PreSimulation:Connect(function()
	local now = os.clock()
	for i = #flying, 1, -1 do if flying[i].f(now - flying[i].t) == false then table.remove(flying, i) end end
end)
function SHOW.Plum(from, to, time)
	local p = FX.ghost(assets.plum:Clone())
	p.Size *= 1.5
	p.Parent = FX.folder
	local spot = FX.ghost(assets.zoneRing:Clone())
	spot.Material, spot.Color = Enum.Material.Neon, rgb(255, 80, 66)
	spot.Parent = FX.folder
	fly(function(t)
		local k = t / time
		if k >= 1 then
			p:Destroy()
			spot:Destroy()
			FX.puff(to + V3(0, 0.6, 0), rgb(170, 74, 210), 12, 6, 1.7)
			FX.ring(to + V3(0, 0.3, 0), 5.5, rgb(196, 110, 236), 0.3, 0.3)
			return false
		end
		p.CFrame = CF(from:Lerp(to, k) + V3(0, 15 * 4 * k * (1 - k), 0)) * A(t * 7, t * 4, 0)
		local s = 0.56 * (0.3 + 0.7 * k)
		spot.Size = assets.zoneRing.Size * V3(s, 1, s)
		spot.CFrame = CF(to + V3(0, 0.3, 0))
	end)
end
function SHOW.Thud(at, radius)
	FX.ring(at + V3(0, 0.3, 0), radius, rgb(196, 150, 120), 0.3, 0.3)
	FX.puff(at + V3(0, 0.6, 0), rgb(150, 112, 98), 10, radius * 0.8, 1.5)
end
function SHOW.Needles(at, radius)
	FX.ring(at - V3(0, 2, 0), radius, rgb(255, 246, 214), 0.25, 0.2)
	for i = 1, 22 do
		local a, up = i / 22 * math.pi * 2, (i % 3 - 0.6) * 0.16
		local dir = V3(cos(a), up, sin(a)).Unit
		local p = FX.ghost(assets.needle:Clone())
		p.Size *= 1.5
		local turn = CFrame.lookAt(Vector3.zero, dir) * A(-math.pi / 2, 0, 0)
		p.CFrame = CF(at + dir * 2) * turn
		p.Parent = FX.folder
		FX.tween(p, 0.26, { CFrame = CF(at + dir * radius) * turn, Transparency = 0.6 }, Enum.EasingStyle.Linear)
	end
end
local SOAP = rgb(176, 236, 250)
local function soap(size, at) local b = FX.ball(size, SOAP, at) b.Material, b.Transparency = Enum.Material.Glass, 0.55 return b end
local bubbles = {}
local function burst(b)
	FX.puff(b.Position, SOAP, 8, 3.4, 0.7)
	b:Destroy()
end
function SHOW.Bubble(id, from, v, life)
	local b, shine = soap(0.5, from), FX.ball(0.7, rgb(255, 255, 255), from)
	local gone = false
	bubbles[id] = function() gone = true end
	fly(function(t)
		if gone or t > life then
			bubbles[id] = nil
			burst(b)
			shine:Destroy()
			return false
		end
		local s = 4.6 * out(t, 0.35)
		b.Size = V3(s + sin(t * 7) * 0.25, s - sin(t * 7) * 0.25, s)
		b.Position = from + v * t + V3(0, sin(t * 2.4) * 0.5, 0)
		shine.Position = b.Position + V3(-0.9, 1.3, -0.6)
	end)
end
function SHOW.Pop(id) if bubbles[id] then bubbles[id]() end end
function SHOW.Wrap(root, time) -- somebody is inside
	if not root or not root.Parent then return end
	local b = soap(7.4, root.Position)
	b.Transparency = 0.7
	fly(function(t)
		if t > time or not root.Parent then burst(b) return false end
		b.Size = V3(7.4 + sin(t * 9) * 0.4, 7.4 - sin(t * 9) * 0.4, 7.4)
		b.Position = root.Position
	end)
end
function SHOW.Burn(at, time)
	local f = {}
	for i = 1, 3 do f[i] = FX.ball(1, i == 2 and rgb(255, 214, 96) or EMBER, at, true) f[i].Transparency = 0.15 end
	local seed = math.random() * 6
	fly(function(t)
		if t > time then for _, b in ipairs(f) do b:Destroy() end return false end
		local k = math.min(t * 6, 1, (time - t) * 3)
		for i, b in ipairs(f) do
			local h = (1.5 + sin(t * 13 + i * 2 + seed) * 0.5) * k
			b.Size = V3(h, h, h) * (i == 2 and 0.8 or 1.15)
			b.Position = at + V3(cos(i * 2.1 + seed) * 0.9, 0.5 + h * 0.4, sin(i * 2.1 + seed) * 0.9)
		end
	end)
end
local lift
function SHOW.Lift(time)
	local _, hum = FX.me()
	if hum then hum:ChangeState(Enum.HumanoidStateType.Freefall) lift = os.clock() + time end
end
RunService.PreSimulation:Connect(function()
	if not lift then return end
	local root = FX.me()
	if not root or os.clock() > lift then lift = nil return end
	local v = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = V3(v.X * 0.4, 7.5, v.Z * 0.4)
end)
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
