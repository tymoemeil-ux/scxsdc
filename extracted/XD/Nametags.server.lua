--[[

  YouTube.com/@VenexLua

]]



-- Settings
local HideDefaultNames = true -- Disables default nametags (Players without Emoji/Rainbow effects).
local UseUsername = false -- Choose whether to use player usernames or nicknames.
local GroupId = nil -- Set your group ID (set to nil to disable the rank text completely).
local ViewDistance = 50 -- How far the nametag can be seen by other players.


-- List of players that should have the rainbow effect for rank text.
local RainbowRankNames = { 
	"Ninompt",
	"Chamalox_132",
	"Player3"
}

-- List of player that should have the rainbow effect for name text.
local RainbowNames = {
	"Ninompt",
	"Player2",
	"Player3"
}

-- List of players with emojis.
local EmojiNames = {
	["RED4ZY3"] = "[Owner👑]",
	["Chamalox_132"] = "[DEVLOEPER⭐]",
	["bt_w101"] = "[DEVLOEPER⭐]",
	["iliasroblox35yt"] = "[MODERATOR⭐]",
	["Setudio_Lola"] = "[ADMIN🛡️]",

	
	
}








-- Main Code, Don't change unless experienced.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local function getPlayerDisplayName(player)
	if UseUsername then
		return player.Name
	else
		return player.DisplayName
	end
end

local function isNameAuthorized(playerName)
	return EmojiNames[playerName] ~= nil or table.find(RainbowNames, playerName) ~= nil
end

local function isRankRainbow(playerName)
	return table.find(RainbowRankNames, playerName) ~= nil
end

local function addTextLabelToPlayer(player)
	if HideDefaultNames and not isNameAuthorized(player.Name) then
		return
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "NameLabel"
	billboard.Size = UDim2.new(5, 0, 2.5, 0) 
	billboard.StudsOffset = Vector3.new(0, 2, 0) 
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = ViewDistance

	-- Rank label
	local rankLabel = Instance.new("TextLabel", billboard)
	rankLabel.Name = "RankText"
	rankLabel.Size = UDim2.new(1, 0, 0.2, 0) 
	rankLabel.Position = UDim2.new(0, 0, 0.2, 0) -- Positioned above the name
	rankLabel.BackgroundTransparency = 1
	rankLabel.TextStrokeTransparency = 0.5 
	rankLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	rankLabel.TextScaled = true
	rankLabel.Font = Enum.Font.GothamBlack
	rankLabel.TextColor3 = Color3.new(1, 0, 0)
	rankLabel.Text = "" -- Initial text

	-- Name label
	local nameLabel = Instance.new("TextLabel", billboard)
	nameLabel.Name = "NameText"
	nameLabel.Size = UDim2.new(1, 0, 0.2, 0) -- Adjusted size
	nameLabel.Position = UDim2.new(0, 0, 0.4, 0) -- Adjusted position
	nameLabel.BackgroundTransparency = 1
	nameLabel.TextStrokeTransparency = 0.5 
	nameLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	nameLabel.TextScaled = true
	nameLabel.Font = Enum.Font.GothamBlack
	nameLabel.TextColor3 = Color3.new(1, 0, 0)

	local nameEmoji = EmojiNames[player.Name]
	if nameEmoji then
		nameLabel.Text = nameEmoji .. " " .. getPlayerDisplayName(player)
	else
		nameLabel.Text = getPlayerDisplayName(player)
	end

	if table.find(RainbowNames, player.Name) then
		local function rainbowEffect(label)
			local hue = 0
			local speed = 0.1
			while true do
				local color = Color3.fromHSV(hue, 1, 1)
				label.TextColor3 = color
				hue = (hue + speed * RunService.Heartbeat:Wait()) % 1
			end
		end

		coroutine.wrap(rainbowEffect)(nameLabel)
	end
	
	-- Fetch and display player's group rank
	local function updateRank()
		local success, rankName = pcall(function()
			return player:GetRoleInGroup(GroupId)
		end)

		if success and rankName then
			rankLabel.Text = rankName
			if isRankRainbow(player.Name) then
				local function rainbowEffect(label)
					local hue = 0
					local speed = 0.1
					while true do
						local color = Color3.fromHSV(hue, 1, 1)
						label.TextColor3 = color
						hue = (hue + speed * RunService.Heartbeat:Wait()) % 1
					end
				end
				coroutine.wrap(rainbowEffect)(rankLabel)
			end
		else
			rankLabel.Text = "No Rank"
			rankLabel.Transparency = 1
		end
	end

	player.CharacterAdded:Connect(function(character)
		local head = character:FindFirstChild("Head")
		if head then
			billboard.Parent = head
		end
	end)

	if player.Character then
		local head = player.Character:FindFirstChild("Head")
		if head then
			billboard.Parent = head
		end
	end

	-- Update the rank label initially and whenever the player joins the game
	updateRank()
end

Players.PlayerAdded:Connect(addTextLabelToPlayer)

for _, player in pairs(Players:GetPlayers()) do
	addTextLabelToPlayer(player)
end
