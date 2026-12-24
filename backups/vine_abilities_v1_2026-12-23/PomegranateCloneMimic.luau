-- PomegranateCloneMimic: Mimics all user abilities from the Pomegranate Shadow clone's position.
-- Aimed abilities converge on the player's cursor/direction; melee & AoE abilities fire around the clone.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Abilities = RS:WaitForChild("Abilities")

local Mimic = {}

-- Weak caches so overlapping clone animations never corrupt the Dummy's resting C0 joints
local restingJointC0 = setmetatable({}, { __mode = "k" })
local jointAnimToken = setmetatable({}, { __mode = "k" })

local SHADOW_CRIMSON = Color3.fromRGB(205, 32, 68)
local SHADOW_BRIGHT = Color3.fromRGB(255, 75, 110)

function Mimic.isAliveClone(st)
	return st
		and st.model and st.model.Parent
		and st.root and st.root.Parent
		and tick() <= st.expiresAt
end

function Mimic.getEnemyModels(casterChar)
	local results = {}
	local seen = {}

	local function collect(container)
		if not container then return end
		for _, m in ipairs(container:GetChildren()) do
			if m:IsA("Model")
				and m ~= casterChar
				and m.Name ~= "Gardener"
				and not m:GetAttribute("IsShadowClone")
				and not m:GetAttribute("PvPSafe")
				and not seen[m]
			then
				seen[m] = true
				local root = m:FindFirstChild("HumanoidRootPart")
				local hum = m:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 then
					table.insert(results, { model = m, root = root, hum = hum })
				end
			end
		end
	end

	collect(workspace)
	local mapFolder = workspace:FindFirstChild("Map")
	collect(mapFolder and mapFolder:FindFirstChild("ActiveMobs"))

	return results
end

function Mimic.buildExclude(casterChar, cloneModel, extra)
	local list = {}
	if casterChar then table.insert(list, casterChar) end
	if cloneModel then table.insert(list, cloneModel) end
	local clonesFolder = workspace:FindFirstChild("ShadowClones")
	if clonesFolder then table.insert(list, clonesFolder) end
	if extra then
		for _, item in ipairs(extra) do
			table.insert(list, item)
		end
	end
	return list
end

function Mimic.groundY(pos, extraIgnore)
	local list = {}
	if extraIgnore then
		for _, inst in ipairs(extraIgnore) do
			table.insert(list, inst)
		end
	end
	local clonesFolder = workspace:FindFirstChild("ShadowClones")
	if clonesFolder then table.insert(list, clonesFolder) end
	local mapFolder = workspace:FindFirstChild("Map")
	local activeMobs = mapFolder and mapFolder:FindFirstChild("ActiveMobs")
	if activeMobs then table.insert(list, activeMobs) end

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = list
	local hit = workspace:Raycast(pos + Vector3.new(0, 12, 0), Vector3.new(0, -60, 0), rp)
	return hit and hit.Position.Y or pos.Y
end

function Mimic.faceCloneToward(cloneRoot, worldPosOrDir, isDir)
	if not cloneRoot or not cloneRoot.Parent then return Vector3.new(0, 0, -1) end
	local dir
	if isDir then
		dir = Vector3.new(worldPosOrDir.X, 0, worldPosOrDir.Z)
	else
		dir = Vector3.new(worldPosOrDir.X - cloneRoot.Position.X, 0, worldPosOrDir.Z - cloneRoot.Position.Z)
	end
	if dir.Magnitude < 0.01 then
		local look = cloneRoot.CFrame.LookVector
		dir = Vector3.new(look.X, 0, look.Z)
		if dir.Magnitude < 0.01 then dir = Vector3.new(0, 0, -1) end
	end
	dir = dir.Unit
	cloneRoot.CFrame = CFrame.lookAt(cloneRoot.Position, cloneRoot.Position + dir)
	return dir
end

local function tweenJoint(joint, targetOffset, inTime, holdTime, outTime)
	if not joint or not joint:IsA("Motor6D") then return end
	local orig = restingJointC0[joint]
	if not orig then
		orig = joint.C0
		restingJointC0[joint] = orig
	end
	local token = (jointAnimToken[joint] or 0) + 1
	jointAnimToken[joint] = token

	TweenService:Create(joint, TweenInfo.new(inTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		C0 = orig * targetOffset,
	}):Play()

	if outTime and outTime > 0 then
		task.delay(inTime + (holdTime or 0.05), function()
			if joint and joint.Parent and jointAnimToken[joint] == token then
				TweenService:Create(joint, TweenInfo.new(outTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					C0 = orig,
				}):Play()
			end
		end)
	end
end

function Mimic.animateClone(cloneModel, style)
	if not cloneModel or not cloneModel.Parent then return end
	local torso = cloneModel:FindFirstChild("Torso")
	local root = cloneModel:FindFirstChild("HumanoidRootPart")
	if not torso or not root then return end

	local rShoulder = torso:FindFirstChild("Right Shoulder")
	local lShoulder = torso:FindFirstChild("Left Shoulder")
	local rJoint = root:FindFirstChild("RootJoint")

	if style == "throw" then
		tweenJoint(rShoulder, CFrame.Angles(0, 0, math.rad(105)), 0.12, 0.08, 0.18)
	elseif style == "slash" then
		tweenJoint(rShoulder, CFrame.Angles(math.rad(-25), math.rad(55), math.rad(90)), 0.14, 0.08, 0.16)
	elseif style == "slam" then
		tweenJoint(rShoulder, CFrame.Angles(0, 0, math.rad(145)), 0.14, 0.12, 0.22)
		tweenJoint(lShoulder, CFrame.Angles(0, 0, math.rad(-145)), 0.14, 0.12, 0.22)
	elseif style == "channel" then
		tweenJoint(rShoulder, CFrame.Angles(0, 0, math.rad(88)), 0.14, 0.45, 0.2)
		tweenJoint(lShoulder, CFrame.Angles(0, 0, math.rad(-88)), 0.14, 0.45, 0.2)
	elseif style == "buff" then
		tweenJoint(rShoulder, CFrame.Angles(0, 0, math.rad(45)), 0.15, 0.25, 0.2)
		tweenJoint(lShoulder, CFrame.Angles(0, 0, math.rad(-45)), 0.15, 0.25, 0.2)
	elseif style == "spin360" then
		tweenJoint(rShoulder, CFrame.Angles(0, 0, math.rad(95)), 0.08, 0.22, 0.16)
		if rJoint and rJoint:IsA("Motor6D") then
			local orig = restingJointC0[rJoint]
			if not orig then
				orig = rJoint.C0
				restingJointC0[rJoint] = orig
			end
			local token = (jointAnimToken[rJoint] or 0) + 1
			jointAnimToken[rJoint] = token
			local startT = tick()
			task.spawn(function()
				while tick() - startT < 0.22 do
					if not rJoint.Parent or jointAnimToken[rJoint] ~= token then return end
					local alpha = math.clamp((tick() - startT) / 0.22, 0, 1)
					rJoint.C0 = orig * CFrame.Angles(0, 0, alpha * math.pi * 2)
					RunService.Heartbeat:Wait()
				end
				if rJoint.Parent and jointAnimToken[rJoint] == token then
					rJoint.C0 = orig
				end
			end)
		end
	end
end

function Mimic.cleanupChannels(st)
	if not st or not st.channels then return end
	for k, cleanupFn in pairs(st.channels) do
		if type(cleanupFn) == "function" then
			pcall(cleanupFn)
		elseif type(cleanupFn) == "table" and type(cleanupFn.stop) == "function" then
			pcall(cleanupFn.stop)
		end
		st.channels[k] = nil
	end
end

-- Shared helper: apply AoE damage around a world position to living non-caster enemies
local function applyAoEDamage(casterChar, centerPos, radius, damage, onHitEach)
	local hits = 0
	for _, entry in ipairs(Mimic.getEnemyModels(casterChar)) do
		if (entry.root.Position - centerPos).Magnitude <= radius then
			hits += 1
			entry.hum:TakeDamage(damage)
			if onHitEach then
				onHitEach(entry.model, entry.root, entry.hum)
			end
		end
	end
	return hits
end

-- Shared helper: resolve target human/model from a raycast Hit instance (including ActiveMobs & Walnut nuts)
local function resolveHitHumanoid(hitInst, casterChar)
	local m = hitInst and hitInst:FindFirstAncestorOfClass("Model")
	if not m or m == casterChar or m.Name == "Gardener" or m:GetAttribute("IsShadowClone") then
		return nil, nil, nil
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
	if hum and hum.Health > 0 then
		return m, hum, root
	end
	return nil, nil, nil
end

-- Shared helper: ballistic projectile runner from clone origin toward targetPoint
local function launchArcProjectile(origin, vel, gravity, part, ignoreList, maxTime, onStep, onHit)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = ignoreList

	task.spawn(function()
		local pos = origin
		local v = vel
		local elapsed = 0
		while elapsed < maxTime and part.Parent do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			local newVel = v + Vector3.new(0, -gravity, 0) * dt
			local newPos = pos + v * dt
			local res = workspace:Raycast(pos, newPos - pos, rp)
			if res then
				if onHit then onHit(res, pos, elapsed) end
				break
			end
			pos = newPos
			v = newVel
			if onStep then
				onStep(pos, v, dt, elapsed)
			else
				part.Position = pos
			end
		end
		if part.Parent then part:Destroy() end
	end)
end

