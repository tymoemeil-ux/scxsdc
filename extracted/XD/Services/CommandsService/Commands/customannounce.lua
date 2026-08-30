local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Net = require(ReplicatedStorage.Packages.Net)
local Conch = require(ReplicatedStorage.Packages.Conch)

local CustomAnnouncementEvent = ReplicatedStorage:FindFirstChild("CustomAnnouncementEvent")
	or (function()
		local re = Instance.new("RemoteEvent")
		re.Name = "CustomAnnouncementEvent"
		re.Parent = ReplicatedStorage
		return re
	end)()

local MSG_TYPE = "CustomAnnounce"

-- Handler MessagingHub pour cross-server
local function registerHandler()
	if not _G.MessagingHub then return end

	_G.MessagingHub.Register(MSG_TYPE, function(data)
		if not data or not data.userId then return end
		for _, player in ipairs(Players:GetPlayers()) do
			CustomAnnouncementEvent:FireClient(player, data)
		end
		end)
end

task.spawn(function()
	while not _G.MessagingHub do
		task.wait(0.5)
	end
	registerHandler()
end)

local module = function(ConchRef, Config)
	Conch.register("customannounce", {
		permissions = { Config.RequiredRole or "super-user" },

		arguments = function()
			return {
				kind = "argument",
				type = "string",
				name = "text",
			},
			{
				kind = "argument",
				type = "string",
				name = "mode",
				optional = true,
				typeHint = "local|global",
			}
		end,

		callback = function(text, mode)
			if not text or text == "" then
				return "Tu dois écrire un message"
			end

			-- Récupère le joueur via le contexte Conch
			local executor = nil
			pcall(function()
				local ctx = Conch.get_command_context()
				if ctx and ctx.executor and ctx.executor.player then
					executor = ctx.executor.player
				end
			end)

			local data = {
				userId = executor and executor.UserId or 0,
				username = executor and executor.Name or "Unknown",
				displayName = executor and executor.DisplayName or "Unknown",
				message = text,
			}

			-- Envoi à tous les joueurs du serveur
			CustomAnnouncementEvent:FireAllClients(data)

			-- Envoi global (cross-server) si demandé
			if mode == "global" and _G.MessagingHub then
				_G.MessagingHub.Publish(MSG_TYPE, data)
				return "Annonce globale envoyée: " .. text
			end

			return "Annonce envoyée: " .. text
		end,
	})
end

return module