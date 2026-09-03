-- SpawnMachineCompat
-- Server adapter for the "Machines" admin panel tab (LocalScript "Old Machine").
-- The panel calls one RemoteFunction the base game does not wire up:
--   AdminService/SpawnMachine(machineName, "add" | "remove")
--
-- Fuse machines are switched through the real FuseMachineService; other machines
-- are shown/hidden by toggling their workspace model transparency.
--
-- Place this Script inside the "Modded" folder (ServerScriptService).

local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Net = require(RS.Packages.Net)
local AdminConfig = require(RS.Shared.AdminConfig)

local function admin(player)
	local ids = AdminConfig and AdminConfig.AdminIds
	return (type(ids) == "table" and (ids[player.UserId] or table.find(ids, player.UserId)))
		or (game.CreatorId ~= 0 and player.UserId == game.CreatorId)
end

-- FuseData lives in ServerStorage.Modules.FuseData in this build; fall back gracefully.
local function getFuseData()
	local modules = ServerStorage:FindFirstChild("Modules")
	local fuseData = modules and modules:FindFirstChild("FuseData")
	if fuseData then
		local ok, data = pcall(require, fuseData)
		if ok then
			return data
		end
	end
	return nil
end

local function getFuseService()
	local services = SSS:FindFirstChild("Services")
	local mod = services and services:FindFirstChild("FuseMachineService")
	if mod then
		local ok, svc = pcall(require, mod)
		if ok then
			return svc
		end
	end
	return nil
end

-- Map fuse-machine display names to FuseData categories + model names.
local function buildFuseMap()
	local FuseData = getFuseData()
	if not FuseData then
		return {}
	end
	return {
		["Divine Fuse"] = { Category = FuseData.Brainrots, Model = "Divine" },
		["Normal Fuse"] = { Category = FuseData.BrainrotsNormal, Model = "Normal" },
		["Summer Fuse"] = { Category = FuseData.BrainrotsSummer, Model = "Summer" },
		["Santa Fuse"] = { Category = FuseData.BrainrotsSanta, Model = "Santa" },
		["Witch Fuse"] = { Category = FuseData.BrainrotsWitch, Model = "FuseMachine" },
	}
end

-- Map non-fuse machine display names to workspace models.
local function otherModel(machineName)
	local map = {
		["Cyber Craft"] = "CraftingMachine",
		["OG Craft"] = "CraftingMachine",
		["Brainrot Trader"] = "BrainrotTrader",
		["Cupid's Machine"] = "CupidsMachine",
		["Santa Merchant"] = "Santa Merchant",
	}
	local modelName = map[machineName]
	if not modelName then
		return nil
	end
	return workspace:FindFirstChild(modelName)
end

local originalTransparency = {}

local function setModelVisible(model, visible)
	if not model then
		return
	end
	model:SetAttribute("Hidden", not visible)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			if visible then
				local orig = originalTransparency[model]
				if orig and orig[part] ~= nil then
					part.Transparency = orig[part]
				else
					part.Transparency = 0
				end
				part.CanCollide = true
			else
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
	if not admin(player) then
		return false, "Brak uprawnień administratora."
	end
	if type(machineName) ~= "string" or (action ~= "add" and action ~= "remove") then
		return false, "Nieprawidłowe argumenty."
	end

	local fuseMap = buildFuseMap()
	local fuseMapping = fuseMap[machineName]
	if fuseMapping then
		local svc = getFuseService()
		if not svc then
			return false, "FuseMachineService jest niedostępny."
		end
		if action == "add" then
			local ok, err = pcall(function()
				svc:SetMachineType(machineName, fuseMapping.Category, fuseMapping.Model)
			end)
			if not ok then
				warn("[SpawnMachineCompat] SetMachineType:", err)
				return false, "Nie udało się ustawić maszyny fuzji."
			end
			return true, "Maszyna fuzji ustawiona na: " .. machineName
		else
			return true, "Maszyna fuzji pozostaje aktywna. Użyj 'add' z innym typem, aby przełączyć."
		end
	end

	local model = otherModel(machineName)
	if model then
		if action == "add" then
			setModelVisible(model, true)
			return true, machineName .. " została przywołana."
		else
			setModelVisible(model, false)
			return true, machineName .. " została usunięta."
		end
	end

	return false, "Nieznana maszyna: " .. tostring(machineName)
end
