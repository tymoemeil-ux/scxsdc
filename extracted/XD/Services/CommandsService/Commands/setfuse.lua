local module = function(Conch, Config)
	local ServerScriptService = game:GetService("ServerScriptService")
	local ServerStorage = game:GetService("ServerStorage")
	local Players = game:GetService("Players")

	local FuseMachineService = require(ServerScriptService.Services.FuseMachineService)
	local NotificationService = require(ServerScriptService.Services.NotificationService)
	local FuseData = require(ServerStorage.Modules.FuseData)

	-- Fuse machine names mapped to FuseData categories AND physical model names
	local FUSE_MACHINE_MAP = {
		["Divine Fuse"]  = { Category = FuseData.Brainrots,        Model = "Divine" },
		["Normal Fuse"]  = { Category = FuseData.BrainrotsNormal,  Model = "Normal" },
		["Summer Fuse"]  = { Category = FuseData.BrainrotsSummer,  Model = "Summer" },
		["Santa Fuse"]   = { Category = FuseData.BrainrotsSanta,   Model = "Santa" },
		["Witch Fuse"]   = { Category = FuseData.BrainrotsWitch,   Model = "FuseMachine" },
	}

	-- Register custom type for fuse machine name suggestions
	pcall(function()
		Conch.add_type("FuseMachineName", {
			transform = function(text)
				for name, _ in pairs(FUSE_MACHINE_MAP) do
					if name:lower() == text:lower() then return name end
				end
				return text
			end,
			suggestions = function()
				local list = {}
				for name, _ in pairs(FUSE_MACHINE_MAP) do table.insert(list, name) end
				table.sort(list)
				return list
			end
		})
	end)

	Conch.register("setfuse", {
		permissions = { Config.RequiredRole or "super-user" },

		arguments = function()
			return {
				{ kind = "argument", type = "FuseMachineName", name = "FuseType" }
			}
		end,

		callback = function(fuseType)
			local mapping = FUSE_MACHINE_MAP[fuseType]
			if not mapping then
				return false, "Unknown fuse machine: " .. tostring(fuseType)
			end

			FuseMachineService:SetMachineType(fuseType, mapping.Category, mapping.Model)

			local message = 'Fuse Machine swapped to <font color="#FFD700">' .. fuseType .. '</font>!'

			for _, Player in ipairs(Players:GetPlayers()) do
				pcall(function()
					NotificationService.Notify(
						Player,
						message,
						5,
						"Sounds.Sfx.Success"
					)
				end)
			end

			return "Success: " .. message
		end
	})
end

return module