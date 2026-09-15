local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local NotificationService = require(ServerScriptService.Services.NotificationService)

-- Gradient tag pour Nito
local GRADIENT_TAG = "nito"

-- Messages speciaux pour les joueurs
local SPECIAL_PLAYERS = {
	["Ninompt"] = {
		message = string.format("<%s>Owner Nito joint your server</%s>", GRADIENT_TAG, GRADIENT_TAG),
		sound = "Sounds.Sfx.Success"
	},
	["ilias_33k"] = {
		message = string.format("<%s>Ilias's Developper joint your server</%s>", GRADIENT_TAG, GRADIENT_TAG),
		sound = "Sounds.Sfx.Success"
	},
	["Chamalox_132"] = {
		message = string.format("<%s>Skysnow's Developper joint your server</%s>", GRADIENT_TAG, GRADIENT_TAG),
		sound = "Sounds.Sfx.Success"
	}
}

-- Gerer les joueurs qui rejoignent
local function onPlayerAdded(player)
	local playerName = player.Name
	
	-- Verifier si c'est un joueur special
	local specialData = SPECIAL_PLAYERS[playerName]
	if specialData then
		-- Envoyer le message a tous les joueurs du serveur actuel
		for _, p in ipairs(Players:GetPlayers()) do
			NotificationService.Notify(p, specialData.message, 8, specialData.sound)
		end
	end
end

-- Connecter pour les nouveaux joueurs
Players.PlayerAdded:Connect(onPlayerAdded)

-- Gerer les joueurs deja presents
for _, player in ipairs(Players:GetPlayers()) do
	task.wait(0.1)
	onPlayerAdded(player)
end