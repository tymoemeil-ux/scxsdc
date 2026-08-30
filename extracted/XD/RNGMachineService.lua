local RNGMachineService = {}

local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players             = game:GetService("Players")

local Net                 = require(ReplicatedStorage.Packages.Net)
local RNGMachineData      = require(ReplicatedStorage.Datas.RNGMachineData)
local Animals             = require(ReplicatedStorage.Datas.Animals)
local Synchronizer        = require(ReplicatedStorage.Packages.Synchronizer)

-- Remote Events
local RollEvent         = Net:RemoteEvent("RNGMachine/Roll")
local RollResultEvent    = Net:RemoteEvent("RNGMachine/RollResult")
local RejectedEvent      = Net:RemoteEvent("RNGMachine/Rejected")
local RevealEvent        = Net:RemoteEvent("RNGMachine/Reveal")
local FreeMemeEvent      = Net:RemoteEvent("RNGMachine/FreeMeme")
local PunishEvent        = Net:RemoteEvent("RNGMachine/Punish")
local ShowFreeMemeEvent  = Net:RemoteEvent("RNGMachine/ShowFreeMeme")
local SyncEvent          = Net:RemoteEvent("RNGMachine/Sync")
local RequestSyncEvent   = Net:RemoteEvent("RNGMachine/RequestSync")
local SetAutoSellEvent   = Net:RemoteEvent("RNGMachine/SetAutoSell")

-- Per-player state
local PlayerState = {}

local ROLL_GAIN_INTERVAL = RNGMachineData.CooldownDuration -- 900 seconds (15 minutes)
local MAX_ROLLS = RNGMachineData.MaxRolls
local STARTING_ROLLS = 1

local function getDisplayName(animalName)
	local data = Animals[animalName]
	if data and data.DisplayName then
		return data.DisplayName
	end
	return animalName
end

local function buildSyncData(player)
	local state = PlayerState[player.UserId]
	if not state then return nil end

	return {
		CooldownEnd = state.cooldownEnd,
		LuckEnd     = state.luckEnd or 0,
		LastRolled  = state.lastRolled or "None",
		Rolls       = state.rolls or 0,
		Inf         = state.inf or false,
		AutoSell    = state.autoSell or { Secret = false, OG = false, Meme = false },
	}
end

local function sendSync(player)
	local data = buildSyncData(player)
	if data then
		SyncEvent:FireClient(player, data)
	end
end

