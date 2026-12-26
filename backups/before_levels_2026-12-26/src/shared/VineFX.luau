-- VineFX: living vines, blossoms and body poses for the Vine Plant's abilities (VineMoves). Only used on the player's own screen.
-- A vine is a chain of low-poly links that is laid along any path every frame, so it can grow, whip, coil, sway and wither.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local FX = require(RS:WaitForChild("BossFX"))
local Skins = require(RS:WaitForChild("PlantSkins"))
local Perf = require(RS:WaitForChild("Perf")) -- fewer bits on a slow device
local V3, rgb, A = Vector3.new, Color3.fromRGB, CFrame.Angles
local fromMatrix, abs = CFrame.fromMatrix, math.abs
local lp = Players.LocalPlayer
local sin, cos, pi, rand, rad = math.sin, math.cos, math.pi, math.random, math.rad
local clamp = math.clamp

local V = {}
local function snd(n) return "rbxassetid://" .. n end
for k, n in pairs({ whip = "9113612888", crackWhip = "9120663217", rustle = "9114518577", creak = "9125407239", creak2 = "9125405163", dirt = "9118598722", thud = "9118616114" }) do FX.Snd[k] = snd(n) end

V.Look = {
	Garden = { deep = rgb(40, 108, 40), mid = rgb(74, 166, 50), tip = rgb(156, 222, 74), leaf = rgb(104, 204, 58), leaf2 = rgb(62, 156, 52), glow = rgb(176, 255, 96), petal = rgb(224, 190, 255), dead = rgb(122, 98, 56) },
	-- the pomegranate's shadow clone grows them in its own colour
	Shadow = { deep = rgb(58, 12, 30), mid = rgb(126, 20, 48), tip = rgb(232, 62, 98), leaf = rgb(196, 34, 72), leaf2 = rgb(116, 18, 46), glow = rgb(255, 92, 128), petal = rgb(255, 150, 176), dead = rgb(40, 22, 28) },
	-- the Christmas skins: the shapes are swapped (SWAP) and already have their colours, so the links are almost white. Withers into frost
	Christmas = { xmas = true, deep = rgb(206, 210, 216), mid = rgb(232, 234, 238), tip = rgb(255, 255, 255), leaf = rgb(46, 158, 82), leaf2 = rgb(24, 108, 60), glow = rgb(255, 224, 138), petal = rgb(236, 40, 56), dead = rgb(176, 208, 246), milk = rgb(255, 255, 255), shell = rgb(255, 255, 255) },
}
function V.skin(who, plant) return V.Look[Skins.of(who, plant) or 0] end -- the look somebody wears, or nil
local SWAP = {
	vnSeg = "xmFir", vnSpike = "xmFir", vnLeaf = "xmHolly", vnThorn = "xmBulb", vnPetal = "xmPetal", vnCore = "xmStar", vnBud = "xmBell", vnClaw = "xmHook", vnMound = "xmMound",
	vnFlower = { "xmBauble1", "xmFlower", "xmBauble2", "xmBauble3", "xmFlower", "xmBauble4" },
	ccRing = "xmCane", ccFrond = "xmFrond", ccShell = "xmShell", ccDrop = "xmSnow", ccChip = { "xmShard", "xmSweet" }, ccBarrel = "xmBarrel", ccWheel = "xmWheel", ccCart = "xmCart",
}
local TINTED = { xmHolly = true, xmBulb = true, xmPetal = true, xmFir = true, xmCane = true } -- these take the colour they are given
local LIGHTS = { rgb(255, 74, 66), rgb(255, 196, 72), rgb(84, 220, 112), rgb(86, 166, 255) }
V.Dirt = { rgb(94, 62, 40), rgb(122, 84, 52), rgb(72, 48, 32) }

local folder = Instance.new("Folder")
folder.Name = "VineEffects"
folder.Parent = workspace
V.folder = folder
local assets = RS:WaitForChild("AbilityAssets")

------------------------------------------------------------ single pieces
-- Copying a mesh is what costs the most, so used pieces are not thrown away: they wait far below the map until somebody needs that shape again.
local TINY, ZERO = V3(0.05, 0.05, 0.05), Vector3.zero
local PARKED = CFrame.new(0, -400, 0)
local KEEP = 2400 -- how many may wait
local kinds, waiting = {}, 0
local function again(kind) -- a used piece, as good as new
	local free = kind.free
	while #free > 0 do
		local p = table.remove(free)
		waiting -= 1
		if p.Parent == folder then
			p.Size, p.Color, p.Material, p.Transparency, p.Reflectance, p.CastShadow, p.LocalTransparencyModifier = TINY, kind.color, kind.mat, kind.clear, kind.shine, kind.shadow, 0
			return p
		end
	end
