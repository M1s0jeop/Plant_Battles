-- ThornSlashHandler: Stage 2 of Rose Bush ("thorn_slash").
-- Yone-Q style 3-hit Rose Assassin combo:
-- - Base cooldown: 3.0s, reduced by 0.7s for EACH enemy or NPC hit!
-- - Slash 1: Right-to-Left 120-degree frontal slash with a thorned rose blade.
-- - Slash 2 (if cast within 5s of Slash 1): Left-to-Right 120-degree frontal backhand slash; primes Slash 3.
-- - Slash 3 (if cast within 5s of Slash 2): 360-degree rose whirlwind slash before dashing, longer assassin dash forward, then a second 360-degree rose whirlwind slash upon landing!

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Abilities = RS:WaitForChild("Abilities")
local ThornSlash = Abilities:FindFirstChild("ThornSlash")
if not ThornSlash then
	ThornSlash = Instance.new("RemoteEvent")
	ThornSlash.Name = "ThornSlash"
	ThornSlash.Parent = Abilities
end

-- Tuning Constants
local BASE_COOLDOWN = 3.0
local CDR_PER_HIT = 0.7
local MIN_COOLDOWN = 0.35
local STACK_WINDOW = 5.0

local CONE_RANGE = 11.0          -- 120-degree frontal slash reach
local CONE_COS_HALF = 0.5        -- cos(60 deg) = 0.5 -> 120 degree total frontal arc
local CLOSE_GRACE_RADIUS = 3.2   -- guaranteed hit if right on top of the target

local SPIN_RADIUS = 12.0         -- 360-degree slash radius before and after dash
local POST_DASH_FALLBACK = 0.65  -- safety fallback timer if client PostDash trigger is delayed

local SLASH_1_DAMAGE = 18
local SLASH_2_DAMAGE = 20
local SLASH_3_FIRST_DAMAGE = 18
local SLASH_3_SECOND_DAMAGE = 22

-- Palette
local ROSE_CRIMSON = Color3.fromRGB(220, 35, 75)
local ROSE_BRIGHT = Color3.fromRGB(255, 85, 125)
local ROSE_DARK = Color3.fromRGB(135, 18, 45)
local STEM_GREEN = Color3.fromRGB(48, 105, 45)

-- Per-player state and weak cache for resting shoulder C0
local playerState = {}
local restingShoulderC0 = setmetatable({}, { __mode = "k" })
local shoulderSwingToken = setmetatable({}, { __mode = "k" })

local function clearPrimedVFX(st)
	if st and st.primedVFX then
		if st.primedVFX.Parent then
			st.primedVFX:Destroy()
		end
		st.primedVFX = nil
	end
end

-- Gather all valid living enemy/NPC models in Workspace (including Map.ActiveMobs, Dummy, Sentries, Players)
local function getAllTargetModels(casterChar)
	local list = {}
	local seen = {}

	local function checkModel(m)
		if not m or not m:IsA("Model") or m == casterChar or seen[m] then return end
		if m.Name == "Gardener" then return end
		local hum = m:FindFirstChildOfClass("Humanoid")
		local root = m:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then
			seen[m] = true
			table.insert(list, { model = m, hum = hum, root = root })
		end
	end

	for _, child in ipairs(workspace:GetChildren()) do
		if child:IsA("Model") and not child:GetAttribute("PvPSafe") then
			checkModel(child)
		end
	end

	local mapFolder = workspace:FindFirstChild("Map")
	local activeMobs = mapFolder and mapFolder:FindFirstChild("ActiveMobs")
	if activeMobs then
		for _, mob in ipairs(activeMobs:GetChildren()) do
			checkModel(mob)
		end
	end

	return list
end

