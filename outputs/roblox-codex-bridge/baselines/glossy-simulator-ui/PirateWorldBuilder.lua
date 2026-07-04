local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

Workspace:SetAttribute("PirateMapReady", false)

local oldWorld = Workspace:FindFirstChild("PirateWorld")
if oldWorld then oldWorld:Destroy() end

local world = Instance.new("Folder")
world.Name = "PirateWorld"
world.Parent = Workspace

local folders = {}
for _, name in ipairs({"Foundation", "Lobby", "Portals", "Zones", "Decor", "Effects"}) do
    local folder = Instance.new("Folder")
    folder.Name = name
    folder.Parent = world
    folders[name] = folder
end

local COLORS = {
    outline = Color3.fromRGB(12, 24, 42),
    wood = Color3.fromRGB(118, 66, 31),
    darkWood = Color3.fromRGB(61, 35, 25),
    gold = Color3.fromRGB(255, 184, 28),
    sand = Color3.fromRGB(244, 194, 104),
    grass = Color3.fromRGB(73, 186, 91),
    rock = Color3.fromRGB(73, 91, 109),
    water = Color3.fromRGB(18, 156, 211),
    cyan = Color3.fromRGB(35, 224, 255),
    purple = Color3.fromRGB(153, 74, 255),
    red = Color3.fromRGB(255, 72, 58),
    bone = Color3.fromRGB(226, 221, 190),
}

local function stripScripts(instance)
    for _, descendant in ipairs(instance:GetDescendants()) do
        if descendant:IsA("LuaSourceContainer") then descendant:Destroy() end
    end
end

local function part(name, size, cframe, color, material, parent, shape)
    local object = Instance.new("Part")
    object.Name = name
    object.Size = size
    object.CFrame = cframe
    object.Color = color
    object.Material = material or Enum.Material.SmoothPlastic
    object.Anchored = true
    object.TopSurface = Enum.SurfaceType.Smooth
    object.BottomSurface = Enum.SurfaceType.Smooth
    object.CastShadow = true
    object.Shape = shape or Enum.PartType.Block
    object.Parent = parent or folders.Decor
    return object
end

local function cylinder(name, diameter, height, position, color, material, parent)
    return part(name, Vector3.new(height, diameter, diameter), CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)), color, material, parent, Enum.PartType.Cylinder)
end

local function beam(name, a, b, width, color, material, parent)
    local middle = (a + b) * 0.5
    local object = part(name, Vector3.new(width, width, (b - a).Magnitude), CFrame.lookAt(middle, b), color, material, parent)
    return object
end

local function addStroke(textObject, thickness)
    textObject.TextStrokeColor3 = COLORS.outline
    textObject.TextStrokeTransparency = 0
    local constraint = Instance.new("UITextSizeConstraint")
    constraint.MinTextSize = 12
    constraint.MaxTextSize = 42
    constraint.Parent = textObject
    if thickness then
        local stroke = Instance.new("UIStroke")
        stroke.Color = COLORS.outline
        stroke.Thickness = thickness
        stroke.Parent = textObject
    end
end

local function billboard(adornee, title, subtitle, accent, width)
    local gui = Instance.new("BillboardGui")
    gui.Name = "WorldLabel"
    gui.Adornee = adornee
    gui.AlwaysOnTop = false
    gui.MaxDistance = 105
    gui.LightInfluence = 0
    gui.Size = UDim2.fromOffset(width or 280, 84)
    gui.StudsOffsetWorldSpace = Vector3.new(0, 4.2, 0)
    gui.Parent = adornee

    local panel = Instance.new("Frame")
    panel.Size = UDim2.fromScale(1, 1)
    panel.BackgroundColor3 = Color3.fromRGB(20, 38, 60)
    panel.BackgroundTransparency = 0.04
    panel.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 16)
    corner.Parent = panel
    local panelStroke = Instance.new("UIStroke")
    panelStroke.Color = COLORS.outline
    panelStroke.Thickness = 4
    panelStroke.Parent = panel

    local accentBar = Instance.new("Frame")
    accentBar.Size = UDim2.new(1, 0, 0, 9)
    accentBar.Position = UDim2.new(0, 0, 1, -9)
    accentBar.BackgroundColor3 = accent
    accentBar.BorderSizePixel = 0
    accentBar.Parent = panel

    local titleLabel = Instance.new("TextLabel")
    titleLabel.Size = UDim2.new(1, -18, 0.57, 0)
    titleLabel.Position = UDim2.fromOffset(9, 3)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Font = Enum.Font.GothamBlack
    titleLabel.Text = title
    titleLabel.TextColor3 = Color3.new(1, 1, 1)
    titleLabel.TextScaled = true
    titleLabel.Parent = panel
    addStroke(titleLabel)

    local subtitleLabel = Instance.new("TextLabel")
    subtitleLabel.Size = UDim2.new(1, -20, 0.32, 0)
    subtitleLabel.Position = UDim2.new(0, 10, 0.57, 0)
    subtitleLabel.BackgroundTransparency = 1
    subtitleLabel.Font = Enum.Font.GothamBold
    subtitleLabel.Text = subtitle
    subtitleLabel.TextColor3 = accent
    subtitleLabel.TextScaled = true
    subtitleLabel.Parent = panel
    addStroke(subtitleLabel)
    return gui
end

local function ringPlatform(name, center, diameter, topColor, baseColor, parent)
    local base = cylinder(name .. "_Cliff", diameter + 8, 8, center + Vector3.new(0, -3.7, 0), baseColor, Enum.Material.Slate, parent)
    base.CanCollide = true
    local sand = cylinder(name .. "_Sand", diameter + 2, 2.2, center + Vector3.new(0, 0.25, 0), COLORS.sand, Enum.Material.Sand, parent)
    sand.CanCollide = true
    local top = cylinder(name .. "_Top", diameter - 7, 1.4, center + Vector3.new(0, 1.55, 0), topColor, Enum.Material.Grass, parent)
    top.CanCollide = true
    return top
end

local pack = Workspace:FindFirstChild("low polly pack 1")
local templates = {}
if pack then
    for _, child in ipairs(pack:GetChildren()) do
        if child:IsA("Model") or child:IsA("BasePart") then
            templates[string.lower(child.Name)] = child
        end
    end
    pack.Parent = ServerStorage
end

local stagedAssets = {"CodexLowPolyIslandAsset", "CodexLowPolyPropPack"}
for _, assetName in ipairs(stagedAssets) do
    local asset = Workspace:FindFirstChild(assetName)
    if asset then
        stripScripts(asset)
        for _, child in ipairs(asset:GetDescendants()) do
            if (child:IsA("Model") or child:IsA("BasePart")) and not templates[string.lower(child.Name)] then
                templates[string.lower(child.Name)] = child
            end
        end
        asset.Parent = ServerStorage
    end
