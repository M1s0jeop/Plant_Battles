-- MobAnimatorClient: 60 FPS Astra-inspired procedural animation & combat VFX engine for all mobs & bosses.
-- Drives idle breathing, archetype locomotion (Humanoid, Boss, Raptor, Krug, Gromp, Wolf),
-- airborne flail, stun sway, hit flinch, death topple, and keyframed attack windups/strikes with layered VFX.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Abilities = RS:WaitForChild("Abilities")
local MobAnimEvent = Abilities:WaitForChild("MobAnimEvent")

local fxFolder = workspace:FindFirstChild("_MobAnimFX")
if fxFolder then fxFolder:Destroy() end
fxFolder = Instance.new("Folder")
fxFolder.Name = "_MobAnimFX"
fxFolder.Parent = workspace

local Perf = require(RS:WaitForChild("Perf"))
local BossPoses = require(RS:WaitForChild("BossPoses")) -- both bosses move by their own poses
local camera = workspace.CurrentCamera
local rigs = {} -- [Model] = rigState
local frameCount = 0

local MAX_ANIM_DIST = 150
local FULL_FPS_DIST = 95

-- ============================================================
-- EASING HELPERS
-- ============================================================

local function clamp01(t)
	return math.clamp(t, 0, 1)
end

local function easeOutQuad(t)
	t = clamp01(t)
	return 1 - (1 - t) * (1 - t)
end

local function easeOutExpo(t)
	t = clamp01(t)
	return (t >= 1) and 1 or (1 - math.pow(2, -10 * t))
end

local function easeInBack(t)
	t = clamp01(t)
	local c1 = 1.70158
	local c3 = c1 + 1
	return c3 * t * t * t - c1 * t * t
end

local function easeOutBack(t)
	t = clamp01(t)
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * math.pow(t - 1, 3) + c1 * math.pow(t - 1, 2)
end

local function cf(px, py, pz, rx, ry, rz)
	return CFrame.new(px or 0, py or 0, pz or 0) * CFrame.Angles(rx or 0, ry or 0, rz or 0)
end

local function makeFXPart(size, color, material, trans)
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.Neon
	p.Transparency = trans or 0.15
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

-- ============================================================
-- ASTRA-STYLE COMBAT VFX
-- ============================================================

-- Bright anime star-glint telegraph during attack windup
local function spawnTelegraphGlint(targetPart, color, scale, duration)
	if not targetPart or not targetPart.Parent then return end
	local pos = targetPart.Position
	local s = math.max(0.6, scale or 1.0)
	local dur = math.max(0.16, duration or 0.30)

	local core = makeFXPart(Vector3.new(0.4 * s, 0.4 * s, 0.4 * s), Color3.new(1, 1, 1), Enum.Material.Neon, 0.05)
	core.Shape = Enum.PartType.Ball
	core.CFrame = CFrame.new(pos)
	core.Parent = fxFolder

	local barA = makeFXPart(Vector3.new(0.18 * s, 2.2 * s, 0.18 * s), color, Enum.Material.Neon, 0.1)
	barA.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(45))
	barA.Parent = fxFolder

	local barB = makeFXPart(Vector3.new(2.2 * s, 0.18 * s, 0.18 * s), Color3.new(1, 1, 1), Enum.Material.Neon, 0.1)
	barB.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(45))
	barB.Parent = fxFolder

	TweenService:Create(core, TweenInfo.new(dur * 0.65, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = Vector3.new(1.15 * s, 1.15 * s, 1.15 * s),
		Transparency = 0.85,
	}):Play()
	TweenService:Create(barA, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.05 * s, 4.4 * s, 0.05 * s),
		Transparency = 1,
	}):Play()
	TweenService:Create(barB, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(4.4 * s, 0.05 * s, 0.05 * s),
		Transparency = 1,
	}):Play()

	Debris:AddItem(core, dur + 0.05)
	Debris:AddItem(barA, dur + 0.05)
	Debris:AddItem(barB, dur + 0.05)
end

