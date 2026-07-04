local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local AssetService = game:GetService("AssetService")
local InsertService = game:GetService("InsertService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPack = game:GetService("StarterPack")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local BRIDGE_URL = "http://127.0.0.1:8734"
local POLL_SECONDS = 1.5
local PLUGIN_VERSION = "0.5-safe-image-upload"

local toolbar = plugin:CreateToolbar("Codex")
local connectButton = toolbar:CreateButton("Codex Bridge", "Connect Roblox Studio to Codex Bridge", "")
local runOnceButton = toolbar:CreateButton("Run Once", "Fetch and run pending Codex tasks once", "")

local connected = false
local running = false
local recentLogs = {}
local request

local function notify(title, text)
    table.insert(recentLogs, {
        level = "info",
        message = title .. ": " .. text,
        time = os.time(),
    })
    while #recentLogs > 40 do
        table.remove(recentLogs, 1)
    end

    print("[RobloxCodexBridge] " .. title .. ": " .. text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title,
            Text = text,
            Duration = 3,
        })
    end)
end

local function serializeVector3(value)
    return { value.X, value.Y, value.Z }
end

local function serializeColor3(value)
    return {
        math.floor(value.R * 255),
        math.floor(value.G * 255),
        math.floor(value.B * 255),
    }
end

local function summarizeInstance(instance)
    local item = {
        name = instance.Name,
        className = instance.ClassName,
    }

    if instance:IsA("BasePart") then
        item.position = serializeVector3(instance.Position)
        item.size = serializeVector3(instance.Size)
        item.color = serializeColor3(instance.Color)
        item.anchored = instance.Anchored
        item.material = instance.Material.Name
    end

    if instance:IsA("LuaSourceContainer") then
        item.sourceLength = #instance.Source
    end

    return item
end

local function studioSnapshot()
    local workspaceChildren = {}
    for _, child in ipairs(Workspace:GetChildren()) do
        if child.ClassName ~= "Terrain" and child.Name ~= "Camera" then
            table.insert(workspaceChildren, summarizeInstance(child))
        end
        if #workspaceChildren >= 80 then
            break
        end
    end

    local services = {
        ServerScriptService = #ServerScriptService:GetChildren(),
        ReplicatedStorage = #ReplicatedStorage:GetChildren(),
        ServerStorage = #ServerStorage:GetChildren(),
        StarterGui = #StarterGui:GetChildren(),
        StarterPack = #StarterPack:GetChildren(),
        Lighting = #Lighting:GetChildren(),
    }

    return {
        placeId = game.PlaceId,
        jobId = game.JobId,
        bridgePluginVersion = PLUGIN_VERSION,
        isRunning = RunService:IsRunning(),
        isEditMode = not RunService:IsRunning(),
        capabilities = {
            "createEditableMesh",
            "uploadImageAsset",
            "deleteByName",
            "deleteClass",
            "createPremiumSimulatorTemplate",
        },
        workspaceCount = #Workspace:GetChildren(),
        workspace = workspaceChildren,
        services = services,
    }
end

local function sendSnapshot()
    request("POST", "/studio/snapshot", {
        snapshot = studioSnapshot(),
        logs = recentLogs,
    })
    recentLogs = {}
end

function request(method, path, body)
    local ok, result = pcall(function()
        local response = HttpService:RequestAsync({
            Url = BRIDGE_URL .. path,
            Method = method,
            Headers = {
                ["Content-Type"] = "application/json",
            },
            Body = body and HttpService:JSONEncode(body) or nil,
        })

        if not response.Success then
            error(response.StatusCode .. " " .. response.StatusMessage .. " " .. response.Body)
        end

        if response.Body == "" then
            return {}
        end

        return HttpService:JSONDecode(response.Body)
    end)

    if not ok then
        return nil, tostring(result)
    end

    return result, nil
end

local function parseColor(value)
    if typeof(value) == "table" then
        return Color3.fromRGB(value[1] or 255, value[2] or 255, value[3] or 255)
    end

    if typeof(value) == "string" and string.sub(value, 1, 1) == "#" and #value == 7 then
        local r = tonumber(string.sub(value, 2, 3), 16) or 255
        local g = tonumber(string.sub(value, 4, 5), 16) or 255
        local b = tonumber(string.sub(value, 6, 7), 16) or 255
        return Color3.fromRGB(r, g, b)
    end

    return Color3.fromRGB(255, 255, 255)
end

local function vector3FromArray(value, fallback)
    if typeof(value) ~= "table" then
        return fallback
    end

    return Vector3.new(value[1] or fallback.X, value[2] or fallback.Y, value[3] or fallback.Z)
end

