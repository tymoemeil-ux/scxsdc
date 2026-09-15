local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local Animals = require(ReplicatedStorage.Datas.Animals)
local AnimalService = require(ServerScriptService.Services.AnimalService)
local NotificationService = require(ServerScriptService.Services.NotificationService)
local ShopService = require(ServerScriptService.Services.ShopService)

local PurchaseByAnimal = ReplicatedStorage.Remotes:WaitForChild("PurchaseSpecificAnimal")

local RARITY_PRODUCTS = {
	Secret = { ProductId = 3610348323, Price = 150  },
	OG     = { ProductId = 3610348419, Price = 799 },
	Admin  = { ProductId = 3610348447, Price = 100 },
	BZH    = { ProductId = 3610348472, Price = 9999 },
}

local ProductToAnimal = {}
local PendingPurchase = {}

local function shuffle(t)
	for i = #t, 2, -1 do
		local j = math.random(1, i)
		t[i], t[j] = t[j], t[i]
	end
end

for rarity, info in pairs(RARITY_PRODUCTS) do
	ProductToAnimal[info.ProductId] = rarity
end

PurchaseByAnimal.OnServerEvent:Connect(function(player, animalName)
	local animalData = Animals[animalName]
	if not animalData then return end

	local rarity = animalData.Rarity
	local info = RARITY_PRODUCTS[rarity]
	if not info then return end

	PendingPurchase[player.UserId] = animalName

	MarketplaceService:PromptProductPurchase(player, info.ProductId)
end)

Players.PlayerRemoving:Connect(function(player)
	PendingPurchase[player.UserId] = nil
end)

local originalProcessPurchase = ShopService.ProcessPurchase
ShopService.ProcessPurchase = function(self, player, productId)
	local rarity = ProductToAnimal[productId]
	if rarity then
		local animalName = PendingPurchase[player.UserId]

		if animalName and Animals[animalName] and Animals[animalName].Rarity == rarity then
			PendingPurchase[player.UserId] = nil
			AnimalService.spawnAnimalInBase(player, animalName, nil, nil)
			NotificationService.Success(player, string.format("You got: %s! Successfully purchased!", Animals[animalName].DisplayName))
		else
			local Candidates = {}
			for Name, Data in pairs(Animals) do
				if Data.Rarity == rarity then
					table.insert(Candidates, { Name = Name, Data = Data })
				end
			end
			if #Candidates > 0 then
				shuffle(Candidates)
				local Chosen = Candidates[1]
				AnimalService.spawnAnimalInBase(player, Chosen.Name, nil, nil)
				NotificationService.Success(player, string.format("You got: %s! Successfully purchased!", Chosen.Data.DisplayName))
			end
		end
		return
	end
	return originalProcessPurchase(self, player, productId)
end