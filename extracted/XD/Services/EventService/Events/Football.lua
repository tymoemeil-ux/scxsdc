--!native
local Football = {}
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local AnimalService = require(ServerScriptService.Services.AnimalService)

local traitConnection

function Football.OnStart()
	print("⚽ Football Event started!")

	traitConnection = RunService.Heartbeat:Connect(function()
		for _, model in pairs(workspace:GetChildren()) do
			if model:IsA("Model") and model:GetAttribute("IsRoadAnimal") then
				AnimalService:AddTraits(model, {"Football"})
			end
		end
	end)
end

function Football.OnStop()
	print("⚽ Football Event ended!")

	if traitConnection then
		traitConnection:Disconnect()
		traitConnection = nil
	end
end

return Football