local function parentFromName(name)
    if name == "Workspace" or name == nil then
        return Workspace
    end

    if name == "ServerScriptService" then
        return ServerScriptService
    end

    if name == "ReplicatedStorage" then
        return ReplicatedStorage
    end

    if name == "ServerStorage" then
        return ServerStorage
    end

    if name == "StarterGui" then
        return StarterGui
    end

    if name == "StarterPack" then
        return StarterPack
    end

    if name == "Lighting" then
        return Lighting
    end

    return Workspace:FindFirstChild(name, true) or Workspace
end

local function materialFromName(name)
    if typeof(name) ~= "string" then
        return Enum.Material.Plastic
    end

    local ok, material = pcall(function()
        return Enum.Material[name]
    end)

    if ok and material then
        return material
    end

    return Enum.Material.Plastic
end

local function applyProperties(instance, properties)
    if typeof(properties) ~= "table" then
        return
    end

    for property, value in pairs(properties) do
        instance[property] = value
    end
end

local function makePart(parent, name, position, size, color, material, shape)
    local part = Instance.new("Part")
    part.Name = name
    part.Anchored = true
    part.Size = size
    part.Position = position
    part.Color = color
    part.Material = material or Enum.Material.SmoothPlastic
    if shape == "Ball" then
        part.Shape = Enum.PartType.Ball
    elseif shape == "Cylinder" then
        part.Shape = Enum.PartType.Cylinder
    end
    part.Parent = parent
    return part
end

local function createEditableMeshPart(op)
    if typeof(op.vertices) ~= "table" or typeof(op.faces) ~= "table" then
        error("createEditableMesh requires vertices and faces")
    end

    local editableMesh = AssetService:CreateEditableMesh()
    local vertexIds = {}
    local minBound = Vector3.new(math.huge, math.huge, math.huge)
    local maxBound = Vector3.new(-math.huge, -math.huge, -math.huge)

    for index, vertex in ipairs(op.vertices) do
        local v = vector3FromArray(vertex, Vector3.new(0, 0, 0))
        vertexIds[index] = editableMesh:AddVertex(v)
        minBound = Vector3.new(math.min(minBound.X, v.X), math.min(minBound.Y, v.Y), math.min(minBound.Z, v.Z))
        maxBound = Vector3.new(math.max(maxBound.X, v.X), math.max(maxBound.Y, v.Y), math.max(maxBound.Z, v.Z))
    end

    for _, face in ipairs(op.faces) do
        local a = vertexIds[face[1]]
        local b = vertexIds[face[2]]
        local c = vertexIds[face[3]]
        if a and b and c then
            editableMesh:AddTriangle(a, b, c)
        end
        local d = vertexIds[face[4]]
        if a and c and d then
            editableMesh:AddTriangle(a, c, d)
        end
    end

    local meshPart = AssetService:CreateMeshPartAsync(Content.fromObject(editableMesh))
    meshPart.Name = op.name or "CodexEditableMesh"
    meshPart.Anchored = op.anchored ~= false
    meshPart.Color = parseColor(op.color)
    meshPart.Material = materialFromName(op.material)
    meshPart.Position = vector3FromArray(op.position, Vector3.new(0, 5, 0))
    if typeof(op.size) == "table" then
        meshPart.Size = vector3FromArray(op.size, meshPart.Size)
    else
        local generatedSize = maxBound - minBound
        if generatedSize.Magnitude > 0 then
            meshPart.Size = generatedSize
        end
    end
    meshPart.Parent = parentFromName(op.parent)
    applyProperties(meshPart, op.properties)
    return "created editable mesh " .. meshPart.Name
end

local function makeText(parent, name, text, studsOffset, size, color)
    local adornee = parent:IsA("BasePart") and parent or parent:FindFirstChildWhichIsA("BasePart")
    if not adornee then
        return nil
    end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = name
    billboard.Adornee = adornee
    billboard.AlwaysOnTop = true
    billboard.Size = UDim2.new(0, size.X, 0, size.Y)
    billboard.StudsOffset = studsOffset
    billboard.Parent = adornee

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Text = text
    label.TextColor3 = color or Color3.fromRGB(255, 255, 255)
    label.TextScaled = true
    label.Font = Enum.Font.GothamBlack
    label.TextStrokeTransparency = 0.35
    label.Parent = billboard
    return billboard
end

local function addGlow(part, color)
    local light = Instance.new("PointLight")
    light.Color = color or part.Color
    light.Brightness = 2
    light.Range = 24
    light.Parent = part

    local particles = Instance.new("ParticleEmitter")
    particles.Color = ColorSequence.new(color or part.Color)
    particles.LightEmission = 0.7
    particles.Rate = 8
    particles.Lifetime = NumberRange.new(1.2, 2)
    particles.Speed = NumberRange.new(0.5, 1.5)
    particles.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.25),
        NumberSequenceKeypoint.new(1, 0),
    })
    particles.Parent = part
