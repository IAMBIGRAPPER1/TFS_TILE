-- TFS_TILE - Meta Save (Phase 9 server-side persistence)
-- Mirrors the web version's localStorage["tfs_tile_meta_v5"] schema, per-player.
-- DataStore key: TFS_META_v5/<userId>.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local STORE = DataStoreService:GetDataStore("TFS_META_v5")
local AchievementsData = require(ReplicatedStorage:WaitForChild("AchievementsData"))
local SkillsData = require(ReplicatedStorage:WaitForChild("SkillsData"))

local DEFAULT_META = {
	xp = 0,
	bestWave = 0,
	bestScore = 0,
	maxCombo = 0,
	bossKills = 0,
	totalRuns = 0,
	selectedChar = "tfs",
	selectedAsc = 0,
	maxAscReached = 0,
	achUnlocked = {},
	lastSavedAt = 0,
}

-- RemoteEvents
local function ensureRemote(name)
	local r = ReplicatedStorage:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = ReplicatedStorage
	end
	return r
end

local saveEvt    = ensureRemote("TFS_Save")          -- client → server: end-of-run stats
local loadEvt    = ensureRemote("TFS_LoadMeta")      -- server → client: meta payload
local achEvt     = ensureRemote("TFS_AchUnlocked")   -- server → client: newly-unlocked achievements
local skillUpEvt = ensureRemote("TFS_SkillUp")       -- client → server: skill upgrade request

local function loadMeta(userId)
	local key = tostring(userId)
	local ok, raw = pcall(function() return STORE:GetAsync(key) end)
	if ok and type(raw) == "table" then
		-- Merge with defaults so new fields don't crash old saves
		local merged = {}
		for k, v in pairs(DEFAULT_META) do merged[k] = v end
		for k, v in pairs(raw) do merged[k] = v end
		merged.achUnlocked = merged.achUnlocked or {}
		return merged
	end
	-- Fresh / failed load — return defaults
	local fresh = {}
	for k, v in pairs(DEFAULT_META) do fresh[k] = v end
	fresh.achUnlocked = {}
	return fresh
end

local function saveMeta(userId, meta)
	local key = tostring(userId)
	meta.lastSavedAt = os.time()
	local ok, err = pcall(function() STORE:SetAsync(key, meta) end)
	if not ok then warn("[TFS_META] save failed for "..key..": "..tostring(err)) end
	return ok
end

-- Track in-memory per-player meta
local cache = {}

Players.PlayerAdded:Connect(function(plr)
	local meta = loadMeta(plr.UserId)
	cache[plr.UserId] = meta
	-- Wave 10: backfill achievements that match prior progress (no run-stats payload)
	local backfilled = AchievementsData.checkAll({}, meta)
	-- Wait briefly for client scripts to wire up listeners, then push meta + any backfill toasts
	task.wait(2)
	loadEvt:FireClient(plr, meta)
	if #backfilled > 0 then
		for _, a in ipairs(backfilled) do
			print(string.format("[TFS_META] %s backfilled: %s (+%d XP)", plr.Name, a.name, a.xp))
		end
		achEvt:FireClient(plr, backfilled)
	end
end)

Players.PlayerRemoving:Connect(function(plr)
	local meta = cache[plr.UserId]
	if meta then saveMeta(plr.UserId, meta) end
	cache[plr.UserId] = nil
end)

-- Catch end-of-run save fired by DeathScreen
saveEvt.OnServerEvent:Connect(function(plr, runStats)
	if type(runStats) ~= "table" then return end
	local meta = cache[plr.UserId]
	if not meta then meta = loadMeta(plr.UserId); cache[plr.UserId] = meta end

	meta.totalRuns = (meta.totalRuns or 0) + 1
	meta.bestWave = math.max(meta.bestWave or 0, tonumber(runStats.wave) or 0)
	meta.bestScore = math.max(meta.bestScore or 0, tonumber(runStats.score) or 0)
	meta.maxCombo = math.max(meta.maxCombo or 0, tonumber(runStats.maxCombo) or 0)
	meta.bossKills = (meta.bossKills or 0) + (tonumber(runStats.bossKills) or 0)
	meta.xp = (meta.xp or 0) + math.floor((tonumber(runStats.score) or 0) / 100)
	if tonumber(runStats.ascension) then
		meta.maxAscReached = math.max(meta.maxAscReached or 0, tonumber(runStats.ascension))
	end

	-- Wave 10: check + grant achievements (server-authoritative XP)
	local newly = AchievementsData.checkAll(runStats, meta)
	if #newly > 0 then
		for _, a in ipairs(newly) do
			print(string.format("[TFS_META] %s unlocked: %s (+%d XP)", plr.Name, a.name, a.xp))
		end
		achEvt:FireClient(plr, newly)
	end

	saveMeta(plr.UserId, meta)
	-- Send updated meta back so client can re-render unlocks
	loadEvt:FireClient(plr, meta)
end)

-- Wave 12: skill upgrade handler (server-authoritative)
skillUpEvt.OnServerEvent:Connect(function(plr, skillId)
	if type(skillId) ~= "string" then return end
	local meta = cache[plr.UserId]
	if not meta then meta = loadMeta(plr.UserId); cache[plr.UserId] = meta end
	meta.skills = meta.skills or {}
	local skill = SkillsData.byId(skillId)
	if not skill then return end
	local rank = meta.skills[skillId] or 0
	if rank >= skill.max then return end
	local cost = skill.cost[rank + 1]
	if not cost then return end
	if (meta.xp or 0) < cost then return end
	meta.xp = meta.xp - cost
	meta.skills[skillId] = rank + 1
	-- Re-check fullsp achievement (might unlock now)
	local newly = AchievementsData.checkAll({}, meta)
	saveMeta(plr.UserId, meta)
	loadEvt:FireClient(plr, meta)
	if #newly > 0 then
		for _, a in ipairs(newly) do
			print(string.format("[TFS_META] %s unlocked: %s (+%d XP)", plr.Name, a.name, a.xp))
		end
		achEvt:FireClient(plr, newly)
	end
	print(string.format("[TFS_META] %s upgraded %s to rank %d (-%d SP, %d remaining)",
		plr.Name, skill.name, rank + 1, cost, meta.xp))
end)

print("[TFS_TILE] Meta save server initialized")
