local Event50KVisits = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")

local Net = require(ReplicatedStorage.Packages.Net)
local CreateConfetti = Net:RemoteEvent("EventService/50K Visits/CreateConfetti")
local ExplodeTraitEffect = Net:RemoteEvent("EventService/50K Visits/ExplodeTraitEffect")

local isActive = false
local confettiTask = nil
local traitApplyTask = nil
local recentlyTargeted = {}

function Event50KVisits.OnStart()
	if isActive then
		return
	end

	isActive = true
	ReplicatedStorage:SetAttribute("50KVisitsEvent", true)

	if confettiTask then
		task.cancel(confettiTask)
	end

	if traitApplyTask then
		task.cancel(traitApplyTask)
	end

	-- Confetti loop: envoie des confettis aux clients régulièrement
	confettiTask = task.spawn(function()
		while isActive do
			local waitTime = math.random(3, 8) / 10
			task.wait(waitTime)

			if not isActive then
				break
			end

			local confettiData = {
				Position = Vector3.new(
					math.random(-200, 200),
					math.random(150, 250),
					math.random(-200, 200)
				),
				ConfettiType = math.random(1, 4),
				ColorIndex = math.random(1, 6),
			}

			CreateConfetti:FireAllClients(confettiData)
		end
	end)

	-- Trait apply loop: applique le trait "50K" aux animaux périodiquement
	traitApplyTask = task.spawn(function()
		while isActive do
			local waitTime = math.random(80, 150) / 10
			task.wait(waitTime)

			if not isActive then
				break
			end

			local roadAnimals = CollectionService:GetTagged("Animal")
			local currentTime = workspace:GetServerTimeNow()

			for animalName, lastTime in pairs(recentlyTargeted) do
				if (currentTime - lastTime) > 15 then
					recentlyTargeted[animalName] = nil
				end
			end

			local candidates = {}
			for _, animal in ipairs(roadAnimals) do
				if animal.PrimaryPart then
					local isRecentlyTargeted = recentlyTargeted[animal.Name] ~= nil
					local has50K = false

					local currentTraitsJson = animal:GetAttribute("Traits")
					if currentTraitsJson then
						local success, decoded = pcall(function()
							return HttpService:JSONDecode(currentTraitsJson)
						end)

						if success and type(decoded) == "table" then
							for _, trait in ipairs(decoded) do
								if trait == "50K" then
									has50K = true
									break
								end
							end
						end
					end

					if not isRecentlyTargeted and not has50K then
						table.insert(candidates, animal)
					end
				end
			end

			if #candidates > 0 then
				local selected = candidates[math.random(1, #candidates)]
				local now = workspace:GetServerTimeNow()

				ExplodeTraitEffect:FireAllClients(selected.Name)

				recentlyTargeted[selected.Name] = now

				task.delay(0.5, function()
					local currentTraitsJson = selected:GetAttribute("Traits")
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
						if trait == "50K" then
							return
						end
					end

					table.insert(currentTraits, "50K")
					selected:SetAttribute("Traits", HttpService:JSONEncode(currentTraits))
				end)
			end
		end
	end)
end

function Event50KVisits.OnStop()
	if not isActive then
		return
	end

	isActive = false
	ReplicatedStorage:SetAttribute("50KVisitsEvent", false)

	if confettiTask then
		task.cancel(confettiTask)
		confettiTask = nil
	end

	if traitApplyTask then
		task.cancel(traitApplyTask)
		traitApplyTask = nil
	end

	table.clear(recentlyTargeted)
end

return Event50KVisits