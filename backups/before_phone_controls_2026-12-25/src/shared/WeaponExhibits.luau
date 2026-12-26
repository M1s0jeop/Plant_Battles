-- WeaponExhibits: what stands on the turntable of the weapon hall: a weapon, yourself fighting with it, and an egg in its nest that you can hatch.
-- Every function gives { high, wide, draw(R, t), kill() } for Showcase.show, made with the kit of AbilityExhibits.
local RS = game:GetService("ReplicatedStorage")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local Rules = require(RS:WaitForChild("WeaponRules"))
local Poses = require(RS:WaitForChild("WeaponPoses"))
local Weapons = require(RS:WaitForChild("WeaponMoves"))
local Exhibits = require(RS:WaitForChild("AbilityExhibits"))
local V3, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, pi, rad, rand = math.sin, math.cos, math.pi, math.rad, math.random
local clamp, max, min = math.clamp, math.max, math.min
local UP = V3(0, 1, 0)
local M = {}
M.Color = { Common = rgb(104, 214, 96), Rare = rgb(84, 176, 255), Legendary = rgb(255, 200, 60) }

local function place(id, size, t, spread) -- where a weapon hangs: the right one and, for the trowels, the left one
	local bob = C(0, 0.16 * sin(t * 1.5), 0)
	if id == "twins" then return bob * C(-1.15 * spread, 0.62 * size, 0.2) * A(0, 0, rad(-24)) * A(0, pi / 2, 0), bob * C(1.15 * spread, 0.62 * size, -0.2) * A(0, 0, rad(24)) * A(0, pi / 2, 0) end
	if id == "thornbow" then return bob * C(0, 2.7, 0) * A(rad(62), 0, 0) end
	local down = id == "maul" and 2.1 or id == "stinger" and 1.3 or 1.15 -- how much of it is below the hand
	return bob * C(0, 0.7 + down * size, 0) * A(0, 0, rad(-9)) * A(0, pi / 2, 0)
end
local HIGH = { sword = 7.2, thornsteel = 7.4, katana = 8.4, twins = 6.4, maul = 7.6, thornbow = 5.6, wand = 6.8, stinger = 7.4 }
local SIZE = { sword = 1.32, thornsteel = 1.24, katana = 1.06, twins = 2.1, maul = 0.98, thornbow = 1.75, wand = 1.5, stinger = 1.16 }

------------------------------------------------------------ the weapon alone, with a soft ring of its rarity on the table
function M.weapon(id)
	return Exhibits.custom("weapon " .. id, nil, function(X)
		local W = Weapons.make(id)
		local tint = M.Color[Rules.Weapons[id].rarity]
		X.disc("ring", C(0, 0.12, 0), 5.4, tint, { glow = 1.6 })
		X.air({ tex = "glow", color = tint, size = { { 0, 0 }, { 0.3, 0.3 }, { 1, 0 } }, life = { 1.6, 2.6 }, speed = { 0.8, 1.8 }, spread = 14, rate = 7, face = Enum.NormalId.Top, glow = 3 }, C(0, 0.3, 0), V3(4, 0.2, 4))
		return HIGH[id], id == "twins" and 3.2 or 2.6, function(t)
			local a, b = place(id, SIZE[id], t, 1)
			W.draw(X.R * a, X.R * (b or a), SIZE[id], { cells = 5, flash = 0 })
		end
	end)
end

