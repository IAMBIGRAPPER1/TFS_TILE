-- TFS_TILE - Achievements (1:1 port of web index.html:2010-2050)
-- ModuleScript shared between server (MetaSave grants XP authoritatively)
-- and client (AchievementToast UI + AchievementSystem queries).
--
-- Each entry: { id, name, desc, xp, check(runStats, meta) -> bool, unlocks? }
-- runStats = { wave, score, maxCombo, bossKills, ascension, dashesUsed, hitsTaken, grazes }
-- meta     = { bestWave, bestScore, maxCombo, bossKills, totalRuns, xp, achUnlocked, ... }

local M = {}

M.LIST = {
	{ id = "wave5",       name = "SURVEYOR",      desc = "Reach wave 5.",                   xp = 100,
		check = function(r, m) return (m.bestWave or 0) >= 5 end },
	{ id = "wave10",      name = "TENFOLD",       desc = "Reach wave 10.",                  xp = 250,
		check = function(r, m) return (m.bestWave or 0) >= 10 end },
	{ id = "wave20",      name = "VETERAN",       desc = "Reach wave 20.",                  xp = 500,
		check = function(r, m) return (m.bestWave or 0) >= 20 end },
	{ id = "wave40",      name = "ASCENDED",      desc = "Reach wave 40.",                  xp = 1200,
		check = function(r, m) return (m.bestWave or 0) >= 40 end },
	{ id = "combo4",      name = "MOMENTUM",      desc = "Reach x4 combo.",                 xp = 80,
		check = function(r, m) return (r.maxCombo or 0) >= 4 end },
	{ id = "combo8",      name = "FLOW STATE",    desc = "Reach x8 combo.",                 xp = 200,
		check = function(r, m) return (r.maxCombo or 0) >= 8 end },
	{ id = "combo16",     name = "TRANSCENDENT",  desc = "Reach x16 combo.",                xp = 500,
		check = function(r, m) return (r.maxCombo or 0) >= 16 end },
	{ id = "score5k",     name = "COLLECTOR",     desc = "Score 5,000 in one run.",         xp = 100,
		check = function(r, m) return (r.score or 0) >= 5000 end },
	{ id = "score25k",    name = "HOARDER",       desc = "Score 25,000 in one run.",        xp = 300,
		check = function(r, m) return (r.score or 0) >= 25000 end },
	{ id = "score100k",   name = "ARCHON",        desc = "Score 100,000 in one run.",       xp = 900,
		check = function(r, m) return (r.score or 0) >= 100000 end },
	{ id = "nodash",      name = "GROUNDED",      desc = "Clear wave 3 without dashing.",   xp = 150,
		check = function(r, m) return (r.wave or 0) >= 4 and (r.dashesUsed or 0) == 0 end },
	{ id = "nohit",       name = "UNTOUCHED",     desc = "Reach wave 5 without taking damage.", xp = 300,
		check = function(r, m) return (r.hitsTaken or 0) == 0 and (r.wave or 0) >= 5 end },
	{ id = "grazer",      name = "THREAD NEEDLE", desc = "Graze 30 times in one run.",      xp = 200,
		unlocks = "cardParadox",
		check = function(r, m) return (r.grazes or 0) >= 30 end },
	{ id = "boss1",       name = "BOSS SLAYER",   desc = "Defeat your first boss.",         xp = 300,
		check = function(r, m) return (m.bossKills or 0) >= 1 end },
	{ id = "boss3",       name = "BOSS HUNTER",   desc = "Defeat 3 bosses total.",          xp = 600,
		check = function(r, m) return (m.bossKills or 0) >= 3 end },
	{ id = "runs10",      name = "PERSISTENT",    desc = "Complete 10 runs.",               xp = 150,
		check = function(r, m) return (m.totalRuns or 0) >= 10 end },
	{ id = "runs50",      name = "OBSESSED",      desc = "Complete 50 runs.",               xp = 800,
		check = function(r, m) return (m.totalRuns or 0) >= 50 end },
	{ id = "daily3",      name = "DAILY GRIND",   desc = "Complete 3 daily challenges.",    xp = 400,
		unlocks = "cardSeer",
		check = function(r, m)
			local n = 0
			if m.stats and m.stats.dailyDays then
				for _ in pairs(m.stats.dailyDays) do n = n + 1 end
			end
			return n >= 3
		end },
	{ id = "fullsp",      name = "OMNISCIENT",    desc = "Max out every skill (30 SP).",    xp = 1500,
		check = function(r, m)
			-- Wave 12 lights this up. Until then: skills table empty/missing → false.
			if not m.skills then return false end
			local SKILL_MAX = { life = 2, speed = 2, dash = 2, graze = 2, combo = 2, magnet = 1, grit = 1, survive = 1 }
			for id, mx in pairs(SKILL_MAX) do
				if (m.skills[id] or 0) < mx then return false end
			end
			return true
		end },
	{ id = "anthem",      name = "ANTHEMBOUND",   desc = "Unlock the full TFS_TILE anthem.", xp = 2000,
		unlocks = "cardAnthem",
		check = function(r, m) return (m.bestWave or 0) >= 40 end },
	{ id = "singularity", name = "SINGULARITY",   desc = "Score 1,000,000 in one run. The math breaks down here.", xp = 3000,
		unlocks = "cardEventHorizon",
		check = function(r, m) return (r.score or 0) >= 1000000 or (m.bestScore or 0) >= 1000000 end },
}

function M.byId(id)
	for _, a in ipairs(M.LIST) do
		if a.id == id then return a end
	end
	return nil
end

function M.isUnlocked(achId, meta)
	return meta and meta.achUnlocked and meta.achUnlocked[achId] ~= nil
end

-- Server-authoritative grant. Called from MetaSave end-of-run handler.
-- Mutates `meta` in place: marks achUnlocked, adds xp. Returns list of newly-unlocked entries.
function M.checkAll(runStats, meta)
	meta.achUnlocked = meta.achUnlocked or {}
	local newly = {}
	for _, a in ipairs(M.LIST) do
		if not meta.achUnlocked[a.id] then
			local ok, result = pcall(a.check, runStats or {}, meta)
			if ok and result then
				meta.achUnlocked[a.id] = { at = os.time() }
				meta.xp = (meta.xp or 0) + a.xp
				table.insert(newly, { id = a.id, name = a.name, desc = a.desc, xp = a.xp, unlocks = a.unlocks })
			end
		end
	end
	return newly
end

return M
