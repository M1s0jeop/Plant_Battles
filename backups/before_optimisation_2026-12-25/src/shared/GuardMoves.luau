-- GuardMoves: what blocking, a perfect parry and the dash look like. Only on the player's own screen.
-- Blocking: slim leaves grow around the body like a bud and turn slowly. Golden while the parry window is open, green after that.
-- The aura follows the attributes CombatBlocking and CombatParryWindow (CombatCoreHandler), the dash and the parry are announced through CombatEvent (CombatCoreClient).
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local bits = require(RS:WaitForChild("VineMoves")).bits
local mouse = require(RS:WaitForChild("BananaMoves"))
local sound = require(RS:WaitForChild("MelonMoves")).bits.sound
local Poses = require(RS:WaitForChild("WeaponPoses"))
local V3, rgb, C, A = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles
local sin, cos, pi, rand, rad = math.sin, math.cos, math.pi, math.random, math.rad
local clamp, max = math.clamp, math.max
local UP, FLAT = V3(0, 1, 0), V3(1, 0, 1)
local lp = Players.LocalPlayer
local M = {}

local GREEN, GREEN2, GOLD, GOLD2 = rgb(126, 214, 96), rgb(74, 172, 84), rgb(255, 216, 96), rgb(255, 184, 62)
local LEAVES = 7
local CLEAR = 0.38 -- the leaves let the light through
local function rootOf(m) return m and m.Parent and m:FindFirstChild("HumanoidRootPart") end
local function inEyes(char) return char == lp.Character and mouse.firstPerson() end
local function feetOf(char)
	local r, h = rootOf(char), char:FindFirstChildOfClass("Humanoid")
	return r.Position - UP * ((h and h.HipHeight > 0 and h.HipHeight or 2) + r.Size.Y / 2)
end

------------------------------------------------------------ the aura
local auras = {} -- [character]
local function stand(char, on) -- the pose behind it
	local h = V.posing(char)
	if on then
		if h and h.guard and not h.ending then return h end
		h = V.pose(char, Poses.Guard, nil, true)
		h.weapon, h.guard = true, true
		return h
	elseif h and h.guard then h.stop() end
end
M.stand = stand
local function grow(char)
	local G = { char = char, k = 0, gold = 1, a = rand() * 6, leaves = {}, ring = FX.disc("ring", C(0, -400, 0), 1, GOLD, { glow = 1.6 }) }
	for i = 1, LEAVES do
		local q = V.piece("vnLeaf", GOLD)
		q.p.CastShadow, q.p.Transparency = false, CLEAR
		G.leaves[i] = { q = q, a = i / LEAVES * 2 * pi, s = 0.9 + (i % 3) * 0.12, late = (i % 3) * 0.12 }
	end
	auras[char] = G
	return G
end
local function wither(G)
	auras[G.char] = nil
	for _, l in ipairs(G.leaves) do l.q.p:Destroy() end
	G.ring.kill()
end
RunService:BindToRenderStep("GuardAura", Enum.RenderPriority.Camera.Value + 11, function(dt)
	for _, p in ipairs(Players:GetPlayers()) do
		local char = p.Character
		if char and char:GetAttribute("CombatBlocking") and not auras[char] and rootOf(char) and not bits.far(rootOf(char).Position, 170) then
			grow(char)
			sound("rustle", rootOf(char), 0.3, 1.15, 0.3)
			if p ~= lp then stand(char, true) end
		end
	end
	for char, G in pairs(auras) do
		local root = rootOf(char)
		local on = root and char:GetAttribute("CombatBlocking")
		G.k = clamp(G.k + dt / (on and 0.13 or -0.16), 0, 1)
		if not root or not on and G.k <= 0 then
			if root and char ~= lp.Character then stand(char, false) end
			wither(G)
			continue
		end
		if not on and char ~= lp.Character then stand(char, false) end
		local gold = char:GetAttribute("CombatParryWindow") and 1 or 0
		G.gold += (gold - G.gold) * (1 - math.exp(-14 * dt))
		G.a += dt * (0.9 + 3.2 * G.gold)
		local feet, fp, t = feetOf(char), inEyes(char), os.clock()
		local tall = root.Position.Y - feet.Y
		local high, wide = tall * (fp and 0.95 or 1.42), fp and 3 or 2.2
		for i, l in ipairs(G.leaves) do
			local k = FX.back(clamp(G.k * 1.24 - l.late, 0, 1))
			local lean = rad(26 - 42 * k) + sin(t * 2.2 + i) * 0.03 -- closed at first, then it opens like a cup
			local s = max(0.01, high * l.s * k)
			V.put(l.q, C(feet + UP * 0.15) * A(0, G.a + l.a, 0) * C(0, 0, -wide * (0.45 + 0.17 * k)) * A(lean, 0, 0), V3(s * 0.42, s, s * 0.6))
			local c = (i % 2 == 0 and GREEN or GREEN2):Lerp(i % 2 == 0 and GOLD or GOLD2, G.gold)
			if c ~= l.c then l.c = c l.q.p.Color = c end
		end
		G.ring.part.CFrame = C(feet + UP * 0.12)
		G.ring.set(wide * 2.5 * (0.7 + 0.3 * G.k), 0.45 + 0.55 * (1 - G.k))
		if G.goldRing ~= (G.gold > 0.5) then
			G.goldRing = G.gold > 0.5
			for _, i in ipairs(G.ring.img) do i.ImageColor3 = G.goldRing and GOLD or GREEN end
		end
	end
end)

