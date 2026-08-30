--Made By FaypleStudios 
--Our Discord Server , https://discord.gg/Cv4J9mEUfj
local module = {}
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local MessagingService = game:GetService("MessagingService")
local DataStoreService = game:GetService("DataStoreService")
local StockStore = DataStoreService:GetDataStore("GlobalMerchantStock")
local Net = require(ReplicatedStorage.Packages.Net)
local MerchantData = require(ReplicatedStorage.Datas.MerchantData)
local MoneyService = require(script.Parent.Parent.Services.MoneyService)
local AnimalService = require(script.Parent.Parent.Services.AnimalService)
local Animals = require(ReplicatedStorage.Datas.Animals)
local PlotService = require(script.Parent.Parent.Services.PlotService)
local Animation = Net:RemoteEvent("MerchantService/Animation")
local Buy = Net:RemoteFunction("MerchantService/Buy")
local NotificationEvent = Net:RemoteEvent("NotificationService/Notify")
local UpdateTimerEvent = Net:RemoteEvent("MerchantService/UpdateTimer")
local MerchantNextAttr = "MerchantNextRestockEpoch"
local GLOBAL_STOCK_TOPIC = "GlobalMerchantStockUpdate"
local GLOBAL_COMMAND_TOPIC = "GlobalMerchantCommand"
local initialized = false
local locks = {}
local Cooldowns = {}
local PurchaseLocks = {}
local PURCHASE_COOLDOWN = 5
local REFRESH_PERIOD = 30 * 60 -- 30 mins
local lastPerritoRestock = 0
local lastGrandeRestock = 0
local PERRITO_COOLDOWN = 90 * 60 -- 1.5 HOURS
local GRANDE_COOLDOWN = 180 * 60 -- 3 HOURS
local restockCounter = 0
local BRAINROTS_CONFIG = {
	["Trippi Troppi"] = 10000,
	["Trulimero Trulicina"] = 50,
	["Tralalero Tralala"] = 50,
	["Beluga Beluga"] = 50,
}
local SPECIAL_ITEMS = {
	["Graipuss Medusi"] = true,
	["Noo my Eggs"] = true
}
local LUCKY_BLOCKS = {
	["Mythic Lucky Block"] = 5,
	["Brainrot God Lucky Block"] = 3,
}
local function halfHour(now)
	now = now or Workspace:GetServerTimeNow()
	local dt = DateTime.fromUnixTimestamp(now)
	local m = tonumber(dt:FormatUniversalTime("mm","en-us")) or 0
	return (m < 30) and "00" or "30"
end
local function attrNameFor(entry, now)
	now = now or Workspace:GetServerTimeNow()
	local dt = DateTime.fromUnixTimestamp(now)
	local Y = dt:FormatUniversalTime("YYYY","en-us")
	local M = dt:FormatUniversalTime("MM","en-us")
	local D = dt:FormatUniversalTime("DD","en-us")
	local H = dt:FormatUniversalTime("HH","en-us")
	local mm = halfHour(now)
	local key = string.format("%s-%s%s%s-%s%s", entry.StockKey, Y, M, D, H, mm)
	return "StockEvent_" .. (key:gsub("%s","_"))
end
local function publishGlobalStockUpdate(attrName, newAmount, brainrotName, executor)
	local success, result = pcall(function()
		MessagingService:PublishAsync(GLOBAL_STOCK_TOPIC, {
			Type = "StockUpdate",
			Attribute = attrName,
			Amount = newAmount,
			Brainrot = brainrotName,
			Executor = executor or "System",
			Timestamp = Workspace:GetServerTimeNow()
		})
	end)
	if not success then
		warn("Failed to publish global stock update:", result)
	end
end
local function subscribeToGlobalUpdates()
	pcall(function()
		MessagingService:SubscribeAsync(GLOBAL_STOCK_TOPIC, function(message)
			local data = message.Data
			if data and data.Type == "StockUpdate" then
				ReplicatedStorage:SetAttribute(data.Attribute, data.Amount)
			end
		end)
	end)

	-- Subscribe to cross-server SetStock commands (from setstockBrainrotShopGlobal)
	pcall(function()
		MessagingService:SubscribeAsync(GLOBAL_COMMAND_TOPIC, function(message)
			local data = message.Data
			if not data then return end

			if data.type == "SetStock" then
				ReplicatedStorage:SetAttribute(data.attribute, data.amount)

				local notifMsg = string.format("SUKUNA has restocked the %s", data.coloredName or data.brainrotName or "item")
				for _, player in ipairs(Players:GetPlayers()) do
					NotificationEvent:FireClient(player, notifMsg, 6, "Sounds.Sfx.Success")
				end

				-- Trigger merchant animation on receiving servers too
				local merchant = Workspace:FindFirstChild("Merchant")
				if merchant then
					local rig = merchant:FindFirstChild("Rig")
					local playEvent = rig and rig:FindFirstChild("Play")
					if playEvent and playEvent:IsA("BindableEvent") then
						playEvent:Fire(1)
					end
				end
			end
		end)
	end)
