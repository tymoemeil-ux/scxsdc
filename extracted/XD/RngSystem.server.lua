-- RNG Machine Server Script
-- Handles the RNG roll logic and places brainrots in player bases

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local NetFolder = ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Net")
local RngRollResult = NetFolder:WaitForChild("RngRollResult")
local RngRollRequest = NetFolder:WaitForChild("RngRollRequest")
local RngRollDone = NetFolder:WaitForChild("RngRollDone")

local AnimalService = require(game.ServerScriptService.Services.AnimalService)
local AnimalsData = require(ReplicatedStorage.Datas.Animals)
local RaritiesData = require(ReplicatedStorage.Datas.Rarities)
local PlotService = require(game.ServerScriptService.Services.PlotService)
local LuckService = require(game.ServerScriptService.Services.LuckService)

local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)

-- Rarity roll chances (1 in X)
-- Only main rarities, event/special rarities excluded
local RARITY_CHANCES = {
    {rarity = "Common",      chance = 5},      -- 1 in 2
    {rarity = "Rare",        chance = 3},     -- 1 in 5
    {rarity = "Epic",        chance = 3},     -- 1 in 10
    {rarity = "Legendary",   chance = 3},    -- 1 in 15
    {rarity = "Mythic",      chance = 3},    -- 1 in 20
    {rarity = "Brainrot God", chance = 2},  -- 1 in 25
	{rarity = "Secret",      chance = 3},  -- 1 in 40
	{rarity = "Admin",       chance = 2}, -- 1 in 30
	{rarity = "OG",      chance = 8},  -- 1 in 10
}

local LuckyBlocksData = require(ReplicatedStorage.Datas.LuckyBlocks)

-- Build lookup table of brainrots by rarity (excluding Lucky Blocks and event rarities)
local BrainrotsByRarity = {}
local EXCLUDED_RARITIES = {
    ["St Patrick's"] = true,
    ["War"] = true,
    ["Taco"] = true,
    ["Spooky"] = true,
    ["Festive"] = true,
    ["Valentines"] = true,
    ["Easter"] = true,
    ["Meme"] = true,
    ["Admin"] = true,
    ["OG"] = true,
}

for name, data in pairs(AnimalsData) do
    if data.Rarity and data.DisplayName and not LuckyBlocksData[name] and not EXCLUDED_RARITIES[data.Rarity] then
        if not BrainrotsByRarity[data.Rarity] then
            BrainrotsByRarity[data.Rarity] = {}
        end
        table.insert(BrainrotsByRarity[data.Rarity], {
            key = name,
            displayName = data.DisplayName,
            price = data.Price or 0,
        })
    end
end

-- Track cooldowns per player
local rollCooldowns = {}
local COOLDOWN_TIME = 5 -- seconds between rolls

local function rollRng(player)
    -- Cooldown check
    local now = tick()
    if rollCooldowns[player.UserId] and (now - rollCooldowns[player.UserId]) < COOLDOWN_TIME then
        return
    end

    -- Check if player has a plot
    local plot = PlotService.getPlot(player)
    if not plot then
        return
    end

    -- Check if player has a free podium
    local channel = Synchronizer:Get(player)
    if not channel then return end

    local animalPodiums = channel:Get("AnimalPodiums")
    if not animalPodiums then return end

    local hasFreePodium = false
    for _, podium in ipairs(plot.AnimalPodiums:GetChildren()) do
        local index = tonumber(podium.Name)
        if index and animalPodiums[index] == "Empty" then
            hasFreePodium = true
            break
        end
    end

    if not hasFreePodium then
        return
    end

    rollCooldowns[player.UserId] = now

    -- Roll for rarity using weighted random
    -- Higher rarity = lower chance, so we roll from rarest to commonest
    -- and the first one we "hit" wins
    local rolledRarity = "Common"
    local rolledChance = 2

    -- Check if x2 luck is active for Secret boost
    local luckMultiplier = LuckService:GetLuck()
    local isX2LuckActive = luckMultiplier >= 2

    for _, entry in ipairs(RARITY_CHANCES) do
        -- Check if this rarity has any brainrots
        if BrainrotsByRarity[entry.rarity] and #BrainrotsByRarity[entry.rarity] > 0 then
            local rollChance = entry.chance

            -- x2 luck: Secret becomes 1 in 1
            if isX2LuckActive and entry.rarity == "Secret" then
                rollChance = 1
            end

            if math.random(1, rollChance) == 1 then
                rolledRarity = entry.rarity
                rolledChance = rollChance
                break
            end
        end
    end

    -- Pick a random brainrot of that rarity
    local candidates = BrainrotsByRarity[rolledRarity] or {}
    if #candidates == 0 then
        -- Fallback to Common
        candidates = BrainrotsByRarity["Common"] or {}
        rolledRarity = "Common"
        rolledChance = 2
    end

    local chosen = candidates[math.random(1, #candidates)]
    if not chosen then return end

    -- Get rarity color
    local rarityColor = Color3.fromRGB(255, 255, 255)
    if RaritiesData[rolledRarity] then
        rarityColor = RaritiesData[rolledRarity].Color or rarityColor
    end

    -- Send result to client for animation
    RngRollResult:FireClient(player, {
        brainrotName = chosen.displayName,
        brainrotKey = chosen.key,
        rarity = rolledRarity,
        chance = rolledChance,
        rarityColor = {rarityColor.R, rarityColor.G, rarityColor.B},
    })

    -- Wait for animation to finish, then place the brainrot
    task.delay(4.5, function()
        if not player or not player.Parent then return end
        local success, err = pcall(function()
            AnimalService.spawnAnimalInBase(player, chosen.key, nil, nil)
        end)
        if not success then
            warn("[RngMachine] Failed to spawn brainrot:", err)
        end
    end)
end

-- Connect the ProximityPrompt
local rngMachine = workspace:FindFirstChild("Rng Machine")
if rngMachine then
    local rngMachineModel = rngMachine:FindFirstChild("RNGMachine")
    if rngMachineModel then
        local promptPart = rngMachineModel:FindFirstChild("Prompt")
        if promptPart then
            local prompt = promptPart:FindFirstChild("ProximityPrompt")
            if prompt then
                prompt.Triggered:Connect(function(player)
                    rollRng(player)
                end)
            end
        end
    end
end

-- Also listen for the remote request (backup)
RngRollRequest.OnServerEvent:Connect(function(player)
    rollRng(player)
end)

-- Clean up cooldowns when players leave
Players.PlayerRemoving:Connect(function(player)
    rollCooldowns[player.UserId] = nil
end)