------------------------------------------------------------ you, fighting with it
function M.action(id, char)
	return Exhibits.custom("fight " .. id, char, function(X)
		local W, Q = Weapons.make(id), X.hero(1)
		local def, acts, look = Rules.Weapons[id], Poses.Act[id], Weapons.Look[id]
		local tick = def.kind == "tick"
		local plan, at = {}, 0.9 -- when which blow starts
		if not tick then
			for i, act in ipairs(acts) do
				local s = def.steps and def.steps[i] or def.shot
				plan[i] = { at = at, act = act, s = s }
				at += max(s.cd, act.pose.dur * 0.8) * 1.15
			end
		end
		local round = tick and 5 or at + 1.1
		local flies = {}
		if tick then for i = 1, 7 do flies[i] = { q = X.p("wpLamp", i % 2 == 0 and rgb(214, 255, 120) or rgb(255, 240, 130)), a = i * 2.4, u = i / 7 } flies[i].q.p.Material = Enum.Material.Neon end end
		local bolt = def.kind == "shot" and X.p("wpThorn")
		local done, lap = 0, 0
		return 7.4, tick and 5 or 4.6, function(t)
			local n = math.floor(t / round)
			if n ~= lap then lap, done = n, 0 end
			local now = t % round
			local pose, u, k, cells = nil, 0, 0, 5
			if tick then
				k = clamp((now - 0.8) / 0.12, 0, 1) * clamp((4.4 - now) / 0.25, 0, 1)
				pose = acts[1].pose
			end
			for i, p in ipairs(plan) do
				local x = now - p.at
				if x >= 0 then
					cells = 5 - i
					pose, u = p.act.pose, x
					k = clamp(x / 0.06, 0, 1) * (1 - clamp((x - pose.dur) / 0.2, 0, 1))
					if done < i then
						done = i
						local R = X.R
						local front = R * A(0, pi, 0)
						for _, a in ipairs({ p.act.arc or false, p.act.arc2 or false }) do
							if a then FX.after(a.late or 0.03, function() Weapons.arc(function() return front * C(0, 2.7, 0.6) end, look, { radius = min(7.5, p.s.range * 0.5), dir = a.dir, tilt = a.tilt, lift = 8, wide = a.wide, thin = a.thin or 0.85, dur = 0.28 }) end) end
						end
						if p.s.splash then
							FX.after(p.s.late, function()
								local g = (R * C(0, 0.1, 3.2)).Position
								V.dirt(g, 0.8, 5)
								local d = FX.disc("ring", C(g + UP * 0.2), 1, look.glow, { glow = 2.2 })
								FX.run(0.34, function(q) d.set(1 + 8 * FX.out(q), q ^ 1.5) end, d.kill)
							end)
						end
					end
				end
			end
			local back = #plan > 0 and now - plan[#plan].at - 0.6 or 0
			if def.kind == "charge" and back > 0 then cells = min(5, back * 6) end
			local s = Poses.show(id, pose, u, k)
			local function turn(v) return A(rad(v.X), rad(v.Y), rad(v.Z)) end
			if not Q then return end
			Q.set(X.R * A(0, pi, 0), s, function(j) if j == "W" then return V3(sin(t * 1.9) * 1.4, 0, 0) elseif j == "N" then return V3(sin(t * 1.9 + 1) * 1.4, sin(t * 0.7) * 5, 0) end end)
			local right = Weapons.grip(Q.model, "Right", id, turn(s.Blade))
			local left = id == "twins" and Weapons.grip(Q.model, "Left", id, turn(s.Blade2)) or right
			local shot = bolt and now - plan[1].at or -1
			W.draw(right, left, 1, { cells = cells, loaded = bolt and (shot < 0.05 and 1 or clamp((shot - 0.7) / 0.25, 0, 1)) or 1, flash = tick and k * max(0, sin(t * 2 * pi / def.tick.every)) or 0 })
			if bolt then
				local on = shot > 0.05 and shot < 0.32
				if on and not X.from then X.from = right * C(0, 1.05, -0.17) elseif not on then X.from = nil end
				V.put(bolt, X.from and X.from * C(0, (shot - 0.05) * 34, 0) or C(0, -400, 0), X.from and 1 or 0.01)
			end
			if tick then
				local a, b = (right * C(0, 2.62, 0.12)).Position, (X.R * C(1.4, 3.4, 6.2)).Position
				for _, f in ipairs(flies) do
					local w = (t * 0.9 + f.u) % 1
					local far = a:Lerp(b, w) + UP * sin(w * pi) * 1.1
					local near = a + V3(cos(t * 2 + f.a), sin(t * 2.6 + f.a) * 0.6, sin(t * 2 + f.a)) * 0.8
					V.put(f.q, C(near:Lerp(far + V3(sin(t * 7 + f.a), cos(t * 6 + f.a), 0) * 0.25, k)), 0.55 * (k > 0.5 and min(1, sin(w * pi) * 4) or 0.8) + 0.01)
				end
			end
		end
	end)
end

