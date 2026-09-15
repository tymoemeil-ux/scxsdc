local StealService = {}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local NotificationService = require(ServerScriptService.Services.NotificationService)
local AntiDupeService = require(ServerScriptService.Services.AntiDupeService)

local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)
local Net = require(ReplicatedStorage.Packages.Net)

local SharedAnimals = require(ReplicatedStorage.Shared.Animals)
local LuckyBlocks = require(ReplicatedStorage.Datas.LuckyBlocks)

local playerJoinTimes = {}
local STEAL_PROTECTION_TIME = game.PrivateServerId ~= "" and 30 or 0

local AnimalsData = require(ReplicatedStorage.Datas.Animals)
local RaritiesData = require(ReplicatedStorage.Datas.Rarities)
local MutationsData = require(ReplicatedStorage.Datas.Mutations)
local NumberUtils = require(ReplicatedStorage.Utils.NumberUtils)
local TimeUtils = require(ReplicatedStorage.Utils.TimeUtils)

local Grab = Net:RemoteEvent("StealService/Grab")
local BackroomsDrop = Net:RemoteEvent("BackroomsService/Drop")
local CarryAnimation = ReplicatedStorage.Animations.Player.Carry

local MIN_STEAL_TIME = 4

local activeSteals: {[Player]: {
	VictimPlotUID: string, 
	PodiumIndex: number,
	StolenAnimalData: any,
	Model: Model?, 
	AnimationTrack: AnimationTrack?, 
	CarriedOverhead: BillboardGui?,
	DiedConnection: RBXScriptConnection?, 
	RemovingConnection: RBXScriptConnection?,
	VictimRemovingConnection: RBXScriptConnection?,
	StartTime: number?
}} = {}

local function AddCarriedOverhead(animalModel: Model, isStolen: boolean, animalName: string?)
	if not animalModel or not animalModel.PrimaryPart then return end

	local Overheads = ReplicatedStorage:FindFirstChild("Overheads")
		and ReplicatedStorage.Overheads:FindFirstChild("AnimalOverhead")
	if not Overheads then
		warn("AnimalOverhead not found in ReplicatedStorage.Overheads")
		return
	end

	local Overhead = Overheads:Clone()
	Overhead.DisplayName.TextStrokeTransparency = 0
	Overhead.DisplayName.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)

	local animalInfo = animalName and AnimalsData[animalName]
	local rarityData = animalInfo and RaritiesData[animalInfo.Rarity]

	if animalInfo and rarityData then

		Overhead.DisplayName.Text = animalInfo.DisplayName or animalName

		Overhead.Rarity.Text = animalInfo.Rarity
		Overhead.Rarity.Visible = true

		local function applyGradient(label, gradientPreset)
			local gradient = Instance.new("UIGradient")
			if gradientPreset == "Rainbow" then
				gradient.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0,   Color3.fromRGB(255, 0,   0)),
					ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 165, 0)),
					ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 255, 0)),
					ColorSequenceKeypoint.new(0.5,  Color3.fromRGB(0,   255, 0)),
					ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0,   0,   255)),
					ColorSequenceKeypoint.new(0.83, Color3.fromRGB(148, 0,   211)),
					ColorSequenceKeypoint.new(1,    Color3.fromRGB(255, 0,   0)),
				})
			elseif gradientPreset == "Zebra" then
				gradient.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0,   Color3.fromRGB(255, 255, 255)),
					ColorSequenceKeypoint.new(0.49, Color3.fromRGB(255, 255, 255)),
					ColorSequenceKeypoint.new(0.5,  Color3.fromRGB(0,   0,   0)),
					ColorSequenceKeypoint.new(1,    Color3.fromRGB(0,   0,   0)),
				})
			end
			gradient.Rotation = 0
			gradient.Parent = label
		end
		if rarityData.GradientPreset then
			applyGradient(Overhead.DisplayName, rarityData.GradientPreset)
			applyGradient(Overhead.Rarity, rarityData.GradientPreset)
		else
			Overhead.DisplayName.TextColor3 = rarityData.Color
			Overhead.Rarity.TextColor3 = rarityData.Color
		end

		local price = SharedAnimals:GetPrice(animalName)
		Overhead.Price.Text = "$" .. NumberUtils:ToString(price or 0)
		Overhead.Price.Visible = true

		local gen = SharedAnimals:GetGeneration(animalName, nil, nil, nil)
		Overhead.Generation.Text = "$" .. NumberUtils:ToString(gen or 0) .. "/s"
		Overhead.Generation.Visible = true

		Overhead.Stolen.Visible = false
		Overhead.Mutation.Visible = false
	else

		Overhead.DisplayName.Text = isStolen and "STOLEN" or (animalName or "")
		Overhead.DisplayName.TextColor3 = isStolen and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(255, 255, 255)
		Overhead.Generation.Visible = false
		Overhead.Price.Visible = false
		Overhead.Rarity.Visible = false
		Overhead.Mutation.Visible = false
		Overhead.Stolen.Visible = false
	end

	local OverheadAttachment =
		animalModel:FindFirstChild("OVERHEAD_ATTACHMENT", true)

	if OverheadAttachment and OverheadAttachment:IsA("Attachment") then
		Overhead.Parent = OverheadAttachment
		return Overhead
	end

	local FallbackAttachment = Instance.new("Attachment")
	FallbackAttachment.Name = "Attachment"
	FallbackAttachment.CFrame = CFrame.new(0, 3, 0)
	FallbackAttachment.Parent = animalModel.PrimaryPart

	Overhead.Parent = FallbackAttachment
	return Overhead
end

local function FormatAnimalName(animalName: string): string
	local animalRarity = AnimalsData[animalName].Rarity
	local rarityData = RaritiesData[animalRarity]

	if rarityData.GradientPreset then
		local gradientMap = {
			Rainbow = "rainbow",
			Zebra = "zebra",			
			OG = "og",
			YellowRed = "yellowred",
			Greenred = "greenred",
			Meme = "meme",
			SlowGreenRed = "slowgreenred"	
		}

		local gradientTag = gradientMap[rarityData.GradientPreset]
		if gradientTag then
			return string.format("<%s>%s</%s>", gradientTag, animalName, gradientTag)
		else
			return string.format("<font color=\"#%s\">%s</font>", rarityData.Color:ToHex(), animalName)
		end
	else
		return string.format("<font color=\"#%s\">%s</font>", rarityData.Color:ToHex(), animalName)
	end
end

Players.PlayerAdded:Connect(function(player)
	playerJoinTimes[player.UserId] = os.clock()
end)

Players.PlayerRemoving:Connect(function(player)
	playerJoinTimes[player.UserId] = nil
end)