-- Layered crescent neon slash arc + spark shards
local function spawnCrescentSlash(originPos, lookDir, color, radius, tiltDeg, sweepWidth, heavy)
	local flat = Vector3.new(lookDir.X, 0, lookDir.Z)
	local dir = (flat.Magnitude > 0.01) and flat.Unit or Vector3.new(0, 0, -1)
	local baseCF = CFrame.lookAt(originPos, originPos + dir) * CFrame.Angles(0, 0, math.rad(tiltDeg or 0))
	local segs = heavy and 9 or 7
	local arcSpan = sweepWidth or 130
	local dur = heavy and 0.28 or 0.20

	for i = 1, segs do
		local frac = (i - 1) / (segs - 1)
		local yaw = math.rad(-arcSpan * 0.5 + frac * arcSpan)
		local taper = math.sin(frac * math.pi) -- widest at center, tapered at tips
		local len = (heavy and 2.5 or 1.8) * (0.45 + taper * 0.75)
		local thick = (heavy and 0.34 or 0.22) * (0.4 + taper * 0.7)
		local depth = (heavy and 1.35 or 0.95) * (0.45 + taper * 0.65)

		-- Outer saturated neon crescent
		local outer = makeFXPart(Vector3.new(len, thick, depth), color, Enum.Material.Neon, 0.14)
		outer.CFrame = baseCF * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0, -radius * 0.68)
		outer.Parent = fxFolder

		TweenService:Create(outer, TweenInfo.new(dur, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
			CFrame = baseCF * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0, -radius * 1.18),
			Size = Vector3.new(len * 0.85, thick * 0.35, depth * 0.65),
			Transparency = 1,
		}):Play()
		Debris:AddItem(outer, dur + 0.05)

		-- Bright white inner blade core on central segments
		if i >= 2 and i <= segs - 1 then
			local inner = makeFXPart(Vector3.new(len * 0.85, thick * 0.55, depth * 0.42), Color3.new(1, 1, 1), Enum.Material.Neon, 0.08)
			inner.CFrame = baseCF * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0, -radius * 0.72)
			inner.Parent = fxFolder

			TweenService:Create(inner, TweenInfo.new(dur * 0.85, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
				CFrame = baseCF * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0, -radius * 1.24),
				Transparency = 1,
			}):Play()
			Debris:AddItem(inner, dur + 0.04)
		end
	end

	-- Directional flying spark shards
	local sparkCount = heavy and 6 or 3
	for i = 1, sparkCount do
		local ang = math.rad(-arcSpan * 0.4 + math.random() * arcSpan * 0.8)
		local spDir = (baseCF * CFrame.Angles(0, ang, 0)).LookVector
		local sp = makeFXPart(Vector3.new(0.18, 0.18, heavy and 1.8 or 1.2), (i % 2 == 0) and Color3.new(1, 1, 1) or color, Enum.Material.Neon, 0.08)
		local startP = originPos + spDir * (radius * 0.75) + Vector3.new(0, (math.random() - 0.5) * 1.2, 0)
		sp.CFrame = CFrame.lookAt(startP, startP + spDir)
		sp.Parent = fxFolder

		TweenService:Create(sp, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.lookAt(startP + spDir * (heavy and 6.0 or 4.0), startP + spDir * (heavy and 8.0 or 5.5)),
			Transparency = 1,
		}):Play()
		Debris:AddItem(sp, 0.28)
	end
end

-- Ground warning ring for heavy slams
local function spawnWarningRing(pos, diameter, color, duration)
	local ring = makeFXPart(Vector3.new(0.14, 1.0, 1.0), color, Enum.Material.Neon, 0.45)
	ring.Shape = Enum.PartType.Cylinder
	ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = fxFolder

	TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.16, diameter, diameter),
		Transparency = 0.2,
	}):Play()
	Debris:AddItem(ring, duration + 0.04)
end

-- Ground crater shockwave ring + upward debris/spark shards
local function spawnSlamShockwave(pos, diameter, color, scale)
	local s = math.max(0.7, scale or 1.0)
	local ring = makeFXPart(Vector3.new(0.32, 2.2, 2.2), color, Enum.Material.Neon, 0.12)
	ring.Shape = Enum.PartType.Cylinder
	ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = fxFolder

	TweenService:Create(ring, TweenInfo.new(0.36, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.12, diameter, diameter),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, 0.4)

	local ring2 = makeFXPart(Vector3.new(0.24, 1.6, 1.6), Color3.new(1, 1, 1), Enum.Material.Neon, 0.15)
	ring2.Shape = Enum.PartType.Cylinder
	ring2.CFrame = CFrame.new(pos + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring2.Parent = fxFolder

	TweenService:Create(ring2, TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.08, diameter * 0.72, diameter * 0.72),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring2, 0.3)

	-- Upward crater shards
	local shardCount = math.clamp(math.floor(6 + s * 2), 6, 10)
	for i = 1, shardCount do
		local a = (i / shardCount) * math.pi * 2 + math.random() * 0.4
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local shard = makeFXPart(Vector3.new(0.38 * s, 0.75 * s, 0.38 * s), (i % 3 == 0) and color or Color3.fromRGB(98, 92, 86), (i % 3 == 0) and Enum.Material.Neon or Enum.Material.Slate, 0.08)
		local p0 = pos + d * (diameter * 0.18)
		shard.CFrame = CFrame.new(p0) * CFrame.Angles(math.random() * 3, a, math.random() * 3)
		shard.Parent = fxFolder

		TweenService:Create(shard, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(p0 + d * (diameter * 0.28) + Vector3.new(0, 3.8 * s, 0)) * CFrame.Angles(math.random() * 5, a + 1.5, math.random() * 5),
			Size = Vector3.new(0.08, 0.15, 0.08),
			Transparency = 1,
		}):Play()
		Debris:AddItem(shard, 0.42)
	end
end

-- Forward wind/bash cone
local function spawnWindCone(originPos, lookDir, color, scale)
	local flat = Vector3.new(lookDir.X, 0, lookDir.Z)
	local dir = (flat.Magnitude > 0.01) and flat.Unit or Vector3.new(0, 0, -1)
	local s = math.max(0.7, scale or 1.0)
	for i = 1, 2 do
		local ring = makeFXPart(Vector3.new(0.28, 2.2 * s, 2.2 * s), (i == 1) and color or Color3.new(1, 1, 1), Enum.Material.Neon, 0.2)
		ring.Shape = Enum.PartType.Cylinder
		local startP = originPos + dir * (1.2 + i * 1.1)
		ring.CFrame = CFrame.lookAt(startP, startP + dir) * CFrame.Angles(0, math.rad(90), 0)
		ring.Parent = fxFolder
		TweenService:Create(ring, TweenInfo.new(0.26, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
			CFrame = CFrame.lookAt(startP + dir * 5.2, startP + dir * 6.4) * CFrame.Angles(0, math.rad(90), 0),
			Size = Vector3.new(0.12, 6.2 * s, 6.2 * s),
			Transparency = 1,
		}):Play()
		Debris:AddItem(ring, 0.3)
	end
