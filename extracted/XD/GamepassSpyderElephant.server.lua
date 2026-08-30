local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

-- [FIX] Requires rendus paresseux (lazy) pour éviter le crash au démarrage
local Synchronizer, AnimalService, Animals, TraitsData

local DataStoreService = game:GetService("DataStoreService")
local PlayerGrantStore = DataStoreService:GetDataStore("NitoElephantGrants_v1")
local StockStore = DataStoreService:GetDataStore("NitoElephantStock_v1")

local GAMEPASS_ID = 1919102291
local ANIMAL_NAME = "Nito Elephant"
local MAX_PURCHASES = 20

-- ============================================
-- SYSTÈME DE STOCK LIMITÉ
-- ============================================
local purchaseCount = 0

-- Charger le stock global sauvegardé au démarrage du serveur
local stockLoadSuccess, savedStock = pcall(function()
	return StockStore:GetAsync("PurchaseCount")
end)
if stockLoadSuccess and typeof(savedStock) == "number" then
	purchaseCount = savedStock
	print("[NitoElephant] Stock chargé depuis le DataStore : " .. purchaseCount .. " / " .. MAX_PURCHASES)
else
	print("[NitoElephant] Aucun stock sauvegardé, démarrage à 0")
end

local prompteeFolder = workspace:FindFirstChild("Nito Elephant Gamepass by legamer")
local ungroupFolder = prompteeFolder and prompteeFolder:FindFirstChild("Ungroup in Workspace")
local prompteePart = ungroupFolder and ungroupFolder:FindFirstChild("promptee")
local proximityPrompt = prompteePart and prompteePart:FindFirstChild("prompt1")

-- Trouver le modele Nito Elephant pour les TextLabels "Limited"
local nitoElephantModel = ungroupFolder and ungroupFolder:FindFirstChild("Nito Elephant")
local limitedLabels = {}
if nitoElephantModel then
	for _, descendant in nitoElephantModel:GetDescendants() do
		if descendant:IsA("TextLabel") and string.find(descendant.Text, "Limited") then
			table.insert(limitedLabels, descendant)
		end
	end
end

local function updateStockDisplay()
	local remaining = MAX_PURCHASES - purchaseCount
	if prompteePart then
		prompteePart:SetAttribute("RemainingStock", remaining)
	end
	if remaining <= 0 then
		if proximityPrompt then
			proximityPrompt.Enabled = false
			proximityPrompt.ActionText = "Sold Out"
		end
		for _, label in limitedLabels do
			label.Text = "Sold Out !"
		end
	elseif proximityPrompt then
		proximityPrompt.Enabled = true
		proximityPrompt.ActionText = "Acheter (" .. remaining .. " restant)"
		for _, label in limitedLabels do
			label.Text = remaining .. " Limited !"
		end
	end
end

updateStockDisplay()

-- ============================================
-- SYSTÈME DE CHANCE : Traits & Mutations
-- ============================================

-- Chance d'obtenir une mutation (35%)
local MUTATION_CHANCE = 0.35

-- Poids des mutations (plus élevé = plus commun)
local MUTATION_WEIGHTS = {
	Gold = 30,
	Diamond = 15,
	Bloodrot = 10,
	Candy = 8,
	Lava = 6,
	Galaxy = 4,
	YinYang = 3,
	Radioactive = 2,
	Rainbow = 1.5,
	Cursed = 1,
	Divine = 0.5,
}

-- Probabilités du nombre de traits
-- 1 trait : 50%, 2 traits : 35%, 3 traits : 15%
local TRAIT_COUNT_PROBS = {
	{count = 1, chance = 0.50},
	{count = 2, chance = 0.85},  -- cumulatif (0.50 + 0.35)
	{count = 3, chance = 1.00},  -- cumulatif (0.85 + 0.15)
}

local function getRandomMutation()
	-- Chance d'obtenir une mutation
	if math.random() > MUTATION_CHANCE then
		return nil -- Pas de chance, pas de mutation !
	end

	-- Sélection pondérée parmi les mutations
	local totalWeight = 0
	for _, weight in pairs(MUTATION_WEIGHTS) do
		totalWeight = totalWeight + weight
	end

	local roll = math.random() * totalWeight
	local current = 0

	for mutationName, weight in pairs(MUTATION_WEIGHTS) do
		current = current + weight
		if roll <= current then
			return mutationName
		end
	end

	return nil
