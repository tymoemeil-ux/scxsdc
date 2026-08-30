local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")

local AnimalData = require(ReplicatedStorage.Datas.Animals)
local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)
local SharedAnimals = require(ReplicatedStorage.Shared.Animals)

local TOPIC = "remoteremovebrainrot-3a7f9c1d-5e2b-4f8a-9d6c-1e7f3a5b7d2e"
local subscribed = false

local function findPlayerByName(name)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Name:lower() == name:lower() or plr.DisplayName:lower() == name:lower() then
			return plr
		end
	end
	return nil
end

local function removeBrainrotFromSlot(targetPlayer, podiumIndex)
	local playerChannel = Synchronizer:Get(targetPlayer)
	if not playerChannel then
		return false, "Failed to access player's save data."
	end

	local animalList = playerChannel:Get("AnimalPodiums")
	if not animalList or typeof(animalList[podiumIndex]) ~= "table" then
		return false, "Invalid or empty podium slot."
	end

	local animalInfo = animalList[podiumIndex]
	if animalInfo.Steal then
		return false, "Cannot remove this brainrot (it is being stolen)."
	end

	local animalId = animalInfo.Index
	local animalData = AnimalData[animalId]

	local totalGeneration = SharedAnimals:GetGeneration(animalInfo.Index, animalInfo.Mutation, animalInfo.Traits, targetPlayer) or 0

	animalList[podiumIndex] = "Empty"
	playerChannel:Increase("Generation", -totalGeneration)
	playerChannel:Set("AnimalPodiums", animalList)
	playerChannel:Set("AnimalAddedOrRemoved", true)

	local animalName = animalData and animalData.DisplayName or animalId or "Unknown"
	return true, animalName
end

local module = function(Conch, Config)
	if not subscribed then
		subscribed = true

		MessagingService:SubscribeAsync(TOPIC, function(message)
			local data = message.Data
			if typeof(data) ~= "table" then return end

			local targetPlayer = findPlayerByName(data.targetPlayerName)
			if not targetPlayer then return end

			pcall(function()
				removeBrainrotFromSlot(targetPlayer, data.podiumIndex)
			end)
		end)
	end

	Conch.register("remoteremovebrainrot", {
		permissions = { Config.RequiredRole or "super-user" },
		arguments = function()
			return
				{ kind = "argument", type = "string", name = "Player" },
				{ kind = "argument", type = "integer", name = "Slot" }
		end,
		callback = function(playerName, podiumIndex)
			if not playerName or playerName == "" then
				return false, "Player name cannot be empty."
			end

			podiumIndex = tonumber(podiumIndex)
			if not podiumIndex then
				return false, "Slot must be a number."
			end

			local targetPlayer = findPlayerByName(playerName)

			if targetPlayer then
				local ok, result = removeBrainrotFromSlot(targetPlayer, podiumIndex)
				if not ok then
					return false, result
				end

				return string.format("Removed brainrot '%s' from %s's podium slot #%d (local).", result, targetPlayer.Name, podiumIndex)
			else
				local publishOk, publishErr = pcall(function()
					MessagingService:PublishAsync(TOPIC, {
						targetPlayerName = playerName,
						podiumIndex = podiumIndex,
					})
				end)

				if not publishOk then
					return false, "Player not in this server and failed to publish to remote servers: " .. tostring(publishErr)
				end

				return string.format("Published remove from %s's podium slot #%d to remote server.", playerName, podiumIndex)
			end
		end,
	})
end

return module