-- TFS_TILE - Character + Ascension Selection (Phase 9)
-- Reads CHARACTERS from _G.TFS_CHARS and ASCENSION from _G.TFS_ASC.
-- Renders unlocks based on _G.TFS_META (loaded by MetaClient).
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

if not _G.TFS_HUD then _G.TFS_HUD = {} end

-- Wait for character/ascension systems to load (best-effort)
local function waitFor(globalName, timeout)
	local t = 0
	while t < (timeout or 5) do
		if _G[globalName] then return _G[globalName] end
		task.wait(0.1); t = t + 0.1
	end
	return nil
end

local CHARS_API = waitFor("TFS_CHARS", 5)
local ASC_API = waitFor("TFS_ASC", 5)

local gui = Instance.new("ScreenGui")
gui.Name = "CharSelectGUI"; gui.ResetOnSpawn = false; gui.DisplayOrder = 12; gui.Parent = pg

local overlay = Instance.new("Frame")
overlay.Size = UDim2.new(1, 0, 1, 0)
overlay.BackgroundColor3 = Color3.fromRGB(5, 5, 16)
overlay.BackgroundTransparency = 0.04
overlay.BorderSizePixel = 0
overlay.Visible = true
overlay.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 400, 0, 50)
title.Position = UDim2.new(0.5, -200, 0.05, 0)
title.BackgroundTransparency = 1
title.Text = "TFS_TILE"
title.TextColor3 = Color3.fromRGB(122, 230, 255)
title.Font = Enum.Font.Code; title.TextSize = 44
title.Parent = overlay

local sub = Instance.new("TextLabel")
sub.Size = UDim2.new(0, 300, 0, 20)
sub.Position = UDim2.new(0.5, -150, 0.05, 55)
sub.BackgroundTransparency = 1
sub.Text = "SELECT YOUR TILE"
sub.TextColor3 = Color3.fromRGB(136, 136, 136)
sub.Font = Enum.Font.Code; sub.TextSize = 14
sub.Parent = overlay

-- Character row
local charRow = Instance.new("Frame")
charRow.Size = UDim2.new(0, 560, 0, 200)
charRow.Position = UDim2.new(0.5, -280, 0.2, 0)
charRow.BackgroundTransparency = 1
charRow.Parent = overlay

local charLayout = Instance.new("UIListLayout")
charLayout.FillDirection = Enum.FillDirection.Horizontal
charLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
charLayout.Padding = UDim.new(0, 14)
charLayout.Parent = charRow

-- Ascension section header
local ascHeader = Instance.new("TextLabel")
ascHeader.Size = UDim2.new(0, 300, 0, 18)
ascHeader.Position = UDim2.new(0.5, -150, 0.55, 0)
ascHeader.BackgroundTransparency = 1
ascHeader.Text = "ASCENSION"
ascHeader.TextColor3 = Color3.fromRGB(255, 216, 107)
ascHeader.Font = Enum.Font.Code; ascHeader.TextSize = 14
ascHeader.Parent = overlay

-- Ascension row
local ascRow = Instance.new("Frame")
ascRow.Size = UDim2.new(0, 660, 0, 36)
ascRow.Position = UDim2.new(0.5, -330, 0.6, 0)
ascRow.BackgroundTransparency = 1
ascRow.Parent = overlay

local ascLayout = Instance.new("UIListLayout")
ascLayout.FillDirection = Enum.FillDirection.Horizontal
ascLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
ascLayout.Padding = UDim.new(0, 4)
ascLayout.Parent = ascRow

-- Ascension description label
local ascDesc = Instance.new("TextLabel")
ascDesc.Size = UDim2.new(0, 600, 0, 30)
ascDesc.Position = UDim2.new(0.5, -300, 0.68, 0)
ascDesc.BackgroundTransparency = 1
ascDesc.Text = "A0 — Standard difficulty."
ascDesc.TextColor3 = Color3.fromRGB(180, 180, 200)
ascDesc.Font = Enum.Font.Code; ascDesc.TextSize = 12
ascDesc.TextWrapped = true
ascDesc.Parent = overlay

-- START button
local startBtn = Instance.new("TextButton")
startBtn.Size = UDim2.new(0, 200, 0, 44)
startBtn.Position = UDim2.new(0.5, -210, 0.78, 0)
startBtn.BackgroundColor3 = Color3.fromRGB(5, 5, 16)
startBtn.BackgroundTransparency = 0.2
startBtn.Text = "START"
startBtn.TextColor3 = Color3.fromRGB(122, 230, 255)
startBtn.Font = Enum.Font.Code; startBtn.TextSize = 18
startBtn.Parent = overlay

local startStroke = Instance.new("UIStroke")
startStroke.Color = Color3.fromRGB(122, 230, 255); startStroke.Thickness = 2
startStroke.Parent = startBtn
local startCorner = Instance.new("UICorner")
startCorner.CornerRadius = UDim.new(0, 4); startCorner.Parent = startBtn

