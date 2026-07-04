local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local DATASTORE_NAME = "CodexProgressionV1"
local MAX_AWARD = 100000

local remotes = ReplicatedStorage:FindFirstChild("CodexProgression") or Instance.new("Folder")
remotes.Name = "CodexProgression"
remotes.Parent = ReplicatedStorage

local levelUpRemote = remotes:FindFirstChild("LevelUp") or Instance.new("RemoteEvent")
levelUpRemote.Name = "LevelUp"
levelUpRemote.Parent = remotes

local debugAwardRemote = remotes:FindFirstChild("DebugAwardXP") or Instance.new("RemoteEvent")
debugAwardRemote.Name = "DebugAwardXP"
debugAwardRemote.Parent = remotes

local swordAttackRemote = remotes:FindFirstChild("SwordAttack") or Instance.new("RemoteEvent")
swordAttackRemote.Name = "SwordAttack"
swordAttackRemote.Parent = remotes

local hitConfirmRemote = remotes:FindFirstChild("HitConfirm") or Instance.new("RemoteEvent")
hitConfirmRemote.Name = "HitConfirm"
hitConfirmRemote.Parent = remotes

local rewardDropRemote = remotes:FindFirstChild("RewardDrop") or Instance.new("RemoteEvent")
rewardDropRemote.Name = "RewardDrop"
rewardDropRemote.Parent = remotes

local swordDropRemote = remotes:FindFirstChild("SwordDrop") or Instance.new("RemoteEvent")
swordDropRemote.Name = "SwordDrop"
swordDropRemote.Parent = remotes

local globalLootRemote = remotes:FindFirstChild("GlobalLootAnnouncement") or Instance.new("RemoteEvent")
globalLootRemote.Name = "GlobalLootAnnouncement"
globalLootRemote.Parent = remotes

local apiFolder = ServerStorage:FindFirstChild("CodexProgressionAPI") or Instance.new("Folder")
apiFolder.Name = "CodexProgressionAPI"
apiFolder.Parent = ServerStorage

-- Future mob scripts call AwardXP:Fire(player, baseXP, "MobName").
local awardXPEvent = apiFolder:FindFirstChild("AwardXP") or Instance.new("BindableEvent")
awardXPEvent.Name = "AwardXP"
awardXPEvent.Parent = apiFolder

local inventoryTemplates = ServerStorage:FindFirstChild("CodexInventoryTemplates") or Instance.new("Folder")
inventoryTemplates.Name = "CodexInventoryTemplates"
inventoryTemplates.Parent = ServerStorage

local function findImportedSword()
    local direct = Workspace:FindFirstChild("SwordKodland2022")
    if direct and direct:IsA("Tool") then return direct end
    for _, descendant in ipairs(Workspace:GetDescendants()) do
        if descendant:IsA("Tool") and descendant.Name == "SwordKodland2022" then
            return descendant
        end
    end
    return nil
end

local importedSword = findImportedSword()
if importedSword and not inventoryTemplates:FindFirstChild(importedSword.Name) then
    importedSword:SetAttribute("BaseDamage", 12)
    importedSword:SetAttribute("Rarity", "Rare")
    importedSword:SetAttribute("RarityColor", Color3.fromRGB(78, 174, 255))
    importedSword:SetAttribute("StarterWeapon", true)
    importedSword.ToolTip = "12 base damage"
    for _, descendant in ipairs(importedSword:GetDescendants()) do
        if descendant:IsA("Script") or descendant:IsA("LocalScript") then
            descendant.Disabled = true
        end
    end
    importedSword.Parent = inventoryTemplates
end

for _, tool in ipairs(inventoryTemplates:GetChildren()) do
    if tool:IsA("Tool") then
        if not tool:GetAttribute("BaseDamage") then tool:SetAttribute("BaseDamage", 12) end
        if not tool:GetAttribute("Rarity") then tool:SetAttribute("Rarity", "Rare") end
        if typeof(tool:GetAttribute("RarityColor")) ~= "Color3" then
            tool:SetAttribute("RarityColor", Color3.fromRGB(78, 174, 255))
        end
        if tool.Name == "SwordKodland2022" then tool:SetAttribute("StarterWeapon", true) end
    end
end

