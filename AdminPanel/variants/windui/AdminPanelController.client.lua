--!nocheck
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local Shared = ReplicatedStorage:WaitForChild("AdminPanelShared")
local Config = require(Shared:WaitForChild("AdminPanelConfig"))
local Remotes = require(Shared:WaitForChild("AdminPanelRemotes"))
local Categories = require(Shared:WaitForChild("CommandCategories"))
local WindUI = require(Shared:WaitForChild("WindUI"))

local catalogFn = Remotes.GetCatalogFunction()
local runFn = Remotes.GetRunFunction()

local Controller = {}
Controller.window = nil
Controller.built = false
Controller.visible = false
Controller.catalog = nil

local CATEGORY_ICONS = {
	["Brainroty"] = "brain",
	["Lucky Blocki"] = "gift",
	["Mutacje & Luck"] = "sparkles",
	["Crafting"] = "hammer",
	["Eventy"] = "party-popper",
	["Ekonomia"] = "dollar-sign",
	["Ogłoszenia"] = "megaphone",
	["Gracze"] = "users",
	["Serwer"] = "server",
}

local function notify(message, kind)
	local icons = {
		success = "circle-check",
		error = "circle-x",
		warning = "triangle-alert",
		info = "info",
	}
	pcall(function()
		WindUI:Notify({
			Title = Config.PanelTitle,
			Content = tostring(message),
			Icon = icons[kind or "info"] or "info",
			Duration = 4,
		})
	end)
end

local function dispatch(command, args)
	local ok, response = pcall(function()
		return runFn:InvokeServer({ system = command.system, name = command.name, args = args })
	end)

	local success, message
	if not ok then
		success, message = false, "Nie udało się wysłać: " .. tostring(response)
	elseif type(response) == "table" then
		success = response.ok == true
		message = tostring(response.message or (success and "Wykonano." or "Błąd."))
	else
		success, message = response ~= nil, tostring(response ~= nil and response or "Wykonano.")
	end

	notify(message, success and "success" or "error")
end

local function optionsFor(arg, live)
	local staticOptions = Categories.StaticOptions[arg.type]
	if staticOptions then
		return staticOptions
	end
	local liveKey = Categories.TypeToLive[arg.type]
	local liveList = liveKey and live[liveKey]
	if liveList and #liveList > 0 then
		local out = {}
		for _, value in ipairs(liveList) do
			table.insert(out, tostring(value))
		end
		return out
	end
	return nil
end

local function buildCommandCard(command, tab)
	local live = (Controller.catalog and Controller.catalog.live) or {}

	local desc = (command.description and command.description ~= "") and command.description or "Brak opisu."
	if command.aliases and #command.aliases > 0 then
		desc = desc .. "  •  aliasy: " .. table.concat(command.aliases, ", ")
	end

	local section = tab:Section({
		Title = command.name,
		Desc = desc,
		Icon = "chevron-right",
		Box = true,
		BoxBorder = true,
		Opened = false,
	})

	local values = {}

	for index, arg in ipairs(command.args or {}) do
		values[index] = ""
		local title = string.format("%s (%s)%s", arg.name, arg.type, arg.optional and "  ·  opcjonalne" or "")
		local options = optionsFor(arg, live)

		if options then
			section:Dropdown({
				Title = title,
				Values = options,
				Value = nil,
				Callback = function(v)
					values[index] = tostring(v or "")
				end,
			})
		else
			section:Input({
				Title = title,
				Placeholder = arg.optional and "opcjonalne…" or ("wpisz " .. arg.type .. "…"),
				Callback = function(text)
					values[index] = tostring(text or "")
				end,
			})
		end
	end

	section:Button({
		Title = "Uruchom " .. command.name,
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

local function buildPanel()
	if Controller.built then
		return
	end

	local commands = (Controller.catalog and Controller.catalog.commands) or {}
	local stats = (Controller.catalog and Controller.catalog.stats) or { Total = #commands }

	local Window = WindUI:CreateWindow({
		Title = Config.PanelTitle,
		Author = string.format("%d komend", stats.Total or #commands),
		Icon = "shield",
		Folder = "AdminPanel",
		Theme = Config.PanelTheme,
		Size = UDim2.fromOffset(720, 500),
		Resizable = true,
		ToggleKey = Config.ToggleKey,
		HideSearchBar = false,
		NewElements = true,
		Acrylic = false,
		Transparent = false,
		OpenButton = { Enabled = false },
	})
	Controller.window = Window

	pcall(function()
		WindUI.TransparencyValue = 0
		WindUI:ToggleAcrylic(false)
	end)

	local grouped = Categories.Group(commands)
	for _, group in ipairs(grouped) do
		local sidebar = Window:Section({ Title = group.name })
		local tab = sidebar:Tab({
			Title = string.format("%s (%d)", group.name, #group.commands),
			Icon = CATEGORY_ICONS[group.name] or "list",
		})
		for _, command in ipairs(group.commands) do
			buildCommandCard(command, tab)
		end
	end

	Controller.built = true

	task.defer(function()
		pcall(function()
			Window:Close()
		end)
		Controller.visible = false
	end)
end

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

local function waitForAdmin()
	if player:GetAttribute("AdminPanel") == true or Config.IsAdmin(player) then
		return true
	end
	local granted = false
	local conn = player:GetAttributeChangedSignal("AdminPanel"):Connect(function()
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
	conn:Disconnect()
	return granted
end

task.spawn(function()
	if not waitForAdmin() then
		return
	end
	if not ensureCatalog() then
		notify("Nie udało się wczytać listy komend.", "error")
		return
	end
	buildPanel()
end)
