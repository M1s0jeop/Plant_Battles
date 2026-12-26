local Players = game:GetService("Players")
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local char = script.Parent
local humanoidRoot = char:WaitForChild("HumanoidRootPart")
local camera = workspace.CurrentCamera

local Abilities = RS:WaitForChild("Abilities")
local FireGrapple = Abilities:WaitForChild("FireGrapple")
local GrappleDecision = Abilities:WaitForChild("GrappleDecision")
local GrappleHit = Abilities:WaitForChild("GrappleHit")
local VineRemote = Abilities:WaitForChild("VineFX")
local Vines = require(RS:WaitForChild("VineMoves")) -- draws the vine and moves the body

local COOLDOWN = 3
local MAX_RANGE = 120
local DASH_SPEED = 80
local PULL_SPEED = 140
local DECISION_TIME = 3
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("vine_grapple")):Connect(Up.live(myself, "vine_grapple", COOLDOWN, function(v) COOLDOWN = v MAX_RANGE, DECISION_TIME = 120 * Up.dmg(myself, "vine_grapple"), 3 * Up.sp(myself, "vine_grapple") end))
local lastUsed = -COOLDOWN

local grappleState = {
    active = false,
    cleanupFn = nil,
    targetModel = nil,
    dashing = false,
    pulling = false
}
_G.GrappleState = grappleState

local SLOT_KEYCODES = {
    [1] = Enum.KeyCode.Q,
    [2] = Enum.KeyCode.E,
    [3] = Enum.KeyCode.R,
    [4] = Enum.KeyCode.F
}
local function getMyKey()
    if _G.EquippedAbilities then
        for s, id in pairs(_G.EquippedAbilities) do
            if id == "vine_grapple" then return SLOT_KEYCODES[s], s end
        end
    end
    return nil, nil
end

-- =====================
-- CROSSHAIR & BEAM
-- =====================

local crossGui = player.PlayerGui:FindFirstChild("CrosshairGui")
if not crossGui then
    crossGui = Instance.new("ScreenGui")
    crossGui.Name = "CrosshairGui"; crossGui.ResetOnSpawn = false
    crossGui.IgnoreGuiInset = true; crossGui.Parent = player.PlayerGui
end
crossGui:ClearAllChildren()
local crossFrame = Instance.new("Frame")
crossFrame.Size = UDim2.new(0,24,0,24); crossFrame.AnchorPoint = Vector2.new(0.5,0.5)
crossFrame.Position = UDim2.new(0.5,0,0.5,0); crossFrame.BackgroundTransparency = 1
crossFrame.Parent = crossGui

local hBar = Instance.new("Frame"); hBar.Size = UDim2.new(1,0,0,2)
hBar.Position = UDim2.new(0,0,0.5,-1); hBar.BackgroundColor3 = Color3.fromRGB(80,255,80)
hBar.BorderSizePixel = 0; hBar.Parent = crossFrame

local vBar = Instance.new("Frame"); vBar.Size = UDim2.new(0,2,1,0)
vBar.Position = UDim2.new(0.5,-1,0,0); vBar.BackgroundColor3 = Color3.fromRGB(80,255,80)
vBar.BorderSizePixel = 0; vBar.Parent = crossFrame

local dot = Instance.new("Frame"); dot.Size = UDim2.new(0,4,0,4)
dot.Position = UDim2.new(0.5,-2,0.5,-2); dot.BackgroundColor3 = Color3.fromRGB(255,255,255)
dot.BorderSizePixel = 0; dot.Parent = crossFrame
Instance.new("UICorner", dot).CornerRadius = UDim.new(1,0)

local outerRing = Instance.new("Frame"); outerRing.Size = UDim2.new(0,38,0,38)
outerRing.AnchorPoint = Vector2.new(0.5,0.5); outerRing.Position = UDim2.new(0.5,0,0.5,0)
outerRing.BackgroundTransparency = 1; outerRing.BorderSizePixel = 0; outerRing.Parent = crossGui
Instance.new("UICorner", outerRing).CornerRadius = UDim.new(1,0)
local ringStroke = Instance.new("UIStroke"); ringStroke.Thickness = 2
ringStroke.Transparency = 1; ringStroke.Parent = outerRing

