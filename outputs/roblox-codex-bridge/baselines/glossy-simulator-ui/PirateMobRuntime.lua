local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local progression = ReplicatedStorage:FindFirstChild("CodexProgression") or Instance.new("Folder")
progression.Name = "CodexProgression"
progression.Parent = ReplicatedStorage
local mobAttackRemote = progression:FindFirstChild("MobAttack") or Instance.new("RemoteEvent")
mobAttackRemote.Name = "MobAttack"
mobAttackRemote.Parent = progression
local dodgeRemote = progression:FindFirstChild("Dodge") or Instance.new("RemoteEvent")
dodgeRemote.Name = "Dodge"
dodgeRemote.Parent = progression
local sprintRemote = progression:FindFirstChild("Sprint") or Instance.new("RemoteEvent")
sprintRemote.Name = "Sprint"
sprintRemote.Parent = progression

local CONFIGS = {
    PirateMob_DeckhandCrab = {
        displayName = "DECKHAND CRAB", level = 1, health = 65, damage = 8,
        speed = 7.5, attackRange = 5.5, aggroRange = 34, cooldown = 1.25, windup = 0.75,
        xp = 38, gate = 1, respawn = 4,
    },
    PirateMob_BoneRaider = {
        displayName = "BONE RAIDER", level = 3, health = 130, damage = 13,
        speed = 8.5, attackRange = 5.8, aggroRange = 38, cooldown = 1.05, windup = 0.65,
        xp = 72, gate = 1, respawn = 5,
    },
    PirateMob_CannonBrute = {
        displayName = "CANNON BRUTE", level = 6, health = 260, damage = 20,
        speed = 6.4, attackRange = 7.0, aggroRange = 43, cooldown = 1.5, windup = 1.0,
        xp = 135, gate = 2, respawn = 7,
    },
    PirateBoss_CaptainKraken = {
        displayName = "CAPTAIN KRAKEN", level = 10, health = 720, damage = 32,
        speed = 7.0, attackRange = 8.5, aggroRange = 52, cooldown = 1.2, windup = 1.15,
        xp = 360, gate = 2, boss = true, respawn = 15,
    },
}

local templates = {}
local spawnPivots = {}
local killRanks = {}
local dodgeTimes = {}
local sprintStates = {}

local function baseWalkSpeed(player)
    local data = player:FindFirstChild("GuiBaselineData")
    local level = data and data:FindFirstChild("WalkSpeed")
    return 16 + (level and level.Value or 0) * 2
end

sprintRemote.OnServerEvent:Connect(function(player, active)
    if type(active) ~= "boolean" then return end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end
    sprintStates[player] = active
    player:SetAttribute("IsSprinting", active)
    humanoid.WalkSpeed = baseWalkSpeed(player) * (active and 1.55 or 1)
end)

dodgeRemote.OnServerEvent:Connect(function(player, direction)
    if typeof(direction) ~= "Vector3" or direction.Magnitude < 0.2 then return end
    local now = os.clock()
    if now - (dodgeTimes[player] or 0) < 1.15 then return end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not root then return end
    dodgeTimes[player] = now
    player:SetAttribute("DodgingUntil", now + 0.42)
    local flat = Vector3.new(direction.X, 0, direction.Z)
    if flat.Magnitude < 0.1 then flat = root.CFrame.LookVector end
    flat = flat.Unit
    root.AssemblyLinearVelocity = Vector3.new(flat.X * 64, math.max(root.AssemblyLinearVelocity.Y, 4), flat.Z * 64)
    local attachment = Instance.new("Attachment")
    attachment.Name = "ServerDashAttachment"
    attachment.Parent = root
    local impulse = Instance.new("LinearVelocity")
    impulse.Name = "ServerDashImpulse"
    impulse.Attachment0 = attachment
    impulse.RelativeTo = Enum.ActuatorRelativeTo.World
    impulse.MaxForce = 75000
    impulse.VectorVelocity = Vector3.new(flat.X * 70, 4, flat.Z * 70)
    impulse.Parent = root
    task.delay(0.18, function()
        if impulse.Parent then impulse:Destroy() end
        if attachment.Parent then attachment:Destroy() end
    end)
end)

Players.PlayerRemoving:Connect(function(player)
    dodgeTimes[player] = nil
    sprintStates[player] = nil
end)

local function nearestTarget(position, range)
    local bestPlayer, bestRoot, bestHumanoid, bestDistance
    for _, player in ipairs(Players:GetPlayers()) do
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if root and humanoid and humanoid.Health > 0 then
            local delta = Vector3.new(root.Position.X - position.X, 0, root.Position.Z - position.Z)
            local distance = delta.Magnitude
            if distance <= range and (not bestDistance or distance < bestDistance) then
                bestPlayer, bestRoot, bestHumanoid, bestDistance = player, root, humanoid, distance
            end
        end
    end
    return bestPlayer, bestRoot, bestHumanoid, bestDistance
end

