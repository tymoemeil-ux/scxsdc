--!nocheck
--[[
	AdminPanelController
	--------------------
	Client-side controller for the custom Admin Panel.

	This GUI is hand-built on **Obsidian** (https://github.com/veraci-ty/obsidian,
	MIT, vendored as a ModuleScript) — a small reactive UI library (Fusion/Vide
	style). Obsidian ships only reactivity + instance primitives, so the whole
	panel (window, sidebar, category list, search, cards, dropdowns, animations)
	is a custom component tree written here. That means:

		* No 3rd-party window chrome, so no leftover blur / camera effects when the
		  panel is hidden — hiding is just ScreenGui.Enabled = false.
		* Commands are grouped by **category** (Brainroty, Eventy, Gracze, …),
		  not by their backend (Conch / Cmdr).
		* Arguments are chosen from **dropdowns** wherever the game exposes a fixed
		  or live list (players, animals, mutations, traits, lucky blocks, events,
		  booleans, gradients, …) so you pick instead of typing.

	Opens / closes on the **H** key (AdminPanelConfig.ToggleKey).

	Obsidian location (Rojo): ReplicatedStorage.AdminPanelShared.Obsidian
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

-- ── Shared modules ────────────────────────────────────────────────
local Shared = ReplicatedStorage:WaitForChild("AdminPanelShared")
local Config = require(Shared:WaitForChild("AdminPanelConfig"))
local Remotes = require(Shared:WaitForChild("AdminPanelRemotes"))
local ob = require(Shared:WaitForChild("Obsidian"))

local catalogFn = Remotes.GetCatalogFunction()
local runFn = Remotes.GetRunFunction()

local new = ob.new
local source = ob.source
local derive = ob.derive
local spring = ob.spring
local Children = ob.Children

-- ══════════════════════════════════════════════════════════════════
-- THEME
-- ══════════════════════════════════════════════════════════════════
local ACCENTS = {
	Blue = Color3.fromRGB(64, 140, 255),
	Purple = Color3.fromRGB(151, 105, 255),
	Pink = Color3.fromRGB(255, 96, 170),
	Red = Color3.fromRGB(255, 82, 82),
	Orange = Color3.fromRGB(255, 149, 64),
	Green = Color3.fromRGB(64, 200, 128),
	Graphite = Color3.fromRGB(140, 150, 165),
}

local DARK = {
	bg = Color3.fromRGB(18, 20, 26),
	panel = Color3.fromRGB(24, 27, 35),
	panel2 = Color3.fromRGB(30, 34, 44),
	card = Color3.fromRGB(34, 39, 51),
	cardHover = Color3.fromRGB(41, 47, 61),
	stroke = Color3.fromRGB(48, 54, 68),
	text = Color3.fromRGB(238, 241, 247),
	subtext = Color3.fromRGB(150, 158, 174),
	field = Color3.fromRGB(15, 17, 22),
}
local LIGHT = {
	bg = Color3.fromRGB(238, 240, 245),
	panel = Color3.fromRGB(250, 251, 253),
	panel2 = Color3.fromRGB(240, 242, 247),
	card = Color3.fromRGB(255, 255, 255),
	cardHover = Color3.fromRGB(244, 246, 250),
	stroke = Color3.fromRGB(220, 224, 232),
	text = Color3.fromRGB(24, 28, 36),
	subtext = Color3.fromRGB(110, 118, 132),
	field = Color3.fromRGB(236, 238, 243),
}

local T = Config.PanelTheme == "Light" and LIGHT or DARK
local ACCENT = ACCENTS[Config.PanelAccent] or ACCENTS.Blue
local FONT = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold

-- ══════════════════════════════════════════════════════════════════
-- STATE
-- ══════════════════════════════════════════════════════════════════
local Controller = {}
Controller.screen = nil
Controller.visible = source(false)
Controller.built = false
Controller.catalog = nil

local searchText = source("")
local activeCategory = source(nil)

-- ══════════════════════════════════════════════════════════════════
-- SMALL HELPERS
-- ══════════════════════════════════════════════════════════════════
-- Flatten a mix of instances and (nested) arrays into a flat instance list.
-- Obsidian only parents Instance entries directly under the Children key, so
-- any array of children must be flattened before being handed over.
local function kids(...)
	local out = {}
	local function add(v)
		if typeof(v) == "Instance" then
			table.insert(out, v)
		elseif type(v) == "table" then
			for _, c in ipairs(v) do
				add(c)
			end
		end
	end
	for _, v in ipairs({ ... }) do
		add(v)
	end
	return out
end

local function corner(radius)
	return new("UICorner")({ CornerRadius = UDim.new(0, radius or 8) })
end

local function stroke(color, thickness, transparency)
	return new("UIStroke")({
		Color = color or T.stroke,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function padding(all, l, t, r, b)
	return new("UIPadding")({
		PaddingLeft = UDim.new(0, l or all),
		PaddingTop = UDim.new(0, t or all),
		PaddingRight = UDim.new(0, r or all),
		PaddingBottom = UDim.new(0, b or all),
	})
end

local function vlist(gap, align)
	return new("UIListLayout")({
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, gap or 8),
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
	})
end

local function hlist(gap, align)
	return new("UIListLayout")({
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, gap or 8),
		VerticalAlignment = Enum.VerticalAlignment.Center,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
	})
end

-- ══════════════════════════════════════════════════════════════════
-- CATEGORIES  (grouping by meaning, not by Conch/Cmdr)
-- ══════════════════════════════════════════════════════════════════
-- Ordered list of { name, icon, keywords }. First keyword match wins.
local CATEGORIES = {
	{ name = "Brainroty", icon = "🧠", keywords = { "brainrot", "potreveal", "spawninboat", "clearroad" } },
	{ name = "Lucky Blocki", icon = "🎁", keywords = { "luckyblock" } },
	{ name = "Mutacje & Luck", icon = "✨", keywords = { "luck", "spin", "mutation" } },
	{ name = "Crafting", icon = "⚒️", keywords = { "craft", "recepie", "recipe", "fuse", "machine" } },
	{
		name = "Eventy",
		icon = "🎉",
		keywords = { "event", "poll", "taco", "soccer", "snap", "liveboard", "track", "music", "playsound", "rain" },
	},
	{
		name = "Ekonomia",
		icon = "💰",
		keywords = { "money", "coin", "item", "shop", "flashsale", "merchant", "stock", "steal", "sale", "purchase" },
	},
	{ name = "Ogłoszenia", icon = "📢", keywords = { "announce", "countdown", "patchnote", "prompt" } },
	{
		name = "Gracze",
		icon = "👥",
		keywords = {
			"kick",
			"ban",
			"freeze",
			"morph",
			"teleport",
			"join",
			"invite",
			"wipe",
			"resetdata",
			"resetofflinedata",
			"protection",
			"jumpscare",
			"locate",
			"setname",
			"speed",
			"rebirth",
			"player",
			"timeban",
		},
	},
	{
		name = "Serwer",
		icon = "🖥️",
		keywords = {
			"shutdown",
			"restart",
			"code",
			"help",
			"nuke",
			"unlock",
			"baseposition",
			"privateserver",
			"server",
			"jobid",
			"listallplayers",
			"update",
			"adminabuse",
			"fflag",
			"time",
			"leaderboard",
			"lb",
			"base",
			"reset",
			"index",
			"hitprotection",
			"autoskip",
		},
	},
}

local function categoryOf(command)
	local l = string.lower(command.name)
	for _, cat in ipairs(CATEGORIES) do
		for _, kw in ipairs(cat.keywords) do
			if string.find(l, kw, 1, true) then
				return cat.name
			end
		end
	end
	return "Inne"
end

-- ══════════════════════════════════════════════════════════════════
-- ARG TYPE → DROPDOWN SOURCE
-- ══════════════════════════════════════════════════════════════════
-- Maps a command-argument type to a live-data key sent by the server, or to a
-- static option list. Anything not listed falls back to a text field.
local TYPE_TO_LIVE = {
	player = "players",
	players = "players",
	Player = "players",
	Brainrot = "animals",
	animalName = "animals",
	["Brainrot to Craft"] = "animals",
	["Brainrot or Lucky Block"] = "animals",
	Mutation = "mutations",
	mutationName = "mutations",
	Traits = "traits",
	LuckyBlock = "luckyblocks",
	Event = "events",
	eventName = "events",
	merchantCurrency = "merchantCurrency",
	ServerLuck = "serverLuck",
}

local STATIC_OPTIONS = {
	boolean = { "true", "false" },
	-- Announce/gradient style used by several announce commands.
	gradientName = { "rainbow", "og", "yellowred", "zebra", "default", "festive", "radioactive" },
}

-- ══════════════════════════════════════════════════════════════════
-- WIDGET: hoverable button
-- ══════════════════════════════════════════════════════════════════
local function Button(props)
	local hover = source(false)
	local baseColor = props.color or ACCENT
	local bg = spring(function()
		return hover() and baseColor:Lerp(Color3.new(1, 1, 1), 0.12) or baseColor
	end, 0.15)

	return new("TextButton")({
		Name = "Button",
		AutoButtonColor = false,
		BackgroundColor3 = bg,
		Size = props.size or UDim2.new(0, 92, 0, 34),
		Text = props.text or "Run",
		Font = FONT_BOLD,
		TextSize = 14,
		TextColor3 = props.textColor or Color3.new(1, 1, 1),
		LayoutOrder = props.layoutOrder or 0,
		MouseEnter = function()
			hover(true)
		end,
		MouseLeave = function()
			hover(false)
		end,
		Activated = props.onClick,
		[Children] = { corner(8) },
	})
end

-- ══════════════════════════════════════════════════════════════════
-- WIDGET: text field
-- ══════════════════════════════════════════════════════════════════
local function TextField(props)
	return new("Frame")({
		Name = "TextField",
		BackgroundColor3 = T.field,
		Size = props.size or UDim2.new(0, 190, 0, 32),
		LayoutOrder = props.layoutOrder or 0,
		[Children] = {
			corner(7),
			stroke(T.stroke, 1, 0.3),
			padding(0, 10, 0, 10, 0),
			new("TextBox")({
				Name = "Input",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 1, 0),
				Font = FONT,
				TextSize = 14,
				TextColor3 = T.text,
				PlaceholderText = props.placeholder or "",
				PlaceholderColor3 = T.subtext,
				Text = "",
				ClearTextOnFocus = false,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				FocusLost = function(rbx)
					if props.onChange then
						props.onChange(rbx.Text)
					end
				end,
			}),
		},
	})
end

-- ══════════════════════════════════════════════════════════════════
-- WIDGET: dropdown (pick from a list)
-- ══════════════════════════════════════════════════════════════════
local function Dropdown(props)
	local options = props.options or {}
	local open = source(false)
	local selected = source(props.placeholder or "Wybierz…")

	local arrow = spring(function()
		return open() and 180 or 0
	end, 0.18)

	-- Build option rows lazily-ish (list is already bounded by the game data).
	local function optionRows()
		local rows = {}
		for i, opt in ipairs(options) do
			local optHover = source(false)
			table.insert(
				rows,
				new("TextButton")({
					Name = "Option",
					AutoButtonColor = false,
					BackgroundColor3 = derive(function()
						return optHover() and T.cardHover or T.panel2
					end),
					Size = UDim2.new(1, 0, 0, 28),
					LayoutOrder = i,
					Text = "  " .. tostring(opt),
					Font = FONT,
					TextSize = 13,
					TextColor3 = T.text,
					TextXAlignment = Enum.TextXAlignment.Left,
					MouseEnter = function()
						optHover(true)
					end,
					MouseLeave = function()
						optHover(false)
					end,
					Activated = function()
						selected(tostring(opt))
						open(false)
						if props.onChange then
							props.onChange(tostring(opt))
						end
					end,
				})
			)
		end
		return rows
	end

	local listHeight = math.min(#options, 6) * 28 + 4

	return new("Frame")({
		Name = "Dropdown",
		BackgroundTransparency = 1,
		Size = props.size or UDim2.new(0, 190, 0, 32),
		LayoutOrder = props.layoutOrder or 0,
		ZIndex = 2,
		[Children] = {
			-- Header button
			new("TextButton")({
				Name = "Header",
				AutoButtonColor = false,
				BackgroundColor3 = T.field,
				Size = UDim2.new(1, 0, 0, 32),
				Text = "",
				[Children] = {
					corner(7),
					stroke(
						derive(function()
							return open() and ACCENT or T.stroke
						end),
						1,
						derive(function()
							return open() and 0 or 0.3
						end)
					),
					padding(0, 10, 0, 8, 0),
					new("TextLabel")({
						Name = "Selected",
						BackgroundTransparency = 1,
						Size = UDim2.new(1, -22, 1, 0),
						Font = FONT,
						TextSize = 14,
						TextColor3 = derive(function()
							return selected() == (props.placeholder or "Wybierz…") and T.subtext or T.text
						end),
						Text = selected,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
					}),
					new("TextLabel")({
						Name = "Arrow",
						BackgroundTransparency = 1,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, 0, 0.5, 0),
						Size = UDim2.new(0, 18, 0, 18),
						Font = FONT_BOLD,
						TextSize = 12,
						TextColor3 = T.subtext,
						Text = "▾",
						Rotation = arrow,
					}),
				},
				Activated = function()
					open(not open())
				end,
			}),
			-- Options popup
			new("Frame")({
				Name = "Popup",
				BackgroundColor3 = T.panel2,
				Position = UDim2.new(0, 0, 0, 36),
				Size = UDim2.new(1, 0, 0, listHeight),
				Visible = open,
				ZIndex = 5,
				ClipsDescendants = true,
				[Children] = {
					corner(7),
					stroke(T.stroke, 1, 0),
					padding(2),
					new("ScrollingFrame")({
						Name = "Scroll",
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 1, 0),
						ScrollBarThickness = 3,
						ScrollBarImageColor3 = ACCENT,
						CanvasSize = UDim2.new(0, 0, 0, #options * 28),
						ZIndex = 6,
						[Children] = kids(vlist(0), optionRows()),
					}),
				},
			}),
		},
	})
end

-- ══════════════════════════════════════════════════════════════════
-- DISPATCH
-- ══════════════════════════════════════════════════════════════════
local function tokenize(raw)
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

-- Toasts are managed imperatively (Obsidian's reactive children only append,
-- so a shrinking list would leave stale frames). We keep a reference to the
-- container frame and create / destroy toast frames directly.
local toastContainer = nil

local function toast(message, ok)
	if not toastContainer then
		return
	end
	local frame = new("Frame")({
		Name = "Toast",
		BackgroundColor3 = T.panel2,
		Size = UDim2.new(0, 300, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = -math.floor(os.clock() * 100),
		[Children] = {
			corner(10),
			stroke(ok and ACCENTS.Green or ACCENTS.Red, 1.5, 0),
			padding(12),
			hlist(10),
			new("TextLabel")({
				BackgroundTransparency = 1,
				Size = UDim2.new(0, 20, 0, 20),
				Font = FONT_BOLD,
				TextSize = 16,
				Text = ok and "✓" or "✕",
				TextColor3 = ok and ACCENTS.Green or ACCENTS.Red,
				LayoutOrder = 0,
			}),
			new("TextLabel")({
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -30, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Font = FONT,
				TextSize = 13,
				Text = tostring(message),
				TextColor3 = T.text,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				LayoutOrder = 1,
			}),
		},
	})
	frame.Parent = toastContainer
	task.delay(4.5, function()
		if frame and frame.Parent then
			frame:Destroy()
		end
	end)
end

local function dispatch(command, args)
	local okReq, response = pcall(function()
		return runFn:InvokeServer({ system = command.system, name = command.name, args = args })
	end)

	local success, message
	if not okReq then
		success, message = false, "Request failed: " .. tostring(response)
	elseif type(response) == "table" then
		success = response.ok == true
		message = tostring(response.message or (success and "Executed." or "Failed."))
	else
		success, message = response ~= nil, tostring(response ~= nil and response or "Executed.")
	end

	toast(message, success)
	print(("[AdminPanel] [%s] %s -> %s"):format(command.system, command.name, success and "OK" or message))
end

-- ══════════════════════════════════════════════════════════════════
-- COMMAND CARD
-- ══════════════════════════════════════════════════════════════════
local function CommandCard(command, layoutOrder)
	local live = (Controller.catalog and Controller.catalog.live) or {}

	local desc = (command.description and command.description ~= "") and command.description or "Brak opisu."
	if command.aliases and #command.aliases > 0 then
		desc = desc .. "  •  aliasy: " .. table.concat(command.aliases, ", ")
	end

	local values = {}
	local argWidgets = {}

	for index, arg in ipairs(command.args or {}) do
		values[index] = ""
		local staticOpts = STATIC_OPTIONS[arg.type]
		local liveKey = TYPE_TO_LIVE[arg.type]
		local liveList = liveKey and live[liveKey]
		local placeholder = string.format("%s%s", arg.name, arg.optional and " (opc.)" or "")

		if staticOpts then
			table.insert(
				argWidgets,
				Dropdown({
					options = staticOpts,
					placeholder = placeholder,
					layoutOrder = index,
					onChange = function(v)
						values[index] = v
					end,
				})
			)
		elseif liveList and #liveList > 0 then
			local opts = {}
			for _, v in ipairs(liveList) do
				table.insert(opts, tostring(v))
			end
			table.insert(
				argWidgets,
				Dropdown({
					options = opts,
					placeholder = placeholder,
					layoutOrder = index,
					onChange = function(v)
						values[index] = v
					end,
				})
			)
		else
			table.insert(
				argWidgets,
				TextField({
					placeholder = string.format("%s (%s)", arg.name, arg.type),
					layoutOrder = index,
					onChange = function(text)
						values[index] = text
					end,
				})
			)
		end
	end

	-- Run button (always last).
	table.insert(
		argWidgets,
		Button({
			text = "▶ Run",
			layoutOrder = 999,
			onClick = function()
				local args = {}
				for i = 1, #(command.args or {}) do
					table.insert(args, values[i] or "")
				end
				dispatch(command, args)
			end,
		})
	)

	return new("Frame")({
		Name = "Card_" .. command.name,
		BackgroundColor3 = T.card,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = layoutOrder,
		[Children] = {
			corner(10),
			stroke(T.stroke, 1, 0.4),
			padding(14),
			vlist(10),
			-- Title row
			new("Frame")({
				Name = "Head",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 40),
				LayoutOrder = 0,
				[Children] = {
					vlist(2),
					new("Frame")({
						Name = "TitleRow",
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 20),
						LayoutOrder = 0,
						[Children] = {
							hlist(8),
							new("TextLabel")({
								Name = "Name",
								BackgroundTransparency = 1,
								AutomaticSize = Enum.AutomaticSize.X,
								Size = UDim2.new(0, 0, 1, 0),
								Font = FONT_BOLD,
								TextSize = 16,
								TextColor3 = T.text,
								Text = command.name,
								TextXAlignment = Enum.TextXAlignment.Left,
								LayoutOrder = 0,
							}),
							new("Frame")({
								Name = "Tag",
								BackgroundColor3 = ACCENT,
								AutomaticSize = Enum.AutomaticSize.X,
								Size = UDim2.new(0, 0, 0, 18),
								LayoutOrder = 1,
								[Children] = {
									corner(9),
									padding(0, 8, 0, 8, 0),
									new("TextLabel")({
										BackgroundTransparency = 1,
										AutomaticSize = Enum.AutomaticSize.X,
										Size = UDim2.new(0, 0, 1, 0),
										Font = FONT_BOLD,
										TextSize = 11,
										TextColor3 = Color3.new(1, 1, 1),
										Text = command.system,
									}),
								},
							}),
						},
					}),
					new("TextLabel")({
						Name = "Desc",
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 16),
						Font = FONT,
						TextSize = 13,
						TextColor3 = T.subtext,
						Text = desc,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
						LayoutOrder = 1,
					}),
				},
			}),
			-- Controls row (wraps)
			new("Frame")({
				Name = "Controls",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 1,
				[Children] = kids(
					new("UIListLayout")({
						FillDirection = Enum.FillDirection.Horizontal,
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 8),
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Wraps = true,
					}),
					argWidgets
				),
			}),
		},
	})