local SWORD_SPECS = {
    {name = "Reef Cutter", damage = 18, rarity = "Uncommon", color = Color3.fromRGB(65, 236, 141), mesh = "PolygonDungeon_Weapons_SM_Wep_Cutlass_01"},
    {name = "Coral Fang", damage = 23, rarity = "Rare", color = Color3.fromRGB(68, 181, 255), mesh = "PolygonDungeon_Weapons_SM_Wep_Goblin_Machete_Spikes_01"},
    {name = "Marrow Sabre", damage = 31, rarity = "Rare", color = Color3.fromRGB(126, 198, 255), mesh = "PolygonDungeon_Weapons_SM_Wep_Greatsword_Curved_01"},
    {name = "Soulwake", damage = 40, rarity = "Epic", color = Color3.fromRGB(185, 83, 255), mesh = "PolygonDungeon_Weapons_SM_Wep_Ornate_Sword_01"},
    {name = "Ember Cutlass", damage = 52, rarity = "Epic", color = Color3.fromRGB(255, 92, 61), mesh = "PolygonDungeon_Weapons_SM_Wep_GreatSword_01"},
    {name = "Fortress Cleaver", damage = 66, rarity = "Legendary", color = Color3.fromRGB(255, 196, 38), mesh = "PolygonDungeon_Weapons_SM_Wep_Greatsword_Round_01"},
    {name = "Tyrant Edge", damage = 82, rarity = "Mythic", color = Color3.fromRGB(255, 61, 153), mesh = "PolygonDungeon_Weapons_SM_Wep_Ornate_Spikes_Long_01"},
    {name = "Riftblade", damage = 98, rarity = "Mythic", color = Color3.fromRGB(137, 71, 255), mesh = "PolygonDungeon_Weapons_SM_Wep_Crystal_Ornate_Straightsword_01"},
    {name = "Kraken's Oath", damage = 122, rarity = "Mythic", color = Color3.fromRGB(41, 222, 255), mesh = "PolygonDungeon_Weapons_SM_Wep_Ornate_Sword_02"},
    {name = "Abyssal Sovereign", damage = 165, rarity = "Insane", color = Color3.fromRGB(255, 47, 120), mesh = "PolygonDungeon_Weapons_SM_Wep_Crysta_Halberdl_01", announce = true},
    {name = "Celestial Corsair", damage = 220, rarity = "Insane", color = Color3.fromRGB(103, 255, 244), mesh = "PolygonDungeon_Weapons_SM_Wep_Crystal_Axe_Large_01", announce = true},
}

local swordSpecByName = {}
for _, spec in ipairs(SWORD_SPECS) do swordSpecByName[spec.name] = spec end

local baseSwordTemplate = inventoryTemplates:FindFirstChild("SwordKodland2022")
if not baseSwordTemplate then
    for _, child in ipairs(inventoryTemplates:GetChildren()) do
        if child:IsA("Tool") then
            baseSwordTemplate = child
            break
        end
    end
end

local weaponLibrary = ServerStorage:FindFirstChild("CodexSyntyWeaponLibrary")

local function createSwordVariant(spec)
    local sourceMesh = weaponLibrary and weaponLibrary:FindFirstChild(spec.mesh, true)
    if sourceMesh and sourceMesh:IsA("MeshPart") then
        local tool = Instance.new("Tool")
        tool.RequiresHandle = true
        local handle = sourceMesh:Clone()
        handle.Name = "Handle"
        handle.Anchored = false
        handle.Massless = true
        handle.CanCollide = false
        handle.CanTouch = false
        handle.CanQuery = false
        handle.Parent = tool
        tool.Grip = CFrame.new(0, -handle.Size.Y * 0.34, 0)
        return tool
    end
    return baseSwordTemplate and baseSwordTemplate:Clone() or nil
end

local function styleSword(tool, spec)
    tool.Name = spec.name
    tool.ToolTip = tostring(spec.damage) .. " damage | " .. spec.rarity
    tool.CanBeDropped = false
    tool:SetAttribute("BaseDamage", spec.damage)
    tool:SetAttribute("Rarity", spec.rarity)
    tool:SetAttribute("RarityColor", spec.color)
    tool:SetAttribute("BossDropOnly", true)
    tool:SetAttribute("AnnounceGlobal", spec.announce == true)
    local handle = tool:FindFirstChild("Handle", true)
    for _, descendant in ipairs(tool:GetDescendants()) do
        if descendant:IsA("LuaSourceContainer") then
            descendant:Destroy()
        elseif descendant:IsA("BasePart") then
            local isHandle = descendant == handle or string.find(string.lower(descendant.Name), "handle")
            descendant.Color = isHandle and Color3.fromRGB(42, 50, 64) or spec.color
            descendant.Material = (spec.rarity == "Insane" or spec.rarity == "Mythic") and Enum.Material.Neon or Enum.Material.Metal
            descendant.CanCollide = false
            descendant.CanTouch = false
        end
    end
    if handle and (spec.rarity == "Insane" or spec.rarity == "Mythic") then
        local light = Instance.new("PointLight")
        light.Name = "RarityGlow"
        light.Color = spec.color
        light.Brightness = spec.rarity == "Insane" and 2.2 or 1.2
        light.Range = spec.rarity == "Insane" and 13 or 8
        light.Parent = handle
    end
