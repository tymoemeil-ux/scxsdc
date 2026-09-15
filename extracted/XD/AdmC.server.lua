-- AdminServer.lua
-- Script normal dans ServerScriptService
-- Gère toutes les commandes du Admin GUI

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local MessagingService = game:GetService("MessagingService")
local DataStoreService = game:GetService("DataStoreService")

local AnimalService = require(ServerScriptService.Services.AnimalService)
local AnimalsData = require(ReplicatedStorage.Datas.Animals)
local MutationsData = require(ReplicatedStorage.Datas.Mutations)
local TraitsData = require(ReplicatedStorage.Datas.Traits)
local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)
local Net = require(ReplicatedStorage.Packages.Net)
local NotificationEvent = Net:RemoteEvent("NotificationService/Notify")
local NotificationService = require(ServerScriptService.Services.NotificationService)

local StealService = nil
pcall(function() StealService = require(ServerScriptService.Services.StealService) end)

local MoneyService = nil
pcall(function() MoneyService = require(ServerScriptService.Services.MoneyService) end)

local PlotService = nil
pcall(function() PlotService = require(ServerScriptService.Services.PlotService) end)

local LuckService = nil
pcall(function() LuckService = require(ServerScriptService.Services.LuckService) end)

local BanStore = DataStoreService:GetDataStore("BansV2")

local ANNOUNCE_CHANNEL   = "b82db150-528f-4042-a0b5-ad6aaf1a5c33"
local GLOBAL_SPAWN_CHANNEL = "GlobalBrainrotSpawn"
local GLOBAL_EVENT_TOPIC = "4a6b4703-251a-4564-8840-0169367d6827"
local GLOBAL_STOCK_TOPIC = "GlobalStockUpdate"

local ADMIN_IDS = {game.CreatorId, 4085959919, 4960122846}

local function isAdmin(player)
	-- En Studio Play Solo, le UserId est négatif
	if player.UserId < 0 then return true end
	for _, id in ipairs(ADMIN_IDS) do
		if player.UserId == id then return true end
	end
	return false
end

-- ============================================================
-- ADMIN FOLDER
-- ============================================================

