local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local backpack = player:WaitForChild("Backpack")
local progressionRemotes = ReplicatedStorage:WaitForChild("CodexProgression", 20)
local swordAttackRemote = progressionRemotes:WaitForChild("SwordAttack")
local hitConfirmRemote = progressionRemotes:WaitForChild("HitConfirm")
local rewardDropRemote = progressionRemotes:WaitForChild("RewardDrop")
local mobAttackRemote = progressionRemotes:WaitForChild("MobAttack", 20)
local dodgeRemote = progressionRemotes:WaitForChild("Dodge", 20)
local sprintRemote = progressionRemotes:WaitForChild("Sprint", 20)
local swordDropRemote = progressionRemotes:WaitForChild("SwordDrop", 20)
local globalLootRemote = progressionRemotes:WaitForChild("GlobalLootAnnouncement", 20)

task.wait(0.65)

local function disableDefaultBackpack()
    for _ = 1, 4 do
        pcall(function()
            StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
        end)
        task.wait(0.1)
    end
end
task.spawn(disableDefaultBackpack)

local oldGui = playerGui:FindFirstChild("CodexInventoryGui")
if oldGui then oldGui:Destroy() end

local COLORS = {
    ink = Color3.fromRGB(12, 19, 34),
    panel = Color3.fromRGB(19, 34, 58),
    panelLight = Color3.fromRGB(37, 68, 104),
    white = Color3.fromRGB(255, 255, 255),
    muted = Color3.fromRGB(184, 204, 229),
    cyan = Color3.fromRGB(38, 215, 255),
    blue = Color3.fromRGB(28, 107, 238),
    green = Color3.fromRGB(69, 241, 74),
    greenDark = Color3.fromRGB(14, 156, 59),
    gold = Color3.fromRGB(255, 205, 38),
    orange = Color3.fromRGB(255, 130, 19),
    purple = Color3.fromRGB(149, 74, 255),
}

local gui = Instance.new("ScreenGui")
gui.Name = "CodexInventoryGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 120
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui
pcall(function()
    gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)

local oldRewardEffects = playerGui:FindFirstChild("CodexRewardEffects")
if oldRewardEffects then oldRewardEffects:Destroy() end
local rewardEffectsGui = Instance.new("ScreenGui")
rewardEffectsGui.Name = "CodexRewardEffects"
rewardEffectsGui.ResetOnSpawn = false
rewardEffectsGui.IgnoreGuiInset = false
rewardEffectsGui.DisplayOrder = 260
rewardEffectsGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
rewardEffectsGui.Parent = playerGui

local function corner(parent, radius)
    local value = Instance.new("UICorner")
    value.CornerRadius = UDim.new(0, radius)
    value.Parent = parent
    return value
end

local function stroke(parent, color, thickness, transparency)
    local value = Instance.new("UIStroke")
    value.Color = color or COLORS.ink
    value.Thickness = thickness or 3
    value.Transparency = transparency or 0
    value.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    value.Parent = parent
    return value
end

local function gradient(parent, first, second, rotation)
    parent.BackgroundColor3 = COLORS.white
    local value = Instance.new("UIGradient")
    value.Color = ColorSequence.new(first, second)
    value.Rotation = rotation or 90
    value.Parent = parent
    return value
end

local function label(parent, value, size, position, textSize, color, alignment, zIndex)
    local item = Instance.new("TextLabel")
    item.BackgroundTransparency = 1
    item.Text = value
    item.Size = size
    item.Position = position or UDim2.new()
    item.Font = Enum.Font.GothamBlack
    item.TextSize = textSize
    item.TextColor3 = color or COLORS.white
    item.TextStrokeColor3 = COLORS.ink
    item.TextStrokeTransparency = 0.18
    item.TextXAlignment = alignment or Enum.TextXAlignment.Center
    item.TextYAlignment = Enum.TextYAlignment.Center
    item.TextWrapped = true
    item.ZIndex = zIndex or parent.ZIndex + 2
    item.Parent = parent
    return item
end

local function findOwnedToolByName(toolName)
    toolName = tostring(toolName or "")
    for _, container in ipairs({backpack, player.Character}) do
        if container then
            local direct = container:FindFirstChild(toolName)
            if direct and direct:IsA("Tool") then return direct end
            for _, child in ipairs(container:GetChildren()) do
                if child:IsA("Tool") and string.lower(child.Name) == string.lower(toolName) then
                    return child
                end
            end
        end
    end
    return nil
end

