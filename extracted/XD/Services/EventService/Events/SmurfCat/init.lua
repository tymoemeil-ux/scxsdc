-- 📍 À placer dans : ServerScriptService.Services.EventService.Events
-- 📍 Nom du script : "SmurfCat"
-- 📍 Type : ModuleScript
-- 📍 Mets le modèle "The Smurf Cat" directement à l'intérieur de ce script

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService       = game:GetService("HttpService")

local Net      = require(ReplicatedStorage.Packages.Net)
local HitEvent = Net:RemoteEvent("EventService/SmurfCat/Hit")

local TRAIT_NAME        = "SmurfCat"
local Cat_COUNT    = math.random(7, 9)
local MOVE_SPEED        = 16
local IDLE_WAIT_MIN     = 3
local IDLE_WAIT_MAX     = 6
local DETECT_RADIUS     = 5
local MUTATION_CHANCE   = 30
local MUTATION_COOLDOWN = 8

local module = {}

local horsemen        = {}
local recentlyHit     = {}
local CatThreads = {}

-- ============================================================
-- Récupère la part principale d'un animal
-- ============================================================
local function getAnimalPart(animal)
	return animal:FindFirstChild("RootPart", true)
		or animal:FindFirstChild("HumanoidRootPart", true)
		or animal:FindFirstChildWhichIsA("BasePart", true)
end

-- ============================================================
-- Vérifie si un animal a déjà le trait SmurfCat
-- ============================================================
local function hasSmurfCatTrait(animal)
	local currentTraits = animal:GetAttribute("Traits")
	if not currentTraits then return false end
	local success, decoded = pcall(HttpService.JSONDecode, HttpService, currentTraits)
	if not success or type(decoded) ~= "table" then return false end
	for _, trait in ipairs(decoded) do
		if trait == TRAIT_NAME then return true end
	end
	return false
end

-- ============================================================
-- Applique le trait SmurfCat à un animal
-- ============================================================
local function applySmurfCatTrait(animal)
	if hasSmurfCatTrait(animal) then return false end

	local currentTraits = animal:GetAttribute("Traits")
	local traitsTable   = {}

	if currentTraits then
		local success, decoded = pcall(HttpService.JSONDecode, HttpService, currentTraits)
		if success and type(decoded) == "table" then
			traitsTable = decoded
		end
	end

	table.insert(traitsTable, TRAIT_NAME)
	animal:SetAttribute("Traits", HttpService:JSONEncode(traitsTable))

	print("[SmurfCatEvent] ✅ Trait SmurfCat appliqué sur:", animal:GetAttribute("Index") or animal.Name)

	local part = getAnimalPart(animal)
	if part then
		HitEvent:FireAllClients(part.Position, true)
	end

	return true
end

-- ============================================================
-- Charge les animations Walk et Idle du The Smurf Cat
-- ============================================================
local function getAnimTracks(Cat)
	local animController = Cat:FindFirstChildOfClass("AnimationController")
	if not animController then return nil, nil end
	local animator = animController:FindFirstChildOfClass("Animator")
	if not animator then return nil, nil end

	local walkAnim = nil
	local idleAnim = nil

	-- Look for animations in ReplicatedStorage.Animations.Animals["The Smurf Cat"]
	local animationsFolder = ReplicatedStorage:FindFirstChild("Animations")
	if animationsFolder then
		local animalsFolder = animationsFolder:FindFirstChild("Animals")
		if animalsFolder then
			local CatAnimFolder = animalsFolder:FindFirstChild("The Smurf Cat")
			if CatAnimFolder then
				walkAnim = CatAnimFolder:FindFirstChild("Walk")
				idleAnim = CatAnimFolder:FindFirstChild("Idle")
			end
		end
	end

	-- Fallback: look for animations as children of the script
	if not walkAnim or not idleAnim then
		local scriptModel = script:FindFirstChild("The Smurf Cat")
		if scriptModel then
			if not walkAnim then
				walkAnim = scriptModel:FindFirstChild("Walk")
			end
			if not idleAnim then
				idleAnim = scriptModel:FindFirstChild("Idle")
			end
		end
	end

	if walkAnim and not walkAnim:IsA("Animation") then walkAnim = nil end
	if idleAnim and not idleAnim:IsA("Animation") then idleAnim = nil end

	local walkTrack = walkAnim and animator:LoadAnimation(walkAnim) or nil
	local idleTrack = idleAnim and animator:LoadAnimation(idleAnim) or nil

	if walkTrack then
		walkTrack.Looped   = true
		walkTrack.Priority = Enum.AnimationPriority.Movement
	end
	if idleTrack then
		idleTrack.Looped   = true
		idleTrack.Priority = Enum.AnimationPriority.Idle
		idleTrack:Play()
	end

	return walkTrack, idleTrack
end

