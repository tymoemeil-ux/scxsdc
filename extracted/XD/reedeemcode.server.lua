-- ╔══════════════════════════════════════════════════════════════════╗
-- ║          CUSTOM CODE SERVICE - ServerScript                    ║
-- ║  Commande: /reedeemcode <code> <stock> <animal>               ║
-- ║  Place dans: ServerScriptService                              ║
-- ╚══════════════════════════════════════════════════════════════════╝
--
-- INSTRUCTIONS D'INSTALLATION :
-- 1. Crée un nouveau Script dans ServerScriptService
-- 2. Nomme-le "CustomCodeService"
-- 3. Colle ce code dedans

local Players            = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local DataStoreService   = game:GetService("DataStoreService")
local MessagingService   = game:GetService("MessagingService")
local HttpService        = game:GetService("HttpService")

-- ── Services du jeu ─────────────────────────────────────────────────
local Net                 = require(ReplicatedStorage.Packages.Net)
local Synchronizer        = require(ReplicatedStorage.Packages.Synchronizer)
local NotificationService = require(ServerScriptService.Services.NotificationService)
local PlotService         = require(ServerScriptService.Services.PlotService)
local AnimalsDB           = require(ReplicatedStorage.Datas.Animals)

-- ── RemoteEvents ────────────────────────────────────────────────────
-- Le client envoie le code via cet event
local RedeemCodeRemote = Net:RemoteEvent("CustomCodeService/Redeem")
-- Le serveur répond le résultat (success, message)
local RedeemResultRemote = Net:RemoteEvent("CustomCodeService/Result")

-- ── DataStore pour les codes custom (global cross-serveur) ──────────
local CustomCodesStore  = DataStoreService:GetDataStore("CustomCodes_v1")
local RedeemedByPlayer  = DataStoreService:GetDataStore("CustomCodeRedeemed_v1")

-- ── Codes custom en mémoire (mis à jour via MessagingService) ───────
local ActiveCodes = {} -- [codeName] = { animal, stock, used }

-- IDs des admins autorisés à créer des codes
-- ⚠️ Mets ton UserID ici !
local ADMIN_IDS = {
	8768902348,   -- Owner principal
	-- Ajoute d'autres IDs si besoin
}

-- ── Topic MessagingService pour sync cross-serveur ──────────────────
local TOPIC_CODE_UPDATE = "CustomCodes_Update"
local TOPIC_CODE_DELETE = "CustomCodes_Delete"

-- ────────────────────────────────────────────────────────────────────
--   FONCTIONS UTILITAIRES
-- ────────────────────────────────────────────────────────────────────

local function isAdmin(player: Player): boolean
	for _, id in ipairs(ADMIN_IDS) do
		if player.UserId == id then return true end
	end
	return false
end

-- Donne un animal directement dans la base du joueur (podium libre)
local function giveAnimalToPlayer(player: Player, animalName: string): (boolean, string)
	local PlayerChannel = Synchronizer:Get(player)
	if not PlayerChannel then
		return false, "Connexion en cours, réessaie dans quelques secondes."
	end

	-- Vérifie que l'animal existe dans la DB
	if not AnimalsDB[animalName] then
		return false, ("L'animal \"%s\" n'existe pas dans la DB."):format(animalName)
	end

	-- Trouve un podium libre
	local freePodium = PlotService.getFreePodium(player)
	if not freePodium then
		return false, "Ta base est pleine ! Libère un emplacement d'abord."
	end

	local podiumIndex = tonumber(freePodium.Name)
	if not podiumIndex then
		return false, "Podium invalide, réessaie."
	end

	-- Ajoute l'animal
	local AnimalList = PlayerChannel:Get("AnimalPodiums") or {}
	AnimalList[podiumIndex] = {
		Index       = animalName,
		LastCollect = workspace:GetServerTimeNow(),
		Mutation    = nil,
		Traits      = {},
	}

	-- Met à jour l'index du joueur
	local Index = PlayerChannel:Get("Index") or {}
	Index[animalName] = Index[animalName] or {}
	local current = tonumber(Index[animalName]["Default"]) or 0
	Index[animalName]["Default"] = current + 1

	PlayerChannel:Set("Index", Index)
	PlayerChannel:Set("AnimalPodiums", AnimalList)
	PlayerChannel:Set("AnimalAddedOrRemoved", true)

	return true, "Animal donné avec succès !"
end

-- ────────────────────────────────────────────────────────────────────
--   CHARGEMENT DES CODES DEPUIS LE DATASTORE
-- ────────────────────────────────────────────────────────────────────

