local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

for _, child in ipairs(playerGui:GetChildren()) do
    if child:IsA("ScreenGui") and child.Name ~= "Chat" then
        child:Destroy()
    end
end

local COLORS = {
    ink = Color3.fromRGB(21, 24, 35),
    white = Color3.fromRGB(255, 255, 255),
    greenTop = Color3.fromRGB(107, 255, 46),
    greenBottom = Color3.fromRGB(20, 177, 18),
    redTop = Color3.fromRGB(255, 78, 77),
    redBottom = Color3.fromRGB(204, 17, 31),
    blueTop = Color3.fromRGB(69, 200, 255),
    blueBottom = Color3.fromRGB(20, 99, 220),
    goldTop = Color3.fromRGB(255, 218, 58),
    goldBottom = Color3.fromRGB(240, 133, 0),
    darkBlue = Color3.fromRGB(16, 66, 132),
    darkRed = Color3.fromRGB(132, 18, 28),
    darkGold = Color3.fromRGB(139, 81, 0),
    softBlue = Color3.fromRGB(58, 144, 240),
    gray = Color3.fromRGB(202, 211, 225),
}

-- Studio-local assets are installed into Roblox Studio's content directory by
-- the bridge setup. Published games should replace these with uploaded IDs.
local IMAGE_ASSETS = {
    Coin = "rbxasset://textures/ui/RobloxCodex/coin-icon.png",
    Gem = "rbxasset://textures/ui/RobloxCodex/gem-icon.png",
    Shop = "rbxasset://textures/ui/RobloxCodex/shop-icon.png",
    Settings = "rbxasset://textures/ui/RobloxCodex/settings-icon.png",
    Upgrades = "rbxasset://textures/ui/RobloxCodex/upgrades-icon.png",
    Bag = "rbxasset://textures/ui/RobloxCodex/bag-icon.png",
    Close = "rbxasset://textures/ui/RobloxCodex/close-button.png",
    NavGreen = "rbxasset://textures/ui/RobloxCodex/nav-button-green-matched.png",
    NavRed = "rbxasset://textures/ui/RobloxCodex/nav-button-red-matched.png",
    NavBlue = "rbxasset://textures/ui/RobloxCodex/nav-button-blue-matched.png",
    NavGold = "rbxasset://textures/ui/RobloxCodex/nav-button-gold-matched.png",
    CurrencyCoins = "rbxasset://textures/ui/RobloxCodex/currency-bar-coins-v2.png",
    CurrencyGems = "rbxasset://textures/ui/RobloxCodex/currency-bar-gems-v2.png",
    PanelGold = "rbxasset://textures/ui/RobloxCodex/panel-gold.png",
    PanelRed = "rbxasset://textures/ui/RobloxCodex/panel-red.png",
    PanelBlue = "rbxasset://textures/ui/RobloxCodex/panel-blue.png",
}

local gui = Instance.new("ScreenGui")
gui.Name = "GlossySimulatorGuiBaseline"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 200
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui
pcall(function()
    gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)

local root = Instance.new("Frame")
root.Name = "Root"
root.BackgroundTransparency = 1
root.Size = UDim2.fromScale(1, 1)
root.Parent = gui

local responsiveScales = {}
local cameraConnection

local function registerScale(parent, mode)
    local value = Instance.new("UIScale")
    value.Parent = parent
    responsiveScales[value] = mode or "hud"
    return value
end

local function updateScale()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local view = camera.ViewportSize
    local hudScale = math.clamp(math.min(view.X / 1366, view.Y / 768), 0.60, 1.08)
    local modalScale = math.clamp(math.min(view.X / 1000, view.Y / 720), 0.68, 1.0)
    for scaleObject, mode in pairs(responsiveScales) do
        scaleObject.Scale = mode == "modal" and modalScale or hudScale
    end
end

local function bindCamera()
    if cameraConnection then cameraConnection:Disconnect() end
    local camera = workspace.CurrentCamera
    if camera then
        cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
    end
    updateScale()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
bindCamera()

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

local function gradient(parent, topColor, bottomColor, rotation)
    -- UIGradient multiplies the object's base color. White keeps the authored
    -- colors bright instead of applying a second dark color pass.
    parent.BackgroundColor3 = COLORS.white
    local value = Instance.new("UIGradient")
    value.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, topColor:Lerp(COLORS.white, 0.22)),
        ColorSequenceKeypoint.new(0.12, topColor),
        ColorSequenceKeypoint.new(0.72, topColor:Lerp(bottomColor, 0.38)),
        ColorSequenceKeypoint.new(1, bottomColor),
    })
    value.Rotation = rotation or 90
    value.Parent = parent
    return value
end

local function padding(parent, amount)
    local value = Instance.new("UIPadding")
    value.PaddingLeft = UDim.new(0, amount)
    value.PaddingRight = UDim.new(0, amount)
    value.PaddingTop = UDim.new(0, amount)
    value.PaddingBottom = UDim.new(0, amount)
    value.Parent = parent
    return value
end

local function imageAsset(parent, assetId, position, size, zIndex)
    if not assetId or assetId == "" then return nil end
    local image = Instance.new("ImageLabel")
    image.BackgroundTransparency = 1
    image.Image = assetId:find("://") and assetId or ("rbxassetid://" .. assetId)
    image.Position = position
    image.Size = size
    image.ScaleType = Enum.ScaleType.Fit
    image.ZIndex = zIndex or parent.ZIndex + 3
    image.Parent = parent
    return image
end

local function textLabel(parent, value, size, position, textSize, color, alignment)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Text = value
    label.Size = size
    label.Position = position or UDim2.new()
    label.Font = Enum.Font.GothamBlack
    label.TextSize = textSize or 18
    label.TextColor3 = color or COLORS.white
    label.TextStrokeColor3 = Color3.fromRGB(5, 12, 26)
    label.TextStrokeTransparency = 0
    label.TextXAlignment = alignment or Enum.TextXAlignment.Center
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.TextWrapped = true
    label.ZIndex = parent.ZIndex + 4
    label.Parent = parent
    local outline = Instance.new("UIStroke")
    outline.Color = Color3.fromRGB(5, 12, 26)
    outline.Thickness = math.clamp((textSize or 18) / 15, 1, 2.2)
    if label.TextColor3.R < 0.3 and label.TextColor3.G < 0.3 and label.TextColor3.B < 0.3 then
        label.TextStrokeTransparency = 1
        outline.Transparency = 1
    end
    outline.Parent = label
    return label
end

local function gloss(parent, radius)
    return nil
end

local function depthRim(parent)
    local highlight = Instance.new("Frame")
    highlight.Name = "TopBevel"
    highlight.Position = UDim2.fromOffset(9, 6)
    highlight.Size = UDim2.new(1, -18, 0, 4)
    highlight.BackgroundColor3 = COLORS.white
    highlight.BackgroundTransparency = 0.48
    highlight.BorderSizePixel = 0
    highlight.ZIndex = parent.ZIndex + 1
    highlight.Parent = parent
    corner(highlight, 4)

    local lowerRim = Instance.new("Frame")
    lowerRim.Name = "BottomBevel"
    lowerRim.Position = UDim2.new(0, 9, 1, -9)
    lowerRim.Size = UDim2.new(1, -18, 0, 4)
    lowerRim.BackgroundColor3 = COLORS.ink
    lowerRim.BackgroundTransparency = 0.72
    lowerRim.BorderSizePixel = 0
    lowerRim.ZIndex = parent.ZIndex + 1
    lowerRim.Parent = parent
    corner(lowerRim, 4)
