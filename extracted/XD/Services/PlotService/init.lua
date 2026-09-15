local PlotService = {}

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local PlotsFolder = workspace:WaitForChild("Plots")
local PlotTemplate = script:WaitForChild("0")
local SkinsFolder = script:WaitForChild("Skins")

local PlotsCreated = false

local SkinService = require(ServerScriptService.Services.SkinService)
local NotificationService = require(ServerScriptService.Services.NotificationService)
local StealService = require(ServerScriptService.Services.StealService)
local MoneyService = require(ServerScriptService.Services.MoneyService)
local AnimalData = require(ReplicatedStorage.Datas.Animals)
local Rebirth = require(ReplicatedStorage.Datas.Rebirth)
local Mutations = require(ReplicatedStorage.Datas.Mutations)
local Net = require(ReplicatedStorage.Packages.Net)
local SharedAnimals = require(ReplicatedStorage.Shared.Animals)
local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)
local SharedGame = require(ReplicatedStorage.Shared.Game)
local ServerStorage = game:GetService("ServerStorage")
local LuckyBlocks = require(ServerStorage.Modules.LuckyBlocks)
local RebirthData = require(ReplicatedStorage.Datas.Rebirth)
local BasesData = require(ReplicatedStorage.Datas.Bases)

local AnimalModels = ReplicatedStorage.Models.Animals
local FirstFloor = ReplicatedStorage.Bases.FirstFloor

local CashCollected = Net:RemoteEvent("PlotService/CashCollected")
local ToggleFriends = Net:RemoteEvent("PlotService/ToggleFriends")
local ClaimCoins = Net:RemoteEvent("PlotService/ClaimCoins")
local Sell = Net:RemoteEvent("PlotService/Sell")
local Open = Net:RemoteEvent("PlotService/Open")

local Steal = Net:RemoteEvent("5aa39ea1-0c65-4fcf-aff9-b18a7ef277c3")
local StartedHoldingSteal = Net:RemoteEvent("b096e1ca-9c3a-453b-8b60-268b235083b9")
local _ = Net:RemoteEvent("5c8f0dd0-0f9e-44ba-8f9b-197958b661ab")

local MAX_OFFLINE_SECONDS = 24 * 60 * 60
local START_GRACE_PERIOD = 30
local BASE_LOCK_TIME = 60

local ActivePlotConnections = {} :: { [any]: string }
local PlotUpdateConnections = {} :: { [Player]: RBXScriptConnection }
local InitializedPlots = {}

local StealingMonitors = {} :: { [Player]: {connection: RBXScriptConnection?, cancelled: boolean} }

_G.playerPlots = {} :: { [number]: Model }

local PlotOwners = {} :: { [Model]: Player }

local CharacterAddedConnections = {}
local PlotTouchedConnections = {}

local HeadlessAnimations = {}

