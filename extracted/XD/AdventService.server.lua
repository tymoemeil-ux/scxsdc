local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Net = require(ReplicatedStorage.Packages.Net)
local Synchronizer = require(ReplicatedStorage.Packages.Synchronizer)
local AdventShared = require(ReplicatedStorage.Shared.AdventCalendar)

local ClaimRewardFn = Net:RemoteFunction("AdventService/ClaimReward")
local RecoverEvent = Net:RemoteEvent("AdventService/Recover")
local NotifyEvent = Net:RemoteEvent("NotificationService/Notify")

local AnimalService = require(ServerScriptService.Services.AnimalService)
local LuckService = require(ServerScriptService.Services.LuckService)

local MAX_RECOVERS = math.huge

local function getChannel(player)
	local channel
	repeat
		channel = Synchronizer:Get(player)
		if channel then break end
		task.wait()
	until channel
	return channel
end

local function ensureAdvent(channel)
	local advent = channel:Get("AdventCalendar") or {}

	-- Сброс старых сохранений для нового летнего пасса
	if not advent.SummerPassReset31May then
		advent.CalendarRewards = {}
		advent.StreakRewards = {}
		advent.LastLoginDay = 0
		advent.Recovers = 0
		advent.SummerPassReset31May = true
	end

	advent.CalendarRewards = advent.CalendarRewards or {}
	advent.StreakRewards = advent.StreakRewards or {}
	advent.LastLoginDay = advent.LastLoginDay or 0
	advent.Recovers = advent.Recovers or 0

	channel:Set("AdventCalendar", advent)
	return advent
end

