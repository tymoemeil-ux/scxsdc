local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local Net = require(ReplicatedStorage.Packages.Net)
local AnimalService = require(ServerScriptService.Services.AnimalService)

local Spain = {}

-- === Config ===
local TRAIT_INTERVAL = 5      -- toutes les 5 secondes
local TRAIT_NAME = "Spain"
local TRAIT_VFX_DURATION = 2

-- === State ===
local isActive = false
local loopThread = nil

-- === Remotes / VFX ===
local BurstRemote = Net:RemoteEvent("EventService/Spain/Burst")
local BurstVFXFolder = ReplicatedStorage.Vfx.LiveSoccerBursts
local TraitVFXFolder = ReplicatedStorage.Vfx.Traits.Spain

-- Vérifie si un brainrot a déjà le trait "Spain"
local function hasSpainTrait(animalModel: Model): boolean
	local traitJson = animalModel:GetAttribute("Traits")
	if not traitJson then
		return false
	end

	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, traitJson)
	if not ok or type(decoded) ~= "table" then
		return false
	end

	for _, trait in ipairs(decoded) do
		if trait == TRAIT_NAME then
			return true
		end
	end

	return false
end

-- Choisit un brainrot cible parmi ceux du tapis (hors cave, sans le trait Spain)
local function pickTargetAnimal(): Model?
	local roadAnimals = AnimalService.GetRoadAnimals()
	local candidates = {}

	for _, animalModel in ipairs(roadAnimals) do
		if AnimalService.CanReceiveTrait(animalModel) and not hasSpainTrait(animalModel) then
			table.insert(candidates, animalModel)
		end
	end

	if #candidates == 0 then
		return nil
	end

	return candidates[math.random(1, #candidates)]
end

-- Joue le burst VFX + remote client à une position donnée
local function fireBurst(position: Vector3)
	BurstRemote:FireAllClients(position)

	local template = BurstVFXFolder:FindFirstChildWhichIsA("BasePart")
		or BurstVFXFolder:FindFirstChildOfClass("Folder")

	if template then
		local clone = template:Clone()
		if clone:IsA("BasePart") then
			clone.CFrame = CFrame.new(position)
			clone.Anchored = true
			clone.CanCollide = false
			clone.CanQuery = false
			clone.CanTouch = false
			clone.Parent = workspace

			for _, descendant in ipairs(clone:GetDescendants()) do
				if descendant:IsA("ParticleEmitter") then
					descendant:Emit(descendant:GetAttribute("EmitCount") or 20)
				end
			end

			task.delay(3, function()
				clone:Destroy()
			end)
		end
	end
end

-- Joue le VFX de trait sur le brainrot qui vient de recevoir "Spain"
local function playTraitVFX(animalModel: Model)
	local rootPart = animalModel.PrimaryPart
	if not rootPart then
		return
	end

	for _, child in ipairs(TraitVFXFolder:GetChildren()) do
		local clone = child:Clone()
		clone.Parent = rootPart

		if clone:IsA("ParticleEmitter") then
			clone.Enabled = true
			clone:Emit(clone:GetAttribute("EmitCount") or 20)
		end

		task.delay(TRAIT_VFX_DURATION, function()
			if clone then
				clone:Destroy()
			end
		end)
	end
end

-- Donne le trait Spain à un brainrot cible + joue les VFX associés
local function giveSpainTrait()
	local target = pickTargetAnimal()
	if not target or not target.PrimaryPart then
		return
	end

	if not AnimalService.CanReceiveTrait(target) then
		return
	end

	AnimalService:AddTraits(target, { TRAIT_NAME })

	local position = target.PrimaryPart.Position
	fireBurst(position)
	playTraitVFX(target)
end

function Spain.OnStart()
	if isActive then
		return
	end
	isActive = true
	ReplicatedStorage:SetAttribute("SpainEvent", true)

	loopThread = task.spawn(function()
		while isActive do
			task.wait(TRAIT_INTERVAL)
			giveSpainTrait()
		end
	end)
end

function Spain.OnStop()
	if not isActive then
		return
	end
	isActive = false
	ReplicatedStorage:SetAttribute("SpainEvent", false)

	if loopThread then
		task.cancel(loopThread)
		loopThread = nil
	end
end

return Spain