end
local flying, places = {}, {} -- loose pieces that move in this frame, see later()
local function release(q, parked) -- the piece is no longer needed. parked: it has already been moved away
	local p = q.p
	if q.slot and flying[q.slot] == p then places[q.slot] = PARKED end
	if not q.kind or waiting >= KEEP or p.Parent ~= folder or p:GetChildren()[1] then p:Destroy() return end
	if not parked then p.CFrame = PARKED end
	waiting += 1
	table.insert(q.kind.free, p)
	q.kind = nil
end
V.release = release
-- for a piece with one owner: V.drop(q) instead of q.p:Destroy(). The part goes back to the others, and the owner keeps only a memory of it
-- (where it was, how big), so whoever still writes to q.p afterwards does not move a part that somebody else has by now.
local Memory = { Destroy = function() end }
Memory.__index = Memory
function V.drop(q)
	if q.gone then return end
	q.gone = true
	local p = q.p
	local cf = p.CFrame
	q.p = setmetatable({ CFrame = cf, Position = cf.Position, Size = p.Size, Color = p.Color, Transparency = p.Transparency, Material = p.Material }, Memory)
	q.p, p = p, q.p -- release needs the real one
	release(q)
	q.p = p
end
local function kindOf(name, src)
	local kind = { src = src, size = src.Size, off = src:GetAttribute("Offset") or ZERO, color = src.Color, mat = src.Material, clear = src.Transparency, shine = src.Reflectance, shadow = src.CastShadow, free = {} }
	kinds[name] = kind
	return kind