end

if baseSwordTemplate or weaponLibrary then
    for _, spec in ipairs(SWORD_SPECS) do
        if not inventoryTemplates:FindFirstChild(spec.name) then
            local variant = createSwordVariant(spec)
            if variant then
                styleSword(variant, spec)
                variant.Parent = inventoryTemplates
            end
        end
    end
end

local BOSS_DROPS = {
    CaptainClaw = {
        {name = "Coral Fang", chance = 0.035},
        {name = "Reef Cutter", chance = 0.16},
    },
    AdmiralMarrow = {
        {name = "Soulwake", chance = 0.025},
        {name = "Marrow Sabre", chance = 0.12},
    },
    SiegeMasterFlint = {
        {name = "Tyrant Edge", chance = 0.008},
        {name = "Fortress Cleaver", chance = 0.025},
        {name = "Ember Cutlass", chance = 0.08},
    },
    CaptainKraken = {
        {name = "Celestial Corsair", chance = 0.0006},
        {name = "Abyssal Sovereign", chance = 0.003},
        {name = "Kraken's Oath", chance = 0.018},
        {name = "Riftblade", chance = 0.06},
    },
}

local function grantBossSword(player, swordName, bossName)
    local template = inventoryTemplates:FindFirstChild(swordName)
    local backpack = player:FindFirstChildOfClass("Backpack")
    if not template or not backpack then return false end
    local reward = template:Clone()
    reward:SetAttribute("DroppedBy", bossName)
    reward.Parent = backpack
    local starterGear = player:FindFirstChild("StarterGear")
    if starterGear and not starterGear:FindFirstChild(swordName) then
        reward:Clone().Parent = starterGear
    end
    local spec = swordSpecByName[swordName]
    swordDropRemote:FireClient(player, {
        SwordName = swordName,
        Rarity = spec and spec.rarity or "Rare",
        Color = spec and spec.color or Color3.fromRGB(78, 174, 255),
        Damage = spec and spec.damage or 12,
        BossName = bossName,
    })
    if spec and spec.announce then
        globalLootRemote:FireAllClients({
            PlayerName = player.DisplayName,
            SwordName = swordName,
            Rarity = spec.rarity,
            Color = spec.color,
        })
    end
    return true
end

local function rollBossDrop(player, targetModel)
    local bossId = tostring(targetModel:GetAttribute("BossId") or "")
    local drops = BOSS_DROPS[bossId]
    if not drops then return nil end
    for _, drop in ipairs(drops) do
        if math.random() <= drop.chance and grantBossSword(player, drop.name, tostring(targetModel:GetAttribute("DisplayName") or bossId)) then
            return drop.name
        end
    end
    return nil
end

local function xpNeededFor(level)
    return math.floor(100 * (1.24 ^ math.max(0, level - 1)))
end

local function gemsForLevel(level)
    return 1 + math.floor(math.max(0, level - 1) / 4)
end

local function ensureValue(parent, className, name, defaultValue)
    local existing = parent:FindFirstChild(name)
    if existing then return existing end
    local value = Instance.new(className)
    value.Name = name
    value.Value = defaultValue
    value.Parent = parent
    return value
end

local function getPlayerData(player)
    local stats = player:FindFirstChild("leaderstats") or Instance.new("Folder")
    stats.Name = "leaderstats"
    stats.Parent = player
    local gems = ensureValue(stats, "IntValue", "Gems", 30)
    ensureValue(stats, "IntValue", "Coins", 1250)
    local levelStat = ensureValue(stats, "IntValue", "Level", 1)

    local progression = player:FindFirstChild("ProgressionData") or Instance.new("Folder")
    progression.Name = "ProgressionData"
    progression.Parent = player
    local level = ensureValue(progression, "IntValue", "Level", levelStat.Value)
    local xp = ensureValue(progression, "IntValue", "XP", 0)
    local needed = ensureValue(progression, "IntValue", "XPNeeded", xpNeededFor(level.Value))
    local lastReward = ensureValue(progression, "IntValue", "LastGemReward", 0)
    levelStat.Value = level.Value

    return {
        folder = progression,
        level = level,
        xp = xp,
        needed = needed,
        lastReward = lastReward,
        gems = gems,
        levelStat = levelStat,
    }
end

local store = DataStoreService:GetDataStore(DATASTORE_NAME)

