--!strict
--[[
	AdminPanelRemotes
	-----------------
	Creates / fetches the RemoteFunction used by the admin panel.

	IMPORTANT — dispatch is client-side
	-----------------------------------
	Both command backends run FROM THE CLIENT, each with its own server-side
	permission checks, so the panel does NOT ship a "run this command" remote:

		* Conch — `conch.execute(str)` is client-only; it replicates the command
		  to the server internally and the server checks the player's Conch roles.
		* Cmdr  — the client `Dispatcher:EvaluateAndRun(str, LocalPlayer)` sends
		  server commands to the server, which runs the game's BeforeRun auth hook.

	The only remote we need is a RemoteFunction the client uses to pull the live
	dropdown data (online players / animals / mutations …) that the server can
	enumerate authoritatively.

	Self-contained on purpose: it does NOT depend on the game's `Net` package,
	so the panel keeps working even if that package is missing.

	Location (Rojo): ReplicatedStorage.AdminPanelShared.AdminPanelRemotes

	API:
		Remotes.GetCatalogFunction() -> RemoteFunction (client -> server: fetch live data + stats)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

local FOLDER_NAME = "AdminPanelRemotes"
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

function Remotes.GetCatalogFunction(): RemoteFunction
	return getOrCreate("RemoteFunction", CATALOG_FN) :: RemoteFunction
end

return Remotes