end
local function piece(name, color, look)
	if look and look.xmas and SWAP[name] then
		name = SWAP[name]
		if type(name) == "table" then name = name[rand(#name)] end
		if not TINTED[name] then color = nil end
	end
	local kind = kinds[name]
	if not kind then
		kind = kindOf(name, assets:WaitForChild(name))
	end
	local p = again(kind)
	if p then
		if color then p.Color = color end
	else
		p = kind.src:Clone()
		if color then p.Color = color end
		p.Size = TINY
		p.CFrame = PARKED
		p.Parent = folder
	end
	if V.track then table.insert(V.track, p) end -- the skin hall collects what it makes
	return { p = p, size = kind.size, off = kind.off, s = ZERO, color = color or kind.color, kind = not V.track and kind or nil }
end
V.piece = piece
-- Lay in a stock before it is needed: list = { shape = how many }. A few copies in every calm frame, so the first cast finds all of its pieces ready.
local orders, filling = {}, nil
function V.warm(list, look)
	for name, n in pairs(list) do
		local swap = look and look.xmas and SWAP[name]
		local names = type(swap) == "table" and swap or { swap or name }
		for _, other in ipairs(names) do
			local count = math.ceil(n / #names)
			if assets:FindFirstChild(other) and count > (orders[other] or 0) then orders[other] = count end
		end
	end
	if filling then return end
	filling = RunService.Heartbeat:Connect(function(dt)
		if dt > 0.03 then return end -- busy just now
		local left = 3
		while left > 0 do
			local name, count = next(orders)
			if not name then filling:Disconnect() filling = nil return end
			local kind = kinds[name] or kindOf(name, assets[name])
			if #kind.free >= count or waiting >= KEEP then orders[name] = nil continue end
			local p = kind.src:Clone()
			p.Size, p.CFrame, p.Parent = TINY, PARKED, folder
			waiting += 1
			left -= 1
			table.insert(kind.free, p)
		end
	end)
end
local function resize(q, s) -- only when it is worth it: new sizes cost more than new places
	local o = q.s
	if abs(s.X - o.X) > o.X * 0.025 or abs(s.Y - o.Y) > o.Y * 0.025 or abs(s.Z - o.Z) > o.Z * 0.025 then
		q.s = s
		q.p.Size = (q.size * s):Max(TINY)
	end
end
function V.put(q, cf, s)
	if type(s) == "number" then s = V3(s, s, s) end
	resize(q, s)
	q.p.CFrame = q.off == ZERO and cf or cf + cf:VectorToWorldSpace(q.off * s)
end
-- the same for many small things at once, only inside FX.run: moving them in one go is almost twice as fast
local function later(q, cf, s)
	resize(q, V3(s, s, s))
	local n = #flying + 1
	flying[n], places[n], q.slot = q.p, q.off == ZERO and cf or cf + cf:VectorToWorldSpace(q.off * s), n
end
function FX.flush()
	if not flying[1] then return end
	workspace:BulkMoveTo(flying, places, Enum.BulkMoveMode.FireCFrameChanged)
	table.clear(flying)
	table.clear(places)
end
local function unseen(eye, d, m) -- d: from the camera, m: how far. Behind you or out of the picture
	return m > 35 and d:Dot(eye.LookVector) < m * 0.2
end
function V.hidden(char, reach) -- somebody else whom you cannot see now: out of the picture, or further away than that
	local root = char ~= lp.Character and char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local eye = workspace.CurrentCamera.CFrame
	local d = root.Position - eye.Position
	local m = d.Magnitude
	return m > (reach or 170) or unseen(eye, d, m)
end

------------------------------------------------------------ the vine
local Vine = {}
Vine.__index = Vine
-- o: n links, r thickness (radius), tip (how much of it is left at the end), look, leaves/thorns/flowers (how many), leaf (size), bitsTo (no leaves after that point), bare (no pointed end), seg (another shape for the links), lazy (its pieces are made when it starts to grow, or with vine:build())
-- only for the Christmas look: cane (a candy cane, how thick its end is), tree (a fir tree with a star of that size on top), lights (how many fairy lights)
local function eyes(at) return math.clamp(((workspace.CurrentCamera.CFrame.Position - at).Magnitude - 2.5) / 5, 0, 1) end -- whatever comes close to the camera gets small
function V.vine(o)
	local look = o.look or V.Look.Garden
	local self = setmetatable({ o = o, n = o.n, r = o.r, tip = look.xmas and (o.cane or o.tree and 0.05) or o.tip or 0.25, top = look.xmas and o.tree, look = look, segs = {}, bits = {}, parts = {}, cfs = {}, pts = {}, mids = {}, rads = {}, rights = {}, dirs = {}, backs = {}, taper = {}, wasA = {}, wasB = {}, wasUp = {}, right = V3(1, 0, 0), missed = rand(0, 3) }, Vine)
	if not o.lazy then self:build() end
	return self
end
function Vine:build()
	if self.built or self.dead then return end
	self.built = true
	local o, look = self.o, self.look
	local seg, spike, thorns, leaves = o.seg or "vnSeg", "vnSpike", o.thorns, o.leaves
	if look.xmas then
		thorns = o.lights or thorns
		if o.cane then seg, spike, thorns, leaves = "xmCane", "xmTip", o.lights, leaves and math.ceil(leaves / 2)
		elseif o.tree then spike, leaves = "xmStar", nil end
	end
	for i = 1, o.n do
		self.taper[i] = 1 - (1 - self.tip) * ((i - 0.5) / o.n) ^ 1.25
		local k = i / o.n
		local c = k < 0.6 and look.deep:Lerp(look.mid, k / 0.6) or look.mid:Lerp(look.tip, (k - 0.6) / 0.4)
		self.segs[i] = piece(seg, c:Lerp(rgb(0, 0, 0), (i % 2) * 0.07), look)
	end
	if not o.bare then self.spike = piece(spike, look.tip, look) end
	local turn = rand() * 6
	local function bits(count, name, size, tilt, color, from, to, wave)
		for i = 1, count or 0 do
			local at = from + (to - from) * ((i - 0.5) / count) + (rand() - 0.5) * 0.06
			turn += 2.4
			local light = look.xmas and name == "vnThorn"
			local q = piece(name, light and LIGHTS[i % 4 + 1] or color and color(i), look)
			if light then q.p.Material = Enum.Material.Neon end
			at = clamp(at, 0.02, 0.98)
			self.bits[#self.bits + 1] = { q = q, light = light and i, at = at, link = math.min(o.n, math.floor(at * o.n) + 1), cos = cos(turn), sin = sin(turn), size = size * (0.8 + rand() * 0.4), tilt = tilt, wave = wave, ph = rand() * 6, flip = name == "vnLeaf" }
		end
	end
	bits(thorns, "vnThorn", o.thorn or o.r * 1.5, rad(72), nil, 0.05, o.bitsTo or 0.75, 0)
	bits(leaves, "vnLeaf", o.leaf or 1.3, rad(58), function(i) return i % 2 == 0 and look.leaf or look.leaf2 end, o.leafFrom or 0.15, o.bitsTo or 0.95, 0.13)
	bits(o.flowers, "vnFlower", o.flower or 0.8, rad(80), look ~= V.Look.Garden and function() return look.petal end or nil, 0.25, 0.9, 0.05)
	for _, s in ipairs(self.segs) do self.parts[#self.parts + 1] = s.p end
	if self.spike then self.parts[#self.parts + 1] = self.spike.p end
	for _, b in ipairs(self.bits) do self.parts[#self.parts + 1] = b.q.p end
	if self.tk then
		local k = self.tk
		self.tk = nil
		self:tint(self.tc, k)
	end
end
-- path(u, k): u how far along the full path, k how far along the part that is out. g: how much of it has grown. mul(k): extra thickness
function Vine:draw(path, g, mul)
	if self.dead then return end
	g = clamp(g, 0.001, 1)
	if not self.built then
		if g <= 0.001 then return end
		self:build()
	end
	local n, pts, cfs, right = self.n, self.pts, self.cfs, self.right
	local eye = workspace.CurrentCamera.CFrame
	local from = eye.Position
	local tiny = 0
	if pts[n] then -- out of the picture or far away it does not have to move in every single frame
		local a, b, c = pts[0] - from, pts[n // 2] - from, pts[n] - from
		local ma, mb, mc = a.Magnitude, b.Magnitude, c.Magnitude
		local near = math.min(ma, mb, mc)
		local wait = unseen(eye, a, ma) and unseen(eye, b, mb) and unseen(eye, c, mc) and 4 or near > 230 and 3 or near > 130 and 2 or 1
		self.missed += 1
		if self.missed < wait then return end
		self.missed = 0
		tiny = near * 0.0005
	end
	local move, n2 = {}, 0 -- only what moved by more than half a pixel is moved
	local parts, wasA, wasB, wasUp = self.parts, self.wasA, self.wasB, self.wasUp
	local fat = math.min(1, g * 2.6)
	for i = 0, n do pts[i] = path(g * i / n, i / n) end
	local dir = V3(0, 1, 0)
	local r = self.r
	local thick, segs, taper = r * fat, self.segs, self.taper
	local mids, rads, rights, dirs, backs = self.mids, self.rads, self.rights, self.dirs, self.backs
	local off = segs[1].off
	local ox, oy, oz = off.X, off.Y, off.Z
	local a = pts[0]
	for i = 1, n do
		local b = pts[i]
		local d = b - a
		local len = d.Magnitude
		if len > 1e-4 then dir = d / len else len = 1e-3 end
		right -= dir * right:Dot(dir)
		if right.Magnitude < 0.05 then right = dir:Cross(V3(0.31, 0.9, 0.2)) end
		right = right.Unit
		if i == 1 then self.right = right end
		r = thick * taper[i] * (mul and mul((i - 0.5) / n) or 1)
		local q = segs[i]
		local o = q.s
		local back = right:Cross(dir)
		if wasA[i] == nil or (a - wasA[i]).Magnitude > tiny or (b - wasB[i]).Magnitude > tiny then
			wasA[i], wasB[i] = a, b
			n2 += 1
			move[n2], cfs[n2] = parts[i], fromMatrix(a + right * (ox * r) + dir * (oy * len) + back * (oz * r), right, dir, back)
		end
		if abs(r - o.X) > o.X * 0.025 or abs(len - o.Y) > o.Y * 0.025 then
			local s = V3(r, len, r)
			q.s = s
			q.p.Size = (q.size * s):Max(TINY)
		end
		mids[i], rads[i], rights[i], dirs[i], backs[i] = a + dir * (len * 0.5), r, right, dir, back
		a = b
	end
	local c = n
	if self.spike then
		c += 1
		local s, q = V3(r, r * 1.15, r) * 0.98, self.spike
		if self.top then local z = self.top * FX.back(clamp(g * 3 - 2, 0, 1)) + 0.01 s = V3(z, z, z) end
		resize(q, s)
		n2 += 1
		move[n2], cfs[n2] = q.p, fromMatrix(pts[n], right, dir) * CFrame.new(q.off * s)
	end
	local t = os.clock()
	for _, b in ipairs(self.bits) do
		c += 1
		local i, q = b.link, b.q
		local mid = mids[i]
		local out = clamp((g - b.at * 0.72) * 3.6, 0, 1)
		local z = out > 0 and b.size * FX.back(out) * clamp(((from - mid).Magnitude - 2.5) / 5, 0, 1) or 0 -- small when close to the camera, as in eyes()
		if abs(z - q.s.X) > q.s.X * 0.025 then
			local s = V3(z, z, z)
			q.s = s
			q.p.Size = (q.size * s):Max(TINY)
		end
		-- around the link by its own angle, out to the surface, then tilted: written out with vectors, that is many times cheaper than with CFrames
		local side, up, back = rights[i], dirs[i], backs[i]
		local X, Z = side * b.cos - back * b.sin, side * b.sin + back * b.cos
		local at = mid - Z * (rads[i] * 0.82)
		local tilt = -(b.tilt + sin(t * 3.1 + b.ph) * b.wave)
		local ct, st = cos(tilt), sin(tilt)
		local Y = up * ct + Z * st
		Z = Z * ct - up * st
		if b.flip then X, Z = -X, -Z end
		if wasA[c] == nil or (at - wasA[c]).Magnitude > tiny or (Y - wasUp[c]).Magnitude * z > tiny then
			wasA[c], wasUp[c] = at, Y
			local o = q.off
			n2 += 1
			move[n2], cfs[n2] = q.p, fromMatrix(at + X * (o.X * z) + Y * (o.Y * z) + Z * (o.Z * z), X, Y, Z)
		end
		if b.light and (self.tk or 0) == 0 then -- fairy lights take turns
			local on = (math.floor(t * 2.4) + b.light) % 3 ~= 0
			if on ~= b.on then b.on = on b.q.p.Color = on and b.q.color or b.q.color:Lerp(rgb(40, 24, 30), 0.6) end
		end
	end
	for i = #cfs, n2 + 1, -1 do cfs[i] = nil end
	if n2 > 0 then workspace:BulkMoveTo(move, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
end
function Vine:tint(color, k) -- k 1: fully that colour
	if self.dead or self.tk == k then return end
	self.tk, self.tc = k, color
	if not self.built then return end
	for _, s in ipairs(self.segs) do s.p.Color = s.color:Lerp(color, k) end
	if self.spike then self.spike.p.Color = self.spike.color:Lerp(color, k) end
	for _, b in ipairs(self.bits) do b.q.p.Color = b.q.color:Lerp(color, k * 0.8) end
end
function Vine:kill()
	if self.dead then return end
	self.dead = true
	if not self.built then return end
	local all = {}
	for i in ipairs(self.parts) do all[i] = PARKED end
	workspace:BulkMoveTo(self.parts, all, Enum.BulkMoveMode.FireCFrameChanged)
	for _, s in ipairs(self.segs) do release(s, true) end
	if self.spike then release(self.spike, true) end
	for _, b in ipairs(self.bits) do release(b.q, true) end
end

------------------------------------------------------------ the blossom
local Bloom = {}
Bloom.__index = Bloom
function V.bloom(look)
	local xmas = look and look.xmas
	local self = setmetatable({ petals = {}, core = piece("vnCore", nil, look), base = piece(xmas and "xmFir" or "vnBud"), star = xmas and 0.95 or nil }, Bloom)
	for ring = 1, 2 do
		for i = 1, 6 do
			local q = piece("vnPetal", xmas and (ring == 1 and rgb(214, 26, 46) or rgb(255, 74, 78)) or look and look ~= V.Look.Garden and look.petal or (ring == 1 and rgb(255, 255, 255) or rgb(236, 214, 255)), look)
			self.petals[#self.petals + 1] = { q = q, a = (i + ring * 0.5) / 6 * 2 * pi, ring = ring }
		end
	end
	return self
end
function Bloom:draw(cf, size, open) -- open: 0 a closed bud, 1 wide open
	if self.dead then return end
	local eye = workspace.CurrentCamera.CFrame
	local d = cf.Position - eye.Position
	self.missed = (self.missed or 3) + 1
	if self.missed < 4 and unseen(eye, d, d.Magnitude) then return end
	self.missed = 0
	for i, w in ipairs(self.petals) do
		local o = clamp(open * 1.25 - (w.ring == 1 and 0 or 0.25), 0, 1.12)
		local lean = rad(-9) + rad(w.ring == 1 and 66 or 40) * o + sin(os.clock() * 1.7 + i) * 0.03
		local s = size * (w.ring == 1 and 1 or 0.78)
		V.put(w.q, cf * A(0, w.a, 0) * CFrame.new(0, 0, s * 0.2) * A(lean, 0, 0), V3(s * 1.15, s, s))
	end
	V.put(self.core, cf, size * (self.star or 0.42) * clamp(open * 1.6, 0.05, 1))
	V.put(self.base, cf * CFrame.new(0, -size * 0.12, 0), size * 0.36)
end
function Bloom:fall(power) -- the petals come off and sail down
	if self.dead then return end
	self.dead = true
	release(self.core) release(self.base)
	for _, w in ipairs(self.petals) do
		local p, at = w.q.p, w.q.p.CFrame
		local v = (at.UpVector * V3(1, 0.3, 1)) * (power or 7) * (0.6 + rand() * 0.8) + V3(0, 3 + rand() * 4, 0)
		local pos, turn, ph = at.Position, at.Rotation, rand() * 6
		local size = p.Size
		FX.run(1.7 + rand() * 0.6, function(k, t, dt)
			v = V3(v.X * (1 - dt * 1.4), math.max(v.Y - 11 * dt, -5), v.Z * (1 - dt * 1.4))
			pos += (v + V3(sin(t * 4 + ph), 0, cos(t * 3.4 + ph)) * 2.2) * dt
			turn *= A(dt * 1.6, dt * 1.1, dt * 0.7)
			p.CFrame = CFrame.new(pos) * turn
			if k > 0.75 then p.Size = (size * (1 - (k - 0.75) * 4)):Max(TINY) end
		end, function() release(w.q) end)
	end
end
function Bloom:kill()
	if self.dead then return end
	self.dead = true
	release(self.core) release(self.base)
	for _, w in ipairs(self.petals) do release(w.q) end
end

------------------------------------------------------------ bits in the air
function V.leaves(pos, n, o) -- leaves (and a few petals) that burst out and flutter down
	o = o or {}
	local look = o.look or V.Look.Garden
	for i = 1, Perf.n(n) do
		local petal = i % 4 == 0
		local q = look.xmas and i % 3 == 0 and piece(i % 2 == 0 and "xmFlake" or "xmSweet") or piece(petal and "vnPetal" or "vnLeaf", petal and (look == V.Look.Garden and rgb(255, 255, 255) or look.petal) or (i % 2 == 0 and look.leaf or look.leaf2), look)
		local s = (o.size or 0.9) * (0.6 + rand() * 0.7)
		local d = V3(rand() - 0.5, (o.up or 0.3) + rand() * 0.6, rand() - 0.5).Unit
		local v = d * (o.power or 20) * (0.5 + rand() * 0.8) + (o.push or Vector3.zero)
		local at, ph = pos + d * (o.from or 0.6), rand() * 6
		local turn = A(rand() * 6, rand() * 6, rand() * 6)
		local spin = V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 13
		FX.run((o.life or 1.1) * (0.7 + rand() * 0.6), function(k, t, dt)
			local drag = 1 - math.min(1, dt * 3)
			v = V3(v.X * drag, math.max(v.Y * drag - 16 * dt, -6), v.Z * drag)
			at += (v + V3(sin(t * 5 + ph), 0, cos(t * 4 + ph)) * 2.5 * k) * dt
			turn *= A(spin.X * dt, spin.Y * dt, spin.Z * dt)
			later(q, CFrame.new(at) * turn, s * eyes(at) * math.min(1, k * 12) * (1 - math.max(0, k - 0.7) / 0.3) + 0.01)
		end, function() release(q) end)
	end
end
function V.dirt(pos, power, n, look) -- earth thrown up: clods and dust (or snow)
	power = power or 1
	if look and look.xmas then
		V.fling("xmSnow", nil, pos, math.ceil((n or 5) * 0.8), { size = 0.62 * power ^ 0.5, power = 17 * power ^ 0.5, fall = 58, up = 0.8, life = 0.8 })
		FX.burst(pos + V3(0, 0.4, 0), math.ceil(3 * power), { tex = "smoke", color = rgb(236, 244, 255), size = { { 0, 0.8 * power }, { 0.4, 2.6 * power }, { 1, 3.8 * power } }, fade = { { 0, 0.4 }, { 0.5, 0.7 }, { 1, 1 } }, life = { 0.45, 0.95 }, speed = { 3, 9 * power }, spread = Vector2.new(70, 180), drag = 3, accel = V3(0, 2, 0), spin = { -60, 60 }, add = 0, lit = 1, glow = 1.8 })
		V.flakes(pos + V3(0, 0.6, 0), math.ceil(3 * power), 7 * power ^ 0.5)
		return
	end
	for i = 1, Perf.n(math.ceil(n or 5)) do FX.shatter(pos, 1, { color = V.Dirt[i % 3 + 1], size = 0.55 * power ^ 0.5, power = 17 * power ^ 0.5, fall = 62, up = 0.75, life = 0.75, from = 0.4 }) end
	FX.burst(pos + V3(0, 0.4, 0), math.ceil(3 * power), { tex = "smoke", color = rgb(150, 116, 84), size = { { 0, 0.8 * power }, { 0.4, 2.6 * power }, { 1, 3.6 * power } }, fade = { { 0, 0.45 }, { 0.5, 0.72 }, { 1, 1 } }, life = { 0.45, 0.9 }, speed = { 3, 9 * power }, spread = Vector2.new(70, 180), drag = 3, accel = V3(0, 3, 0), spin = { -60, 60 }, add = 0, lit = 1, glow = 1.6 })
end
function V.flakes(pos, n, speed) -- snowflakes that drift down
	FX.burst(pos, n, { tex = "flake", color = rgb(255, 255, 255), size = { { 0, 0.2 }, { 0.15, 0.75 }, { 1, 0.45 } }, fade = { { 0, 0 }, { 0.7, 0.15 }, { 1, 1 } }, life = { 0.8, 1.6 }, speed = { speed * 0.4, speed }, drag = 2.2, accel = V3(0, -4, 0), spin = { -120, 120 }, add = 0.6, glow = 2.6 })
end
function V.snowfall(center, radius, high, secs, rate) -- it snows on one spot for a while. Returns what to destroy if it should stop earlier
	local a = FX.part(V3(radius * 1.8, 0.2, radius * 1.8), CFrame.new(center + V3(0, high, 0)), rgb(255, 255, 255), false, nil, 1)
	FX.emitter(a, { tex = "flake", color = rgb(255, 255, 255), size = { { 0, 0.1 }, { 0.1, 0.62 }, { 1, 0.5 } }, fade = { { 0, 0.1 }, { 0.8, 0.2 }, { 1, 1 } }, life = { high / 7, high / 5 }, speed = { 5, 7 }, spread = 14, face = Enum.NormalId.Bottom, spin = { -90, 90 }, rate = rate or 30, add = 0.6, glow = 2.4, shape = "Box" })
	task.delay(secs, FX.stopEmit, a, high / 5 + 0.2)
	return a
end
function V.sparkle(pos, look, n, size) -- pollen
	if look.xmas then V.flakes(pos, math.ceil((n or 8) * 0.5), 12) end
	FX.burst(pos, n or 8, { tex = "glow", color = { rgb(255, 250, 200), look.glow }, size = { size or 0.7, 0 }, life = { 0.4, 0.9 }, speed = { 4, 15 }, drag = 3, accel = V3(0, 3, 0), glow = 3 })
end

function V.fling(name, color, pos, n, o) -- any shape thrown about: drops, bits of shell, stones. o: size, power, life, up, push, from, fall
	local look
	if type(name) == "table" then name, look = name[1], name[2] end -- { shape, look }: the look may have its own shape for it
	for _ = 1, Perf.n(n) do
		local q = piece(name, color, look)
		local s = o.size * (0.55 + rand() * 0.8)
		local v = V3(rand() - 0.5, (o.up or 0.4) + rand() * 0.6, rand() - 0.5).Unit * o.power * (0.55 + rand() * 0.7) + (o.push or Vector3.zero)
		local at, turn = pos + v.Unit * (o.from or 0.5), A(rand() * 6, rand() * 6, 0)
		local spin = V3(rand() - 0.5, rand() - 0.5, rand() - 0.5) * 26
		FX.run((o.life or 0.6) * (0.75 + rand() * 0.5), function(k, _, dt)
			v += V3(0, -(o.fall or 78) * dt, 0)
			at += v * dt
			if name == "ccDrop" then turn = CFrame.lookAt(Vector3.zero, -v, V3(1, 0.1, 0)) * A(-pi / 2, 0, 0) else turn *= A(spin.X * dt, spin.Y * dt, spin.Z * dt) end
			later(q, CFrame.new(at) * turn, s * eyes(at) * (1 - FX.smooth((k - 0.6) / 0.4)) + 0.01)
		end, function() release(q) end)
	end
end

------------------------------------------------------------ the ground under a point
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
function V.ground(p, up, down)
	local skip = { folder, FX.folder }
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then skip[#skip + 1] = pl.Character end end
	local mobs = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("ActiveMobs")
	if mobs then skip[#skip + 1] = mobs end
	for _ = 1, 5 do
		ray.FilterDescendantsInstances = skip
		local r = workspace:Raycast(p + V3(0, up or 10, 0), V3(0, -(down or 60), 0), ray)
		if not r then return nil end
		local m = r.Instance:FindFirstAncestorOfClass("Model")
		if (r.Instance:IsA("Terrain") or r.Instance.CanCollide) and not (m and m:FindFirstChildOfClass("Humanoid")) then return r.Position, r.Normal end
		skip[#skip + 1] = m and m:FindFirstChildOfClass("Humanoid") and m or r.Instance
	end
	return nil
end

------------------------------------------------------------ body poses
-- They lie on top of whatever the character is doing: only the joints' Transform is touched, after the running animations.
-- Underneath there can be a stance (V.stance): how somebody holds a weapon and runs with it. "Blade" and "Blade2" are not joints: how the weapon in the right and left hand is turned (h.blades).
local LEGS = { LeftHip = true, LeftKnee = true, LeftAnkle = true, RightHip = true, RightKnee = true, RightAnkle = true, Root = true }
local posing = {} -- [character] = pose
local function joints(char)
	local t = {}
	for _, j in ipairs(char:GetDescendants()) do
		if (j:IsA("Motor6D") or j:IsA("AnimationConstraint")) and t[j.Name] == nil then t[j.Name] = j end
	end
	return t
end
local function cframeOf(d) return CFrame.new(d[4] or 0, d[5] or 0, d[6] or 0) * A(rad(d[1]), rad(d[2]), rad(d[3])) end
local built = setmetatable({}, { __mode = "k" })
local function build(def) -- a joint that a key does not name stays as it was in the key before
	if built[def] then return built[def] end
	local names, keys = {}, {}
	for _, k in ipairs(def.keys) do for j in pairs(k[2]) do names[j] = true end end
	local last = {}
	for i, k in ipairs(def.keys) do
		local c = {}
		for j in pairs(names) do c[j] = k[2][j] and cframeOf(k[2][j]) or last[j] or CFrame.identity end
		keys[i], last = { t = k[1], c = c, snap = k[3] }, c
	end
	built[def] = { names = names, keys = keys }
	return built[def]
end
-- def = { dur, keys = { { time, { Joint = { x, y, z, px, py, pz } } } }, fly = legs keep the pose in the air }; extra(joint, cframe, t) can change it
function V.pose(char, def, extra, hold)
	if not char or not char:FindFirstChildOfClass("Humanoid") then return { stop = function() end } end
	local old = posing[char]
	local h = { def = def, b = build(def), t = 0, extra = extra, hold = hold, w = old and old.w or 0, j = old and old.j or joints(char), hum = char:FindFirstChildOfClass("Humanoid"), legs = old and old.legs or 1, prev = old and old.last, last = {}, put = old and old.put or {} }
	posing[char] = h
	function h.stop() if not h.ending then h.ending, h.hold = h.t, false end end
	return h
end
function V.posing(char) return posing[char] end
local stances = {} -- [character] = { fn, joints }
function V.stance(char, fn) -- fn(dt) gives { Joint = CFrame }, { Joint = how much of it, 0 to 1 }; without fn it ends
	stances[char] = fn and { fn = fn, j = joints(char), put = {}, look = os.clock() + 2 } or nil
end
local function same(put, name, own) return put and put[name] and own:FuzzyEq(put[name], 1e-4) end
local function layStance(char, s, dt)
	if not char.Parent then stances[char] = nil return end
	if os.clock() > s.look then s.j, s.look = joints(char), os.clock() + 4 end -- clothes and bodies come in late
	local pose, much = s.fn(dt)
	local h = posing[char]
	for name, c in pairs(pose) do
		local j, k = s.j[name], much[name] or 0
		if j and (k > 0.002 or s.put[name]) then
			local own = j.Transform
			if same(s.put, name, own) or same(h and h.put, name, own) then own = CFrame.identity end -- no animation has moved it since
			if k > 0.002 then
				s.put[name] = own:Lerp(c, k)
				j.Transform = s.put[name]
			else
				s.put[name] = nil
				j.Transform = own
			end
		end
	end
end
RunService.PreSimulation:Connect(function(dt)
	for char, s in pairs(stances) do
		if not char.Parent then stances[char] = nil elseif posing[char] or not V.hidden(char) then layStance(char, s, dt) end
	end
	for char, h in pairs(posing) do
		local under = stances[char] and stances[char].put
		h.t += (h.freeze and os.clock() < h.freeze) and dt * 0.06 or dt -- a blow that lands stops for a blink
		local def, t = h.def, h.t
		local ending = h.ending and t - h.ending or (not h.hold and t - def.dur) or -1
		if not char.Parent or h.hum.Health <= 0 or ending > 0.2 then
			posing[char] = nil
			for name, c in pairs(h.put) do -- nobody else moves this joint (a dummy without animations): back to where it was
				local j = h.j[name]
				if j and j.Parent and j.Transform:FuzzyEq(c, 1e-4) then j.Transform = CFrame.identity end
			end
			continue
		end
		h.w = ending > 0 and 1 - ending / 0.2 or math.min(1, h.w + dt / 0.06)
		local free = def.fly or (h.hum.MoveDirection.Magnitude < 0.1 and h.hum.FloorMaterial ~= Enum.Material.Air)
		h.legs = clamp(h.legs + (free and dt or -dt) / 0.12, 0, 1)
		local keys = h.b.keys
		local i = 1
		while i < #keys and keys[i + 1].t <= t do i += 1 end
		local a, b = keys[i], keys[math.min(i + 1, #keys)]
		local k = b.t > a.t and clamp((t - a.t) / (b.t - a.t), 0, 1) or 1
		k = b.snap and k * k or FX.smooth(k)
		for name in pairs(h.b.names) do
			local j = h.j[name]
			local blade = name == "Blade" or name == "Blade2"
			if blade or j and j.Parent then
				local c = a.c[name]:Lerp(b.c[name], k)
				if h.extra then c = h.extra(name, c, t) or c end
				if h.prev and h.prev[name] and t < 0.09 then c = h.prev[name]:Lerp(c, t / 0.09) end -- slides over from the pose before
				h.last[name] = c
				if blade then h.blades = h.blades or {} h.blades[name] = c continue end
				local own = j.Transform
				if not (under and under[name]) and same(h.put, name, own) then own = CFrame.identity end
				h.put[name] = own:Lerp(c, h.w * (LEGS[name] and h.legs or 1))
				j.Transform = h.put[name]
			end
		end
	end
end)
-- the turn an arm needs to point at something in the world
function V.aim(char, side, at)
	local torso, arm = char:FindFirstChild("UpperTorso"), char:FindFirstChild(side .. "UpperArm")
	if not torso or not arm then return CFrame.identity end
	local d = torso.CFrame:VectorToObjectSpace(at - (torso.Position + torso.CFrame:VectorToWorldSpace(V3(side == "Right" and torso.Size.X / 2 or -torso.Size.X / 2, torso.Size.Y * 0.3, 0))))
	if d.Magnitude < 0.1 then return CFrame.identity end
	d = d.Unit
	local down = V3(0, -1, 0)
	local axis = down:Cross(d)
	if axis.Magnitude < 1e-3 then return d.Y < 0 and CFrame.identity or A(pi, 0, 0) end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(clamp(down:Dot(d), -1, 1)))
end
function V.hand(char, side)
	local h = char:FindFirstChild((side or "Right") .. "Hand") or char:FindFirstChild((side or "Right") .. " Arm")
	if h then return h.Position - h.CFrame.UpVector * h.Size.Y * 0.35 end
	local r = char:FindFirstChild("HumanoidRootPart")
	return r and r.Position
end
function V.now() return workspace:GetServerTimeNow() end
return V
