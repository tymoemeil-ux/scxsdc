-- OG Brainrot Shop Server Handler
-- Handles direct purchase of OG brainrots (no Robux payment required)
-- To switch to real Robux purchases later:
--   1. Create Developer Products on the Roblox Creator Dashboard
--   2. Update ReplicatedStorage.Datas.OGShopConfig with real ProductIds
--   3. Change the client to fire "ModdedShopService/Purchase" instead of "OGShop/Purchase"

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Net = require(ReplicatedStorage.Packages.Net)
local ModdedShopService = require(ServerScriptService.Services.ModdedShopService)
local NotificationService = require(ServerScriptService.Services.NotificationService)
local PlotService = require(ServerScriptService.Services.PlotService)

local PurchaseRemote = Net:RemoteEvent("OGShop/Purchase")

local lastPurchase = {}
local COOLDOWN = 1.0

PurchaseRemote.OnServerEvent:Connect(function(player, brainrotName)
	if type(brainrotName) ~= "string" or #brainrotName > 100 then
		return
	end

	local now = os.time()
	local last = lastPurchase[player]
	if last and now - last < COOLDOWN then
		return
	end
	lastPurchase[player] = now

	if PlotService:IsBaseFull(player) then
		NotificationService.Error(player, "Your base is full! Remove an animal before purchasing.")
		return
	end

	ModdedShopService.Process(player, brainrotName, "Base")
end)

game:GetService("Players").PlayerRemoving:Connect(function(player)
	lastPurchase[player] = nil
end)

print("[OGShopService] OG Brainrot Shop server handler initialized")