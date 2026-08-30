local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")

local EventService = require(ServerScriptService.Services.EventService)
local IsAdmin = require(ReplicatedStorage.Shared.IsAdmin)

local TOPIC = "remoteexecuteevent-7f3a9c2d-1b4e-4a8f-9d6c-2e7f1a3b5d8e"
local subscribed = false

local function findPlayerByName(name)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Name:lower() == name:lower() or plr.DisplayName:lower() == name:lower() then
			return plr
		end
	end
	return nil
end

local module = function(Conch, Config)
	if not subscribed then
		subscribed = true

		MessagingService:SubscribeAsync(TOPIC, function(message)
			local data = message.Data
			if typeof(data) ~= "table" then return end

			local targetPlayer = findPlayerByName(data.targetPlayerName)
			if not targetPlayer then return end

			local svc = require(ServerScriptService.Services.EventService)
			if not svc then return end

			local eventName = data.eventName
			local duration = data.duration

			if eventName and svc.Events and svc.Events[eventName] then
				pcall(function()
					svc:ExecuteEvent(eventName, duration or svc.EventDurations[eventName] or 150, 0)
				end)
			else
				local eventsFolder = ReplicatedStorage.Controllers.EventController.Events
				local MainEvent = eventsFolder:FindFirstChild(eventName)
				if not MainEvent then
					for _, event in ipairs(eventsFolder:GetChildren()) do
						if event.Name:lower():find(eventName:lower(), 1, true) then
							MainEvent = event
							eventName = event.Name
							break
						end
					end
				end
				if MainEvent then
					pcall(function()
						svc:ExecuteEvent(eventName, duration or svc.EventDurations[eventName] or 150, 0)
					end)
				end
			end
		end)
	end

	Conch.register("remoteexecuteevent", {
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
					type = "Event",
					name = "Event",
				},
				{
					kind = "argument",
					type = "number",
					name = "Duration",
					optional = true,
				}
		end,

		callback = function(playerName, eventName, duration)
			local ctx = Conch.get_command_context()
			local executor = ctx and ctx.executor and ctx.executor.player
			if not executor then
				return false, "Executor not found."
			end
			if not IsAdmin(executor.UserId) then
				return false, "You are not authorized to use this command."
			end

			if not playerName or playerName == "" then
				return false, "Player name cannot be empty."
			end

			if not eventName or eventName == "" then
				return false, "Event name cannot be empty."
			end

			duration = tonumber(duration) or EventService.EventDurations[eventName] or 150

			if duration <= 0 then
				return false, "Duration must be greater than 0."
			end

			local targetPlayer = findPlayerByName(playerName)

			if targetPlayer then
				local success, err = pcall(function()
					EventService:ExecuteEvent(eventName, duration, 0)
				end)

				if success then
					return string.format("Executed event '%s' for %ds in %s's server (local).", eventName, duration, targetPlayer.Name)
				else
					return false, "Failed to execute event: " .. tostring(err)
				end
			else
				local publishOk, publishErr = pcall(function()
					MessagingService:PublishAsync(TOPIC, {
						eventName = eventName,
						duration = duration,
						targetPlayerName = playerName,
						senderName = executor.DisplayName,
						senderId = executor.UserId,
					})
				end)

				if not publishOk then
					return false, "Player not in this server and failed to publish to remote servers: " .. tostring(publishErr)
				end

				return string.format("Published event '%s' for %ds to %s's remote server.", eventName, duration, playerName)
			end
		end,
	})
end

return module