end

local function shadow(parent, offset, radius)
    -- A child-sized shadow renders over its own parent in Roblox. Depth is
    -- provided by bevels instead, without covering the control with a dark veil.
    return nil
end

local function coinIcon(parent, position, size)
    local generated = imageAsset(parent, IMAGE_ASSETS.Coin, position, UDim2.fromOffset(size, size), parent.ZIndex + 3)
    if generated then return generated end
    local icon = Instance.new("Frame")
    icon.Name = "CoinIcon"
    icon.Position = position
    icon.Size = UDim2.fromOffset(size, size)
    icon.BackgroundColor3 = COLORS.goldTop
    icon.ZIndex = parent.ZIndex + 3
    icon.Parent = parent
    corner(icon, size)
    stroke(icon, COLORS.darkGold, 4)
    gradient(icon, Color3.fromRGB(255, 244, 94), Color3.fromRGB(255, 153, 0))
    local inner = Instance.new("Frame")
    inner.Size = UDim2.new(1, -14, 1, -14)
    inner.Position = UDim2.fromOffset(7, 7)
    inner.BackgroundTransparency = 1
    inner.Parent = icon
    corner(inner, size)
    stroke(inner, Color3.fromRGB(255, 228, 79), 3)
    textLabel(icon, "C", UDim2.fromScale(1, 1), nil, math.floor(size * 0.46), COLORS.white)
    return icon
end

local function gemIcon(parent, position, size)
    local generated = imageAsset(parent, IMAGE_ASSETS.Gem, position, UDim2.fromOffset(size, size), parent.ZIndex + 3)
    if generated then return generated end
    local wrap = Instance.new("Frame")
    wrap.Name = "GemIcon"
    wrap.BackgroundTransparency = 1
    wrap.Position = position
    wrap.Size = UDim2.fromOffset(size, size)
    wrap.ZIndex = parent.ZIndex + 3
    wrap.Parent = parent
    local gem = Instance.new("Frame")
    gem.AnchorPoint = Vector2.new(0.5, 0.5)
    gem.Position = UDim2.fromScale(0.5, 0.5)
    gem.Size = UDim2.fromOffset(math.floor(size * 0.68), math.floor(size * 0.68))
    gem.Rotation = 45
    gem.BackgroundColor3 = Color3.fromRGB(16, 223, 255)
    gem.Parent = wrap
    corner(gem, math.floor(size * 0.12))
    stroke(gem, Color3.fromRGB(0, 80, 168), 4)
    gradient(gem, Color3.fromRGB(133, 255, 255), Color3.fromRGB(0, 129, 255))
    local shine = Instance.new("Frame")
    shine.Size = UDim2.new(0.48, 0, 0.2, 0)
    shine.Position = UDim2.new(0.12, 0, 0.12, 0)
    shine.BackgroundColor3 = COLORS.white
    shine.BackgroundTransparency = 0.15
    shine.Parent = gem
    corner(shine, 8)
    return wrap
end

local function navIcon(parent, kind)
    local assetId = kind == "SHOP" and IMAGE_ASSETS.Shop
        or (kind == "SET" and IMAGE_ASSETS.Settings)
        or (kind == "BAG" and IMAGE_ASSETS.Bag)
        or IMAGE_ASSETS.Upgrades
    local generated = imageAsset(parent, assetId, UDim2.new(0, 12, 0.5, -34), UDim2.fromOffset(68, 68), parent.ZIndex + 3)
    if generated then return generated end
    local wrap = Instance.new("Frame")
    wrap.Name = kind .. "Icon"
    wrap.Position = UDim2.new(0, 14, 0.5, -31)
    wrap.Size = UDim2.fromOffset(62, 62)
    wrap.BackgroundTransparency = 1
    wrap.ZIndex = parent.ZIndex + 3
    wrap.Parent = parent

    if kind == "SHOP" then
        local body = Instance.new("Frame")
        body.Position = UDim2.fromOffset(8, 24)
        body.Size = UDim2.fromOffset(46, 34)
        body.BackgroundColor3 = Color3.fromRGB(255, 191, 39)
        body.ZIndex = wrap.ZIndex
        body.Parent = wrap
        corner(body, 6)
        stroke(body, COLORS.ink, 3)
        local door = Instance.new("Frame")
        door.Position = UDim2.fromOffset(27, 12)
        door.Size = UDim2.fromOffset(12, 22)
        door.BackgroundColor3 = Color3.fromRGB(148, 69, 22)
        door.ZIndex = body.ZIndex + 1
        door.Parent = body
        corner(door, 3)
        local awning = Instance.new("Frame")
        awning.Position = UDim2.fromOffset(3, 10)
        awning.Size = UDim2.fromOffset(56, 18)
        awning.BackgroundColor3 = COLORS.white
        awning.ZIndex = wrap.ZIndex + 2
        awning.Parent = wrap
        corner(awning, 7)
        stroke(awning, COLORS.ink, 3)
        for i = 0, 2 do
            local stripe = Instance.new("Frame")
            stripe.Position = UDim2.fromOffset(5 + i * 18, 2)
            stripe.Size = UDim2.fromOffset(10, 14)
            stripe.BackgroundColor3 = Color3.fromRGB(241, 47, 47)
            stripe.ZIndex = awning.ZIndex + 1
            stripe.Parent = awning
            corner(stripe, 4)
        end
    elseif kind == "SET" then
        for index = 0, 7 do
            local spoke = Instance.new("Frame")
            spoke.AnchorPoint = Vector2.new(0.5, 0.5)
            spoke.Position = UDim2.fromScale(0.5, 0.5)
            spoke.Size = UDim2.fromOffset(13, 55)
            spoke.Rotation = index * 45
            spoke.BackgroundColor3 = COLORS.white
            spoke.ZIndex = wrap.ZIndex
            spoke.Parent = wrap
            corner(spoke, 5)
            stroke(spoke, COLORS.ink, 2)
        end
        local center = Instance.new("Frame")
        center.AnchorPoint = Vector2.new(0.5, 0.5)
        center.Position = UDim2.fromScale(0.5, 0.5)
        center.Size = UDim2.fromOffset(42, 42)
        center.BackgroundColor3 = COLORS.white
        center.ZIndex = wrap.ZIndex + 2
        center.Parent = wrap
        corner(center, 24)
        stroke(center, COLORS.ink, 3)
        local hub = Instance.new("Frame")
        hub.AnchorPoint = Vector2.new(0.5, 0.5)
        hub.Position = UDim2.fromScale(0.5, 0.5)
        hub.Size = UDim2.fromOffset(18, 18)
        hub.BackgroundColor3 = COLORS.redBottom
        hub.ZIndex = center.ZIndex + 1
        hub.Parent = center
        corner(hub, 12)
        stroke(hub, COLORS.ink, 2)
    else
        local platform = Instance.new("Frame")
        platform.Position = UDim2.fromOffset(6, 38)
        platform.Size = UDim2.fromOffset(50, 19)
        platform.BackgroundColor3 = COLORS.blueBottom
        platform.ZIndex = wrap.ZIndex
        platform.Parent = wrap
        corner(platform, 8)
        stroke(platform, COLORS.ink, 3)
        gradient(platform, COLORS.blueTop, COLORS.blueBottom)
        local stem = Instance.new("Frame")
        stem.Position = UDim2.fromOffset(24, 15)
        stem.Size = UDim2.fromOffset(15, 31)
        stem.BackgroundColor3 = COLORS.greenTop
        stem.ZIndex = wrap.ZIndex + 2
        stem.Parent = wrap
        stroke(stem, COLORS.ink, 2)
        gradient(stem, COLORS.greenTop, COLORS.greenBottom)
        local head = Instance.new("TextLabel")
        head.BackgroundTransparency = 1
        head.Position = UDim2.fromOffset(5, -10)
        head.Size = UDim2.fromOffset(54, 43)
        head.Text = "▲"
        head.Font = Enum.Font.GothamBlack
        head.TextSize = 45
        head.TextColor3 = COLORS.greenTop
        head.TextStrokeColor3 = COLORS.ink
        head.TextStrokeTransparency = 0
        head.ZIndex = wrap.ZIndex + 3
        head.Parent = wrap
    end
    return wrap
