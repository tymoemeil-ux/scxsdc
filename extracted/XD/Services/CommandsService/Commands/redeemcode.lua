-- ModuleScript: ServerScriptService/Services/CommandsService/Commands/redeemcode.lua

local module = function(Conch, Config)

	-- ── Helpers DataStore ──────────────────────────────────────────────
	local DataStoreService  = game:GetService("DataStoreService")
	local MessagingService  = game:GetService("MessagingService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local CustomCodesStore  = DataStoreService:GetDataStore("CustomCodes_v1")
	local TOPIC_CODE_UPDATE = "CustomCodes_Update"

	local function loadCodes()
		local ok, data = pcall(function()
			return CustomCodesStore:GetAsync("AllCodes")
		end)
		return (ok and type(data) == "table") and data or {}
	end

	local function saveCodes(codes)
		pcall(function()
			CustomCodesStore:SetAsync("AllCodes", codes)
		end)
	end

	-- ── Commande : redeemcode ──────────────────────────────────────────
	-- Usage : redeemcode <code> <stock> <animal>
	-- Ex    : redeemcode VENUSACDO223 5 Bat
	-- Stock : -1 = illimité
	Conch.register("redeemcode", {
		permissions = { Config.RequiredRole or "CustomAdmin" },
		arguments = function()
			return {
				kind        = "argument",
				type        = "string",
				name        = "Code",
				description = "Nom du code (ex: VENUSACDO223)",
			},
			{
				kind        = "argument",
				type        = "number",
				name        = "Stock",
				description = "Nombre d'utilisations (-1 = illimité)",
			},
			{
				kind        = "argument",
				type        = "string",
				name        = "Animal",
				description = "Nom exact de l'animal dans la DB",
			}
		end,
		callback = function(code, stock, animalName)
			local AnimalsDB = require(ReplicatedStorage.Datas.Animals)

			-- Normalise le code
			code  = tostring(code):upper():gsub("%s+", "")
			stock = math.floor(tonumber(stock) or 0)

			-- Vérifie l'animal (avec fallback insensible à la casse)
			if not AnimalsDB[animalName] then
				local found = nil
				for name in pairs(AnimalsDB) do
					if name:lower() == animalName:lower() then
						found = name
						break
					end
				end
				if found then
					animalName = found
				else
					return false, ("❌ Animal introuvable : \"%s\". Vérifie dans ReplicatedStorage.Datas.Animals"):format(animalName)
				end
			end

			-- Charge les codes depuis le DataStore
			local ActiveCodes  = loadCodes()
			local isUpdate     = ActiveCodes[code] ~= nil
			local previousUsed = isUpdate and (ActiveCodes[code].Used or 0) or 0

			-- Crée ou met à jour
			ActiveCodes[code] = {
				Animal = animalName,
				Stock  = stock,
				Used   = previousUsed,
			}

			saveCodes(ActiveCodes)

			-- Sync cross-serveur
			pcall(function()
				MessagingService:PublishAsync(TOPIC_CODE_UPDATE, {
					code   = code,
					animal = animalName,
					stock  = stock,
					used   = previousUsed,
				})
			end)

			local stockDisplay = stock == -1 and "illimité" or tostring(stock)
			local action       = isUpdate and "mis à jour" or "créé"

			print(("[redeemcode] Code %s → %s | animal=%s | stock=%s"):format(action, code, animalName, stockDisplay))
			return ("✅ Code \"%s\" %s ! Animal : %s | Stock : %s"):format(code, action, animalName, stockDisplay)
		end,
	})



end

return module