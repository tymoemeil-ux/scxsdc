local Players = game:GetService("Players")

-- Liste des joueurs ignorés par l'Anti-Cheat
local WHITELISTED_PLAYERS = {
	"@SpyderZynna",
	"SpyderZynna",
}

local function setWhitelist(player)
	for _, name in ipairs(WHITELISTED_PLAYERS) do
		if player.Name == name then
			player:SetAttribute("IgnoredByAntiCheat", true)
			print("✅ Anti-Cheat désactivé pour:", player.Name)
			break
		end
	end
end

-- Pour les joueurs déjà dans le jeu
for _, player in ipairs(Players:GetPlayers()) do
	setWhitelist(player)
end

-- Pour les nouveaux joueurs
Players.PlayerAdded:Connect(setWhitelist)