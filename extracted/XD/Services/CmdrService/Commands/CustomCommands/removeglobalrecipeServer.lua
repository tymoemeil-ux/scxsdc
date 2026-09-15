local AdminConfig = require(game:GetService("ReplicatedStorage").Shared.AdminConfig)

return function(context, key, jobid)
	if not AdminConfig.IsAdmin(context.Executor.UserId) then
		return "Unauthorized."
	end

	if not key or key == "" then
		return "Missing key."
	end

	local CraftingMachineService = require(game.ServerScriptService.Services.CraftingMachineService)

	local ok, err = CraftingMachineService:RemoveGlobalStock(key, (jobid and jobid ~= "") and jobid or nil)

	if not ok then
		return "Failed: " .. tostring(err)
	end
	return string.format("Global recipe removed: key=%s", key)
end