local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Packages.Net)
local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)

local GetStatus = Net:RemoteEvent("BasePosition/GetStatus")
local ChangePosition = Net:RemoteEvent("BasePosition/Change")

-- Retourne le statut des 8 positions de base
local function getPlotStatus()
	local plots = workspace.Plots:GetChildren()
	local status = {}

	for _, plot in ipairs(plots) do
		if plot.Name == "PlotGenerator" then continue end
		local order = plot:GetAttribute("Order")
		if not order then continue end

		local ownerAttr = plot:GetAttribute("Player")
		status[tostring(order)] = {
			occupied = ownerAttr ~= nil and ownerAttr ~= "",
			owner = ownerAttr or "",
		}
	end

	return status
end

-- Trouve un plot par son Order
local function findPlotByOrder(order)
	for _, plot in ipairs(workspace.Plots:GetChildren()) do
		if plot.Name == "PlotGenerator" then continue end
		if plot:GetAttribute("Order") == order then
			return plot
		end
	end
	return nil
end

GetStatus.OnServerEvent:Connect(function(player)
	local status = getPlotStatus()
	GetStatus:FireClient(player, status)
end)

ChangePosition.OnServerEvent:Connect(function(player, targetOrder)
	targetOrder = tonumber(targetOrder)
	if not targetOrder or targetOrder < 1 or targetOrder > 8 then
		ChangePosition:FireClient(player, false, "Position invalide")
		return
	end

	local currentPlot = _G.playerPlots[player.UserId]
	if not currentPlot or not currentPlot.Parent then
		ChangePosition:FireClient(player, false, "Base introuvable")
		return
	end

	local currentOrder = currentPlot:GetAttribute("Order")
	if currentOrder == targetOrder then
		ChangePosition:FireClient(player, false, "Tu es deja a cette position")
		return
	end

	local targetPlot = findPlotByOrder(targetOrder)
	if not targetPlot then
		ChangePosition:FireClient(player, false, "Position introuvable")
		return
	end

	-- Verifier si le plot cible est occupe
	local targetOwner = targetPlot:GetAttribute("Player")
	if targetOwner and targetOwner ~= "" then
		ChangePosition:FireClient(player, false, "Position deja occuper")
		return
	end

	-- Swap des positions
	local currentCFrame = currentPlot:GetPivot()
	local targetCFrame = targetPlot:GetPivot()

	currentPlot:SetAttribute("Order", targetOrder)
	targetPlot:SetAttribute("Order", currentOrder)

	targetPlot:PivotTo(currentCFrame)
	currentPlot:PivotTo(targetCFrame)

	-- Teleporter le joueur a sa base
	task.wait(0.3)
	if player.Character then
		local hrp = player.Character:FindFirstChild("HumanoidRootPart")
		local spawnPart = currentPlot:FindFirstChild("Spawn", true)
		if hrp and spawnPart then
			hrp.CFrame = spawnPart.CFrame * CFrame.new(0, 3, 0)
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
	end

	-- Trigger refresh so client re-positions brainrots on the new plot location
	-- Use a changing value to ensure OnChanged fires even if previous value was also truthy
	local PlayerChannel = Synchronizer:Get(player)
	if PlayerChannel then
		PlayerChannel:Set("AnimalAddedOrRemoved", workspace:GetServerTimeNow())
	end

	ChangePosition:FireClient(player, true, "Position changee avec succes")
end)