-- ============================================================
-- ABILITY HANDLERS (ALL PLANT ABILITIES)
-- ============================================================
local HANDLERS = {}

-- 1. Pomegranate Throw
HANDLERS.PomegranateThrow = function(caster, st, targetPoint)
	if typeof(targetPoint) ~= "Vector3" then return end
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.faceCloneToward(cloneRoot, targetPoint, false)
	Mimic.animateClone(st.model, "throw")

	local origin = cloneRoot.Position + cloneRoot.CFrame.LookVector * 1.5 + Vector3.new(0, 2, 0)
	local delta = targetPoint - origin
	local flightTime = math.clamp(delta.Magnitude / 60, 0.4, 2)
	local vel = (delta - 0.5 * Vector3.new(0, -70, 0) * flightTime * flightTime) / flightTime

	local pom = Instance.new("Part")
	pom.Name = "ClonePomegranate"
	pom.Shape = Enum.PartType.Ball
	pom.Size = Vector3.new(1.5, 1.5, 1.5)
	pom.Color = SHADOW_CRIMSON
	pom.Material = Enum.Material.Neon
	pom.Transparency = 0.2
	pom.Anchored = true
	pom.CanCollide = false
	pom.CanQuery = false
	pom.CFrame = CFrame.new(origin)
	pom.Parent = workspace

	local ignore = Mimic.buildExclude(char, st.model, { pom })
	local spin = 0

	launchArcProjectile(origin, vel, 70, pom, ignore, 4, function(pos, _, dt)
		spin += dt * 8
		pom.CFrame = CFrame.new(pos) * CFrame.Angles(spin, spin * 0.6, 0)
	end, function(res)
		local _, vHum = resolveHitHumanoid(res.Instance, char)
		if vHum then vHum:TakeDamage(15) end

		local splitPos = res.Position + res.Normal * 0.6
		for i = 1, 6 do
			local seed = Instance.new("Part")
			seed.Name = "ClonePomSeed"
			seed.Shape = Enum.PartType.Ball
			seed.Size = Vector3.new(0.5, 0.5, 0.5)
			seed.Color = SHADOW_BRIGHT
			seed.Material = Enum.Material.Neon
			seed.Transparency = 0.15
			seed.Anchored = true
			seed.CanCollide = false
			seed.CanQuery = false
			seed.Position = splitPos
			seed.Parent = workspace

			local sVel = Vector3.new(math.random(-16, 16), math.random(16, 26), math.random(-16, 16))
			local sIgnore = Mimic.buildExclude(char, st.model, { seed })
			local fuse = 0.55 + i * 0.12

			task.spawn(function()
				local sp, sv, se, rest = splitPos, sVel, 0, false
				local srp = RaycastParams.new()
				srp.FilterType = Enum.RaycastFilterType.Exclude
				srp.FilterDescendantsInstances = sIgnore
				while se < fuse do
					local sdt = RunService.Heartbeat:Wait()
					se += sdt
					if not rest then
						local nv = sv + Vector3.new(0, -85, 0) * sdt
						local np = sp + sv * sdt
						local r = workspace:Raycast(sp, np - sp, srp)
						if r then
							sp = r.Position + r.Normal * 0.25
							rest = true
						else
							sp, sv = np, nv
						end
						seed.Position = sp
					end
				end
				seed:Destroy()

				local burst = Instance.new("Part")
				burst.Shape = Enum.PartType.Ball
				burst.Size = Vector3.new(1, 1, 1)
				burst.Color = SHADOW_CRIMSON
				burst.Material = Enum.Material.Neon
				burst.Transparency = 0.25
				burst.Anchored = true
				burst.CanCollide = false
				burst.CanQuery = false
				burst.Position = sp
				burst.Parent = workspace
				TweenService:Create(burst, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = Vector3.new(10.5, 10.5, 10.5),
					Transparency = 1,
				}):Play()
				Debris:AddItem(burst, 0.38)
				applyAoEDamage(char, sp, 7, 12)
			end)
		end
	end)
end

-- 2. Tomato Throw
HANDLERS.TomatoThrow = function(caster, st, targetPoint)
	if typeof(targetPoint) ~= "Vector3" then return end
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.faceCloneToward(cloneRoot, targetPoint, false)
	Mimic.animateClone(st.model, "throw")

	local origin = cloneRoot.Position + cloneRoot.CFrame.LookVector * 1.5 + Vector3.new(0, 2, 0)
	local delta = targetPoint - origin
	local flightTime = math.clamp(delta.Magnitude / 55, 0.35, 2.2)
	local vel = (delta - 0.5 * Vector3.new(0, -60, 0) * flightTime * flightTime) / flightTime

	local tom = Instance.new("Part")
	tom.Name = "CloneTomato"
	tom.Shape = Enum.PartType.Ball
	tom.Size = Vector3.new(1.3, 1.3, 1.3)
	tom.Color = Color3.fromRGB(215, 40, 35)
	tom.Material = Enum.Material.Neon
	tom.Transparency = 0.15
	tom.Anchored = true
	tom.CanCollide = false
	tom.CanQuery = false
	tom.Position = origin
	tom.Parent = workspace

	local TomatoSplat = Abilities:FindFirstChild("TomatoSplat")
	local ignore = Mimic.buildExclude(char, st.model, { tom })
	launchArcProjectile(origin, vel, 60, tom, ignore, 4, nil, function(res)
		local vModel, vHum = resolveHitHumanoid(res.Instance, char)
		if vHum then
			vHum:TakeDamage(20)
			if vModel and not vModel:GetAttribute("VineRooted") then
				local oldWS = vHum.WalkSpeed
				vHum.WalkSpeed = math.min(oldWS, 8)
				task.delay(2, function()
					if vHum.Parent and not vModel:GetAttribute("VineRooted") and not vModel:GetAttribute("VineThicketSlowed") then
						vHum.WalkSpeed = oldWS
					end
				end)
			end
			local vPlr = vModel and Players:GetPlayerFromCharacter(vModel)
			if vPlr and TomatoSplat then TomatoSplat:FireClient(vPlr) end
		end
	end)
end

-- 3. Cherry Tomato Barrage
HANDLERS.CherryBarrage = function(caster, st, targetPoint)
	if typeof(targetPoint) ~= "Vector3" then return end
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.faceCloneToward(cloneRoot, targetPoint, false)
	Mimic.animateClone(st.model, "throw")

	task.spawn(function()
		for i = 1, 6 do
			if not Mimic.isAliveClone(st) then break end
			local origin = cloneRoot.Position + cloneRoot.CFrame.LookVector * 1.6 + Vector3.new(0, 1.5, 0)
			local dir = (targetPoint - origin)
			dir = (dir.Magnitude > 0.05) and dir.Unit or cloneRoot.CFrame.LookVector
			local spread = CFrame.Angles((math.random() - 0.5) * 0.06, (math.random() - 0.5) * 0.06, 0)
			local shotVel = (spread * dir) * 90

			local ch = Instance.new("Part")
			ch.Name = "CloneCherry"
			ch.Shape = Enum.PartType.Ball
			ch.Size = Vector3.new(0.7, 0.7, 0.7)
			ch.Color = Color3.fromRGB(220, 45, 45)
			ch.Material = Enum.Material.Neon
			ch.Anchored = true
			ch.CanCollide = false
			ch.CanQuery = false
			ch.Position = origin
			ch.Parent = workspace

			local ignore = Mimic.buildExclude(char, st.model, { ch })
			launchArcProjectile(origin, shotVel, 25, ch, ignore, 1.2, nil, function(res)
				local vModel, vHum = resolveHitHumanoid(res.Instance, char)
				if vHum then
					local isNut = vModel and vModel.Name:match("Walnut") ~= nil
					vHum:TakeDamage(isNut and 18 or 6)
				end
			end)
			task.wait(0.12)
		end
	end)
end

-- 4. Kiwi Toss
HANDLERS.KiwiToss = function(caster, st, targetPoint)
	if typeof(targetPoint) ~= "Vector3" then return end
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.faceCloneToward(cloneRoot, targetPoint, false)
	Mimic.animateClone(st.model, "throw")

	local origin = cloneRoot.Position + cloneRoot.CFrame.LookVector * 1.5 + Vector3.new(0, 2, 0)
	local delta = targetPoint - origin
	local flightTime = math.clamp(delta.Magnitude / 65, 0.35, 2.0)
	local vel = (delta - 0.5 * Vector3.new(0, -60, 0) * flightTime * flightTime) / flightTime

	local kiwi = Instance.new("Part")
	kiwi.Name = "CloneKiwi"
	kiwi.Shape = Enum.PartType.Ball
	kiwi.Size = Vector3.new(1.2, 1.2, 1.2)
	kiwi.Color = Color3.fromRGB(130, 195, 50)
	kiwi.Material = Enum.Material.Neon
	kiwi.Transparency = 0.15
	kiwi.Anchored = true
	kiwi.CanCollide = false
	kiwi.CanQuery = false
	kiwi.Position = origin
	kiwi.Parent = workspace

	local KiwiSplat = Abilities:FindFirstChild("KiwiSplat")
	local ignore = Mimic.buildExclude(char, st.model, { kiwi })
	launchArcProjectile(origin, vel, 60, kiwi, ignore, 3.5, function(pos, _, _, elapsed)
		local sz = math.clamp(1.2 + elapsed * 1.8, 1.2, 4.5)
		kiwi.Size = Vector3.new(sz, sz, sz)
		kiwi.Position = pos
	end, function(res, pos, elapsed)
		local frac = math.clamp(elapsed / 1.5, 0, 1)
		local dmg = math.floor(14 + frac * 18)
		applyAoEDamage(char, res.Position, 3.5 + frac * 2.5, dmg, function(m)
			local vPlr = Players:GetPlayerFromCharacter(m)
			if vPlr and KiwiSplat then KiwiSplat:FireClient(vPlr, frac) end
		end)
	end)
