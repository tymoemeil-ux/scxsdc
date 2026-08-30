local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local MessagingService = game:GetService("MessagingService")
local IsAdmin = require(ReplicatedStorage.Shared.IsAdmin)

local EVENTS_FOLDER = ServerScriptService.Services.EventService.Events
local blacklist = require(ServerStorage.Modules.GameData)

local TOPIC = "AdminAbuse/StartRandomEvents"
local NUM_EVENTS = 4
local subscribed = false

local function isBlacklisted(eventName)
	if blacklist.adminevents and blacklist.adminevents[eventName] then
		return true
	end
	if blacklist.UnSpawnableBrainrots and blacklist.UnSpawnableBrainrots[eventName] then
		return true
	end
	return false
end

local function getAvailableEvents()
	local available = {}
	for _, module in ipairs(EVENTS_FOLDER:GetChildren()) do
		if module:IsA("ModuleScript") then
			local name = module.Name
			if not isBlacklisted(name) then
				table.insert(available, name)
			end
		end
	end
	return available
end

local function pickRandomEvents(count)
	local available = getAvailableEvents()
	if #available == 0 then
		return {}
	end

	-- Shuffle a copy and pick the first `count`
	local pool = { table.unpack(available) }
	for i = #pool, 2, -1 do
		local j = math.random(1, i)
		pool[i], pool[j] = pool[j], pool[i]
	end

	local picked = {}
	for i = 1, math.min(count, #pool) do
		table.insert(picked, pool[i])
	end
	return picked
end

local module = function(Conch, Config)
	-- Subscribe so every server listens for the broadcast
	if not subscribed then
		subscribed = true
		pcall(function()
			MessagingService:SubscribeAsync(TOPIC, function(message)
				local payload = message.Data
				if type(payload) ~= "table" or type(payload.events) ~= "table" then return end

				local EventService = require(ServerScriptService.Services.EventService)
				for _, eventName in ipairs(payload.events) do
					pcall(function()
						EventService:ExecuteEvent(eventName)
					end)
				end
			end)
		end)
	end

	Conch.register("startadminabuse", {
		permissions = { Config.RequiredRole or "super-user" },
		aliases = { "adminabuse", "abuse" },
		description = "Starts 4 random events across ALL servers.",
		arguments = function()
			return {}
		end,
		callback = function()
			local ctx = Conch.get_command_context()
			local player = ctx and ctx.executor and ctx.executor.player

			if not player then
				return false, "Executor not found."
			end
			if not IsAdmin(player.UserId) then
				return false, "You are not authorized to use this command."
			end

			local picked = pickRandomEvents(NUM_EVENTS)
			if #picked == 0 then
				return false, "No available events found."
			end

			local payload = {
				events = picked,
				delay = 0,
			}

			-- Publish to all other servers
			pcall(function()
				MessagingService:PublishAsync(TOPIC, payload)
			end)

			-- Also execute locally (MessagingService may not work in Studio)
			local EventService = require(ServerScriptService.Services.EventService)
			for _, eventName in ipairs(picked) do
				pcall(function()
				EventService:ExecuteEvent(eventName)
			end)
			end

			local eventList = table.concat(picked, ", ")
			return string.format("ADMIN ABUSE activated! %d random events started across all servers: %s", #picked, eventList)
		end,
	})
end

return module