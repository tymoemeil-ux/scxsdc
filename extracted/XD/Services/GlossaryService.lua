
local GlossaryService = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Packages.Net)

local OpenRemote = Net:RemoteEvent("GlossaryService/Open")
local CloseRemote = Net:RemoteEvent("GlossaryService/Close")

function GlossaryService.Open(player: Player)
	OpenRemote:FireClient(player)
end

function GlossaryService.Close(player: Player)
	CloseRemote:FireClient(player)
end

return GlossaryService