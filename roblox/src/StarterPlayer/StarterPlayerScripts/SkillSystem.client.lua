-- TFS_TILE - Skill System (client-side facade)
-- Loads the shared SKILLS data so UI (SkillTree, CharSelect) can query rank
-- + cost without a server round-trip. CharSelect.applyAndStart calls
-- SkillSystem.applyAll BEFORE character/ascension to stack bonuses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SkillsData = require(ReplicatedStorage:WaitForChild("SkillsData"))

_G.TFS_SKILLS = SkillsData

print("[TFS] Skill system ready - " .. #SkillsData.LIST .. " skills (30 SP to max)")