local function loadPlayer(player)
    local data = getPlayerData(player)
    local ok, saved = false, nil
    if not RunService:IsStudio() then
        ok, saved = pcall(function()
            return store:GetAsync("player_" .. player.UserId)
        end)
    end

    if ok and type(saved) == "table" then
        data.level.Value = math.max(1, tonumber(saved.Level) or 1)
        data.xp.Value = math.max(0, tonumber(saved.XP) or 0)
        data.gems.Value = math.max(0, tonumber(saved.Gems) or data.gems.Value)
        player:SetAttribute("DamageDealt", math.max(0, tonumber(saved.DamageDealt) or 0))
    end

    if player:GetAttribute("DamageDealt") == nil then player:SetAttribute("DamageDealt", 0) end
    if player:GetAttribute("PetMultiplier") == nil then player:SetAttribute("PetMultiplier", 1) end

    data.needed.Value = xpNeededFor(data.level.Value)
    data.levelStat.Value = data.level.Value
    player:SetAttribute("ProgressionLoaded", true)
end

local function savePlayer(player)
    if not player:GetAttribute("ProgressionLoaded") then return end
    if RunService:IsStudio() then return end
    local data = getPlayerData(player)
    pcall(function()
        store:SetAsync("player_" .. player.UserId, {
            Level = data.level.Value,
            XP = data.xp.Value,
            Gems = data.gems.Value,
            DamageDealt = math.max(0, tonumber(player:GetAttribute("DamageDealt")) or 0),
        })
    end)
end

local function hasTool(player, toolName)
    local backpack = player:FindFirstChildOfClass("Backpack")
    local character = player.Character
    return (backpack and backpack:FindFirstChild(toolName))
        or (character and character:FindFirstChild(toolName))
end

local function grantStarterTools(player)
    local backpack = player:WaitForChild("Backpack", 10)
    if not backpack then return end
    for _, template in ipairs(inventoryTemplates:GetChildren()) do
        if template:IsA("Tool") and template:GetAttribute("StarterWeapon") == true and not hasTool(player, template.Name) then
            template:Clone().Parent = backpack
        end
    end
end

local function awardXP(player, baseAmount, reason)
    if not player or player.Parent ~= Players then return {levels = 0, gems = 0, xp = 0} end
    local numericAmount = math.clamp(math.floor(tonumber(baseAmount) or 0), 0, MAX_AWARD)
    if numericAmount <= 0 then return {levels = 0, gems = 0, xp = 0} end

    local data = getPlayerData(player)
    local multiplier = math.max(1, tonumber(player:GetAttribute("XPMultiplier")) or 1)
    local awarded = math.max(1, math.floor(numericAmount * multiplier))
    data.xp.Value += awarded

    local gainedLevels = 0
    local totalGemReward = 0
    while data.xp.Value >= data.needed.Value and gainedLevels < 50 do
        data.xp.Value -= data.needed.Value
        data.level.Value += 1
        gainedLevels += 1

        local reward = gemsForLevel(data.level.Value)
        totalGemReward += reward
        data.gems.Value += reward
        data.lastReward.Value = reward
        data.needed.Value = xpNeededFor(data.level.Value)
    end

    data.levelStat.Value = data.level.Value
    if gainedLevels > 0 then
        levelUpRemote:FireClient(player, data.level.Value, totalGemReward)
    end

    data.folder:SetAttribute("LastXPAward", awarded)
    data.folder:SetAttribute("LastXPReason", tostring(reason or "Gameplay"))
    return {levels = gainedLevels, gems = totalGemReward, xp = awarded}
end

awardXPEvent.Event:Connect(awardXP)

debugAwardRemote.OnServerEvent:Connect(function(player)
    if RunService:IsStudio() then
        awardXP(player, 35, "Studio test")
    end
end)

local attackTimes = {}

local function findHumanoidFromPart(part)
    local model = part:FindFirstAncestorOfClass("Model")
    if not model then return nil, nil end
    return model:FindFirstChildOfClass("Humanoid"), model
end

