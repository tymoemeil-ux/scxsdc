-- RNG Machine Server Service
-- Handles the RNG roll logic, picks a rarity and brainrot, and gives it to the player

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AnimalService = require(ServerScriptService.Services.AnimalService)
local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)
local AnimalsDB = require(ReplicatedStorage.Datas.Animals)
local Rarities = require(ReplicatedStorage.Datas.Rarities)

local RngMachineRemote = ReplicatedStorage:WaitForChild("RngMachineRemote")

-- Rarity weights as specified by the user
-- Common 90%, Rare 80%, Epic 80%, Legendary 70%, Mythic 50%, Brainrot God 30%, Secret 10%, OG 1%
-- These are used as weights and normalized
local RARITY_WEIGHTS = {
	["Common"] = 90,
	["Rare"] = 80,
	["Epic"] = 80,
	["Legendary"] = 70,
	["Mythic"] = 50,
	["Brainrot God"] = 30,
	["Secret"] = 10,
	["OG"] = 0.1,
}

-- Build a list of brainrots grouped by rarity
local brainrotsByRarity = {}
for name, data in AnimalsDB do
	local rarity = data.Rarity
	if rarity and RARITY_WEIGHTS[rarity] then
		if not brainrotsByRarity[rarity] then
			brainrotsByRarity[rarity] = {}
		end
		table.insert(brainrotsByRarity[rarity], name)
	end
end

-- Build weighted rarity list for selection
local function pickRarity()
	local totalWeight = 0
	for _, weight in RARITY_WEIGHTS do
		totalWeight += weight
	end

	local roll = math.random() * totalWeight
	local accumulated = 0

	-- Go from highest rarity (lowest weight) to lowest (highest weight)
	-- This way, if we don't hit a rare one, we fall through to more common ones
	local rarityOrder = {"OG", "Secret", "Brainrot God", "Mythic", "Legendary", "Epic", "Rare", "Common"}

	for _, rarity in rarityOrder do
		accumulated += RARITY_WEIGHTS[rarity]
		if roll <= accumulated then
			return rarity
		end
	end

	return "Common"
end

