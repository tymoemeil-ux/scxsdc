--!strict
--[[
	AdminPanelService
	=================
	Server-side brain of the custom Admin Panel.

	Why there is no server-side command dispatch here
	-------------------------------------------------
	Both command systems in this game are designed to be executed FROM THE
	CLIENT, and each does its own permission check on the server:

		* Conch — `conch.execute(str)` is a CLIENT-ONLY function (it asserts
		  `IS_CLIENT`). It replicates the command to the server internally, where
		  Conch verifies the player's roles (this game grants the `super-user`
		  role to Dev/Lead players in CommandsService).
		* Cmdr  — the client `Dispatcher:EvaluateAndRun(str, LocalPlayer)` sends
		  server commands to the server through Cmdr's RemoteFunction, where the
		  game's BeforeRun hook (CmdrService) checks authorisation.

	Running either backend from a Script throws or bypasses those checks, so the
	controller dispatches on the client. This service therefore only:

		* Marks authorised players (via AdminPanelConfig) with the `AdminPanel`
		  attribute so the controller knows whether to enable the panel.
		* Serves live dropdown data (online players / animals / mutations …) to
		  the client through a RemoteFunction, re-checking the whitelist on every
		  request so the client can never be trusted blindly.

	Loading
	-------
	Follows the repo's Service convention (see Loader.server.lua):
		local svc = require(ServerScriptService.Services.AdminPanelService)
		-- Loader will call :Load() then :Start() automatically.
	It also self-starts if required standalone.

	Rojo location: ServerScriptService.Services.AdminPanelService
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- ── Shared modules ────────────────────────────────────────────────
local Shared = ReplicatedStorage:WaitForChild("AdminPanelShared")
local Config = require(Shared:WaitForChild("AdminPanelConfig"))
local Remotes = require(Shared:WaitForChild("AdminPanelRemotes"))
local Catalog = require(Shared:WaitForChild("CommandCatalog"))

local AdminPanelService = {}
AdminPanelService.__index = AdminPanelService

export type AdminPanelService = typeof(setmetatable(
	{} :: {
		_catalogFn: RemoteFunction,
		_started: boolean,
	},
	AdminPanelService
))

-- ──────────────────────────────────────────────────────────────────
-- CONSTRUCTION
-- ──────────────────────────────────────────────────────────────────
function AdminPanelService.new(): AdminPanelService
	local self = setmetatable({}, AdminPanelService)

	self._catalogFn = Remotes.GetCatalogFunction()
	self._started = false

	return self
end

-- ──────────────────────────────────────────────────────────────────
-- ADMIN ATTRIBUTE HANDLING
-- ──────────────────────────────────────────────────────────────────
function AdminPanelService._markPlayer(self: AdminPanelService, player: Player)
	player:SetAttribute("AdminPanel", Config.IsAdmin(player))
end

function AdminPanelService._connectPlayers(self: AdminPanelService)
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
function AdminPanelService._buildLiveData(self: AdminPanelService): { [string]: { string } }
	local data: { [string]: { string } } = {}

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

	return data
end

function AdminPanelService._handleCatalogRequest(self: AdminPanelService, player: Player)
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
-- LIFECYCLE
-- ──────────────────────────────────────────────────────────────────
function AdminPanelService.Start(self: AdminPanelService)
	if self._started then
		return
	end
	self._started = true

	self:_connectPlayers()

	self._catalogFn.OnServerInvoke = function(player)
		return self:_handleCatalogRequest(player)
	end

	print(
		("[AdminPanelService] Ready. %d commands catalogued (Conch: %d, Cmdr: %d). Dispatch is client-side."):format(
			Catalog.Stats.Total,
			Catalog.Stats.Conch,
			Catalog.Stats.Cmdr
		)
	)
end

-- The repo Loader requires the module (getting the table below), then calls
-- :Load() and :Start(). We support both that flow and a standalone require.
local service = AdminPanelService.new()

function AdminPanelService.Load(_self: AdminPanelService)
	-- Nothing heavy to preload; kept for Loader compatibility.
end

-- Auto-start shortly after require in case no external Loader drives us.
task.defer(function()
	service:Start()
end)

return service
