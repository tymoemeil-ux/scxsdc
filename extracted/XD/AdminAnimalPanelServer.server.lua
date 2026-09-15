local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local ADMIN_USER_IDS = {"game.CreatorId, 4085959919, 4960122846"}
local DS_NAME = "DATA-FOR-EVERYONESS-V2"
local PODIUM_KEY = "AnimalPodiums"

local function isAdmin(player)
	for _, id in ipairs(ADMIN_USER_IDS) do
		if player.UserId == id then return true end
	end
	return false
end

local AdminPanelRemote = ReplicatedStorage:WaitForChild("AdminAnimalPanelRemote", 30)
if not AdminPanelRemote then warn("[AdminPanel] Remote introuvable!") return end
print("[AdminPanel] Pret.")

local PODIUM_KEYS = {
	"AnimalPodiums","Podiums","Animals","OwnedAnimals","Brainrots",
	"OwnedBrainrots","Pets","PlacedAnimals","AnimalList","Collection",
	"Inventory","Units","Placed","Board","Spawners","OwnedPets",
	"PlacedBrainrots","PlayerAnimals","AnimalStorage",
}

local ANIMAL_NAME_KEYS = {"Index","Name","Animal","Id","AnimalName","Type","Key","ItemName"}
local MUTATION_KEYS = {"Mutation","Variant","Skin","MutationType","Aura","Effect"}
local TRAIT_KEYS = {"Traits","TraitList","Bonuses","Perks","Modifiers","Tags"}

local detectedDS = nil
local detectedPodiumKey = nil

local function resolveData(raw)
	if type(raw) ~= "table" then return nil end
	if type(raw.Data) == "table" then return raw.Data end
	if type(raw.data) == "table" then return raw.data end
	if type(raw.Profile) == "table" then return raw.Profile end
	return raw
end

local function getAnimalName(p)
	for _, k in ipairs(ANIMAL_NAME_KEYS) do
		if type(p[k]) == "string" and p[k] ~= "" then return p[k] end
	end
	return nil
end

local function getMutation(p)
	for _, k in ipairs(MUTATION_KEYS) do
		local v = p[k]
		if v ~= nil and v ~= "" and v ~= false then return tostring(v) end
	end
	return "None"
end

local function getTraits(p)
	for _, k in ipairs(TRAIT_KEYS) do
		local v = p[k]
		if type(v) == "table" then return v end
		if type(v) == "string" and v ~= "" then
			local ok, d = pcall(HttpService.JSONDecode, HttpService, v)
			if ok and type(d) == "table" then return d end
		end
	end
	return {}
end

local function findPodiumsInData(data)
	local d = resolveData(data)
	if not d then return nil end
	if detectedPodiumKey and d[detectedPodiumKey] then return d[detectedPodiumKey] end
	for _, key in ipairs(PODIUM_KEYS) do
		if type(d[key]) == "table" then return d[key] end
	end
	return nil
end

local AnimalsData = {}
pcall(function()
	local df = ReplicatedStorage:FindFirstChild("Datas") or ReplicatedStorage:FindFirstChild("Data")
	if df then
		local mod = df:FindFirstChild("Animals")
		if mod then
			local ok, r = pcall(require, mod)
			if ok and type(r) == "table" then AnimalsData = r end
		end
	end
end)

local function getRarity(name)
	local a = AnimalsData[name]
	return a and (a.Rarity or "Unknown") or "Unknown"
end

local Synchronizer = nil
pcall(function() Synchronizer = require(ReplicatedStorage.Packages.Synchronizer) end)

task.spawn(function()
	local ok, ds = pcall(DataStoreService.GetDataStore, DataStoreService, DS_NAME)
	if ok and ds then
		detectedDS = ds
		detectedPodiumKey = PODIUM_KEY
		print("[AdminPanel] DataStore pret:", DS_NAME)
	end
end)

local function getOnlinePodiums(player)
	if Synchronizer then
		local ok, ch = pcall(function() return Synchronizer:Get(player) end)
		if ok and ch then
			for _, key in ipairs(PODIUM_KEYS) do
				local val
				pcall(function() val = ch:Get(key) end)
				if type(val) == "table" then return val end
			end
		end
	end
	return nil
end

