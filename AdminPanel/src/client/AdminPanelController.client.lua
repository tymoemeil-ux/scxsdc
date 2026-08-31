--!nocheck
--[[
	AdminPanelController
	--------------------
	Client-side controller for the custom Admin Panel — rendered with Cascade
	(https://github.com/cascadeui/Cascade, MIT, vendored as a ModuleScript).

	Why Cascade?
		The previous WindUI build reshaped every element in a tab on each add
		(O(n^2)), which stalled hard with ~200 commands. Cascade (a macOS-Sequoia
		styled library) is much lighter, and — crucially — this controller only
		builds a tab's command cards the first time that tab is opened
		(lazy rendering), so opening the panel is instant no matter how many
		commands exist.

	What it does
		* Builds one Cascade app + window whose visibility is toggled with **H**
		  (configurable in AdminPanelConfig.ToggleKey).
		* Groups commands into a sidebar section per system (Conch / Cmdr), then
		  small alphabetical tabs. Each tab renders its cards lazily on first open.
		* Every command becomes a titled row with a control per argument
		  (text field, or a pop-up dropdown for players / animals / mutations /
		  booleans) plus a Run button.
		* A "Quick Run" page lets you type any command name + arguments directly.
		* Running a command calls the server via the RunCommand RemoteFunction and
		  reports the result as a Cascade notification.

	Cascade location (Rojo): ReplicatedStorage.AdminPanelShared.Cascade
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

-- ── Shared modules ────────────────────────────────────────────────
local Shared = ReplicatedStorage:WaitForChild("AdminPanelShared")
local Config = require(Shared:WaitForChild("AdminPanelConfig"))
local Remotes = require(Shared:WaitForChild("AdminPanelRemotes"))
local Cascade = require(Shared:WaitForChild("Cascade"))

local catalogFn = Remotes.GetCatalogFunction()
local runFn = Remotes.GetRunFunction()

-- ──────────────────────────────────────────────────────────────────
-- STATE
-- ──────────────────────────────────────────────────────────────────
local Controller = {}
Controller.app = nil
Controller.window = nil
Controller.built = false
Controller.visible = false
Controller.catalog = nil -- { commands, stats, live }

-- ──────────────────────────────────────────────────────────────────
-- HELPERS
-- ──────────────────────────────────────────────────────────────────
local function notify(message: string, kind: string?)
	local icons = {
		success = Cascade.Symbols.checkmark,
		error = Cascade.Symbols.xmark,
		warning = Cascade.Symbols.bell,
		info = Cascade.Symbols.bell,
	}
	pcall(function()
		Controller.app:Notification({
			Title = "Admin Panel",
			Subtitle = tostring(message),
			App = "Admin",
			AppIcon = Cascade.Symbols.hammer,
			Icon = icons[kind or "info"],
			Duration = 5,
		})
	end)
end

-- Simple tokenizer supporting "quoted strings" for the Quick Run box.
local function tokenize(raw: string): { string }
	local args = {}
	local i, len = 1, #raw
	while i <= len do
		local ch = raw:sub(i, i)
		if ch == " " then
			i += 1
		elseif ch == '"' then
			local close = raw:find('"', i + 1)
			if close then
				table.insert(args, raw:sub(i + 1, close - 1))
				i = close + 1
			else
				table.insert(args, raw:sub(i + 1))
				break
			end
		else
			local nextSpace = raw:find(" ", i) or (len + 1)
			table.insert(args, raw:sub(i, nextSpace - 1))
			i = nextSpace
		end
	end
	return args
end

-- ──────────────────────────────────────────────────────────────────
-- DISPATCH (server-side, via the RunCommand RemoteFunction)
-- ──────────────────────────────────────────────────────────────────
-- Sends {system, name, args} to the server, which re-checks the whitelist and
-- runs the matching hand-written handler. Keyed on `command.system` + name so
-- names shared between Conch and Cmdr resolve to the correct handler.
local function dispatch(command, args: { string })
	local ok, response = pcall(function()
		return runFn:InvokeServer({
			system = command.system,
			name = command.name,
			args = args,
		})
	end)

	local success, message
	if not ok then
		success, message = false, "Request failed: " .. tostring(response)
	elseif type(response) == "table" then
		success = response.ok == true
		message = tostring(response.message or (success and "Executed." or "Failed."))
	else
		success, message = response ~= nil, tostring(response ~= nil and response or "Executed.")
	end

	notify(message, success and "success" or "error")
	print(("[AdminPanelController] [%s] %s -> %s"):format(command.system, command.name, success and "OK" or message))
end

-- Which live-data list (if any) should feed a dropdown for a given arg type.
local TYPE_TO_LIVE = {
	player = "players",
	players = "players",
	Brainrot = "animals",
	animalName = "animals",
	Mutation = "mutations",
	mutationName = "mutations",
}

-- ──────────────────────────────────────────────────────────────────
-- COMMAND CARD (a titled row with a control per argument + Run button)
-- ──────────────────────────────────────────────────────────────────
local function buildCommandCard(command, form)
	local live = (Controller.catalog and Controller.catalog.live) or {}

	local desc = command.description ~= "" and command.description or "No description."
	if command.aliases and #command.aliases > 0 then
		desc = desc .. "  •  aliases: " .. table.concat(command.aliases, ", ")
	end

	local row = form:Row({ SearchIndex = command.name .. " " .. command.system })
	row:Left():TitleStack({
		Title = string.format("%s", command.name),
		Subtitle = desc,
	})

	-- Live argument values, updated by each control's callback.
	local values: { string } = {}
	local right = row:Right()

	for index, arg in ipairs(command.args or {}) do
		values[index] = ""
		local liveKey = TYPE_TO_LIVE[arg.type]
		local liveList = liveKey and live[liveKey]

		if arg.type == "boolean" then
			local pop = right:PopUpButton({
				Options = { "true", "false" },
				ValueChanged = function(self, v)
					values[index] = tostring(self.Options[v] or "")
				end,
			})
			pop.__argLabel = arg.name
		elseif liveList and #liveList > 0 then
			-- Snapshot the live list so a huge server roster stays selectable.
			local options = {}
			for _, v in ipairs(liveList) do
				table.insert(options, tostring(v))
			end
			right:PopUpButton({
				Options = options,
				ValueChanged = function(self, v)
					values[index] = tostring(self.Options[v] or "")
				end,
			})
		else
			right:TextField({
				Placeholder = string.format("%s (%s)%s", arg.name, arg.type, arg.optional and " · optional" or ""),
				ValueChanged = function(self, text)
					values[index] = tostring(text or "")
				end,
			})
		end
	end

	right:Button({
		Label = "Run",
		State = "Primary",
		Pushed = function()
			local args = {}
			for i = 1, #(command.args or {}) do
				table.insert(args, values[i] or "")
			end
			dispatch(command, args)
		end,
	})
end

-- ──────────────────────────────────────────────────────────────────
-- GROUPING
-- ──────────────────────────────────────────────────────────────────
-- Cards are built lazily per tab, but we still cap cards per tab so the first
-- open of a large tab stays snappy and the tab list stays browsable.
local MAX_PER_TAB = 22

-- Split every command into small, alphabetically-labelled tabs per system so no
-- single tab is heavy. Returns an ordered list of { name, icon, commands }.
local function groupCommands(commands)
	local bySystem = { Conch = {}, Cmdr = {} }
	for _, c in ipairs(commands) do
		local bucket = bySystem[c.system] or bySystem.Conch
		table.insert(bucket, c)
	end

	local out = {}
	local systemsOrder = {
		{ key = "Cmdr", icon = Cascade.Symbols.command },
		{ key = "Conch", icon = Cascade.Symbols.bolt },
	}
	for _, sys in ipairs(systemsOrder) do
		local list = bySystem[sys.key]
		table.sort(list, function(a, b)
			return string.lower(a.name) < string.lower(b.name)
		end)

		local total = #list
		if total == 0 then
			continue
		end

		if total <= MAX_PER_TAB then
			table.insert(out, { system = sys.key, name = sys.key, icon = sys.icon, commands = list })
		else
			local index = 1
			while index <= total do
				local chunk = {}
				for i = index, math.min(index + MAX_PER_TAB - 1, total) do
					table.insert(chunk, list[i])
				end
				local first = chunk[1].name:sub(1, 1):upper()
				local last = chunk[#chunk].name:sub(1, 1):upper()
				local label = first == last and string.format("%s %s", sys.key, first)
					or string.format("%s %s–%s", sys.key, first, last)
				table.insert(out, { system = sys.key, name = label, icon = sys.icon, commands = chunk })
				index += MAX_PER_TAB
			end
		end
	end
	return out
end

-- ──────────────────────────────────────────────────────────────────
-- QUICK RUN (resolve the typed name against the catalog to pick a system)
-- ──────────────────────────────────────────────────────────────────
local function findCommandByName(name: string, preferSystem: string?)
	local commands = (Controller.catalog and Controller.catalog.commands) or {}
	local lower = string.lower(name)
	local fallback = nil
	for _, cmd in ipairs(commands) do
		local names = { string.lower(cmd.name) }
		for _, alias in ipairs(cmd.aliases or {}) do
			table.insert(names, string.lower(alias))
		end
		for _, candidate in ipairs(names) do
			if candidate == lower then
				if not preferSystem or cmd.system == preferSystem then
					return cmd
				end
				fallback = fallback or cmd
			end
		end
	end
	return fallback
end

-- ──────────────────────────────────────────────────────────────────
-- PANEL CONSTRUCTION
-- ──────────────────────────────────────────────────────────────────
local function buildPanel()
	if Controller.built then
		return
	end

	local commands = (Controller.catalog and Controller.catalog.commands) or {}
	local stats = (Controller.catalog and Controller.catalog.stats) or { Total = #commands, Conch = 0, Cmdr = 0 }

	local theme = Cascade.Themes[Config.PanelTheme] or Cascade.Themes.Dark
	local accent = Cascade.Accents[Config.PanelAccent] or Cascade.Accents.Blue
	local app = Cascade.New({
		WindowPill = true,
		Theme = theme,
		Accent = accent,
	})
	Controller.app = app

	local window = app:Window({
		Title = Config.PanelTitle,
		Subtitle = string.format(
			"%d commands · Conch %d · Cmdr %d",
			stats.Total or #commands,
			stats.Conch or 0,
			stats.Cmdr or 0
		),
		Size = UDim2.fromOffset(880, 560),
		Searching = true,
		Resizable = true,
		Draggable = true,
		-- H is the toggle; don't let the window's X button destroy the UI (that
		-- would leave an empty ScreenGui for H to toggle). Minimize/zoom stay on.
		CanExit = false,
	})
	Controller.window = window

	-- ── Overview / Quick Run section ──
	do
		local section = window:Section({ Title = "Panel", Disclosure = false })
		local tab = section:Tab({
			Title = "Overview",
			Icon = Cascade.Symbols.house,
			Selected = true,
		})

		do
			local ps = tab:PageSection({
				Title = "Custom Admin Panel",
				Subtitle = string.format(
					"%d commands loaded — press %s to open or close this panel.",
					stats.Total or #commands,
					Config.ToggleKey.Name
				),
			})
			local form = ps:Form()

			local quickName = ""
			local quickArgs = ""
			local quickSystem = "Auto"

			local r1 = form:Row({ SearchIndex = "quick run command" })
			r1:Left():TitleStack({ Title = "Command", Subtitle = "Name of the command to run." })
			r1:Right():TextField({
				Placeholder = "e.g. announce",
				ValueChanged = function(_, text)
					quickName = tostring(text or "")
				end,
			})

			local r2 = form:Row({ SearchIndex = "quick run arguments" })
			r2:Left()
				:TitleStack({ Title = "Arguments", Subtitle = 'Space-separated. Use "quotes" for text with spaces.' })
			r2:Right():TextField({
				Placeholder = 'e.g. "Hello world" true',
				ValueChanged = function(_, text)
					quickArgs = tostring(text or "")
				end,
			})

			local r3 = form:Row({ SearchIndex = "quick run system" })
			r3:Left():TitleStack({ Title = "System", Subtitle = "Which backend to prefer when a name exists in both." })
			r3:Right():PopUpButton({
				Options = { "Auto", "Conch", "Cmdr" },
				Value = 1,
				ValueChanged = function(self, v)
					quickSystem = tostring(self.Options[v] or "Auto")
				end,
			})

			local r4 = form:Row({ SearchIndex = "quick run execute" })
			r4:Left():TitleStack({ Title = "Execute", Subtitle = "Run the command typed above." })
			r4:Right():Button({
				Label = "Execute",
				State = "Primary",
				Pushed = function()
					if quickName == "" then
						notify("Enter a command name first.", "warning")
						return
					end
					local prefer = quickSystem ~= "Auto" and quickSystem or nil
					local command = findCommandByName(quickName, prefer)
					if not command then
						notify("Unknown command: " .. quickName, "error")
						return
					end
					dispatch(command, tokenize(quickArgs))
				end,
			})
		end
	end

	-- ── One sidebar section + tabs per command group (LAZY-rendered) ──
	-- We create the tab shells up front (cheap) but only build a tab's command
	-- cards the first time it is opened. This keeps opening the panel instant no
	-- matter how many commands exist.
	local groups = groupCommands(commands)

	-- Group tabs by their sidebar section (one section per system).
	local sections = {}
	local sectionOrder = {}
	for _, group in ipairs(groups) do
		if not sections[group.system] then
			local title = group.system == "Cmdr" and "Cmdr commands" or "Conch commands"
			sections[group.system] = window:Section({ Title = title, Disclosure = true })
			table.insert(sectionOrder, group.system)
		end
	end

	for _, group in ipairs(groups) do
		local section = sections[group.system]
		local tab = section:Tab({
			Title = group.name,
			Icon = group.icon,
		})

		local rendered = false
		local function render()
			if rendered then
				return
			end
			rendered = true
			local ps = tab:PageSection({
				Title = group.name,
				Subtitle = string.format("%d command%s", #group.commands, #group.commands == 1 and "" or "s"),
			})
			local form = ps:Form()
			local built = 0
			for _, command in ipairs(group.commands) do
				local ok, err = pcall(buildCommandCard, command, form)
				if not ok then
					warn(("[AdminPanelController] Failed to build card %s: %s"):format(command.name, tostring(err)))
				end
				built += 1
				if built % 8 == 0 then
					task.wait()
				end
			end
		end

		-- Render when the tab becomes selected. Cascade fires Selected via the
		-- sidebar button click; we also poll the property on a light connection.
		tab.Structures.Body.MouseButton1Click:Connect(function()
			task.defer(render)
		end)
	end

	Controller.built = true
end

-- ──────────────────────────────────────────────────────────────────
-- VISIBILITY (H toggle)
-- ──────────────────────────────────────────────────────────────────
local function setVisible(visible: boolean)
	Controller.visible = visible
	local app = Controller.app
	if not app then
		return
	end
	pcall(function()
		-- The Cascade app wraps its ScreenGui; toggling Enabled shows/hides all.
		app.Enabled = visible
	end)
end

local function togglePanel()
	if not Controller.built then
		return
	end
	setVisible(not Controller.visible)
end

-- ──────────────────────────────────────────────────────────────────
-- CATALOG
-- ──────────────────────────────────────────────────────────────────
local function ensureCatalog(): boolean
	if Controller.catalog then
		return true
	end
	local ok, result = pcall(function()
		return catalogFn:InvokeServer()
	end)
	if ok and result then
		Controller.catalog = result
		return true
	end
	return false
end

-- ──────────────────────────────────────────────────────────────────
-- BOOT
-- ──────────────────────────────────────────────────────────────────
local function waitForAdmin(): boolean
	if player:GetAttribute("AdminPanel") == true then
		return true
	end
	if Config.IsAdmin(player) then
		return true
	end
	local granted = false
	local conn
	conn = player:GetAttributeChangedSignal("AdminPanel"):Connect(function()
		if player:GetAttribute("AdminPanel") == true then
			granted = true
		end
	end)
	local waited = 0
	while not granted and waited < 10 do
		task.wait(0.5)
		waited += 0.5
		if player:GetAttribute("AdminPanel") == true then
			granted = true
		end
	end
	if conn then
		conn:Disconnect()
	end
	return granted
end

local UserInputService = game:GetService("UserInputService")

task.spawn(function()
	if not waitForAdmin() then
		return
	end
	if not ensureCatalog() then
		warn("[AdminPanelController] Could not load command catalog.")
		return
	end
	buildPanel()

	-- Start hidden; H toggles.
	setVisible(false)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.KeyCode == Config.ToggleKey then
			togglePanel()
		end
	end)

	print("[AdminPanelController] Ready — press " .. Config.ToggleKey.Name .. " to open the panel.")
end)
