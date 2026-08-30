local Players = game:GetService("Players")

-- objets autorisés à voler
local allowedFlyTools = {
	["Flying Carpet"] = true,
	["Witch's Broom"] = true,
	["Cupid's Wings"] = true
}

local MAX_HEIGHT = 200
local CHECK_DELAY = 1

-- vérifie si le joueur possède un objet autorisé
local function HasAllowedFlyItem(character)

	for _, tool in pairs(character:GetChildren()) do

		if tool:IsA("Tool") and allowedFlyTools[tool.Name] then
			return true
		end
	end

	return false
end

Players.PlayerAdded:Connect(function(player)

	player.CharacterAdded:Connect(function(character)

		local root =
			character:WaitForChild("HumanoidRootPart")

		while character.Parent do

			task.wait(CHECK_DELAY)

			if root and root.Parent then

				-- ignore si le joueur a un item autorisé
				if HasAllowedFlyItem(character) then
					continue
				end

				-- détection fly hack
				if root.Position.Y > MAX_HEIGHT then

					player:Kick("Fly Hack détecté")
					break
				end
			end
		end
	end)
end)