-- Trouver ou créer le dossier AdminSystem (ne pas détruire l'existant)
local function getOrCreate(className, name, parent)
	local existing = parent:FindFirstChild(name)
	if existing then return existing end
	local inst = Instance.new(className)
	inst.Name = name
	inst.Parent = parent
	return inst
end

local AdminFolder = getOrCreate("Folder", "AdminSystem", ReplicatedStorage)
local CheckAdmin = getOrCreate("RemoteFunction", "CheckAdmin", AdminFolder)
local ExecuteCommand = getOrCreate("RemoteEvent", "ExecuteCommand", AdminFolder)
local CommandResult = getOrCreate("RemoteEvent", "CommandResult", AdminFolder)
local GetEvents = getOrCreate("RemoteFunction", "GetEvents", AdminFolder)
local GetItems = getOrCreate("RemoteFunction", "GetItems", AdminFolder)
local GetBrainrots = getOrCreate("RemoteFunction", "GetBrainrots", AdminFolder)
local GetLuckyBlocks = getOrCreate("RemoteFunction", "GetLuckyBlocks", AdminFolder)
local GetMutations = getOrCreate("RemoteFunction", "GetMutations", AdminFolder)
local GetTraits = getOrCreate("RemoteFunction", "GetTraits", AdminFolder)

CheckAdmin.OnServerInvoke = function(player)
	print("[Admin] CheckAdmin appelé par", player.Name, "- isAdmin:", isAdmin(player))
	return isAdmin(player)
end

GetEvents.OnServerInvoke = function(player)
	if not isAdmin(player) then return {} end
	local eventsFolder = ServerScriptService.Services.EventService:FindFirstChild("Events")
	if not eventsFolder then return {} end
	local list = {}
	for _, child in ipairs(eventsFolder:GetChildren()) do
		table.insert(list, child.Name)
	end
	table.sort(list)
	return list
end

GetItems.OnServerInvoke = function(player)
	if not isAdmin(player) then return {} end
	local ItemsFolder = ReplicatedStorage:FindFirstChild("Items")
	if not ItemsFolder then return {} end
	local items = {}
	for _, item in ipairs(ItemsFolder:GetChildren()) do
		if item:IsA("Tool") then table.insert(items, item.Name) end
	end
	table.sort(items)
	return items
end

GetBrainrots.OnServerInvoke = function(player)
	if not isAdmin(player) then return {} end
	local list = {}
	for name, data in pairs(AnimalsData) do
		if not data.LuckyBlock then table.insert(list, name) end
	end
	table.sort(list)
	return list
end

GetLuckyBlocks.OnServerInvoke = function(player)
	if not isAdmin(player) then return {} end
	local list = {}
	for name, data in pairs(AnimalsData) do
		if data.LuckyBlock then table.insert(list, name) end
	end
	table.sort(list)
	return list
end

GetMutations.OnServerInvoke = function(player)
	if not isAdmin(player) then return {} end
	local list = {"Normal"}
	for name in pairs(MutationsData) do table.insert(list, name) end
	table.sort(list)
	return list
end

GetTraits.OnServerInvoke = function(player)
	if not isAdmin(player) then return {} end
	local list = {}
	for name in pairs(TraitsData) do table.insert(list, name) end
	table.sort(list)
	return list
end

local GetBrainrotData = Instance.new("RemoteFunction")
GetBrainrotData.Name = "GetBrainrotData"
GetBrainrotData.Parent = AdminFolder
GetBrainrotData.OnServerInvoke = function(player)
	if not isAdmin(player) then return {} end
	-- Récupérer toutes les données brainrot par rareté
	local result = {}
	for name, data in pairs(AnimalsData) do
		if not data.LuckyBlock then
			local rarity = data.Rarity or "Common"
			if not result[rarity] then result[rarity] = {} end
			-- Compter les brainrots existants dans les bases des joueurs
			local counts = {}
			for _, p in ipairs(Players:GetPlayers()) do
				local ok, ch = pcall(function() return Synchronizer:Get(p) end)
				if ok and ch then
					local pods = ch:Get("AnimalPodiums") or {}
					for _, pod in pairs(pods) do
						if type(pod) == "table" and pod.Index == name then
							local mut = pod.Mutation or "Normal"
							counts[mut] = (counts[mut] or 0) + 1
						end
					end
				end
			end
			table.insert(result[rarity], {
				name = name,
				displayName = data.DisplayName or name,
				counts = counts,
			})
		end
	end
	-- Trier chaque rareté
	for rarity, list in pairs(result) do
		table.sort(list, function(a, b) return a.name < b.name end)
	end
	return result
end

-- ============================================================
-- MESSAGING SUBSCRIPTIONS
-- ============================================================

MessagingService:SubscribeAsync(ANNOUNCE_CHANNEL, function(message)
	local data = message.Data
	if not data or not data.Text then return end
	local avatarUrl = nil
	if data.UserId then
		local ok, thumb = pcall(function()
			return Players:GetUserThumbnailAsync(data.UserId, Enum.ThumbnailType.AvatarThumbnail, Enum.ThumbnailSize.Size420x420)
		end)
		if ok then avatarUrl = thumb end
	end
	for _, p in ipairs(Players:GetPlayers()) do
		NotificationEvent:FireClient(p, data.Text, 5, nil, "Top", avatarUrl)
	end
end)

MessagingService:SubscribeAsync(GLOBAL_SPAWN_CHANNEL, function(message)
	local data = message.Data
	if typeof(data) ~= "table" then return end
	local brainrot = data.brainrot
	local amount = math.clamp(tonumber(data.amount) or 1, 1, 1000)
	if not brainrot or not AnimalsData[brainrot] then return end
	local mutParam = (data.mutation and data.mutation ~= "None" and data.mutation ~= "Normal") and data.mutation or nil
	local parsedTraits = {}
	if data.traits and type(data.traits) == "table" then
		for _, t in ipairs(data.traits) do
			if type(t) == "string" and TraitsData[t] then table.insert(parsedTraits, t) end
		end
	end
	for i = 1, amount do
		pcall(function()
			AnimalService.spawnAnimalCustom(AnimalsData[brainrot], mutParam, parsedTraits, nil, nil, nil)
		end)
	end
end)

MessagingService:SubscribeAsync(GLOBAL_EVENT_TOPIC, function(message)
	local data = message.Data
	if typeof(data) ~= "table" then return end
	local svc = require(ServerScriptService.Services.EventService)
	if not svc then return end
	if data.Cancel then
		if data.Event then svc:CancelEvent(data.Event) else svc:CancelAllEvents() end
		return
	end
	if data.Event then svc:ExecuteEvent(data.Event, data.Duration) end
end)

MessagingService:SubscribeAsync("GlobalFuseReveal", function(message)
	local data = message.Data
	if not data or not data.Reveal or data.FromServer == game.JobId then return end
	for _, p in ipairs(Players:GetPlayers()) do
		pcall(function()
			local Data = Synchronizer:Get(p)
			if not Data then return end
			local FuseMachine = Data:Get("FuseMachine")
			if not FuseMachine or not FuseMachine.StartTime or FuseMachine.StartTime == 0 then return end
			Data:Set("FuseMachine.FinishTime", workspace:GetServerTimeNow())
			NotificationEvent:FireClient(p, "Abderr skipped your <font color='#FFD13B'>fuse timer</font>!", 5)
		end)
	end
end)

-- Steal Protection hook
if StealService then
	local OriginalStartSteal = StealService.StartSteal
	StealService.StartSteal = function(self, player, victimPlotUID, podiumIndex)
		local victimPlotChannel = Synchronizer:Get(victimPlotUID)
		if victimPlotChannel then
			local victimPlayer = victimPlotChannel:Get("Owner")
			if victimPlayer and victimPlayer:GetAttribute("StealProtection") == true then
				NotificationService.Error(player, "You can't steal from this user!")
				return
			end
		end
		return OriginalStartSteal(self, player, victimPlotUID, podiumIndex)
	end
end

-- Force speed state
local forcedSpeeds = {}
local speedLoops = {}
Players.PlayerRemoving:Connect(function(p)
	forcedSpeeds[p] = nil
	speedLoops[p] = nil
end)

-- Hit protection helpers
local function protectChar(character)
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			part:SetAttribute("OriginalCanTouch", part.CanTouch)
			part.CanTouch = false
		end
	end
	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:SetAttribute("OriginalMaxHealth", hum.MaxHealth)
		hum.MaxHealth = math.huge
		hum.Health = math.huge
	end
end

local function unprotectChar(character)
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			local orig = part:GetAttribute("OriginalCanTouch")
			if orig ~= nil then part.CanTouch = orig; part:SetAttribute("OriginalCanTouch", nil) end
		end
	end
	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum then
		local origH = hum:GetAttribute("OriginalMaxHealth")
		if origH then hum.MaxHealth = origH; hum.Health = origH; hum:SetAttribute("OriginalMaxHealth", nil) end
	end
end

local hitProtected = {}

local function parseTime(input)
	local total = 0
	local m = string.match(tostring(input), "(%d+)m")
	local s = string.match(tostring(input), "(%d+)s")
	if m then total += tonumber(m) * 60 end
	if s then total += tonumber(s) end
	if total == 0 then local raw = tonumber(input); if raw then total = math.floor(raw) end end
	return total
end

-- ============================================================
-- COMMAND HANDLER
-- ============================================================

local function reply(player, success, msg)
	CommandResult:FireClient(player, success, msg or "Done")
end

-- ExecuteCommand handler RE-ENABLED (AdminPanelService does not handle these commands)
ExecuteCommand.OnServerEvent:Connect(function(player, command, args)
	if not isAdmin(player) then return end
	-- AdminLogger: log direct
	task.spawn(function()
		local ok, logger = pcall(require, game:GetService('ServerScriptService').Services.AdminLogger)
		if ok and logger and logger.LogAdmC then
			logger.LogAdmC(player, command, args or {})
		end
	end)
	args = args or {}

	-- ─── BRAINROTS ────────────────────────────────────────────

	if command == "addbrainrot" then
		local target = Players:FindFirstChild(args.player or "")
		if not target or not AnimalsData[args.brainrot] then reply(player, false); return end
		local mutation = (args.mutation and args.mutation ~= "" and args.mutation ~= "Normal") and args.mutation or nil
		pcall(function()
			for i = 1, (args.amount or 1) do
				AnimalService.spawnAnimalInBase(target, args.brainrot, mutation, args.traits)
			end
		end)
		reply(player, true, "Brainrot added to {player}")

	elseif command == "spawnbrainrot" then
		if not AnimalsData[args.brainrot] then reply(player, false); return end
		local mutParam = (args.mutation and args.mutation ~= "" and args.mutation ~= "Normal") and args.mutation or nil
		local validTraits = {}
		if args.traits then for _, t in ipairs(args.traits) do if TraitsData[t] then table.insert(validTraits, t) end end end
		pcall(function()
			for i = 1, math.clamp(args.amount or 1, 1, 1000) do
				AnimalService.spawnAnimalCustom(AnimalsData[args.brainrot], mutParam, validTraits, nil, nil, nil)
				task.wait(0.05)
			end
		end)
		reply(player, true, "Brainrot spawned")

	elseif command == "spawnglobalbrainrot" then
		if not AnimalsData[args.brainrot] then reply(player, false); return end
		pcall(function()
			MessagingService:PublishAsync(GLOBAL_SPAWN_CHANNEL, {
				brainrot = args.brainrot, amount = args.amount or 1,
				mutation = args.mutation, traits = args.traits,
			})
		end)
		reply(player, true, "Global brainrot spawned")

	elseif command == "addluckyblock" then
		local target = Players:FindFirstChild(args.player or "")
		if not target or not AnimalsData[args.brainrot] then reply(player, false); return end
		local mutation = (args.mutation and args.mutation ~= "" and args.mutation ~= "Normal") and args.mutation or nil
		pcall(function()
			for i = 1, (args.amount or 1) do
				AnimalService.spawnAnimalInBase(target, args.brainrot, mutation, nil)
			end
		end)
		reply(player, true, "Lucky block given to {player}")

	elseif command == "spawnluckyblock" then
		if not AnimalsData[args.brainrot] then reply(player, false); return end
		local mutParam = (args.mutation and args.mutation ~= "" and args.mutation ~= "Normal") and args.mutation or nil
		pcall(function()
			for i = 1, math.clamp(args.amount or 1, 1, 1000) do
				AnimalService.spawnAnimalCustom(AnimalsData[args.brainrot], mutParam, {}, nil, nil, nil)
				task.wait(0.05)
			end
		end)
		reply(player, true, "Lucky block spawned")

	elseif command == "spawngloballuckyblock" then
		if not AnimalsData[args.brainrot] then reply(player, false); return end
		pcall(function()
			MessagingService:PublishAsync("SpawnGlobalLuckyBlock", {
				blockName = args.brainrot, amount = args.amount or 1, mutation = args.mutation,
			})
		end)
		reply(player, true, "Global lucky block spawned")

	elseif command == "spawnbrainrotalltraits" then
		if not AnimalsData[args.brainrot] then reply(player, false); return end
		local mutParam = (args.mutation and args.mutation ~= "" and args.mutation ~= "Normal") and args.mutation or nil
		local allTraits = {}
		for traitName in pairs(TraitsData) do table.insert(allTraits, traitName) end
		pcall(function()
			for i = 1, math.clamp(args.amount or 1, 1, 100) do
				AnimalService.spawnAnimalCustom(AnimalsData[args.brainrot], mutParam, allTraits, nil, nil, nil)
				task.wait(0.05)
			end
		end)
		reply(player, true, "Brainrot spawned with all traits")

	elseif command == "randomsecret" then
		local secrets = {}
		for name, data in pairs(AnimalsData) do
			if data.Rarity == "Secret" then table.insert(secrets, name) end
		end
		if #secrets == 0 then reply(player, false); return end
		pcall(function()
			AnimalService.spawnAnimalCustom(AnimalsData[secrets[math.random(#secrets)]], nil, nil, nil)
		end)
		reply(player, true, "Random secret spawned")

	elseif command == "randomspooky" then
		local LIST = {
			{ Name = "Vampira Cappucina", Chance = 50 }, { Name = "Zombie Tralala", Chance = 20 },
			{ Name = "Frankentteo", Chance = 10 }, { Name = "La Vacca Jacko Linterino", Chance = 6 },
			{ Name = "Trickolino", Chance = 5.5 }, { Name = "Telemorte", Chance = 5 },
			{ Name = "Los Spooky Combinasionas", Chance = 2.5 }, { Name = "La Casa Boo", Chance = 1 },
		}
		local total = 0; for _, v in ipairs(LIST) do total += v.Chance end
		local roll = math.random() * total; local acc = 0; local chosen = LIST[1].Name
		for _, v in ipairs(LIST) do acc += v.Chance; if roll <= acc then chosen = v.Name; break end end
		pcall(function() AnimalService.spawnAnimalCustom(AnimalsData[chosen], nil, nil, nil) end)
		reply(player, true, "Random spooky spawned")

	elseif command == "randomLimitedBrainrotGlobal" then
		local LIST = {
			{ Name = "Sammyni Spyderini", Chance = 90 },
			{ Name = "Bacuru and Egguru", Chance = 8 },
			{ Name = "Tictac Sahur", Chance = 2 },
		}
		local total = 0; for _, v in ipairs(LIST) do total += v.Chance end
		local roll = math.random() * total; local acc = 0; local chosen = LIST[1].Name
		for _, v in ipairs(LIST) do acc += v.Chance; if roll <= acc then chosen = v.Name; break end end
		pcall(function() MessagingService:PublishAsync(GLOBAL_SPAWN_CHANNEL, { brainrot = chosen, amount = 1 }) end)
		reply(player, true, "Random limited spawned globally")

	elseif command == "spawnrandomserverbrainrot" then
		if not AnimalsData[args.brainrot] then reply(player, false); return end
		local Store = DataStoreService:GetDataStore("GlobalBrainrot_CountOnly")
		local Id = tostring(os.time()) .. "_" .. math.random(100000, 999999)
		pcall(function()
			Store:UpdateAsync(Id, function(s) return s or { Count = 0 } end)
			MessagingService:PublishAsync("GlobalBrainrot_CountOnly", {
				Id = Id, Brainrot = args.brainrot, Amount = args.amount or 1,
			})
		end)
		reply(player, true, "Random brainrot spawned on all servers")

	elseif command == "brainrotgrab" then
		local target = Players:FindFirstChild(args.player or "")
		if not target or not AnimalsData[args.brainrot] then reply(player, false); return end
		pcall(function() AnimalService.spawnAnimalInBase(target, args.brainrot, nil, nil) end)
		reply(player, true, "Brainrot grabbed for {player}")

		-- ─── EVENTS ────────────────────────────────────────────────

	elseif command == "executeevent" then
		if not args.event or args.event == "" then reply(player, false); return end
		local svc = require(ServerScriptService.Services.EventService)
		pcall(function() svc:ExecuteEvent(args.event, args.duration) end)
		reply(player, true, "Event started")

	elseif command == "executeglobalevent" then
		if not args.event or args.event == "" then reply(player, false); return end
		pcall(function()
			MessagingService:PublishAsync(GLOBAL_EVENT_TOPIC, { Event = args.event, Duration = args.duration })
		end)
		reply(player, true, "Global event started")

	elseif command == "cancelevent" then
		if not args.event or args.event == "" then reply(player, false); return end
		local svc = require(ServerScriptService.Services.EventService)
		pcall(function() svc:CancelEvent(args.event) end)
		reply(player, true, "Event cancelled")

	elseif command == "cancelglobalevent" then
		pcall(function()
			MessagingService:PublishAsync(GLOBAL_EVENT_TOPIC, { Cancel = true, Event = args.event })
		end)
		reply(player, true, "Global event cancelled")

	elseif command == "globalfusereveal" then
		for _, p in ipairs(Players:GetPlayers()) do
			pcall(function()
				local Data = Synchronizer:Get(p)
				if not Data then return end
				local FuseMachine = Data:Get("FuseMachine")
				if not FuseMachine or not FuseMachine.StartTime or FuseMachine.StartTime == 0 then return end
				Data:Set("FuseMachine.FinishTime", workspace:GetServerTimeNow())
				NotificationEvent:FireClient(p, "Abderr skipped your <font color='#FFD13B'>fuse timer</font>!", 5)
			end)
		end
		pcall(function() MessagingService:PublishAsync("GlobalFuseReveal", { FromServer = game.JobId, Reveal = true }) end)
		reply(player, true, "Fuse timers revealed globally")

		-- ─── JOUEURS ───────────────────────────────────────────────

	elseif command == "kick" then
		local target = Players:FindFirstChild(args.player or "")
		if not target then reply(player, false); return end
		target:Kick("Kicked by admin.")
		reply(player, true, "{player} kicked")

	elseif command == "ban" then
		if not args.player or not args.reason then reply(player, false); return end
		local userId
		local ok = pcall(function() userId = Players:GetUserIdFromNameAsync(args.player) end)
		if not ok or not userId then reply(player, false); return end
		pcall(function() BanStore:SetAsync(userId, { Reason = args.reason, Time = os.time() }) end)
		local onlinePlayer = Players:GetPlayerByUserId(userId)
		if onlinePlayer then onlinePlayer:Kick("Banned: " .. args.reason) end
		reply(player, true, "{player} banned")

	elseif command == "unban" then
		if not args.player then reply(player, false); return end
		local userId
		local ok = pcall(function() userId = Players:GetUserIdFromNameAsync(args.player) end)
		if not ok or not userId then reply(player, false); return end
		pcall(function() BanStore:RemoveAsync(userId) end)
		reply(player, true, "{player} unbanned")

	elseif command == "setmoney" then
		local target = Players:FindFirstChild(args.player or "")
		if not target then reply(player, false); return end
		MoneyService:Set(target, args.amount or 0)
		reply(player, true, "Money set for {player}")

	elseif command == "setrebirth" then
		local target = Players:FindFirstChild(args.player or "")
		if not target then reply(player, false); return end
		local amount = args.rebirth or 0
		local RebirthData = require(ReplicatedStorage.Datas.Rebirth)
		local BasesData = require(ReplicatedStorage.Datas.Bases)
		local rebirthInfo = RebirthData[amount]
		if not rebirthInfo then reply(player, false); return end
		local ch
		for i = 1, 20 do ch = Synchronizer:Get(target); if ch then break end; task.wait(0.1) end
		if not ch then reply(player, false); return end
		ch:Set("Rebirth", amount)
		if amount == 0 then
			MoneyService:Set(target, 100)
			local pods = {}; for i = 1, 10 do pods[i] = "Empty" end
			ch:Set("AnimalPodiums", pods)
		elseif rebirthInfo.Rewards and rebirthInfo.Rewards.Cash then
			MoneyService:Set(target, rebirthInfo.Rewards.Cash)
		end
		local baseInfo = BasesData[amount]
		if baseInfo and baseInfo.Model then
			pcall(function() PlotService.replacePlot(target, baseInfo.Model:Clone()) end)
		end
		reply(player, true, "Rebirth set for {player}")

	elseif command == "setname" then
		local target = Players:FindFirstChild(args.player or "")
		if not target or not args.name then reply(player, false); return end
		local char = target.Character
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.DisplayName = args.name
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
			end
		end
		reply(player, true, "Name changed for {player}")

	elseif command == "addspins" then
		local target = Players:FindFirstChild(args.player or "")
		if not target then reply(player, false); return end
		local ch = Synchronizer:Get(target)
		if not ch then reply(player, false); return end
		ch:Increase("DivineSpinWheel.Spins", args.spins or 1)
		reply(player, true, "Spins added to {player}")

	elseif command == "addluck" then
		local index = args.luck or 1
		local EndTime = LuckService:GetEndTime()
		EndTime = (EndTime ~= 0) and (EndTime + 900) or (workspace:GetServerTimeNow() + 900)
		LuckService:StartLuck(index, EndTime)
		local text = index == 1
			and 'Abderr activated <font color="#79DD2F">2x Luck</font>!'
			or 'Abderr activated <font color="#F8DB14">4x Luck</font>!'
		for _, p in ipairs(Players:GetPlayers()) do
			NotificationService.Notify(p, text, 5, "Sounds.Sfx.Success")
		end
		reply(player, true, "Luck activated")

	elseif command == "endluck" then
		LuckService:StartLuck(0, 0)
		reply(player, true, "Luck ended")

	elseif command == "forcespeed" then
		local target = Players:FindFirstChild(args.player or "")
		if not target then reply(player, false); return end
		local speed = args.speed or 0
		if speed == 0 then
			speedLoops[target] = nil; forcedSpeeds[target] = nil
			target:SetAttribute("IgnoredByAntiCheat", nil)
			local char = target.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then hum.WalkSpeed = 35 end
		else
			forcedSpeeds[target] = speed
			target:SetAttribute("IgnoredByAntiCheat", true)
			if not speedLoops[target] then
				speedLoops[target] = true
				task.spawn(function()
					while speedLoops[target] and target.Parent do
						local char = target.Character
						local hum = char and char:FindFirstChildOfClass("Humanoid")
						if hum then hum.WalkSpeed = forcedSpeeds[target] end
						task.wait(0.1)
					end
					target:SetAttribute("IgnoredByAntiCheat", nil)
					speedLoops[target] = nil; forcedSpeeds[target] = nil
				end)
			end
		end
		reply(player, true, "Speed forced for {player}")

	elseif command == "hitprotection" then
		local target = Players:FindFirstChild(args.player or "")
		if not target then reply(player, false); return end
		if args.state == "On" then
			hitProtected[target] = true
			if target.Character then protectChar(target.Character) end
			target.CharacterAdded:Connect(function(char)
				task.wait()
				if hitProtected[target] then protectChar(char) end
			end)
		else
			hitProtected[target] = nil
			if target.Character then unprotectChar(target.Character) end
		end
		reply(player, true, "Hit protection updated for {player}")

	elseif command == "stealprotection" then
		local target = Players:FindFirstChild(args.player or "")
		if not target then reply(player, false); return end
		target:SetAttribute("StealProtection", args.state == "On")
		reply(player, true, "Steal protection updated for {player}")

	elseif command == "resetdata" then
		local target = Players:FindFirstChild(args.player or "")
		if not target then reply(player, false); return end
		local DataService = require(ServerScriptService.Services.DataService)
		DataService:ResetData(target)
		reply(player, true, "Data reset for {player}")

	elseif command == "wipeself" then
		local DataService = require(ServerScriptService.Services.DataService)
		DataService:ResetData(player)
		reply(player, true, "Your data has been wiped")

	elseif command == "giveitem" then
		local target = Players:FindFirstChild(args.player or "")
		if not target then reply(player, false); return end
		local ItemsFolder = ReplicatedStorage:FindFirstChild("Items")
		if not ItemsFolder then reply(player, false); return end
		local BlockedTools = { ["Flying Carpet"] = true, ["Witch's Broom"] = true }
		local tool = ItemsFolder:FindFirstChild(args.item or "")
		if not tool or not tool:IsA("Tool") then reply(player, false); return end
		local backpack = target:FindFirstChild("Backpack")
		local character = target.Character
		if (backpack and backpack:FindFirstChild(args.item)) or (character and character:FindFirstChild(args.item)) then
			reply(player, false); return
		end
		local toolClone = tool:Clone()
		toolClone.Parent = backpack or target:WaitForChild("Backpack")
		for _, obj in ipairs(toolClone:GetDescendants()) do
			if obj:IsA("Script") or obj:IsA("LocalScript") then
				obj.Disabled = (obj.Name == "RemovalMonitor" and BlockedTools[toolClone.Name]) and true or false
			end
		end
		reply(player, true, "Item given to {player}")

	elseif command == "removeitem" then
		local target = Players:FindFirstChild(args.player or "")
		if not target then reply(player, false); return end
		local removed = false
		local backpack = target:FindFirstChild("Backpack")
		if backpack then
			local tool = backpack:FindFirstChild(args.item or "")
			if tool and tool:IsA("Tool") then tool:Destroy(); removed = true end
		end
		if not removed and target.Character then
			local tool = target.Character:FindFirstChild(args.item or "")
			if tool and tool:IsA("Tool") then tool:Destroy(); removed = true end
		end
		reply(player, removed)

	elseif command == "forceluckybrainrot" then
		local target = Players:FindFirstChild(args.player or "")
		if not target or not AnimalsData[args.brainrot] then reply(player, false); return end
		local ch = Synchronizer:Get(target)
		if not ch then reply(player, false); return end
		ch:Set("ForcedLuckyAnimal", args.brainrot)
		reply(player, true, "Lucky brainrot forced for {player}")

	elseif command == "forcefuse" then
		local target = Players:FindFirstChild(args.player or "")
		if not target or not AnimalsData[args.brainrot] then reply(player, false); return end
		local ch = Synchronizer:Get(target)
		if not ch then reply(player, false); return end
		local mutation = (args.mutation and args.mutation ~= "" and args.mutation ~= "Normal") and args.mutation or nil
		ch:Set("FuseMachine.ForcedBrainrot", { Animal = args.brainrot, Mutation = mutation, Traits = args.traits })
		reply(player, true, "Fusion forced for {player}")

	elseif command == "unlockindex" then
		local target = Players:FindFirstChild(args.player or "")
		if not target then reply(player, false); return end
		local ch
		for i = 1, 20 do ch = Synchronizer:Get(target); if ch then break end; task.wait(0.1) end
		if not ch then reply(player, false); return end
		local Animals = require(ReplicatedStorage.Datas.Animals)
		local ok, IndexData = pcall(function() return require(ReplicatedStorage.Datas.Index) end)
		local index = ch:Get("Index") or {}
		local mutationId = (args.mutation and args.mutation ~= "") and args.mutation or "Default"
		if ok and IndexData then
			local mutationData = IndexData[mutationId]
			local structuredIndex = mutationData and mutationData.Index
			if structuredIndex then
				for animalId in pairs(structuredIndex) do
					index[animalId] = index[animalId] or {}
					if mutationData.CustomIndex then index[animalId][mutationData.CustomIndex.Name] = true
					elseif not mutationData.IsMutation then index[animalId]["Default"] = true
					else index[animalId][mutationId] = true end
				end
			else
				for animalId in pairs(Animals) do
					index[animalId] = index[animalId] or {}
					index[animalId][mutationId] = true
				end
			end
		else
			for animalId in pairs(Animals) do
				index[animalId] = index[animalId] or {}
				index[animalId][mutationId] = true
			end
		end
		ch:Set("Index", index)
		reply(player, true, "Index unlocked for {player}")

	elseif command == "setbaseskin" then
		local target = Players:FindFirstChild(args.player or "")
		if not target or not args.skin then reply(player, false); return end
		local ch
		for i = 1, 20 do ch = Synchronizer:Get(target); if ch then break end; task.wait(0.1) end
		if not ch then reply(player, false); return end
		local Animals = require(ReplicatedStorage.Datas.Animals)
		local index = ch:Get("Index") or {}
		for animalName in pairs(Animals) do
			index[animalName] = index[animalName] or {}
			index[animalName][args.skin] = true
		end
		ch:Set("Index", index)
		local unlockedBases = ch:Get("UnlockedBaseSkins") or {}
		unlockedBases[args.skin] = true
		ch:Set("UnlockedBaseSkins", unlockedBases)
		local settings = ch:Get("Settings") or {}
		settings["Base Skin"] = args.skin
		ch:Set("Settings", settings)
		reply(player, true, "Base skin set for {player}")

	elseif command == "baseposition" then
		local target = Players:FindFirstChild(args.player or "")
		if not target then reply(player, false); return end
		local position = args.position or 1
		local playerPlot = PlotService.getPlot(target)
		if not playerPlot then reply(player, false); return end
		local targetPlot
		for _, plot in ipairs(workspace.Plots:GetChildren()) do
			if plot:GetAttribute("Order") == position then targetPlot = plot; break end
		end
		if not targetPlot or targetPlot == playerPlot then reply(player, false); return end
		for _, p in ipairs(Players:GetPlayers()) do
			if PlotService.getPlot(p) == targetPlot then reply(player, false); return end
		end
		local cfA = playerPlot:GetPivot(); local cfB = targetPlot:GetPivot()
		playerPlot:PivotTo(cfB); targetPlot:PivotTo(cfA)
		local orderA = playerPlot:GetAttribute("Order"); local orderB = targetPlot:GetAttribute("Order")
		playerPlot:SetAttribute("Order", orderB); targetPlot:SetAttribute("Order", orderA)
		reply(player, true, "Base position changed for {player}")

	elseif command == "clearbase" then
		local ch = Synchronizer:Get(player)
		if not ch then reply(player, false); return end
		local AnimalPodiums = ch:Get("AnimalPodiums") or {}
		for idx, data in pairs(AnimalPodiums) do
			if type(data) == "table" and data.Index then AnimalPodiums[idx] = "Empty" end
		end
		ch:Set("AnimalPodiums", AnimalPodiums)
		ch:Set("AnimalAddedOrRemoved", true)
		reply(player, true, "Base cleared")

	elseif command == "NukeBase" then
		local target = Players:FindFirstChild(args.player or "")
		if not target then reply(player, false); return end
		local plot = PlotService.getPlot(target)
		if not plot then reply(player, false); return end
		if args.explode == false then
			local data = Synchronizer:Get(target)
			if not data then reply(player, false); return end
			local rebirthLevel = data:Get("Rebirth") or 0
			local basesData = require(ReplicatedStorage.Datas.Bases)
			local baseTemplate = basesData[rebirthLevel] and basesData[rebirthLevel].Model
			if baseTemplate then pcall(function() PlotService.replacePlot(target, baseTemplate:Clone()) end) end
		else
			local Debris = game:GetService("Debris")
			local debrisFolder = workspace:FindFirstChild("Debris_" .. target.Name)
			if debrisFolder then debrisFolder:ClearAllChildren()
			else
				debrisFolder = Instance.new("Folder")
				debrisFolder.Name = "Debris_" .. target.Name
				debrisFolder.Parent = workspace
			end
			local parts = {}
			for _, obj in ipairs(plot:GetDescendants()) do
				if obj:IsA("BasePart") then table.insert(parts, obj) end
			end
			for _, obj in ipairs(parts) do
				if obj and obj.Parent and obj:IsDescendantOf(plot) then
					local clone = obj:Clone()
					clone:BreakJoints(); clone.Parent = debrisFolder
					clone.Anchored = false; clone.CanCollide = true
					local force = Instance.new("BodyVelocity")
					force.Velocity = Vector3.new(math.random(-40,40), math.random(30,70), math.random(-40,40))
					force.MaxForce = Vector3.new(1e5,1e5,1e5)
					force.Parent = clone; Debris:AddItem(force, 0.2)
					obj:Destroy()
				end
			end
			plot:Destroy()
		end
		reply(player, true, "Base nuked for {player}")

		-- ─── ANNONCES ──────────────────────────────────────────────

	elseif command == "announce" then
		if not args.text or args.text == "" then reply(player, false); return end
		local message = string.format('<font color="#00FF41">【%s】</font> %s', player.Name, args.text)
		for _, p in ipairs(Players:GetPlayers()) do
			NotificationEvent:FireClient(p, message, 5, nil, "Top")
		end
		reply(player, true, "Announcement sent")

	elseif command == "globalannounce" then
		if not args.text or args.text == "" then reply(player, false); return end
		pcall(function() MessagingService:PublishAsync(ANNOUNCE_CHANNEL, { Text = args.text, UserId = player.UserId }) end)
		reply(player, true, "Global announcement sent")

	elseif command == "rainbowannounce" then
		if not args.text or args.text == "" then reply(player, false); return end
		local gradientText = string.format("<rainbow>%s</rainbow>", args.text)
		pcall(function() MessagingService:PublishAsync("b82db150-528f-4042-a0b5-ad6aaf1a5c333", { Text = args.text }) end)
		for _, p in ipairs(Players:GetPlayers()) do
			NotificationEvent:FireClient(p, gradientText, 5, nil, "Top")
		end
		reply(player, true, "Rainbow announcement sent")

	elseif command == "playerannounce" then
		local target = Players:FindFirstChild(args.player or "")
		if not target or not args.text or args.text == "" then reply(player, false); return end
		NotificationService.Notify(target, args.text, 5, nil, "Top")
		reply(player, true, "Announcement sent to {player}")

	elseif command == "startupdate" then
		if not args.time or args.time == "" then reply(player, false); return end
		local seconds = parseTime(args.time)
		if seconds <= 0 then reply(player, false); return end
		pcall(function() MessagingService:PublishAsync("GLOBAL_UPDATE_COUNTDOWN", seconds) end)
		reply(player, true, "Update countdown started")

	elseif command == "stopupdate" then
		if _G.UpdateCountdownActive then
			_G.UpdateCountdownActive = false
			local ok, GlobalCountdownService = pcall(function()
				return require(ServerScriptService.Services.GlobalCountdownService)
			end)
			if ok then
				GlobalCountdownService.NotifyAll("", 0, nil, "Top", "UpdateIn", true)
				GlobalCountdownService.NotifyAll("", 0, nil, "Top", "UpdateTime", true)
				GlobalCountdownService.NotifyAll("", 0, nil, "Top", "UpdateNow", true)
			end
		end
		reply(player, true, "Update countdown stopped")

	elseif command == "starttacotueday" then
		if not args.time or args.time == "" then reply(player, false); return end
		local seconds = parseTime(args.time)
		if seconds <= 0 then reply(player, false); return end
		local ok, GlobalCountdownService = pcall(function()
			return require(ServerScriptService.Services.GlobalCountdownService)
		end)
		if not ok then reply(player, false); return end
		local LABEL = '<font size="100" color="#FFD700"><b><stroke thickness="3" transparency="0">TACO TUESDAY IN</stroke></b></font>'
		local function buildTime(r)
			local fm = math.floor(r/60); local fs = r%60
			local t = fm>0 and fs>0 and string.format("%dm %ds",fm,fs) or fm>0 and string.format("%dm",fm) or string.format("%ds",fs)
			return string.format('<font size="100" color="#FFFFFF"><b><stroke thickness="3" transparency="0">%s</stroke></b></font>', t)
		end
		if _G.UpdateCountdownActive then _G.UpdateCountdownActive = false; task.wait(0.1) end
		_G.UpdateCountdownActive = true
		task.spawn(function()
			local remaining = seconds
			GlobalCountdownService.NotifyAll(LABEL, 99999, nil, "Top", "UpdateIn", false)
			GlobalCountdownService.NotifyAll(buildTime(remaining), 99999, nil, "Top", "UpdateTime", false)
			while remaining > 0 and _G.UpdateCountdownActive do
				task.wait(1); remaining -= 1
				if not _G.UpdateCountdownActive then break end
				GlobalCountdownService.NotifyAll(buildTime(remaining), 99999, nil, "Top", "UpdateTime", false)
			end
			if not _G.UpdateCountdownActive then return end
			GlobalCountdownService.NotifyAll("", 0, nil, "Top", "UpdateIn", true)
			GlobalCountdownService.NotifyAll("", 0, nil, "Top", "UpdateTime", true)
			GlobalCountdownService.NotifyAll('<font size="100"><b><rainbow>TACO TUESDAY NOW</rainbow></b></font>', 5, nil, "Top", "UpdateNow", false)
			_G.UpdateCountdownActive = nil
		end)
		reply(player, true, "Taco Tuesday countdown started")

	elseif command == "startpoll" then
		if not args.question or not args.option1 or not args.option2 then reply(player, false); return end
		local ok, PollService = pcall(function() return require(ServerScriptService.Services.PollService) end)
		if not ok then reply(player, false); return end
		pcall(function()
			PollService.startGlobalPoll({
				question = args.question, option1 = args.option1, option2 = args.option2,
				duration = args.duration or 30, allowSwitch = true,
			})
		end)
		reply(player, true, "Poll started")

	elseif command == "endpoll" then
		local ok, PollService = pcall(function() return require(ServerScriptService.Services.PollService) end)
		if ok then pcall(function() PollService.endGlobalPoll() end) end
		reply(player, true, "Poll ended")

		-- ─── MORPHS ────────────────────────────────────────────────

	elseif command == "morphbrainrot" then
		local target = Players:FindFirstChild(args.player or "")
		if not target or not AnimalsData[args.brainrot] then reply(player, false); return end
		local animalData = AnimalsData[args.brainrot]
		local AnimalModels = ReplicatedStorage.Models.Animals
		local brainrotAsset = AnimalModels:FindFirstChild(animalData.DisplayName)
		if not brainrotAsset then reply(player, false); return end
		local oldChar = target.Character
		if not oldChar then reply(player, false); return end
		local cleanMutation = (args.mutation and args.mutation ~= "" and args.mutation ~= "Normal" and args.mutation ~= "Default") and args.mutation or nil
		local root = oldChar:FindFirstChild("HumanoidRootPart")
		local savedCFrame = root and root.CFrame
		target:LoadCharacter()
		repeat task.wait() until target.Character and target.Character ~= oldChar
		local newChar = target.Character
		local hum = newChar:WaitForChild("Humanoid")
		for _, desc in ipairs(newChar:GetDescendants()) do
			if desc:IsA("BasePart") and desc.Name ~= "HumanoidRootPart" then desc.Transparency = 1
			elseif desc:IsA("Decal") or desc:IsA("SpecialMesh") or desc:IsA("SurfaceAppearance") then desc:Destroy() end
		end
		local clonedModel = brainrotAsset:Clone()
		for _, desc in ipairs(clonedModel:GetDescendants()) do
			if desc:IsA("BasePart") then desc.Anchored = false; desc.CanCollide = false end
		end
		if cleanMutation then
			clonedModel:SetAttribute("Mutation", cleanMutation)
			pcall(function()
				local SharedAnimals = require(ReplicatedStorage.Shared.Animals)
				SharedAnimals:ApplyMutation(clonedModel, animalData.DisplayName, cleanMutation)
			end)
		end
		clonedModel.Parent = newChar
		local hrp = newChar:FindFirstChild("HumanoidRootPart")
		local modelRoot = clonedModel:FindFirstChild("RootPart") or clonedModel:FindFirstChild("FakeRootPart")
			or clonedModel.PrimaryPart or clonedModel:FindFirstChildOfClass("BasePart")
		if savedCFrame then
			local newRoot = newChar:WaitForChild("HumanoidRootPart")
			newRoot.CFrame = savedCFrame
		end
		task.wait()
		if modelRoot and hrp then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hrp; weld.Part1 = modelRoot; weld.Parent = modelRoot
		end
		hum.DisplayName = animalData.DisplayName
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		reply(player, true, "{player} morphed into brainrot")

	elseif command == "morph" then
		local target = Players:FindFirstChild(args.player or "")
		if not target or not args.user then reply(player, false); return end
		local oldChar = target.Character
		if not oldChar then reply(player, false); return end
		local root = oldChar:FindFirstChild("HumanoidRootPart")
		local savedCFrame = root and root.CFrame
		local userId
		local ok = pcall(function() userId = Players:GetUserIdFromNameAsync(args.user) end)
		if not ok or not userId then reply(player, false); return end
		local desc = Players:GetHumanoidDescriptionFromUserId(userId)
		target:LoadCharacter()
		repeat task.wait() until target.Character and target.Character ~= oldChar
		local newChar = target.Character
		local hum = newChar:WaitForChild("Humanoid")
		hum:ApplyDescription(desc)
		task.wait()
		hum.DisplayName = args.user
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		if savedCFrame then newChar:WaitForChild("HumanoidRootPart").CFrame = savedCFrame end
		reply(player, true, "{player} morphed")

		-- ─── DIVERS ────────────────────────────────────────────────

	elseif command == "snapmusic" then
		if not args.variant then reply(player, false); return end
		ServerScriptService:SetAttribute("LastPhaseTheme", args.variant)
		pcall(function() MessagingService:PublishAsync("SnapMusicGlobal", args.variant) end)
		reply(player, true, "Snap music changed")

	elseif command == "settime" then
		game:GetService("Lighting").TimeOfDay = tostring(args.amount or 12)
		reply(player, true, "Time of day set")

	elseif command == "setstock" then
		if not args.stockName or not args.num then reply(player, false); return end
		local attrName = ("StockEvent_%s"):format(string.gsub(args.stockName, "%s", "_"))
		ReplicatedStorage:SetAttribute(attrName, args.num)
		pcall(function()
			MessagingService:PublishAsync(GLOBAL_STOCK_TOPIC, {
				type = "GlobalStockUpdate",
				update = { name = attrName, amount = args.num },
				keyString = args.stockName,
				executioner = player.Name,
			})
		end)
		reply(player, true, "Stock updated")

	elseif command == "addrecipe" then
		if not args.brainrot then reply(player, false); return end
		local ok1, CraftingMachineService = pcall(function()
			return require(ServerScriptService.Services.CraftingMachineService)
		end)
		local ok2, CraftingData = pcall(function()
			return require(game:GetService("ServerStorage").Modules.CraftingData)
		end)
		if not ok1 or not ok2 then reply(player, false); return end
		local foundBrainrot, rarityKey
		for rarity, rarityData in pairs(CraftingData.Rarities) do
			for _, brainrot in ipairs(rarityData.Brainrots) do
				if brainrot.Name == args.brainrot then foundBrainrot = brainrot; rarityKey = rarity; break end
			end
			if foundBrainrot then break end
		end
		if not foundBrainrot then reply(player, false); return end
		local craftables = CraftingMachineService.getList()
		craftables.List[rarityKey] = {
			Name = foundBrainrot.Name,
			CraftTime = CraftingData.Rarities[rarityKey].CraftTime,
			Cost = foundBrainrot.Cost,
			Recipe = foundBrainrot.Recipe,
		}
		CraftingMachineService.updateList(craftables)
		reply(player, true, "Recipe added")

	else
		reply(player, false)
	end
end)

-- Ban check on join
Players.PlayerAdded:Connect(function(p)
	local banData
	local ok = pcall(function() banData = BanStore:GetAsync(p.UserId) end)
	if ok and banData then
		p:Kick("You are banned. Reason: " .. (banData.Reason or "N/A"))
	end
end)