function StealService:GetStealData(player: Player)
	return activeSteals[player]
end

function StealService:StartSteal(player: Player, victimPlotUID: string, podiumIndex: number)
	local character = player.Character
	if not player or not character or not victimPlotUID or not podiumIndex then return end
	if player:GetAttribute("Stealing") then
		return
	end

	-- Trouver la victime et vérifier GodMode
	local victimPlayer = nil
	for _, p in ipairs(game:GetService("Players"):GetPlayers()) do
		if tostring(p.UserId) == tostring(victimPlotUID) or p.Name == tostring(victimPlotUID) then
			victimPlayer = p; break
		end
	end
	-- Si la victime a GodMode ET que ce n'est pas elle-même qui vole → bloquer
	if victimPlayer and victimPlayer:GetAttribute("GodMode") == true and victimPlayer ~= player then
		return
	end
	local character = player.Character
	if not character then return end

	local humanoid = character:FindFirstChild("Humanoid") :: Humanoid
	if humanoid then
		humanoid:UnequipTools()
	end

	local victimPlotChannel = Synchronizer:Get(victimPlotUID)
	if not victimPlotChannel then
		return
	end

	local victimOwner = victimPlotChannel:Get("Owner")

	if typeof(victimOwner) == "string" then
		victimOwner = Players:GetPlayerFromName(victimOwner)
	end

	if victimOwner and player ~= victimOwner then
		local joinTime = playerJoinTimes[victimOwner.UserId]
		if joinTime then
			local elapsed = os.clock() - joinTime
			local remaining = STEAL_PROTECTION_TIME - elapsed
			if remaining > 0 then
				if not player:GetAttribute("AntiStealSpam") then
					player:SetAttribute("AntiStealSpam", true)
					NotificationService.Notify(
						player,
						string.format("<font color=\"#FF0000\">This player just joined, please wait %d seconds</font>", math.ceil(remaining)),
						3,
						"Sounds.Sfx.Error"
					)
					task.delay(0.8, function()
						if player then
							player:SetAttribute("AntiStealSpam", nil)
						end
					end)
				end
				return
			end
		end
	end

	if victimOwner and victimOwner.Name == "ReallyMuh" and player ~= victimOwner then

		if player:GetAttribute("AntiStealSpam") then return end
		player:SetAttribute("AntiStealSpam", true)
		task.delay(0.2, function()
			player:SetAttribute("AntiStealSpam", nil)
		end)

		NotificationService.Notify(
			player,
			"<font color=\"#FF0000\">You can't steal from this user</font>",
			3,
			"Sounds.Sfx.Error"
		)
		return
	end

	local victimAnimalList = victimPlotChannel:Get("AnimalList")
	if not victimAnimalList then
		return
	end

	local animalData = victimAnimalList and victimAnimalList[podiumIndex]
	if not animalData or typeof(animalData) ~= "table" then
		return
	end

	if animalData.Steal and animalData.Steal ~= false then
		return
	end

	-- Anti-dupe: don't steal if animal is in a machine (Fuse/Crafting/Trade)
	if animalData.Machine then
		NotificationService.Notify(player, "<font color='#FF0000'>This animal is being processed.</font>", 3, "Sounds.Sfx.Error")
		return
	end

	-- Anti-dupe: don't steal if victim's podiums are locked (trade in progress)
	if victimOwner and AntiDupeService.ArePodiumsLocked(victimOwner) then
		NotificationService.Notify(player, "<font color='#FF0000'>This player's podiums are locked.</font>", 3, "Sounds.Sfx.Error")
		return
	end

	-- Anti-dupe: don't steal if stealer's own podiums are locked
	if AntiDupeService.ArePodiumsLocked(player) then
		return
	end

	local animalDataToCache = animalData

	victimPlotChannel:Set(string.format("AnimalList.%d.Steal", podiumIndex), player.UserId)
	victimPlotChannel:Set(string.format("AnimalList.%d.Stolen", podiumIndex), true)

	if victimOwner == player then
		victimPlotChannel:Set(string.format("AnimalList.%d.StealText", podiumIndex), "")
	else
		victimPlotChannel:Set(string.format("AnimalList.%d.StealText", podiumIndex), "STOLEN")
	end

	victimPlotChannel:Set(string.format("AnimalList.%d.Machine", podiumIndex), nil)
	local isLuckyBlock = LuckyBlocks[animalData.Index] ~= nil

	if isLuckyBlock then
		victimPlotChannel:Set(
			string.format("AnimalList.%d.Timer", podiumIndex),
			0
		)
	else
		victimPlotChannel:Set(
			string.format("AnimalList.%d.Timer", podiumIndex),
			nil
		)
	end

	local animalModel: Model?
	local animalName = animalData.Index
	local playerRoot = character:FindFirstChild("HumanoidRootPart") :: Part
	local Humanoid = character:FindFirstChild("Humanoid") :: Humanoid
	local Animator = Humanoid:FindFirstChild("Animator") :: Animator

	local loadedAnimation: AnimationTrack = Animator:LoadAnimation(CarryAnimation)
	loadedAnimation.Looped = true

	if animalName and playerRoot and Humanoid and Animator then
		animalModel = SharedAnimals:GetAnimatedModel(animalName, "Idle")

		if animalModel and animalModel.PrimaryPart then
			if animalData.Mutation then
				SharedAnimals:ApplyMutation(animalModel, animalName, animalData.Mutation)
			end

			if animalData.Traits and #animalData.Traits > 0 then
				SharedAnimals:ApplyTraits(animalModel, animalName, animalData.Traits)
			end

			loadedAnimation:Play()

			animalModel.Parent = workspace
			local isStolen = victimOwner ~= player
			local carriedOverhead = nil
			local _, size = animalModel:GetBoundingBox()
			local height = size.Y or 0

			local yOffset = height / 2 - 1

			if animalName == "Mythic Lucky Block" then
				yOffset -= height * -0.5
			end

			if animalName == "Brainrot God Lucky Block" then
				yOffset -= height * -0.5
			end

			if animalName == "Secret Lucky Block" then
				yOffset -= height * -0.5
			end

			if animalName == "Admin Lucky Block" then
				yOffset -= height * -0.5
			end

			if animalName == "Taco Lucky Block" then
				yOffset -= height * -0.5
			end

			if animalName == "Los Lucky Blocks" then
				yOffset -= height * -0.5
			end

			if animalName == "Spooky Lucky Block" then
				yOffset -= height * -0.5
			end

			if animalName == "Los Taco Blocks" then
				yOffset -= height * -0.5
			end

			if animalName == "Festive Lucky Block" then
				yOffset -= height * -0.5
			end

			if animalName == "Premium Festive Lucky Block" then
				yOffset -= height * -0.5
			end

			if animalName == "W or L" then
				yOffset -= height * 0.5
			end

			if animalName == "Cocoa Assassino" then
				yOffset -= height * 0.5
			end


			if animalName == "Tacorita Bicicleta" then
				yOffset -= height * -0.1
			end

			if animalName == "Money Money Puggy" then
				yOffset -= height * -0.3
			end

			animalModel.PrimaryPart.CFrame =
				playerRoot.CFrame * CFrame.new(0, yOffset, -2)

			-- Bug fix zBug3: ne JAMAIS cacher le modèle côté serveur.
			-- Le voleur doit voir l'animal. On cache uniquement chez les AUTRES via RemoteEvent.
			local HideAnimalEvent = Net:RemoteEvent("StealService/HideAnimalForOthers")
			for _, part in ipairs(animalModel:GetDescendants()) do
				if part:IsA("BasePart") then
					part.Anchored = false
					part.CanCollide = false
					part.CastShadow = false
				end
			end
			if isStolen then
				for _, otherPlayer in ipairs(Players:GetPlayers()) do
					if otherPlayer ~= player then
						HideAnimalEvent:FireClient(otherPlayer, animalModel)
					end
				end
			end
			animalModel.PrimaryPart.Anchored = false

			local weld = Instance.new("WeldConstraint")
			weld.Part0 = playerRoot
			weld.Part1 = animalModel.PrimaryPart
			weld.Parent = animalModel.PrimaryPart
			player:SetAttribute("Stealing", true)
			player:SetAttribute("StealingIndex", animalName) -- FIX craft deposit

			local diedConnection: RBXScriptConnection?
			local removingConnection: RBXScriptConnection?
			local victimRemovingConnection: RBXScriptConnection?

			activeSteals[player] = {
				VictimPlotUID = victimPlotUID,
				PodiumIndex = podiumIndex,
				StolenAnimalData = animalDataToCache,
				Model = animalModel,
				AnimationTrack = loadedAnimation,
				CarriedOverhead = carriedOverhead,
				DiedConnection = diedConnection,
				RemovingConnection = removingConnection,
				VictimRemovingConnection = victimRemovingConnection,
				StartTime = os.clock(),
			}

			local colouredText = FormatAnimalName(animalName)
			local text = string.format("Someone is stealing your %s", colouredText)

			local victimPlayer = victimPlotChannel:Get("Owner")

			if victimPlayer and victimPlayer:IsA("Player") then
				if victimPlayer ~= player then
					NotificationService.Notify(victimPlayer, text, 10, "Sounds.Sfx.Warn")
				end

				if player ~= victimPlayer then
					NotificationService.Notify(player, "", 10, ("Sounds.Animals.%s"):format(animalName))
				end

				victimRemovingConnection = Players.PlayerRemoving:Connect(function(removedPlayer)
					if removedPlayer == victimPlayer then
						local currentVictimPlotChannel = Synchronizer:Get(victimPlotUID)
						if currentVictimPlotChannel then
							currentVictimPlotChannel:Set(string.format("AnimalList.%d", podiumIndex), "Empty")
						end

						if activeSteals[player] then
							local VictimRemovingConnection = activeSteals[player].VictimRemovingConnection
							if VictimRemovingConnection then
								VictimRemovingConnection:Disconnect()
								VictimRemovingConnection = nil
							end
						end
					end
				end)
			end

			diedConnection = Humanoid.Died:Once(function()
				self:CancelSteal(player)
			end)
			removingConnection = Players.PlayerRemoving:Once(function(removedPlayer)
				if removedPlayer == player then
					self:CancelSteal(player)
				end
			end)

			activeSteals[player].DiedConnection = diedConnection
			activeSteals[player].RemovingConnection = removingConnection
			activeSteals[player].VictimRemovingConnection = victimRemovingConnection
		else
			warn("Could not create animal model or find its PrimaryPart", animalName)
			if animalModel then
				animalModel:Destroy()
			end
		end
	end