end

-- ══════════════════════════════════════════════════════════════════
-- CATEGORY PAGE (lazy content built on first view)
-- ══════════════════════════════════════════════════════════════════
local commandsByCategory = {}

local function CategoryPage(catName)
	local list = commandsByCategory[catName] or {}
	local rows = {}
	for i, command in ipairs(list) do
		table.insert(rows, CommandCard(command, i))
	end

	return new("ScrollingFrame")({
		Name = "Page_" .. catName,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = ACCENT,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = derive(function()
			return activeCategory() == catName
		end),
		[Children] = kids(padding(4, 4, 4, 12, 4), vlist(10), rows),
	})
end

-- ══════════════════════════════════════════════════════════════════
-- SIDEBAR ITEM
-- ══════════════════════════════════════════════════════════════════
local function SidebarItem(cat, count)
	local hover = source(false)
	local isActive = derive(function()
		return activeCategory() == cat.name
	end)

	return new("TextButton")({
		Name = "Cat_" .. cat.name,
		AutoButtonColor = false,
		BackgroundColor3 = derive(function()
			if isActive() then
				return ACCENT
			end
			return hover() and T.cardHover or T.panel
		end),
		Size = UDim2.new(1, 0, 0, 40),
		Text = "",
		LayoutOrder = 0,
		MouseEnter = function()
			hover(true)
		end,
		MouseLeave = function()
			hover(false)
		end,
		Activated = function()
			activeCategory(cat.name)
		end,
		[Children] = {
			corner(9),
			padding(0, 12, 0, 10, 0),
			hlist(10),
			new("TextLabel")({
				Name = "Icon",
				BackgroundTransparency = 1,
				Size = UDim2.new(0, 20, 1, 0),
				Font = FONT,
				TextSize = 16,
				Text = cat.icon,
				TextColor3 = T.text,
				LayoutOrder = 0,
			}),
			new("TextLabel")({
				Name = "Label",
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				Font = FONT_BOLD,
				TextSize = 14,
				Text = cat.name,
				TextColor3 = derive(function()
					return isActive() and Color3.new(1, 1, 1) or T.text
				end),
				TextXAlignment = Enum.TextXAlignment.Left,
				LayoutOrder = 1,
			}),
			new("TextLabel")({
				Name = "Count",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.new(0, 34, 1, 0),
				Font = FONT,
				TextSize = 12,
				Text = tostring(count),
				TextColor3 = derive(function()
					return isActive() and Color3.new(1, 1, 1) or T.subtext
				end),
				TextXAlignment = Enum.TextXAlignment.Right,
				LayoutOrder = 2,
			}),
		},
	})