end

local function getRandomTraits()
	-- [FIX] Lazy require TraitsData
	TraitsData = TraitsData or require(ReplicatedStorage.Datas.Traits)

	-- Construire la liste de tous les traits disponibles
	local traitNames = {}
	for traitName, _ in pairs(TraitsData) do
		table.insert(traitNames, traitName)
	end

	-- Déterminer le nombre de traits selon la chance
	local roll = math.random()
	local numTraits = 1
	for _, entry in ipairs(TRAIT_COUNT_PROBS) do
		if roll <= entry.chance then
			numTraits = entry.count
			break
		end
	end

	-- Sélectionner des traits uniques au hasard
	local selected = {}
	local available = {table.unpack(traitNames)}

	for i = 1, math.min(numTraits, #available) do
		local idx = math.random(1, #available)
		table.insert(selected, available[idx])
		table.remove(available, idx)
	end

	return selected
end

local function checkAndGrantAnimal(player)
	-- [FIX] Lazy requires ici pour éviter le crash au démarrage du serveur
	Synchronizer = Synchronizer or require(ReplicatedStorage.Packages.Synchronizer)
	AnimalService = AnimalService or require(ServerScriptService.Services.AnimalService)
	Animals = Animals or require(ReplicatedStorage.Datas.Animals)

	-- Attendre que les données du joueur soient chargées
	local playerChannel = Synchronizer:Wait(player)
	if not playerChannel then return end

	-- Vérifier si le joueur a déjà reçu son Nito Elephant (DataStore global, persistant)
	local grantKey = "Player_" .. player.UserId
	local grantSuccess, alreadyGranted = pcall(function()
		return PlayerGrantStore:GetAsync(grantKey)
	end)
	if grantSuccess and alreadyGranted then
		local NotificationService = require(ServerScriptService.Services.NotificationService)
		NotificationService.Error(player, "❌ Tu as déjà reçu ton Nito Elephant!")
		return
	end

	-- Vérifier le stock restant AVANT de marquer comme reçu
	if purchaseCount >= MAX_PURCHASES then
		local NotificationService = require(ServerScriptService.Services.NotificationService)
		NotificationService.Error(player, "❌ Le Nito Elephant est en rupture de stock!")
		return
	end

	-- Marquer comme reçu dans le DataStore (persistance globale, même après déconnexion)
	pcall(function()
		PlayerGrantStore:SetAsync(grantKey, true)
	end)

	-- Incrémenter le compteur d'achat et sauvegarder globalement
	purchaseCount = purchaseCount + 1
	updateStockDisplay()
	pcall(function()
		StockStore:SetAsync("PurchaseCount", purchaseCount)
	end)

	-- Récupérer les données de l'animal
	local AnimalData = Animals[ANIMAL_NAME]
	if not AnimalData then
		warn("[GamepassSpyderElephant] Animal '" .. ANIMAL_NAME .. "' introuvable dans les données!")
		return
	end

	-- Générer une mutation au hasard avec les chances
	local mutation = getRandomMutation()
	local traits = getRandomTraits()

	-- Faire apparaître le Spyder Elephant sur le tapis (route)
	AnimalService.spawnAnimalCustom(AnimalData, mutation, traits)

	-- Notifier le joueur
	local NotificationService = require(ServerScriptService.Services.NotificationService)
	NotificationService.Success(player, "🎉 Ton Nito Elephant est apparu sur le tapis!" .. (mutation and (" Mutation: " .. mutation .. "!") or ""))
end

-- Exposer la fonction pour le système de Developer Product (géré par ShopService)
_G.GrantNitoElephant = checkAndGrantAnimal
print("[NitoElephant] _G.GrantNitoElephant défini avec succès !")

-- Le spawn du Nito Elephant est déclenché UNIQUEMENT lors de l'achat du Developer Product
-- via le ProcessReceipt (géré par ShopService).
-- Pas de check automatique à la connexion pour éviter de spawn un elephant
-- et consommer du stock aux joueurs qui possèdent déjà le gamepass.
return -- [FIX] Le code ci-dessous est un duplicata accidentel
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)
local AnimalService = require(ServerScriptService.Services.AnimalService)
local Animals = require(ReplicatedStorage.Datas.Animals)
local TraitsData = require(ReplicatedStorage.Datas.Traits)
local MutationsData = require(ReplicatedStorage.Datas.Mutations)

local DataStoreService = game:GetService("DataStoreService")
local PlayerGrantStore = DataStoreService:GetDataStore("NitoElephantGrants_v1")
local StockStore = DataStoreService:GetDataStore("NitoElephantStock_v1")

local GAMEPASS_ID = 1919102291
local ANIMAL_NAME = "Nito Elephant"
local MAX_PURCHASES = 20

-- ============================================
-- SYSTÈME DE STOCK LIMITÉ
-- ============================================
local purchaseCount = 0

-- Charger le stock global sauvegardé au démarrage du serveur
local stockLoadSuccess, savedStock = pcall(function()
	return StockStore:GetAsync("PurchaseCount")
end)
if stockLoadSuccess and typeof(savedStock) == "number" then
	purchaseCount = savedStock
	print("[NitoElephant] Stock chargé depuis le DataStore : " .. purchaseCount .. " / " .. MAX_PURCHASES)
else
	print("[NitoElephant] Aucun stock sauvegardé, démarrage à 0")
end

local prompteeFolder = workspace:FindFirstChild("Nito Elephant Gamepass by legamer")
local ungroupFolder = prompteeFolder and prompteeFolder:FindFirstChild("Ungroup in Workspace")
local prompteePart = ungroupFolder and ungroupFolder:FindFirstChild("promptee")
local proximityPrompt = prompteePart and prompteePart:FindFirstChild("prompt1")

-- Trouver le modele Nito Elephant pour les TextLabels "Limited"
local nitoElephantModel = ungroupFolder and ungroupFolder:FindFirstChild("Nito Elephant")
local limitedLabels = {}
if nitoElephantModel then
	for _, descendant in nitoElephantModel:GetDescendants() do
		if descendant:IsA("TextLabel") and string.find(descendant.Text, "Limited") then
			table.insert(limitedLabels, descendant)
		end
	end
end

local function updateStockDisplay()
	local remaining = MAX_PURCHASES - purchaseCount
	if prompteePart then
		prompteePart:SetAttribute("RemainingStock", remaining)
	end
	if remaining <= 0 then
		if proximityPrompt then
			proximityPrompt.Enabled = false
			proximityPrompt.ActionText = "Sold Out"
		end
		for _, label in limitedLabels do
			label.Text = "Sold Out !"
		end
	elseif proximityPrompt then
		proximityPrompt.Enabled = true
		proximityPrompt.ActionText = "Acheter (" .. remaining .. " restant)"
		for _, label in limitedLabels do
			label.Text = remaining .. " Limited !"
		end
	end
end

updateStockDisplay()

-- ============================================
-- SYSTÈME DE CHANCE : Traits & Mutations
-- ============================================

-- Chance d'obtenir une mutation (35%)
local MUTATION_CHANCE = 0.35

-- Poids des mutations (plus élevé = plus commun)
local MUTATION_WEIGHTS = {
	Gold = 30,
	Diamond = 15,
	Bloodrot = 10,
	Candy = 8,
	Lava = 6,
	Galaxy = 4,
	YinYang = 3,
	Radioactive = 2,
	Rainbow = 1.5,
	Cursed = 1,
	Divine = 0.5,
}

-- Probabilités du nombre de traits
-- 1 trait : 50%, 2 traits : 35%, 3 traits : 15%
local TRAIT_COUNT_PROBS = {
	{count = 1, chance = 0.50},
	{count = 2, chance = 0.85},  -- cumulatif (0.50 + 0.35)
	{count = 3, chance = 1.00},  -- cumulatif (0.85 + 0.15)
}

local function getRandomMutation()
	-- Chance d'obtenir une mutation
	if math.random() > MUTATION_CHANCE then
		return nil -- Pas de chance, pas de mutation !
	end

	-- Sélection pondérée parmi les mutations
	local totalWeight = 0
	for _, weight in pairs(MUTATION_WEIGHTS) do
		totalWeight = totalWeight + weight
	end

	local roll = math.random() * totalWeight
	local current = 0

	for mutationName, weight in pairs(MUTATION_WEIGHTS) do
		current = current + weight
		if roll <= current then
			return mutationName
		end
	end

	return nil
end

local function getRandomTraits()
	-- Construire la liste de tous les traits disponibles
	local traitNames = {}
	for traitName, _ in pairs(TraitsData) do
		table.insert(traitNames, traitName)
	end

	-- Déterminer le nombre de traits selon la chance
	local roll = math.random()
	local numTraits = 1
	for _, entry in ipairs(TRAIT_COUNT_PROBS) do
		if roll <= entry.chance then
			numTraits = entry.count
			break
		end
	end

	-- Sélectionner des traits uniques au hasard
	local selected = {}
	local available = {table.unpack(traitNames)}

	for i = 1, math.min(numTraits, #available) do
		local idx = math.random(1, #available)
		table.insert(selected, available[idx])
		table.remove(available, idx)
	end

	return selected
end

local function checkAndGrantAnimal(player)
	-- Attendre que les données du joueur soient chargées
	local playerChannel = Synchronizer:Wait(player)
	if not playerChannel then return end

	-- Vérifier si le joueur possède le gamepass
	local success, result = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, GAMEPASS_ID)
	end)

	if not success or not result then return end

	-- Vérifier si le joueur a déjà reçu son Nito Elephant (DataStore global, persistant)
	local grantKey = "Player_" .. player.UserId
	local grantSuccess, alreadyGranted = pcall(function()
		return PlayerGrantStore:GetAsync(grantKey)
	end)
	if grantSuccess and alreadyGranted then
		local NotificationService = require(ServerScriptService.Services.NotificationService)
		NotificationService:Send(player, "❌ Tu as déjà reçu ton Nito Elephant!")
		return
	end

	-- Vérifier le stock restant AVANT de marquer comme reçu
	if purchaseCount >= MAX_PURCHASES then
		local NotificationService = require(ServerScriptService.Services.NotificationService)
		NotificationService:Send(player, "❌ Le Nito Elephant est en rupture de stock!")
		return
	end

	-- Marquer comme reçu dans le DataStore (persistance globale, même après déconnexion)
	pcall(function()
		PlayerGrantStore:SetAsync(grantKey, true)
	end)

	-- Incrémenter le compteur d'achat et sauvegarder globalement
	purchaseCount = purchaseCount + 1
	updateStockDisplay()
	pcall(function()
		StockStore:SetAsync("PurchaseCount", purchaseCount)
	end)

	-- Récupérer les données de l'animal
	local AnimalData = Animals[ANIMAL_NAME]
	if not AnimalData then
		warn("[GamepassSpyderElephant] Animal '" .. ANIMAL_NAME .. "' introuvable dans les données!")
		return
	end

	-- Générer une mutation au hasard avec les chances
	local mutation = getRandomMutation()
	local traits = getRandomTraits()

	-- Faire apparaître le Spyder Elephant sur le tapis (route)
	AnimalService.spawnAnimalCustom(AnimalData, mutation, traits)

	-- Notifier le joueur
	local NotificationService = require(ServerScriptService.Services.NotificationService)
	NotificationService:Send(player, "🎉 Ton Nito Elephant est apparu sur le tapis!" .. (mutation and (" Mutation: " .. mutation .. "!") or ""))
end

-- Quand un joueur achète le gamepass en plein jeu
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamePassId, wasPurchased)
	if gamePassId == GAMEPASS_ID and wasPurchased then
		task.spawn(checkAndGrantAnimal, player)
	end
end)

-- Le spawn du Nito Elephant est déclenché UNIQUEMENT lors de l'achat du gamepass
-- via le ProximityPrompt (PromptGamePassPurchaseFinished).
-- Pas de check automatique à la connexion pour éviter de spawn un elephant
-- et consommer du stock aux joueurs qui possèdent déjà le gamepass.