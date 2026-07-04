local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotes = ReplicatedStorage:FindFirstChild("GlossySimulatorGuiRemotes") or Instance.new("Folder")
remotes.Name = "GlossySimulatorGuiRemotes"
remotes.Parent = ReplicatedStorage

local action = remotes:FindFirstChild("Action") or Instance.new("RemoteFunction")
action.Name = "Action"
action.Parent = remotes

local upgrades = {
    WalkSpeed = {currency = "Gems", base = 5, step = 4, max = 10},
    Strength = {currency = "Gems", base = 8, step = 6, max = 10},
    XPMultiplier = {currency = "Gems", base = 12, step = 8, max = 10},
    CoinMultiplier = {currency = "Gems", base = 15, step = 10, max = 10},
    Health = {currency = "Gems", base = 10, step = 8, max = 10},
}

local function applyUpgradeEffects(player)
    local data = player:FindFirstChild("GuiBaselineData")
    if not data then return end

    local walkSpeedLevel = data:FindFirstChild("WalkSpeed") and data.WalkSpeed.Value or 0
    local strengthLevel = data:FindFirstChild("Strength") and data.Strength.Value or 0
    local xpLevel = data:FindFirstChild("XPMultiplier") and data.XPMultiplier.Value or 0
    local coinLevel = data:FindFirstChild("CoinMultiplier") and data.CoinMultiplier.Value or 0
    local healthLevel = data:FindFirstChild("Health") and data.Health.Value or 0

    player:SetAttribute("StrengthMultiplier", 1 + strengthLevel * 0.25)
    player:SetAttribute("XPMultiplier", 1 + xpLevel * 0.20)
    player:SetAttribute("CoinMultiplier", 1 + coinLevel * 0.20)

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if character and not humanoid then
        humanoid = character:WaitForChild("Humanoid", 5)
    end
    if humanoid then
        humanoid.WalkSpeed = 16 + walkSpeedLevel * 2
        local wasFullHealth = humanoid.Health >= humanoid.MaxHealth
        humanoid.MaxHealth = 100 + healthLevel * 20
        if wasFullHealth then
            humanoid.Health = humanoid.MaxHealth
        else
            humanoid.Health = math.min(humanoid.Health, humanoid.MaxHealth)
        end
    end
end

local function ensureValue(parent, className, name, value)
    local existing = parent:FindFirstChild(name)
    if existing then return existing end
    local item = Instance.new(className)
    item.Name = name
    item.Value = value
    item.Parent = parent
    return item
end

local function setupPlayer(player)
    local stats = player:FindFirstChild("leaderstats") or Instance.new("Folder")
    stats.Name = "leaderstats"
    stats.Parent = player
    ensureValue(stats, "IntValue", "Coins", 1250)
    ensureValue(stats, "IntValue", "Gems", 30)

    local data = player:FindFirstChild("GuiBaselineData") or Instance.new("Folder")
    data.Name = "GuiBaselineData"
    data.Parent = player
    for name in pairs(upgrades) do
        ensureValue(data, "IntValue", name, 0)
    end
    applyUpgradeEffects(player)
end

Players.PlayerAdded:Connect(function(player)
    setupPlayer(player)
    player.CharacterAdded:Connect(function()
        task.defer(applyUpgradeEffects, player)
    end)
end)
for _, player in ipairs(Players:GetPlayers()) do setupPlayer(player) end

local function stateFor(player)
    setupPlayer(player)
    local stats = player.leaderstats
    local data = player.GuiBaselineData
    local levels = {}
    local costs = {}
    for name, config in pairs(upgrades) do
        local level = data[name].Value
        levels[name] = level
        costs[name] = config.base + level * config.step
    end
    return {
        Coins = stats.Coins.Value,
        Gems = stats.Gems.Value,
        Levels = levels,
        Costs = costs,
    }
end

action.OnServerInvoke = function(player, verb, payload)
    if verb == "GetState" then
        return true, stateFor(player)
    end
    if verb ~= "BuyUpgrade" or type(payload) ~= "string" then
        return false, "Unknown action"
    end

    local config = upgrades[payload]
    if not config then return false, "Unknown upgrade" end
    setupPlayer(player)
    local levelValue = player.GuiBaselineData[payload]
    if levelValue.Value >= config.max then return false, "Max level" end

    local cost = config.base + levelValue.Value * config.step
    local currency = player.leaderstats:FindFirstChild(config.currency)
    if not currency or currency.Value < cost then
        return false, "Need " .. cost .. " " .. config.currency
    end
    currency.Value -= cost
    levelValue.Value += 1
    applyUpgradeEffects(player)
    return true, stateFor(player)
end

print("Glossy simulator GUI baseline server loaded")
