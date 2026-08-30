local StockEventService = {}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local PlotService = require(ServerScriptService.Services.PlotService)
local AnimalService = require(ServerScriptService.Services.AnimalService)
local StealService = require(ServerScriptService.Services.StealService)
local NotificationService = require(ServerScriptService.Services.NotificationService)

local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)
local Net = require(ReplicatedStorage.Packages.Net)

local AnimalsDB = require(ReplicatedStorage.Datas.Animals)
local Rarities = require(ReplicatedStorage.Datas.Rarities)
local StockMachineData = require(ServerStorage.Modules.StockData)

local Return = Net:RemoteEvent("StockEventService/Return")
local Redeem = Net:RemoteEvent("StockEventService/Redeem")
local Delivery = Net:RemoteFunction("StockEventService/Delivery")
local StandardReturn = Net:RemoteEvent("PlotService/Return")
local ListItems = Net:RemoteFunction("StockEventService/ListItems")

local DataStoreService = game:GetService("DataStoreService")
local MessagingService = game:GetService("MessagingService")
local StockStore = DataStoreService:GetDataStore("Taco8")

local StockKeys = {
	["Moby Bros"] = "StockEvent_Moby_Bros",
}

local DefaultStock = {
	["Moby Bros"] = 100,
}

local CurrentStock = {}
local SaveCooldown = true
local PendingSave = nil

-- Initialiser SaveCooldown a false apres 1 seconde
task.delay(1, function()
	SaveCooldown = false
end)

local function FormatNumber(Number)
	local Text = tostring(Number)
	local Count
	repeat
		Text, Count = Text:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until Count == 0
	return Text
end

local function UpdateStockBillboard()
	local Events = workspace:FindFirstChild("Events")
	if not Events then return end

	local Stock = Events:FindFirstChild("Stock")
	if not Stock then return end

	local StockModel = Stock:FindFirstChild("Model")
	if not StockModel then return end

	local Overhead = StockModel:FindFirstChild("Overhead")
	if not Overhead then return end

	local BillboardGui = Overhead:FindFirstChild("BillboardGui")
	if not BillboardGui then return end

	local Countdown = BillboardGui:FindFirstChild("Countdown")
	if not Countdown then return end

	local TotalStock = 0

	for _,value in pairs(CurrentStock) do
		if typeof(value) == "number" then
			TotalStock += value
		end
	end

	if TotalStock <= 0 then
		Countdown.Text = "SOLD OUT"
		Countdown.TextColor3 = Color3.fromRGB(255,0,0)
	else
		Countdown.Text = FormatNumber(TotalStock).." Left"
		Countdown.TextColor3 = Color3.fromRGB(255,255,255)
	end
end

local function ColoredName(Index)
	local Animal = AnimalsDB[Index]
	if not Animal then
		return tostring(Index)
	end

	local Rarity = Animal.Rarity
	local RarityData = Rarities[Rarity]

	if not RarityData then
		return Animal.DisplayName or Index
	end

	if RarityData.GradientPreset then
		local gradientMap = {
			Rainbow = "rainbow",
			Zebra = "zebra",
			OG = "og",
			YellowRed = "yellowred",
			Greenred = "greenred",
			SlowGreenRed = "slowgreenred"
		}

		local gradientTag = gradientMap[RarityData.GradientPreset]

		if gradientTag then
			return string.format("<%s>%s</%s>", gradientTag, Animal.DisplayName or Index, gradientTag)
		end
	end

	if RarityData.Color and typeof(RarityData.Color) == "Color3" then
		local hex = RarityData.Color:ToHex()
		return string.format('<font color="#%s">%s</font>', hex, Animal.DisplayName or Index)
	end

	return Animal.DisplayName or tostring(Index)
end

ListItems.OnServerInvoke = function(Player, Key, MachineName)
	if Key ~= "a694d84f-7b1b-4cec-b21d-c831b291a0c0" then
		return false, "InvalidKey"
	end

	local Data = StockMachineData[MachineName]

	if not Data then
		return false, "Retry"
	end

	return true, Data
