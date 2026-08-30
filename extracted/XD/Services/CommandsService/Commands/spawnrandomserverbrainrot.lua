local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local DataStoreService = game:GetService("DataStoreService")

local Animals = require(ReplicatedStorage.Datas.Animals)
local Rarities = require(ReplicatedStorage.Datas.Rarities)
local Mutations = require(ReplicatedStorage.Datas.Mutations)
local EventMutations = require(ReplicatedStorage.Datas.EventMutations)
local AnimalService = require(ServerScriptService.Services.AnimalService)
local NotificationService = require(ServerScriptService.Services.NotificationService)

local Store = DataStoreService:GetDataStore("GlobalBrainrot_CountOnly")
local QueueStore = DataStoreService:GetDataStore("GlobalBrainrot_Queue")
local Channel = "GlobalBrainrot_CountOnly"

local Subscribed = false
local ProcessedIds = {} -- Track which spawn IDs this server has already processed

local function ColoredName(Index)
	local Animal = Animals[Index]
	if not Animal then return Index end

	local Rarity = Rarities[Animal.Rarity]
	if Rarity and Rarity.GradientPreset then
		local Tag = string.lower(Rarity.GradientPreset)
		return "<" .. Tag .. ">" .. (Animal.DisplayName or Index) .. "</" .. Tag .. ">"
	end

	if Rarity and Rarity.Color then
		return '<font color="#' .. Rarity.Color:ToHex() .. '">' .. (Animal.DisplayName or Index) .. "</font>"
	end

	return Animal.DisplayName or Index
end

local function NotifyServer(Text)
	local Sound = ReplicatedStorage.Sounds.Sfx.Success
	for _, Player in ipairs(Players:GetPlayers()) do
		NotificationService.Notify(Player, Text, 5, Sound)
	end
end

local function rollMutation(activeEvent)
	local mutParam = nil

	if activeEvent and Mutations[activeEvent] then
		local eventData = Mutations[activeEvent]
		local eventWeight = eventData.Weight or 1
		local totalWeight = eventWeight + 10

		local roll = math.random() * totalWeight
		if roll <= eventWeight then
			mutParam = activeEvent
		end
	else
		local mutationList = {}
		for mutName, mutData in pairs(Mutations) do
			if type(mutData) == "table" then
				table.insert(mutationList, {Name = mutName, Weight = mutData.Weight or 1})
			end
		end

		local normalWeight = 10
		local totalWeight = normalWeight
		for _, mut in ipairs(mutationList) do
			totalWeight = totalWeight + mut.Weight
		end

		local roll = math.random() * totalWeight
		local cumulative = 0
		for _, mut in ipairs(mutationList) do
			cumulative = cumulative + mut.Weight
			if roll <= cumulative then
				mutParam = mut.Name
				break
			end
		end
	end

	return mutParam
end

local function spawnBrainrotLocally(Brainrot, Amount, activeEvent, isRemote)
	if not Animals[Brainrot] then
		warn("[spawnrandomserverbrainrot] Invalid brainrot key:", tostring(Brainrot))
		return
	end

	for i = 1, Amount do
		local mutParam = rollMutation(activeEvent)

		local ok, err = pcall(function()
			AnimalService.spawnAnimalCustom(Animals[Brainrot], mutParam, {}, nil, nil, nil)
		end)

		if not ok then
			warn("[spawnrandomserverbrainrot] Failed to spawn animal:", err)
		end
	end

	local source = isRemote and "another server" or "your server"
	NotifyServer('<font color="#FFFFFF">Nito spawned ' .. Amount .. 'x ' .. ColoredName(Brainrot) .. ' from ' .. source .. '!</font>')
end

local function tryClaimAndSpawn(Id, Brainrot, Amount, TargetServers, ActiveEvent)
	if ProcessedIds[Id] then return end
	if not Animals[Brainrot] then return end

	local SpawnIndex = nil
	local dsOk, dsErr = pcall(function()
		Store:UpdateAsync(Id, function(State)
			if type(State) ~= "table" then
				State = { Count = 0 }
			end

			State.Count += 1
			SpawnIndex = State.Count
			return State
		end)
	end)

	if not dsOk then
		warn("[spawnrandomserverbrainrot] DataStore UpdateAsync failed:", dsErr)
	end

	ProcessedIds[Id] = true

	if not SpawnIndex then
		warn("[spawnrandomserverbrainrot] DataStore returned nil for", Id, "- spawning anyway as fallback")
		spawnBrainrotLocally(Brainrot, Amount, ActiveEvent, true)
		return
	end

	if SpawnIndex > TargetServers then
		warn("[spawnrandomserverbrainrot] Already enough servers (", SpawnIndex, "/", TargetServers, ") for", Id, "- skipping")
		return
	end

	warn("[spawnrandomserverbrainrot] Claimed slot", SpawnIndex, "/", TargetServers, "for", Id)
	spawnBrainrotLocally(Brainrot, Amount, ActiveEvent, true)
