local CodeService = {}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local DataStoreService = game:GetService("DataStoreService")
local LimitedCodesStore = DataStoreService:GetDataStore("LimitedCodes")
local CustomCodesStore = DataStoreService:GetDataStore("CustomGeneratedCodes")

local NotificationService = require(ServerScriptService.Services.NotificationService)
local PlotService = require(ServerScriptService.Services.PlotService)
local MoneyService = require(ServerScriptService.Services.MoneyService)
local AnimalService = require(ServerScriptService.Services.AnimalService)
local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)
local AnimalsData = require(ReplicatedStorage.Datas.Animals)

local Net = require(ReplicatedStorage.Packages.Net)
local RedeemRemote = Net:RemoteEvent("CodeService/Redeem")

local RedeemedCodes = {}
local LimitedCodeRedemptions = {}

local CODES = {
	["FREE1000"] = {
		Reward = "Coins",
		Amount = 1000,
		Message = "You received 1K Coins!",
	},
	["FREE5000"] = {
		Reward = "Coins",
		Amount = 5000,
		Message = "You received 5K Coins!",
	},
	["AEON"] = {
		Reward = "LuckyBlock",
		Name = "Secret Lucky Block",
		Message = "You received a Secret Lucky Block!",
		Mutations = {
			Normal = 35,
			Gold = 30,
			Diamond = 15,
			Rainbow = 3,
		},
	},
	["MYTHICFREE"] = {
		Reward = "LuckyBlock",
		Name = "Mythic Lucky Block",
		Message = "You received a Mythic Lucky Block!",
		Mutations = {
			Normal = 35,
			Gold = 30,
			Diamond = 15,
			Rainbow = 3,
		},
	},
	["SammyStudios"] = {
		Reward = "LuckyBlock",
		Name = "Secret Lucky Block",
		Message = "You received a Secret Lucky Block!",
		Mutations = {
			Normal = 35,
			Gold = 30,
			Diamond = 15,
			Rainbow = 3,
		},
	},
	["THANKYOU"] = {
		Reward = "Coins",
		Amount = 10000,
		Message = "Thank you for playing! Here's 10K Coins!",
	},
	["ADMINABUSE"] = {
		Reward = "LuckyBlock",
		Name = "Secret Lucky Block",
		Message = "You received a Secret Lucky Block!",
		Mutations = {
			Normal = 35,
			Gold = 30,
			Diamond = 15,
			Rainbow = 3,
		},
	},
	["WTEAM"] = {
		Reward = "LuckyBlock",
		Name = "Premium Festive Lucky Block",
		Message = "You received a Premium FestiveLucky Block!",
		Mutations = {
			Normal = 35,
			Cyber = 2,
			Gold = 30,
			Diamond = 15,
			Rainbow = 3,
		},
	},
	["100KVISITS"] = {
		Reward = "LuckyBlock",
		Name ="OG Lucky Block",
		Message = "Thank you for playing! Love you all :3",
		Mutations = {
			Normal = 35,
			Cyber = 2,
			Gold = 30,
			Diamond = 15,
			Rainbow = 3,
		},
	},
	["NITOONTOP"] = {
		Reward = "Brainrot",
		Name = "Tictac Sahur",
		Message = "You received a Tictac Sahur!",
		Limited = 3,
		Mutations = {
			Normal = 65,
			Gold = 35,
			Diamond = 15,
			Rainbow = 5,
		},
	},
}

local function getPlayerRedeemedCodes(player)
	if not RedeemedCodes[player.UserId] then
		RedeemedCodes[player.UserId] = {}
	end
	return RedeemedCodes[player.UserId]
end

local function normalizeCode(code)
	return string.upper(string.gsub(tostring(code or ""), "^%s*(.-)%s*$", "%1"))
end

