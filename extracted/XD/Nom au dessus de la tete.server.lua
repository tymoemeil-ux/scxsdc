local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- 1. CONFIGURATION (ADMINS ET TAGS)
local admins = {
	["bryanpetitpou3"] = { title = "CONTENT", displayName = "CREATOR" },
	["FezoMSK974"] = { title = "CONTENT", displayName = "CREATOR" },
	["allez181"] = { title = "CONTENT", displayName = "CREATOR" },
	["fandefuryous"] = { title = "CONTENT", displayName = "CREATOR" },
	["11alexisyoutub112"] = { title = "CONTENT", displayName = "CREATOR" },
	["gigachad520047 "] = { title = "CONTENT", displayName = "CREATOR" },
	["jiji89250"] = { title = "CONTENT", displayName = "CREATOR" },
	["sono_alessia967"] = { title = "Supporter", displayName = "Boost" },
	["zeyrox_36200"] = { title = "CONTENT", displayName = "CREATOR" },
	["petitnoob400"] = { title = "CONTENT", displayName = "CREATOR" },
	["Ninejakoo711"] = { title = "CONTENT", displayName = "CREATOR" },
	["rayzox_36200"] = { title = "CONTENT", displayName = "CREATOR" },
	


}
local savedSkins = {}

-- 2. FONCTION POUR CRÉER LE TAG AMÉLIORÉ
local function createTag(player, config)
	local character = player.Character
	if not character or not character:FindFirstChild("Head") then return end

	local oldTag = character.Head:FindFirstChild("AdminTag")
	if oldTag then oldTag:Destroy() end

	local gui = Instance.new("BillboardGui")
	gui.Name = "AdminTag"
	gui.Parent = character.Head
	gui.Size = UDim2.new(4, 0, 2.0, 0) -- Agrandi pour accueillir les deux textes
	gui.StudsOffset = Vector3.new(0, 3.5, 0)
	gui.AlwaysOnTop = true

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 1, 0)
	frame.BackgroundTransparency = 1
	frame.Parent = gui

	local function setupLabel(text, pos, size, isTitle)
		local label = Instance.new("TextLabel")
		label.Size = size
		label.Position = pos
		label.Text = text
		label.Font = Enum.Font.LuckiestGuy
		label.TextScaled = true
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Parent = frame

		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2.5
		stroke.Color = Color3.new(0, 0, 0)
		stroke.Parent = label

		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 0.7, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 0.7, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 0.7, 1))
		})
		gradient.Parent = label
		return gradient
	end

	-- Titre occupe 50% du haut, pseudo 50% du bas (plus grand qu'avant)
	local titleGrad = setupLabel(config.title, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0.52, 0), true)
	local nameGrad = setupLabel(config.displayName, UDim2.new(0, 0, 0.50, 0), UDim2.new(1, 0, 0.50, 0), false)

	-- ANIMATION (Arc-en-ciel tournant + Flottement vertical)
	task.spawn(function()
		local rot = 0
		while gui and gui.Parent do
			rot = rot + 2
			titleGrad.Rotation = rot
			nameGrad.Rotation = -rot

			local yOffset = 3.5 + math.sin(tick() * 2) * 0.2
			gui.StudsOffset = Vector3.new(0, yOffset, 0)

			task.wait(0.03)
		end
	end)
end

-- 3. GESTION DU SPAWN (MORT ET RÉAPPARITION)
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		local config = admins[player.Name]
		if config then
			if savedSkins[player.UserId] then
				task.wait(0.1)
				local humanoid = character:WaitForChild("Humanoid")
				humanoid:ApplyDescription(savedSkins[player.UserId])
			end
			task.wait(0.5)
			createTag(player, config)
		end
	end)
end)

-- 4. CHANGEMENT DE SKIN VIA LE MENU
local event = ReplicatedStorage:WaitForChild("ChangeSkinEvent")

event.OnServerEvent:Connect(function(player, targetName)
	local config = admins[player.Name]
	if config then
		local success, targetId = pcall(function()
			return Players:GetUserIdFromNameAsync(targetName)
		end)

		if success and targetId then
			local appearance = Players:GetHumanoidDescriptionFromUserId(targetId)
			savedSkins[player.UserId] = appearance

			local character = player.Character
			if character and character:FindFirstChild("Humanoid") then
				character.Humanoid:ApplyDescription(appearance)
				task.wait(0.5)
				createTag(player, config)
			end
		end
	end
end)