-- AbilityExhibits: every ability as a model you can turn around in the skin hall, made of the very same shapes as in the game.
-- M.build(id, look, char) gives { high, wide, draw(R, t), kill() }: R is where it stands (the front is +Z), t its own clock.
-- A skin needs nothing extra here as long as its look is known to VineFX: the shapes swap by themselves, like in a fight.
local RS = game:GetService("ReplicatedStorage")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local Stage = require(RS:WaitForChild("BossStage"))
local Coco = require(RS:WaitForChild("CocoMoves")).bits
local Trap = require(RS:WaitForChild("TrapMoves")).bits
local Sun = require(RS:WaitForChild("SunMoves")).bits
local Rose = require(RS:WaitForChild("RoseMoves")).bits
local Banana = require(RS:WaitForChild("BananaMoves")).bits
local Tomato = require(RS:WaitForChild("TomatoMoves")).bits
local Ruby = require(RS:WaitForChild("PomMoves")).Ruby
local Nut = require(RS:WaitForChild("NutMoves")).bits
local Kiwi = require(RS:WaitForChild("KiwiMoves")).bits
local Mush = require(RS:WaitForChild("MushMoves")).bits
local Onion = require(RS:WaitForChild("OnionMoves")).Look.Fresh
local V3, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, pi, rad, rand = math.sin, math.cos, math.pi, math.rad, math.random
local min, max, clamp, abs = math.min, math.max, math.clamp, math.abs
local UP, WHITE = V3(0, 1, 0), rgb(255, 255, 255)
local BACK = A(0, pi, 0) -- many things in the game look along -Z

local M = {}
M.Info = { -- name and one short line
	vine_grapple = { "Vine Grapple", "A living vine with a claw. Swing to it, or pull somebody in." },
	vine_cage = { "Vine Cage", "Locks everybody inside. Whoever tries to leave gets hurt." },
	vine_thicket = { "Wild Thicket", "Vines burst out all around and hold on to legs." },
	tomato = { "Tomato", "It really does not want to be thrown." },
	ketchup_slick = { "Ketchup Slick", "You skate on it. Everybody else falls over." },
	cherry_barrage = { "Cherry Tomato Barrage", "Six grumpy cherries, one after the other." },
	spring_onion = { "Spring Onion Bounce", "Pops out of the ground and throws you sky high." },
	onion_breath = { "Onion Breath", "One bite, and nobody wants to be near you." },
	onion_meditation = { "Onion Meditation", "Sit in the lotus while it rains stinky onions." },
	kiwi_disengage = { "Kiwi Disengage", "Bursts between your hands and pushes everybody away." },
	kiwi_toss = { "Kiwi Ball", "Every hit makes it bigger, faster and stronger." },
	kiwi_orbit = { "Kiwi Orbit", "Three kiwis circle around you and catch what is shot at you." },
	banana_surf = { "Banana Surf", "Faster and faster, and straight through the crowd." },
	peel_trap = { "Peel Trap", "The oldest trick in the garden." },
	banana_boomerang = { "Banana Boomerang", "Always comes back." },
	coconut_slam = { "Coconut Slam", "Two halves as gloves: every punch sends them flying." },
	coconut_shield = { "Coconut Shield", "Swallows the next hit, no matter how strong." },
	coconut_cannon = { "Coconut Cannon", "Three shots, and then you can fire yourself." },
	mushroom_cloud = { "Mushroom Cloud", "Inside you are invisible. Everybody else gets sick." },
	spore_guillotine = { "Spore Guillotine", "Let the mushroom ripen, then chop." },
	puff_mine = { "Puff Mine", "Better let it sleep." },
	walnut_wall = { "Walnut Wall", "Two big ones to hide behind, two small ones to shoot over." },
	walnut_helmet = { "Walnut Helmet", "Snaps shut, and you grow into a giant." },
	walnut_ram = { "Shellbreaker", "Smashes trees, rocks and whoever stands behind them." },
	rose_thorn = { "Rose Thorn", "Small, quiet and best from behind." },
	thorn_slash = { "Thorn Slash", "Cut, cut, spin." },
	petal_waltz = { "Crimson Waltz", "Throw the rose, then dance to it." },
	flytrap = { "Venus Flytrap", "Dig, burst out, chew. Then stay big for a while." },
	flytrap_sentry = { "Flytrap Sentries", "Two hungry guards. Keep them fed." },
	acid_puddle = { "Digestive Dissolve", "A pool that shuts like a mouth." },
	pomegranate = { "Pomegranate", "Splits open, and every seed pops on its own." },
	pomegranate_clone = { "Pomegranate Shadow", "Your shadow, with a crown. It does what you do." },
	ruby_rip = { "Ruby Rip", "Five sharp seeds on red threads. Pull them back." },
	watermelon_slam = { "Watermelon Slam", "The further you fall, the bigger the melon." },
	rolling_melon = { "Melon Rodeo", "Hold on tight." },
	watermelon_machinegun = { "Watermelon Minigun", "Spits seeds that grow into melons." },
	sunflower_beam = { "Sunflower Beam", "Melts one target from far, far away." },
	sunflower_orbs = { "Sunny Bloom", "One sharp turn. Three of the petals heal you." },
	sunflower_flash = { "Sunflare Flash", "Do not look at it." },
}

------------------------------------------------------------ poses of the person who shows it (degrees, see BossStage.Hero)
local POSE = {
	calm = Stage.Hero.calm,
	fists = { W = { 2, 6, 0 }, N = { 0, -6, 0 }, RS = { 62, 0, 40 }, RE = { 78, 0, 0 }, LS = { 74, 0, -40 }, LE = { 70, 0, 0 }, RH = { -8, 0, 11 }, RK = { -10, 0, 0 }, LH = { 14, 0, -11 }, LK = { -16, 0, 0 }, Y = 0.1 },
	surf = { R = { 0, -74, 0 }, W = { -16, 8, 0 }, N = { 6, 58, 0 }, RS = { 40, 0, 74 }, RE = { 24, 0, 0 }, LS = { 52, 0, -72 }, LE = { 18, 0, 0 }, RH = { 34, 0, 30 }, LH = { 34, 0, -30 }, RK = { -52, 0, 0 }, LK = { -52, 0, 0 }, RA = { 20, 0, -20 }, LA = { 20, 0, 20 }, Y = 0.55 },
	ride = { W = { -12, 0, 0 }, N = { 6, 0, 0 }, RS = { 30, 0, 78 }, RE = { 20, 0, 0 }, LS = { 30, 0, -78 }, LE = { 20, 0, 0 }, RH = { 30, 0, 14 }, LH = { 30, 0, -14 }, RK = { -48, 0, 0 }, LK = { -48, 0, 0 }, RA = { 18, 0, 0 }, LA = { 18, 0, 0 }, Y = 0.5 },
	brace = { R = { -12, 0, 0 }, W = { -8, 0, 0 }, N = { 8, 0, 0 }, RS = { 74, 0, 12 }, RE = { 36, 0, 0 }, LS = { 74, 0, -12 }, LE = { 36, 0, 0 }, RH = { -26, 0, 8 }, RK = { -14, 0, 0 }, LH = { 44, 0, -8 }, LK = { -48, 0, 0 }, Y = 0.36 },
	lotus = { W = { 2, 0, 0 }, N = { -8, 0, 0 }, RS = { 36, 0, 30 }, LS = { 36, 0, -30 }, RE = { 32, 0, 0 }, LE = { 32, 0, 0 }, RH = { 78, 0, 44 }, LH = { 78, 0, -44 }, RK = { -122, 0, -34 }, LK = { -122, 0, 34 } },
	proud = { W = { 6, 0, 0 }, N = { 6, 0, 0 }, RS = { 24, 0, 62 }, RE = { 96, 0, 0 }, LS = { 24, 0, -62 }, LE = { 96, 0, 0 }, RH = { 0, 0, 12 }, LH = { 0, 0, -12 }, RK = { -4, 0, 0 }, LK = { -4, 0, 0 }, Y = 0.04 },
	ghost = { W = { 6, 0, 0 }, N = { 14, 0, 0 }, RS = { -14, 0, 22 }, RE = { 24, 0, 0 }, LS = { -14, 0, -22 }, LE = { 24, 0, 0 }, RH = { 4, 0, 5 }, LH = { 14, 0, -4 }, RK = { -18, 0, 0 }, LK = { -34, 0, 0 }, RA = { -30, 0, 0 }, LA = { -30, 0, 0 } },
}