local function createBannerSwordPreview(parent, payload, zIndex)
    local holder = Instance.new("Frame")
    holder.Position = UDim2.fromOffset(16, 13)
    holder.Size = UDim2.fromOffset(84, 84)
    holder.BackgroundColor3 = Color3.fromRGB(231, 244, 255)
    holder.BorderSizePixel = 0
    holder.ZIndex = zIndex
    holder.Parent = parent
    corner(holder, 15)
    stroke(holder, typeof(payload.Color) == "Color3" and payload.Color or COLORS.gold, 4)
    gradient(holder, Color3.fromRGB(255, 255, 255), Color3.fromRGB(153, 204, 255))

    local tool = findOwnedToolByName(payload.SwordName)
    if tool and tool.TextureId and tool.TextureId ~= "" then
        local image = Instance.new("ImageLabel")
        image.BackgroundTransparency = 1
        image.Image = tool.TextureId
        image.Position = UDim2.fromOffset(7, 7)
        image.Size = UDim2.new(1, -14, 1, -14)
        image.ScaleType = Enum.ScaleType.Fit
        image.ZIndex = zIndex + 2
        image.Parent = holder
        return holder
    end

    local handle = tool and (tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart", true))
    if not handle then
        label(holder, "SWORD", UDim2.fromScale(1, 1), nil, 15, COLORS.ink, nil, zIndex + 2)
        return holder
    end

    local viewport = Instance.new("ViewportFrame")
    viewport.BackgroundTransparency = 1
    viewport.Position = UDim2.fromOffset(5, 5)
    viewport.Size = UDim2.new(1, -10, 1, -10)
    viewport.Ambient = Color3.fromRGB(190, 210, 240)
    viewport.LightColor = COLORS.white
    viewport.LightDirection = Vector3.new(-1, -1, -1)
    viewport.ZIndex = zIndex + 2
    viewport.Parent = holder

    local world = Instance.new("WorldModel")
    world.Parent = viewport
    local model = Instance.new("Model")
    model.Parent = world
    for _, part in ipairs(tool:GetDescendants()) do
        if part:IsA("BasePart") then
            local clone = part:Clone()
            for _, nested in ipairs(clone:GetDescendants()) do
                if nested:IsA("LuaSourceContainer") or nested:IsA("JointInstance") then nested:Destroy() end
            end
            clone.Anchored = true
            clone.CanCollide = false
            clone.CFrame = handle.CFrame:ToObjectSpace(part.CFrame)
            clone.Parent = model
        end
    end
    model:PivotTo(CFrame.Angles(math.rad(-15), math.rad(34), math.rad(-28)))
    local boxCFrame, boxSize = model:GetBoundingBox()
    local radius = math.max(1, math.max(boxSize.X, boxSize.Y, boxSize.Z))
    local camera = Instance.new("Camera")
    local focus = boxCFrame.Position
    camera.CFrame = CFrame.new(focus + Vector3.new(radius * 0.12, radius * 0.05, radius * 1.72), focus)
    camera.FieldOfView = 29
    camera.Parent = viewport
    viewport.CurrentCamera = camera
    return holder
end

local function showLootBanner(payload, global)
    if type(payload) ~= "table" then return end
    local rarityColor = typeof(payload.Color) == "Color3" and payload.Color or COLORS.gold
    local banner = Instance.new("Frame")
    banner.Name = global and "LiveInsaneDrop" or "SwordDrop"
    banner.AnchorPoint = Vector2.new(0.5, 0)
    banner.Position = UDim2.new(0.5, 0, 0, -118)
    banner.Size = global and UDim2.fromOffset(590, 76) or UDim2.fromOffset(560, 110)
    banner.BackgroundColor3 = Color3.fromRGB(18, 32, 55)
    banner.BorderSizePixel = 0
    banner.ZIndex = 310
    banner.Parent = rewardEffectsGui
    corner(banner, global and 16 or 18)
    stroke(banner, rarityColor, global and 5 or 4)
    gradient(banner, Color3.fromRGB(38, 58, 91), Color3.fromRGB(12, 23, 42))

    local stripe = Instance.new("Frame")
    stripe.Size = UDim2.new(0, 10, 1, -14)
    stripe.Position = UDim2.fromOffset(7, 7)
    stripe.BackgroundColor3 = rarityColor
    stripe.BorderSizePixel = 0
    stripe.ZIndex = 312
    stripe.Parent = banner
    corner(stripe, 6)

    if global then
        local message = "LIVE DROP | " .. tostring(payload.PlayerName or "Player") .. " found " .. tostring(payload.SwordName or "INSANE SWORD")
        label(banner, message, UDim2.new(1, -42, 1, -12), UDim2.fromOffset(29, 6), 21, COLORS.white, Enum.TextXAlignment.Left, 313)
    else
        createBannerSwordPreview(banner, payload, 314)
        label(banner, "NEW SWORD", UDim2.new(1, -132, 0, 26), UDim2.fromOffset(116, 12), 16, rarityColor, Enum.TextXAlignment.Left, 315)
        label(banner, tostring(payload.SwordName or "Sword"), UDim2.new(1, -132, 0, 38), UDim2.fromOffset(116, 35), 26, COLORS.white, Enum.TextXAlignment.Left, 315)
        label(banner, tostring(payload.Rarity or "Rare"):upper() .. "  |  " .. tostring(payload.Damage or 0) .. " DAMAGE", UDim2.new(1, -132, 0, 27), UDim2.fromOffset(116, 73), 15, rarityColor, Enum.TextXAlignment.Left, 315)
    end

    local bannerScale = Instance.new("UIScale")
    bannerScale.Scale = global and 1 or 0.78
    bannerScale.Parent = banner
    if global then
        TweenService:Create(banner, TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 0, 16)}):Play()
    else
        TweenService:Create(banner, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 0, 76)}):Play()
        TweenService:Create(bannerScale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
    end
    local sound = Instance.new("Sound")
    sound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
    sound.Volume = global and 0.72 or 0.55
    sound.PlaybackSpeed = global and 0.72 or 1.12
    sound.Parent = SoundService
    sound:Play()
    task.delay(3, function() sound:Destroy() end)
    task.delay(global and 5 or 4.2, function()
        if not banner.Parent then return end
        TweenService:Create(bannerScale, TweenInfo.new(0.2), {Scale = 0.72}):Play()
        TweenService:Create(banner, TweenInfo.new(0.2), {Position = UDim2.new(0.5, 0, 0, -118), BackgroundTransparency = 1}):Play()
        task.delay(0.22, function() banner:Destroy() end)
    end)
end

swordDropRemote.OnClientEvent:Connect(function(payload)
    showLootBanner(payload, false)
end)
globalLootRemote.OnClientEvent:Connect(function(payload)
    showLootBanner(payload, true)
end)

local hudScale = Instance.new("UIScale")
local panelScale = Instance.new("UIScale")

local hudDock = Instance.new("Frame")
hudDock.Name = "BottomHUDDock"
hudDock.AnchorPoint = Vector2.new(0.5, 1)
hudDock.Position = UDim2.new(0.5, 0, 1, -14)
hudDock.Size = UDim2.fromOffset(760, 202)
hudDock.BackgroundTransparency = 1
hudDock.ZIndex = 18
hudDock.Parent = gui
hudScale.Parent = hudDock

local hotbar = Instance.new("Frame")
hotbar.Name = "CustomHotbar"
hotbar.AnchorPoint = Vector2.new(0.5, 1)
hotbar.Position = UDim2.new(0.5, 0, 1, 0)
hotbar.Size = UDim2.fromOffset(720, 92)
hotbar.BackgroundColor3 = COLORS.blue
hotbar.BackgroundTransparency = 0
hotbar.ZIndex = 20
hotbar.Parent = hudDock
hotbar.Visible = false
corner(hotbar, 18)
stroke(hotbar, COLORS.ink, 5)
gradient(hotbar, COLORS.cyan, COLORS.blue)

local hotbarInner = Instance.new("Frame")
hotbarInner.BackgroundColor3 = Color3.fromRGB(229, 243, 255)
hotbarInner.Position = UDim2.fromOffset(8, 8)
hotbarInner.Size = UDim2.new(1, -16, 1, -16)
hotbarInner.ZIndex = 21
hotbarInner.Parent = hotbar
corner(hotbarInner, 12)
stroke(hotbarInner, COLORS.ink, 3)
gradient(hotbarInner, COLORS.white, Color3.fromRGB(194, 221, 249))

local slotStrip = Instance.new("Frame")
slotStrip.Name = "Slots"
slotStrip.BackgroundTransparency = 1
slotStrip.Position = UDim2.fromOffset(14, 10)
slotStrip.Size = UDim2.fromOffset(610, 72)
slotStrip.ZIndex = 23
slotStrip.Parent = hotbar

local slotLayout = Instance.new("UIListLayout")
slotLayout.FillDirection = Enum.FillDirection.Horizontal
slotLayout.Padding = UDim.new(0, 10)
slotLayout.SortOrder = Enum.SortOrder.LayoutOrder
slotLayout.VerticalAlignment = Enum.VerticalAlignment.Center
slotLayout.Parent = slotStrip

local inventoryToggle = Instance.new("TextButton")
inventoryToggle.Name = "InventoryToggle"
inventoryToggle.Text = ""
inventoryToggle.Position = UDim2.new(1, -82, 0, 10)
inventoryToggle.Size = UDim2.fromOffset(68, 72)
inventoryToggle.BackgroundColor3 = COLORS.blue
inventoryToggle.AutoButtonColor = false
inventoryToggle.ZIndex = 24
inventoryToggle.Parent = hotbar
inventoryToggle.Visible = false
corner(inventoryToggle, 14)
stroke(inventoryToggle, COLORS.ink, 4)
gradient(inventoryToggle, COLORS.cyan, COLORS.blue)

for row = 0, 1 do
    for column = 0, 1 do
        local square = Instance.new("Frame")
        square.Size = UDim2.fromOffset(16, 16)
        square.Position = UDim2.fromOffset(16 + column * 21, 16 + row * 21)
        square.BackgroundColor3 = COLORS.white
        square.ZIndex = 26
        square.Parent = inventoryToggle
        corner(square, 4)
        stroke(square, COLORS.ink, 2)
    end
end

local xpWrap = Instance.new("Frame")
xpWrap.Name = "XPBar"
xpWrap.AnchorPoint = Vector2.new(0.5, 1)
xpWrap.Position = UDim2.new(0.5, 0, 1, -62)
xpWrap.Size = UDim2.fromOffset(650, 42)
xpWrap.BackgroundTransparency = 1
xpWrap.ZIndex = 30
xpWrap.Parent = hudDock

local xpBack = Instance.new("Frame")
xpBack.Position = UDim2.fromOffset(42, 3)
xpBack.Size = UDim2.new(1, -42, 0, 36)
xpBack.BackgroundColor3 = Color3.fromRGB(9, 24, 47)
xpBack.ZIndex = 31
xpBack.ClipsDescendants = true
xpBack.Parent = xpWrap
corner(xpBack, 17)
stroke(xpBack, COLORS.ink, 4)

local xpFill = Instance.new("Frame")
xpFill.Name = "Fill"
xpFill.Size = UDim2.fromScale(0, 1)
xpFill.BackgroundColor3 = COLORS.cyan
xpFill.ZIndex = 32
xpFill.Parent = xpBack
corner(xpFill, 14)
gradient(xpFill, COLORS.cyan, COLORS.blue, 0)

local xpText = label(xpBack, "0 / 100 XP", UDim2.fromScale(1, 1), nil, 16, COLORS.white, nil, 35)

local levelBadge = Instance.new("Frame")
levelBadge.Name = "LevelBadge"
levelBadge.AnchorPoint = Vector2.new(0, 0.5)
levelBadge.Position = UDim2.new(0, 0, 0.5, 0)
levelBadge.Size = UDim2.fromOffset(50, 50)
levelBadge.BackgroundColor3 = COLORS.gold
levelBadge.ZIndex = 37
levelBadge.Parent = xpWrap
corner(levelBadge, 25)
stroke(levelBadge, COLORS.ink, 4)
gradient(levelBadge, COLORS.gold, COLORS.orange)
local levelText = label(levelBadge, "1", UDim2.fromScale(1, 1), nil, 24, COLORS.white, nil, 39)

local healthWrap = Instance.new("Frame")
healthWrap.Name = "HealthBar"
healthWrap.AnchorPoint = Vector2.new(0.5, 1)
healthWrap.Position = UDim2.new(0.5, 0, 1, -16)
healthWrap.Size = UDim2.fromOffset(650, 42)
healthWrap.BackgroundTransparency = 1
healthWrap.ZIndex = 30
healthWrap.Parent = hudDock

local healthBack = Instance.new("Frame")
healthBack.Position = UDim2.fromOffset(42, 3)
healthBack.Size = UDim2.new(1, -42, 0, 36)
healthBack.BackgroundColor3 = Color3.fromRGB(46, 12, 28)
healthBack.ClipsDescendants = true
healthBack.ZIndex = 31
healthBack.Parent = healthWrap
corner(healthBack, 17)
stroke(healthBack, COLORS.ink, 4)

local healthFill = Instance.new("Frame")
healthFill.Size = UDim2.fromScale(1, 1)
healthFill.BackgroundColor3 = Color3.fromRGB(255, 63, 76)
healthFill.ZIndex = 32
healthFill.Parent = healthBack
corner(healthFill, 14)
gradient(healthFill, Color3.fromRGB(255, 103, 76), Color3.fromRGB(225, 31, 72), 0)

local healthText = label(healthBack, "100 / 100 HP", UDim2.fromScale(1, 1), nil, 14, COLORS.white, nil, 35)

local healthBadge = Instance.new("Frame")
healthBadge.AnchorPoint = Vector2.new(0, 0.5)
healthBadge.Position = UDim2.new(0, 0, 0.5, 0)
healthBadge.Size = UDim2.fromOffset(50, 50)
healthBadge.BackgroundColor3 = Color3.fromRGB(255, 62, 77)
healthBadge.ZIndex = 37
healthBadge.Parent = healthWrap
corner(healthBadge, 25)
stroke(healthBadge, COLORS.ink, 4)
gradient(healthBadge, Color3.fromRGB(255, 117, 85), Color3.fromRGB(216, 25, 68))
label(healthBadge, "HP", UDim2.fromScale(1, 1), nil, 13, COLORS.white, nil, 39)

local inventoryPanel = Instance.new("Frame")
inventoryPanel.Name = "InventoryPanel"
inventoryPanel.AnchorPoint = Vector2.new(0.5, 1)
inventoryPanel.Position = UDim2.new(0.5, 0, 1, -204)
inventoryPanel.Size = UDim2.fromOffset(620, 0)
inventoryPanel.BackgroundColor3 = COLORS.blue
inventoryPanel.ClipsDescendants = true
inventoryPanel.Visible = false
inventoryPanel.ZIndex = 60
inventoryPanel.Parent = gui
corner(inventoryPanel, 20)
stroke(inventoryPanel, COLORS.ink, 5)
gradient(inventoryPanel, COLORS.cyan, Color3.fromRGB(16, 79, 200))
panelScale.Parent = inventoryPanel

local panelBody = Instance.new("Frame")
panelBody.Name = "Body"
panelBody.Position = UDim2.fromOffset(14, 72)
panelBody.Size = UDim2.new(1, -28, 1, -86)
panelBody.BackgroundColor3 = Color3.fromRGB(239, 247, 255)
panelBody.ZIndex = 61
panelBody.Parent = inventoryPanel
corner(panelBody, 15)
stroke(panelBody, COLORS.ink, 4)
gradient(panelBody, Color3.fromRGB(255, 255, 255), Color3.fromRGB(202, 224, 249))

local panelHeader = Instance.new("Frame")
panelHeader.Size = UDim2.new(1, 0, 0, 64)
panelHeader.BackgroundColor3 = COLORS.blue
panelHeader.ZIndex = 65
panelHeader.Parent = inventoryPanel
gradient(panelHeader, COLORS.cyan, COLORS.blue)
label(panelHeader, "INVENTORY", UDim2.new(1, -84, 1, 0), UDim2.fromOffset(24, 0), 24, COLORS.white, Enum.TextXAlignment.Left, 68)

local panelClose = Instance.new("TextButton")
panelClose.Name = "Close"
panelClose.Text = "X"
panelClose.Font = Enum.Font.GothamBlack
panelClose.TextSize = 24
panelClose.TextColor3 = COLORS.white
panelClose.TextStrokeColor3 = COLORS.ink
panelClose.TextStrokeTransparency = 0
panelClose.AutoButtonColor = false
panelClose.Position = UDim2.new(1, -54, 0, 10)
panelClose.Size = UDim2.fromOffset(44, 44)
panelClose.BackgroundColor3 = Color3.fromRGB(246, 48, 67)
panelClose.ZIndex = 70
panelClose.Parent = inventoryPanel
corner(panelClose, 9)
local panelCloseTextOutline = Instance.new("UIStroke")
panelCloseTextOutline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
panelCloseTextOutline.Color = Color3.fromRGB(0, 0, 0)
panelCloseTextOutline.Thickness = 2
panelCloseTextOutline.Parent = panelClose
stroke(panelClose, Color3.fromRGB(0, 0, 0), 4)
gradient(panelClose, Color3.fromRGB(255, 83, 87), Color3.fromRGB(202, 19, 45))

local inventoryGrid = Instance.new("ScrollingFrame")
inventoryGrid.Name = "Items"
inventoryGrid.Position = UDim2.fromOffset(14, 14)
inventoryGrid.Size = UDim2.new(1, -28, 1, -28)
inventoryGrid.BackgroundTransparency = 1
inventoryGrid.BorderSizePixel = 0
inventoryGrid.ScrollBarThickness = 6
inventoryGrid.ScrollBarImageColor3 = COLORS.cyan
inventoryGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
inventoryGrid.CanvasSize = UDim2.new()
inventoryGrid.ZIndex = 63
inventoryGrid.Parent = panelBody

local inventoryLayout = Instance.new("UIGridLayout")
inventoryLayout.CellSize = UDim2.fromOffset(104, 108)
inventoryLayout.CellPadding = UDim2.fromOffset(10, 10)
inventoryLayout.SortOrder = Enum.SortOrder.LayoutOrder
inventoryLayout.Parent = inventoryGrid

local function createToolPreview(parent, tool, zIndex)
    if tool.TextureId and tool.TextureId ~= "" then
        local image = Instance.new("ImageLabel")
        image.BackgroundTransparency = 1
        image.Image = tool.TextureId
        image.Position = UDim2.fromOffset(8, 7)
        image.Size = UDim2.new(1, -16, 1, -29)
        image.ScaleType = Enum.ScaleType.Fit
        image.ZIndex = zIndex
        image.Parent = parent
        return
    end

    local handle = tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart", true)
    if not handle then
        label(parent, string.sub(tool.Name, 1, 2):upper(), UDim2.new(1, 0, 1, -24), nil, 25, COLORS.white, nil, zIndex)
        return
    end

    local viewport = Instance.new("ViewportFrame")
    viewport.BackgroundTransparency = 1
    viewport.Position = UDim2.fromOffset(7, 6)
    viewport.Size = UDim2.new(1, -14, 1, -28)
    viewport.Ambient = Color3.fromRGB(170, 185, 210)
    viewport.LightColor = COLORS.white
    viewport.LightDirection = Vector3.new(-1, -1, -1)
    viewport.ZIndex = zIndex
    viewport.Parent = parent

    local world = Instance.new("WorldModel")
    world.Parent = viewport
    local clone = handle:Clone()
    for _, descendant in ipairs(clone:GetDescendants()) do
        if descendant:IsA("LuaSourceContainer") or descendant:IsA("JointInstance") then
            descendant:Destroy()
        end
    end
    clone.Anchored = true
    clone.CanCollide = false
    clone.CFrame = CFrame.Angles(math.rad(-18), math.rad(32), math.rad(25))
    clone.Parent = world

    local camera = Instance.new("Camera")
    local radius = math.max(clone.Size.X, clone.Size.Y, clone.Size.Z) * 1.8
    camera.CFrame = CFrame.new(Vector3.new(0, radius * 0.25, radius), Vector3.zero)
    camera.FieldOfView = 35
    camera.Parent = viewport
    viewport.CurrentCamera = camera
end

local toolOrder = setmetatable({}, {__mode = "k"})
local boundCombatTools = setmetatable({}, {__mode = "k"})
local nextToolOrder = 0
local refreshInventory
local swingReady = true

local function findRightShoulder(character)
    local upperTorso = character:FindFirstChild("UpperTorso")
    local torso = character:FindFirstChild("Torso")
    return (upperTorso and upperTorso:FindFirstChild("RightShoulder"))
        or (torso and torso:FindFirstChild("Right Shoulder"))
end

local function ensureSwordTrail(tool)
    local handle = tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart", true)
    if not handle then return nil end
    local trail = handle:FindFirstChild("CodexSwingTrail")
    if trail then return trail end

    local top = Instance.new("Attachment")
    top.Name = "CodexTrailTop"
    top.Position = Vector3.new(0, handle.Size.Y * 0.45, 0)
    top.Parent = handle
    local bottom = Instance.new("Attachment")
    bottom.Name = "CodexTrailBottom"
    bottom.Position = Vector3.new(0, -handle.Size.Y * 0.45, 0)
    bottom.Parent = handle

    trail = Instance.new("Trail")
    trail.Name = "CodexSwingTrail"
    trail.Attachment0 = top
    trail.Attachment1 = bottom
    trail.Color = ColorSequence.new(COLORS.cyan, COLORS.white)
    trail.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.08),
        NumberSequenceKeypoint.new(1, 1),
    })
    trail.Lifetime = 0.16
    trail.FaceCamera = true
    trail.Enabled = false
    trail.Parent = handle
    return trail
