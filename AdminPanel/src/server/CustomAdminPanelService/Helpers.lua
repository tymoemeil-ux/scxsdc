--!nonstrict
--[[
	Helpers
	===============
	Hand-written, server-side re-implementations of EVERY admin command that the
	original game shipped through Conch (CommandsService/Commands) and Cmdr
	(CmdrService/Commands/CustomCommands).

	The admin panel does NOT depend on Conch or Cmdr being present or registered.
	Each handler below talks directly to the game's own services / data modules,
	reproducing the behaviour of the original command as faithfully as possible.

	Contract
	--------
		handlers[<lowercased command name>] = function(ctx, args) -> string
			ctx  = { player = Player, Executor = Player }  (both point at the caller)
			args = ordered array of already-typed arguments, in the SAME order the
			       CommandCatalog lists them for that command.
		The returned string is shown back to the admin in the panel.

	Cross-server commands
	---------------------
	Some original commands fanned out to every server via MessagingService /
	MemoryStore / the game's `_G.MessagingHub`. Those global hops are attempted
	best-effort (wrapped in pcall) but the command ALWAYS performs its effect on
	the current server so it works even when cross-server messaging is
	unavailable (e.g. Studio). This mirrors how most of the source commands were
	written (local effect first, publish second).

	Rojo location: ServerScriptService.Services.CustomAdminPanelService (child module)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local DataStoreService = game:GetService("DataStoreService")
local MessagingService = game:GetService("MessagingService")
local MarketplaceService = game:GetService("MarketplaceService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

-- ══════════════════════════════════════════════════════════════════
--  SAFE REQUIRE HELPERS
-- ══════════════════════════════════════════════════════════════════
local _svcCache = {}
local function svc(name)
	if _svcCache[name] ~= nil then
		return _svcCache[name] or nil
	end
	local ok, m = pcall(function()
		return require(ServerScriptService.Services[name])
	end)
	_svcCache[name] = ok and m or false
	return ok and m or nil
end

local function pkg(name)
	local ok, m = pcall(function()
		return require(ReplicatedStorage.Packages[name])
	end)
	return ok and m or nil
end

local function data(name)
	local ok, m = pcall(function()
		return require(ReplicatedStorage.Datas[name])
	end)
	return ok and m or nil
end

local function shared(name)
	local ok, m = pcall(function()
		return require(ReplicatedStorage.Shared[name])
	end)
	return ok and m or nil
end

-- The game's Net package exposes RemoteEvent/RemoteFunction by name.
local function netEvent(name)
	local Net = pkg("Net")
	if not Net then
		return nil
	end
	local ok, remote = pcall(function()
		return Net:RemoteEvent(name)
	end)
	return ok and remote or nil
end

local function netFunction(name)
	local Net = pkg("Net")
	if not Net then
		return nil
	end
	local ok, remote = pcall(function()
		return Net:RemoteFunction(name)
	end)
	return ok and remote or nil
end

-- ══════════════════════════════════════════════════════════════════
--  ARGUMENT / VALUE HELPERS
-- ══════════════════════════════════════════════════════════════════
local function toNumber(v, default)
	local n = tonumber(v)
	if n == nil then
		return default
	end
	return n
end

local function toBool(v)
	if type(v) == "boolean" then
		return v
	end
	if type(v) == "string" then
		local l = string.lower(v)
		return l == "true" or l == "yes" or l == "on" or l == "1"
	end
	return v and true or false
end

local function isBlank(v)
	return v == nil or v == "" or (type(v) == "string" and v:match("^%s*$") ~= nil)
end

-- Resolve a single player from a Player instance or a username / display name.
local function resolvePlayer(v)
	if typeof(v) == "Instance" and v:IsA("Player") then
		return v
	end
	if type(v) ~= "string" or v == "" then
		return nil
	end
	local needle = string.lower(v)
	for _, p in ipairs(Players:GetPlayers()) do
		if string.lower(p.Name) == needle then
			return p
		end
	end
	-- partial / display-name fallback
	for _, p in ipairs(Players:GetPlayers()) do
		if
			string.lower(p.Name):find(needle, 1, true)
			or (p.DisplayName and string.lower(p.DisplayName):find(needle, 1, true))
		then
			return p
		end
	end
	return nil
end

-- Resolve a list of players. Supports "all"/"others"/"me" and comma lists.
local function resolvePlayers(v, executor)
	local result = {}
	if typeof(v) == "Instance" and v:IsA("Player") then
		table.insert(result, v)
		return result
	end
	if type(v) == "table" then
		for _, entry in ipairs(v) do
			local p = resolvePlayer(entry)
			if p then
				table.insert(result, p)
			end
		end
		return result
	end
	if type(v) ~= "string" then
		return result
	end
	local low = string.lower(v)
	if low == "all" or low == "*" then
		for _, p in ipairs(Players:GetPlayers()) do
			table.insert(result, p)
		end
		return result
	elseif low == "others" then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= executor then
				table.insert(result, p)
			end
		end
		return result
	elseif low == "me" then
		if executor then
			table.insert(result, executor)
		end
		return result
	end
	for token in string.gmatch(v, "[^,]+") do
		local p = resolvePlayer(token:match("^%s*(.-)%s*$"))
		if p then
			table.insert(result, p)
		end
	end
	return result
end

-- Find an animal definition by data key, DisplayName or Name.
local function findAnimal(query)
	local Animals = data("Animals")
	if not Animals or query == nil then
		return nil, nil
	end
	if Animals[query] then
		return Animals[query], query
	end
	for key, def in pairs(Animals) do
		if type(def) == "table" and (def.DisplayName == query or def.Name == query) then
			return def, key
		end
	end
	-- case-insensitive fallback
	local low = string.lower(tostring(query))
	for key, def in pairs(Animals) do
		if type(def) == "table" then
			if
				string.lower(tostring(key)) == low
				or (def.DisplayName and string.lower(def.DisplayName) == low)
				or (def.Name and string.lower(def.Name) == low)
			then
				return def, key
			end
		end
	end
	return nil, nil
end

local function validMutation(m)
	if isBlank(m) or m == "Normal" or m == "None" or m == "Default" then
		return nil, true -- no mutation, but valid
	end
	local Mutations = data("Mutations")
	if Mutations and Mutations[m] then
		return m, true
	end
	return nil, false
end

-- Parse comma / space separated trait list, keeping only valid traits.
local function parseTraits(v)
	local out = {}
	if v == nil then
		return out
	end
	local Traits = data("Traits")
	local function consider(name)
		local t = tostring(name):match("^%s*(.-)%s*$")
		if t == "" then
			return
		end
		if not Traits or Traits[t] then
			table.insert(out, t)
		end
	end
	if type(v) == "table" then
		for _, t in ipairs(v) do
			consider(t)
		end
	elseif type(v) == "string" then
		if string.lower(v) == "all" and Traits then
			for name in pairs(Traits) do
				table.insert(out, name)
			end
			return out
		end
		for token in string.gmatch(v, "[^,]+") do
			consider(token)
		end
	end
	return out
end

-- Broadcast helpers built on the game's NotificationService remote.
local function notifyPlayer(player, text, duration, sound, position)
	local remote = netEvent("NotificationService/Notify")
	if remote and player then
		pcall(function()
			remote:FireClient(player, text, duration or 5, sound, position)
		end)
		return true
	end
	-- fallback to NotificationService module
	local NS = svc("NotificationService")
	if NS and NS.Notify then
		pcall(NS.Notify, player, text, duration or 5, sound)
		return true
	end
	return false
end

local function notifyAll(text, duration, sound, position)
	for _, p in ipairs(Players:GetPlayers()) do
		notifyPlayer(p, text, duration, sound, position)
	end
end

local function publish(topic, payload)
	pcall(function()
		MessagingService:PublishAsync(topic, payload)
	end)
	if _G.MessagingHub and _G.MessagingHub.Publish then
		pcall(_G.MessagingHub.Publish, topic, payload)
	end
end

local function sync()
	return pkg("Synchronizer")
end

local function channelFor(target)
	local S = sync()
	if not S then
		return nil
	end
	local ok, ch = pcall(function()
		return S:Get(target)
	end)
	return ok and ch or nil
end

return {
	svc = svc,
	pkg = pkg,
	data = data,
	shared = shared,
	netEvent = netEvent,
	netFunction = netFunction,
	toNumber = toNumber,
	toBool = toBool,
	isBlank = isBlank,
	resolvePlayer = resolvePlayer,
	resolvePlayers = resolvePlayers,
	findAnimal = findAnimal,
	validMutation = validMutation,
	parseTraits = parseTraits,
	notifyPlayer = notifyPlayer,
	notifyAll = notifyAll,
	publish = publish,
	sync = sync,
	channelFor = channelFor,
	Players = Players,
	ReplicatedStorage = ReplicatedStorage,
	ServerScriptService = ServerScriptService,
	ServerStorage = ServerStorage,
	Workspace = Workspace,
	DataStoreService = DataStoreService,
	MessagingService = MessagingService,
	MarketplaceService = MarketplaceService,
	TeleportService = TeleportService,
	HttpService = HttpService,
}