local function getCenterRay()
    local from, way = UIS.ray(char, true)
    return { Origin = from, Direction = way }
end

local crossRay = RaycastParams.new()
crossRay.FilterDescendantsInstances = {char}; crossRay.FilterType = Enum.RaycastFilterType.Exclude
local crossWait, crossLook = 0, nil
RunService.RenderStepped:Connect(function(dt)
    if crossGui then crossGui.Enabled = not player:GetAttribute("InScene") and not player:GetAttribute("InHall") end -- not over a boss film or in the skin hall
    crossWait += dt
    if crossWait < 0.03 or not crossGui.Enabled then return end -- thirty looks a second, and new colours only when something changed
    crossWait = 0

    local ray = getCenterRay()
    local res = workspace:Raycast(ray.Origin, ray.Direction * MAX_RANGE, crossRay)
    if not res then
        if crossLook == "none" then return end
        crossLook = "none"
        hBar.BackgroundColor3 = Color3.fromRGB(255,60,60); vBar.BackgroundColor3 = Color3.fromRGB(255,60,60)
        dot.BackgroundColor3 = Color3.fromRGB(255,60,60); ringStroke.Transparency = 1; return
    end
    local hitModel = res.Instance:FindFirstAncestorOfClass("Model")
    local hitHum = hitModel and hitModel:FindFirstChildOfClass("Humanoid")
    local isEnemy = hitModel and hitModel ~= char and hitModel.Name ~= "Gardener" and hitHum and hitHum.Health > 0
    local look = isEnemy and "enemy" or "near"
    if crossLook == look then return end
    crossLook = look
    if isEnemy then
        hBar.BackgroundColor3 = Color3.fromRGB(255,220,0); vBar.BackgroundColor3 = Color3.fromRGB(255,220,0)
        dot.BackgroundColor3 = Color3.fromRGB(255,220,0)
        ringStroke.Color = Color3.fromRGB(255,220,0); ringStroke.Transparency = 0
    else
        hBar.BackgroundColor3 = Color3.fromRGB(80,255,80); vBar.BackgroundColor3 = Color3.fromRGB(80,255,80)
        dot.BackgroundColor3 = Color3.fromRGB(255,255,255); ringStroke.Transparency = 1
    end
end)


-- the dash looks where it goes
local function face(pos)
    local d = (pos - humanoidRoot.Position) * Vector3.new(1, 0, 1)
    if d.Magnitude > 1 then humanoidRoot.CFrame = CFrame.lookAt(humanoidRoot.Position, humanoidRoot.Position + d) end
end

local function safeDash(startPos, endPos, speed, onDone)
    local totalDist = (endPos - startPos).Magnitude
    if totalDist < 0.5 then if onDone then onDone() end return end

    local dir = (endPos - startPos).Unit
    local duration = math.clamp(totalDist / speed, 0.08, 0.5)
    local elapsed = 0

    local rp = RaycastParams.new()
    rp.FilterDescendantsInstances = {char}
    rp.FilterType = Enum.RaycastFilterType.Exclude

    local conn
    conn = RunService.Heartbeat:Connect(function(dt)
        elapsed = elapsed + dt
        local alpha = math.min(elapsed / duration, 1)
        local eased = 1 - (1 - alpha)^2
        local targetPos = startPos:Lerp(endPos, eased)

        local stepDir = (targetPos - humanoidRoot.Position)
        local stepDist = stepDir.Magnitude
        if stepDist > 0.1 then
            local wallCheck = workspace:Raycast(humanoidRoot.Position, stepDir.Unit * (stepDist + 0.5), rp)
            if wallCheck then
                humanoidRoot.CFrame = CFrame.new(wallCheck.Position + wallCheck.Normal * 2.5) * humanoidRoot.CFrame.Rotation
                conn:Disconnect()
                if onDone then onDone() end
                return
            end
        end

        humanoidRoot.CFrame = CFrame.new(targetPos) * humanoidRoot.CFrame.Rotation
        if alpha >= 1 then conn:Disconnect(); if onDone then onDone() end end
    end)
end