end

local function makePetModel(parent, name, position, bodyColor, accentColor, scale)
    local model = Instance.new("Model")
    model.Name = name
    model.Parent = parent
    local s = scale or 1
    local body = makePart(model, "Body", position, Vector3.new(5, 4, 5) * s, bodyColor, Enum.Material.SmoothPlastic)
    local head = makePart(model, "Head", position + Vector3.new(0, 3.7 * s, -1.4 * s), Vector3.new(4.2, 4.2, 4.2) * s, bodyColor, Enum.Material.SmoothPlastic)
    makePart(model, "EyeL", head.Position + Vector3.new(-1.05 * s, 0.45 * s, -2.15 * s), Vector3.new(0.55, 0.55, 0.22) * s, Color3.fromRGB(5, 8, 15), Enum.Material.Neon)
    makePart(model, "EyeR", head.Position + Vector3.new(1.05 * s, 0.45 * s, -2.15 * s), Vector3.new(0.55, 0.55, 0.22) * s, Color3.fromRGB(5, 8, 15), Enum.Material.Neon)
    makePart(model, "EarL", head.Position + Vector3.new(-1.75 * s, 2.25 * s, 0), Vector3.new(1.4, 2.4, 1.4) * s, bodyColor, Enum.Material.SmoothPlastic)
    makePart(model, "EarR", head.Position + Vector3.new(1.75 * s, 2.25 * s, 0), Vector3.new(1.4, 2.4, 1.4) * s, bodyColor, Enum.Material.SmoothPlastic)
    makePart(model, "Tail", body.Position + Vector3.new(0, 0.8 * s, 3.4 * s), Vector3.new(1.2, 1.2, 4.2) * s, accentColor, Enum.Material.Neon)
    makePart(model, "Aura", body.Position + Vector3.new(0, -2.2 * s, 0), Vector3.new(8, 0.35, 8) * s, accentColor, Enum.Material.Neon, "Cylinder")
    addGlow(body, accentColor)
    makeText(head, "PetName", name, Vector3.new(0, 4.5 * s, 0), Vector2.new(190, 44), accentColor)
    return model
end

local function makeMachine(parent, name, position, color, label)
    local model = Instance.new("Model")
    model.Name = name
    model.Parent = parent
    local base = makePart(model, "Base", position, Vector3.new(16, 9, 10), color, Enum.Material.Metal)
    makePart(model, "Screen", position + Vector3.new(0, 2, -5.2), Vector3.new(13, 5.5, 0.5), Color3.fromRGB(8, 13, 25), Enum.Material.Neon)
    local halo = makePart(model, "Halo", position + Vector3.new(0, 6.7, 0), Vector3.new(12, 0.8, 12), color, Enum.Material.Neon, "Cylinder")
    addGlow(halo, color)
    makeText(base, "Label", label or name, Vector3.new(0, 8, 0), Vector2.new(230, 52), Color3.fromRGB(255, 255, 255))
    return model
end

local function makeEgg(parent, name, position, color, price)
    local model = Instance.new("Model")
    model.Name = name
    model.Parent = parent
    local pedestal = makePart(model, "Pedestal", position, Vector3.new(13, 3, 13), Color3.fromRGB(30, 41, 59), Enum.Material.Metal, "Cylinder")
    makePart(model, "EggLower", position + Vector3.new(0, 4.5, 0), Vector3.new(7, 7, 7), color, Enum.Material.SmoothPlastic, "Ball")
    local top = makePart(model, "EggGlow", position + Vector3.new(0, 8.6, 0), Vector3.new(5.4, 4.6, 5.4), color:Lerp(Color3.fromRGB(255, 255, 255), 0.25), Enum.Material.Neon, "Ball")
    addGlow(top, color)
    makeText(pedestal, "EggLabel", name .. "\n" .. tostring(price) .. " coins", Vector3.new(0, 8, 0), Vector2.new(220, 70), Color3.fromRGB(255, 255, 255))
    return model
end

