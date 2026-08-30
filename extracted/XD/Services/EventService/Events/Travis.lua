local Travis = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")

local Net = require(ReplicatedStorage.Packages.Net)
local TravisSync = Net:RemoteEvent("EventService/Travis/Sync")
local TravisVFX = Net:RemoteEvent("EventService/Travis/VFX")

local isActive = false
local mainTask = nil
local syncTask = nil
local targeted = {}

-- =========================
-- TRAIT HELPERS
-- =========================

local function decodeTraits(json)
	if not json then return {} end
	local s, data = pcall(HttpService.JSONDecode, HttpService, json)
	if s and typeof(data) == "table" then
		return data
	end
	return {}
end

local function encodeTraits(tbl)
	local s, result = pcall(HttpService.JSONEncode, HttpService, tbl)
	if s and typeof(result) == "string" then
		return result
	end
	return "[]"
end

local function hasTrait(traits, traitName)
	for _, t in traits do
		if t == traitName then return true end
	end
	return false
end

local function addTraitIfMissing(animal, traitName)
	local traits = decodeTraits(animal:GetAttribute("Traits"))
	if not hasTrait(traits, traitName) then
		table.insert(traits, traitName)
		animal:SetAttribute("Traits", encodeTraits(traits))
	end
end

-- Model is stored inside the client script and cloned to workspace by the client.
-- Server does NOT access the model directly.

-- =========================
-- ANIMATION SYNC
-- =========================
-- The Travis model is client-side only (cloned from script children).
-- Server just sends sync events so clients know when to play/re-sync animations.

local function startAnimationSync()
	syncTask = task.spawn(function()
		-- Tell clients to start playing the animation
		TravisSync:FireAllClients({
			action = "PlayAnimation",
			timestamp = workspace:GetServerTimeNow(),
		})

		-- Periodically sync to keep clients in sync
		while isActive do
			task.wait(5)
			if not isActive then break end

			TravisSync:FireAllClients({
				action = "SyncAnimation",
				timestamp = workspace:GetServerTimeNow(),
			})
		end
	end)
end

-- =========================
-- ANIMAL TRAIT LOOP
-- =========================

local function startAnimalTraitLoop()
	mainTask = task.spawn(function()
		task.wait(10) -- Initial delay

		while isActive do
			task.wait(math.random(10, 20))
			if not isActive then break end

			local movingAnimalsFolder = workspace:FindFirstChild("MovingAnimals")
			if not movingAnimalsFolder then continue end

			local candidates = {}
			local now = workspace:GetServerTimeNow()

			-- Clean old targets
			for name, last in targeted do
				if now - last > 30 then
					targeted[name] = nil
				end
			end

			for _, animal in CollectionService:GetTagged("Animal") do
				if animal.Parent == movingAnimalsFolder
					and animal.PrimaryPart
					and not targeted[animal.Name] then
					local traits = decodeTraits(animal:GetAttribute("Traits"))
					if not hasTrait(traits, "Travis") then
						table.insert(candidates, animal)
					end
				end
			end

			if #candidates > 0 then
				local selected = candidates[math.random(1, #candidates)]
				targeted[selected.Name] = now

				-- Apply trait
				addTraitIfMissing(selected, "Travis")

				-- Notify clients for VFX
				TravisVFX:FireAllClients({
					action = "ApplyTravisEffect",
					animalName = selected.Name,
					timestamp = now,
				})
			end
		end
	end)
end

-- =========================
-- API
-- =========================

function Travis.OnStart()
	if isActive then return end

	isActive = true
	ReplicatedStorage:SetAttribute("TravisEvent", true)

	-- Play the Travis Scott music
	local travisSound = workspace.Sounds:FindFirstChild("TravisScott")
	if travisSound then
		travisSound.Playing = true
	end

	-- VFX and model visibility are handled entirely by the client
	startAnimationSync()
	startAnimalTraitLoop()

	-- Initial sync to all clients
	TravisSync:FireAllClients({
		action = "EventStart",
		timestamp = workspace:GetServerTimeNow(),
	})
end

function Travis.OnStop()
	if not isActive then return end

	isActive = false
	ReplicatedStorage:SetAttribute("TravisEvent", false)

	-- Stop the music
	local travisSound = workspace.Sounds:FindFirstChild("TravisScott")
	if travisSound then
		travisSound.Playing = false
		travisSound.TimePosition = 0
	end

	if mainTask then
		task.cancel(mainTask)
		mainTask = nil
	end

	if syncTask then
		task.cancel(syncTask)
		syncTask = nil
	end

	targeted = {}

	-- Notify clients
	TravisSync:FireAllClients({
		action = "EventStop",
		timestamp = workspace:GetServerTimeNow(),
	})
end

function Travis.IsRunning()
	return isActive
end

return Travis