local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local MessagingService = game:GetService("MessagingService")
local HttpService = game:GetService("HttpService")

local AnnouncementEvent = ReplicatedStorage:WaitForChild("GlobalAnnouncementEvent")

local Admins = {
	["Ninompt"] = true,
	["iliasroblox35yt"] = true,
	["Chamalox_132"] = true,
	["Setudio_Lola"] = true,
}

local seen = {}
local function isDuplicate(id)
	if seen[id] then return true end
	seen[id] = tick()

	for msgId, t in pairs(seen) do
		if tick() - t > 30 then
			seen[msgId] = nil
		end
	end
	return false
end

local function handleAnnouncement(player, command, text)
	if not Admins[player.Name] then return end
	command = command:lower()

	if command == "/g" then
		local data = {
			id = HttpService:GenerateGUID(false),
			displayName = player.DisplayName,
			prefix = "  ",
			message = text,
		}

		local success, err = pcall(function()
			MessagingService:PublishAsync("GlobalAnnouncementChannel", data)
		end)
		if not success then
			warn("[Global Announcement] Failed:", err)
		end

		if not isDuplicate(data.id) then
			AnnouncementEvent:FireAllClients(data)
		end

	elseif command == "/s" then
		AnnouncementEvent:FireAllClients({
			displayName = player.DisplayName,
			prefix = "  ",
			message = text,
		})
	end
end

Players.PlayerAdded:Connect(function(player)
	player.Chatted:Connect(function(msg)
		local command, text = msg:match("^(%S+)%s+(.*)")
		if command and text then
			handleAnnouncement(player, command, text)
		end
	end)
end)

for _, player in ipairs(Players:GetPlayers()) do
	player.Chatted:Connect(function(msg)
		local command, text = msg:match("^(%S+)%s+(.*)")
		if command and text then
			handleAnnouncement(player, command, text)
		end
	end)
end

pcall(function()
	MessagingService:SubscribeAsync("GlobalAnnouncementChannel", function(message)
		local data = message.Data
		if typeof(data) == "table" and data.id and not isDuplicate(data.id) then
			AnnouncementEvent:FireAllClients(data)
		end
	end)
end)
