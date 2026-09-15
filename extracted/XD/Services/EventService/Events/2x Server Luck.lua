local Luck = {}

local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local NotificationService = require(ServerScriptService.Services.NotificationService)
local LuckService = require(ServerScriptService.Services.LuckService)

function Luck.OnStart()
	for _, Player: Player in ipairs(Players:GetPlayers()) do
		NotificationService.Notify(
			Player,
			'SUKUNA activated <font color="#79DD2F">x2 Luck Rng Machine</font>!',
			5,
			"Sounds.Sfx.Success"
		)
	end

	LuckService:SetLuck(2)
end

function Luck.OnStop()
	LuckService:SetLuck(1)
end

return Luck