swordAttackRemote.OnServerEvent:Connect(function(player)
    local now = os.clock()
    if now - (attackTimes[player] or 0) < 0.48 then return end
    attackTimes[player] = now

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local tool
    if character then
        for _, child in ipairs(character:GetChildren()) do
            if child:IsA("Tool") and child:GetAttribute("BaseDamage") then
                tool = child
                break
            end
        end
    end
    if not character or not humanoid or humanoid.Health <= 0 or not root or not tool or not tool:IsA("Tool") then
        return
    end

    local overlap = OverlapParams.new()
    overlap.FilterType = Enum.RaycastFilterType.Exclude
    overlap.FilterDescendantsInstances = {character}
    overlap.MaxParts = 40

    local hitboxCFrame = root.CFrame * CFrame.new(0, 0, -3.6)
    local parts = Workspace:GetPartBoundsInBox(hitboxCFrame, Vector3.new(6.5, 5.5, 7.2), overlap)
    local hitHumanoids = {}
    local targetsHit = 0
    local baseDamage = math.max(1, tonumber(tool:GetAttribute("BaseDamage")) or 12)
    local strengthMultiplier = math.max(1, tonumber(player:GetAttribute("StrengthMultiplier")) or 1)
    local damage = math.floor(baseDamage * strengthMultiplier)

    for _, part in ipairs(parts) do
        local targetHumanoid, targetModel = findHumanoidFromPart(part)
        if targetHumanoid and targetModel ~= character and targetHumanoid.Health > 0 and not hitHumanoids[targetHumanoid] then
            hitHumanoids[targetHumanoid] = true
            targetsHit += 1

            local previousHealth = targetHumanoid.Health
            local creator = targetHumanoid:FindFirstChild("creator") or Instance.new("ObjectValue")
            creator.Name = "creator"
            creator.Value = player
            creator.Parent = targetHumanoid
            game:GetService("Debris"):AddItem(creator, 3)

            targetHumanoid:TakeDamage(damage)
            local actualDamage = math.max(0, previousHealth - targetHumanoid.Health)
            player:SetAttribute("DamageDealt", (tonumber(player:GetAttribute("DamageDealt")) or 0) + actualDamage)
            local targetRoot = targetModel:FindFirstChild("HumanoidRootPart") or targetModel.PrimaryPart or part
            local wasKilled = previousHealth > 0 and targetHumanoid.Health <= 0
            if wasKilled then
                local progressionReward = awardXP(player, tonumber(targetModel:GetAttribute("XPReward")) or 25, targetModel.Name)
                local gateIndex = math.max(1, tonumber(targetModel:GetAttribute("GateIndex")) or 1)
                local isBoss = targetModel:GetAttribute("IsBoss") == true
                local baseCoins = tonumber(targetModel:GetAttribute("CoinReward"))
                    or math.max(1, math.floor(targetHumanoid.MaxHealth * (0.28 + gateIndex * 0.04)))
                if isBoss then baseCoins *= 4 end
                local coinMultiplier = math.max(1, tonumber(player:GetAttribute("CoinMultiplier")) or 1)
                local awardedCoins = math.max(1, math.floor(baseCoins * coinMultiplier))
                local stats = player:FindFirstChild("leaderstats")
                local coins = stats and stats:FindFirstChild("Coins")
                if coins then coins.Value += awardedCoins end
                local mobGems = 0
                local gemReward = math.max(0, math.floor(tonumber(targetModel:GetAttribute("GemReward")) or 0))
                local gemChance = math.clamp(tonumber(targetModel:GetAttribute("GemChance")) or 0, 0, 1)
                if gemReward > 0 and math.random() <= gemChance then
                    mobGems = gemReward
                    local gems = stats and stats:FindFirstChild("Gems")
                    if gems then gems.Value += mobGems end
                end
                local healRatio = isBoss and 0.3 or 0.12
                humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * healRatio)
                rewardDropRemote:FireClient(player, targetRoot.Position, {
                    Coins = awardedCoins,
                    Gems = progressionReward.gems + mobGems,
                    Levels = progressionReward.levels,
                    XP = progressionReward.xp,
                    MobName = targetModel.Name,
                    IsBoss = isBoss,
                })
                if isBoss then rollBossDrop(player, targetModel) end
            end
            hitConfirmRemote:FireClient(player, math.max(1, math.floor(actualDamage)), targetRoot.Position, wasKilled)

            if targetsHit >= 4 then break end
        end
    end
end)

local function setupPlayer(player)
    loadPlayer(player)
    player.CharacterAdded:Connect(function()
        task.wait(0.25)
        grantStarterTools(player)
    end)
    if player.Character then
        task.defer(grantStarterTools, player)
    end
end

Players.PlayerAdded:Connect(setupPlayer)
for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(setupPlayer, player)
end

Players.PlayerRemoving:Connect(savePlayer)
Players.PlayerRemoving:Connect(function(player)
    attackTimes[player] = nil
end)
game:BindToClose(function()
    for _, player in ipairs(Players:GetPlayers()) do
        savePlayer(player)
    end
end)

task.spawn(function()
    while task.wait(60) do
        for _, player in ipairs(Players:GetPlayers()) do
            savePlayer(player)
        end
    end
end)

print("Codex progression and inventory server loaded")
