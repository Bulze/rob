local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local MOB_NAME = "FirstMob_MeadowFang"
local sourceMob = Workspace:FindFirstChild(MOB_NAME)
if not sourceMob or not sourceMob:IsA("Model") then
    warn("Meadow Fang model is missing")
    return
end

sourceMob:SetAttribute("DisplayName", "MEADOW FANG")
sourceMob:SetAttribute("XPReward", 55)
sourceMob:SetAttribute("GateIndex", 1)
sourceMob:SetAttribute("IsBoss", false)
sourceMob:SetAttribute("RespawnTime", 4)

local template = sourceMob:Clone()
template.Parent = nil

local function corner(parent, radius)
    local value = Instance.new("UICorner")
    value.CornerRadius = UDim.new(0, radius)
    value.Parent = parent
end

local function stroke(parent, thickness)
    local value = Instance.new("UIStroke")
    value.Color = Color3.fromRGB(9, 16, 28)
    value.Thickness = thickness
    value.Parent = parent
end

local function buildHealthBar(model, root, humanoid, heightOffset)
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "MobHealthGui"
    billboard.Adornee = root
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 130
    billboard.Size = UDim2.fromOffset(250, 66)
    billboard.Enabled = true
    billboard.StudsOffsetWorldSpace = Vector3.new(0, heightOffset, 0)
    billboard.Parent = root

    local nameLabel = Instance.new("TextLabel")
    nameLabel.BackgroundTransparency = 1
    nameLabel.Size = UDim2.new(1, 0, 0, 30)
    nameLabel.Text = model:GetAttribute("DisplayName") or "MEADOW FANG"
    nameLabel.Font = Enum.Font.GothamBlack
    nameLabel.TextSize = 22
    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLabel.TextStrokeColor3 = Color3.fromRGB(8, 14, 26)
    nameLabel.TextStrokeTransparency = 0
    nameLabel.Parent = billboard

    local back = Instance.new("Frame")
    back.Position = UDim2.fromOffset(8, 34)
    back.Size = UDim2.new(1, -16, 0, 25)
    back.BackgroundColor3 = Color3.fromRGB(30, 37, 52)
    back.ClipsDescendants = true
    back.Parent = billboard
    corner(back, 10)
    stroke(back, 4)

    local fill = Instance.new("Frame")
    fill.Name = "Fill"
    fill.Size = UDim2.fromScale(1, 1)
    fill.BackgroundColor3 = Color3.fromRGB(76, 238, 103)
    fill.Parent = back
    corner(fill, 8)
    local fillGradient = Instance.new("UIGradient")
    fillGradient.Color = ColorSequence.new(Color3.fromRGB(126, 255, 113), Color3.fromRGB(14, 176, 70))
    fillGradient.Rotation = 90
    fillGradient.Parent = fill

    local healthText = Instance.new("TextLabel")
    healthText.BackgroundTransparency = 1
    healthText.Size = UDim2.fromScale(1, 1)
    healthText.Font = Enum.Font.GothamBlack
    healthText.TextSize = 15
    healthText.TextColor3 = Color3.fromRGB(255, 255, 255)
    healthText.TextStrokeColor3 = Color3.fromRGB(8, 14, 26)
    healthText.TextStrokeTransparency = 0
    healthText.ZIndex = 3
    healthText.Parent = back

    local function renderHealth()
        local ratio = math.clamp(humanoid.Health / math.max(1, humanoid.MaxHealth), 0, 1)
        healthText.Text = string.format("%d / %d HP", math.ceil(humanoid.Health), math.ceil(humanoid.MaxHealth))
        TweenService:Create(fill, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = UDim2.fromScale(ratio, 1),
        }):Play()
    end

    humanoid.HealthChanged:Connect(renderHealth)
    renderHealth()
end

local function setupMob(model)
    local root = model:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then
        warn("Meadow Fang root is missing")
        return
    end
    model.PrimaryPart = root
    root.Anchored = true
    root.CanCollide = false
    root.CanQuery = false
    root.Transparency = 1

    for _, descendant in ipairs(model:GetDescendants()) do
        if descendant:IsA("BasePart") and descendant ~= root then
            descendant.Anchored = true
            descendant.CanCollide = false
            descendant.CanTouch = false
            descendant.CanQuery = true
            descendant.CastShadow = true
        end
    end

    local humanoid = model:FindFirstChildOfClass("Humanoid") or Instance.new("Humanoid")
    humanoid.Name = "MobHumanoid"
    humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    humanoid.BreakJointsOnDeath = false
    humanoid.RequiresNeck = false
    humanoid.MaxHealth = 75
    humanoid.Health = humanoid.MaxHealth
    humanoid.Parent = model
    local boxCFrame, boxSize = model:GetBoundingBox()
    local modelTop = boxCFrame.Position.Y + boxSize.Y * 0.5
    local barHeight = math.max(4.8, modelTop - root.Position.Y + 1.35)
    buildHealthBar(model, root, humanoid, barHeight)

    local spawnPivot = model:GetPivot()
    local startedAt = os.clock()
    local idleConnection
    idleConnection = RunService.Heartbeat:Connect(function()
        if not model.Parent or humanoid.Health <= 0 then
            idleConnection:Disconnect()
            return
        end
        local elapsed = os.clock() - startedAt
        model:PivotTo(spawnPivot
            * CFrame.new(0, math.sin(elapsed * 2.2) * 0.15, 0)
            * CFrame.Angles(0, math.sin(elapsed * 1.25) * 0.055, math.sin(elapsed * 2.2) * 0.018))
    end)

    humanoid.Died:Connect(function()
        if idleConnection.Connected then idleConnection:Disconnect() end
        for _, descendant in ipairs(model:GetDescendants()) do
            if descendant:IsA("BasePart") and descendant ~= root then
                TweenService:Create(descendant, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                    Transparency = 1,
                    Size = descendant.Size * 0.72,
                }):Play()
            end
        end
        local respawnDelay = tonumber(model:GetAttribute("RespawnTime")) or 4
        task.delay(0.35, function()
            if model.Parent then model:Destroy() end
        end)
        task.delay(respawnDelay, function()
            local replacement = template:Clone()
            replacement:PivotTo(spawnPivot)
            replacement.Parent = Workspace
            setupMob(replacement)
        end)
    end)
end

setupMob(sourceMob)
print("Meadow Fang mob runtime loaded")