end

-- Snap neon tongue lash beam for Gromp
local function spawnTongueBeam(fromPos, toPos, color)
	local delta = toPos - fromPos
	local len = math.clamp(delta.Magnitude, 1.5, 16)
	local dir = (delta.Magnitude > 0.05) and delta.Unit or Vector3.new(0, 0, -1)
	local mid = fromPos + dir * (len * 0.5)
	local beam = makeFXPart(Vector3.new(0.55, 0.55, len), color, Enum.Material.Neon, 0.08)
	beam.CFrame = CFrame.lookAt(mid, mid + dir)
	beam.Parent = fxFolder

	local tip = makeFXPart(Vector3.new(1.2, 1.2, 1.2), Color3.new(1, 1, 1), Enum.Material.Neon, 0.1)
	tip.Shape = Enum.PartType.Ball
	tip.CFrame = CFrame.new(fromPos + dir * len)
	tip.Parent = fxFolder

	TweenService:Create(beam, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = Vector3.new(0.08, 0.08, 0.5),
		CFrame = CFrame.lookAt(fromPos, fromPos + dir),
		Transparency = 1,
	}):Play()
	TweenService:Create(tip, TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(2.6, 2.6, 2.6),
		Transparency = 1,
	}):Play()
	Debris:AddItem(beam, 0.22)
	Debris:AddItem(tip, 0.24)
end

-- Snappy 3D impact spark cross on HitFlinch
local function spawnHitSparkCross(pos, color, heavy)
	local s = heavy and 1.45 or 0.95
	for _, ang in ipairs({ 38, -38 }) do
		local bar = makeFXPart(Vector3.new(0.16 * s, 2.2 * s, 0.16 * s), (ang > 0) and color or Color3.new(1, 1, 1), Enum.Material.Neon, 0.05)
		bar.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.random() * math.pi, math.rad(ang))
		bar.Parent = fxFolder
		TweenService:Create(bar, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.04, 4.4 * s, 0.04),
			Transparency = 1,
		}):Play()
		Debris:AddItem(bar, 0.2)
	end
end

-- Death ember burst
local function spawnDeathBurst(pos, color, scale)
	local s = math.max(0.6, scale or 1.0)
	local count = math.clamp(math.floor(7 + s * 3), 7, 14)
	for i = 1, count do
		local a = (i / count) * math.pi * 2 + math.random() * 0.4
		local d = Vector3.new(math.cos(a), 0.55 + math.random() * 0.7, math.sin(a)).Unit
		local ember = makeFXPart(Vector3.new(0.42 * s, 0.42 * s, 0.42 * s), (i % 2 == 0) and color or Color3.new(1, 1, 1), Enum.Material.Neon, 0.1)
		ember.CFrame = CFrame.new(pos) * CFrame.Angles(math.random() * 3, math.random() * 3, math.random() * 3)
		ember.Parent = fxFolder
		TweenService:Create(ember, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(pos + d * (4.5 + math.random() * 4.5)) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6),
			Size = Vector3.new(0.06, 0.06, 0.06),
			Transparency = 1,
		}):Play()
		Debris:AddItem(ember, 0.7)
	end
end

-- ============================================================
-- RIG REGISTRATION & JOINT CACHING
-- ============================================================

local function registerMob(model)
	if not model or not model:IsA("Model") or rigs[model] then return end
	local hrp = model:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	local torso = model:FindFirstChild("Torso")
	if not hrp or not hum or not torso then return end

	local joints = {}
	local baseC0 = {}
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("Motor6D") then
			joints[desc.Name] = desc
			baseC0[desc.Name] = desc.C0
		end
	end
	if not joints.RootJoint or not joints.Neck then return end

	rigs[model] = {
		model = model,
		hrp = hrp,
		hum = hum,
		torso = torso,
		head = model:FindFirstChild("Head"),
		rightArm = model:FindFirstChild("Right Arm"),
		leftArm = model:FindFirstChild("Left Arm"),
		throatSac = model:FindFirstChild("ThroatSac"),
		joints = joints,
		baseC0 = baseC0,
		still = {},
		arch = model:GetAttribute("MobArchetype") or "Humanoid",
		scale = model:GetAttribute("MobScale") or 1.0,
		accent = model:GetAttribute("MobAccent") or Color3.fromRGB(190, 95, 255),
		isBoss = model:GetAttribute("IsBoss") == true,
		boss = model:GetAttribute("BossKind"),
		turn = 0,
		foot = model:GetAttribute("FootDrop") or (hum.HipHeight + hrp.Size.Y * 0.5), -- from the root down to the ground
		phase = math.random() * math.pi * 2,
		action = nil,      -- { name, startT, duration, targetPos, fxFired }
		flinch = nil,      -- { startT, duration, heavy }
		deadAt = nil,
		culled = false,
	}
end

local function unregisterMob(model)
	rigs[model] = nil
end

