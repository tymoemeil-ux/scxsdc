-- Handler pour SammySnapSkin/GetModel
-- Retourne le HumanoidDescription du joueur qui a exécuté le snap
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

-- Créer ou récupérer la RF
local netFolder = RS.Packages.Net
local rf = netFolder:FindFirstChild("RF/SammySnapSkin/GetModel")
if not rf then
    rf = Instance.new("RemoteFunction")
    rf.Name = "RF/SammySnapSkin/GetModel"
    rf.Parent = netFolder
end

rf.OnServerInvoke = function(caller)
    local targetUserId = SS:GetAttribute("SammySnapSkinUserId")
    if not targetUserId then
        targetUserId = caller.UserId
    end
    
    local ok, description = pcall(Players.GetHumanoidDescriptionFromUserId, Players, targetUserId)
    if ok and description then
        print("[SammySnapSkin] Skin UserId:", targetUserId, "→", caller.Name)
        return description
    end
    
    -- Fallback: skin de l'appelant
    local ok2, desc2 = pcall(Players.GetHumanoidDescriptionFromUserId, Players, caller.UserId)
    return ok2 and desc2 or nil
end

print("[SammySnapSkinHandler] ✅ Actif")