local function AnimateHeadless(plot)
	local targetNames = {
		Cube10 = true,
		Cube16 = true,
		Cube17 = true,
		Cube20 = true,
	}

	local motors = {}

	for _, obj in ipairs(plot:GetDescendants()) do
		if obj:IsA("Model") and obj.Name == "Headless" then
			print("Found Headless:", obj:GetFullName())

			for _, child in ipairs(obj:GetDescendants()) do
				if child:IsA("MeshPart") and targetNames[child.Name] then
					print("Found target cube:", child:GetFullName())

					local motor = child:FindFirstChildOfClass("Motor6D")
					if motor then
						print("Found motor in:", child.Name, motor.Name)
						table.insert(motors, {
							motor = motor,
							baseTransform = motor.Transform,
						})
					else
						warn("No Motor6D inside", child:GetFullName())
					end
				end
			end
		end
	end

	print("Motors found total:", #motors)

	if #motors == 0 then
		return
	end

	if HeadlessAnimations[plot] then
		HeadlessAnimations[plot]:Disconnect()
		HeadlessAnimations[plot] = nil
	end

	HeadlessAnimations[plot] = RunService.Heartbeat:Connect(function()
		local t = time()

		for i, data in ipairs(motors) do
			local offset = math.sin(t * 0.5) * 3
			data.motor.Transform = data.baseTransform * CFrame.new(0, offset, 0)
		end
	end)
end

function PlotService:RebuildBase(Player: Player)
	local PlayerChannel = Synchronizer:Get(Player)
	if not PlayerChannel then return end

	local Plot = PlotService.getPlot(Player)
	if not Plot then return end

	local RebirthLevel = PlayerChannel:Get("Rebirth") or 0
	local BaseData = BasesData[RebirthLevel]
	if not BaseData or not BaseData.Model then return end

	local BaseSkin = PlayerChannel:Get("Settings.Base Skin")
	local floorName = BaseData.Model.Name

	local BaseModel

	if BaseSkin == "Meowl" then
		local MeowlFolder = SkinsFolder:FindFirstChild("Meowl")
		if MeowlFolder then
			local MeowlFloor = MeowlFolder:FindFirstChild(floorName)
			if MeowlFloor then
				BaseModel = MeowlFloor
			end
		end
	end
	
	if BaseSkin == "Headless" then
		local HeadlessFolder = SkinsFolder:FindFirstChild("Headless")
		if HeadlessFolder then
			local HeadlessFloor = HeadlessFolder:FindFirstChild(floorName)
			if HeadlessFloor then
				BaseModel = HeadlessFloor
			end
		end
	end

	if BaseSkin == "Strawberry" then
		local StrawberryFolder = SkinsFolder:FindFirstChild("Strawberry")
		if StrawberryFolder then
			local StrawberryFloor = StrawberryFolder:FindFirstChild(floorName)
			if StrawberryFloor then
				BaseModel = StrawberryFloor
			end
		end
	end
	
	if BaseSkin == "Spyder" then
		local SpyderFolder = SkinsFolder:FindFirstChild("Spyder")
		if SpyderFolder then
			local SpyderFloor = SpyderFolder:FindFirstChild(floorName)
			if SpyderFloor then
				BaseModel = SpyderFloor
			end
		end
	end
	
	if BaseSkin == "Nito" then
		local NerdifyFolder = SkinsFolder:FindFirstChild("Nito")
		if NerdifyFolder then
			local NerdifyFloor = NerdifyFolder:FindFirstChild(floorName)
			if NerdifyFloor then
				BaseModel = NerdifyFloor
			end
		end
	end
	
	if BaseSkin == "Aurora" then
		local NerdifyFolder = SkinsFolder:FindFirstChild("Aurora")
		if NerdifyFolder then
			local NerdifyFloor = NerdifyFolder:FindFirstChild(floorName)
			if NerdifyFloor then
				BaseModel = NerdifyFloor
			end
		end
	end

	if BaseSkin == "Cursed" then
		local CursedFolder = SkinsFolder:FindFirstChild("Cursed")
		if CursedFolder then
			local CursedFloor = CursedFolder:FindFirstChild(floorName)
			if CursedFloor then
				BaseModel = CursedFloor
			end
		end
	end

	if BaseSkin == "Galaxy" then
		local GalaxyFolder = SkinsFolder:FindFirstChild("Galaxy")
		if GalaxyFolder then
			local GalaxyFloor = GalaxyFolder:FindFirstChild(floorName)
			if GalaxyFloor then
				BaseModel = GalaxyFloor
			end
		end
	end
	
	if BaseSkin == "Tiktok" then
		local GalaxyFolder = SkinsFolder:FindFirstChild("Tiktok")
		if GalaxyFolder then
			local GalaxyFloor = GalaxyFolder:FindFirstChild(floorName)
			if GalaxyFloor then
				BaseModel = GalaxyFloor
			end
		end
	end

	if BaseSkin == "Radioactive" then
		local RadioactiveFolder = SkinsFolder:FindFirstChild("Radioactive")
		if RadioactiveFolder then
			local RadioactiveFloor = RadioactiveFolder:FindFirstChild(floorName)
			if RadioactiveFloor then
				BaseModel = RadioactiveFloor
			end
		end
	end

	if BaseSkin == "Taco" then
		local TacoFolder = SkinsFolder:FindFirstChild("Taco")
		if TacoFolder then
			local TacoFloor = TacoFolder:FindFirstChild(floorName)
			if TacoFloor then
				BaseModel = TacoFloor
			end
		end
	end

	if BaseSkin == "Skibidi" then
		local SkibidiFolder = SkinsFolder:FindFirstChild("Skibidi")
		if SkibidiFolder then
			local SkibidiFloor = SkibidiFolder:FindFirstChild(floorName)
			if SkibidiFloor then
				BaseModel = SkibidiFloor
			end
		end
	end
	
	if BaseSkin == "Sypder" then
		local SkibidiFolder = SkinsFolder:FindFirstChild("Sypder")
		if SkibidiFolder then
			local SkibidiFloor = SkibidiFolder:FindFirstChild(floorName)
			if SkibidiFloor then
				BaseModel = SkibidiFloor
			end
		end
	end

	if BaseSkin == "Christmas" then
		local ChristmasFolder = SkinsFolder:FindFirstChild("Christmas")
		if ChristmasFolder then
			local ChristmasFloor = ChristmasFolder:FindFirstChild(floorName)
			if ChristmasFloor then
				BaseModel = ChristmasFloor
			end
		end
	end

	if BaseSkin == "Gingerbread" then
		local GingerbreadFolder = SkinsFolder:FindFirstChild("Gingerbread")
		if GingerbreadFolder then
			local GingerbreadFloor = GingerbreadFolder:FindFirstChild(floorName)
			if GingerbreadFloor then
				BaseModel = GingerbreadFloor
			end
		end
	end
	
	if BaseSkin == "Rose" then
		local RoseFolder = SkinsFolder:FindFirstChild("Rose")
		if RoseFolder then
			local RoseFloor = RoseFolder:FindFirstChild(floorName)
			if RoseFloor then
				BaseModel = RoseFloor
			end
		end
	end
	
	if BaseSkin == "Valentines" then
		local ValentinesFolder = SkinsFolder:FindFirstChild("Valentines")
		if ValentinesFolder then
			local ValentinesFloor = ValentinesFolder:FindFirstChild(floorName)
			if ValentinesFloor then
				BaseModel = ValentinesFloor
			end
		end
	end
	
	if BaseSkin == "Divine" then
		local DivineFolder = SkinsFolder:FindFirstChild("Divine")
		if DivineFolder then
			local DivineFloor = DivineFolder:FindFirstChild(floorName)
			if DivineFloor then
				BaseModel = DivineFloor
			end
		end
	end

	if BaseSkin == "Backroom" then
		local BackroomFolder = SkinsFolder:FindFirstChild("Backroom")
		if BackroomFolder then
			local BackroomFloor = BackroomFolder:FindFirstChild(floorName)
			if BackroomFloor then
				BaseModel = BackroomFloor
			end
		end
	end

	if not BaseModel and BaseSkin then
		local SkinFolder = SkinsFolder:FindFirstChild(BaseSkin)
		if SkinFolder then
			local SkinFloor = SkinFolder:FindFirstChild(floorName)
			if SkinFloor then
				BaseModel = SkinFloor
			end
		end
	end

	if not BaseModel then
		BaseModel = BaseData.Model
	end

	local NewPlot = BaseModel:Clone()
	PlotService.replacePlot(Player, NewPlot)
end

local BaseRequirements = {
	Strawberry = "Strawberry Elephant",
	Spyder = "Spyder Elephant",
	Skibidi = "Skibidi Toilet",
	Meowl = "Meowl",
	Headless = "Headless Horseman"
}

local function HasRequiredAnimal(Player, animalName)
	local PlayerChannel = Synchronizer:Get(Player)
	if not PlayerChannel then return false end

	local AnimalList = PlayerChannel:Get("AnimalPodiums")
	if not AnimalList then return false end

	for _, AnimalInfo in pairs(AnimalList) do
		if typeof(AnimalInfo) == "table" then
			if AnimalInfo.Index == animalName
				and not AnimalInfo.Steal then
				return true
			end
		end
	end

	return false
end

local function CreatePlotsFromGenerator()
	if PlotsCreated then return end
	PlotsCreated = true

	local generator = PlotsFolder:FindFirstChild("PlotGenerator")
	if not generator then
		warn("PlotGenerator not found")
		return
	end

	for _, marker in ipairs(generator:GetChildren()) do
		if not marker:IsA("BasePart") then continue end

		local order = tonumber(marker.Name)
		if not order then continue end

		local plot = PlotTemplate:Clone()
		plot.Name = HttpService:GenerateGUID(false)
		plot:SetAttribute("Order", order)
		plot:AddTag("Plot")

		plot:PivotTo(marker.CFrame * CFrame.new(0, -0.5, 0))
		plot.Parent = PlotsFolder
	end

	generator:Destroy()
end

local function GetPlayersInHitbox(Hitbox: BasePart): { number }
	local PlayersFound = {}
	local PlayerIds = {}

	local TouchingParts = workspace:GetPartsInPart(Hitbox)
	for _, Part in ipairs(TouchingParts) do
		local Character = Part.Parent
		if Character and Character:FindFirstChildOfClass("Humanoid") then
			local Player = Players:GetPlayerFromCharacter(Character)
			if Player and not PlayerIds[Player.UserId] then
				table.insert(PlayersFound, Player.UserId)
				PlayerIds[Player.UserId] = true
			end
		end
	end

	return PlayersFound
end

function PlotService.getPlot(Player)
	return _G.playerPlots[Player.UserId]
end

local function MonitorStealing(Player: Player)
	if StealingMonitors[Player] then
		if StealingMonitors[Player].connection then
			StealingMonitors[Player].connection:Disconnect()
		end
		StealingMonitors[Player] = nil
	end

	local Plot = PlotService.getPlot(Player)
	if not Plot then
		return
	end

	local DeliveryHitboxes = {}
	for _, Part in Plot:GetChildren() do
		if Part.Name == "DeliveryHitbox" then
			table.insert(DeliveryHitboxes, Part)
		end
	end

	if #DeliveryHitboxes == 0 then
		warn("No DeliveryHitbox found for player:", Player.Name)
		return
	end

	StealingMonitors[Player] = {
		cancelled = false,
		connection = nil
	}

	local Connection = RunService.Heartbeat:Connect(function()
		if StealingMonitors[Player] and StealingMonitors[Player].cancelled then
			return
		end

		if not Player:GetAttribute("Stealing") then
			if StealingMonitors[Player] and StealingMonitors[Player].connection then
				StealingMonitors[Player].connection:Disconnect()
				StealingMonitors[Player] = nil
			end
			return
		end

		local Character = Player.Character
		if not Character or not Character:FindFirstChild("HumanoidRootPart") then
			return
		end

		local OverlapParams = OverlapParams.new()
		OverlapParams.FilterDescendantsInstances = DeliveryHitboxes
		OverlapParams.FilterType = Enum.RaycastFilterType.Include
		OverlapParams.MaxParts = 1

		local PlayerPosition = Character:GetPivot().Position
		local PartsInBox = workspace:GetPartBoundsInBox(
			CFrame.new(PlayerPosition), 
			Vector3.new(4, 4, 2), 
			OverlapParams
		)

		if #PartsInBox > 0 then
			StealService:CompleteSteal(Player)
			PlotService.RemoveFromQueue(Player) 

			if StealingMonitors[Player] and StealingMonitors[Player].connection then
				StealingMonitors[Player].connection:Disconnect()
				StealingMonitors[Player] = nil
			end
		end
	end)

	StealingMonitors[Player].connection = Connection
end

function PlotService.CancelStealing(Player: Player)
	if StealingMonitors[Player] then
		StealingMonitors[Player].cancelled = true
		if StealingMonitors[Player].connection then
			StealingMonitors[Player].connection:Disconnect()
		end
		StealingMonitors[Player] = nil
		PlotService.RemoveFromQueue(Player)

		if StealService.CancelSteal then
			StealService:CancelSteal(Player)
		end
	end
end

local function CleanupPlotConnections(Plot: Model)
	local Connections = PlotTouchedConnections[Plot]
	if Connections then
		for _, Conn in ipairs(Connections) do
			Conn:Disconnect()
		end
		PlotTouchedConnections[Plot] = nil
	end
end

function PlotService:GetBaseMultiplier(Player: Player)
	local Rebirths = require(ReplicatedStorage.Datas.Rebirth)
	local Mutations = require(ReplicatedStorage.Datas.Mutations)
	local Plot = PlotService.getPlot(Player)
	local PlayerChannel = Synchronizer:Get(Player)

	if not Plot or not PlayerChannel then
		return
	end

	local PlotChannel = Synchronizer:Get(Plot.Name)

	if not PlotChannel then
		return
	end

	local RebirthLevel = PlayerChannel:Get("Rebirth")

	local TotalMultiplier = 1
	local RebirthData = Rebirths[RebirthLevel]
	if RebirthData and RebirthData.Rewards and RebirthData.Rewards.Multiplier then
		TotalMultiplier = TotalMultiplier + RebirthData.Rewards.Multiplier
	end

	local Index = PlayerChannel:Get("Index") or {}
	local MutationKeys = { Default = true, Gold = true, Diamond = true, Rainbow = true, Candy = true }

	local Animals = require(ReplicatedStorage.Datas.Animals)
	local CompletedSets = 0

	if CompletedSets > 0 then
		TotalMultiplier = TotalMultiplier + 0.5 * CompletedSets
	end

	return TotalMultiplier
end

function PlotService.replacePlot(Player: Player, NewPlotModel: any): any
	local OldPlot: Model = PlotService.getPlot(Player)
	if not OldPlot then
		return
	end

	local PlotName = OldPlot.Name
	local PlotCFrame = OldPlot:GetPivot()

	CleanupPlotConnections(OldPlot)
	PlotOwners[OldPlot] = nil

	local PlayerChannel = Synchronizer:Get(Player)
	if not PlayerChannel then
		return
	end

	local RebirthLevel = PlayerChannel:Get("Rebirth") or 0
	local BaseData = BasesData[RebirthLevel]

	local AnimalPodiumsFolder = NewPlotModel:FindFirstChild("AnimalPodiums")

	if AnimalPodiumsFolder and BaseData and BaseData.MaxAnimals then
		local Podiums = AnimalPodiumsFolder:GetChildren()

		for _, Podium in pairs(Podiums) do
			local PodiumIndex = tonumber(Podium.Name)

			if PodiumIndex and PodiumIndex > BaseData.MaxAnimals then
				Podium:Destroy()
			end
		end
	end

	PlotService.assignPlot(NewPlotModel, Player, PlotName)

	for _, Main in pairs(NewPlotModel.Unlock:GetDescendants()) do
		if Main.Name == "Main" then
			Main.UnlockBase.Enabled = false
		end
	end

	if NewPlotModel.PrimaryPart then
		NewPlotModel.PrimaryPart.Anchored = true
	end

	NewPlotModel:PivotTo(PlotCFrame)
	NewPlotModel.Parent = workspace.Plots
	OldPlot:Destroy()

	NewPlotModel:SetAttribute("Tier", RebirthLevel)

	local MultiplierValue = 1
	if RebirthLevel > 0 then
		MultiplierValue = PlotService:GetBaseMultiplier(Player) or 1
	end

	if NewPlotModel:FindFirstChild("Multiplier") and NewPlotModel.Multiplier:FindFirstChild("Main") then
		NewPlotModel.Multiplier.Main.Amount.Text = string.format("x%d", MultiplierValue)
	end

	NewPlotModel:SetAttribute("Loaded", true)

	task.defer(function()
		local Skin = PlayerChannel:Get("Settings.Base Skin")
		local ModelBasedSkins = {Cyber=true,Headless=true,Meowl=true,Strawberry=true,Spyder=true,Skibidi=true,Christmas=true,Gingerbread=true,Rose=true,Valentines=true,Divine=true,Cursed=true,Galaxy=true,Radioactive=true,Taco=true,Backroom=true}
		if Skin and not ModelBasedSkins[Skin] then
			SkinService:Apply(Skin, NewPlotModel)
		end
	end)

	return NewPlotModel
end

function PlotService.resetPlot(PlotToReset: Model)
	if not PlotToReset or not PlotToReset.Parent then
		return
	end

	local PlotCFrame = PlotToReset:GetPivot()
	local PlotName = PlotToReset.Name

	CleanupPlotConnections(PlotToReset)
	PlotOwners[PlotToReset] = nil

	local NewDefaultPlot = FirstFloor:Clone()

	if NewDefaultPlot.PrimaryPart then
		NewDefaultPlot.PrimaryPart.Anchored = true
	end

	NewDefaultPlot.Name = PlotName
	NewDefaultPlot.PlotSign.SurfaceGui.Frame.TextLabel.Text = "Empty Base"
	NewDefaultPlot.PlotSign.YourBase.Enabled = false
	NewDefaultPlot:SetAttribute("Tier", 0)
	NewDefaultPlot:AddTag("Plot")

	local Multiplier = NewDefaultPlot:FindFirstChild("Multiplier")
	if Multiplier then
		Multiplier.Main.Enabled = false
	end

	for _, Main in pairs(NewDefaultPlot.Unlock:GetDescendants()) do
		if Main.Name == "Main" then
			Main.UnlockBase.Enabled = false
		end
	end

	for _, Laser in pairs(NewDefaultPlot.Laser:GetDescendants()) do
		if Laser:IsA("BasePart") then
			Laser.Transparency = 1
		end
	end

	NewDefaultPlot:PivotTo(PlotCFrame)
	NewDefaultPlot.Parent = workspace.Plots
	PlotToReset:Destroy()

	NewDefaultPlot:SetAttribute("Loaded", true)
end

function PlotService.getFreePlot()
	local Plots = workspace.Plots:GetChildren()

	table.sort(Plots, function(a, b)
		return (a:GetAttribute("Order") or 0) < (b:GetAttribute("Order") or 0)
	end)

	for _, Plot in ipairs(Plots) do
		if not PlotOwners[Plot] then
			return Plot
		end
	end

	return nil
end

function PlotService.assignPlot(Plot: any, Player: Player, PlotName: string?)
	local PlayerChannel = Synchronizer:Get(Player)
	if not PlayerChannel then
		return
	end

	if PlotUpdateConnections[Player] then
		PlotUpdateConnections[Player]:Disconnect()
		PlotUpdateConnections[Player] = nil
	end

	local signText = Player and string.format("%s's Base", Player.DisplayName) or "Empty Base"
	Plot.PlotSign.SurfaceGui.Frame.TextLabel.Text = signText
	Plot.Name = HttpService:GenerateGUID(false)
	Plot.PlotSign.YourBase.Enabled = false
	-- Mettre à jour le SkinPlotSign si présent (ex: skin Cyber)
	local SkinPlotSign = Plot:FindFirstChild("SkinPlotSign")
	if SkinPlotSign then
		local SkinSurfaceGui = SkinPlotSign:FindFirstChild("SurfaceGui")
		if SkinSurfaceGui then
			local frame = SkinSurfaceGui:FindFirstChild("Frame")
			if frame then
				local label = frame:FindFirstChild("TextLabel")
				if label then label.Text = signText end
			end
		end
	end

	local Skin = PlayerChannel:Get("Settings.Base Skin")
	local ModelBasedSkins = {Cyber=true,Headless=true,Meowl=true,Strawberry=true,Skibidi=true,Christmas=true,Gingerbread=true,Rose=true,Valentines=true,Divine=true,Cursed=true,Galaxy=true,Radioactive=true,Taco=true,Backroom=true}
	if not ModelBasedSkins[Skin] then
		SkinService:Apply(Skin, Plot)
	end

	_G.playerPlots[Player.UserId] = Plot
	PlotOwners[Plot] = Player

	local GracePeriod = START_GRACE_PERIOD

	-- Si le plot a des lasers invisibles par défaut (ex: Cyber), les rendre visibles pour la grace period
	if Plot:FindFirstChild("Laser") then
		local hasInvisibleLasers = false
		for _, Laser in pairs(Plot.Laser:GetDescendants()) do
			if Laser:IsA("BasePart") and Laser.Transparency == 1 then
				hasInvisibleLasers = true
				break
			end
		end
		if hasInvisibleLasers then
			for _, Laser in pairs(Plot.Laser:GetDescendants()) do
				if Laser:IsA("BasePart") then
					Laser.Transparency = 0
				end
			end
		end
	end

	local InitialData = {
		Owner = Player,
		AnimalList = PlayerChannel:Get("AnimalPodiums") or {},
		FriendsAllowed = false,
		BlockEndTime = os.time() + GracePeriod,
		BlockEndTimeFirstFloor = workspace:GetServerTimeNow() + GracePeriod,
		BlockEndTimeSecondFloor = workspace:GetServerTimeNow() + GracePeriod,
		BlockEndTimeThirdFloor = workspace:GetServerTimeNow() + GracePeriod,
		BlockedDelayTime = workspace:GetServerTimeNow() + GracePeriod,
	}

	local PlotChannel = Synchronizer:Get(Plot.Name)
	if PlotChannel then
		for Key, Value in pairs(InitialData) do
			PlotChannel:Set(Key, Value)
		end
	else
		PlotChannel = Synchronizer:Create(Plot.Name, InitialData)
	end

	task.delay(GracePeriod, function()
		if Player and Plot:FindFirstChild("Laser") and PlotChannel and getmetatable(PlotChannel) then
			local BlockEnd = PlotChannel:Get("BlockEndTime")

			if not BlockEnd or os.time() >= BlockEnd then
				PlotChannel:Set("GrandfatheredThieves", nil)
				PlotChannel:Set("BlockEndTime", nil)
				PlotChannel:Set("BlockEndTimeFirstFloor", nil)
				PlotChannel:Set("BlockEndTimeSecondFloor", nil)
				PlotChannel:Set("BlockEndTimeThirdFloor", nil)
				PlotChannel:Set("BlockedDelayTime", nil)

				for _, Laser in pairs(Plot.Laser:GetDescendants()) do
					if Laser:IsA("BasePart") then
						Laser.Transparency = 1
					end
				end
			end
		end
	end)

	local function OnPodiumsChanged()
		local CurrentPodiums = PlayerChannel:Get("AnimalPodiums")

		-- BUG FIX: Preserve active Steal flags before overwriting AnimalList
		-- When a player is stealing from this plot, the Steal flag is set on the plot's AnimalList.
		-- Overwriting AnimalList with AnimalPodiums would erase those flags, allowing
		-- another player to steal the same brainrot that's already being carried.
		local CurrentAnimalList = PlotChannel:Get("AnimalList") or {}
		local PreservedStealFlags = {}
		for idx, animal in pairs(CurrentAnimalList) do
			if type(animal) == "table" and animal.Steal and animal.Steal ~= false then
				PreservedStealFlags[idx] = {
					Steal = animal.Steal,
					Stolen = animal.Stolen,
					StealText = animal.StealText,
				}
			end
		end

		PlotChannel:Set("AnimalList", CurrentPodiums)

		-- Restore preserved Steal flags so ongoing steals are not broken
		for idx, stealData in pairs(PreservedStealFlags) do
			PlotChannel:Set(string.format("AnimalList.%d.Steal", idx), stealData.Steal)
			PlotChannel:Set(string.format("AnimalList.%d.Stolen", idx), stealData.Stolen)
			if stealData.StealText then
				PlotChannel:Set(string.format("AnimalList.%d.StealText", idx), stealData.StealText)
			end
		end

		-- Nettoyer les Steal résiduels pour éviter les animaux bloqués
		-- Only clear Steal flags that are NOT actively being stolen (not in PreservedStealFlags)
		if CurrentPodiums then
			for idx, podium in pairs(CurrentPodiums) do
				if type(podium) == 'table' and podium.Steal and not PreservedStealFlags[idx] then
					PlotChannel:Set(string.format('AnimalList.%d.Steal', idx), false)
					PlotChannel:Set(string.format('AnimalList.%d.Stolen', idx), false)
				end
			end
		end

		-- Vérifier si des rewards en attente peuvent être donnés maintenant
		local pending = PlayerChannel:Get("PendingSpinRewards")
		if not pending or #pending == 0 then return end

		local freePodium = PlotService.getFreePodium(Player)
		if not freePodium then return end

		-- Donner le premier reward en attente
		local reward = table.remove(pending, 1)
		local podiumIndex = tonumber(freePodium.Name)
		if podiumIndex and reward then
			local AnimalPodiums = PlayerChannel:Get("AnimalPodiums") or {}
			AnimalPodiums[podiumIndex] = {
				Index       = reward.Index,
				LastCollect = os.time(),
				Mutation    = reward.Mutation,
				Traits      = nil,
				Timer       = reward.Timer,
			}
			PlayerChannel:Set("AnimalPodiums", AnimalPodiums)
			PlayerChannel:Set("AnimalAddedOrRemoved", true)
			PlayerChannel:Set("PendingSpinRewards", pending)

			-- Notifier le joueur
			local NotificationService = require(ServerScriptService.Services.NotificationService)
			NotificationService.Success(Player,
				string.format("🎰 <b>%s</b> de la spin a été ajouté à ta base !", reward.Index))
		end
	end

	PlotUpdateConnections[Player] = PlayerChannel:OnChanged("AnimalAddedOrRemoved", function()
		OnPodiumsChanged()

		local currentSkin = PlayerChannel:Get("Settings.Base Skin")
		local requiredAnimal = BaseRequirements[currentSkin]

		if requiredAnimal then
			if not HasRequiredAnimal(Player, requiredAnimal) then
				PlayerChannel:Set("Settings.Base Skin", "Normal")
				PlotService:RebuildBase(Player)
			end
		end
	end)

	if PlotChannel then
		for _, Player: Player in pairs(Players:GetPlayers()) do
			PlotChannel:AddListener(Player)
		end

		ActivePlotConnections[PlotChannel] = Player.Name
	end

	local CurrentRebirth = PlayerChannel:Get("Rebirth")
	if not CurrentRebirth then
		return
	end

	local RebirthData = Rebirth[CurrentRebirth]
	if RebirthData then
		local MultiplierValue = 1
		if CurrentRebirth > 0 then
			MultiplierValue = PlotService:GetBaseMultiplier(Player) or 1
		end

		if Plot:FindFirstChild("Multiplier") and Plot.Multiplier:FindFirstChild("Main") then
			Plot.Multiplier.Main.Amount.Text = string.format("x%d", MultiplierValue)
		end
	end
	Plot:AddTag("Plot")
end

_G.playerQueue = _G.playerQueue or {} :: { [number]: {number} }

function PlotService.getFreePodium(Player): Model?
	local Plot = PlotService.getPlot(Player) :: any
	if not Plot then
		warn("GetFreePodium: Could not find a plot for player: " .. Player.Name)
		return
	end

	local PlayerChannel = Synchronizer:Get(Player)
	if not PlayerChannel then
		warn("GetFreePodium: Could not find a player channel for: " .. Player.Name)
		return
	end

	local AnimalData = PlayerChannel:Get("AnimalPodiums") or {}

	do
		local queue = _G.playerQueue[Player.UserId]
		if queue then
			for i = #queue, 1, -1 do
				local index = queue[i]
				if AnimalData[index] == "Empty" or AnimalData[index] == nil then
					table.remove(queue, i)
				end
			end

			if #queue == 0 then
				_G.playerQueue[Player.UserId] = nil
			end
		end
	end

	local AllPodiums = Plot.AnimalPodiums:GetChildren()

	table.sort(AllPodiums, function(A, B)
		return tonumber(A.Name) < tonumber(B.Name)
	end)

	local emptyCount = 0
	local queuedCount = #(_G.playerQueue[Player.UserId] or {})
	for _, Podium in ipairs(AllPodiums) do
		local PodiumIndex = tonumber(Podium.Name)
		if not PodiumIndex then
			continue
		end
		local PodiumData = AnimalData[PodiumIndex]
		if PodiumData == "Empty" or PodiumData == nil then
			emptyCount += 1
		end
	end

	if emptyCount - queuedCount <= 0 then
		return nil
	end

	for _, Podium in ipairs(AllPodiums) do
		local PodiumIndex = tonumber(Podium.Name)
		if not PodiumIndex then
			continue
		end

		local PodiumData = AnimalData[PodiumIndex]
		if PodiumData == "Empty" or PodiumData == nil then
			local isQueued = false
			local playerQueue = _G.playerQueue[Player.UserId] or {}
			for _, queuedIndex in ipairs(playerQueue) do
				if queuedIndex == PodiumIndex then
					isQueued = true
					break
				end
			end
			if not isQueued then
				return Podium
			end
		end
	end

	return nil
end

function PlotService:IsBaseFull(Player: Player): boolean
	local Plot = PlotService.getPlot(Player)
	if not Plot then
		return true
	end

	local PlayerChannel = Synchronizer:Get(Player)
	if not PlayerChannel then
		return true
	end

	local AnimalData = PlayerChannel:Get("AnimalPodiums") or {}
	local queuedCount = #(_G.playerQueue[Player.UserId] or {})

	local AllPodiums = Plot.AnimalPodiums:GetChildren()

	local emptyCount = 0
	for _, Podium in ipairs(AllPodiums) do
		local PodiumIndex = tonumber(Podium.Name)
		if not PodiumIndex then
			continue
		end

		local PodiumData = AnimalData[PodiumIndex]
		if PodiumData == "Empty" or PodiumData == nil then
			emptyCount += 1
		end
	end

	return emptyCount - queuedCount <= 0
end

function PlotService.AddToQueue(Player: Player, plotNumber: number)
	if not plotNumber then
		warn("AddToQueue: plotNumber is nil for player " .. Player.Name)
		return
	end

	local PlayerChannel = Synchronizer:Get(Player)
	if not PlayerChannel then
		warn("AddToQueue: Could not find player channel for " .. Player.Name)
		return
	end

	local AnimalData = PlayerChannel:Get("AnimalPodiums") or {}
	if AnimalData[plotNumber] and AnimalData[plotNumber] ~= "Empty" then
		warn("AddToQueue: Podium " .. plotNumber .. " is not empty for player " .. Player.Name)
		return
	end

	_G.playerQueue[Player.UserId] = _G.playerQueue[Player.UserId] or {}
	table.insert(_G.playerQueue[Player.UserId], plotNumber)
end

function PlotService.RemoveFromQueue(Player: Player, plotNumber: number?)
	if not _G.playerQueue[Player.UserId] then
		return
	end

	if plotNumber then
		local queue = _G.playerQueue[Player.UserId]
		for i, queuedIndex in ipairs(queue) do
			if queuedIndex == plotNumber then
				table.remove(queue, i)
				break
			end
		end
		if #queue == 0 then
			_G.playerQueue[Player.UserId] = nil
		end
	else
		_G.playerQueue[Player.UserId] = nil
	end
end

function PlotService.LockBase(Player: Player, Override: boolean)
	local Plot = PlotService.getPlot(Player)
	local PlayerChannel = Synchronizer:Get(Player)

	if not Plot or not PlayerChannel then
		return
	end

	local PlotChannel = Synchronizer:Get(Plot.Name)

	if not PlotChannel then
		return
	end

	local CurrentTime = os.time()
	local BlockEndTime = PlotChannel:Get("BlockEndTime")
	if BlockEndTime and CurrentTime < BlockEndTime and not Override then
		NotificationService.Error(Player, "Your base is already locked!")
		return
	end

	local RebirthLevel = PlayerChannel:Get("Rebirth")
	local ExtraTime = RebirthData[RebirthLevel] and RebirthData[RebirthLevel].Rewards.AdditionalLockTime or 0
	local TotalTime = BASE_LOCK_TIME + ExtraTime

	local StealHitbox = Plot:FindFirstChild("StealHitbox")
	if StealHitbox then
		local PlayersToGrandfather = GetPlayersInHitbox(StealHitbox)
		PlotChannel:Set("GrandfatheredThieves", PlayersToGrandfather)
	end

	PlotChannel:Set("BlockEndTime", os.time() + TotalTime)
	PlotChannel:Set("BlockEndTimeFirstFloor", workspace:GetServerTimeNow() + TotalTime)
	PlotChannel:Set("BlockEndTimeSecondFloor", workspace:GetServerTimeNow() + TotalTime)
	PlotChannel:Set("BlockEndTimeThirdFloor", workspace:GetServerTimeNow() + TotalTime)
	PlotChannel:Set("BlockedDelayTime", workspace:GetServerTimeNow() + TotalTime)

	for _, Laser: Instance in pairs(Plot.Laser:GetDescendants()) do
		if Laser:IsA("BasePart") then
			Laser.Transparency = 0
		end
	end

	NotificationService.Success(Player, string.format("You locked your base for %d Seconds!", TotalTime))

	task.wait(TotalTime)

	if Player and PlotChannel and getmetatable(PlotChannel) and Plot:FindFirstChild("Laser") then
		PlotChannel:Set("GrandfatheredThieves", nil)
		PlotChannel:Set("BlockEndTime", nil)
		PlotChannel:Set("BlockEndTimeFirstFloor", nil)
		PlotChannel:Set("BlockEndTimeSecondFloor", nil)
		PlotChannel:Set("BlockEndTimeThirdFloor", nil)
		PlotChannel:Set("BlockedDelayTime", nil)

		for _, Laser: Instance in pairs(Plot.Laser:GetDescendants()) do
			if Laser:IsA("BasePart") then
				Laser.Transparency = 1
			end
		end
	end
end

local function Init(Plot: Model)
	if InitializedPlots[Plot] then return end
	if Plot.Name == "PlotGenerator" or not Plot:FindFirstChild("Purchases") then
		return
	end

	InitializedPlots[Plot] = true

	PlotTouchedConnections[Plot] = {}

	local Alerted = os.time()

	local PlotChannel = Synchronizer:Get(Plot.Name)
	if PlotChannel then
		PlotChannel:Set("GrandfatheredThieves", nil)
	end

	for _, PlotBlock: any in pairs(Plot.Purchases:GetChildren()) do
		if PlotBlock:IsA("Model") then
			local Connection = PlotBlock.Hitbox.Touched:Connect(function(Hit)
				local Player = Players:GetPlayerFromCharacter(Hit.Parent)

				local Owner = PlotOwners[Plot]
				if not Player or Player ~= Owner then
					return
				end

				if not PlotChannel then
					return
				end

				local PlayerChannel = Synchronizer:Get(Player)
				if not PlayerChannel then
					return
				end

				if os.time() - Alerted < 2 then
					return
				end

				Alerted = os.time()
				PlotService.LockBase(Player, false)
			end)

			table.insert(PlotTouchedConnections[Plot], Connection)
		end
	end
end

function PlotService.AddAnimalOnPlotOrQueue(Player: Player, animalName: string, mutation: string?, traits: any?)
	local AnimalService = require(ServerScriptService.Services.AnimalService)
	local ok, err = pcall(function()
		AnimalService.spawnAnimalInBase(Player, animalName, mutation, traits)
	end)
	if not ok then
		warn("[PlotService] AddAnimalOnPlotOrQueue error:", err)
	end
end

function PlotService:Start()
	workspace.Plots.ChildAdded:Connect(Init)
	for _, Plot in ipairs(workspace.Plots:GetChildren()) do
		Init(Plot)
	end
end


Steal.OnServerEvent:Connect(function(Player: Player, _, _, VictimPlotUID: string, PodiumIndex: number)
	local VictimPlotChannel = Synchronizer:Get(VictimPlotUID)
	if not VictimPlotChannel then return end
	local VictimPlayer = VictimPlotChannel:Get("Owner") :: Player
	if not VictimPlayer then return end
	local Plot = PlotService.getPlot(VictimPlayer)
	if not Plot then return end
	local Podium = PlotService.getFreePodium(Player)
	if not Podium then
		NotificationService.Error(Player, "You need more room in your base to steal a brainrot.")
		return
	end
	local StealHitbox = Plot:FindFirstChild("StealHitbox") :: BasePart
	if not StealHitbox then return end
	local Character = Player.Character
	if not Character then return end
	local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
	if not HumanoidRootPart then return end
	local OverlapParams = OverlapParams.new()
	OverlapParams.FilterDescendantsInstances = {StealHitbox}
	OverlapParams.FilterType = Enum.RaycastFilterType.Include
	OverlapParams.MaxParts = 1
	local HRPPosition = HumanoidRootPart.Position
	local PartsInBox = workspace:GetPartBoundsInBox(CFrame.new(HRPPosition), HumanoidRootPart.Size, OverlapParams)
	if #PartsInBox == 0 then return end
	local AnimalList = VictimPlotChannel:Get("AnimalList")
	local AnimalInfo = AnimalList and AnimalList[PodiumIndex]
	if AnimalInfo and AnimalInfo.Machine and AnimalInfo.Machine.Active == true then return end
	StealService:StartSteal(Player, VictimPlotUID, PodiumIndex)
	MonitorStealing(Player)
end)

ClaimCoins.OnServerEvent:Connect(function(Player: Player, PodiumIndex: number)
	local PlayerChannel = Synchronizer:Get(Player)
	assert(PlayerChannel)
	local AnimalList = PlayerChannel:Get("AnimalPodiums")
	if not AnimalList or typeof(AnimalList[PodiumIndex]) ~= "table" then return end
	local AnimalInfo = AnimalList[PodiumIndex]
	if not AnimalInfo then return end
	if AnimalInfo.Machine then return end
	local TimeNow = workspace:GetServerTimeNow()
	local TimeElapsed = math.floor(TimeNow - AnimalInfo.LastCollect)
	if TimeElapsed <= 0 then return end
	local Generation = SharedAnimals:GetGeneration(AnimalInfo.Index, AnimalInfo.Mutation, AnimalInfo.Traits, Player)
	local MoneyGained = TimeElapsed * Generation
	if AnimalInfo.OfflineGain and AnimalInfo.OfflineGain > 0 then
		MoneyGained += AnimalInfo.OfflineGain * Generation
		AnimalInfo.OfflineGain = nil
	end
	MoneyService:Add(Player, MoneyGained)
	AnimalInfo.LastCollect = TimeNow
	PlayerChannel:Set("AnimalPodiums", AnimalList)
	PlayerChannel:Set("AnimalAddedOrRemoved", true)
	CashCollected:FireClient(Player)
end)

Sell.OnServerEvent:Connect(function(Player: Player, PodiumIndex: number)
	local PlayerChannel = Synchronizer:Get(Player)
	if not PlayerChannel then return end
	local AnimalList = PlayerChannel:Get("AnimalPodiums")
	if not AnimalList or typeof(AnimalList[PodiumIndex]) ~= "table" then return end
	local AnimalInfo = AnimalList[PodiumIndex]
	if AnimalInfo.Steal then return end
	local Price = AnimalData[AnimalInfo.Index].Price or 0
	MoneyService:Add(Player, math.round(Price / 2))
	AnimalList[PodiumIndex] = "Empty"
	PlotService.RemoveFromQueue(Player, PodiumIndex)
	PlayerChannel:Set("AnimalPodiums", AnimalList)
	PlayerChannel:Set("AnimalAddedOrRemoved", true)
end)

Open.OnServerEvent:Connect(function(Player: Player, PodiumIndex: number)
	local PlayerChannel = Synchronizer:Get(Player)
	if not PlayerChannel then return end
	local Plot = PlotService.getPlot(Player)
	if not Plot then return end
	local AnimalList = PlayerChannel:Get("AnimalPodiums")
	if not AnimalList or typeof(AnimalList[PodiumIndex]) ~= "table" then return end
	local LuckyBlockInfo = AnimalList[PodiumIndex]
	if LuckyBlockInfo.Steal then return end
	local blockName = LuckyBlockInfo.Index
	local ForcedAnimal = PlayerChannel:Get("ForcedLuckyAnimal")
	local WinningAnimalName
	if ForcedAnimal then
		WinningAnimalName = ForcedAnimal
		PlayerChannel:Set("ForcedLuckyAnimal", nil)
	else
		WinningAnimalName = LuckyBlocks.Roll(blockName)
	end
	if not WinningAnimalName then return end
	local NewAnimalInfo = {
		Index = WinningAnimalName,
		LastCollect = workspace:GetServerTimeNow(),
		Mutation = LuckyBlockInfo.Mutation,
		Traits = LuckyBlockInfo.Traits,
	}
	AnimalList[PodiumIndex] = NewAnimalInfo
	PlayerChannel:Set("AnimalPodiums", AnimalList)
	PlayerChannel:Set("AnimalAddedOrRemoved", true)
	Open:FireAllClients(Plot.Name, PodiumIndex, blockName, NewAnimalInfo.Index, NewAnimalInfo.Mutation, NewAnimalInfo.Traits)
end)

ToggleFriends.OnServerEvent:Connect(function(Player: Player)
	local Plot = PlotService.getPlot(Player)
	if not Plot then return end
	local PlotChannel = Synchronizer:Get(Plot.Name)
	if not PlotChannel then return end
	local CurrentStatus = PlotChannel:Get("FriendsAllowed")
	PlotChannel:Set("FriendsAllowed", not CurrentStatus)
end)


-- Surveillance des podiums fake (dispawn quand joueur s'approche)
local FakePodiumMonitors = {}

local function startFakePodiumMonitor(Player: Player)
	if FakePodiumMonitors[Player] then return end
	local PlayerChannel = Synchronizer:Get(Player)
	if not PlayerChannel then return end
	FakePodiumMonitors[Player] = task.spawn(function()
		while Player and Player.Parent do
			task.wait(0.5)
			local character = Player.Character
			if not character then continue end
			local hrp = character:FindFirstChild("HumanoidRootPart")
			if not hrp then continue end
			local plot = PlotService.getPlot(Player)
			if not plot then continue end
			local AnimalPodiums = PlayerChannel:Get("AnimalPodiums") or {}
			local changed = false
			for idx, pod in pairs(AnimalPodiums) do
				if type(pod) == "table" and pod.IsFake and pod.IsFakeSpawnTime and (os.clock() - pod.IsFakeSpawnTime) > 5 then
					local podiumPart = plot.AnimalPodiums:FindFirstChild(tostring(idx))
					if podiumPart then
						local dist = (hrp.Position - podiumPart.Position).Magnitude
						if dist <= 15 then
							AnimalPodiums[idx] = "Empty"
							changed = true
						end
					end
				end
			end
			if changed then
				PlayerChannel:Set("AnimalPodiums", AnimalPodiums)
				PlayerChannel:Set("AnimalAddedOrRemoved", true)
			end
		end
	end)
end

function PlayerAdded(Player: Player)
	local PlayerChannel = Synchronizer:Wait(Player)
	CreatePlotsFromGenerator()
	assert(PlayerChannel)

	PlayerChannel:OnChanged("Settings.Base Skin", function(newSkin)
		if not newSkin then return end
		PlotService:RebuildBase(Player)
	end)

	PlayerChannel:OnChanged("Rebirth", function()
		PlotService:RebuildBase(Player)
	end)

	local LastLogout = PlayerChannel:Get("LastLogoutTime")
	if LastLogout then
		local OfflineDuration = os.time() - LastLogout
		OfflineDuration = math.min(OfflineDuration, MAX_OFFLINE_SECONDS)
		if OfflineDuration > 0 then
			local AnimalList = PlayerChannel:Get("AnimalPodiums")
			local HasChanges = false
			if AnimalList then
				for _, AnimalInfo in pairs(AnimalList) do
					if typeof(AnimalInfo) == "table" and AnimalInfo.LastCollect then
						AnimalInfo.OfflineGain = (AnimalInfo.OfflineGain or 0) + OfflineDuration
						AnimalInfo.LastCollect += OfflineDuration
						HasChanges = true
					end
				end
			end
			if HasChanges then
				PlayerChannel:Set("AnimalPodiums", AnimalList)
			end
		end
	end

	for Base in pairs(ActivePlotConnections) do
		if Base and type(Base.AddListener) == "function" then
			task.spawn(function()
				Base:AddListener(Player)
			end)
		end
	end

	local tempSpawnPos = Vector3.new(65, 60, 355)
	local tempRespawnConn
	tempRespawnConn = Player.CharacterAdded:Connect(function(char)
		local hrp = char:WaitForChild("HumanoidRootPart", 5)
		if hrp then
			task.wait(0.2)
			hrp.CFrame = CFrame.new(tempSpawnPos)
		end
	end)

	local Plot: Model = PlotService.getFreePlot()
	local plotWaitStart = os.clock()
	while not Plot do
		task.wait(0.1)
		Plot = PlotService.getFreePlot()
		if os.clock() - plotWaitStart > 60 then
			warn("[PlotService] Timeout plot pour " .. Player.Name)
			if tempRespawnConn then tempRespawnConn:Disconnect() end
			return
		end
	end

	if tempRespawnConn then
		tempRespawnConn:Disconnect()
		tempRespawnConn = nil
	end

	if not Player then return end

	local RecycledPlotName = Plot.Name
	local RebirthLevel = PlayerChannel:Get("Rebirth") or 0
	local BaseData = BasesData[RebirthLevel]

	if not BaseData or not BaseData.Model then
		warn("NO BaseData for rebirth", RebirthLevel)
		return
	end

	local BaseSkin = PlayerChannel:Get("Settings.Base Skin")
	local BaseModel
	local floorName = BaseData.Model.Name

	local skinNames = {"Meowl","Headless","Strawberry","Spyder","Cursed","Galaxy","Radioactive","Taco","Skibidi","Christmas","Gingerbread","Rose","Valentines","Divine","Backroom","Cyber"}
	for _, skinName in ipairs(skinNames) do
		if BaseSkin == skinName then
			local folder = SkinsFolder:WaitForChild(skinName)
			local floor = folder:FindFirstChild(floorName)
			if floor and floor:IsA("Model") then
				BaseModel = floor
				break
			end
		end
	end

	if not BaseModel then BaseModel = BaseData.Model end

	local NewPlotClone = BaseModel:Clone()

	if BaseSkin == "Headless" then AnimateHeadless(NewPlotClone) end

	if NewPlotClone.PrimaryPart then
		NewPlotClone.PrimaryPart.Anchored = true
	end

	local MultiplierValue = 1
	if RebirthLevel > 0 then
		MultiplierValue = PlotService:GetBaseMultiplier(Player) or 1
	end

	NewPlotClone.Multiplier.Main.Amount.Text = string.format("x%d", MultiplierValue)

	local AnimalPodiumsFolder = NewPlotClone:FindFirstChild("AnimalPodiums")
	if AnimalPodiumsFolder and BaseData and BaseData.MaxAnimals then
		for _, Podium in pairs(AnimalPodiumsFolder:GetChildren()) do
			local PodiumIndex = tonumber(Podium.Name)
			if PodiumIndex and PodiumIndex > BaseData.MaxAnimals then
				Podium:Destroy()
			end
		end
	end

	NewPlotClone:SetAttribute("Tier", RebirthLevel)
	PlotService.assignPlot(NewPlotClone, Player, RecycledPlotName)

	NewPlotClone:PivotTo(Plot:GetPivot())
	NewPlotClone.Parent = workspace.Plots
	Plot:Destroy()

	local SpawnPart = nil
	local spawnSearchStart = os.clock()
	while not SpawnPart and os.clock() - spawnSearchStart < 5 do
		SpawnPart = NewPlotClone:FindFirstChild("Spawn", true)
		if not SpawnPart then task.wait(0.1) end
	end

	if not SpawnPart then
		warn("[PlotService] SpawnPart introuvable pour " .. Player.Name)
	end

	local function tpToSpawn(Character: Model)
		if not SpawnPart then return end
		if not NewPlotClone or not NewPlotClone.Parent then return end
		local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart", 5)
		if not HumanoidRootPart then return end
		-- Attendre que le character soit bien chargé physiquement
		task.wait(0.6)
		if not Character.Parent then return end
		-- Offset +3 pour éviter le spawn dans le sol qui cause le saut en l'air
		local targetCFrame = SpawnPart.CFrame * CFrame.new(0, 3, 0)
		HumanoidRootPart.CFrame = targetCFrame
		HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
		task.delay(0.5, function()
			if not Character or not Character.Parent then return end
			if not HumanoidRootPart or not HumanoidRootPart.Parent then return end
			local pos = HumanoidRootPart.Position
			if (pos - SpawnPart.Position).Magnitude > 100 or pos.Y < -50 then
				HumanoidRootPart.CFrame = targetCFrame
				HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
			end
		end)
		task.delay(1.5, function()
			if not Character or not Character.Parent then return end
			if not HumanoidRootPart or not HumanoidRootPart.Parent then return end
			local pos = HumanoidRootPart.Position
			if (pos - SpawnPart.Position).Magnitude > 100 or pos.Y < -50 then
				HumanoidRootPart.CFrame = targetCFrame
				HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
			end
		end)
	end

	local Character = Player.Character
	if Character then task.spawn(tpToSpawn, Character) end

	CharacterAddedConnections[Player.UserId] = Player.CharacterAdded:Connect(function(Character: Model)
		task.spawn(tpToSpawn, Character)
	end)


	NewPlotClone:SetAttribute(`Player`, Player.Name)
	startFakePodiumMonitor(Player)
	NewPlotClone:SetAttribute("Loaded", true)
end

for _, Player: Player in pairs(Players:GetChildren()) do
	PlayerAdded(Player)
end

Players.PlayerAdded:Connect(PlayerAdded)

Players.PlayerRemoving:Connect(function(Player: Player)
	local Name = Player.Name

	if StealingMonitors[Player] then
		if StealingMonitors[Player].connection then
			StealingMonitors[Player].connection:Disconnect()
		end
		StealingMonitors[Player] = nil
	end

	if PlotUpdateConnections[Player] then
		PlotUpdateConnections[Player]:Disconnect()
		PlotUpdateConnections[Player] = nil
	end

	local Conn = CharacterAddedConnections[Player.UserId]
	if Conn then
		Conn:Disconnect()
		CharacterAddedConnections[Player.UserId] = nil
	end

	local Plot: Model? = PlotService.getPlot(Player)
	if Plot then
		local PlotChannelToReset = Synchronizer:Get(Plot.Name)
		if PlotChannelToReset and type(PlotChannelToReset.Set) == "function" then
			PlotChannelToReset:Set("Owner", nil)
			PlotChannelToReset:Set("AnimalList", {})
		end
	end
	if Plot then
		PlotService.resetPlot(Plot)
	end

	_G.playerPlots[Player.UserId] = nil
	if FakePodiumMonitors[Player] then
		task.cancel(FakePodiumMonitors[Player])
		FakePodiumMonitors[Player] = nil
	end


	for PlotChannel, Owner: any in pairs(ActivePlotConnections) do
		if Owner == Name and PlotChannel and type(PlotChannel.Set) == "function" then
			local InitialData = {
				Owner = "nil", AnimalList = {}, FriendsAllowed = false,
				BlockEndTime = "nil", BlockEndTimeFirstFloor = "nil",
				BlockEndTimeSecondFloor = "nil", BlockEndTimeThirdFloor = "nil",
				BlockedDelayTime = "nil",
			}
			for Name, Data in pairs(InitialData) do
				if Data == "nil" then PlotChannel:Set(Name, nil)
				else PlotChannel:Set(Name, Data) end
			end
			ActivePlotConnections[PlotChannel] = nil
			break
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(300)
		local ConnectionsToRemove = {}
		for PlotChannel, Owner in pairs(ActivePlotConnections) do
			if not Players:FindFirstChild(Owner) then
				table.insert(ConnectionsToRemove, PlotChannel)
			end
		end
		for _, PlotChannel in ipairs(ConnectionsToRemove) do
			ActivePlotConnections[PlotChannel] = nil
		end
	end
end)

PlotService:Start()

return PlotService