_G.AbilityCooldowns = _G.AbilityCooldowns or {}
local shownCooldown = { lastUsed = lastUsed, cd = COOLDOWN } -- the ability bar reads this
_G.AbilityCooldowns["vine_grapple"] = shownCooldown
RunService.Heartbeat:Connect(function() shownCooldown.lastUsed, shownCooldown.cd = lastUsed, COOLDOWN end)

UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
        local myKey = getMyKey()

    if myKey and input.KeyCode == myKey then
        if tick() - lastUsed < COOLDOWN then return end
        if grappleState.active then return end

        local ray = getCenterRay()
        local rp = RaycastParams.new()
        rp.FilterDescendantsInstances = {char}; rp.FilterType = Enum.RaycastFilterType.Exclude
        local result = workspace:Raycast(ray.Origin, ray.Direction * MAX_RANGE, rp)
        if not result then return end

        local hitModel = result.Instance:FindFirstAncestorOfClass("Model")
        local hitHum = hitModel and hitModel:FindFirstChildOfClass("Humanoid")
        local isChar = hitModel and hitModel ~= char and hitModel.Name ~= "Gardener"
            and hitHum and hitHum.Health > 0
            and hitModel:FindFirstChild("HumanoidRootPart")

        lastUsed = tick()

        if isChar then
            local targetRoot = hitModel:FindFirstChild("HumanoidRootPart")
            local targetHuman = hitHum
            local hitPlayer = Players:GetPlayerFromCharacter(hitModel)

            Vines.grapple(char, { model = hitModel, root = targetRoot })
            FireGrapple:FireServer(hitPlayer or hitModel)

            grappleState.active = true
            _G.GrappleActive = true
            grappleState.targetModel = hitModel

            local cleanupDone = false
            local function cleanup(decision, skipPull)
                if cleanupDone then return end
                cleanupDone = true
                grappleState.active = false
                _G.GrappleActive = false
                grappleState.targetModel = nil
                Vines.release(char, not skipPull and decision or nil)
                if skipPull then
                    GrappleDecision:FireServer("CANCEL")
                    return
                end

                if decision == "LEFT" then
                    local dir = (targetRoot.Position - humanoidRoot.Position).Unit
                    face(targetRoot.Position)
                    grappleState.dashing = hitModel -- combo window: CoconutClient reads this mid-dash
                    safeDash(humanoidRoot.Position, targetRoot.Position - dir*4 + Vector3.new(0,2,0), DASH_SPEED, function()
                        grappleState.dashing = false
                    end)
                    GrappleDecision:FireServer("LEFT")
                elseif decision == "RIGHT" then
                    if targetHuman and targetHuman.Health > 0 and targetRoot.Parent then
                        grappleState.pulling = hitModel -- combo window: CoconutClient reads this during the pull
                        task.delay(0.8, function()
                            if grappleState.pulling == hitModel then grappleState.pulling = false end
                        end)
                        GrappleDecision:FireServer("RIGHT")
                    else
                        GrappleDecision:FireServer("CANCEL")
                    end
                else
                    GrappleDecision:FireServer("TIMEOUT")
                end
            end

            grappleState.cleanupFn = cleanup
            task.delay(DECISION_TIME, function() cleanup(nil) end)

        else
            local hitPos = result.Position
            Vines.grapple(char, { point = hitPos, normal = result.Normal })
            VineRemote:FireServer("ground", hitPos, result.Normal)
            grappleState.terrainDash = true -- separate flag: dashing is reserved for enemy targets (combo)
            -- the pull starts when the claw bites, a moment after the throw
            task.delay(Vines.flight(humanoidRoot.Position, hitPos), function()
                if not humanoidRoot.Parent then return end
                Vines.release(char, "LEFT")
                face(hitPos)
                safeDash(humanoidRoot.Position, hitPos + Vector3.new(0,3,0), DASH_SPEED, function()
                    grappleState.terrainDash = false
                end)
            end)
        end
    end

    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        if grappleState.active and grappleState.cleanupFn then
            grappleState.cleanupFn("LEFT")
        end
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        if grappleState.active and grappleState.cleanupFn then
            grappleState.cleanupFn("RIGHT")
        end
    end
end)
