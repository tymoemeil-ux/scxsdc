--!nonstrict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("AdminPanelShared")
local Config = require(Shared:WaitForChild("AdminPanelConfig"))
local Remotes = require(Shared:WaitForChild("AdminPanelRemotes"))
local Catalog = require(Shared:WaitForChild("CommandCatalog"))

local Handlers = require(script.CommandHandlers)

local AdminPanelService = {}
AdminPanelService.__index = AdminPanelService

function AdminPanelService.new()
	local self = setmetatable({}, AdminPanelService)
	self._catalogFn = Remotes.GetCatalogFunction()
	self._runFn = Remotes.GetRunFunction()
	self._started = false
	return self
end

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

function AdminPanelService._buildLiveData(_self)
	local data = {}

	local playerNames = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		table.insert(playerNames, plr.Name)
	end
	table.sort(playerNames)
	data.players = playerNames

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

	pcall(function()
		local traits = require(ReplicatedStorage.Datas.Traits)
		local list = {}
		for key in pairs(traits) do
			table.insert(list, tostring(key))
		end
		table.sort(list)
		data.traits = list
	end)

	pcall(function()
		local blocks = require(ReplicatedStorage.Datas.LuckyBlocks)
		local list = {}
		for key in pairs(blocks) do
			table.insert(list, tostring(key))
		end
		table.sort(list)
		data.luckyblocks = list
	end)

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

	local success = not (type(message) == "string" and message:sub(1, 3) == "❌")
	return { ok = success, message = message }
end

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

local service = AdminPanelService.new()

function AdminPanelService.Load(_self) end

task.defer(function()
	service:Start()
end)

return service