end

local function glossyButton(parent, name, value, size, position, topColor, bottomColor, iconKind)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Text = ""
    button.Size = size
    button.Position = position
    local navBackground = iconKind == "SHOP" and IMAGE_ASSETS.NavGreen
        or (iconKind == "SET" and IMAGE_ASSETS.NavRed)
        or (iconKind == "UP" and IMAGE_ASSETS.NavBlue)
        or (iconKind == "BAG" and IMAGE_ASSETS.NavGold)
    button.BackgroundColor3 = topColor
    local isCloseButton = iconKind == "X"
    button.BackgroundTransparency = (navBackground or isCloseButton) and 1 or 0
    button.AutoButtonColor = false
    button.ZIndex = parent.ZIndex + 5
    button.Parent = parent
    if isCloseButton then
        imageAsset(button, IMAGE_ASSETS.Close, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), button.ZIndex + 1)
    elseif navBackground then
        local navImage = imageAsset(button, navBackground, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), button.ZIndex)
        navImage.ScaleType = Enum.ScaleType.Stretch
    else
        corner(button, 24)
        shadow(button, 9, 24)
        stroke(button, COLORS.ink, 4)
        gradient(button, topColor, bottomColor)
        gloss(button, 24)
    end

    local iconSpace = 76
    if isCloseButton then
        iconSpace = 0
    elseif iconKind == "coin" then
        coinIcon(button, UDim2.new(0, 15, 0.5, -27), 54)
    elseif iconKind == "gem" then
        gemIcon(button, UDim2.new(0, 13, 0.5, -28), 56)
    else
        navIcon(button, iconKind or "UP")
    end
    if not isCloseButton then
        textLabel(button, value, UDim2.new(1, -iconSpace - 12, 1, 0), UDim2.new(0, iconSpace, 0, 0), 27, COLORS.white, Enum.TextXAlignment.Left)
    end

    local originalSize = size
    local originalPosition = position
    button.MouseEnter:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.1), {
            Size = originalSize + UDim2.fromOffset(8, 6),
            Position = originalPosition - UDim2.fromOffset(4, 3),
        }):Play()
    end)
    button.MouseLeave:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.1), {Size = originalSize, Position = originalPosition}):Play()
    end)
    button.MouseButton1Down:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.05), {Size = originalSize - UDim2.fromOffset(4, 3)}):Play()
    end)
    button.MouseButton1Up:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.08), {Size = originalSize, Position = originalPosition}):Play()
    end)
    return button
end

local nav = Instance.new("Frame")
nav.Name = "Navigation"
nav.AnchorPoint = Vector2.new(0, 0.5)
nav.Position = UDim2.new(0, 34, 0.5, 0)
nav.Size = UDim2.fromOffset(360, 468)
nav.BackgroundTransparency = 1
nav.Parent = root
registerScale(nav, "hud")

local shopButton = glossyButton(nav, "ShopButton", "SHOP", UDim2.fromOffset(330, 94), UDim2.fromOffset(0, 0), COLORS.greenTop, COLORS.greenBottom, "SHOP")
local settingsButton = glossyButton(nav, "SettingsButton", "SETTINGS", UDim2.fromOffset(330, 94), UDim2.fromOffset(0, 118), COLORS.redTop, COLORS.redBottom, "SET")
local upgradesButton = glossyButton(nav, "UpgradesButton", "UPGRADES", UDim2.fromOffset(330, 94), UDim2.fromOffset(0, 236), COLORS.blueTop, COLORS.blueBottom, "UP")
local bagButton = glossyButton(nav, "BagButton", "BAG", UDim2.fromOffset(330, 94), UDim2.fromOffset(0, 354), COLORS.goldTop, COLORS.goldBottom, "BAG")

local counters = Instance.new("Frame")
counters.Name = "CurrencyCounters"
counters.AnchorPoint = Vector2.new(0.5, 0)
counters.Position = UDim2.new(0.5, 0, 0, 34)
counters.Size = UDim2.fromOffset(780, 78)
counters.BackgroundTransparency = 1
counters.Parent = root
registerScale(counters, "hud")

local function currencyBar(name, x, topColor, bottomColor, iconType)
    local bar = Instance.new("Frame")
    bar.Name = name .. "Bar"
    bar.Position = UDim2.fromOffset(x, 6)
    bar.Size = UDim2.fromOffset(340, 62)
    local barAsset = iconType == "coin" and IMAGE_ASSETS.CurrencyCoins or IMAGE_ASSETS.CurrencyGems
    bar.BackgroundColor3 = topColor
    bar.BackgroundTransparency = barAsset and 1 or 0
    bar.Parent = counters
    if barAsset then
        imageAsset(bar, barAsset, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), bar.ZIndex)
    else
        corner(bar, 15)
        shadow(bar, 7, 15)
        stroke(bar, COLORS.ink, 4)
        gradient(bar, topColor, bottomColor)
        gloss(bar, 15)
    end
    if iconType == "coin" then
        coinIcon(bar, UDim2.fromOffset(-36, -7), 74)
    else
        gemIcon(bar, UDim2.fromOffset(-39, -9), 78)
    end
    return textLabel(bar, "0 " .. name, UDim2.new(1, -52, 1, 0), UDim2.fromOffset(52, 0), 24, COLORS.white, Enum.TextXAlignment.Left)
end

local coinsLabel = currencyBar("Coins", 40, Color3.fromRGB(255, 191, 21), Color3.fromRGB(239, 132, 0), "coin")
local gemsLabel = currencyBar("Gems", 420, COLORS.blueTop, COLORS.blueBottom, "gem")

local dim = Instance.new("TextButton")
dim.Name = "Dim"
dim.Text = ""
dim.Size = UDim2.fromScale(1, 1)
dim.BackgroundColor3 = Color3.fromRGB(4, 8, 18)
dim.BackgroundTransparency = 1
dim.Visible = false
dim.AutoButtonColor = false
dim.ZIndex = 20
dim.Parent = root

local windows = {}
local windowSizes = {}
local activeWindow

