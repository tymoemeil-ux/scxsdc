local frenchtacos = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local TweenService= game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Net = require(Packages.Net)
local Synchronizer = require(Packages.Synchronizer)

local Animals = require(ReplicatedStorage.Datas.Animals)

local Focus = Net:RemoteEvent("EventService/frenchtacos/Focus")
local Burst = Net:RemoteEvent("EventService/frenchtacos/Burst")

local eventStartTime
local isActive
local btask = {}
local wanderHitbox
local activefrenchtacosHitboxes = {}
local recentlyTargeted = {}

function HasfrenchtacosTrait(animalTemplate)
	if not animalTemplate or not animalTemplate.Parent then
		return false
	end

	local currentTraitsJson = animalTemplate:GetAttribute("Traits")
	local currentTraits = {}
	if currentTraitsJson then
		local success, decoded = pcall(function()
			return HttpService:JSONDecode(currentTraitsJson)
		end)
		if success and type(decoded) == "table" then
			currentTraits = decoded
		end
	end

	for _, trait in ipairs(currentTraits) do
		if trait == "frenchtacos" then
			return true
		end
	end

	return false
end

function pickTargetAnimal()
	local roadAnimals = CollectionService:GetTagged("Animal")
	local movingAnimalsFolder = workspace:FindFirstChild("MovingAnimals")
	local currentTime = workspace:GetServerTimeNow()

	for animalId, lastTime in pairs(recentlyTargeted) do
		if (currentTime - lastTime) > 20 then
			recentlyTargeted[animalId] = nil
		end
	end

	local candidates = {}
	for _, animal in ipairs(roadAnimals) do
		if animal.Parent == movingAnimalsFolder and animal.PrimaryPart then
			local animalId = animal.Name
			if not recentlyTargeted[animalId] and 
				not HasfrenchtacosTrait(animal) and 
				not activefrenchtacosHitboxes[animalId] then
				table.insert(candidates, animal)
			end
		end
	end

	if #candidates == 0 then return nil end
	return candidates[math.random(1, #candidates)]
end

function event()
	if next(btask) ~= nil then
		task.cancel(btask)
	end

	btask = task.spawn(function()
		task.wait(5)

		local hitbox = makeHitbox()
		if not hitbox then return end

		local wanderZone = workspace.Events.frenchtacos:FindFirstChild("MapFloor")
		if not wanderZone then return end

		local fixedY = wanderZone.Position.Y + wanderZone.Size.Y / 2 + hitbox.Size.Y / 2
		local halfX = wanderZone.Size.X / 2
		local halfZ = wanderZone.Size.Z / 2
		local speed = 25

		local function pickRandomPosition()
			return Vector3.new(
				wanderZone.Position.X + math.random(-halfX*1000, halfX*1000)/1000,
				fixedY,
				wanderZone.Position.Z + math.random(-halfZ*1000, halfZ*1000)/1000
			)
		end

		local state = "wandering"
		local targetPos = pickRandomPosition()
		local currentAnimal = nil

		local burstTimer = 0
		local burstAnimal = nil

		while isActive do
			local dt = task.wait()

			if state == "wandering" then
				local direction = targetPos - hitbox.Position
				local distance = direction.Magnitude

				if distance < 0.5 then
					targetPos = pickRandomPosition()
				else
					hitbox.CFrame = CFrame.new(hitbox.Position + direction.Unit * math.min(speed * dt, distance))
				end

				if math.random() < dt/5 then
					local movingAnimals = workspace:FindFirstChild("MovingAnimals")
					if movingAnimals then
						local animals = movingAnimals:GetChildren()
						if #animals > 0 then
							currentAnimal = pickTargetAnimal()
							if currentAnimal.PrimaryPart then
								state = "chasing"
							end
						end
					end
				end

			elseif state == "chasing" and currentAnimal and currentAnimal.PrimaryPart and currentAnimal.Parent then
				local direction = currentAnimal.PrimaryPart.Position - hitbox.Position
				hitbox.CFrame = CFrame.new(hitbox.Position + direction.Unit * math.min(speed * dt, direction.Magnitude))

				if direction.Magnitude < 1 then
					burstAnimal = currentAnimal
					hitbox:SetAttribute("Focused", workspace:GetServerTimeNow() + 1)
					Focus:FireAllClients(burstAnimal.Name)
					burstTimer = 3
					state = "bursting"
					currentAnimal = nil
				end

			elseif state == "bursting" then
				burstTimer = burstTimer - dt
				if burstTimer <= 0 then
					if burstAnimal and burstAnimal.Parent then
						frenchtacosTrait(burstAnimal)
						Burst:FireAllClients(burstAnimal.Name)
						task.wait(1.5)
						local cf = hitbox.CFrame
						hitbox:Destroy()
						hitbox = makeHitbox(CFrame.new(cf.X, cf.Y, cf.Z + 5))
					end
					burstAnimal = nil
					state = nil
					targetPos = pickRandomPosition()
				end
			else
				currentAnimal = nil
				state = "wandering"
				targetPos = pickRandomPosition()
			end
		end
	end)
end

function removefrenchtacosHitbox(animalId)
	local hitboxPart = activefrenchtacosHitboxes[animalId]
	if hitboxPart then
		hitboxPart:Destroy()
		activefrenchtacosHitboxes[animalId] = nil
	end
end

function frenchtacosTrait(animalTemplate)
	if not animalTemplate or not animalTemplate.Parent then
		return
	end

	local currentTraitsJson = animalTemplate:GetAttribute("Traits")
	local currentTraits = {}
	if currentTraitsJson then
		local success, decoded = pcall(function()
			return HttpService:JSONDecode(currentTraitsJson)
		end)
		if success and type(decoded) == "table" then
			currentTraits = decoded
		end
	end

	for _, trait in ipairs(currentTraits) do
		if trait == "frenchtacos" then
			return
		end
	end

	table.insert(currentTraits, "frenchtacos")
	animalTemplate:SetAttribute("Traits", HttpService:JSONEncode(currentTraits))
end

function makeHitbox(cframe)
	if wanderHitbox and wanderHitbox.Parent then
		return wanderHitbox
	end

	local wanderZone = workspace.Map.Ground
	if not wanderZone then return end

	wanderHitbox = Instance.new("Part")
	wanderHitbox.Name = "frenchtacosHitbox_Wander"
	wanderHitbox.Size = Vector3.new(8,12,8)
	wanderHitbox.Transparency = 1
	wanderHitbox.Anchored = true
	wanderHitbox.CanCollide = false
	wanderHitbox.Parent = workspace.Events.frenchtacos
	wanderHitbox.CFrame = cframe or CFrame.new(-409.132, -8, 61.17)
	wanderHitbox.Parent = workspace.Events.frenchtacos
	CollectionService:AddTag(wanderHitbox, "frenchtacosHitbox")

	return wanderHitbox
end

function frenchtacos.OnStart()
	if isActive then return end
	isActive = true
	ReplicatedStorage:SetAttribute("frenchtacosEvent", true)
	eventStartTime = workspace:GetServerTimeNow()

	event()
end

function frenchtacos.OnStop()
	if not isActive then return end

	isActive = false
	ReplicatedStorage:SetAttribute("frenchtacosEvent", false)

	if btask then
		task.cancel(btask)
		btask = nil
	end
end

return frenchtacos