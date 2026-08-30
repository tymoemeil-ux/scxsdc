local module = function(Conch, Config)
	local ServerScriptService = game:GetService("ServerScriptService")

	Conch.register("generatecustomcode", {
		permissions = { Config.RequiredRole or "super-user" },

		arguments = function()
			return {
				{
					kind = "argument",
					type = "string",
					name = "Code",
				},
				{
					kind = "argument",
					type = "string",
					name = "RewardBrainrot",
					optional = true,
				},
			}
		end,

		callback = function(code, rewardBrainrot)
			local ok, CodeService = pcall(require, ServerScriptService.Services.CodeService)
			if not ok then
				return false, "CodeService failed to load: " .. tostring(CodeService)
			end

			local success, message = CodeService.GenerateCustomBrainrotCode(code, rewardBrainrot)
			if not success then
				return false, message
			end

			return true, message
		end,
	})
end

return module