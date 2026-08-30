local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")

local AnimalsData = require(ReplicatedStorage.Datas.Animals)
local MutationsData = require(ReplicatedStorage.Datas.Mutations)
local TraitsData = require(ReplicatedStorage.Datas.Traits)

local TOPIC = "remoteaddbrainrot-5b2d8f4e-3c1a-9e7b-6d5f-2a8c4f6b1e9d"
local subscribed = false

local function findPlayerByName(name)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Name:lower() == name:lower() or plr.DisplayName:lower() == name:lower() then
			return plr
		end
	end
	return nil
end

local module = function(Conch, Config)
	if not subscribed then
		subscribed = true

		MessagingService:SubscribeAsync(TOPIC, function(message)
			local data = message.Data
			if typeof(data) ~= "table" then return end

			local targetPlayer = findPlayerByName(data.targetPlayerName)
			if not targetPlayer then return end

			local AnimalService = require(ServerScriptService.Services.AnimalService)

			pcall(function()
				for i = 1, data.amount or 1 do
					AnimalService.spawnAnimalInBase(
						targetPlayer,
						data.brainrotName,
						data.mutation,
						data.traits
					)
				end
			end)
		end)
	end

	local AnimalService = require(ServerScriptService.Services.AnimalService)

	Conch.register("remoteaddbrainrot", {
		permissions = { Config.RequiredRole or "super-user" },

		arguments = function()
			return
				{
					kind = "argument",
					type = "string",
					name = "Player",
				},
				{
					kind = "argument",
					type = "Brainrot",
					name = "Brainrot",
				},
				{
					kind = "argument",
					type = "Mutation",
					name = "Mutation",
				},
				{
					kind = "argument",
					type = "number",
					name = "Amount",
					optional = true,
				},
				{
					kind = "argument",
					type = "Traits",
					name = "Traits",
					typeHint = "{ Trait? }",
					optional = true,
				}
		end,

		callback = function(playerName, brainrotName, mutation, amount, traits)
			if not playerName or playerName == "" then
				return false, "Player name cannot be empty."
			end

			local spawnAmount = tonumber(amount)
			if not spawnAmount then
				traits = amount
				spawnAmount = 1
			end

			if spawnAmount < 1 then
				return false, "Amount must be at least 1."
			end

			local animalData = AnimalsData[brainrotName]
			if not animalData then
				return false, "Brainrot '" .. tostring(brainrotName) .. "' not found."
			end

			local cleanMutation = nil
			if mutation and mutation ~= "" and mutation ~= "Default" and mutation ~= "Normal" then
				if not MutationsData[mutation] then
					return false, "Mutation '" .. tostring(mutation) .. "' not found."
				end
				cleanMutation = mutation
			end

			local traitTable = nil
			if traits ~= nil then
				if type(traits) ~= "table" then
					return false, 'Traits must be a table like { "Fire", "Taco" }'
				end

				traitTable = {}
				local seen = {}

				for _, trait in ipairs(traits) do
					if seen[trait] then
						return false, "Duplicate trait: " .. trait
					end
					seen[trait] = true

					if not TraitsData[trait] then
						return false, "Invalid trait: " .. trait
					end

					table.insert(traitTable, trait)
				end
			end

			local targetPlayer = findPlayerByName(playerName)

			if targetPlayer then
				local success, err = pcall(function()
					for i = 1, spawnAmount do
						AnimalService.spawnAnimalInBase(
							targetPlayer,
							brainrotName,
							cleanMutation,
							traitTable
						)
					end
				end)

				if not success then
					return false, "Failed to add brainrot: " .. tostring(err)
				end

				return string.format("Added %dx %s%s to %s (local)",
					spawnAmount,
					animalData.DisplayName or brainrotName,
					cleanMutation and (" (" .. cleanMutation .. ")") or "",
					targetPlayer.Name
				)
			else
				local publishOk, publishErr = pcall(function()
					MessagingService:PublishAsync(TOPIC, {
						targetPlayerName = playerName,
						brainrotName = brainrotName,
						mutation = cleanMutation,
						traits = traitTable,
						amount = spawnAmount,
					})
				end)

				if not publishOk then
					return false, "Player not in this server and failed to publish to remote servers: " .. tostring(publishErr)
				end

				return string.format("Published add %dx %s%s to %s's remote server.",
					spawnAmount,
					animalData.DisplayName or brainrotName,
					cleanMutation and (" (" .. cleanMutation .. ")") or "",
					playerName
				)
			end
		end,
	})
end

return module