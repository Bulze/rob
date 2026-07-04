local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local existing = playerGui:FindFirstChild("PirateTutorialGui")
if existing then existing:Destroy() end

-- Tutorial is now opt-in so it does not keep popping during every test session.
if player:GetAttribute("ShowPirateTutorial") ~= true then
    return
end

local ASSETS = {
    Header = "rbxasset://textures/ui/RobloxCodex/nav-button-gold-matched.png",
}
local COLORS = {
    ink = Color3.fromRGB(12, 25, 44),
    paper = Color3.fromRGB(244, 249, 255),
    paperBlue = Color3.fromRGB(218, 234, 252),
    gold = Color3.fromRGB(255, 184, 28),
    green = Color3.fromRGB(54, 222, 115),
    inactive = Color3.fromRGB(131, 153, 177),
}

local gui = Instance.new("ScreenGui")
gui.Name = "PirateTutorialGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 310
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets end)

local panel = Instance.new("Frame")
panel.Name = "FirstVoyage"
panel.AnchorPoint = Vector2.new(1, 0)
panel.Position = UDim2.new(1, -26, 0, 118)
panel.Size = UDim2.fromOffset(390, 150)
panel.BackgroundTransparency = 1
panel.Parent = gui

local shadow = Instance.new("Frame")
shadow.Name = "Shadow"
shadow.Position = UDim2.fromOffset(6, 8)
shadow.Size = UDim2.new(1, 0, 1, -5)
shadow.BackgroundColor3 = Color3.fromRGB(4, 12, 24)
shadow.BackgroundTransparency = 0.28
shadow.BorderSizePixel = 0
shadow.ZIndex = 1
shadow.Parent = panel
local shadowCorner = Instance.new("UICorner")
shadowCorner.CornerRadius = UDim.new(0, 17)
shadowCorner.Parent = shadow

local body = Instance.new("Frame")
body.Name = "PaperBody"
body.Position = UDim2.fromOffset(0, 34)
body.Size = UDim2.new(1, 0, 1, -34)
body.BackgroundColor3 = COLORS.paper
body.BorderSizePixel = 0
body.ZIndex = 2
body.Parent = panel
local bodyCorner = Instance.new("UICorner")
bodyCorner.CornerRadius = UDim.new(0, 16)
bodyCorner.Parent = body
local bodyStroke = Instance.new("UIStroke")
bodyStroke.Color = COLORS.ink
bodyStroke.Thickness = 5
bodyStroke.Parent = body

local bodyInset = Instance.new("Frame")
bodyInset.Position = UDim2.fromOffset(8, 9)
bodyInset.Size = UDim2.new(1, -16, 1, -17)
bodyInset.BackgroundColor3 = COLORS.paperBlue
bodyInset.BorderSizePixel = 0
bodyInset.ZIndex = 3
bodyInset.Parent = body
local insetCorner = Instance.new("UICorner")
insetCorner.CornerRadius = UDim.new(0, 11)
insetCorner.Parent = bodyInset

local header = Instance.new("ImageLabel")
header.Name = "GlossyHeader"
header.Size = UDim2.new(1, 0, 0, 62)
header.BackgroundTransparency = 1
header.Image = ASSETS.Header
header.ScaleType = Enum.ScaleType.Stretch
header.ZIndex = 6
header.Parent = panel

local stepBadge = Instance.new("Frame")
stepBadge.Name = "StepBadge"
stepBadge.Position = UDim2.fromOffset(12, 7)
stepBadge.Size = UDim2.fromOffset(49, 49)
stepBadge.BackgroundColor3 = Color3.fromRGB(255, 215, 65)
stepBadge.BorderSizePixel = 0
stepBadge.ZIndex = 7
stepBadge.Parent = panel
local badgeCorner = Instance.new("UICorner")
badgeCorner.CornerRadius = UDim.new(1, 0)
badgeCorner.Parent = stepBadge
local badgeStroke = Instance.new("UIStroke")
badgeStroke.Color = COLORS.ink
badgeStroke.Thickness = 3
badgeStroke.Parent = stepBadge