end

local function playSwordSwing(tool)
    if not swingReady then return end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not character or not humanoid or humanoid.Health <= 0 or tool.Parent ~= character then return end
    swingReady = false

    local shoulder = findRightShoulder(character)
    local trail = ensureSwordTrail(tool)
    local originalTransform = shoulder and shoulder.Transform or CFrame.new()
    local originalGrip = tool.Grip

    task.spawn(function()
        if shoulder then
            TweenService:Create(shoulder, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Transform = originalTransform * CFrame.Angles(math.rad(-58), math.rad(12), math.rad(68)),
            }):Play()
        end
        TweenService:Create(tool, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Grip = originalGrip * CFrame.Angles(0, 0, math.rad(-24)),
        }):Play()
        task.wait(0.1)

        if trail then trail.Enabled = true end
        if shoulder then
            TweenService:Create(shoulder, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
                Transform = originalTransform * CFrame.Angles(math.rad(70), math.rad(-18), math.rad(-52)),
            }):Play()
        end
        TweenService:Create(tool, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
            Grip = originalGrip * CFrame.Angles(0, 0, math.rad(32)),
        }):Play()
        task.delay(0.05, function()
            swordAttackRemote:FireServer()
        end)
        task.wait(0.17)
        if trail then trail.Enabled = false end

        if shoulder then
            TweenService:Create(shoulder, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Transform = originalTransform,
            }):Play()
        end
        TweenService:Create(tool, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Grip = originalGrip,
        }):Play()
        task.wait(0.22)
        swingReady = true
    end)
