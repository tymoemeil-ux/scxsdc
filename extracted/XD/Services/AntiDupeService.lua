local AntiDupeService = {}

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

-- ============================================
-- CONFIGURATION
-- ============================================
local MAX_VIOLATIONS = 5
local DEFAULT_RATE_LIMIT = 0.5 -- 500ms minimum between actions
local LOCK_TIMEOUT = 30 -- Auto-release locks after 30 seconds

-- ============================================
-- STATE TRACKING
-- ============================================

-- Per-player operation locks: [userId] = { [operation] = { locked = true, timestamp = os.clock() } }
local playerLocks = {}

-- Per-player rate limiting: [userId] = { [actionType] = lastTimestamp }
local lastActionTime = {}

-- Per-player violation count: [userId] = count
local violationCount = {}

-- Global registry of active animal UIDs: [uid] = { owner = userId, podium = index, createdAt = os.time() }
local activeAnimalUIDs = {}

-- ============================================
-- LOCK MANAGEMENT
-- ============================================

-- Acquire an exclusive lock for a player+operation. Returns true if acquired.
-- If the player already holds the lock, returns false (prevents concurrent operations).
function AntiDupeService.AcquireLock(player, operation)
	if not player or not player.Parent then return false end
	local userId = player.UserId
	if not playerLocks[userId] then
		playerLocks[userId] = {}
	end

	-- Check for stale locks (auto-release after timeout)
	local existing = playerLocks[userId][operation]
	if existing then
		if os.clock() - existing.timestamp > LOCK_TIMEOUT then
			warn(string.format("[ANTI-DUPE] Auto-releasing stale lock for %s (%s) after %ds timeout",
				player.Name, operation, LOCK_TIMEOUT))
			playerLocks[userId][operation] = nil
		else
			AntiDupeService.LogViolation(player, "Concurrent " .. operation .. " attempt blocked")
			return false
		end
	end

	playerLocks[userId][operation] = {
		locked = true,
		timestamp = os.clock()
	}
	return true
end

-- Release a lock for a player+operation.
function AntiDupeService.ReleaseLock(player, operation)
	local userId = player and player.UserId
	if userId and playerLocks[userId] then
		playerLocks[userId][operation] = nil
	end
end

-- Check if a player currently holds a lock for an operation.
function AntiDupeService.HasLock(player, operation)
	local userId = player and player.UserId
	if not userId or not playerLocks[userId] then return false end
	return playerLocks[userId][operation] ~= nil
end

-- ============================================
-- RATE LIMITING
-- ============================================

-- Check if a player is allowed to perform an action (rate limited).
-- Returns true if allowed (and records the timestamp), false if rate limited.
function AntiDupeService.CheckRateLimit(player, actionType, cooldown)
	if not player or not player.Parent then return false end
	local userId = player.UserId
	cooldown = cooldown or DEFAULT_RATE_LIMIT

	if not lastActionTime[userId] then
		lastActionTime[userId] = {}
	end

	local now = os.clock()
	local last = lastActionTime[userId][actionType] or 0

	if now - last < cooldown then
		-- Don't log every rate limit hit (too noisy), just block silently
		return false
	end

	lastActionTime[userId][actionType] = now
	return true
end

-- ============================================
-- VIOLATION TRACKING
-- ============================================

function AntiDupeService.LogViolation(player, reason)
	if not player or not player.Parent then return end
	local userId = player.UserId
	violationCount[userId] = (violationCount[userId] or 0) + 1

	warn(string.format("[ANTI-DUPE] Violation #%d by %s (UserId: %d): %s",
		violationCount[userId], player.Name, userId, reason))

	if violationCount[userId] >= MAX_VIOLATIONS then
		warn(string.format("[ANTI-DUPE] Kicking %s for reaching %d violations",
			player.Name, violationCount[userId]))
		player:Kick("Suspicious activity detected. Please rejoin the game.")
		AntiDupeService.ClearPlayer(player)
	end
end

function AntiDupeService.GetViolationCount(player)
	if not player then return 0 end
	return violationCount[player.UserId] or 0
end

function AntiDupeService.ResetViolations(player)
	if player then
		violationCount[player.UserId] = 0
	end
end

