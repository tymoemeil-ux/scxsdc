local ServerScriptService = game:GetService("ServerScriptService")

local AnnouncementService = require(ServerScriptService.Services.AnnouncementService)

local module = function(Conch, Config)

	Conch.register("announce", {

		permissions = {Config.RequiredRole or "admin"},

		arguments = function()

			return
				{
					kind = "argument",
					type = "string",
					name = "text",
				},

			{
				kind = "argument",
				type = "boolean",
				name = "hackermode",
				optional = true,
			},

			{
				kind = "argument",
				type = "string",
				name = "jobid",
				optional = true,
			}

		end,

		callback = function(text, hackermode, jobid)

			local ctx = Conch.get_command_context()

			local executor = ctx
				and ctx.executor
				and ctx.executor.player

			if not executor then
				return false, "Could not determine executor."
			end

			if not AnnouncementService.IsAdmin(executor.UserId) then
				return false, "Only allowed for owner"
			end

			jobid = (jobid ~= "" and jobid) or nil

			local gradient = hackermode and "Hacker" or "Rainbow"

			local success, err = pcall(function()

				AnnouncementService.BroadcastGlobal(
					executor,
					text,
					gradient,
					jobid
				)

			end)

			if not success then
				return false, "Failed to broadcast : "..tostring(err)
			end

			return string.format(
				"Announcement sent (%s)",
				gradient
			)

		end

	})

end

return module