end

local function bindCombatTool(tool)
    if boundCombatTools[tool] or not tool:GetAttribute("BaseDamage") then return end
    boundCombatTools[tool] = true
    tool.Activated:Connect(function()
        playSwordSwing(tool)
    end)
end

local function collectTools()
    local tools = {}
    local character = player.Character
    for _, container in ipairs({backpack, character}) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if child:IsA("Tool") then
                    bindCombatTool(child)
                    if not toolOrder[child] then
                        nextToolOrder += 1
                        toolOrder[child] = nextToolOrder
                    end
                    table.insert(tools, child)
                end
            end
        end
    end
    table.sort(tools, function(a, b)
        return toolOrder[a] < toolOrder[b]
    end)
    return tools
end

local function equipTool(tool)
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end
    if tool.Parent == character then
        humanoid:UnequipTools()
    else
        humanoid:EquipTool(tool)
    end
    task.defer(refreshInventory)
end

local function makeSlot(parent, tool, index, compact)
    local slot = Instance.new("TextButton")
    slot.Name = tool and ("Slot_" .. tool.Name) or ("EmptySlot_" .. index)
    slot.Text = ""
    slot.LayoutOrder = index
    slot.Size = compact and UDim2.fromOffset(76, 72) or UDim2.fromOffset(104, 108)
    slot.BackgroundColor3 = tool and Color3.fromRGB(42, 127, 226) or Color3.fromRGB(112, 157, 207)
    slot.BackgroundTransparency = tool and 0 or 0.22
    slot.AutoButtonColor = false
    slot.ZIndex = compact and 25 or 63
    slot.Parent = parent
    corner(slot, compact and 13 or 15)
    local slotStroke = stroke(slot, tool and COLORS.ink or Color3.fromRGB(54, 91, 132), tool and 3 or 2, tool and 0 or 0.25)
    gradient(slot, tool and Color3.fromRGB(67, 174, 246) or Color3.fromRGB(176, 211, 241), tool and Color3.fromRGB(24, 91, 191) or Color3.fromRGB(103, 151, 201))

    if tool then
        local equipped = player.Character and tool.Parent == player.Character
        if equipped then
            slotStroke.Color = COLORS.gold
            slotStroke.Thickness = 4
        end
        createToolPreview(slot, tool, slot.ZIndex + 2)
        label(slot, tool.Name:gsub("Kodland2022", ""), UDim2.new(1, -8, 0, compact and 18 or 22), UDim2.new(0, 4, 1, compact and -21 or -25), compact and 10 or 12, COLORS.white, nil, slot.ZIndex + 4)
        if not compact and tool:GetAttribute("BaseDamage") then
            local effectiveDamage = math.floor(tool:GetAttribute("BaseDamage") * math.max(1, tonumber(player:GetAttribute("StrengthMultiplier")) or 1))
            local damageBadge = Instance.new("Frame")
            damageBadge.Position = UDim2.new(1, -53, 0, 7)
            damageBadge.Size = UDim2.fromOffset(46, 22)
            damageBadge.BackgroundColor3 = COLORS.orange
            damageBadge.ZIndex = slot.ZIndex + 5
            damageBadge.Parent = slot
            corner(damageBadge, 7)
            stroke(damageBadge, COLORS.ink, 2)
            label(damageBadge, tostring(effectiveDamage) .. " DMG", UDim2.fromScale(1, 1), nil, 9, COLORS.white, nil, damageBadge.ZIndex + 1)
        end
        slot.MouseButton1Click:Connect(function()
            equipTool(tool)
        end)
    end

    if compact then
        local keyBadge = Instance.new("Frame")
        keyBadge.Position = UDim2.fromOffset(5, 5)
        keyBadge.Size = UDim2.fromOffset(20, 20)
        keyBadge.BackgroundColor3 = COLORS.ink
        keyBadge.ZIndex = slot.ZIndex + 5
        keyBadge.Parent = slot
        corner(keyBadge, 6)
        label(keyBadge, tostring(index), UDim2.fromScale(1, 1), nil, 11, COLORS.white, nil, keyBadge.ZIndex + 1)
    end

    local hoverScale = Instance.new("UIScale")
    hoverScale.Parent = slot
    slot.MouseEnter:Connect(function()
        TweenService:Create(hoverScale, TweenInfo.new(0.09), {Scale = 1.06}):Play()
    end)
    slot.MouseLeave:Connect(function()
        TweenService:Create(hoverScale, TweenInfo.new(0.09), {Scale = 1}):Play()
    end)
    return slot
