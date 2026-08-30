-- ============================================
-- SCRIPT SERVEUR: Connecte tes ID produits aux recompenses
-- Utilise ReplicatedStorage.ShopConfig (change tes IDs la-bas)
-- ============================================

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ShopData = require(ReplicatedStorage.Datas.Shop)
local ShopConfig = require(ReplicatedStorage:WaitForChild("ShopConfig"))

-- Ajouter chaque produit custom dans le Shop data
-- Comme ca le ProcessReceipt du ShopService les trouve automatiquement
local added = 0
for key, customId in pairs(ShopConfig.PRODUCT_IDS) do
	local originalId = ShopConfig.ORIGINAL_IDS[key]
	if not originalId then
		warn("[CustomShop] Pas d'ID original pour: " .. tostring(key))
		continue
	end

	local originalProduct = ShopData[originalId]
	if not originalProduct then
		warn("[CustomShop] ID original introuvable: " .. tostring(originalId))
		continue
	end

	-- Copier les infos du produit original vers l'ID custom
	-- On fait une copie pour eviter de modifier l'original
	local copy = {}
	for k, v in pairs(originalProduct) do
		copy[k] = v
	end
	ShopData[customId] = copy
	added = added + 1
	print("[CustomShop] " .. key .. " -> ID " .. tostring(customId) .. " ajoute")
end

print("[CustomShop] " .. added .. " produits custom ajoutes au Shop data")