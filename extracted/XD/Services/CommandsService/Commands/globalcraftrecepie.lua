local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local MessagingService = game:GetService("MessagingService")

local Net = require(ReplicatedStorage.Packages.Net)
local NotificationEvent = Net:RemoteEvent("NotificationService/Notify")

local CRAFT_NOTIFY_CHANNEL = "GlobalCraftRecipeNotify"

local module = function(Conch, Config)
	local ServerStorage = game:GetService("ServerStorage")
	local ServerScriptService = game:GetService("ServerScriptService")

	local CraftingMachineService = require(ServerScriptService.Services.CraftingMachineService)
	local CraftingData = require(ServerStorage.Modules.CraftingData)
	local AnimalsDB = require(ReplicatedStorage.Datas.Animals)
	local RaritiesDB = require(ReplicatedStorage.Datas.Rarities)

	-- Helper function to get hex color from rarity
	local function getRarityColorHex(rarity)
		local rarityData = RaritiesDB[rarity]
		if rarityData and rarityData.Color then
			local color = rarityData.Color
			return string.format("#%02X%02X%02X", math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255))
		end
		return "#00FF00" -- Default green
	end

	Conch.register("globalcraftrecepie", {
		permissions = { Config.RequiredRole or "super-user" },

		arguments = function()
			return
				{
					kind = "argument",
					type = "number",
					name = "Max Crafts (0 = unlimited)",
				},
			{
				kind = "argument",
				type = "Brainrot",
				name = "Result Brainrot",
			},
			{
				kind = "argument",
				type = "Brainrot",
				name = "Ingredient 1 (Required)",
			},
			{
				kind = "argument",
				type = "Brainrot",
				name = "Ingredient 2 (Optional)",
				optional = true,
			},
			{
				kind = "argument",
				type = "Brainrot",
				name = "Ingredient 3 (Optional)",
				optional = true,
			},
			{
				kind = "argument",
				type = "Brainrot",
				name = "Ingredient 4 (Optional)",
				optional = true,
			}
		end,

		callback = function(maxCrafts, resultBrainrot, ingredient1, ingredient2, ingredient3, ingredient4)
			-- Validate maxCrafts
			if maxCrafts == nil then
				return "Error: Max Crafts is required! Use 0 for unlimited."
			end
			if maxCrafts < 0 then
				return "Error: Max Crafts cannot be negative! Use 0 for unlimited."
			end

			-- Validate the result brainrot exists
			local resultData = AnimalsDB[resultBrainrot]
			if not resultData then
				return "Error: '" .. resultBrainrot .. "' is not a valid brainrot!"
			end

			-- Validate ingredient 1 is provided (required)
			if not ingredient1 or ingredient1 == "" then
				return "Error: Ingredient 1 is required!"
			end

			-- Build ingredients list, filtering out empty/nil optional ingredients
			local ingredients = {}
			table.insert(ingredients, ingredient1)

			-- Add optional ingredients if provided
			for i, ingredient in ipairs({ingredient2, ingredient3, ingredient4}) do
				if ingredient and ingredient ~= "" then
					table.insert(ingredients, ingredient)
				end
			end

			-- Validate all ingredients exist
			for i, ingredient in ipairs(ingredients) do
				local ingredientData = AnimalsDB[ingredient]
				if not ingredientData then
					return "Error: '" .. ingredient .. "' (ingredient " .. i .. ") is not a valid brainrot!"
				end
			end

			-- Get the rarity of the result brainrot
			local rarity = resultData.Rarity
			if not rarity then
				return "Error: '" .. resultBrainrot .. "' has no rarity defined!"
			end

			-- Check if this rarity exists in CraftingData
			if not CraftingData.Rarities[rarity] then
				CraftingData.Rarities[rarity] = {
					CraftTime = 900,
					Brainrots = {}
				}
			end

			-- Check if recipe already exists in CraftingData
			local recipeExists = false
			for _, existingRecipe in ipairs(CraftingData.Rarities[rarity].Brainrots) do
				if existingRecipe.Name == resultBrainrot then
					existingRecipe.Recipe = ingredients
					existingRecipe.Cost = existingRecipe.Cost or 1000000
					recipeExists = true
					break
				end
			end

			if not recipeExists then
				table.insert(CraftingData.Rarities[rarity].Brainrots, {
					Name = resultBrainrot,
					Recipe = ingredients,
					Cost = 1000000
				})
			end

			-- Get the craft time for this rarity
			local craftTime = CraftingData.Rarities[rarity].CraftTime or 900

			-- Add the recipe to the current list (uses unique key to avoid overriding)
			CraftingMachineService.addRecipeToList(rarity, {
				Name = resultBrainrot,
				Recipe = ingredients,
				Cost = 1000000,
				CraftTime = craftTime,
				MaxCrafts = maxCrafts
			})

			-- If MaxCrafts > 0, register as a global recipe that persists across refreshes
			if maxCrafts > 0 then
				CraftingMachineService.addGlobalRecipe(rarity, {
					Name = resultBrainrot,
					Recipe = ingredients,
					Cost = 1000000,
					CraftTime = craftTime,
					MaxCrafts = maxCrafts
				})
			else
				-- MaxCrafts = 0 means unlimited, stays until refresh (remove any existing global recipe for this rarity)
				CraftingMachineService.removeGlobalRecipe(rarity)
			end

			-- Notify all players with rarity color (local server)
			local colorHex = getRarityColorHex(rarity)
			local limitedText = maxCrafts > 0 and "a limited " or ""
			local notifyText = "eliran has added " .. limitedText .. "<font color='" .. colorHex .. "'>" .. resultBrainrot .. "</font> to the <font color='#008CFF'>Cyber Craft Machine</font>"

			for _, player in ipairs(Players:GetPlayers()) do
				pcall(function()
					NotificationEvent:FireClient(player, notifyText, 5, "Sounds.Sfx.Success")
				end)
			end

			-- Notify all players on other servers via MessagingService
			pcall(function()
				MessagingService:PublishAsync(CRAFT_NOTIFY_CHANNEL, {
					Text = notifyText
				})
			end)

			return "Added global recipe for '" .. resultBrainrot .. "' (" .. rarity .. ") with ingredients: " .. table.concat(ingredients, ", ") .. (maxCrafts > 0 and " | Max Crafts: " .. maxCrafts or " | Unlimited crafts")
		end,
	})
end

return module