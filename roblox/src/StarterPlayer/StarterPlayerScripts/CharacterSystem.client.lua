-- TFS_TILE - Character System (1:1 port of web index.html:1704-1735)
-- Characters apply stat deltas to a runMods table. Unlock conditions read from _G.TFS_META.
-- Public API: _G.TFS_CHARS = { list, byId, isUnlocked, apply }

local CHARACTERS = {
	{
		id = "tfs", name = "TFS_TILE", icon = "◼",
		desc = "Balanced. The standard.",
		hint = "",
		unlock = function(meta) return true end,
		apply = function(r) end,
		color = Color3.fromRGB(122, 230, 255),
	},
	{
		id = "swift", name = "SWIFT", icon = "»",
		desc = "+25% speed. +shorter dash cd. -1 life.",
		hint = "REACH WAVE 5",
		unlock = function(meta) return (meta and meta.bestWave or 0) >= 5 end,
		apply = function(r)
			r.speedMul = (r.speedMul or 1) * 1.25
			r.dashCd = (r.dashCd or 1.2) - 0.3
			r.startLives = math.max(1, (r.startLives or 3) - 1)
		end,
		color = Color3.fromRGB(180, 255, 120),
	},
	{
		id = "heavy", name = "HEAVY", icon = "█",
		desc = "+2 lives. Always has shield. -15% speed.",
		hint = "DEFEAT A BOSS",
		unlock = function(meta) return (meta and meta.bossKills or 0) >= 1 end,
		apply = function(r)
			r.startLives = (r.startLives or 3) + 2
			r.shield = true
			r.speedMul = (r.speedMul or 1) * 0.85
		end,
		color = Color3.fromRGB(160, 180, 220),
	},
	{
		id = "echo", name = "ECHO", icon = "◊",
		desc = "Keys worth x1.5. Waves need +1 key.",
		hint = "REACH x16 COMBO",
		unlock = function(meta) return (meta and meta.maxCombo or 0) >= 16 end,
		apply = function(r)
			r.scoreMul = (r.scoreMul or 1) * 1.5
			r.keyReduction = (r.keyReduction or 0) - 1
		end,
		color = Color3.fromRGB(200, 180, 255),
	},
}

local function byId(id)
	for _, c in ipairs(CHARACTERS) do
		if c.id == id then return c end
	end
	return CHARACTERS[1]
end

local function isUnlocked(c, meta)
	local ok, result = pcall(function() return c.unlock(meta) end)
	return ok and result or false
end

local function applyChar(id, runMods)
	local c = byId(id)
	c.apply(runMods)
end

_G.TFS_CHARS = {
	list = CHARACTERS,
	byId = byId,
	isUnlocked = isUnlocked,
	apply = applyChar,
}

print("[TFS] Character system ready - 4 characters")