end

local function DeepCopy(tbl)
	if type(tbl) ~= "table" then
		return tbl
	end

	local copy = {}

	for k,v in pairs(tbl) do
		copy[k] = DeepCopy(v)
	end

	return setmetatable(copy, getmetatable(tbl))
end

local function InitializeStock()
	for Recipe,Key in pairs(StockKeys) do

		local Success,Stored = pcall(function()
			return StockStore:GetAsync(Key)
		end)

		if Success and typeof(Stored) == "number" then
			CurrentStock[Recipe] = Stored
		else
			CurrentStock[Recipe] = DefaultStock[Recipe]
		end

		ReplicatedStorage:SetAttribute(Key,nil)
		ReplicatedStorage:SetAttribute(Key,CurrentStock[Recipe])
	end
end

local function ConsumeStock(Recipe)
	local Key = StockKeys[Recipe]
	local Stock = CurrentStock[Recipe]

	if not Stock or Stock <= 0 then
		return false
	end

	Stock -= 1
	CurrentStock[Recipe] = Stock

	ReplicatedStorage:SetAttribute(Key,nil)
	ReplicatedStorage:SetAttribute(Key,Stock)

	UpdateStockBillboard()

	-- Synchroniser le stock avec tous les autres serveurs en temps réel
	pcall(function()
		MessagingService:PublishAsync("StockEventSetStock", {
			Key = Key,
			Stock = Stock,
		})
	end)

	-- Sauvegarder dans le DataStore (avec debounce pour éviter les limites de taux)
	if not SaveCooldown then
		SaveCooldown = true

		task.delay(5,function()
			SaveCooldown = false
			-- Sauvegarder la valeur la plus récente si une sauvegarde était en attente
			if PendingSave then
				local save = PendingSave
				PendingSave = nil
				pcall(function()
					StockStore:SetAsync(save.Key, save.Stock)
				end)
			end
		end)

		pcall(function()
			StockStore:SetAsync(Key,Stock)
		end)
	else
		-- Stocker la valeur la plus récente pour qu'elle soit sauvegardée quand le cooldown expire
		PendingSave = {Key = Key, Stock = Stock}
	end

	return true
end

local function FindFreePodiumSlot(Podiums)
	for Index = 1,50 do
		if Podiums[Index] == nil or Podiums[Index] == "Empty" then
			return Index
		end
	end

	return nil
end

local function HasAllRequiredAnimals(Player)
	local Data = Synchronizer:Get(Player)
	if not Data then return false end

	local Podiums = Data:Get("AnimalPodiums") or {}
	local Available = {}

	for _,PodiumData in pairs(Podiums) do
		if type(PodiumData) == "table"
			and PodiumData.Machine
			and PodiumData.Machine.Type == "Taco8"
			and not PodiumData.Machine.Active then

			local Name = PodiumData.Index
			Available[Name] = (Available[Name] or 0) + 1
		end
	end

	for RecipeName,Recipe in pairs(StockMachineData.Taco8) do

		local Valid = true

		for _,Required in pairs(Recipe.Inputs) do
			if (Available[Required] or 0) < 1 then
				Valid = false
				break
			end
		end

		if Valid then
			return true,RecipeName,Recipe
		end
	end

	return false
end

local function ConsumeAnimals(Player,Recipe)
	local Data = Synchronizer:Get(Player)
	if not Data then return false end

	local Podiums = Data:Get("AnimalPodiums") or {}
	local Required = {}

	for _,AnimalName in pairs(Recipe.Inputs) do
		Required[AnimalName] = (Required[AnimalName] or 0) + 1
	end

	local ToActivate = {}

	for Index,PodiumData in pairs(Podiums) do
		if type(PodiumData) == "table"
			and PodiumData.Machine
			and PodiumData.Machine.Type == "Taco8"
			and not PodiumData.Machine.Active then

			local Name = PodiumData.Index

			if Required[Name] and Required[Name] > 0 then
				table.insert(ToActivate,Index)
				Required[Name] -= 1
			end
		end
	end

	for _,Amount in pairs(Required) do
		if Amount > 0 then
			return false
		end
	end

	for _,Index in ipairs(ToActivate) do
		Podiums[Index].Machine.Active = true
	end

	Data:Set("AnimalPodiums",Podiums)

	return true
