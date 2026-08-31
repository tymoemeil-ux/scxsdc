--!nonstrict
--[[
	CommandHandlers
	===============
	The registry of hand-written server-side handlers for every admin command.
	See Helpers.lua for the shared utilities and the calling contract.

	Registration
	------------
		reg("Conch", "setmoney", function(ctx, a) ... end)
		reg("Cmdr",  "announce",  function(ctx, a) ... end)

	Handlers are keyed by "<system>::<exactName>" so that same-system,
	case-only duplicates (NukeBase vs nukebase — both real, different commands)
	and cross-system duplicates (Conch announce vs Cmdr announce) never clash.

		ctx  = { player = Player, Executor = Player }  (both = caller)
		a    = ordered argument array, matching the CommandCatalog arg order.
	Returns a status string shown back to the admin.

	Every handler talks to the game's own services directly — no Conch, no Cmdr.
	Cross-server fan-out is best-effort (pcall'd); the local effect always runs.
]]

local H = require(script.Parent.Helpers)

local Players = H.Players
local ReplicatedStorage = H.ReplicatedStorage
local ServerScriptService = H.ServerScriptService
local ServerStorage = H.ServerStorage
local Workspace = H.Workspace
local DataStoreService = H.DataStoreService
local MarketplaceService = H.MarketplaceService
local TeleportService = H.TeleportService
local HttpService = H.HttpService

local svc, pkg, data, shared = H.svc, H.pkg, H.data, H.shared
local netEvent, netFunction = H.netEvent, H.netFunction
local resolvePlayer, resolvePlayers = H.resolvePlayer, H.resolvePlayers
local findAnimal, validMutation, parseTraits = H.findAnimal, H.validMutation, H.parseTraits
local notifyPlayer, notifyAll, publish = H.notifyPlayer, H.notifyAll, H.publish
local channelFor = H.channelFor
local toNumber, toBool, isBlank = H.toNumber, H.toBool, H.isBlank

local Registry = {}

local function reg(system, name, fn)
	Registry[system .. "::" .. name] = fn
end

-- Look up a handler for a catalog command entry.
function Registry.get(system, name)
	return Registry[system .. "::" .. name]
end

-- ══════════════════════════════════════════════════════════════════
--  SHARED LOCAL HELPERS
-- ══════════════════════════════════════════════════════════════════

local function increaseChannel(target, key, amount)
	local ch = channelFor(target)
	if not ch then
		return false
	end
	local ok = pcall(function()
		if ch.Increase then
			ch:Increase(key, amount)
		else
			ch:Set(key, (ch:Get(key) or 0) + amount)
		end
	end)
	return ok
end

local function setChannel(target, key, value)
	local ch = channelFor(target)
	if not ch then
		return false
	end
	return (pcall(function()
		ch:Set(key, value)
	end))
end

local function luckWindow(seconds)
	local Luck = svc("LuckService")
	if Luck then
		local ok, t = pcall(function()
			return Luck:GetEndTime()
		end)
		if ok and t and t > Workspace:GetServerTimeNow() then
			return t + seconds
		end
	end
	return Workspace:GetServerTimeNow() + seconds
end

-- Spawn one animal via AnimalService with graceful fallback.
local function spawnCustom(animalData, mut, traits, arg4, arg5, arg6)
	local Animal = svc("AnimalService")
	if not Animal or not Animal.spawnAnimalCustom then
		return false, "AnimalService unavailable"
	end
	local ok, err = pcall(Animal.spawnAnimalCustom, animalData, mut, traits, arg4, arg5, arg6)
	return ok, err
end

-- ══════════════════════════════════════════════════════════════════
--  MONEY / CURRENCY
-- ══════════════════════════════════════════════════════════════════

reg("Conch", "setmoney", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local amount = toNumber(a[2])
	if not amount then
		return "❌ Amount must be a number"
	end
	local Money = svc("MoneyService")
	if not Money then
		return "❌ MoneyService unavailable"
	end
	Money:Set(target, amount)
	return ("✅ Set %s's money to %d"):format(target.Name, amount)
end)

reg("Conch", "givemoney", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local amount = toNumber(a[2])
	if not amount then
		return "❌ Amount must be a number"
	end
	local Money = svc("MoneyService")
	if not Money then
		return "❌ MoneyService unavailable"
	end
	Money:Add(target, amount)
	return ("✅ Gave %d money to %s"):format(amount, target.Name)
end)

reg("Cmdr", "addcoins", function(ctx, a)
	local targets = resolvePlayers(a[1], ctx.Executor)
	if #targets == 0 then
		return "❌ No players found"
	end
	local amount = toNumber(a[2])
	if not amount then
		return "❌ Amount must be a number"
	end
	local Money = svc("MoneyService")
	if not Money then
		return "❌ MoneyService unavailable"
	end
	for _, p in ipairs(targets) do
		Money:Add(p, amount)
	end
	return ("✅ %s %d coins for %d player(s)"):format(amount >= 0 and "Added" or "Removed", math.abs(amount), #targets)
end)

reg("Conch", "setgoldcoins", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local amount = toNumber(a[2])
	if not amount then
		return "❌ Amount must be a number"
	end
	if setChannel(target, "StPatricksEvent.GoldCoins", amount) then
		return ("✅ Set %s's Gold Coins to %d"):format(target.Name, amount)
	end
	return "❌ Player data not found"
end)

-- ══════════════════════════════════════════════════════════════════
--  SPINS
-- ══════════════════════════════════════════════════════════════════

reg("Conch", "addspins", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local amount = toNumber(a[2], 0)
	if amount <= 0 then
		return "Amount must be positive"
	end
	if increaseChannel(target, "DivineSpinWheel.Spins", amount) then
		notifyPlayer(
			target,
			string.format(
				"🎰 Vous avez reçu <b>%d spin%s</b> offert%s par l'admin !",
				amount,
				amount > 1 and "s" or "",
				amount > 1 and "s" or ""
			)
		)
		return ("✅ Added %d spins to %s"):format(amount, target.Name)
	end
	return "❌ Player data not found"
end)

reg("Conch", "GlobalAddSpins", function(ctx, a)
	local amount = toNumber(a[1], 0)
	if amount <= 0 then
		return "Amount must be positive"
	end
	for _, p in ipairs(Players:GetPlayers()) do
		increaseChannel(p, "CyberSpinWheel.Spins", amount)
	end
	publish("GlobalAddSpins_v1", { amount = amount })
	return ("✅ Added %d spins to everyone (global)"):format(amount)
end)

reg("Conch", "globaladdspins", function(ctx, a)
	local amount = toNumber(a[1], 0)
	if amount <= 0 then
		return "Amount must be positive"
	end
	amount = math.clamp(amount, 1, 10000)
	local count = 0
	for _, p in ipairs(Players:GetPlayers()) do
		if increaseChannel(p, "DivineSpinWheel.Spins", amount) then
			notifyPlayer(
				p,
				string.format("🎰 Vous avez reçu <b>%d spin%s</b> par l'admin !", amount, amount > 1 and "s" or "")
			)
			count += 1
		end
	end
	publish("GlobalAddDivineSpins_v1", { amount = amount })
	return ("✅ Added %d Divine spins to %d player(s) (global)"):format(amount, count)
end)

reg("Conch", "globaladdcyberspin", function(ctx, a)
	local amount = toNumber(a[1], 0)
	if amount <= 0 then
		return "Amount must be positive"
	end
	local targets = isBlank(a[2]) and Players:GetPlayers() or resolvePlayers(a[2], ctx.Executor)
	for _, p in ipairs(targets) do
		increaseChannel(p, "CyberSpinWheel.Spins", amount)
	end
	return ("✅ Added %d cyber spins to %d player(s)"):format(amount, #targets)
end)

reg("Conch", "setsteals", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local amount = toNumber(a[2])
	if amount == nil then
		return "❌ Amount must not be nil"
	end
	if setChannel(target, "Steals", amount) then
		return ("✅ Set %s's steals to %d"):format(target.Name, amount)
	end
	return "❌ Player data not found"
end)

-- ══════════════════════════════════════════════════════════════════
--  LUCK
-- ══════════════════════════════════════════════════════════════════

reg("Conch", "addluck", function(ctx, a)
	local Luck = svc("LuckService")
	if not Luck then
		return "❌ LuckService unavailable"
	end
	local idx = toNumber(a[1], 2)
	Luck:StartLuck(idx, luckWindow(900))
	return ("✅ Server luck set to %sx for 15 minutes"):format(tostring(idx))
end)

reg("Conch", "addgloballuck", function(ctx, a)
	local Luck = svc("LuckService")
	if not Luck then
		return "❌ LuckService unavailable"
	end
	local idx = toNumber(a[1], 2)
	Luck:StartLuck(idx, luckWindow(900))
	publish("GlobalLuck_v1", { index = idx })
	return ("✅ Global luck set to %sx for 15 minutes"):format(tostring(idx))
end)

local function infiniteLuck(a, label, doPublish)
	local Luck = svc("LuckService")
	if not Luck then
		return "❌ LuckService unavailable"
	end
	local enabled = a[1]
	if enabled == nil then
		enabled = true
	else
		enabled = toBool(enabled)
	end
	if not enabled then
		Luck:StartLuck(1, 0)
		if doPublish then
			publish("InfiniteLuck_v1", { enabled = false })
		end
		return ("🍀 100x Luck %s DISABLED!"):format(label)
	end
	local duration = toNumber(a[2], 0)
	local endTime = duration > 0 and (Workspace:GetServerTimeNow() + duration) or luckWindow(3600)
	Luck:StartLuck(100, endTime)
	if doPublish then
		publish("InfiniteLuck_v1", { enabled = true, duration = duration })
	end
	if duration > 0 then
		return ("🍀 100x Luck %s enabled for %d seconds!"):format(label, duration)
	end
	return ("🍀 100x Luck %s enabled!"):format(label)
end

reg("Conch", "GlobalInfiniteLuck", function(ctx, a)
	return infiniteLuck(a, "global", true)
end)
reg("Conch", "LocalInfiniteLuck", function(ctx, a)
	return infiniteLuck(a, "local", false)
end)

reg("Conch", "endluck", function()
	local Luck = svc("LuckService")
	if not Luck then
		return "❌ LuckService unavailable"
	end
	Luck:StartLuck(1, 0)
	return "✅ Luck ended"
end)

reg("Cmdr", "setserverluck", function(ctx, a)
	local Luck = svc("LuckService")
	if not Luck then
		return "❌ LuckService unavailable"
	end
	local mult = toNumber(a[1], 2)
	local duration = toNumber(a[2], 900)
	Luck:StartLuck(mult, Workspace:GetServerTimeNow() + duration)
	return ("✅ Server luck %sx for %ds"):format(tostring(mult), duration)
end)

-- ══════════════════════════════════════════════════════════════════
--  PLAYER / CHARACTER
-- ══════════════════════════════════════════════════════════════════

local function humanoidOf(player)
	local char = player and player.Character
	return char and char:FindFirstChildOfClass("Humanoid") or nil
end

reg("Conch", "kick", function(ctx, a)
	local targets = resolvePlayers(a[1], ctx.Executor)
	if #targets == 0 then
		return "❌ No players found"
	end
	local names = {}
	for _, p in ipairs(targets) do
		table.insert(names, p.Name)
		pcall(function()
			p:Kick("You have been kicked by an administrator.")
		end)
	end
	return ("✅ Kicked: %s"):format(table.concat(names, ", "))
end)

reg("Conch", "kickall", function(ctx, a)
	local reason = isBlank(a[1]) and "Server maintenance." or tostring(a[1])
	local protected = { [4085959919] = true }
	pcall(function()
		protected[game.CreatorId] = true
	end)
	local count = 0
	for _, p in ipairs(Players:GetPlayers()) do
		if not protected[p.UserId] then
			count += 1
			pcall(function()
				p:Kick(reason)
			end)
		end
	end
	return ("✅ Kicked %d player(s). Reason: %s"):format(count, reason)
end)

reg("Conch", "freeze", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local hum = humanoidOf(target)
	if hum then
		hum.WalkSpeed = 0
		hum.JumpPower = 0
		hum.JumpHeight = 0
	end
	target:SetAttribute("Frozen", true)
	return ("✅ %s is now frozen"):format(target.Name)
end)

reg("Conch", "unfreeze", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local hum = humanoidOf(target)
	if hum then
		hum.WalkSpeed = 35
		hum.JumpPower = 50
	end
	target:SetAttribute("Frozen", false)
	return ("✅ %s is unfrozen"):format(target.Name)
end)

reg("Conch", "setspeed", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local speed = math.clamp(toNumber(a[2], 16), 0, 500)
	local hum = humanoidOf(target)
	if hum then
		hum.WalkSpeed = speed
	end
	target:SetAttribute("ForcedSpeed", speed)
	return ("✅ Speed of %s → %d"):format(target.Name, speed)
end)

reg("Conch", "forcespeed", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local speed = math.clamp(toNumber(a[2], 16), 0, 500)
	_G.forcedSpeeds = _G.forcedSpeeds or {}
	_G.forcedSpeeds[target.UserId] = speed
	target:SetAttribute("ForcedSpeed", speed)
	local hum = humanoidOf(target)
	if hum then
		hum.WalkSpeed = speed
	end
	-- keep re-applying while forced
	task.spawn(function()
		while _G.forcedSpeeds[target.UserId] == speed and target.Parent do
			local h = humanoidOf(target)
			if h then
				h.WalkSpeed = speed
			end
			task.wait(0.5)
		end
	end)
	return ("✅ Force-speed of %s → %d"):format(target.Name, speed)
end)

reg("Conch", "setname", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local newName = tostring(a[2] or "")
	local hum = humanoidOf(target)
	if hum then
		hum.DisplayName = newName
	end
	return ("✅ %s's display name → %s"):format(target.Name, newName)
end)

reg("Conch", "morph", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Target player not found"
	end
	local sourceName = tostring(a[2] or "")
	local ok = pcall(function()
		local desc = Players:GetHumanoidDescriptionFromUserId(Players:GetUserIdFromNameAsync(sourceName))
		local hum = humanoidOf(target)
		if hum then
			hum:ApplyDescription(desc)
		end
	end)
	if ok then
		return ("✅ Morphed %s into %s"):format(target.Name, sourceName)
	end
	return "❌ Could not morph (invalid username?)"
end)

reg("Conch", "hitprotection", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local on = toBool(a[2])
	target:SetAttribute("HitProtection", on)
	if on then
		return ("HitProtection enabled for %s"):format(target.Name)
	end
	return ("HitProtection disabled for %s"):format(target.Name)
end)

reg("Conch", "stealprotection", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local on = toBool(a[2])
	target:SetAttribute("StealProtection", on)
	return ("✅ StealProtection %s for %s"):format(on and "enabled" or "disabled", target.Name)
end)

reg("Conch", "listallplayers", function()
	local names = {}
	for _, p in ipairs(Players:GetPlayers()) do
		table.insert(names, ("%s (%d)"):format(p.Name, p.UserId))
	end
	if #names == 0 then
		return "No players online."
	end
	return ("Players (%d):\n%s"):format(#names, table.concat(names, "\n"))
end)

reg("Conch", "playerlocate", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return ("❌ Player '%s' not found on this server."):format(tostring(a[1]))
	end
	local jid = game.JobId ~= "" and game.JobId or "(studio)"
	return ("✅ %s is on THIS server. JobId: %s"):format(target.Name, jid)
end)

reg("Cmdr", "getplayerjobid", function(ctx, a)
	local target = resolvePlayer(a[1])
	if target then
		local jid = game.JobId ~= "" and game.JobId or "(studio)"
		return ("✅ %s (UserId %d) is on THIS server. JobId: %s"):format(target.Name, target.UserId, jid)
	end
	return ("❌ Player '%s' not found on this server."):format(tostring(a[1]))
end)

-- ══════════════════════════════════════════════════════════════════
--  BRAINROT / ANIMAL SPAWNING
-- ══════════════════════════════════════════════════════════════════

-- Spawn a road brainrot: (Brainrot, Mutation?, Amount?, Traits?)
local function spawnRoadCmd(a)
	local animalData, key = findAnimal(a[1])
	if not animalData then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[1]))
	end
	local mut, mutOk = validMutation(a[2])
	if not mutOk then
		return ("❌ Mutation '%s' not found."):format(tostring(a[2]))
	end
	local amount = math.clamp(toNumber(a[3], 1), 1, 1000)
	local traits = parseTraits(a[4])
	local Animal = svc("AnimalService")
	if not Animal or not Animal.spawnAnimalCustom then
		return "❌ AnimalService unavailable"
	end
	for _ = 1, amount do
		pcall(Animal.spawnAnimalCustom, animalData, mut, traits, nil, nil, nil)
		if amount > 1 then
			task.wait(0.05)
		end
	end
	return ("✅ Spawned %dx %s%s"):format(amount, animalData.DisplayName or key, mut and (" [" .. mut .. "]") or "")
end

reg("Conch", "spawnbrainrot", spawnRoadCmd)
reg("Conch", "spawnbrainrotbackroom", spawnRoadCmd)

reg("Conch", "spawnbrainrotalltraits", function(ctx, a)
	local Traits = data("Traits")
	local allTraits = {}
	if Traits then
		for name in pairs(Traits) do
			table.insert(allTraits, name)
		end
	end
	return spawnRoadCmd({ a[1], a[2], a[3], allTraits })
end)

reg("Conch", "spawnbrainrotcanoe", spawnRoadCmd)

reg("Conch", "spawnfakebrainrot", function(ctx, a)
	local animalData = findAnimal(a[1])
	if not animalData then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[1]))
	end
	local mut, mutOk = validMutation(a[2])
	if not mutOk then
		return ("❌ Mutation '%s' not found."):format(tostring(a[2]))
	end
	local Animal = svc("AnimalService")
	if not Animal or not Animal.spawnFakeAnimal then
		return "❌ AnimalService unavailable"
	end
	pcall(Animal.spawnFakeAnimal, animalData, mut)
	return "✅ Fake brainrot spawned!"
end)