local function getRandomBrainrotName()
	local eligible = {}
	for animalName, animalData in pairs(AnimalsData) do
		if typeof(animalData) == "table" and animalName ~= "Spyder Elephant" then
			table.insert(eligible, animalName)
		end
	end
	if #eligible == 0 then
		return nil
	end
	return eligible[math.random(1, #eligible)]
end

local function resolveBrainrotName(brainrotName)
	if brainrotName == nil or brainrotName == "" or string.lower(tostring(brainrotName)) == "random" then
		return getRandomBrainrotName()
	end

	local text = tostring(brainrotName or "")
	local normalized = string.lower(text)

	for animalName, animalData in pairs(AnimalsData) do
		if string.lower(tostring(animalName)) == normalized then
			return animalName
		end

		if typeof(animalData) == "table" then
			if string.lower(tostring(animalData.Name or "")) == normalized then
				return animalName
			end
			if string.lower(tostring(animalData.DisplayName or "")) == normalized then
				return animalName
			end
		end
	end

	return nil
end

local function loadCustomCode(normalizedCode)
	local success, storedCodeData = pcall(function()
		return CustomCodesStore:GetAsync(normalizedCode)
	end)

	if not success or typeof(storedCodeData) ~= "table" then
		return nil
	end

	if storedCodeData.Reward ~= "Brainrot" or typeof(storedCodeData.Name) ~= "string" then
		return nil
	end

	CODES[normalizedCode] = storedCodeData
	return storedCodeData
end

local function getCodeData(code)
	local normalizedCode = normalizeCode(code)
	if normalizedCode == "NITO" then
		return nil, nil
	end
	for codeName, codeData in pairs(CODES) do
		if normalizeCode(codeName) == normalizedCode then
			return codeName, codeData
		end
	end

	local customCodeData = loadCustomCode(normalizedCode)
	if customCodeData then
		return normalizedCode, customCodeData
	end

	return nil, nil
end

function CodeService.GenerateCustomBrainrotCode(code, brainrotName)
	local normalizedCode = normalizeCode(code)
	if normalizedCode == "" then
		return false, "Code name cannot be empty."
	end

	local isRandom = brainrotName == nil or brainrotName == "" or string.lower(tostring(brainrotName)) == "random"
	local resolvedBrainrot = resolveBrainrotName(brainrotName)
	if not resolvedBrainrot then
		return false, ("Brainrot %q was not found."):format(tostring(brainrotName))
	end

	local codeData = {
		Reward = "Brainrot",
		Name = resolvedBrainrot,
		Message = ("You received a %s!"):format(resolvedBrainrot),
		CustomGenerated = true,
		CreatedAt = os.time(),
	}

	CODES[normalizedCode] = codeData

	local success, err = pcall(function()
		CustomCodesStore:SetAsync(normalizedCode, codeData)
	end)

	if not success then
		warn("[CodeService] Custom code saved in current server only:", normalizedCode, err)
		return true, ("Generated code %s for %s (random) in this server. DataStore save failed, so remake it after restart."):format(normalizedCode, resolvedBrainrot)
	end

	local suffix = isRandom and " (random)" or ""
	return true, ("Generated code %s for %s%s."):format(normalizedCode, resolvedBrainrot, suffix)
end

function CodeService.RedeemCode(player, code)
	if not player or not code then
		return false, "Invalid request"
	end

	local codeName, codeData = getCodeData(code)
	if not codeData then
		return false, "Invalid code!"
	end

	code = codeName

	if codeData.Expires and os.time() > codeData.Expires then
		return false, "This code has expired!"
	end

	local finalMessage = codeData.Message

	local playerCodes = getPlayerRedeemedCodes(player)
	if playerCodes[code] then
		return false, "You already redeemed this code!"
	end

	if codeData.Limited then
		local success, globalCount = pcall(function()
			return LimitedCodesStore:GetAsync(code)
		end)

		globalCount = globalCount or 0

		if globalCount >= codeData.Limited then
			return false, "Code Was Already Redeemed"
		end
	end

	local playerChannel = Synchronizer:Get(player)
	if not playerChannel then
		return false, "Please wait and try again"
	end

	if codeData.Reward == "Coins" then
		MoneyService:Add(player, codeData.Amount)

	elseif codeData.Reward == "LuckyBlock" then
		if PlotService:IsBaseFull(player) then
			return false, "Your base is full! Make room first."
		end
		PlotService.AddAnimalOnPlotOrQueue(player, codeData.Name)

	elseif codeData.Reward == "Item" then
		playerChannel:InsertOnDictionary("Items", codeData.Name, true)
		playerChannel:InsertOnDictionary("Gamepass", codeData.Name, true)

	elseif codeData.Reward == "Brainrot" then
		local spawnAmount = codeData.Amount or 1

		for i = 1, spawnAmount do
			if PlotService:IsBaseFull(player) then
				break
			end

			local mutation = nil
			if codeData.Mutations then
				local totalWeight = 0
				for _, weight in pairs(codeData.Mutations) do
					totalWeight = totalWeight + weight
				end

				local roll = math.random() * totalWeight

				if roll < codeData.Mutations.Rainbow then
					mutation = "Rainbow"
				elseif roll < codeData.Mutations.Rainbow + codeData.Mutations.Diamond then
					mutation = "Diamond"
				elseif roll < codeData.Mutations.Rainbow + codeData.Mutations.Diamond + codeData.Mutations.Gold then
					mutation = "Gold"
				else
					mutation = nil
				end
			end

			local animalData = AnimalsData[codeData.Name]
			if animalData then
				AnimalService.spawnAnimalCustom(animalData, mutation, nil, nil, { Owner = player })
			else
				PlotService.AddAnimalOnPlotOrQueue(player, codeData.Name, mutation)
			end
		end

		finalMessage = codeData.Name .. " was Spawned!"
	end

	playerCodes[code] = true

	if codeData.Limited then
		pcall(function()
			LimitedCodesStore:UpdateAsync(code, function(oldValue)
				oldValue = oldValue or 0
				if oldValue >= codeData.Limited then
					return oldValue
				end
				return oldValue + 1
			end)
		end)
	end

	NotificationService.Success(player, finalMessage)
	return true, finalMessage
end

function CodeService.AddCustomCode(codeName, rewardType, rewardData)
	local normalizedCode = normalizeCode(codeName)
	if normalizedCode == "" then
		return false, "Code name cannot be empty."
	end

	if CODES[normalizedCode] then
		return false, "Code '" .. normalizedCode .. "' already exists!"
	end

	local codeData = {
		Reward = rewardType,
		Name = rewardData.Name,
		Amount = rewardData.Amount,
		Message = rewardData.Message,
		Mutations = rewardData.Mutations,
		CustomGenerated = true,
		CreatedAt = os.time(),
	}

	if rewardData.Limited then
		codeData.Limited = rewardData.Limited
	end

	CODES[normalizedCode] = codeData

	local success, err = pcall(function()
		CustomCodesStore:SetAsync(normalizedCode, codeData)
	end)

	if not success then
		warn("[CodeService] Custom code saved in current server only:", normalizedCode, err)
		return true, ("Code '%s' created (DataStore save failed, server-only)."):format(normalizedCode)
	end

	return true, ("Code '%s' created successfully."):format(normalizedCode)
end

function CodeService.RemoveCode(codeName)
	local normalizedCode = normalizeCode(codeName)
	if normalizedCode == "" then
		return false, "Code name cannot be empty."
	end

	if not CODES[normalizedCode] then
		return false, "Code '" .. normalizedCode .. "' does not exist!"
	end

	CODES[normalizedCode] = nil

	pcall(function()
		CustomCodesStore:RemoveAsync(normalizedCode)
	end)

	pcall(function()
		LimitedCodesStore:RemoveAsync(normalizedCode)
	end)

	return true, "Code '" .. normalizedCode .. "' has been removed."
end

function CodeService.GetCodesTable()
	return CODES
end

function CodeService:Start()
	-- Clean up removed codes from DataStore
	pcall(function()
		CustomCodesStore:RemoveAsync("NITO")
	end)

	RedeemRemote.OnServerEvent:Connect(function(player, code)
		local success, message = self.RedeemCode(player, code)
		if not success then
			NotificationService.Error(player, message)
		end
	end)
end

return CodeService