local function attachActiveMobsFolder()
	local map = workspace:WaitForChild("Map", 15)
	local active = map and map:WaitForChild("ActiveMobs", 15)
	if not active then return end
	task.spawn(function() -- keep looking: far away creatures arrive in pieces, and come back as new pieces
		while true do
			for _, ch in ipairs(active:GetChildren()) do
				if ch:IsA("Model") and not rigs[ch] then registerMob(ch) end
			end
			task.wait(0.3)
		end
	end)
	active.ChildRemoved:Connect(function(ch)
		if ch:IsA("Model") then
			unregisterMob(ch)
		end
	end)
end
task.spawn(attachActiveMobsFolder)

-- ============================================================
-- SERVER ANIMATION EVENT LISTENER
-- ============================================================

MobAnimEvent.OnClientEvent:Connect(function(model, actionName, duration, targetPos)
	if not model or not model.Parent then return end
	local rig = rigs[model]
	if not rig then
		registerMob(model)
		rig = rigs[model]
	end
	if not rig then return end

	local now = tick()
	local dur = math.max(0.14, tonumber(duration) or 0.32)
	local accent = rig.accent
	local s = rig.scale

	if actionName == "HitFlinch" then
		rig.flinch = { startT = now, duration = dur, heavy = dur >= 0.25 }
		local sparkPos = (targetPos and typeof(targetPos) == "Vector3") and (targetPos + Vector3.new(0, 0.8 * s, 0)) or (rig.hrp.Position + Vector3.new(0, 0.8 * s, 0))
		spawnHitSparkCross(sparkPos, accent, dur >= 0.25)
		return
	elseif actionName == "Death" then
		if not rig.deadAt and not rig.boss then -- how a boss falls is shown by BossClient
			rig.deadAt = now
			rig.action = nil
			spawnDeathBurst(rig.hrp.Position, accent, s)
		end
		return
	end

	-- Attack / Special action
	rig.action = {
		name = actionName,
		startT = now,
		duration = dur,
		targetPos = targetPos,
		fxFired = false,
	}

	-- Immediate anticipation telegraph VFX
	local glintAnchor = rig.rightArm or rig.head or rig.torso
	if actionName == "SwipeL" or actionName == "ColossusCleaveL" then
		glintAnchor = rig.leftArm or glintAnchor
	elseif actionName == "BeakSnap" or actionName == "FangBite" or actionName == "TongueLash" or actionName == "GrompHop" then
		glintAnchor = rig.head or glintAnchor
	end
	spawnTelegraphGlint(glintAnchor, accent, rig.isBoss and 1.35 or math.max(0.75, s * 0.85), dur)

	if actionName == "HeavySlam" or actionName == "BoulderSmash" then
		local groundY = rig.hrp.Position.Y - rig.foot + 0.2
		local impactXZ = rig.hrp.Position + rig.hrp.CFrame.LookVector * (3.2 * s)
		spawnWarningRing(Vector3.new(impactXZ.X, groundY, impactXZ.Z), (rig.isBoss and 11.5 or 6.5) * math.max(0.8, s * 0.75), accent, dur)
	end
end)

-- ============================================================
-- POSE EVALUATION
-- ============================================================