end

local function placeAsset(templateName, position, desiredHeight, yaw, parent, name)
    local template = templates[string.lower(templateName)]
    if not template then return nil end
    local clone = template:Clone()
    clone.Name = name or ("Map_" .. template.Name)
    stripScripts(clone)
    clone.Parent = parent or folders.Decor
    for _, item in ipairs(clone:GetDescendants()) do
        if item:IsA("BasePart") then
            item.Anchored = true
            item.CanTouch = false
            item.CanQuery = true
        end
    end
    if clone:IsA("BasePart") then
        local scale = desiredHeight / math.max(0.1, clone.Size.Y)
        clone.Size *= scale
        clone.CFrame = CFrame.new(position) * CFrame.Angles(0, math.rad(yaw or 0), 0)
        clone.Position += Vector3.new(0, clone.Size.Y * 0.5, 0)
        return clone
    end
    local _, originalSize = clone:GetBoundingBox()
    if originalSize.Y > 0.05 then
        clone:ScaleTo(clone:GetScale() * desiredHeight / originalSize.Y)
    end
    clone:PivotTo(CFrame.new(position) * CFrame.Angles(0, math.rad(yaw or 0), 0))
    local boxCFrame, boxSize = clone:GetBoundingBox()
    local bottom = boxCFrame.Position.Y - boxSize.Y * 0.5
    clone:PivotTo(clone:GetPivot() + Vector3.new(0, position.Y - bottom, 0))
    return clone
end

local function directionSign(name, position, yaw, title, subtitle, accent, width)
    local model = Instance.new("Model")
    model.Name = name
    model.Parent = folders.Decor
    local toolboxSign = placeAsset("sign", position, 7.5, yaw, model, "ToolboxSign")
    if not toolboxSign then
        local rotation = CFrame.new(position) * CFrame.Angles(0, math.rad(yaw), 0)
        part("SignPost", Vector3.new(0.8, 7, 0.8), rotation * CFrame.new(0, 3.5, 0), COLORS.darkWood, Enum.Material.Wood, model)
        part("SignBoard", Vector3.new(8.5, 4.2, 0.75), rotation * CFrame.new(0, 7, 0), COLORS.wood, Enum.Material.WoodPlanks, model)
    end
    local anchor = part("SignLabelAnchor", Vector3.new(0.2, 0.2, 0.2), CFrame.new(position + Vector3.new(0, 7.2, 0)), accent, Enum.Material.Neon, model)
    anchor.Transparency = 1
    anchor.CanCollide = false
    anchor.CanTouch = false
    anchor.CanQuery = false
    billboard(anchor, title, subtitle, accent, width or 255)
    return model
end

local function tutorialMarker(number, position, title, accent)
    local model = Instance.new("Model")
    model.Name = "TutorialMarker" .. number
    model.Parent = folders.Lobby
    cylinder("MarkerOutline", 7.4, 0.45, position + Vector3.new(0, 0.2, 0), COLORS.outline, Enum.Material.Metal, model)
    local glow = cylinder("MarkerGlow", 6.3, 0.55, position + Vector3.new(0, 0.48, 0), accent, Enum.Material.Neon, model)
    glow.CanCollide = false
    local anchor = part("MarkerLabel", Vector3.new(0.2, 0.2, 0.2), CFrame.new(position + Vector3.new(0, 1.2, 0)), accent, Enum.Material.Neon, model)
    anchor.Transparency = 1
    anchor.CanCollide = false
    anchor.CanTouch = false
    anchor.CanQuery = false
    billboard(anchor, tostring(number), title, accent, 205)
end