-- Build a 3D Rose Blade attached to the player's right arm during the slash animation
local function spawnRoseWeapon(char, duration)
	local rightArm = char:FindFirstChild("RightHand")
		or char:FindFirstChild("RightLowerArm")
		or char:FindFirstChild("Right Arm")
		or char:FindFirstChild("HumanoidRootPart")
	if not rightArm then return nil end

	local weaponModel = Instance.new("Model")
	weaponModel.Name = "RoseSlashWeapon"
	weaponModel.Parent = char

	local function weldTo(part, base, offsetCF)
		part.CFrame = base.CFrame * offsetCF
		local wc = Instance.new("WeldConstraint")
		wc.Part0 = base
		wc.Part1 = part
		wc.Parent = part
	end

	-- Grip offset in hand
	local gripOffset = CFrame.new(0, -1.0, -0.2) * CFrame.Angles(math.rad(-90), 0, 0)

	local stem = Instance.new("Part")
	stem.Name = "RoseStemBlade"
	stem.Size = Vector3.new(0.22, 4.2, 0.32)
	stem.Color = STEM_GREEN
	stem.Material = Enum.Material.SmoothPlastic
	stem.CanCollide = false
	stem.CanQuery = false
	stem.Massless = true
	stem.Parent = weaponModel
	weldTo(stem, rightArm, gripOffset * CFrame.new(0, 1.6, 0))

	-- Crimson petal-edged blade spine
	local bladeEdge = Instance.new("Part")
	bladeEdge.Name = "CrimsonEdge"
	bladeEdge.Size = Vector3.new(0.14, 3.8, 0.45)
	bladeEdge.Color = ROSE_CRIMSON
	bladeEdge.Material = Enum.Material.Neon
	bladeEdge.Transparency = 0.15
	bladeEdge.CanCollide = false
	bladeEdge.CanQuery = false
	bladeEdge.Massless = true
	bladeEdge.Parent = weaponModel
	weldTo(bladeEdge, stem, CFrame.new(0, 0.2, -0.12))

	-- Blooming Rose Crossguard / Tip
	local roseHead = Instance.new("Part")
	roseHead.Name = "RoseBloom"
	roseHead.Shape = Enum.PartType.Ball
	roseHead.Size = Vector3.new(0.95, 0.95, 0.95)
	roseHead.Color = ROSE_CRIMSON
	roseHead.Material = Enum.Material.SmoothPlastic
	roseHead.CanCollide = false
	roseHead.CanQuery = false
	roseHead.Massless = true
	roseHead.Parent = weaponModel
	weldTo(roseHead, stem, CFrame.new(0, 2.1, 0))

	local roseInner = Instance.new("Part")
	roseInner.Name = "RoseCore"
	roseInner.Shape = Enum.PartType.Ball
	roseInner.Size = Vector3.new(0.6, 0.6, 0.6)
	roseInner.Color = ROSE_BRIGHT
	roseInner.Material = Enum.Material.Neon
	roseInner.CanCollide = false
	roseInner.CanQuery = false
	roseInner.Massless = true
	roseInner.Parent = weaponModel
	weldTo(roseInner, stem, CFrame.new(0, 2.25, 0))

	-- Thorns along the stem
	for i = 1, 3 do
		local thorn = Instance.new("WedgePart")
		thorn.Name = "Thorn"
		thorn.Size = Vector3.new(0.16, 0.45, 0.35)
		thorn.Color = STEM_GREEN
		thorn.Material = Enum.Material.SmoothPlastic
		thorn.CanCollide = false
		thorn.CanQuery = false
		thorn.Massless = true
		thorn.Parent = weaponModel
		local side = (i % 2 == 0) and 1 or -1
		weldTo(thorn, stem, CFrame.new(0, -0.6 + i * 0.75, side * 0.22) * CFrame.Angles(0, side == 1 and 0 or math.pi, 0))
	end

	Debris:AddItem(weaponModel, duration or 0.45)
	return weaponModel
end