local function loadCodesFromStore()
	local ok, data = pcall(function()
		return CustomCodesStore:GetAsync("AllCodes")
	end)
	if ok and type(data) == "table" then
		ActiveCodes = data
		print(("[CustomCodeService] %d code(s) chargé(s) depuis le DataStore."):format(#data))
	else
		ActiveCodes = {}
		print("[CustomCodeService] Aucun code existant, départ propre.")
	end
end

local function saveCodeToStore()
	pcall(function()
		CustomCodesStore:SetAsync("AllCodes", ActiveCodes)
	end)
end

-- ────────────────────────────────────────────────────────────────────
--   SYNC CROSS-SERVEUR VIA MESSAGINGSERVICE
-- ────────────────────────────────────────────────────────────────────

-- Écoute les mises à jour d'autres serveurs
pcall(function()
	MessagingService:SubscribeAsync(TOPIC_CODE_UPDATE, function(message)
		local data = message.Data
		if type(data) == "table" and data.code then
			ActiveCodes[data.code] = {
				Animal = data.animal,
				Stock  = data.stock,
				Used   = data.used or 0,
			}
			print(("[CustomCodeService] Code \"%s\" synchronisé depuis un autre serveur."):format(data.code))
		end
	end)
end)

pcall(function()
	MessagingService:SubscribeAsync(TOPIC_CODE_DELETE, function(message)
		local data = message.Data
		if type(data) == "table" and data.code then
			ActiveCodes[data.code] = nil
			print(("[CustomCodeService] Code \"%s\" supprimé (sync cross-serveur)."):format(data.code))
		end
	end)
end)

-- ────────────────────────────────────────────────────────────────────
--   LOGIQUE DE REDEEM
-- ────────────────────────────────────────────────────────────────────

local function redeemCode(player: Player, rawCode: string): (boolean, string)
	if not player or not rawCode or rawCode == "" then
		return false, "Code invalide."
	end

	local code = rawCode:upper():gsub("%s+", "") -- majuscules + supprime espaces

	-- Vérifie que le code existe
	local codeData = ActiveCodes[code]
	if not codeData then
		return false, "❌ Ce code n'existe pas ou n'a pas été créé par l'admin."
	end

	-- Vérifie le stock
	if codeData.Stock ~= -1 and codeData.Used >= codeData.Stock then
		return false, "❌ Ce code a déjà été entièrement utilisé !"
	end

	-- Vérifie si le joueur a déjà utilisé ce code (DataStore persistant)
	local redeemedKey = ("player_%d_code_%s"):format(player.UserId, code)
	local alreadyUsed = false
	pcall(function()
		alreadyUsed = RedeemedByPlayer:GetAsync(redeemedKey) == true
	end)
	if alreadyUsed then
		return false, "❌ Tu as déjà utilisé ce code !"
	end

	-- Donne l'animal
	local ok, err = giveAnimalToPlayer(player, codeData.Animal)
	if not ok then
		return false, "❌ " .. err
	end

	-- Marque le joueur comme ayant utilisé le code
	pcall(function()
		RedeemedByPlayer:SetAsync(redeemedKey, true)
	end)

	-- Incrémente le compteur d'utilisation
	codeData.Used = (codeData.Used or 0) + 1
	ActiveCodes[code] = codeData
	saveCodeToStore()

	-- Sync cross-serveur
	pcall(function()
		MessagingService:PublishAsync(TOPIC_CODE_UPDATE, {
			code   = code,
			animal = codeData.Animal,
			stock  = codeData.Stock,
			used   = codeData.Used,
		})
	end)

	local stockLeft = codeData.Stock == -1 and "∞" or tostring(codeData.Stock - codeData.Used)
	local msg = ("✅ Code entré avec succès ! Tu as reçu : %s\n(Utilisations restantes : %s)"):format(
		codeData.Animal, stockLeft
	)

	NotificationService.Success(player, ("✅ accepted code ! brainrot received : %s"):format(codeData.Animal))
	return true, msg
end

-- ────────────────────────────────────────────────────────────────────
--   COMMANDE ADMIN : /reedeemcode <code> <stock> <animal>
-- ────────────────────────────────────────────────────────────────────
--
--  Exemples :
--    /reedeemcode venusacdo223 5 Bat
--       → code "VENUSACDO223", stock = 5, animal = "Bat"
--    /reedeemcode venusacdo223 -1 Bat
--       → stock illimité (-1)
--    /reedeemcode venusacdo223 delete
--       → supprime le code
--
-- ────────────────────────────────────────────────────────────────────

local function onPlayerAdded(player: Player)
	if not isAdmin(player) then return end

	player.Chatted:Connect(function(msg)
		-- Parsing de la commande
		local args = {}
		for word in msg:gmatch("%S+") do
			table.insert(args, word)
		end

		if not args[1] or args[1]:lower() ~= "/reedeemcode" then return end

		local codeName  = args[2]
		local stockArg  = args[3]
		local animalArg = args[4]

		-- Manque d'arguments
		if not codeName then
			NotificationService.Notify(player,
				"Usage: /reedeemcode <code> <stock> <animal>\n" ..
					"Exemple: /reedeemcode venusacdo223 5 Bat\n" ..
					"Stock -1 = illimité | Remplace <stock> par 'delete' pour supprimer",
				8
			)
			return
		end

		local code = codeName:upper()

		-- Commande de suppression
		if stockArg and stockArg:lower() == "delete" then
			if not ActiveCodes[code] then
				NotificationService.Notify(player, ("❌ Le code \"%s\" n'existe pas."):format(code), 4)
				return
			end
			ActiveCodes[code] = nil
			saveCodeToStore()
			pcall(function()
				MessagingService:PublishAsync(TOPIC_CODE_DELETE, { code = code })
			end)
			NotificationService.Success(player, ("🗑️ Code \"%s\" supprimé avec succès !"):format(code))
			print(("[CustomCodeService] Admin %s a supprimé le code \"%s\""):format(player.Name, code))
			return
		end

		-- Commande de création
		if not stockArg or not animalArg then
			NotificationService.Notify(player,
				"Arguments manquants !\n" ..
					"Usage: /reedeemcode <code> <stock> <animal>\n" ..
					"Exemple: /reedeemcode venusacdo223 5 Bat",
				6
			)
			return
		end

		-- ─── Parsing du nom de l'animal (peut contenir des espaces) ───
		-- Reconstruit le nom d'animal à partir du 4ème argument
		local animalName = table.concat(args, " ", 4)

		-- Parsing du stock
		local stock = tonumber(stockArg)
		if not stock then
			NotificationService.Notify(player,
				("❌ Stock invalide : \"%s\". Utilise un nombre entier ou -1 pour illimité."):format(stockArg),
				5
			)
			return
		end
		stock = math.floor(stock)

		-- Vérifie que l'animal existe
		if not AnimalsDB[animalName] then
			-- Tentative de recherche insensible à la casse
			local foundName = nil
			for name, _ in pairs(AnimalsDB) do
				if name:lower() == animalName:lower() then
					foundName = name
					break
				end
			end
			if foundName then
				animalName = foundName
			else
				NotificationService.Notify(player,
					("❌ L'animal \"%s\" n'existe pas dans la DB.\n" ..
						"Vérifie le nom exact dans ReplicatedStorage.Datas.Animals"):format(animalName),
					7
				)
				return
			end
		end

		-- Crée ou met à jour le code
		local isUpdate = ActiveCodes[code] ~= nil
		ActiveCodes[code] = {
			Animal = animalName,
			Stock  = stock,
			Used   = isUpdate and (ActiveCodes[code].Used or 0) or 0,
		}
		saveCodeToStore()

		-- Sync cross-serveur
		pcall(function()
			MessagingService:PublishAsync(TOPIC_CODE_UPDATE, {
				code   = code,
				animal = animalName,
				stock  = stock,
				used   = ActiveCodes[code].Used,
			})
		end)

		local stockDisplay = stock == -1 and "illimité" or tostring(stock)
		local action = isUpdate and "mis à jour" or "créé"
		local successMsg = ("✅ Code \"%s\" %s !\n• Animal : %s\n• Stock : %s"):format(
			code, action, animalName, stockDisplay
		)
		NotificationService.Success(player, successMsg)
		print(("[CustomCodeService] Admin %s a %s le code \"%s\" → animal=%s, stock=%s"):format(
			player.Name, action, code, animalName, stockDisplay
			))
	end)
end

-- ────────────────────────────────────────────────────────────────────
--   CONNEXIONS
-- ────────────────────────────────────────────────────────────────────

-- Écoute les demandes de redeem depuis les clients
RedeemCodeRemote.OnServerEvent:Connect(function(player: Player, code: string)
	if typeof(code) ~= "string" then return end
	-- Sanitize
	code = code:sub(1, 50) -- max 50 caractères
	local success, message = redeemCode(player, code)
	RedeemResultRemote:FireClient(player, success, message)
end)

-- Connecte la commande admin pour les joueurs déjà présents
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end
Players.PlayerAdded:Connect(onPlayerAdded)

-- Initialisation
loadCodesFromStore()
print("[CustomCodeService] ✅ Démarré avec succès !")
print("[CustomCodeService] Commande admin : /reedeemcode <code> <stock> <animal>")
print("[CustomCodeService] Suppression    : /reedeemcode <code> delete")