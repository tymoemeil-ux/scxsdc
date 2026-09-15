local module = function(Conch, Config)
	local ServerScriptService = game:GetService("ServerScriptService")
	local Workspace = game:GetService("Workspace")
	local GlobalCountdownService = require(ServerScriptService.Services.GlobalCountdownService)

	local TACO_TUESDAY_TOPIC = "TacoTuesdayEvent"

	local function formatTime(seconds)
		local m = math.floor(seconds / 60)
		local s = seconds % 60
		if m > 0 and s > 0 then
			return string.format("%dm %ds", m, s)
		elseif m > 0 then
			return string.format("%dm", m)
		else
			return string.format("%ds", s)
		end
	end

	local function parseTime(input)
		input = tostring(input)
		local total = 0
		local m = string.match(input, "(%d+)m")
		local s = string.match(input, "(%d+)s")
		if m then total += tonumber(m) * 60 end
		if s then total += tonumber(s) end
		if total == 0 then
			local raw = tonumber(input)
			if raw then total = math.floor(raw) end
		end
		return total
	end

	local LABEL_TACO_TUESDAY = '<font size="100" color="#FFD700"><b><stroke thickness="3" transparency="0">TACO TUESDAY IN</stroke></b></font>'

	local function buildTimeText(remaining)
		return string.format(
			'<font size="100" color="#FFFFFF"><b><stroke thickness="3" transparency="0">%s</stroke></b></font>',
			formatTime(remaining)
		)
	end

	-- Register the start command
	Conch.register("starttacotueday", {
		permissions = { Config.RequiredRole or "admin" },
		arguments = function()
			return { kind = "argument", type = "string", name = "Time", optional = false }
		end,
		callback = function(timeArg)
			local seconds = parseTime(timeArg)
			if not seconds or seconds <= 0 then
				return "invalid time"
			end

			-- Calculate end time using server time for cross-server sync
			local endsAt = Workspace:GetServerTimeNow() + seconds

			-- Broadcast to ALL servers using MessagingService
			local MessagingService = game:GetService("MessagingService")
			local success, err = pcall(function()
				MessagingService:PublishAsync(TACO_TUESDAY_TOPIC, {
					action = "start",
					endsAt = endsAt,
					duration = seconds
				})
			end)

			if not success then
				warn("Failed to broadcast Taco Tuesday: " .. tostring(err))
			end

			-- Also run locally on this server
			local remaining = seconds
			GlobalCountdownService.NotifyAll(LABEL_TACO_TUESDAY, 99999, nil, "Top", "TacoTuesdayIn", false)
			GlobalCountdownService.NotifyAll(buildTimeText(remaining), 99999, nil, "Top", "TacoTuesdayTime", false)

			task.spawn(function()
				while remaining > 0 do
					task.wait(1)
					remaining = endsAt - Workspace:GetServerTimeNow()
					if remaining <= 0 then break end
					GlobalCountdownService.NotifyAll(buildTimeText(math.floor(remaining)), 99999, nil, "Top", "TacoTuesdayTime", false)
				end
				-- Countdown finished
				GlobalCountdownService.NotifyAll("", 0, nil, "Top", "TacoTuesdayIn", true)
				GlobalCountdownService.NotifyAll("", 0, nil, "Top", "TacoTuesdayTime", true)
				GlobalCountdownService.NotifyAll()
			end)

			return "Taco Tuesday started on ALL servers for " .. formatTime(seconds)
		end,
	})

	-- Register the stop command
	Conch.register("stoptacotueday", {
		permissions = { Config.RequiredRole or "admin" },
		arguments = function()
			return {}
		end,
		callback = function()
			-- Broadcast stop to ALL servers
			local MessagingService = game:GetService("MessagingService")
			pcall(function()
				MessagingService:PublishAsync(TACO_TUESDAY_TOPIC, {
					action = "stop"
				})
			end)

			-- Clear locally
			GlobalCountdownService.NotifyAll("", 0, nil, "Top", "TacoTuesdayIn", true)
			GlobalCountdownService.NotifyAll("", 0, nil, "Top", "TacoTuesdayTime", true)
			GlobalCountdownService.NotifyAll()

			return "Taco Tuesday stopped on ALL servers"
		end,
	})
end
return module