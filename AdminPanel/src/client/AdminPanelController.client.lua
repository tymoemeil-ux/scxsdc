--!strict
--[[
	AdminPanelController  (LocalScript)
	===================================
	Client-side controller for the custom Admin Panel — rendered with WindUI
	(https://github.com/Footagesus/WindUI, MIT, vendored as a ModuleScript).

	Execution model — dispatch is SERVER-SIDE
	-----------------------------------------
	The panel does NOT use Conch or Cmdr. Every command is re-implemented on the
	server (see CommandHandlers.lua) and executed there. This controller just
	collects the argument values and asks the server to run the command through
	the `RunCommand` RemoteFunction, passing the command's `system` and `name`
	so the server picks the correct handler (names collide across the two
	systems, e.g. `announce` exists in both Conch and Cmdr).

	What it does
	------------
	* Waits until the server marks the local player as an admin (attribute
	  `AdminPanel == true`, set by AdminPanelService from AdminPanelConfig).
	* Builds a WindUI window whose ToggleKey is **H** (configurable in
	  AdminPanelConfig.ToggleKey). WindUI handles all layout, theming and
	  animations, so nothing overlaps and it looks clean out of the box.
	* Every command from the `Commands` (Conch) and `CustomCommands` (Cmdr)
	  folders appears as a collapsible boxed section with the right input control
	  per argument (dropdowns for players / animals / mutations / booleans, text
	  inputs otherwise) plus a Run button.
	* Clicking Run sends {system, name, args} to the server, which re-checks the
	  whitelist, runs the matching handler, and returns a status string shown as
	  a WindUI toast notification.

	Rojo location: StarterPlayer.StarterPlayerScripts.AdminPanelController
	WindUI location: ReplicatedStorage.AdminPanelShared.WindUI
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

-- ── Shared modules ────────────────────────────────────────────────
local Shared = ReplicatedStorage:WaitForChild("AdminPanelShared")
local Config = require(Shared:WaitForChild("AdminPanelConfig"))
local Remotes = require(Shared:WaitForChild("AdminPanelRemotes"))
local WindUI = require(Shared:WaitForChild("WindUI"))

local catalogFn = Remotes.GetCatalogFunction()
local runFn = Remotes.GetRunFunction()

-- ──────────────────────────────────────────────────────────────────
-- STATE
-- ──────────────────────────────────────────────────────────────────
local Controller = {}
Controller.window = nil
Controller.built = false
Controller.catalog = nil -- { commands, stats, live }

-- ──────────────────────────────────────────────────────────────────
-- HELPERS
-- ──────────────────────────────────────────────────────────────────
local function notify(message: string, kind: string?)
	local icons = {
		success = "circle-check",
		error = "circle-x",
		warning = "triangle-alert",
		info = "info",
	}
	pcall(function()
		WindUI:Notify({
			Title = "Admin Panel",
			Content = tostring(message),
			Icon = icons[kind or "info"] or "info",
			Duration = 4,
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

local BOOL_OPTIONS = { "true", "false" }

-- ──────────────────────────────────────────────────────────────────
-- COMMAND CARD (a boxed, collapsible WindUI Section)
-- ──────────────────────────────────────────────────────────────────
local function buildCommandCard(command, tab)
	local live = (Controller.catalog and Controller.catalog.live) or {}

	local desc = command.description ~= "" and command.description or "No description."
	if command.aliases and #command.aliases > 0 then
		desc = desc .. "  •  aliases: " .. table.concat(command.aliases, ", ")
	end

	local section = tab:Section({
		Title = string.format("%s  [%s]", command.name, command.system),
		Desc = desc,
		Icon = command.system == "Cmdr" and "terminal" or "zap",
		Box = true,
		BoxBorder = true,
		Opened = false,
	})

	-- Live argument values, updated by each control's callback.
	local values: { string } = {}

	for index, arg in ipairs(command.args or {}) do
		values[index] = ""
		local title = string.format("%s (%s)%s", arg.name, arg.type, arg.optional and "  ·  optional" or "")
		local liveKey = TYPE_TO_LIVE[arg.type]
		local liveList = liveKey and live[liveKey]

		if arg.type == "boolean" then
			section:Dropdown({
				Title = title,
				Values = BOOL_OPTIONS,
				Value = nil,
				Callback = function(v)
					values[index] = tostring(v or "")
				end,
			})
		elseif liveList and #liveList > 0 then
			section:Dropdown({
				Title = title,
				Values = liveList,
				Value = nil,
				Callback = function(v)
					values[index] = tostring(v or "")
				end,
			})
		else
			section:Input({
				Title = title,
				Placeholder = arg.optional and "optional…" or ("enter " .. arg.type .. "…"),
				Callback = function(text)
					values[index] = tostring(text or "")
				end,
			})
		end
	end

	section:Button({
		Title = "Run " .. command.name,
		Icon = "play",
		Callback = function()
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
-- Max command cards per tab. Keeping this small is what makes the panel fast:
-- WindUI reshapes every element already in a tab each time a new one is added
-- (O(n²) per tab), so a handful of tabs with ~18 cards each stays snappy while
-- one giant tab with 60+ cards would stall the build and drop most commands.
local MAX_PER_TAB = 18

-- Split every command into small, alphabetically-labelled tabs per system so no
-- single tab is heavy. Returns an ordered list of { name, icon, commands }.
local function groupCommands(commands)
	local bySystem = { Conch = {}, Cmdr = {} }
	for _, c in ipairs(commands) do
		local bucket = bySystem[c.system] or bySystem.Conch
		table.insert(bucket, c)
	end

	local out = {}
	local systemsOrder = { { key = "Cmdr", icon = "terminal" }, { key = "Conch", icon = "zap" } }
	for _, sys in ipairs(systemsOrder) do
		local list = bySystem[sys.key]
		table.sort(list, function(a, b)
			return string.lower(a.name) < string.lower(b.name)
		end)

		local total = #list
		if total == 0 then
			continue
		end

		-- One tab if the whole system fits; otherwise chunk into ranges.
		if total <= MAX_PER_TAB then
			table.insert(out, { name = sys.key, icon = sys.icon, commands = list })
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
				table.insert(out, { name = label, icon = sys.icon, commands = chunk })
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

	local Window = WindUI:CreateWindow({
		Title = Config.PanelTitle,
		Author = "Custom Admin",
		Icon = "shield",
		Folder = "AdminPanel",
		Theme = Config.PanelTheme,
		Size = UDim2.fromOffset(700, 480),
		Resizable = true,
		ToggleKey = Config.ToggleKey, -- H by default
		HideSearchBar = false,
		NewElements = true,
		OpenButton = { Enabled = false }, -- keyboard-driven (H) only
	})
	Controller.window = Window

	Window:Tag({
		Title = string.format("%d cmds", stats.Total or #commands),
		Icon = "list",
	})

	-- ── Overview tab ──
	local overview = Window:Tab({
		Title = "Overview",
		Icon = "house",
	})

	overview:Section({
		Title = "Custom Admin Panel",
		Desc = string.format(
			"%d commands loaded  •  Conch: %d  •  Cmdr: %d",
			stats.Total or #commands,
			stats.Conch or 0,
			stats.Cmdr or 0
		),
		Icon = "shield",
	})

	overview:Paragraph({
		Title = "How to use",
		Desc = string.format(
			"Press %s to toggle this panel. Open a command below, fill in the fields, and press Run. "
				.. "Every command is executed on the server by the Admin Panel service, which re-checks "
				.. "your permissions on each request. Use Quick Run to type any command directly.",
			Config.ToggleKey.Name
		),
	})

	-- ── Quick Run ──
	local quick = overview:Section({
		Title = "Quick Run",
		Desc = "Type a command name and space-separated arguments.",
		Icon = "terminal",
		Box = true,
		BoxBorder = true,
		Opened = true,
	})

	local quickName = ""
	local quickArgs = ""
	local quickSystem = "Auto"
	quick:Input({
		Title = "Command",
		Placeholder = "e.g. announce",
		Callback = function(text)
			quickName = tostring(text or "")
		end,
	})
	quick:Input({
		Title = "Arguments",
		Placeholder = 'e.g. "Hello world" true',
		Callback = function(text)
			quickArgs = tostring(text or "")
		end,
	})
	quick:Dropdown({
		Title = "System",
		Desc = "Which backend to prefer when a name exists in both.",
		Values = { "Auto", "Conch", "Cmdr" },
		Value = "Auto",
		Callback = function(v)
			quickSystem = tostring(v or "Auto")
		end,
	})
	quick:Button({
		Title = "Execute",
		Icon = "play",
		Callback = function()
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

	-- ── One sidebar section + tab per command group ──
	-- Each group is small (see MAX_PER_TAB) and we yield between cards so the
	-- build never trips Roblox's script-execution budget and every command is
	-- rendered (a single huge tab used to stall and drop most commands).
	local groups = groupCommands(commands)
	local built = 0
	for _, group in ipairs(groups) do
		local sidebar = Window:Section({ Title = group.name })
		local tab = sidebar:Tab({
			Title = group.name,
			Icon = group.icon or "zap",
		})
		if #group.commands == 0 then
			tab:Paragraph({ Title = "Empty", Desc = "No commands in this group." })
		else
			for _, command in ipairs(group.commands) do
				-- A single failing card must never abort the rest of the panel.
				local ok, err = pcall(buildCommandCard, command, tab)
				if not ok then
					warn(("[AdminPanelController] Failed to build card %s: %s"):format(command.name, tostring(err)))
				end
				built += 1
				-- Yield every few cards to keep the frame responsive during build.
				if built % 6 == 0 then
					task.wait()
				end
			end
		end
	end

	Controller.built = true

	-- WindUI auto-opens the window on creation (deferred). Close it on the next
	-- frame so the panel starts hidden; pressing H (ToggleKey) reopens it.
	task.defer(function()
		pcall(function()
			Window:Close()
		end)
	end)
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

task.spawn(function()
	if not waitForAdmin() then
		return
	end
	if not ensureCatalog() then
		notify("Could not load command catalog.", "error")
		return
	end
	buildPanel()
	print("[AdminPanelController] Ready — press " .. Config.ToggleKey.Name .. " to open the panel.")
end)
