local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local dodgeFolder = ReplicatedStorage:WaitForChild("DodgeGame")
local startRemote = dodgeFolder:WaitForChild("StartDodgeGame")
local finishRemote = dodgeFolder:WaitForChild("FinishDodgeGame")
local timerRemote = dodgeFolder:WaitForChild("TimerUpdate")

-- Arena references
local arena = workspace:WaitForChild("DodgeArena")
local platform = arena:WaitForChild("Platform")
local killZone = arena:WaitForChild("KillZone")
local fallingBlocksFolder = arena:WaitForChild("FallingBlocks")

-- Difficulty settings
local DIFFICULTY_SETTINGS = {
    Easy = {
        survivalTime = 15,
        blockSpawnRate = 0.5, -- seconds between block spawns
        blockFallSpeed = 50,
        maxBlocks = 15,
        minReward = 2000000, -- 2M
        maxReward = 5000000, -- 5M
        rewardLabel = "2M-5M/s",
    },
    Medium = {
        survivalTime = 30,
        blockSpawnRate = 0.35,
        blockFallSpeed = 65,
        maxBlocks = 25,
        minReward = 10000000, -- 10M
        maxReward = 30000000, -- 30M
        rewardLabel = "10M-30M/s",
    },
    Hard = {
        survivalTime = 50,
        blockSpawnRate = 0.2,
        blockFallSpeed = 80,
        maxBlocks = 40,
        minReward = 50000000, -- 50M
        maxReward = 100000000, -- 100M
        rewardLabel = "50M-100M/s",
    },
}

-- Track active games per player
local activeGames = {}

-- Brainrot secret names for randomization
local BRAINROT_NAMES = {
    "Skibidi Secret", "Rizz Brainrot", "Sigma Aura", "Ohio Power",
    "Gyatt Crystal", "Fanum Tax Gem", "Aura Stone", "Mewing Orb",
    "Looksmax Shard", "Bussin Relic", "No Cap Token", "Slay Crystal",
    "Based Fragment", "Goated Essence", "W Rune", "Fr Fr Stone",
}

-- Brainrot colors for visual variety
local BRAINROT_COLORS = {
    BrickColor.new("Cyan"), BrickColor.new("Magenta"),
    BrickColor.new("Lime green"), BrickColor.new("Bright yellow"),
    BrickColor.new("Bright orange"), BrickColor.new("Bright violet"),
    BrickColor.new("Deep orange"), BrickColor.new("Hot pink"),
}