-- Wave 12: SKILLS button (opens SkillTree overlay)
local skillsBtn = Instance.new("TextButton")
skillsBtn.Size = UDim2.new(0, 200, 0, 44)
skillsBtn.Position = UDim2.new(0.5, 10, 0.78, 0)
skillsBtn.BackgroundColor3 = Color3.fromRGB(5, 5, 16)
skillsBtn.BackgroundTransparency = 0.2
skillsBtn.Text = "SKILLS"
skillsBtn.TextColor3 = Color3.fromRGB(255, 216, 107)
skillsBtn.Font = Enum.Font.Code; skillsBtn.TextSize = 18
skillsBtn.Parent = overlay
local skillsStroke = Instance.new("UIStroke")
skillsStroke.Color = Color3.fromRGB(255, 216, 107); skillsStroke.Thickness = 2
skillsStroke.Parent = skillsBtn
local skillsCorner = Instance.new("UICorner")
skillsCorner.CornerRadius = UDim.new(0, 4); skillsCorner.Parent = skillsBtn
skillsBtn.MouseButton1Click:Connect(function()
	overlay.Visible = false
	if _G.TFS_SKILLTREE then _G.TFS_SKILLTREE.show() end
end)

-- Selection state
local selectedChar = "tfs"
local selectedAsc = 0
local charBtns = {}    -- id -> TextButton
local ascBtns = {}     -- lv -> TextButton

local function refreshSelections()
	-- Highlight selected character
	for id, btn in pairs(charBtns) do
		local stroke = btn:FindFirstChildOfClass("UIStroke")
		if id == selectedChar then
			if stroke then stroke.Thickness = 4 end
			btn.BackgroundTransparency = 0.05
		else
			if stroke then stroke.Thickness = 2 end
			btn.BackgroundTransparency = 0.1
		end
	end
	-- Highlight selected ascension
	for lv, btn in pairs(ascBtns) do
		local stroke = btn:FindFirstChildOfClass("UIStroke")
		if lv == selectedAsc then
			if stroke then stroke.Thickness = 3 end
			btn.BackgroundTransparency = 0.05
		else
			if stroke then stroke.Thickness = 1 end
			btn.BackgroundTransparency = 0.3
		end
	end
	-- Update ascension description
	if ASC_API then
		local a = ASC_API.byLevel(selectedAsc)
		ascDesc.Text = string.format("A%d — %s", selectedAsc, a.desc)
	end
end

local function buildCharRow()
	for _, child in ipairs(charRow:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	charBtns = {}
	if not CHARS_API then
		-- Fallback: minimal default if CharacterSystem missing
		return
	end
	for _, ch in ipairs(CHARS_API.list) do
		local locked = not CHARS_API.isUnlocked(ch, _G.TFS_META)
		local btn = Instance.new("TextButton")
		btn.Name = "Char_" .. ch.id
		btn.Size = UDim2.new(0, 125, 0, 190)
		btn.BackgroundColor3 = Color3.fromRGB(20, 20, 40)
		btn.BackgroundTransparency = 0.1
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.Parent = charRow

		local stroke = Instance.new("UIStroke")
		stroke.Color = locked and Color3.fromRGB(70, 70, 90) or ch.color
		stroke.Thickness = 2
		stroke.Parent = btn

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6); corner.Parent = btn

		local icon = Instance.new("TextLabel")
		icon.Size = UDim2.new(0, 50, 0, 50)
		icon.Position = UDim2.new(0.5, -25, 0, 14)
		icon.BackgroundTransparency = 1
		icon.Text = ch.icon
		icon.TextColor3 = locked and Color3.fromRGB(80, 80, 100) or ch.color
		icon.Font = Enum.Font.Code; icon.TextSize = 36
		icon.Parent = btn

		local nm = Instance.new("TextLabel")
		nm.Size = UDim2.new(1, -10, 0, 18)
		nm.Position = UDim2.new(0, 5, 0, 70)
		nm.BackgroundTransparency = 1
		nm.Text = ch.name
		nm.TextColor3 = locked and Color3.fromRGB(120, 120, 140) or Color3.fromRGB(255, 255, 255)
		nm.Font = Enum.Font.Code; nm.TextSize = 14
		nm.Parent = btn

		local desc = Instance.new("TextLabel")
		desc.Size = UDim2.new(1, -10, 0, 70)
		desc.Position = UDim2.new(0, 5, 0, 95)
		desc.BackgroundTransparency = 1
		desc.Text = locked and ("LOCKED\n" .. (ch.hint or "")) or ch.desc
		desc.TextColor3 = locked and Color3.fromRGB(150, 100, 100) or Color3.fromRGB(180, 180, 180)
		desc.Font = Enum.Font.Code; desc.TextSize = 11; desc.TextWrapped = true
		desc.Parent = btn

		charBtns[ch.id] = btn
		btn.MouseButton1Click:Connect(function()
			if locked then return end
			selectedChar = ch.id
			refreshSelections()
		end)
	end
end

