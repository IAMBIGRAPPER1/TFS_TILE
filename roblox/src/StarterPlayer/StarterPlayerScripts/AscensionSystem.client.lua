-- TFS_TILE - Ascension System (1:1 port of web index.html:1872-1884)
-- 11 difficulty tiers (A0-A10). All accessible from start; meta tracks maxAscReached.
-- Public API: _G.TFS_ASC = { list, apply, byLevel }

local ASCENSION = {
	{ lv = 0,  desc = "Standard difficulty.",
		apply = function(m) end },
	{ lv = 1,  desc = "+10% enemy speed, +1 enemy/wave, +20% XP.",
		apply = function(m)
			m.enemySpeedMul = (m.enemySpeedMul or 1) * 1.1
			m.extraEnemies = (m.extraEnemies or 0) + 1
			m.xpMul = (m.xpMul or 1) * 1.2
		end },
	{ lv = 2,  desc = "+20% enemy speed, +2 enemies/wave, +40% XP.",
		apply = function(m)
			m.enemySpeedMul = (m.enemySpeedMul or 1) * 1.2
			m.extraEnemies = (m.extraEnemies or 0) + 2
			m.xpMul = (m.xpMul or 1) * 1.4
		end },
	{ lv = 3,  desc = "+30% speed, -1 life, +60% XP.",
		apply = function(m)
			m.enemySpeedMul = (m.enemySpeedMul or 1) * 1.3
			m.extraEnemies = (m.extraEnemies or 0) + 2
			m.startLives = math.max(1, (m.startLives or 3) - 1)
			m.xpMul = (m.xpMul or 1) * 1.6
		end },
	{ lv = 4,  desc = "+40% speed, -20% combo decay, +80% XP.",
		apply = function(m)
			m.enemySpeedMul = (m.enemySpeedMul or 1) * 1.4
			m.extraEnemies = (m.extraEnemies or 0) + 3
			m.comboDecay = (m.comboDecay or 4) * 0.8
			m.xpMul = (m.xpMul or 1) * 1.8
		end },
	{ lv = 5,  desc = "+50% speed, dash cd +0.3s, x2 XP.",
		apply = function(m)
			m.enemySpeedMul = (m.enemySpeedMul or 1) * 1.5
			m.extraEnemies = (m.extraEnemies or 0) + 3
			m.dashCd = (m.dashCd or 1.2) + 0.3
			m.xpMul = (m.xpMul or 1) * 2
		end },
	{ lv = 6,  desc = "+60% speed, +1 key needed/wave, x2.25 XP.",
		apply = function(m)
			m.enemySpeedMul = (m.enemySpeedMul or 1) * 1.6
			m.extraEnemies = (m.extraEnemies or 0) + 4
			m.keyReduction = (m.keyReduction or 0) - 1
			m.xpMul = (m.xpMul or 1) * 2.25
		end },
	{ lv = 7,  desc = "+70% speed, -1 life, x2.5 XP.",
		apply = function(m)
			m.enemySpeedMul = (m.enemySpeedMul or 1) * 1.7
			m.extraEnemies = (m.extraEnemies or 0) + 4
			m.startLives = math.max(1, (m.startLives or 3) - 1)
			m.xpMul = (m.xpMul or 1) * 2.5
		end },
	{ lv = 8,  desc = "+80% speed, no mid-run heals, x2.75 XP.",
		apply = function(m)
			m.enemySpeedMul = (m.enemySpeedMul or 1) * 1.8
			m.extraEnemies = (m.extraEnemies or 0) + 5
			m.noHeals = true
			m.xpMul = (m.xpMul or 1) * 2.75
		end },
	{ lv = 9,  desc = "+90% speed, bosses every 5 waves, x3 XP.",
		apply = function(m)
			m.enemySpeedMul = (m.enemySpeedMul or 1) * 1.9
			m.extraEnemies = (m.extraEnemies or 0) + 5
			m.bossFreq = 5
			m.xpMul = (m.xpMul or 1) * 3
		end },
	{ lv = 10, desc = "+100% speed, 1 life only, x4 XP. The ceiling.",
		apply = function(m)
			m.enemySpeedMul = (m.enemySpeedMul or 1) * 2
			m.extraEnemies = (m.extraEnemies or 0) + 6
			m.startLives = 1
			m.bossFreq = 5
			m.xpMul = (m.xpMul or 1) * 4
		end },
}

local function byLevel(lv)
	return ASCENSION[lv + 1] or ASCENSION[1]
end

local function applyAsc(lv, runMods)
	local a = byLevel(lv)
	a.apply(runMods)
end

_G.TFS_ASC = {
	list = ASCENSION,
	byLevel = byLevel,
	apply = applyAsc,
}

print("[TFS] Ascension system ready - 11 tiers (A0-A10)")
