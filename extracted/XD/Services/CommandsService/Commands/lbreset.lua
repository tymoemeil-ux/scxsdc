local module = function(Conch, Config)
	local Players = game:GetService("Players")
	local DataStoreService = game:GetService("DataStoreService")
	local SS = game:GetService("ServerScriptService")

	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local DefaultStats = require(SS.Components.DefaultStats)
	local MainDataStore = DataStoreService:GetDataStore("DATA-FOR-EVERYONESS-V2")
	local GlobalStore = DataStoreService:GetDataStore("GLOBAL_RESET_STORE")

	local function deepCopy(tbl)
		local new = {}
		for k, v in pairs(tbl) do
			new[k] = type(v) == "table" and deepCopy(v) or v
		end
		return new
	end

	Conch.register("lbreset", {
		description = "Reset complet des donnees d'un joueur (DataStore + Leaderboards). Fonctionne hors ligne.",
		permissions = { Config.RequiredRole or "super-user" },
		arguments = function()
		return
			{
				kind = "argument",
				type = "string",
				name = "Player",
			},
			{
				kind = "argument",
				type = "string",
				name = "Board (Generation/Steals/all)",
			}
	end,
		callback = function(targetName, board)
			board = board or "all"

			local ok, userId = pcall(function()
				return Players:GetUserIdFromNameAsync(targetName)
			end)
			if not ok or not userId then
				return false, ("Joueur '%s' introuvable."):format(tostring(targetName))
			end

			local results = {}

			-- 1. Reset du DataStore principal (donnees du joueur)
			local newData = deepCopy(DefaultStats)
			local globalResetVersion = nil
			pcall(function()
				globalResetVersion = GlobalStore:GetAsync("ResetVersion")
			end)
			if globalResetVersion then
				newData.GlobalResetVersion = globalResetVersion
			end

			local dataOk, dataErr = pcall(function()
				MainDataStore:SetAsync(userId, newData)
			end)
			if dataOk then
				table.insert(results, "DataStore principal reset")
			else
				table.insert(results, "Erreur DataStore: " .. tostring(dataErr))
			end

			-- 2. Reset des leaderboards
			local boardsToReset = {}
			if board == "all" then
				boardsToReset = { "Generation", "Steals" }
			elseif board == "Generation" or board == "Steals" then
				boardsToReset = { board }
			else
				return false, "Board invalide. Utilise 'Generation', 'Steals' ou 'all'."
			end

			for _, boardName in ipairs(boardsToReset) do
				local store = DataStoreService:GetOrderedDataStore(boardName .. "Leaderboard_2")
				local lbOk, lbErr = pcall(function()
					store:RemoveAsync(tostring(userId))
				end)
				if lbOk then
					table.insert(results, boardName .. " leaderboard reset")
				else
					table.insert(results, "Erreur leaderboard " .. boardName .. ": " .. tostring(lbErr))
				end
			end

			-- 3. Si le joueur est en ligne, reset en memoire + kick
			local target = Players:GetPlayerByUserId(userId)
			if target then
				local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)
				local channel = Synchronizer:Get(target)
				if channel then
					for key, value in pairs(newData) do
						channel:Set(key, value)
					end
				end
				target:Kick("Your data has been reset by an admin. Please rejoin.")
				table.insert(results, "Joueur en ligne: data reset + kick")
			else
				table.insert(results, "Joueur hors ligne: data reset dans le DataStore")
			end

			return string.format("%s (ID:%d) → %s", targetName, userId, table.concat(results, ", "))
		end,
	})
end
return module