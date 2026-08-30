local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)
local BattlePassData = require(ReplicatedStorage.Datas.BattlePassData)
local Animals = require(ReplicatedStorage.Datas.Animals)

local XP_PER_TIER = 5000
local MAX_TIER = 50
-- REMPLACE CET ID PAR TON GAME PASS VIP cree sur le site Roblox
local VIP_GAMEPASS_ID = 0

local BattlePassService = {}

local claimRemote = ReplicatedStorage:FindFirstChild("BattlePassService_ClaimReward")
local vipRemote = ReplicatedStorage:FindFirstChild("BattlePassService_PurchaseVIP")

local function getLevelFromXP(xp)
	return math.floor(xp / XP_PER_TIER)
end

local function findAnimalService()
	local Services = game.ServerScriptService:FindFirstChild("Services")
	if Services then
		return require(Services:FindFirstChild("AnimalService"))
	end
	return nil
end

function BattlePassService:addXP(player, amount)
	local channel = Synchronizer:Get(player)
	if not channel then return end
	local currentXP = channel:Get("BattlePass.XP") or 0
	local newXP = currentXP + amount
	channel:Set("BattlePass.XP", newXP)
end

function BattlePassService:grantReward(player, animalName)
	local AnimalService = findAnimalService()
	if AnimalService and AnimalService.spawnAnimalInBase then
		local ok, err = pcall(AnimalService.spawnAnimalInBase, player, animalName, nil, nil)
		if not ok then
			warn("[BattlePassService] Failed to grant reward " .. tostring(animalName) .. ": " .. tostring(err))
		end
	end
end

function BattlePassService:Load()
end

function BattlePassService:Start()

	local function setupPlayer(player)
		local channel = Synchronizer:Wait(player)
		if not channel then return end

		-- Check VIP gamepass ownership on join
		if VIP_GAMEPASS_ID ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, VIP_GAMEPASS_ID)
			end)
			if ok and owns then
				channel:Set("BattlePass.VIP", true)
			end
		end

		-- Award XP when Generation increases (buying brainrots)
		local lastGen = channel:Get("Generation") or 0
		channel:OnChanged("Generation", function(newGen)
			local delta = newGen - lastGen
			lastGen = newGen
			if delta > 0 then
				BattlePassService:addXP(player, delta)
			end
		end)

		-- Award XP when Steals increases
		local lastSteals = channel:Get("Steals") or 0
		channel:OnChanged("Steals", function(newSteals)
			local delta = newSteals - lastSteals
			lastSteals = newSteals
			if delta > 0 then
				BattlePassService:addXP(player, delta * 100)
			end
		end)
	end

	-- Handle existing players
	for _, player in Players:GetPlayers() do
		task.spawn(function()
			setupPlayer(player)
		end)
	end

	Players.PlayerAdded:Connect(setupPlayer)

	-- Handle reward claiming
	claimRemote.OnServerEvent:Connect(function(player, tier, track)
		tier = tonumber(tier)
		if not tier or tier < 1 or tier > MAX_TIER then return end
		if track ~= "Free" and track ~= "VIP" then return end

		local channel = Synchronizer:Get(player)
		if not channel then return end

		local xp = channel:Get("BattlePass.XP") or 0
		local level = getLevelFromXP(xp)
		if tier > level then return end

		if track == "VIP" then
			local isVIP = channel:Get("BattlePass.VIP")
			if not isVIP then return end
			local claimedVIP = channel:Get("BattlePass.ClaimedVIP") or {}
			if claimedVIP[tier] then return end
			local newVIP = {}
			for k, v in pairs(claimedVIP) do newVIP[k] = v end
			newVIP[tier] = true
			channel:Set("BattlePass.ClaimedVIP", newVIP)
		else
			local claimedFree = channel:Get("BattlePass.ClaimedFree") or {}
			if claimedFree[tier] then return end
			local newFree = {}
			for k, v in pairs(claimedFree) do newFree[k] = v end
			newFree[tier] = true
			channel:Set("BattlePass.ClaimedFree", newFree)
		end

		local rewardName = BattlePassData[tier][track == "Free" and "freeReward" or "vipReward"]
		BattlePassService:grantReward(player, rewardName)
		claimRemote:FireClient(player, true, tier, track, rewardName)
	end)

	-- Handle VIP purchase request
	vipRemote.OnServerEvent:Connect(function(player)
		if VIP_GAMEPASS_ID == 0 then
			-- If no gamepass set, grant VIP for testing
			local channel = Synchronizer:Get(player)
			if channel then
				channel:Set("BattlePass.VIP", true)
			end
			return
		end
		MarketplaceService:PromptGamePassPurchase(player, VIP_GAMEPASS_ID)
	end)

	-- Handle gamepass purchase finished
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if passId == VIP_GAMEPASS_ID and purchased then
			local channel = Synchronizer:Get(player)
			if channel then
				channel:Set("BattlePass.VIP", true)
			end
		end
	end)
end

return BattlePassService
