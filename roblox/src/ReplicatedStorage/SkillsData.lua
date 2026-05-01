-- TFS_TILE - Skills (1:1 port of web index.html:1990-1999)
-- ModuleScript shared between server (validates skill-up costs) and
-- client (SkillTree UI + applyAll on run start).
-- Total SP to fully max: 30. Currency = meta.xp (spendable).

local M = {}

M.LIST = {
	{ id = "life",    name = "VITALITY",     max = 2, cost = {3, 6}, desc = "Start each run with +1 extra life." },
	{ id = "speed",   name = "SWIFTNESS",    max = 2, cost = {2, 4}, desc = "Base movement speed +5% per rank." },
	{ id = "dash",    name = "DASH MASTERY", max = 2, cost = {3, 5}, desc = "Dash cooldown -0.2s per rank." },
	{ id = "graze",   name = "KEEN EDGE",    max = 2, cost = {2, 4}, desc = "Graze radius +4 per rank." },
	{ id = "combo",   name = "MEMORY",       max = 2, cost = {2, 4}, desc = "Combo timer +0.8s per rank." },
	{ id = "magnet",  name = "ATTRACTION",   max = 1, cost = {4},    desc = "Permanent 40px key magnet." },
	{ id = "grit",    name = "GRIT",         max = 1, cost = {5},    desc = "First hit each run deals no damage." },
	{ id = "survive", name = "SURVIVOR",     max = 1, cost = {4},    desc = "Every 5 waves cleared: +1 life (cap 5)." },
}

function M.byId(id)
	for _, s in ipairs(M.LIST) do
		if s.id == id then return s end
	end
	return nil
end

function M.getRank(meta, id)
	if not (meta and meta.skills) then return 0 end
	return meta.skills[id] or 0
end

function M.nextCost(meta, id)
	local s = M.byId(id)
	if not s then return nil end
	local r = M.getRank(meta, id)
	if r >= s.max then return nil end
	return s.cost[r + 1]
end

-- Apply all owned ranks to a fresh runMods table. Called at run start
-- BEFORE character/ascension apply (so per-character bonuses stack on top).
function M.applyAll(meta, runMods)
	if not (meta and meta.skills) then return end
	for _, s in ipairs(M.LIST) do
		local rank = meta.skills[s.id] or 0
		for _ = 1, rank do
			if s.id == "life" then
				runMods.startLives = (runMods.startLives or 3) + 1
			elseif s.id == "speed" then
				runMods.speedMul = (runMods.speedMul or 1) * 1.05
			elseif s.id == "dash" then
				runMods.dashCd = (runMods.dashCd or 1.2) - 0.2
			elseif s.id == "graze" then
				runMods.grazeBonus = (runMods.grazeBonus or 0) + 4
			elseif s.id == "combo" then
				runMods.comboDecay = (runMods.comboDecay or 4) + 0.8
			elseif s.id == "magnet" then
				runMods.magnet = math.max(runMods.magnet or 0, 40)
			elseif s.id == "grit" then
				runMods.shield = true
			elseif s.id == "survive" then
				runMods.survivor = true
			end
		end
	end
end

return M
