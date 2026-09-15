--THIS IS LEAKED IN WILLY'S UNCOPYLOCKED! JOIN THE SERVER
--https://discord.gg/myaJtaQumZ
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local RunService = game:GetService("RunService")

local module = function(Conch, Config)
	Conch.register("joinplayer", {
		permissions = { Config.RequiredRole or "super-user" },
		description = "Teleports you to the server a player is currently in. Usage: joinplayer <username>",

		arguments = function()
			return {
				kind = "argument",
				type = "string",
				name = "Username",
			}
		end,
		--https://discord.gg/myaJtaQumZ
		callback = function(username)
			if RunService:IsStudio() then
				return false, "Teleportation does not work in Studio. Test in a published game."
			end

			local context = Conch.get_command_context()
			local caller = context and context.executor and context.executor.player
			if not caller then
				return false, "Could not identify command caller."
			end

			if not username or username == "" then
				return false, "You must provide a username."
			end

			username = string.match(username, "^%s*(.-)%s*$")

			for _, p in Players:GetPlayers() do
				if string.lower(p.Name) == string.lower(username) then
					return ("%s is already in this server!"):format(p.Name)
				end
			end
			--https://discord.gg/myaJtaQumZ
			for _, p in Players:GetPlayers() do
				if string.lower(p.Name):find(string.lower(username), 1, true) then
					return ("%s is already in this server!"):format(p.Name)
				end
			end

			local targetUserId
			local ok, err = pcall(function()
				targetUserId = Players:GetUserIdFromNameAsync(username)
			end)

			if not ok or not targetUserId then
				return false, ("Player '%s' not found on Roblox."):format(username)
			end

			local currentInstance, errorMsg, placeId, instanceId
			local success, lookupErr = pcall(function()
				currentInstance, errorMsg, placeId, instanceId = TeleportService:GetPlayerPlaceInstanceAsync(targetUserId)
			end)

			if not success then
				return false, ("Failed to locate %s: %s"):format(username, tostring(lookupErr))
			end
			--https://discord.gg/myaJtaQumZ
			if currentInstance then
				return ("%s is already in this server!"):format(username)
			end
			--https://discord.gg/myaJtaQumZ
			if not placeId or not instanceId then
				if errorMsg then
					return false, ("Cannot find %s: %s"):format(username, errorMsg)
				end
				return false, ("%s is not currently in any server."):format(username)
			end

			local teleportOptions = Instance.new("TeleportOptions")
			teleportOptions.ServerInstanceId = instanceId

			local tpSuccess, tpErr = pcall(function()
				TeleportService:TeleportAsync(placeId, {caller}, teleportOptions)
			end)

			if not tpSuccess then
				return false, ("Teleport failed: %s"):format(tostring(tpErr))
			end
			--https://discord.gg/myaJtaQumZ
			return ("Teleporting you to %s's server (PlaceId: %s)..."):format(username, tostring(placeId))
		end,
	})
end

return module
--https://discord.gg/myaJtaQumZ
--https://discord.gg/myaJtaQumZ
--https://discord.gg/myaJtaQumZ