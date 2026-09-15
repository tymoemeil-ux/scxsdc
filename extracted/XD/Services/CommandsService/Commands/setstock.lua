local module = function(Conch, Config)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local DataStoreService = game:GetService("DataStoreService")
	local MessagingService = game:GetService("MessagingService")
	local Players = game:GetService("Players")
	local Net = require(ReplicatedStorage.Packages.Net)
	local NotificationEvent = Net:RemoteEvent("NotificationService/Notify")

	local StockStore = DataStoreService:GetDataStore("Taco8")

	local StockKeys = {
		["Moby Bros"] = "StockEvent_Moby_Bros",
	}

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
		for _, key in pairs(StockKeys) do
			local val = ReplicatedStorage:GetAttribute(key)
			if typeof(val) == "number" then
				TotalStock += val
			end
		end

		if TotalStock <= 0 then
			Countdown.Text = "SOLD OUT"
			Countdown.TextColor3 = Color3.fromRGB(255, 0, 0)
		else
			Countdown.Text = FormatNumber(TotalStock) .. " Left"
			Countdown.TextColor3 = Color3.fromRGB(255, 255, 255)
		end
	end

	-- Écouter les changements de stock venant des autres serveurs
	pcall(function()
		if not _G._sub_setstock then
			_G._sub_setstock = true
			MessagingService:SubscribeAsync("StockEventSetStock", function(message)
				local data = message.Data
				if not data or not data.Key or data.Stock == nil then return end

				ReplicatedStorage:SetAttribute(data.Key, nil)
				ReplicatedStorage:SetAttribute(data.Key, data.Stock)
				UpdateStockBillboard()

				-- Notifier tous les joueurs sur ce serveur
				if data.Message then
					for _, player in ipairs(Players:GetPlayers()) do
						NotificationEvent:FireClient(player, data.Message, 5, "Sounds.Sfx.Success")
					end
				end
			end)
		end
	end)

	Conch.register("setstock", {
		permissions = { Config.RequiredRole or "super-user" },
		arguments = function()
			return
				{ kind="argument", type="string", name="Brainrot Name" },
				{ kind="argument", type="number", name="Stock Amount" }
		end,
		callback = function(brainrotName, stockAmount)
			if not brainrotName or brainrotName == "" then
				return "Error: Brainrot name is required!"
			end

			local Key = StockKeys[brainrotName]
			if not Key then
				local available = {}
				for name, _ in pairs(StockKeys) do
					table.insert(available, name)
				end
				return "Error: Unknown brainrot '" .. tostring(brainrotName) .. "'. Available: " .. table.concat(available, ", ")
			end

			local numAmount = tonumber(stockAmount)
			if not numAmount or numAmount < 0 then
				return "Error: Stock amount must be a valid number >= 0!"
			end

			numAmount = math.floor(numAmount)

			-- Mettre à jour sur ce serveur
			ReplicatedStorage:SetAttribute(Key, nil)
			ReplicatedStorage:SetAttribute(Key, numAmount)
			UpdateStockBillboard()

			-- Sauvegarder dans le DataStore
			local saveOk, saveErr = pcall(function()
				StockStore:SetAsync(Key, numAmount)
			end)

			-- Notifier tous les joueurs sur ce serveur
			local notifMsg = "Stock of '" .. brainrotName .. "' has been set to " .. FormatNumber(numAmount) .. "!"
			for _, player in ipairs(Players:GetPlayers()) do
				NotificationEvent:FireClient(player, notifMsg, 5, "Sounds.Sfx.Success")
			end

			-- Broadcaster à tous les autres serveurs via MessagingService
			pcall(function()
				MessagingService:PublishAsync("StockEventSetStock", {
					Key = Key,
					Stock = numAmount,
					Message = notifMsg,
				})
			end)

			if not saveOk then
				return "Warning: Stock set to " .. FormatNumber(numAmount) .. " but DataStore save failed: " .. tostring(saveErr)
			end

			return "Set stock of '" .. brainrotName .. "' to " .. FormatNumber(numAmount) .. " (GLOBAL)"
		end,
	})
end
return module