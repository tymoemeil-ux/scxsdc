local module = function(Conch, Config)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ServerStorage = game:GetService("ServerStorage")
	local ServerScriptService = game:GetService("ServerScriptService")
	local Players = game:GetService("Players")

	local Net = require(ReplicatedStorage.Packages.Net)
	local NotificationEvent = Net:RemoteEvent("NotificationService/Notify")
	local CraftingMachineService = require(ServerScriptService.Services.CraftingMachineService)
	local CraftingData = require(ServerStorage.Modules.CraftingData)
	local AnimalsDB = require(ReplicatedStorage.Datas.Animals)
	local RaritiesDB = require(ReplicatedStorage.Datas.Rarities)
	local CRAFT_TIMES = {Common=120,Rare=240,Epic=420,Legendary=900,Mythic=1800,["Brainrot God"]=2700,Secret=5400,OG=10800,Cosmic=14400}

	local function getRarityColorHex(rarity)
		local rarityData = RaritiesDB[rarity]
		if rarityData and rarityData.Color then
			local color = rarityData.Color
			return string.format("#%02X%02X%02X", math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255))
		end
		return "#00FF00"
	end

	Conch.register("addcraftingmachineglobal", {
		permissions = { Config.RequiredRole or "super-user" },
		arguments = function()
			return
				{ kind="argument", type="Brainrot", name="Result Brainrot" },
				{ kind="argument", type="Brainrot", name="Ingredient 1" },
				{ kind="argument", type="Brainrot", name="Ingredient 2", optional=true },
				{ kind="argument", type="Brainrot", name="Ingredient 3", optional=true },
				{ kind="argument", type="Brainrot", name="Ingredient 4", optional=true }
		end,
		callback = function(result, ing1, ing2, ing3, ing4)
			if not AnimalsDB[result] then return "Error: invalid brainrot '"..tostring(result).."'" end
			if not ing1 or ing1=="" then return "Error: Ingredient 1 required!" end
			local ingredients = {ing1}
			for _, ing in ipairs({ing2,ing3,ing4}) do
				if ing and ing~="" then
					if not AnimalsDB[ing] then return "Error: invalid ingredient '"..ing.."'" end
					table.insert(ingredients, ing)
				end
			end
			local rarity = AnimalsDB[result].Rarity
			if not rarity then return "Error: no rarity for '"..result.."'" end
			if not CraftingData.Rarities[rarity] then
				CraftingData.Rarities[rarity] = {CraftTime=900, Brainrots={}}
			end
			local craftTime = CRAFT_TIMES[rarity] or CraftingData.Rarities[rarity].CraftTime or 900
			local colorHex = getRarityColorHex(rarity)
			local notificationMessage = "<font color='" .. colorHex .. "'>" .. result .. "</font> has been added to the craft machine!"

			CraftingMachineService.addCustomRecipe(rarity, {
				Name=result, Recipe=ingredients, Cost=1000000, CraftTime=craftTime,
			})

			-- Envoyer la notification à tous les joueurs (même méthode que addcraftingcyber)
			for _, player in ipairs(Players:GetPlayers()) do
				NotificationEvent:FireClient(player, notificationMessage, 5, "Sounds.Sfx.Success")
			end

			return "✅ Added '"..result.."' ("..rarity..") | "..table.concat(ingredients,", ").." | Unlimited"
		end,
	})
end
return module