local function pickWinningBrainrot(player)
	local pools = RNGMachineData.BuildPools()
	local odds = RNGMachineData.NormalOdds

	-- Check for luck boost
	local state = PlayerState[player.UserId]
	if state and state.luckEnd and state.luckEnd > workspace:GetServerTimeNow() then
		odds = RNGMachineData.LuckyOdds
	end

	-- Weighted random selection of rarity
	-- Odds are inverse-style: lower = more common. Convert to weights.
	-- NormalOdds: Crudist = 3, OG = 10, Secret = 90
	-- These look like 1-in-N chances. Let's use them as weights inversely.
	-- Actually looking at the data: Crudist is most common (lowest number), Secret is rarest (highest number)
	-- So we treat the numbers as 1-in-N odds: weight = 1/odds
	local totalWeight = 0
	local weights = {}
	for _, rarity in ipairs(RNGMachineData.Rarities) do
		local oddsVal = odds[rarity]
		if oddsVal and oddsVal > 0 then
			local w = 1 / oddsVal
			weights[rarity] = w
			totalWeight = totalWeight + w
		end
	end

	local rand = math.random() * totalWeight
	local cumulative = 0
	local selectedRarity = RNGMachineData.Rarities[1]

	for _, rarity in ipairs(RNGMachineData.Rarities) do
		cumulative = cumulative + (weights[rarity] or 0)
		if rand <= cumulative then
			selectedRarity = rarity
			break
		end
	end

	-- Pick random brainrot from that rarity pool
	local pool = pools[selectedRarity]
	if not pool or #pool == 0 then
		-- Fallback to any available pool
		for _, r in ipairs(RNGMachineData.Rarities) do
			if pools[r] and #pools[r] > 0 then
				pool = pools[r]
				break
			end
		end
	end

	if not pool or #pool == 0 then
		return nil, nil, nil
	end

	local brainrotName = pool[math.random(1, #pool)]
	local displayName = getDisplayName(brainrotName)
	return brainrotName, selectedRarity, displayName
end

local function getBrainrotSpawnPart()
	local rngMachine = workspace:FindFirstChild("Rng Machine")
	if rngMachine then
		local inner = rngMachine:FindFirstChild("Rng Machine")
		if inner then
			local part = inner:FindFirstChild("Brainrot Spawn Part")
			if part and part:IsA("BasePart") then
				return part
			end
		end
	end
	-- Fallback: search descendants
	for _, desc in ipairs(workspace:GetDescendants()) do
		if desc:IsA("BasePart") and string.lower(desc.Name) == "brainrot spawn part" then
			return desc
		end
	end
	return nil
end

local function giveBrainrotToPlayer(player, brainrotName)
	print("[RNG DIAG] giveBrainrotToPlayer called for", player.Name, "brainrot:", brainrotName)
	local AnimalService = require(ServerScriptService.Services.AnimalService)
	local PlotService = require(ServerScriptService.Services.PlotService)

	local animalData = Animals[brainrotName]
	print("[RNG DIAG] animalData from Animals[brainrotName]:", animalData and "FOUND" or "NIL")
	if not animalData then
		-- Try to find by DisplayName
		for _, data in pairs(Animals) do
			if data.DisplayName == brainrotName or data.Name == brainrotName then
				animalData = data
				break
			end
		end
	end
	print("[RNG DIAG] animalData after fallback:", animalData and "FOUND" or "NIL")

	if not animalData then
		warn("[RNGMachineService] Could not find animal data for:", brainrotName)
		return
	end

	local spawnPart = getBrainrotSpawnPart()
	print("[RNG DIAG] spawnPart:", spawnPart and spawnPart:GetFullName() or "NIL")
	local plot = PlotService.getPlot(player)
	print("[RNG DIAG] plot:", plot and plot:GetFullName() or "NIL")
	local animalTarget = plot and plot:FindFirstChild("AnimalTarget")
	print("[RNG DIAG] animalTarget:", animalTarget and animalTarget:GetFullName() or "NIL")

	local customSpawn = {
		Start = spawnPart,
		End = animalTarget,
		Owner = player,
	}

	print("[RNG DIAG] calling spawnAnimalCustom...")
	local success, err = pcall(function()
		AnimalService.spawnAnimalCustom(
			animalData,  -- Animal data table
			nil,         -- Mutation
			{},          -- Traits
			nil,         -- Speed (default)
			customSpawn, -- CustomSpawn with Start at Brainrot Spawn Part
			nil,         -- StandFor (no AFK delay)
			true,        -- IsIstant (spawn immediately)
			false,       -- isfake
			false        -- isAnimalFakeInBase
		)
	end)
	print("[RNG DIAG] spawnAnimalCustom result:", success, err or "")
	if not success then
		warn("[RNGMachineService] Failed to give brainrot to player:", err)
	end
end

local function initPlayer(player)
	if PlayerState[player.UserId] then return end

	PlayerState[player.UserId] = {
		rolls = STARTING_ROLLS,
		cooldownEnd = workspace:GetServerTimeNow() + ROLL_GAIN_INTERVAL,
		lastRolled = "None",
		luckEnd = 0,
		autoSell = { Secret = false, OG = false, Meme = false },
		inf = false,
		pendingRoll = false,
	}
end

local function onRoll(player)
	print("[RNG DIAG] onRoll called by", player.Name)
	local state = PlayerState[player.UserId]
	if not state then
		print("[RNG DIAG] No state for player, rejecting")
		RejectedEvent:FireClient(player)
		return
	end

	if state.pendingRoll then
		print("[RNG DIAG] Roll already pending, ignoring")
		return
		end

	if not state.inf and (state.rolls or 0) <= 0 then
		print("[RNG DIAG] No rolls available, rejecting. rolls =", state.rolls)
		RejectedEvent:FireClient(player)
		return
	end

	state.pendingRoll = true

	-- Consume a roll
	if not state.inf then
		state.rolls = state.rolls - 1
	end
	print("[RNG DIAG] Rolls remaining after consume:", state.rolls)

	-- Pick the winning brainrot
	local brainrotName, rarity, displayName = pickWinningBrainrot(player)
	print("[RNG DIAG] pickWinningBrainrot result:", brainrotName, rarity, displayName)

	if not brainrotName then
		-- Fallback: reject
		state.pendingRoll = false
		if not state.inf then
			state.rolls = state.rolls + 1
		end
		RejectedEvent:FireClient(player)
		return
	end

	-- Store the pending result so it is granted only after the client
	-- finishes the roll animation (on RevealEvent).
	state.pendingBrainrot = brainrotName
	state.pendingDisplayName = displayName or brainrotName

	-- Send the result to the client (winningItem, rarity, displayName)
	RollResultEvent:FireClient(player, brainrotName, rarity, displayName)
end

local function onReveal(player)
	local state = PlayerState[player.UserId]
	if not state then return end

	state.pendingRoll = false

	-- The client has finished the roll animation, so now grant the brainrot
	-- and update the "last rolled" text.
	local brainrotName = state.pendingBrainrot
	local displayName = state.pendingDisplayName
	state.pendingBrainrot = nil
	state.pendingDisplayName = nil

	if brainrotName then
		giveBrainrotToPlayer(player, brainrotName)
		state.lastRolled = displayName or brainrotName
	end

	-- Check if we should grant a new roll (cooldown expired)
	local now = workspace:GetServerTimeNow()
	if not state.inf and state.rolls < MAX_ROLLS and state.cooldownEnd <= now then
		state.rolls = math.min(state.rolls + 1, MAX_ROLLS)
		state.cooldownEnd = now + ROLL_GAIN_INTERVAL
	end

	sendSync(player)
end

local function onRequestSync(player)
	sendSync(player)
end

local function onSetAutoSell(player, category, enabled)
	local state = PlayerState[player.UserId]
	if not state then return end
	if not state.autoSell then
		state.autoSell = { Secret = false, OG = false, Meme = false }
	end
	state.autoSell[category] = enabled
end

local function onFreeMeme(player)
	-- Dev/admin feature: give a free brainrot
	local state = PlayerState[player.UserId]
	if not state then return end
	state.rolls = (state.rolls or 0) + 1
	sendSync(player)
end

-- Cooldown tick: grant rolls when timer expires
local function cooldownTick()
	while true do
		task.wait(1)
		local now = workspace:GetServerTimeNow()
		for _, player in ipairs(Players:GetPlayers()) do
			local state = PlayerState[player.UserId]
			if state and not state.inf and state.rolls < MAX_ROLLS and state.cooldownEnd <= now then
				state.rolls = math.min(state.rolls + 1, MAX_ROLLS)
			state.cooldownEnd = now + ROLL_GAIN_INTERVAL
			sendSync(player)
			end
		end
	end
end

-- Purchase handler: Skip the cooldown timer and grant 1 extra roll
function RNGMachineService:GrantSkipRoll(player)
	local state = PlayerState[player.UserId]
	if not state then return false end

	-- Grant 1 roll (capped at MAX_ROLLS)
	if not state.inf then
		state.rolls = math.min((state.rolls or 0) + 1, MAX_ROLLS)
	end

	-- Reset the cooldown timer
	state.cooldownEnd = workspace:GetServerTimeNow() + ROLL_GAIN_INTERVAL

	sendSync(player)
	return true
end

-- Purchase handler: Activate a luck boost for the player
function RNGMachineService:ActivateLuck(player)
	local state = PlayerState[player.UserId]
	if not state then return false end

	local now = workspace:GetServerTimeNow()
	state.luckEnd = now + RNGMachineData.LuckDuration

	sendSync(player)
	return true
end

function RNGMachineService:Start()
	-- Initialize existing players
	for _, player in ipairs(Players:GetPlayers()) do
		initPlayer(player)
	end

	-- Handle new players
	Players.PlayerAdded:Connect(function(player)
		initPlayer(player)
	end)

	-- Clean up on leave
	Players.PlayerRemoving:Connect(function(player)
		PlayerState[player.UserId] = nil
	end)

	-- Connect remote events
	RollEvent.OnServerEvent:Connect(onRoll)
	RevealEvent.OnServerEvent:Connect(onReveal)
	RequestSyncEvent.OnServerEvent:Connect(onRequestSync)
	SetAutoSellEvent.OnServerEvent:Connect(onSetAutoSell)
	FreeMemeEvent.OnServerEvent:Connect(onFreeMeme)

	-- Start cooldown tick
	task.spawn(cooldownTick)
end

return RNGMachineService