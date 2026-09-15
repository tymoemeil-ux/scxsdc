--!nonstrict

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
		return nil, true
	end
	local Mutations = data("Mutations")
	if Mutations and Mutations[m] then
		return m, true
	end
	return nil, false
end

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

local function notifyPlayer(player, text, duration, sound, position)
	local remote = netEvent("NotificationService/Notify")
	if remote and player then
		pcall(function()
			remote:FireClient(player, text, duration or 5, sound, position)
		end)
		return true
	end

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
