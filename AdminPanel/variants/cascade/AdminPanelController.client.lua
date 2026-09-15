--!nocheck
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

local Shared = ReplicatedStorage:WaitForChild("AdminPanelShared")
local Config = require(Shared:WaitForChild("AdminPanelConfig"))
local Remotes = require(Shared:WaitForChild("AdminPanelRemotes"))
local Categories = require(Shared:WaitForChild("CommandCategories"))
local Cascade = require(Shared:WaitForChild("Cascade"))

local catalogFn = Remotes.GetCatalogFunction()
local runFn = Remotes.GetRunFunction()

local Controller = {}
Controller.app = nil
Controller.window = nil
Controller.built = false
Controller.visible = false
Controller.catalog = nil

local CATEGORY_ICONS = {
	["Brainroty"] = Cascade.Symbols.brain,
	["Lucky Blocki"] = Cascade.Symbols.gift,
	["Mutacje & Luck"] = Cascade.Symbols.sparkles,
	["Crafting"] = Cascade.Symbols.hammer,
	["Eventy"] = Cascade.Symbols.partyPopper,
	["Ekonomia"] = Cascade.Symbols.dollarsign,
	["Ogłoszenia"] = Cascade.Symbols.megaphone,
	["Gracze"] = Cascade.Symbols.person3,
	["Serwer"] = Cascade.Symbols.serverRack,
}

local function notify(message, kind)
	local icons = {
		success = Cascade.Symbols.checkmark,
		error = Cascade.Symbols.xmark,
		warning = Cascade.Symbols.bell,
		info = Cascade.Symbols.bell,
	}
	pcall(function()
		Controller.app:Notification({
			Title = Config.PanelTitle,
			Subtitle = tostring(message),
			App = "Admin",
			AppIcon = Cascade.Symbols.hammer,
			Icon = icons[kind or "info"],
			Duration = 5,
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

local function buildCommandCard(command, form)
	local live = (Controller.catalog and Controller.catalog.live) or {}

	local desc = (command.description and command.description ~= "") and command.description or "Brak opisu."
	if command.aliases and #command.aliases > 0 then
		desc = desc .. "  •  aliasy: " .. table.concat(command.aliases, ", ")
	end

	local row = form:Row({ SearchIndex = command.name })
	row:Left():TitleStack({ Title = command.name, Subtitle = desc })

	local values = {}
	local right = row:Right()

	for index, arg in ipairs(command.args or {}) do
		values[index] = ""
		local options = optionsFor(arg, live)

		if options then
			right:PopUpButton({
				Options = options,
				ValueChanged = function(self, v)
					values[index] = tostring(self.Options[v] or "")
				end,
			})
		else
			right:TextField({
				Placeholder = string.format("%s (%s)%s", arg.name, arg.type, arg.optional and " · opc." or ""),
				ValueChanged = function(_, text)
					values[index] = tostring(text or "")
				end,
			})
		end
	end

	right:Button({
		Label = "Uruchom",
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

local function buildPanel()
	if Controller.built then
		return
	end

	local commands = (Controller.catalog and Controller.catalog.commands) or {}
	local stats = (Controller.catalog and Controller.catalog.stats) or { Total = #commands }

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
		Subtitle = string.format("%d komend", stats.Total or #commands),
		Size = UDim2.fromOffset(900, 580),
		Searching = true,
		Resizable = true,
		Draggable = true,
		CanExit = false,
	})
	Controller.window = window

	local grouped = Categories.Group(commands)

	local section = window:Section({ Title = "Kategorie", Disclosure = false })
	for groupIndex, group in ipairs(grouped) do
		local tab = section:Tab({
			Title = string.format("%s (%d)", group.name, #group.commands),
			Icon = CATEGORY_ICONS[group.name],
			Selected = groupIndex == 1,
		})

		local rendered = false
		local function render()
			if rendered then
				return
			end
			rendered = true
			local ps = tab:PageSection({
				Title = group.name,
				Subtitle = string.format("%d komend", #group.commands),
			})
			local form = ps:Form()
			local built = 0
			for _, command in ipairs(group.commands) do
				local ok, err = pcall(buildCommandCard, command, form)
				if not ok then
					warn(("[AdminPanel] %s: %s"):format(command.name, tostring(err)))
				end
				built += 1
				if built % 8 == 0 then
					task.wait()
				end
			end
		end

		if groupIndex == 1 then
			task.defer(render)
		end
		tab.Structures.Body.MouseButton1Click:Connect(function()
			task.defer(render)
		end)
	end

	Controller.built = true
end

local function findBlurModel()
	local window = Controller.window
	if not window or not window.Structures then
		return nil
	end
	return window.Structures.BlurModel
end

local function setBlur(enabled)
	local blur = findBlurModel()
	if blur and blur.SetVisibility then
		pcall(function()
			blur.SetVisibility(enabled)
		end)
	end
end

local function setVisible(visible)
	Controller.visible = visible
	local app = Controller.app
	if not app then
		return
	end
	pcall(function()
		app.Enabled = visible
	end)
	setBlur(visible)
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
		warn("[AdminPanel] Nie udało się wczytać listy komend.")
		return
	end
	buildPanel()
	setVisible(false)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.KeyCode == Config.ToggleKey then
			setVisible(not Controller.visible)
		end
	end)
end)
