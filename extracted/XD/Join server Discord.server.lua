--Made by @NexusPrime_11
--Join my Uncopylocked Server: https://discord.gg/2FRrPYxeMY

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Net = require(ReplicatedStorage.Packages.Net)
local NotificationEvent = Net:RemoteEvent("NotificationService/Notify")

Players.PlayerAdded:Connect(function(player)
	task.wait(3)

	NotificationEvent:FireClient(
		player, -- Change it to your Game Name and your server if you dont have a Server delete the disord part!
		"<greenred>👑👑 Welcome to</greenred> <rainbow>Steal A Nito</rainbow> <phantom>:</phantom> <og></og>",
		8,
		nil,
		"Top"
	)
end)

--made by nexus byeeee