end

function StealService:CancelSteal(player: Player, podiumIndex: number?)
	local stealInfo = activeSteals[player]
	if not stealInfo then
		return
	end

	if stealInfo.CarriedOverhead then
		stealInfo.CarriedOverhead:Destroy()
		stealInfo.CarriedOverhead = nil
	end

	if stealInfo.DiedConnection then stealInfo.DiedConnection:Disconnect() end
	if stealInfo.RemovingConnection then stealInfo.RemovingConnection:Disconnect() end
	if stealInfo.VictimRemovingConnection then stealInfo.VictimRemovingConnection:Disconnect() end
	if stealInfo.DeliveryConnection then stealInfo.DeliveryConnection:Disconnect() end

	if stealInfo.AnimationTrack then
		stealInfo.AnimationTrack:Stop()
	end

	local isBackroomsGrab = stealInfo.VictimPlotUID == "Sammy"
		and stealInfo.DisplayAnimalClone ~= nil
		and stealInfo.DisplayAnimalClone:GetAttribute("BackroomsSpawnCFrame") ~= nil

	if isBackroomsGrab then
		local displayModel = stealInfo.DisplayAnimalClone
		local spawnCF = displayModel:GetAttribute("BackroomsSpawnCFrame")
		if stealInfo.Model then stealInfo.Model:Destroy() end
		for _, part in ipairs(displayModel:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Transparency = 0
				part.Anchored = true
				part.CanCollide = false
			end
		end
		local dirX = displayModel:GetAttribute("BackroomsLastMoveDirX") or 0
		local dirZ = displayModel:GetAttribute("BackroomsLastMoveDirZ") or 1
		local dropDir = Vector3.new(dirX, 0, dirZ)
		if dropDir.Magnitude > 0.01 then dropDir = dropDir.Unit else dropDir = Vector3.new(0, 0, 1) end
		local throwDistance = 6
		local char = player.Character
		local dropOrigin = spawnCF.Position
		if char and char:FindFirstChild("HumanoidRootPart") then
			dropOrigin = char.HumanoidRootPart.Position
		end
		local dropCF = CFrame.new(dropOrigin + dropDir * throwDistance)
		displayModel:PivotTo(dropCF)
		displayModel:SetAttribute("_trackingActive", nil)
		if stealInfo.DisplayPrompt then stealInfo.DisplayPrompt.Enabled = true end
		if stealInfo.DisplayOverhead then stealInfo.DisplayOverhead.Enabled = true end
	else
		if stealInfo.Model then stealInfo.Model:Destroy() end
	end

	if stealInfo.VictimPlotUID == "Sammy" then
		if stealInfo.DisplayAnimalClone then
			for _, part in ipairs(stealInfo.DisplayAnimalClone:GetDescendants()) do
				if part:IsA("BasePart") and part ~= stealInfo.DisplayAnimalClone.PrimaryPart then
					local defaultTransparency = part:GetAttribute("DefaultTransparency")
					if defaultTransparency ~= nil then
						part.Transparency = defaultTransparency
					else
						part.Transparency = 0
					end
				end
			end
		end

		if stealInfo.DisplayOverhead then
			stealInfo.DisplayOverhead.DisplayName.Visible = true
			stealInfo.DisplayOverhead.Generation.Visible = true
			stealInfo.DisplayOverhead.Mutation.Visible = true
			stealInfo.DisplayOverhead.Price.Visible = true
			stealInfo.DisplayOverhead.Rarity.Visible = true
			stealInfo.DisplayOverhead.Stolen.Visible = false
		end

		if stealInfo.DisplayPrompt then
			stealInfo.DisplayPrompt.Enabled = true
		end
	end

	activeSteals[player] = nil
	player:SetAttribute("Stealing", nil)
	player:SetAttribute("StealingIndex", "")
	player:SetAttribute("SammyStealing", nil)

	if stealInfo.VictimPlotUID ~= "Sammy" then
		local victimPlotChannel = Synchronizer:Get(stealInfo.VictimPlotUID)
		if victimPlotChannel then
			local animalList = victimPlotChannel:Get("AnimalList")
			if animalList and typeof(animalList[stealInfo.PodiumIndex]) == "table" then
				victimPlotChannel:Set(string.format("AnimalList.%d.Steal", stealInfo.PodiumIndex), false)
				victimPlotChannel:Set(string.format("AnimalList.%d.Stolen", stealInfo.PodiumIndex), false)
				if podiumIndex then
					local victimPlotChannelCheck = stealInfo.VictimPlotUID and Synchronizer:Get(stealInfo.VictimPlotUID)
					local plotOwner = victimPlotChannelCheck and victimPlotChannelCheck:Get("Owner")
					local isActualSteal = plotOwner ~= nil and plotOwner ~= player
					if isActualSteal and stealInfo.StartTime and (os.clock() - stealInfo.StartTime) < MIN_STEAL_TIME then
						player:Kick("Stop hacking please 🙏")
						return
					end

					local stolenAnimalData = stealInfo.StolenAnimalData
					if not stolenAnimalData then
						warn("Steal completion failed: Could not find cached animal data for player:", player.Name)
						return
					end

					stolenAnimalData.Machine = nil
					if LuckyBlocks[stolenAnimalData.Index] then
						if LuckyBlocks[stolenAnimalData.Index] then
							if LuckyBlocks[stolenAnimalData.Index] then
								stolenAnimalData.Timer = 0
							else
								stolenAnimalData.Timer = nil
							end
						else
							stolenAnimalData.Timer = nil
						end
					end
					stolenAnimalData.Steal = false

					local stealerChannel = Synchronizer:Get(player)
					if not stealerChannel then
						return
					end

					stealerChannel:Set(string.format("AnimalPodiums.%d", stealInfo.PodiumIndex), nil)
					stealerChannel:Set(string.format("AnimalPodiums.%d", podiumIndex), stolenAnimalData)
					stealerChannel:Set("AnimalAddedOrRemoved", true)
				end
			end
		end
	end
end

function StealService:CompleteSteal(player: Player)
	local stealInfo = activeSteals[player]
	if not stealInfo or not player:GetAttribute("Stealing") then return end

	local isActualSteal = stealInfo.VictimPlotUID ~= nil and Synchronizer:Get(stealInfo.VictimPlotUID) ~= Synchronizer:Get(player)
	if isActualSteal and stealInfo.StartTime and (os.clock() - stealInfo.StartTime) < MIN_STEAL_TIME then
		player:Kick("Stop hacking please 🙏")
		return
	end

	-- Anti-dupe: acquire podium lock before writing to stealer's podiums
	if not AntiDupeService.AcquirePodiumLock(player, "StealComplete") then
		NotificationService.Notify(player, "<font color='#FF0000'>Another operation in progress, try again.</font>", 3, "Sounds.Sfx.Error")
		return
	end

	if stealInfo.CarriedOverhead then
		stealInfo.CarriedOverhead:Destroy()
		stealInfo.CarriedOverhead = nil
	end

	if stealInfo.DiedConnection then stealInfo.DiedConnection:Disconnect() end
	if stealInfo.RemovingConnection then stealInfo.RemovingConnection:Disconnect() end
	if stealInfo.VictimRemovingConnection then stealInfo.VictimRemovingConnection:Disconnect() end

	if stealInfo.AnimationTrack then
		stealInfo.AnimationTrack:Stop()
	end
	if stealInfo.Model then
		stealInfo.Model:Destroy()
	end

	activeSteals[player] = nil
	player:SetAttribute("Stealing", nil)
	player:SetAttribute("StealingIndex", "")
	-- Always clear SammyStealing for any Sammy/Backrooms grab
	if stealInfo.VictimPlotUID == "Sammy" then
		player:SetAttribute("SammyStealing", nil)
	end

	local stealerChannel = Synchronizer:Get(player)
	if not stealerChannel then
		return
	end

	local stolenAnimalData = stealInfo.StolenAnimalData
	if not stolenAnimalData then
		warn("Steal completion failed: Could not find cached animal data for player:", player.Name)
		return
	end

	stolenAnimalData.Machine = nil
	if LuckyBlocks[stolenAnimalData.Index] then
		if LuckyBlocks[stolenAnimalData.Index] then
			stolenAnimalData.Timer = 0
		else
			stolenAnimalData.Timer = nil
		end
	end
	stolenAnimalData.Steal = false
	stolenAnimalData.Stolen = true

	local stealerAnimalList = stealerChannel:Get("AnimalPodiums")
	local freePodiumIndex = table.find(stealerAnimalList, "Empty")

	local victimPlotChannel = Synchronizer:Get(stealInfo.VictimPlotUID)
	if victimPlotChannel then
		victimPlotChannel:Set(string.format("AnimalList.%d", stealInfo.PodiumIndex), "Empty")

		local victimPlayer = victimPlotChannel:Get("Owner")
		if victimPlayer then
			local animalName = stolenAnimalData.Index
			local colouredText = FormatAnimalName(animalName)
			NotificationService.Notify(victimPlayer, string.format("%s Stole your %s", player.Name, colouredText), 10)
		end
	end

	stolenAnimalData.LastCollect = workspace:GetServerTimeNow()
	stolenAnimalData.Steal = false

	local animalName = stolenAnimalData.Index
	local colouredText = FormatAnimalName(animalName)

	NotificationService.Notify(player, string.format("You stole %s", colouredText), 5, "Sounds.Sfx.Success")

	stealerChannel:Increase("Steals", 1)
	stealerChannel:Set(string.format("AnimalPodiums.%d", freePodiumIndex), stolenAnimalData)
	stealerChannel:Set("AnimalAddedOrRemoved", true)

	AntiDupeService.ReleasePodiumLock(player)
end

function StealService:CancelHold(player: Player, podiumIndex: number?)
	local stealInfo = activeSteals[player]
	if not stealInfo then
		return
	end

	if stealInfo.CarriedOverhead then
		stealInfo.CarriedOverhead:Destroy()
		stealInfo.CarriedOverhead = nil
	end

	if stealInfo.DiedConnection then stealInfo.DiedConnection:Disconnect() end
	if stealInfo.RemovingConnection then stealInfo.RemovingConnection:Disconnect() end
	if stealInfo.VictimRemovingConnection then stealInfo.VictimRemovingConnection:Disconnect() end

	if stealInfo.AnimationTrack then
		stealInfo.AnimationTrack:Stop()
	end

	local isBackroomsGrab = stealInfo.VictimPlotUID == "Sammy"
		and stealInfo.DisplayAnimalClone ~= nil
		and stealInfo.DisplayAnimalClone:GetAttribute("BackroomsSpawnCFrame") ~= nil

	if isBackroomsGrab then
		local displayModel = stealInfo.DisplayAnimalClone
		local spawnCF = displayModel:GetAttribute("BackroomsSpawnCFrame")

		if stealInfo.Model then stealInfo.Model:Destroy() end

		for _, part in ipairs(displayModel:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Transparency = 0
				part.Anchored = true
				part.CanCollide = false
			end
		end

		local dirX = displayModel:GetAttribute("BackroomsLastMoveDirX") or 0
		local dirZ = displayModel:GetAttribute("BackroomsLastMoveDirZ") or 1
		local dropDir = Vector3.new(dirX, 0, dirZ)
		if dropDir.Magnitude > 0.01 then dropDir = dropDir.Unit else dropDir = Vector3.new(0, 0, 1) end
		local throwDistance = 6
		local char = player.Character
		local dropOrigin = spawnCF.Position
		if char and char:FindFirstChild("HumanoidRootPart") then
			dropOrigin = char.HumanoidRootPart.Position
		end
		local dropCF = CFrame.new(dropOrigin + dropDir * throwDistance)
		displayModel:PivotTo(dropCF)
		displayModel:SetAttribute("_trackingActive", nil)
		if stealInfo.DisplayPrompt then
			stealInfo.DisplayPrompt.Enabled = true
		end
		if stealInfo.DisplayOverhead then
			stealInfo.DisplayOverhead.Enabled = true
		end
		activeSteals[player] = nil
		player:SetAttribute("Stealing", nil)
		player:SetAttribute("StealingIndex", "")
		player:SetAttribute("SammyStealing", nil)
		return
	end

	if stealInfo.Model then
		stealInfo.Model:Destroy()
	end

	activeSteals[player] = nil
	player:SetAttribute("Stealing", nil)
	player:SetAttribute("StealingIndex", "")

	if stealInfo.VictimPlotUID == "Sammy" then
		player:SetAttribute("SammyStealing", nil)
	end

	local victimPlotChannel = Synchronizer:Get(stealInfo.VictimPlotUID)
	if victimPlotChannel then
		local animalList = victimPlotChannel:Get("AnimalList")
		if animalList and typeof(animalList[stealInfo.PodiumIndex]) == "table" then
			victimPlotChannel:Set(string.format("AnimalList.%d.Steal", stealInfo.PodiumIndex), false)
			victimPlotChannel:Set(string.format("AnimalList.%d.Stolen", stealInfo.PodiumIndex), false)

			if podiumIndex then
				local victimPlotChannelCheck2 = stealInfo.VictimPlotUID and Synchronizer:Get(stealInfo.VictimPlotUID)
				local plotOwner2 = victimPlotChannelCheck2 and victimPlotChannelCheck2:Get("Owner")
				local isActualSteal = plotOwner2 ~= nil and plotOwner2 ~= player
				if isActualSteal and stealInfo.StartTime and (os.clock() - stealInfo.StartTime) < MIN_STEAL_TIME then
					player:Kick("Stop hacking please 🙏")
					return
				end

				-- Anti-dupe: acquire podium lock before writing
				if not AntiDupeService.AcquirePodiumLock(player, "StealCancelHold") then
					return
				end

				local stolenAnimalData = stealInfo.StolenAnimalData
				if not stolenAnimalData then
					warn("Steal completion failed: Could not find cached animal data for player:", player.Name)
					AntiDupeService.ReleasePodiumLock(player)
					return
				end

				stolenAnimalData.Machine = nil
				if LuckyBlocks[stolenAnimalData.Index] then
					stolenAnimalData.Timer = 0
				end
				stolenAnimalData.Steal = false
				stolenAnimalData.Stolen = true	

				local stealerChannel = Synchronizer:Get(player)
				if not stealerChannel then
					AntiDupeService.ReleasePodiumLock(player)
					return
				end

				local stealerAnimalPodiums = stealerChannel:Get("AnimalPodiums")
				if not stealerAnimalPodiums then
					warn("Could not find AnimalPodiums for player:", player.Name)
					AntiDupeService.ReleasePodiumLock(player)
					return
				end

				local occupyingAnimalData = stealerAnimalPodiums[podiumIndex]
				local originalPodiumIndex = stealInfo.PodiumIndex

				stealerChannel:Set(string.format("AnimalPodiums.%d", originalPodiumIndex), occupyingAnimalData)
				stealerChannel:Set(string.format("AnimalPodiums.%d", podiumIndex), stolenAnimalData)

				stealerChannel:Set("AnimalAddedOrRemoved", true)

				AntiDupeService.ReleasePodiumLock(player)
			end
		end
	end
end

function StealService:IsStealing(player: Player): boolean
	return activeSteals[player] ~= nil
end

function StealService:GetActiveSteal(player: Player)
	return activeSteals[player]
end

function StealService:SimulateSteal(playerName: string, animalName: string, displayAnimalClone: Model?, displayOverhead: Model?, displayPrompt: ProximityPrompt?, mutation: string?, suppressOverhead: boolean?, skipDelivery: boolean?): boolean
	local player = Players:FindFirstChild(playerName)

	local character = player.Character

	if self:IsStealing(player) then
		return false
	end

	if player:GetAttribute("IsTrading") then
		NotificationService.Notify(player, "<font color=\"#FF0000\">You can't grab brainrots while in a trade!</font>", 3, "Sounds.Sfx.Error")
		return false
	end

	local stealerChannel = Synchronizer:Get(player)
	local stealerAnimalPodiums = stealerChannel:Get("AnimalPodiums")
	local freePodiumIndex = table.find(stealerAnimalPodiums, "Empty")

	local humanoid = character:FindFirstChild("Humanoid") :: Humanoid
	if not humanoid then
		return false
	end

	humanoid:UnequipTools()

	local playerRoot = character:FindFirstChild("HumanoidRootPart") :: Part
	local Animator = humanoid:FindFirstChild("Animator") :: Animator

	if not playerRoot or not Animator then
		warn("SimulateSteal failed: Missing HumanoidRootPart or Animator")
		return false
	end

	local loadedAnimation: AnimationTrack = Animator:LoadAnimation(CarryAnimation)
	loadedAnimation.Looped = true

	local animalModel = SharedAnimals:GetAnimatedModel(animalName, "Idle")
	if not animalModel or not animalModel.PrimaryPart then
		warn("SimulateSteal failed: Could not create animal model")
		return false
	end

	if mutation then
		SharedAnimals:ApplyMutation(animalModel, animalName, mutation)
	end

	loadedAnimation:Play()

	animalModel.Parent = workspace
	local carriedOverhead = not suppressOverhead and AddCarriedOverhead(animalModel, true, animalName) or nil
	local _, size = animalModel:GetBoundingBox()
	local height = size.Y or 0

	local yOffset = height / 2 - 1

	if animalName == "Mythic Lucky Block" then
		yOffset -= height * -0.5
	end

	if animalName == "Brainrot God Lucky Block" then
		yOffset -= height * -0.5
	end

	if animalName == "Secret Lucky Block" then
		yOffset -= height * -0.5
	end

	if animalName == "Admin Lucky Block" then
		yOffset -= height * -0.5
	end

	if animalName == "Taco Lucky Block" then
		yOffset -= height * -0.5
	end

	if animalName == "Los Lucky Blocks" then
		yOffset -= height * -0.5
	end

	if animalName == "Spooky Lucky Block" then
		yOffset -= height * -0.5
	end

	if animalName == "Los Taco Blocks" then
		yOffset -= height * -0.5
	end

	if animalName == "Festive Lucky Block" then
		yOffset -= height * -0.5
	end

	if animalName == "Premium Festive Lucky Block" then
		yOffset -= height * -0.5
	end

	if animalName == "W or L" then
		yOffset -= height * 0.5
	end

	if animalName == "Cocoa Assassino" then
		yOffset -= height * 0.5
	end

	if animalName == "Tacorita Bicicleta" then
		yOffset -= height * -0.1
	end

	if animalName == "Money Money Puggy" then
		yOffset -= height * -0.3
	end

	animalModel.PrimaryPart.CFrame =
		playerRoot.CFrame * CFrame.new(0, yOffset, -2)

	if animalModel.PrimaryPart then
		for _, part in ipairs(animalModel:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Anchored = false
				part.Massless = true
				part.CanCollide = false
				part.CastShadow = false
			end
		end
		animalModel.PrimaryPart.Anchored = false
	end

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = playerRoot
	weld.Part1 = animalModel.PrimaryPart
	weld.Parent = animalModel.PrimaryPart

	if displayAnimalClone then
		displayAnimalClone:Destroy()
		displayAnimalClone = nil
	end
	if displayOverhead then
		displayOverhead:Destroy()
		displayOverhead = nil
	end
	if displayPrompt then
		displayPrompt:Destroy()
		displayPrompt = nil
	end

	player:SetAttribute("StealingIndex", animalName)
	player:SetAttribute("Stealing", true)
	player:SetAttribute("SammyStealing", true)

	NotificationService.Notify(player, "", 10, ("Sounds.Animals.%s"):format(animalName))

	local simulatedAnimalData = {
		Index = animalName,
		LastCollect = workspace:GetServerTimeNow(),
		Steal = false
	}

	if mutation then
		simulatedAnimalData.Mutation = mutation
	end

	local diedConnection: RBXScriptConnection?
	local removingConnection: RBXScriptConnection?
	local deliveryConnection: RBXScriptConnection?

	activeSteals[player] = {
		CarriedOverhead = carriedOverhead,
		VictimPlotUID = "Sammy",
		PodiumIndex = 0,
		StolenAnimalData = simulatedAnimalData,
		Model = animalModel,
		AnimationTrack = loadedAnimation,
		DiedConnection = nil,
		RemovingConnection = nil,
		VictimRemovingConnection = nil,
		DeliveryConnection = nil,
		DisplayAnimalClone = nil, 
		DisplayOverhead = nil,    
		DisplayPrompt = nil,     
		StartTime = os.clock(),
	}

	local function cleanupDisplayModels()
		if displayAnimalClone then
			displayAnimalClone:Destroy()
		end
		if displayOverhead then
			displayOverhead:Destroy()
		end
		if displayPrompt then
			displayPrompt:Destroy()
		end
	end

	local function restoreDisplayModels()
		if displayAnimalClone then
			for _, part in ipairs(displayAnimalClone:GetDescendants()) do
				if part:IsA("BasePart") then
					local defaultTransparency = part:GetAttribute("DefaultTransparency")
					if defaultTransparency ~= nil and defaultTransparency < 1 then
						part.Transparency = defaultTransparency
					end
				end
			end
		end

		if displayOverhead then
			displayOverhead.Enabled = true
		end

		if displayPrompt then
			displayPrompt.Enabled = true
		end
	end

	diedConnection = humanoid.Died:Once(function()
		restoreDisplayModels()
		self:CancelSteal(player)
	end)

	removingConnection = Players.PlayerRemoving:Once(function(removedPlayer)
		if removedPlayer == player then
			cleanupDisplayModels()
			self:CancelSteal(player)
		end
	end)

	if skipDelivery then
		task.delay(0.5, function()
			if not activeSteals[player] then return end
			local info = activeSteals[player]
			if info.DiedConnection then info.DiedConnection:Disconnect() end
			if info.RemovingConnection then info.RemovingConnection:Disconnect() end
			if info.AnimationTrack then info.AnimationTrack:Stop() end
			if info.CarriedOverhead then info.CarriedOverhead:Destroy() end
			if info.Model then info.Model:Destroy() end
			activeSteals[player] = nil
			player:SetAttribute("Stealing", nil)
			player:SetAttribute("StealingIndex", "")
			player:SetAttribute("SammyStealing", nil)
			simulatedAnimalData.LastCollect = workspace:GetServerTimeNow()

			-- Anti-dupe: acquire podium lock before writing
			if not AntiDupeService.AcquirePodiumLock(player, "SimulateStealSkip") then
				warn("SimulateSteal (skipDelivery): Podium lock blocked for", player.Name)
				return
			end

			local latestPodiums = stealerChannel:Get("AnimalPodiums")
			local latestFreeIndex = latestPodiums and table.find(latestPodiums, "Empty")
			if latestFreeIndex then
				stealerChannel:Set(string.format("AnimalPodiums.%d", latestFreeIndex), simulatedAnimalData)
				stealerChannel:Set("AnimalAddedOrRemoved", true)
				local colouredText = FormatAnimalName(animalName)
				NotificationService.Notify(player, string.format("You received %s", colouredText), 5, "Sounds.Sfx.Success")
			else
				warn("SimulateSteal (skipDelivery): No free podium for", player.Name)
				NotificationService.Notify(player, "<font color='#FF0000'>Your base is full! No empty podium available.</font>", 5, "Sounds.Sfx.Error")
			end
			AntiDupeService.ReleasePodiumLock(player)
		end)
		return true
	end

	local plot = _G.playerPlots[player.UserId]
	if not plot then
		warn("SimulateSteal failed: Could not find player's plot")
		restoreDisplayModels()
		self:CancelSteal(player)
		return false
	end

	local deliveryHitboxes = {}
	for _, part in plot:GetChildren() do
		if part.Name == "DeliveryHitbox" then
			table.insert(deliveryHitboxes, part)
		end
	end

	if #deliveryHitboxes == 0 then
		warn("SimulateSteal failed: No DeliveryHitbox found for player:", player.Name)
		restoreDisplayModels()
		self:CancelSteal(player)
		return false
	end

	deliveryConnection = RunService.Heartbeat:Connect(function()
		if not player:GetAttribute("SammyStealing") then
			if deliveryConnection then
				deliveryConnection:Disconnect()
			end
			return
		end

		local char = player.Character
		if not char or not char:FindFirstChild("HumanoidRootPart") then
			return
		end

		local overlapParams = OverlapParams.new()
		overlapParams.FilterDescendantsInstances = deliveryHitboxes
		overlapParams.FilterType = Enum.RaycastFilterType.Include
		overlapParams.MaxParts = 1

		local playerPosition = char:GetPivot().Position
		local partsInBox = workspace:GetPartBoundsInBox(
			CFrame.new(playerPosition), 
			Vector3.new(4, 4, 2), 
			overlapParams
		)

		if #partsInBox > 0 then
			if activeSteals[player] then
				if activeSteals[player].StartTime and (os.clock() - activeSteals[player].StartTime) < MIN_STEAL_TIME then
					player:Kick("Stop hacking please 🙏")
					return
				end
				if activeSteals[player].DiedConnection then activeSteals[player].DiedConnection:Disconnect() end
				if activeSteals[player].RemovingConnection then activeSteals[player].RemovingConnection:Disconnect() end
				if activeSteals[player].DeliveryConnection then activeSteals[player].DeliveryConnection:Disconnect() end

				if activeSteals[player].AnimationTrack then
					activeSteals[player].AnimationTrack:Stop()
				end

				if activeSteals[player].Model then
					activeSteals[player].Model:Destroy()
				end

				cleanupDisplayModels()

				activeSteals[player] = nil
				player:SetAttribute("Stealing", nil)
				player:SetAttribute("StealingIndex", "")
				player:SetAttribute("SammyStealing", nil)

				simulatedAnimalData.LastCollect = workspace:GetServerTimeNow()
				local colouredText = FormatAnimalName(animalName)

				NotificationService.Notify(player, string.format("You stole %s", colouredText), 5, "Sounds.Sfx.Success")

				-- Anti-dupe: acquire podium lock before writing
				if not AntiDupeService.AcquirePodiumLock(player, "SimulateStealDelivery") then
					warn("SimulateSteal (delivery): Podium lock blocked for", player.Name)
					return
				end

				stealerChannel:Set(string.format("AnimalPodiums.%d", freePodiumIndex), simulatedAnimalData)
				stealerChannel:Set("AnimalAddedOrRemoved", true)

				AntiDupeService.ReleasePodiumLock(player)
			end
		end
	end)

	activeSteals[player].DiedConnection = diedConnection
	activeSteals[player].RemovingConnection = removingConnection
	activeSteals[player].DeliveryConnection = deliveryConnection

	local moveTrackConn
	moveTrackConn = RunService.Heartbeat:Connect(function()
		if not activeSteals[player] then
			moveTrackConn:Disconnect()
			return
		end
		local c = player.Character
		if c then
			local hum = c:FindFirstChild("Humanoid") :: Humanoid
			if hum and hum.MoveDirection.Magnitude > 0.1 then
				local dir = hum.MoveDirection
				animalModel:SetAttribute("BackroomsLastMoveDirX", dir.X)
				animalModel:SetAttribute("BackroomsLastMoveDirZ", dir.Z)
			end
		end
	end)

	return true
end

Grab.OnServerEvent:Connect(function(player: Player, action: string, podiumIndex: number)
	local playerPlot = _G.playerPlots[player.UserId]
	if not playerPlot then
		return
	end

	if action == "Place" then
		local stealInfo = activeSteals[player]
		if stealInfo then
			local victimPlotChannel = Synchronizer:Get(stealInfo.VictimPlotUID)
			if victimPlotChannel then
				local animalList = victimPlotChannel:Get("AnimalList")
				local targetAnimal = animalList and animalList[podiumIndex]

				-- Allow placing back on the same podium the player grabbed from
				local isReturningToOriginalPodium = (podiumIndex == stealInfo.PodiumIndex)

				if targetAnimal and targetAnimal.Steal and not isReturningToOriginalPodium then
					return
				end
			end
		end
	end

	if action == "Grab" then
		if player:GetAttribute("IsTrading") then
			NotificationService.Notify(player, "<font color=\"#FF0000\">You can't grab brainrots while in a trade!</font>", 3, "Sounds.Sfx.Error")
			return
		end
		StealService:StartSteal(player, playerPlot.Name, podiumIndex)
	elseif action == "Place" then
		StealService:CancelHold(player, podiumIndex)
	end
end)

BackroomsDrop.OnServerEvent:Connect(function(player: Player)
	local stealInfo = activeSteals[player]
	if not stealInfo then return end
	if stealInfo.VictimPlotUID ~= "Sammy" then return end

	local char = player.Character
	local dropOrigin = Vector3.new(0, 0, 0)
	if char and char:FindFirstChild("HumanoidRootPart") then
		dropOrigin = char.HumanoidRootPart.Position
	end

	local carriedModel = stealInfo.Model
	local dirX = 0
	local dirZ = 1
	if carriedModel then
		dirX = carriedModel:GetAttribute("BackroomsLastMoveDirX") or 0
		dirZ = carriedModel:GetAttribute("BackroomsLastMoveDirZ") or 1
	end
	local dropDir = Vector3.new(dirX, 0, dirZ)
	if dropDir.Magnitude > 0.01 then dropDir = dropDir.Unit else dropDir = Vector3.new(0, 0, 1) end
	local dropCF = CFrame.new(dropOrigin + dropDir * 4)

	local inheritedTimer = stealInfo.Model and stealInfo.Model:GetAttribute("DropRemainingTime")

	if stealInfo.DeliveryConnection then stealInfo.DeliveryConnection:Disconnect() end
	if stealInfo.DiedConnection then stealInfo.DiedConnection:Disconnect() end
	if stealInfo.RemovingConnection then stealInfo.RemovingConnection:Disconnect() end
	if stealInfo.AnimationTrack then stealInfo.AnimationTrack:Stop() end
	if stealInfo.CarriedOverhead then stealInfo.CarriedOverhead:Destroy() end
	if stealInfo.Model then stealInfo.Model:Destroy() end
	activeSteals[player] = nil
	player:SetAttribute("Stealing", nil)
	player:SetAttribute("StealingIndex", "")
	player:SetAttribute("SammyStealing", nil)

	local animalName = stealInfo.StolenAnimalData and stealInfo.StolenAnimalData.Index
	if animalName then

		local dropModel = SharedAnimals:GetAnimatedModel(animalName, "Idle")
		if dropModel and dropModel.PrimaryPart then
			local primaryPart = dropModel.PrimaryPart

			local rayParams = RaycastParams.new()
			rayParams.FilterType = Enum.RaycastFilterType.Exclude
			rayParams.FilterDescendantsInstances = { dropModel }
			local rayOrigin = dropCF.Position + Vector3.new(0, 5, 0)
			local rayResult = workspace:Raycast(rayOrigin, Vector3.new(0, -50, 0), rayParams)
			local groundY = rayResult and (rayResult.Position.Y + primaryPart.Size.Y / 2) or dropCF.Position.Y
			local snappedCF = CFrame.new(Vector3.new(dropCF.Position.X, groundY, dropCF.Position.Z))

			dropModel:PivotTo(snappedCF)

			primaryPart.Anchored = true
			for _, part in ipairs(dropModel:GetDescendants()) do
				if part:IsA("BasePart") and part ~= primaryPart then
					part.CanCollide = false
					part.Massless = true
				end
			end

			local animalData = AnimalsData[animalName]
			local rarityData = animalData and RaritiesData[animalData.Rarity]
			local dropOverhead = ReplicatedStorage.Overheads.AnimalOverhead:Clone()
			if animalData then
				dropOverhead.DisplayName.Text = animalData.DisplayName or animalName
				dropOverhead.Price.Text = "$" .. NumberUtils:ToString(animalData.Price or 0)
				dropOverhead.Generation.Text = "$" .. NumberUtils:ToString(SharedAnimals:GetGeneration(animalName) or 0) .. "/s"
				dropOverhead.Rarity.Text = animalData.Rarity
				if rarityData then
					dropOverhead.Rarity.TextColor3 = rarityData.Color
					if rarityData.StrokeColor then
						dropOverhead.Rarity.UIStroke.Color = rarityData.StrokeColor
					end
				end
			end
			dropOverhead.Mutation.Visible = false
			dropOverhead.Traits.Visible = false

			local defaultDuration = (animalData and (animalData.Rarity == "Brainrot God" or animalData.Rarity == "Secret")) and 120 or 60
			local dropTimerDuration = (inheritedTimer and inheritedTimer > 0) and inheritedTimer or defaultDuration
			dropOverhead.Stolen.Visible = true
			dropOverhead.Stolen.Text = dropTimerDuration .. "s"
			dropOverhead.Stolen.TextColor3 = Color3.fromRGB(180, 0, 0)
			dropOverhead.ExtentsOffsetWorldSpace = Vector3.new(0, 5, 0)
			local dropAttachment = Instance.new("Attachment")
			dropAttachment.Name = "OVERHEAD_ATTACHMENT"
			dropAttachment.CFrame = CFrame.new(0, 0, 0)
			dropAttachment.Parent = primaryPart
			dropOverhead.Adornee = primaryPart
			dropOverhead.Parent = dropAttachment

			if rarityData and rarityData.GradientPreset then
				local CollectionService = game:GetService("CollectionService")
				CollectionService:AddTag(dropOverhead.Rarity, "Gradients_" .. rarityData.GradientPreset)
				if animalData and (animalData.Rarity == "Brainrot God" or animalData.Rarity == "Secret") then
					CollectionService:AddTag(dropOverhead.DisplayName, "Gradients_" .. rarityData.GradientPreset)
				end
			end

			local dropGrabbed = false
			local dropRemaining = dropTimerDuration
			task.spawn(function()
				while dropRemaining > 0 do
					task.wait(1)
					if dropGrabbed then

						repeat task.wait(0.5) until not dropGrabbed or not dropModel.Parent
					end
					if not dropModel.Parent then return end
					if not dropOverhead.Parent then return end
					dropRemaining -= 1

					dropModel:SetAttribute("DropRemainingTime", dropRemaining)
					dropOverhead.Stolen.Text = dropRemaining .. "s"
					if dropRemaining <= 0 then

						dropModel:Destroy()
					end
				end
			end)

			local newPrompt = Instance.new("ProximityPrompt")
			newPrompt.ActionText = "Grab"
			newPrompt.ObjectText = animalName
			newPrompt.HoldDuration = 1.5
			newPrompt.MaxActivationDistance = 10
			newPrompt.RequiresLineOfSight = false
			newPrompt.Style = Enum.ProximityPromptStyle.Custom
			newPrompt.Parent = primaryPart
			newPrompt.Triggered:Connect(function(grabPlayer)
				if not grabPlayer or StealService:IsStealing(grabPlayer) then return end
				if grabPlayer:GetAttribute("IsTrading") then
					NotificationService.Notify(grabPlayer, "<font color=\"#FF0000\">You can't grab brainrots while in a trade!</font>", 3, "Sounds.Sfx.Error")
					return
				end
				newPrompt.Enabled = false
				dropGrabbed = true

				local ok = StealService:SimulateSteal(
					grabPlayer.Name, animalName,
					nil, nil, nil, nil, true
				)
				if ok then

					local steal = activeSteals[grabPlayer]
					if steal and steal.Model then
						steal.Model:SetAttribute("DropRemainingTime", dropRemaining)
					end

					dropModel:Destroy()
				else

					dropGrabbed = false
					newPrompt.Enabled = true
				end
			end)
		end
	end
end)

return StealService