end

local inventoryOpen = false
local panelTargetSize = UDim2.fromOffset(620, 226)

refreshInventory = function()
    for _, child in ipairs(slotStrip:GetChildren()) do
        if child:IsA("GuiObject") then child:Destroy() end
    end
    for _, child in ipairs(inventoryGrid:GetChildren()) do
        if child:IsA("GuiObject") then child:Destroy() end
    end

    local tools = collectTools()
    for index = 1, 7 do
        makeSlot(slotStrip, tools[index], index, true)
    end
    for index, tool in ipairs(tools) do
        makeSlot(inventoryGrid, tool, index, false)
    end
    local rows = math.max(1, math.ceil(#tools / 5))
    panelTargetSize = UDim2.fromOffset(620, math.clamp(102 + rows * 118, 220, 354))
    if inventoryOpen then
        inventoryPanel.Size = panelTargetSize
    end
end

local function setInventoryOpen(open)
    inventoryOpen = false
    inventoryPanel.Visible = false
end

inventoryToggle.MouseButton1Click:Connect(function()
    setInventoryOpen(not inventoryOpen)
end)
panelClose.MouseButton1Click:Connect(function()
    setInventoryOpen(false)
end)

local function connectToolContainer(container)
    if not container then return end
    container.ChildAdded:Connect(function(child)
        if child:IsA("Tool") then task.defer(refreshInventory) end
    end)
    container.ChildRemoved:Connect(function(child)
        if child:IsA("Tool") then task.defer(refreshInventory) end
    end)
end

connectToolContainer(backpack)
if player.Character then connectToolContainer(player.Character) end
player.CharacterAdded:Connect(function(character)
    task.spawn(disableDefaultBackpack)
    backpack = player:WaitForChild("Backpack")
    connectToolContainer(backpack)
    connectToolContainer(character)
    task.wait(0.3)
    refreshInventory()
end)
player:GetAttributeChangedSignal("StrengthMultiplier"):Connect(function()
    task.defer(refreshInventory)
end)

local healthPulse = Instance.new("UIScale")
healthPulse.Parent = healthWrap
local healthConnections = {}

local function disconnectHealthConnections()
    for _, connection in ipairs(healthConnections) do
        connection:Disconnect()
    end
    table.clear(healthConnections)
end

local function bindHealthBar(character)
    disconnectHealthConnections()
    local humanoid = character:WaitForChild("Humanoid", 10)
    if not humanoid then return end

    local function renderHealth(animated)
        local maximum = math.max(1, humanoid.MaxHealth)
        local current = math.clamp(humanoid.Health, 0, maximum)
        local ratio = current / maximum
        healthText.Text = string.format("%d / %d HP", math.floor(current + 0.5), math.floor(maximum + 0.5))
        if animated then
            TweenService:Create(healthFill, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                Size = UDim2.fromScale(ratio, 1),
            }):Play()
            TweenService:Create(healthPulse, TweenInfo.new(0.07), {Scale = 1.035}):Play()
            task.delay(0.08, function()
                TweenService:Create(healthPulse, TweenInfo.new(0.12), {Scale = 1}):Play()
            end)
        else
            healthFill.Size = UDim2.fromScale(ratio, 1)
        end
    end

    table.insert(healthConnections, humanoid.HealthChanged:Connect(function()
        renderHealth(true)
    end))
    table.insert(healthConnections, humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(function()
        renderHealth(true)
    end))
    renderHealth(false)
end

if player.Character then
    task.spawn(bindHealthBar, player.Character)
end
player.CharacterAdded:Connect(function(character)
    task.spawn(bindHealthBar, character)
end)

local function showDamagePopup(damage, worldPosition, killed)
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local point, onScreen = camera:WorldToViewportPoint(worldPosition + Vector3.new(0, 2.5, 0))
    if not onScreen then return end

    local popup = Instance.new("TextLabel")
    popup.AnchorPoint = Vector2.new(0.5, 0.5)
    popup.Position = UDim2.fromOffset(point.X, point.Y)
    popup.Size = UDim2.fromOffset(150, 54)
    popup.BackgroundTransparency = 1
    popup.Text = killed and ("-" .. tostring(damage) .. "  KO") or ("-" .. tostring(damage))
    popup.Font = Enum.Font.GothamBlack
    popup.TextSize = killed and 30 or 25
    popup.TextColor3 = killed and COLORS.gold or Color3.fromRGB(255, 91, 91)
    popup.TextStrokeColor3 = COLORS.ink
    popup.TextStrokeTransparency = 0
    popup.ZIndex = 180
    popup.Parent = gui

    local popupScale = Instance.new("UIScale")
    popupScale.Scale = 0.45
    popupScale.Parent = popup
    TweenService:Create(popupScale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
    TweenService:Create(popup, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Position = UDim2.fromOffset(point.X, point.Y - 72),
        TextTransparency = 1,
        TextStrokeTransparency = 1,
    }):Play()
    task.delay(0.7, function() popup:Destroy() end)
end

hitConfirmRemote.OnClientEvent:Connect(showDamagePopup)

local rewardColors = {
    Color3.fromRGB(255, 87, 98),
    Color3.fromRGB(255, 198, 45),
    Color3.fromRGB(75, 238, 119),
    Color3.fromRGB(54, 207, 255),
    Color3.fromRGB(177, 94, 255),
}

local function spawnLevelOrbs(worldPosition, levelCount)
    local random = Random.new(math.floor(os.clock() * 100000))
    local count = math.clamp(10 + levelCount * 4, 10, 24)
    for index = 1, count do
        local orb = Instance.new("Part")
        orb.Name = "LevelUpOrb"
        orb.Shape = Enum.PartType.Ball
        local size = random:NextNumber(0.32, 0.62)
        orb.Size = Vector3.new(size, size, size)
        orb.Material = Enum.Material.Neon
        orb.Color = rewardColors[((index - 1) % #rewardColors) + 1]
        orb.Anchored = true
        orb.CanCollide = false
        orb.CanTouch = false
        orb.CanQuery = false
        orb.CastShadow = false
        orb.Position = worldPosition
        orb.Parent = Workspace

        local spread = Vector3.new(
            random:NextNumber(-4.8, 4.8),
            random:NextNumber(2.2, 6.5),
            random:NextNumber(-4.8, 4.8)
        )
        local burst = TweenService:Create(orb, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = worldPosition + spread,
        })
        burst:Play()
        burst.Completed:Once(function()
            local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            local target = root and (root.Position + Vector3.new(0, 2, 0)) or (worldPosition + Vector3.new(0, 4, 0))
            local collect = TweenService:Create(orb, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
                Position = target,
                Size = Vector3.new(0.08, 0.08, 0.08),
                Transparency = 1,
            })
            collect:Play()
            collect.Completed:Once(function() orb:Destroy() end)
        end)
    end
end

local rewardSequence = 0
local function showCurrencyReward(kind, amount, order)
    if amount <= 0 then return end
    rewardSequence += 1
    local token = rewardSequence
    local isGem = kind == "Gems"

    local sound = Instance.new("Sound")
    sound.Name = kind .. "PickupSound"
    sound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
    sound.Volume = isGem and 0.62 or 0.52
    sound.PlaybackSpeed = isGem and 1.28 or 1.02
    sound.Parent = SoundService
    sound:Play()
    task.delay(3, function() if sound then sound:Destroy() end end)

    local frame = Instance.new("Frame")
    frame.Name = kind .. "Reward"
    frame.AnchorPoint = Vector2.new(0.5, 0)
    frame.Position = UDim2.new(0.5, isGem and 92 or -92, 0, 126 + order * 4)
    frame.Size = UDim2.fromOffset(160, 72)
    frame.BackgroundTransparency = 1
    frame.ZIndex = 260
    frame.Parent = rewardEffectsGui

    local icon = Instance.new("ImageLabel")
    icon.BackgroundTransparency = 1
    icon.Position = UDim2.fromOffset(0, 0)
    icon.Size = UDim2.fromOffset(72, 72)
    icon.Image = isGem and "rbxasset://textures/ui/RobloxCodex/gem-icon.png" or "rbxasset://textures/ui/RobloxCodex/coin-icon.png"
    icon.ScaleType = Enum.ScaleType.Fit
    icon.ZIndex = 263
    icon.Parent = frame
    local rewardText = label(frame, "+" .. tostring(amount), UDim2.new(1, -70, 1, 0), UDim2.fromOffset(68, 0), 29, isGem and COLORS.cyan or COLORS.gold, Enum.TextXAlignment.Left, 263)
    rewardText.TextStrokeTransparency = 0

    local scale = Instance.new("UIScale")
    scale.Scale = 0.25
    scale.Parent = frame
    TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
    TweenService:Create(frame, TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Position = frame.Position - UDim2.fromOffset(0, 28),
    }):Play()
    task.delay(1.35, function()
        if not frame.Parent or token > rewardSequence then return end
        TweenService:Create(frame, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Position = frame.Position - UDim2.fromOffset(0, 34),
        }):Play()
        TweenService:Create(icon, TweenInfo.new(0.2), {ImageTransparency = 1}):Play()
        TweenService:Create(rewardText, TweenInfo.new(0.2), {TextTransparency = 1, TextStrokeTransparency = 1}):Play()
        TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.65}):Play()
        task.delay(0.24, function() if frame then frame:Destroy() end end)
    end)