-- Animate the character's right arm & torso to perform a slash swing
local function playCharacterSlashSwing(char, slashStep)
	local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
	if not torso then return end

	local rShoulder = torso:FindFirstChild("Right Shoulder")
		or (char:FindFirstChild("RightUpperArm") and char.RightUpperArm:FindFirstChild("RightShoulder"))
	if not rShoulder or not rShoulder:IsA("Motor6D") then return end

	local origC0 = restingShoulderC0[rShoulder]
	if not origC0 then
		origC0 = rShoulder.C0
		restingShoulderC0[rShoulder] = origC0
	end
	local token = (shoulderSwingToken[rShoulder] or 0) + 1
	shoulderSwingToken[rShoulder] = token
	local isR6 = (rShoulder.Name == "Right Shoulder")

	if slashStep == 1 then
		-- Slash 1: Right-to-Left horizontal rose cleave
		local windup = isR6
			and (origC0 * CFrame.Angles(math.rad(15), math.rad(-35), math.rad(95)))
			or (origC0 * CFrame.Angles(math.rad(85), math.rad(-40), math.rad(25)))
		local follow = isR6
			and (origC0 * CFrame.Angles(math.rad(-25), math.rad(55), math.rad(85)))
			or (origC0 * CFrame.Angles(math.rad(85), math.rad(65), math.rad(-35)))

		rShoulder.C0 = windup
		TweenService:Create(rShoulder, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			C0 = follow,
		}):Play()
		task.delay(0.24, function()
			if rShoulder and rShoulder.Parent and shoulderSwingToken[rShoulder] == token then
				TweenService:Create(rShoulder, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					C0 = origC0,
				}):Play()
			end
		end)
	elseif slashStep == 2 then
		-- Slash 2: Left-to-Right reverse rose cleave
		local windup = isR6
			and (origC0 * CFrame.Angles(math.rad(-25), math.rad(55), math.rad(85)))
			or (origC0 * CFrame.Angles(math.rad(85), math.rad(65), math.rad(-35)))
		local follow = isR6
			and (origC0 * CFrame.Angles(math.rad(20), math.rad(-45), math.rad(100)))
			or (origC0 * CFrame.Angles(math.rad(90), math.rad(-55), math.rad(35)))

		rShoulder.C0 = windup
		TweenService:Create(rShoulder, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			C0 = follow,
		}):Play()
		task.delay(0.24, function()
			if rShoulder and rShoulder.Parent and shoulderSwingToken[rShoulder] == token then
				TweenService:Create(rShoulder, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					C0 = origC0,
				}):Play()
			end
		end)
	else
		-- Slash 3: Crisp horizontal cleave pose during each 360 spin pulse
		local spinPose = isR6
			and (origC0 * CFrame.Angles(0, 0, math.rad(95)))
			or (origC0 * CFrame.Angles(math.rad(90), 0, math.rad(25)))
		rShoulder.C0 = origC0
		TweenService:Create(rShoulder, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			C0 = spinPose,
		}):Play()
		task.delay(0.24, function()
			if rShoulder and rShoulder.Parent and shoulderSwingToken[rShoulder] == token then
				TweenService:Create(rShoulder, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					C0 = origC0,
				}):Play()
			end
		end)
	end
end

-- Hit impact burst on each struck enemy/NPC
local function playHitPetalBurst(targetRoot)
	for i = 1, 5 do
		local petal = Instance.new("Part")
		petal.Name = "RoseHitPetal"
		petal.Size = Vector3.new(0.55, 0.12, 0.75)
		petal.Color = (i % 2 == 0) and ROSE_CRIMSON or ROSE_BRIGHT
		petal.Material = Enum.Material.Neon
		petal.Transparency = 0.15
		petal.Anchored = true
		petal.CanCollide = false
		petal.CanQuery = false
		local a = (i / 5) * math.pi * 2 + math.random() * 0.5
		local startPos = targetRoot.Position + Vector3.new(0, 0.5, 0)
		petal.CFrame = CFrame.new(startPos) * CFrame.Angles(math.random() * 3, a, math.random() * 3)
		petal.Parent = workspace

		local endPos = startPos + Vector3.new(math.cos(a) * 3.8, math.random(10, 28) / 10, math.sin(a) * 3.8)
		TweenService:Create(petal, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(endPos) * CFrame.Angles(math.random() * 6, a + 2, math.random() * 6),
			Transparency = 1,
			Size = Vector3.new(0.2, 0.05, 0.3),
		}):Play()
		Debris:AddItem(petal, 0.35)
	end
end

