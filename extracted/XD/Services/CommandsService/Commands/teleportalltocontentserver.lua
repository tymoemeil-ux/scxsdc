local module = function(Conch, Config)
	local Players = game:GetService("Players")

	local PlacesService = require(game.ServerScriptService.Services.PlacesService)

	Conch.register("teleportalltocontentserver", {
		permissions = { Config.RequiredRole or "super-user" },

		arguments = function()
			return nil
		end,

		callback = function()
			local players = Players:GetPlayers()

			if #players == 0 then
				return false, "No players to teleport"
			end

			local success = PlacesService:TeleportAll("Content")

			if not success then
				return false, "Teleport failed"
			end

			return "teleported"
		end
	})
end

return module