local function computeBasePose(rig, now, hSpd, vVel)
	local p = {}
	local arch = rig.arch
	local t = now + rig.phase
	local isStunned = rig.model:GetAttribute("VineRooted")
		or rig.model:GetAttribute("RubyRooted")
		or rig.model:GetAttribute("WalnutStunned")
		or rig.model:GetAttribute("CombatStunned")

	if isStunned then
		local sway = math.sin(t * 7.5)
		p.RootJoint = cf(0, -0.25 * rig.scale, 0, math.rad(-14), sway * 0.14, sway * 0.12)
		p.Neck = cf(0, 0, 0, math.rad(-22), math.sin(t * 6.0) * 0.32, sway * 0.2)
		p.LeftShoulder = cf(0, 0, 0, math.rad(-10), 0, math.rad(-22))
		p.RightShoulder = cf(0, 0, 0, math.rad(-10), 0, math.rad(22))
		p.LeftWing = cf(0, 0, 0, math.rad(-10), 0, math.rad(18))
		p.RightWing = cf(0, 0, 0, math.rad(-10), 0, math.rad(-18))
		return p
	end

	-- Airborne / Launched flail
	if vVel > 8 or vVel < -14 then
		local flail = math.sin(t * 16)
		p.RootJoint = cf(0, 0, 0, math.clamp(vVel * 0.015, -0.35, 0.35), 0, flail * 0.08)
		p.LeftShoulder = cf(0, 0, 0, math.rad(95) + flail * 0.35, 0, math.rad(-35))
		p.RightShoulder = cf(0, 0, 0, math.rad(95) - flail * 0.35, 0, math.rad(35))
		p.LeftHip = cf(0, 0, 0, math.rad(-24) + flail * 0.4, 0, 0)
		p.RightHip = cf(0, 0, 0, math.rad(-24) - flail * 0.4, 0, 0)
		p.LeftWing = cf(0, 0, 0, 0, 0, math.rad(-35) - flail * 0.45)
		p.RightWing = cf(0, 0, 0, 0, 0, math.rad(35) + flail * 0.45)
		return p
	end

	local walkAlpha = math.clamp(hSpd / 10, 0, 1)

	if arch == "Raptor" then
		local strideFreq = 12.5
		local sWave = math.sin(t * strideFreq)
		local idleWave = math.sin(t * 3.1)
		local flap = math.sin(t * (walkAlpha > 0.15 and 16 or 2.8))
		p.RootJoint = cf(0, (math.abs(sWave) * 0.24 * walkAlpha + idleWave * 0.06 * (1 - walkAlpha)) * rig.scale, 0,
			math.rad(-10 * walkAlpha) + idleWave * 0.04, sWave * 0.08 * walkAlpha, sWave * 0.05 * walkAlpha)
		p.Neck = cf(0, 0, 0, math.rad(8 * walkAlpha) - sWave * 0.14 * walkAlpha + math.sin(t * 2.1) * 0.08, math.sin(t * 1.4) * 0.18 * (1 - walkAlpha), 0)
		p.LeftHip = cf(0, 0, 0, sWave * 0.85 * walkAlpha, 0, 0)
		p.RightHip = cf(0, 0, 0, -sWave * 0.85 * walkAlpha, 0, 0)
		p.LeftWing = cf(0, 0, 0, math.rad(8) * walkAlpha, 0, -(0.2 + flap * (0.48 * walkAlpha + 0.08)))
		p.RightWing = cf(0, 0, 0, math.rad(8) * walkAlpha, 0, (0.2 + flap * (0.48 * walkAlpha + 0.08)))
		p.TailJoint = cf(0, 0, 0, -sWave * 0.12 * walkAlpha + idleWave * 0.08, math.sin(t * 4.5) * 0.22, 0)

	elseif arch == "Krug" then
		local stomp = math.sin(t * 6.2)
		local breath = math.sin(t * 2.2)
		p.RootJoint = cf(0, (math.abs(stomp) * 0.20 * walkAlpha + breath * 0.08 * (1 - walkAlpha)) * rig.scale, 0,
			math.rad(-6 * walkAlpha), stomp * 0.14 * walkAlpha, stomp * 0.10 * walkAlpha)
		p.Neck = cf(0, 0, 0, breath * 0.05, math.sin(t * 1.5) * 0.12 * (1 - walkAlpha), -stomp * 0.06 * walkAlpha)
		p.RightShoulder = cf(0, 0, 0, -stomp * 0.55 * walkAlpha + breath * 0.06, 0, math.rad(-8) - breath * 0.04)
		p.LeftShoulder = cf(0, 0, 0, stomp * 0.45 * walkAlpha - breath * 0.05, 0, math.rad(8) + breath * 0.04)
		p.LeftHip = cf(0, 0, 0, stomp * 0.52 * walkAlpha, 0, 0)
		p.RightHip = cf(0, 0, 0, -stomp * 0.52 * walkAlpha, 0, 0)

	elseif arch == "Gromp" then
		local hop = math.sin(t * 7.5)
		local croak = math.max(0, math.sin(t * 2.4))
		p.RootJoint = cf(0, (math.max(0, hop) * 0.42 * walkAlpha + croak * 0.08 * (1 - walkAlpha)) * rig.scale, 0,
			math.rad(-10 * math.max(0, hop) * walkAlpha), 0, math.cos(t * 7.5) * 0.06 * walkAlpha)
		p.Neck = cf(0, 0, 0, croak * 0.16 * (1 - walkAlpha) + math.max(0, hop) * 0.12 * walkAlpha, math.sin(t * 1.7) * 0.1, 0)
		p.ThroatJoint = cf(0, -croak * 0.10 * rig.scale, -croak * 0.24 * rig.scale, -croak * 0.22, 0, 0)
		p.LeftHip = cf(0, 0, 0, -math.max(0, hop) * 0.72 * walkAlpha, 0, math.rad(-12) * math.max(0, hop) * walkAlpha)
		p.RightHip = cf(0, 0, 0, -math.max(0, hop) * 0.72 * walkAlpha, 0, math.rad(12) * math.max(0, hop) * walkAlpha)

	elseif arch == "Wolf" then
		local gallop = math.sin(t * 11.5)
		local gallopOff = math.sin(t * 11.5 + 1.45)
		local breath = math.sin(t * 2.8)
		p.RootJoint = cf(0, (math.abs(gallop) * 0.26 * walkAlpha + breath * 0.06 * (1 - walkAlpha)) * rig.scale, 0,
			gallop * 0.14 * walkAlpha + breath * 0.03, 0, 0)
		p.Neck = cf(0, 0, 0, -gallop * 0.1 * walkAlpha + math.rad(-8 * walkAlpha), math.sin(t * 1.8) * 0.14 * (1 - walkAlpha), 0)
		p.FrontLeftHip = cf(0, 0, 0, gallop * 0.78 * walkAlpha, 0, 0)
		p.FrontRightHip = cf(0, 0, 0, -gallop * 0.78 * walkAlpha, 0, 0)
		p.HindLeftHip = cf(0, 0, 0, gallopOff * 0.82 * walkAlpha, 0, 0)
		p.HindRightHip = cf(0, 0, 0, -gallopOff * 0.82 * walkAlpha, 0, 0)
		p.TailJoint = cf(0, 0, 0, math.rad(12) * walkAlpha + breath * 0.08, math.sin(t * (walkAlpha > 0.2 and 12 or 4.5)) * 0.35, 0)

	else
		-- Humanoid / Boss
		local freq = rig.isBoss and 5.2 or 7.6
		local stride = math.sin(t * freq)
		local breath = math.sin(t * 2.3)
		local sway = rig.isBoss and 0.12 or 0.09
		p.RootJoint = cf(0, (math.abs(stride) * 0.18 * walkAlpha + breath * 0.09 * (1 - walkAlpha)) * rig.scale, 0,
			math.rad(-7 * walkAlpha) + breath * 0.03 * (1 - walkAlpha), stride * sway * walkAlpha, stride * 0.05 * walkAlpha)
		p.Neck = cf(0, 0, 0, math.rad(5 * walkAlpha) + breath * 0.04, -stride * 0.08 * walkAlpha + math.sin(t * 1.3) * 0.14 * (1 - walkAlpha), 0)
		p.RightShoulder = cf(0, 0, 0, -stride * 0.62 * walkAlpha + math.rad(8) * (1 - walkAlpha), 0, math.rad(6) + breath * 0.06)
		p.LeftShoulder = cf(0, 0, 0, stride * 0.62 * walkAlpha + math.rad(8) * (1 - walkAlpha), 0, math.rad(-6) - breath * 0.06)
		p.LeftHip = cf(0, 0, 0, stride * 0.68 * walkAlpha, 0, 0)
		p.RightHip = cf(0, 0, 0, -stride * 0.68 * walkAlpha, 0, 0)
	end

	return p