local function attackTelegraph(model, position, radius, duration, isBoss)
    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Exclude
    raycastParams.FilterDescendantsInstances = {model}
    raycastParams.IgnoreWater = false
    local groundHit = Workspace:Raycast(position + Vector3.new(0, 3, 0), Vector3.new(0, -28, 0), raycastParams)
    local groundY = groundHit and (groundHit.Position.Y + 0.1) or math.max(0.16, position.Y - 3)
    local warning = Instance.new("Part")
    warning.Name = "AttackWarning"
    warning.Shape = Enum.PartType.Cylinder
    warning.Anchored = true
    warning.CanCollide = false
    warning.CanTouch = false
    warning.CanQuery = false
    warning.CastShadow = false
    warning.Material = Enum.Material.Neon
    warning.Color = isBoss and Color3.fromRGB(255, 47, 120) or Color3.fromRGB(255, 73, 47)
    warning.Transparency = 0.48
    warning.Size = Vector3.new(0.12, radius * 0.55, radius * 0.55)
    warning.CFrame = CFrame.new(position.X, groundY, position.Z) * CFrame.Angles(0, 0, math.rad(90))
    warning.Parent = Workspace

    local highlight = Instance.new("Highlight")
    highlight.Name = "AttackTelegraph"
    highlight.Adornee = model
    highlight.FillColor = warning.Color
    highlight.FillTransparency = 0.48
    highlight.OutlineColor = Color3.fromRGB(255, 238, 104)
    highlight.OutlineTransparency = 0.05
    highlight.DepthMode = Enum.HighlightDepthMode.Occluded
    highlight.Parent = model

    TweenService:Create(warning, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = Vector3.new(0.12, radius * 2.15, radius * 2.15),
        Transparency = 0.72,
    }):Play()
    TweenService:Create(highlight, TweenInfo.new(duration), {FillTransparency = 0.72}):Play()
    return warning, highlight
end