end

-- 5. Peel Trap
HANDLERS.PeelThrow = function(caster, st, targetPos)
	if typeof(targetPos) ~= "Vector3" then return end
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.faceCloneToward(cloneRoot, targetPos, false)
	Mimic.animateClone(st.model, "throw")

	local flatOff = Vector3.new(targetPos.X - cloneRoot.Position.X, 0, targetPos.Z - cloneRoot.Position.Z)
	if flatOff.Magnitude > 75 then
		local clamped = cloneRoot.Position + flatOff.Unit * 75
		targetPos = Vector3.new(clamped.X, targetPos.Y, clamped.Z)
	end

	local origin = cloneRoot.Position + cloneRoot.CFrame.LookVector * 2 + Vector3.new(0, 2.5, 0)
	local g = Vector3.new(0, -70, 0)
	local flightT = 0.55
	local vel = (targetPos - origin - 0.5 * g * flightT * flightT) / flightT

	local peel = Instance.new("Part")
	peel.Name = "CloneBananaPeel"
	peel.Size = Vector3.new(2.8, 0.5, 2.8)
	peel.Color = Color3.fromRGB(245, 220, 70)
	peel.Material = Enum.Material.Neon
	peel.Transparency = 0.15
	peel.Anchored = true
	peel.CanCollide = false
	peel.CanQuery = false
	peel.Position = origin
	peel.Parent = workspace

	local ignore = Mimic.buildExclude(char, st.model, { peel })
	launchArcProjectile(origin, vel, 70, peel, ignore, flightT, nil, function(res)
		local gy = Mimic.groundY(res.Position, { st.model })
		local center = Vector3.new(res.Position.X, gy + 0.25, res.Position.Z)
		local armed = Instance.new("Part")
		armed.Name = "ArmedClonePeel"
		armed.Size = Vector3.new(3.6, 0.4, 3.6)
		armed.Color = Color3.fromRGB(245, 220, 70)
		armed.Material = Enum.Material.Neon
		armed.Transparency = 0.2
		armed.Anchored = true
		armed.CanCollide = false
		armed.CanQuery = false
		armed.Position = center
		armed.Parent = workspace

		local triggered = false
		local startT = tick()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if triggered or not armed.Parent or tick() - startT > 12 then
				conn:Disconnect()
				if armed.Parent then armed:Destroy() end
				return
			end
			for _, entry in ipairs(Mimic.getEnemyModels(char)) do
				if (entry.root.Position - center).Magnitude <= 4.0 then
					triggered = true
					entry.hum:TakeDamage(12)
					entry.root.AssemblyLinearVelocity = Vector3.new(0, 28, 0)
					armed:Destroy()
					conn:Disconnect()
					return
				end
			end
		end)
	end)
end

-- 6. Digestive Dissolve (Acid Puddle)
HANDLERS.AcidSpit = function(caster, st, targetPos)
	if typeof(targetPos) ~= "Vector3" then return end
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.faceCloneToward(cloneRoot, targetPos, false)
	Mimic.animateClone(st.model, "throw")

	local flatOff = Vector3.new(targetPos.X - cloneRoot.Position.X, 0, targetPos.Z - cloneRoot.Position.Z)
	if flatOff.Magnitude > 70 then
		local clamped = cloneRoot.Position + flatOff.Unit * 70
		targetPos = Vector3.new(clamped.X, targetPos.Y, clamped.Z)
	end
	local gy = Mimic.groundY(targetPos, { char, st.model })
	local center = Vector3.new(targetPos.X, gy + 0.08, targetPos.Z)

	local puddle = Instance.new("Part")
	puddle.Name = "CloneAcidPuddle"
	puddle.Shape = Enum.PartType.Cylinder
	puddle.Size = Vector3.new(0.2, 22, 22)
	puddle.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90))
	puddle.Color = Color3.fromRGB(120, 220, 60)
	puddle.Material = Enum.Material.Neon
	puddle.Transparency = 0.35
	puddle.Anchored = true
	puddle.CanCollide = false
	puddle.CanQuery = false
	puddle.Parent = workspace

	local acc, startT = 0, tick()
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if tick() - startT > 7 or not puddle.Parent then
			conn:Disconnect()
			if puddle.Parent then puddle:Destroy() end
			return
		end
		acc += dt
		if acc >= 0.35 then
			acc = 0
			for _, entry in ipairs(Mimic.getEnemyModels(char)) do
				local d = (Vector3.new(entry.root.Position.X, 0, entry.root.Position.Z) - Vector3.new(center.X, 0, center.Z)).Magnitude
				if d <= 11 and math.abs(entry.root.Position.Y - center.Y) <= 8 then
					entry.hum:TakeDamage(7)
				end
			end
		end
	end)
end

-- 7. Sunflare Flash
HANDLERS.FlashThrow = function(caster, st, targetPoint)
	if typeof(targetPoint) ~= "Vector3" then return end
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.faceCloneToward(cloneRoot, targetPoint, false)
	Mimic.animateClone(st.model, "throw")

	local origin = cloneRoot.Position + cloneRoot.CFrame.LookVector * 1.5 + Vector3.new(0, 2, 0)
	local delta = targetPoint - origin
	local flightTime = math.clamp(delta.Magnitude / 65, 0.35, 1.4)
	local vel = (delta - 0.5 * Vector3.new(0, -80, 0) * flightTime * flightTime) / flightTime

	local nade = Instance.new("Part")
	nade.Name = "CloneSunflare"
	nade.Size = Vector3.new(0.9, 0.9, 1.3)
	nade.Color = Color3.fromRGB(255, 225, 80)
	nade.Material = Enum.Material.Neon
	nade.Anchored = true
	nade.CanCollide = false
	nade.CanQuery = false
	nade.Position = origin
	nade.Parent = workspace

	local FlashDetonate = Abilities:FindFirstChild("FlashDetonate")
	local ignore = Mimic.buildExclude(char, st.model, { nade })
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = ignore

	task.spawn(function()
		local pos, v, elapsed = origin, vel, 0
		while elapsed < 1.6 and nade.Parent do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			local nv = v + Vector3.new(0, -80, 0) * dt
			local np = pos + v * dt
			local res = workspace:Raycast(pos, np - pos, rp)
			if res then
				pos = res.Position + res.Normal * 0.3
				v = (v - 2 * v:Dot(res.Normal) * res.Normal) * 0.5
			else
				pos, v = np, nv
			end
			nade.Position = pos
		end
		nade:Destroy()
		local flash = Instance.new("Part")
		flash.Shape = Enum.PartType.Ball
		flash.Size = Vector3.new(2, 2, 2)
		flash.Color = Color3.fromRGB(255, 255, 240)
		flash.Material = Enum.Material.Neon
		flash.Anchored = true
		flash.CanCollide = false
		flash.CanQuery = false
		flash.Position = pos
		flash.Parent = workspace
		TweenService:Create(flash, TweenInfo.new(0.4), { Size = Vector3.new(16, 16, 16), Transparency = 1 }):Play()
		Debris:AddItem(flash, 0.45)
		if FlashDetonate then FlashDetonate:FireAllClients(pos) end
	end)
end

-- 8. Puff Mine
HANDLERS.PlacePuffMine = function(caster, st, targetPoint)
	if typeof(targetPoint) ~= "Vector3" then return end
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.faceCloneToward(cloneRoot, targetPoint, false)
	Mimic.animateClone(st.model, "throw")

	local flat = Vector3.new(targetPoint.X - cloneRoot.Position.X, 0, targetPoint.Z - cloneRoot.Position.Z)
	local pos = (flat.Magnitude > 120) and (cloneRoot.Position + flat.Unit * 120) or targetPoint
	local gy = Mimic.groundY(pos, { char, st.model })
	local minePos = Vector3.new(pos.X, gy + 0.6, pos.Z)

	local mine = Instance.new("Part")
	mine.Name = "ClonePuffMine"
	mine.Shape = Enum.PartType.Ball
	mine.Size = Vector3.new(2.2, 1.8, 2.2)
	mine.Color = Color3.fromRGB(180, 75, 215)
	mine.Material = Enum.Material.Neon
	mine.Transparency = 0.15
	mine.Anchored = true
	mine.CanCollide = false
	mine.CanQuery = false
	mine.Position = minePos
	mine.Parent = workspace

	local PuffMineDistort = Abilities:FindFirstChild("PuffMineDistort")
	local popped = false
	local startT = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if popped or not mine.Parent or tick() - startT > 14 then
			conn:Disconnect()
			if mine.Parent then mine:Destroy() end
			return
		end
		for _, entry in ipairs(Mimic.getEnemyModels(char)) do
			if (entry.root.Position - minePos).Magnitude <= 6.5 then
				popped = true
				conn:Disconnect()
				mine:Destroy()
				applyAoEDamage(char, minePos, 11, 18, function(m)
					local vPlr = Players:GetPlayerFromCharacter(m)
					if vPlr and PuffMineDistort then PuffMineDistort:FireClient(vPlr, 3.5) end
				end)
				local blast = Instance.new("Part")
				blast.Shape = Enum.PartType.Ball
				blast.Size = Vector3.new(2, 2, 2)
				blast.Color = Color3.fromRGB(185, 85, 225)
				blast.Material = Enum.Material.Neon
				blast.Transparency = 0.25
				blast.Anchored = true
				blast.CanCollide = false
				blast.CanQuery = false
				blast.Position = minePos
				blast.Parent = workspace
				TweenService:Create(blast, TweenInfo.new(0.4), { Size = Vector3.new(18, 18, 18), Transparency = 1 }):Play()
				Debris:AddItem(blast, 0.45)
				return
			end
		end
	end)
