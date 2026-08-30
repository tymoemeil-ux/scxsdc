--Fayple Studios Script , 12.03.26 , do not steal 
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local DataStoreService = game:GetService("DataStoreService")
local StockStore = DataStoreService:GetDataStore("GlobalMerchantStock")
local Net = require(ReplicatedStorage.Packages.Net)
local NotificationEvent = Net:RemoteEvent("NotificationService/Notify")
local Animals = require(ReplicatedStorage.Datas.Animals)
local Rarities = require(ReplicatedStorage.Datas.Rarities)
local GLOBAL_STOCK_TOPIC = "GlobalMerchantStockUpdate"
local GLOBAL_COMMAND_TOPIC = "GlobalMerchantCommand"

local gradientMap = {
	Rainbow = "rainbow",
	Zebra = "zebra",
	OG = "og",
	YellowRed = "yellowred",
	Greenred = "greenred",
	SlowGreenRed = "slowgreenred"
}

local function getColoredName(brainrotName)
	local animalData = Animals[brainrotName]
	if not animalData then return brainrotName end

	local rarityName = animalData.Rarity
	if not rarityName then return brainrotName end

	local rarityData = Rarities[rarityName]
	if not rarityData then return brainrotName end

	local displayName = animalData.DisplayName or brainrotName

	if rarityData.GradientPreset then
		local gradientTag = gradientMap[rarityData.GradientPreset]
		if gradientTag then
			return string.format("<%s>%s</%s>", gradientTag, displayName, gradientTag)
		end
	end

	if rarityData.Color and typeof(rarityData.Color) == "Color3" then
		local hex = rarityData.Color:ToHex()
		return string.format('<font color="#%s">%s</font>', hex, displayName)
	end

	return displayName
end

local module = function(Conch, Config)
	local MerchantData = require(ReplicatedStorage.Datas.MerchantData)

	local function halfHour(now)
		now = now or Workspace:GetServerTimeNow()
		local dt = DateTime.fromUnixTimestamp(now)
		local m = tonumber(dt:FormatUniversalTime("mm","en-us")) or 0
		return (m < 30) and "00" or "30"
	end

	local function getAttrName(stockKey, now)
		now = now or Workspace:GetServerTimeNow()
		local dt = DateTime.fromUnixTimestamp(now)
		local Y = dt:FormatUniversalTime("YYYY","en-us")
		local M = dt:FormatUniversalTime("MM","en-us")
		local D = dt:FormatUniversalTime("DD","en-us")
		local H = dt:FormatUniversalTime("HH","en-us")
		local mm = halfHour(now)

		local keyString = string.format("%s-%s%s%s-%s%s", stockKey, Y, M, D, H, mm)
		return "StockEvent_" .. (keyString:gsub("%s", "_")), keyString
	end

	local function findBrainrot(searchTerm)
		searchTerm = string.lower(searchTerm)

		for _, itemData in ipairs(MerchantData.Brainrots) do
			if itemData and itemData.Brainrot then
				if string.lower(itemData.Brainrot) == searchTerm then
					return itemData
				end
			end
		end

		for _, itemData in ipairs(MerchantData.Brainrots) do
			if itemData and itemData.StockKey then
				if string.lower(itemData.StockKey) == searchTerm then
					return itemData
				end
			end
		end
		return nil
	end
	-- Cross-server subscriptions are now handled by MerchantService
	-- to ensure every server receives the restock and notification reliably.

	Conch.register("setstockBrainrotShopGlobal", {
		permissions = { Config.RequiredRole or "super-user" },
		arguments = function()
			return {
				kind = "argument",
				type = "string",
				name = "BrainrotName"
			},
			{
				kind = "argument",
				type = "number",
				name = "Amount"
			}
		end,
		callback = function(searchTerm, amount, context)
			amount = tonumber(amount)
			if not amount or amount < 0 then
				return false, "Amount must be a positive number."
			end
			local foundItem = findBrainrot(searchTerm)
			if not foundItem then
				return false, string.format("Brainrot '%s' not found.", searchTerm)
			end
			local attrName = getAttrName(foundItem.StockKey)
			local executorName = context and context.Executor and context.Executor.Name or "Server"
			ReplicatedStorage:SetAttribute(attrName, amount)

			-- Write to DataStore (global source of truth) so all servers see the new stock
			-- and purchases can atomically decrement from it
			local dsSuccess, dsErr = pcall(function()
				StockStore:UpdateAsync(attrName, function()
					return amount
				end)
			end)
			if not dsSuccess then
				warn("[setstockBrainrotShopGlobal] Failed to write stock to DataStore:", dsErr)
			end

			-- Send notification directly to all players on this server
			local coloredName = getColoredName(foundItem.Brainrot)
			local notifMsg = string.format("Nito has restocked the %s", coloredName)
			for _, player in ipairs(Players:GetPlayers()) do
				NotificationEvent:FireClient(player, notifMsg, 6, "Sounds.Sfx.Success")
			end

			-- Also publish to other servers via MessagingService
			pcall(function()
				MessagingService:PublishAsync(GLOBAL_COMMAND_TOPIC, {
					type = "SetStock",
					attribute = attrName,
					amount = amount,
					brainrotName = foundItem.Brainrot,
					coloredName = coloredName,
					executor = executorName
				})
			end)
			local merchant = Workspace:FindFirstChild("Merchant")
			if merchant then
				local rig = merchant:FindFirstChild("Rig")
				local playEvent = rig and rig:FindFirstChild("Play")
				if playEvent and playEvent:IsA("BindableEvent") then
					playEvent:Fire(1)
				end
			end
			return string.format("Nito has restocked the %s", getColoredName(foundItem.Brainrot))
		end
	})
end

return module