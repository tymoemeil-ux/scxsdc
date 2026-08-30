local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Net = require(ReplicatedStorage.Packages.Net)

local StockMachine = require(ServerStorage.Modules.StockData)

local GetStockMachine = Net:RemoteFunction("StockEventService/GetStockMachine")

GetStockMachine.OnServerInvoke = function(player)
	if not player or not player:IsA("Player") then
		return {}
	end

	local Taco8 = StockMachine.Taco8["Moby Bros"]

	return {
		Taco8 = Taco8
	}
end