end

local function IsValidTacoAnimal(AnimalName)
	for _,Recipe in pairs(StockMachineData.Taco8) do
		for _,Required in pairs(Recipe.Inputs) do
			if Required == AnimalName then
				return true
			end
		end
	end
	return false
end

Delivery.OnServerInvoke = function(Player,MachineName,Hitbox)
	local Data = Synchronizer:Get(Player)
	if not Data then return false end

	local StealData = StealService:GetStealData(Player)
	if not StealData then return false end

	local StolenAnimalData = StealData.StolenAnimalData
	if not StolenAnimalData then return false end

	local AnimalName = StolenAnimalData.Index
	if not IsValidTacoAnimal(AnimalName) then
		return false
	end
	local Traits = StolenAnimalData.Traits
	local Mutation = StolenAnimalData.Mutation

	if Traits then
		Traits = DeepCopy(Traits)
	end

	local Podiums = Data:Get("AnimalPodiums") or {}

	local OriginalPodiumIndex = StealData.PodiumIndex
	local Slot = OriginalPodiumIndex or FindFreePodiumSlot(Podiums)

	if not Slot then
		return false
	end

	Podiums[Slot] = {
		Index = AnimalName,
		LastCollect = StolenAnimalData.LastCollect or workspace:GetServerTimeNow(),
		OfflineGain = StolenAnimalData.OfflineGain,
		Mutation = Mutation,
		Traits = Traits,
		Machine = {
			Type = "Taco8",
			Active = false
		}
	}

	Data:Set("AnimalPodiums",Podiums)
	Data:Set("AnimalAddedOrRemoved",workspace:GetServerTimeNow())

	StealService:CancelSteal(Player)

	local SuccessSound = ReplicatedStorage.Sounds.Sfx.Success

	NotificationService.Notify(
		Player,
		"You gave Nito "..ColoredName(AnimalName).."!",
		5,
		SuccessSound
	)

	return true
end

local function HandleReturn(Player,PodiumIndex)
	local Data = Synchronizer:Get(Player)
	if not Data then return end

	local Podiums = Data:Get("AnimalPodiums") or {}
	local PodiumData = Podiums[PodiumIndex]

	if not PodiumData then return end
	if not PodiumData.Machine or PodiumData.Machine.Type ~= "Taco8" then return end

	PodiumData.Machine = nil
	Podiums[PodiumIndex] = PodiumData

	Data:Set("AnimalPodiums",Podiums)
	Data:Set("AnimalAddedOrRemoved",workspace:GetServerTimeNow())
end

Return.OnServerEvent:Connect(HandleReturn)
StandardReturn.OnServerEvent:Connect(HandleReturn)

