local module = function(Conch, Config)
	local Players = game:GetService("Players")
	local MessagingService = game:GetService("MessagingService")

	local PLAYER_LIST_REQUEST_TOPIC = "PlayerListRequest"
	local PLAYER_LIST_RESPONSE_TOPIC = "PlayerListResponse"
	local RESPONSE_WAIT_TIME = 5

	Conch.register("listallplayers", {
		permissions = { Config.RequiredRole or "super-user" },

		arguments = function()
			return
		end,

		callback = function()
			local requestId = tostring(game:GetService("HttpService"):GenerateGUID(false))

			-- Collect responses from all servers
			local responses = {}
			local connection

			connection = MessagingService:SubscribeAsync(PLAYER_LIST_RESPONSE_TOPIC, function(message)
				local data = message.Data
				if data and data.RequestId == requestId then
					table.insert(responses, data)
				end
			end)

			-- Include THIS server's own player list
			local localNames = {}
			for _, player in ipairs(Players:GetPlayers()) do
				table.insert(localNames, player.Name)
			end
			table.insert(responses, {
				RequestId = requestId,
				PlayerCount = #Players:GetPlayers(),
				PlayerNames = localNames,
				IsLocal = true,
			})

			-- Broadcast request to all other servers
			pcall(function()
				MessagingService:PublishAsync(PLAYER_LIST_REQUEST_TOPIC, {
					RequestId = requestId,
				})
			end)

			-- Wait for responses from other servers
			task.wait(RESPONSE_WAIT_TIME)

			-- Disconnect the subscription
			if connection then
				connection:Disconnect()
			end

			-- Build the result
			if #responses == 0 then
				return "No servers responded."
			end

			local totalPlayers = 0
			local lines = {}

			for i, resp in ipairs(responses) do
				totalPlayers = totalPlayers + resp.PlayerCount
				local serverLabel = resp.IsLocal and " (This Server)" or ""
				local header = string.format("Server %d%s — %d player(s):", i, serverLabel, resp.PlayerCount)
				table.insert(lines, header)

				if resp.PlayerNames and #resp.PlayerNames > 0 then
					for _, name in ipairs(resp.PlayerNames) do
						table.insert(lines, "  • " .. name)
					end
				else
					table.insert(lines, "  (empty)")
				end
			end

			table.insert(lines, 1, string.format("🌍 Total: %d server(s), %d player(s)", #responses, totalPlayers))

			return table.concat(lines, "\n")
		end,
	})
end

return module