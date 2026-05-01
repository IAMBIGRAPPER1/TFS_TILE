-- TFS_TILE - Meta Client (Phase 9 client-side meta cache)
-- Receives meta from server on join + after each save.
-- Public: _G.TFS_META (table), _G.TFS_META_READY (BindableEvent fired on first load).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
}

_G.TFS_META = DEFAULT_META

local readyEvt = Instance.new("BindableEvent")
_G.TFS_META_READY = readyEvt
local firstLoad = true

local function waitForRemote(name, timeout)
	local t = 0
	while t < (timeout or 10) do
		local r = ReplicatedStorage:FindFirstChild(name)
		if r then return r end
		task.wait(0.2)
		t = t + 0.2
	end
	return nil
end

task.spawn(function()
	local loadEvt = waitForRemote("TFS_LoadMeta", 10)
	if not loadEvt then
		warn("[TFS] TFS_LoadMeta RemoteEvent not found — running with default meta")
		readyEvt:Fire(_G.TFS_META)
		return
	end
	loadEvt.OnClientEvent:Connect(function(meta)
		if type(meta) ~= "table" then return end
		_G.TFS_META = meta
		if firstLoad then
			firstLoad = false
			readyEvt:Fire(meta)
		else
			-- Subsequent updates (after save) — also fire so UI can re-render unlocks
			readyEvt:Fire(meta)
		end
	end)
end)

print("[TFS] Meta client ready (waiting for server load)")
