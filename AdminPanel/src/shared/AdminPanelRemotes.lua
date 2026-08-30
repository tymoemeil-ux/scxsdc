--!strict
--[[
	AdminPanelRemotes
	-----------------
	Creates / fetches the RemoteEvent + RemoteFunction used by the admin panel.

	Self-contained on purpose: it does NOT depend on the game's `Net` package,
	so the panel keeps working even if that package is missing. The remotes are
	stored in a single Folder under ReplicatedStorage.

	Location (Rojo): ReplicatedStorage.AdminPanelShared.AdminPanelRemotes

	API:
		Remotes.GetExecuteEvent()   -> RemoteEvent  (client -> server: run a command)
		Remotes.GetResultEvent()    -> RemoteEvent  (server -> client: command result / toast)
		Remotes.GetCatalogFunction()-> RemoteFunction (client -> server: fetch command list + live data)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

local FOLDER_NAME = "AdminPanelRemotes"
local EXECUTE_EVENT = "ExecuteCommand"
local RESULT_EVENT = "CommandResult"
local CATALOG_FN = "GetCatalog"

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

	-- Client: the server creates it on boot, so just wait for it.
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

function Remotes.GetExecuteEvent(): RemoteEvent
	return getOrCreate("RemoteEvent", EXECUTE_EVENT) :: RemoteEvent
end

function Remotes.GetResultEvent(): RemoteEvent
	return getOrCreate("RemoteEvent", RESULT_EVENT) :: RemoteEvent
end

function Remotes.GetCatalogFunction(): RemoteFunction
	return getOrCreate("RemoteFunction", CATALOG_FN) :: RemoteFunction
end

return Remotes