-- ============================================================
-- Logique de déplacement d'un The Smurf Cat
-- ============================================================
local function setupCatWandering(Cat, wanderPoints)
	local walkTrack, idleTrack = getAnimTracks(Cat)
	local lastMutationTime = 0

	-- Attribut lu côté client pour le son de proximité
	Cat:SetAttribute("IsWalking", false)

	local thread = task.spawn(function()
		while Cat and Cat.Parent do

			-- Choisit un wander point aléatoire
			local targetPoint = wanderPoints[math.random(1, #wanderPoints)]
			local targetPos   = targetPoint.Position

			local currentPos = Cat:GetPivot().Position
			local distance   = (currentPos - targetPos).Magnitude

			if distance < 2 then
				task.wait(1)
				continue
			end

			local duration = distance / MOVE_SPEED

			-- Passe en mode marche
			if walkTrack then walkTrack:Play() end
			if idleTrack then idleTrack:Stop() end
			Cat:SetAttribute("IsWalking", true)

			local startPos  = Cat:GetPivot().Position
			local startTime = tick()
			local arrived   = false

			while not arrived do
				if not Cat or not Cat.Parent then break end

				local elapsed = tick() - startTime
				local alpha   = math.min(elapsed / duration, 1)
				local newPos  = startPos:Lerp(targetPos, alpha)

				local lookDir = Vector3.new(targetPos.X - newPos.X, 0, targetPos.Z - newPos.Z)
				local newCFrame
				if lookDir.Magnitude > 0.01 then
					newCFrame = CFrame.new(newPos, newPos + lookDir)
				else
					newCFrame = CFrame.new(newPos)
				end

				Cat:PivotTo(newCFrame)

				-- Détection en passant
				local now                   = tick()
				local timeSinceLastMutation = now - lastMutationTime

				if timeSinceLastMutation >= MUTATION_COOLDOWN then
					for _, animal in ipairs(CollectionService:GetTagged("Animal")) do
						if not animal.Parent then continue end
						if hasSmurfCatTrait(animal) then continue end
						if recentlyHit[animal] then continue end

						local animalPart = getAnimalPart(animal)
						if not animalPart then continue end

						local animalDist = (newPos - animalPart.Position).Magnitude
						if animalDist <= DETECT_RADIUS then
							recentlyHit[animal] = now

							if math.random(1, 100) <= MUTATION_CHANCE then
								print("[SmurfCatEvent] 🐴 Mutation réussie sur:", animal:GetAttribute("Index"))
								lastMutationTime = now
								applySmurfCatTrait(animal)
							else
								print("[SmurfCatEvent] 💨 Mutation échouée, Cat continue")
								local part = getAnimalPart(animal)
								if part then
									HitEvent:FireAllClients(part.Position, false)
								end
							end
						end
					end
				end

				-- Nettoie recentlyHit après 3 secondes
				for animal, hitTime in pairs(recentlyHit) do
					if now - hitTime > 3 then
						recentlyHit[animal] = nil
					end
				end

				if alpha >= 1 then arrived = true end
				task.wait()
			end

			-- Passe en mode idle
			if walkTrack then walkTrack:Stop() end
			if idleTrack then idleTrack:Play() end
			Cat:SetAttribute("IsWalking", false)

			task.wait(math.random(IDLE_WAIT_MIN, IDLE_WAIT_MAX))
		end
	end)

	CatThreads[Cat] = thread
end

-- ============================================================
-- Spawn un The Smurf Cat
-- FIX : wanderPoints passé correctement en paramètre
-- ============================================================
local function spawnCat(wanderPoint, horsemenFolder, wanderPoints)
	local model = script:FindFirstChild("The Smurf Cat")
	if not model then
		warn("[SmurfCatEvent] ❌ Modèle 'The Smurf Cat' introuvable dans le script !")
		return
	end

	local clone = model:Clone()
	clone.Parent = horsemenFolder

	for _, part in clone:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored   = true
			part.CanCollide = false
			part.CanQuery   = false
			part.CanTouch   = false
			part.Massless   = true
		end
	end

	clone:PivotTo(CFrame.new(wanderPoint.Position))

	CollectionService:AddTag(clone, "TheSmurfCat")
	table.insert(horsemen, clone)

	-- FIX : on passe bien wanderPoints (la variable locale de OnStart)
	setupCatWandering(clone, wanderPoints)
end

-- ============================================================
-- OnStart
-- ============================================================
function module.OnStart(eventData)
	ReplicatedStorage:SetAttribute("SmurfCatEvent", true)

	horsemen        = {}
	recentlyHit     = {}
	CatThreads = {}

	local eventsFolder = workspace:FindFirstChild("Events")
	if not eventsFolder then
		warn("[SmurfCatEvent] ❌ Dossier Events introuvable dans workspace")
		return
	end

	local eventFolder = eventsFolder:FindFirstChild("SmurfCat")
	if not eventFolder then
		warn("[SmurfCatEvent] ❌ Dossier 'SmurfCat' introuvable dans workspace.Events")
		return
	end

	local wanderPoints = {}
	for _, child in ipairs(eventFolder:GetChildren()) do
		if child:IsA("BasePart") then
			table.insert(wanderPoints, child)
		end
	end

	if #wanderPoints == 0 then
		warn("[SmurfCatEvent] ❌ Aucun wander point trouvé dans workspace.Events.SmurfCat")
		return
	end

	print("[SmurfCatEvent] ✅ Démarrage -", Cat_COUNT, "The Smurf Cat,", #wanderPoints, "wander points")

	local horsemenFolder  = Instance.new("Folder")
	horsemenFolder.Name   = "TheSmurfCat"
	horsemenFolder.Parent = workspace

	for i = 1, Cat_COUNT do
		local wanderPoint = wanderPoints[(i - 1) % #wanderPoints + 1]
		-- FIX : on passe wanderPoints correctement à spawnCat
		task.spawn(spawnCat, wanderPoint, horsemenFolder, wanderPoints)
		task.wait(0.05)
	end
end

-- ============================================================
-- OnStop
-- ============================================================
function module.OnStop()
	for _, thread in pairs(CatThreads) do
		pcall(task.cancel, thread)
	end
	CatThreads = {}

	for _, Cat in ipairs(horsemen) do
		if Cat and Cat.Parent then
			Cat:Destroy()
		end
	end
	horsemen    = {}
	recentlyHit = {}

	local horsemenFolder = workspace:FindFirstChild("TheSmurfCat")
	if horsemenFolder then
		horsemenFolder:Destroy()
	end

	ReplicatedStorage:SetAttribute("SmurfCatEvent", false)

	print("[SmurfCatEvent] ✅ Event arrêté")
end

return module