end

-- 9. Banana Boomerang
HANDLERS.BoomerangThrow = function(caster, st, dir, chargeFrac)
	if typeof(dir) ~= "Vector3" or dir.Magnitude < 0.01 then return end
	dir = dir.Unit
	chargeFrac = math.clamp(tonumber(chargeFrac) or 0.5, 0, 1)
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.faceCloneToward(cloneRoot, dir, true)
	Mimic.animateClone(st.model, "throw")

	local rang = Instance.new("Part")
	rang.Name = "CloneBoomerang"
	rang.Size = Vector3.new(2.2, 0.4, 1.0)
	rang.Color = Color3.fromRGB(245, 220, 65)
	rang.Material = Enum.Material.Neon
	rang.Anchored = true
	rang.CanCollide = false
	rang.CanQuery = false
	local startPos = cloneRoot.Position + dir * 2 + Vector3.new(0, 1, 0)
	rang.Position = startPos
	rang.Parent = workspace

	local maxDist = 25 + chargeFrac * 60
	local speed = 75
	local returning = false
	local hitOut, hitBack = {}, {}
	local elapsed, spin = 0, 0
	local pos = startPos

	task.spawn(function()
		while rang.Parent and elapsed < 4 do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			spin += dt * 20

			if not returning then
				pos += dir * speed * dt
				if (pos - startPos).Magnitude >= maxDist then
					returning = true
				end
			else
				local anchor = (cloneRoot.Parent) and cloneRoot.Position or startPos
				local toAnchor = anchor - pos
				if toAnchor.Magnitude <= 3.5 then break end
				pos += toAnchor.Unit * speed * dt
			end

			rang.CFrame = CFrame.new(pos) * CFrame.Angles(0, spin, 0)
			local hitSet = returning and hitBack or hitOut
			for _, entry in ipairs(Mimic.getEnemyModels(char)) do
				if not hitSet[entry.model] and (entry.root.Position - pos).Magnitude <= 4.2 then
					hitSet[entry.model] = true
					entry.hum:TakeDamage(20)
				end
			end
		end
		if rang.Parent then rang:Destroy() end
	end)
end

-- 10. Watermelon Machinegun (Channeled)
HANDLERS.WatermelonMachinegunStart = function(caster, st)
	if st.channels.minigun then st.channels.minigun.stop() end
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "channel")

	local gun = Instance.new("Part")
	gun.Name = "CloneMelonMinigun"
	gun.Size = Vector3.new(1.1, 1.1, 3.2)
	gun.Color = Color3.fromRGB(65, 190, 85)
	gun.Material = Enum.Material.Neon
	gun.Transparency = 0.2
	gun.CanCollide = false
	gun.CanQuery = false
	gun.Anchored = false
	gun.Massless = true
	gun.CFrame = cloneRoot.CFrame * CFrame.new(1.3, 0.2, -1.6)
	gun.Parent = st.model

	local wc = Instance.new("WeldConstraint")
	wc.Part0 = cloneRoot
	wc.Part1 = gun
	wc.Parent = gun

	local active = true
	local aimDir = cloneRoot.CFrame.LookVector
	local startT = tick()
	local lastShot = 0

	local function stop()
		active = false
		if gun and gun.Parent then gun:Destroy() end
		st.channels.minigun = nil
	end

	st.channels.minigun = {
		stop = stop,
		setAim = function(dir)
			if typeof(dir) == "Vector3" and dir.Magnitude > 0.01 then
				aimDir = dir.Unit
				Mimic.faceCloneToward(cloneRoot, aimDir, true)
			end
		end,
	}

	task.spawn(function()
		while active and Mimic.isAliveClone(st) and (tick() - startT) < 5 do
			local progress = math.clamp((tick() - startT) / 5, 0, 1)
			local interval = 0.16 - progress * 0.10 -- ramps from ~6 shots/s up to ~16 shots/s
			if tick() - lastShot >= interval then
				lastShot = tick()
				local origin = gun.Position + aimDir * 1.8
				local seed = Instance.new("Part")
				seed.Size = Vector3.new(0.28, 0.28, 0.6)
				seed.Color = SHADOW_BRIGHT
				seed.Material = Enum.Material.Neon
				seed.Anchored = true
				seed.CanCollide = false
				seed.CanQuery = false
				seed.CFrame = CFrame.lookAt(origin, origin + aimDir)
				seed.Parent = workspace

				local spread = CFrame.Angles((math.random() - 0.5) * 0.05, (math.random() - 0.5) * 0.05, 0)
				local sVel = (spread * aimDir) * 140
				local ignore = Mimic.buildExclude(char, st.model, { seed })
				launchArcProjectile(origin, sVel, 8, seed, ignore, 1.0, nil, function(res)
					local _, vHum = resolveHitHumanoid(res.Instance, char)
					if vHum then vHum:TakeDamage(5) end
				end)
			end
			RunService.Heartbeat:Wait()
		end
		stop()
	end)
end

HANDLERS.WatermelonMachinegunAim = function(_, st, aimDir)
	if st.channels.minigun then
		st.channels.minigun.setAim(aimDir)
	end
end

HANDLERS.WatermelonMachinegunStop = function(_, st)
	if st.channels.minigun then
		st.channels.minigun.stop()
	end
end

-- 11. Sunflower Beam (Channeled)
HANDLERS.SunflowerStart = function(caster, st)
	if st.channels.sunbeam then st.channels.sunbeam.stop() end
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "channel")

	local beam = Instance.new("Part")
	beam.Name = "CloneSolarBeam"
	beam.Color = Color3.fromRGB(255, 220, 60)
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.25
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.Parent = workspace

	local active = true
	local aimDir = cloneRoot.CFrame.LookVector
	local dmgAcc = 0
	local startT = tick()

	local function stop()
		active = false
		if beam and beam.Parent then beam:Destroy() end
		st.channels.sunbeam = nil
	end

	st.channels.sunbeam = {
		stop = stop,
		setAim = function(dir)
			if typeof(dir) == "Vector3" and dir.Magnitude > 0.01 then
				aimDir = dir.Unit
				Mimic.faceCloneToward(cloneRoot, aimDir, true)
			end
		end,
	}

	task.spawn(function()
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		while active and Mimic.isAliveClone(st) and (tick() - startT) < 8 do
			local dt = RunService.Heartbeat:Wait()
			if not active or not Mimic.isAliveClone(st) then break end
			rp.FilterDescendantsInstances = Mimic.buildExclude(char, st.model, { beam })
			local origin = cloneRoot.Position + Vector3.new(0, 1.2, 0)
			local res = workspace:Raycast(origin, aimDir * 85, rp)
			local hitPos = res and res.Position or (origin + aimDir * 85)
			local len = (hitPos - origin).Magnitude
			local ramp = math.clamp((tick() - startT) / 3, 0, 1)
			local w = 0.9 + ramp * 0.7
			beam.Size = Vector3.new(w, w, math.max(0.5, len))
			beam.CFrame = CFrame.lookAt(origin + aimDir * (len / 2), hitPos)

			if res then
				local _, vHum = resolveHitHumanoid(res.Instance, char)
				if vHum then
					dmgAcc += (14 + ramp * 20) * dt
					if dmgAcc >= 1 then
						local whole = math.floor(dmgAcc)
						dmgAcc -= whole
						vHum:TakeDamage(whole)
					end
				end
			end
		end
		stop()
	end)
end

HANDLERS.SunflowerAim = function(_, st, dir)
	if st.channels.sunbeam then
		st.channels.sunbeam.setAim(dir)
	end
end

HANDLERS.SunflowerStop = function(_, st)
	if st.channels.sunbeam then
		st.channels.sunbeam.stop()
	end
end

-- 12. Coconut Cannon (Channeled)
HANDLERS.CannonStart = function(_, st)
	Mimic.animateClone(st.model, "channel")
	st.channels.cannon = {
		active = true,
		shots = 0,
		aimPos = st.root.Position + st.root.CFrame.LookVector * 30,
		stop = function()
			st.channels.cannon = nil
		end,
	}
end

HANDLERS.CannonAim = function(_, st, pos)
	if st.channels.cannon and typeof(pos) == "Vector3" then
		st.channels.cannon.aimPos = pos
		Mimic.faceCloneToward(st.root, pos, false)
	end
end

