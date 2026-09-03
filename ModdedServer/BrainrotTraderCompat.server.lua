-- BrainrotTraderCompat
-- Server adapter for the "Brainrot Trader" admin panel tab.
-- The panel's LocalScript ("Brainrot Trader") calls two RemoteFunctions that the
-- base game never wires up on its own:
--   BrainrotTraderService/SetRecipe(resultAnimal, { ingredientAnimal, ... })
--   BrainrotTraderService/RemoveRecipe(resultAnimal)
-- Both are forwarded to the real ServerScriptService.Services.BrainrotTraderService.
--
-- Place this Script inside the "Modded" folder (ServerScriptService).

local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local Net = require(RS.Packages.Net)
local AdminConfig = require(RS.Shared.AdminConfig)
local AnimalData = require(RS.Datas.Animals)

local function admin(player)
	local ids = AdminConfig and AdminConfig.AdminIds
	return (type(ids) == "table" and (ids[player.UserId] or table.find(ids, player.UserId)))
		or (game.CreatorId ~= 0 and player.UserId == game.CreatorId)
end

local function bind(name, callback)
	local rf = Net:RemoteFunction(name)
	rf.OnServerInvoke = function(player, ...)
		if not admin(player) then
			return false, "Brak uprawnień administratora."
		end
		local ok, a, b = pcall(callback, player, ...)
		if not ok then
			warn(("[BrainrotTraderCompat] %s: %s"):format(name, tostring(a)))
			return false, "Operacja serwera nie powiodła się."
		end
		return a, b
	end
end

local function service()
	return require(SSS.Services.BrainrotTraderService)
end

bind("BrainrotTraderService/SetRecipe", function(_, result, recipe)
	if type(result) ~= "string" or result == "" then
		return false, "Nieprawidłowy brainrot wynikowy."
	end
	if not AnimalData[result] then
		return false, "Nieznany brainrot: " .. result
	end
	if type(recipe) ~= "table" or #recipe == 0 then
		return false, "Przepis musi zawierać co najmniej jeden składnik."
	end
	if #recipe > 4 then
		return false, "Maksymalnie 4 składniki w przepisie."
	end
	for i, ingredient in ipairs(recipe) do
		if type(ingredient) ~= "string" or not AnimalData[ingredient] then
			return false, ("Nieprawidłowy składnik #%d: %s"):format(i, tostring(ingredient))
		end
	end

	local okSet = service():SetCustomRecipe(result, recipe)
	if okSet == false then
		return false, "Nie udało się ustawić przepisu."
	end
	return true, "Przepis ustawiony."
end)

bind("BrainrotTraderService/RemoveRecipe", function(_, result)
	if type(result) ~= "string" or result == "" then
		return false, "Wybierz brainrot do usunięcia."
	end
	if not AnimalData[result] then
		return false, "Nieznany brainrot: " .. result
	end

	local okRemove = service():RemoveRecipe(result)
	if okRemove == false then
		return false, "Nie znaleziono przepisu do usunięcia."
	end
	return true, "Przepis usunięty."
end)