end

-- ══════════════════════════════════════════════════════════════════
-- BUILD PANEL
-- ══════════════════════════════════════════════════════════════════
local function buildPanel()
	if Controller.built then
		return
	end
	Controller.built = true

	local commands = (Controller.catalog and Controller.catalog.commands) or {}
	local stats = (Controller.catalog and Controller.catalog.stats) or { Total = #commands }

	-- Group commands into categories (respecting CATEGORIES order).
	for _, cat in ipairs(CATEGORIES) do
		commandsByCategory[cat.name] = {}
	end
	commandsByCategory["Inne"] = {}
	for _, command in ipairs(commands) do
		local c = categoryOf(command)
		commandsByCategory[c] = commandsByCategory[c] or {}
		table.insert(commandsByCategory[c], command)
	end
	for _, list in pairs(commandsByCategory) do
		table.sort(list, function(a, b)
			return string.lower(a.name) < string.lower(b.name)
		end)
	end

	-- Ordered category list including "Inne" if used.
	local orderedCats = {}
	for _, cat in ipairs(CATEGORIES) do
		if #commandsByCategory[cat.name] > 0 then
			table.insert(orderedCats, cat)
		end
	end
	if #commandsByCategory["Inne"] > 0 then
		table.insert(orderedCats, { name = "Inne", icon = "📦" })
	end

	activeCategory(orderedCats[1] and orderedCats[1].name or nil)

	-- Sidebar items + category pages.
	local sidebarItems = {}
	local pages = {}
	for _, cat in ipairs(orderedCats) do
		table.insert(sidebarItems, SidebarItem(cat, #commandsByCategory[cat.name]))
		table.insert(pages, CategoryPage(cat.name))
	end

	-- Window scale/fade animation.
	local uiScale = spring(function()
		return Controller.visible() and 1 or 0.94
	end, 0.22, 0.75)
	local fade = spring(function()
		return Controller.visible() and 0 or 1
	end, 0.2)

	local screen = new("ScreenGui")({
		Name = "CustomAdminPanel",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 999,
		IgnoreGuiInset = true,
		Enabled = Controller.visible,
		[Children] = {
			-- Main window (CanvasGroup so the whole thing can fade together)
			new("CanvasGroup")({
				Name = "Window",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				Size = UDim2.new(0, 900, 0, 580),
				BackgroundColor3 = T.bg,
				GroupTransparency = fade,
				[Children] = {
					new("UIScale")({ Scale = uiScale }),
					corner(16),
					stroke(T.stroke, 1.5, 0),
					-- Header (absolute layout: logo/title left, search + close right)
					new("Frame")({
						Name = "Header",
						BackgroundColor3 = T.panel,
						Size = UDim2.new(1, 0, 0, 58),
						[Children] = {
							corner(16),
							-- square off the bottom corners
							new("Frame")({
								BackgroundColor3 = T.panel,
								BorderSizePixel = 0,
								Position = UDim2.new(0, 0, 1, -16),
								Size = UDim2.new(1, 0, 0, 16),
							}),
							new("TextLabel")({
								Name = "Logo",
								BackgroundTransparency = 1,
								Position = UDim2.new(0, 20, 0.5, 0),
								AnchorPoint = Vector2.new(0, 0.5),
								Size = UDim2.new(0, 30, 0, 30),
								Font = FONT_BOLD,
								TextSize = 24,
								Text = "🛠️",
							}),
							new("TextLabel")({
								Name = "Title",
								BackgroundTransparency = 1,
								Position = UDim2.new(0, 58, 0, 10),
								Size = UDim2.new(0, 400, 0, 22),
								Font = FONT_BOLD,
								TextSize = 18,
								Text = Config.PanelTitle,
								TextColor3 = T.text,
								TextXAlignment = Enum.TextXAlignment.Left,
							}),
							new("TextLabel")({
								Name = "Sub",
								BackgroundTransparency = 1,
								Position = UDim2.new(0, 58, 0, 32),
								Size = UDim2.new(0, 400, 0, 16),
								Font = FONT,
								TextSize = 12,
								Text = string.format(
									"%d komend • Conch %d • Cmdr %d",
									stats.Total or #commands,
									stats.Conch or 0,
									stats.Cmdr or 0
								),
								TextColor3 = T.subtext,
								TextXAlignment = Enum.TextXAlignment.Left,
							}),
							-- Search box (right)
							new("Frame")({
								Name = "SearchWrap",
								BackgroundColor3 = T.field,
								AnchorPoint = Vector2.new(1, 0.5),
								Position = UDim2.new(1, -66, 0.5, 0),
								Size = UDim2.new(0, 240, 0, 34),
								[Children] = {
									corner(8),
									stroke(T.stroke, 1, 0.3),
									new("TextLabel")({
										BackgroundTransparency = 1,
										Position = UDim2.new(0, 10, 0, 0),
										Size = UDim2.new(0, 18, 1, 0),
										Font = FONT,
										TextSize = 14,
										Text = "🔍",
										TextColor3 = T.subtext,
									}),
									new("TextBox")({
										Name = "Search",
										BackgroundTransparency = 1,
										Position = UDim2.new(0, 32, 0, 0),
										Size = UDim2.new(1, -42, 1, 0),
										Font = FONT,
										TextSize = 14,
										TextColor3 = T.text,
										PlaceholderText = "Szukaj komendy…",
										PlaceholderColor3 = T.subtext,
										Text = "",
										ClearTextOnFocus = false,
										TextXAlignment = Enum.TextXAlignment.Left,
									}),
								},
							}),
							-- Close button (right)
							new("TextButton")({
								Name = "Close",
								AnchorPoint = Vector2.new(1, 0.5),
								Position = UDim2.new(1, -20, 0.5, 0),
								Size = UDim2.new(0, 34, 0, 34),
								BackgroundColor3 = T.card,
								Text = "✕",
								Font = FONT_BOLD,
								TextSize = 16,
								TextColor3 = T.subtext,
								Activated = function()
									Controller.visible(false)
								end,
								[Children] = { corner(8) },
							}),
						},
					}),
					-- Body: sidebar + content
					new("Frame")({
						Name = "Body",
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 0, 0, 58),
						Size = UDim2.new(1, 0, 1, -58),
						[Children] = {
							padding(14),
							hlist(14),
							-- Sidebar
							new("Frame")({
								Name = "Sidebar",
								BackgroundColor3 = T.panel,
								Size = UDim2.new(0, 210, 1, 0),
								LayoutOrder = 0,
								[Children] = {
									corner(12),
									padding(8),
									new("ScrollingFrame")({
										BackgroundTransparency = 1,
										Size = UDim2.new(1, 0, 1, 0),
										ScrollBarThickness = 4,
										ScrollBarImageColor3 = ACCENT,
										CanvasSize = UDim2.new(0, 0, 0, 0),
										AutomaticCanvasSize = Enum.AutomaticSize.Y,
										[Children] = kids(vlist(6), sidebarItems),
									}),
								},
							}),
							-- Content
							new("Frame")({
								Name = "Content",
								BackgroundColor3 = T.panel,
								Size = UDim2.new(1, -224, 1, 0),
								LayoutOrder = 1,
								[Children] = kids(corner(12), padding(10), pages),
							}),
						},
					}),
				},
			}),
			-- Toast overlay
			new("Frame")({
				Name = "Toasts",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -20, 1, -20),
				Size = UDim2.new(0, 300, 1, -40),
				[ob.Ref] = function(inst)
					toastContainer = inst
				end,
				[Children] = {
					new("UIListLayout")({
						FillDirection = Enum.FillDirection.Vertical,
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 8),
						HorizontalAlignment = Enum.HorizontalAlignment.Right,
						VerticalAlignment = Enum.VerticalAlignment.Bottom,
					}),
				},
			}),
		},
	})

	-- Wire the search box + live filtering after the tree exists.
	local searchBox = screen:FindFirstChild("Search", true)
	if searchBox then
		searchBox:GetPropertyChangedSignal("Text"):Connect(function()
			searchText(searchBox.Text)
		end)
	end

	Controller.screen = screen
	ob.mount(function()
		return screen
	end, player:WaitForChild("PlayerGui"))