end

rewardDropRemote.OnClientEvent:Connect(function(worldPosition, reward)
    if typeof(worldPosition) ~= "Vector3" or type(reward) ~= "table" then return end
    local coins = math.max(0, math.floor(tonumber(reward.Coins) or 0))
    local gems = math.max(0, math.floor(tonumber(reward.Gems) or 0))
    local levels = math.max(0, math.floor(tonumber(reward.Levels) or 0))
    showCurrencyReward("Coins", coins, 0)
    if gems > 0 then
        task.delay(0.12, function() showCurrencyReward("Gems", gems, 1) end)
    end
    if levels > 0 then
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local origin = root and (root.Position + Vector3.new(0, 2.2, 0)) or worldPosition
        spawnLevelOrbs(origin, levels)
    end
end)

local boundMobHealth = setmetatable({}, {__mode = "k"})
local function bindMobHealth(model)
    if boundMobHealth[model] or not model:IsA("Model") then return end
    local root = model:FindFirstChild("HumanoidRootPart")
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid then
        task.delay(0.2, function() if model.Parent then bindMobHealth(model) end end)
        return
    end
    boundMobHealth[model] = true

    local existing = root:FindFirstChild("ClientMobHealthGui")
    if existing then existing:Destroy() end
    local boxCFrame, boxSize = model:GetBoundingBox()
    local heightOffset = math.max(4.5, boxCFrame.Position.Y + boxSize.Y * 0.5 - root.Position.Y + 1.25)
    local isBoss = model:GetAttribute("IsBoss") == true
    local level = math.max(1, tonumber(model:GetAttribute("MobLevel")) or 1)
    local displayName = tostring(model:GetAttribute("DisplayName") or model.Name)

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "ClientMobHealthGui"
    billboard.Adornee = root
    billboard.AlwaysOnTop = false
    billboard.MaxDistance = isBoss and 78 or 58
    billboard.Size = UDim2.fromOffset(isBoss and 320 or 260, isBoss and 78 or 68)
    billboard.StudsOffsetWorldSpace = Vector3.new(0, heightOffset, 0)
    billboard.Parent = root

    local title = label(billboard, (isBoss and "BOSS  " or "") .. "LVL " .. level .. "  " .. displayName, UDim2.new(1, 0, 0.45, 0), nil, isBoss and 21 or 18, isBoss and COLORS.gold or COLORS.white, nil, 4)
    title.TextStrokeTransparency = 0
    title.TextScaled = true
    local titleLimit = Instance.new("UITextSizeConstraint")
    titleLimit.MinTextSize = 8
    titleLimit.MaxTextSize = isBoss and 21 or 18
    titleLimit.Parent = title

    local back = Instance.new("Frame")
    back.Position = UDim2.new(0.04, 0, 0.49, 0)
    back.Size = UDim2.new(0.92, 0, 0.38, 0)
    back.BackgroundColor3 = Color3.fromRGB(25, 31, 47)
    back.ClipsDescendants = true
    back.ZIndex = 2
    back.Parent = billboard
    corner(back, 10)
    stroke(back, COLORS.ink, 4)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.fromScale(1, 1)
    fill.BackgroundColor3 = COLORS.white
    fill.ZIndex = 3
    fill.Parent = back
    corner(fill, 8)
    gradient(fill, isBoss and Color3.fromRGB(255, 195, 48) or Color3.fromRGB(101, 255, 105), isBoss and Color3.fromRGB(239, 73, 31) or Color3.fromRGB(17, 174, 68))
    local hpText = label(back, "", UDim2.fromScale(1, 1), nil, 14, COLORS.white, nil, 5)
    hpText.TextStrokeTransparency = 0
    hpText.TextScaled = true
    local hpLimit = Instance.new("UITextSizeConstraint")
    hpLimit.MinTextSize = 7
    hpLimit.MaxTextSize = 14
    hpLimit.Parent = hpText

    local function renderMobHealth()
        if not fill.Parent then return end
        local ratio = math.clamp(humanoid.Health / math.max(1, humanoid.MaxHealth), 0, 1)
        hpText.Text = string.format("%d / %d HP", math.max(0, math.ceil(humanoid.Health)), math.ceil(humanoid.MaxHealth))
        TweenService:Create(fill, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = UDim2.fromScale(ratio, 1),
        }):Play()
    end
    humanoid.HealthChanged:Connect(renderMobHealth)
    renderMobHealth()

    local visibilityRay = RaycastParams.new()
    visibilityRay.FilterType = Enum.RaycastFilterType.Exclude
    local distanceConnection
    distanceConnection = RunService.RenderStepped:Connect(function()
        if not model.Parent or not billboard.Parent then
            distanceConnection:Disconnect()
            return
        end
        local camera = Workspace.CurrentCamera
        if not camera then return end
        local distance = (camera.CFrame.Position - root.Position).Magnitude
        local maxDistance = billboard.MaxDistance
        visibilityRay.FilterDescendantsInstances = player.Character and {player.Character} or {}
        local obstruction = Workspace:Raycast(camera.CFrame.Position, root.Position - camera.CFrame.Position, visibilityRay)
        local hasLineOfSight = not obstruction or obstruction.Instance:IsDescendantOf(model)
        billboard.Enabled = distance <= maxDistance and hasLineOfSight
        if not billboard.Enabled then return end
        local ratio = math.clamp((distance - 10) / math.max(1, maxDistance - 10), 0, 1)
        local closeWidth, closeHeight = isBoss and 320 or 260, isBoss and 78 or 68
        local farWidth, farHeight = isBoss and 168 or 126, isBoss and 46 or 39
        billboard.Size = UDim2.fromOffset(
            math.floor(closeWidth + (farWidth - closeWidth) * ratio),
            math.floor(closeHeight + (farHeight - closeHeight) * ratio)
        )
    end)