local function closeWindows()
    if activeWindow then
        local frame = activeWindow
        local targetSize = windowSizes[frame.Name]
        activeWindow = nil
        TweenService:Create(frame, TweenInfo.new(0.13, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
            Size = targetSize - UDim2.fromOffset(24, 24),
            BackgroundTransparency = 1,
        }):Play()
        task.delay(0.14, function()
            frame.Visible = false
            frame.Size = targetSize
            frame.BackgroundTransparency = 0
        end)
    end
    TweenService:Create(dim, TweenInfo.new(0.15), {BackgroundTransparency = 1}):Play()
    task.delay(0.16, function() if not activeWindow then dim.Visible = false end end)
end

dim.MouseButton1Click:Connect(closeWindows)

local function window(name, title, colorTop, colorBottom, width, height)
    local frame = Instance.new("Frame")
    frame.Name = name
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.Position = UDim2.fromScale(0.5, 0.5)
    frame.Size = UDim2.fromOffset(width, height)
    frame.BackgroundColor3 = colorBottom
    frame.Visible = false
    frame.ZIndex = 30
    frame.Parent = root
    registerScale(frame, "modal")
    corner(frame, 22)
    shadow(frame, 10, 22)
    stroke(frame, COLORS.ink, 5)
    gradient(frame, colorTop, colorBottom)

    local body = Instance.new("Frame")
    body.Name = "Body"
    body.Position = UDim2.fromOffset(16, 72)
    body.Size = UDim2.new(1, -32, 1, -90)
    body.BackgroundColor3 = Color3.fromRGB(239, 246, 255)
    body.ZIndex = 31
    body.Parent = frame
    corner(body, 15)
    stroke(body, COLORS.ink, 4)
    gradient(body, Color3.fromRGB(255, 255, 255), Color3.fromRGB(205, 221, 244))

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.AnchorPoint = Vector2.new(0.5, 0)
    header.Position = UDim2.new(0.5, 0, 0, -12)
    header.Size = UDim2.new(0.7, 0, 0, 76)
    header.BackgroundColor3 = colorTop
    header.ZIndex = 34
    header.Parent = frame
    corner(header, 16)
    stroke(header, COLORS.ink, 4)
    gradient(header, colorTop, colorBottom)
    gloss(header, 16)
    textLabel(header, title, UDim2.fromScale(1, 1), nil, 29, COLORS.white)

    local close = Instance.new("TextButton")
    close.Name = "Close"
    close.Text = ""
    close.AutoButtonColor = false
    close.Size = UDim2.fromOffset(44, 44)
    close.Position = UDim2.new(1, -54, 0, 10)
    close.BackgroundColor3 = COLORS.redTop
    close.ZIndex = 36
    close.Parent = frame
    corner(close, 10)
    stroke(close, Color3.fromRGB(0, 0, 0), 4)
    gradient(close, COLORS.redTop, COLORS.redBottom)
    local closeGlyph = Instance.new("TextLabel")
    closeGlyph.Name = "Glyph"
    closeGlyph.BackgroundTransparency = 1
    closeGlyph.Size = UDim2.fromScale(1, 1)
    closeGlyph.Text = "X"
    closeGlyph.Font = Enum.Font.GothamBlack
    closeGlyph.TextSize = 25
    closeGlyph.TextColor3 = COLORS.white
    closeGlyph.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    closeGlyph.TextStrokeTransparency = 0
    closeGlyph.ZIndex = 38
    closeGlyph.Parent = close
    local closeGlyphOutline = Instance.new("UIStroke")
    closeGlyphOutline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
    closeGlyphOutline.Color = Color3.fromRGB(0, 0, 0)
    closeGlyphOutline.Thickness = 2.4
    closeGlyphOutline.Parent = closeGlyph
    close.MouseButton1Click:Connect(closeWindows)

    windows[name] = {frame = frame, body = body}
    windowSizes[name] = frame.Size
    return frame, body
end

local function openWindow(name)
    if activeWindow then activeWindow.Visible = false end
    local entry = windows[name]
    if not entry then return end
    activeWindow = entry.frame
    dim.Visible = true
    dim.BackgroundTransparency = 1
    dim.BackgroundTransparency = 1
    local target = windowSizes[name]
    entry.frame.Size = target - UDim2.fromOffset(34, 34)
    entry.frame.BackgroundTransparency = 0.2
    entry.frame.Visible = true
    TweenService:Create(entry.frame, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = target,
        BackgroundTransparency = 0,
    }):Play()
end

local function smallAction(parent, value, position, size, topColor, bottomColor)
    local button = Instance.new("TextButton")
    button.Name = value:gsub("%s", "") .. "Button"
    button.Text = value
    button.Position = position
    button.Size = size
    button.BackgroundColor3 = topColor
    button.TextColor3 = COLORS.white
    button.TextStrokeColor3 = COLORS.ink
    button.TextStrokeTransparency = 0
    button.Font = Enum.Font.GothamBlack
    button.TextSize = 15
    button.AutoButtonColor = false
    button.ZIndex = parent.ZIndex + 3
    button.Parent = parent
    corner(button, 9)
    stroke(button, COLORS.ink, 3)
    gradient(button, topColor, bottomColor)
    gloss(button, 9)
    local original = size
    button.MouseEnter:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.08), {Size = original + UDim2.fromOffset(4, 3)}):Play()
    end)
    button.MouseLeave:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.08), {Size = original}):Play()
    end)
    return button
end

local shopFrame, shopBody = window("Shop", "GAMEPASSES & CURRENCY", COLORS.goldTop, COLORS.goldBottom, 620, 470)
local shopList = Instance.new("Frame")
shopList.BackgroundTransparency = 1
shopList.Position = UDim2.fromOffset(16, 18)
shopList.Size = UDim2.new(1, -32, 0, 138)
shopList.ZIndex = 32
shopList.Parent = shopBody
local shopLayout = Instance.new("UIListLayout")
shopLayout.Padding = UDim.new(0, 10)
shopLayout.Parent = shopList
for index, item in ipairs({{"Starter Boost", "149 R$"}, {"Lucky Chef", "299 R$"}}) do
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 58)
    row.BackgroundColor3 = index == 1 and Color3.fromRGB(255, 193, 36) or Color3.fromRGB(67, 180, 245)
    row.ZIndex = 32
    row.Parent = shopList
    corner(row, 10)
    stroke(row, COLORS.ink, 3)
    gloss(row, 10)
    if index == 1 then coinIcon(row, UDim2.fromOffset(8, 7), 44) else gemIcon(row, UDim2.fromOffset(6, 5), 48) end
    textLabel(row, item[1], UDim2.new(0.58, -56, 1, 0), UDim2.fromOffset(60, 0), 17, COLORS.white, Enum.TextXAlignment.Left)
    smallAction(row, item[2], UDim2.new(1, -116, 0, 8), UDim2.fromOffset(106, 42), COLORS.greenTop, COLORS.greenBottom)
end