end

-- MessagingService: fast path (real-time delivery)
if not Subscribed then
	Subscribed = true

	local subOk, subErr = pcall(function()
		MessagingService:SubscribeAsync(Channel, function(Message)
			local Data = Message.Data
			if typeof(Data) ~= "table" then return end

			-- Ignore messages from this same server
			if Data.SenderJobId and Data.SenderJobId == game.JobId then
				return
			end

			local Id = Data.Id
			local Brainrot = Data.Brainrot
			local Amount = tonumber(Data.Amount) or 1
			local TargetServers = tonumber(Data.RemainingServers) or 0

			if not Id or not Brainrot then return end
			if TargetServers <= 0 then return end

			warn("[spawnrandomserverbrainrot] Received MessagingService message:", Brainrot, "TargetServers:", TargetServers)
			tryClaimAndSpawn(Id, Brainrot, Amount, TargetServers, Data.ActiveEvent)
		end)
	end)

	if not subOk then
		warn("[spawnrandomserverbrainrot] MessagingService SubscribeAsync failed:", subErr)
	end
end

-- DataStore polling: reliable fallback (checks every 10 seconds)
task.spawn(function()
	while task.wait(10) do
		local ok, queueData = pcall(function()
			return QueueStore:GetAsync("SpawnQueue")
		end)

		if not ok or type(queueData) ~= "table" then
			continue
			end

		local now = os.time()
		local updatedQueue = {}

		for _, entry in ipairs(queueData) do
			-- Clean up entries older than 5 minutes
			if now - (entry.CreatedAt or 0) > 300 then
				continue
			end

			table.insert(updatedQueue, entry)

			-- Skip if already processed by this server
			if ProcessedIds[entry.Id] then
				continue
				end

			-- Try to claim a spawn slot
				tryClaimAndSpawn(entry.Id, entry.Brainrot, entry.Amount, entry.TargetServers, entry.ActiveEvent)
		end

		-- Update queue to remove old entries
		if #updatedQueue ~= #queueData then
			pcall(function()
				QueueStore:SetAsync("SpawnQueue", updatedQueue)
			end)
		end
	end
end)

local Module = function(Conch, Config)
	Conch.register("spawnrandomserverbrainrot", {
		permissions = { Config.RequiredRole or "super-user" },

		arguments = function()
			return 
				{
					kind = "argument",
					type = "Brainrot",
					name = "Brainrot",
				},
			{
				kind = "argument",
				type = "number",
				name = "Amount",
			},
			{
				kind = "argument",
				type = "number",
				name = "Servers",
			}
		end,

		callback = function(Brainrot, Amount, Servers)
			Amount = math.clamp(tonumber(Amount) or 1, 1, 1000)
			Servers = math.clamp(tonumber(Servers) or 1, 1, 100)
			if not Animals[Brainrot] then return "invalid brainrot" end

			local activeEvent = EventMutations.GetActiveEvent()
			local spawnId = tostring(os.time()) .. "_" .. math.random(100000, 999999)

			-- Mark this spawn as processed by our own server
			ProcessedIds[spawnId] = true

			-- Spawn locally on this server (counts as server #1)
			spawnBrainrotLocally(Brainrot, Amount, activeEvent)

			-- Write spawn request to DataStore queue (reliable fallback)
			local remainingServers = Servers - 1
			if remainingServers > 0 then
				pcall(function()
					local queueOk, queueData = pcall(function()
						return QueueStore:GetAsync("SpawnQueue")
					end)

					local queue = queueOk and type(queueData) == "table" and queueData or {}

					table.insert(queue, {
						Id = spawnId,
						Brainrot = Brainrot,
						Amount = Amount,
						TargetServers = remainingServers,
						ActiveEvent = activeEvent,
						CreatedAt = os.time()
					})

					QueueStore:SetAsync("SpawnQueue", queue)
				end)

				warn("[spawnrandomserverbrainrot] Wrote to DataStore queue:", Brainrot, "TargetServers:", remainingServers)

				-- Also try MessagingService for fast delivery
				pcall(function()
					MessagingService:PublishAsync(Channel, {
						Id = spawnId,
						Brainrot = Brainrot,
						Amount = Amount,
						RemainingServers = remainingServers,
						ActiveEvent = activeEvent,
						SenderJobId = game.JobId
					})
				end)
			end

			return "spawned " .. Amount .. "x " .. (Animals[Brainrot].DisplayName or Brainrot) .. " on " .. Servers .. " server(s)"
		end,
	})
end

return Module