local function createPremiumSimulatorTemplate()
    for _, child in ipairs(Workspace:GetChildren()) do
        if child.ClassName ~= "Terrain" and child.Name ~= "Camera" then
            child:Destroy()
        end
    end

    for _, service in ipairs({ServerScriptService, StarterGui, ReplicatedStorage}) do
        for _, child in ipairs(service:GetChildren()) do
            if string.find(child.Name, "Premium") or string.find(child.Name, "Production") or string.find(child.Name, "Simulator") then
                child:Destroy()
            end
        end
    end

    Lighting.ClockTime = 14.5
    Lighting.Brightness = 3
    Lighting.Ambient = Color3.fromRGB(120, 135, 165)
    Lighting.OutdoorAmbient = Color3.fromRGB(165, 190, 255)

    local world = Instance.new("Folder")
    world.Name = "PremiumSimulatorWorld"
    world.Parent = Workspace
    local zones = Instance.new("Folder")
    zones.Name = "Zones"
    zones.Parent = world
    local eggs = Instance.new("Folder")
    eggs.Name = "Eggs"
    eggs.Parent = world
    local machines = Instance.new("Folder")
    machines.Name = "Machines"
    machines.Parent = world
    local pets = Instance.new("Folder")
    pets.Name = "PetModels"
    pets.Parent = world
    local decor = Instance.new("Folder")
    decor.Name = "Decor"
    decor.Parent = world

    local spawn = Instance.new("SpawnLocation")
    spawn.Name = "PremiumSpawn"
    spawn.Anchored = true
    spawn.Position = Vector3.new(0, 3, 0)
    spawn.Size = Vector3.new(14, 1, 14)
    spawn.Color = Color3.fromRGB(34, 197, 94)
    spawn.Material = Enum.Material.Neon
    spawn.Parent = world

    makePart(world, "LobbyIsland", Vector3.new(0, 0, 0), Vector3.new(125, 2, 125), Color3.fromRGB(104, 211, 145), Enum.Material.Grass)
    makePart(world, "GlossyMainRoad", Vector3.new(0, 1.2, -80), Vector3.new(22, 0.55, 180), Color3.fromRGB(248, 250, 252), Enum.Material.SmoothPlastic)
    local hub = makePart(world, "NeonHubRing", Vector3.new(0, 2.4, 0), Vector3.new(72, 1, 72), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, "Cylinder")
    addGlow(hub, Color3.fromRGB(56, 189, 248))
    makeText(hub, "Title", "CODEx SIMULATOR\nPREMIUM FOUNDATION", Vector3.new(0, 11, 0), Vector2.new(420, 96), Color3.fromRGB(255, 255, 255))

    local zoneData = {
        {"Candy Meadow", Vector3.new(0, 0, -130), Color3.fromRGB(249, 168, 212), 0},
        {"Neon Cave", Vector3.new(0, 0, -235), Color3.fromRGB(124, 58, 237), 500},
        {"Sky Garden", Vector3.new(0, 0, -340), Color3.fromRGB(56, 189, 248), 2500},
        {"Void Arcade", Vector3.new(0, 0, -445), Color3.fromRGB(15, 23, 42), 10000},
    }

    for index, data in ipairs(zoneData) do
        local name, pos, color, cost = data[1], data[2], data[3], data[4]
        local zone = Instance.new("Folder")
        zone.Name = "Zone" .. tostring(index) .. "_" .. string.gsub(name, " ", "")
        zone.Parent = zones
        local ground = makePart(zone, "Ground", pos, Vector3.new(112, 2, 88), color, Enum.Material.SmoothPlastic)
        makeText(ground, "ZoneLabel", name .. "\nUnlock: " .. tostring(cost), Vector3.new(0, 12, 0), Vector2.new(320, 76), Color3.fromRGB(255, 255, 255))
        local gate = makePart(zone, "Gate", pos + Vector3.new(0, 9, 43), Vector3.new(48, 18, 3), Color3.fromRGB(250, 204, 21), Enum.Material.Neon)
        addGlow(gate, Color3.fromRGB(250, 204, 21))
        makePart(zone, "UnlockPad", pos + Vector3.new(0, 2, 34), Vector3.new(22, 1, 13), Color3.fromRGB(34, 197, 94), Enum.Material.Neon)
        makeMachine(zone, "RewardChest", pos + Vector3.new(32, 6, -14), Color3.fromRGB(245, 158, 11), "MEGA CHEST")
        for i = 1, 7 do
            local x = -36 + (i - 1) * 12
            local coin = makePart(zone, "CoinPile_" .. tostring(i), pos + Vector3.new(x, 3, -30 - ((i % 2) * 10)), Vector3.new(6, 2.4, 6), Color3.fromRGB(250, 204, 21), Enum.Material.Neon, "Cylinder")
            addGlow(coin, Color3.fromRGB(250, 204, 21))
        end
    end

    makeMachine(machines, "UpgradeMachine", Vector3.new(-36, 6, 26), Color3.fromRGB(56, 189, 248), "UPGRADES")
    makeMachine(machines, "RebirthShrine", Vector3.new(36, 6, 26), Color3.fromRGB(168, 85, 247), "REBIRTH")
    makeMachine(machines, "DailyChest", Vector3.new(0, 6, 42), Color3.fromRGB(245, 158, 11), "DAILY CHEST")
    makeMachine(machines, "PetIndex", Vector3.new(-52, 6, -24), Color3.fromRGB(236, 72, 153), "PET INDEX")
    makeMachine(machines, "PortalHub", Vector3.new(52, 6, -24), Color3.fromRGB(34, 211, 238), "WORLDS")

    makeEgg(eggs, "Starter Egg", Vector3.new(-28, 2, -42), Color3.fromRGB(254, 243, 199), 100)
    makeEgg(eggs, "Meme Egg", Vector3.new(0, 2, -42), Color3.fromRGB(251, 113, 133), 500)
    makeEgg(eggs, "Galaxy Egg", Vector3.new(28, 2, -42), Color3.fromRGB(129, 140, 248), 2500)

    makePetModel(pets, "Cube Cat", Vector3.new(-38, 7, -78), Color3.fromRGB(249, 168, 212), Color3.fromRGB(236, 72, 153), 1.15)
    makePetModel(pets, "Neon Dog", Vector3.new(0, 7, -80), Color3.fromRGB(56, 189, 248), Color3.fromRGB(34, 211, 238), 1.2)
    makePetModel(pets, "Void Dragon", Vector3.new(38, 8, -78), Color3.fromRGB(124, 58, 237), Color3.fromRGB(250, 204, 21), 1.3)

    for i, x in ipairs({-58, -46, 46, 58, -62, 62}) do
        local z = i <= 4 and -12 or -70
        makePart(decor, "TreeTrunk_" .. i, Vector3.new(x, 3, z), Vector3.new(3, 6, 3), Color3.fromRGB(120, 53, 15), Enum.Material.Wood)
        makePart(decor, "TreeTop_" .. i, Vector3.new(x, 8, z), Vector3.new(9, 9, 9), Color3.fromRGB(22, 163, 74), Enum.Material.SmoothPlastic, "Ball")
    end

    local serverScript = Instance.new("Script")
    serverScript.Name = "PremiumSimulatorRuntime"
    serverScript.Source = [[
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotes = Instance.new("Folder")
remotes.Name = "PremiumRemotes"
remotes.Parent = ReplicatedStorage
local HatchEvent = Instance.new("RemoteEvent")
HatchEvent.Name = "HatchEvent"
HatchEvent.Parent = remotes
local NotifyEvent = Instance.new("RemoteEvent")
NotifyEvent.Name = "NotifyEvent"
NotifyEvent.Parent = remotes

local function notify(player, text)
    NotifyEvent:FireClient(player, text)
end

local function setup(player)
    local stats = Instance.new("Folder")
    stats.Name = "leaderstats"
    stats.Parent = player
    for _, spec in ipairs({{"Coins", 500}, {"Gems", 0}, {"Rebirths", 0}, {"Power", 1}}) do
        local value = Instance.new("IntValue")
        value.Name = spec[1]
        value.Value = spec[2]
        value.Parent = stats
    end
    local pets = Instance.new("Folder")
    pets.Name = "Pets"
    pets.Parent = player
end

Players.PlayerAdded:Connect(setup)

local function stat(player, name)
    local stats = player:FindFirstChild("leaderstats")
    return stats and stats:FindFirstChild(name)
end

local function mult(player)
    local pets = player:FindFirstChild("Pets")
    local boost = 1
    if pets then
        for _, pet in ipairs(pets:GetChildren()) do
            boost += (pet:GetAttribute("Multiplier") or 1) * 0.25
        end
    end
    local rebirths = stat(player, "Rebirths")
    return boost + ((rebirths and rebirths.Value or 0) * 0.75)
end

local function touchContains(nameFragment, callback)
    for _, inst in ipairs(workspace:GetDescendants()) do
        if inst:IsA("BasePart") and string.find(inst.Name, nameFragment) then
            local debounce = {}
            inst.Touched:Connect(function(hit)
                local player = Players:GetPlayerFromCharacter(hit.Parent)
                if not player or debounce[player] then return end
                debounce[player] = true
                callback(player, inst)
                task.delay(0.35, function() debounce[player] = nil end)
            end)
        end
    end
end

touchContains("CoinPile", function(player)
    local coins = stat(player, "Coins")
    if coins then coins.Value += math.floor(12 * mult(player)) end
end)

touchContains("RewardChest", function(player)
    local coins = stat(player, "Coins")
    local gems = stat(player, "Gems")
    if coins then coins.Value += math.floor(150 * mult(player)) end
    if gems then gems.Value += 3 end
    notify(player, "Chest claimed")
end)

touchContains("RebirthShrine", function(player)
    local coins = stat(player, "Coins")
    local rebirths = stat(player, "Rebirths")
    local cost = 1200 + ((rebirths and rebirths.Value or 0) * 800)
    if coins and rebirths and coins.Value >= cost then
        coins.Value = 0
        rebirths.Value += 1
        notify(player, "Rebirth complete")
    else
        notify(player, "Need " .. cost .. " coins")
    end
end)

touchContains("UpgradeMachine", function(player)
    local coins = stat(player, "Coins")
    local power = stat(player, "Power")
    if coins and power and coins.Value >= 250 then
        coins.Value -= 250
        power.Value += 1
        notify(player, "Power upgraded")
    end
end)

local eggs = {
    ["Starter Egg"] = {price = 100, pets = {{"Cube Cat","Common",1.2},{"Happy Dog","Rare",1.8},{"Candy Bat","Epic",2.6}}},
    ["Meme Egg"] = {price = 500, pets = {{"Doge","Rare",2.2},{"Banana Boss","Epic",3.5},{"Side Eye Cat","Legendary",5}}},
    ["Galaxy Egg"] = {price = 2500, pets = {{"Star Fox","Epic",5},{"Void Dragon","Legendary",8},{"Cosmic Angel","Mythic",13}}},
}

for eggName, config in pairs(eggs) do
    local egg = workspace:FindFirstChild(eggName, true)
    local part = egg and egg:FindFirstChild("EggGlow", true)
    if part then
        local prompt = Instance.new("ProximityPrompt")
        prompt.ActionText = "Hatch"
        prompt.ObjectText = eggName .. " - " .. config.price .. " coins"
        prompt.HoldDuration = 0.35
        prompt.MaxActivationDistance = 14
        prompt.Parent = part
        prompt.Triggered:Connect(function(player)
            local coins = stat(player, "Coins")
            if not coins or coins.Value < config.price then
                notify(player, "Need " .. config.price .. " coins")
                return
            end
            coins.Value -= config.price
            local pick = config.pets[math.random(1, #config.pets)]
            local pet = Instance.new("StringValue")
            pet.Name = pick[1]
            pet.Value = pick[2]
            pet:SetAttribute("Multiplier", pick[3])
            pet.Parent = player:FindFirstChild("Pets")
            HatchEvent:FireClient(player, pick[1], pick[2], pick[3])
        end)
    end
end
print("Premium simulator runtime loaded")
]]
    serverScript.Parent = ServerScriptService

    local client = Instance.new("LocalScript")
    client.Name = "PremiumSimulatorHUD"
    client.Source = [[
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "PremiumSimulatorHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 640, 0, 82)
frame.Position = UDim2.new(0.5, -320, 0, 16)
frame.BackgroundColor3 = Color3.fromRGB(10, 15, 30)
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 18)
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(56, 189, 248)
stroke.Thickness = 2
stroke.Parent = frame

local label = Instance.new("TextLabel")
label.BackgroundTransparency = 1
label.Size = UDim2.new(1, -26, 1, 0)
label.Position = UDim2.new(0, 13, 0, 0)
label.Font = Enum.Font.GothamBlack
label.TextScaled = true
label.TextColor3 = Color3.new(1, 1, 1)
label.Parent = frame

local toast = Instance.new("TextLabel")
toast.Size = UDim2.new(0, 520, 0, 60)
toast.Position = UDim2.new(0.5, -260, 0, 110)
toast.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
toast.TextColor3 = Color3.new(1, 1, 1)
toast.TextScaled = true
toast.Font = Enum.Font.GothamBlack
toast.Visible = false
toast.Parent = gui
Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 16)

local function show(text)
    toast.Text = text
    toast.Visible = true
    toast.TextTransparency = 0
    TweenService:Create(toast, TweenInfo.new(0.2), {Position = UDim2.new(0.5, -260, 0, 122)}):Play()
    task.delay(2.25, function()
        toast.Visible = false
        toast.Position = UDim2.new(0.5, -260, 0, 110)
    end)
end

local function update()
    local stats = player:FindFirstChild("leaderstats")
    if not stats then return end
    label.Text = "Coins " .. stats.Coins.Value .. "   Gems " .. stats.Gems.Value .. "   Rebirths " .. stats.Rebirths.Value .. "   Power " .. stats.Power.Value
end

local stats = player:WaitForChild("leaderstats")
for _, value in ipairs(stats:GetChildren()) do
    value.Changed:Connect(update)
end
update()

local remotes = ReplicatedStorage:WaitForChild("PremiumRemotes")
remotes.NotifyEvent.OnClientEvent:Connect(show)
remotes.HatchEvent.OnClientEvent:Connect(function(pet, rarity, multiplier)
    show("Hatched " .. rarity .. " " .. pet .. " x" .. multiplier)
end)
]]
    client.Parent = StarterGui

    return "created premium simulator template"
