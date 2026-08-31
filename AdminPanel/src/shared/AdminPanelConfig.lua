--!strict
--[[
	AdminPanelConfig
	----------------
	Central configuration for the custom Admin Panel.

	Location (Rojo): ReplicatedStorage.AdminPanelShared.AdminPanelConfig

	Edit `AdminIds` to control who is allowed to open the panel and run commands.
	Both the server (AdminPanelService) and the client (AdminPanelController)
	read from this module so the whitelist stays in a single place.
]]

local Config = {}

-- ────────────────────────────────────────────────────────────────
-- WHITELIST
-- ────────────────────────────────────────────────────────────────
-- List every authorised UserId here.
-- `game.CreatorId` is resolved at runtime so the place owner always has access.
Config.AdminIds = {
	-- game.CreatorId is added automatically below.
	4085959919, -- example admin from the original game whitelist; replace/extend freely.
}

-- Also allow players by exact username (handy while testing). Leave empty to disable.
Config.AdminNames = {
	-- "Builderman",
}

-- In Studio playtests UserId is negative — grant access so you can test locally.
Config.AllowStudioTesting = true

-- ────────────────────────────────────────────────────────────────
-- UI / UX SETTINGS
-- ────────────────────────────────────────────────────────────────
Config.ToggleKey = Enum.KeyCode.H -- press H to open / close the panel
Config.PanelTitle = "Admin Panel"
Config.PanelTheme = "Dark" -- Cascade theme: "Dark" or "Light"
Config.PanelAccent = "Blue" -- Cascade accent: Blue, Purple, Pink, Red, Orange, Yellow, Green, Graphite
Config.MaxVisibleCommands = 250 -- safety cap for the command list

-- ────────────────────────────────────────────────────────────────
-- HELPERS
-- ────────────────────────────────────────────────────────────────
local _idSet: { [number]: boolean }? = nil
local _nameSet: { [string]: boolean }? = nil

local function buildSets()
	_idSet = {}
	for _, id in ipairs(Config.AdminIds) do
		local n = tonumber(id)
		if n then
			_idSet[n] = true
		end
	end
	-- Resolve the creator id lazily (0 in Studio for team-create places is fine).
	local ok, creatorId = pcall(function()
		return game.CreatorId
	end)
	if ok and typeof(creatorId) == "number" and creatorId > 0 then
		_idSet[creatorId] = true
	end

	_nameSet = {}
	for _, name in ipairs(Config.AdminNames) do
		_nameSet[tostring(name)] = true
	end
end

--[[
	IsAdmin(player) -> boolean
	Returns true when the given Player is allowed to use the admin panel.
]]
function Config.IsAdmin(player: Player?): boolean
	if not player then
		return false
	end

	if not _idSet or not _nameSet then
		buildSets()
	end
	assert(_idSet and _nameSet)

	if Config.AllowStudioTesting and player.UserId < 0 then
		return true
	end

	if _idSet[player.UserId] then
		return true
	end

	if _nameSet[player.Name] then
		return true
	end

	return false
end

return Config