local function buildAscRow()
	for _, child in ipairs(ascRow:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	ascBtns = {}
	if not ASC_API then return end
	local maxReached = (_G.TFS_META and _G.TFS_META.maxAscReached) or 0
	for _, a in ipairs(ASC_API.list) do
		local lv = a.lv
		local locked = lv > maxReached
		local btn = Instance.new("TextButton")
		btn.Name = "Asc_" .. lv
		btn.Size = UDim2.new(0, 50, 0, 30)
		btn.BackgroundColor3 = Color3.fromRGB(20, 20, 40)
		btn.BackgroundTransparency = 0.3
		btn.Text = "A" .. lv
		btn.TextColor3 = locked and Color3.fromRGB(70, 70, 90) or Color3.fromRGB(255, 216, 107)
		btn.Font = Enum.Font.Code; btn.TextSize = 14
		btn.AutoButtonColor = false
		btn.Parent = ascRow

		local stroke = Instance.new("UIStroke")
		stroke.Color = locked and Color3.fromRGB(60, 60, 80) or Color3.fromRGB(255, 216, 107)
		stroke.Thickness = 1
		stroke.Parent = btn

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 3); corner.Parent = btn

		ascBtns[lv] = btn
		btn.MouseButton1Click:Connect(function()
			if locked then return end
			selectedAsc = lv
			refreshSelections()
		end)
	end
end

local function rebuildAll()
	-- Pre-select from meta if present
	if _G.TFS_META then
		selectedChar = _G.TFS_META.selectedChar or "tfs"
		selectedAsc = _G.TFS_META.selectedAsc or 0
	end
	buildCharRow()
	buildAscRow()
	refreshSelections()
end

rebuildAll()

-- Re-render whenever meta changes (after-save updates from server)
if _G.TFS_META_READY then
	_G.TFS_META_READY.Event:Connect(function()
		rebuildAll()
	end)
end

local function applyAndStart()
	-- Verify selected char is unlocked (defense in depth)
	if CHARS_API then
		local c = CHARS_API.byId(selectedChar)
		if not CHARS_API.isUnlocked(c, _G.TFS_META) then
			selectedChar = "tfs"
		end
	end

	-- Reset _G.TFS_MODS to baseline
	if not _G.TFS_MODS then _G.TFS_MODS = {} end
	for k in pairs(_G.TFS_MODS) do _G.TFS_MODS[k] = nil end
	_G.TFS_MODS.speedMul = 1
	_G.TFS_MODS.scoreMul = 1
	_G.TFS_MODS.xpMul = 1
	_G.TFS_MODS.dashCd = 1.2
	_G.TFS_MODS.comboDecay = 4
	_G.TFS_MODS.startLives = 3
	_G.TFS_MODS.startInvuln = 0
	_G.TFS_MODS.magnet = 0
	_G.TFS_MODS.keyReduction = 0
	_G.TFS_MODS.extraEnemies = 0
	_G.TFS_MODS.enemySpeedMul = 1
	_G.TFS_MODS.bossFreq = 10
	_G.TFS_MODS.shield = false
	_G.TFS_MODS.noHeals = false

	-- Apply skills first (baseline), then character on top, then ascension on top
	if _G.TFS_SKILLS then _G.TFS_SKILLS.applyAll(_G.TFS_META, _G.TFS_MODS) end
	if CHARS_API then CHARS_API.apply(selectedChar, _G.TFS_MODS) end
	if ASC_API then ASC_API.apply(selectedAsc, _G.TFS_MODS) end

	-- Push lives to HUD
	_G.TFS_HUD.lives = _G.TFS_MODS.startLives or 3
	_G.TFS_HUD.selectedChar = selectedChar
	_G.TFS_HUD.selectedAsc = selectedAsc

	-- Update meta (server will save on next end-of-run)
	if _G.TFS_META then
		_G.TFS_META.selectedChar = selectedChar
		_G.TFS_META.selectedAsc = selectedAsc
	end

	-- Set cube color to character color
	local cube = workspace:FindFirstChild("TFS_Cube")
	if cube and CHARS_API then
		local c = CHARS_API.byId(selectedChar)
		cube.Color = c.color
	end

	overlay.Visible = false
	if _G.TFS_AUDIO then _G.TFS_AUDIO.play("sfx_card") end

	-- Trigger wave 1 start
	_G.TFS_HUD._waveStarted = true
	_G.TFS_HUD.invuln = true
	if _G.TFS_WAVE and _G.TFS_WAVE.startWave then
		_G.TFS_WAVE.startWave(1)
	end
	task.delay(1.5, function()
		if _G.TFS_HUD then _G.TFS_HUD.invuln = false end
	end)
end

startBtn.MouseButton1Click:Connect(applyAndStart)

-- Show on restart too
_G.TFS_CHARSELECT = {
	show = function()
		rebuildAll()
		overlay.Visible = true
	end,
}

print("[TFS] Character select ready (Phase 9: " .. (CHARS_API and #CHARS_API.list or 0) .. " chars, " .. (ASC_API and #ASC_API.list or 0) .. " ascension tiers)")
