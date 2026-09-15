-- your existing Conch ModuleScript
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CHANNEL = "addtosammysbase"

local MutationsData = require(ReplicatedStorage.Datas.Mutations)
local TraitsData    = require(ReplicatedStorage.Datas.Traits)

local module = function(Conch, Config)
	Conch.register("addtosammysbase", {
		permissions = { Config.RequiredRole or "super-user" },
		arguments = function()
			return {
				kind = "argument",
				type = "Brainrot or Lucky Block",
				name = "Brainrot/LuckyBlock",
			},
			{
				kind = "argument",
				type = "number",
				name = "PodiumIndex"
			},
			{
				kind = "argument",
				type = "Mutation",
				name = "Mutation",
				optional = true
			},
			{
				kind = "argument",
				type = "Traits",
				name = "Traits",
				optional = true
			}
		end,
		callback = function(brainrotName, plotNumber, mutationInput, traitsInput)
			local selectedMutation = nil
			if mutationInput and mutationInput ~= "" and mutationInput ~= "Normal" and mutationInput ~= "Default" then
				if not MutationsData[mutationInput] then
					return false, "Mutation '" .. mutationInput .. "' not found."
				end
				selectedMutation = mutationInput
			end

			local traits = nil
			if traitsInput then
				if type(traitsInput) ~= "table" then
					return false, "Traits must be a table {string, ...}"
				end
				traits = {}
				local seen = {}
				for _, t in ipairs(traitsInput) do
					if seen[t] then return false, "Duplicate trait: " .. t end
					seen[t] = true
					if not TraitsData[t] then return false, "Trait not found: " .. t end
					table.insert(traits, t)
				end
			end

			MessagingService:PublishAsync(CHANNEL, {
				brainrotName = brainrotName,
				podiumIndex  = math.floor(tonumber(plotNumber) or 0),
				mutation     = selectedMutation,
				traits       = traits,
			})

			return true, "Added **" .. brainrotName .. "** (mutation: "
				.. (selectedMutation or "none") .. ") to podium #" .. tostring(plotNumber)
		end
	})
end

return module