HANDLERS.CannonFire = function(caster, st)
	local sess = st.channels.cannon
	if not sess or not sess.active or sess.shots >= 3 then return end
	sess.shots += 1
	local char = caster.Character
	local cloneRoot = st.root
	local target = sess.aimPos
	Mimic.faceCloneToward(cloneRoot, target, false)
	Mimic.animateClone(st.model, "throw")

	local origin = cloneRoot.Position + Vector3.new(0, 3.5, 0)
	local delta = target - origin
	local ft = math.clamp(delta.Magnitude / 90, 0.25, 1.2)
	local vel = (delta - 0.5 * Vector3.new(0, -110, 0) * ft * ft) / ft

	local shell = Instance.new("Part")
	shell.Name = "CloneMortarShell"
	shell.Shape = Enum.PartType.Ball
	shell.Size = Vector3.new(2.2, 2.2, 2.2)
	shell.Color = Color3.fromRGB(115, 75, 42)
	shell.Material = Enum.Material.Neon
	shell.Anchored = true
	shell.CanCollide = false
	shell.CanQuery = false
	shell.Position = origin
	shell.Parent = workspace

	local ignore = Mimic.buildExclude(char, st.model, { shell })
	launchArcProjectile(origin, vel, 110, shell, ignore, 3, nil, function(res)
		local p = res.Position
		applyAoEDamage(char, p, 12, 40)
		local ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Ball
		ring.Size = Vector3.new(2, 2, 2)
		ring.Color = Color3.fromRGB(255, 120, 45)
		ring.Material = Enum.Material.Neon
		ring.Transparency = 0.2
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.Position = p
		ring.Parent = workspace
		TweenService:Create(ring, TweenInfo.new(0.35), { Size = Vector3.new(22, 22, 22), Transparency = 1 }):Play()
		Debris:AddItem(ring, 0.4)
	end)
end

HANDLERS.CannonStop = function(_, st)
	if st.channels.cannon then
		st.channels.cannon.stop()
	end
end

-- 13. Venus Flytrap (Dig / Emerge / Spit)
HANDLERS.FlytrapDig = function(_, st)
	local gy = Mimic.groundY(st.root.Position, { st.model })
	local mound = Instance.new("Part")
	mound.Name = "CloneFlytrapMound"
	mound.Shape = Enum.PartType.Ball
	mound.Size = Vector3.new(5, 2.2, 5)
	mound.Color = Color3.fromRGB(95, 65, 40)
	mound.Material = Enum.Material.Ground
	mound.Anchored = true
	mound.CanCollide = false
	mound.CanQuery = false
	mound.Position = Vector3.new(st.root.Position.X, gy + 0.4, st.root.Position.Z)
	mound.Parent = workspace
	Debris:AddItem(mound, 4)
	Mimic.animateClone(st.model, "slam")
end

HANDLERS.FlytrapEmerge = function(caster, st)
	Mimic.animateClone(st.model, "buff")
	applyAoEDamage(caster.Character, st.root.Position, 10, 25)
	local burst = Instance.new("Part")
	burst.Shape = Enum.PartType.Cylinder
	burst.Size = Vector3.new(0.4, 2, 2)
	burst.CFrame = CFrame.new(st.root.Position - Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	burst.Color = Color3.fromRGB(45, 200, 120)
	burst.Material = Enum.Material.Neon
	burst.Anchored = true
	burst.CanCollide = false
	burst.CanQuery = false
	burst.Parent = workspace
	TweenService:Create(burst, TweenInfo.new(0.35), { Size = Vector3.new(0.4, 20, 20), Transparency = 1 }):Play()
	Debris:AddItem(burst, 0.4)
end

HANDLERS.FlytrapSpit = function(caster, st)
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "throw")
	local dir = cloneRoot.CFrame.LookVector
	local origin = cloneRoot.Position + dir * 2 + Vector3.new(0, 1.2, 0)
	local bolt = Instance.new("Part")
	bolt.Shape = Enum.PartType.Ball
	bolt.Size = Vector3.new(1.1, 1.1, 1.1)
	bolt.Color = Color3.fromRGB(105, 225, 70)
	bolt.Material = Enum.Material.Neon
	bolt.Anchored = true
	bolt.CanCollide = false
	bolt.CanQuery = false
	bolt.Position = origin
	bolt.Parent = workspace
	local ignore = Mimic.buildExclude(char, st.model, { bolt })
	launchArcProjectile(origin, dir * 80, 18, bolt, ignore, 1.8, nil, function(res)
		local _, vHum = resolveHitHumanoid(res.Instance, char)
		if vHum then vHum:TakeDamage(20) end
	end)
end

-- 14. Thorn Slash (Rose Bush Stage 2)
HANDLERS.ThornSlash = function(caster, st, aimDir, actionType)
	local char = caster.Character
	local cloneRoot = st.root
	if typeof(aimDir) == "Vector3" and aimDir.Magnitude > 0.05 then
		Mimic.faceCloneToward(cloneRoot, aimDir, true)
	end
	local flatLook = Vector3.new(cloneRoot.CFrame.LookVector.X, 0, cloneRoot.CFrame.LookVector.Z).Unit

	if actionType == "PostDash" then
		-- Second 360 rose whirlwind pulse on landing!
		Mimic.animateClone(st.model, "spin360")
		applyAoEDamage(char, cloneRoot.Position, 12, 22, function(_, tRoot)
			local push = Vector3.new(tRoot.Position.X - cloneRoot.Position.X, 0, tRoot.Position.Z - cloneRoot.Position.Z)
			push = (push.Magnitude > 0.1) and push.Unit or flatLook
			tRoot.AssemblyLinearVelocity = push * 22 + Vector3.new(0, 24, 0)
		end)
		local ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.4, 5, 5)
		ring.CFrame = CFrame.new(cloneRoot.Position) * CFrame.Angles(0, 0, math.rad(90))
		ring.Color = SHADOW_BRIGHT
		ring.Material = Enum.Material.Neon
		ring.Transparency = 0.2
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.Parent = workspace
		TweenService:Create(ring, TweenInfo.new(0.28), { Size = Vector3.new(0.15, 25, 25), Transparency = 1 }):Play()
		Debris:AddItem(ring, 0.35)
		return
	end

	local now = tick()
	if (st.thornStep or 1) > 1 and now > (st.thornExpires or 0) then
		st.thornStep = 1
	end
	local step = st.thornStep or 1

	if step == 1 or step == 2 then
		st.thornStep = step + 1
		st.thornExpires = now + 5.0
		Mimic.animateClone(st.model, "slash")
		local dmg = (step == 1) and 18 or 20
		for _, entry in ipairs(Mimic.getEnemyModels(char)) do
			local off = entry.root.Position - cloneRoot.Position
			local flat = Vector3.new(off.X, 0, off.Z)
			if flat.Magnitude <= 11 and math.abs(off.Y) <= 9 then
				if flat.Magnitude <= 3.2 or flat.Unit:Dot(flatLook) >= 0.5 then
					entry.hum:TakeDamage(dmg)
				end
			end
		end
		-- Crimson crescent slash visual
		local slash = Instance.new("Part")
		slash.Size = Vector3.new(10, 0.35, 3.2)
		slash.Color = SHADOW_CRIMSON
		slash.Material = Enum.Material.Neon
		slash.Transparency = 0.2
		slash.Anchored = true
		slash.CanCollide = false
		slash.CanQuery = false
		slash.CFrame = cloneRoot.CFrame * CFrame.new(0, 0.2, -5.5) * CFrame.Angles(0, math.rad(step == 2 and -25 or 25), 0)
		slash.Parent = workspace
		TweenService:Create(slash, TweenInfo.new(0.22), { Size = Vector3.new(12, 0.1, 4.2), Transparency = 1 }):Play()
		Debris:AddItem(slash, 0.26)
	else
		st.thornStep = 1
		st.thornExpires = 0
		Mimic.animateClone(st.model, "spin360")
		applyAoEDamage(char, cloneRoot.Position, 12, 18)
		local ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.4, 5, 5)
		ring.CFrame = CFrame.new(cloneRoot.Position) * CFrame.Angles(0, 0, math.rad(90))
		ring.Color = SHADOW_CRIMSON
		ring.Material = Enum.Material.Neon
		ring.Transparency = 0.2
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.Parent = workspace
		TweenService:Create(ring, TweenInfo.new(0.28), { Size = Vector3.new(0.15, 24, 24), Transparency = 1 }):Play()
		Debris:AddItem(ring, 0.35)
	end
end

-- 15. Rose Thorn (Stage 1)
HANDLERS.RoseThorn = function(caster, st)
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "slash")
	local flatLook = Vector3.new(cloneRoot.CFrame.LookVector.X, 0, cloneRoot.CFrame.LookVector.Z).Unit

	local best, bestDist = nil, 9
	for _, entry in ipairs(Mimic.getEnemyModels(char)) do
		local off = entry.root.Position - cloneRoot.Position
		local flat = Vector3.new(off.X, 0, off.Z)
		local d = flat.Magnitude
		if d <= 8 and d < bestDist and math.abs(off.Y) < 8 then
			if d < 1.5 or flat.Unit:Dot(flatLook) >= 0.55 then
				best, bestDist = entry, d
			end
		end
	end
	if best then
		local vLook = Vector3.new(best.root.CFrame.LookVector.X, 0, best.root.CFrame.LookVector.Z)
		local toV = Vector3.new(best.root.Position.X - cloneRoot.Position.X, 0, best.root.Position.Z - cloneRoot.Position.Z)
		local isBack = vLook.Magnitude > 0.01 and toV.Magnitude > 0.01 and vLook.Unit:Dot(toV.Unit) >= 0.55
		best.hum:TakeDamage(isBack and 50 or 15)
	end
end