------------------------------------------------------------ what the exhibits are built with
local function kit(look, char)
	local X = { R = C(), look = look, list = {}, follow = {} }
	function X.p(name, color) return V.piece(name, color, look) end
	function X.v(o) o.look = o.look or look return V.vine(o) end
	function X.put(q, cf, s) V.put(q, X.R * cf, s) end
	function X.hold(v, fn) -- the leaves of a vine turn along with it
		if v.loc then v.right = X.R:VectorToWorldSpace(v.loc) end
		fn()
		v.loc = X.R:VectorToObjectSpace(v.right)
	end
	function X.vine(v, path, g, mul) X.hold(v, function() v:draw(function(u, k) return X.R * path(u, k) end, g or 1, mul) end) end
	function X.air(o, cf, size) -- particles out of a box
		local p = FX.part(size or 0.2, C(0, -400, 0), WHITE, false, nil, 1)
		X.follow[#X.follow + 1] = { p, cf }
		return FX.emitter(p, o)
	end
	function X.disc(tex, cf, size, color, o)
		local d = FX.disc(tex, C(0, -400, 0), size, color, o)
		X.follow[#X.follow + 1] = { d.part, cf }
		return d
	end
	function X.hero(scale) -- a copy of yourself that only moves when it is told to
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or not char:FindFirstChild("HumanoidRootPart") then return end
		local was = char.Archivable
		char.Archivable = true
		local m = char:Clone()
		char.Archivable = was
		if not m then return end
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("LuaSourceContainer") or d:IsA("LayerCollector") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Light") or d:IsA("Highlight") or d:IsA("ForceField") or d:IsA("Tool") then d:Destroy()
			elseif d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery, d.LocalTransparencyModifier, d.CastShadow = false, false, false, false, 0, true end
		end
		m.Name = "HallHero"
		local head = m:FindFirstChild("Head")
		if head then head.Transparency = 0 end
		-- everybody the same size, whatever the avatar (or a giant's helmet) looks like at the moment
		local box = m:FindFirstChild("HumanoidRootPart").Size.Y
		m:ScaleTo(m:GetScale() * (scale or 1) * 2 / max(box, 0.5))
		m.Parent = V.folder
		X.list[#X.list + 1] = m
		local Q = Stage.actor(m)
		local poses = {}
		function Q.at(cf, pose, mood)
			poses[pose] = poses[pose] or Stage.blend(POSE[pose], POSE[pose], 0)
			Q.set(X.R * cf * BACK, poses[pose], mood)
		end
		return Q
	end
	return X
end
local function breathe(t, k) k = k or 1 return function(n) if n == "W" then return V3(sin(t * 1.9) * 1.6, 0, 0) * k elseif n == "N" then return V3(sin(t * 1.9 + 1) * 1.6, sin(t * 0.7) * 6, 0) * k elseif n == "RS" or n == "LS" then return V3(sin(t * 1.9 + 0.5) * 2.4, 0, 0) * k end end end
local function bez(a, b, c, d, u) local k = 1 - u return a * k ^ 3 + b * 3 * k * k * u + c * 3 * k * u * u + d * u ^ 3 end
local function along(a, d) -- Y points along d
	d = d.Unit
	local x = d:Cross(V3(0, 0, 1))
	return CFrame.fromMatrix(a, (x.Magnitude > 0.05 and x or V3(1, 0, 0)).Unit, d)
end
local function ring(i, n, r, off) local a = i / n * 2 * pi + (off or 0) return a, V3(sin(a) * r, 0, cos(a) * r) end
local function hill(X, r, h, cf, color) local q = X.p("vnMound", color) return function() X.put(q, cf or C(0, 0.1, 0), V3(r, h, r)) end end
local function palm(X, at, high, size, nuts) -- the palm that shoots out of the ground
	local look = X.look
	local P = { trunk = X.v({ n = 8, r = 0.42 * size, tip = 0.6, seg = "ccRing", bare = true, lights = 8, thorn = 0.55 * size }), fronds = {}, nuts = {} }
	for i = 1, 9 do P.fronds[i] = { q = X.p("ccFrond", i % 2 == 0 and look.leaf or look.leaf2), a = i / 9 * 2 * pi, len = (3 + (i % 3) * 0.35) * size, hang = (i % 2) * 0.3, ph = i * 1.7 } end
	for i = 1, nuts do P.nuts[i] = look.xmas and V.piece("xmBauble" .. (i - 1) % 4 + 1) or V.piece("ccShell", look.shell) end
	P.star = look.xmas and V.piece("xmStar")
	return function(t)
		local sway = sin(t * 1.4) * 0.16
		local function path(u) return at + V3((0.5 * sin(u * 2.2) + sway * u * u) * size, high * u, 0) end
		X.vine(P.trunk, path)
		local cf = along(path(1), path(1) - path(0.88))
		for _, f in ipairs(P.fronds) do X.put(f.q, cf * A(0, f.a, 0) * C(0, -0.05, 0.12 * size) * A(rad(60) + f.hang + sin(t * 2.2 + f.ph) * 0.05, 0, 0), f.len) end
		for i, q in ipairs(P.nuts) do X.put(q, cf * A(0, i / #P.nuts * 2 * pi, 0) * C(0, -0.32 * size, 0.55 * size) * (P.star and A(pi, 0, 0) or C()), 0.95 * size) end
		if P.star then X.put(P.star, cf * C(0, 0.1 * size, 0) * A(0, t * 0.8, 0), 1.35 * size) end
	end
end

local E = {}
------------------------------------------------------------ Vine Plant
function E.vine_grapple(X)
	local look = X.look
	local main = X.v({ n = 24, r = 0.4, tip = 0.62, leaves = 11, leaf = 1.5, thorns = 8, thorn = 0.7, flowers = 4, flower = 1, bare = true, cane = 0.8 })
	local wrap = X.v({ n = 44, r = 0.13, tip = 0.8, bare = true, lights = 16, thorn = 0.5 })
	wrap:tint(look.tip, 0.55)
	local root2, root3 = X.v({ n = 9, r = 0.3, tip = 0.2, leaves = 3, leaf = 1 }), X.v({ n = 9, r = 0.26, tip = 0.2, leaves = 2, leaf = 1 })
	local bud, claws, soil = X.p("vnBud"), {}, hill(X, 1.5, 1.1, C(-1.2, 0.1, -1.4))
	for i = 1, 4 do claws[i] = X.p("vnClaw") end
	return 9, 4.4, function(t)
		soil()
		local s = sin(t * 1.3)
		local a, b, c, d = V3(-1.2, 0, -1.4), V3(-5.4, 5.6, -2.6), V3(0.4, 12.5 + s * 0.4, -2.2), V3(1.3 + s * 0.3, 5.7 + sin(t * 1.7) * 0.25, 2)
		local function path(u) return bez(a, b, c, d, u) + V3(0, 0, sin(u * 7 + t * 1.2) * 0.22 * sin(u * pi)) end
		X.vine(main, path)
		X.vine(wrap, function(u) local w = u * 34 local dir = (path(min(1, u + 0.01)) - path(max(0, u - 0.01))).Unit local x = dir:Cross(V3(0, 0, 1)).Unit local y = dir:Cross(x) return path(u) + (x * cos(w) + y * sin(w)) * (0.62 - 0.2 * u) end)
		X.vine(root2, function(u) return a + V3(u * 3.4, sin(u * 3) * 0.9, 0.9 + u * 0.8) end)
		X.vine(root3, function(u) return a + V3(-u * 2.2, sin(u * 3) * 0.7, u * 2.3) end)
		local grip = along(d, d - path(0.93)) * A(0, sin(t * 0.8) * 0.4, 0)
		local z, open = 2.7, 0.3 + 0.16 * sin(t * 2.1)
		X.put(bud, grip * C(0, -0.35 * z, 0), z * 0.62)
		for i, q in ipairs(claws) do X.put(q, grip * A(0, i / 4 * 2 * pi, 0) * C(-0.28 * z, -0.1 * z, 0) * A(0, 0, open), z * 0.72) end
	end
end
function E.vine_cage(X)
	local N, RAD, S = 12, 5.4, 0.52
	local bars, braids, look = {}, {}, X.look
	for i = 1, N do
		local a, out = ring(i, N, 1)
		bars[i] = { out = out, along = V3(out.Z, 0, -out.X), ph = i * 1.9, twist = i % 2 == 0 and 1 or -1, v = X.v({ n = 14, r = 0.38, tip = 0.3, leaves = 4, leaf = 1.15, thorns = 4, thorn = 0.65, flowers = i % 3 == 0 and 2 or 0, flower = 0.75, cane = 0.62 }) }
	end
	for i = 1, 2 do braids[i] = X.v({ n = 54, r = 0.2, tip = 0.8, leaves = 11, leaf = 0.95, flowers = look.xmas and 12 or 5, flower = look.xmas and 0.85 or 0.65, leafFrom = 0.04, lights = 16, thorn = 0.45 }) braids[i]:tint(look.tip, look.xmas and 0 or 0.25) end
	local crown = V.bloom(look)
	if look.xmas then X.air({ tex = "flake", color = WHITE, size = { { 0, 0.1 }, { 0.2, 0.42 }, { 1, 0.3 } }, fade = { { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }, life = { 1.8, 2.6 }, rate = 16, speed = { 2, 3 }, face = Enum.NormalId.Bottom, spread = 12, spin = { -60, 60 } }, C(0, 7, 0), V3(7, 0.2, 7)) end
	return 10.4, 6, function(t)
		for _, b in ipairs(bars) do
			X.vine(b.v, function(u)
				local r, y
				if u < 0.52 then local q = u / 0.52 r, y = RAD + 0.3 * sin(q * pi), 11.8 * S * q
				else local q = (u - 0.52) / 0.48 * pi / 2 r, y = 0.6 + (RAD - 0.6) * cos(q), (11.8 + 5.4 * sin(q)) * S end
				return b.out * r + b.along * (b.twist * (sin(u * 7 + b.ph) * 0.48 + sin(t * 1.3 + b.ph) * 0.06) * min(1, u * 5)) + V3(0, y - 0.2 * (1 - u), 0)
			end)
		end
		for i, v in ipairs(braids) do
			X.vine(v, function(u)
				local a = u * 2 * pi * 1.02 + i
				return V3(sin(a), 0, cos(a)) * (RAD + 0.28 + cos(a / (2 * pi) * N * pi + i * pi) * 0.5) + V3(0, (i == 1 and 2.3 or 4.9) + sin(a * 3 + i) * 0.4, 0)
			end)
		end
		crown:draw(X.R * C(0, 17.1 * S + sin(t * 1.6) * 0.06, 0) * A(0, t * 0.22, 0), 2.1, 0.94 + 0.06 * sin(t * 2.2))
	end
end
function E.vine_thicket(X)
	local look, list = X.look, {}
	local rng = Random.new(7)
	for i = 1, 17 do
		local big = i <= 6
		local a, out = ring(i, big and 6 or 11, big and 3.3 or 1.6 + rng:NextNumber() * 3.6, big and 0.3 or 1.1)
		local d = out.Unit
		list[i] = { big = big, p = out, out = d, side = V3(-d.Z, 0, d.X) * (i % 2 == 0 and 1 or -1), h = big and 5 + rng:NextNumber() * 2.4 or 2.2 + rng:NextNumber() * 1.6, ph = i * 1.3,
			v = X.v(big and { n = 20, r = 0.5, tip = 0.24, leaves = 5, leaf = 1.3, thorns = 5, thorn = 0.85, flowers = i % 2 == 0 and 2 or 0, flower = 0.95, cane = 0.6 } or { n = 11, r = 0.26, tip = 0.2, leaves = 3, leaf = 0.85, thorns = 3, thorn = 0.55, tree = 0.85, lights = 7 }) }
		list[i].soil = hill(X, big and 1.1 or 0.6, 0.8, C(out + V3(0, 0.05, 0)))
	end
	return 7.6, 5.8, function(t)
		for _, w in ipairs(list) do
			w.soil()
			local h, curl, sway = w.h, w.h * 0.25, sin(t * 1.9 + w.ph)
			X.vine(w.v, function(u)
				if look.xmas then
					local stem = w.big and min(1, u / 0.6) or u
					local p = w.p + V3(0, h * stem, 0) + w.out * stem * stem * h * 0.08 + w.side * sway * 0.2 * stem * stem
					if w.big and u > 0.6 then local a = (u - 0.6) / 0.4 * 3.5 p += w.out * ((1 - cos(a)) * curl) + V3(0, sin(a) * curl, 0) end
					return p
				end
				local stem = min(1, u / 0.48)
				local p = w.p + V3(0, h * sin(stem * 1.38), 0) + w.out * stem * stem * h * 0.16 + w.side * (sin(stem * 4 + w.ph) * 0.5 * stem + sway * 0.3 * stem * stem)
				if u > 0.48 then
					local q = (u - 0.48) / 0.52
					local a, r = q * (w.big and 7.2 or 5), curl * (1 - q) ^ 0.75 + 0.02
					p += w.out * (sin(a) * r) + V3(0, cos(a) * r - curl, 0) + w.side * q * 0.4
				end
				return p
			end)
		end
	end
end

------------------------------------------------------------ Coconut Palm
function E.coconut_slam(X)
	local look, hero, tree = X.look, X.hero(1.35), palm(X, V3(-3.4, 0, -2.2), 8.6, 1.15, 4)
	local set = {}
	for i, side in ipairs({ "Right", "Left" }) do
		local g = { i = i, side = side, shell = X.p("ccShell", look.shell), cuff = X.v({ n = 11, r = 0.15, tip = 0.5, seg = "ccRing", bare = true }), leaves = {} }
		for n = 1, 4 do g.leaves[n] = X.p("ccFrond", n % 2 == 0 and look.leaf or look.leaf2) end
		set[i] = g
	end
	local soil = hill(X, 1.3, 1, C(-3.4, 0.05, -2.2))
	return 10.4, 5, function(t)
		soil()
		tree(t)
		if hero then hero.at(C(1.2, 0, 0.8) * A(0, -0.18, 0), "fists", function(n) if n == "RS" then return V3(sin(t * 5) * 7, 0, 0) elseif n == "LS" then return V3(-sin(t * 5) * 7, 0, 0) elseif n == "W" then return V3(sin(t * 5) * 2, sin(t * 2.5) * 4, 0) end end) end
		for _, g in ipairs(set) do -- like the gloves in CocoMoves
			local h = hero and hero.model:FindFirstChild(g.side .. "Hand") or hero and hero.model:FindFirstChild(g.side .. " Arm")
			local arm = hero and hero.model:FindFirstChild(g.side .. "LowerArm") or h
			local cf = h and h.CFrame * C(0, h.Size.Y * 0.1, 0) or X.R * C(g.i == 1 and 2.4 or -1, 3.6, 1.6)
			local size = h and clamp(h.Size.X * 2.05, 1.9, 4) or 2.6
			V.put(g.shell, cf, size)
			local acf, high, w = arm and arm.CFrame or cf, arm and arm.Size.Y or 1.4, arm and arm.Size.X * 0.64 or 0.6
			g.cuff:draw(function(u) local a = u * 12 * (g.i == 1 and 1 or -1) return acf * V3(cos(a) * w, high * (-0.45 + u), sin(a) * w) end, 1)
			for n, q in ipairs(g.leaves) do V.put(q, cf * C(0, size * 0.05, 0) * A(0, n / 4 * 2 * pi + g.i, 0) * C(0, 0, size * 0.4) * A(rad(34) + sin(t * 3 + n) * 0.1, 0, 0), size * 0.66) end
		end
	end
end
function E.coconut_shield(X)
	local look, hero, xmas = X.look, X.hero(1.2), X.look.xmas
	local halves, tuft, S = {}, {}, 6.6
	for i = 1, 2 do halves[i] = xmas and V.piece(i == 1 and "xmBall" or "xmFace") or V.piece("ccShell", look.shell) end
	local hat, scarf = xmas and V.piece("xmHat"), xmas and X.v({ n = 16, r = 0.4, tip = 0.95, bare = true, lights = 12, thorn = 0.85 })
	for i = 1, xmas and 0 or 5 do tuft[i] = X.p("ccFrond", i % 2 == 0 and look.leaf or look.leaf2) end
	return 9, 4.4, function(t)
		if hero then hero.at(C(0, 0, 0), "calm") end
		local far = 0.07 + 0.07 * sin(t * 1.5) -- a small gap, so you see that somebody is inside
		local mid = C(0, 4.1 + sin(t * 1.5) * 0.06, 0) * A(0, 0, sin(t * 1.1) * 0.03) * BACK
		for i, q in ipairs(halves) do
			local s = i == 1 and -1 or 1
			X.put(q, mid * C(0, 0, -far * s) * A(s * pi / 2, 0, 0), V3(S, S * 1.02, S))
		end
		for i, q in ipairs(tuft) do X.put(q, mid * C(0, S * 0.47, 0) * A(0, i / 5 * 2 * pi, 0) * A(rad(38 + i % 2 * 16) + sin(t * 2.4 + i) * 0.07, 0, 0), S * 0.42) end
		if xmas then
			X.put(hat, mid * C(0, S * 0.41, 0) * A(sin(t * 2) * 0.03 - 0.1, pi, 0.04), S * 0.66)
			X.vine(scarf, function(u) local a = u * 2 * pi return mid * V3(sin(a) * S * 0.44, S * (-0.29 + 0.012 * sin(a * 3)), cos(a) * S * 0.44) end)
		end
	end
end
function E.coconut_cannon(X)
	local look = X.look
	local cart, barrel, wheels = X.p("ccCart"), X.p("ccBarrel"), { X.p("ccWheel"), X.p("ccWheel") }
	local pile, tuft = {}, {}
	for i = 1, 3 do pile[i] = look.xmas and { V.piece("xmGift" .. i) } or { V.piece("ccShell", look.shell), V.piece("ccShell", look.shell) } end
	for i = 1, 6 do tuft[i] = X.p("ccFrond", i % 2 == 0 and look.leaf or look.leaf2) end
	return 7.4, 4.8, function(t)
		local s = t % 5 - 3.6 -- now and then it kicks
		local kick = s > 0 and math.exp(-5 * s) * cos(s * 13) or 0
		local frame = C(0.6, 0, 0) * BACK * C(0, 0, kick * 0.7)
		X.put(cart, frame * C(0, 1.5, 0), 4)
		for i, w in ipairs(wheels) do X.put(w, frame * C((i == 1 and -1 or 1) * 1.75, 1.35, -0.2) * A(-kick * 0.6, 0, 0) * A(0, 0, pi / 2), 2.8) end
		local lift = 0.62 + sin(t * 0.7) * 0.06
		local bcf = frame * C(0, 2.6, 0) * A(-pi / 2 + lift, 0, 0) * C(0, -1.8 - kick * 0.6, 0)
		local sq = kick * 0.12
		X.put(barrel, bcf, V3(5.4 * (1 + sq), 5.4 * (1 - sq), 5.4 * (1 + sq)))
		for i, q in ipairs(tuft) do X.put(q, bcf * C(0, 0.35, 0) * A(0, i / 6 * 2 * pi, 0) * C(0, 0, 1.15) * A(rad(62) + sin(t * 2 + i) * 0.06, 0, 0), 1.9) end
		for i, n in ipairs(pile) do
			local cf = frame * C(-3.5, i == 3 and 1.95 or 0.74, 1.2 + (i == 3 and 0 or i == 1 and -0.76 or 0.76))
			if n[2] then for h = 1, 2 do X.put(n[h], cf * A(0, i * 1.9 + pi / 2, 0) * A(h == 1 and -pi / 2 or pi / 2, 0, 0), 1.5) end else X.put(n[1], cf * A(0, i * 0.5, 0), 1.6) end
		end
	end
end

------------------------------------------------------------ Tomato Plant
function E.tomato(X)
	local T, look = Tomato.newTomato(Tomato.Fresh), Tomato.Fresh
	local splat = X.p("pmSplat", look.juice)
	return 6.6, 3.6, function(t)
		local w = t % 6
		local fear = w > 4 and sin((w - 4) / 2 * pi) or 0 -- it remembers what is going to happen
		local hop = abs(sin(t * (2.2 + 0))) * 0.35 * (1 - fear)
		X.put(splat, C(0, 0.04, 0), V3(4.4, 1.2, 4.4))
		Tomato.drawTomato(T, X.R * C(sin(t * 40) * 0.08 * fear, 2.7 + hop, 0) * A(0.04, 0, sin(t * 2.2) * 0.07), 5.2, t * 0.4, fear)
	end
end
function E.ketchup_slick(X)
	local look = Tomato.Fresh
	local bottle, pool, drops = X.p("tmBottle"), { X.p("pmSplat", look.juice), X.p("pmSplat", look.juice), X.p("pmSplat", look.sauce) }, {}
	local rope = V.vine({ n = 48, r = 0.4, tip = 0.8, bare = true, look = { deep = look.sauce, mid = look.sauce, tip = look.sauce, leaf = look.sauce, leaf2 = look.sauce } })
	for i = 1, 3 do drops[i] = X.p("ccDrop", look.juice) end
	return 8.4, 4.8, function(t)
		X.put(pool[1], C(-1.2, 0.04, 0.6), V3(4.4, 1, 3.4))
		X.put(pool[2], C(2.2, 0.03, -0.5) * A(0, 2, 0), V3(2.4, 0.8, 2.2))
		X.put(pool[3], C(-2.6, 0.06, 1.2) * A(0, 1, 0), V3(1.8, 1, 1.5))
		local sq = 0.1 + 0.08 * sin(t * 3)
		local cf = C(2.3, 6.9 + sin(t * 1.5) * 0.15, -0.6) * A(0, 0, rad(128))
		X.put(bottle, cf, V3(6 * (1 + sq), 6, 6 * (1 - sq)))
		local from = cf * V3(0, 5.8, 0)
		X.vine(rope, function(u)
			local k = u / 0.36
			if u < 0.36 then return from:Lerp(V3(-3.4, 0.4, 0.2), k) + V3(-1.1 * sin(k * pi), 0.8 * sin(k * pi), 0) end
			local a = (u - 0.36) / 0.64
			return V3(-3.4 + 5.6 * a, 0.36, 0.2 + sin(a * 19) * 1.25 * (0.5 + 0.5 * a))
		end)
		for i, q in ipairs(drops) do local k = (t * 0.7 + i / 3) % 1 X.put(q, C(from - V3(0.3 * i, 5 * k * k, 0.2)), 0.5 * (1 - k) + 0.01) end
	end
end
function E.cherry_barrage(X)
	local stalk, fruit = X.p("tmTruss"), {}
	for i = 1, 6 do fruit[i] = X.p("tmCherry") end
	return 8.6, 3.6, function(t)
		local s = 7.4
		local cf = C(0, 8, 0) * A(0, 0, pi + sin(t * 1.2) * 0.07)
		X.put(stalk, cf, s)
		for i, q in ipairs(fruit) do
			local at = (cf * Tomato.place(i, s)).Position
			X.put(q, C(at + V3(0, -0.3, 0.35)) * A(sin(t * 3 + i * 2) * 0.1, (i % 2 == 0 and -1 or 1) * 0.35 + sin(t * 1.1 + i) * 0.2, sin(t * 2.6 + i * 2) * 0.14), 2.1 * (1 + 0.03 * sin(t * 5 + i)))
		end
	end
end

------------------------------------------------------------ Spring Onion
function E.spring_onion(X)
	local bulb, stalk, leaves = X.p("onWhite", Onion.tint), X.v({ n = 10, r = 0.62, tip = 0.66, look = Onion.stalk, seg = "onTube", bare = true }), {}
	local green = table.clone(Onion.stalk)
	green.deep = Onion.stalk.mid
	for i = 1, 6 do leaves[i] = { a = i / 6 * 2 * pi, len = 5 + i % 3 * 0.7, ph = i * 1.9, v = X.v({ n = 10, r = 0.46, tip = 0.08, look = green, seg = "onTube" }) } end
	local soil = hill(X, 1.7, 1)
	return 10.6, 4.2, function(t)
		soil()
		local k = t % 4
		local wob = k < 2 and math.exp(-2.4 * k) * sin(k * 13) or 0
		local f = 1 + wob * 0.16
		X.put(bulb, C(0, 1.5 * f, 0), V3(2.7 / f ^ 0.5, 2.7 * f, 2.7 / f ^ 0.5))
		local foot = 2.9 * f
		local top = V3(wob * 0.9 + sin(t) * 0.1, foot + 3.6 * f, 0)
		X.vine(stalk, function(u) return V3(0, foot, 0):Lerp(V3(-wob * 0.6, foot + 1.8 * f, 0), u):Lerp(V3(-wob * 0.6, foot + 1.8 * f, 0):Lerp(top, u), u) end)
		for _, l in ipairs(leaves) do
			local out = V3(sin(l.a), 0, cos(l.a))
			X.vine(l.v, function(u)
				local r = u * l.len
				return top + UP * (r * 0.92 - r * u * u * (0.88 + sin(t * 2 + l.ph) * 0.1 - wob * 0.4)) + out * (r * u ^ 0.5 * 0.68 + u * 0.3)
			end)
		end
	end
end
function E.onion_breath(X)
	local half, slice, lines, puffs = X.p("onHalf", Onion.tint), X.p("onBulb", Onion.tint), {}, {}
	for i = 1, 4 do lines[i] = X.v({ n = 11, r = 0.24, tip = 0.3, look = Onion.fume, seg = "onTube" }) for _, p in ipairs(lines[i].parts) do p.Transparency = 0.12 end end
	for i = 1, 7 do puffs[i] = { q = X.p("onPuff", Onion.stink:Lerp(Onion.stink2, (i % 3) * 0.3)), a = i * 2.4, r = 2.6 + i % 3 * 0.9 } puffs[i].q.p.Transparency = 0.22 end
	return 8.6, 5, function(t)
		X.put(half, C(0.9, 2.5 + sin(t * 1.4) * 0.12, 0.7) * A(0.95, 0.3, 0.1), 4.4)
		X.put(slice, C(-2.1, 1.6, -1) * A(0, 0.4, 0.35), 2.9)
		for i, v in ipairs(lines) do
			local x, z = (i - 2.5) * 1.35 + 0.5, (i % 2) * 0.9 - 0.4
			X.vine(v, function(u) return V3(x + sin(u * 8 - t * 2.4 + i * 1.6) * 0.42 * (0.4 + u), 3.4 + u * (4 + i % 2), z) end)
		end
		for i, p in ipairs(puffs) do
			local k = (t * 0.16 + i / 7) % 1
			local s = (0.8 + 1.7 * k) * min(1, k * 6, (1 - k) * 5) + 0.01
			X.put(p.q, C(sin(p.a) * p.r * (0.5 + 0.6 * k), 1.2 + k * 5.6, cos(p.a) * p.r * (0.5 + 0.6 * k)) * A(0, p.a + t * 0.6, 0), s)
		end
	end
end
function E.onion_meditation(X)
	local hero, outer, inner, rings, roots, sky = X.hero(1), {}, {}, {}, {}, {}
	for i = 1, 7 do outer[i] = X.p("onShell", Onion.tint) end
	for i = 1, 6 do inner[i] = X.p("onShell", Onion.tint) inner[i].p.Transparency = 0.35 end
	for i = 1, 3 do rings[i] = X.p("onRing", Onion.tint) end
	for i = 1, 6 do roots[i] = X.v({ n = 8, r = 0.32, tip = 0.12, look = Onion.root, seg = "onTube" }) end
	for i = 1, 8 do sky[i] = X.p("onPuff", Onion.storm:Lerp(Onion.storm2, (i % 3) / 3)) end
	local rain = {}
	for i = 1, 5 do rain[i] = X.p("onBulb", Onion.tint) end
	return 11.6, 5.8, function(t)
		local breath = sin(t * 1.7)
		for i, q in ipairs(outer) do X.put(q, A(0, i / 7 * 2 * pi, 0) * C(0, 0.1, 0.5) * A(rad(58 + 2 * breath), 0, 0), 4.6) end
		for i, q in ipairs(inner) do X.put(q, A(0, (i + 0.5) / 6 * 2 * pi, 0) * C(0, 0.3, 0.35) * A(rad(46 + 3 * breath), 0, 0), 4.6) end
		for i, v in ipairs(roots) do local a, out = ring(i, 6, 1, 0.4) local side = V3(-out.Z, 0, out.X) X.vine(v, function(u) return out * (1 + u * 4.6) + side * sin(u * 6 + i) * 0.5 * u + UP * (0.6 * sin(min(1, u * 1.06) * pi) + 0.08 - u * 0.2) end) end
		if hero then hero.at(C(0, 0.2 + breath * 0.12, 0), "lotus", breathe(t)) end
		for i, q in ipairs(rings) do X.put(q, C(0, 1.4 + i * 0.75 + 0.15 * sin(t * 2 + i), 0) * A(sin(t * 1.4 + i * 2.1) * 0.12, t * (i % 2 == 0 and -0.6 or 0.7), cos(t * 1.4 + i * 2.1) * 0.12), V3(3 + i * 0.45, 1.1, 3 + i * 0.45)) end
		for i, q in ipairs(sky) do local a, out = ring(i, 7, i == 8 and 0 or 2.9, t * 0.12) X.put(q, C(out + V3(0, 9.9 + sin(t + i) * 0.18 + (i == 8 and 0.6 or 0), 0)) * A(0, i, 0), i == 8 and 4.2 or 3.3) end
		for i, q in ipairs(rain) do local k = (t * 0.5 + i / 5) % 1 local a, out = ring(i * 2, 5, 2.6) X.put(q, C(out + V3(0, 9 - 8.6 * k * k, 0)) * A(k * 4, i, k * 3), 0.95 * min(1, k * 8, (1 - k) * 10) + 0.01) end
	end
end

------------------------------------------------------------ Kiwi Vine
function E.kiwi_disengage(X)
	local K, look = Kiwi.opened(Kiwi.Kiwi), Kiwi.Kiwi
	local splash, splat, rays, seeds = X.p("pmSplash", look.juice), X.p("pmSplat", look.juice), X.p("kwRays", look.bright), {}
	for i = 1, 10 do seeds[i] = X.p(i % 2 == 0 and "kwSeed" or "ccDrop", i % 2 == 0 and WHITE or look.juice) end
	return 8, 4.6, function(t)
		local k = (t * 0.45) % 1
		local open = 0.1 + 0.22 * (0.5 + 0.5 * sin(t * 1.6))
		X.put(splat, C(0, 0.04, 0), V3(5, 1.1, 5))
		X.put(splash, C(0, 0.05, 0) * A(0, t * 0.15, 0), V3(3.6, 1.6 + 0.3 * sin(t * 1.6), 3.6))
		local cf = C(0, 4.7, 0) * A(0.15, 0, 0.5 + 0.06 * sin(t))
		K.put(X.R * cf * A(0, t * 0.25, 0), V3(4.6, 4.6, 4.6), open)
		X.put(rays, cf * A(0, t * 0.3, 0), V3(3.1, 1, 3.1) * (0.9 + 0.1 * sin(t * 3)))
		for i, q in ipairs(seeds) do
			local j = (k + i / 10) % 1
			local a = i * 2.4
			X.put(q, cf * C(sin(a) * (2 + 2.8 * j), 0, cos(a) * (2 + 2.8 * j)) * A(j * 5, a, 0), 0.7 * min(1, j * 6, (1 - j) * 3) + 0.01)
		end
	end
end
function E.kiwi_toss(X)
	local look = Kiwi.Kiwi
	local flesh, skins, rays = X.p("kwFlesh", look.juice), {}, X.p("kwRays", look.bright)
	local FACES = { C(), A(pi, 0, 0), A(pi / 2, 0, 0), A(-pi / 2, 0, 0), A(0, 0, pi / 2), A(0, 0, -pi / 2) }
	for i = 1, 6 do skins[i] = X.p("kwSkin", look.tint) end
	return 7.6, 3.9, function(t)
		local s = t % 3
		local size = 5.6 * (1 + 0.1 * math.exp(-4 * s) * sin(s * 20))
		local hop = max(0, sin(min(1, s / 0.7) * pi)) * 0.8
		local cf = C(0, size * 0.52 + hop, 0) * A(0.3, 0, 0.35 + sin(t * 0.7) * 0.2)
		X.put(flesh, cf, size)
		for i, q in ipairs(skins) do X.put(q, cf * FACES[i], size * (1 + 0.04 * math.exp(-4 * s))) end
		X.put(rays, C(0, 0.06, 0) * A(0, t * 0.4, 0), V3(3.3, 0.6, 3.3) * (1 + 0.05 * sin(t * 3)))
	end
end
function E.kiwi_orbit(X)
	local hero, list = X.hero(1.15), {}
	for i = 1, 3 do list[i] = Kiwi.opened(Kiwi.Kiwi) end
	return 7.4, 5.8, function(t)
		if hero then hero.at(C(), "proud", breathe(t)) end
		for i, K in ipairs(list) do
			local a = i / 3 * 2 * pi + t * 0.9
			K.put(X.R * C(sin(a) * 4.4, 3.3 + sin(t * 2 + i * 2) * 0.3, cos(a) * 4.4) * A(0, a, 0) * A(pi / 2 + sin(t * 1.4 + i) * 0.2, 0, 0.2), V3(2.5, 2.5, 2.5), 0.13)
		end
	end
end

------------------------------------------------------------ Banana Tree
function E.banana_surf(X)
	local hero, board = X.hero(1.15), X.p("bnBoard")
	local foam = { X.p("pmSplash", Banana.Ripe.cream), X.p("pmSplash", Banana.Ripe.cream) }
	return 9, 5, function(t)
		local cf = C(0, 1.5 + sin(t * 2.4) * 0.22, 0) * A(rad(sin(t * 1.9) * 4 + 4), rad(35), rad(sin(t * 1.4) * 6))
		X.put(board, cf, 9.2)
		if hero then hero.at(cf * C(0, 0.55, 0), "surf", function(n) if n == "RS" then return V3(0, 0, sin(t * 2.4) * 9) elseif n == "LS" then return V3(0, 0, sin(t * 2.4) * 9) elseif n == "W" then return V3(sin(t * 2.4) * 3, 0, sin(t * 1.4) * 4) end end) end
		for i, q in ipairs(foam) do X.put(q, C(0, 0.02, 0) * A(0, rad(35), 0) * C(i == 1 and 1.1 or -1.1, 0, 2.2) * A(0, t * (i == 1 and 1 or -1), 0), V3(1.5, 0.9 + 0.35 * sin(t * 4 + i), 1.5)) end
	end
end
function E.peel_trap(X)
	local peels = {}
	for i = 1, 3 do peels[i] = Banana.newPeel(Banana.Ripe) end
	return 5.4, 5.6, function(t)
		local s = t % 4
		local slip = s < 0.8 and sin(s / 0.8 * pi) or 0
		peels[1].draw(X.R * C(0, 0.95 + slip * 0.5, 0) * A(0, slip * 0.5, 0), 5.6, 0.12 - 0.25 * slip, 0.02, t)
		peels[2].draw(X.R * C(-3.2, 0.5, -2.7) * A(0, 1, 0), 2.7, 0.1, 0.01, t)
		peels[3].draw(X.R * C(3.4, 0.5, -2.4) * A(0, 2, 0), 2.7, 0.1, 0.01, t + 2)
	end
end
function E.banana_boomerang(X)
	local rang, dots = X.p("bnRang"), {}
	for i = 1, 5 do dots[i] = X.p("bnSlice") end
	return 8.4, 4.6, function(t)
		local cf = C(0, 4.5 + sin(t * 1.5) * 0.25, 0) * A(rad(66), 0, 0.12)
		X.put(rang, cf * A(0, t * 1.1, 0), 7.4)
		for i, q in ipairs(dots) do local a = t * 1.1 - i * 0.42 - 0.6 X.put(q, cf * C(sin(a) * 3.9, 0, cos(a) * 3.9) * A(0, a, 0), 1.25 - i * 0.19) end
	end
end

------------------------------------------------------------ Mushroom
function E.mushroom_cloud(X)
	local look, shrooms, puffs = Mush.Fresh, {}, {}
	for i, s in ipairs({ { 0, -0.4, 5, 3.6 }, { -2.7, 1, 2.9, 2.3 }, { 2.7, 0.8, 3.4, 2.6 } }) do shrooms[i] = { m = Mush.newShroom(look), s = s } end
	for i = 1, 14 do puffs[i] = { q = X.p("onPuff", look.fog:Lerp(look.fog2, (i % 4) / 4)), a = i * 2.4, r = 2.4 + i % 4 * 1 } puffs[i].q.p.Transparency = 0.3 + (i % 3) * 0.1 end
	X.air({ tex = "glow", color = look.spore, size = { { 0, 0 }, { 0.3, 0.32 }, { 1, 0 } }, life = { 1.6, 2.8 }, rate = 9, speed = { 0.4, 1.2 }, spread = 60, face = Enum.NormalId.Top, accel = V3(0, 0.5, 0) }, C(0, 2, 0), V3(8, 2, 8))
	return 7.4, 5.8, function(t)
		for i, m in ipairs(shrooms) do Mush.drawShroom(m.m, X.R * C(m.s[1], 0, m.s[2]) * A(0, i, sin(t * 1.3 + i) * 0.05), m.s[3], m.s[4], 0.05 * sin(t * 2.4 + i * 2)) end
		for i, p in ipairs(puffs) do local a = p.a + t * 0.16 X.put(p.q, C(sin(a) * p.r, 0.5 + (i % 3) * 0.6 + sin(t * 0.9 + i) * 0.2, cos(a) * p.r) * A(0, i + t * 0.2, 0), 2 + (i % 3) * 0.55) end
	end
end
function E.spore_guillotine(X)
	local look, posts, hats = Mush.Fresh, {}, {}
	for i = 1, 2 do posts[i], hats[i] = X.p("muStem", look.post), X.p("muCap", look.tint) end
	local beam, blade, shroom, face = X.p("muBeam", look.post), X.p("muBlade", look.tint), Mush.newShroom(look), Mush.newFace(look)
	return 10.6, 4.4, function(t)
		local w, h = 5.4, 9.4
		for i, s in ipairs({ -1, 1 }) do
			X.put(posts[i], C(s * w / 2, -0.1, 0), V3(2.6, h, 2.6))
			X.put(hats[i], C(s * w / 2, h * 0.97 - 0.1, 0) * A(0, i * 2, 0), 2.5)
		end
		X.put(beam, C(0, h * 0.86, 0), V3(w, 3.8, 3.8))
		local k = t % 5
		local y = k < 3.4 and 5.2 + 0.05 * sin(t * 9) or k < 3.55 and 5.2 - 2.1 * ((k - 3.4) / 0.15) ^ 3 or k < 3.9 and 3.1 or 3.1 + 2.1 * FX.smooth((k - 3.9) / 1)
		X.put(blade, C(0, y, 0), V3(w * 0.8, 3.2, 4.4))
		local sq = k > 3.52 and k < 4.4 and 0.4 * math.exp(-4 * (k - 3.52)) or 0.03 * sin(t * 3)
		Mush.drawShroom(shroom, X.R * C(0, 0, 0), 1.9, 2.7, sq)
		Mush.drawFace(face, X.R * C(0, 1, 0.75), 0.36, 0.5, 0.6 + 0.4 * sin(t * 1.3), t)
	end
end
function E.puff_mine(X)
	local look = Mush.Fresh
	local body, cap, mouth, bubble, face = X.p("muBody", look.tint), X.p("muCap", look.tint), X.p("tmMouth", look.tint), X.p("ftBubble", rgb(200, 236, 255)), Mush.newFace(look)
	return 7.4, 4, function(t)
		local breath = sin(t * 1.9)
		local s, sq = 2.9, 0.05 * breath
		X.put(body, C(), V3(1.5 * (1 - sq * 0.5), 1.25 * (1 + sq), 1.5 * (1 - sq * 0.5)) * s)
		X.put(cap, C(0, 1.08 * s * (1 + sq), 0) * A(-0.06, 0, 0), V3(2.35, 1.95, 2.35) * s * (1 + 0.02 * breath))
		local open = 0.5 + 0.5 * breath
		X.put(mouth, C(0, 0.38 * s, 0.735 * s), V3(0.2 + 0.24 * open, 0.1 + 0.36 * open, 0.4) * s)
		X.put(bubble, C(0.16 * s, 0.46 * s, (0.78 + 0.12 * open) * s), max(0.01, 0.4 * s * (0.4 + 0.6 * open)))
		bubble.p.Transparency = 0.35
		Mush.drawFace(face, X.R * C(0, 0.72 * s, 0.68 * s), 0.27 * s, 0.32 * s, 0, t)
	end
end

------------------------------------------------------------ Walnut
function E.walnut_wall(X)
	local look, list = Nut.Fresh, { { -4.6, 3.1, 0.5 }, { -1.7, 6.2, -0.2 }, { 1.7, 5.9, -0.2 }, { 4.6, 3, 0.5 } }
	for i, n in ipairs(list) do n.q = Nut.newNut(look, i == 3) n.soil = hill(X, n[2] > 5 and 1.5 or 1, 0.9, C(n[1], 0.05, n[3])) end
	return 6.8, 6.4, function(t)
		for i, n in ipairs(list) do
			n.soil()
			local big = n[2] > 5
			local size = big and V3(3.7, n[2], 2.6) or V3(2.5, n[2], 2.1)
			Nut.drawNut(n.q, X.R * C(n[1], n[2] / 2 - 0.1, n[3]) * A(0, 0, sin(t * 1.1 + i * 2) * 0.012), size, i == 3 and 0.11 + 0.02 * sin(t * 1.6) or 0)
		end
	end
end
function E.walnut_helmet(X)
	local hero, helm, pads, look = X.hero(1.65), {}, {}, Nut.Gold
	for i = 1, 2 do helm[i], pads[i] = X.p("ntHelm", look.tint), X.p("ntHalf", look.tint) end
	return 10, 4.2, function(t)
		if not hero then return end
		hero.at(C(), "proud", breathe(t))
		local m = hero.model
		local head = m:FindFirstChild("Head")
		local k = t % 6
		local out = k > 4.4 and sin(clamp((k - 4.4) / 1.2, 0, 1) * pi) ^ 0.6 or 0 -- opens for a moment
		if head then
			local w = max(head.Size.Y, head.Size.Z, head.Size.X) * 1.62
			for i = 1, 2 do V.put(helm[i], head.CFrame * C((i == 1 and 1 or -1) * out * 1.5, head.Size.Y * 0.1 + out * 0.3, 0) * A(0, i == 2 and pi or 0, 0) * A(0, 0, -out * 0.35), V3(w, w * 1.02, w)) end
		end
		for i, side in ipairs({ "Right", "Left" }) do
			local arm, s = m:FindFirstChild(side .. "UpperArm"), i == 1 and 1 or -1
			if arm then
				local b = max(arm.Size.X, arm.Size.Z) * 1.75
				V.put(pads[i], arm.CFrame * C(s * arm.Size.X * 0.12, arm.Size.Y * 0.36, 0) * A(0, 0, pi / 2 - s * 0.5), V3(b * 0.95, b, b * 1.1))
			end
		end
	end
end
function E.walnut_ram(X)
	local hero, half, ram, look = X.hero(1.15), X.p("ntHalf", Nut.Fresh.tint), X.p("ntRam", Nut.Fresh.iron), Nut.Fresh
	return 7.4, 4.4, function(t)
		local push = max(0, sin(t * 1.6)) ^ 3 * 0.35
		if hero then hero.at(C(0, 0, -1.7 + push), "brace", breathe(t, 0.6)) end
		local size, f = 5.6, C(0, 3.1, 0.75 + push) * A(rad(-7), 0, 0)
		X.put(half, f * A(0, -pi / 2, 0), V3(size * 0.8, size * 1.14, size))
		X.put(ram, f, V3(size, size * 1.14, size * 0.8))
	end
end

------------------------------------------------------------ Rose Bush
local function petalRain(X, n, r, high) -- a few petals in the air around it
	local list = {}
	for i = 1, n do list[i] = X.p("roPetal", i % 3 == 0 and Rose.Fresh.blush or Rose.Fresh.petal) end
	return function(t)
		for i, q in ipairs(list) do
			local k = (t * 0.11 + i / n) % 1
			local a = i * 2.4 + t * 0.25
			X.put(q, C(sin(a) * r * (0.7 + (i % 3) * 0.2), high * (1 - k), cos(a) * r * (0.7 + (i % 3) * 0.2)) * A(t * 1.1 + i, a, sin(t + i)), 0.75 * min(1, k * 8, (1 - k) * 8) + 0.01)
		end
	end
end
function E.rose_thorn(X)
	local thorn, rain = X.p("roThorn", Rose.Fresh.tint), petalRain(X, 9, 2.8, 7.6)
	return 8.8, 3.4, function(t)
		rain(t)
		X.put(thorn, C(0.9, 1.5 + sin(t * 1.4) * 0.2, 0) * A(0, 0, 0.3) * A(0, t * 0.5, 0), V3(8.6, 6.4, 8.6))
	end
end
function E.thorn_slash(X)
	local blade, look, arcs = X.p("roBlade", Rose.Fresh.tint), Rose.Fresh, {}
	for i = 1, 3 do
		local a, e = X.p("roArc", look.arc), X.p("roEdge", look.edge)
		e.p.Material, a.p.Transparency, e.p.Transparency, a.p.CastShadow, e.p.CastShadow = Enum.Material.Neon, 0.3, 0.1, false, false
		arcs[i] = { a, e }
	end
	return 9.4, 4.8, function(t)
		X.put(blade, C(0, 1.1 + sin(t * 1.4) * 0.15, 0) * A(0, 0.5 + sin(t * 0.8) * 0.3, 0), V3(7.4, 7.4, 11))
		for i, q in ipairs(arcs) do
			local cf = C(0, 2.3 + i * 1.25, 0) * A(rad(({ 14, 18, 24 })[i]), 0, rad(({ 26, -24, 4 })[i])) * A(0, t * (i == 3 and -1.3 or 1.1) + i * 2.2, 0)
			local r = ({ 3.9, 3.5, 3 })[i] * (1 + 0.03 * sin(t * 3 + i))
			X.put(q[1], cf, V3(r, r * 2.2, r))
			X.put(q[2], cf, V3(r * 1.004, r, r * 1.004))
		end
	end
end
function E.petal_waltz(X)
	local rose, look, vines, rain, soil = Rose.newRose(Rose.Fresh), Rose.Fresh, {}, petalRain(X, 8, 4, 7), hill(X, 1.5, 1)
	for i = 1, 5 do local a, out = ring(i, 5, 1) vines[i] = { out = out, side = V3(-out.Z, 0, out.X), v = X.v({ n = 11, r = 0.24, tip = 0.3, look = look.vine, thorns = 6, thorn = 0.55, leaves = 4, leaf = 1 }) } end
	local stem = X.v({ n = 6, r = 0.36, tip = 0.8, look = look.vine, thorns = 5, thorn = 0.6, leaves = 2, leaf = 1.3, bare = true })
	return 7.8, 4.8, function(t)
		soil() rain(t)
		for i, w in ipairs(vines) do X.vine(w.v, function(u) return w.out * (0.4 + 3.6 * u) + w.side * sin(u * 4.4 + i) * 0.9 + UP * (sin(min(1, u * 1.15) * pi) * 1.4) end) end
		local sway = sin(t * 1.2) * 0.14
		X.vine(stem, function(u) return V3(sway * u, u * 2.7, 0) end)
		Rose.drawRose(rose, X.R * C(sway, 2.8, 0) * A(0.12, t * 0.2, sway * 0.4), 4.3, 0.86 + 0.12 * sin(t * 1.3))
	end
end

------------------------------------------------------------ Venus Flytrap
local function trap(X, s, o, base, high, reach, ph)
	local T = Trap.newTrap(Trap.Green, s, o)
	return function(t)
		t += ph or 0
		local k = t % 5
		local bite = k > 4 and k < 4.6 and sin((k - 4) / 0.6 * pi) or 0
		local open = k > 4.1 and k < 4.3 and 0.05 or 0.75 + 0.18 * sin(t * 1.9) + bite * 0.5
		local b = X.R * base * BACK
		local head = b * C(sin(t * 0.9) * 0.3, high + sin(t * 1.9) * 0.18, -reach - bite * 0.7) * A(rad(6 + 5 * sin(t * 1.3)) + bite * 0.2, sin(t * 0.7) * 0.25, 0)
		X.hold(T.neck, function() T:draw(b, head, { open = open, lift = o.lift, tongue = bite > 0 and 0 or 0.3 + 0.3 * sin(t * 1.1) }) end)
	end
end
function E.flytrap(X)
	local soil, big = hill(X, 2.6, 1.1), trap(X, 6.4, { links = 12, leaves = 4 }, C(0, 0.5, -0.8), 6.2, 1.4)
	return 9.8, 5, function(t) soil() big(t) end
end
function E.flytrap_sentry(X)
	local s1, s2 = hill(X, 1.5, 0.9, C(-2.5, 0.1, -0.2)), hill(X, 1.4, 0.9, C(2.6, 0.1, -1))
	local a, b = trap(X, 3.9, { leaves = 3 }, C(-2.5, 0.3, -0.4) * A(0, -0.3, 0), 4.6, 0.8), trap(X, 3.5, { leaves = 3 }, C(2.6, 0.3, -1.2) * A(0, 0.35, 0), 3.7, 0.7, 2.3)
	return 6.8, 5.2, function(t) s1() s2() a(t) b(t) end
end
function E.acid_puddle(X)
	local look = Trap.Green
	local pool, film, lobes, bubbles, junk = X.p("ftPool", look.acid), X.p("ftPool", look.acid2), { X.p("ftJawTop", look.tint), X.p("ftJawLow", look.tint) }, {}, {}
	for i = 1, 9 do bubbles[i] = X.p("ftBubble", i % 3 == 0 and look.acid or look.acid2) end
	for i = 1, 3 do junk[i] = X.p("ftBone") end
	X.air({ tex = "smoke", color = look.glow, size = { { 0, 0.4 }, { 0.5, 1.3 }, { 1, 1.9 } }, fade = { { 0, 1 }, { 0.25, 0.82 }, { 1, 1 } }, life = { 0.9, 1.7 }, rate = 8, speed = { 2, 3.4 }, spread = 14, face = Enum.NormalId.Top, spin = { -50, 50 }, add = 0.4 }, C(0, 0.4, 0), V3(7, 0.3, 7))
	return 6.4, 6, function(t)
		local angle = 0.62 + 0.08 * sin(t * 1.3)
		for i, q in ipairs(lobes) do X.put(q, C(0, 0.35, 0) * A(0, pi / 2 + (i == 2 and pi or 0), 0) * A(angle, 0, 0) * A(0, 0, pi), V3(9.4, 4.6, 6.4)) end
		X.put(pool, C(0, 0.12, 0), V3(4.3, 2.4, 4.3) * (1 + 0.012 * sin(t * 3)))
		X.put(film, C(0, 0.22, 0) * A(0, -t * 0.22, 0), V3(3.2, 1.2, 3.2))
		for i, q in ipairs(bubbles) do
			local k = (t * (0.5 + i % 3 * 0.13) + i * 0.37) % 1
			local n = math.floor(t * (0.5 + i % 3 * 0.13) + i * 0.37)
			local a, d = (n * 1.7 + i * 2.4), 0.6 + ((n * 0.37 + i * 0.61) % 1) * 2.7
			X.put(q, C(sin(a) * d, 0.3, cos(a) * d), (0.4 + (i % 3) * 0.28) * FX.out(min(1, k * 1.6)) * (k > 0.94 and 0.01 or 1) + 0.01)
		end
		for i, q in ipairs(junk) do local a = i * 2.1 + t * 0.24 X.put(q, C(sin(a) * (1.2 + i * 0.6), 0.42 + sin(t * 2.2 + i) * 0.06, cos(a) * (1.2 + i * 0.6)) * A(sin(t * 1.7 + i) * 0.3, a + i, 0.2), 1.1) end
	end
end

------------------------------------------------------------ Pomegranate Tree
local function husk(X, tint) -- the peel that opens like a flower
	local list = {}
	for i = 1, 5 do list[i] = X.p("pmHusk", tint or Ruby.skin) end
	return function(cf, size, open, turn)
		local o = rad(open)
		for i, q in ipairs(list) do X.put(q, cf * C(0, size * 0.33 * sin(min(o, pi / 2)), 0) * A(0, i / 5 * 2 * pi + (turn or 0), 0) * A(o, 0, 0), size) end
	end
end
function E.pomegranate(X)
	local peel, whole, splat, seeds = husk(X), X.p("pmFruit"), X.p("pmSplat", Ruby.juice), {}
	for i = 1, 14 do seeds[i] = X.p("pmAril", i % 3 == 0 and Ruby.bright or Ruby.aril) end
	return 7.6, 5, function(t)
		X.put(splat, C(-0.8, 0.04, 0), V3(4, 1, 4))
		peel(C(-0.8, 0.1, 0), 5, 42 + 3 * sin(t * 1.6), 0.3)
		for i, q in ipairs(seeds) do
			if i <= 9 then local a, r = i * 2.4, (i % 3) * 0.75 X.put(q, C(-0.8 + sin(a) * r, 1.7 + (2 - i % 3) * 0.55 + sin(t * 2 + i) * 0.05, cos(a) * r) * A(i, i * 2, 0), 1.35)
			else local k = (t * 0.3 + i / 5) % 1 local a = i * 2.4 X.put(q, C(-0.8 + sin(a) * (0.6 + 2.6 * k), 3 + 3.6 * sin(k * pi) - k, cos(a) * (0.6 + 2.6 * k)) * A(k * 7, a, 0), 1.05 * min(1, k * 6, (1 - k) * 6) + 0.01) end
		end
		X.put(whole, C(3.5, 1.35, 1) * A(0.1, 0.6, -0.28), 2.5)
	end
end
function E.pomegranate_clone(X)
	local hero, peel, crown, seeds = X.hero(1.2), husk(X), X.p("pmCrown", rgb(214, 150, 200)), {}
	for i = 1, 4 do seeds[i] = X.p("pmAril", Ruby.bright) end
	if hero then
		for _, d in ipairs(hero.model:GetDescendants()) do
			if d:IsA("BasePart") then d.Color, d.Material = rgb(74, 14, 34), Enum.Material.SmoothPlastic if d:IsA("MeshPart") then d.TextureID = "" end
			elseif d:IsA("SurfaceAppearance") or d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("Decal") then d:Destroy()
			elseif d:IsA("SpecialMesh") then d.TextureId = "" elseif d:IsA("BodyColors") then d:Destroy() end
		end
		local h = Instance.new("Highlight")
		h.FillColor, h.FillTransparency, h.OutlineColor, h.OutlineTransparency, h.DepthMode = rgb(126, 14, 48), 0.55, rgb(255, 92, 128), 0.1, Enum.HighlightDepthMode.Occluded
		h.Adornee, h.Parent = hero.model, hero.model
	end
	X.air({ tex = "glow", color = Ruby.glow, size = { { 0, 0 }, { 0.3, 0.45 }, { 1, 0 } }, life = { 0.9, 1.7 }, rate = 9, speed = { 1, 2.4 }, spread = 30, face = Enum.NormalId.Top }, C(0, 1, 0), V3(3, 0.3, 3))
	return 9.4, 4.4, function(t)
		peel(C(0, 0.1, 0), 3.9, 74 + 2 * sin(t * 1.6), 0.2)
		if not hero then return end
		hero.at(C(0, 1.4 + sin(t * 1.9) * 0.2, 0), "ghost", breathe(t, 1.6))
		local head = hero.model:FindFirstChild("Head")
		if head then V.put(crown, head.CFrame * C(0, head.Size.Y * 0.46, 0) * A(0, 0, rad(6)), 1.4) end
		for i, q in ipairs(seeds) do local a = i / 4 * 2 * pi + t * 1.1 X.put(q, C(sin(a) * 3.1, 4.4 + sin(t * 2 + i) * 0.5, cos(a) * 3.1) * A(t * 1.4 + i, t * 2 + i, 0.3), 0.95) end
	end
end
function E.ruby_rip(X)
	local list, core, splat = {}, X.p("pmFruit"), X.p("pmSplat", Ruby.juice)
	for i = 1, 5 do list[i] = { q = X.p("pmAril", Ruby.aril), line = FX.part(V3(0.1, 0.1, 1), C(0, -400, 0), Ruby.bright, true) } end
	return 7.4, 5.4, function(t)
		X.put(splat, C(0, 0.04, 0), V3(4.6, 1, 4))
		local at = V3(0, 2.1, -1.8)
		X.put(core, C(at) * A(0.4, 0, 0), 2.6)
		local k = t % 5
		local out = k < 3.6 and 1 or k < 4 and 1 - 0.7 * FX.inn((k - 3.6) / 0.4) or 0.3 + 0.7 * FX.back((k - 4) / 1)
		for i, w in ipairs(list) do
			local a = rad((i - 3) * 27)
			local p = at + V3(sin(a) * 5.4, 1.5 + cos(a) * 1.7, cos(a) * 3.8) * out + V3(0, sin(t * 2 + i) * 0.1, 0)
			X.put(w.q, along(p, p - at) * A(0, t * 0.7 + i, 0), V3(1.5, 2.7, 1.5))
			w.line.Size = V3(0.1, 0.1, (p - at).Magnitude)
			w.line.CFrame = X.R * CFrame.lookAt((p + at) / 2, p)
		end
	end
end

------------------------------------------------------------ Watermelon
local RED, LEAF, LEAF2 = rgb(255, 74, 96), V.Look.Garden.leaf, V.Look.Garden.leaf2
function E.watermelon_slam(X)
	local melon, splash, splat, wedges = X.p("wmMelon"), X.p("pmSplash", RED), X.p("pmSplat", RED), {}
	for i = 1, 8 do wedges[i] = X.p("wmWedge") end
	return 9.4, 5, function(t)
		local k = t % 4.5
		local y = k < 3 and 1 + 0.06 * sin(t * 2) or k < 3.25 and 1 - 0.62 * ((k - 3) / 0.25) ^ 2 or 0.38 + 0.62 * FX.smooth((k - 3.3) / 1.1)
		local hit = k > 3.22 and math.exp(-3.4 * (k - 3.22)) or 0
		X.put(splat, C(0, 0.04, 0), V3(5, 1.2, 5))
		X.put(splash, C(0, 0.04, 0) * A(0, 1, 0), V3(3.8, 1 + 2.4 * hit, 3.8))
		for i, q in ipairs(wedges) do X.put(q, A(0, i / 8 * 2 * pi + 0.2, 0) * C(0, 0.1, 1.2) * A(rad(50 + 14 * (i % 2) + 10 * hit), 0, 0), 3.6) end
		X.put(melon, C(0, 5.6 * y + 0.9, 0) * A(0.25, t * 0.5, 0.2), V3(5.4 * (1 + 0.12 * hit), 5.4 * (1 - 0.14 * hit), 5.4 * (1 + 0.12 * hit)))
	end
end
function E.rolling_melon(X)
	local melon, leaves, hero = X.p("wmMelon"), {}, X.hero(1.05)
	for i = 1, 3 do leaves[i] = X.p("vnLeaf", i == 2 and LEAF2 or LEAF) end
	return 12, 5, function(t)
		local r = 3.1
		local rot = A(t * 1.5, 0, 0) * A(0.4, 0.8, 0.3)
		local at = C(sin(t * 1.1) * 0.25, r, 0)
		X.put(melon, at * rot, r * 2)
		for i, q in ipairs(leaves) do X.put(q, at * rot * C(0, r * 0.97, 0) * A(0, i * 2.1, 0) * A(rad(70), 0, 0), r * 0.5) end
		if hero then hero.at(at * C(0, r * 0.98, 0) * A(0, 0, sin(t * 1.1) * 0.06), "ride", function(n)
			local s = sin(t * 7)
			if n == "RH" then return V3(s * 13, 0, 0) elseif n == "LH" then return V3(-s * 13, 0, 0) elseif n == "RK" then return V3(-max(0, s) * 20, 0, 0) elseif n == "LK" then return V3(-max(0, -s) * 20, 0, 0) elseif n == "RS" or n == "LS" then return V3(0, 0, sin(t * 2.2) * 12) end
		end) end
	end
end
function E.watermelon_machinegun(X)
	local body, barrel, bowl, collar, seeds, shots = X.p("wmMelon"), X.p("wmBarrel"), X.p("wmHalf"), {}, {}, {}
	for i = 1, 6 do collar[i] = X.p("vnLeaf", i % 2 == 0 and LEAF or LEAF2) end
	for i = 1, 4 do seeds[i], shots[i] = X.p("wmSeed"), X.p("wmSeed") end
	local grips = { X.v({ n = 9, r = 0.3, tip = 0.9, look = V.Look.Garden, bare = true }), X.v({ n = 9, r = 0.3, tip = 0.9, look = V.Look.Garden, bare = true }) }
	local turn, last = 0, 0
	return 7.4, 5.6, function(t)
		local ramp = 0.5 + 0.5 * sin(t * 0.8)
		turn += clamp(t - last, 0, 0.1) * (2 + 16 * ramp)
		last = t
		local s = 2.1
		local cf = C(0.4, 3.6 + sin(t * 1.4) * 0.12, -0.9) * A(0, 0.55, 0) * BACK * A(0.12, 0, sin(t * 40) * 0.012 * ramp)
		X.put(body, cf * A(-pi / 2, 0, 0) * A(0, 0.4, 0), V3(1.75, 2.3, 1.75) * s)
		X.put(barrel, cf * C(0, 0, -0.85 * s) * A(-pi / 2, 0, 0) * A(0, turn, 0), V3(1.25, 2.3, 1.25) * s)
		X.put(bowl, cf * C(0, 0.78 * s, 0.3 * s) * A(-0.2, 0, 0.12), V3(1.5, 1.4, 1.5) * s)
		for i, l in ipairs(collar) do X.put(l, cf * C(0, 0, -0.95 * s) * A(-pi / 2, 0, 0) * A(0, i / 6 * 2 * pi, 0) * C(0, 0, 0.5 * s) * A(rad(38), 0, 0), 0.95 * s) end
		for i, q in ipairs(seeds) do local k = (t * (0.6 + ramp) + i / 4) % 1 X.put(q, cf * C((0.5 - k) * 0.7 * s, (1 + sin(k * pi) * 0.8) * s, 0.3 * s) * A(k * 9, 0, k * 5), 0.42 * s) end
		for i, q in ipairs(shots) do local k = (t * 0.9 + i / 4) % 1 X.put(q, cf * C(0, 0, (-3.1 - 1.5 * k) * s) * A(-pi / 2, k * 9, 0), 0.9 * min(1, k * 8, (1 - k) * 3) + 0.01) end
		X.vine(grips[1], function(u) return cf * (V3(0, -0.75 * sin(u * pi) - 0.35, 0.35 + 0.8 * u) * s) end)
		X.vine(grips[2], function(u) return cf * (V3(-0.6 - 0.45 * sin(u * pi), 0.35, -0.35 - 0.85 * u) * s) end)
	end
end

------------------------------------------------------------ Sunflower
function E.sunflower_beam(X)
	local flower, soil = Sun.newFlower(Sun.Sun, 2.7, { stem = 0.42, links = 12, arms = 2, rosette = 6, leaf = 3.1 }), hill(X, 1.8, 1)
	local rings = {}
	for i = 1, 3 do rings[i] = X.p("snRing", Sun.Sun.ring) rings[i].p.Transparency = 0.15 end
	return 11.2, 5.2, function(t)
		soil()
		local heat = 0.45 + 0.35 * sin(t * 1.2)
		local base, head = X.R * C(0, 0.3, -1.2) * BACK, X.R * C(sin(t * 0.8) * 0.2, 7.6, 0.2) * BACK * A(rad(-3), 0, 0)
		X.hold(flower.stem, function() flower:draw(base, head, { heat = max(0.02, heat), turn = t * 0.5, open = 1 }) end)
		for i, q in ipairs(rings) do local k = (t * 0.5 + i / 3) % 1 V.put(q, head * C(0, 0, -1 - 3.6 * k) * A(pi / 2, 0, 0) * A(0, t, 0), max(0.05, (1.9 - k * 0.9) * min(1, k * 6, (1 - k) * 4))) end
	end
end
function E.sunflower_orbs(X)
	local hero, list, disc = X.hero(1.1), {}, X.p("snDisc")
	for i = 1, 12 do local special = i % 4 == 0 list[i] = { q = X.p(special and "snBlade" or "snPetal"), a = i / 12 * 2 * pi, special = special, len = special and 5 or 4.2, ph = i } end
	for i = 1, 12 do list[12 + i] = { q = X.p("snPetal"), a = (i + 0.5) / 12 * 2 * pi, len = 2.7, low = true, ph = i * 2 } end
	return 6.6, 6.4, function(t)
		if hero then hero.at(C(), "proud", breathe(t)) end
		local mid = C(0, 2.7, 0) * A(sin(t * 1.4) * 0.03, 0, cos(t * 1.4) * 0.03)
		for _, w in ipairs(list) do
			local a = w.a + (w.low and -t * 0.35 or t * 0.6)
			local cf = mid * A(0, a, 0) * C(0, w.low and -0.25 or 0, w.low and -1 or -1.4) * A(-pi / 2 + (w.low and 0.12 or -0.05) + sin(t * 2.4 + w.ph) * 0.03, 0, 0) * A(0, pi + (w.low and 0.1 or 0.24), 0)
			X.put(w.q, cf, V3(w.len * (w.special and 1.05 or 0.92), w.len, w.len))
		end
		X.put(disc, mid * C(0, -0.35, 0) * A(0, -t * 0.6, 0), 3)
	end
end
function E.sunflower_flash(X)
	local flower, look, rays = Sun.newFlower(Sun.Sun, 2.6, { stem = 0.4, arms = 2, leaf = 2.6, links = 10 }), Sun.Sun, {}
	for i = 1, 14 do rays[i] = X.p("snRay", i % 2 == 0 and look.white or look.gold) rays[i].p.Material, rays[i].p.Transparency, rays[i].p.CastShadow = Enum.Material.Neon, 0.25, false end
	local soil = hill(X, 1.6, 1)
	X.air({ tex = "glow", color = look.glow, size = { { 0, 0 }, { 0.3, 0.5 }, { 1, 0 } }, life = { 1, 1.9 }, rate = 10, speed = { 1, 3 }, spread = 180 }, C(0, 6, 0), V3(5, 5, 2))
	return 11, 5.6, function(t)
		soil()
		local power = 0.75 + 0.25 * sin(t * 1.9)
		local head = X.R * C(sin(t * 1.1) * 0.25, 6.4, 0) * BACK * A(0, 0, sin(t * 1.7) * 0.06)
		X.hold(flower.stem, function() flower:draw(X.R * C(0, 0.3, -0.7) * BACK, head, { heat = 0.6 * power, turn = t * 0.9, open = 1 }) end)
		for i, q in ipairs(rays) do
			local long = i % 2 == 0
			local a = i / 14 * 2 * pi + t * (long and 0.35 or -0.25)
			V.put(q, head * C(0, 0, 0.5) * A(0, 0, a) * C(0, 3.5, 0), V3(1.7, (long and 2.4 or 1.5) * power * (0.85 + 0.15 * sin(t * 5 + i)), 0.9))
		end
	end
end

------------------------------------------------------------ building one
local PITCH = { acid_puddle = 0.46, peel_trap = 0.36, sunflower_orbs = 0.4, vine_thicket = 0.24, ketchup_slick = 0.24, mushroom_cloud = 0.24, pomegranate = 0.26, thorn_slash = 0.26 } -- flat things are seen a little from above
local PLANT_LOOK = { ["Vine Plant"] = V.Look.Garden, ["Coconut Palm"] = Coco.Palm }
local function assemble(id, make, X)
	local was, was2 = V.track, FX.track
	V.track, FX.track = X.list, X.list
	local ok, high, wide, draw = pcall(make, X)
	V.track, FX.track = was, was2
	local out = { high = ok and high or 6, wide = ok and wide or 4, pitch = PITCH[id], kit = X }
	function out.kill() for _, p in ipairs(X.list) do p:Destroy() end table.clear(X.list) end
	if not ok then warn("AbilityExhibits " .. id .. ": " .. tostring(high)) out.kill() return end
	local broken = false
	function out.draw(R, t)
		if broken then return end
		X.R = R
		for _, f in ipairs(X.follow) do f[1].CFrame = R * f[2] end
		local fine, err = pcall(draw, t)
		if not fine then broken = true warn("AbilityExhibits " .. id .. ": " .. tostring(err)) end
	end
	return out
end
function M.build(id, plant, skin, char) -- skin: an id from PlantSkins, or nil for the ordinary look
	if E[id] then return assemble(id, E[id], kit(skin and V.Look[skin] or PLANT_LOOK[plant], char)) end
end
function M.custom(name, char, make) return assemble(name, make, kit(V.Look.Garden, char)) end -- something that is no ability (the weapon hall): make(X) returns high, wide, draw(t)
return M
