--Made By Willy
--https://discord.gg/FqM97hFX3K
--https://discord.gg/FqM97hFX3K
--https://discord.gg/FqM97hFX3K
--https://discord.gg/FqM97hFX3K
--https://discord.gg/FqM97hFX3K
local LaserCity = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Packages.Net)
local Burst = Net:RemoteEvent("EventService/Laser City/Burst")

local isActive = false
local laserTask: thread?
local activeHitboxes = {}
local traitCooldowns = {}

local TRAIT_NAME = "Aura Shades"
local TRAIT_COOLDOWN = 30
local TRAIT_APPLY_RADIUS = 8
local BEAM_SPEED = 35
local MIN_BEAMS = 1
local MAX_BEAMS = 1
local MOVEMENT_THRESHOLD = 1


local MapFloor = workspace.Events.Brazil.MapFloor

local function decodeTraits(data: string?): { any }
	if not data then return {} end
	local ok, result = pcall(function()
		return HttpService:JSONDecode(data)
	end)
	return ok and type(result) == "table" and result or {}
end

local function encodeTraits(traits: { any }): string
	return HttpService:JSONEncode(traits)
end

local function hasTrait(traits: { any }, name: string): boolean
	for _, v in ipairs(traits) do
		if v == name then
			return true
		end
	end
	return false
end
--https://discord.gg/FqM97hFX3K
local function addTrait(animal: Model, name: string, pos: Vector3)
	if not animal.PrimaryPart then return end
	if (animal.PrimaryPart.Position - pos).Magnitude > TRAIT_APPLY_RADIUS then return end

	local animalId = animal.Name
	local currentTime = workspace:GetServerTimeNow()
	if traitCooldowns[animalId] and (currentTime - traitCooldowns[animalId]) < TRAIT_COOLDOWN then
		return
	end

	local traits = decodeTraits(animal:GetAttribute("Traits"))
	if hasTrait(traits, name) then return end

	table.insert(traits, name)
	animal:SetAttribute("Traits", encodeTraits(traits))

	traitCooldowns[animalId] = currentTime
	--https://discord.gg/FqM97hFX3K
	
	Burst:FireAllClients(animalId)
end

local function getRandomPosition(): Vector3
	local floor = MapFloor
	local s, p = floor.Size, floor.Position
	return Vector3.new(
		p.X + math.random(-s.X / 2, s.X / 2),
		p.Y + s.Y / 2,
		p.Z + math.random(-s.Z / 2, s.Z / 2)
	)
end
--https://discord.gg/FqM97hFX3K
local function isHitboxMoving(hitbox: BasePart): boolean
	local last = hitbox:GetAttribute("LastPosition")
	if not last then return false end
	return (hitbox.Position - last).Magnitude > MOVEMENT_THRESHOLD
end

local function createHitbox(): BasePart
	local hitbox = Instance.new("Part")
	hitbox.Name = "LaserCityHitbox"
	hitbox.Size = Vector3.new(30, 30, 30)
	hitbox.Shape = Enum.PartType.Ball
	hitbox.Transparency = 1
	hitbox.Anchored = true
	hitbox.CanCollide = false
	hitbox.CanQuery = false
	hitbox.CanTouch = false
	hitbox.Material = Enum.Material.Plastic
	hitbox.Color = Color3.fromRGB(255, 0, 0)
	--https://discord.gg/FqM97hFX3K
	local startPos = getRandomPosition()
	hitbox.CFrame = CFrame.new(startPos)
	hitbox:SetAttribute("LastPosition", startPos)

	CollectionService:AddTag(hitbox, "LaserCityImpact")
	hitbox.Parent = workspace
	--https://discord.gg/FqM97hFX3K
	return hitbox
end

local function tweenToTarget(hitbox: BasePart, target: Vector3)
	local distance = (hitbox.Position - target).Magnitude
	local duration = distance / BEAM_SPEED
	local tween = TweenService:Create(
		hitbox,--https://discord.gg/FqM97hFX3K
		TweenInfo.new(duration, Enum.EasingStyle.Linear),
		{ Position = target }
	)
	tween:Play()--https://discord.gg/FqM97hFX3K
	return duration
end--https://discord.gg/FqM97hFX3K

local function moveBeam(hitbox: BasePart)
	task.spawn(function()
		while isActive and hitbox.Parent do
			local target = getRandomPosition()
			local duration = tweenToTarget(hitbox, target)
			--https://discord.gg/FqM97hFX3K
			local step = 0.1
			local loops = math.ceil(duration / step)

			for _ = 1, loops do
				if not isActive or not hitbox.Parent then break end

				local pos = hitbox.Position
				--https://discord.gg/FqM97hFX3K
				
				for _, animal in ipairs(CollectionService:GetTagged("Animal")) do
					addTrait(animal, TRAIT_NAME, pos)
				end

				hitbox:SetAttribute("LastPosition", pos)
				--https://discord.gg/FqM97hFX3K
				task.wait(step)
			end
		end

		if hitbox and hitbox.Parent then
			hitbox.Parent = nil
		end
	end)
end

local function cleanup()
	for _, h in ipairs(CollectionService:GetTagged("LaserCityImpact")) do
		if h.Name == "LaserCityHitbox" then
			CollectionService:RemoveTag(h, "LaserCityImpact")
			h.Parent = nil
		end
	end
	--https://discord.gg/FqM97hFX3K
	activeHitboxes = {}
	traitCooldowns = {}
end

function LaserCity.OnStart()
	if isActive then return end
	isActive = true
	--https://discord.gg/FqM97hFX3K
	ReplicatedStorage:SetAttribute("LaserCityEvent", true)
	traitCooldowns = {}

	local beamCount = math.random(MIN_BEAMS, MAX_BEAMS)
	--https://discord.gg/FqM97hFX3K
	laserTask = task.spawn(function()
		for _ = 1, beamCount do
			if not isActive then break end
			local hitbox = createHitbox()
			table.insert(activeHitboxes, hitbox)
			moveBeam(hitbox)
			task.wait(math.random(1, 3))
		end
	end)
end
--https://discord.gg/FqM97hFX3K
function LaserCity.OnStop()
	if not isActive then return end
	isActive = false

	ReplicatedStorage:SetAttribute("LaserCityEvent", false)

	if laserTask then
		task.cancel(laserTask)
		laserTask = nil
	end

	cleanup()
end

return LaserCity

--https://discord.gg/FqM97hFX3K
--https://discord.gg/FqM97hFX3K