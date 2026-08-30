-- SleepyEventService (Server-Side)
-- Gère la logique serveur de l'événement Sleepy :
--   • Détection des animaux endormis (mutation Sleepy)
--   • Broadcast des VFX de sommeil aux clients
--   • Timer de l'event et nettoyage

local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players             = game:GetService("Players")
local CollectionService   = game:GetService("CollectionService")

local module = {}

-- ─────────────────────────────────────────────────────────────
-- Dépendances
-- ─────────────────────────────────────────────────────────────
local Trove       = require(ReplicatedStorage.Packages.Trove).new()
local Net         = require(ReplicatedStorage.Packages.Net)
local Timer       = require(ReplicatedStorage.Packages.Timer)

local AnimalService  = require(ServerScriptService.Services.AnimalService)
local EventService   = require(ServerScriptService.Services.EventService)
local MoneyService   = require(ServerScriptService.Services.MoneyService)
local NotificationService = require(ServerScriptService.Services.NotificationService)

-- ─────────────────────────────────────────────────────────────
-- Remotes
-- ─────────────────────────────────────────────────────────────
-- Envoyé aux clients pour déclencher le VFX de sommeil sur un animal
local sleepVFXRemote = Net:RemoteEvent("EventService/Phase 1: Sleepy/PlaySleepVFX")

-- ─────────────────────────────────────────────────────────────
-- Constantes
-- ─────────────────────────────────────────────────────────────
local SLEEPY_TRAIT         = "Sleepy"
local SLEEP_CHECK_INTERVAL = 2       -- secondes entre chaque scan des animaux
local SLEEP_RADIUS         = 15      -- rayon de détection autour d'un NPC endormi
local SLEEP_DURATION       = 180     -- durée de l'event en secondes
local SLEEP_REWARD_MONEY   = 50      -- argent donné pour chaque animal endormi récupéré
local WAKE_UP_SCORE        = 100     -- score collectif pour réveiller Jandel

-- ─────────────────────────────────────────────────────────────
-- État interne
-- ─────────────────────────────────────────────────────────────
local eventScore        = 0
local sleepingAnimals   = {}   -- [animalIndex] = true, animaux actuellement endormis
local interactionCooldown = {} -- [Player] = os.clock() du dernier wake-up

-- ─────────────────────────────────────────────────────────────
-- Utilitaires
-- ─────────────────────────────────────────────────────────────

-- Met à jour l'attribut réseau de l'event
local function setEventActive(active: boolean)
	ReplicatedStorage:SetAttribute("Phase1SleepyEvent", active or nil)
end

-- Endort un animal : lui applique le trait Sleepy et notifie les clients
local function sleepAnimal(animalIndex: string, animalModel: Model)
	if sleepingAnimals[animalIndex] then return end
	sleepingAnimals[animalIndex] = true

	-- Applique le trait côté serveur
	local ok, err = pcall(function()
		AnimalService:AddTraits(animalModel, { SLEEPY_TRAIT })
	end)
	if not ok then
		warn("[SleepyEventService] AddTraits échoué :", err)
	end

	-- Broadcast VFX aux clients
	sleepVFXRemote:FireAllClients(animalIndex)
end

-- Réveille un animal et récompense le joueur
local function wakeAnimal(player: Player, animalIndex: string)
	if not sleepingAnimals[animalIndex] then return end

	-- Cooldown de 1s par joueur pour éviter le spam
	local now = os.clock()
	if interactionCooldown[player] and (now - interactionCooldown[player]) < 1 then
		return
	end
	interactionCooldown[player] = now

	sleepingAnimals[animalIndex] = nil
	eventScore += 1

	-- Récompense argent
	local ok, err = pcall(function()
		MoneyService:Add(player, SLEEP_REWARD_MONEY)
	end)
	if not ok then
		warn("[SleepyEventService] MoneyService:Add échoué :", err)
	end

	-- Notification au joueur
	pcall(function()
		NotificationService.Notify(player, string.format("+$%d pour avoir réveillé un brainrot !", SLEEP_REWARD_MONEY))
	end)
end

-- ─────────────────────────────────────────────────────────────
-- Scan périodique des animaux pour les endormir
-- ─────────────────────────────────────────────────────────────

-- Récupère tous les animaux actifs avec leur modèle et index
local function getActiveAnimalsWithIndex(): {{index: string, model: Model}}
	local result = {}
	-- AnimalService.ActiveAnimals est la table interne {[animalName] = {Model, Data, ...}}
	-- On parcourt workspace.MovingAnimals pour trouver les modèles
	local movingFolder = workspace:FindFirstChild("MovingAnimals")
	if not movingFolder then return result end

	for _, model in ipairs(movingFolder:GetChildren()) do
		if model:IsA("Model") then
			local index = model:GetAttribute("Index")
			if index then
				table.insert(result, { index = index, model = model })
			end
		end
	end
	return result
end

-- Scan : endort aléatoirement certains animaux
local function scanAndSleepAnimals()
	local animals = getActiveAnimalsWithIndex()
	for _, entry in ipairs(animals) do
		-- 10% de chance d'endormir un animal non encore endormi
		if not sleepingAnimals[entry.index] and math.random(1, 10) == 1 then
			sleepAnimal(entry.index, entry.model)
		end
	end
end

-- ─────────────────────────────────────────────────────────────
-- Remote de réveil (client → serveur)
-- ─────────────────────────────────────────────────────────────
-- Le client envoie "EventService/Phase 1: Sleepy/WakeAnimal" avec l'animalIndex
-- quand le joueur interagit avec une plante/hitbox

-- ─────────────────────────────────────────────────────────────
-- Cycle de vie
-- ─────────────────────────────────────────────────────────────

function module.OnLoad(eventData) end

function module.OnStart(eventData)
	-- Reset
	eventScore          = 0
	sleepingAnimals     = {}
	interactionCooldown = {}

	setEventActive(true)

	-- ── Remote de réveil des animaux ─────────────────────────
	local wakeRemote = Net:RemoteEvent("EventService/Phase 1: Sleepy/WakeAnimal")
	Trove:Add(wakeRemote.OnServerEvent:Connect(function(player, animalIndex)
		if typeof(animalIndex) ~= "string" then return end
		wakeAnimal(player, animalIndex)
	end))

	-- ── Nettoyage déconnexion ─────────────────────────────────
	Trove:Add(Players.PlayerRemoving:Connect(function(player)
		interactionCooldown[player] = nil
	end))

	-- ── Scan périodique ───────────────────────────────────────
	Trove:Add(Timer.Simple(SLEEP_CHECK_INTERVAL, function()
		if not EventService:IsEventActive("Phase 1: Sleepy") then return end
		scanAndSleepAnimals()
	end, true))

	-- ── Fin de l'event ────────────────────────────────────────
	Trove:Add(task.delay(SLEEP_DURATION, function()
		setEventActive(false)
	end))
end

function module.OnStop(eventData)
	Trove:Destroy()
	setEventActive(false)

	-- Reset état
	eventScore          = 0
	sleepingAnimals     = {}
	interactionCooldown = {}
end

return module