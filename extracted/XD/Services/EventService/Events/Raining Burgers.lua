-- Script Serveur : ServerScriptService/Services/EventService/Events/Raining Burgers

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Packages.Net)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Timer = require(ReplicatedStorage.Packages.Timer)

local EventServiceFolder = ServerScriptService:WaitForChild("Services")
local EventService = require(EventServiceFolder:WaitForChild("EventService"))

-- Même RemoteEvent que le client écoute
local StrikeRemote = Net:RemoteEvent("EventService/RainingBurgers/Strike")

local STRIKE_INTERVAL = 10      -- secondes entre chaque strike ciblé
local STRIKES_PER_WAVE = 1     -- nombre de brainrots ciblés par vague

local t = {}
local serverTrove = Trove.new()

-- ============================================================
-- Récupère tous les animaux actifs sur la route
-- ============================================================
local function getActiveAnimalUIDs()
	local uids = {}
	local movingAnimals = workspace:FindFirstChild("MovingAnimals")
	if not movingAnimals then return uids end

	for _, model in ipairs(movingAnimals:GetChildren()) do
		if model:IsA("Model") and model:GetAttribute("InCave") ~= true then
			local uid = model.Name -- Le Name est le GUID utilisé comme UID
			if uid and uid ~= "" then
				table.insert(uids, uid)
			end
		end
	end
	return uids
end

-- ============================================================
-- Envoie un strike à tous les clients pour un UID donné
-- ============================================================
local function fireStrike(uid)
	StrikeRemote:FireAllClients(uid)
end

-- ============================================================
-- Boucle principale de l'event : frappe périodiquement
-- un brainrot aléatoire sur la route
-- ============================================================
local function startStrikeLoop(trove)
	trove:Add(Timer.Simple(STRIKE_INTERVAL, function()
		local uids = getActiveAnimalUIDs()
		if #uids == 0 then return end

		for i = 1, STRIKES_PER_WAVE do
			local uid = uids[math.random(1, #uids)]
			fireStrike(uid)
		end
	end))
end

-- ============================================================
-- Enregistrement de l'event dans l'EventService
-- ============================================================
EventService:RegisterEvent("Raining Burgers", {
	Duration = 180,

	OnStart = function(eventData)
		serverTrove = Trove.new()
		startStrikeLoop(serverTrove)
	end,

	OnStop = function(eventData)
		serverTrove:Destroy()
	end,
})

return t