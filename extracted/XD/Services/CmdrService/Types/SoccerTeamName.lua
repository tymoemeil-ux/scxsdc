local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local LiveSoccerTeams = require(ReplicatedStorage.Shared.ConchTypes.LiveSoccerTeams)

return function(registry)
	local soccerTeamType = {
		Transform = function(text)
			local matching = {}
			local lowerText = text:lower()
			local seen = {}

			for _, teamName in ipairs(LiveSoccerTeams) do
				if teamName:lower():find(lowerText, 1, true) then
					table.insert(matching, teamName)
					seen[teamName:lower()] = true
				end
			end

			local success, LiveSoccerEventService = pcall(function()
				return require(ServerScriptService.Services.LiveSoccerEventService)
			end)
			if success and LiveSoccerEventService.GetMatches then
				for _, match in ipairs(LiveSoccerEventService.GetMatches()) do
					if match.status == "live" or match.status == "halftime" then
						for _, teamName in ipairs({match.homeName, match.awayName}) do
							if teamName:lower():find(lowerText, 1, true) and not seen[teamName:lower()] then
								table.insert(matching, teamName)
								seen[teamName:lower()] = true
							end
						end
					end
				end
			end

			table.sort(matching, function(a, b)
				local aExact = a:lower() == lowerText
				local bExact = b:lower() == lowerText
				if aExact and not bExact then return true end
				if bExact and not aExact then return false end
				return a < b
			end)
			return matching
		end,

		Validate = function(teams)
			return #teams > 0, "No soccer team with that name could be found."
		end,

		Autocomplete = function(teams)
			return teams
		end,

		Parse = function(teams)
			return teams[1]
		end,
	}

	registry:RegisterType("soccerTeamName", soccerTeamType)
end