-- Visual 120-degree frontal slash wave (Slash 1: Right->Left, Slash 2: Left->Right)
local function play120DegreeSlashVFX(rootCF, isSecondSlash)
	local vfxModel = Instance.new("Model")
	vfxModel.Name = "ThornSlashArcVFX"
	vfxModel.Parent = workspace

	local numSegments = 9
	local dirSign = isSecondSlash and 1 or -1 -- -1 sweeps +60 to -60, +1 sweeps -60 to +60

	for i = 1, numSegments do
		local frac = (i - 1) / (numSegments - 1) -- 0..1 across 120 degrees
		local deg = (-60 + frac * 120) * dirSign
		local rad = math.rad(deg)

		task.delay(frac * 0.07, function()
			if not vfxModel.Parent then return end

			local segCF = rootCF
				* CFrame.Angles(0, rad, math.rad(isSecondSlash and -10 or 10))
				* CFrame.new(0, 0.2, -CONE_RANGE * 0.62)

			-- Outer crimson neon slash ribbon segment
			local arcSeg = Instance.new("Part")
			arcSeg.Size = Vector3.new(2.2, 0.28, 3.8)
			arcSeg.CFrame = segCF * CFrame.new(0, 0, 2.2)
			arcSeg.Color = (i % 2 == 0) and ROSE_BRIGHT or ROSE_CRIMSON
			arcSeg.Material = Enum.Material.Neon
			arcSeg.Transparency = 0.15
			arcSeg.Anchored = true
			arcSeg.CanCollide = false
			arcSeg.CanQuery = false
			arcSeg.Parent = vfxModel

			-- Inner thorny stem arc segment
			local thornSeg = Instance.new("Part")
			thornSeg.Size = Vector3.new(1.5, 0.42, 2.4)
			thornSeg.CFrame = segCF * CFrame.new(0, 0, 3.2)
			thornSeg.Color = STEM_GREEN
			thornSeg.Material = Enum.Material.SmoothPlastic
			thornSeg.Transparency = 0.2
			thornSeg.Anchored = true
			thornSeg.CanCollide = false
			thornSeg.CanQuery = false
			thornSeg.Parent = vfxModel

			TweenService:Create(arcSeg, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = segCF * CFrame.new(0, 0, -1.6),
				Size = Vector3.new(2.8, 0.08, 4.6),
				Transparency = 1,
			}):Play()

			TweenService:Create(thornSeg, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = segCF * CFrame.new(0, 0, -0.8),
				Transparency = 1,
			}):Play()
		end)
	end

	Debris:AddItem(vfxModel, 0.45)
end

-- Visual 360-degree whirlwind slash wave centered on rootPart (second post-dash pulse is larger & brighter)
local function play360WhirlwindVFX(rootPart, isSecondPulse)
	local pos = (typeof(rootPart) == "Instance") and rootPart.Position or rootPart
	local vfxModel = Instance.new("Model")
	vfxModel.Name = "ThornWhirlwind360VFX"
	vfxModel.Parent = workspace

	local vfxRadius = isSecondPulse and (SPIN_RADIUS * 1.15) or SPIN_RADIUS
	local numSlices = 14
	for i = 1, numSlices do
		local a = (i / numSlices) * math.pi * 2
		local slice = Instance.new("Part")
		slice.Size = isSecondPulse and Vector3.new(2.8, 0.45, 4.2) or Vector3.new(2.4, 0.35, 3.6)
		slice.Color = isSecondPulse and ROSE_BRIGHT or ((i % 2 == 0) and ROSE_BRIGHT or ROSE_CRIMSON)
		slice.Material = Enum.Material.Neon
		slice.Transparency = isSecondPulse and 0.05 or 0.12
		slice.Anchored = true
		slice.CanCollide = false
		slice.CanQuery = false

		local startCF = CFrame.new(pos) * CFrame.Angles(0, a, math.rad(isSecondPulse and -10 or 8)) * CFrame.new(0, 0.25, -3.5)
		local endCF = CFrame.new(pos) * CFrame.Angles(0, a + math.rad(isSecondPulse and -85 or 75), math.rad(isSecondPulse and -10 or 8)) * CFrame.new(0, 0.25, -(vfxRadius - 1.0))
		slice.CFrame = startCF
		slice.Parent = vfxModel

		TweenService:Create(slice, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = endCF,
			Size = isSecondPulse and Vector3.new(4.2, 0.12, 5.4) or Vector3.new(3.4, 0.1, 4.8),
			Transparency = 1,
		}):Play()
	end

	-- Expanding crimson rose ring
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.4, 6, 6)
	ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = isSecondPulse and ROSE_BRIGHT or ROSE_CRIMSON
	ring.Material = Enum.Material.Neon
	ring.Transparency = isSecondPulse and 0.15 or 0.25
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Parent = vfxModel

	TweenService:Create(ring, TweenInfo.new(0.30, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.15, vfxRadius * 2.1, vfxRadius * 2.1),
		Transparency = 1,
	}):Play()

	Debris:AddItem(vfxModel, 0.42)