end

local function applyOp(op)
    if op.op == "message" then
        notify("Codex", tostring(op.text or "Message received"))
        return "message"
    end

    if op.op == "deleteByName" then
        local name = op.name
        if typeof(name) ~= "string" then
            error("deleteByName requires name")
        end
        local count = 0
        for _, root in ipairs({Workspace, ServerScriptService, ReplicatedStorage, ServerStorage, StarterGui, StarterPack, Lighting}) do
            for _, child in ipairs(root:GetDescendants()) do
                if child.Name == name or string.find(child.Name, name) then
                    child:Destroy()
                    count += 1
                end
            end
        end
        return "deleted " .. tostring(count) .. " instances matching " .. name
    end

    if op.op == "deleteClass" then
        local className = op.className
        if typeof(className) ~= "string" then
            error("deleteClass requires className")
        end
        local count = 0
        for _, root in ipairs({Workspace, ServerScriptService, ReplicatedStorage, ServerStorage, StarterGui, StarterPack, Lighting}) do
            for _, child in ipairs(root:GetDescendants()) do
                if child.ClassName == className then
                    child:Destroy()
                    count += 1
                end
            end
        end
        return "deleted " .. tostring(count) .. " " .. className .. " instances"
    end

    if op.op == "createPremiumSimulatorTemplate" then
        return createPremiumSimulatorTemplate()
    end

    if op.op == "clearWorkspace" then
        if op.confirm ~= true then
            error("clearWorkspace requires confirm=true")
        end

        for _, child in ipairs(Workspace:GetChildren()) do
            if child.ClassName ~= "Terrain" and child.Name ~= "Camera" then
                child:Destroy()
            end
        end
        return "cleared Workspace"
    end

    if op.op == "createFolder" then
        local folder = Instance.new("Folder")
        folder.Name = op.name or "CodexFolder"
        folder.Parent = parentFromName(op.parent)
        return "created folder " .. folder.Name
    end

    if op.op == "createModel" then
        local model = Instance.new("Model")
        model.Name = op.name or "CodexModel"
        model.Parent = parentFromName(op.parent)
        return "created model " .. model.Name
    end

    if op.op == "createPart" then
        local part = Instance.new("Part")
        part.Name = op.name or "CodexPart"
        part.Anchored = op.anchored ~= false
        part.Size = vector3FromArray(op.size, Vector3.new(4, 1, 4))
        part.Position = vector3FromArray(op.position, Vector3.new(0, 5, 0))
        part.Color = parseColor(op.color)
        part.Material = materialFromName(op.material)

        if op.shape == "Ball" then
            part.Shape = Enum.PartType.Ball
        elseif op.shape == "Cylinder" then
            part.Shape = Enum.PartType.Cylinder
        else
            part.Shape = Enum.PartType.Block
        end

        part.Parent = parentFromName(op.parent)
        applyProperties(part, op.properties)
        return "created part " .. part.Name
    end

    if op.op == "createEditableMesh" then
        local ok, result = pcall(function()
            return createEditableMeshPart(op)
        end)
        if ok then
            return result
        end

        local fallback = Instance.new("Part")
        fallback.Name = (op.name or "CodexEditableMesh") .. "_MeshApiFallback"
        fallback.Anchored = op.anchored ~= false
        fallback.Size = vector3FromArray(op.size, Vector3.new(4, 4, 4))
        fallback.Position = vector3FromArray(op.position, Vector3.new(0, 5, 0))
        fallback.Color = parseColor(op.color)
        fallback.Material = materialFromName(op.material)
        fallback.Parent = parentFromName(op.parent)
        return "editable mesh failed, created fallback part: " .. tostring(result)
    end

    if op.op == "uploadImageAsset" then
        if typeof(op.uri) ~= "string" or not string.match(op.uri, "^rbxasset://") then
            error("uploadImageAsset requires an rbxasset:// URI")
        end

        local editableImage = AssetService:CreateEditableImageAsync(Content.fromUri(op.uri))
        if not editableImage then
            error("Roblox could not create EditableImage from " .. op.uri)
        end

        local result, assetIdOrError = AssetService:CreateAssetAsync(editableImage, Enum.AssetType.Image, {
            Name = op.name or "Codex GUI Image",
            Description = op.description or "Generated by Roblox Codex Bridge",
        })
        editableImage:Destroy()

        if result ~= Enum.CreateAssetResult.Success then
            error("image upload failed: " .. tostring(result) .. " " .. tostring(assetIdOrError))
        end

        return {
            op = "uploadImageAsset",
            name = op.name or "Codex GUI Image",
            assetId = tostring(assetIdOrError),
            uri = "rbxassetid://" .. tostring(assetIdOrError),
        }
    end

    if op.op == "createSpawn" then
        local spawn = Instance.new("SpawnLocation")
        spawn.Name = op.name or "CodexSpawn"
        spawn.Anchored = true
        spawn.Size = vector3FromArray(op.size, Vector3.new(8, 1, 8))
        spawn.Position = vector3FromArray(op.position, Vector3.new(0, 3, 0))
        spawn.Color = parseColor(op.color or "#22c55e")
        spawn.Parent = parentFromName(op.parent)
        return "created spawn " .. spawn.Name
    end

    if op.op == "createScript" then
        local scriptInstance = Instance.new("Script")
        scriptInstance.Name = op.name or "CodexScript"
        scriptInstance.Source = op.source or "-- generated by Codex"
        scriptInstance.Parent = parentFromName(op.parent or "ServerScriptService")
        return "created script " .. scriptInstance.Name
    end

    if op.op == "createLocalScript" then
        local scriptInstance = Instance.new("LocalScript")
        scriptInstance.Name = op.name or "CodexLocalScript"
        scriptInstance.Source = op.source or "-- generated by Codex"
        scriptInstance.Parent = parentFromName(op.parent or "StarterGui")
        return "created local script " .. scriptInstance.Name
    end

    if op.op == "insertAsset" then
        local assetId = tonumber(op.assetId)
        if not assetId then
            error("insertAsset requires assetId")
        end
        local asset = InsertService:LoadAsset(assetId)
        asset.Name = op.name or asset.Name
        asset.Parent = parentFromName(op.parent)
        return "inserted asset " .. tostring(assetId)
    end

    if op.op == "setProperty" then
        local target = Workspace:FindFirstChild(op.target or "", true)
            or ServerScriptService:FindFirstChild(op.target or "", true)
            or ReplicatedStorage:FindFirstChild(op.target or "", true)
            or ServerStorage:FindFirstChild(op.target or "", true)
            or StarterGui:FindFirstChild(op.target or "", true)
            or StarterPack:FindFirstChild(op.target or "", true)
            or Lighting:FindFirstChild(op.target or "", true)
        if not target then
            error("target not found: " .. tostring(op.target))
        end
        target[op.property] = op.value
        return "set " .. target.Name .. "." .. tostring(op.property)
    end

    error("unknown op: " .. tostring(op.op))