local function buildResponse(requester)
	local totalExists = 0
	local mutationCounts = {}
	local traitCounts = {}
	local playerAnimals = {}
	local onlineIds = {}

	for _, player in ipairs(Players:GetPlayers()) do
		onlineIds[player.UserId] = true
		local pods = getOnlinePodiums(player)
		if pods then
			local animals = {}
			for podIdx, podData in pairs(pods) do
				if podData == "Empty" or type(podData) ~= "table" then continue end
				local name = getAnimalName(podData)
				if not name then continue end
				local ad = AnimalsData[name]
				if not ad or (ad.Generation or 0) < 10 then continue end
				local mutation = getMutation(podData)
				local traits = getTraits(podData)
				local rarity = getRarity(name)
				totalExists += 1
				mutationCounts[mutation] = (mutationCounts[mutation] or 0) + 1
				for _, t in ipairs(traits) do traitCounts[t] = (traitCounts[t] or 0) + 1 end
				table.insert(animals, {AnimalName=name, Mutation=mutation, Traits=traits, Rarity=rarity, PodiumIndex=podIdx})
			end
			if #animals > 0 then
				table.insert(playerAnimals, {PlayerName=player.Name, UserId=player.UserId, AnimalCount=#animals, Animals=animals, IsOnline=true})
			end
		end
		AdminPanelRemote:FireClient(requester, "ScanProgress", totalExists, #playerAnimals, playerAnimals)
	end

	if detectedDS then
		local listOk, pages = pcall(function() return detectedDS:ListKeysAsync() end)
		if listOk then
			local lastUpdate = 0
			while true do
				local pageOk, items = pcall(function() return pages:GetCurrentPage() end)
				if not pageOk then break end
				for _, item in ipairs(items) do
					local key = item.KeyName
					local userId = tonumber(key) or tonumber(key:match("%d+"))
					if userId and onlineIds[userId] then continue end
					local getOk, data = pcall(function() return detectedDS:GetAsync(key) end)
					if not (getOk and type(data) == "table") then continue end
					local pods = findPodiumsInData(data)
					if not pods then continue end
					local playerName = "Player_"..tostring(userId or key)
					local animals = {}
					for podIdx, podData in pairs(pods) do
						if podData == "Empty" or type(podData) ~= "table" then continue end
						local name = getAnimalName(podData)
						if not name then continue end
						local ad = AnimalsData[name]
						if not ad or (ad.Generation or 0) < 10 then continue end
						local mutation = getMutation(podData)
						local traits = getTraits(podData)
						local rarity = getRarity(name)
						totalExists += 1
						mutationCounts[mutation] = (mutationCounts[mutation] or 0) + 1
						for _, t in ipairs(traits) do traitCounts[t] = (traitCounts[t] or 0) + 1 end
						table.insert(animals, {AnimalName=name, Mutation=mutation, Traits=traits, Rarity=rarity, PodiumIndex=podIdx})
					end
					if #animals > 0 then
						table.insert(playerAnimals, {PlayerName=playerName, UserId=userId, AnimalCount=#animals, Animals=animals, IsOnline=false})
						if #playerAnimals - lastUpdate >= 10 then
							lastUpdate = #playerAnimals
							AdminPanelRemote:FireClient(requester, "ScanProgress", totalExists, #playerAnimals, playerAnimals)
						end
					end
				end
				if pages.IsFinished then break end
				local advOk = pcall(function() pages:AdvanceToNextPageAsync() end)
				if not advOk then break end
			end
		else
			warn("[AdminPanel] ListKeysAsync echoue - verifie API Services")
		end
	else
		warn("[AdminPanel] detectedDS nil - scan offline impossible")
	end

	table.sort(playerAnimals, function(a, b) return a.AnimalCount > b.AnimalCount end)

	local allByRarity = {}
	for name, d in pairs(AnimalsData) do
		if d.Rarity == "OG" or d.Rarity == "Secret" then allByRarity[name] = d.Rarity end
	end

	print(string.format("[AdminPanel] Scan termine: %d brainrots | %d joueurs", totalExists, #playerAnimals))
	return {TotalExists=totalExists, MutationCounts=mutationCounts, TraitCounts=traitCounts, PlayerAnimals=playerAnimals, AllAnimalsOfRarity=allByRarity}
end

local function getKeyVariants(userId)
	return {tostring(userId), "Player_"..userId, "player_"..userId, "User_"..userId}
end

AdminPanelRemote.OnServerEvent:Connect(function(player, action, ...)
	if not isAdmin(player) then return end
	local args = {...}

	if action == "GetData" then
		local ok, result = pcall(buildResponse, player)
		if ok then
			AdminPanelRemote:FireClient(player, "DataUpdate", result)
		else
			warn("[AdminPanel] buildResponse erreur:", result)
			AdminPanelRemote:FireClient(player, "DataUpdate", {TotalExists=0, MutationCounts={}, TraitCounts={}, PlayerAnimals={}, AllAnimalsOfRarity={}})
		end

	elseif action == "DeleteAnimal" then
		local targetUserId, podiumIndex = args[1], args[2]
		local targetPlayer = Players:GetPlayerByUserId(targetUserId)
		if targetPlayer and Synchronizer then
			local ok, ch = pcall(function() return Synchronizer:Get(targetPlayer) end)
			if ok and ch then
				for _, podKey in ipairs(PODIUM_KEYS) do
					local list
					pcall(function() list = ch:Get(podKey) end)
					if type(list) == "table" and list[podiumIndex] then
						list[podiumIndex] = "Empty"
						pcall(function() ch:Set(podKey, list); ch:Set("AnimalAddedOrRemoved", true) end)
						AdminPanelRemote:FireClient(player, "DeleteResult", true, "Brainrot supprime!")
						return
					end
				end
			end
		end
		if detectedDS then
			for _, kv in ipairs(getKeyVariants(targetUserId)) do
				task.wait(0.05)
				local getOk, data = pcall(function() return detectedDS:GetAsync(kv) end)
				if getOk and type(data) == "table" then
					local resolved = resolveData(data)
					if not resolved then continue end
					for _, podKey in ipairs(PODIUM_KEYS) do
						local list = resolved[podKey]
						if type(list) == "table" and list[podiumIndex] then
							list[podiumIndex] = "Empty"
							local saveOk, saveErr = pcall(function() detectedDS:SetAsync(kv, data) end)
							if saveOk then
								AdminPanelRemote:FireClient(player, "DeleteResult", true, "Brainrot supprime!")
							else
								AdminPanelRemote:FireClient(player, "DeleteResult", false, "Erreur save: "..tostring(saveErr))
							end
							return
						end
					end
				end
			end
		end
		AdminPanelRemote:FireClient(player, "DeleteResult", false, "Joueur introuvable")

	elseif action == "SendWebhook" then
		local webhookUrl, brainrotName, mutCounts, totalExist = args[1], args[2], args[3], args[4]
		if not webhookUrl or not brainrotName then return end
		local fields = {{name="Total Exists", value=tostring(totalExist), inline=true}}
		local mutLines = {}
		if type(mutCounts) == "table" then
			local order = {"None","Normal","Gold","Diamond","Lava","Candy","Rainbow","Galaxy","Radioactive","Cursed","Divine","YinYang","Bloodrot"}
			for _, mut in ipairs(order) do
				local cnt = mutCounts[mut]
				if cnt and cnt > 0 then table.insert(mutLines, mut..": "..cnt) end
			end
			for mut, cnt in pairs(mutCounts) do
				if cnt > 0 then
					local found = false
					for _, m in ipairs(order) do if m==mut then found=true; break end end
					if not found then table.insert(mutLines, mut..": "..cnt) end
				end
			end
		end
		table.insert(fields, {name="Mutations", value=#mutLines>0 and table.concat(mutLines,"\n") or "Aucune", inline=true})
		local embed = {
			title=brainrotName, color=3553599, fields=fields,
			footer={text="Admin Scanner - Brainrot Counter"},
			timestamp=os.date("!%Y-%m-%dT%H:%M:%SZ"),
		}
		local ok, err = pcall(function()
			HttpService:PostAsync(webhookUrl, HttpService:JSONEncode({embeds={embed}}), Enum.HttpContentType.ApplicationJson)
		end)
		AdminPanelRemote:FireClient(player, "WebhookResult", ok, ok and "Envoye!" or tostring(err))
	end
end)

print("[AdminPanel] Serveur charge, en attente de commandes admin.")