local productTitle = textLabel(shopBody, "CURRENCY PACKS", UDim2.new(1, -32, 0, 34), UDim2.fromOffset(16, 170), 18, COLORS.ink)
local products = Instance.new("Frame")
products.BackgroundTransparency = 1
products.Position = UDim2.fromOffset(16, 210)
products.Size = UDim2.new(1, -32, 1, -228)
products.ZIndex = 32
products.Parent = shopBody
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0.5, -6, 1, 0)
grid.CellPadding = UDim2.fromOffset(12, 0)
grid.Parent = products
for index, item in ipairs({{"2X COINS", "249 R$", "coin"}, {"+50 GEMS", "349 R$", "gem"}}) do
    local card = Instance.new("Frame")
    card.BackgroundColor3 = index == 1 and Color3.fromRGB(255, 202, 43) or Color3.fromRGB(34, 167, 240)
    card.ZIndex = 32
    card.Parent = products
    corner(card, 13)
    stroke(card, COLORS.ink, 3)
    gradient(card, index == 1 and COLORS.goldTop or COLORS.blueTop, index == 1 and COLORS.goldBottom or COLORS.blueBottom)
    if item[3] == "coin" then coinIcon(card, UDim2.new(0.5, -32, 0, 12), 64) else gemIcon(card, UDim2.new(0.5, -34, 0, 10), 68) end
    textLabel(card, item[1], UDim2.new(1, -16, 0, 34), UDim2.fromOffset(8, 82), 18, COLORS.white)
    smallAction(card, item[2], UDim2.new(0.5, -58, 1, -50), UDim2.fromOffset(116, 38), COLORS.greenTop, COLORS.greenBottom)
end

local upgradeFrame, upgradeBody = window("Upgrades", "UPGRADES", COLORS.blueTop, COLORS.blueBottom, 640, 500)
local upgradeRows = {}
local upgradeList = Instance.new("Frame")
upgradeList.BackgroundTransparency = 1
upgradeList.Position = UDim2.fromOffset(14, 16)
upgradeList.Size = UDim2.new(1, -28, 1, -32)
upgradeList.ZIndex = 32
upgradeList.Parent = upgradeBody
local upgradeLayout = Instance.new("UIListLayout")
upgradeLayout.Padding = UDim.new(0, 9)
upgradeLayout.Parent = upgradeList

local upgradeSpecs = {
    {"WalkSpeed", "WALK SPEED", "gem"},
    {"Strength", "STRENGTH", "gem"},
    {"XPMultiplier", "XP MULTIPLIER", "gem"},
    {"CoinMultiplier", "COIN MULTIPLIER", "gem"},
    {"Health", "MAX HEALTH", "gem"},
}
for index, spec in ipairs(upgradeSpecs) do
    local row = Instance.new("Frame")
    row.Name = spec[1]
    row.LayoutOrder = index
    row.Size = UDim2.new(1, 0, 0, 65)
    row.BackgroundColor3 = Color3.fromRGB(31, 105, 196)
    row.ZIndex = 32
    row.Parent = upgradeList
    corner(row, 10)
    stroke(row, COLORS.ink, 3)
    gradient(row, Color3.fromRGB(65, 158, 245), Color3.fromRGB(19, 73, 156))
    if spec[3] == "coin" then coinIcon(row, UDim2.fromOffset(8, 8), 48) else gemIcon(row, UDim2.fromOffset(5, 6), 52) end
    textLabel(row, spec[2], UDim2.fromOffset(150, 25), UDim2.fromOffset(63, 5), 16, COLORS.white, Enum.TextXAlignment.Left)
    local progressBack = Instance.new("Frame")
    progressBack.Position = UDim2.fromOffset(64, 36)
    progressBack.Size = UDim2.fromOffset(205, 17)
    progressBack.BackgroundColor3 = Color3.fromRGB(10, 37, 78)
    progressBack.ZIndex = 33
    progressBack.Parent = row
    corner(progressBack, 8)
    stroke(progressBack, COLORS.ink, 2)
    local progress = Instance.new("Frame")
    progress.Size = UDim2.new(0, 0, 1, 0)
    progress.BackgroundColor3 = COLORS.greenTop
    progress.ZIndex = 34
    progress.Parent = progressBack
    corner(progress, 8)
    gradient(progress, COLORS.greenTop, COLORS.greenBottom)
    local level = textLabel(row, "LV 0", UDim2.fromOffset(66, 28), UDim2.fromOffset(280, 7), 14, COLORS.white)
    local buy = smallAction(row, "BUY", UDim2.new(1, -170, 0, 10), UDim2.fromOffset(155, 45), COLORS.greenTop, COLORS.greenBottom)
    buy.Text = ""
    local cost = textLabel(buy, "0", UDim2.new(1, -10, 1, 0), UDim2.fromOffset(5, 0), 14, COLORS.white)
    upgradeRows[spec[1]] = {progress = progress, level = level, cost = cost, button = buy, max = 10}
end

local settingsFrame, settingsBody = window("Settings", "SETTINGS", COLORS.redTop, COLORS.redBottom, 560, 480)
local settingValues = {Music = true, Sounds = true, AutoDelete = false, Trading = true}
local settingRows = {}
local settingsList = Instance.new("Frame")
settingsList.BackgroundTransparency = 1
settingsList.Position = UDim2.fromOffset(16, 18)
settingsList.Size = UDim2.new(1, -32, 0, 270)
settingsList.ZIndex = 32
settingsList.Parent = settingsBody
local settingsLayout = Instance.new("UIListLayout")
settingsLayout.Padding = UDim.new(0, 10)
settingsLayout.Parent = settingsList

local function renderToggle(name)
    local entry = settingRows[name]
    local enabled = settingValues[name]
    entry.button.Text = enabled and "ON" or "OFF"
    entry.button.BackgroundColor3 = COLORS.white
    entry.gradient.Color = ColorSequence.new(
        enabled and COLORS.greenTop or COLORS.redTop,
        enabled and COLORS.greenBottom or COLORS.redBottom
    )
end

for _, name in ipairs({"Music", "Sounds", "AutoDelete", "Trading"}) do
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 56)
    row.BackgroundColor3 = Color3.fromRGB(187, 26, 40)
    row.ZIndex = 32
    row.Parent = settingsList
    corner(row, 9)
    stroke(row, COLORS.ink, 3)
    gradient(row, Color3.fromRGB(239, 53, 66), Color3.fromRGB(155, 16, 30))
    textLabel(row, name:gsub("(%u)", " %1"):gsub("^ ", ""), UDim2.new(1, -160, 1, 0), UDim2.fromOffset(18, 0), 17, COLORS.white, Enum.TextXAlignment.Left)
    local toggle = Instance.new("TextButton")
    toggle.Position = UDim2.new(1, -130, 0, 8)
    toggle.Size = UDim2.fromOffset(116, 40)
    toggle.TextColor3 = COLORS.white
    toggle.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    toggle.TextStrokeTransparency = 0
    toggle.Font = Enum.Font.GothamBlack
    toggle.TextSize = 18
    toggle.ZIndex = 34
    toggle.Parent = row
    corner(toggle, 9)
    local toggleTextOutline = Instance.new("UIStroke")
    toggleTextOutline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
    toggleTextOutline.Color = Color3.fromRGB(0, 0, 0)
    toggleTextOutline.Thickness = 1.5
    toggleTextOutline.Parent = toggle
    stroke(toggle, COLORS.ink, 3)
    local toggleGradient = gradient(toggle, COLORS.greenTop, COLORS.greenBottom)
    settingRows[name] = {button = toggle, gradient = toggleGradient}
    toggle.MouseButton1Click:Connect(function()
        settingValues[name] = not settingValues[name]
        renderToggle(name)
    end)
    renderToggle(name)
