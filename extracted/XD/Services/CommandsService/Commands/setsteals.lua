local module = function(Conch, Config)
	Conch.register("setsteals", {
		description = "Set a player's steal count.",
		permissions = { Config.RequiredRole or "super-user" },

		arguments = function()
			return
				{
					kind = "argument",
					type = "player",
					name = "Player",
				},
				{
					kind = "argument",
					type = "number",
					name = "Amount",
				}
		end,

		callback = function(targetPlayer, amount)
			if not targetPlayer then
				return "❌ Player not found"
			end

			if amount == nil then
				return "❌ Amount must not be nil"
			end

			local ReplicatedStorage = game:GetService("ReplicatedStorage")
			local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)
			
			local playerChannel = Synchronizer:Get(targetPlayer)
			if not playerChannel then
				return "❌ Player data not found"
			end

			playerChannel:Set("Steals", amount)

			return string.format("✅ Set %s's steals to %d", targetPlayer.Name, amount)
		end
	})
end

return module
