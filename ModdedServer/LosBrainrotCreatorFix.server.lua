-- LosBrainrotCreatorFix
-- Poprawka dla zakładki "Los Brainrots" (LocalScript "Los Brainrots Script").
--
-- Klient woła RemoteFunction "CreateLosBrainrot" z OŚMIOMA argumentami:
--   (brainrots, name, price, generation, mutation, traits, rarity, oneOfOne)
-- gdzie `brainrots` to lista rozdzielona przecinkami (picker wymusza dokładnie 3),
-- a `traits` to również lista rozdzielona przecinkami.
--
-- Oryginalny handler w ModdedCompatibility czyta argumenty w złej kolejności
-- (bierze generację jako mutację, mutację jako traity), wysyła całe "A, B, C"
-- jako jedną nazwę animala i ignoruje cenę oraz generację. Ten skrypt
-- rejestruje POPRAWNY handler dla tego samego remote'a — wykonuje się po
-- ModdedCompatibility i nadpisuje OnServerInvoke, więc nic nie trzeba usuwać.
--
-- Wrzuć ten Script do folderu "Modded" (ServerScriptService), obok pozostałych.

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

-- "A, B , C" -> { "A", "B", "C" } (puste elementy pomijane)
local function splitList(text)
	local out = {}
	if type(text) ~= "string" then
		return out
	end
	for part in string.gmatch(text, "[^,]+") do
		local trimmed = part:match("^%s*(.-)%s*$")
		if trimmed ~= "" and trimmed ~= "Label" then
			table.insert(out, trimmed)
		end
	end
	return out
end

-- Nazwa brainrota bywa podana jako klucz w danych albo jako DisplayName.
local function resolveAnimal(name)
	if AnimalData[name] then
		return name
	end
	for key, data in pairs(AnimalData) do
		if type(data) == "table" and data.DisplayName == name then
			return key
		end
	end
	return nil
end

local function spawnInBase(player, animalName, mutation, traits, generation, cost)
	local AnimalService = require(SSS.Services.AnimalService)
	return AnimalService.spawnAnimalInBase(player, animalName, mutation, traits, generation, cost)
end

local rf = Net:RemoteFunction("CreateLosBrainrot")

rf.OnServerInvoke = function(player, brainrots, _name, price, generation, mutation, traits, _rarity, _oneOfOne)
	if not admin(player) then
		return false, "Brak uprawnień administratora."
	end

	-- Składniki (picker wymusza dokładnie 3 brainroty).
	local ingredients = splitList(brainrots)
	if #ingredients == 0 then
		return false, "Wybierz co najmniej jeden brainrot."
	end

	local resolved = {}
	for _, name in ipairs(ingredients) do
		local key = resolveAnimal(name)
		if not key then
			return false, "Nieprawidłowy brainrot: " .. name
		end
		table.insert(resolved, key)
	end

	-- Normalizacja opcjonalnych pól.
	local mutationName = nil
	if type(mutation) == "string" and mutation:match("%S") then
		mutationName = mutation:match("^%s*(.-)%s*$")
	end

	local traitList = splitList(traits)
	if #traitList == 0 then
		traitList = nil
	end

	local generationOverride = tonumber(generation)
	local costOverride = tonumber(price)

	-- Spawn każdego wybranego brainrota do bazy gracza z podanymi parametrami.
	local spawned = 0
	for _, animalName in ipairs(resolved) do
		local ok, err = pcall(function()
			spawnInBase(player, animalName, mutationName, traitList, generationOverride, costOverride)
		end)
		if ok then
			spawned += 1
		else
			warn("[LosBrainrotCreatorFix] spawn failed:", animalName, err)
		end
	end

	if spawned == 0 then
		return false, "Brak wolnego miejsca w bazie lub błąd serwera."
	end

	return true, ("Utworzono %d brainrot(y) w bazie."):format(spawned)
end
