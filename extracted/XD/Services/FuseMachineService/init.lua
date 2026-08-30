--𝗙𝗮𝘆𝗽𝗹𝗲 𝗦𝘁𝘂𝗱𝗶𝗼𝘀 
--THE BEST EASTER FUSE SCRIPT , BY fayple1 [discord]
--Join Our Server FaypleStudios to have the best sab uncopylocckeds
--FaypleStudios by fayple1 https://discord.gg/Cv4J9mEUfj
--Copy this Link And Paste in Chrome or other Browser
local FuseMachineService = {}
--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
local PlotService = require(ServerScriptService.Services.PlotService)
local AnimalService = require(ServerScriptService.Services.AnimalService)
local StealService = require(ServerScriptService.Services.StealService)
local NotificationService = require(ServerScriptService.Services.NotificationService)
local AntiDupeService = require(ServerScriptService.Services.AntiDupeService)
local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)
local Net = require(ReplicatedStorage.Packages.Net)
local AnimalsDB = require(ReplicatedStorage.Datas.Animals)
local Rarities = require(ReplicatedStorage.Datas.Rarities)
local Mutations = require(ReplicatedStorage.Datas.Mutations)
local Traits = require(ReplicatedStorage.Datas.Traits)
local FuseMachineData = require(ReplicatedStorage.Datas.FuseMachineData)
--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
local RemoveBrainrot = FuseMachineData.Remotes.RemoveBrainrot
local ClaimBrainrot = FuseMachineData.Remotes.ClaimBrainrot
local ConfirmFusion = FuseMachineData.Remotes.ConfirmFusion
local Delivery = FuseMachineData.Remotes.Delivery
local RevealNow = FuseMachineData.Remotes.RevealNow
local FuseAnimation = FuseMachineData.Remotes.FuseAnimation
local ForceUpdate = FuseMachineData.Remotes.ForceUpdate
--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
local FuseDataModule = require(game:GetService("ServerStorage").Modules.FuseData)
local FUSION_BRAINROTS = {}
-- Convertir le dictionnaire FuseData.Brainrots en array de noms
for name, _ in pairs(FuseDataModule.Brainrots) do
	table.insert(FUSION_BRAINROTS, name)
end
local RARITY_ORDER = {"Common", "Rare", "Epic", "Legendary", "Mythic", "Brainrot God", "Secret", "OG"}
local SECRET_POOL = {"Garama and Madundung", "Ketupat Bros", "Bacuru and Egguru", "Spinny Hammy", "Chill Puppy", "Los Trios"}
local function RefreshAnimalsDB()
	AnimalsDB = require(ReplicatedStorage.Datas.Animals)
end
--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
local function GetRarityTier(Rarity: string): number
	for Index, RarityName in ipairs(RARITY_ORDER) do
		if RarityName == Rarity then
			return Index
		end
	end
	return 1
end
--FAYPLE STUDIOS FILE https://discord.gg/Cv4J9mEUfj
local function GetNextRarity(CurrentRarity: string): string
	local Tier = GetRarityTier(CurrentRarity)
	if Tier < #RARITY_ORDER then
		return RARITY_ORDER[Tier + 1]
	end
	return CurrentRarity
end
local function GetBrainrotGeneration(BrainrotName: string): number
	local AnimalData = AnimalsDB[BrainrotName]
	return AnimalData and AnimalData.Generation or 0
end
local function GetBrainrotsInMachine(Podiums: {[number]: any})
	local BrainrotsInMachine = {}
	for PodiumIndex, PodiumData in pairs(Podiums) do
		if type(PodiumData) == "table" and PodiumData.Machine and PodiumData.Machine.Type == "Fuse" then
			table.insert(BrainrotsInMachine, {
				Index = PodiumData.Index,
				PodiumIndex = PodiumIndex,
				Mutation = PodiumData.Mutation,
				Traits = PodiumData.Traits
			})
		end
	end
	return BrainrotsInMachine