-- 16. Spore Guillotine
HANDLERS.SporeGuillotine = function(caster, st)
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "slash")
	local flatLook = Vector3.new(cloneRoot.CFrame.LookVector.X, 0, cloneRoot.CFrame.LookVector.Z).Unit
	for _, entry in ipairs(Mimic.getEnemyModels(char)) do
		local off = entry.root.Position - cloneRoot.Position
		local flat = Vector3.new(off.X, 0, off.Z)
		if flat.Magnitude <= 8.5 and math.abs(off.Y) < 8 then
			if flat.Magnitude < 2 or flat.Unit:Dot(flatLook) >= 0.55 then
				local stunned = entry.hum.PlatformStand or entry.hum.WalkSpeed <= 4.5 or entry.model:GetAttribute("VineCaged")
				entry.hum:TakeDamage(stunned and 70 or 35)
				break
			end
		end
	end
end

-- 17. Coconut Slam / Combo
local function doCloneCoconutSlam(caster, st)
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "slam")
	local look = cloneRoot.CFrame.LookVector
	for _, entry in ipairs(Mimic.getEnemyModels(char)) do
		local toE = entry.root.Position - cloneRoot.Position
		if toE.Magnitude <= 12 and toE.Unit:Dot(look) >= 0.1 then
			entry.hum:TakeDamage(30)
			local bv = Instance.new("BodyVelocity")
			bv.Velocity = (Vector3.new(toE.X, 0, toE.Z).Unit + Vector3.new(0, 0.25, 0)).Unit * 25
			bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
			bv.Parent = entry.root
			Debris:AddItem(bv, 0.18)
		end
	end
end
HANDLERS.CoconutSlam = doCloneCoconutSlam
HANDLERS.CoconutSlamCombo = doCloneCoconutSlam

-- 18. Kiwi Disengage
HANDLERS.KiwiDisengage = function(caster, st)
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "buff")
	for _, entry in ipairs(Mimic.getEnemyModels(char)) do
		local off = entry.root.Position - cloneRoot.Position
		if off.Magnitude <= 18 then
			local dir = Vector3.new(off.X, 0, off.Z)
			dir = (dir.Magnitude > 0.1) and dir.Unit or Vector3.new(0, 0, -1)
			local bv = Instance.new("BodyVelocity")
			bv.Velocity = (dir + Vector3.new(0, 0.4, 0)).Unit * 60
			bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
			bv.Parent = entry.root
			Debris:AddItem(bv, 0.25)
		end
	end
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.3, 4, 4)
	ring.CFrame = CFrame.new(cloneRoot.Position) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = Color3.fromRGB(150, 255, 50)
	ring.Material = Enum.Material.Neon
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.3), { Size = Vector3.new(0.3, 36, 36), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.35)
end

-- 19. Vine Cage
HANDLERS.VineCage = function(caster, st)
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "slam")
	local flatLook = Vector3.new(cloneRoot.CFrame.LookVector.X, 0, cloneRoot.CFrame.LookVector.Z).Unit
	local cPos = cloneRoot.Position + flatLook * 14
	local gy = Mimic.groundY(cPos, { char, st.model })
	local center = Vector3.new(cPos.X, gy, cPos.Z)

	local folder = Instance.new("Folder")
	folder.Name = "VineCage_Clone_" .. caster.Name
	folder.Parent = workspace

	for i = 1, 18 do
		local a = (i / 18) * math.pi * 2
		local bx = center.X + math.cos(a) * 11
		local bz = center.Z + math.sin(a) * 11
		local by = Mimic.groundY(Vector3.new(bx, gy, bz), { char, st.model, folder })
		local bar = Instance.new("Part")
		bar.Shape = Enum.PartType.Cylinder
		bar.Material = Enum.Material.Grass
		bar.Color = Color3.fromRGB(45, 140, 45)
		bar.Anchored = true
		bar.CanCollide = true
		bar.CanQuery = false
		bar.Size = Vector3.new(16, 1.4, 1.4)
		bar.CFrame = CFrame.new(bx, by + 8, bz) * CFrame.Angles(0, 0, math.rad(90))
		bar.Parent = folder
	end

	local alive = true
	local trapped, lastDmg = {}, {}
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not alive then conn:Disconnect() return end
		for _, entry in ipairs(Mimic.getEnemyModels(char)) do
			local d = (Vector3.new(entry.root.Position.X, 0, entry.root.Position.Z) - Vector3.new(center.X, 0, center.Z)).Magnitude
			if not trapped[entry.model] and d < 8.5 and entry.root.Position.Y < center.Y + 16 then
				trapped[entry.model] = true
				entry.model:SetAttribute("VineCaged", true)
			end
			if trapped[entry.model] and (d > 9 or entry.root.Position.Y > center.Y + 13) then
				if not lastDmg[entry.model] or tick() - lastDmg[entry.model] > 0.6 then
					lastDmg[entry.model] = tick()
					entry.hum:TakeDamage(10)
				end
				if Players:GetPlayerFromCharacter(entry.model) == nil and not entry.root.Anchored then
					entry.hum:MoveTo(Vector3.new(center.X, entry.root.Position.Y, center.Z))
				end
			end
		end
	end)
	task.delay(8, function()
		alive = false
		for m in pairs(trapped) do
			if m and m.Parent then m:SetAttribute("VineCaged", nil) end
		end
		folder:Destroy()
	end)
end

-- 20. Wild Thicket
HANDLERS.VineThicket = function(caster, st)
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "slam")
	local center = cloneRoot.Position
	local baseY = Mimic.groundY(center, { char, st.model })

	local folder = Instance.new("Folder")
	folder.Name = "CloneVineThicket"
	folder.Parent = workspace
	for i = 1, 20 do
		local a = math.random() * math.pi * 2
		local r = math.sqrt(math.random()) * 15
		local px, pz = center.X + math.cos(a) * r, center.Z + math.sin(a) * r
		local gy = Mimic.groundY(Vector3.new(px, baseY, pz), { char, st.model, folder })
		local v = Instance.new("Part")
		v.Shape = Enum.PartType.Cylinder
		v.Material = Enum.Material.Grass
		v.Color = Color3.fromRGB(40, 125, 40)
		v.Anchored = true
		v.CanCollide = false
		v.CanQuery = false
		v.Size = Vector3.new(4, 0.45, 0.45)
		v.CFrame = CFrame.new(px, gy + 2, pz) * CFrame.Angles(0, 0, math.rad(90))
		v.Parent = folder
	end

	local affected = {}
	local startT = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if tick() - startT > 7 then
			conn:Disconnect()
			for m, d in pairs(affected) do
				if d.hum.Parent and not (m.Parent and m:GetAttribute("VineRooted")) then
					d.hum.WalkSpeed = d.origWS
				end
			end
			folder:Destroy()
			return
		end
		for _, entry in ipairs(Mimic.getEnemyModels(char)) do
			local d = (Vector3.new(entry.root.Position.X, 0, entry.root.Position.Z) - Vector3.new(center.X, 0, center.Z)).Magnitude
			if d <= 16 and not affected[entry.model] then
				local baseWS = entry.model:GetAttribute("BaseWalkSpeed") or entry.hum.WalkSpeed
				affected[entry.model] = { hum = entry.hum, origWS = baseWS }
				if not entry.model:GetAttribute("VineRooted") then
					entry.hum.WalkSpeed = baseWS / 2
				end
			end
		end
	end)
end

-- 21. Mushroom Cloud
HANDLERS.MushroomCloud = function(caster, st)
	local char = caster.Character
	local center = st.root.Position
	Mimic.animateClone(st.model, "buff")

	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.25, 48, 48)
	ring.CFrame = CFrame.new(center - Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = Color3.fromRGB(165, 95, 220)
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.65
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Parent = workspace

	local acc, startT = 0, tick()
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if tick() - startT > 8 or not ring.Parent then
			conn:Disconnect()
			if ring.Parent then ring:Destroy() end
			return
		end
		acc += dt
		if acc >= 0.5 then
			acc = 0
			for _, entry in ipairs(Mimic.getEnemyModels(char)) do
				local d = (Vector3.new(entry.root.Position.X, 0, entry.root.Position.Z) - Vector3.new(center.X, 0, center.Z)).Magnitude
				if d >= 9 and d <= 24 then
					entry.hum:TakeDamage(3)
				end
			end
		end
	end)
end

-- 22. Walnut Wall
HANDLERS.WalnutWall = function(_, st)
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "slam")
	local flatLook = Vector3.new(cloneRoot.CFrame.LookVector.X, 0, cloneRoot.CFrame.LookVector.Z).Unit
	local right = cloneRoot.CFrame.RightVector
	local base = cloneRoot.Position + flatLook * 5

	local folder = Instance.new("Folder")
	folder.Name = "CloneWalnutWall"
	folder.Parent = workspace
	local offsets = { -6.5, -1.9, 1.9, 6.5 }
	for idx, ox in ipairs(offsets) do
		local big = (idx == 1 or idx == 4)
		local sz = big and Vector3.new(5, 8.5, 3) or Vector3.new(3.2, 4, 2.6)
		local pos = base + right * ox
		local gy = Mimic.groundY(pos, { st.model, folder })
		local nut = Instance.new("Part")
		nut.Size = sz
		nut.Color = Color3.fromRGB(155, 110, 62)
		nut.Material = Enum.Material.Wood
		nut.Transparency = 0.15
		nut.Anchored = true
		nut.CanCollide = true
		nut.CFrame = CFrame.lookAt(Vector3.new(pos.X, gy + sz.Y / 2, pos.Z), Vector3.new(pos.X, gy + sz.Y / 2, pos.Z) + flatLook)
		nut.Parent = folder
	end
	Debris:AddItem(folder, 15)