local stepNumber = Instance.new("TextLabel")
stepNumber.Size = UDim2.fromScale(1, 1)
stepNumber.BackgroundTransparency = 1
stepNumber.Font = Enum.Font.GothamBlack
stepNumber.Text = "1"
stepNumber.TextColor3 = Color3.new(1, 1, 1)
stepNumber.TextSize = 25
stepNumber.TextStrokeColor3 = COLORS.ink
stepNumber.TextStrokeTransparency = 0
stepNumber.ZIndex = 8
stepNumber.Parent = stepBadge

local title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(70, 7)
title.Size = UDim2.new(1, -162, 0, 30)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBlack
title.Text = "FIRST VOYAGE"
title.TextColor3 = Color3.new(1, 1, 1)
title.TextSize = 22
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextStrokeColor3 = COLORS.ink
title.TextStrokeTransparency = 0
title.ZIndex = 8
title.Parent = panel

local stepText = Instance.new("TextLabel")
stepText.Position = UDim2.fromOffset(71, 34)
stepText.Size = UDim2.new(1, -152, 0, 18)
stepText.BackgroundTransparency = 1
stepText.Font = Enum.Font.GothamBold
stepText.Text = "STEP 1 OF 4"
stepText.TextColor3 = Color3.fromRGB(255, 248, 189)
stepText.TextSize = 13
stepText.TextXAlignment = Enum.TextXAlignment.Left
stepText.TextStrokeColor3 = COLORS.ink
stepText.TextStrokeTransparency = 0.1
stepText.ZIndex = 8
stepText.Parent = panel

local close = Instance.new("TextButton")
close.Name = "Close"
close.AnchorPoint = Vector2.new(0.5, 0.5)
close.Position = UDim2.new(1, -24, 0, 31)
close.Size = UDim2.fromOffset(42, 42)
close.BackgroundColor3 = Color3.fromRGB(239, 52, 67)
close.BorderSizePixel = 0
close.AutoButtonColor = false
close.Font = Enum.Font.GothamBlack
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.TextSize = 24
close.TextStrokeColor3 = COLORS.ink
close.TextStrokeTransparency = 0
close.ZIndex = 9
close.Parent = panel
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(1, 0)
closeCorner.Parent = close
local closeStroke = Instance.new("UIStroke")
closeStroke.Color = COLORS.ink
closeStroke.Thickness = 4
closeStroke.Parent = close

local description = Instance.new("TextLabel")
description.Position = UDim2.fromOffset(20, 70)
description.Size = UDim2.new(1, -40, 0, 52)
description.BackgroundTransparency = 1
description.Font = Enum.Font.GothamBold
description.Text = "Open BAG and equip your sword."
description.TextColor3 = COLORS.ink
description.TextSize = 15
description.TextWrapped = true
description.TextXAlignment = Enum.TextXAlignment.Left
description.TextYAlignment = Enum.TextYAlignment.Center
description.ZIndex = 5
description.Parent = panel

local progress = Instance.new("Frame")
progress.Name = "Progress"
progress.Position = UDim2.fromOffset(20, 126)
progress.Size = UDim2.new(1, -40, 0, 11)
progress.BackgroundTransparency = 1
progress.ZIndex = 5
progress.Parent = panel

local progressLayout = Instance.new("UIListLayout")
progressLayout.FillDirection = Enum.FillDirection.Horizontal
progressLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
progressLayout.VerticalAlignment = Enum.VerticalAlignment.Center
progressLayout.Padding = UDim.new(0, 8)
progressLayout.Parent = progress

local progressSegments = {}
for index = 1, 4 do
    local segment = Instance.new("Frame")
    segment.Name = "Step" .. index
    segment.Size = UDim2.fromOffset(76, 8)
    segment.BackgroundColor3 = index == 1 and COLORS.gold or COLORS.inactive
    segment.BorderSizePixel = 0
    segment.ZIndex = 6
    segment.Parent = progress
    local segmentCorner = Instance.new("UICorner")
    segmentCorner.CornerRadius = UDim.new(1, 0)
    segmentCorner.Parent = segment
    local segmentStroke = Instance.new("UIStroke")
    segmentStroke.Color = COLORS.ink
    segmentStroke.Thickness = 1.5
    segmentStroke.Parent = segment
    progressSegments[index] = segment