------------------------------------------------------------ the egg. tap(): one more crack. hatch(id, new): it bursts and the weapon rises out of it
function M.egg(kind)
	local E = Rules.Eggs[kind]
	local S = { taps = 0, hit = 9, burst = nil }
	local ex = Exhibits.custom("egg " .. kind, nil, function(X)
		local nest = X.p("wpNest")
		local half = { { X.p("wpEggBot", E.shell), X.p("wpSpotBot", E.spots) }, { X.p("wpEggTop", E.shell), X.p("wpSpotTop", E.spots) } }
		local cracks = {}
		for i = 1, 3 do cracks[i] = X.p("wpCrack" .. i, rgb(58, 40, 52)) end
		if kind == "Golden" then for h = 1, 2 do half[h][1].p.Material, half[h][1].p.Reflectance = Enum.Material.SmoothPlastic, 0.12 end end
		X.air({ tex = "glow", color = E.spots, size = { { 0, 0 }, { 0.3, 0.26 }, { 1, 0 } }, life = { 1.4, 2.2 }, speed = { 0.8, 1.8 }, spread = 20, rate = kind == "Golden" and 9 or 4, face = Enum.NormalId.Top, glow = 3 }, C(0, 0.6, 0), V3(4, 0.2, 4))
		local last = 0
		return 6.4, 3.6, function(t)
			local dt = clamp(t - last, 0, 0.1)
			last = t
			S.hit += dt
			X.put(nest, C(0, 0.55, 0), 3.9)
			local size = 4.1
			if S.burst then
				S.burst += dt
				local b = S.burst
				for h = 1, 2 do -- the halves: one stays in the nest, the other one flies
					local cf
					if h == 1 then cf = C(0, 0.85, 0) * A(rad(9 * FX.out(min(1, b / 0.3))), 0, 0)
					else cf = C(1.2 + b * 5.5, 0.85 + 11 * b - 17 * b * b, -1.5 - b * 5) * A(-b * 5, 0, -b * 6) end
					local k = h == 1 and 1 or clamp(1.4 - b * 1.2, 0, 1)
					X.put(half[h][1], cf, size * k + 0.01)
					X.put(half[h][2], cf, size * k + 0.01)
				end
				for _, c in ipairs(cracks) do X.put(c, C(0, -300, 0), 0.01) end
				return
			end
			local shake = max(0, 1 - S.hit / 0.42)
			local nervous = S.taps * 0.35 * max(0, sin(t * 2.6)) ^ 6 -- somebody in there wants out
			local cf = C(0, 0.85, 0) * A(sin(S.hit * 34) * 0.16 * shake + sin(t * 40) * 0.03 * nervous, 0, cos(S.hit * 30) * 0.2 * shake + sin(t * 1.7) * 0.02)
			local squash = 1 - 0.12 * shake * cos(S.hit * 26)
			local s = V3(size * (2 - squash) , size * squash, size * (2 - squash))
			for h = 1, 2 do X.put(half[h][1], cf, s) X.put(half[h][2], cf, s) end
			for i, c in ipairs(cracks) do local on = S.taps >= i X.put(c, on and cf or C(0, -300, 0), on and s * 1.004 or 0.01) end
		end
	end)
	ex.pitch = 0.2
	local shown, draw = nil, ex.draw
	function ex.tap()
		S.taps += 1
		S.hit = 0
		local at = (ex.kit.R * C(0, 3.1, 1.4)).Position
		V.fling("wpSpotBot", E.shell, at, 3 + S.taps * 2, { size = 0.4, power = 13, up = 0.6, life = 0.6 })
		FX.burst(at, 6, { tex = "glow", color = E.spots, size = { { 0, 0.45 }, { 1, 0 } }, life = { 0.25, 0.5 }, speed = { 5, 14 }, drag = 4, glow = 3 })
		return S.taps
	end
	function ex.hatch(id)
		local tint = M.Color[Rules.Weapons[id].rarity]
		S.burst = 0
		local mid = (ex.kit.R * C(0, 3, 0)).Position
		V.fling("wpSpotTop", E.shell, mid, 12, { size = 0.6, power = 22, up = 0.6, life = 0.9 })
		FX.flare(mid, tint, 15, 0.3)
		FX.burst(mid, 26, { tex = "glow", color = { tint, rgb(255, 255, 255) }, size = { { 0, 0.8 }, { 1, 0 } }, life = { 0.5, 1.1 }, speed = { 8, 26 }, drag = 3, glow = 3 })
		shown = { W = Weapons.make(id), id = id, t = 0, rays = {}, tint = tint, last = nil }
		for i = 1, 12 do
			local q = V.piece("snRay", tint)
			q.p.Material, q.p.CastShadow, q.p.Transparency = Enum.Material.Neon, false, 0.72
			shown.rays[i] = q
		end
		ex.high = HIGH[id] + 2.8
	end
	function ex.draw(R, t)
		draw(R, t)
		if not shown then return end
		local s = shown
		s.t += s.last and clamp(t - s.last, 0, 0.1) or 0
		s.last = t
		local k = clamp(s.t / 0.6, 0, 1)
		local up = FX.back(k)
		local a, b = place(s.id, SIZE[s.id], t, 1)
		local lift = C(0, -1.2 + 3.7 * up, 0) * A(0, (1 - FX.out(k)) * 7, 0)
		local size = SIZE[s.id] * 0.92 * max(0.02, up)
		s.W.draw(R * lift * a, R * lift * (b or a), size, { cells = 5 })
		-- rays behind it, always turned to the camera
		local mid = (R * C(0, 5.8, 0)).Position
		local cam = workspace.CurrentCamera.CFrame.Position
		local face = CFrame.lookAt(mid + (mid - cam).Unit * 2.4, cam)
		for i, q in ipairs(s.rays) do
			local len = (i % 2 == 0 and 6.6 or 5) * FX.out(clamp((s.t - 0.15) / 0.5, 0, 1)) * (1 + 0.06 * sin(t * 3 + i))
			V.put(q, face * A(0, 0, i / 12 * 2 * pi + t * 0.25) * C(0, 1.2, 0), V3(len * 1.1, len, len * 0.5):Max(V3(0.01, 0.01, 0.01)))
		end
	end
	local kill = ex.kill
	function ex.kill()
		kill()
		if shown then shown.W.kill() for _, q in ipairs(shown.rays) do q.p:Destroy() end shown = nil end
	end
	return ex
end
return M
