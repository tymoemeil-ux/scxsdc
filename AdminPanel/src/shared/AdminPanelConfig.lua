--!strict

local Config = {}

Config.AdminIds = {

	4085959919,
}

Config.AdminNames = {}

Config.AllowStudioTesting = true

Config.ToggleKey = Enum.KeyCode.H
Config.PanelTitle = "Admin Panel"
Config.PanelTheme = "Dark"
Config.PanelAccent = "Blue"
Config.MaxVisibleCommands = 250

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
