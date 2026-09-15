-- Jungle Machine Server Script
-- Spin the wheel for a chance to get Secret animals!
-- More expensive secrets are harder to get.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local AnimalService = require(ServerScriptService.Services.AnimalService)
local NotificationService = require(ServerScriptService.Services.NotificationService)
local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)

local machine = workspace:FindFirstChild("JungleMachine1")
if not machine then warn("[JungleMachine] JungleMachine1 not found!") return end

local proxi = machine:FindFirstChild("Proxi")
if not proxi then warn("[JungleMachine] Proxi part not found!") return end

local spinButton = proxi:FindFirstChild("SpinButton")
if not spinButton then warn("[JungleMachine] SpinButton not found!") return end

local wheels = machine:FindFirstChild("Ruedas Jackpot")
local lever = machine:FindFirstChild("Lever")

-- Cooldown between spins (seconds)
local COOLDOWN = 900 -- 15 minutes

-- Dynamically build the reward pool from all Secret animals in the game data
-- Weight is inversely proportional to price: cheaper = more common, expensive = rarer
local AnimalsData = require(ReplicatedStorage.Datas.Animals)
local LuckyBlocksData = require(ReplicatedStorage.Datas.LuckyBlocks)

local REWARDS = {}
local TOTAL_WEIGHT = 0

-- Find the max price among secrets to normalize weights
local maxPrice = 0
for key, data in pairs(AnimalsData) do
	if data.Rarity == "Secret" and not LuckyBlocksData[key] and (data.Price or 0) > 0 then
		local price = data.Price or 0
		if price > maxPrice then
			maxPrice = price
		end
	end
end

-- Build weighted reward list
-- Formula: weight = maxWeight * (1 - price/maxPrice) ^ 2 + minWeight
-- This gives a curve where cheap secrets are very common and expensive ones are very rare
local MAX_WEIGHT = 30
local MIN_WEIGHT = 0.05

for key, data in pairs(AnimalsData) do
	if data.Rarity == "Secret" and not LuckyBlocksData[key] and (data.Price or 0) > 0 then
		local price = data.Price or 0
		local normalizedPrice = price / maxPrice -- 0 to 1
		-- Squared curve: cheap animals get high weight, expensive ones get very low
		local weight = MAX_WEIGHT * (1 - normalizedPrice) ^ 2 + MIN_WEIGHT
		table.insert(REWARDS, {
			key = key,
			name = data.DisplayName or key,
			price = price,
			weight = weight,
		})
		TOTAL_WEIGHT = TOTAL_WEIGHT + weight
	end
end

-- Sort by weight descending for debugging
table.sort(REWARDS, function(a, b) return a.weight > b.weight end)

-- Pick a weighted random reward
local function pickReward()
	local roll = math.random() * TOTAL_WEIGHT
	local cumulative = 0
	for _, reward in ipairs(REWARDS) do
		cumulative = cumulative + reward.weight
		if roll <= cumulative then
			return reward.key
		end
	end
	return REWARDS[#REWARDS].key
end

-- Format seconds into human-readable time
local function formatTime(seconds)
	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)
	local s = seconds % 60
	if h > 0 then
		return string.format("%dh %02dm %02ds", h, m, s)
	elseif m > 0 then
		return string.format("%dm %02ds", m, s)
	else
		return string.format("%ds", s)
	end
end

-- Save original Motor6D C0 values for wheels and lever
local wheelJoints = {}
local leverJoints = {}

if wheels then
	local rootPart = wheels:FindFirstChild("RootPart")
	if rootPart then
		for i = 1, 3 do
			local joint = rootPart:FindFirstChild("Rueda " .. i)
			if joint and joint:IsA("Motor6D") then
				wheelJoints[i] = {
					joint = joint,
					originalC0 = joint.C0
				}
			end
		end
	end
end

if lever then
	local rootPart = lever:FindFirstChild("Rootpart lever")
	if rootPart then
		for _, child in ipairs(rootPart:GetChildren()) do
			if child:IsA("Motor6D") then
				leverJoints[child.Name] = {
					joint = child,
					originalC0 = child.C0
				}
			end
		end
	end
end

-- Play the spin animation using Motor6D C0 tweening
local function playSpinAnimation()
	task.spawn(function()
		-- Animate lever (pull down then release) - all joints in parallel
		for _, jointData in pairs(leverJoints) do
			task.spawn(function()
				local joint = jointData.joint
				local originalC0 = jointData.originalC0

				-- Pull lever down (rotate around X)
				local pulledC0 = originalC0 * CFrame.Angles(math.rad(30), 0, 0)
				local tweenDown = TweenService:Create(joint, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
					C0 = pulledC0
				})
				tweenDown:Play()
				tweenDown.Completed:Wait()

				-- Return lever up
				task.wait(0.5)
				local tweenUp = TweenService:Create(joint, TweenInfo.new(0.4, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
					C0 = originalC0
				})
				tweenUp:Play()
			end)
		end

		-- Small delay before wheels start spinning
		task.wait(0.3)

		-- Spin the 3 wheels with staggered stops
		for i = 1, 3 do
			task.spawn(function()
				local jointData = wheelJoints[i]
				if not jointData then return end

				local joint = jointData.joint
				local originalC0 = jointData.originalC0

				-- Spin multiple full rotations plus a random offset
				local spinDuration = 2 + i * 0.7 -- each wheel stops later
				local totalSpins = 6 + i * 2 -- more spins for later wheels
				local spinAngle = math.rad(360 * totalSpins + math.random(0, 360))

				-- The wheel cylinder spins around its length axis (Y in child local space)
				local spunC0 = originalC0 * CFrame.Angles(0, spinAngle, 0)

				local spinTween = TweenService:Create(joint, TweenInfo.new(spinDuration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
					C0 = spunC0
				})
				spinTween:Play()
				spinTween.Completed:Wait()

				-- After spin completes, smoothly return to original position
				task.wait(0.5)
				local returnTween = TweenService:Create(joint, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
					C0 = originalC0
				})
				returnTween:Play()
			end)
		end
	end)
end

-- Handle spin button click
spinButton.Triggered:Connect(function(player)
	local playerChannel = Synchronizer:Get(player)
	if not playerChannel then return end

	-- Cooldown check
	local lastSpin = playerChannel:Get("JungleMachineCooldown") or 0
	local timeLeft = math.max(0, COOLDOWN - (os.time() - lastSpin))

	if timeLeft > 0 then
		NotificationService.Error(player, string.format(
			"You can spin again in %s", formatTime(timeLeft)
		))
		return
	end

	-- Set cooldown
	playerChannel:Set("JungleMachineCooldown", os.time())

	-- Play the spin animation
	playSpinAnimation()

	-- Pick the reward
	local rewardKey = pickReward()
	local rewardName = rewardKey
	for _, r in ipairs(REWARDS) do
		if r.key == rewardKey then
			rewardName = r.name
			break
		end
	end

	-- Delay for the animation to play before giving the reward
	task.delay(3.5, function()
		local success, err = pcall(function()
			AnimalService.spawnAnimalInBase(player, rewardKey, nil, nil)
		end)

		if success then
			NotificationService.Success(player, string.format(
				"You received a %s!", rewardName
			))
		else
			warn("[JungleMachine] Error spawning animal: " .. tostring(err))
			-- Refund cooldown on failure
			playerChannel:Set("JungleMachineCooldown", lastSpin)
		end
	end)
end)

print("[JungleMachine] Ready!")