local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MAX_DISTANCE = 50 -- distance max autorisée entre 2 vérifications
local CHECK_DELAY = 0.5 -- temps entre les vérifications

Players.PlayerAdded:Connect(function(player)

	player.CharacterAdded:Connect(function(character)

		local rootPart = character:WaitForChild("HumanoidRootPart")

		local lastPosition = rootPart.Position

		while character.Parent do

			task.wait(CHECK_DELAY)

			if rootPart and rootPart.Parent then

				local currentPosition = rootPart.Position

				local distance =
					(currentPosition - lastPosition).Magnitude

				if distance > MAX_DISTANCE then

					player:Kick("Téléportation détectée")
					break
				end

				lastPosition = currentPosition
			end
		end
	end)
end)