end

-- 23. Sunflower Orbs
HANDLERS.SunflowerOrbs = function(caster, st)
	Mimic.animateClone(st.model, "buff")
	local center = st.root.Position
	for i = 1, 3 do
		local a = (i / 3) * math.pi * 2
		local orbPos = center + Vector3.new(math.cos(a) * 9, 2, math.sin(a) * 9)
		local orb = Instance.new("Part")
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.new(1.6, 1.6, 1.6)
		orb.Color = Color3.fromRGB(255, 210, 60)
		orb.Material = Enum.Material.Neon
		orb.Anchored = true
		orb.CanCollide = false
		orb.CanQuery = false
		orb.Position = orbPos
		orb.Parent = workspace

		local startT = tick()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if not orb.Parent or tick() - startT > 10 then
				conn:Disconnect()
				if orb.Parent then orb:Destroy() end
				return
			end
			for _, plr in ipairs(Players:GetPlayers()) do
				local c = plr.Character
				local r = c and c:FindFirstChild("HumanoidRootPart")
				local h = c and c:FindFirstChildOfClass("Humanoid")
				if r and h and h.Health > 0 and (r.Position - orbPos).Magnitude <= 4.5 then
					h.Health = math.min(h.MaxHealth, h.Health + 25)
					conn:Disconnect()
					orb:Destroy()
					return
				end
			end
		end)
	end
end

-- 24. Flytrap Summon
HANDLERS.FlytrapSummon = function(caster, st)
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "slam")
	local spot = cloneRoot.Position + cloneRoot.CFrame.LookVector * 5
	local gy = Mimic.groundY(spot, { char, st.model })

	local sentry = Instance.new("Part")
	sentry.Name = "CloneFlytrapSentry"
	sentry.Shape = Enum.PartType.Ball
	sentry.Size = Vector3.new(2.8, 2.8, 2.8)
	sentry.Color = Color3.fromRGB(95, 190, 80)
	sentry.Material = Enum.Material.Neon
	sentry.Transparency = 0.15
	sentry.Anchored = true
	sentry.CanCollide = false
	sentry.Position = Vector3.new(spot.X, gy + 1.4, spot.Z)
	sentry.Parent = workspace

	local lastBite, startT = 0, tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not sentry.Parent or tick() - startT > 10 then
			conn:Disconnect()
			if sentry.Parent then sentry:Destroy() end
			return
		end
		if tick() - lastBite >= 1.2 then
			for _, entry in ipairs(Mimic.getEnemyModels(char)) do
				if (entry.root.Position - sentry.Position).Magnitude <= 14 then
					lastBite = tick()
					entry.hum:TakeDamage(15)
					local ch = caster.Character and caster.Character:FindFirstChildOfClass("Humanoid")
					if ch and ch.Health > 0 then
						ch.Health = math.min(ch.MaxHealth, ch.Health + 10)
					end
					break
				end
			end
		end
	end)
end

-- 25. Ketchup Slick
HANDLERS.KetchupSlick = function(caster, st)
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "throw")
	local dir = Vector3.new(cloneRoot.CFrame.LookVector.X, 0, cloneRoot.CFrame.LookVector.Z).Unit
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local startP = cloneRoot.Position + dir * 2
	local gy = Mimic.groundY(startP, { char, st.model })
	local lineStart = Vector3.new(startP.X, gy, startP.Z)

	local strip = Instance.new("Part")
	strip.Name = "CloneKetchupStrip"
	strip.Size = Vector3.new(7, 0.15, 45)
	strip.Color = Color3.fromRGB(185, 28, 22)
	strip.Material = Enum.Material.Glass
	strip.Transparency = 0.2
	strip.Anchored = true
	strip.CanCollide = false
	strip.CanQuery = false
	strip.CFrame = CFrame.lookAt(lineStart + dir * 22.5 + Vector3.new(0, 0.08, 0), lineStart + dir * 45)
	strip.Parent = workspace

	local lastFlop, startT = {}, tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not strip.Parent or tick() - startT > 8 then
			conn:Disconnect()
			if strip.Parent then strip:Destroy() end
			return
		end
		for _, entry in ipairs(Mimic.getEnemyModels(char)) do
			local rel = entry.root.Position - lineStart
			local along = rel:Dot(dir)
			local lat = math.abs(rel:Dot(right))
			if along >= 0 and along <= 45 and lat <= 4 and math.abs(entry.root.Position.Y - gy) <= 7 then
				if not lastFlop[entry.model] or tick() - lastFlop[entry.model] > 1.0 then
					lastFlop[entry.model] = tick()
					entry.root.AssemblyLinearVelocity = dir * 26 + Vector3.new(0, 12, 0)
				end
			end
		end
	end)
end

-- 26. Onion Breath
HANDLERS.OnionBreath = function(caster, st)
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "buff")
	local OnionStink = Abilities:FindFirstChild("OnionStink")
	task.spawn(function()
		local startT = tick()
		while tick() - startT < 6 and Mimic.isAliveClone(st) do
			local pos = cloneRoot.Position
			local cloud = Instance.new("Part")
			cloud.Shape = Enum.PartType.Ball
			cloud.Size = Vector3.new(10, 5, 10)
			cloud.Color = Color3.fromRGB(150, 205, 85)
			cloud.Material = Enum.Material.Neon
			cloud.Transparency = 0.65
			cloud.Anchored = true
			cloud.CanCollide = false
			cloud.CanQuery = false
			cloud.Position = pos
			cloud.Parent = workspace
			Debris:AddItem(cloud, 2)
			applyAoEDamage(char, pos, 7, 5, function(m)
				local p = Players:GetPlayerFromCharacter(m)
				if p and OnionStink then OnionStink:FireClient(p, 1.5) end
			end)
			task.wait(0.8)
		end
	end)
end

-- 27. Onion Meditation
HANDLERS.OnionMeditation = function(caster, st)
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "buff")
	local center = cloneRoot.Position

	local storm = Instance.new("Part")
	storm.Shape = Enum.PartType.Cylinder
	storm.Size = Vector3.new(2.5, 28, 28)
	storm.CFrame = CFrame.new(center + Vector3.new(0, 26, 0)) * CFrame.Angles(0, 0, math.rad(90))
	storm.Color = Color3.fromRGB(120, 165, 80)
	storm.Material = Enum.Material.Neon
	storm.Transparency = 0.35
	storm.Anchored = true
	storm.CanCollide = false
	storm.CanQuery = false
	storm.Parent = workspace
	Debris:AddItem(storm, 5.2)

	task.spawn(function()
		local startT = tick()
		while tick() - startT < 5 and Mimic.isAliveClone(st) do
			local a = math.random() * math.pi * 2
			local r = math.sqrt(math.random()) * 16
			local dropPos = Vector3.new(center.X + math.cos(a) * r, center.Y + 25, center.Z + math.sin(a) * r)
			local gy = Mimic.groundY(dropPos, { char, st.model })

			local onion = Instance.new("Part")
			onion.Shape = Enum.PartType.Ball
			onion.Size = Vector3.new(3, 3, 3)
			onion.Color = Color3.fromRGB(175, 215, 110)
			onion.Material = Enum.Material.Neon
			onion.Anchored = true
			onion.CanCollide = false
			onion.CanQuery = false
			onion.Position = dropPos
			onion.Parent = workspace

			local goal = Vector3.new(dropPos.X, gy + 1.5, dropPos.Z)
			TweenService:Create(onion, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = goal,
			}):Play()
			task.delay(0.45, function()
				if onion.Parent then onion:Destroy() end
				applyAoEDamage(char, goal, 5.5, 26)
			end)
			task.wait(0.38)
		end
	end)
end

-- 28. Watermelon Slam
HANDLERS.WatermelonStart = function(_, st)
	Mimic.animateClone(st.model, "slam")
end

HANDLERS.WatermelonHit = function(caster, st, dropHeight)
	local char = caster.Character
	local impactPos = st.root.Position - Vector3.new(0, 2.5, 0)
	Mimic.animateClone(st.model, "slam")

	dropHeight = math.clamp(tonumber(dropHeight) or 30, 0, 2000)
	local radius = (dropHeight >= 150 and 45) or (dropHeight >= 50 and 25) or 15
	local damage = (dropHeight >= 150 and 80) or (dropHeight >= 50 and 50) or 25

	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.4, 4, 4)
	ring.CFrame = CFrame.new(impactPos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = Color3.fromRGB(255, 100, 100)
	ring.Material = Enum.Material.Neon
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.35), { Size = Vector3.new(0.4, radius * 2, radius * 2), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.4)

	applyAoEDamage(char, impactPos, radius, damage, function(_, tr)
		local dir = Vector3.new(tr.Position.X - impactPos.X, 0, tr.Position.Z - impactPos.Z)
		dir = (dir.Magnitude > 0.1) and dir.Unit or Vector3.new(0, 0, -1)
		local bv = Instance.new("BodyVelocity")
		bv.Velocity = (dir + Vector3.new(0, 0.5, 0)).Unit * 60
		bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
		bv.Parent = tr
		Debris:AddItem(bv, 0.25)
	end)
end