end
local function updateMerchantTimer()
	local now = Workspace:GetServerTimeNow()
	local nextRestock = ReplicatedStorage:GetAttribute(MerchantNextAttr) or (now + REFRESH_PERIOD)
	local timeLeft = math.max(0, nextRestock - now)
	local minutes = math.floor(timeLeft / 60)
	local seconds = timeLeft % 60
	local timeString = string.format("Restocking in %dm %ds", minutes, seconds)
	--UpdateTimerEvent:FireAllClients(timeString)
	local merchant = workspace:FindFirstChild("Merchant")
	if merchant and merchant:FindFirstChild("Overhead") then
		local billboard = merchant.Overhead:FindFirstChild("BillboardGui")
		if billboard and billboard:FindFirstChild("Countdown") then
			billboard.Countdown.Text = timeString
		end
	end
end
local function restockMerchant()
	restockCounter = restockCounter + 1
	local restockedCount = 0
	local now = Workspace:GetServerTimeNow()
	local restockList = {}
	for _, entry in ipairs(MerchantData.Brainrots) do
		if entry and entry.StockKey and entry.Brainrot then
			if not SPECIAL_ITEMS[entry.Brainrot] then
				local stockAmount = BRAINROTS_CONFIG[entry.Brainrot] or LUCKY_BLOCKS[entry.Brainrot]
				if stockAmount then
					local attrName = attrNameFor(entry, now)
					local dsStock = stockAmount
					pcall(function()
						dsStock = StockStore:UpdateAsync(attrName, function(oldValue)
							return oldValue or stockAmount
						end)
					end)
					ReplicatedStorage:SetAttribute(attrName, dsStock)
					restockedCount = restockedCount + 1
					table.insert(restockList, entry.Brainrot)
					publishGlobalStockUpdate(attrName, dsStock, entry.Brainrot, "System")
				end
			end
		end
	end
	if now - lastPerritoRestock >= PERRITO_COOLDOWN then
		for _, entry in ipairs(MerchantData.Brainrots) do
			if entry and entry.Brainrot == "Graipuss Medusi" then
				local attrName = attrNameFor(entry, now)
				local dsStock = 1
				pcall(function()
					dsStock = StockStore:UpdateAsync(attrName, function(oldValue)
						return oldValue or 1
					end)
				end)
				ReplicatedStorage:SetAttribute(attrName, dsStock)
				restockedCount = restockedCount + 1
				table.insert(restockList, "Graipuss Medusi (Special)")
				lastPerritoRestock = now
				publishGlobalStockUpdate(attrName, dsStock, "Graipuss Medusi", "System")
				break
			end
		end
	end
	if now - lastGrandeRestock >= GRANDE_COOLDOWN then
		for _, entry in ipairs(MerchantData.Brainrots) do
			if entry and entry.Brainrot == "Noo my Eggs" then
				local attrName = attrNameFor(entry, now)
				local dsStock = 1
				pcall(function()
					dsStock = StockStore:UpdateAsync(attrName, function(oldValue)
						return oldValue or 1
					end)
				end)
				ReplicatedStorage:SetAttribute(attrName, dsStock)
				restockedCount = restockedCount + 1
				table.insert(restockList, "Noo my Eggs (Special)")
				lastGrandeRestock = now
				publishGlobalStockUpdate(attrName, dsStock, "Noo my Eggs", "System")
				break
			end
		end
	end
	local nextT = now + REFRESH_PERIOD
	ReplicatedStorage:SetAttribute(MerchantNextAttr, nextT)
	updateMerchantTimer()
	local specialCount = 0
	for _, item in ipairs(restockList) do
		if string.find(item, "Special") then
			specialCount = specialCount + 1
		end
	end
	-- No notification sent on automatic restock or server start.
	-- The "SUKUNA has restocked" message is ONLY sent by the setstockBrainrotShopGlobal command.