end

local panelScale = Instance.new("UIScale")
panelScale.Parent = panel
local viewportConnection
local function updateScale()
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local width = camera.ViewportSize.X
    panelScale.Scale = math.clamp(width / 1280, 0.78, 1)
    panel.Position = UDim2.new(1, width < 800 and -14 or -26, 0, 118)
end
local function connectCamera()
    if viewportConnection then viewportConnection:Disconnect() end
    local camera = Workspace.CurrentCamera
    if camera then viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale) end
    updateScale()
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(connectCamera)
connectCamera()

local steps = {
    "Open BAG and equip your sword.",
    "Enter the green STARTER COVE portal.",
    "Defeat a pirate. Hold SHIFT to sprint and press Q to dash away from warning attacks.",
    "Spend Gems on your first UPGRADES boost.",
}
local currentStep = 1
local startingDamage = tonumber(player:GetAttribute("DamageDealt")) or 0
local startingUpgradeTotal = 0

local function upgradeTotal()
    local data = player:FindFirstChild("GuiBaselineData")
    if not data then return 0 end
    local total = 0
    for _, value in ipairs(data:GetChildren()) do
        if value:IsA("IntValue") then total += value.Value end
    end
    return total
end

local function renderStep()
    stepNumber.Text = tostring(currentStep)
    stepText.Text = "STEP " .. currentStep .. " OF 4"
    description.Text = steps[currentStep]
    for index, segment in ipairs(progressSegments) do
        TweenService:Create(segment, TweenInfo.new(0.18), {
            BackgroundColor3 = index <= currentStep and COLORS.gold or COLORS.inactive,
        }):Play()
    end
    local targetPosition = panel.Position
    panel.Position = targetPosition - UDim2.fromOffset(0, 7)
    bodyInset.BackgroundTransparency = 0.18
    TweenService:Create(panel, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Position = targetPosition,
    }):Play()
    TweenService:Create(bodyInset, TweenInfo.new(0.22), {BackgroundTransparency = 0}):Play()
end

local function finish()
    title.Text = "VOYAGE READY"
    stepText.Text = "TUTORIAL COMPLETE"
    stepNumber.Text = "OK"
    stepNumber.TextSize = 16
    description.Text = "Defeat pirates, level up, and unlock the next island."
    for _, segment in ipairs(progressSegments) do
        TweenService:Create(segment, TweenInfo.new(0.2), {BackgroundColor3 = COLORS.green}):Play()
    end
    TweenService:Create(stepBadge, TweenInfo.new(0.2), {BackgroundColor3 = COLORS.green}):Play()
    task.delay(2.6, function()
        TweenService:Create(panelScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0.75}):Play()
        TweenService:Create(panel, TweenInfo.new(0.22), {Position = panel.Position + UDim2.fromOffset(40, 0)}):Play()
        task.delay(0.24, function() gui:Destroy() end)
    end)
end

local function advance()
    if currentStep >= #steps then finish() return end
    currentStep += 1
    if currentStep == 4 then startingUpgradeTotal = upgradeTotal() end
    renderStep()
end

close.MouseButton1Click:Connect(function()
    TweenService:Create(panelScale, TweenInfo.new(0.16), {Scale = math.max(0.68, panelScale.Scale - 0.15)}):Play()
    task.delay(0.17, function() gui:Destroy() end)
end)
close.MouseEnter:Connect(function()
    TweenService:Create(close, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(255, 76, 88)}):Play()
end)
close.MouseLeave:Connect(function()
    TweenService:Create(close, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(239, 52, 67)}):Play()
end)
renderStep()

task.spawn(function()
    while gui.Parent do
        task.wait(0.25)
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if currentStep == 1 and character and character:FindFirstChildOfClass("Tool") then
            advance()
        elseif currentStep == 2 and root and root.Position.Z < -90 then
            advance()
        elseif currentStep == 3 and (tonumber(player:GetAttribute("DamageDealt")) or 0) > startingDamage then
            advance()
        elseif currentStep == 4 and upgradeTotal() > startingUpgradeTotal then
            finish()
            break
        end
    end
end)