local function getRandomBrainrotName()
    return BRAINROT_NAMES[math.random(1, #BRAINROT_NAMES)]
end

local function getRandomBrainrotColor()
    return BRAINROT_COLORS[math.random(1, #BRAINROT_COLORS)]
end

local function formatNumber(num)
    if num >= 1000000000 then
        return string.format("%.1fB", num / 1000000000)
    elseif num >= 1000000 then
        return string.format("%.1fM", num / 1000000)
    elseif num >= 1000 then
        return string.format("%.1fK", num / 1000)
    else
        return tostring(num)
    end
end

-- Create a falling block
local function createFallingBlock(settings)
    local block = Instance.new("Part")
    block.Name = "FallingBlock"
    
    -- Random size
    local sizeX = math.random(3, 8)
    local sizeZ = math.random(3, 8)
    block.Size = Vector3.new(sizeX, math.random(3, 6), sizeZ)
    
    -- Random position above the arena
    local posX = math.random(-25, 25)
    local posZ = math.random(-25, 25)
    block.Position = Vector3.new(posX, -70, posZ) -- Above the arena
    
    block.Anchored = false
    block.BrickColor = BrickColor.new("Really red")
    block.Material = Enum.Material.Neon
    block.CanCollide = true
    block.Parent = fallingBlocksFolder
    
    -- Add a warning indicator on the ground before the block falls
    local warning = Instance.new("Part")
    warning.Name = "Warning"
    warning.Size = Vector3.new(sizeX, 0.2, sizeZ)
    warning.Position = Vector3.new(posX, -98.8, posZ) -- On the platform surface
    warning.Anchored = true
    warning.CanCollide = false
    warning.BrickColor = BrickColor.new("Bright yellow")
    warning.Material = Enum.Material.Neon
    warning.Transparency = 0.5
    warning.Parent = fallingBlocksFolder
    
    -- Remove warning after a short delay
    task.delay(0.8, function()
        if warning and warning.Parent then
            warning:Destroy()
        end
    end)
    
    return block
end

-- Spawn the reward brainrot in the player's base area
local function spawnReward(player, difficulty, rewardValue)
    local brainrotName = getRandomBrainrotName()
    local brainrotColor = getRandomBrainrotColor()
    
    -- Create the reward model
    local rewardModel = Instance.new("Model")
    rewardModel.Name = brainrotName
    
    -- Main part (the brainrot orb)
    local mainPart = Instance.new("Part")
    mainPart.Name = "BrainrotOrb"
    mainPart.Size = Vector3.new(2, 2, 2)
    mainPart.Shape = Enum.PartType.Ball
    mainPart.BrickColor = brainrotColor
    mainPart.Material = Enum.Material.Neon
    mainPart.Anchored = true
    mainPart.CanCollide = false
    mainPart.Parent = rewardModel
    
    -- Value display
    local valueLabel = Instance.new("BillboardGui")
    valueLabel.Name = "ValueLabel"
    valueLabel.Size = UDim2.new(0, 200, 0, 50)
    valueLabel.StudsOffset = Vector3.new(0, 2.5, 0)
    valueLabel.AlwaysOnTop = true
    valueLabel.Parent = mainPart
    
    local textLabel = Instance.new("TextLabel")
    textLabel.Size = UDim2.new(1, 0, 1, 0)
    textLabel.BackgroundTransparency = 1
    textLabel.TextColor3 = Color3.new(1, 1, 1)
    textLabel.TextStrokeTransparency = 0
    textLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
    textLabel.Font = Enum.Font.GothamBold
    textLabel.TextSize = 16
    textLabel.Text = brainrotName .. "\n" .. formatNumber(rewardValue) .. "/s"
    textLabel.Parent = valueLabel
    
    -- Owner label
    local ownerLabel = Instance.new("BillboardGui")
    ownerLabel.Name = "OwnerLabel"
    ownerLabel.Size = UDim2.new(0, 200, 0, 25)
    ownerLabel.StudsOffset = Vector3.new(0, 4, 0)
    ownerLabel.AlwaysOnTop = true
    ownerLabel.Parent = mainPart
    
    local ownerText = Instance.new("TextLabel")
    ownerText.Size = UDim2.new(1, 0, 1, 0)
    ownerText.BackgroundTransparency = 1
    ownerText.TextColor3 = Color3.fromRGB(255, 200, 50)
    ownerText.TextStrokeTransparency = 0
    ownerText.TextStrokeColor3 = Color3.new(0, 0, 0)
    ownerText.Font = Enum.Font.GothamBold
    ownerText.TextSize = 12
    ownerText.Text = player.Name
    ownerText.Parent = ownerLabel
    
    -- Difficulty tag
    local diffColors = {
        Easy = Color3.fromRGB(50, 200, 50),
        Medium = Color3.fromRGB(255, 200, 0),
        Hard = Color3.fromRGB(255, 50, 50),
    }
    
    local diffLabel = Instance.new("BillboardGui")
    diffLabel.Name = "DiffLabel"
    diffLabel.Size = UDim2.new(0, 200, 0, 25)
    diffLabel.StudsOffset = Vector3.new(0, 5.2, 0)
    diffLabel.AlwaysOnTop = true
    diffLabel.Parent = mainPart
    
    local diffText = Instance.new("TextLabel")
    diffText.Size = UDim2.new(1, 0, 1, 0)
    diffText.BackgroundTransparency = 1
    diffText.TextColor3 = diffColors[difficulty] or Color3.new(1, 1, 1)
    diffText.TextStrokeTransparency = 0
    diffText.TextStrokeColor3 = Color3.new(0, 0, 0)
    diffText.Font = Enum.Font.GothamBold
    diffText.TextSize = 11
    diffText.Text = "[" .. string.upper(difficulty) .. "] SECRET"
    diffText.Parent = diffLabel
    
    -- Store value as attribute
    rewardModel:SetAttribute("RewardValue", rewardValue)
    rewardModel:SetAttribute("RewardPerSecond", rewardValue)
    rewardModel:SetAttribute("Difficulty", difficulty)
    rewardModel:SetAttribute("Owner", player.Name)
    
    -- Position the reward near the player plots area
    -- Place it in a rewards folder in workspace
    local rewardsFolder = workspace:FindFirstChild("DodgeRewards")
    if not rewardsFolder then
        rewardsFolder = Instance.new("Folder")
        rewardsFolder.Name = "DodgeRewards"
        rewardsFolder.Parent = workspace
    end
    
    -- Find a position near the plots area
    local spawnX = math.random(-300, -200)
    local spawnZ = math.random(-50, 150)
    
    -- Check if player has a plot, try to spawn near it
    local plots = workspace:FindFirstChild("Plots")
    if plots then
        local plotGen = plots:FindFirstChild("PlotGenerator")
        if plotGen then
            -- Try to find a plot assigned to this player
            for _, plotPart in ipairs(plotGen:GetChildren()) do
                if plotPart:IsA("BasePart") and plotPart:GetAttribute("Owner") == player.Name then
                    spawnX = plotPart.Position.X
                    spawnZ = plotPart.Position.Z
                    break
                end
            end
        end
    end
    
    mainPart.Position = Vector3.new(spawnX, -8, spawnZ)
    rewardModel.Parent = rewardsFolder
    
    -- Add a spinning animation effect
    spawn(function()
        while rewardModel and rewardModel.Parent do
            local angle = tick() * 2
            mainPart.CFrame = CFrame.new(mainPart.Position) * CFrame.Angles(0, angle, 0)
            -- Floating effect
            local floatY = math.sin(tick() * 3) * 0.3
            mainPart.Position = Vector3.new(spawnX, -8 + floatY + 1.5, spawnZ)
            task.wait()
        end
    end)
    
    return rewardModel
end

-- Main game loop for a player
local function runDodgeGame(player, difficulty)
    local settings = DIFFICULTY_SETTINGS[difficulty]
    if not settings then return end
    
    local character = player.Character
    if not character then return end
    
    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoidRootPart or not humanoid then return end
    
    -- Store original position to teleport back
    local originalCFrame = humanoidRootPart.CFrame
    
    -- Teleport player to the arena
    humanoidRootPart.CFrame = CFrame.new(0, -98, 0)
    
    -- Notify client game started
    startRemote:FireClient(player, difficulty)
    
    -- Game state
    local gameTime = 0
    local alive = true
    local blockCount = 0
    
    -- Monitor if player dies (touched kill zone or crushed)
    local deathConnection
    deathConnection = humanoid.Died:Connect(function()
        alive = false
    end)
    
    -- Kill zone touch detection
    local killConnection
    killConnection = killZone.Touched:Connect(function(hit)
        if hit.Parent == character then
            alive = false
            humanoid.Health = 0
        end
    end)
    
    -- Falling block damage detection
    local blockTouchConnections = {}
    
    local function onBlockTouched(hit)
        if hit.Parent == character and alive then
            alive = false
            humanoid.Health = 0
        end
    end
    
    -- Block spawning loop
    local spawnTimer = 0
    
    -- Main game loop
    while alive and gameTime < settings.survivalTime do
        task.wait(0.1)
        gameTime = gameTime + 0.1
        spawnTimer = spawnTimer + 0.1
        
        -- Check if player left or character is gone
        if not player.Parent or not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
            alive = false
            break
        end
        
        -- Check if player is too far from arena (escaped somehow)
        local currentHRP = player.Character:FindFirstChild("HumanoidRootPart")
        if currentHRP and currentHRP.Position.Y > -80 then
            -- Player somehow got above the arena, teleport back
            currentHRP.CFrame = CFrame.new(0, -98, 0)
        end
        
        -- Send timer update to client
        local timeLeft = math.max(0, settings.survivalTime - gameTime)
        timerRemote:FireClient(player, timeLeft)
        
        -- Spawn falling blocks
        if spawnTimer >= settings.blockSpawnRate and blockCount < settings.maxBlocks then
            spawnTimer = 0
            local block = createFallingBlock(settings)
            blockCount = blockCount + 1
            
            -- Connect touch event
            local conn = block.Touched:Connect(onBlockTouched)
            table.insert(blockTouchConnections, conn)
            
            -- Auto-cleanup block after it falls below the kill zone
            spawn(function()
                task.wait(5) -- Give it time to fall
                if block and block.Parent then
                    block:Destroy()
                end
            end)
        end
    end
    
    -- Cleanup
    deathConnection:Disconnect()
    killConnection:Disconnect()
    for _, conn in ipairs(blockTouchConnections) do
        if conn.Connected then
            conn:Disconnect()
        end
    end
    
    -- Clear falling blocks
    for _, child in ipairs(fallingBlocksFolder:GetChildren()) do
        child:Destroy()
    end
    
    -- Determine result
    local won = alive and gameTime >= settings.survivalTime
    
    if won then
        -- Calculate random reward
        local rewardValue = math.random(settings.minReward, settings.maxReward)
        local rewardInfo = formatNumber(rewardValue) .. "/s Secret Brainrot!"
        
        -- Spawn the reward
        spawnReward(player, difficulty, rewardValue)
        
        -- Notify client
        finishRemote:FireClient(player, true, rewardInfo)
        
        -- Teleport player back
        if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            player.Character.HumanoidRootPart.CFrame = originalCFrame
        end
    else
        -- Player died/lost
        finishRemote:FireClient(player, false, "")
        
        -- Respawn player (they died, so Roblox handles respawning)
    end
    
    -- Clean up game state
    activeGames[player] = nil
end

-- Handle start game request from client
startRemote.OnServerEvent:Connect(function(player, difficulty)
    -- Validate difficulty
    if not DIFFICULTY_SETTINGS[difficulty] then return end
    
    -- Check if player is already in a game
    if activeGames[player] then return end
    
    -- Check if player has a character
    if not player.Character or not player.Character:FindFirstChildOfClass("Humanoid") then return end
    
    activeGames[player] = true
    
    -- Run the game in a separate thread
    spawn(function()
        runDodgeGame(player, difficulty)
    end)
end)

-- Clean up when player leaves
Players.PlayerRemoving:Connect(function(player)
    activeGames[player] = nil
end)