end

-- Filtering: hide cards that don't match the search, and auto-switch the page.
-- (Runs as a plain connection; cards expose their command name via Name.)
local function applySearchFilter()
	local q = string.lower(searchText())
	if not Controller.screen then
		return
	end
	local content = Controller.screen:FindFirstChild("Content", true)
	if not content then
		return
	end
	for _, page in ipairs(content:GetChildren()) do
		if page:IsA("ScrollingFrame") then
			local anyVisible = false
			for _, card in ipairs(page:GetChildren()) do
				if card:IsA("Frame") and card.Name:sub(1, 5) == "Card_" then
					local name = string.lower(card.Name:sub(6))
					local match = q == "" or string.find(name, q, 1, true) ~= nil
					card.Visible = match
					anyVisible = anyVisible or match
				end
			end
		end
	end
end

-- ══════════════════════════════════════════════════════════════════
-- CATALOG + BOOT
-- ══════════════════════════════════════════════════════════════════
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
		warn("[AdminPanel] Could not load command catalog.")
		return
	end
	buildPanel()

	-- Search filter: react to typing.
	ob.root(function()
		ob.effect(function()
			searchText()
			applySearchFilter()
		end)
		return nil
	end)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.KeyCode == Config.ToggleKey then
			Controller.visible(not Controller.visible())
		end
	end)

	print("[AdminPanel] Ready — press " .. Config.ToggleKey.Name .. " to open the panel.")
end)
