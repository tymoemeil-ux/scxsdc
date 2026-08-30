local Players = game:GetService("Players")

local MAX_SPEED = 40

Players.PlayerAdded:Connect(function(player)

	player.CharacterAdded:Connect(function(character)

		local humanoid = character:WaitForChild("Humanoid")

		game:GetService("RunService").Heartbeat:Connect(function()

			if humanoid.MoveDirection.Magnitude > 0 then

				if humanoid.WalkSpeed > MAX_SPEED then

					player:Kick("Speed Hack détecté")
				end
			end
		end)
	end)
end)