-- ============================================
-- ANIMAL UID REGISTRY
-- ============================================

-- Generate a unique identifier for a new animal instance.
function AntiDupeService.GenerateUID()
	return HttpService:GenerateGUID(false)
end

-- Register a new animal UID in the global registry.
function AntiDupeService.RegisterAnimalUID(uid, ownerUserId, podiumIndex)
	if not uid or uid == "" then return end
	if activeAnimalUIDs[uid] then
		warn(string.format("[ANTI-DUPE] DUPLICATE UID DETECTED: %s already registered!", uid))
		return false
	end
	activeAnimalUIDs[uid] = {
		owner = ownerUserId,
		podium = podiumIndex,
		createdAt = os.time()
	}
	return true
end

-- Unregister an animal UID (when it's consumed or destroyed).
function AntiDupeService.UnregisterAnimalUID(uid)
	if uid then
		activeAnimalUIDs[uid] = nil
	end
end

-- Verify that a UID exists and belongs to the expected owner.
function AntiDupeService.VerifyAnimalUID(uid, expectedOwnerUserId)
	if not uid then return false end
	local entry = activeAnimalUIDs[uid]
	if not entry then
		return false
	end
	if expectedOwnerUserId and entry.owner ~= expectedOwnerUserId then
		warn(string.format("[ANTI-DUPE] UID ownership mismatch for %s: expected %s, got %s",
			uid, tostring(expectedOwnerUserId), tostring(entry.owner)))
		return false
	end
	return true
end

-- Transfer ownership of a UID to a new owner.
function AntiDupeService.TransferAnimalUID(uid, newOwnerUserId, newPodiumIndex)
	local entry = activeAnimalUIDs[uid]
	if not entry then
		warn(string.format("[ANTI-DUPE] Transfer attempted for unregistered UID: %s", tostring(uid)))
		return false
	end
	entry.owner = newOwnerUserId
	entry.podium = newPodiumIndex
	return true
end

-- ============================================
-- PODIUM LOCKING (shared across all services)
-- ============================================

-- Lock a player's podiums. Returns true if lock acquired.
-- Other services should call ArePodiumsLocked before modifying AnimalPodiums.
-- This also acquires the shared PodiumLock in playerLocks so all services are protected.
function AntiDupeService.LockPodiums(player, reason)
	if not player or not player.Parent then return false end
	local userId = player.UserId

	-- Check if the shared PodiumLock is already held by another operation
	if playerLocks[userId] and playerLocks[userId]["PodiumLock"] then
		local existing = playerLocks[userId]["PodiumLock"]
		if os.clock() - existing.timestamp > LOCK_TIMEOUT then
			playerLocks[userId]["PodiumLock"] = nil
			warn(string.format("[ANTI-DUPE] Auto-releasing stale podium lock for %s (held by %s) before LockPodiums",
				player.Name, existing.operation or "unknown"))
		else
			warn(string.format("[ANTI-DUPE] LockPodiums blocked for %s: PodiumLock held by %s",
				player.Name, existing.operation or "unknown"))
			return false
		end
	end

	if player:GetAttribute("PodiumsLocked") then
		warn(string.format("[ANTI-DUPE] Podiums already locked for %s (reason: %s)",
			player.Name, tostring(player:GetAttribute("PodiumsLockReason"))))
		return false
	end
	player:SetAttribute("PodiumsLocked", true)
	player:SetAttribute("PodiumsLockReason", reason or "unknown")

	-- Also acquire the shared PodiumLock so Fuse/Steal/Craft services are blocked
	if not playerLocks[userId] then
		playerLocks[userId] = {}
	end
	playerLocks[userId]["PodiumLock"] = {
		locked = true,
		timestamp = os.clock(),
		operation = reason or "LockPodiums"
	}
	return true
end

-- Unlock a player's podiums.
-- Also releases the shared PodiumLock in playerLocks.
function AntiDupeService.UnlockPodiums(player)
	if not player or not player.Parent then return end
	player:SetAttribute("PodiumsLocked", nil)
	player:SetAttribute("PodiumsLockReason", nil)
	-- Also release the shared PodiumLock
	local userId = player.UserId
	if userId and playerLocks[userId] then
		playerLocks[userId]["PodiumLock"] = nil
	end
end

-- Check if a player's podiums are currently locked.
-- Checks both the attribute and the shared PodiumLock.
function AntiDupeService.ArePodiumsLocked(player)
	if not player or not player.Parent then return false end
	if player:GetAttribute("PodiumsLocked") == true then return true end
	-- Also check the shared PodiumLock
	local userId = player.UserId
	if userId and playerLocks[userId] and playerLocks[userId]["PodiumLock"] then
		return true
	end
	return false
end

-- ============================================
-- PODIUM LOCK (Cross-Service Shared Lock)
-- ============================================
-- This is a SHARED lock that ALL services must acquire before modifying AnimalPodiums.
-- It prevents race conditions where two different services (Trade, Fuse, Steal, Craft)
-- modify podiums simultaneously, which is the primary dupe vector.
-- Uses a single lock key "PodiumLock" per player so all services compete for the same lock.

function AntiDupeService.AcquirePodiumLock(player, operationName)
	if not player or not player.Parent then return false end
	local userId = player.UserId

	-- Also check the PodiumsLocked attribute (set by TradeService.LockPodiums)
	if player:GetAttribute("PodiumsLocked") == true then
		warn(string.format("[ANTI-DUPE] AcquirePodiumLock blocked for %s: PodiumsLocked attribute set (reason: %s)",
			player.Name, tostring(player:GetAttribute("PodiumsLockReason"))))
		return false
	end

	if not playerLocks[userId] then
		playerLocks[userId] = {}
	end

	local existing = playerLocks[userId]["PodiumLock"]
	if existing then
		if os.clock() - existing.timestamp > LOCK_TIMEOUT then
			warn(string.format("[ANTI-DUPE] Auto-releasing stale podium lock for %s (held by %s) after %ds timeout",
				player.Name, existing.operation or "unknown", LOCK_TIMEOUT))
			playerLocks[userId]["PodiumLock"] = nil
		else
			-- Block silently - don't log a violation since concurrent attempts across services are expected
			return false
		end
	end

	playerLocks[userId]["PodiumLock"] = {
		locked = true,
		timestamp = os.clock(),
		operation = operationName or "unknown"
	}

	-- Also set the PodiumsLocked attribute so TradeService's ArePodiumsLocked check blocks AddBrainrot/RemoveBrainrot
	player:SetAttribute("PodiumsLocked", true)
	player:SetAttribute("PodiumsLockReason", operationName or "PodiumLock")

	return true
end

function AntiDupeService.ReleasePodiumLock(player)
	if not player or not player.Parent then return end
	local userId = player.UserId
	if userId and playerLocks[userId] then
		playerLocks[userId]["PodiumLock"] = nil
	end
	-- Also clear the PodiumsLocked attribute
	player:SetAttribute("PodiumsLocked", nil)
	player:SetAttribute("PodiumsLockReason", nil)
end

function AntiDupeService.HasPodiumLock(player)
	if not player or not player.Parent then return false end
	local userId = player.UserId
	if userId and playerLocks[userId] and playerLocks[userId]["PodiumLock"] then
		return true
	end
	-- Also check the PodiumsLocked attribute
	return player:GetAttribute("PodiumsLocked") == true
end

-- ============================================
-- CLEANUP
-- ============================================

function AntiDupeService.ClearPlayer(player)
	if not player then return end
	local userId = player.UserId
	playerLocks[userId] = nil
	lastActionTime[userId] = nil
	AntiDupeService.UnlockPodiums(player)
end

-- Clean up all UIDs for a specific owner (called when a player leaves).
function AntiDupeService.ClearOwnerUIDs(ownerUserId)
	for uid, entry in pairs(activeAnimalUIDs) do
		if entry.owner == ownerUserId then
			activeAnimalUIDs[uid] = nil
		end
	end
end

Players.PlayerRemoving:Connect(function(player)
	local userId = player.UserId
	playerLocks[userId] = nil
	lastActionTime[userId] = nil
	AntiDupeService.UnlockPodiums(player)
	-- Delay violation count reset to prevent quick rejoin abuse
	task.delay(60, function()
		violationCount[userId] = nil
	end)
end)

return AntiDupeService