--!strict
--[[
	AdminPanelController  (LocalScript)
	===================================
	Client-side controller for the custom Admin Panel.

	What it does
	------------
	* Waits until the server marks the local player as an admin (attribute
	  `AdminPanel == true`, set by AdminPanelService from AdminPanelConfig).
	* Builds the GUI with the bundled UIFramework (main.lua) — the same framework
	  the user pointed at. Every command from the `Commands` (Conch) and
	  `CustomCommands` (Cmdr) folders shows up, grouped into tabs.
	* Toggling the panel is bound to the **H** key (configurable in
	  AdminPanelConfig.ToggleKey).
	* Clicking a command's "Run" button collects the argument inputs, sends them
	  to the server over the RemoteEvent, and shows the result as a toast.

	Rojo location: StarterPlayer.StarterPlayerScripts.AdminPanelController
	(a LocalScript — the whole file is the controller).

	Framework location: this script requires
		ReplicatedStorage.AdminPanelShared.UIFramework
	which is main.lua saved as a ModuleScript.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

-- ── Shared modules ────────────────────────────────────────────────
local Shared = ReplicatedStorage:WaitForChild("AdminPanelShared")
local Config = require(Shared:WaitForChild("AdminPanelConfig"))
local Remotes = require(Shared:WaitForChild("AdminPanelRemotes"))
local UIFramework = require(Shared:WaitForChild("UIFramework"))

local executeEvent = Remotes.GetExecuteEvent()
local resultEvent = Remotes.GetResultEvent()
local catalogFn = Remotes.GetCatalogFunction()

-- ──────────────────────────────────────────────────────────────────
-- STATE
-- ──────────────────────────────────────────────────────────────────
local Controller = {}
Controller.panel = nil -- UIFramework Container
Controller.built = false
Controller.visible = false
Controller.catalog = nil -- { commands, stats, live }
Controller.argInputs = {} -- commandName -> { getValue = function }

-- ──────────────────────────────────────────────────────────────────
-- HELPERS
-- ──────────────────────────────────────────────────────────────────
local function notify(message: string, kind: string?)
	pcall(function()
		UIFramework.Notify({
			Title = "Admin Panel",
			Message = message,
			Type = kind or "info",
			Duration = 4,
		})
	end)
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

-- Curated boolean options for boolean args.
local BOOL_OPTIONS = { "true", "false" }

-- ──────────────────────────────────────────────────────────────────
-- COMMAND ROW BUILDING
-- ──────────────────────────────────────────────────────────────────
local function buildCommandCard(command, parent)
	local live = (Controller.catalog and Controller.catalog.live) or {}

	-- Card wrapper
	local card = UIFramework.CreateCard({
		Parent = parent,
		Padding = 10,
		LayoutPadding = 6,
	})

	-- Header: name + system badge + description
	UIFramework.CreateSection({
		Parent = card,
		Text = string.format("%s  ·  %s", command.name, command.system),
		Icon = command.system == "Cmdr" and "terminal" or "bolt",
	})

	if command.description and command.description ~= "" then
		UIFramework.Label.new({
			Parent = card,
			Text = command.description,
			TextSize = 13,
			TextColor = UIFramework.Theme.Colors.TextSecondary,
			RichText = false,
		})
	end

	if command.aliases and #command.aliases > 0 then
		UIFramework.Label.new({
			Parent = card,
			Text = "Aliases: " .. table.concat(command.aliases, ", "),
			TextSize = 12,
			TextColor = UIFramework.Theme.Colors.TextMuted,
		})
	end

	-- One input control per argument. Each returns a getter we call on Run.
	local getters = {}

	for _, arg in ipairs(command.args or {}) do
		local labelText = string.format("%s (%s)%s", arg.name, arg.type, arg.optional and " [optional]" or "")

		local liveKey = TYPE_TO_LIVE[arg.type]
		local liveList = liveKey and live[liveKey]

		if arg.type == "boolean" then
			-- boolean -> dropdown true/false
			local dd = UIFramework.Dropdown.new({
				Parent = card,
				Label = labelText,
				Options = BOOL_OPTIONS,
				Searchable = false,
			})
			table.insert(getters, function()
				return dd:GetValue()
			end)
		elseif liveList and #liveList > 0 then
			-- known list -> searchable dropdown
			local dd = UIFramework.Dropdown.new({
				Parent = card,
				Label = labelText,
				Options = liveList,
				Searchable = true,
			})
			table.insert(getters, function()
				return dd:GetValue()
			end)
		else
			-- fallback -> text input
			local input = UIFramework.Input.new({
				Parent = card,
				Label = labelText,
				Placeholder = arg.optional and "optional…" or ("enter " .. arg.type .. "…"),
			})
			table.insert(getters, function()
				return input:GetText()
			end)
		end
	end

	-- Run button
	UIFramework.Button.new({
		Parent = card,
		Text = "Run " .. command.name,
		Icon = "play",
		Variant = "primary",
		OnClick = function()
			local args = {}
			for _, getter in ipairs(getters) do
				local value = getter()
				if value == nil then
					value = ""
				end
				table.insert(args, tostring(value))
			end
			executeEvent:FireServer(command.name, args)
			notify("Sent: " .. command.name, "info")
		end,
	})

	return card
end

-- ──────────────────────────────────────────────────────────────────
-- PANEL CONSTRUCTION
-- ──────────────────────────────────────────────────────────────────
-- Groups commands into tabs. Cmdr + Conch each get a tab, and Conch is split
-- alphabetically into a couple of buckets so the lists stay scrollable.
local function groupCommands(commands)
	local groups = {
		{
			name = "Cmdr",
			icon = "terminal",
			match = function(c)
				return c.system == "Cmdr"
			end,
		},
		{
			name = "Conch A–M",
			icon = "bolt",
			match = function(c)
				return c.system == "Conch" and string.lower(c.name:sub(1, 1)) <= "m"
			end,
		},
		{
			name = "Conch N–Z",
			icon = "bolt",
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
		table.insert(out, { name = g.name, icon = g.icon, commands = list })
	end
	return out
end

local function buildPanel()
	if Controller.built then
		return
	end

	if UIFramework.SetTheme then
		pcall(UIFramework.SetTheme, Config.PanelTheme)
	end

	local panel = UIFramework.CreatePanel({
		Title = Config.PanelTitle,
		Theme = Config.PanelTheme,
		Size = UDim2.new(0, 720, 0, 520),
		Draggable = true,
		Resizable = true,
		Minimizable = true,
		Closable = true,
		-- Closing just hides so the H key can reopen it.
		OnClose = function()
			Controller.visible = false
		end,
	})
	Controller.panel = panel

	local commands = (Controller.catalog and Controller.catalog.commands) or {}

	-- Info / search tab first
	local homeTab = panel:AddTab({ Name = "Overview", Icon = "house" })
	local stats = (Controller.catalog and Controller.catalog.stats) or { Total = #commands, Conch = 0, Cmdr = 0 }
	UIFramework.CreateSection({ Parent = homeTab, Text = "Custom Admin Panel", Icon = "shield" })
	UIFramework.Label.new({
		Parent = homeTab,
		Text = string.format(
			"Loaded %d commands  •  Conch: %d  •  Cmdr: %d",
			stats.Total or #commands,
			stats.Conch or 0,
			stats.Cmdr or 0
		),
		TextSize = 14,
	})
	UIFramework.Label.new({
		Parent = homeTab,
		Text = string.format("Press %s to toggle this panel.", Config.ToggleKey.Name),
		TextSize = 13,
	})
	UIFramework.CreateDivider({ Parent = homeTab })

	-- Quick command runner (type any command name + raw args)
	UIFramework.CreateSection({ Parent = homeTab, Text = "Quick Run", Icon = "terminal" })
	local quickName = UIFramework.Input.new({
		Parent = homeTab,
		Label = "Command",
		Placeholder = "e.g. announce",
	})
	local quickArgs = UIFramework.Input.new({
		Parent = homeTab,
		Label = "Arguments (space separated)",
		Placeholder = 'e.g. "Hello world" true',
	})
	UIFramework.Button.new({
		Parent = homeTab,
		Text = "Execute",
		Icon = "play",
		Variant = "primary",
		OnClick = function()
			local name = quickName:GetText()
			if name == "" then
				notify("Enter a command name first.", "warning")
				return
			end
			-- Split args on whitespace, honouring simple "quoted strings".
			local raw = quickArgs:GetText()
			local args = {}
			-- Simple tokenizer supporting quotes
			local i = 1
			local len = #raw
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
			executeEvent:FireServer(name, args)
			notify("Sent: " .. name, "info")
		end,
	})

	-- One tab per command group, each card is a command
	for _, group in ipairs(groupCommands(commands)) do
		local tab = panel:AddTab({ Name = group.name, Icon = group.icon })
		if #group.commands == 0 then
			UIFramework.Label.new({ Parent = tab, Text = "No commands in this group." })
		else
			for _, command in ipairs(group.commands) do
				buildCommandCard(command, tab)
				UIFramework.CreateSpacer({ Parent = tab, Height = 4 })
			end
		end
	end

	Controller.built = true
	panel:Hide()
end

-- ──────────────────────────────────────────────────────────────────
-- VISIBILITY
-- ──────────────────────────────────────────────────────────────────
local function ensureCatalog()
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

local function togglePanel()
	if not Config.IsAdmin(player) and not (player:GetAttribute("AdminPanel") == true) then
		return
	end

	if not Controller.built then
		if not ensureCatalog() then
			notify("Could not load command catalog.", "error")
			return
		end
		buildPanel()
	end

	Controller.visible = not Controller.visible
	if Controller.visible then
		Controller.panel:Show()
	else
		Controller.panel:Hide()
	end
end

-- ──────────────────────────────────────────────────────────────────
-- INPUT + RESULTS
-- ──────────────────────────────────────────────────────────────────
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Config.ToggleKey then
		togglePanel()
	end
end)

resultEvent.OnClientEvent:Connect(function(success, message)
	notify(tostring(message), success and "success" or "error")
end)

-- ──────────────────────────────────────────────────────────────────
-- BOOT
-- ──────────────────────────────────────────────────────────────────
local function waitForAdmin()
	-- Fast path: attribute already set.
	if player:GetAttribute("AdminPanel") == true then
		return true
	end
	-- Listen for the server to set it.
	local conn
	local granted = false
	conn = player:GetAttributeChangedSignal("AdminPanel"):Connect(function()
		if player:GetAttribute("AdminPanel") == true then
			granted = true
		end
	end)
	-- Also allow the client-side config as a fallback for offline/testing.
	if Config.IsAdmin(player) then
		granted = true
	end
	-- Give the server a moment.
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
	if waitForAdmin() then
		print(
			"[AdminPanelController] Admin access granted — press " .. Config.ToggleKey.Name .. " to open the panel."
		)
		-- Pre-fetch the catalog so the first toggle is instant.
		ensureCatalog()
	end
end)
