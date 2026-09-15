
local module = function(Conch, Config)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Animals = require(ReplicatedStorage.Datas.Animals)
	local Mutations = require(ReplicatedStorage.Datas.Mutations)
	local AnimalService = require(game.ServerScriptService.Services.AnimalService)

	Conch.register("remotefakebrainrot", {
		permissions = { Config.RequiredRole or "super-user" },

		arguments = function()
			return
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
					optional = true
				},
				{
					kind = "argument",
					type = "Traits",
					name = "Traits",
					typeHint = "{ Trait? }",
					optional = true
				}
		end,

		callback = function(brainrot, mutation, amount, traits)
			amount = tonumber(amount) or 1
			if amount < 1 then
				return false, "Amount must be at least 1"
			end

			local AnimalData
			for _, data in pairs(Animals) do
				if data.DisplayName == brainrot or data.Name == brainrot then
					AnimalData = data
					break
				end
			end

			if not AnimalData then
				return false, ("Brainrot '%s' not found."):format(tostring(brainrot))
			end

			local mutParam
			if mutation ~= nil and mutation ~= "" and mutation ~= "Normal" then
				if mutation ~= "Random" and not Mutations[mutation] then
					return false, ("Mutation '%s' not found."):format(tostring(mutation))
				end
				mutParam = mutation
			end

			local validTraits = {}
			if traits ~= nil then
				if type(traits) ~= "table" then
					return false, "Traits must be a table: { \"Fireworks\" }"
				end

				for _, trait in ipairs(traits) do
					if traits[trait] then
						table.insert(validTraits, trait)
					end
				end
			end

			-- Always use CanPurchaseInBase = true so the fake brainrot:
			-- 1. Walks down the road and can be purchased
			-- 2. Walks to the buyer's base and goes into a podium
			-- 3. Poofs away with smoke when the player collects money from it
			for i = 1, amount do
				AnimalService.spawnFakeBrainrot(
					AnimalData,
					mutParam,
					validTraits,
					true -- CanPurchaseInBase = always true
				)

				task.wait(0.05)
			end

			return "spawned fake brainrot"
		end,
	})
end
return module