-- a perfect parry: the bud bursts open, the weapon sweeps the blow away
function M.parry(char)
	local root = rootOf(char)
	if not root then return end
	local G = auras[char]
	local feet = feetOf(char)
	if G then
		for _, l in ipairs(G.leaves) do
			local at = l.q.p.Position
			V.leaves(at, 1, { size = 1.1, power = 8, push = ((at - root.Position) * FLAT).Unit * 20, life = 0.8 })
		end
		G.k = 0
	end
	local h = V.pose(char, Poses.Parry)
	h.weapon = true
	bits.wave(feet, GOLD, 2, 15, 0.34, 2.2)
	FX.burst(root.Position, 12, { tex = "glow", color = { GOLD, rgb(255, 250, 214) }, size = { { 0, 0.5 }, { 1, 0 } }, life = { 0.3, 0.7 }, speed = { 8, 24 }, drag = 4, glow = 3 })
	sound("thud", root, 0.55, 1.3)
	sound("whoosh", root, 0.45, 0.8)
end
function M.blocked(char) -- a blow is caught: the bud trembles
	local G, root = auras[char], rootOf(char)
	if not root then return end
	if G then G.k = 0.72 end
	V.leaves(root.Position + UP, 2, { size = 0.6, power = 9 })
	sound("knock", root, 0.35, 0.9)
end
function M.broken(char)
	local root = rootOf(char)
	if not root then return end
	V.leaves(root.Position, 9, { size = 1, power = 18 })
	sound("thud", root, 0.6, 0.8)
	sound("rustle", root, 0.4, 0.8)
end

------------------------------------------------------------ the dash
local function ghost(char, clear, life, color) -- a pale copy of the body that stays behind
	local parts = {}
	for _, p in ipairs(char:GetChildren()) do
		if p:IsA("BasePart") and p.Transparency < 0.9 and p.Name ~= "HumanoidRootPart" then
			local c = p:Clone()
			for _, d in ipairs(c:GetChildren()) do if d:IsA("SpecialMesh") then d.TextureId = "" else d:Destroy() end end
			if c:IsA("MeshPart") then c.TextureID = "" end
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
			c.Material, c.Color, c.Transparency, c.LocalTransparencyModifier = Enum.Material.SmoothPlastic, color, clear, 0
			c.Parent = V.folder
			parts[#parts + 1] = c
		end
	end
	FX.run(life, function(k) for _, c in ipairs(parts) do c.Transparency = clear + (1 - clear) * k end end, function() for _, c in ipairs(parts) do c:Destroy() end end)
end
function M.dash(char, dir)
	local root = rootOf(char)
	if not root or bits.far(root.Position, 230) then return end
	local fp = inEyes(char)
	local l = root.CFrame:VectorToObjectSpace(dir)
	local way = math.abs(l.X) > math.abs(l.Z) and (l.X > 0 and "R" or "L") or l.Z > 0 and "B" or "F"
	local h = V.pose(char, Poses.Dash[way])
	h.weapon = true
	local feet = feetOf(char)
	V.leaves(feet + UP * 0.4, 6, { size = 0.62, power = 9, push = -dir * 13, up = 0.4, life = 0.9 })
	FX.burst(feet + UP * 0.4, 5, { tex = "smoke", color = rgb(236, 236, 220), size = { { 0, 0.7 }, { 0.4, 2.2 }, { 1, 3 } }, fade = { { 0, 0.4 }, { 0.5, 0.7 }, { 1, 1 } }, life = { 0.3, 0.6 }, speed = { 3, 9 }, spread = 70, drag = 4 })
	local side = dir:Cross(UP)
	for i = -1, 1 do -- wind along the body
		local off = side * i * (fp and 2.2 or 1.15) + UP * (i == 0 and (fp and -2.2 or 1.7) or fp and -1 or -0.4 + rand())
		FX.ribbon(function() local r = rootOf(char) return (r or root).Position + off - dir * 0.6 end, 0.24, rgb(240, 255, 232), 0.3, 0.2, { glow = 1.6, fade = 0.35 })
	end
	if not fp then
		for i = 0, 2 do FX.after(0.035 + i * 0.06, function() if rootOf(char) then ghost(char, 0.62 + i * 0.05, 0.28, rgb(196, 240, 176)) end end) end
	end
	FX.after(0.2, function() -- the feet catch it
		local r = rootOf(char)
		local g = r and V.ground(r.Position, 1, 6)
		if g then FX.burst(g + UP * 0.3, 3, { tex = "smoke", color = rgb(236, 232, 214), size = { { 0, 0.5 }, { 0.4, 1.6 }, { 1, 2.2 } }, fade = { { 0, 0.45 }, { 0.5, 0.75 }, { 1, 1 } }, life = { 0.25, 0.5 }, speed = { 3, 7 }, spread = 60, drag = 4 }) end
	end)
	sound("whoosh", root, 0.42, 1.2)
	sound("rustle", root, 0.22, 1.2, 0.3)
end
return M