end

local function overlayAttackPose(rig, p, now)
	local act = rig.action
	if not act then return end

	local elapsed = now - act.startT
	local windup = act.duration
	local strikeEnd = windup + 0.11
	local recoverEnd = strikeEnd + 0.24
	local totalEnd = (act.name == "BossNova") and (windup + 0.4) or recoverEnd

	if elapsed >= totalEnd then
		rig.action = nil
		return
	end

	local s = rig.scale
	local name = act.name

	-- Normalized phase values
	local w = (elapsed < windup) and easeInBack(elapsed / windup) or 1
	local k = (elapsed >= windup and elapsed < strikeEnd) and easeOutExpo((elapsed - windup) / (strikeEnd - windup)) or (elapsed >= strikeEnd and 1 or 0)
	local r = (elapsed >= strikeEnd) and easeOutQuad((elapsed - strikeEnd) / (totalEnd - strikeEnd)) or 0
	local invR = 1 - r

	-- Trigger synchronized strike VFX once at impact apex!
	if elapsed >= windup and not act.fxFired then
		act.fxFired = true
		local look = rig.hrp.CFrame.LookVector
		local origin = rig.hrp.Position + Vector3.new(0, 0.5 * s, 0)
		if name == "SwipeR" or name == "ColossusCleaveR" then
			spawnCrescentSlash(origin, look, rig.accent, (rig.isBoss and 6.2 or 3.6) * math.max(0.85, s * 0.8), 18, 138, rig.isBoss)
		elseif name == "SwipeL" or name == "ColossusCleaveL" then
			spawnCrescentSlash(origin, look, rig.accent, (rig.isBoss and 6.2 or 3.6) * math.max(0.85, s * 0.8), -18, 138, rig.isBoss)
		elseif name == "HeavySlam" or name == "BoulderSmash" then
			local groundY = rig.hrp.Position.Y - rig.foot + 0.18
			local hitP = rig.hrp.Position + look * (3.2 * s)
			spawnSlamShockwave(Vector3.new(hitP.X, groundY, hitP.Z), (rig.isBoss and 14.5 or 7.5) * math.max(0.85, s * 0.78), rig.accent, s)
		elseif name == "ShoulderBash" then
			spawnWindCone(origin, look, rig.accent, s)
		elseif name == "BeakSnap" or name == "TalonLunge" then
			spawnCrescentSlash(origin + look * (1.0 * s), look, rig.accent, 2.8 * math.max(0.85, s), 0, 105, false)
		elseif name == "FangBite" then
			spawnCrescentSlash(origin + look * (1.2 * s), look, rig.accent, 3.2 * math.max(0.85, s), 25, 110, false)
		elseif name == "ClawRend" then
			spawnCrescentSlash(origin + look * (1.2 * s), look, rig.accent, 3.4 * math.max(0.85, s), 34, 115, false)
			spawnCrescentSlash(origin + look * (1.2 * s), look, rig.accent, 3.4 * math.max(0.85, s), -34, 115, false)
		elseif name == "TongueLash" then
			local toPos = (act.targetPos and typeof(act.targetPos) == "Vector3") and act.targetPos or (origin + look * 8)
			spawnTongueBeam(rig.head and rig.head.Position or origin, toPos, rig.accent)
		elseif name == "BossCast" then
			spawnSlamShockwave(origin, 11.0, rig.accent, s * 0.9)
		elseif name == "BossNova" then
			spawnSlamShockwave(Vector3.new(rig.hrp.Position.X, rig.hrp.Position.Y - rig.foot + 0.25, rig.hrp.Position.Z), 22.0, rig.accent, s)
		end
	end

	-- Blend windup -> strike -> recovery poses
	local function blend(windCF, strikeCF)
		if elapsed < windup then
			return CFrame.new():Lerp(windCF, w)
		elseif elapsed < strikeEnd then
			return windCF:Lerp(strikeCF, k)
		else
			return strikeCF:Lerp(CFrame.new(), r)
		end
	end

	if name == "SwipeR" or name == "ColossusCleaveR" then
		p.RootJoint = blend(cf(0, 0, 0.25 * s, math.rad(10), math.rad(-32), math.rad(-6)), cf(0, 0, -0.45 * s, math.rad(-16), math.rad(38), math.rad(8)))
		p.RightShoulder = blend(cf(0, 0, 0, math.rad(125), math.rad(-25), math.rad(38)), cf(0, 0, 0, math.rad(42), math.rad(72), math.rad(-28)))
		p.LeftShoulder = blend(cf(0, 0, 0, math.rad(-20), 0, math.rad(-18)), cf(0, 0, 0, math.rad(-32), 0, math.rad(-28)))
		p.Neck = blend(cf(0, 0, 0, 0, math.rad(28), 0), cf(0, 0, 0, 0, math.rad(-24), 0))

	elseif name == "SwipeL" or name == "ColossusCleaveL" then
		p.RootJoint = blend(cf(0, 0, 0.25 * s, math.rad(10), math.rad(32), math.rad(6)), cf(0, 0, -0.45 * s, math.rad(-16), math.rad(-38), math.rad(-8)))
		p.LeftShoulder = blend(cf(0, 0, 0, math.rad(125), math.rad(25), math.rad(-38)), cf(0, 0, 0, math.rad(42), math.rad(-72), math.rad(28)))
		p.RightShoulder = blend(cf(0, 0, 0, math.rad(-20), 0, math.rad(18)), cf(0, 0, 0, math.rad(-32), 0, math.rad(28)))
		p.Neck = blend(cf(0, 0, 0, 0, math.rad(-28), 0), cf(0, 0, 0, 0, math.rad(24), 0))

	elseif name == "HeavySlam" or name == "BoulderSmash" then
		p.RootJoint = blend(cf(0, 0.45 * s, 0.2 * s, math.rad(18), 0, 0), cf(0, -0.42 * s, -0.55 * s, math.rad(-28), 0, 0))
		p.RightShoulder = blend(cf(0, 0, 0, math.rad(165), 0, math.rad(18)), cf(0, 0, 0, math.rad(16), 0, math.rad(-12)))
		p.LeftShoulder = blend(cf(0, 0, 0, math.rad(158), 0, math.rad(-18)), cf(0, 0, 0, math.rad(18), 0, math.rad(12)))
		p.Neck = blend(cf(0, 0, 0, math.rad(22), 0, 0), cf(0, 0, 0, math.rad(-18), 0, 0))

	elseif name == "ShoulderBash" then
		p.RootJoint = blend(cf(0, -0.15 * s, 0.25 * s, math.rad(-8), math.rad(-42), math.rad(-12)), cf(0, -0.15 * s, -0.65 * s, math.rad(-22), math.rad(36), math.rad(10)))
		p.RightShoulder = blend(cf(0, 0, 0, math.rad(38), math.rad(-22), math.rad(18)), cf(0, 0, 0, math.rad(72), math.rad(30), math.rad(-18)))

	elseif name == "BeakSnap" or name == "TalonLunge" then
		p.RootJoint = blend(cf(0, 0.2 * s, 0.35 * s, math.rad(22), 0, 0), cf(0, -0.18 * s, -0.7 * s, math.rad(-30), 0, 0))
		p.Neck = blend(cf(0, 0, 0, math.rad(28), 0, 0), cf(0, 0, 0, math.rad(-34), 0, 0))
		p.LeftWing = blend(cf(0, 0, 0, math.rad(-15), 0, math.rad(-72)), cf(0, 0, 0, math.rad(18), 0, math.rad(28)))
		p.RightWing = blend(cf(0, 0, 0, math.rad(-15), 0, math.rad(72)), cf(0, 0, 0, math.rad(18), 0, math.rad(-28)))

	elseif name == "FangBite" or name == "ClawRend" or name == "WolfPounce" then
		p.RootJoint = blend(cf(0, -0.35 * s, 0.35 * s, math.rad(-14), 0, 0), cf(0, 0.25 * s, -0.75 * s, math.rad(12), 0, 0))
		p.Neck = blend(cf(0, 0, 0, math.rad(20), 0, 0), cf(0, 0, 0, math.rad(-26), 0, 0))
		p.FrontLeftHip = blend(cf(0, 0, 0, math.rad(-38), 0, 0), cf(0, 0, 0, math.rad(68), 0, 0))
		p.FrontRightHip = blend(cf(0, 0, 0, math.rad(-38), 0, 0), cf(0, 0, 0, math.rad(68), 0, 0))
		p.TailJoint = blend(cf(0, 0, 0, math.rad(-14), 0, 0), cf(0, 0, 0, math.rad(32), 0, 0))

	elseif name == "TongueLash" or name == "GrompHop" then
		p.RootJoint = blend(cf(0, -0.38 * s, 0.25 * s, math.rad(12), 0, 0), cf(0, 0.32 * s, -0.5 * s, math.rad(-18), 0, 0))
		p.Neck = blend(cf(0, 0, 0, math.rad(24), 0, 0), cf(0, 0, 0, math.rad(-24), 0, 0))
		p.ThroatJoint = blend(cf(0, -0.15 * s, -0.25 * s, 0, 0, 0), cf(0, 0, 0.1 * s, 0, 0, 0))

	elseif name == "BossCast" or name == "BossNova" then
		p.RootJoint = blend(cf(0, 0.55 * s, 0, math.rad(12), 0, 0), cf(0, -0.25 * s, 0, math.rad(-16), 0, 0))
		p.RightShoulder = blend(cf(0, 0, 0, math.rad(158), 0, math.rad(32)), cf(0, 0, 0, math.rad(38), 0, math.rad(78)))
		p.LeftShoulder = blend(cf(0, 0, 0, math.rad(158), 0, math.rad(-32)), cf(0, 0, 0, math.rad(38), 0, math.rad(-78)))
		p.Neck = blend(cf(0, 0, 0, math.rad(24), 0, 0), cf(0, 0, 0, math.rad(-10), 0, 0))
	end

	-- Extra punchy chest pop on strike apex
	if elapsed >= windup and elapsed < strikeEnd and invR > 0 then
		p.Neck = (p.Neck or CFrame.new())
	end
