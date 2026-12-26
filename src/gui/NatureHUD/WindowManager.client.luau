local TweenService = game:GetService("TweenService")
local hud = script.Parent
local sidebar = hud:FindFirstChild("Sidebar", true) -- HUDClient puts it into a drawer that can be pushed away
while not sidebar do task.wait() sidebar = hud:FindFirstChild("Sidebar", true) end
local layer = hud:WaitForChild("WindowsLayer")
local shopWin = layer:WaitForChild("ShopWindow")
local invWin = layer:WaitForChild("InvWindow")

local shopBtn = sidebar:WaitForChild("ShopBtn")
local invBtn = sidebar:WaitForChild("InvBtn")

local currentWindow = nil

local tweenInfoPop = TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local tweenInfoClose = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local function getScale(win)
    local sc = win:FindFirstChild("ShopScale") or win:FindFirstChildOfClass("UIScale")
    if not sc then
        sc = Instance.new("UIScale")
        sc.Name = "ShopScale"
        sc.Parent = win
    end
    return sc, win:GetAttribute("TargetScale") or 1
end

local function closeWindow(win)
    if not win then return end
    local sc, target = getScale(win)
    local tw = TweenService:Create(sc, tweenInfoClose, { Scale = target * 0.65 })
    tw:Play()
    tw.Completed:Connect(function()
        if currentWindow ~= win then
            win.Visible = false
            sc.Scale = target
        end
    end)
    if currentWindow == win then currentWindow = nil end
end

local function openWindow(win)
    if currentWindow == win then
        closeWindow(win)
        return
    end
    if currentWindow then
        closeWindow(currentWindow)
    end

    local sc, target = getScale(win)
    sc.Scale = target * 0.65
    win.Visible = true
    TweenService:Create(sc, tweenInfoPop, { Scale = target }):Play()
    currentWindow = win
end

_G.OpenShopWindow = function()
    if currentWindow ~= shopWin then
        openWindow(shopWin)
    end
end
_G.CloseShopWindow = function()
    if currentWindow == shopWin then
        closeWindow(shopWin)
    end
end

shopBtn.MouseButton1Click:Connect(function() openWindow(shopWin) end)
invBtn.MouseButton1Click:Connect(function()
    if _G.ToggleAbilityMenu then
        _G.ToggleAbilityMenu()
    end
end)

shopWin.Header.CloseBtn.MouseButton1Click:Connect(function() closeWindow(shopWin) end)
invWin.Header.CloseBtn.MouseButton1Click:Connect(function() closeWindow(invWin) end)