reg("Conch", "globalfakebrainrot", function(ctx, a)
	local animalData = findAnimal(a[1])
	if not animalData then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[1]))
	end
	local mut = validMutation(a[2])
	local Animal = svc("AnimalService")
	if Animal and Animal.spawnFakeAnimal then
		pcall(Animal.spawnFakeAnimal, animalData, mut)
	end
	publish("GlobalFakeBrainrot", { brainrot = animalData.DisplayName, mutation = mut })
	return "✅ Fake brainrot spawned (global)!"
end)

reg("Conch", "spawnbrainrotforplayer", function(ctx, a)
	local animalData = findAnimal(a[1])
	if not animalData then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[1]))
	end
	local targetName = tostring(a[2] or "")
	local mut, mutOk = validMutation(a[3])
	if not mutOk then
		return ("❌ Mutation '%s' not found."):format(tostring(a[3]))
	end
	local Animal = svc("AnimalService")
	local target = resolvePlayer(targetName)
	if target and Animal and Animal.spawnAnimalCustom then
		pcall(Animal.spawnAnimalCustom, animalData, mut, nil, nil, nil, nil)
		return ("✅ %s → %s's server (local)"):format(animalData.DisplayName, targetName)
	end
	publish("BRAINROT_FOR_PLAYER", { brainrot = animalData.DisplayName, mutation = mut, targetName = targetName })
	return ("✅ %s → %s's server (broadcast)"):format(animalData.DisplayName, targetName)
end)

reg("Conch", "spawnfakebrainrotforplayer", function(ctx, a)
	local animalData = findAnimal(a[1])
	if not animalData then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[1]))
	end
	local targetName = tostring(a[2] or "")
	local mut = validMutation(a[3])
	local Animal = svc("AnimalService")
	local target = resolvePlayer(targetName)
	if target and Animal and Animal.spawnFakeAnimal then
		pcall(Animal.spawnFakeAnimal, animalData, mut)
		return ("✅ Fake %s → %s's server (local)"):format(animalData.DisplayName, targetName)
	end
	publish("FAKE_BRAINROT_FOR_PLAYER", { brainrot = animalData.DisplayName, mutation = mut, targetName = targetName })
	return ("✅ Fake %s → %s's server (broadcast)"):format(animalData.DisplayName, targetName)
end)

local function spawnFakeInBase(a)
	local animalData = findAnimal(a[1])
	if not animalData then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[1]))
	end
	local target = resolvePlayer(a[2])
	if not target then
		return ("❌ Player '%s' not found."):format(tostring(a[2]))
	end
	local mut, mutOk = validMutation(a[3])
	if not mutOk then
		return ("❌ Mutation '%s' not found."):format(tostring(a[3]))
	end
	local Animal = svc("AnimalService")
	local Plot = svc("PlotService")
	if not Animal or not Animal.spawnAnimalCustom then
		return "❌ AnimalService unavailable"
	end
	local plot = Plot and Plot.getPlot and Plot.getPlot(target)
	local animalTarget = plot and plot:FindFirstChild("AnimalTarget")
	pcall(Animal.spawnAnimalCustom, animalData, mut, nil, nil, { Owner = target, End = animalTarget }, nil, true)
	return ("✅ Fake %s → %s's base"):format(animalData.DisplayName, target.Name)
end

reg("Conch", "spawnfakeinbase", spawnFakeInBase)
reg("Conch", "spawnfakeinbaseforplayer", spawnFakeInBase)

reg("Conch", "globalspawnfakeinbase", function(ctx, a)
	-- global fake in base for everyone on this server
	local animalData = findAnimal(a[1])
	if not animalData then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[1]))
	end
	local mut = validMutation(a[2])
	local Animal = svc("AnimalService")
	local Plot = svc("PlotService")
	if Animal and Animal.spawnAnimalCustom then
		for _, p in ipairs(Players:GetPlayers()) do
			local plot = Plot and Plot.getPlot and Plot.getPlot(p)
			local animalTarget = plot and plot:FindFirstChild("AnimalTarget")
			pcall(Animal.spawnAnimalCustom, animalData, mut, nil, nil, { Owner = p, End = animalTarget }, nil, true)
		end
	end
	publish("GlobalSpawnFakeInBase", { brainrot = animalData.DisplayName, mutation = mut })
	return ("✅ Fake %s → every base (global)"):format(animalData.DisplayName)
end)

-- addbrainrot (Conch): Player, Brainrot, Mutation, Amount?, Traits?
reg("Conch", "addbrainrot", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local animalData = findAnimal(a[2])
	if not animalData then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[2]))
	end
	local mut, mutOk = validMutation(a[3])
	if not mutOk then
		return ("❌ Mutation '%s' not found."):format(tostring(a[3]))
	end
	local amount = math.clamp(toNumber(a[4], 1), 1, 1000)
	local traits = parseTraits(a[5])
	local Animal = svc("AnimalService")
	if not Animal or not Animal.spawnAnimalInBase then
		return "❌ AnimalService unavailable"
	end
	for _ = 1, amount do
		pcall(Animal.spawnAnimalInBase, target, animalData, mut, traits)
		task.wait(0.05)
	end
	return ("✅ Added %dx %s to %s's base"):format(amount, animalData.DisplayName, target.Name)
end)

-- addbrainrot (Cmdr): player, animalName, mutationName?, Traits(string)?
reg("Cmdr", "addbrainrot", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Invalid player."
	end
	local animalData, key = findAnimal(a[2])
	if not animalData then
		return "❌ Invalid brainrot name! Use TAB / the dropdown to pick a valid one."
	end
	local mut, mutOk = validMutation(a[3])
	if not mutOk then
		return ("❌ Mutation '%s' not found."):format(tostring(a[3]))
	end
	local traits = parseTraits(a[4])
	local Animal = svc("AnimalService")
	if not Animal or not Animal.spawnAnimalInBase then
		return "❌ AnimalService unavailable"
	end
	pcall(Animal.spawnAnimalInBase, target, key, mut, traits)
	return ("✅ Spawned %s in %s's base"):format(animalData.DisplayName or key, target.Name)
end)

reg("Conch", "morphbrainrot", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local animalData = findAnimal(a[2])
	if not animalData then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[2]))
	end
	local mut = validMutation(a[3])
	local traits = parseTraits(a[4])
	target:SetAttribute("MorphBrainrot", animalData.DisplayName)
	local Animal = svc("AnimalService")
	if Animal and Animal.spawnAnimalCustom then
		pcall(Animal.spawnAnimalCustom, animalData, mut, traits, nil, nil, nil)
	end
	return ("✅ Morphed %s into brainrot %s"):format(target.Name, animalData.DisplayName)
end)

reg("Conch", "forceluckybrainrot", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local animalData = findAnimal(a[2])
	if not animalData then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[2]))
	end
	target:SetAttribute("ForcedLuckyBrainrot", animalData.DisplayName)
	return ("✅ Forced lucky brainrot %s for %s"):format(animalData.DisplayName, target.Name)
end)

-- Lucky blocks
reg("Conch", "spawnluckyblock", function(ctx, a)
	local Animals = data("Animals")
	local key = a[1]
	local animalData = Animals and Animals[key]
	if not animalData then
		return ("❌ Lucky Block '%s' not found."):format(tostring(key))
	end
	local mut, mutOk = validMutation(a[2])
	if not mutOk then
		return ("❌ Mutation '%s' not found."):format(tostring(a[2]))
	end
	local amount = math.max(1, toNumber(a[3], 1))
	local traits = parseTraits(a[4])
	local Animal = svc("AnimalService")
	if not Animal or not Animal.spawnAnimalCustom then
		return "❌ AnimalService unavailable"
	end
	for _ = 1, amount do
		pcall(Animal.spawnAnimalCustom, animalData, mut, traits, nil, nil, nil)
		task.wait(0.05)
	end
	return ("✅ Spawned %dx %s"):format(amount, animalData.DisplayName or key)
end)

reg("Conch", "addluckyblock", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local Animals = data("Animals")
	local key = a[2]
	if not Animals or not Animals[key] then
		return ("❌ Lucky Block '%s' not found."):format(tostring(key))
	end
	local mut = validMutation(a[3])
	local amount = math.max(1, toNumber(a[4], 1))
	local Plot = svc("PlotService")
	local ch = channelFor(target)
	if not ch or not Plot or not Plot.getFreePodium then
		return "❌ Player base data unavailable"
	end
	local given = 0
	for _ = 1, amount do
		local freePodium = Plot.getFreePodium(target)
		if not freePodium then
			break
		end
		local podiumIndex = tonumber(freePodium.Name)
		if not podiumIndex then
			break
		end
		local podiums = ch:Get("AnimalPodiums") or {}
		podiums[podiumIndex] = { Index = key, LastCollect = os.time(), Mutation = mut }
		ch:Set("AnimalPodiums", podiums)
		ch:Set("AnimalAddedOrRemoved", true)
		given += 1
	end
	return ("✅ Added %d lucky block(s) to %s's base"):format(given, target.Name)
end)

reg("Conch", "spawnluckyblockrandommutation", function(ctx, a)
	local Animals = data("Animals")
	local key = a[1]
	local animalData = Animals and Animals[key]
	if not animalData then
		return ("❌ Lucky Block '%s' not found."):format(tostring(key))
	end
	local amount = math.clamp(toNumber(a[2], 1), 1, 50)
	local muts = { false, "Gold", "Diamond", "Rainbow", "Candy", "Lava", "Galaxy" }
	local Animal = svc("AnimalService")
	if not Animal or not Animal.spawnAnimalCustom then
		return "❌ AnimalService unavailable"
	end
	for _ = 1, amount do
		local m = muts[math.random(1, #muts)]
		pcall(Animal.spawnAnimalCustom, animalData, m or nil, {}, nil, nil, nil)
		if amount > 1 then
			task.wait(0.05)
		end
	end
	return ("✅ Spawned %dx %s with random mutations"):format(amount, animalData.DisplayName or key)
end)

reg("Conch", "spawnluckyblockrandommutations", function(ctx, a)
	local Animals = data("Animals")
	local key = a[1]
	if not isBlank(key) and (not Animals or not Animals[key]) then
		return ("❌ Lucky Block '%s' not found."):format(tostring(key))
	end
	local amount = math.clamp(toNumber(a[2], 1), 1, 1000)
	publish("SpawnLuckyBlockRandomMutation", { LuckyBlock = not isBlank(key) and key or nil, amount = amount })
	return ("✅ Random-mutation lucky blocks queued (%d)"):format(amount)
end)

-- global / backroom spawns -----------------------------------------------------

-- spawnglobalbrainrot (Conch): Brainrot, Amount?, Mutation?, Traits?
reg("Conch", "spawnglobalbrainrot", function(ctx, a)
	local animalData, key = findAnimal(a[1])
	if not animalData then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[1]))
	end
	local amount = math.clamp(toNumber(a[2], 1), 1, 1000)
	local mut = validMutation(a[3])
	local traits = parseTraits(a[4])
	local Animal = svc("AnimalService")
	if Animal and Animal.spawnAnimalCustom then
		for _ = 1, amount do
			pcall(Animal.spawnAnimalCustom, animalData, mut, traits, nil, nil, nil)
			task.wait(0.05)
		end
	end
	publish(
		"GLOBAL_BRAINROT_SPAWN",
		{ brainrot = animalData.DisplayName or key, amount = amount, mutation = mut, traits = traits }
	)
	return ("✅ Global spawn of %dx %s sent to all servers"):format(amount, animalData.DisplayName or key)
end)