end
local function withLock(key, fn)
	while locks[key] do task.wait() end
	locks[key] = true
	local ok, results = pcall(fn)
	locks[key] = nil
	if not ok then
		return false, tostring(results)
	end
	return true, results
end
local function ensureInit()
	if initialized then return end
	initialized = true
	local now = Workspace:GetServerTimeNow()
	local nextT = now + REFRESH_PERIOD
	ReplicatedStorage:SetAttribute(MerchantNextAttr, nextT)
	lastPerritoRestock = now
	lastGrandeRestock = now
	subscribeToGlobalUpdates()
	restockMerchant()
	task.spawn(function()
		while true do
			now = Workspace:GetServerTimeNow()
			local waitFor = math.max(0, nextT - now)
			local timerStart = tick()
			while tick() - timerStart < waitFor do
				updateMerchantTimer()
				task.wait(1)
			end

			restockMerchant()
			now = Workspace:GetServerTimeNow()
			nextT = now + REFRESH_PERIOD
			ReplicatedStorage:SetAttribute(MerchantNextAttr, nextT)
		end
	end)
	Buy.OnServerInvoke = function(player, _, index)

		-- Anti spam auto clicker
		if PurchaseLocks[player.UserId] then
			return false
		end

		PurchaseLocks[player.UserId] = true

		local function unlock()
			PurchaseLocks[player.UserId] = nil
		end

		local ts = Workspace:GetServerTimeNow()

		local last = Cooldowns[player.UserId]
		if last and ts - last < PURCHASE_COOLDOWN then
			unlock()
			NotificationEvent:FireClient(player, "<font color='#EC2321'>Please wait a few seconds before buying another brainrot</font>", 2, "Sounds.Sfx.Error")
			return false
		end
		local entry = MerchantData.Brainrots[index]
		if not entry then
			unlock()
			return false
		end

		local animal = Animals[entry.Brainrot]
		if not animal then
			unlock()
			return false
		end

		local price = animal.Price or 0

		if not MoneyService:CanAfford(player, price) then
			unlock()
			return false
		end

		local attrName = attrNameFor(entry)

		-- Try to decrement stock globally in DataStore (atomic across all servers)
		local stockDecremented = false
		local newStockValue = nil
		local dsSuccess, dsErr = pcall(function()
			newStockValue = StockStore:UpdateAsync(attrName, function(currentValue)
				currentValue = currentValue or 0
				if currentValue <= 0 then
					return 0
				end
				stockDecremented = true
				return currentValue - 1
			end)
		end)

		if dsSuccess and stockDecremented and newStockValue ~= nil then
			-- Global stock decrement succeeded
			ReplicatedStorage:SetAttribute(attrName, newStockValue)
			publishGlobalStockUpdate(attrName, newStockValue, entry.Brainrot, player.Name)
		elseif dsSuccess and not stockDecremented then
			unlock()
			return false
		else
			-- DataStore failed, fall back to local attribute (best effort)
			local success, result = withLock(attrName, function()
				local currentStock = ReplicatedStorage:GetAttribute(attrName)
				if type(currentStock) ~= "number" or currentStock <= 0 then
					return nil, "Sold out"
				end
				local newStock = currentStock - 1
				ReplicatedStorage:SetAttribute(attrName, newStock)
				publishGlobalStockUpdate(attrName, newStock, entry.Brainrot, player.Name)
				return newStock
			end)
			if not success or not result then
				unlock()
				return false
			end

			newStockValue = result
		end

		MoneyService:Add(player, -price)
		local rig = workspace:FindFirstChild("Merchant")
		rig = rig and rig:FindFirstChild("Rig")
		local playEvent = rig and rig:FindFirstChild("Play")
		if playEvent and playEvent:IsA("BindableEvent") then
			playEvent:Fire(2.5)
		end
		Animation:FireAllClients(nil, animal.Rarity)
		local plot = PlotService.getPlot(player)
		if plot then
			AnimalService.spawnAnimalCustom(animal, nil, nil, nil, {
				Start = workspace.Merchant and workspace.Merchant.Prompt or nil,
				End = plot.AnimalTarget,
				Owner = player
			})
		end
	Cooldowns[player.UserId] = ts

	unlock()

	return true
	end
end
function module.Start()
	task.spawn(ensureInit)
	--ensureInit()
end
--ensureInit()
return module