end

-- Execute a 360-degree slash hit pass around centerPos and return number of targets hit
local function apply360SlashHits(casterChar, centerPos, damage, applyKnockback, fallbackDir)
	local hits = 0
	for _, entry in ipairs(getAllTargetModels(casterChar)) do
		local tPos = entry.root.Position
		local flatDist = (Vector3.new(tPos.X, 0, tPos.Z) - Vector3.new(centerPos.X, 0, centerPos.Z)).Magnitude
		if flatDist <= SPIN_RADIUS and math.abs(tPos.Y - centerPos.Y) <= 10 then
			hits += 1
			entry.hum:TakeDamage(damage)
			playHitPetalBurst(entry.root)

			if applyKnockback then
				local pushDir = Vector3.new(tPos.X - centerPos.X, 0, tPos.Z - centerPos.Z)
				if pushDir.Magnitude < 0.1 then
					pushDir = fallbackDir
				else
					pushDir = pushDir.Unit
				end
				entry.root.AssemblyLinearVelocity = pushDir * 24 + Vector3.new(0, 26, 0)
			end
		end
	end
	return hits
end

-- Subtle crimson rose aura while the 3rd (Dash + 360) slash is primed (like Yone Q3 wind aura)
local function attachPrimedRoseAura(char, duration)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end

	local auraHolder = Instance.new("Part")
	auraHolder.Name = "Rose3rdSlashPrimedAura"
	auraHolder.Size = Vector3.new(1, 1, 1)
	auraHolder.Transparency = 1
	auraHolder.CanCollide = false
	auraHolder.CanQuery = false
	auraHolder.Massless = true
	auraHolder.CFrame = root.CFrame
	auraHolder.Parent = char

	local wc = Instance.new("WeldConstraint")
	wc.Part0 = root
	wc.Part1 = auraHolder
	wc.Parent = auraHolder

	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, ROSE_BRIGHT),
		ColorSequenceKeypoint.new(1, ROSE_DARK),
	})
	pe.LightEmission = 0.85
	pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(1, 0),
	})
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	pe.Lifetime = NumberRange.new(0.5, 0.9)
	pe.Rate = 18
	pe.Speed = NumberRange.new(2, 5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Parent = auraHolder

	Debris:AddItem(auraHolder, duration or STACK_WINDOW)
	return auraHolder
end

-- Execute the post-dash 2nd 360-degree slash once the player finishes their client-side dash
local function executePostDashSlash(caster, st)
	if not st or not st.pendingPostDash then return end
	st.pendingPostDash = false

	local char = caster.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end

	spawnRoseWeapon(char, 0.42)
	playCharacterSlashSwing(char, 3)
	play360WhirlwindVFX(root, true)

	local secondHits = apply360SlashHits(
		char,
		root.Position,
		SLASH_3_SECOND_DAMAGE,
		true,
		st.lastFlatLook or Vector3.new(0, 0, -1)
	)

	if secondHits > 0 then
		st.lastHitCount = (st.lastHitCount or 0) + secondHits
		local updatedCooldown = math.max(MIN_COOLDOWN, BASE_COOLDOWN - (st.lastHitCount * CDR_PER_HIT))
		st.nextAllowed = (st.lastCastTime or tick()) + updatedCooldown
		ThornSlash:FireClient(caster, updatedCooldown, 0, 1, 0, st.lastHitCount)
	end
end

ThornSlash.OnServerEvent:Connect(function(caster, aimDir, actionType)
	local st = playerState[caster]
	if actionType == "PostDash" then
		executePostDashSlash(caster, st)
		return
	end

	local char = caster.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end

	local now = tick()
	if not st then
		st = { nextAllowed = 0, comboStage = 1, stackExpiresAt = 0, primedVFX = nil }
		playerState[caster] = st
	end

	-- Reject if still on cooldown (small network tolerance)
	if now < st.nextAllowed - 0.12 then
		return
	end

	-- Check if the 5-second stack window expired
	if st.comboStage > 1 and now > st.stackExpiresAt then
		st.comboStage = 1
		clearPrimedVFX(st)
	end

	local slashStep = st.comboStage

	-- Determine horizontal facing direction
	local look = root.CFrame.LookVector
	if typeof(aimDir) == "Vector3" and aimDir.Magnitude > 0.05 then
		look = aimDir
	end
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.01 then
		flatLook = Vector3.new(0, 0, -1)
	else
		flatLook = flatLook.Unit
	end

	-- Face the slash direction
	local startPos = root.Position
	local facingCF = CFrame.lookAt(startPos, startPos + flatLook)
	root.CFrame = CFrame.new(startPos) * facingCF.Rotation

	-- Spawn the 3D Rose Blade in hand & play arm swing animation
	spawnRoseWeapon(char, 0.38)
	playCharacterSlashSwing(char, slashStep)

	st.castId = (st.castId or 0) + 1
	local myCastId = st.castId
	local hitCount = 0

	if slashStep == 1 or slashStep == 2 then
		-- 120-degree frontal rose slash
		local allTargets = getAllTargetModels(char)
		play120DegreeSlashVFX(root.CFrame, slashStep == 2)
		local dmg = (slashStep == 1) and SLASH_1_DAMAGE or SLASH_2_DAMAGE

		for _, entry in ipairs(allTargets) do
			local offset = entry.root.Position - startPos
			local flatOffset = Vector3.new(offset.X, 0, offset.Z)
			local dist = flatOffset.Magnitude

			if dist <= CONE_RANGE and math.abs(offset.Y) <= 9 then
				local inCone = (dist <= CLOSE_GRACE_RADIUS)
					or (flatOffset.Unit:Dot(flatLook) >= CONE_COS_HALF)
				if inCone then
					hitCount += 1
					entry.hum:TakeDamage(dmg)
					playHitPetalBurst(entry.root)
				end
			end
		end

		-- Advance Yone-Q style combo stack (valid for 5 seconds)
		st.comboStage = slashStep + 1
		st.stackExpiresAt = now + STACK_WINDOW

		if st.comboStage == 3 then
			clearPrimedVFX(st)
			st.primedVFX = attachPrimedRoseAura(char, STACK_WINDOW)
		end

		local effectiveCooldown = math.max(MIN_COOLDOWN, BASE_COOLDOWN - (hitCount * CDR_PER_HIT))
		st.nextAllowed = now + effectiveCooldown
		local stackRemaining = (st.comboStage > 1) and STACK_WINDOW or 0
		ThornSlash:FireClient(caster, effectiveCooldown, slashStep, st.comboStage, stackRemaining, hitCount)
	else
		-- SLASH 3 (Ambessa-E style): Pre-Dash 360° Spin Slash -> Client-Owned Dash -> Post-Dash 360° Spin Slash!
		clearPrimedVFX(st)
		st.comboStage = 1
		st.stackExpiresAt = 0

		-- 1. Pre-Dash 360° Slash (immediate)
		play360WhirlwindVFX(root, false)
		hitCount = apply360SlashHits(char, startPos, SLASH_3_FIRST_DAMAGE, false, flatLook)

		local initialCooldown = math.max(MIN_COOLDOWN, BASE_COOLDOWN - (hitCount * CDR_PER_HIT))
		st.pendingPostDash = true
		st.lastCastTime = now
		st.lastHitCount = hitCount
		st.lastFlatLook = flatLook
		-- Prevent restarting a new combo until at least the post-dash finisher lands
		st.nextAllowed = math.max(now + initialCooldown, now + POST_DASH_FALLBACK)
		ThornSlash:FireClient(caster, initialCooldown, 3, 1, 0, hitCount)

		-- Fallback in case the client's PostDash packet is delayed
		task.delay(POST_DASH_FALLBACK, function()
			if st.castId == myCastId then
				executePostDashSlash(caster, st)
			end
		end)
	end
end)

Players.PlayerRemoving:Connect(function(plr)
	clearPrimedVFX(playerState[plr])
	playerState[plr] = nil
end)

print("ThornSlashHandler loaded!")