-- spawnglobalbrainrot (Cmdr): Animal, Amount?, Mutation?, Traits?, Speed?, JobId?
reg("Cmdr", "spawnglobalbrainrot", function(ctx, a)
	local animalData, key = findAnimal(a[1])
	if not animalData then
		return ("❌ Invalid brainrot: %s"):format(tostring(a[1]))
	end
	local amount = math.clamp(toNumber(a[2], 1), 1, 10000)
	local mut = validMutation(a[3])
	local traits = parseTraits(a[4])
	local Animal = svc("AnimalService")
	if Animal and Animal.spawnAnimalCustom then
		for _ = 1, amount do
			pcall(Animal.spawnAnimalCustom, animalData, mut, traits, nil, nil, nil)
			task.wait(0.02)
		end
	end
	publish("GlobalSpawnBrainrot", { brainrot = key, amount = amount, mutation = mut })
	return ("✅ Spawned %s x%d across servers!"):format(animalData.DisplayName or key, amount)
end)

reg("Conch", "spawnbrainrotglobalalltraits", function(ctx, a)
	local Traits = data("Traits")
	local allTraits = {}
	if Traits then
		for name in pairs(Traits) do
			table.insert(allTraits, name)
		end
	end
	local animalData, key = findAnimal(a[1])
	if not animalData then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[1]))
	end
	local mut = validMutation(a[2])
	local amount = math.clamp(toNumber(a[3], 1), 1, 1000)
	local Animal = svc("AnimalService")
	if Animal and Animal.spawnAnimalCustom then
		for _ = 1, amount do
			pcall(Animal.spawnAnimalCustom, animalData, mut, allTraits, nil, nil, nil)
			task.wait(0.05)
		end
	end
	publish("GLOBAL_BRAINROT_SPAWN", { brainrot = key, amount = amount, mutation = mut })
	return "✅ Global spawn (all traits) sent to all servers"
end)

-- backroom spawns require the Backrooms to be active
local function spawnBackroom(a, isGlobal)
	local animalData, key = findAnimal(a[1])
	if not animalData then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[1]))
	end
	local mut, mutOk
	local amount, traits
	if isGlobal then
		-- Brainrot, Amount?, Mutation?, Traits?
		amount = math.clamp(toNumber(a[2], 1), 1, 1000)
		mut, mutOk = validMutation(a[3])
		traits = parseTraits(a[4])
	else
		-- Brainrot, Mutation?, Traits? (+ Amount for spawnbrainrotbackroom)
		mut, mutOk = validMutation(a[2])
		amount = math.clamp(toNumber(a[4] or a[3], 1), 1, 1000)
		traits = parseTraits(a[3])
	end
	if not mutOk then
		return "❌ Invalid mutation"
	end
	local Animal = svc("AnimalService")
	if not Animal or not Animal.spawnAnimalCustom then
		return "❌ AnimalService unavailable"
	end
	if Animal.CaveSpawnActive == false then
		return "❌ The Backrooms are not active on this server!"
	end
	for _ = 1, amount do
		pcall(Animal.spawnAnimalCustom, animalData, mut, traits, nil, nil, nil)
		task.wait(0.05)
	end
	if isGlobal then
		publish("GlobalBackroomSpawn", { brainrot = key, amount = amount, mutation = mut })
	end
	return ("✅ Spawned %dx %s in the Backrooms%s"):format(
		amount,
		animalData.DisplayName or key,
		isGlobal and " (global)" or ""
	)
end