end

smallAction(settingsBody, "CODES", UDim2.new(0, 28, 1, -82), UDim2.fromOffset(210, 50), COLORS.goldTop, COLORS.goldBottom)
smallAction(settingsBody, "MORE", UDim2.new(1, -238, 1, -82), UDim2.fromOffset(210, 50), COLORS.redTop, COLORS.redBottom)

local bagFrame, bagBody = window("Bag", "BAG", COLORS.goldTop, COLORS.goldBottom, 900, 590)
imageAsset(bagFrame, IMAGE_ASSETS.Bag, UDim2.fromOffset(18, -8), UDim2.fromOffset(82, 82), 38)

local bagLeft = Instance.new("Frame")
bagLeft.Name = "PlayerPanel"
bagLeft.Position = UDim2.fromOffset(16, 16)
bagLeft.Size = UDim2.fromOffset(260, 468)
bagLeft.BackgroundColor3 = Color3.fromRGB(218, 237, 255)
bagLeft.ZIndex = 32
bagLeft.Parent = bagBody
corner(bagLeft, 14)
shadow(bagLeft, 5, 14)
stroke(bagLeft, COLORS.ink, 4)
gradient(bagLeft, Color3.fromRGB(246, 252, 255), Color3.fromRGB(184, 217, 250))

local avatarTitle = Instance.new("Frame")
avatarTitle.Position = UDim2.fromOffset(10, 10)
avatarTitle.Size = UDim2.new(1, -20, 0, 38)
avatarTitle.BackgroundColor3 = COLORS.blueTop
avatarTitle.ZIndex = 33
avatarTitle.Parent = bagLeft
corner(avatarTitle, 9)
stroke(avatarTitle, COLORS.ink, 3)
gradient(avatarTitle, COLORS.blueTop, COLORS.blueBottom)
depthRim(avatarTitle)
textLabel(avatarTitle, "YOUR HERO", UDim2.fromScale(1, 1), nil, 18, COLORS.white)

local avatarViewport = Instance.new("ViewportFrame")
avatarViewport.Name = "PlayerPreview"
avatarViewport.Position = UDim2.fromOffset(12, 58)
avatarViewport.Size = UDim2.new(1, -24, 0, 190)
avatarViewport.BackgroundColor3 = Color3.fromRGB(186, 229, 255)
avatarViewport.Ambient = Color3.fromRGB(185, 195, 220)
avatarViewport.LightColor = COLORS.white
avatarViewport.LightDirection = Vector3.new(-1, -1, -1)
avatarViewport.ZIndex = 33
avatarViewport.Parent = bagLeft
corner(avatarViewport, 12)
stroke(avatarViewport, COLORS.ink, 3)
gradient(avatarViewport, Color3.fromRGB(231, 248, 255), Color3.fromRGB(122, 191, 242))

local statsPanel = Instance.new("Frame")
statsPanel.Name = "Stats"
statsPanel.Position = UDim2.fromOffset(12, 260)
statsPanel.Size = UDim2.new(1, -24, 1, -272)
statsPanel.BackgroundColor3 = COLORS.white
statsPanel.ZIndex = 33
statsPanel.Parent = bagLeft
corner(statsPanel, 12)
stroke(statsPanel, COLORS.ink, 3)

local statsList = Instance.new("UIListLayout")
statsList.Padding = UDim.new(0, 2)
statsList.SortOrder = Enum.SortOrder.LayoutOrder
statsList.Parent = statsPanel

local statsPadding = Instance.new("UIPadding")
statsPadding.PaddingTop = UDim.new(0, 8)
statsPadding.PaddingBottom = UDim.new(0, 8)
statsPadding.PaddingLeft = UDim.new(0, 10)
statsPadding.PaddingRight = UDim.new(0, 10)
statsPadding.Parent = statsPanel

local statLabels = {}
for index, spec in ipairs({
    {"Damage", "DAMAGE DEALT"},
    {"Pet", "PET MULTIPLIER"},
    {"Strength", "DAMAGE MULT."},
    {"XP", "XP MULTIPLIER"},
    {"Coins", "COIN MULT."},
    {"Speed", "WALK SPEED"},
    {"Health", "MAX HEALTH"},
}) do
    local row = Instance.new("Frame")
    row.LayoutOrder = index
    row.Size = UDim2.new(1, 0, 0, 23)
    row.BackgroundColor3 = index % 2 == 0 and Color3.fromRGB(224, 240, 255) or Color3.fromRGB(241, 248, 255)
    row.BackgroundTransparency = 0
    row.ZIndex = 34
    row.Parent = statsPanel
    corner(row, 6)
    local accent = Instance.new("Frame")
    accent.Position = UDim2.fromOffset(0, 4)
    accent.Size = UDim2.fromOffset(4, 15)
    accent.BackgroundColor3 = index == 1 and COLORS.goldTop or COLORS.blueTop
    accent.BorderSizePixel = 0
    accent.ZIndex = 35
    accent.Parent = row
    corner(accent, 3)
    textLabel(row, spec[2], UDim2.new(0.72, -8, 1, 0), UDim2.fromOffset(10, 0), 13, COLORS.ink, Enum.TextXAlignment.Left)
    statLabels[spec[1]] = textLabel(row, "-", UDim2.new(0.28, -6, 1, 0), UDim2.new(0.72, 0, 0, 0), 13, COLORS.blueBottom, Enum.TextXAlignment.Right)
end

local swordsPanel = Instance.new("Frame")
swordsPanel.Name = "SwordsPanel"
swordsPanel.Position = UDim2.fromOffset(292, 16)
swordsPanel.Size = UDim2.new(1, -308, 1, -32)
swordsPanel.BackgroundColor3 = Color3.fromRGB(225, 240, 255)
swordsPanel.ZIndex = 32
swordsPanel.Parent = bagBody
corner(swordsPanel, 14)
shadow(swordsPanel, 5, 14)
stroke(swordsPanel, COLORS.ink, 4)
gradient(swordsPanel, Color3.fromRGB(250, 253, 255), Color3.fromRGB(196, 222, 249))

local swordsTitle = Instance.new("Frame")
swordsTitle.Position = UDim2.fromOffset(12, 10)
swordsTitle.Size = UDim2.new(1, -24, 0, 44)
swordsTitle.BackgroundColor3 = COLORS.blueTop
swordsTitle.ZIndex = 33
swordsTitle.Parent = swordsPanel
corner(swordsTitle, 10)
stroke(swordsTitle, COLORS.ink, 3)
gradient(swordsTitle, COLORS.blueTop, COLORS.blueBottom)
depthRim(swordsTitle)
textLabel(swordsTitle, "YOUR SWORDS", UDim2.new(1, -190, 1, 0), UDim2.fromOffset(0, 0), 20, COLORS.white)

local equipBestButton = Instance.new("TextButton")
equipBestButton.Name = "EquipBest"
equipBestButton.Text = "EQUIP BEST"
equipBestButton.Font = Enum.Font.GothamBlack
equipBestButton.TextSize = 13
equipBestButton.TextColor3 = COLORS.white
equipBestButton.TextStrokeColor3 = COLORS.ink
equipBestButton.TextStrokeTransparency = 0
equipBestButton.AutoButtonColor = false
equipBestButton.Position = UDim2.new(1, -160, 0, 6)
equipBestButton.Size = UDim2.fromOffset(148, 32)
equipBestButton.BackgroundColor3 = COLORS.greenTop
equipBestButton.ZIndex = 38
equipBestButton.Parent = swordsTitle
corner(equipBestButton, 9)
stroke(equipBestButton, COLORS.ink, 3)
gradient(equipBestButton, COLORS.greenTop, COLORS.greenBottom)
depthRim(equipBestButton)