end

for _, mob in ipairs(CollectionService:GetTagged("CodexMob")) do task.defer(bindMobHealth, mob) end
CollectionService:GetInstanceAddedSignal("CodexMob"):Connect(function(mob)
    task.defer(bindMobHealth, mob)
end)

if mobAttackRemote then
    mobAttackRemote.OnClientEvent:Connect(function(damage)
        local flash = Instance.new("Frame")
        flash.Size = UDim2.fromScale(1, 1)
        flash.BackgroundColor3 = Color3.fromRGB(255, 39, 61)
        flash.BackgroundTransparency = 0.82
        flash.BorderSizePixel = 0
        flash.ZIndex = 245
        flash.Parent = rewardEffectsGui
        TweenService:Create(flash, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 1}):Play()
        task.delay(0.32, function() flash:Destroy() end)
        local hitSound = Instance.new("Sound")
        hitSound.SoundId = "rbxasset://sounds/impact_water.mp3"
        hitSound.Volume = 0.45
        hitSound.PlaybackSpeed = 0.72
        hitSound.Parent = SoundService
        hitSound:Play()
        task.delay(2, function() hitSound:Destroy() end)
    end)
end

local progression = player:WaitForChild("ProgressionData", 20)
local levelUpRemote = progressionRemotes:WaitForChild("LevelUp")
local debugAwardRemote = progressionRemotes:WaitForChild("DebugAwardXP")

local levelValue = progression and progression:WaitForChild("Level")
local xpValue = progression and progression:WaitForChild("XP")
local neededValue = progression and progression:WaitForChild("XPNeeded")