end

-- ============================================================
-- RENDER LOOP (DISTANCE-CULLED 60 FPS)
-- ============================================================

RunService.RenderStepped:Connect(function(dt)
	frameCount += 1
	local now = tick()
	local eye = camera and camera.CFrame or CFrame.identity
	local camPos, ahead = eye.Position, eye.LookVector
	local smoothAlpha = math.clamp(dt * 16, 0.12, 0.55)

	for model, rig in pairs(rigs) do
		if not model.Parent or not rig.hrp.Parent then
			rigs[model] = nil
			continue
		end

		local off = rig.hrp.Position - camPos
		local dist = off.Magnitude
		if dist > MAX_ANIM_DIST * Perf.far and not rig.deadAt then
			if not rig.culled then
				rig.culled = true
				for jName, joint in pairs(rig.joints) do
					if joint.Parent and rig.baseC0[jName] then
						joint.C0 = rig.baseC0[jName]
					end
				end
			end
			continue
		end
		rig.culled = false

		-- Throttle mid-distance mobs to every 2nd frame for smooth CPU budget
		if dist > FULL_FPS_DIST * Perf.far and (frameCount % 2 == 0) and not rig.action and not rig.deadAt then
			continue
		end
		-- out of the picture: every 4th frame
		if dist > 35 and frameCount % 4 ~= 0 and not rig.deadAt and off:Dot(ahead) < dist * 0.2 then continue end

		local pose = {}

		if rig.deadAt then
			local dT = clamp01((now - rig.deadAt) / 0.55)
			local fall = easeOutBack(dT)
			pose.RootJoint = cf(0, -1.05 * rig.scale * dT, 0.4 * rig.scale * dT, math.rad(82 * fall), 0, math.rad(12 * fall))
			pose.LeftShoulder = cf(0, 0, 0, math.rad(-20 * dT), 0, math.rad(-68 * dT))
			pose.RightShoulder = cf(0, 0, 0, math.rad(-20 * dT), 0, math.rad(68 * dT))
			pose.LeftHip = cf(0, 0, 0, math.rad(18 * dT), 0, math.rad(-18 * dT))
			pose.RightHip = cf(0, 0, 0, math.rad(12 * dT), 0, math.rad(18 * dT))
		else
			local vel = rig.hrp.AssemblyLinearVelocity
			local hSpd = Vector3.new(vel.X, 0, vel.Z).Magnitude
			if rig.boss then
				local m = rig.model
				local at = workspace:GetServerTimeNow() - (m:GetAttribute("ActAt") or 0)
				local spin
				pose, spin = BossPoses.pose(rig.boss, now, rig.hrp.Anchored and 0 or hSpd, m:GetAttribute("Act"), at, (m:GetAttribute("ActLen") or 0) - at, rig.scale)
				rig.turn += dt * (0.35 + spin)
				if rig.boss == "Void" then pose.HaloJoint = (pose.HaloJoint or CFrame.identity) * CFrame.Angles(0, 0, rig.turn) end
			else
				pose = computeBasePose(rig, now, hSpd, vel.Y)
				overlayAttackPose(rig, pose, now)
			end

			-- Overlay HitFlinch recoil
			if rig.flinch then
				local fe = now - rig.flinch.startT
				if fe >= rig.flinch.duration then
					rig.flinch = nil
				else
					local fAmt = math.sin((fe / rig.flinch.duration) * math.pi)
					if rig.boss then fAmt *= 0.3 end -- a boss only twitches
					local strength = rig.flinch.heavy and 1.35 or 0.9
					pose.RootJoint = (pose.RootJoint or CFrame.new()) * cf(0, 0, 0.25 * rig.scale * fAmt, math.rad(20 * strength * fAmt), math.rad(14 * fAmt), 0)
					pose.Neck = (pose.Neck or CFrame.new()) * cf(0, 0, 0, math.rad(22 * strength * fAmt), math.rad(-18 * fAmt), 0)
					pose.LeftShoulder = (pose.LeftShoulder or CFrame.new()) * cf(0, 0, 0, math.rad(22 * fAmt), 0, math.rad(-22 * fAmt))
					pose.RightShoulder = (pose.RightShoulder or CFrame.new()) * cf(0, 0, 0, math.rad(22 * fAmt), 0, math.rad(22 * fAmt))
				end
			end
		end

		local alpha = (rig.action or rig.flinch or rig.deadAt or rig.boss) and math.clamp(dt * 28, 0.28, 0.85) or smoothAlpha
		for jName, joint in pairs(rig.joints) do
			local offset, base = pose[jName], rig.baseC0[jName]
			if base then
				if offset or rig.boss or not rig.still[jName] then
					local now0 = joint.C0:Lerp(offset and base * offset or base, alpha)
					joint.C0 = now0
					rig.still[jName] = not offset and now0:FuzzyEq(base, 1e-4) -- a joint without a pose that is back in its place can be left alone
				end
			end
		end
	end
end)

print("MobAnimatorClient loaded!")
