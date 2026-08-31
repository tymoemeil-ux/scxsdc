--!nonstrict
--[[
	CustomAdminPanelService
	=======================
	Server-side brain of the custom Admin Panel.

	NOTE ON NAMING
	--------------
	This module is deliberately called `CustomAdminPanelService`, NOT
	`AdminPanelService`, because the base game already ships a service named
	`ServerScriptService.Services.AdminPanelService` (its jail / morph / rocket /
	balloon commands). Reusing that name would overwrite the game's own service,
	so the custom panel lives under its own name to coexist safely.

	Execution model — the server runs EVERY command itself
	------------------------------------------------------
	This panel does NOT use Conch or Cmdr. All 196 admin commands from the
	original game (Conch `Commands` + Cmdr `CustomCommands`) are re-implemented
	by hand in `CommandHandlers.lua` and executed HERE, on the server, by calling
	the game's own services directly. The panel therefore keeps working even if
	Conch / Cmdr are never registered.

	Responsibilities
	----------------
		* Mark authorised players (via AdminPanelConfig) with the `AdminPanel`
		  attribute so the controller knows whether to enable the panel.
		* Serve the command catalog + live dropdown data (online players /
		  animals / mutations …) through the GetCatalog RemoteFunction.
		* Run commands requested through the RunCommand RemoteFunction, after
		  re-checking the whitelist on every call, and return a status string.

	Loading
	-------
	Follows the repo's Service convention (see Loader.server.lua):
		local svc = require(ServerScriptService.Services.CustomAdminPanelService)
		-- Loader will call :Load() then :Start() automatically.
	It also self-starts if required standalone.

	Rojo location: ServerScriptService.Services.CustomAdminPanelService (init.lua)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- ── Shared modules ────────────────────────────────────────────────
local Shared = ReplicatedStorage:WaitForChild("AdminPanelShared")
local Config = require(Shared:WaitForChild("AdminPanelConfig"))
local Remotes = require(Shared:WaitForChild("AdminPanelRemotes"))
local Catalog = require(Shared:WaitForChild("CommandCatalog"))

-- ── Hand-written command handlers (child module) ──────────────────
local Handlers = require(script.CommandHandlers)

local AdminPanelService = {}
AdminPanelService.__index = AdminPanelService

-- ──────────────────────────────────────────────────────────────────
-- CONSTRUCTION
-- ──────────────────────────────────────────────────────────────────
function AdminPanelService.new()
	local self = setmetatable({}, AdminPanelService)
	self._catalogFn = Remotes.GetCatalogFunction()
	self._runFn = Remotes.GetRunFunction()
	self._started = false
	return self
end

-- ──────────────────────────────────────────────────────────────────
-- ADMIN ATTRIBUTE HANDLING
-- ──────────────────────────────────────────────────────────────────
function AdminPanelService._markPlayer(_self, player: Player)
	player:SetAttribute("AdminPanel", Config.IsAdmin(player))
end

function AdminPanelService._connectPlayers(self)
	Players.PlayerAdded:Connect(function(player)
		self:_markPlayer(player)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		self:_markPlayer(player)
	end
end

-- ──────────────────────────────────────────────────────────────────
-- CATALOG (client asks for live dropdown data + stats)
-- ──────────────────────────────────────────────────────────────────
function AdminPanelService._buildLiveData(_self)
	local data = {}

	-- Online players (always available, cheap, useful for player-typed args).
	local playerNames = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		table.insert(playerNames, plr.Name)
	end
	table.sort(playerNames)
	data.players = playerNames

	-- Best-effort game data. Wrapped in pcall so a missing dataset never breaks
	-- the whole panel.
	pcall(function()
		local animals = require(ReplicatedStorage.Datas.Animals)
		local list = {}
		for key, def in pairs(animals) do
			table.insert(list, (typeof(def) == "table" and def.DisplayName) or tostring(key))
		end
		table.sort(list)
		data.animals = list
	end)

	pcall(function()
		local mutations = require(ReplicatedStorage.Datas.Mutations)
		local list = {}
		for key in pairs(mutations) do
			table.insert(list, tostring(key))
		end
		table.sort(list)
		data.mutations = list
	end)

	-- Traits (for Traits-typed args on spawn commands).
	pcall(function()
		local traits = require(ReplicatedStorage.Datas.Traits)
		local list = {}
		for key in pairs(traits) do
			table.insert(list, tostring(key))
		end
		table.sort(list)
		data.traits = list
	end)

	-- Lucky blocks.
	pcall(function()
		local blocks = require(ReplicatedStorage.Datas.LuckyBlocks)
		local list = {}
		for key in pairs(blocks) do
			table.insert(list, tostring(key))
		end
		table.sort(list)
		data.luckyblocks = list
	end)

	-- Event names (live instances under the EventController).
	pcall(function()
		local controllers = ReplicatedStorage:FindFirstChild("Controllers")
		local eventController = controllers and controllers:FindFirstChild("EventController")
		local events = eventController and eventController:FindFirstChild("Events")
		if not events then
			return
		end
		local list = {}
		for _, ev in ipairs(events:GetChildren()) do
			table.insert(list, ev.Name)
		end
		table.sort(list)
		data.events = list
	end)

	-- Fixed enums that the game hard-codes (safe to ship as static lists).
	data.merchantCurrency = { "elf", "brotinho" }
	data.gradients = { "rainbow", "og", "yellowred", "zebra", "default", "festive", "radioactive" }
	data.serverLuck = { "1", "2", "3", "4", "5" }

	return data
end

function AdminPanelService._handleCatalogRequest(self, player: Player)
	if not Config.IsAdmin(player) then
		return nil
	end
	return {
		commands = Catalog.Commands,
		stats = Catalog.Stats,
		live = self:_buildLiveData(),
	}
end

-- ──────────────────────────────────────────────────────────────────
-- RUN (client asks the server to execute a command)
-- ──────────────────────────────────────────────────────────────────
function AdminPanelService._handleRunRequest(_self, player: Player, payload)
	if not Config.IsAdmin(player) then
		return { ok = false, message = "You are not authorised to use the admin panel." }
	end
	if type(payload) ~= "table" then
		return { ok = false, message = "Invalid request." }
	end

	local system = tostring(payload.system or "")
	local name = tostring(payload.name or "")
	local args = payload.args
	if type(args) ~= "table" then
		args = {}
	end

	local handler = Handlers.get(system, name)
	if not handler then
		return { ok = false, message = ("Unknown command: %s [%s]"):format(name, system) }
	end

	local ctx = { player = player, Executor = player }
	local ok, result = pcall(handler, ctx, args)
	if not ok then
		warn(("[AdminPanelService] %s::%s errored: %s"):format(system, name, tostring(result)))
		return { ok = false, message = ("Error running %s: %s"):format(name, tostring(result)) }
	end

	local message = (type(result) == "string" and result) or "Executed."
	-- Handlers that begin their message with ❌ signal a soft failure.
	local success = not (type(message) == "string" and message:sub(1, 3) == "❌")
	return { ok = success, message = message }
end

-- ──────────────────────────────────────────────────────────────────
-- LIFECYCLE
-- ──────────────────────────────────────────────────────────────────
function AdminPanelService.Start(self)
	if self._started then
		return
	end
	self._started = true

	self:_connectPlayers()

	self._catalogFn.OnServerInvoke = function(player)
		return self:_handleCatalogRequest(player)
	end

	self._runFn.OnServerInvoke = function(player, payload)
		return self:_handleRunRequest(player, payload)
	end

	print(
		("[AdminPanelService] Ready. %d commands catalogued (Conch: %d, Cmdr: %d). Commands run server-side."):format(
			Catalog.Stats.Total,
			Catalog.Stats.Conch,
			Catalog.Stats.Cmdr
		)
	)
end

-- The repo Loader requires the module (getting the table below), then calls
-- :Load() and :Start(). We support both that flow and a standalone require.
local service = AdminPanelService.new()

function AdminPanelService.Load(_self)
	-- Nothing heavy to preload; kept for Loader compatibility.
end

-- Auto-start shortly after require in case no external Loader drives us.
task.defer(function()
	service:Start()
end)

return service
