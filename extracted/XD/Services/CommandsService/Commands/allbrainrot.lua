local module = function(Conch, Config)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local Animals = require(ReplicatedStorage.Datas.Animals)
	local AnimalService = require(game.ServerScriptService.Services.AnimalService)

	Conch.register("allbrainrot", {
		permissions = { Config.RequiredRole or "super-user" },

		description = "Spawn all brainrots in the game",

		arguments = function()
			return {
				{
					kind = "argument",
					type = "Mutation",
					name = "Mutation",
					optional = true,
				},
			}
		end,

		callback = function(mutation)
			local mutParam = nil
			if mutation ~= nil and mutation ~= "" and mutation ~= "Normal" then
				local Mutations = require(ReplicatedStorage.Datas.Mutations)
				if not Mutations[mutation] then
					return false, ("Mutation '%s' not found."):format(tostring(mutation))
				end
				mutParam = mutation
				end

			local count = 0
			for animalName, animalData in pairs(Animals) do
				if type(animalData) == "table" and animalData.DisplayName then
					AnimalService.spawnAnimalCustom(
						animalData,
						mutParam,
						nil,
						nil,
						nil,
						nil
					)
					count = count + 1
					task.wait(0.05)
				end
			end

			return ("Spawned %d brainrots"):format(count)
		end,
	})
end

return module