local xpPulse = Instance.new("UIScale")
xpPulse.Parent = xpWrap

local function renderXP(animated)
    if not progression then return end
    local needed = math.max(1, neededValue.Value)
    local ratio = math.clamp(xpValue.Value / needed, 0, 1)
    levelText.Text = tostring(levelValue.Value)
    xpText.Text = string.format("%d / %d XP", xpValue.Value, needed)
    if animated then
        TweenService:Create(xpFill, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = UDim2.fromScale(ratio, 1)}):Play()
        TweenService:Create(xpPulse, TweenInfo.new(0.08), {Scale = 1.035}):Play()
        task.delay(0.09, function()
            TweenService:Create(xpPulse, TweenInfo.new(0.12), {Scale = 1}):Play()
        end)
    else
        xpFill.Size = UDim2.fromScale(ratio, 1)
    end
end

local function showLevelUp(newLevel, gemsReward)
    local toast = Instance.new("Frame")
    toast.AnchorPoint = Vector2.new(0.5, 0.5)
    toast.Position = UDim2.fromScale(0.5, 0.34)
    toast.Size = UDim2.fromOffset(400, 118)
    toast.BackgroundColor3 = COLORS.purple
    toast.ZIndex = 150
    toast.Parent = rewardEffectsGui
    corner(toast, 20)
    stroke(toast, COLORS.ink, 5)
    gradient(toast, Color3.fromRGB(192, 94, 255), Color3.fromRGB(65, 69, 235))
    label(toast, "LEVEL " .. tostring(newLevel), UDim2.new(1, -24, 0, 64), UDim2.fromOffset(12, 5), 31, COLORS.white, nil, 152)
    label(toast, "+" .. tostring(gemsReward) .. " GEMS", UDim2.new(1, -24, 0, 36), UDim2.fromOffset(12, 66), 20, COLORS.gold, nil, 152)

    local toastScale = Instance.new("UIScale")
    toastScale.Scale = 0.25
    toastScale.Parent = toast
    TweenService:Create(toastScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()

    local random = Random.new(newLevel * 97)
    for index = 1, 16 do
        local particle = Instance.new("Frame")
        particle.AnchorPoint = Vector2.new(0.5, 0.5)
        particle.Position = UDim2.fromScale(0.5, 0.5)
        particle.Size = UDim2.fromOffset(9, 9)
        particle.Rotation = random:NextNumber(0, 180)
        particle.BackgroundColor3 = index % 2 == 0 and COLORS.gold or COLORS.cyan
        particle.ZIndex = 149
        particle.Parent = rewardEffectsGui
        corner(particle, 3)
        local x = random:NextNumber(-260, 260)
        local y = random:NextNumber(-170, 120)
        TweenService:Create(particle, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = UDim2.new(0.5, x, 0.34, y),
            Rotation = particle.Rotation + random:NextNumber(120, 360),
            BackgroundTransparency = 1,
        }):Play()
        task.delay(0.85, function() particle:Destroy() end)
    end

    task.delay(1.65, function()
        TweenService:Create(toastScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0.2}):Play()
        task.delay(0.2, function() toast:Destroy() end)
    end)
end

if progression then
    xpValue.Changed:Connect(function() renderXP(true) end)
    neededValue.Changed:Connect(function() renderXP(true) end)
    levelValue.Changed:Connect(function() renderXP(true) end)
end
levelUpRemote.OnClientEvent:Connect(function()
    renderXP(true)
end)

local keySlots = {
    [Enum.KeyCode.One] = 1,
    [Enum.KeyCode.Two] = 2,
    [Enum.KeyCode.Three] = 3,
    [Enum.KeyCode.Four] = 4,
    [Enum.KeyCode.Five] = 5,
    [Enum.KeyCode.Six] = 6,
    [Enum.KeyCode.Seven] = 7,
}

local DASH_COOLDOWN = 1.15
local lastLocalDodge = -DASH_COOLDOWN
local sprinting = false

local function setSprint(active)
    if sprinting == active then return end
    sprinting = active
    if sprintRemote then
        sprintRemote:FireServer(active)
    end
end

local function applyDashImpulse(root, direction)
    local flat = Vector3.new(direction.X, 0, direction.Z)
    if flat.Magnitude < 0.1 then flat = root.CFrame.LookVector end
    flat = flat.Unit
    root.AssemblyLinearVelocity = Vector3.new(flat.X * 64, math.max(root.AssemblyLinearVelocity.Y, 4), flat.Z * 64)
    local attachment = Instance.new("Attachment")
    attachment.Name = "LocalDashAttachment"
    attachment.Parent = root
    local force = Instance.new("LinearVelocity")
    force.Name = "LocalDashImpulse"
    force.Attachment0 = attachment
    force.RelativeTo = Enum.ActuatorRelativeTo.World
    force.MaxForce = 65000
    force.VectorVelocity = Vector3.new(flat.X * 68, 4, flat.Z * 68)
    force.Parent = root
    task.delay(0.16, function()
        if force.Parent then force:Destroy() end
        if attachment.Parent then attachment:Destroy() end
    end)
end

local function performDash()
    local elapsed = os.clock() - lastLocalDodge
    if elapsed < DASH_COOLDOWN then return end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root or humanoid.Health <= 0 then return end
    lastLocalDodge = os.clock()
    local direction = humanoid.MoveDirection
    if direction.Magnitude < 0.1 then direction = root.CFrame.LookVector end
    local flatDirection = Vector3.new(direction.X, 0, direction.Z).Unit
    applyDashImpulse(root, flatDirection)
    if dodgeRemote then
        dodgeRemote:FireServer(flatDirection)
    end
    local dodgeSound = Instance.new("Sound")
    dodgeSound.SoundId = "rbxasset://sounds/swoosh.wav"
    dodgeSound.Volume = 0.36
    dodgeSound.PlaybackSpeed = 1.25
    dodgeSound.Parent = SoundService
    dodgeSound:Play()
    task.delay(2, function() dodgeSound:Destroy() end)
end

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
        setSprint(true)
        return
    end
    if input.KeyCode == Enum.KeyCode.Q then
        performDash()
        return
    end
    if input.KeyCode == Enum.KeyCode.K and RunService:IsStudio() then
        debugAwardRemote:FireServer()
        return
    end
    local index = keySlots[input.KeyCode]
    if index then
        local tools = collectTools()
        if tools[index] then equipTool(tools[index]) end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
        setSprint(false)
    end
end)

player.CharacterAdded:Connect(function()
    sprinting = false
end)

local function updateResponsiveScale()
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    local unifiedScale = math.clamp(math.min(viewport.X / 1280, viewport.Y / 720), 0.72, 1.05)
    hudScale.Scale = unifiedScale
    panelScale.Scale = unifiedScale
end

local cameraConnection
local function bindCamera()
    if cameraConnection then cameraConnection:Disconnect() end
    local camera = Workspace.CurrentCamera
    if camera then
        cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveScale)
    end
    updateResponsiveScale()
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
bindCamera()

refreshInventory()
renderXP(false)
print("Custom inventory and animated XP HUD loaded")
