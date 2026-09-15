local Crystal = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")

function Crystal.OnStart()
	ReplicatedStorage:SetAttribute("CrystalEvent", true)
end

function Crystal.OnStop()
	ReplicatedStorage:SetAttribute("CrystalEvent", false)
	ReplicatedStorage:SetAttribute("CrystalEvent", nil)
end

return Crystal