end

local function executeTask(task)
    local details = {}
    local ok, err = pcall(function()
        for index, op in ipairs(task.ops or {}) do
            details[index] = applyOp(op)
        end
    end)

    request("POST", "/tasks/" .. task.id .. "/result", {
        ok = ok,
        message = ok and "Executed " .. tostring(#details) .. " ops" or tostring(err),
        details = details,
    })

    if ok then
        notify("Codex task done", task.title or task.id)
    else
        notify("Codex task failed", tostring(err))
    end

    sendSnapshot()
end

local function pollOnce()
    if RunService:IsRunning() then
        sendSnapshot()
        return
    end

    local payload, err = request("GET", "/tasks/pending?limit=5")
    if not payload then
        notify("Bridge offline", err)
        return
    end

    for _, task in ipairs(payload.tasks or {}) do
        executeTask(task)
    end

    sendSnapshot()
end

local function startLoop()
    if running then
        return
    end

    running = true
    task.spawn(function()
        while connected do
            pollOnce()
            task.wait(POLL_SECONDS)
        end
        running = false
    end)
end

local function connectBridge()
    if connected then
        return true
    end

    local health, err = request("GET", "/health")
    if not health then
        connected = false
        connectButton:SetActive(false)
        notify("Bridge not reachable", err)
        return false
    end

    connected = true
    connectButton:SetActive(true)
    notify("Codex Bridge connected", "Polling " .. BRIDGE_URL)
    sendSnapshot()
    startLoop()
    return true
end

local function disconnectBridge()
    connected = false
    connectButton:SetActive(connected)

    notify("Codex Bridge disconnected", "Polling stopped")
end

connectButton.Click:Connect(function()
    if connected then
        disconnectBridge()
    else
        connectBridge()
    end
end)

runOnceButton.Click:Connect(function()
    pollOnce()
end)

notify("Codex Bridge loaded", "Trying local bridge")
task.defer(function()
    task.wait(1)
    connectBridge()
end)