local function giveReward(player: Player, rewardDef: any)
	if not rewardDef then return end

	NotifyEvent:FireClient(player, "", 5, "Sounds.Sfx.AdventSuccess")

	if rewardDef.type == "brainrot" then
		if rewardDef.name == "Admin Lucky Block" 
			or rewardDef.name == "Los Lucky Blocks" 
			or rewardDef.name == "Bombardiro Vaccariro" 
			or rewardDef.name == "Lemonita Splashita" 
			or rewardDef.name == "Secret Lucky Block" 
			or rewardDef.name == "Ombrello Topolino" then

			local quantity = rewardDef.quantity or 1
			for i = 1, quantity do
				AnimalService.spawnAnimalInBase(player, rewardDef.name, nil, nil)
			end
		end

	elseif rewardDef.type == "luck" then
		local multiplier = rewardDef.multiplier == "4x" and 2 or 1
		local endTime = LuckService:GetEndTime()

		if endTime ~= 0 then
			endTime += 900
		else
			endTime = workspace:GetServerTimeNow() + 900
		end

		LuckService:StartLuck(multiplier, endTime)
		NotifyEvent:FireClient(player, string.format("You got a %s Luck Boost!", rewardDef.multiplier), 5, "Sounds.Sfx.AdventSuccess")

	elseif rewardDef.type == "mystery" then
		local possibleRewards = {
			{ type = "brainrot", name = "Admin Lucky Block" },
			{ type = "brainrot", name = "Secret Lucky Block" },
			{ type = "brainrot", name = "Ombrello Topolino" },
			{ type = "luck", multiplier = "2x" },
			{ type = "luck", multiplier = "4x" }
		}
		local randomReward = possibleRewards[math.random(1, #possibleRewards)]
		giveReward(player, randomReward)
	end
end

local function refreshAvailability(channel)
	local advent = ensureAdvent(channel)
	local calendar = advent.CalendarRewards
	local streakTable = advent.StreakRewards
	local now = workspace:GetServerTimeNow()
	local currentDay = AdventShared.getCurrentDay(now)

	for i = 1, currentDay do
		local k = tostring(i)
		if calendar[k] == nil then
			local dayStartTimestamp = (AdventShared.timeToReward(i) or 0)
			if now - dayStartTimestamp < 172800 then
				calendar[k] = "Available"
			end
		end
	end

	if (advent.LastLoginDay or 0) < currentDay then
		if calendar[tostring(currentDay)] ~= "Claimed" then
			calendar[tostring(currentDay)] = calendar[tostring(currentDay)] or "Available"
		end
		advent.LastLoginDay = currentDay
	end

	local streakCount = AdventShared.getStreak(calendar, advent.LastLoginDay)
	for days, _ in pairs(AdventShared.Rewards.Streak or {}) do
		local key = tostring(days)
		if streakCount >= days and streakTable[key] ~= "Claimed" then
			streakTable[key] = streakTable[key] or "Available"
		end
	end

	channel:Set("AdventCalendar", advent)
end

Players.PlayerAdded:Connect(function(player)
	task.wait(0.05)
	local channel = getChannel(player)
	local advent = ensureAdvent(channel)
	refreshAvailability(channel)
end)

Players.PlayerRemoving:Connect(function(player)
end)

ClaimRewardFn.OnServerInvoke = function(player: Player, rewardType: string, index)
	if not player or not rewardType or not index then
		return { ok = false, message = "Bad args" }
	end

	local channel = getChannel(player)
	local advent = ensureAdvent(channel)
	local calendar = advent.CalendarRewards
	local streakTable = advent.StreakRewards
	local currentDay = AdventShared.getCurrentDay()

	if rewardType == "Calendar" then
		local day = tonumber(index)
		if not day or day < 1 or day > AdventShared.TotalDays then
			return { ok = false, message = "Invalid day" }
		end

		local key = tostring(day)
		local status = calendar[key]

		if status == "Claimed" then
			return { ok = false, message = "Already claimed" }
		end

		if status ~= "Available" then
			local now = workspace:GetServerTimeNow()
			local dayStartTimestamp = (AdventShared.timeToReward(day) or 0)
			if now - dayStartTimestamp < 172800 then
				status = "Available"
				calendar[key] = "Available"
			else
				return { ok = false, message = "Not available to claim" }
			end
		end

		calendar[key] = "Claimed"
		advent.LastLoginDay = math.max(advent.LastLoginDay or 0, day)

		local streakCount = AdventShared.getStreak(calendar, advent.LastLoginDay)
		for days, _ in pairs(AdventShared.Rewards.Streak or {}) do
			local sk = tostring(days)
			if streakCount >= days and streakTable[sk] ~= "Claimed" then
				streakTable[sk] = streakTable[sk] or "Available"
			end
		end

		channel:Set("AdventCalendar", advent)

		local rewardDef = AdventShared.getCalendarReward(day)
		if rewardDef then
			giveReward(player, rewardDef)
		end

		return { ok = true }
	end

	if rewardType == "Streak" then
		local days = tonumber(index)
		if not days or AdventShared.Rewards.Streak[days] == nil then
			return { ok = false, message = "Invalid streak" }
		end

		local sk = tostring(days)
		local status = streakTable[sk]

		if status ~= "Available" then
			return { ok = false, message = "Streak not available" }
		end

		streakTable[sk] = "Claimed"
		channel:Set("AdventCalendar", advent)

		local rewardDef = AdventShared.getStreakReward(days)
		if rewardDef then
			giveReward(player, rewardDef)
		end

		return { ok = true }
	end

	return { ok = false, message = "Unknown reward type" }
end

RecoverEvent.OnServerEvent:Connect(function(player: Player, ...)
	local channel = getChannel(player)
	local advent = ensureAdvent(channel)
	local calendar = advent.CalendarRewards
	local lastLoginDay = advent.LastLoginDay or 0
	local recovers = advent.Recovers or 0

	local lastFailed = AdventShared.getLastFailedDay(calendar, lastLoginDay)
	if not lastFailed then
		return
	end

	if lastFailed >= AdventShared.getCurrentDay() then
		return
	end

	if recovers >= MAX_RECOVERS then
		return
	end

	calendar[tostring(lastFailed)] = "Available"
	advent.Recovers = recovers + 1

	channel:Set("AdventCalendar", advent)
end)