local rng = Random.new(9427)
local function decorateNature(center, radius, treeCount, rockCount, burnt)
    local terrainNames = {"big terrain", "middle terrain", "small terrain"}
    for index = 1, 9 do
        local angle = math.pi * 2 * index / 9 + rng:NextNumber(-0.12, 0.12)
        local distance = radius * rng:NextNumber(0.72, 0.9)
        placeAsset(
            terrainNames[(index - 1) % #terrainNames + 1],
            center + Vector3.new(math.cos(angle) * distance, -0.8, math.sin(angle) * distance),
            rng:NextNumber(7, 12),
            math.deg(-angle) + rng:NextNumber(-16, 16),
            folders.Decor,
            "IslandCliff"
        )
    end
    local treeNames = burnt and {"burnet tree", "samll tree"} or {"big tree", "middle tree", "Tree 2", "samll tree"}
    for index = 1, treeCount do
        local angle = rng:NextNumber(0, math.pi * 2)
        local distance = rng:NextNumber(radius * 0.48, radius * 0.82)
        local position = center + Vector3.new(math.cos(angle) * distance, 2.3, math.sin(angle) * distance)
        placeAsset(treeNames[rng:NextInteger(1, #treeNames)], position, rng:NextNumber(9, 16), rng:NextNumber(0, 360), folders.Decor, "Tree_" .. index)
        if rng:NextNumber() > 0.45 then
            placeAsset(rng:NextNumber() > 0.5 and "bush" or "big bush", position + Vector3.new(rng:NextNumber(-4, 4), 0, rng:NextNumber(-4, 4)), rng:NextNumber(2.2, 4.5), rng:NextNumber(0, 360), folders.Decor)
        end
    end
    local rocks = {"tiny rock", "small rock", "big rock", "bolder", "giant bolder"}
    for index = 1, rockCount do
        local angle = rng:NextNumber(0, math.pi * 2)
        local distance = rng:NextNumber(radius * 0.42, radius * 0.9)
        placeAsset(rocks[rng:NextInteger(1, #rocks)], center + Vector3.new(math.cos(angle) * distance, 2.2, math.sin(angle) * distance), rng:NextNumber(1.8, 6.5), rng:NextNumber(0, 360), folders.Decor, "Rock_" .. index)
    end
    for index = 1, math.floor(radius / 7) do
        local angle = rng:NextNumber(0, math.pi * 2)
        local distance = rng:NextNumber(radius * 0.36, radius * 0.83)
        placeAsset("grass", center + Vector3.new(math.cos(angle) * distance, 2.25, math.sin(angle) * distance), rng:NextNumber(1.4, 2.8), rng:NextNumber(0, 360), folders.Decor)
    end
end

local function crate(position, scale, parent)
    local model = Instance.new("Model")
    model.Name = "CargoCrate"
    model.Parent = parent or folders.Decor
    local box = part("Crate", Vector3.new(4, 4, 4) * scale, CFrame.new(position), Color3.fromRGB(151, 91, 41), Enum.Material.WoodPlanks, model)
    for _, offset in ipairs({-1.65, 1.65}) do
        part("Band", Vector3.new(0.34, 4.18, 4.18) * scale, box.CFrame * CFrame.new(offset * scale, 0, 0), COLORS.darkWood, Enum.Material.Wood, model)
        part("Band", Vector3.new(4.18, 4.18, 0.34) * scale, box.CFrame * CFrame.new(0, 0, offset * scale), COLORS.darkWood, Enum.Material.Wood, model)
    end
    return model
end

local function barrel(position, scale, parent)
    local model = Instance.new("Model")
    model.Name = "Barrel"
    model.Parent = parent or folders.Decor
    cylinder("Body", 3.2 * scale, 4.1 * scale, position, Color3.fromRGB(137, 79, 37), Enum.Material.WoodPlanks, model)
    for _, y in ipairs({-1.55, 0, 1.55}) do
        cylinder("IronBand", 3.36 * scale, 0.22 * scale, position + Vector3.new(0, y * scale, 0), Color3.fromRGB(50, 59, 70), Enum.Material.Metal, model)
    end
    return model
end

local function lantern(position, height, parent)
    cylinder("LanternPost", 0.55, height, position + Vector3.new(0, height * 0.5, 0), COLORS.darkWood, Enum.Material.Wood, parent)
    local glow = part("LanternGlow", Vector3.new(1.25, 1.6, 1.25), CFrame.new(position + Vector3.new(0, height + 0.6, 0)), Color3.fromRGB(255, 199, 72), Enum.Material.Neon, parent)
    glow.Shape = Enum.PartType.Ball
    glow.CanCollide = false
    local light = Instance.new("PointLight")
    light.Color = Color3.fromRGB(255, 195, 90)
    light.Range = 18
    light.Brightness = 2
    light.Shadows = true
    light.Parent = glow
end

local function fenceLine(a, b, count)
    for index = 0, count - 1 do
        local alpha = count == 1 and 0.5 or index / (count - 1)
        local position = a:Lerp(b, alpha)
        local direction = b - a
        placeAsset("seperated fence", position, 4.2, math.deg(math.atan2(direction.X, direction.Z)), folders.Decor, "HarborFence")
    end
end

local function dock(name, startPosition, endPosition, width, parent)
    local model = Instance.new("Model")
    model.Name = name
    model.Parent = parent or folders.Lobby
    local delta = endPosition - startPosition
    local length = delta.Magnitude
    local count = math.max(2, math.floor(length / 3))
    local side = Vector3.new(-delta.Unit.Z, 0, delta.Unit.X)
    for index = 0, count do
        local center = startPosition:Lerp(endPosition, index / count)
        local plank = part("DockPlank", Vector3.new(width, 0.55, math.max(2.5, length / count - 0.1)), CFrame.lookAt(center, center + delta.Unit), index % 2 == 0 and COLORS.wood or Color3.fromRGB(132, 77, 36), Enum.Material.WoodPlanks, model)
        plank.CanCollide = true
        if index % 4 == 0 then
            for _, direction in ipairs({-1, 1}) do
                local postPosition = center + side * (width * 0.52 * direction) + Vector3.new(0, -1.7, 0)
                cylinder("DockPost", 0.65, 5.5, postPosition, COLORS.darkWood, Enum.Material.Wood, model)
            end
        end
    end
    return model
end

local function marketStall(position, color, title)
    local model = Instance.new("Model")
    model.Name = title .. "Stall"
    model.Parent = folders.Lobby
    part("Counter", Vector3.new(12, 3.2, 5), CFrame.new(position + Vector3.new(0, 1.6, 0)), COLORS.wood, Enum.Material.WoodPlanks, model)
    for _, x in ipairs({-5.3, 5.3}) do
        part("Post", Vector3.new(0.55, 8, 0.55), CFrame.new(position + Vector3.new(x, 5.4, 0)), COLORS.darkWood, Enum.Material.Wood, model)
    end
    local canopy = part("Canopy", Vector3.new(13.5, 0.7, 7), CFrame.new(position + Vector3.new(0, 9.1, 0)) * CFrame.Angles(math.rad(-5), 0, 0), color, Enum.Material.Fabric, model)
    billboard(canopy, title, "COMING SOON", color, 220)
    crate(position + Vector3.new(-4, 2.1, -0.5), 0.55, model)
    barrel(position + Vector3.new(4, 2.1, -0.4), 0.55, model)
end

local function cannon(position, yaw, parent)
    local model = Instance.new("Model")
    model.Name = "FortCannon"
    model.Parent = parent or folders.Decor
    local rotation = CFrame.new(position) * CFrame.Angles(0, math.rad(yaw), 0)
    local barrelPart = cylinder("CannonBarrel", 2.1, 7.2, position + Vector3.new(0, 2.7, 0), Color3.fromRGB(43, 53, 65), Enum.Material.Metal, model)
    barrelPart.CFrame = rotation * CFrame.new(0, 2.8, -0.4) * CFrame.Angles(0, math.rad(90), math.rad(-8))
    for _, x in ipairs({-2.4, 2.4}) do
        local wheel = cylinder("Wheel", 3.4, 0.65, position, COLORS.darkWood, Enum.Material.WoodPlanks, model)
        wheel.CFrame = rotation * CFrame.new(x, 1.55, 0)
    end
    part("Carriage", Vector3.new(5.6, 1.4, 5), rotation * CFrame.new(0, 1.7, 0.7), COLORS.wood, Enum.Material.WoodPlanks, model)
end

local function ship(position, yaw)
    local model = Instance.new("Model")
    model.Name = "HarborGalleon"
    model.Parent = folders.Lobby
    local base = CFrame.new(position) * CFrame.Angles(0, math.rad(yaw), 0)
    for index = 0, 6 do
        local width = 13 - math.abs(index - 3) * 1.5
        local lift = 4.3 + math.abs(index - 3) * 0.28
        local section = part("Hull", Vector3.new(width, 4.6, 5.2), base * CFrame.new(0, lift, (index - 3) * 4.5), index % 2 == 0 and Color3.fromRGB(94, 48, 28) or Color3.fromRGB(111, 58, 31), Enum.Material.WoodPlanks, model)
        section.CanCollide = false
    end
    part("Deck", Vector3.new(14.5, 1, 31), base * CFrame.new(0, 8.2, 0), Color3.fromRGB(166, 101, 49), Enum.Material.WoodPlanks, model)
    for _, z in ipairs({-8, 7}) do
        local mast = cylinder("Mast", 0.9, 28, position, COLORS.darkWood, Enum.Material.Wood, model)
        mast.CFrame = base * CFrame.new(0, 21.5, z) * CFrame.Angles(0, 0, math.rad(90))
        for _, y in ipairs({16, 22, 27}) do
            beam("Yard", (base * CFrame.new(-8, y, z)).Position, (base * CFrame.new(8, y, z)).Position, 0.55, COLORS.darkWood, Enum.Material.Wood, model)
        end
        local sail = part("Sail", Vector3.new(13.5, 10, 0.35), base * CFrame.new(0, 22, z + 0.3), Color3.fromRGB(243, 225, 170), Enum.Material.Fabric, model)
        sail.CanCollide = false
    end
    local flag = part("Flag", Vector3.new(6, 3.2, 0.3), base * CFrame.new(3, 34.5, -8), COLORS.red, Enum.Material.Fabric, model)
    billboard(flag, "TIDEBOUND", "HARBOR", COLORS.gold, 210)
    for _, z in ipairs({-10, -3, 4, 11}) do
        for _, x in ipairs({-7.3, 7.3}) do
            cannon((base * CFrame.new(x, 9, z)).Position, yaw + (x > 0 and -90 or 90), model)
        end
    end
end

local noticeRemoteFolder = ReplicatedStorage:FindFirstChild("PirateMapRemotes") or Instance.new("Folder")
noticeRemoteFolder.Name = "PirateMapRemotes"
noticeRemoteFolder.Parent = ReplicatedStorage

local function playerLevel(player)
    local progression = player:FindFirstChild("ProgressionData")
    local level = progression and progression:FindFirstChild("Level")
    if level then return level.Value end
    local stats = player:FindFirstChild("leaderstats")
    local fallback = stats and stats:FindFirstChild("Level")
    return fallback and fallback.Value or 1
end

local function showNotice(player, text, color)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local anchor = part("PlayerNoticeAnchor", Vector3.new(0.2, 0.2, 0.2), CFrame.new(root.Position + Vector3.new(0, 4, 0)), color, Enum.Material.Neon, folders.Effects)
    anchor.Transparency = 1
    anchor.CanCollide = false
    anchor.CanTouch = false
    anchor.CanQuery = false
    local gui = billboard(anchor, text, "", color, 310)
    gui.AlwaysOnTop = true
    gui.MaxDistance = 70
    TweenService:Create(anchor, TweenInfo.new(1.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Position = anchor.Position + Vector3.new(0, 4, 0)}):Play()
    task.delay(1.25, function() if anchor.Parent then anchor:Destroy() end end)
end

local portalDebounce = {}
local function createPortal(name, position, accent, destination, requiredLevel, subtitle, returnPortal)
    local model = Instance.new("Model")
    model.Name = name .. "Portal"
    model.Parent = folders.Portals
    cylinder("PortalBase", 12.6, 1.4, position + Vector3.new(0, 0.7, 0), COLORS.outline, Enum.Material.Metal, model)
    cylinder("PortalGlow", 10.2, 0.5, position + Vector3.new(0, 1.55, 0), accent, Enum.Material.Neon, model)
    local archCenterY = 9.2
    local archRadiusX = 6.25
    local archRadiusY = 5.15
    for index = 0, 14 do
        local angleA = math.pi * index / 14
        local angleB = math.pi * math.min(index + 1, 14) / 14
        local a = position + Vector3.new(math.cos(angleA) * archRadiusX, archCenterY + math.sin(angleA) * archRadiusY, 0)
        local b = position + Vector3.new(math.cos(angleB) * archRadiusX, archCenterY + math.sin(angleB) * archRadiusY, 0)
        if index < 14 then beam("Arch", a, b, 1.28, index % 2 == 0 and COLORS.gold or accent, Enum.Material.Metal, model) end
    end
    for _, side in ipairs({-1, 1}) do
        part("PortalPost", Vector3.new(1.9, 8.15, 2.3), CFrame.new(position + Vector3.new(side * 6.35, 5.35, 0)), COLORS.darkWood, Enum.Material.WoodPlanks, model)
    end
    local fieldParts = {}
    for _, piece in ipairs({
        {"PortalFieldCore", Vector3.new(10.35, 7.35, 0.5), Vector3.new(0, 5.45, 0.25), 0.43},
        {"PortalFieldUpperWide", Vector3.new(9.3, 1.4, 0.48), Vector3.new(0, 9.9, 0.25), 0.48},
        {"PortalFieldUpperMid", Vector3.new(7.05, 1.35, 0.48), Vector3.new(0, 11.05, 0.25), 0.5},
        {"PortalFieldUpperNarrow", Vector3.new(4.8, 1.15, 0.48), Vector3.new(0, 12.15, 0.25), 0.52},
        {"PortalFieldCrown", Vector3.new(2.75, 0.9, 0.48), Vector3.new(0, 13.05, 0.25), 0.55},
    }) do
        local field = part(piece[1], piece[2], CFrame.new(position + piece[3]), accent, Enum.Material.Neon, model)
        field.Transparency = piece[4]
        field.CanCollide = false
        field.CanTouch = false
        field.CastShadow = false
        table.insert(fieldParts, field)
    end
    local light = Instance.new("PointLight")
    light.Color = accent
    light.Brightness = 2.4
    light.Range = 22
    light.Parent = fieldParts[1]
    for _, field in ipairs(fieldParts) do
        TweenService:Create(field, TweenInfo.new(1.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
            Transparency = math.min(0.68, field.Transparency + 0.14),
            Color = accent:Lerp(Color3.new(1, 1, 1), 0.18),
        }):Play()
    end
    local touch = part("PortalTouch", Vector3.new(9.4, 10.8, 4), CFrame.new(position + Vector3.new(0, 7.25, 0)), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, model)
    touch.Transparency = 1
    touch.CanCollide = false
    touch.CanQuery = false
    local labelAnchor = part("PortalLabelAnchor", Vector3.new(0.2, 0.2, 0.2), CFrame.new(position + Vector3.new(0, 18.7, 0)), accent, Enum.Material.Neon, model)
    labelAnchor.Transparency = 1
    labelAnchor.CanCollide = false
    labelAnchor.CanTouch = false
    labelAnchor.CanQuery = false
    local labelText
    if returnPortal then
        labelText = "RETURN TO HARBOR"
    else
        labelText = (subtitle or "VOYAGE") .. "  |  LEVEL " .. requiredLevel
    end
    billboard(labelAnchor, name, labelText, accent, 285)

    local levelPlate = part("LevelRequirementPlate", Vector3.new(10.9, 3.65, 0.88), CFrame.new(position + Vector3.new(0, 15.65, -0.72)), COLORS.outline, Enum.Material.Metal, model)
    levelPlate.CanCollide = false
    levelPlate.CanTouch = false
    levelPlate.CastShadow = true
    local levelFace = part("LevelRequirementFace", Vector3.new(10.1, 2.85, 0.42), CFrame.new(position + Vector3.new(0, 15.65, -1.18)), accent, Enum.Material.Neon, model)
    levelFace.CanCollide = false
    levelFace.CanTouch = false
    levelFace.CastShadow = false
    local levelTop = part("LevelRequirementTopBevel", Vector3.new(9.2, 0.34, 0.5), CFrame.new(position + Vector3.new(0, 16.84, -1.28)), Color3.new(1, 1, 1), Enum.Material.Neon, model)
    levelTop.Transparency = 0.35
    levelTop.CanCollide = false
    levelTop.CanTouch = false
    levelTop.CastShadow = false
    for _, side in ipairs({-1, 1}) do
        local bolt = cylinder("LevelSignBolt", 0.46, 0.22, position + Vector3.new(side * 4.65, 16.35, -1.42), COLORS.gold, Enum.Material.Metal, model)
        bolt.CanCollide = false
        bolt.CanTouch = false
    end
    local plateGui = Instance.new("BillboardGui")
    plateGui.Name = "LevelRequirement"
    plateGui.Adornee = levelPlate
    plateGui.AlwaysOnTop = false
    plateGui.MaxDistance = 150
    plateGui.LightInfluence = 0
    plateGui.Size = UDim2.fromOffset(268, 82)
    plateGui.StudsOffsetWorldSpace = Vector3.new(0, 0.05, -0.18)
    plateGui.Parent = levelPlate
    local plate = Instance.new("Frame")
    plate.Size = UDim2.fromScale(1, 1)
    plate.BackgroundColor3 = accent
    plate.BorderSizePixel = 0
    plate.Parent = plateGui
    local plateCorner = Instance.new("UICorner")
    plateCorner.CornerRadius = UDim.new(0, 13)
    plateCorner.Parent = plate
    local plateStroke = Instance.new("UIStroke")
    plateStroke.Color = COLORS.outline
    plateStroke.Thickness = 5
    plateStroke.Parent = plate
    local plateText = Instance.new("TextLabel")
    plateText.Size = UDim2.fromScale(1, 1)
    plateText.BackgroundTransparency = 1
    plateText.Font = Enum.Font.GothamBlack
    plateText.Text = returnPortal and "RETURN" or ("LEVEL " .. requiredLevel .. "+")
    plateText.TextColor3 = Color3.new(1, 1, 1)
    plateText.TextScaled = true
    plateText.TextStrokeColor3 = COLORS.outline
    plateText.TextStrokeTransparency = 0
    plateText.Parent = plate
    local plateLimit = Instance.new("UITextSizeConstraint")
    plateLimit.MinTextSize = 22
    plateLimit.MaxTextSize = 43
    plateLimit.Parent = plateText

    touch.Touched:Connect(function(hit)
        local player = Players:GetPlayerFromCharacter(hit.Parent)
        local root = hit.Parent and hit.Parent:FindFirstChild("HumanoidRootPart")
        if not player or not root then return end
        local now = os.clock()
        if now - (portalDebounce[player] or 0) < 1.3 then return end
        portalDebounce[player] = now
        if not returnPortal and playerLevel(player) < requiredLevel then
            showNotice(player, "LEVEL " .. requiredLevel .. " REQUIRED", COLORS.red)
            return
        end
        root.CFrame = CFrame.new(destination) * CFrame.Angles(0, math.rad(180), 0)
        root.AssemblyLinearVelocity = Vector3.zero
        showNotice(player, returnPortal and "WELCOME BACK" or name, accent)
    end)
    return model
end

-- Hide the temporary test floor while preserving it in Studio edit mode.
local foundation = Workspace:FindFirstChild("TestFoundation")
if foundation then foundation.Parent = ServerStorage end

local water = part("EndlessOcean", Vector3.new(720, 5, 720), CFrame.new(0, -6.5, -135), COLORS.water, Enum.Material.Glass, folders.Foundation)
water.Transparency = 0.17
water.CanCollide = false
water.Reflectance = 0.08
local seabed = part("Seabed", Vector3.new(720, 3, 720), CFrame.new(0, -14, -135), Color3.fromRGB(23, 81, 104), Enum.Material.Sand, folders.Foundation)

local killPlane = part("OceanReset", Vector3.new(760, 1, 760), CFrame.new(0, -24, -135), Color3.new(1, 0, 0), Enum.Material.SmoothPlastic, folders.Foundation)
killPlane.Transparency = 1
killPlane.CanCollide = false
killPlane.Touched:Connect(function(hit)
    local humanoid = hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")
    if humanoid then humanoid.Health = 0 end
end)

local lobbyCenter = Vector3.new(0, 0, 0)
ringPlatform("HarborIsland", lobbyCenter, 112, COLORS.grass, Color3.fromRGB(69, 85, 96), folders.Lobby)
cylinder("HarborPlazaOutline", 58, 1.5, Vector3.new(0, 2.3, 3), COLORS.outline, Enum.Material.Slate, folders.Lobby)
cylinder("HarborPlaza", 54, 1.65, Vector3.new(0, 3, 3), Color3.fromRGB(231, 174, 92), Enum.Material.Sandstone, folders.Lobby)
cylinder("CompassGold", 18, 1.85, Vector3.new(0, 3.25, 3), COLORS.gold, Enum.Material.Metal, folders.Lobby)
cylinder("CompassCenter", 14, 2.05, Vector3.new(0, 3.4, 3), Color3.fromRGB(30, 147, 193), Enum.Material.SmoothPlastic, folders.Lobby)

local spawn = Instance.new("SpawnLocation")
spawn.Name = "HarborSpawn"
spawn.Size = Vector3.new(10, 1, 10)
spawn.CFrame = CFrame.new(0, 4.8, 14)
spawn.Anchored = true
spawn.Neutral = true
spawn.Transparency = 1
spawn.CanCollide = true
spawn.Parent = folders.Lobby

for _, angle in ipairs({45, 135, 225, 315}) do
    local radians = math.rad(angle)
    lantern(Vector3.new(math.cos(radians) * 25, 3.9, 3 + math.sin(radians) * 25), 7.5, folders.Lobby)
end
decorateNature(lobbyCenter, 55, 13, 16, false)
fenceLine(Vector3.new(-47, 2.4, 26), Vector3.new(-32, 2.4, 42), 5)
fenceLine(Vector3.new(47, 2.4, 26), Vector3.new(32, 2.4, 42), 5)

dock("MainHarborDock", Vector3.new(-48, 3.3, 8), Vector3.new(-92, 3.3, 8), 10, folders.Lobby)
ship(Vector3.new(-108, -4.5, 8), 90)
marketStall(Vector3.new(41, 2.4, 16), Color3.fromRGB(255, 91, 65), "DAILY TREASURE")
marketStall(Vector3.new(41, 2.4, 32), Color3.fromRGB(69, 207, 114), "PIRATE MARKET")
for index = 1, 5 do
    crate(Vector3.new(-40 - index * 3.2, 4, 24 + (index % 2) * 4), 0.7 + (index % 2) * 0.15, folders.Lobby)
end
for index = 1, 4 do barrel(Vector3.new(-42 - index * 3.5, 3.8, 33), 0.75, folders.Lobby) end

local titleAnchor = part("HarborTitleAnchor", Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, 8, 30), COLORS.gold, Enum.Material.Neon, folders.Lobby)
titleAnchor.Transparency = 1
titleAnchor.CanCollide = false
titleAnchor.CanTouch = false
titleAnchor.CanQuery = false
billboard(titleAnchor, "TIDEBOUND HARBOR", "CHOOSE YOUR NEXT VOYAGE", COLORS.gold, 390)

-- Readable harbor routes and a short physical tutorial trail.
directionSign("PortalWayfinder", Vector3.new(0, 3.8, 18), 180, "PORTALS", "LEVEL 1 - 10", Color3.fromRGB(54, 222, 115), 245)
directionSign("HarborWayfinder", Vector3.new(-28, 3.1, 27), 90, "HARBOR", "SHIP AND DOCKS", COLORS.gold, 245)
directionSign("MarketWayfinder", Vector3.new(28, 3.1, 27), -90, "MARKET", "TREASURE AND BOOSTS", Color3.fromRGB(255, 91, 65), 270)
tutorialMarker(1, Vector3.new(-9, 3.9, 13), "OPEN BAG", COLORS.gold)
tutorialMarker(2, Vector3.new(-3, 3.9, 6), "EQUIP SWORD", COLORS.cyan)
tutorialMarker(3, Vector3.new(3, 3.9, -1), "ENTER PORTAL", Color3.fromRGB(54, 222, 115))
tutorialMarker(4, Vector3.new(9, 3.9, -8), "DEFEAT MOBS", COLORS.red)

dock("StarterPortalBridge", Vector3.new(-13, 4.1, -5), Vector3.new(-27, 4.1, -15), 7.5, folders.Lobby)
dock("BonePortalBridge", Vector3.new(0, 4.1, -7), Vector3.new(0, 4.1, -24), 7.5, folders.Lobby)
dock("CannonPortalBridge", Vector3.new(13, 4.1, -5), Vector3.new(27, 4.1, -15), 7.5, folders.Lobby)
dock("KrakenPortalBridge", Vector3.new(0, 4.1, 19), Vector3.new(0, 4.1, 35), 7.5, folders.Lobby)

local zoneData = {
    {name = "STARTER COVE", portal = Vector3.new(-27, 2.25, -20), center = Vector3.new(0, 0, -155), accent = Color3.fromRGB(54, 222, 115), level = 1, radius = 58, top = Color3.fromRGB(76, 194, 93), subtitle = "DECKHAND SHORES"},
    {name = "BONE BAY", portal = Vector3.new(0, 2.25, -29), center = Vector3.new(145, 0, -155), accent = Color3.fromRGB(126, 191, 255), level = 3, radius = 56, top = Color3.fromRGB(98, 129, 107), subtitle = "CURSED BEACH"},
    {name = "CANNON FORT", portal = Vector3.new(27, 2.25, -20), center = Vector3.new(-145, 0, -155), accent = Color3.fromRGB(255, 112, 46), level = 6, radius = 59, top = Color3.fromRGB(134, 159, 83), subtitle = "FORT EMBER"},
    {name = "KRAKEN RIFT", portal = Vector3.new(0, 2.25, 40), center = Vector3.new(0, 0, -310), accent = COLORS.purple, level = 10, radius = 66, top = Color3.fromRGB(66, 91, 99), subtitle = "BOSS ARENA"},
}

for _, zone in ipairs(zoneData) do
    createPortal(zone.name, zone.portal, zone.accent, zone.center + Vector3.new(0, 5.5, zone.radius * 0.52), zone.level, zone.subtitle, false)
    ringPlatform(zone.name:gsub(" ", ""), zone.center, zone.radius * 2, zone.top, zone.name == "KRAKEN RIFT" and Color3.fromRGB(42, 39, 68) or COLORS.rock, folders.Zones)
    local burnt = zone.name == "BONE BAY" or zone.name == "KRAKEN RIFT"
    decorateNature(zone.center, zone.radius, zone.name == "KRAKEN RIFT" and 9 or 14, zone.name == "KRAKEN RIFT" and 24 or 17, burnt)
    createPortal("HARBOR", zone.center + Vector3.new(0, 2.25, zone.radius * 0.7), COLORS.cyan, Vector3.new(0, 5, 22), 1, "RETURN", true)
    dock(
        zone.name:gsub(" ", "") .. "ArrivalBridge",
        zone.center + Vector3.new(0, 3.55, zone.radius * 0.57),
        zone.center + Vector3.new(0, 3.55, zone.radius * 0.28),
        8,
        folders.Zones
    )
    directionSign(
        zone.name:gsub(" ", "") .. "LevelSign",
        zone.center + Vector3.new(-14, 2.4, zone.radius * 0.25),
        180,
        zone.name,
        "MOBS LEVEL " .. zone.level .. "+",
        zone.accent,
        275
    )
    directionSign(
        zone.name:gsub(" ", "") .. "RewardSign",
        zone.center + Vector3.new(14, 2.4, zone.radius * 0.25),
        180,
        "DEFEAT PIRATES",
        "EARN XP AND COINS",
        COLORS.gold,
        285
    )
end

-- Starter Cove: docks, cargo, and a welcoming training arena.
dock("StarterCoveDock", Vector3.new(0, 3.4, -122), Vector3.new(0, 3.4, -139), 9, folders.Zones)
for _, position in ipairs({Vector3.new(-22, 5, -147), Vector3.new(24, 5, -151), Vector3.new(-19, 5, -178)}) do
    crate(position - Vector3.new(0, 1, 0), 0.8, folders.Zones)
    barrel(position + Vector3.new(4, -1.2, 2), 0.75, folders.Zones)
end
local starterAnchor = part("StarterLabel", Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, 6, -155), COLORS.gold, Enum.Material.Neon, folders.Zones)
starterAnchor.Transparency = 1
starterAnchor.CanCollide = false
starterAnchor.CanTouch = false
starterAnchor.CanQuery = false
billboard(starterAnchor, "DECKHAND TRAINING", "LEVEL 1 ENEMIES", Color3.fromRGB(54, 222, 115), 300)

-- Bone Bay: broken fences, grave markers, and cold blue lanterns.
for index = 1, 7 do
    local angle = math.rad(205 + index * 12)
    local pos = Vector3.new(145 + math.cos(angle) * 34, 4.5, -155 + math.sin(angle) * 34)
    part("BoneMarker", Vector3.new(2.4, 6 + index % 2, 1), CFrame.new(pos) * CFrame.Angles(0, angle, math.rad(index % 2 == 0 and 6 or -8)), COLORS.bone, Enum.Material.Limestone, folders.Zones)
end
for _, offset in ipairs({Vector3.new(-26, 0, -16), Vector3.new(28, 0, -12), Vector3.new(-18, 0, 24)}) do
    lantern(Vector3.new(145, 4.2, -155) + offset, 7, folders.Zones)
end

-- Cannon Fort: layered walls and a readable combat courtyard.
for _, z in ipairs({-184, -128}) do
    for x = -3, 3 do
        part("FortWall", Vector3.new(12, 9, 5), CFrame.new(-145 + x * 11, 7.2, z), Color3.fromRGB(112, 103, 87), Enum.Material.Slate, folders.Zones)
    end
end
for _, x in ipairs({-181, -109}) do
    for z = -2, 2 do
        part("FortWall", Vector3.new(5, 9, 12), CFrame.new(x, 7.2, -155 + z * 11), Color3.fromRGB(112, 103, 87), Enum.Material.Slate, folders.Zones)
    end
end
cannon(Vector3.new(-168, 4.7, -150), 90, folders.Zones)
cannon(Vector3.new(-122, 4.7, -150), -90, folders.Zones)
cannon(Vector3.new(-145, 4.7, -177), 180, folders.Zones)

-- Kraken Rift: a layered boss dais with glowing crystals and tentacle-like ribs.
cylinder("KrakenArenaOuter", 82, 2, Vector3.new(0, 3.5, -310), Color3.fromRGB(33, 29, 52), Enum.Material.Slate, folders.Zones)
cylinder("KrakenArenaGold", 63, 2.4, Vector3.new(0, 4.1, -310), COLORS.gold, Enum.Material.Metal, folders.Zones)
cylinder("KrakenArenaInner", 57, 2.8, Vector3.new(0, 4.55, -310), Color3.fromRGB(70, 45, 96), Enum.Material.Slate, folders.Zones)
for index = 1, 10 do
    local angle = math.pi * 2 * index / 10
    local pos = Vector3.new(math.cos(angle) * 39, 6.5, -310 + math.sin(angle) * 39)
    local crystal = part("RiftCrystal", Vector3.new(2.8, 9 + index % 3, 2.8), CFrame.new(pos) * CFrame.Angles(math.rad(8), angle, math.rad(12)), index % 2 == 0 and COLORS.purple or COLORS.cyan, Enum.Material.Neon, folders.Zones)
    crystal.CanCollide = false
    local light = Instance.new("PointLight")
    light.Color = crystal.Color
    light.Brightness = 1.3
    light.Range = 15
    light.Parent = crystal
end

local mobRoster = {
    {name = "PirateMob_DeckhandCrab", archetype = "PirateMob_DeckhandCrab", display = "DECKHAND CRAB", levelOffset = 0, position = Vector3.new(-13, 5.2, -159)},
    {name = "PirateMob_DeckhandCrab_02", archetype = "PirateMob_DeckhandCrab", display = "SAND CLAW", levelOffset = 0, position = Vector3.new(12, 5.2, -160)},
    {name = "PirateMob_DeckhandCrab_03", archetype = "PirateMob_DeckhandCrab", display = "DECKHAND CRAB", levelOffset = 1, position = Vector3.new(-8, 5.2, -179), health = 1.18},
    {name = "PirateMob_DeckhandCrab_04", archetype = "PirateMob_DeckhandCrab", display = "COVE PINCHER", levelOffset = 1, position = Vector3.new(16, 5.2, -178), health = 1.22},
    {name = "PirateMob_DeckhandCrab_05", archetype = "PirateMob_DeckhandCrab", display = "REEF SNAPPER", levelOffset = 1, position = Vector3.new(-24, 5.2, -177), health = 1.28},
    {name = "PirateBoss_CaptainClaw", archetype = "PirateMob_DeckhandCrab", display = "CAPTAIN CLAW", levelOffset = 1, position = Vector3.new(0, 6.3, -198), health = 3.5, damage = 1.45, scale = 1.42, boss = true, bossId = "CaptainClaw", tier = 1},

    {name = "PirateMob_BoneRaider", archetype = "PirateMob_BoneRaider", display = "BONE RAIDER", levelOffset = 0, position = Vector3.new(145, 6.1, -157)},
    {name = "PirateMob_BoneRaider_02", archetype = "PirateMob_BoneRaider", display = "BONE DECKHAND", levelOffset = 1, position = Vector3.new(128, 6.1, -170), health = 1.14},
    {name = "PirateMob_BoneRaider_03", archetype = "PirateMob_BoneRaider", display = "CURSED RAIDER", levelOffset = 1, position = Vector3.new(163, 6.1, -171), health = 1.2},
    {name = "PirateMob_BoneRaider_04", archetype = "PirateMob_BoneRaider", display = "BONE CAPTAIN", levelOffset = 2, position = Vector3.new(146, 6.1, -187), health = 1.38, damage = 1.12},
    {name = "PirateMob_BoneRaider_05", archetype = "PirateMob_BoneRaider", display = "GRAVE CORSAIR", levelOffset = 2, position = Vector3.new(123, 6.1, -188), health = 1.46, damage = 1.16},
    {name = "PirateBoss_AdmiralMarrow", archetype = "PirateMob_BoneRaider", display = "ADMIRAL MARROW", levelOffset = 2, position = Vector3.new(162, 7.1, -198), health = 3.8, damage = 1.52, scale = 1.48, boss = true, bossId = "AdmiralMarrow", tier = 2},

    {name = "PirateMob_CannonBrute", archetype = "PirateMob_CannonBrute", display = "CANNON BRUTE", levelOffset = 0, position = Vector3.new(-145, 6.5, -151)},
    {name = "PirateMob_CannonBrute_02", archetype = "PirateMob_CannonBrute", display = "FORT GUNNER", levelOffset = 1, position = Vector3.new(-166, 6.5, -165), health = 1.16},
    {name = "PirateMob_CannonBrute_03", archetype = "PirateMob_CannonBrute", display = "FORT GUNNER", levelOffset = 1, position = Vector3.new(-124, 6.5, -166), health = 1.16},
    {name = "PirateMob_CannonBrute_04", archetype = "PirateMob_CannonBrute", display = "IRON QUARTERMASTER", levelOffset = 2, position = Vector3.new(-145, 6.5, -186), health = 1.42, damage = 1.15},
    {name = "PirateMob_CannonBrute_05", archetype = "PirateMob_CannonBrute", display = "POWDER WARDEN", levelOffset = 2, position = Vector3.new(-169, 6.5, -185), health = 1.5, damage = 1.18},
    {name = "PirateBoss_SiegeMasterFlint", archetype = "PirateMob_CannonBrute", display = "SIEGE MASTER FLINT", levelOffset = 2, position = Vector3.new(-121, 7.6, -198), health = 4.1, damage = 1.58, scale = 1.5, boss = true, bossId = "SiegeMasterFlint", tier = 3},

    {name = "PirateMob_BoneRaider_Rift01", archetype = "PirateMob_BoneRaider", display = "RIFT CORSAIR", levelOffset = 6, position = Vector3.new(-24, 6.2, -292), health = 1.62, damage = 1.28},
    {name = "PirateMob_BoneRaider_Rift02", archetype = "PirateMob_BoneRaider", display = "RIFT CORSAIR", levelOffset = 6, position = Vector3.new(24, 6.2, -292), health = 1.62, damage = 1.28},
    {name = "PirateMob_CannonBrute_Rift", archetype = "PirateMob_CannonBrute", display = "KRAKEN GUNNER", levelOffset = 3, position = Vector3.new(0, 6.5, -282), health = 1.55, damage = 1.22},
    {name = "PirateMob_BoneRaider_Rift03", archetype = "PirateMob_BoneRaider", display = "ABYSS CORSAIR", levelOffset = 7, position = Vector3.new(-31, 6.2, -317), health = 1.75, damage = 1.32},
    {name = "PirateMob_CannonBrute_Rift02", archetype = "PirateMob_CannonBrute", display = "ABYSS GUNNER", levelOffset = 4, position = Vector3.new(31, 6.5, -317), health = 1.7, damage = 1.3},
    {name = "PirateBoss_CaptainKraken", archetype = "PirateBoss_CaptainKraken", display = "CAPTAIN KRAKEN", levelOffset = 0, position = Vector3.new(0, 8.5, -329), health = 2.8, damage = 1.35, scale = 1.22, boss = true, bossId = "CaptainKraken", tier = 4},
}

local archetypeTemplates = {}
for _, entry in ipairs(mobRoster) do
    if not archetypeTemplates[entry.archetype] then
        local original = Workspace:FindFirstChild(entry.archetype)
        if original and original:IsA("Model") then archetypeTemplates[entry.archetype] = original end
    end
end

print("Pirate mob roster prepared: " .. #mobRoster .. " spawns across levels 1-10")

for _, entry in ipairs(mobRoster) do
    local mob = Workspace:FindFirstChild(entry.name)
    if not mob then
        local template = archetypeTemplates[entry.archetype]
        if template then
            mob = template:Clone()
            mob.Name = entry.name
            mob.Parent = Workspace
        end
    end
    if mob and mob:IsA("Model") then
        if entry.scale and not mob:GetAttribute("MapScaleApplied") then
            mob:ScaleTo(mob:GetScale() * entry.scale)
            mob:SetAttribute("MapScaleApplied", true)
        end
        mob:SetAttribute("MobArchetype", entry.archetype)
        mob:SetAttribute("DisplayNameOverride", entry.display)
        mob:SetAttribute("LevelOffset", entry.levelOffset)
        mob:SetAttribute("HealthMultiplier", entry.health or 1)
        mob:SetAttribute("DamageMultiplier", entry.damage or 1)
        mob:SetAttribute("RewardMultiplier", 1 + entry.levelOffset * 0.12)
        mob:SetAttribute("BossOverride", entry.boss == true)
        mob:SetAttribute("BossId", entry.bossId)
        mob:SetAttribute("GateOverride", entry.tier)
        mob:SetAttribute("RespawnOverride", entry.boss and 22 or nil)
        mob:PivotTo(CFrame.new(entry.position))
    end
end

for _, objectName in ipairs({"CodexPirateAtmosphere", "CodexPirateBloom", "CodexPirateColor", "CodexPirateSunRays"}) do
    local existing = Lighting:FindFirstChild(objectName)
    if existing then existing:Destroy() end
end
Lighting.ClockTime = 14.2
Lighting.Brightness = 2.7
Lighting.ExposureCompensation = 0.08
Lighting.Ambient = Color3.fromRGB(96, 119, 139)
Lighting.OutdoorAmbient = Color3.fromRGB(137, 155, 168)
Lighting.EnvironmentDiffuseScale = 0.42
Lighting.EnvironmentSpecularScale = 0.75
Lighting.ShadowSoftness = 0.32

local atmosphere = Instance.new("Atmosphere")
atmosphere.Name = "CodexPirateAtmosphere"
atmosphere.Color = Color3.fromRGB(199, 231, 255)
atmosphere.Decay = Color3.fromRGB(83, 136, 162)
atmosphere.Density = 0.24
atmosphere.Haze = 1.15
atmosphere.Glare = 0.08
atmosphere.Parent = Lighting

local bloom = Instance.new("BloomEffect")
bloom.Name = "CodexPirateBloom"
bloom.Intensity = 0.28
bloom.Size = 24
bloom.Threshold = 1.1
bloom.Parent = Lighting

local colorCorrection = Instance.new("ColorCorrectionEffect")
colorCorrection.Name = "CodexPirateColor"
colorCorrection.Brightness = 0.015
colorCorrection.Contrast = 0.08
colorCorrection.Saturation = 0.11
colorCorrection.TintColor = Color3.fromRGB(255, 248, 234)
colorCorrection.Parent = Lighting

local sunRays = Instance.new("SunRaysEffect")
sunRays.Name = "CodexPirateSunRays"
sunRays.Intensity = 0.055
sunRays.Spread = 0.82
sunRays.Parent = Lighting

Workspace:SetAttribute("PirateMapReady", true)
print("Pirate world ready: harbor lobby, four portals, themed zones, and Toolbox nature installed")
