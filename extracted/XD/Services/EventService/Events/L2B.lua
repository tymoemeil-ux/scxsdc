local L2B = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")

local Net = require(ReplicatedStorage.Packages.Net)

local Shoot = Net:RemoteEvent("EventService/L2B/Shoot")
local isActive = false
local targeted = {}
local shootTask = {}

function has(animal)
	if not animal or not animal.Parent then return false end
	local traitsJson = animal:GetAttribute("Traits")
	if not traitsJson then return false end
	local success, decoded = pcall(function()
		return HttpService:JSONDecode(traitsJson)
	end)
	if not success or type(decoded) ~= "table" then return false end
	for _, trait in ipairs(decoded) do
		if trait == "L2B" then return true end
	end
	return false
end

function apply(animal)
	if not animal or not animal.Parent then
		return
	end

	local traitsJson = animal:GetAttribute("Traits")
	local traits = {}

	if traitsJson then
		local success, decoded = pcall(function()
			return HttpService:JSONDecode(traitsJson)
		end)
		if success and type(decoded) == "table" then
			traits = decoded
		end
	end

	for _, trait in ipairs(traits) do
		if trait == "L2B" then
			return
		end
	end

	table.insert(traits, "L2B")
	local encoded = HttpService:JSONEncode(traits)
	animal:SetAttribute("Traits", encoded)
end

function pick()
	local roadAnimals = CollectionService:GetTagged("Animal")
	local movingAnimalsFolder = workspace:FindFirstChild("MovingAnimals")
	if not movingAnimalsFolder then
		return nil
	end

	local currentTime = workspace:GetServerTimeNow()
	for animalName, lastTime in pairs(targeted) do
		if (currentTime - lastTime) > 10 then
			targeted[animalName] = nil
		end
	end

	local candidates = {}
	for _, animal in ipairs(roadAnimals) do
		if animal.Parent == movingAnimalsFolder and animal.PrimaryPart then
			if not targeted[animal.Name] and not has(animal) then
				table.insert(candidates, animal)
			end
		end
	end

	if #candidates == 0 then
		return nil
	end

	return candidates[math.random(1,#candidates)]
end

function hit(player, rigIndex, animalName, hitTime)
	if not isActive then
		return
	end
	local movingAnimalsFolder = workspace:FindFirstChild("MovingAnimals")
	if not movingAnimalsFolder then
		return
	end

	local targetAnimal = movingAnimalsFolder:FindFirstChild(animalName)

	if targetAnimal then
		apply(targetAnimal)
	end
end

function handle()
	Shoot.OnServerEvent:Connect(function(plr, ind, brainrotName, hTime)
		hit(plr, ind, brainrotName, hTime)
	end)
end

handle()

function event()
	if next(shootTask) ~= nil then
		task.cancel(shootTask)
	end

	shootTask = task.spawn(function()
		while isActive do
			local waitTime = math.random(1.5, 5)
			task.wait(waitTime)

			local targetAnimal = pick()
			if targetAnimal then
				local rigIndex = math.random(1,3)
				local currentTime = workspace:GetServerTimeNow()
				Shoot:FireAllClients(rigIndex, targetAnimal.Name, currentTime + 3)
				targeted[targetAnimal.Name] = currentTime
			end
		end
	end)
end

function L2B.OnStart()
	if isActive then return end
	
	isActive = true
	ReplicatedStorage:SetAttribute("L2BEvent", true)
	event()
end

function L2B.OnStop()
	if not isActive then
		return
	end
	isActive = false
	ReplicatedStorage:SetAttribute("L2BEvent", false)

	if shootTask then
		task.cancel(shootTask)
		shootTask = nil
	end
end

return L2B