local swordsGrid = Instance.new("ScrollingFrame")
swordsGrid.Name = "Swords"
swordsGrid.Position = UDim2.fromOffset(14, 66)
swordsGrid.Size = UDim2.new(1, -28, 1, -80)
swordsGrid.BackgroundTransparency = 1
swordsGrid.BorderSizePixel = 0
swordsGrid.ScrollBarThickness = 7
swordsGrid.ScrollBarImageColor3 = COLORS.blueBottom
swordsGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
swordsGrid.CanvasSize = UDim2.new()
swordsGrid.ZIndex = 33
swordsGrid.Parent = swordsPanel

local swordsLayout = Instance.new("UIGridLayout")
swordsLayout.CellSize = UDim2.fromOffset(188, 218)
swordsLayout.CellPadding = UDim2.fromOffset(12, 12)
swordsLayout.SortOrder = Enum.SortOrder.LayoutOrder
swordsLayout.Parent = swordsGrid

local rarityColors = {
    Common = Color3.fromRGB(220, 230, 242),
    Uncommon = Color3.fromRGB(81, 235, 111),
    Rare = Color3.fromRGB(78, 174, 255),
    Epic = Color3.fromRGB(190, 91, 255),
    Legendary = Color3.fromRGB(255, 197, 40),
    Mythic = Color3.fromRGB(255, 61, 153),
    Insane = Color3.fromRGB(103, 255, 244),
}

local function renderPlayerPreview()
    for _, child in ipairs(avatarViewport:GetChildren()) do
        if child:IsA("WorldModel") or child:IsA("Camera") then child:Destroy() end
    end
    local character = player.Character
    if not character then return end
    local oldArchivable = character.Archivable
    character.Archivable = true
    local clone = character:Clone()
    character.Archivable = oldArchivable
    for _, descendant in ipairs(clone:GetDescendants()) do
        if descendant:IsA("LuaSourceContainer") or descendant:IsA("Tool") then
            descendant:Destroy()
        elseif descendant:IsA("BasePart") then
            descendant.Anchored = true
            descendant.CanCollide = false
        end
    end
    clone:PivotTo(CFrame.Angles(0, math.rad(-7), 0))
    local world = Instance.new("WorldModel")
    world.Parent = avatarViewport
    clone.Parent = world
    local boxCFrame, boxSize = clone:GetBoundingBox()
    local camera = Instance.new("Camera")
    local distance = math.max(boxSize.X, boxSize.Y, boxSize.Z) * 1.48
    local focus = boxCFrame.Position + Vector3.new(0, boxSize.Y * 0.04, 0)
    camera.CFrame = CFrame.new(focus + Vector3.new(distance * 0.10, 0, -distance), focus)
    camera.FieldOfView = 33
    camera.Parent = avatarViewport
    avatarViewport.CurrentCamera = camera
end

local function renderBagStats()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    statLabels.Damage.Text = tostring(math.floor(tonumber(player:GetAttribute("DamageDealt")) or 0))
    statLabels.Pet.Text = string.format("x%.2f", tonumber(player:GetAttribute("PetMultiplier")) or 1)
    statLabels.Strength.Text = string.format("x%.2f", tonumber(player:GetAttribute("StrengthMultiplier")) or 1)
    statLabels.XP.Text = string.format("x%.2f", tonumber(player:GetAttribute("XPMultiplier")) or 1)
    statLabels.Coins.Text = string.format("x%.2f", tonumber(player:GetAttribute("CoinMultiplier")) or 1)
    statLabels.Speed.Text = tostring(humanoid and math.floor(humanoid.WalkSpeed) or 16)
    statLabels.Health.Text = tostring(humanoid and math.floor(humanoid.MaxHealth) or 100)
end

local function createSwordPreview(parent, tool)
    local handle = tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart", true)
    if not handle then return end
    local viewport = Instance.new("ViewportFrame")
    viewport.BackgroundTransparency = 1
    viewport.Position = UDim2.fromOffset(8, 10)
    viewport.Size = UDim2.new(1, -16, 0, 142)
    viewport.Ambient = Color3.fromRGB(205, 216, 240)
    viewport.LightColor = COLORS.white
    viewport.LightDirection = Vector3.new(-1, -1, -1)
    viewport.ZIndex = parent.ZIndex + 2
    viewport.Parent = parent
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
    model:PivotTo(CFrame.Angles(math.rad(-8), math.rad(28), math.rad(-31)))
    local boxCFrame, boxSize = model:GetBoundingBox()
    local radius = math.max(boxSize.X, boxSize.Y, boxSize.Z)
    local camera = Instance.new("Camera")
    local focus = boxCFrame.Position
    camera.CFrame = CFrame.new(focus + Vector3.new(radius * 0.08, radius * 0.02, radius * 1.62), focus)
    camera.FieldOfView = 27
    camera.Parent = viewport
    viewport.CurrentCamera = camera
end

local function collectBagTools()
    local tools = {}
    local backpack = player:FindFirstChildOfClass("Backpack")
    for _, container in ipairs({backpack, player.Character}) do
        if container then
            for _, child in ipairs(container:GetChildren()) do
                if child:IsA("Tool") then table.insert(tools, child) end
            end
        end
    end
    table.sort(tools, function(first, second) return first.Name < second.Name end)
    return tools
end

local refreshBag

local function effectiveSwordDamage(tool)
    return math.floor(math.max(1, tonumber(tool:GetAttribute("BaseDamage")) or 1) * math.max(1, tonumber(player:GetAttribute("StrengthMultiplier")) or 1))
end

local function equipBagTool(tool)
    local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if not humanoid or not tool then return false end
    if tool.Parent == player.Character then
        humanoid:UnequipTools()
    else
        humanoid:EquipTool(tool)
    end
    task.defer(refreshBag)
    return true
end

local function equipBestSword()
    local bestTool
    local bestDamage = -math.huge
    for _, tool in ipairs(collectBagTools()) do
        local damage = effectiveSwordDamage(tool)
        if damage > bestDamage then
            bestTool = tool
            bestDamage = damage
        end
    end
    if bestTool then
        local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid:UnequipTools() end
        equipBagTool(bestTool)
    end
end

