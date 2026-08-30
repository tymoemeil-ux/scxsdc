-- BY SHADOW / windahbatubaranew 
-- NAME MAP : Steal a Brainrot Modification
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Conch = require(ReplicatedStorage.Packages.Conch)
local Animals = require(ReplicatedStorage.Datas.Animals)

local module = function(_, Config)
	Conch.register("generatecode", {
		permissions = { Config.RequiredRole or "limited-commands" },

		arguments = function()
			return
				{
					kind = "argument",
					type = "Brainrot",
					name = "Brainrot",
				},
				{
					kind = "argument",
					type = "number",
					name = "Amount",
				}
		end,

		callback = function(brainrot, amount)
			amount = tonumber(amount) or 1
			
			if amount < 1 then
				return "Amount must be at least 1!"
			end

			-- Cari animal data (key adalah nama animal)
			local animalName = nil
			local animalData = nil
			for name, data in pairs(Animals) do
				if data.DisplayName == brainrot or name == brainrot then
					animalName = name
					animalData = data
					break
				end
			end

			if not animalData then
				return "Brainrot '" .. tostring(brainrot) .. "' not found!"
			end

			local CodeService = require(ServerScriptService.Services.CodeService)

			-- Gunakan key (animalName) untuk konsistensi
			local code, err = CodeService.GenerateCode(animalName, amount)

			if not code then
				return err or "Failed to generate code"
			end

			-- Return formatted message
			local result = "\nCode generated!\n\n"
			result = result .. "Code: " .. code .. "\n"
			result = result .. "Brainrot: " .. (animalData.DisplayName or brainrot) .. "\n"
			result = result .. "Max Redeems: " .. tostring(amount) .. "\n\n"
			result = result .. "enjoy your code bro"

			return result
		end,
	})
end

return module