Redeem.OnServerEvent:Connect(function(Player, ...)
	local args = {...}
	print("[StockEvent] Redeem called by:", Player.Name, "Args:", #args)
	local HasRecipe,RecipeName,Recipe = HasAllRequiredAnimals(Player)
	print("[StockEvent] HasRecipe:", HasRecipe, "RecipeName:", RecipeName)
	if not HasRecipe then 
		print("[StockEvent] No recipe found for player:", Player.Name)
		return 
	end

	if not ConsumeStock(RecipeName) then
		print("[StockEvent] Stock consumption failed for:", RecipeName)
		NotificationService.Error(Player,"Sold Out!")
		return
	end
	print("[StockEvent] Stock consumed for:", RecipeName)

	local ConsumeResult = ConsumeAnimals(Player,Recipe)
	print("[StockEvent] ConsumeAnimals result:", ConsumeResult)
	if not ConsumeResult then
		print("[StockEvent] Failed to consume animals for:", RecipeName)
		return
	end

	print("[StockEvent] Spawning animal:", Recipe.Output)
	print("[StockEvent] AnimalData exists:", AnimalsDB[Recipe.Output] ~= nil)
	AnimalService.SpawnForcedAnimal(AnimalsDB[Recipe.Output])
	print("[StockEvent] SpawnForcedAnimal called")

	local Data = Synchronizer:Get(Player)
	local Podiums = Data:Get("AnimalPodiums") or {}

	for Index,Value in pairs(Podiums) do
		if type(Value) == "table"
			and Value.Machine
			and Value.Machine.Type == "Taco8"
			and Value.Machine.Active then

			Podiums[Index] = "Empty"
		end
	end

	Data:Set("AnimalPodiums",Podiums)
	Data:Set("AnimalAddedOrRemoved",workspace:GetServerTimeNow())

	NotificationService.Success(Player,Recipe.Output.." Spawned!")
end)

function StockEventService:Start()
	ReplicatedStorage:SetAttribute("StockEvent", true)
	InitializeStock()
	UpdateStockBillboard()

	-- Synchroniser CurrentStock quand un attribut de stock change (ex: via commande setstock)
	for Recipe, Key in pairs(StockKeys) do
		ReplicatedStorage:GetAttributeChangedSignal(Key):Connect(function()
			local newVal = ReplicatedStorage:GetAttribute(Key)
			if typeof(newVal) == "number" then
				CurrentStock[Recipe] = newVal
				UpdateStockBillboard()
			end
		end)
	end

	-- Écouter les changements de stock venant des autres serveurs (global)
	local MessagingService = game:GetService("MessagingService")
	pcall(function()
		if not _G._sub_StockEventSetStock then
			_G._sub_StockEventSetStock = true
			MessagingService:SubscribeAsync("StockEventSetStock", function(message)
				local data = message.Data
				if not data or not data.Key or data.Stock == nil then return end

				-- Trouver le Recipe correspondant au Key
				for recipe, key in pairs(StockKeys) do
					if key == data.Key then
						CurrentStock[recipe] = data.Stock
						ReplicatedStorage:SetAttribute(key, nil)
						ReplicatedStorage:SetAttribute(key, data.Stock)
						UpdateStockBillboard()
						break
					end
				end
			end)
		end
	end)

	for _,Player in pairs(Players:GetPlayers()) do
		Synchronizer:Wait(Player)
	end

	Players.PlayerAdded:Connect(function(Player)
		Synchronizer:Wait(Player)

		for Recipe,Key in pairs(StockKeys) do
			ReplicatedStorage:SetAttribute(Key,nil)
			ReplicatedStorage:SetAttribute(Key,CurrentStock[Recipe])
		end
	end)

	task.delay(2,function()
		for Recipe,Key in pairs(StockKeys) do
			ReplicatedStorage:SetAttribute(Key,nil)
			ReplicatedStorage:SetAttribute(Key,CurrentStock[Recipe])
		end
	end)
end

function StockEventService:SetStock(Recipe, Amount)
	local Key = StockKeys[Recipe]
	if not Key then
		return false, "Unknown recipe: " .. tostring(Recipe)
	end

	local numAmount = tonumber(Amount)
	if not numAmount or numAmount < 0 then
		return false, "Invalid amount"
	end

	numAmount = math.floor(numAmount)
	CurrentStock[Recipe] = numAmount

	ReplicatedStorage:SetAttribute(Key, nil)
	ReplicatedStorage:SetAttribute(Key, numAmount)

	UpdateStockBillboard()

	pcall(function()
		StockStore:SetAsync(Key, numAmount)
	end)

	return true, numAmount
end

function StockEventService:GetStockKeys()
	local keys = {}
	for recipe, key in pairs(StockKeys) do
		table.insert(keys, recipe)
	end
	return keys
end

function StockEventService:GetCurrentStock(Recipe)
	return CurrentStock[Recipe]
end

return StockEventService