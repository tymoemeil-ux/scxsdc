local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Conch = require(ReplicatedStorage.Packages.Conch)

local Animals = require(ReplicatedStorage.Datas.Animals)
local Mutations = require(ReplicatedStorage.Datas.Mutations)
local Traits = require(ReplicatedStorage.Datas.Traits)

local AnimalService = require(game.ServerScriptService.Services.AnimalService)

local module = function(_, Config)

	Conch.register("remotespawnbrainrot", {
		permissions = { Config.RequiredRole or "super-user" },

		arguments = function()
			return
				{
					kind = "argument",
					type = "string",
					name = "player name",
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
				optional = true,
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

		callback = function(playerName, brainrot, mutation, amount, traits)

			local player = game.Players:FindFirstChild(playerName)

			if not player then
				return "Player not found"
			end

			amount = tonumber(amount) or 1

			if amount < 1 then
				return "Amount must be at least 1"
			end

			local AnimalData

			for _, data in pairs(Animals) do
				if data.DisplayName == brainrot or data.Name == brainrot then
					AnimalData = data
					break
				end
			end

			if not AnimalData then
				return ("Brainrot '%s' not found."):format(tostring(brainrot))
			end

			local mutParam

			if mutation and mutation ~= "" and mutation ~= "Normal" then
				if Mutations[mutation] then
					mutParam = mutation
				end
			end

			local validTraits = {}

			if type(traits) == "table" then
				for _, trait in ipairs(traits) do
					if Traits[trait] then
						table.insert(validTraits, trait)
					end
				end
			end

			for i = 1, amount do
				AnimalService.spawnAnimalCustom(
					AnimalData,
					mutParam,
					validTraits,
					player
				)

				task.wait(0.05)
			end

			return ("sent 1 %s x%d for %s"):format(
				AnimalData.DisplayName or AnimalData.Name,
				amount,
				player.Name
			)
		end,
	})

end

return module