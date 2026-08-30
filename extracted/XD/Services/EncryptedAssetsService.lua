local EncryptedAssetsService = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local Net = require(ReplicatedStorage.Packages.Net)

local Load = Net:RemoteFunction("EncryptedAssetsService/Load") :: RemoteFunction

local EncryptedAssetIds = {
	"rbxassetid://76122784877332",
	"rbxassetid://123397748016248",
	"rbxassetid://72856911199390",
	"rbxassetid://121993404566945",
	"rbxassetid://70967588970600",
	"rbxassetid://96110064615047",
	"rbxassetid://123391419790484",
	"rbxassetid://102368527041370",
	"rbxassetid://82901456720688",
	"rbxassetid://90435008340055",
	"rbxassetid://102188254322922",
	"rbxassetid://89048202833187",
	"rbxassetid://114558203296853",
	"rbxassetid://103159903600769",
	"rbxassetid://102636841381058",
	"rbxassetid://82901456720688",
	"rbxassetid://83726870913729",
	"rbxassetid://96591273127103",
	"rbxassetid://73566456955841",
	"rbxassetid://136891811881266",
	"rbxassetid://75977246321848",
	"rbxassetid://109339982057176",
	"rbxassetid://114370001745185",
	"rbxassetid://110172130588067",
	"rbxassetid://128512643265983",
	"rbxassetid://139937544835837",
	"rbxassetid://82133812407052",
	"rbxassetid://84716876073349",
	"rbxassetid://113671864015730",
	"rbxassetid://119096437265147",
	"rbxassetid://113275145697033",
	"rbxassetid://94235976321609",
	"rbxassetid://84716876073349",
	"rbxassetid://70744955145832",
	"rbxassetid://101218153993573",
	"rbxassetid://127429579725353",
	"rbxassetid://113410697827074",
	"rbxassetid://139251754449142",
	"rbxassetid://81547333048044",
	"rbxassetid://130472331011672",
	"rbxassetid://124908060944188",
	"rbxassetid://99417430831401",
	"rbxassetid://128580991157117",
	"rbxassetid://99017205615754",
	"rbxassetid://89197510060434",
	"rbxassetid://75917272713205",
	"rbxassetid://98976701187222",
	"rbxassetid://122980050175944",
	"rbxassetid://1836009208",
	"rbxassetid://75325315121079",
	"rbxassetid://94001125948935",
	"rbxassetid://75977246321848",
	"rbxassetid://114963251546880",
	"rbxassetid://95811559724494",
	"rbxassetid://76602068528575",
	"rbxassetid://105204583594890",
	"rbxassetid://127793883972085",
	"rbxassetid://132415151971018",
	"rbxassetid://121993404566945"

}

Load.OnServerInvoke = function(Player: Player)
	local DecryptionKeys: {[string]: string} = {}
	for _, AssetId in ipairs(EncryptedAssetIds) do
		DecryptionKeys[AssetId] = AssetId
	end
	return DecryptionKeys
end

return EncryptedAssetsService