refreshBag = function()
    renderPlayerPreview()
    renderBagStats()
    for _, child in ipairs(swordsGrid:GetChildren()) do
        if child:IsA("GuiObject") then child:Destroy() end
    end
    local tools = collectBagTools()
    if #tools == 0 then
        local empty = textLabel(swordsGrid, "NO SWORDS YET", UDim2.fromOffset(516, 100), nil, 22, COLORS.ink)
        empty.LayoutOrder = 1
        return
    end
    for index, tool in ipairs(tools) do
        local equipped = player.Character and tool.Parent == player.Character
        local rarity = tostring(tool:GetAttribute("Rarity") or "Common")
        local rarityColor = tool:GetAttribute("RarityColor")
        if typeof(rarityColor) ~= "Color3" then rarityColor = rarityColors[rarity] or rarityColors.Common end
        local damage = effectiveSwordDamage(tool)

        local card = Instance.new("TextButton")
        card.Name = tool.Name
        card.Text = ""
        card.LayoutOrder = index
        card.BackgroundColor3 = COLORS.blueTop
        card.AutoButtonColor = false
        card.ZIndex = 34
        card.Parent = swordsGrid
        corner(card, 13)
        shadow(card, 6, 13)
        local cardStroke = stroke(card, equipped and COLORS.goldTop or COLORS.ink, equipped and 5 or 3)
        gradient(card, Color3.fromRGB(74, 184, 250), Color3.fromRGB(22, 82, 180))
        depthRim(card)
        createSwordPreview(card, tool)
        local cleanName = tool.Name:gsub("Kodland2022", ""):gsub("_", " ")
        textLabel(card, cleanName, UDim2.new(1, -12, 0, 25), UDim2.fromOffset(6, 140), 15, COLORS.white)
        textLabel(card, rarity:upper(), UDim2.new(1, -12, 0, 21), UDim2.fromOffset(6, 163), 13, rarityColor)
        local equipLabel = textLabel(card, equipped and "UNEQUIP" or "EQUIP", UDim2.new(1, -16, 0, 29), UDim2.fromOffset(8, 184), 14, COLORS.white)
        equipLabel.BackgroundTransparency = 0
        equipLabel.BackgroundColor3 = COLORS.white
        corner(equipLabel, 7)
        stroke(equipLabel, COLORS.ink, 2)
        gradient(equipLabel, equipped and COLORS.redTop or COLORS.greenTop, equipped and COLORS.redBottom or COLORS.greenBottom)

        local tooltip = Instance.new("Frame")
        tooltip.Name = "Tooltip"
        tooltip.Position = UDim2.fromOffset(9, 72)
        tooltip.Size = UDim2.new(1, -18, 0, 66)
        tooltip.BackgroundColor3 = Color3.fromRGB(8, 18, 38)
        tooltip.BackgroundTransparency = 0.06
        tooltip.Visible = false
        tooltip.ZIndex = 45
        tooltip.Parent = card
        corner(tooltip, 9)
        stroke(tooltip, rarityColor, 3)
        textLabel(tooltip, tostring(damage) .. " DAMAGE", UDim2.new(1, -10, 0, 32), UDim2.fromOffset(5, 3), 15, COLORS.white)
        textLabel(tooltip, rarity:upper(), UDim2.new(1, -10, 0, 25), UDim2.fromOffset(5, 35), 13, rarityColor)
        card.MouseEnter:Connect(function() tooltip.Visible = true end)
        card.MouseLeave:Connect(function() tooltip.Visible = false end)
        card.MouseButton1Click:Connect(function()
            equipBagTool(tool)
            cardStroke.Color = COLORS.goldTop
            task.defer(refreshBag)
        end)
    end
end

equipBestButton.MouseButton1Click:Connect(equipBestSword)

local function connectBagContainer(container)
    if not container then return end
    container.ChildAdded:Connect(function(child)
        if child:IsA("Tool") and bagFrame.Visible then task.defer(refreshBag) end
    end)
    container.ChildRemoved:Connect(function(child)
        if child:IsA("Tool") and bagFrame.Visible then task.defer(refreshBag) end
    end)
end

connectBagContainer(player:FindFirstChildOfClass("Backpack"))
if player.Character then connectBagContainer(player.Character) end
player.CharacterAdded:Connect(function(character)
    connectBagContainer(player:WaitForChild("Backpack"))
    connectBagContainer(character)
    if bagFrame.Visible then task.delay(0.35, refreshBag) end
end)
for _, attribute in ipairs({"DamageDealt", "PetMultiplier", "StrengthMultiplier", "XPMultiplier", "CoinMultiplier"}) do
    player:GetAttributeChangedSignal(attribute):Connect(function()
        if bagFrame.Visible then renderBagStats() end
    end)
end
task.delay(0.75, refreshBag)

shopButton.MouseButton1Click:Connect(function() openWindow("Shop") end)
settingsButton.MouseButton1Click:Connect(function() openWindow("Settings") end)
upgradesButton.MouseButton1Click:Connect(function() openWindow("Upgrades") end)
bagButton.MouseButton1Click:Connect(function()
    refreshBag()
    openWindow("Bag")
end)

local toast = Instance.new("TextLabel")
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 300)
toast.Size = UDim2.fromOffset(360, 54)
toast.BackgroundColor3 = COLORS.redTop
toast.TextColor3 = COLORS.white
toast.Font = Enum.Font.GothamBlack
toast.TextSize = 17
toast.Visible = false
toast.ZIndex = 80
toast.Parent = root
registerScale(toast, "hud")
corner(toast, 13)
stroke(toast, COLORS.ink, 4)

local toastToken = 0
local function showToast(message, good)
    toastToken += 1
    local token = toastToken
    toast.Text = message
    toast.BackgroundColor3 = good and COLORS.greenTop or COLORS.redTop
    toast.Position = UDim2.new(0.5, 0, 0, 285)
    toast.Visible = true
    TweenService:Create(toast, TweenInfo.new(0.14, Enum.EasingStyle.Back), {Position = UDim2.new(0.5, 0, 0, 305)}):Play()
    task.delay(1.6, function()
        if token == toastToken then toast.Visible = false end
    end)
end

local remotes = ReplicatedStorage:WaitForChild("GlossySimulatorGuiRemotes", 15)
local action = remotes and remotes:WaitForChild("Action", 10)
local currentState

local function renderState(state)
    if not state then return end
    currentState = state
    coinsLabel.Text = tostring(state.Coins or 0) .. " Coins"
    gemsLabel.Text = tostring(state.Gems or 0) .. " Gems"
    for name, entry in pairs(upgradeRows) do
        local level = state.Levels and state.Levels[name] or 0
        local cost = state.Costs and state.Costs[name] or 0
        local suffix = " G"
        entry.level.Text = "LV " .. level
        entry.cost.Text = tostring(cost) .. suffix
        TweenService:Create(entry.progress, TweenInfo.new(0.18), {Size = UDim2.new(math.clamp(level / entry.max, 0, 1), 0, 1, 0)}):Play()
        entry.button.Active = level < entry.max
        if level >= entry.max then entry.cost.Text = "MAX" end
    end
end

if action then
    local ok, state = action:InvokeServer("GetState")
    if ok then renderState(state) end
    for name, entry in pairs(upgradeRows) do
        entry.button.MouseButton1Click:Connect(function()
            local success, result = action:InvokeServer("BuyUpgrade", name)
            if success then
                renderState(result)
                showToast(name .. " upgraded!", true)
            else
                showToast(tostring(result), false)
            end
        end)
    end
end

local stats = player:WaitForChild("leaderstats", 10)
if stats then
    local coins = stats:FindFirstChild("Coins")
    local gems = stats:FindFirstChild("Gems")
    if coins then coins.Changed:Connect(function() coinsLabel.Text = coins.Value .. " Coins" end) end
    if gems then gems.Changed:Connect(function() gemsLabel.Text = gems.Value .. " Gems" end) end
end

print("Glossy simulator GUI baseline loaded")
updateScale()