local setupMob
setupMob = function(model, config, spawnPivot, rank)
    rank = math.max(0, tonumber(rank) or 0)
    local root = model:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then
        warn(model.Name .. " has no HumanoidRootPart")
        return
    end
    model.PrimaryPart = root
    model:SetAttribute("IsMob", true)
    local levelOffset = math.max(0, tonumber(model:GetAttribute("LevelOffset")) or 0)
    local healthMultiplier = math.max(0.1, tonumber(model:GetAttribute("HealthMultiplier")) or 1)
    local damageMultiplier = math.max(0.1, tonumber(model:GetAttribute("DamageMultiplier")) or 1)
    local rewardMultiplier = math.max(0.1, tonumber(model:GetAttribute("RewardMultiplier")) or 1)
    local effectiveLevel = math.max(1, tonumber(model:GetAttribute("LevelOverride")) or (config.level + levelOffset + rank))
    local isBoss = config.boss == true or model:GetAttribute("BossOverride") == true
    local healthScale = (1 + levelOffset * 0.2) * (1 + rank * 0.12) * healthMultiplier
    local damageScale = (1 + levelOffset * 0.1) * (1 + rank * 0.07) * damageMultiplier
    local rewardScale = (1 + levelOffset * 0.16) * (1 + rank * 0.08) * rewardMultiplier
    local effectiveHealth = math.floor(config.health * healthScale)
    local effectiveDamage = math.floor(config.damage * damageScale)
    model:SetAttribute("DisplayName", model:GetAttribute("DisplayNameOverride") or config.displayName)
    model:SetAttribute("MobLevel", effectiveLevel)
    model:SetAttribute("SpawnRank", rank)
    model:SetAttribute("XPReward", math.floor(config.xp * rewardScale))
    model:SetAttribute("CoinReward", math.max(4, math.floor(config.xp * 0.58 * rewardScale)))
    model:SetAttribute("GateIndex", tonumber(model:GetAttribute("GateOverride")) or config.gate)
    model:SetAttribute("IsBoss", isBoss)
    model:SetAttribute("AttackDamage", effectiveDamage)
    model:SetAttribute("GemReward", isBoss and (2 + (tonumber(model:GetAttribute("GateOverride")) or config.gate) + math.floor(rank / 3)) or math.floor(effectiveLevel / 6))
    model:SetAttribute("GemChance", isBoss and 1 or math.min(0.42, 0.08 + effectiveLevel * 0.025))
    model:SetAttribute("RespawnTime", tonumber(model:GetAttribute("RespawnOverride")) or config.respawn)

    root.Anchored = true
    root.CanCollide = false
    root.CanTouch = false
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
    humanoid.MaxHealth = effectiveHealth
    humanoid.Health = effectiveHealth
    humanoid.Parent = model
    CollectionService:AddTag(model, "CodexMob")

    local startedAt = os.clock()
    local lastAttack = 0
    local attacking = false

    local function beginAttack(player, targetRoot, targetHumanoid)
        if attacking or humanoid.Health <= 0 then return end
        attacking = true
        lastAttack = os.clock()
        local pivot = model:GetPivot()
        local targetFlat = Vector3.new(targetRoot.Position.X, pivot.Position.Y, targetRoot.Position.Z)
        model:PivotTo(CFrame.lookAt(pivot.Position, targetFlat))
        local warning, highlight = attackTelegraph(model, pivot.Position, config.attackRange, config.windup, isBoss)

        task.delay(config.windup, function()
            if warning then warning:Destroy() end
            if highlight then highlight:Destroy() end
            if not model.Parent or humanoid.Health <= 0 or not targetRoot.Parent or targetHumanoid.Health <= 0 then
                attacking = false
                return
            end
            local currentPosition = model:GetPivot().Position
            local delta = Vector3.new(targetRoot.Position.X - currentPosition.X, 0, targetRoot.Position.Z - currentPosition.Z)
            local dodging = (tonumber(player:GetAttribute("DodgingUntil")) or 0) > os.clock()
            if delta.Magnitude <= config.attackRange + 0.8 and not dodging then
                local faceTarget = Vector3.new(targetRoot.Position.X, currentPosition.Y, targetRoot.Position.Z)
                model:PivotTo(CFrame.lookAt(currentPosition, faceTarget) * CFrame.new(0, 0, -0.85))
                targetHumanoid:TakeDamage(effectiveDamage)
                mobAttackRemote:FireClient(player, effectiveDamage, model.Name)
            end
            task.delay(0.24, function() attacking = false end)
        end)
    end

    local connection
    connection = RunService.Heartbeat:Connect(function(deltaTime)
        if not model.Parent or humanoid.Health <= 0 then
            connection:Disconnect()
            return
        end
        local pivot = model:GetPivot()
        local player, targetRoot, targetHumanoid, distance = nearestTarget(pivot.Position, config.aggroRange)
        local now = os.clock()

        if targetRoot and distance then
            local targetFlat = Vector3.new(targetRoot.Position.X, pivot.Position.Y, targetRoot.Position.Z)
            if attacking then
                model:PivotTo(CFrame.lookAt(pivot.Position, targetFlat))
            elseif distance > config.attackRange then
                local direction = targetFlat - pivot.Position
                if direction.Magnitude > 0.01 then
                    local step = math.min(direction.Magnitude, config.speed * deltaTime)
                    local nextPosition = pivot.Position + direction.Unit * step
                    model:PivotTo(CFrame.lookAt(nextPosition, targetFlat)
                        * CFrame.new(0, math.sin(now * 5) * 0.035, 0))
                end
            elseif now - lastAttack >= config.cooldown then
                beginAttack(player, targetRoot, targetHumanoid)
            end
        else
            local spawnPosition = spawnPivot.Position
            local homeDelta = Vector3.new(spawnPosition.X - pivot.Position.X, 0, spawnPosition.Z - pivot.Position.Z)
            if homeDelta.Magnitude > 0.45 then
                local step = math.min(homeDelta.Magnitude, config.speed * 0.72 * deltaTime)
                local nextPosition = pivot.Position + homeDelta.Unit * step
                model:PivotTo(CFrame.lookAt(nextPosition, spawnPosition))
            else
                local idle = CFrame.new(spawnPosition + Vector3.new(0, math.sin((now - startedAt) * 2.1) * 0.12, 0))
                    * (spawnPivot - spawnPivot.Position)
                    * CFrame.Angles(0, math.sin((now - startedAt) * 0.9) * 0.05, 0)
                model:PivotTo(idle)
            end
        end
    end)

    humanoid.Died:Connect(function()
        if connection.Connected then connection:Disconnect() end
        local modelName = model.Name
        local nextRank = math.min(12, rank + 1)
        killRanks[modelName] = nextRank
        for _, descendant in ipairs(model:GetDescendants()) do
            if descendant:IsA("BasePart") and descendant ~= root then
                TweenService:Create(descendant, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                    Transparency = 1,
                    Size = descendant.Size * 0.68,
                }):Play()
            end
        end
        task.delay(0.38, function() if model.Parent then model:Destroy() end end)
        task.delay(tonumber(model:GetAttribute("RespawnTime")) or config.respawn, function()
            local replacement = templates[modelName]:Clone()
            replacement:PivotTo(spawnPivot)
            replacement.Parent = Workspace
            setupMob(replacement, config, spawnPivot, nextRank)
        end)
    end)
end

local mapDeadline = os.clock() + 20
while Workspace:GetAttribute("PirateMapReady") ~= true and os.clock() < mapDeadline do
    task.wait(0.1)
end

local registeredMobCount = 0
for _, model in ipairs(Workspace:GetChildren()) do
    if model:IsA("Model") then
        local modelName = model.Name
        local archetype = model:GetAttribute("MobArchetype") or modelName
        local config = CONFIGS[archetype]
        if config then
            templates[modelName] = model:Clone()
            templates[modelName].Parent = nil
            spawnPivots[modelName] = model:GetPivot()
            killRanks[modelName] = 0
            setupMob(model, config, spawnPivots[modelName], 0)
            registeredMobCount += 1
        end
    end
end

print("Pirate mob AI loaded: " .. registeredMobCount .. " active spawns")
