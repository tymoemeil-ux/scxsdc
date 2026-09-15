local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Net = require(ReplicatedStorage.Packages.Net)
local Conch = require(ReplicatedStorage.Packages.Conch)

local NotificationEvent = Net:RemoteEvent("NotificationService/Notify")
local MSG_TYPE = "GlobalAnnounce"

-- Enregistrer le handler via MessagingHub
local function registerHandler()
	if not _G.MessagingHub then return end
	
	_G.MessagingHub.Register(MSG_TYPE, function(data)
		if not data or not data.Text then
			return
		end

		local avatarUrl = nil
		if data.UserId then
			local ok, thumb = pcall(function()
				return Players:GetUserThumbnailAsync(data.UserId, Enum.ThumbnailType.AvatarThumbnail, Enum.ThumbnailSize.Size420x420)
			end)
			if ok then avatarUrl = thumb end
		end

		for _, player in ipairs(Players:GetPlayers()) do
			NotificationEvent:FireClient(player, data.Text, 5, nil, "Top", avatarUrl)
		end
	end)
end

-- Attendre que MessagingHub soit prêt
task.spawn(function()
	while not _G.MessagingHub do
		task.wait(0.5)
	end
	registerHandler()
end)

local module = function(Conch, Config)
	Conch.register("globalannounce", {
		permissions = { Config.RequiredRole or "super-user" },
		arguments = function()
			return {
				kind = "argument",
				type = "string",
				name = "text",
			}
		end,
		callback = function(text)
			if not text or text == "" then
				return "You must provide announcement text"
			end

			-- Récupérer le joueur via le contexte Conch
			local userId = nil
			pcall(function()
				local ctx = Conch.get_command_context()
				if ctx and ctx.executor and ctx.executor.player then
					userId = ctx.executor.player.UserId
				end
			end)

			-- Envoyer via MessagingHub avec le UserId du joueur
			if _G.MessagingHub then
				_G.MessagingHub.Publish(MSG_TYPE, { Text = text, UserId = userId })
			end

			require(ReplicatedStorage.Controllers.SoundController):PlaySound(ReplicatedStorage.Sounds.Sfx.Blop)
			return "announced"
		end,
	})
end

return module