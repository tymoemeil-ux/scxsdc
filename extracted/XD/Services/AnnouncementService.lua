local TextService = game:GetService("TextService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")

local MessagingService = require(game:GetService("ServerScriptService").Services.MessagingService)
local SERVER_ID = game.JobId ~= "" and game.JobId or HttpService:GenerateGUID(false)

local Net = require(ReplicatedStorage.Packages.Net)
local NotificationEvent = Net:RemoteEvent("NotificationService/Notify")

local RobuxShopData = require(ReplicatedStorage.Datas.RobuxShopData)
local FFlags = require(ReplicatedStorage.Packages.FFlags)
local HACKER_AVATAR_ID = "rbxassetid://129127061511767" -- MODIFIEZ CECI POUR AVOIR VOTRE PROPRE IMAGE AVANT L'ANNONCE !!!!!!!

local GLOBAL_PRODUCT_ID = RobuxShopData.GetId("GlobalMessage")
local GAMEPASS_ID = RobuxShopData.GetId("Cooldown")
local SERVER_COOLDOWN_TIME = 5
local PENDING_EXPIRY = 300

local GRAIPUSS_AVATAR_ID = "rbxassetid://107133100042541"

local AdminConfig = require(ReplicatedStorage.Shared.AdminConfig)


local ADMIN_IDS = AdminConfig.AdminIds

local serverCooldowns = {}
local pendingGlobalMessages = {}
local isStarted = false


local AnnouncementService = {}


local function getUserIdFromName(name)
	if type(name) ~= "string" or name == "" then
		return nil
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.DisplayName == name or p.Name == name then
			return p.UserId
		end
	end
	local ok, userId = pcall(function()
		return Players:GetUserIdFromNameAsync(name)
	end)
	return ok and userId or nil
end

local function filterMessage(text, fromUserId)
	if ADMIN_IDS[fromUserId] then
		return text
	end
	local success, result = pcall(function()
		local filtered = TextService:FilterStringAsync(text, fromUserId)
		return filtered:GetNonChatStringForBroadcastAsync()
	end)
	return success and result or "[Content Deleted]"
end

local function displayNotification(data, includeName)
	local textToDisplay = data.Text
	local displayName   = data.FromDisplayName
	local isAdmin       = ADMIN_IDS[data.FromUserId]
	local avatarUserId  = data.AvatarUserId
	local hackerMode = data.GradientTag == "Hacker"

	local graipussMode = FFlags:GetInstant("GraipussMode", false)

	if hackerMode then

		textToDisplay = "<hacker>" .. textToDisplay .. "</hacker>"

		displayName = nil

		avatarUserId = HACKER_AVATAR_ID

	elseif isAdmin then
		if graipussMode then
			textToDisplay = "<phantom>" .. textToDisplay .. "</phantom>"
			displayName = "Graipuss Medussi"
			avatarUserId = GRAIPUSS_AVATAR_ID
		else
			textToDisplay = "<rainbow>" .. textToDisplay .. "</rainbow>"
			if displayName then
				displayName = "<phantom>" .. displayName .. "</phantom>"
			end
		end
	end

	local formatted
	if includeName and displayName then
		local formattedName
		if isAdmin then
			if graipussMode then
				formattedName = string.format('<font color="#A020F0"><b>%s</b></font>', displayName)
			else
				formattedName = displayName
			end
		else
			formattedName = string.format('<font color="#FFD700"><b>%s</b></font>', displayName)
		end
		formatted = string.format("%s: %s", formattedName, textToDisplay)
	else
		formatted = textToDisplay
	end

	for _, p in ipairs(Players:GetPlayers()) do
		NotificationEvent:FireClient(
			p,
			formatted,
			5,
			"Sounds.Sfx.Blop",
			"Top",
			avatarUserId
		)
	end
end


function AnnouncementService:Start()
	if isStarted then
		warn("AnnouncementService already started")
		return
	end
	isStarted = true

	FFlags:OnChange("GraipussMode", function(newValue)
		print(`[AnnouncementService] GraipussMode changed to: {tostring(newValue)}`)
	end)

	task.spawn(function()
		while true do
			task.wait(60)
			local now = os.time()
			for userId, data in pairs(pendingGlobalMessages) do
				if now - data.Timestamp > PENDING_EXPIRY then
					pendingGlobalMessages[userId] = nil
				end
			end
		end
	end)

	task.spawn(function()
		MessagingService:SubscribeAsync("GlobalAnnouncement", function(data)
			if not data then return end
			if data.SourceServer == SERVER_ID then return end

			local senderInThisServer = Players:GetPlayerByUserId(data.FromUserId) ~= nil
			local isPrivateServer    = game.PrivateServerId ~= ""

			if isPrivateServer then
				if not ADMIN_IDS[data.FromUserId] and not senderInThisServer then
					return
				end
			end

			displayNotification(data, true)
		end)
	end)

	print("✓ AnnouncementService started")
end


function AnnouncementService.BroadcastGlobal(player, messageToFilter, gradient, jobid)
	local filteredText = filterMessage(messageToFilter, player.UserId)

	local payload = {
		Text            = filteredText,
		FromDisplayName = player.DisplayName,
		FromUserId      = player.UserId,
		AvatarUserId    = player.UserId,
		GradientTag     = gradient or "default",
		IsGlobal        = true,
		SourceServer    = SERVER_ID,
	}

	MessagingService:PublishAsync("GlobalAnnouncement", payload, jobid)

	if not jobid or jobid == game.JobId then
		displayNotification(payload, true)
	end
end

function AnnouncementService.AnnounceToServer(player, message, customName)
	if type(message) ~= "string" or #message == 0 then 
		return false 
	end
	if #message > 250 then 
		return false, "Message too long" 
	end

	local now = os.time()
	local hasPass = false

	local ok, res = pcall(function()
		return RobuxShopData.OwnsGamepass(player, "Cooldown")
	end)
	if ok then hasPass = res end

	if not hasPass then
		if serverCooldowns[player.UserId]
			and (now - serverCooldowns[player.UserId] < SERVER_COOLDOWN_TIME) then
			return false, "Cooldown"
		end
	end

	serverCooldowns[player.UserId] = now

	local filteredText = filterMessage(message, player.UserId)
	local avatarUserId = getUserIdFromName(customName)

	displayNotification({
		Text          = filteredText,
		FromUserId    = player.UserId,
		AvatarUserId  = avatarUserId,
	}, false)

	return true
end

function AnnouncementService.PromptGlobalPurchase(player, message, gradient)
	if type(message) ~= "string" or #message == 0 then 
		return false 
	end
	if #message > 250 then 
		return false, "Message too long" 
	end

	pendingGlobalMessages[player.UserId] = {
		text      = message,
		gradient  = gradient,
		Timestamp = os.time(),
	}

	MarketplaceService:PromptProductPurchase(player, GLOBAL_PRODUCT_ID)
	return true
end

function AnnouncementService.GetPendingMessage(userId)
	return pendingGlobalMessages[userId]
end

function AnnouncementService.ClearPendingMessage(userId)
	pendingGlobalMessages[userId] = nil
end

function AnnouncementService.IsAdmin(userId)
	return ADMIN_IDS[userId] == true
end


return AnnouncementService