end
--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
local function CalculateFusionOdds(Podiums)
	local BrainrotsInMachine = {}
	local RarityCount = {}
	local AverageTier = 0
	local InsertedGenerations = {}
	local TotalGeneration = 0
	local MaxGeneration = 0
	local hasKetupatKepat = 0
	local hasGingerGerat = 0
	for _, PodiumData in pairs(Podiums) do
		if type(PodiumData) == "table" and 
			PodiumData.Machine and 
			PodiumData.Machine.Type == "Fuse" then
			local AnimalName = PodiumData.Index
			local AnimalData = AnimalsDB[AnimalName]
			if AnimalData then
				local Tier = GetRarityTier(AnimalData.Rarity)
				local Gen = AnimalData.Generation or 0

				table.insert(BrainrotsInMachine, {
					Name = AnimalName,
					Rarity = AnimalData.Rarity,
					Generation = Gen
				})
				if AnimalName == "Ketupat Kepat" then
					hasKetupatKepat = hasKetupatKepat + 1
				elseif AnimalName == "Ginger Gerat" then
					hasGingerGerat = hasGingerGerat + 1
				end
				RarityCount[AnimalData.Rarity] = (RarityCount[AnimalData.Rarity] or 0) + 1
				AverageTier = AverageTier + Tier
				table.insert(InsertedGenerations, Gen)
				TotalGeneration = TotalGeneration + Gen
				if Gen > MaxGeneration then
					MaxGeneration = Gen
				end
			end
		end
	end
	if #BrainrotsInMachine == 0 then
		return {}, {}
	end
	local targetRecipeAnimal = "Ketupat Bros"
	if AnimalsDB[targetRecipeAnimal] then
		if hasKetupatKepat >= 1 and hasGingerGerat >= 1 and #BrainrotsInMachine == 2 then
			local OutputOdds = {
				[targetRecipeAnimal] = 100
			}
			local RarityOdds = {
				[AnimalsDB[targetRecipeAnimal].Rarity] = 100
			}
			return OutputOdds, RarityOdds
		end
		--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
		if #BrainrotsInMachine == 1 and (hasKetupatKepat == 1 or hasGingerGerat == 1) then
			local OutputOdds = {
				[targetRecipeAnimal] = 50
			}
			local targetRarity = AnimalsDB[targetRecipeAnimal].Rarity
			local RarityOdds = {
				[targetRarity] = 50
			}
			return OutputOdds, RarityOdds
		end
	end--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	AverageTier = AverageTier / #BrainrotsInMachine
	local DominantTier = math.round(AverageTier)
	DominantTier = math.clamp(DominantTier, 1, #RARITY_ORDER)
	local DominantRarity = RARITY_ORDER[DominantTier]
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local NextRarity = GetNextRarity(DominantRarity)

	--FAYPLE STUDIOS FILE https://discord.gg/Cv4J9mEUfj
	if DominantRarity == "Secret" then
		local OutputOdds = {}

		--FAYPLE STUDIOS FILE https://discord.gg/Cv4J9mEUfj
		local MaxGen = MaxGeneration

		--FAYPLE STUDIOS FILE https://discord.gg/Cv4J9mEUfj
		if MaxGen < 1000000 then -- Less Than 1 M/с
			OutputOdds = {
				["Rang Ring Bus"] = 92,
				["Los 67"] = 8
			}
		elseif MaxGen < 2000000 then -- 1 M - 2 M/s
			OutputOdds = {
				["Los Bros"] = 63,
				["Chipso and Queso"] = 30,
				["Chillin Chilli"] = 7,
			}
		elseif MaxGen < 5000000 then -- 2 M - 5 M/s
			OutputOdds = {
				["Chipso and Queso"] = 53,
				["Chillin Chilli"] = 42,
				["Tralaledon"] = 5
			}
		elseif MaxGen < 10000000 then -- 5 M - 10 M/s
			OutputOdds = {
				["Chillin Chilli"] = 63,
				["Tralaledon"] = 30,
				["W or L"] = 7,
			}
		elseif MaxGen < 15000000 then -- 10 M - 15 M/s
			OutputOdds = {
				["Tralaledon"] = 53,
				["W or L"] = 42,
				["Los Puggies"] = 5
			}
		elseif MaxGen < 25000000 then -- 15 M - 25 M/s
			OutputOdds = {
				["W or L"] = 63,
				["Los Puggies"] = 30,
				["Los Primos"] = 7,
			}
		elseif MaxGen < 45000000 then -- 25 M - 45 M/s
			OutputOdds = {
				["Los Puggies"] = 63,
				["Los Primos"] = 30,
				["Eviledon"] = 7,
			}
		elseif MaxGen < 60000000 then -- 45 M - 60 M/s
			OutputOdds = {
				["Los Primos"] = 53,
				["Eviledon"] = 42,
				["Tic Tac Sahur"] = 5
			}
		elseif MaxGen < 100000000 then -- 60 M - 100 M/s
			OutputOdds = {
				["Eviledon"] = 63,
				["Tic Tac Sahur"] = 30,
				["Fragrama and Chocrama"] = 7,
			}
		elseif MaxGen < 300000000 then -- 100 M - 300 M/s
			OutputOdds = {
				["Fragrama and Chocrama"] = 53,
				["Cooki and Milki"] = 42,
				["Popcuru and Fizzuru"] = 5
			}
		elseif MaxGen < 500000000 then -- 300 M - 500 M/s  --FAYPLE STUDIOS FILE https://discord.gg/Cv4J9mEUfj
			OutputOdds = {
				["Hydra Bunny"] = 60,
				["Tucano Capitano"] = 33,
				["La Supreme Combinaison"] = 7,--FAYPLE STUDIOS FILE https://discord.gg/Cv4J9mEUfj
			}
		else -- More Than 500 M/s
			OutputOdds = {
				["Dragon Aquanini"] = 87,
				["Signore Carapace"] = 13
			}
		end

		local RarityOdds = { ["Secret"] = 100 }
		return OutputOdds, RarityOdds
	end

	--  OG Rarity
	if DominantRarity == "OG" then
		local OutputOdds = {
			["John Pork"] = 83,
			["Teowl"] = 11,
			["Rasberry Elephant"] = 6
		}
		local RarityOdds = { ["OG"] = 100 }
		return OutputOdds, RarityOdds
	end

	-- FOR THE REST OF BRAINROTS WE USE FUSION_BRAINROTS
	NextRarity = GetNextRarity(DominantRarity)
	local SameRarityFusions = {}
	local NextRarityFusions = {}
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	for _, FusionName in ipairs(FUSION_BRAINROTS) do
		local FusionData = AnimalsDB[FusionName]
		if FusionData then
			if DominantRarity == "Brainrot God" then
				if FusionName == "Bombardiro Vaccariro" or FusionName == "Ombrello Topolino" or FusionName == "Capitano Gullini" or FusionName == "Coco and Mango" or FusionName == "Dragon Aquanini" then
					continue
				end
			end
			--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
			local Gen = GetBrainrotGeneration(FusionName)

			if FusionData.Rarity == DominantRarity then
				table.insert(SameRarityFusions, { 
					Name = FusionName, 
					Generation = Gen 
				})
			elseif FusionData.Rarity == NextRarity then
				table.insert(NextRarityFusions, { 
					Name = FusionName, 
					Generation = Gen 
				})
			end
		end
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	table.sort(SameRarityFusions, function(A, B) return A.Generation > B.Generation end)
	table.sort(NextRarityFusions, function(A, B) return A.Generation < B.Generation end)
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local MinNextChance = 10
	local MaxNextChance = 50
	local NextChance = MinNextChance + (MaxNextChance - MinNextChance) * ((AverageTier - 1) / (#RARITY_ORDER - 1))
	NextChance = math.floor(NextChance)
	local SameChance = 100 - NextChance
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local OutputOdds = {}
	local RarityOdds = {}
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	if #SameRarityFusions > 0 and SameChance > 0 then
		local TotalGenSame = 0
		for _, Fusion in ipairs(SameRarityFusions) do TotalGenSame = TotalGenSame + Fusion.Generation end
		local AllocatedSame = 0
		for Index, Fusion in ipairs(SameRarityFusions) do
			if Index == #SameRarityFusions then
				OutputOdds[Fusion.Name] = SameChance - AllocatedSame
			else
				local Chance = math.floor((Fusion.Generation / TotalGenSame) * SameChance)
				OutputOdds[Fusion.Name] = Chance
				AllocatedSame = AllocatedSame + Chance
			end
		end
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local NumNextToInclude = 1
	if #NextRarityFusions > 0 then
		local WorstNextGen = NextRarityFusions[1].Generation
		local MaxInsertedGen = math.max(unpack(InsertedGenerations))
		if MaxInsertedGen < WorstNextGen then
			NumNextToInclude = math.min(2, #NextRarityFusions)
		end
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	if #NextRarityFusions > 0 and NextChance > 0 then
		local IncludedNext = {}
		for i = 1, NumNextToInclude do table.insert(IncludedNext, NextRarityFusions[i]) end
		table.sort(IncludedNext, function(A, B) return A.Generation > B.Generation end)
		local TotalGenNext = 0
		for _, Fusion in ipairs(IncludedNext) do TotalGenNext = TotalGenNext + Fusion.Generation end
		local AllocatedNext = 0
		for Index, Fusion in ipairs(IncludedNext) do
			if Index == #IncludedNext then
				OutputOdds[Fusion.Name] = NextChance - AllocatedNext
			else
				local Chance = math.floor((Fusion.Generation / TotalGenNext) * NextChance)
				OutputOdds[Fusion.Name] = Chance
				AllocatedNext = AllocatedNext + Chance
			end
		end
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	for Name, Chance in pairs(OutputOdds) do
		local AnimalData = AnimalsDB[Name]
		if AnimalData then
			RarityOdds[AnimalData.Rarity] = (RarityOdds[AnimalData.Rarity] or 0) + Chance
		end
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	return OutputOdds, RarityOdds
end

local EVENT_MUTATION_MAP = {
	BloodmoonEvent = "Bloodrot",
	CandyEvent = "Candy",
	MoltenEvent = "Lava",
	GalaxyEvent = "Galaxy",
	YinYangEvent = "YinYang",
	RadioactiveEvent = "Radioactive",
	CursedEvent = "Cursed",
	DivineEvent = "Divine",
	CyberEvent = "Cyber"
}
--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
local function GetMutationOddsFromMachine(BrainrotsInMachine)
	local MutationCount = {}
	local TotalMutations = 0
	local HasGold, HasDiamond, HasRainbow, HasRadioactive, HasCursed, HasDivine, HasCyber = false, false, false, false, false, false, false
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	for _, BrainrotData in BrainrotsInMachine do
		local m = BrainrotData.Mutation
		if m then
			MutationCount[m] = (MutationCount[m] or 0) + 1
			TotalMutations += 1
			if m == "Gold" then HasGold = true
			elseif m == "Diamond" then HasDiamond = true
			elseif m == "Rainbow" then HasRainbow = true
			elseif m == "Radioactive" then HasRadioactive = true
			elseif m == "Cursed" then HasCursed = true
			elseif m == "Divine" then HasDivine = true
			elseif m == "Cyber" then HasCyber = true
			end
		end
		--FAYPLE STUDIOS FILE https://discord.gg/Cv4J9mEUfj
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local MutationOdds = {}
	if HasGold then MutationOdds.Gold = 15 end
	if HasDiamond then MutationOdds.Diamond = 10 end
	if HasRainbow then MutationOdds.Rainbow = 5 end
	if HasRadioactive or ReplicatedStorage:GetAttribute("RadioactiveEvent") then MutationOdds.Radioactive = 10 end
	if HasCursed or ReplicatedStorage:GetAttribute("CursedEvent") then MutationOdds.Cursed = 10 end
	if HasDivine or ReplicatedStorage:GetAttribute("DivineEvent") then MutationOdds.Divine = 10 end
	if HasCyber or ReplicatedStorage:GetAttribute("CyberEvent") then MutationOdds.Cyber = 10 end

	for attributeName, mutationName in pairs(EVENT_MUTATION_MAP) do
		if ReplicatedStorage:GetAttribute(attributeName) then
			MutationOdds[mutationName] = MutationOdds[mutationName] or 10
		end
	end
	--FAYPLE STUDIOS FILE https://discord.gg/Cv4J9mEUfj
	local total = 0
	for _, chance in pairs(MutationOdds) do total += chance end
	if total > 100 then
		local scale = 100 / total
		for name, chance in pairs(MutationOdds) do
			MutationOdds[name] = math.floor(chance * scale)
		end
	end
	return MutationOdds
end
local function GetTraitOddsFromMachine(BrainrotsInMachine)
	local TraitCount = {}
	local TotalTraits = 0

	for _, BrainrotData in BrainrotsInMachine do
		local TraitsList = BrainrotData.Traits or {}
		for _, Trait in ipairs(TraitsList) do
			TraitCount[Trait] = (TraitCount[Trait] or 0) + 1
			TotalTraits = TotalTraits + 1
		end
	end
	--FAYPLE STUDIOS FILE https://discord.gg/Cv4J9mEUfj
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local TraitOdds = {}
	if TotalTraits == 0 then return TraitOdds end

	for TraitName, Count in pairs(TraitCount) do
		local BaseChance = 10 + (10 * (Count - 1) / TotalTraits)
		TraitOdds[TraitName] = math.clamp(BaseChance, 10, 20)
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local TotalChance = 0
	for _, Chance in pairs(TraitOdds) do TotalChance = TotalChance + Chance end
	if TotalChance > 100 then
		local Scale = 100 / TotalChance
		for TraitName, Chance in pairs(TraitOdds) do
			TraitOdds[TraitName] = math.floor(Chance * Scale)
		end
	end
	--FAYPLE STUDIOS FILE https://discord.gg/Cv4J9mEUfj
	return TraitOdds
end
local function CalculateFuseCost(BrainrotsInMachine: {any})
	local TotalCost = 0
	for _, BrainrotData in BrainrotsInMachine do
		local BrainrotName = BrainrotData.Index
		local AnimalData = AnimalsDB[BrainrotName]
		if AnimalData and AnimalData.Price then
			TotalCost = TotalCost + AnimalData.Price
		end
	end
	return math.floor(TotalCost * (FuseMachineData.FFlagDefaults["FuseMachine/CostMultiplier"] or 1.25))
end

local function UpdateFuseMachineData(Player: Player)
	local Data = Synchronizer:Get(Player)
	if not Data then return end

	local Podiums = Data:Get("AnimalPodiums") or {}
	local BrainrotsInMachine = GetBrainrotsInMachine(Podiums)

	local MutationOdds = GetMutationOddsFromMachine(BrainrotsInMachine)
	Data:Set("FuseMachine.OutputMutationOdds", MutationOdds)

	local OutputOdds = {}
	local RarityOdds = {}
	if #BrainrotsInMachine > 0 then
		OutputOdds, RarityOdds = CalculateFusionOdds(Podiums)
	end
	Data:Set("FuseMachine.OutputRarityOdds", OutputOdds)
	local TraitOdds = GetTraitOddsFromMachine(BrainrotsInMachine)
	Data:Set("FuseMachine.OutputTraitsOdds", TraitOdds)
	if #BrainrotsInMachine == FuseMachineData.FuseSlots then
		Data:Set("FuseMachine.Cost", CalculateFuseCost(BrainrotsInMachine))
	else
		Data:Set("FuseMachine.Cost", nil)
	end
	ForceUpdate:FireClient(Player)
end
--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
RemoveBrainrot.OnServerInvoke = function(Player: Player, PodiumIndex: number)
	local Data = Synchronizer:Get(Player)
	if not Data then return false, "Data not found" end

	-- Anti-dupe: acquire podium lock before any modification
	if not AntiDupeService.AcquirePodiumLock(Player, "FuseRemove") then
		return false, "Another operation in progress"
	end

	local Podiums = Data:Get("AnimalPodiums") or {}
	local PodiumData = Podiums[PodiumIndex]

	if not PodiumData or not PodiumData.Machine or PodiumData.Machine.Type ~= "Fuse" then
		AntiDupeService.ReleasePodiumLock(Player)
		return false, "Invalid podium"
	end

	local FuseMachine = Data:Get("FuseMachine")
	if FuseMachine and FuseMachine.StartTime and FuseMachine.StartTime ~= 0 then
		AntiDupeService.ReleasePodiumLock(Player)
		return false, "Cannot remove during fusion"
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	PodiumData.Machine = nil
	Podiums[PodiumIndex] = PodiumData
	Data:Set("AnimalPodiums", Podiums)
	Data:Set("AnimalAddedOrRemoved", workspace:GetServerTimeNow())

	AntiDupeService.ReleasePodiumLock(Player)
	UpdateFuseMachineData(Player)
	return true
end
-- BEST STEAL A BRAINROT UNCOPYLOCKEDS https://discord.gg/Cv4J9mEUfj ,FAYPLE STUDIOS
Delivery.OnServerInvoke = function(Player: Player, Hitbox)
	local Data = Synchronizer:Get(Player)
	if not Data then return false end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local StealData = StealService:GetStealData(Player)
	if not StealData or not StealData.StolenAnimalData then return false end

	-- Anti-dupe: acquire podium lock before any modification
	if not AntiDupeService.AcquirePodiumLock(Player, "FuseDelivery") then
		return false
	end

	local AnimalName = StealData.StolenAnimalData.Index or "Noobini Pizzanini"
	local Podiums = Data:Get("AnimalPodiums") or {}

	local HasAnimal = false
	for _, PodiumData in Podiums do
		if type(PodiumData) == "table" and PodiumData.Index == AnimalName then
			HasAnimal = true
			break
		end
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	if not HasAnimal then
		NotificationService.Error(Player, "You must own the brainrot to use it in the machine")
		AntiDupeService.ReleasePodiumLock(Player)
		return false
	end
	-- BEST STEAL A BRAINROT UNCOPYLOCKEDS https://discord.gg/Cv4J9mEUfj ,FAYPLE STUDIOS
	local BrainrotsInMachine = GetBrainrotsInMachine(Podiums)

	if #BrainrotsInMachine >= FuseMachineData.FuseSlots then
		NotificationService.Error(Player, string.format("Fuse Machine can only hold %d Brainrots", FuseMachineData.FuseSlots))
		StealService:CancelSteal(Player)
		AntiDupeService.ReleasePodiumLock(Player)
		return false
	end

	local StolenAnimalData = StealData.StolenAnimalData
	local TraitsList = StolenAnimalData.Traits
	if TraitsList and #TraitsList == 0 then TraitsList = nil end

	local OriginalPodiumIndex = StealData.PodiumIndex
	if OriginalPodiumIndex and Podiums[OriginalPodiumIndex] then
		local ExistingPodium = Podiums[OriginalPodiumIndex]
		ExistingPodium.Machine = { Type = "Fuse", Active = false }
		Podiums[OriginalPodiumIndex] = ExistingPodium
	else
		local AvailableSlot = nil
		for I = 1, 50 do
			if not Podiums[I] then
				AvailableSlot = I
				break
			end
		end
		if not AvailableSlot then AntiDupeService.ReleasePodiumLock(Player) return false end
		-- BEST STEAL A BRAINROT UNCOPYLOCKEDS https://discord.gg/Cv4J9mEUfj ,FAYPLE STUDIOS
		Podiums[AvailableSlot] = {
			IndexOnPlot = OriginalPodiumIndex or AvailableSlot,
			Index = AnimalName,
			LastCollect = StolenAnimalData.LastCollect or workspace:GetServerTimeNow(),
			OfflineGain = StolenAnimalData.OfflineGain or nil,
			Mutation = StolenAnimalData.Mutation,
			Traits = TraitsList,
			Machine = { Type = "Fuse", Active = false }
		}
	end
	-- BEST STEAL A BRAINROT UNCOPYLOCKEDS https://discord.gg/Cv4J9mEUfj ,FAYPLE STUDIOS
	Data:Set("AnimalPodiums", Podiums)
	Data:Set("AnimalAddedOrRemoved", workspace:GetServerTimeNow())
	StealService:CancelSteal(Player)

	AntiDupeService.ReleasePodiumLock(Player)

	local AnimalData = AnimalsDB[AnimalName]
	local RarityName = AnimalData and AnimalData.Rarity
	local RarityData = RarityName and Rarities[RarityName]
	local Color = RarityData and RarityData.Color
	local ColoredAnimalName = AnimalName

	if Color and typeof(Color) == "Color3" then
		local Hex = string.format("#%02X%02X%02X", math.floor(Color.R*255), math.floor(Color.G*255), math.floor(Color.B*255))
		ColoredAnimalName = string.format('<font color="%s">%s</font>', Hex, (AnimalData and AnimalData.DisplayName) or AnimalName)
	end
	-- BEST STEAL A BRAINROT UNCOPYLOCKEDS https://discord.gg/Cv4J9mEUfj ,FAYPLE STUDIOS
	NotificationService.Notify(Player, string.format("You have added %s to <font color='#00F0FF'>Summer Fuse Machine</font>!", ColoredAnimalName), 5, "Sounds.Sfx.Success")
	UpdateFuseMachineData(Player)
	return true
end
--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
ConfirmFusion.OnServerInvoke = function(Player: Player)
	local Data = Synchronizer:Get(Player)
	if not Data then return false, "Data not found" end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local FuseMachine = Data:Get("FuseMachine")
	if not FuseMachine or not FuseMachine.Cost then return false, "Invalid fusion data" end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	if FuseMachine.StartTime and FuseMachine.StartTime ~= 0 then
		return false, "Fusion already in progress"
	end

	-- Anti-dupe: acquire podium lock before any modification
	if not AntiDupeService.AcquirePodiumLock(Player, "FuseConfirm") then
		return false, "Another operation in progress"
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local Podiums = Data:Get("AnimalPodiums") or {}
	local BrainrotsInMachine = GetBrainrotsInMachine(Podiums)
	local OutputOdds = FuseMachine.OutputRarityOdds or {}

	if #BrainrotsInMachine ~= FuseMachineData.FuseSlots then
		AntiDupeService.ReleasePodiumLock(Player)
		return false, string.format("Need exactly %d Brainrots to fuse", FuseMachineData.FuseSlots)
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	if not next(OutputOdds) then
		AntiDupeService.ReleasePodiumLock(Player)
		return false, "Invalid fusion combination"
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local Coins = Data:Get("Coins") or 0
	if Coins < FuseMachine.Cost then
		AntiDupeService.ReleasePodiumLock(Player)
		return false, "Not enough coins"
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local HighestRarity = "Common"
	local HighestWeight = 0
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	for BrainrotName, Chance in pairs(FuseMachine.OutputRarityOdds) do
		local AnimalData = AnimalsDB[BrainrotName]
		if AnimalData and AnimalData.Rarity then
			local RarityData = Rarities[AnimalData.Rarity]
			if RarityData and RarityData.Weight > HighestWeight then
				HighestWeight = RarityData.Weight
				HighestRarity = AnimalData.Rarity
			end
		end
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local FuseTime = FuseMachineData.FuseTime[HighestRarity] or 900
	local CurrentTime = workspace:GetServerTimeNow()
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	for PodiumIndex, PodiumData in Podiums do
		if type(PodiumData) == "table" and PodiumData.Machine and PodiumData.Machine.Type == "Fuse" then
			PodiumData.Machine.Active = true
			PodiumData.Machine.FinishTime = CurrentTime + FuseTime
			Podiums[PodiumIndex] = PodiumData
		end
	end
	Data:Set("AnimalPodiums", Podiums)
	Data:Set("AnimalAddedOrRemoved", CurrentTime)

	Data:Set("Coins", Coins - FuseMachine.Cost)
	Data:Set("FuseMachine.StartTime", CurrentTime)
	Data:Set("FuseMachine.FinishTime", CurrentTime + FuseTime)

	AntiDupeService.ReleasePodiumLock(Player)
	UpdateFuseMachineData(Player)

	return true
end

ClaimBrainrot.OnServerInvoke = function(Player: Player)
	local Data = Synchronizer:Get(Player)
	if not Data then return false, "Data not found" end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local FuseMachine = Data:Get("FuseMachine")
	if not FuseMachine or not FuseMachine.FinishTime or FuseMachine.FinishTime == 0 then
		return false, "Fuse Machine ERROR : Please Report it In Our Discord [Error Code 23]"
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local CurrentTime = workspace:GetServerTimeNow()
	if CurrentTime < FuseMachine.FinishTime then
		return false, "Fusion not complete"
	end

	-- Anti-dupe: acquire podium lock before any modification
	if not AntiDupeService.AcquirePodiumLock(Player, "FuseClaim") then
		return false, "Another operation in progress"
	end
	--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
	local Plot = PlotService.getPlot(Player)
	if not Plot then
		AntiDupeService.ReleasePodiumLock(Player)
		return false, "Plot not found"
	end

	Data:Set("FuseMachine.FinishTime", 0)

	local Podiums = Data:Get("AnimalPodiums") or {}
	for PodiumIndex, PodiumData in Podiums do
		if type(PodiumData) == "table" and PodiumData.Machine and PodiumData.Machine.Type == "Fuse" then
			Podiums[PodiumIndex] = "Empty"
		end
	end
	Data:Set("AnimalPodiums", Podiums)
	Data:Set("AnimalAddedOrRemoved", CurrentTime)

	local OutputOdds = FuseMachine.OutputRarityOdds or {}
	if not next(OutputOdds) then
		AntiDupeService.ReleasePodiumLock(Player)
		return false, "Failed"
	end

	-- Apply luck multiplier to boost higher rarity chances
	local FuseLuckMultiplier = FuseMachine.FuseLuckMultiplier or 1
	if FuseLuckMultiplier > 1 and next(OutputOdds) then
		local ModifiedOdds = {}
		local TotalModified = 0

		for BrainrotName, Chance in pairs(OutputOdds) do
			local AnimalData = AnimalsDB[BrainrotName]
			local Tier = AnimalData and GetRarityTier(AnimalData.Rarity) or 1
			-- Higher tier gets more luck boost
			local LuckBoost = FuseLuckMultiplier ^ (Tier / #RARITY_ORDER)
			local ModifiedChance = Chance * LuckBoost
			ModifiedOdds[BrainrotName] = ModifiedChance
			TotalModified = TotalModified + ModifiedChance
		end

		-- Renormalize to 100
		if TotalModified > 0 then
			for BrainrotName, Chance in pairs(ModifiedOdds) do
				OutputOdds[BrainrotName] = math.floor((Chance / TotalModified) * 100)
			end
		end
	end

	local SelectedBrainrot = nil
	local SelectedMutation: string? = nil
	local SelectedTraits: {string} = {}

	local ForcedBrainrot = FuseMachine.ForcedBrainrot

	if ForcedBrainrot and type(ForcedBrainrot) == "table" and ForcedBrainrot.Animal and AnimalsDB[ForcedBrainrot.Animal] then
		SelectedBrainrot = ForcedBrainrot.Animal
		SelectedMutation = ForcedBrainrot.Mutation
		SelectedTraits = ForcedBrainrot.Traits
	else
		local RandomValue = Random.new():NextNumber(0, 100)
		local CumulativeChance = 0
		local TotalOdds = 0

		for BrainrotName, Chance in pairs(OutputOdds) do
			TotalOdds = TotalOdds + Chance
			CumulativeChance = CumulativeChance + Chance
			if not SelectedBrainrot and RandomValue <= CumulativeChance then
				SelectedBrainrot = BrainrotName
			end
		end

		if not SelectedBrainrot then
			if TotalOdds >= 98 then
				for BrainrotName in pairs(OutputOdds) do
					SelectedBrainrot = BrainrotName
					break
				end
			else
				Data:Set("FuseMachine.ForcedBrainrot", nil)

				-- Preserve luck if timer is still active
				local _luckTimer = ReplicatedStorage:GetAttribute("FuseMachineLuckTimer")
				local _luckStillActive = FuseLuckMultiplier > 1 and _luckTimer and _luckTimer > workspace:GetServerTimeNow()

				Data:Set("FuseMachine", {
					OutputRarityOdds = {}, OutputTraitsOdds = {}, OutputMutationOdds = {},
					Cost = nil, StartTime = nil, FinishTime = nil,
					FuseLuckMultiplier = _luckStillActive and FuseLuckMultiplier or 1,
					ForcedBrainrot = nil
				})
				ForceUpdate:FireClient(Player)
				UpdateFuseMachineData(Player)
				return true
			end
		end
		if not SelectedBrainrot or not AnimalsDB[SelectedBrainrot] then
			if #SECRET_POOL > 0 then
				SelectedBrainrot = SECRET_POOL[math.random(1, #SECRET_POOL)]
			elseif #FUSION_BRAINROTS > 0 then
				SelectedBrainrot = FUSION_BRAINROTS[math.random(1, #FUSION_BRAINROTS)]
			end
			if not SelectedBrainrot or not AnimalsDB[SelectedBrainrot] then
				-- Preserve luck if timer is still active
				local _luckTimer2 = ReplicatedStorage:GetAttribute("FuseMachineLuckTimer")
				local _luckStillActive2 = FuseLuckMultiplier > 1 and _luckTimer2 and _luckTimer2 > workspace:GetServerTimeNow()

				Data:Set("FuseMachine", {
					OutputRarityOdds = {}, OutputTraitsOdds = {}, OutputMutationOdds = {},
					Cost = nil, StartTime = nil, FinishTime = nil,
					FuseLuckMultiplier = _luckStillActive2 and FuseLuckMultiplier or 1,
					ForcedBrainrot = nil
				})
				ForceUpdate:FireClient(Player)
				UpdateFuseMachineData(Player)
				return true
			end
		end
	end

	local SelectedAnimalData = AnimalsDB[SelectedBrainrot]
	if not SelectedAnimalData then
		AntiDupeService.ReleasePodiumLock(Player)
		return false, "Error"
	end

	local MutationOdds = FuseMachine.OutputMutationOdds or {}
	if not ForcedBrainrot and next(MutationOdds) then
		local MutationRoll = Random.new():NextNumber(0, 100)
		local MutationCumulative = 0
		for MutationName, MutationChance in MutationOdds do
			MutationCumulative = MutationCumulative + MutationChance
			if MutationRoll <= MutationCumulative then
				SelectedMutation = MutationName
				break
			end
		end
	end

	local TraitOdds = FuseMachine.OutputTraitsOdds or {}
	if not ForcedBrainrot and next(TraitOdds) then
		for TraitName, TraitChance in TraitOdds do
			local TraitRoll = Random.new():NextNumber(0, 100)
			if TraitRoll <= TraitChance then
				table.insert(SelectedTraits, TraitName)
			end
		end
	end
	if SelectedTraits and #SelectedTraits == 0 then SelectedTraits = nil end

	FuseAnimation:FireAllClients(Player, SelectedBrainrot, CurrentTime, CurrentTime)

	AnimalService.spawnAnimalCustom(SelectedAnimalData, SelectedMutation, SelectedTraits, nil, {
		Start = workspace.FuseMachine.SpawnZone,
		End = Plot.AnimalTarget,
		Owner = Player
	})

	UpdateFuseMachineData(Player)
	Data:Set("FuseMachine.ForcedBrainrot", nil)

	-- Preserve the luck multiplier if it was purchased and timer is still active
	local luckTimer = ReplicatedStorage:GetAttribute("FuseMachineLuckTimer")
	local luckStillActive = FuseLuckMultiplier > 1 and luckTimer and luckTimer > workspace:GetServerTimeNow()

	Data:Set("FuseMachine", {
		OutputRarityOdds = {}, OutputTraitsOdds = {}, OutputMutationOdds = {},
		Cost = nil, StartTime = nil, FinishTime = nil,
		FuseLuckMultiplier = luckStillActive and FuseLuckMultiplier or 1,
		ForcedBrainrot = nil
	})
	ForceUpdate:FireClient(Player)

	AntiDupeService.ReleasePodiumLock(Player)

	return true
end

RevealNow.OnServerEvent:Connect(function(Player: Player)
	local Data = Synchronizer:Get(Player)
	if not Data then return end

	local FuseMachine = Data:Get("FuseMachine")
	if not FuseMachine or not FuseMachine.StartTime or FuseMachine.StartTime == 0 then return end

	local InstantReveals = Data:Get("FuseMachine.InstantReveals") or 0
	if InstantReveals > 0 then
		Data:Set("FuseMachine.InstantReveals", InstantReveals - 1)
		Data:Set("FuseMachine.FinishTime", workspace:GetServerTimeNow())
	end
end)

function FuseMachineService:AddLuck(Player: Player)
	local Data = Synchronizer:Get(Player)
	if not Data then return end

	Data:Set("FuseMachine.FuseLuckMultiplier", 5)

	-- Update the ReplicatedStorage attribute so the client UI shows the luck is active
	ReplicatedStorage:SetAttribute("FuseMachineLuck", 5)

	-- Set a timer attribute so the client can display the luck duration
	local LUCK_DURATION = 900 -- 15 minutes
	ReplicatedStorage:SetAttribute("FuseMachineLuckTimer", workspace:GetServerTimeNow() + LUCK_DURATION)

	NotificationService.Notify(Player, "You activated <font color='#FFD13B'>5x Fuse Luck</font> for 15 minutes!", 10, "Sounds.Sfx.Success")

	-- Auto-reset luck after duration
	task.delay(LUCK_DURATION, function()
		-- Only reset if no other luck is active (check current value)
		local currentLuck = Data:Get("FuseMachine.FuseLuckMultiplier") or 1
		if currentLuck == 5 then
			Data:Set("FuseMachine.FuseLuckMultiplier", 1)
			-- Only reset the attribute if no server event is boosting luck
			if ReplicatedStorage:GetAttribute("FuseMachineLuck") == 5 then
				ReplicatedStorage:SetAttribute("FuseMachineLuck", 1)
				ReplicatedStorage:SetAttribute("FuseMachineLuckTimer", nil)
			end
		end
	end)
end

function FuseMachineService:PurchaseRevealNow(Player: Player)
	local Data = Synchronizer:Get(Player)
	if not Data then return end

	local FuseMachine = Data:Get("FuseMachine")
	if not FuseMachine or not FuseMachine.StartTime or FuseMachine.StartTime == 0 then return end
	if FuseMachine.FinishTime and FuseMachine.FinishTime <= workspace:GetServerTimeNow() then return end

	Data:Set("FuseMachine.FinishTime", 0)

	task.spawn(function()
		ClaimBrainrot:InvokeClient(Player)
	end)
end
function FuseMachineService:ReplaceSecretFusion(oldName, newName)
	-- Refresh AnimalsDB to ensure we have the latest data
	RefreshAnimalsDB()

	-- Verify the new brainrot exists
	if not AnimalsDB[newName] then
		return false, "Fuse Machine ERROR : Please Report it In Our Discord [Error Code 24]"
	end
	-- Find and replace in the secret pool
	local found = false
	for i, name in ipairs(SECRET_POOL) do
		if name == oldName then
			SECRET_POOL[i] = newName
			found = true
			break
		end
	end
	if not found then
		return false, "Old name not found in secret fusion pool."
	end
	for i, name in ipairs(FUSION_BRAINROTS) do
		if name == oldName then
			FUSION_BRAINROTS[i] = newName
			break
		end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(function()
			UpdateFuseMachineData(player)
		end)
	end

	return true
end
--THIS SCRIPT WAS MADE BY https://discord.gg/Cv4J9mEUfj
function FuseMachineService:Start()
	for _, Player in Players:GetChildren() do
		local Data = Synchronizer:Wait(Player)
		if Data then
			local FuseMachine = Data:Get("FuseMachine")
			if not FuseMachine then
				Data:Set("FuseMachine", {
					OutputRarityOdds = {}, OutputTraitsOdds = {}, OutputMutationOdds = {},
					Cost = 0, StartTime = 0, FinishTime = 0, FuseLuckMultiplier = 1
				})
			end
			UpdateFuseMachineData(Player)
		end
	end
	Players.PlayerAdded:Connect(function(Player)
		local Data = Synchronizer:Wait(Player)
		if Data then
			local FuseMachine = Data:Get("FuseMachine")
			if not FuseMachine then
				Data:Set("FuseMachine", {
					OutputRarityOdds = {}, OutputTraitsOdds = {}, OutputMutationOdds = {},
					Cost = 0, StartTime = 0, FinishTime = 0, FuseLuckMultiplier = 1
				})
			end
			UpdateFuseMachineData(Player)
		end
	end)
end
function FuseMachineService:SetMachineType(fuseTypeName, brainrotCategory, modelName)
	-- Mettre à jour FUSION_BRAINROTS avec les noms de la nouvelle catégorie
	table.clear(FUSION_BRAINROTS)
	if type(brainrotCategory) == "table" then
		for name, _ in pairs(brainrotCategory) do
			table.insert(FUSION_BRAINROTS, name)
		end
	end

	-- Changer le modèle visible dans le workspace
	local fuseMachine = workspace:FindFirstChild("FuseMachine")
	if fuseMachine then
		local modelsFolder = fuseMachine:FindFirstChild("Models")
		if modelsFolder then
			-- Créer un dossier pour cacher les modèles non sélectionnés
			local hiddenFolder = fuseMachine:FindFirstChild("HiddenModels")
			if not hiddenFolder then
				hiddenFolder = Instance.new("Folder")
				hiddenFolder.Name = "HiddenModels"
				hiddenFolder.Parent = fuseMachine
			end

			-- Cacher tous les modèles actuels
			for _, model in ipairs(modelsFolder:GetChildren()) do
				if model:IsA("Model") and model.Name ~= modelName then
					model.Parent = hiddenFolder
				end
			end

			-- Afficher le modèle sélectionné (le déplacer depuis Hidden s'il y est)
			local selectedModel = hiddenFolder:FindFirstChild(modelName)
			if selectedModel then
				selectedModel.Parent = modelsFolder
			end
		end
	end

	-- Mettre à jour les données de tous les joueurs
	self:ForceUpdateAll()

	return true
end

function FuseMachineService:ForceUpdateAll()
	for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
		UpdateFuseMachineData(player)
	end
end
return FuseMachineService