local ServerScriptService = game:GetService("ServerScriptService")
local AdminConfig = require(game:GetService("ReplicatedStorage").Shared.AdminConfig)

return function(context)
	if not AdminConfig.IsAdmin(context.Executor.UserId) then
		return "Unauthorized."
	end

	local SantaMerchantService = require(ServerScriptService.Services.SantaMerchantService)

	local ok, err = pcall(function()
		SantaMerchantService:ClearSlotOverrides()
	end)

	if not ok then
		return "Failed to reset merchant slots: " .. tostring(err)
	end

	return "All merchant slot overrides cleared. Reverting to default stock across all servers."
end