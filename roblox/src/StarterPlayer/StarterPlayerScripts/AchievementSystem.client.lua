-- TFS_TILE - Achievement System (client-side facade)
-- Loads the shared ACHIEVEMENTS data so UI code (CharSelect, CardDraft, Toast)
-- can query unlock state and resolve descriptions without a server round-trip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AchievementsData = require(ReplicatedStorage:WaitForChild("AchievementsData"))

_G.TFS_ACH = AchievementsData

print("[TFS] Achievement system ready - " .. #AchievementsData.LIST .. " achievements")
