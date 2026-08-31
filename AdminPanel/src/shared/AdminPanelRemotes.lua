--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

local FOLDER_NAME = "AdminPanelRemotes"
local CATALOG_FN = "GetCatalog"
local RUN_FN = "RunCommand"

local isServer = RunService:IsServer()

local function getFolder(): Folder
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if folder then
		return folder :: Folder
	end

	if isServer then
		local newFolder = Instance.new("Folder")
		newFolder.Name = FOLDER_NAME
		newFolder.Parent = ReplicatedStorage
		return newFolder
	end

	return ReplicatedStorage:WaitForChild(FOLDER_NAME, 30) :: Folder
end

local function getOrCreate(className: string, name: string): Instance
	local folder = getFolder()
	local existing = folder:FindFirstChild(name)
	if existing then
		return existing
	end

	if isServer then
		local inst = Instance.new(className)
		inst.Name = name
		inst.Parent = folder
		return inst
	end

	return folder:WaitForChild(name, 30)
end

function Remotes.GetCatalogFunction(): RemoteFunction
	return getOrCreate("RemoteFunction", CATALOG_FN) :: RemoteFunction
end

function Remotes.GetRunFunction(): RemoteFunction
	return getOrCreate("RemoteFunction", RUN_FN) :: RemoteFunction
end

return Remotes
