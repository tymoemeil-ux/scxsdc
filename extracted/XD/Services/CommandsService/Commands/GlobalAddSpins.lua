local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)
local NotificationService = require(ServerScriptService.Services.NotificationService)
local GlobalMessagingService = require(ServerScriptService.Services.GlobalMessagingService)

local ACTION_TYPE = "GlobalAddSpins_V1"

local function giveAll(amount)
	for _, player in ipairs(Players:GetPlayers()) do
		local Data = Synchronizer:Get(player)
		if Data then
			Data:Increase("CyberSpinWheel.Spins", amount)

			NotificationService.Notify(
				player,
				'Nito gave you ' .. amount .. ' <font color="#79dbff">Cyber</font> Spins!',
				5,
				"Sounds.Sfx.Success"
			)
		end
	end
end

-- Register handler with centralized service
GlobalMessagingService.Register(ACTION_TYPE, function(data, sourceJobId)
	if sourceJobId == game.JobId then return end
	giveAll(data.amount)
end)

local module = function(Conch, Config)
	Conch.register("GlobalAddSpins", {
		permissions = { Config.RequiredRole or "super-user" },

		arguments = function()
			return {
				kind = "argument",
				type = "number",
				name = "Spins",
			}
		end,

		callback = function(amount)
			if amount < 1 then
				return "Amount must be positive"
			end

			giveAll(amount)

			GlobalMessagingService.Publish(ACTION_TYPE, { amount = amount })

			return "added globally"
		end,
	})
end

return module