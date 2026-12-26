-- WeaponExhibits: what stands on the turntable of the weapon hall: a weapon, yourself fighting with it, and an egg in its nest that you can hatch.
-- Every function gives { high, wide, draw(R, t), kill() } for Showcase.show, made with the kit of AbilityExhibits.
local RS = game:GetService("ReplicatedStorage")
local FX = require(RS:WaitForChild("BossFX"))
local V = require(RS:WaitForChild("VineFX"))
local Rules = require(RS:WaitForChild("WeaponRules"))
local Poses = require(RS:WaitForChild("WeaponPoses"))
local Weapons = require(RS:WaitForChild("WeaponMoves"))
local Exhibits = require(RS:WaitForChild("AbilityExhibits"))
local Show = require(RS:WaitForChild("Showcase"))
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

------------------------------------------------------------ the egg
-- ex.tap()                     one more crack
-- ex.upgrade(kind, swap, done) it turns into the next egg. swap(): now it has changed, done(): it can be tapped again. Turning Golden is the big one
-- ex.hatch(id, shown)          it bursts and the weapon rises out of it. shown(): now it can be read what it is. A legendary weapon takes its time:
--                              dark, light breaks out of the cracks, a pillar, the weapon as one giant glowing shape, it falls together, a pause, and there it is
-- ex.cue(name, speed)          set by WeaponClient: plays one of its sounds
local GOLD, PALE, WHITE = rgb(255, 160, 24), rgb(255, 226, 150), rgb(255, 255, 255)
local RATE = { lift = 7, size = 13, hot = 9, jit = 10, spin = 5, lamp = 6 }
local RAYS = 14
function M.egg(kind)
	local E = Rules.Eggs[kind]
	local S = { taps = 0, hit = 9, burst = nil, lift = 0, size = 1, hot = 0, jit = 0, spin = 0, turn = 0, lamp = 0 }
	local G = { lift = 0, size = 1, hot = 0, jit = 0, spin = 0, lamp = 0 } -- where all of that is going
	local half, cracks, rays, body, shine, air = nil, {}, {}, nil, nil, nil
	local dead = false
	local function dress()
		for h = 1, 2 do
			half[h][1].p.Color, half[h][2].p.Color = E.shell, E.spots
			half[h][1].p.Material, half[h][1].p.Reflectance = Enum.Material.SmoothPlastic, 0
		end
		air.Color, air.Rate = ColorSequence.new(E.spots), E.short == "GOLDEN" and 9 or 4
	end
	local function glowing(X, name) -- whatever is put into this model can shine as one single shape
		local m = Instance.new("Model")
		m.Name, m.Parent = name, V.folder
		local hl = Instance.new("Highlight")
		hl.FillTransparency, hl.OutlineTransparency, hl.DepthMode, hl.Enabled, hl.Parent = 1, 1, Enum.HighlightDepthMode.Occluded, false, m
		table.insert(X.list, m)
		return m, function(k, color) hl.Enabled, hl.FillTransparency, hl.FillColor = k > 0.02, 1 - clamp(k, 0, 1), color end
	end
	local tint, middle = E.spots, 3.2 -- colour of the light, height of its centre above the table
	local ex
	ex = Exhibits.custom("egg " .. kind, nil, function(X)
		local nest = X.p("wpNest")
		half = { { X.p("wpEggBot"), X.p("wpSpotBot") }, { X.p("wpEggTop"), X.p("wpSpotTop") } }
		for i = 1, 3 do cracks[i] = X.p("wpCrack" .. i, rgb(58, 40, 52)) end
		body, shine = glowing(X, "HatchingEgg")
		for h = 1, 2 do for n = 1, 2 do half[h][n].p.Parent = body end end
		for i = 1, RAYS do
			local q = X.p("snRay", GOLD)
			q.p.Material, q.p.CastShadow, q.p.Transparency = Enum.Material.Neon, false, 0.72
			rays[i] = { q = q, k = 0, to = 0 }
		end
		air = X.air({ tex = "glow", color = E.spots, size = { { 0, 0 }, { 0.3, 0.26 }, { 1, 0 } }, life = { 1.4, 2.2 }, speed = { 0.8, 1.8 }, spread = 20, rate = 4, face = Enum.NormalId.Top, glow = 3 }, C(0, 0.6, 0), V3(4, 0.2, 4))
		dress()
		local bulb, lamp = X.p("snRay"), Instance.new("PointLight") -- a warm light in front of it for the dark moments
		bulb.p.Transparency, bulb.p.CastShadow = 1, false
		lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows, lamp.Parent = rgb(255, 226, 184), 15, 0, false, bulb.p
		local last = 0
		return 6.4, 3.6, function(t)
			local dt = clamp(t - last, 0, 0.1)
			last = t
			S.hit += dt
			for n, r in pairs(RATE) do S[n] += (G[n] - S[n]) * (1 - math.exp(-r * dt)) end
			S.turn += S.spin * dt
			X.put(nest, C(0, 0.55, 0), 3.9)
			-- rays behind it, always turned to the camera
			local mid = (X.R * C(0, middle, 0)).Position
			local cam = workspace.CurrentCamera.CFrame.Position
			local face = CFrame.lookAt(mid + (mid - cam).Unit * 2.4, cam)
			V.put(bulb, C(mid + (cam - mid).Unit * 6.5), 0.05)
			lamp.Brightness = S.lamp
			for i, ray in ipairs(rays) do
				ray.k += (ray.to - ray.k) * (1 - math.exp(-(ray.to < ray.k and 16 or 7) * dt))
				local len = (i % 2 == 0 and 6.6 or 5) * ray.k * (1 + 0.06 * sin(t * 3 + i))
				if ray.k < 0.01 then V.put(ray.q, C(0, -300, 0), 0.01) else V.put(ray.q, face * A(0, 0, i / RAYS * 2 * pi + t * 0.25) * C(0, 1.2, 0), V3(len * 1.1, len, len * 0.5):Max(V3(0.01, 0.01, 0.01))) end
			end
			local size = 4.1
			if S.burst then
				S.burst += dt
				local b = S.burst
				local fall = 0.85 + S.lift * max(0, 1 - b * b * 14)
				for h = 1, 2 do -- the halves: one falls back into the nest, the other one flies
					local cf
					if h == 1 then cf = C(0, fall, 0) * A(rad(9 * FX.out(min(1, b / 0.3))), 0, 0)
					else cf = C(1.2 + b * 5.5, 0.85 + S.lift + 11 * b - 17 * b * b, -1.5 - b * 5) * A(-b * 5, 0, -b * 6) end
					local k = h == 1 and 1 or clamp(1.4 - b * 1.2, 0, 1)
					X.put(half[h][1], cf, size * k + 0.01)
					X.put(half[h][2], cf, size * k + 0.01)
				end
				for _, c in ipairs(cracks) do X.put(c, C(0, -300, 0), 0.01) end
				shine(max(0, S.hot * (1 - b * 5)), tint)
				return
			end
			local shake = max(0, 1 - S.hit / 0.42)
			local nervous = S.taps * 0.35 * max(0, sin(t * 2.6)) ^ 6 -- somebody in there wants out
			local j = S.jit
			local cf = C(sin(t * 71) * 0.09 * j, 0.85 + S.lift + 2.3 * (1 - S.size) + sin(t * 63) * 0.06 * j, 0) * A(0, S.turn, 0)
				* A(sin(S.hit * 34) * 0.16 * shake + sin(t * 40) * 0.03 * nervous + sin(t * 57) * 0.07 * j, 0, cos(S.hit * 30) * 0.2 * shake + sin(t * 1.7) * 0.02 + cos(t * 49) * 0.07 * j)
			local squash = 1 - 0.12 * shake * cos(S.hit * 26)
			local z = size * S.size
			local s = V3(z * (2 - squash), z * squash, z * (2 - squash))
			for h = 1, 2 do X.put(half[h][1], cf, s) X.put(half[h][2], cf, s) end
			for i, c in ipairs(cracks) do local on = S.taps >= i X.put(c, on and cf or C(0, -300, 0), on and s * 1.004 or 0.01) end
			shine(S.hot, tint)
		end
	end)
	ex.pitch = 0.2

	------------------------------------------------ what the big moments are made of
	local X = ex.kit
	local function pause(t) task.wait(t) if dead then coroutine.yield() end end -- the hall was left: nothing of it goes on
	local function cue(...) if ex.cue then ex.cue(...) end end
	local function to(list) for n, v in pairs(list) do G[n] = v end end
	local function now(list) for n, v in pairs(list) do S[n], G[n] = v, v end end
	local function light(k, from, till) for i = from or 1, till or RAYS do rays[i].to = k end end
	local function colour(c, c2) for i, r in ipairs(rays) do r.q.p.Color = i % 2 == 0 and (c2 or c) or c end end
	local function center(y) return (X.R * C(0, y or 3.2 + S.lift, 0)).Position end
	local function suck(color, n, wide) -- light that is pulled in
		FX.burst(C(center()), n, { tex = "glow", color = color, shape = "Sphere", surface = true, inward = true, box = V3(wide, wide, wide), size = { { 0, 0 }, { 0.4, 0.55 }, { 1, 0.12 } }, life = { 0.35, 0.55 }, speed = { wide * 0.9, wide * 1.1 }, spread = 4, glow = 3 })
	end
	local function wave(at, color, size, dur) -- a ring to the camera and one across the table
		local cam = workspace.CurrentCamera.CFrame.Position
		local a = FX.disc("ring", CFrame.lookAt(at, cam) * A(-pi / 2, 0, 0), 1, color, { glow = 3 })
		local b = FX.disc("ring", C((X.R * C(0, 0.25, 0)).Position), 1, color, { glow = 2.4 })
		FX.run(dur, function(k)
			local r = 1 + size * FX.out(k)
			a.set(r, k ^ 1.6) b.set(r * 1.2, k ^ 1.6)
		end, function() a.kill() b.kill() end)
	end
	local function sparks(at, color, n, power) FX.burst(at, n, { tex = "glow", color = { color, WHITE }, size = { { 0, 0.85 }, { 1, 0 } }, life = { 0.5, 1.2 }, speed = { power * 0.3, power }, drag = 3, glow = 3 }) end
	local function rain(n) FX.burst(C(center(13)), n, { tex = "glow", color = { PALE, GOLD }, box = V3(17, 1, 9), size = { { 0, 0 }, { 0.12, 0.34 }, { 0.8, 0.26 }, { 1, 0 } }, life = { 1.8, 3.2 }, speed = { 1, 4 }, spread = 25, face = Enum.NormalId.Bottom, accel = V3(0, -3.2, 0), drag = 0.6, glow = 3 }) end
	local function pillar(color, wide, dur) -- light that shoots up
		local base = center(0.4)
		local eye = workspace.CurrentCamera.CFrame.Position
		base += (V3(base.X - eye.X, 0, base.Z - eye.Z)).Unit * (wide * 0.5 + 0.6) -- behind what stands in it
		local a, b = FX.part(1, base, color, true, Enum.PartType.Cylinder, 0.6), FX.part(1, base, PALE, true, Enum.PartType.Cylinder, 0.55)
		FX.run(dur, function(k)
			local up, w = 60 * FX.out(min(1, k * 6)), wide * (1 - FX.smooth((k - 0.55) / 0.45)) * (0.4 + 0.6 * FX.out(min(1, k * 8))) + 0.02
			local cf = C(base + UP * up / 2) * A(0, 0, pi / 2)
			a.Size, b.Size = V3(up, w, w), V3(up, w * 0.45, w * 0.45)
			a.CFrame, b.CFrame = cf, cf
		end, function() a:Destroy() b:Destroy() end)
	end

	function ex.tap()
		S.taps += 1
		S.hit = 0
		local spot = (X.R * C(0, 3.1, 1.4)).Position
		V.fling("wpSpotBot", E.shell, spot, 3 + S.taps * 2, { size = 0.4, power = 13, up = 0.6, life = 0.6 })
		FX.burst(spot, 6, { tex = "glow", color = E.spots, size = { { 0, 0.45 }, { 1, 0 } }, life = { 0.25, 0.5 }, speed = { 5, 14 }, drag = 4, glow = 3 })
		return S.taps
	end

	------------------------------------------------ the next egg
	function ex.upgrade(new, swap, done)
		local N = Rules.Eggs[new]
		local big = new == "Golden"
		tint = big and PALE or N.shell:Lerp(WHITE, 0.55)
		colour(big and GOLD or N.shell, big and PALE or WHITE)
		middle = big and 5.4 or 4.6
		task.spawn(function()
			ex.high = big and 9 or 7.6
			if big then -- it gets quiet and dark, and something in there is beating
				cue("deep")
				Show.dim(1, 0.5)
				Show.near(0.86)
				to({ lift = 2.2, jit = 0.12 })
				pause(0.55)
				for i = 1, 2 do
					S.hot = 0.75
					S.hit = 0.12
					cue("beat", 0.8 + i * 0.12)
					FX.shake(0.22 + i * 0.06)
					light(0.45, i * 3 - 2, i * 3)
					suck(PALE, 14, 9)
					pause(0.42)
				end
				cue("rise")
				to({ spin = 22, jit = 1, hot = 1 })
				for i = 7, RAYS do
					rays[i].to = 0.95
					if i % 2 == 0 then suck(GOLD, 10, 11) end
					pause(0.09)
				end
				light(1.05)
				pause(0.16)
			else
				cue("rise", 1.12)
				Show.dim(0.72, 0.35)
				to({ lift = 1.4, jit = 0.9, spin = 15, hot = 1 })
				suck(tint, 16, 9)
				pause(0.3)
				suck(tint, 16, 9)
				pause(0.35)
			end
			light(0) -- everything falls into it, and nothing happens for a moment
			to({ size = big and 0.42 or 0.66, jit = 0, spin = 0 })
			pause(big and 0.4 or 0.2)
			E, S.taps, S.turn = N, 0, 0
			dress()
			now({ size = big and 1.75 or 1.4, hot = 1 })
			to({ size = 1, hot = 0, lamp = big and 1.1 or 0.8 })
			S.hit = 0
			Show.near(1)
			cue("boom", big and 0.92 or 1.1)
			cue(big and "win" or "found")
			local c = center()
			FX.flash(big and PALE or tint, big and 0.45 or 0.3, big and 0.05 or 0.35)
			FX.shake(big and 0.85 or 0.45)
			V.fling("wpSpotTop", N.shell, c, big and 16 or 9, { size = 0.55, power = big and 28 or 20, up = 0.5, life = 0.9 })
			sparks(c, N.shell, big and 44 or 22, big and 34 or 22)
			wave(c, big and GOLD or N.shell, big and 26 or 17, big and 0.7 or 0.5)
			light(big and 1.25 or 0.85)
			if big then
				pillar(GOLD, 5, 0.8)
				rain(46)
				to({ spin = 1.6 })
				task.delay(0.12, wave, c, PALE, 17, 0.6)
			end
			if swap then swap() end
			pause(big and 1.5 or 0.65)
			light(0)
			to({ lift = 0, spin = 0, lamp = 0 })
			ex.high = 6.4
			Show.dim(0, 0.5)
			pause(0.3)
			cue("beat", 1)
			S.hit = 0.1 -- back in the nest
			V.dirt((X.R * C(0, 0.5, 1.6)).Position, 0.5, 4)
			if done then done() end
		end)
	end

	------------------------------------------------ the weapon
	local shown, draw = nil, ex.draw
	local function weapon(id, glow)
		shown = { W = nil, id = id, t = 0, last = nil, k = 1, kTo = 1, hot = glow and 1 or 0, hotTo = glow and 1 or 0, tint = M.Color[Rules.Weapons[id].rarity], solo = glow }
		local was, list = V.track, {}
		V.track = list
		local ok, W = pcall(Weapons.make, id)
		V.track = was
		shown.model, shown.shine = glowing(X, "HatchedWeapon")
		for _, p in ipairs(list) do p.Parent = shown.model table.insert(X.list, p) end
		if ok then shown.W = W end
	end
	local function plain(id, done) -- common and rare
		local c = M.Color[Rules.Weapons[id].rarity]
		S.burst = 0
		tint, middle = c, 5.8
		colour(c)
		light(1)
		local mid = center(3)
		V.fling("wpSpotTop", E.shell, mid, 12, { size = 0.6, power = 22, up = 0.6, life = 0.9 })
		FX.flare(mid, c, 15, 0.3)
		sparks(mid, c, 26, 26)
		weapon(id, false)
		ex.high = HIGH[id] + 2.8
		cue("shell")
		cue("found")
		if done then done() end
	end
	local function legendary(id, done)
		tint, middle = PALE, 4.6
		colour(GOLD, PALE)
		cue("deep")
		Show.dim(1, 0.6)
		Show.near(0.8)
		to({ lift = 1.4, jit = 0.15, lamp = 0.7 })
		for _, c in ipairs(cracks) do c.p.Material, c.p.Color, c.p.CastShadow = Enum.Material.Neon, GOLD, false end
		pause(0.65)
		for i = 1, 3 do -- light breaks out, more with every blow from inside
			S.hit, S.hot = 0, 0.35 + i * 0.15
			for r = i, RAYS, 3 do rays[r].to = 0.4 + i * 0.2 end
			cue("beat", 0.72 + i * 0.12)
			cue("crack", 0.8 + i * 0.06)
			FX.shake(0.25 + i * 0.12)
			V.fling("wpSpotBot", E.shell, center(), 3 + i * 2, { size = 0.4, power = 14 + i * 3, up = 0.6, life = 0.7 })
			sparks(center(), GOLD, 8 + i * 5, 12 + i * 4)
			pause(0.5 - i * 0.05)
		end
		cue("rise")
		to({ jit = 1.3, spin = 16, hot = 1 })
		light(1.15)
		suck(GOLD, 18, 12)
		pause(0.3)
		suck(PALE, 18, 12)
		pause(0.3)
		light(0)
		to({ size = 0.4, jit = 0, spin = 0 })
		pause(0.3)
		-- the pillar, and in it the weapon as one giant glowing shape
		S.burst = 0
		weapon(id, true)
		shown.k, shown.kTo = 0.15, 1.9
		ex.high, middle = 11.5, 6
		Show.near(1)
		cue("boom", 0.85)
		cue("shell", 0.8)
		FX.flash(PALE, 0.4, 0.05)
		FX.shake(1)
		pillar(GOLD, 8, 1.15)
		V.fling("wpSpotTop", E.shell, center(4), 18, { size = 0.65, power = 32, up = 0.5, life = 1 })
		sparks(center(4), GOLD, 46, 38)
		wave(center(5), GOLD, 30, 0.75)
		light(1.5)
		pause(1.25)
		-- it falls together. A pause
		cue("rise", 1.25)
		light(0)
		shown.kTo = 0.05
		suck(PALE, 26, 14)
		ex.high = HIGH[id] + 2.8
		pause(0.46)
		-- there it is
		middle = 5.8
		shown.k, shown.kTo, shown.hot, shown.hotTo, shown.whirl = 1.6, 1.16, 1, 0, 1
		cue("boom", 1)
		cue("win")
		FX.flash(WHITE, 0.35, 0.15)
		FX.shake(0.7)
		light(1.05)
		Show.near(0.86)
		for _, r in ipairs(rays) do FX.tween(r.q.p, 1.4, { Transparency = 0.86 }) end -- then the weapon is what you look at
		sparks(center(5.6), GOLD, 40, 30)
		wave(center(5.6), PALE, 24, 0.7)
		rain(60)
		Show.dim(0.8, 0.8)
		to({ lamp = 1.3 })
		if done then done() end
		while true do -- the afterglow stays until you go on
			pause(1.1)
			rain(16)
		end
	end
	function ex.hatch(id, done)
		if Rules.Weapons[id].rarity == "Legendary" then task.spawn(legendary, id, done) else plain(id, done) end
	end
	function ex.draw(R, t)
		draw(R, t)
		if not shown or not shown.W then return end
		local s = shown
		local dt = s.last and clamp(t - s.last, 0, 0.1) or 0
		s.t += dt
		s.last = t
		if not s.solo then
			local k = clamp(s.t / 0.6, 0, 1)
			local up = FX.back(k)
			local a, b = place(s.id, SIZE[s.id], t, 1)
			local lift = C(0, -1.2 + 3.7 * up, 0) * A(0, (1 - FX.out(k)) * 7, 0)
			s.W.draw(R * lift * a, R * lift * (b or a), SIZE[s.id] * 0.92 * max(0.02, up), { cells = 5 })
			return
		end
		s.k += (s.kTo - s.k) * (1 - math.exp(-(s.kTo < 0.1 and 13 or 10) * dt))
		s.hot += (s.hotTo - s.hot) * (1 - math.exp(-3.2 * dt))
		s.whirl = s.whirl and s.whirl * math.exp(-2.6 * dt)
		local z = SIZE[s.id] * 0.92 * max(0.02, s.k)
		local a, b = place(s.id, z, t, max(0.05, s.k))
		local lift = C(0, 2.5 + HIGH[s.id] * 0.36 * (1 - s.k), 0) * A(0, s.whirl and s.whirl * 7 or s.t * 0.8 - 0.5, 0) -- it grows and shrinks around its middle
		s.W.draw(R * lift * a, R * lift * (b or a), z, { cells = 5 })
		s.shine(s.hot, rgb(255, 248, 224))
	end
	local kill = ex.kill
	function ex.kill()
		dead = true
		kill() -- the weapon is in the same list
		shown = nil
	end
	return ex
end
return M
