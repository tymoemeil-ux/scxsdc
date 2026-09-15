local module = function(Conch, Config)
	local DataStoreService = game:GetService("DataStoreService")
	local Players = game:GetService("Players")
	local SS = game:GetService("ServerScriptService")

	local LEADERBOARD_NAMES = { "Generation", "Steals" }
	local STORE_SUFFIX = "Leaderboard_2"

	if _G.MessagingHub then
		_G.MessagingHub.Register("GLOBAL_RESET_LEADERBOARD", function()
			for _, boardName in ipairs(LEADERBOARD_NAMES) do
				local store = DataStoreService:GetOrderedDataStore(boardName .. STORE_SUFFIX)
				pcall(function()
					local cursor = nil
					repeat
						local pages = store:GetSortedAsync(false, 100)
						if pages then
							local data = pages:GetCurrentPage()
							for _, entry in ipairs(data) do
								pcall(function() store:RemoveAsync(entry.key) end)
							end
							if not pages.IsFinished then
								pcall(function() pages:AdvanceToNextPageAsync() end)
							end
						end
					until not pages or pages.IsFinished
				end)
			end

			-- Reset les joueurs en ligne aussi (remettre leur stat à 0)
			local LeaderboardService = require(SS.Services.LeaderboardService)
			for _, player in ipairs(Players:GetPlayers()) do
				pcall(function() LeaderboardService:UpdatePlayerStat(player, "Generation", 0) end)
				pcall(function() LeaderboardService:UpdatePlayerStat(player, "Steals", 0) end)
			end
		end)
	end

	Conch.register("resetleaderboard", {
		description = "Reset TOUS les leaderboards (Generation + Steals) à 0 pour tout le monde.",
		permissions = { Config.RequiredRole or "super-user" },
		arguments = function()
			return {}
		end,
		callback = function()
			local totalRemoved = 0

			for _, boardName in ipairs(LEADERBOARD_NAMES) do
				local store = DataStoreService:GetOrderedDataStore(boardName .. STORE_SUFFIX)
				local removed = 0

				local ok, err = pcall(function()
					local pages = store:GetSortedAsync(false, 100)
					while pages do
						local data = pages:GetCurrentPage()
						for _, entry in ipairs(data) do
							pcall(function() store:RemoveAsync(entry.key) end)
							removed += 1
						end
						if pages.IsFinished then break end
						pcall(function() pages:AdvanceToNextPageAsync() end)
						task.wait(0.5)
					end
				end)

				if not ok then
					warn("[resetleaderboard] Erreur sur " .. boardName .. ": " .. tostring(err))
				end
				totalRemoved += removed
				print(string.format("[resetleaderboard] %s: %d entrées supprimées", boardName, removed))
			end

			-- Mettre à 0 les joueurs en ligne
			local LeaderboardService = require(SS.Services.LeaderboardService)
			for _, player in ipairs(Players:GetPlayers()) do
				pcall(function() LeaderboardService:UpdatePlayerStat(player, "Generation", 0) end)
				pcall(function() LeaderboardService:UpdatePlayerStat(player, "Steals", 0) end)
			end

			-- Broadcast aux autres serveurs
			if _G.MessagingHub then
				_G.MessagingHub.Publish("GLOBAL_RESET_LEADERBOARD", {})
			end

			return string.format("✅ Leaderboards reset! %d entrées supprimées au total. Joueurs en ligne mis à 0. Broadcast cross-serveur envoyé.", totalRemoved)
		end,
	})
end
return module