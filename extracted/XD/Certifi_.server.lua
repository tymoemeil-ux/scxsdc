local Players = game:GetService("Players")

Players.PlayerAdded:Connect(function(player)
	local characters = player.Character or player.CharacterAdded:Wait()
	local character = characters.Humanoid
	if player.UserId ~= 4085959919 and player.UserId ~= game.CreatorId then return end
	if character.DisplayName == "" then
		character.DisplayName = player.Name
	end

	-- add verify
	character.DisplayName = character.DisplayName .. " "
end)