-- Pick a random brainrot of the given rarity
local function pickBrainrot(rarity)
	local pool = brainrotsByRarity[rarity]
	if not pool or #pool == 0 then
		-- Fallback to Common if the rarity pool is empty
		pool = brainrotsByRarity["Common"]
	end
	if not pool or #pool == 0 then
		return nil
	end
	return pool[math.random(1, #pool)]
end

-- Cooldown tracking per player
local cooldowns = {}
local COOLDOWN_TIME = 3 -- seconds between rolls

-- Handle spin requests from clients
RngMachineRemote.OnServerEvent:Connect(function(player, action)
	if action ~= "Spin" then return end

	-- Check cooldown
	local now = tick()
	if cooldowns[player] and (now - cooldowns[player]) < COOLDOWN_TIME then
		RngMachineRemote:FireClient(player, "Cooldown")
		return
	end
	cooldowns[player] = now

	-- Pick a rarity
	local rarity = pickRarity()

	-- Pick a brainrot of that rarity
	local brainrotName = pickBrainrot(rarity)
	if not brainrotName then
		RngMachineRemote:FireClient(player, "Error", "No brainrots available")
		return
	end

	-- Get the brainrot data for display info
	local brainrotData = AnimalsDB[brainrotName]
	local displayName = brainrotData and brainrotData.DisplayName or brainrotName
	local rarityColor
	if Rarities[rarity] then
		rarityColor = Rarities[rarity].Color
	end

	-- Find the nearest RNG machine pad to the player so the brainrot spawns there
	local rngPad = nil
	local character = player.Character
	if character then
		local hrp = character:FindFirstChild("HumanoidRootPart")
		if hrp then
			local playerPos = hrp.Position
			local nearestDist = math.huge
			for _, obj in workspace:GetChildren() do
				if obj.Name == "Rng Machine" then
					local pad = obj:FindFirstChild("Pad")
					if pad then
						local part = pad:FindFirstChild("Part")
						if part then
							local dist = (part.Position - playerPos).Magnitude
							if dist < nearestDist then
								nearestDist = dist
								rngPad = part
							end
						end
					end
				end
			end
		end
	end

	-- Send the result to the client immediately so the reel animation plays during the delay
	RngMachineRemote:FireClient(player, "Result", {
		Name = brainrotName,
		DisplayName = displayName,
		Rarity = rarity,
		RarityColor = rarityColor,
	})

	-- Spawn the brainrot on the pad with a 3-second delay and lightning strike effect
	-- Fall back to direct base spawn if no pad is found
	task.spawn(function()
		if rngPad and rngPad.Parent then
			-- 3-second delay before the brainrot appears on the pad
			task.wait(3)

			-- Verify the pad still exists after the delay
			if not rngPad or not rngPad.Parent then
				AnimalService.spawnAnimalInBase(player, brainrotName, nil, nil)
				return
			end

			-- Create lightning strike effect at the pad position
			local padPos = rngPad.CFrame.Position
			local effectFolder = Instance.new("Folder")
			effectFolder.Name = "RngLightningEffect"
			effectFolder.Parent = workspace

			-- Helper: generate a jagged bolt path from start to end
			local function generateBoltPath(startP, endP, segments, spread)
				local points = {startP}
				for i = 1, segments - 1 do
					local t = i / segments
					local base = startP:Lerp(endP, t)
					local offset = Vector3.new(
						(math.random() - 0.5) * spread * (1 - t * 0.3),
						0,
						(math.random() - 0.5) * spread * (1 - t * 0.3)
					)
					table.insert(points, base + offset)
				end
				table.insert(points, endP)
				return points
			end

			-- Helper: create parts connecting a bolt path
			local function createBoltSegments(points, coreWidth, glowWidth, coreColor, glowColor, coreTrans, glowTrans)
				for i = 1, #points - 1 do
					local a = points[i]
					local b = points[i + 1]
					local dist = (b - a).Magnitude
					local mid = (a + b) / 2

					-- Bright core segment
					local core = Instance.new("Part")
					core.Size = Vector3.new(coreWidth, coreWidth, dist)
					core.CFrame = CFrame.new(mid, b)
					core.Anchored = true
					core.CanCollide = false
					core.CanQuery = false
					core.CanTouch = false
					core.Material = Enum.Material.Neon
					core.Color = coreColor
					core.Transparency = coreTrans
					core.Parent = effectFolder

					-- Outer glow segment
					local glow = Instance.new("Part")
					glow.Size = Vector3.new(glowWidth, glowWidth, dist)
					glow.CFrame = CFrame.new(mid, b)
					glow.Anchored = true
					glow.CanCollide = false
					glow.CanQuery = false
					glow.CanTouch = false
					glow.Material = Enum.Material.Neon
					glow.Color = glowColor
					glow.Transparency = glowTrans
					glow.Parent = effectFolder
				end
			end

			-- Create 3 main jagged bolts from the sky to the pad
			local skyHeight = 100
			for boltNum = 1, 3 do
				local offsetX = (boltNum - 2) * 4 + math.random(-2, 2)
				local offsetZ = math.random(-2, 2)
				local startPos = padPos + Vector3.new(offsetX, skyHeight, offsetZ)
				local endPos = padPos + Vector3.new(math.random(-1, 1), 2, math.random(-1, 1))
				local segments = 8 + math.random(0, 3)
				local spread = 8 + math.random(0, 4)
				local path = generateBoltPath(startPos, endPos, segments, spread)
				createBoltSegments(path, 0.3, 1.5, Color3.fromRGB(255, 255, 255), Color3.fromRGB(100, 150, 255), 0, 0.4)

				-- Add a branch bolt splitting off from a random point on the main bolt
				if #path > 3 then
					local branchStart = path[math.random(2, #path - 2)]
					local branchEnd = branchStart + Vector3.new(
						math.random(-8, 8),
						-math.random(10, 25),
						math.random(-8, 8)
					)
					local branchPath = generateBoltPath(branchStart, branchEnd, 4, 4)
					createBoltSegments(branchPath, 0.2, 0.8, Color3.fromRGB(200, 220, 255), Color3.fromRGB(80, 120, 255), 0.1, 0.5)
				end
			end

			-- Impact flash sphere (bright white ball at the strike point)
			local flashSphere = Instance.new("Part")
			flashSphere.Shape = Enum.PartType.Ball
			flashSphere.Size = Vector3.new(4, 4, 4)
			flashSphere.Position = padPos + Vector3.new(0, 3, 0)
			flashSphere.Anchored = true
			flashSphere.CanCollide = false
			flashSphere.CanQuery = false
			flashSphere.CanTouch = false
			flashSphere.Material = Enum.Material.Neon
			flashSphere.Color = Color3.fromRGB(255, 255, 255)
			flashSphere.Transparency = 0
			flashSphere.Parent = effectFolder

			-- Bright point light at the impact
			local impactLight = Instance.new("PointLight")
			impactLight.Color = Color3.fromRGB(170, 200, 255)
			impactLight.Brightness = 25
			impactLight.Range = 60
			impactLight.Parent = flashSphere

			-- Ground shockwave ring (expands outward)
			local shockwave = Instance.new("Part")
			shockwave.Shape = Enum.PartType.Cylinder
			shockwave.Size = Vector3.new(0.3, 6, 6)
			shockwave.CFrame = CFrame.new(padPos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
			shockwave.Anchored = true
			shockwave.CanCollide = false
			shockwave.CanQuery = false
			shockwave.CanTouch = false
			shockwave.Material = Enum.Material.Neon
			shockwave.Color = Color3.fromRGB(100, 150, 255)
			shockwave.Transparency = 0.3
			shockwave.Parent = effectFolder

			-- Spark particles at the impact point
			local sparkPart = Instance.new("Part")
			sparkPart.Size = Vector3.new(0.1, 0.1, 0.1)
			sparkPart.Position = padPos + Vector3.new(0, 2, 0)
			sparkPart.Transparency = 1
			sparkPart.Anchored = true
			sparkPart.CanCollide = false
			sparkPart:SetAttribute("NoAnimate", true)
			sparkPart.Parent = effectFolder

			local sparks = Instance.new("ParticleEmitter")
			sparks.Color = ColorSequence.new(Color3.fromRGB(170, 200, 255), Color3.fromRGB(255, 255, 255))
			sparks.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.4),
				NumberSequenceKeypoint.new(0.5, 0.2),
				NumberSequenceKeypoint.new(1, 0),
			})
			sparks.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(1, 1),
			})
			sparks.Lifetime = NumberRange.new(0.3, 0.7)
			sparks.Rate = 300
			sparks.Speed = NumberRange.new(8, 20)
			sparks.SpreadAngle = Vector2.new(180, 180)
			sparks.LightEmission = 1
			sparks.LightInfluence = 0
			sparks.Parent = sparkPart

			-- === ANIMATION SEQUENCE ===

			-- Phase 1: Rapid flicker (lightning flash)
			for i = 1, 3 do
				for _, child in effectFolder:GetChildren() do
					if child:IsA("BasePart") and not child:GetAttribute("NoAnimate") then
						child.Transparency = 0
					end
				end
				impactLight.Brightness = 25
				task.wait(0.05)
				for _, child in effectFolder:GetChildren() do
					if child:IsA("BasePart") and not child:GetAttribute("NoAnimate") then
						child.Transparency = 0.6
					end
				end
				impactLight.Brightness = 8
				task.wait(0.03)
			end

			-- Phase 2: Peak flash (everything at max brightness)
			for _, child in effectFolder:GetChildren() do
				if child:IsA("BasePart") and not child:GetAttribute("NoAnimate") then
					child.Transparency = 0
				end
			end
			flashSphere.Size = Vector3.new(8, 8, 8)
			impactLight.Brightness = 35
			shockwave.Size = Vector3.new(0.3, 12, 12)
			task.wait(0.08)

			-- Phase 3: Smooth fade out
			sparks.Rate = 0
			for t = 0, 1, 0.08 do
				for _, child in effectFolder:GetChildren() do
					if child:IsA("BasePart") and not child:GetAttribute("NoAnimate") and child ~= shockwave then
						child.Transparency = t
					end
				end
				flashSphere.Size = Vector3.new(8 + t * 4, 8 + t * 4, 8 + t * 4)
				shockwave.Transparency = 0.3 + t * 0.7
				local s = 12 + t * 25
				shockwave.Size = Vector3.new(0.3, s, s)
				impactLight.Brightness = 25 * (1 - t)
				task.wait(0.02)
			end

			-- Clean up all effect parts
			effectFolder.Parent = nil

			-- Spawn the brainrot on the pad
			local success, err = pcall(function()
				AnimalService.spawnAnimalCustom(brainrotData, nil, nil, nil, {
					Start = rngPad,
					Owner = player,
					UseCustomStartCFrame = true,
					Source = "RNG",
				})
			end)

			if not success then
				warn("[RngMachineService] Failed to spawn brainrot on pad: " .. tostring(err))
				-- Fallback to base spawn
				AnimalService.spawnAnimalInBase(player, brainrotName, nil, nil)
			end
		else
			AnimalService.spawnAnimalInBase(player, brainrotName, nil, nil)
		end
	end)
end)

-- Clean up when players leave
Players.PlayerRemoving:Connect(function(player)
	cooldowns[player] = nil
end)

return nil