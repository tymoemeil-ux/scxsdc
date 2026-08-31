--!strict
--[[
	AdminPanelRemotes
	-----------------
	Creates / fetches the RemoteFunctions used by the admin panel.

	Execution model — dispatch is SERVER-SIDE
	-----------------------------------------
	The panel does NOT use Conch or Cmdr. Every command is re-implemented by the
	server (see CommandHandlers.lua) and executed there. The client only:

		1. pulls the catalog + live dropdown data via GetCatalog, and
		2. asks the server to run a command via RunCommand.

	The server re-checks the AdminPanelConfig whitelist on every request, so the
	client can never be trusted blindly.

	Self-contained on purpose: it does NOT depend on the game's `Net` package,
	so the panel keeps working even if that package is missing.

	Location (Rojo): ReplicatedStorage.AdminPanelShared.AdminPanelRemotes

	API:
		Remotes.GetCatalogFunction() -> RemoteFunction (client -> server: fetch data)
		Remotes.GetRunFunction()     -> RemoteFunction (client -> server: run a command)
]]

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

function Remotes.GetCatalogFunction(): RemoteFunction
	return getOrCreate("RemoteFunction", CATALOG_FN) :: RemoteFunction
end

function Remotes.GetRunFunction(): RemoteFunction
	return getOrCreate("RemoteFunction", RUN_FN) :: RemoteFunction
end

return Remotes
