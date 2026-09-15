-- Server handler for AdminService/SpawnMachine RemoteFunction
-- Handles admin spawning/removing machines from the workspace

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local Net = require(ReplicatedStorage.Packages.Net)
local FuseMachineService = require(ServerScriptService.Services.FuseMachineService)
local FuseData = require(ServerStorage.Modules.FuseData)

-- Admin IDs (same as CustomAdminPanel)
local ADMIN_IDS = { [game.CreatorId] = true, [4085959919] = true }
local function isAdmin(player)
	if player.UserId < 0 then return true end -- Studio solo bypass
	return ADMIN_IDS[player.UserId] == true
end

-- Map fuse machine display names to FuseData categories and model names
local FUSE_MACHINE_MAP = {
	["Divine Fuse"]  = { Category = FuseData.Brainrots,        Model = "Divine" },
	["Normal Fuse"]  = { Category = FuseData.BrainrotsNormal,  Model = "Normal" },
	["Summer Fuse"]  = { Category = FuseData.BrainrotsSummer,  Model = "Summer" },
	["Santa Fuse"]   = { Category = FuseData.BrainrotsSanta,   Model = "Santa" },
	["Witch Fuse"]   = { Category = FuseData.BrainrotsWitch,   Model = "FuseMachine" },
}

-- Map non-fuse machine display names to workspace model paths
local OTHER_MACHINE_MAP = {
	["Cyber Craft"]     = { Model = workspace:FindFirstChild("CraftingMachine") },
	["OG Craft"]        = { Model = workspace:FindFirstChild("CraftingMachine") },
	["Brainrot Trader"] = { Model = workspace:FindFirstChild("BrainrotTrader") },
	["Cupid's Machine"] = { Model = workspace:FindFirstChild("CupidsMachine") },
	["Santa Merchant"]  = { Model = workspace:FindFirstChild("Santa Merchant") },
}

-- Store original transparency values so we can restore them
local originalTransparency = {}

local function setModelVisible(model, visible)
	if not model then return end
	model:SetAttribute("Hidden", not visible)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			if visible then
				-- Restore original transparency
				local orig = originalTransparency[model]
				if orig and orig[part] ~= nil then
					part.Transparency = orig[part]
				else
					part.Transparency = 0
				end
				part.CanCollide = true
			else
				-- Store original transparency before hiding
				if not originalTransparency[model] then
					originalTransparency[model] = {}
				end
				originalTransparency[model][part] = part.Transparency
				part.Transparency = 1
				part.CanCollide = false
			end
		end
	end
end

local SpawnMachineRemote = Net:RemoteFunction("AdminService/SpawnMachine")

SpawnMachineRemote.OnServerInvoke = function(player, machineName, action)
	if not isAdmin(player) then
		return false, "You do not have permission to use this command."
	end

	if type(machineName) ~= "string" or (action ~= "add" and action ~= "remove") then
		return false, "Invalid arguments."
	end

	-- Check if it's a fuse machine
	local fuseMapping = FUSE_MACHINE_MAP[machineName]
	if fuseMapping then
		if action == "add" then
			FuseMachineService:SetMachineType(machineName, fuseMapping.Category, fuseMapping.Model)
			return true, "Fuse machine set to: " .. machineName
		else
			-- For "remove", we don't actually remove the fuse machine, just return success
			return true, "Fuse machine remains active. Use 'add' with another type to switch."
		end
	end

	-- Check if it's a non-fuse machine
	local otherMapping = OTHER_MACHINE_MAP[machineName]
	if otherMapping and otherMapping.Model then
		if action == "add" then
			setModelVisible(otherMapping.Model, true)
			return true, machineName .. " has been spawned."
		else
			setModelVisible(otherMapping.Model, false)
			return true, machineName .. " has been removed."
		end
	end

	return false, "Unknown machine: " .. tostring(machineName)
end
