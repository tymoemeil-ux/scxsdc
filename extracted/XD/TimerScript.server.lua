print("=== TimerScript DÉMARRÉ ===")

-- CONFIGURATION: France = UTC+2 (été) ou UTC+1 (hiver)
local TIMEZONE_OFFSET = 2  -- Heure d'été France

-- Attendre que le jeu soit chargé
task.wait(2)

-- Trouver le modèle Admin Abuse
local model = nil
for _, obj in ipairs(game.Workspace:GetChildren()) do
	if string.find(obj.Name, "Admin Abuse") then
		model = obj
		print("Modèle trouvé: " .. obj.Name)
		break
	end
end

if not model then
	warn("Modèle Admin Abuse non trouvé dans Workspace")
	return
end

local overhead = model:FindFirstChild("Overhead", true)
if not overhead then
	warn("Overhead non trouvé")
	return
end

local billboardGui = overhead:FindFirstChild("BillboardGui", true)
if not billboardGui then
	warn("BillboardGui non trouvé")
	return
end

local displayText = billboardGui:FindFirstChild("DisplayText")
if not displayText then
	warn("DisplayText non trouvé")
	return
end

print("DisplayText trouvé!")

-- 18 heures en secondes
local TOTAL_TIME = 18 * 60 * 60

local function formatTime(seconds)
	if seconds < 0 then seconds = 0 end
	local hours = math.floor(seconds / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	local secs = math.floor(seconds % 60)
	return string.format("%02d:%02d:%02d", hours, minutes, secs)
end

print("=== Début de la boucle du timer ===")

while true do
	-- Obtenir l'heure UTC du serveur
	local now = os.date("!*t")

	-- Ajouter le décalage horaire
	local localHour = now.hour + TIMEZONE_OFFSET
	local localMin = now.min
	local localSec = now.sec

	-- Gérer le passage à minuit
	if localHour >= 24 then
		localHour = localHour - 24
	elseif localHour < 0 then
		localHour = localHour + 24
	end

	-- Calculer les secondes depuis minuit (heure locale)
	local secondsSinceMidnight = localHour * 3600 + localMin * 60 + localSec

	-- Le timer commence à minuit et dure 18h
	local remainingSeconds = TOTAL_TIME - secondsSinceMidnight

	-- Afficher le timer ou le message
	if remainingSeconds > 0 then
		displayText.Text = formatTime(remainingSeconds)
	else
		displayText.Text = "L'événement est présent!"
	end

	task.wait(1)
end