reg("Conch", "globalspawnbrainrotbackrooms", function(ctx, a)
	return spawnBackroom({ a[1], nil, a[2], a[3] }, true)
end)
reg("Conch", "spawnglobalbrainrotbackroom", function(ctx, a)
	return spawnBackroom(a, true)
end)
reg("Conch", "spawnrandomserverbackroom", function(ctx, a)
	local Animal = svc("AnimalService")
	if Animal and Animal.CaveSpawnActive == false then
		return "❌ The Backrooms are not active on this server!"
	end
	local amount = math.clamp(toNumber(a[1], 1), 1, 50)
	local Animals = data("Animals")
	if not Animal or not Animals then
		return "❌ AnimalService unavailable"
	end
	local pool = {}
	for k, d in pairs(Animals) do
		if type(d) == "table" and not d.LuckyBlock then
			table.insert(pool, d)
		end
	end
	for _ = 1, amount do
		local d = pool[math.random(1, #pool)]
		pcall(Animal.spawnAnimalCustom, d, nil, {}, nil, nil, nil)
		task.wait(0.1)
	end
	return ("✅ Spawned %d random animal(s) in the Backrooms"):format(amount)
end)
reg("Conch", "spawnrandomserverbackroommutations", function(ctx, a)
	local Animal = svc("AnimalService")
	if Animal and Animal.CaveSpawnActive == false then
		return "❌ The Backrooms are not active on this server!"
	end
	local amount = math.clamp(toNumber(a[1], 1), 1, 50)
	local Animals = data("Animals")
	local Mutations = data("Mutations")
	if not Animal or not Animals then
		return "❌ AnimalService unavailable"
	end
	local pool, mutNames = {}, {}
	for _, d in pairs(Animals) do
		if type(d) == "table" and not d.LuckyBlock then
			table.insert(pool, d)
		end
	end
	if Mutations then
		for m in pairs(Mutations) do
			table.insert(mutNames, m)
		end
	end
	for _ = 1, amount do
		local d = pool[math.random(1, #pool)]
		local m = #mutNames > 0 and mutNames[math.random(1, #mutNames)] or nil
		pcall(Animal.spawnAnimalCustom, d, m, {}, nil, nil, nil)
		task.wait(0.1)
	end
	return ("✅ Spawned %d random animal(s) with mutations in the Backrooms"):format(amount)
end)

reg("Conch", "allbrainrot", function(ctx, a)
	local Animals = data("Animals")
	local Animal = svc("AnimalService")
	if not Animals or not Animal or not Animal.spawnAnimalCustom then
		return "❌ AnimalService unavailable"
	end
	local mut = validMutation(a[1])
	local count = 0
	for _, d in pairs(Animals) do
		if type(d) == "table" and not d.LuckyBlock then
			pcall(Animal.spawnAnimalCustom, d, mut, {}, nil, nil, nil)
			count += 1
			task.wait(0.03)
		end
	end
	return ("✅ Spawned one of every brainrot (%d)"):format(count)
end)

reg("Conch", "clearroad", function()
	local Animal = svc("AnimalService")
	if Animal and Animal.ClearRoad then
		pcall(function()
			Animal:ClearRoad()
		end)
		return "✅ Road cleared"
	end
	-- fallback: destroy tagged road animals
	local removed = 0
	local movingAnimals = Workspace:FindFirstChild("MovingAnimals")
	if movingAnimals then
		for _, m in ipairs(movingAnimals:GetChildren()) do
			m:Destroy()
			removed += 1
		end
	end
	return ("✅ Cleared %d road animal(s)"):format(removed)
end)

-- spawninboatglobal / spawnbrainrotcanoe variants
reg("Conch", "spawninboatglobal", function(ctx, a)
	local animalData, key = findAnimal(a[1])
	if not animalData then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[1]))
	end
	local mut = validMutation(a[2])
	local amount = math.clamp(toNumber(a[3], 1), 1, 100)
	local Animal = svc("AnimalService")
	if Animal and Animal.spawnAnimalCustom then
		for _ = 1, amount do
			pcall(Animal.spawnAnimalCustom, animalData, mut, nil, nil, nil, nil)
			task.wait(0.05)
		end
	end
	publish("SpawnInBoatGlobal", { brainrot = key, amount = amount, mutation = mut })
	return ("✅ Spawned %dx %s in boat (global)"):format(amount, animalData.DisplayName or key)
end)

reg("Conch", "spawngloballuckyblock", function(ctx, a)
	local Animals = data("Animals")
	local key = a[1]
	if not Animals or not Animals[key] or not Animals[key].LuckyBlock then
		return "❌ Invalid Lucky Block"
	end
	local amount = math.clamp(toNumber(a[2], 1), 1, 1000)
	local mut = validMutation(a[3])
	local traits = parseTraits(a[4])
	local Animal = svc("AnimalService")
	if Animal and Animal.spawnAnimalCustom then
		for _ = 1, amount do
			pcall(Animal.spawnAnimalCustom, Animals[key], mut, traits, nil, nil, nil)
		end
	end
	publish("SpawnGlobalLuckyBlock", { blockName = key, amount = amount, mutation = mut, traits = traits })
	return "✅ Global lucky block spawned"
end)

-- spawnramdommutations (sic): Brainrot?, Amount, TotalServers?
reg("Conch", "spawnramdommutations", function(ctx, a)
	local amount = math.clamp(toNumber(a[2], 1), 1, 1000)
	local Animals = data("Animals")
	local Animal = svc("AnimalService")
	local Mutations = data("Mutations")
	if not Animal or not Animals then
		return "❌ AnimalService unavailable"
	end
	local function pickBrainrot()
		if not isBlank(a[1]) then
			return (findAnimal(a[1]))
		end
		local pool = {}
		for _, d in pairs(Animals) do
			if type(d) == "table" and not d.LuckyBlock then
				table.insert(pool, d)
			end
		end
		return pool[math.random(1, #pool)]
	end
	local mutNames = {}
	if Mutations then
		for m in pairs(Mutations) do
			table.insert(mutNames, m)
		end
	end
	for _ = 1, amount do
		local d = pickBrainrot()
		local m = #mutNames > 0 and mutNames[math.random(1, #mutNames)] or nil
		pcall(Animal.spawnAnimalCustom, d, m, {}, nil, nil, nil)
		task.wait(0.05)
	end
	publish("SpawnRandomMutations_v4", { amount = amount })
	return ("✅ Spawned %d random-mutation brainrot(s)"):format(amount)
end)

-- spawnrandomserverog / secret: chance to spawn a rare brainrot per server
local function spawnRandomRarity(rarity, a)
	local servers = math.clamp(toNumber(a[1], 1), 1, 100)
	local Animals = data("Animals")
	local Animal = svc("AnimalService")
	if not Animals or not Animal or not Animal.spawnAnimalCustom then
		return "❌ AnimalService unavailable"
	end
	local pool = {}
	for _, d in pairs(Animals) do
		if type(d) == "table" and d.Rarity == rarity and not d.LuckyBlock then
			table.insert(pool, d)
		end
	end
	if #pool > 0 then
		pcall(Animal.spawnAnimalCustom, pool[math.random(1, #pool)], nil, {}, nil, nil, nil)
	end
	publish("SpawnRandomServerRarity", { rarity = rarity, servers = servers })
	return ("✅ %s brainrot chance sent to ~%d server(s)"):format(rarity, servers)
end
reg("Conch", "spawnrandomserverog", function(ctx, a)
	return spawnRandomRarity("OG", a)
end)
reg("Conch", "spawnrandomserversecret", function(ctx, a)
	return spawnRandomRarity("Secret", a)
end)

-- spawnrandomserverbrainrot (Conch): Brainrot, Amount, Servers
reg("Conch", "spawnrandomserverbrainrot", function(ctx, a)
	local animalData, key = findAnimal(a[1])
	if not animalData then
		return "invalid brainrot"
	end
	local amount = math.clamp(toNumber(a[2], 1), 1, 1000)
	local servers = math.clamp(toNumber(a[3], 1), 1, 100)
	local Animal = svc("AnimalService")
	if Animal and Animal.spawnAnimalCustom then
		for _ = 1, amount do
			pcall(Animal.spawnAnimalCustom, animalData, nil, {}, nil, nil, nil)
		end
	end
	publish("GlobalBrainrot_CountOnly", { Brainrot = key, Amount = amount, RemainingServers = servers - 1 })
	return ("spawned %dx %s on %d server(s)"):format(amount, animalData.DisplayName or key, servers)
end)

-- spawnrandomserverbrainrot (Cmdr): Brainrot, Amount?, Mutation?
reg("Cmdr", "spawnrandomserverbrainrot", function(ctx, a)
	local animalData, key = findAnimal(a[1])
	if not animalData then
		return ("❌ Invalid brainrot: %s"):format(tostring(a[1]))
	end
	local amount = math.clamp(toNumber(a[2], 1), 1, 10000)
	local mut = validMutation(a[3])
	local Animal = svc("AnimalService")
	if Animal and Animal.SpawnForcedAnimal then
		for _ = 1, amount do
			pcall(Animal.SpawnForcedAnimal, animalData, mut)
		end
	end
	publish("ServerBrainrotSpawn", { Brainrot = key, Amount = amount, Mutation = mut })
	return ("✅ Spawned %s x%d across servers!"):format(animalData.DisplayName or key, amount)
end)

-- spawnworldbrainrot (Cmdr)
reg("Cmdr", "spawnworldbrainrot", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local animalData, key = findAnimal(a[2])
	if not animalData then
		return ("Error: Brainrot '%s' not found in AnimalsData"):format(tostring(a[2]))
	end
	local char = target.Character
	if not char or not char.PrimaryPart then
		return ("Error: Player %s has no valid character"):format(target.Name)
	end
	local WBS = svc("WorldBrainrotService")
	if not WBS then
		return "❌ WorldBrainrotService unavailable"
	end
	local despawn = toNumber(a[3], 60)
	local mut = a[4]
	if mut == "Default" then
		mut = ""
	end
	local POOL_ID = "Admin/Spawned"
	pcall(function()
		WBS:CreatePool(POOL_ID)
	end)
	local spawnCFrame = CFrame.new(char.PrimaryPart.Position)
	local id
	pcall(function()
		id = WBS:SpawnBrainrot(POOL_ID, {
			brainrot = key,
			cframe = spawnCFrame,
			despawnTimer = despawn,
			timer = -1,
			mutation = mut or "",
			traits = {},
			caged = false,
			requiresLineOfSight = false,
			FakeMode = (a[5] == "Grab" or a[5] == "Purchase" or a[5] == "Base") and a[5] or nil,
		})
	end)
	if id then
		return ("Spawned %s at %s's position (Despawn: %ds)"):format(key, target.Name, despawn)
	end
	return "Error: Failed to spawn brainrot"
end)

-- ══════════════════════════════════════════════════════════════════
--  ANNOUNCEMENTS
-- ══════════════════════════════════════════════════════════════════

-- Send a formatted announcement to everyone on this server, optionally global.
local function broadcastAnnounce(text, wrap, mode, topic)
	if isBlank(text) then
		return "❌ Text required"
	end
	local shown = wrap and (wrap:format(text)) or text
	notifyAll(shown, 5, nil, "Top")
	if mode == "global" and topic then
		publish(topic, { Text = text })
		return ("announce global: %s"):format(text)
	end
	return ("announce local: %s"):format(text)
end

reg("Conch", "announce", function(ctx, a)
	-- text, hackermode?, jobid?
	local text = a[1]
	if isBlank(text) then
		return "❌ Text required"
	end
	local hacker = toBool(a[2])
	local shown = hacker and ('<font color="#00FF00">%s</font>'):format(text) or text
	notifyAll(shown, 5, nil, "Top")
	local AS = svc("AnnouncementService")
	if AS and AS.BroadcastGlobal then
		pcall(AS.BroadcastGlobal, ctx.Executor, text, hacker and "Hacker" or nil, a[3])
	end
	return ("✅ Announced: %s"):format(text)
end)

reg("Cmdr", "announce", function(ctx, a)
	local text = a[1]
	if isBlank(text) then
		return "❌ Text required"
	end
	local AS = svc("AnnouncementService")
	if AS and AS.BroadcastGlobal then
		pcall(AS.BroadcastGlobal, ctx.Executor, text, "Rainbow", a[2])
	else
		notifyAll(("<rainbow>%s</rainbow>"):format(text), 5, nil, "Top")
	end
	return ("Sent global announcement as %s"):format(ctx.Executor and ctx.Executor.DisplayName or "Admin")
end)

reg("Conch", "globalannounce", function(ctx, a)
	notifyAll(tostring(a[1] or ""), 5, nil, "Top")
	publish("GlobalAnnounce", { Text = a[1] })
	return ("✅ Global announce: %s"):format(tostring(a[1]))
end)

reg("Conch", "goldannounce", function(ctx, a)
	return broadcastAnnounce(a[1], "<gold>%s</gold>", a[2], "GoldAnnounce")
end)
reg("Conch", "ogannounce", function(ctx, a)
	return broadcastAnnounce(a[1], "<og>%s</og>", a[2], "OGAnnounce")
end)
reg("Conch", "rainbowannounce", function(ctx, a)
	return broadcastAnnounce(a[1], "<rainbow>%s</rainbow>", "global", "RainbowAnnounce")
end)
reg("Conch", "zebraannounce", function(ctx, a)
	return broadcastAnnounce(a[1], "<zebra>%s</zebra>", a[2], "ZebraAnnounce")
end)
reg("Conch", "customannounce", function(ctx, a)
	return broadcastAnnounce(a[1], nil, a[2], "CustomAnnounce")
end)

reg("Conch", "playerannounce", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return ("❌ Player '%s' not found"):format(tostring(a[1]))
	end
	notifyPlayer(target, tostring(a[2] or ""), 5, nil, "Top")
	return ("✅ Announced to %s"):format(target.Name)
end)

reg("Conch", "globalplayerannounce", function(ctx, a)
	notifyAll(tostring(a[1] or ""), 5, nil, "Top")
	publish("GlobalPlayerAnnounce", { Text = a[1] })
	return ("✅ Global player announce: %s"):format(tostring(a[1]))
end)

reg("Conch", "announcelocate", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return ("❌ Player '%s' not found"):format(tostring(a[1]))
	end
	notifyPlayer(target, tostring(a[2] or ""), 5, nil, "Top")
	return ("✅ Located & announced to %s"):format(target.Name)
end)

reg("Conch", "patchnoteglobal", function()
	publish("PatchNoteGlobal", { at = os.time() })
	return "Patch notes sent to all servers!"
end)

-- Cmdr countdown
reg("Cmdr", "countdown", function(ctx, a)
	local CDS = svc("GlobalCountdownService")
	if not CDS or not CDS.UpdateEvent then
		return "❌ GlobalCountdownService unavailable"
	end
	local text = tostring(a[1] or "Event Starting")
	local isUnix = toBool(a[5])
	local targetTs = isUnix and toNumber(a[2], os.time() + 60) or (os.time() + toNumber(a[2], 60))
	local colorMap = {
		red = "#ff0000",
		blue = "#0000ff",
		green = "#00ff00",
		yellow = "#ffff00",
		gold = "#ffd700",
		white = "#ffffff",
		purple = "#aa00ff",
		pink = "#ff00ff",
	}
	local color = a[3] and colorMap[tostring(a[3]):lower()] or a[3] or "#FFEA00"
	local isGlobal = a[4] == nil and true or toBool(a[4])
	local execId = ctx.Executor and ctx.Executor.UserId or 0
	pcall(function()
		CDS.UpdateEvent(targetTs, text, color, isGlobal, execId)
	end)
	return ("Countdown started for %s with color %s"):format(text, color)
end)

reg("Conch", "startupdate", function(ctx, a)
	local title = tostring(a[1] or "UPDATE IN")
	local timeStr = tostring(a[2] or "")
	local total = 0
	local m = timeStr:match("(%d+)m")
	local s = timeStr:match("(%d+)s")
	if m then
		total += tonumber(m) * 60
	end
	if s then
		total += tonumber(s)
	end
	if total == 0 then
		total = toNumber(timeStr, 0)
	end
	local CDS = svc("GlobalCountdownService")
	if CDS and CDS.UpdateEvent then
		pcall(function()
			CDS.UpdateEvent(
				Workspace:GetServerTimeNow() + total,
				title,
				"#FFEA00",
				true,
				ctx.Executor and ctx.Executor.UserId or 0
			)
		end)
	end
	publish("StartUpdateTimer", { title = title, seconds = total })
	return ("✅ Update timer started: %s (%ds)"):format(title, total)
end)

reg("Conch", "updatetimer", function(ctx, a)
	local title = tostring(a[1] or "UPDATE IN")
	local hours = toNumber(a[2], 0)
	local minutes = toNumber(a[3], 0)
	local seconds = toNumber(a[4], 0)
	if hours < 0 or minutes < 0 or seconds < 0 then
		return "Time values cannot be negative"
	end
	if minutes > 59 then
		return "Minutes must be between 0 and 59"
	end
	if seconds > 59 then
		return "Seconds must be between 0 and 59"
	end
	local total = hours * 3600 + minutes * 60 + seconds
	publish("GlobalTimerUpdate_v1", { running = true, title = title, endTime = Workspace:GetServerTimeNow() + total })
	return ("Started global timer: %s (%dh %dm %ds)"):format(title, hours, minutes, seconds)
end)

reg("Conch", "starttacotueday", function(ctx, a)
	local timeStr = tostring(a[1] or "")
	local total = 0
	local m = timeStr:match("(%d+)m")
	local s = timeStr:match("(%d+)s")
	if m then
		total += tonumber(m) * 60
	end
	if s then
		total += tonumber(s)
	end
	if total == 0 then
		total = math.floor(toNumber(timeStr, 0))
	end
	if total <= 0 then
		return "invalid time"
	end
	publish("TacoTuesdayEvent", { action = "start", endsAt = Workspace:GetServerTimeNow() + total })
	return ("✅ Taco Tuesday countdown started (%ds)"):format(total)
end)

reg("Conch", "settime", function(ctx, a)
	local amount = toNumber(a[1])
	if not amount then
		return "❌ Amount must be a number"
	end
	local Light = game:GetService("Lighting")
	Light.ClockTime = amount % 24
	return ("✅ Time of day set to %s"):format(tostring(amount))
end)

reg("Conch", "gettotalservers", function()
	local ok, count = pcall(function()
		return #game:GetService("Players"):GetPlayers()
	end)
	return ("Players on this server: %d"):format(ok and count or 0)
end)

reg("Conch", "stoptimer", function()
	local CDS = svc("GlobalCountdownService")
	if CDS and CDS.StopAllTimers then
		pcall(CDS.StopAllTimers, 0)
	end
	publish("StopAllTimers", {})
	return "✅ All timers stopped"
end)

reg("Cmdr", "stopalltimers", function(ctx, a)
	if toBool(a[1]) ~= true then
		return "[StopAllTimers] Pass 'true' as the confirm argument to proceed."
	end
	local CDS = svc("GlobalCountdownService")
	if CDS and CDS.StopAllTimers then
		local ok, msg = CDS.StopAllTimers(ctx.Executor and ctx.Executor.UserId or 0)
		if ok then
			return ("[StopAllTimers] ✓ Stopped all timers. %s"):format(tostring(msg or ""))
		end
	end
	return "[StopAllTimers] ✓ Stopped all timers."
end)

-- ══════════════════════════════════════════════════════════════════
--  EVENTS
-- ══════════════════════════════════════════════════════════════════

local function eventService()
	return svc("EventService")
end

reg("Conch", "executeevent", function(ctx, a)
	local ES = eventService()
	if not ES or not ES.ExecuteEvent then
		return "❌ EventService unavailable"
	end
	local name = tostring(a[1] or "")
	local duration = toNumber(a[2])
	local ok = pcall(function()
		ES:ExecuteEvent(name, duration)
	end)
	if ok then
		return ("✅ Event '%s' started"):format(name)
	end
	return ("❌ Failed to start event '%s'"):format(name)
end)

reg("Conch", "cancelevent", function(ctx, a)
	local ES = eventService()
	if not ES or not ES.CancelEvent then
		return "❌ EventService unavailable"
	end
	local name = tostring(a[1] or "")
	local ok = pcall(function()
		ES:CancelEvent(name)
	end)
	if ok then
		return ("✅ Event '%s' cancelled"):format(name)
	end
	return ("❌ Failed to cancel event '%s'"):format(name)
end)

reg("Conch", "executeglobalevent", function(ctx, a)
	local ES = eventService()
	local name = tostring(a[1] or "")
	local duration = toNumber(a[2])
	if ES and ES.ExecuteEvent then
		pcall(function()
			ES:ExecuteEvent(name, duration)
		end)
	end
	publish("GlobalEventExecute", { eventName = name, duration = duration })
	return ("✅ Global event '%s' triggered"):format(name)
end)

reg("Conch", "startfakeevent", function(ctx, a)
	local name = tostring(a[1] or "")
	ReplicatedStorage:SetAttribute("FakeEventActive", true)
	ReplicatedStorage:SetAttribute("FakeEventName", name)
	local ES = eventService()
	if not ES then
		ReplicatedStorage:SetAttribute("FakeEventActive", nil)
		ReplicatedStorage:SetAttribute("FakeEventName", nil)
		return "❌ EventService not initialised"
	end
	pcall(function()
		ES:ExecuteEvent(name, toNumber(a[2]))
	end)
	return ("Fake event '%s' started - traits/mutations will NOT be applied!"):format(name)
end)

reg("Conch", "startadminabuse", function(ctx)
	local ES = eventService()
	if not ES or not ES.ExecuteEvent then
		return "❌ EventService unavailable"
	end
	local eventsFolder = ServerScriptService.Services:FindFirstChild("EventService")
	eventsFolder = eventsFolder and eventsFolder:FindFirstChild("Events")
	local GameData = shared("GameData")
		or (function()
			local ok, m = pcall(function()
				return require(ServerStorage.Modules.GameData)
			end)
			return ok and m or nil
		end)()
	local available = {}
	if eventsFolder then
		for _, m in ipairs(eventsFolder:GetChildren()) do
			if m:IsA("ModuleScript") then
				local blacklisted = GameData
					and (
						(GameData.adminevents and GameData.adminevents[m.Name])
						or (GameData.UnSpawnableBrainrots and GameData.UnSpawnableBrainrots[m.Name])
					)
				if not blacklisted then
					table.insert(available, m.Name)
				end
			end
		end
	end
	if #available == 0 then
		return "No available events found."
	end
	-- shuffle & pick 4
	for i = #available, 2, -1 do
		local j = math.random(1, i)
		available[i], available[j] = available[j], available[i]
	end
	local picked = {}
	for i = 1, math.min(4, #available) do
		table.insert(picked, available[i])
		pcall(function()
			ES:ExecuteEvent(available[i])
		end)
	end
	publish("AdminAbuse/StartRandomEvents", { events = picked })
	return ("ADMIN ABUSE! %d events started: %s"):format(#picked, table.concat(picked, ", "))
end)

-- Cmdr event commands
reg("Cmdr", "startevent", function(ctx, a)
	local ES = eventService()
	if not ES or not ES.ExecuteEvent then
		return "❌ EventService unavailable"
	end
	local name = tostring(a[1] or "")
	local duration = toNumber(a[2]) or (ES.EventDurations and ES.EventDurations[name]) or 150
	local delay = toNumber(a[3], 0)
	local ok, err = pcall(function()
		ES:ExecuteEvent(name, duration, delay)
	end)
	return ok and "Event started!" or ("Error: " .. tostring(err))
end)

reg("Cmdr", "stopevent", function(ctx, a)
	local ES = eventService()
	if not ES or not ES.CancelEvent then
		return "❌ EventService unavailable"
	end
	local name = tostring(a[1] or "")
	local ok = pcall(function()
		ES:CancelEvent(name)
	end)
	if ok then
		return ("✅ Stopped event '%s' locally!"):format(name)
	end
	return ("❌ Failed to stop event '%s'"):format(name)
end)

reg("Cmdr", "startallevents", function(ctx, a)
	local ES = eventService()
	if not ES or not ES.ExecuteEvent then
		return "❌ EventService unavailable"
	end
	local eventsFolder = ServerScriptService.Services:FindFirstChild("EventService")
	eventsFolder = eventsFolder and eventsFolder:FindFirstChild("Events")
	if not eventsFolder then
		return "❌ Events folder not found"
	end
	local GameData = shared("GameData")
	local duration = toNumber(a[1])
	local count = 0
	for _, m in ipairs(eventsFolder:GetChildren()) do
		if m:IsA("ModuleScript") then
			local blacklisted = GameData
				and (
					(GameData.UnSpawnableBrainrots and GameData.UnSpawnableBrainrots[m.Name])
					or (GameData.adminevents and GameData.adminevents[m.Name])
				)
			if not blacklisted then
				local finalDur = duration or (ES.EventDurations and ES.EventDurations[m.Name]) or 300
				pcall(function()
					ES:ExecuteEvent(m.Name, finalDur)
				end)
				count += 1
			end
		end
	end
	return ("✅ Started %d non-blacklisted events!"):format(count)
end)

reg("Cmdr", "stopallevents", function(ctx, a)
	local ES = eventService()
	if not ES or not ES.CancelEvent then
		return "❌ EventService unavailable"
	end
	local eventsFolder = ServerScriptService.Services:FindFirstChild("EventService")
	eventsFolder = eventsFolder and eventsFolder:FindFirstChild("Events")
	if not eventsFolder then
		return "❌ Events folder not found"
	end
	local duration = toNumber(a[1])
	local count = 0
	for _, m in ipairs(eventsFolder:GetChildren()) do
		if m:IsA("ModuleScript") then
			pcall(function()
				ES:CancelEvent(m.Name, duration or (ES.EventDurations and ES.EventDurations[m.Name]) or 300)
			end)
			count += 1
		end
	end
	return ("✅ Stopped %d events!"):format(count)
end)

reg("Cmdr", "startglobalevent", function(ctx, a)
	local ES = eventService()
	local name = tostring(a[1] or "")
	if isBlank(name) then
		return "❌ Event name cannot be empty."
	end
	local duration = toNumber(a[2]) or (ES and ES.EventDurations and ES.EventDurations[name]) or 180
	if ES and ES.ExecuteEvent then
		pcall(function()
			ES:ExecuteEvent(name, duration)
		end)
	end
	publish("GlobalEventTrigger", { eventName = name, duration = duration, arguments = a[3] })
	return ("📅 Triggered global event '%s' for %ds"):format(name, duration)
end)

reg("Cmdr", "stopglobalevent", function(ctx, a)
	local ES = eventService()
	local name = tostring(a[1] or "")
	if ES and ES.CancelEvent then
		pcall(function()
			ES:CancelEvent(name)
		end)
	end
	publish("GlobalEventStop", { eventName = name })
	return ("✅ Stopped global event '%s'"):format(name)
end)

-- remoteexecuteevent (Conch): Player, Event, Duration?
reg("Conch", "remoteexecuteevent", function(ctx, a)
	local ES = eventService()
	local name = tostring(a[2] or "")
	local duration = toNumber(a[3])
	local target = resolvePlayer(a[1])
	if target and ES and ES.ExecuteEvent then
		pcall(function()
			ES:ExecuteEvent(name, duration)
		end)
		return ("✅ Event '%s' on %s's server (local)"):format(name, target.Name)
	end
	publish("RemoteExecuteEvent", { targetName = tostring(a[1]), eventName = name, duration = duration })
	return ("✅ Event '%s' → %s's server (broadcast)"):format(name, tostring(a[1]))
end)

-- ══════════════════════════════════════════════════════════════════
--  CRAFTING
-- ══════════════════════════════════════════════════════════════════

local function craftService()
	return svc("CraftingMachineService")
end

-- Build a recipe {ingredients} from a list of brainrot arg values.
local function collectIngredients(...)
	local out = {}
	for _, v in ipairs({ ... }) do
		if not isBlank(v) then
			local d, key = findAnimal(v)
			table.insert(out, (d and (d.Name or key)) or v)
		end
	end
	return out
end

reg("Conch", "addrecipe", function(ctx, a)
	local CMS = craftService()
	if not CMS then
		return "❌ CraftingMachineService unavailable"
	end
	local d, key = findAnimal(a[1])
	if not d then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[1]))
	end
	local ok = pcall(function()
		if CMS.addCustomRecipe then
			CMS.addCustomRecipe(ctx.Executor, key)
		end
	end)
	return ok and ("✅ Added recipe for %s"):format(d.DisplayName or key) or "❌ Failed to add recipe"
end)

reg("Conch", "setrecipe", function(ctx, a)
	local CMS = craftService()
	if not CMS then
		return "❌ CraftingMachineService unavailable"
	end
	local d, key = findAnimal(a[1])
	if not d then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[1]))
	end
	pcall(function()
		if CMS.setCustomRecipe then
			CMS.setCustomRecipe(ctx.Executor, key)
		end
	end)
	return ("✅ Set recipe for %s"):format(d.DisplayName or key)
end)

local function addCraft(a, global)
	local CMS = craftService()
	local CraftingData = (function()
		local ok, m = pcall(function()
			return require(ServerStorage.Modules.CraftingData)
		end)
		return ok and m or nil
	end)()
	if not CMS then
		return "❌ CraftingMachineService unavailable"
	end
	local resultD, resultKey = findAnimal(a[1])
	if not resultD then
		return ("❌ Result brainrot '%s' not found."):format(tostring(a[1]))
	end
	local ingredients = collectIngredients(a[2], a[3], a[4], a[5])
	if #ingredients == 0 then
		return "❌ At least one ingredient required"
	end
	local ok = pcall(function()
		if global and CMS.addGlobalRecipe then
			CMS.addGlobalRecipe(resultKey, ingredients)
		elseif CMS.addCustomRecipe then
			CMS.addCustomRecipe(ctx and ctx.Executor, resultKey, ingredients)
		elseif CMS.addRecipeToList then
			CMS.addRecipeToList(resultKey, ingredients)
		end
	end)
	return ok
			and ("✅ %srecipe → %s (%d ingredients)"):format(
				global and "Global " or "",
				resultD.DisplayName or resultKey,
				#ingredients
			)
		or "❌ Failed to add crafting recipe"
end

reg("Conch", "addcraftingcyber", function(ctx, a)
	return addCraft(a, false)
end)
reg("Conch", "addcraftingmachineglobal", function(ctx, a)
	return addCraft(a, true)
end)
reg("Conch", "craftrecepie", function(ctx, a)
	-- Result, Ing1..4, Limit? — treat as custom recipe
	return addCraft(a, false)
end)
reg("Conch", "globalcraftrecepie", function(ctx, a)
	-- Max Crafts, Result, Ing1..4
	return addCraft({ a[2], a[3], a[4], a[5], a[6] }, true)
end)
reg("Conch", "addcraftingmachinelimited", function(ctx, a)
	-- Nb, Result, Limit, Ing1..4
	return addCraft({ a[2], a[4], a[5], a[6], a[7] }, false)
end)

reg("Conch", "forcerefreshcraft", function()
	local CMS = craftService()
	if CMS then
		pcall(function()
			if CMS.getList and CMS.updateList then
				CMS.updateList(CMS.getList())
			end
		end)
	end
	return "✅ Crafting machine refreshed"
end)
reg("Conch", "refreshcraftmachine", Registry["Conch::forcerefreshcraft"])
reg("Conch", "refreshrecipe", Registry["Conch::forcerefreshcraft"])

reg("Conch", "autoskipcraftglobal", function(ctx, a)
	local on = toBool(a[1]) or (tostring(a[1]):lower() == "on")
	ReplicatedStorage:SetAttribute("AutoSkipCraftGlobal", on)
	publish("AutoSkipCraftGlobal", { state = on })
	return ("✅ Auto-skip craft (global): %s"):format(on and "ON" or "OFF")
end)

reg("Conch", "globalskipcraftingtimer", function()
	local CMS = craftService()
	if CMS and CMS.SkipAllTimers then
		pcall(function()
			CMS:SkipAllTimers()
		end)
	end
	publish("GlobalSkipCraftingTimer", { at = Workspace:GetServerTimeNow() })
	return "✅ Crafting timers skipped (global)"
end)

-- Cmdr crafting
reg("Cmdr", "setglobalcraft", function(ctx, a)
	local CMS = craftService()
	if not CMS or not CMS.SetGlobalRecipe then
		return "❌ CraftingMachineService unavailable"
	end
	local key = a[1]
	local rarity = a[2]
	local outD, outKey = findAnimal(a[3])
	if isBlank(key) or isBlank(rarity) or not outD then
		return "❌ Missing key / rarity / output"
	end
	local recipe = {}
	for ing in tostring(a[4] or ""):gmatch("[^,]+") do
		local t = ing:match("^%s*(.-)%s*$")
		if t ~= "" then
			table.insert(recipe, t)
		end
	end
	if #recipe == 0 then
		return "❌ Recipe must have at least one ingredient."
	end
	local ok, err = pcall(function()
		CMS:SetGlobalRecipe(
			key,
			rarity,
			outKey,
			recipe,
			toNumber(a[5], 1000000000),
			toNumber(a[6]),
			toNumber(a[7]),
			(not isBlank(a[8])) and a[8] or nil
		)
	end)
	return ok and ("✅ Global recipe set: %s"):format(key) or ("Failed: " .. tostring(err))
end)

reg("Cmdr", "removeglobalcraft", function(ctx, a)
	local CMS = craftService()
	if not CMS or not CMS.RemoveGlobalStock then
		return "❌ CraftingMachineService unavailable"
	end
	if isBlank(a[1]) then
		return "Missing key."
	end
	local ok, err = pcall(function()
		return CMS:RemoveGlobalStock(a[1], (not isBlank(a[2])) and a[2] or nil)
	end)
	return ok and ("✅ Global recipe removed: key=%s"):format(a[1]) or ("Failed: " .. tostring(err))
end)

-- ══════════════════════════════════════════════════════════════════
--  FUSE MACHINE
-- ══════════════════════════════════════════════════════════════════

reg("Conch", "forcefuse", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local d, key = findAnimal(a[2])
	local mut = validMutation(a[3])
	local traits = parseTraits(a[4])
	local ch = channelFor(target)
	if not ch then
		return "❌ Player data unavailable"
	end
	pcall(function()
		ch:Set(
			"FuseMachine.ForcedBrainrot",
			{ Brainrot = d and (d.Name or key) or a[2], Mutation = mut, Traits = traits }
		)
	end)
	return ("✅ Forced fuse result for %s"):format(target.Name)
end)

reg("Conch", "setfuse", function(ctx, a)
	local FMS = svc("FuseMachineService")
	if not FMS or not FMS.SetMachineType then
		return "❌ FuseMachineService unavailable"
	end
	pcall(function()
		FMS:SetMachineType(a[1])
	end)
	return ("✅ Fuse machine type set to %s"):format(tostring(a[1]))
end)

reg("Conch", "replacefuse", function(ctx, a)
	local FMS = svc("FuseMachineService")
	if not FMS or not FMS.ReplaceSecretFusion then
		return "❌ FuseMachineService unavailable"
	end
	local newD, newKey = findAnimal(a[2])
	pcall(function()
		FMS:ReplaceSecretFusion(a[1], newD and (newD.Name or newKey) or a[2])
	end)
	return ("✅ Replaced fuse '%s' → '%s'"):format(tostring(a[1]), tostring(a[2]))
end)

local function fuseReveal(scope)
	for _, p in ipairs(Players:GetPlayers()) do
		local ch = channelFor(p)
		if ch then
			pcall(function()
				ch:Set("FuseMachine.FinishTime", Workspace:GetServerTimeNow())
			end)
		end
	end
	if scope == "global" then
		publish("GlobalFuseReveal", { at = Workspace:GetServerTimeNow() })
	end
	return ("✅ Fuse revealed (%s)"):format(scope)
end
reg("Conch", "globalfusereveal", function()
	return fuseReveal("global")
end)
reg("Conch", "serverfusereveal", function()
	return fuseReveal("server")
end)

reg("Conch", "globalpotreveal", function()
	for _, p in ipairs(Players:GetPlayers()) do
		local ch = channelFor(p)
		if ch then
			pcall(function()
				ch:Set("GoldPot.FinishTime", Workspace:GetServerTimeNow())
			end)
		end
	end
	publish("GlobalPotReveal", { at = Workspace:GetServerTimeNow() })
	return "✅ Gold pot revealed (global)"
end)

-- Cmdr globalmachine
reg("Cmdr", "globalmachine", function(ctx, a)
	local MS = svc("MachineService")
	if not MS then
		return "❌ MachineService unavailable"
	end
	local name = tostring(a[1] or "")
	local enabled = toBool(a[2])
	local ok, result = pcall(function()
		if enabled then
			return MS:ReplaceGlobalMachine(name)
		end
		return MS:RemoveGlobalMachine(name)
	end)
	if not ok then
		return "Command failed: " .. tostring(result)
	end
	if not result then
		return ("Unknown machine: %s"):format(name)
	end
	return enabled and ("Globally activated machine: %s"):format(name)
		or ("Removed global override for %s's group."):format(name)
end)

-- ══════════════════════════════════════════════════════════════════
--  DATA / RESET / LEADERBOARD
-- ══════════════════════════════════════════════════════════════════

reg("Conch", "resetdata", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local DS = svc("DataService")
	if not DS or not DS.ResetData then
		return "❌ DataService unavailable"
	end
	pcall(function()
		DS:ResetData(target)
	end)
	return ("Successfully reset data for %s. Player kicked."):format(target.Name)
end)

reg("Cmdr", "resetdata", function(ctx, a)
	-- players, [confirmation]
	local targets = resolvePlayers(a[1], ctx.Executor)
	if #targets == 0 then
		return "❌ No players found"
	end
	-- If the command form has a confirmation arg, require CONFIRM.
	local confirmation = a[2]
	if type(confirmation) == "string" and confirmation ~= "CONFIRM" and confirmation ~= "" then
		return "❌ Type 'CONFIRM' to reset data. This is IRREVERSIBLE!"
	end
	local DS = svc("DataService")
	if not DS or not DS.ResetData then
		return "❌ DataService unavailable"
	end
	local results = {}
	for _, p in ipairs(targets) do
		local ok = pcall(function()
			DS:ResetData(p)
		end)
		table.insert(results, (ok and "✅ " or "❌ ") .. p.Name)
	end
	return table.concat(results, "\n")
end)

reg("Conch", "wipeself", function(ctx)
	local DS = svc("DataService")
	if not DS or not DS.ResetData then
		return "❌ DataService unavailable"
	end
	pcall(function()
		DS:ResetData(ctx.Executor)
	end)
	return "reset"
end)

reg("Conch", "resetdataglobal", function()
	publish("ResetDataGlobal", { at = os.time() })
	return "✅ Global data reset broadcast sent"
end)

reg("Conch", "resetallservers", function(ctx, a)
	local delay = toNumber(a[1], 0)
	publish("ResetAllServers", { delay = delay })
	task.delay(delay, function()
		for _, p in ipairs(Players:GetPlayers()) do
			pcall(function()
				p:Kick("Server is restarting. Please rejoin.")
			end)
		end
	end)
	return ("✅ All servers restarting in %ds"):format(delay)
end)

reg("Conch", "globalrestart", function(ctx, a)
	local duration = toNumber(a[1], 30)
	publish("GlobalRestart", { duration = duration })
	notifyAll(("<font color='#ff5555'>Server restarting in %d seconds</font>"):format(duration), 8, nil, "Top")
	task.delay(duration, function()
		for _, p in ipairs(Players:GetPlayers()) do
			pcall(function()
				p:Kick("Server restart. Please rejoin.")
			end)
		end
	end)
	return ("✅ Global restart in %ds"):format(duration)
end)

reg("Cmdr", "resetofflinedata", function(ctx, a)
	local userId = toNumber(a[1])
	if not userId then
		return "❌ UserId must be a number"
	end
	if a[2] ~= "CONFIRM" then
		return "❌ Type 'CONFIRM' to reset data."
	end
	local online = Players:GetPlayerByUserId(userId)
	if online then
		return ("⚠️ %s is ONLINE. Use resetdata instead."):format(online.Name)
	end
	local stores = { "DATA-FOR-EVERYONE", "Data", "DataTest123" }
	local ok = 0
	for _, name in ipairs(stores) do
		local success = pcall(function()
			DataStoreService:GetDataStore(name):RemoveAsync(userId)
		end)
		if success then
			ok += 1
		end
		task.wait(0.1)
	end
	return ("🔄 Offline data reset for UserId %d (%d/%d stores cleared)"):format(userId, ok, #stores)
end)

reg("Conch", "resetleaderboard", function()
	local LB = svc("LeaderboardService")
	if LB and LB.Reset then
		pcall(function()
			LB:Reset()
		end)
	end
	publish("ResetLeaderboard", {})
	return "✅ Leaderboard reset"
end)

reg("Conch", "lbreset", function(ctx, a)
	local board = tostring(a[2] or "all")
	publish("LeaderboardReset", { player = tostring(a[1]), board = board })
	local LB = svc("LeaderboardService")
	if LB and LB.ResetPlayer then
		pcall(function()
			LB:ResetPlayer(a[1], board)
		end)
	end
	return ("✅ Leaderboard reset for %s (board: %s)"):format(tostring(a[1]), board)
end)

local function leaderboardBan(name, banned)
	local LB = svc("LeaderboardService")
	if LB and LB.BannedUsers then
		local ok = pcall(function()
			local uid = tonumber(name) or Players:GetUserIdFromNameAsync(name)
			LB.BannedUsers[uid] = banned or nil
			pcall(function()
				DataStoreService:GetDataStore("LeaderboardBans_v1"):SetAsync(tostring(uid), banned or nil)
			end)
		end)
		if ok then
			return true
		end
	end
	return false
end
reg("Conch", "lbban", function(ctx, a)
	leaderboardBan(tostring(a[1]), true)
	return ("✅ %s leaderboard-banned"):format(tostring(a[1]))
end)
reg("Conch", "lbunban", function(ctx, a)
	leaderboardBan(tostring(a[1]), false)
	return ("✅ %s leaderboard-unbanned"):format(tostring(a[1]))
end)

-- global ban / unban
reg("Conch", "banglobal", function(ctx, a)
	local name = tostring(a[1] or "")
	local reason = tostring(a[2] or "Banned by administrator")
	local BS = svc("BanService")
	if BS and BS.Ban then
		pcall(function()
			BS:Ban(name, reason)
		end)
	end
	local target = resolvePlayer(name)
	if target then
		pcall(function()
			target:Kick("Banned: " .. reason)
		end)
	end
	publish("GlobalBan", { player = name, reason = reason })
	return ("✅ %s banned globally. Reason: %s"):format(name, reason)
end)
reg("Conch", "unbanglobal", function(ctx, a)
	local name = tostring(a[1] or "")
	local BS = svc("BanService")
	if BS and BS.Unban then
		pcall(function()
			BS:Unban(name)
		end)
	end
	publish("GlobalUnban", { player = name })
	return ("✅ %s unbanned globally"):format(name)
end)

reg("Conch", "Timeban", function(ctx, a)
	local target = resolvePlayer(a[1])
	local minutes = toNumber(a[2], 0)
	local reason = tostring(a[3] or "Timebanned")
	local name = target and target.Name or tostring(a[1])
	local BS = svc("BanService")
	if BS and BS.TimeBan then
		pcall(function()
			BS:TimeBan(target or name, minutes, reason)
		end)
	end
	if target then
		pcall(function()
			target:Kick(("Timebanned for %d minutes: %s"):format(minutes, reason))
		end)
	end
	publish("TimeBan", { player = name, minutes = minutes, reason = reason })
	return ("✅ %s timebanned for %d minute(s). Reason: %s"):format(name, minutes, reason)
end)

-- ══════════════════════════════════════════════════════════════════
--  ITEMS
-- ══════════════════════════════════════════════════════════════════

local function giveItemTo(player, itemName, permanent)
	local ItemsFolder = ReplicatedStorage:FindFirstChild("Items")
	if not ItemsFolder then
		return "❌ Items folder not found in ReplicatedStorage."
	end
	local item = ItemsFolder:FindFirstChild(itemName)
	if not item then
		return "❌ Invalid item: " .. tostring(itemName)
	end
	local ok = pcall(function()
		local clone = item:Clone()
		clone.Parent = player:WaitForChild("Backpack")
		if permanent then
			local clone2 = item:Clone()
			clone2.Parent = player:WaitForChild("StarterGear")
		end
	end)
	if not ok then
		return "❌ Failed to give item"
	end
	return ("✅ Gave %s to %s"):format(itemName, player.Name)
end

reg("Conch", "giveitem", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	return giveItemTo(target, tostring(a[2]), true)
end)

reg("Cmdr", "giveitem", function(ctx, a)
	-- Item, User
	local target = resolvePlayer(a[2])
	if not target then
		return "❌ Player not found"
	end
	return giveItemTo(target, tostring(a[1]), true)
end)

reg("Conch", "givepernamentitem", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	return giveItemTo(target, tostring(a[2]), true)
end)

reg("Conch", "removeitem", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local itemName = tostring(a[2])
	local found = false
	for _, container in ipairs({
		target:FindFirstChild("Backpack"),
		target:FindFirstChild("StarterGear"),
		target.Character,
	}) do
		if container then
			local item = container:FindFirstChild(itemName)
			if item and (item:IsA("Tool") or container.Name ~= "Character") then
				item:Destroy()
				found = true
			end
		end
	end
	if found then
		return ("✅ Removed %s from %s"):format(itemName, target.Name)
	end
	return ("⚠️ Item '%s' not found in %s's inventory."):format(itemName, target.Name)
end)

-- ══════════════════════════════════════════════════════════════════
--  BASE / PLOT
-- ══════════════════════════════════════════════════════════════════

local function nukeBase(a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ No player specified!"
	end
	local Plot = svc("PlotService")
	if not Plot or not Plot.getPlot then
		return "❌ PlotService unavailable"
	end
	local plot = Plot.getPlot(target)
	if not plot then
		return "❌ No base found!"
	end
	local Debris = game:GetService("Debris")
	-- explode visuals across the base
	for _, part in ipairs(plot:GetDescendants()) do
		if part:IsA("BasePart") then
			local ex = Instance.new("Explosion")
			ex.Position = part.Position
			ex.BlastRadius = 12
			ex.BlastPressure = 0
			ex.DestroyJointRadiusPercent = 0
			ex.Parent = Workspace
		end
	end
	-- restore the base template if we can
	pcall(function()
		local baseTemplate = ServerStorage:FindFirstChild("BasesData")
			and ServerStorage.BasesData:FindFirstChild(plot.Name)
		if baseTemplate and Plot.replacePlot then
			Plot.replacePlot(target, baseTemplate:Clone())
		end
	end)
	return ("✅ Nuked %s's base"):format(target.Name)
end
reg("Conch", "NukeBase", nukeBase)
reg("Conch", "nukebase", nukeBase)

reg("Conch", "baseposition", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local pos = toNumber(a[2])
	local Plot = svc("PlotService")
	if Plot and Plot.assignPlot then
		pcall(function()
			Plot.assignPlot(target, pos)
		end)
	end
	target:SetAttribute("BasePosition", pos)
	return ("✅ Set %s's base position to %s"):format(target.Name, tostring(pos))
end)

reg("Conch", "setbaseskin", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local skin = tostring(a[2])
	local ch = channelFor(target)
	if ch then
		pcall(function()
			ch:Set("BaseSkin", skin)
		end)
	end
	local Skin = svc("SkinService")
	if Skin and Skin.SetBaseSkin then
		pcall(function()
			Skin:SetBaseSkin(target, skin)
		end)
	end
	return ("✅ Set %s's base skin to %s"):format(target.Name, skin)
end)

reg("Conch", "setrebirth", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local rebirth = toNumber(a[2], 0)
	local ch = channelFor(target)
	if ch then
		pcall(function()
			ch:Set("Rebirth", rebirth)
		end)
	end
	local RS_ = svc("RebirthService")
	if RS_ and RS_.SetRebirth then
		pcall(function()
			RS_:SetRebirth(target, rebirth)
		end)
	end
	return ("✅ Set %s's rebirth to %d"):format(target.Name, rebirth)
end)

local function unlockBaseCmd(a, executor)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Invalid player."
	end
	local floor = toNumber(a[2])
	if not floor or floor < 1 or floor > 3 then
		return "❌ Floor must be 1, 2 or 3."
	end
	local Plot = svc("PlotService")
	local plot = Plot and Plot.getPlot and Plot.getPlot(target)
	if not plot then
		return "❌ Target player's base not found."
	end
	local ch = channelFor(plot.Name)
	if ch then
		local key = floor == 2 and "BlockEndTimeSecondFloor"
			or floor == 3 and "BlockEndTimeThirdFloor"
			or "BlockEndTimeFirstFloor"
		pcall(function()
			ch:Set(key, nil)
			ch:Set("BlockedDelayTime", Workspace:GetServerTimeNow() + 10)
		end)
	end
	for _, folderName in ipairs({ "LaserHitbox", "Laser", "Unlock" }) do
		local folder = plot:FindFirstChild(folderName)
		if folder then
			for _, obj in ipairs(folder:GetDescendants()) do
				if obj:IsA("BasePart") and obj:GetAttribute("Floor") == floor then
					if folderName == "LaserHitbox" then
						obj.CanCollide = false
					else
						obj.Transparency = 1
					end
				end
			end
		end
	end
	local NS = svc("NotificationService")
	if NS and NS.Notify then
		pcall(NS.Notify, target, "Admin broke into your base!", 5, "Sounds.Sfx.Unlock")
	end
	return ("✅ Unlocked floor %d in %s's base."):format(floor, target.Name)
end
reg("Conch", "unlockbase", function(ctx, a)
	return unlockBaseCmd(a, ctx.Executor)
end)
reg("Cmdr", "unlockbase", function(ctx, a)
	return unlockBaseCmd(a, ctx.Executor)
end)

local function unlockIndexPlayers(targets, variant)
	local Animals = data("Animals")
	if not Animals then
		return "❌ Animals data unavailable"
	end
	local VARIANT_MAP = {
		default = "Default",
		vanilla = "Default",
		none = "Default",
		raw = "Default",
		gold = "Gold",
		diamond = "Diamond",
		rainbow = "Rainbow",
		candy = "Candy",
		all = "*",
	}
	variant = string.lower(tostring(variant or "default"))
	local mapped = VARIANT_MAP[variant]
	if mapped == nil then
		return ("❌ Unknown variant '%s'"):format(variant)
	end
	local variants = mapped == "*" and { "Default", "Gold", "Diamond", "Rainbow", "Candy" } or { mapped }
	local count = 0
	for _, player in ipairs(targets) do
		local ch = channelFor(player)
		if ch then
			local index = ch:Get("Index")
			if type(index) ~= "table" then
				index = {}
			end
			for animalName in pairs(Animals) do
				if type(index[animalName]) ~= "table" then
					index[animalName] = {}
				end
				for _, mut in ipairs(variants) do
					index[animalName][mut] = true
				end
			end
			ch:Set("Index", index)
			count += 1
		end
	end
	return ("✅ Unlocked index (%s) for %d player(s)"):format(variant, count)
end
reg("Conch", "unlockindex", function(ctx, a)
	-- Player, Mutation (optional)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	return unlockIndexPlayers({ target }, a[2] or "all")
end)
reg("Cmdr", "unlockindex", function(ctx, a)
	-- players, variant
	local targets = resolvePlayers(a[1], ctx.Executor)
	if #targets == 0 then
		return "❌ No players found"
	end
	return unlockIndexPlayers(targets, a[2])
end)

reg("Cmdr", "removebrainrot", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Invalid player."
	end
	local podiumIndex = toNumber(a[2])
	local ch = channelFor(target)
	if not ch then
		return "❌ Failed to access player's save data."
	end
	local list = ch:Get("AnimalPodiums")
	if not list or type(list[podiumIndex]) ~= "table" then
		return "❌ Invalid or empty podium slot."
	end
	if list[podiumIndex].Steal then
		return "❌ Cannot remove this brainrot (it is being stolen)."
	end
	list[podiumIndex] = "Empty"
	ch:Set("AnimalPodiums", list)
	ch:Set("AnimalAddedOrRemoved", true)
	return ("✅ Removed brainrot from %s's podium slot #%d."):format(target.Name, podiumIndex)
end)

local function addToSammysBase(a)
	local Animals = data("Animals")
	local key = a[1]
	if not Animals or not Animals[key] then
		local d, k = findAnimal(a[1])
		if not d then
			return ("❌ '%s' not found."):format(tostring(a[1]))
		end
		key = k
	end
	local podiumIndex = toNumber(a[2], 1)
	local mut = validMutation(a[3])
	local traits = parseTraits(a[4])
	-- Sammy is a fixed helper account in the original; add to first available admin base.
	local Sammy = resolvePlayer("Sammy") or Players:GetPlayers()[1]
	if not Sammy then
		return "❌ No target base available"
	end
	local ch = channelFor(Sammy)
	if not ch then
		return "❌ Base data unavailable"
	end
	local podiums = ch:Get("AnimalPodiums") or {}
	podiums[podiumIndex] = { Index = key, LastCollect = os.time(), Mutation = mut, Traits = traits }
	ch:Set("AnimalPodiums", podiums)
	ch:Set("AnimalAddedOrRemoved", true)
	return ("✅ Added %s to slot #%d"):format(key, podiumIndex)
end
reg("Conch", "addtosammysbase", addToSammysBase)

-- ══════════════════════════════════════════════════════════════════
--  TELEPORT / SERVERS
-- ══════════════════════════════════════════════════════════════════

reg("Conch", "joinplayer", function(ctx, a)
	local username = tostring(a[1] or "")
	local ok, result = pcall(function()
		local uid = Players:GetUserIdFromNameAsync(username)
		local placeInstanceId, _, jobId = TeleportService:GetPlayerPlaceInstanceAsync(uid)
		return placeInstanceId, jobId
	end)
	if ok and result and ctx.Executor then
		pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, result, ctx.Executor)
		end)
		return ("✅ Teleporting to %s's server"):format(username)
	end
	return ("❌ Could not locate %s"):format(username)
end)

reg("Conch", "inviteplayer", function(ctx, a)
	local username = tostring(a[1] or "")
	pcall(function()
		DataStoreService:GetDataStore("AdminSharedServer_v1"):SetAsync("invite_" .. username, game.JobId)
	end)
	publish("InvitePlayer", { player = username, jobId = game.JobId })
	return ("✅ Invite sent to %s"):format(username)
end)

reg("Conch", "privateserver", function(ctx, a)
	-- Action?, Pseudo
	local action = not isBlank(a[1]) and tostring(a[1]) or "invite"
	local pseudo = tostring(a[2] or a[1] or "")
	pcall(function()
		DataStoreService:GetDataStore("AdminSharedServer_v1"):SetAsync(action .. "_" .. pseudo, game.JobId)
	end)
	publish("PrivateServer", { action = action, player = pseudo, jobId = game.JobId })
	return ("✅ Private server '%s' → %s"):format(action, pseudo)
end)

reg("Conch", "teleportalltoprivateserver", function(ctx)
	local ok, code = pcall(function()
		return TeleportService:ReserveServer(game.PlaceId)
	end)
	if ok and code then
		pcall(function()
			TeleportService:TeleportToPrivateServer(game.PlaceId, code, Players:GetPlayers())
		end)
		return "✅ Teleporting everyone to a private server"
	end
	return "❌ Failed to reserve a private server"
end)

reg("Conch", "teleportalltocontentserver", function(ctx)
	publish("TeleportAllToContentServer", { jobId = game.JobId })
	return "✅ Teleport-all-to-content-server broadcast sent"
end)

reg("Cmdr", "teleportToReserved", function(ctx, a)
	local p1 = resolvePlayer(a[1])
	local p2 = resolvePlayer(a[2]) or ctx.Executor
	if not p1 or not p2 then
		return "❌ Could not resolve both players on this server."
	end
	local ok, code = pcall(function()
		return TeleportService:ReserveServer(game.PlaceId)
	end)
	if not ok or not code then
		return "Failed to reserve server."
	end
	pcall(function()
		TeleportService:TeleportToPrivateServer(game.PlaceId, code, { p1, p2 })
	end)
	return ("Teleporting %s and %s to a new reserved server (Code: %s)"):format(p1.Name, p2.Name, code)
end)

reg("Cmdr", "InitiateShutdown", function(ctx, a)
	local reason = tostring(a[1] or "")
	if isBlank(reason) then
		return "❌ You must provide a shutdown reason."
	end
	notifyAll(("<font color='#ff5555'>Server Shutdown:</font> %s"):format(reason), 10, nil, "Bottom")
	task.delay(2.5, function()
		for _, p in ipairs(Players:GetPlayers()) do
			pcall(function()
				p:Kick("Server Shutdown: " .. reason)
			end)
		end
	end)
	return "✅ Initiated global shutdown."
end)

-- ══════════════════════════════════════════════════════════════════
--  CODES
-- ══════════════════════════════════════════════════════════════════

local function codesService()
	return svc("CodesService") or svc("CodeService")
end

reg("Conch", "createcode", function(ctx, a)
	local CS = codesService()
	local code = tostring(a[1] or "")
	local brainrot = tostring(a[2] or "")
	local amount = toNumber(a[3])
	local uses = toNumber(a[4])
	if isBlank(code) or isBlank(brainrot) then
		return "❌ Code and brainrot required"
	end
	if CS and CS.CreateCode then
		pcall(function()
			CS.CreateCode(code, brainrot, amount, uses)
		end)
	end
	return ("✅ Code '%s' created (brainrot=%s, amount=%s)"):format(code:upper(), brainrot, tostring(amount))
end)

reg("Conch", "generatecode", function(ctx, a)
	local CS = codesService()
	local d, key = findAnimal(a[1])
	local amount = toNumber(a[2], 1)
	local code = "GEN" .. tostring(math.random(100000, 999999))
	if CS and CS.CreateCode then
		pcall(function()
			CS.CreateCode(code, key or a[1], amount)
		end)
	end
	return ("✅ Generated code '%s' → %s x%d"):format(code, (d and d.DisplayName) or tostring(a[1]), amount)
end)

reg("Conch", "generatecustomcode", function(ctx, a)
	local CS = codesService()
	local code = tostring(a[1] or "")
	local brainrot = tostring(a[2] or "")
	if isBlank(code) then
		return "❌ Code required"
	end
	if CS and CS.CreateCode then
		pcall(function()
			CS.CreateCode(code, brainrot)
		end)
	end
	return ("✅ Custom code '%s' created"):format(code:upper())
end)

reg("Conch", "redeemcode", function(ctx, a)
	local CS = codesService()
	local code = tostring(a[1] or "")
	local stock = toNumber(a[2])
	local animal = tostring(a[3] or "")
	if CS and CS.CreateGlobalCode then
		pcall(function()
			CS.CreateGlobalCode(code, animal, nil, stock)
		end)
	end
	return ("✅ Code '%s' set up (animal=%s, stock=%s)"):format(code:upper(), animal, tostring(stock))
end)

reg("Cmdr", "globalcreatecode", function(ctx, a)
	local CS = codesService()
	if not CS or not CS.CreateGlobalCode then
		return "❌ CodesService unavailable"
	end
	local code = tostring(a[1] or "")
	local brainrot = tostring(a[2] or "")
	if isBlank(code) or isBlank(brainrot) then
		return "❌ Missing code or brainrot"
	end
	local mut = validMutation(a[3])
	local qty = toNumber(a[4])
	if qty and qty <= 0 then
		qty = nil
	end
	local ok, err = pcall(function()
		return CS.CreateGlobalCode(code, brainrot, mut, qty)
	end)
	return ok
			and ("Global code '%s' created ✅ brainrot=%s stock=%s"):format(
				code:upper(),
				brainrot,
				qty and tostring(qty) or "Unlimited"
			)
		or ("Failed: " .. tostring(err))
end)

reg("Cmdr", "removeglobalcode", function(ctx, a)
	local CS = codesService()
	if not CS or not CS.RemoveCode then
		return "❌ CodesService unavailable"
	end
	if isBlank(a[1]) then
		return "Missing code."
	end
	local ok, err = pcall(function()
		return CS.RemoveCode(a[1], ctx.Executor and ctx.Executor.UserId)
	end)
	return ok and ("Global code '%s' removed across all servers ✅"):format(tostring(a[1]):upper())
		or ("Failed: " .. tostring(err))
end)

-- ══════════════════════════════════════════════════════════════════
--  MUTATION RAIN / LUCKY BLOCK RAIN / SNAP
-- ══════════════════════════════════════════════════════════════════

reg("Conch", "mutationrain", function(ctx, a)
	local amount = math.clamp(toNumber(a[1], 1), 1, 1000)
	local ES = eventService()
	if ES and ES.ExecuteEvent then
		pcall(function()
			ES:ExecuteEvent("MutationRain", amount)
		end)
	end
	publish("MutationRain", { amount = amount })
	return ("✅ Mutation rain started (amount %d)"):format(amount)
end)

reg("Cmdr", "mutationrain", function(ctx, a)
	local amount = math.clamp(toNumber(a[1], 1), 1, 1000)
	local mut = a[2]
	local ES = eventService()
	if ES and ES.ExecuteEvent then
		pcall(function()
			ES:ExecuteEvent("MutationRain", amount)
		end)
	end
	publish("MutationRain", { amount = amount, mutation = mut })
	return ("✅ Mutation rain started (amount %d%s)"):format(amount, mut and (", " .. tostring(mut)) or "")
end)

reg("Cmdr", "luckyblockrain", function(ctx, a)
	local amount = math.clamp(toNumber(a[1], 3), 1, 1000)
	local isGlobal = toBool(a[2])
	local Animal = svc("AnimalService")
	local Animals = data("Animals")
	local blocks = {
		"Los Secret Lucky Blocks",
		"Los Festive Lucky Blocks",
		"Los Spooky Lucky Blocks",
		"Los Heart Lucky Blocks",
		"Los Leprechaun Lucky Blocks",
		"Los Egg Lucky Blocks",
		"Los Duo Lucky Blocks",
	}
	if Animal and Animals and Animal.spawnAnimalCustom then
		for _, name in ipairs(blocks) do
			local d = Animals[name]
			if d then
				for _ = 1, amount do
					pcall(Animal.spawnAnimalCustom, d, nil, {}, nil, nil, nil)
				end
			end
		end
	end
	if isGlobal then
		publish("GlobalLuckyRain", { amount = amount })
	end
	return ("✅ Lucky block rain started (%d each)%s"):format(amount, isGlobal and " globally" or "")
end)

reg("Cmdr", "globalsnap", function(ctx, a)
	-- Event, Username?, Type?, JobId?
	local eventName = tostring(a[1] or "")
	local ES = eventService()
	if ES and ES.ExecuteEvent then
		pcall(function()
			ES:ExecuteEvent(eventName)
		end)
	end
	publish("GlobalSnap", { eventName = eventName, username = a[2], snapType = a[3] })
	return ("✅ Global snap '%s' triggered"):format(eventName)
end)

reg("Conch", "sammysnapglobal", function(ctx, a)
	publish("SammySnapGlobal", {
		location = a[1],
		coffinMode = a[2],
		startRandomEvents = toBool(a[3]),
		amount = toNumber(a[4]),
	})
	return "✅ Sammy snap (global) triggered"
end)

reg("Conch", "snapmusic", function(ctx, a)
	local Sound = svc("SoundService")
	if Sound and Sound.PlaySnapMusic then
		pcall(function()
			Sound:PlaySnapMusic(a[1], a[2])
		end)
	end
	publish("SnapMusic", { variant = a[1], snapType = a[2] })
	return ("✅ Snap music '%s' (%s)"):format(tostring(a[1]), tostring(a[2]))
end)

reg("Conch", "snapskin", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	target:SetAttribute("SnapSkin", true)
	publish("SnapSkin", { player = target.Name })
	return ("✅ Snap skin applied to %s"):format(target.Name)
end)

-- ══════════════════════════════════════════════════════════════════
--  REMOTE (cross-server) BRAINROT WRAPPERS
-- ══════════════════════════════════════════════════════════════════

reg("Conch", "remoteaddbrainrot", function(ctx, a)
	local d, key = findAnimal(a[2])
	if not d then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[2]))
	end
	local mut = validMutation(a[3])
	local amount = math.clamp(toNumber(a[4], 1), 1, 1000)
	local traits = parseTraits(a[5])
	local target = resolvePlayer(a[1])
	local Animal = svc("AnimalService")
	if target and Animal and Animal.spawnAnimalInBase then
		for _ = 1, amount do
			pcall(Animal.spawnAnimalInBase, target, key, mut, traits)
			task.wait(0.05)
		end
		return ("✅ Added %dx %s to %s's base (local)"):format(amount, d.DisplayName or key, target.Name)
	end
	publish("RemoteAddBrainrot", { targetName = tostring(a[1]), brainrot = key, mutation = mut, amount = amount })
	return ("✅ Added %s → %s's base (broadcast)"):format(d.DisplayName or key, tostring(a[1]))
end)

reg("Conch", "remotespawnbrainrot", function(ctx, a)
	local d, key = findAnimal(a[2])
	if not d then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[2]))
	end
	local mut = validMutation(a[3])
	local amount = math.clamp(toNumber(a[4], 1), 1, 1000)
	local target = resolvePlayer(a[1])
	local Animal = svc("AnimalService")
	if target and Animal and Animal.spawnAnimalCustom then
		for _ = 1, amount do
			pcall(Animal.spawnAnimalCustom, d, mut, {}, nil, nil, nil)
			task.wait(0.05)
		end
		return ("✅ Spawned %dx %s on %s's server (local)"):format(amount, d.DisplayName or key, target.Name)
	end
	publish("RemoteSpawnBrainrot", { targetName = tostring(a[1]), brainrot = key, mutation = mut, amount = amount })
	return ("✅ %s → %s's server (broadcast)"):format(d.DisplayName or key, tostring(a[1]))
end)

reg("Conch", "remotefakebrainrot", function(ctx, a)
	local d, key = findAnimal(a[1])
	if not d then
		return ("❌ Brainrot '%s' not found."):format(tostring(a[1]))
	end
	local mut = validMutation(a[2])
	local amount = math.clamp(toNumber(a[3], 1), 1, 1000)
	local Animal = svc("AnimalService")
	if Animal and Animal.spawnFakeAnimal then
		for _ = 1, amount do
			pcall(Animal.spawnFakeAnimal, d, mut)
			task.wait(0.05)
		end
	end
	publish("RemoteFakeBrainrot", { brainrot = key, mutation = mut, amount = amount })
	return ("✅ Spawned %dx fake %s (broadcast)"):format(amount, d.DisplayName or key)
end)

reg("Conch", "remoteremovebrainrot", function(ctx, a)
	local slot = toNumber(a[2])
	local target = resolvePlayer(a[1])
	if target then
		local ch = channelFor(target)
		if ch then
			local list = ch:Get("AnimalPodiums")
			if list and type(list[slot]) == "table" then
				list[slot] = "Empty"
				ch:Set("AnimalPodiums", list)
				ch:Set("AnimalAddedOrRemoved", true)
				return ("✅ Removed brainrot from %s's slot #%s (local)"):format(target.Name, tostring(slot))
			end
		end
	end
	publish("RemoteRemoveBrainrot", { targetName = tostring(a[1]), slot = slot })
	return ("✅ Remove brainrot → %s's slot #%s (broadcast)"):format(tostring(a[1]), tostring(slot))
end)

-- ══════════════════════════════════════════════════════════════════
--  POLLS
-- ══════════════════════════════════════════════════════════════════

reg("Conch", "startpoll", function(ctx, a)
	local PollService = svc("PollService")
	if not PollService then
		return "❌ PollService unavailable"
	end
	local cfg = {
		question = tostring(a[1] or ""),
		option1 = tostring(a[2] or ""),
		option2 = tostring(a[3] or ""),
		duration = toNumber(a[4], 60),
		allowSwitch = toBool(a[5]),
	}
	local ok = pcall(function()
		if PollService.startGlobalPoll then
			PollService.startGlobalPoll(cfg)
		elseif PollService.startPoll then
			PollService.startPoll(cfg)
		end
	end)
	return ok and "poll started" or "❌ failed to start poll"
end)

reg("Cmdr", "poll", function(ctx, a)
	local PollService = svc("PollService")
	if not PollService then
		return "❌ PollService unavailable"
	end
	local cfg = {
		question = tostring(a[1] or ""),
		option1 = tostring(a[2] or ""),
		option2 = tostring(a[3] or ""),
		option1colorHex = a[4] or "2197ff",
		option2colorHex = a[5] or "da261a",
		duration = toNumber(a[6], 60),
	}
	local isGlobal = toBool(a[7])
	local ok = pcall(function()
		if isGlobal and PollService.startGlobalPoll then
			PollService.startGlobalPoll(cfg)
		elseif PollService.startPoll then
			PollService.startPoll(cfg)
		end
	end)
	return ok and "Poll created!" or "Poll creation failed!"
end)

reg("Conch", "startfakepoll", function(ctx, a)
	local PollService = svc("PollService")
	if not PollService or not PollService.startPoll then
		return "❌ PollService unavailable"
	end
	local question, option1, option2 = tostring(a[1] or ""), tostring(a[2] or ""), tostring(a[3] or "")
	local votesA = math.floor(toNumber(a[4], 0))
	local votesB = math.floor(toNumber(a[5], 0))
	local keepGoing = toBool(a[6])
	local duration = toNumber(a[7], 60)
	local animateOver = math.clamp(toNumber(a[8], 4), 1, math.max(1, duration - 1))
	if isBlank(question) or isBlank(option1) or isBlank(option2) then
		return "❌ Question and both options required"
	end
	local pollID = PollService.startPoll({
		question = question,
		option1 = option1,
		option2 = option2,
		option1colorHex = "2197ff",
		option2colorHex = "da261a",
		duration = duration,
		allowSwitch = false,
	})
	if not pollID then
		return "❌ failed to start poll"
	end
	local FakeVoteRemote = netEvent("PollService/FakeVotes")
	if FakeVoteRemote then
		task.delay(0.5, function()
			pcall(function()
				FakeVoteRemote:FireAllClients(votesA, votesB, animateOver, keepGoing, duration)
			end)
		end)
	end
	return ("fake poll started — animating to %d vs %d over %ds%s"):format(
		votesA,
		votesB,
		animateOver,
		keepGoing and ", then keeping going" or ""
	)
end)

-- ══════════════════════════════════════════════════════════════════
--  FFLAGS
-- ══════════════════════════════════════════════════════════════════

local function parseFlagValue(str)
	if str == "nil" or str == "null" then
		return nil
	elseif str == "true" then
		return true
	elseif str == "false" then
		return false
	end
	local n = tonumber(str)
	if n then
		return n
	end
	return str
end

reg("Cmdr", "getfflag", function(ctx, a)
	local FFlags = pkg("FFlags")
	if not FFlags then
		return "❌ FFlags package unavailable"
	end
	local key = tostring(a[1] or "")
	local default = parseFlagValue(tostring(a[2] or "nil"))
	local value = FFlags:GetInstant(key, default)
	local display = value == nil and "nil" or tostring(value)
	return ("FFlag '%s' = %s (%s)"):format(key, display, typeof(value))
end)

reg("Cmdr", "setfflag", function(ctx, a)
	local FFlags = pkg("FFlags")
	if not FFlags then
		return "❌ FFlags package unavailable"
	end
	local key = tostring(a[1] or "")
	local value = parseFlagValue(tostring(a[2] or "nil"))
	local ok, err = pcall(function()
		FFlags:Set(key, value)
	end)
	if not ok then
		return "Failed to set FFlag: " .. tostring(err)
	end
	local display = value == nil and "nil" or tostring(value)
	return ("Set FFlag '%s' = %s (%s)"):format(key, display, typeof(value))
end)

-- ══════════════════════════════════════════════════════════════════
--  FLASH SALES / SHOP / MERCHANT / STOCK
-- ══════════════════════════════════════════════════════════════════

reg("Cmdr", "flashsale", function(ctx, a)
	local Shop = svc("ShopService")
	if not Shop or not Shop.CreateFlashSale then
		return "❌ ShopService unavailable"
	end
	local productId, amount, duration = toNumber(a[1]), toNumber(a[2]), toNumber(a[3])
	if not productId or not amount or not duration then
		return "Invalid arguments: productId, amount and duration must be numbers."
	end
	if amount <= 0 or duration <= 0 then
		return "Amount and duration must be positive."
	end
	local ok, err = pcall(function()
		Shop:CreateFlashSale(productId, amount, duration, a[4], a[5])
	end)
	if not ok then
		return "Failed to create flash sale: " .. tostring(err)
	end
	return ("Flash sale created! Product %d | %d units | %ds"):format(productId, amount, duration)
end)

reg("Cmdr", "stopflashsale", function(ctx, a)
	local Shop = svc("ShopService")
	if not Shop or not Shop.StopFlashSale then
		return "❌ ShopService unavailable"
	end
	local productId = toNumber(a[1])
	local ok = pcall(function()
		Shop:StopFlashSale(productId)
	end)
	return ok and ("✅ Stopped flash sale for product %s"):format(tostring(productId))
		or "❌ Failed to stop flash sale"
end)

reg("Cmdr", "listflashsales", function()
	local Shop = svc("ShopService")
	if not Shop or not Shop.ListFlashSales then
		return "No active flash sales."
	end
	local sales = Shop:ListFlashSales()
	if not sales or #sales == 0 then
		return "No active flash sales."
	end
	local lines = {}
	for _, sale in ipairs(sales) do
		local remaining = math.max(0, math.ceil((sale.expiration or 0) - Workspace:GetServerTimeNow()))
		table.insert(
			lines,
			("  Product %s | %s | Stock: %s | Remaining: %ds"):format(
				tostring(sale.productId),
				sale.displayName or "?",
				tostring(sale.stock or 0),
				remaining
			)
		)
	end
	return "Active Flash Sales:\n" .. table.concat(lines, "\n")
end)

reg("Cmdr", "replaceMerchantSlot", function(ctx, a)
	local SMS = svc("SantaMerchantService")
	if not SMS or not SMS.ReplaceSlot then
		return "❌ SantaMerchantService unavailable"
	end
	local cost, slot = toNumber(a[2]), toNumber(a[3])
	if not cost or not slot then
		return "Invalid arguments: cost and slot must be numbers."
	end
	local currency = isBlank(a[4]) and "elf" or a[4]
	local stock = toNumber(a[5])
	local ok = pcall(function()
		SMS:ReplaceSlot(a[1], cost, slot, currency, stock)
	end)
	if not ok then
		return "Failed to override slot."
	end
	return ("Merchant slot %d overridden with %s for %d %s (stock: %s)."):format(
		slot,
		tostring(a[1]),
		cost,
		tostring(currency),
		stock and tostring(stock) or "unlimited"
	)
end)

reg("Cmdr", "resetMerchantSlots", function()
	local SMS = svc("SantaMerchantService")
	if not SMS or not SMS.ClearSlotOverrides then
		return "❌ SantaMerchantService unavailable"
	end
	pcall(function()
		SMS:ClearSlotOverrides()
	end)
	return "All merchant slot overrides cleared."
end)

reg("Cmdr", "setstockamount", function(ctx, a)
	local Shop = svc("ShopService")
	local productId = toNumber(a[1])
	local stock = toNumber(a[2])
	if not productId or not stock then
		return "❌ productId and stock must be numbers"
	end
	if Shop and Shop.SetStock then
		pcall(function()
			Shop:SetStock(productId, stock)
		end)
	end
	return ("✅ Set stock of product %d to %d"):format(productId, stock)
end)

reg("Conch", "setstock", function(ctx, a)
	local brainrotName = tostring(a[1] or "")
	local amount = toNumber(a[2])
	if isBlank(brainrotName) then
		return "Error: Brainrot name is required!"
	end
	if not amount or amount < 0 then
		return "Error: Stock amount must be a valid number >= 0!"
	end
	amount = math.floor(amount)
	local StockKeys = { ["Moby Bros"] = "StockEvent_Moby_Bros" }
	local key = StockKeys[brainrotName]
	if not key then
		return ("Error: Unknown brainrot '%s'. Available: Moby Bros"):format(brainrotName)
	end
	ReplicatedStorage:SetAttribute(key, amount)
	pcall(function()
		DataStoreService:GetDataStore("Taco8"):SetAsync(key, amount)
	end)
	publish("StockEventSetStock", { Key = key, Stock = amount })
	return ("Set stock of '%s' to %d (GLOBAL)"):format(brainrotName, amount)
end)

reg("Conch", "setstockBrainrotShopGlobal", function(ctx, a)
	local brainrotName = tostring(a[1] or "")
	local amount = toNumber(a[2])
	if isBlank(brainrotName) or not amount then
		return "❌ Brainrot name and amount required"
	end
	amount = math.floor(amount)
	publish("GlobalMerchantStockUpdate", { brainrot = brainrotName, stock = amount })
	pcall(function()
		DataStoreService:GetDataStore("GlobalMerchantStock"):SetAsync(brainrotName, amount)
	end)
	return ("✅ Set global brainrot-shop stock of '%s' to %d"):format(brainrotName, amount)
end)

-- ══════════════════════════════════════════════════════════════════
--  PROMPTS / SOUND / MISC CMDR
-- ══════════════════════════════════════════════════════════════════

reg("Cmdr", "promptpurchase", function(ctx, a)
	local kind = string.lower(tostring(a[1] or ""))
	local id = toNumber(a[2])
	if (kind ~= "product" and kind ~= "gamepass") or not id then
		return "Invalid type. Use 'product' or 'gamepass'."
	end
	for _, player in ipairs(Players:GetPlayers()) do
		pcall(function()
			if kind == "gamepass" then
				MarketplaceService:PromptGamePassPurchase(player, id)
			else
				MarketplaceService:PromptProductPurchase(player, id)
			end
		end)
	end
	publish("GlobalPurchasePrompt", { kind = kind, id = id })
	return ("%s purchase prompt (id %s) sent to all servers!"):format(kind, tostring(id))
end)

reg("Cmdr", "prompt", function(ctx, a)
	local id = tostring(a[1] or "")
	local remote = netEvent("RSVPService/Prompt")
	if remote then
		pcall(function()
			remote:FireAllClients(id)
		end)
	end
	publish("GlobalEventPrompt", id)
	return "Prompt sent to all servers!"
end)

reg("Cmdr", "playsoundall", function(ctx, a)
	local soundId = tostring(a[1] or "")
	local remote = netEvent("SoundService/PlayAll") or netEvent("PlaySoundAll")
	if remote then
		pcall(function()
			remote:FireAllClients(soundId)
		end)
	end
	publish("PlaySoundAll", { soundId = soundId })
	return ("✅ Playing sound %s for everyone"):format(soundId)
end)

reg("Cmdr", "jumpscare", function(ctx, a)
	local target = resolvePlayer(a[1])
	local animalName = tostring(a[2] or "")
	local remote = netEvent("JumpscareService/TriggerJumpscare")
	if target and remote then
		pcall(function()
			remote:FireClient(target, animalName)
		end)
		return ("✅ Triggered '%s' jumpscare for %s (this server)"):format(animalName, target.Name)
	end
	publish("Jumpscare_Trigger", { PlayerName = tostring(a[1]), AnimalName = animalName })
	return ("✅ Jumpscare '%s' → %s (broadcast)"):format(animalName, tostring(a[1]))
end)

reg("Cmdr", "soccerscore", function(ctx, a)
	local Soccer = svc("LiveSoccerEventService")
	if not Soccer or not Soccer.StandaloneScore then
		return "❌ LiveSoccerEventService unavailable"
	end
	pcall(function()
		Soccer.StandaloneScore(a[1])
	end)
	return ("✅ Scored a goal for team '%s'"):format(tostring(a[1]))
end)

reg("Cmdr", "liveboardset", function(ctx, a)
	local target = resolvePlayer(a[1])
	if not target then
		return "❌ Player not found"
	end
	local animalName = tostring(a[2] or ""):match("^%s*(.-)%s*$")
	local mutationName = a[3]
	if mutationName and string.lower(tostring(mutationName)) ~= "none" and mutationName ~= "" then
		mutationName = tostring(mutationName):match("^%s*(.-)%s*$")
	else
		mutationName = nil
	end
	local NewEntry = netEvent("Liveboard/NewEntry")
	local ClaimEntry = netEvent("Liveboard/ClaimEntry")
	local now = Workspace:GetServerTimeNow()
	local uid = math.floor(now * 1000)
	if NewEntry then
		pcall(function()
			NewEntry:FireAllClients({
				UID = uid,
				BrainrotName = animalName,
				Mutation = mutationName,
				IsLocalServer = false,
				Timestamp = now,
				DisplayDuration = 120,
			})
		end)
	end
	if ClaimEntry then
		pcall(function()
			ClaimEntry:FireAllClients(uid, target.UserId, target.DisplayName)
		end)
	end
	return ("Spawned '%s'%s claimed by %s."):format(
		animalName,
		mutationName and (" [" .. mutationName .. "]") or "",
		target.DisplayName
	)
end)

reg("Cmdr", "togglegloballiveboard", function(ctx, a)
	local Animal = svc("AnimalService")
	local enabled = toBool(a[1])
	if Animal and Animal.SetGlobalLiveboardFilter then
		pcall(function()
			Animal.SetGlobalLiveboardFilter(enabled, (not isBlank(a[2])) and a[2] or nil)
		end)
	end
	return enabled and "✅ Liveboard filter ENABLED." or "✅ Liveboard filter DISABLED."
end)

reg("Cmdr", "changetrack", function(ctx, a)
	local Animal = svc("AnimalService")
	if not Animal then
		return "❌ AnimalService unavailable"
	end
	local action = tostring(a[1] or ""):lower()
	if action == "stop" then
		pcall(function()
			Animal:PauseSpawning()
		end)
		return "✅ Spawning paused"
	elseif action == "resume" then
		pcall(function()
			Animal:UnpauseSpawning()
		end)
		return "✅ Spawning resumed"
	end
	return "❌ Use 'stop' or 'resume'"
end)

reg("Conch", "autoskipglobal", function(ctx, a)
	local enable = toBool(a[1])
	local interval = toNumber(a[2])
	ReplicatedStorage:SetAttribute("AutoSkipGlobal", enable)
	if interval then
		ReplicatedStorage:SetAttribute("AutoSkipGlobalInterval", interval)
	end
	publish("AutoSkipGlobal", { enable = enable, interval = interval })
	return ("✅ Auto-skip (global): %s%s"):format(
		enable and "ON" or "OFF",
		interval and (" every " .. interval .. "s") or ""
	)
end)

reg("Cmdr", "help", function()
	return "Open the Admin Panel command list to browse all available commands."
end)

return Registry
