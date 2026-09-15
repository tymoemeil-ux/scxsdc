local module = function(Conch, Config)
	local Players = game:GetService("Players")
	local DataStoreService = game:GetService("DataStoreService")
	local SS = game:GetService("ServerScriptService")
	local GlobalStore = DataStoreService:GetDataStore("GLOBAL_RESET_STORE")

	if _G.MessagingHub then
		_G.MessagingHub.Register("GLOBAL_RESET_ALL_DATA", function()
			local DataService = require(SS.Services.DataService)
			for _, target in ipairs(Players:GetPlayers()) do
				pcall(function() DataService:ResetData(target) end)
			end
		end)
	end

	Conch.register("resetdataglobal", {
		description = "Reset les données de TOUS les joueurs (en ligne + hors ligne au prochain join + broadcast cross-serveur).",
		permissions = { Config.RequiredRole or "super-user" },
		arguments = function()
			return {}
		end,
		callback = function()
			local DataService = require(SS.Services.DataService)
			local onlineCount = 0

			-- 1) Incrémenter la version globale de reset dans le DataStore
			--    Les joueurs hors ligne seront reset automatiquement quand ils join
			local newVersion = nil
			local ok, err = pcall(function()
				newVersion = GlobalStore:UpdateAsync("ResetVersion", function(current)
					return (current or 0) + 1
				end)
			end)
			if not ok then
				return false, "Erreur DataStore global: " .. tostring(err)
			end

			-- 2) Reset tous les joueurs en ligne sur CE serveur
			for _, target in ipairs(Players:GetPlayers()) do
				pcall(function() DataService:ResetData(target) end)
				onlineCount = onlineCount + 1
			end

			-- 3) Broadcast aux autres serveurs pour reset leurs joueurs en ligne aussi
			if _G.MessagingHub then
				_G.MessagingHub.Publish("GLOBAL_RESET_ALL_DATA", {})
			end

			return string.format("✅ Global reset v%d: %d joueur(s) en ligne reset. Les joueurs hors ligne seront reset automatiquement à leur prochaine connexion.", newVersion or 0, onlineCount)
		end,
	})
end
return module