--!strict
--[[
	AdminPanelController  (LocalScript)
	===================================
	Client-side controller for the custom Admin Panel — rendered with WindUI
	(https://github.com/Footagesus/WindUI, MIT, vendored as a ModuleScript).

	Why dispatch happens HERE (on the client)
	-----------------------------------------
	Both command systems in this game are designed to be run from the client,
	each performing its OWN permission check on the server:

		* Conch — `conch.execute(commandString)` is a CLIENT-ONLY function. It
		  replicates the command to the server internally, where Conch checks the
		  player's roles. Calling it from a server Script errors with
		  "cannot run commands outside of the client".
		* Cmdr  — the client `Dispatcher:EvaluateAndRun(commandString, LocalPlayer)`
		  sends server commands to the server, where the game's BeforeRun hook
		  authorises the executor.

	So the controller builds a command string and dispatches it through the
	matching client backend. Crucially it keys on `command.system` (Conch vs
	Cmdr), never on the command name alone, because names collide across the two
	systems (e.g. `announce` exists in both).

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
	* Clicking Run builds the command string, dispatches it through the correct
	  client backend, and reports the outcome as a WindUI toast notification.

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

-- ──────────────────────────────────────────────────────────────────
-- STATE
-- ──────────────────────────────────────────────────────────────────
local Controller = {}
Controller.window = nil
Controller.built = false
Controller.catalog = nil -- { commands, stats, live }
Controller.conch = nil -- resolved Conch package (or false)
Controller.cmdr = nil -- resolved Cmdr client lib (or false)
Controller.conchReady = false -- whether the Conch client lifecycle is up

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

-- Wraps an argument so it survives the console tokenizer (quotes when it has
-- spaces / is empty). Simple values pass through untouched.
local function quoteArg(value: string): string
	if value == "" then
		return '""'
	end
	if value:find("%s") or value:find('"') then
		return '"' .. value:gsub('"', '\\"') .. '"'
	end
	return value
end

local function buildCommandString(name: string, args: { string }): string
	local parts = { name }
	for _, a in ipairs(args) do
		table.insert(parts, quoteArg(a))
	end
	return table.concat(parts, " ")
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
-- BACKEND RESOLUTION (lazy + safe, client-side)
-- ──────────────────────────────────────────────────────────────────
local function getConch()
	if Controller.conch ~= nil then
		return Controller.conch
	end
	local ok, conch = pcall(function()
		local packages = ReplicatedStorage:WaitForChild("Packages", 10)
		return require(packages:WaitForChild("Conch", 10))
	end)
	Controller.conch = (ok and conch) or false
	return Controller.conch
end

local function getCmdr()
	if Controller.cmdr ~= nil then
		return Controller.cmdr
	end
	local ok, cmdr = pcall(function()
		-- The Cmdr server library reparents its client half to
		-- ReplicatedStorage.CmdrClient on boot.
		return require(ReplicatedStorage:WaitForChild("CmdrClient", 15))
	end)
	Controller.cmdr = (ok and cmdr) or false
	return Controller.cmdr
end

-- ──────────────────────────────────────────────────────────────────
-- DISPATCH (client-side, per system)
-- ──────────────────────────────────────────────────────────────────
local function runConch(commandString: string): (boolean, string)
	local conch = getConch()
	if not conch then
		return false, "Conch backend is not available on the client."
	end

	-- `conch.execute` needs the client lifecycle running so a local user exists.
	-- The game normally starts it; if not, start it once ourselves.
	local function attempt(): (boolean, string?)
		local ok, err = pcall(function()
			conch.execute(commandString)
		end)
		return ok, err and tostring(err) or nil
	end

	local ok, err = attempt()
	if not ok and err and string.find(err, "local user", 1, true) and not Controller.conchReady then
		-- Lifecycle not initialised on this client yet — start it and retry once.
		pcall(function()
			conch.initiate_default_lifecycle()
		end)
		Controller.conchReady = true
		task.wait(0.5)
		ok, err = attempt()
	end

	if not ok then
		return false, "Conch error: " .. tostring(err)
	end
	-- Conch command output (and any command-level error) is shown in the game's
	-- own Conch console; execute() itself does not return a result.
	return true, "Executed (Conch): " .. commandString
end

local function runCmdr(commandString: string): (boolean, string)
	local cmdr = getCmdr()
	if not cmdr then
		return false, "Cmdr backend is not available on the client."
	end

	local ok, response = pcall(function()
		-- Client-side EvaluateAndRun runs as the local player; server commands
		-- are forwarded to the server (where the BeforeRun auth hook runs).
		return cmdr.Dispatcher:EvaluateAndRun(commandString, player, {
			IsHuman = false,
		})
	end)

	if not ok then
		return false, "Cmdr error: " .. tostring(response)
	end
	return true, tostring(response ~= nil and response or ("Executed (Cmdr): " .. commandString))
end

-- Dispatches a catalog command by its system (never by name alone, so that
-- names shared between Conch and Cmdr resolve to the right backend).
local function dispatch(command, args: { string })
	local commandString = buildCommandString(command.name, args)

	local success: boolean, message: string
	if command.system == "Cmdr" then
		success, message = runCmdr(commandString)
	else
		success, message = runConch(commandString)
	end

	notify(message, success and "success" or "error")
	print(("[AdminPanelController] [%s] %s -> %s"):format(command.system, commandString, success and "OK" or message))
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
local function groupCommands(commands)
	local groups = {
		{
			name = "Cmdr",
			match = function(c)
				return c.system == "Cmdr"
			end,
		},
		{
			name = "Conch A–M",
			match = function(c)
				return c.system == "Conch" and string.lower(c.name:sub(1, 1)) <= "m"
			end,
		},
		{
			name = "Conch N–Z",
			match = function(c)
				return c.system == "Conch" and string.lower(c.name:sub(1, 1)) > "m"
			end,
		},
	}
	local out = {}
	for _, g in ipairs(groups) do
		local list = {}
		for _, c in ipairs(commands) do
			if g.match(c) then
				table.insert(list, c)
			end
		end
		table.sort(list, function(a, b)
			return string.lower(a.name) < string.lower(b.name)
		end)
		table.insert(out, { name = g.name, commands = list })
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
				.. "Conch commands run through the game's Conch console; Cmdr commands run through Cmdr — "
				.. "both check your permissions on the server. Use Quick Run to type any command directly.",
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
	for _, group in ipairs(groupCommands(commands)) do
		local sidebar = Window:Section({ Title = group.name })
		local tab = sidebar:Tab({
			Title = group.name,
			Icon = group.name == "Cmdr" and "terminal" or "zap",
		})
		if #group.commands == 0 then
			tab:Paragraph({ Title = "Empty", Desc = "No commands in this group." })
		else
			for _, command in ipairs(group.commands) do
				buildCommandCard(command, tab)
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