-- 29. Vine Grapple (Clone fires a shadow vine lash at target or nearest enemy)
HANDLERS.FireGrapple = function(caster, st, target)
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "throw")

	local victimRoot, victimHum
	if typeof(target) == "Instance" then
		local vc = target:IsA("Player") and target.Character or (target:IsA("Model") and target or nil)
		if vc and vc ~= char and vc.Name ~= "Gardener" and not vc:GetAttribute("IsShadowClone") then
			local tr = vc:FindFirstChild("HumanoidRootPart")
			local th = vc:FindFirstChildOfClass("Humanoid")
			if tr and th and th.Health > 0 then
				victimRoot, victimHum = tr, th
			end
		end
	end
	if not victimRoot then
		local bestDist = 65
		for _, entry in ipairs(Mimic.getEnemyModels(char)) do
			local d = (entry.root.Position - cloneRoot.Position).Magnitude
			if d < bestDist then
				bestDist, victimRoot, victimHum = d, entry.root, entry.hum
			end
		end
	end
	if victimRoot and victimHum and victimHum.Health > 0 then
		Mimic.faceCloneToward(cloneRoot, victimRoot.Position, false)
		victimHum:TakeDamage(14)

		local a0 = Instance.new("Attachment", cloneRoot)
		local a1 = Instance.new("Attachment", victimRoot)
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Color = ColorSequence.new(Color3.fromRGB(40, 220, 60))
		beam.Width0 = 0.25
		beam.Width1 = 0.1
		beam.Parent = cloneRoot
		Debris:AddItem(a0, 0.45)
		Debris:AddItem(a1, 0.45)
		Debris:AddItem(beam, 0.45)
	end
end

-- 30. Spring Onion Bounce
HANDLERS.SpringOnionBounce = function(caster, st)
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "slam")
	applyAoEDamage(char, cloneRoot.Position, 10, 12, function(_, tr)
		tr.AssemblyLinearVelocity = Vector3.new(0, 45, 0)
	end)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.25, 2, 2)
	ring.CFrame = CFrame.new(cloneRoot.Position - Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = Color3.fromRGB(160, 255, 110)
	ring.Material = Enum.Material.Neon
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.3), { Size = Vector3.new(0.25, 16, 16), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.35)
end

-- 31. Banana Surf
HANDLERS.BananaSpawn = function(caster, st)
	local char = caster.Character
	local cloneRoot = st.root
	Mimic.animateClone(st.model, "throw")
	local dir = Vector3.new(cloneRoot.CFrame.LookVector.X, 0, cloneRoot.CFrame.LookVector.Z).Unit

	local nanner = Instance.new("Part")
	nanner.Name = "CloneBanana"
	nanner.Size = Vector3.new(1.8, 0.8, 3.2)
	nanner.Color = Color3.fromRGB(255, 220, 50)
	nanner.Material = Enum.Material.Neon
	nanner.Anchored = true
	nanner.CanCollide = false
	nanner.CanQuery = false
	local startPos = cloneRoot.Position + dir * 2
	nanner.CFrame = CFrame.lookAt(startPos, startPos + dir)
	nanner.Parent = workspace

	local hitSet = {}
	local elapsed = 0
	local pos = startPos
	task.spawn(function()
		while elapsed < 0.8 and nanner.Parent do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			pos += dir * 65 * dt
			nanner.CFrame = CFrame.lookAt(pos, pos + dir)
			for _, entry in ipairs(Mimic.getEnemyModels(char)) do
				if not hitSet[entry.model] and (entry.root.Position - pos).Magnitude <= 4.5 then
					hitSet[entry.model] = true
					entry.hum:TakeDamage(20)
					entry.root.AssemblyLinearVelocity = dir * 35 + Vector3.new(0, 24, 0)
				end
			end
		end
		if nanner.Parent then nanner:Destroy() end
	end)
end

-- 32. Rolling Melon
local function doCloneRollingPulse(caster, st)
	Mimic.animateClone(st.model, "spin360")
	applyAoEDamage(caster.Character, st.root.Position, 10, 18, function(_, tr)
		tr.AssemblyLinearVelocity = Vector3.new(0, 32, 0)
	end)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Ball
	ring.Size = Vector3.new(4, 4, 4)
	ring.Color = Color3.fromRGB(65, 190, 85)
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.3
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Position = st.root.Position
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.28), { Size = Vector3.new(16, 16, 16), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.35)
end
HANDLERS.RollingMelonStart = doCloneRollingPulse
HANDLERS.RollingMelonStop = doCloneRollingPulse

-- 33. Kiwi Orbit
HANDLERS.SummonKiwiOrbit = function(_, st)
	Mimic.animateClone(st.model, "buff")
	local cloneRoot = st.root
	local folder = Instance.new("Folder")
	folder.Name = "CloneKiwiOrbit"
	folder.Parent = workspace
	local orbs = {}
	for i = 1, 3 do
		local k = Instance.new("Part")
		k.Shape = Enum.PartType.Ball
		k.Size = Vector3.new(1.5, 1.5, 1.5)
		k.Color = Color3.fromRGB(130, 205, 50)
		k.Material = Enum.Material.Neon
		k.Anchored = true
		k.CanCollide = false
		k.CanQuery = false
		k.Parent = folder
		orbs[i] = k
	end
	local startT = tick()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not Mimic.isAliveClone(st) or tick() - startT > 10 then
			conn:Disconnect()
			folder:Destroy()
			return
		end
		for i = 1, 3 do
			local a = (tick() * 3.5) + (i / 3) * math.pi * 2
			orbs[i].Position = cloneRoot.Position + Vector3.new(math.cos(a) * 5, 0.5, math.sin(a) * 5)
		end
	end)
end

-- 34. Coconut Shield
HANDLERS.CoconutShield = function(_, st)
	Mimic.animateClone(st.model, "buff")
	local shell = Instance.new("Part")
	shell.Shape = Enum.PartType.Ball
	shell.Size = Vector3.new(7, 7, 7)
	shell.Color = Color3.fromRGB(125, 85, 50)
	shell.Material = Enum.Material.SmoothPlastic
	shell.Transparency = 0.55
	shell.Anchored = false
	shell.CanCollide = false
	shell.CanQuery = false
	shell.Massless = true
	shell.CFrame = st.root.CFrame
	shell.Parent = st.model
	local wc = Instance.new("WeldConstraint")
	wc.Part0 = st.root
	wc.Part1 = shell
	wc.Parent = shell
	Debris:AddItem(shell, 3)
end

-- 35. Walnut Helmet
HANDLERS.WalnutHelmet = function(_, st)
	Mimic.animateClone(st.model, "buff")
	local head = st.model:FindFirstChild("Head")
	if not head then return end
	local helm = Instance.new("Part")
	helm.Shape = Enum.PartType.Ball
	helm.Size = Vector3.new(2.2, 2.0, 2.2)
	helm.Color = Color3.fromRGB(155, 110, 62)
	helm.Material = Enum.Material.Wood
	helm.Transparency = 0.15
	helm.Anchored = false
	helm.CanCollide = false
	helm.CanQuery = false
	helm.Massless = true
	helm.CFrame = head.CFrame * CFrame.new(0, 0.2, 0)
	helm.Parent = st.model
	local wc = Instance.new("WeldConstraint")
	wc.Part0 = head
	wc.Part1 = helm
	wc.Parent = helm
	Debris:AddItem(helm, 7)
end

-- 36. Ruby Rip (Pomegranate Tree Stage 3)
HANDLERS.RubyRip = function(caster, st, action, aimPoint)
	if action == "Volley" then
		if typeof(aimPoint) == "Vector3" then
			Mimic.faceCloneToward(st.root, aimPoint, false)
		end
		Mimic.animateClone(st.model, "throw")
		if _G.RubyRipAPI and _G.RubyRipAPI.fireCloneVolley then
			_G.RubyRipAPI.fireCloneVolley(caster, st, aimPoint)
		end
	elseif action == "Recall" then
		Mimic.animateClone(st.model, "channel")
	end
end

-- 37. Crimson Waltz (Rose Bush Stage 3)
HANDLERS.PetalWaltz = function(caster, st, action, aimPoint)
	if action == "Throw" then
		if typeof(aimPoint) == "Vector3" then
			Mimic.faceCloneToward(st.root, aimPoint, false)
		end
		Mimic.animateClone(st.model, "throw")
		if _G.PetalWaltzAPI and _G.PetalWaltzAPI.fireCloneRose then
			_G.PetalWaltzAPI.fireCloneRose(caster, st, aimPoint)
		end
	elseif action == "Blink" then
		Mimic.animateClone(st.model, "spin360")
		if _G.PetalWaltzAPI and _G.PetalWaltzAPI.fireCloneCyclone then
			_G.PetalWaltzAPI.fireCloneCyclone(caster, st)
		end
	end
end

-- 38. Shellbreaker (Walnut Stage 3)
HANDLERS.WalnutRam = function(caster, st, action, rushDir, chargeAlpha)
	if action == "BraceStart" then
		Mimic.animateClone(st.model, "buff")
	elseif action == "Rush" then
		if typeof(rushDir) == "Vector3" and rushDir.Magnitude > 0.01 then
			Mimic.faceCloneToward(st.root, rushDir, true)
		end
		Mimic.animateClone(st.model, "slam")
		if _G.WalnutRamAPI and _G.WalnutRamAPI.fireCloneRam then
			_G.WalnutRamAPI.fireCloneRam(caster, st, rushDir, chargeAlpha)
		end
	end
end

function Mimic.dispatch(remoteName, caster, st, ...)
	if not Mimic.isAliveClone(st) then return end
	local fn = HANDLERS[remoteName]
	if fn then
		fn(caster, st, ...)
	end
end

return Mimic
