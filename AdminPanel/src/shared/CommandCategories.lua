local Categories = {}

Categories.Order = {
	"Brainroty",
	"Lucky Blocki",
	"Mutacje & Luck",
	"Crafting",
	"Eventy",
	"Ekonomia",
	"Ogłoszenia",
	"Gracze",
	"Serwer",
}

local RULES = {
	{ name = "Brainroty", keywords = { "brainrot", "potreveal", "spawninboat", "clearroad" } },
	{ name = "Lucky Blocki", keywords = { "luckyblock" } },
	{ name = "Mutacje & Luck", keywords = { "luck", "spin", "mutation" } },
	{ name = "Crafting", keywords = { "craft", "recepie", "recipe", "fuse", "machine" } },
	{
		name = "Eventy",
		keywords = { "event", "poll", "taco", "soccer", "snap", "liveboard", "track", "music", "playsound", "rain" },
	},
	{
		name = "Ekonomia",
		keywords = { "money", "coin", "item", "shop", "flashsale", "merchant", "stock", "steal", "sale", "purchase" },
	},
	{ name = "Ogłoszenia", keywords = { "announce", "countdown", "patchnote", "prompt" } },
	{
		name = "Gracze",
		keywords = {
			"kick",
			"ban",
			"freeze",
			"morph",
			"teleport",
			"join",
			"invite",
			"wipe",
			"resetdata",
			"resetofflinedata",
			"protection",
			"jumpscare",
			"locate",
			"setname",
			"speed",
			"rebirth",
			"player",
			"timeban",
		},
	},
	{
		name = "Serwer",
		keywords = {
			"shutdown",
			"restart",
			"code",
			"help",
			"nuke",
			"unlock",
			"baseposition",
			"privateserver",
			"server",
			"jobid",
			"listallplayers",
			"update",
			"adminabuse",
			"fflag",
			"time",
			"leaderboard",
			"lb",
			"base",
			"reset",
			"index",
			"hitprotection",
			"autoskip",
		},
	},
}

function Categories.Of(name)
	local lower = string.lower(tostring(name))
	for _, rule in ipairs(RULES) do
		for _, keyword in ipairs(rule.keywords) do
			if string.find(lower, keyword, 1, true) then
				return rule.name
			end
		end
	end
	return "Serwer"
end

function Categories.Group(commands)
	local buckets = {}
	for _, category in ipairs(Categories.Order) do
		buckets[category] = {}
	end
	for _, command in ipairs(commands) do
		local category = Categories.Of(command.name)
		if not buckets[category] then
			buckets[category] = {}
		end
		table.insert(buckets[category], command)
	end
	for _, list in pairs(buckets) do
		table.sort(list, function(a, b)
			return string.lower(a.name) < string.lower(b.name)
		end)
	end
	local ordered = {}
	for _, category in ipairs(Categories.Order) do
		if #buckets[category] > 0 then
			table.insert(ordered, { name = category, commands = buckets[category] })
		end
	end
	return ordered
end

Categories.TypeToLive = {
	player = "players",
	players = "players",
	Player = "players",
	Brainrot = "animals",
	animalName = "animals",
	Mutation = "mutations",
	mutationName = "mutations",
	Traits = "traits",
	LuckyBlock = "luckyblocks",
	Event = "events",
	eventName = "events",
	merchantCurrency = "merchantCurrency",
	gradientName = "gradients",
	ServerLuck = "serverLuck",
}

Categories.StaticOptions = {
	boolean = { "true", "false" },
}

return Categories
