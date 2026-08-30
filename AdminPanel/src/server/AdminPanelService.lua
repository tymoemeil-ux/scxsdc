--!strict
--[[
	AdminPanelService
	=================
	Server-side brain of the custom Admin Panel.

	Responsibilities
	----------------
	* Marks authorised players (via AdminPanelConfig) with the `AdminPanel` attribute
	  so the client controller knows whether to enable the toggle key.
	* Serves the command catalog + live lookup data (players / animals / items ...)
	  to the client through a RemoteFunction.
	* Receives "run this command" requests and dispatches them to the correct
	  backend:
		- Conch  commands  -> Conch.execute(commandString)         (Commands folder)
		- Cmdr   commands  -> Cmdr.Dispatcher:EvaluateAndRun(...)   (CustomCommands)
	  Both backends run with elevated context on the server, and we re-check the
	  whitelist on every request so the client can never be trusted blindly.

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
local ServerScriptService = game:GetService("ServerScriptService")

-- ── Shared modules ────────────────────────────────────────────────
local Shared = ReplicatedStorage:WaitForChild("AdminPanelShared")
local Config = require(Shared:WaitForChild("AdminPanelConfig"))
local Remotes = require(Shared:WaitForChild("AdminPanelRemotes"))
local Catalog = require(Shared:WaitForChild("CommandCatalog"))

local AdminPanelService = {}
AdminPanelService.__index = AdminPanelService

export type AdminPanelService = typeof(setmetatable(
	{} :: {
		_executeEvent: RemoteEvent,
		_resultEvent: RemoteEvent,
		_catalogFn: RemoteFunction,
		_conch: any,
		_cmdr: any,
		_cooldowns: { [number]: number },
		_started: boolean,
	},
	AdminPanelService
))

local COOLDOWN_SECONDS = 0.35 -- light anti-spam per player

-- ──────────────────────────────────────────────────────────────────
-- CONSTRUCTION
-- ──────────────────────────────────────────────────────────────────
function AdminPanelService.new(): AdminPanelService
	local self = setmetatable({}, AdminPanelService)

	self._executeEvent = Remotes.GetExecuteEvent()
	self._resultEvent = Remotes.GetResultEvent()
	self._catalogFn = Remotes.GetCatalogFunction()
	self._conch = nil
	self._cmdr = nil
	self._cooldowns = {}
	self._started = false

	return self
end

-- ──────────────────────────────────────────────────────────────────
-- BACKEND RESOLUTION (lazy + safe)
-- ──────────────────────────────────────────────────────────────────
function AdminPanelService._getConch(self: AdminPanelService)
	if self._conch ~= nil then
		return self._conch
	end
	local ok, conch = pcall(function()
		return require(ReplicatedStorage.Packages.Conch)
	end)
	self._conch = (ok and conch) or false
	return self._conch
end

function AdminPanelService._getCmdr(self: AdminPanelService)
	if self._cmdr ~= nil then
		return self._cmdr
	end
	-- Prefer the global exposed by CmdrSetup.server.lua, then fall back to require.
	local cmdrService = _G.CmdrService
	if cmdrService and cmdrService.GetCmdr then
		local ok, cmdr = pcall(function()
			return cmdrService:GetCmdr()
		end)
		if ok and cmdr then
			self._cmdr = cmdr
			return cmdr
		end
	end
	local ok, cmdr = pcall(function()
		return require(ServerScriptService.Cmdr)
	end)
	self._cmdr = (ok and cmdr) or false
	return self._cmdr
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

	Players.PlayerRemoving:Connect(function(player)
		self._cooldowns[player.UserId] = nil
	end)
end

-- ──────────────────────────────────────────────────────────────────
-- COOLDOWN
-- ──────────────────────────────────────────────────────────────────
function AdminPanelService._isOnCooldown(self: AdminPanelService, player: Player): boolean
	local last = self._cooldowns[player.UserId]
	if last and (os.clock() - last) < COOLDOWN_SECONDS then
		return true
	end
	self._cooldowns[player.UserId] = os.clock()
	return false
end

-- ──────────────────────────────────────────────────────────────────
-- COMMAND STRING BUILDING
-- ──────────────────────────────────────────────────────────────────
-- Wraps an argument so it survives the console tokenizer (quotes when it has
-- spaces / is empty). Numbers and booleans pass through untouched.
local function quoteArg(value: string): string
	if value == "" then
		return '""'
	end
	if value:find("%s") or value:find('"') then
		return '"' .. value:gsub('"', '\\"') .. '"'
	end
	return value
end

local function buildCommandString(commandName: string, args: { string }): string
	local parts = { commandName }
	for _, a in ipairs(args) do
		table.insert(parts, quoteArg(a))
	end
	return table.concat(parts, " ")
end

-- ──────────────────────────────────────────────────────────────────
-- DISPATCH
-- ──────────────────────────────────────────────────────────────────
function AdminPanelService._runConch(
	self: AdminPanelService,
	executor: Player,
	commandString: string
): (boolean, string)
	local conch = self:_getConch()
	if not conch then
		return false, "Conch backend is not available on this server."
	end

	local ok, err = pcall(function()
		-- Server-side host execution: the host has super-user permissions, so
		-- every registered Conch command is runnable. Access is already gated by
		-- the whitelist check before we get here.
		conch.execute(commandString)
	end)

	if not ok then
		return false, "Conch error: " .. tostring(err)
	end
	return true, string.format("Ran (Conch): %s", commandString)
end

function AdminPanelService._runCmdr(self: AdminPanelService, executor: Player, commandString: string): (boolean, string)
	local cmdr = self:_getCmdr()
	if not cmdr or not cmdr.Dispatcher then
		return false, "Cmdr backend is not available on this server."
	end

	local ok, response = pcall(function()
		return cmdr.Dispatcher:EvaluateAndRun(commandString, executor, {
			IsHuman = false,
		})
	end)

	if not ok then
		return false, "Cmdr error: " .. tostring(response)
	end
	return true, tostring(response ~= nil and response or ("Ran (Cmdr): " .. commandString))
end

-- Finds a catalog entry by name (case-insensitive) so we know which backend to use.
local function findCommand(name: string)
	local lower = string.lower(name)
	for _, cmd in ipairs(Catalog.Commands) do
		if string.lower(cmd.name) == lower then
			return cmd
		end
		for _, alias in ipairs(cmd.aliases or {}) do
			if string.lower(alias) == lower then
				return cmd
			end
		end
	end
	return nil
end

function AdminPanelService._handleExecute(
	self: AdminPanelService,
	executor: Player,
	commandName: unknown,
	args: unknown
)
	-- ── Validate request shape ──
	if typeof(commandName) ~= "string" then
		return
	end
	if not Config.IsAdmin(executor) then
		warn(("[AdminPanelService] Non-admin %s tried to run '%s'"):format(executor.Name, tostring(commandName)))
		self._resultEvent:FireClient(executor, false, "Access denied.")
		return
	end
	if self:_isOnCooldown(executor) then
		self._resultEvent:FireClient(executor, false, "Slow down a little.")
		return
	end

	-- ── Sanitise argument list ──
	local cleanArgs: { string } = {}
	if typeof(args) == "table" then
		for _, v in ipairs(args :: { any }) do
			table.insert(cleanArgs, tostring(v))
		end
	end

	local command = findCommand(commandName)
	if not command then
		self._resultEvent:FireClient(executor, false, ("Unknown command: %s"):format(commandName))
		return
	end

	local commandString = buildCommandString(command.name, cleanArgs)

	local success: boolean, message: string
	if command.system == "Cmdr" then
		success, message = self:_runCmdr(executor, commandString)
	else
		success, message = self:_runConch(executor, commandString)
	end

	print(
		("[AdminPanelService] %s -> [%s] %s | %s"):format(
			executor.Name,
			command.system,
			commandString,
			success and "OK" or ("FAIL: " .. message)
		)
	)

	self._resultEvent:FireClient(executor, success, message)
end

-- ──────────────────────────────────────────────────────────────────
-- CATALOG (client asks for the command list + live dropdown data)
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

	self._executeEvent.OnServerEvent:Connect(function(player, commandName, args)
		self:_handleExecute(player, commandName, args)
	end)

	self._catalogFn.OnServerInvoke = function(player)
		return self:_handleCatalogRequest(player)
	end

	print(
		("[AdminPanelService] Ready. %d commands catalogued (Conch: %d, Cmdr: %d)."):format(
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
