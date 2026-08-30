local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local EventService = require(ServerScriptService.Services.EventService)
local NotificationService = require(ServerScriptService.Services.NotificationService)
local ShopService = require(ServerScriptService.Services.ShopService)

local PurchaseEvent = ReplicatedStorage.Remotes:WaitForChild("EventShop/Purchase")

local EVENT_PRODUCT_ID = 3611444787

local Pending = {}

PurchaseEvent.OnServerEvent:Connect(function(player, eventName)
	if not EventService.EventConfigs[eventName] then return end
	Pending[player.UserId] = eventName
	MarketplaceService:PromptProductPurchase(player, EVENT_PRODUCT_ID)
end)

Players.PlayerRemoving:Connect(function(player)
	Pending[player.UserId] = nil
end)

local originalProcessPurchase = ShopService.ProcessPurchase
ShopService.ProcessPurchase = function(self, player, productId)
	if productId == EVENT_PRODUCT_ID then
		local eventName = Pending[player.UserId]
		Pending[player.UserId] = nil

		if eventName and EventService.EventConfigs[eventName] then
			EventService:ExecuteEvent(eventName)

			NotificationService.Success(
				player,
				("🎉 You launched: %s!"):format(eventName)
			)

			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= player then
					NotificationService.Info(
						p,
						("⚡ %s launched the %s event!"):format(player.Name, eventName)
					)
				end
			end
		end

		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	return originalProcessPurchase(self, player, productId)
end