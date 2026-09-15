local module = function(Conch, Config)
	local ServerScriptService = game:GetService("ServerScriptService")
	local GlobalCountdownService = require(ServerScriptService.Services.GlobalCountdownService)

	local DataStoreService = game:GetService("DataStoreService")
	local updateDataStore = DataStoreService:GetDataStore("UpdateCountdownData")

	local UPDATE_KEY = "GlobalUpdateCountdown"

	local function formatTime(seconds)
		seconds = math.floor(seconds)
		local h = math.floor(seconds / 3600)
		local m = math.floor((seconds % 3600) / 60)
		local s = math.floor(seconds % 60)

		if h > 0 and m > 0 and s > 0 then
			return string.format("%dh%dm %ds", h, m, s)
		elseif h > 0 and m > 0 then
			return string.format("%dh%dm", h, m)
		elseif h > 0 and s > 0 then
			return string.format("%dh %ds", h, s)
		elseif h > 0 then
			return string.format("%dh", h)
		elseif m > 0 and s > 0 then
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
		local h = string.match(input, "(%d+)h")
		local m = string.match(input, "(%d+)m")
		local s = string.match(input, "(%d+)s")
		if h then total = total + tonumber(h) * 3600 end
		if m then total = total + tonumber(m) * 60 end
		if s then total = total + tonumber(s) end
		if total == 0 then
			local raw = tonumber(input)
			if raw then total = math.floor(raw) end
		end
		return total
	end

	local function saveCountdownState(active, text, remaining, endTime)
		local data = {
			Active = active,
			Text = text,
			RemainingTime = remaining,
			EndTime = endTime,
			LastUpdate = os.time()
		}
		pcall(function()
			updateDataStore:SetAsync(UPDATE_KEY, data)
		end)
	end

	local function loadCountdownState()
		local success, data = pcall(function()
			return updateDataStore:GetAsync(UPDATE_KEY)
		end)
		if success and data then
			return data
		end
		return nil
	end

	local function buildLabelText(customText)
		return string.format(
			'<font size="100" color="#FFD700"><b><stroke thickness="3" transparency="0">%s</stroke></b></font>',
			string.upper(customText)
		)
	end

	local function buildTimeText(remaining)
		return string.format(
			'<font size="100" color="#FFFFFF"><b><stroke thickness="3" transparency="0">%s</stroke></b></font>',
			formatTime(remaining)
		)
	end

	local isCountdownRunning = false
	local countdownThread = nil

	local function startCountdownDisplay(text, remainingTime, endTime)
		if countdownThread then
			task.cancel(countdownThread)
			countdownThread = nil
		end

		isCountdownRunning = true

		countdownThread = task.spawn(function()
			local targetEndTime = math.floor(endTime or (os.time() + remainingTime))
			local remaining = math.max(0, targetEndTime - math.floor(os.time()))

			GlobalCountdownService.NotifyAll(
				buildLabelText(text),
				99999, nil, "Top", "UpdateIn", false
			)
			GlobalCountdownService.NotifyAll(
				buildTimeText(remaining),
				99999, nil, "Top", "UpdateTime", false
			)

			while remaining > 0 do
				task.wait(1)

				remaining = math.max(0, targetEndTime - math.floor(os.time()))

				if remaining <= 0 then
					break
				end

				local savedState = loadCountdownState()
				if not savedState or not savedState.Active then
					break
				end

				GlobalCountdownService.NotifyAll(
					buildTimeText(remaining),
					99999, nil, "Top", "UpdateTime", false
				)
			end

			GlobalCountdownService.NotifyAll("", 0, nil, "Top", "UpdateIn", true)
			GlobalCountdownService.NotifyAll("", 0, nil, "Top", "UpdateTime", true)
			GlobalCountdownService.NotifyAll()
			isCountdownRunning = false
			countdownThread = nil

			local finalState = loadCountdownState()
			if finalState and finalState.Active then
				saveCountdownState(false, nil, nil, nil)
			end
		end)
	end

	local function restoreCountdown()
		local savedState = loadCountdownState()

		if savedState and savedState.Active then
			local currentTime = math.floor(os.time())
			local remaining = 0

			if savedState.EndTime then
				remaining = math.max(0, math.floor(savedState.EndTime) - currentTime)
			else
				local elapsedTime = currentTime - math.floor(savedState.LastUpdate or currentTime)
				remaining = math.max(0, math.floor(savedState.RemainingTime or 0) - elapsedTime)
			end

			if remaining > 0 then
				startCountdownDisplay(savedState.Text, remaining, savedState.EndTime or (currentTime + remaining))
				print(string.format("[UpdateCountdown] Restauré: '%s' - %s restantes", savedState.Text, formatTime(remaining)))
			else
				saveCountdownState(false, nil, nil, nil)
				print("[UpdateCountdown] Timer expiré, sauvegarde nettoyée")
			end
		else
			if countdownThread then
				task.cancel(countdownThread)
				countdownThread = nil
			end
			isCountdownRunning = false
		end
	end

	Conch.register("startupdate", {
		permissions = { Config.RequiredRole or "admin" },
		arguments = function()
			return {
				{ kind = "argument", type = "string", name = "Text", optional = false, description = "Le texte à afficher (ex: MAINTENANCE, RESTART, UPDATE)" },
				{ kind = "argument", type = "string", name = "Time", optional = false, description = "Le temps (ex: 1h, 5m, 30s, 1h20m, 120)" }
			}
		end,
		callback = function(textArg, timeArg)
			if not textArg or textArg == "" then
				return "invalid text: le texte ne peut pas être vide"
			end

			local seconds = parseTime(timeArg)
			if not seconds or seconds <= 0 then
				return "invalid time: utilisez un format comme 1h, 5m, 30s, 1h20m ou 120"
			end

			local endTime = math.floor(os.time()) + seconds

			saveCountdownState(true, textArg, seconds, endTime)
			startCountdownDisplay(textArg, seconds, endTime)

			return string.format(
				"[GLOBAL] Timer démarré: '%s' pour %s - Visible sur tous les serveurs",
				textArg, formatTime(seconds)
			)
		end,
	})

	Conch.register("stopupdate", {
		permissions = { Config.RequiredRole or "admin" },
		arguments = function()
			return {}
		end,
		callback = function()
			saveCountdownState(false, nil, nil, nil)

			if countdownThread then
				task.cancel(countdownThread)
				countdownThread = nil
			end
			isCountdownRunning = false

			GlobalCountdownService.NotifyAll("", 0, nil, "Top", "UpdateIn", true)
			GlobalCountdownService.NotifyAll("", 0, nil, "Top", "UpdateTime", true)
			GlobalCountdownService.NotifyAll()

			return "Timer global arrêté sur tous les serveurs"
		end,
	})

	Conch.register("checkupdate", {
		permissions = { Config.RequiredRole or "admin" },
		arguments = function()
			return {}
		end,
		callback = function()
			local savedState = loadCountdownState()
			if savedState and savedState.Active then
				local currentTime = math.floor(os.time())
				local remaining = 0
				if savedState.EndTime then
					remaining = math.max(0, math.floor(savedState.EndTime) - currentTime)
				end

				if remaining > 0 then
					return string.format("Timer actif: '%s' - Temps restant: %s", savedState.Text, formatTime(remaining))
				else
					return "Timer trouvé mais expiré, sera nettoyé automatiquement"
				end
			else
				return "Aucun timer actif"
			end
		end,
	})

	task.spawn(function()
		task.wait(3)
		while true do
			restoreCountdown()
			task.wait(5)
		end
	end)

end

return module