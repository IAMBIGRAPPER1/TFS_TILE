-- TFS_TILE :: ARENA - Death Screen
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "DeathScreen"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.Parent = pg

-- Full screen dark overlay
local bg = Instance.new("Frame")
bg.Name = "BG"
bg.Size = UDim2.new(1, 0, 1, 0)
bg.BackgroundColor3 = Color3.fromRGB(5, 5, 16)
bg.BackgroundTransparency = 0.08
bg.BorderSizePixel = 0
bg.Visible = false
bg.Parent = gui

-- RUN ENDED title
local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 400, 0, 60)
title.Position = UDim2.new(0.5, -200, 0.2, 0)
title.BackgroundTransparency = 1
title.Text = "RUN ENDED"
title.TextColor3 = Color3.fromRGB(255, 107, 107)
title.Font = Enum.Font.Code
title.TextSize = 44
title.Parent = bg

-- Subtitle (CONSUMED)
local sub = Instance.new("TextLabel")
sub.Size = UDim2.new(0, 400, 0, 24)
sub.Position = UDim2.new(0.5, -200, 0.2, 65)
sub.BackgroundTransparency = 1
sub.Text = "CONSUMED"
sub.TextColor3 = Color3.fromRGB(136, 136, 136)
sub.Font = Enum.Font.Code
sub.TextSize = 14
sub.Parent = bg

-- Stats row
local function makeStat(name, val, px)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 100, 0, 50)
	frame.Position = UDim2.new(0.5, px, 0.4, 0)
	frame.BackgroundTransparency = 1
	frame.Parent = bg

	local v = Instance.new("TextLabel")
	v.Name = "Val"
	v.Size = UDim2.new(1, 0, 0, 28)
	v.BackgroundTransparency = 1
	v.Text = val
	v.TextColor3 = Color3.fromRGB(255, 216, 107)
	v.Font = Enum.Font.Code
	v.TextSize = 24
	v.Parent = frame

	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, 16)
	l.Position = UDim2.new(0, 0, 0, 30)
	l.BackgroundTransparency = 1
	l.Text = name
	l.TextColor3 = Color3.fromRGB(136, 136, 136)
	l.Font = Enum.Font.Code
	l.TextSize = 10
	l.Parent = frame

	return v
end

local waveVal = makeStat("WAVE", "1", -150)
local scoreVal = makeStat("SCORE", "0", -50)
local comboVal = makeStat("MAX COMBO", "x1", 50)

-- RUN AGAIN button
local btn = Instance.new("TextButton")
btn.Name = "RunAgain"
btn.Size = UDim2.new(0, 200, 0, 44)
btn.Position = UDim2.new(0.5, -210, 0.6, 0)  -- Wave 13: shifted left for LEADERBOARD button
btn.BackgroundColor3 = Color3.fromRGB(5, 5, 16)
btn.BackgroundTransparency = 0.3
btn.Text = "RUN AGAIN"
btn.TextColor3 = Color3.fromRGB(122, 230, 255)
btn.Font = Enum.Font.Code
btn.TextSize = 16
btn.Parent = bg

local btnStroke = Instance.new("UIStroke")
btnStroke.Color = Color3.fromRGB(122, 230, 255)
btnStroke.Thickness = 2
btnStroke.Parent = btn

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 4)
btnCorner.Parent = btn

-- Wave 13: LEADERBOARD button
local lbBtn = Instance.new("TextButton")
lbBtn.Name = "Leaderboard"
lbBtn.Size = UDim2.new(0, 200, 0, 44)
lbBtn.Position = UDim2.new(0.5, 10, 0.6, 0)
lbBtn.BackgroundColor3 = Color3.fromRGB(5, 5, 16)
lbBtn.BackgroundTransparency = 0.3
lbBtn.Text = "LEADERBOARD"
lbBtn.TextColor3 = Color3.fromRGB(255, 216, 107)
lbBtn.Font = Enum.Font.Code
lbBtn.TextSize = 16
lbBtn.Parent = bg
local lbStroke = Instance.new("UIStroke"); lbStroke.Color = Color3.fromRGB(255, 216, 107); lbStroke.Thickness = 2; lbStroke.Parent = lbBtn
local lbCorner = Instance.new("UICorner"); lbCorner.CornerRadius = UDim.new(0, 4); lbCorner.Parent = lbBtn
lbBtn.MouseButton1Click:Connect(function()
	if _G.TFS_LEADERBOARD then _G.TFS_LEADERBOARD.show("alltime") end
end)

-- RUN AGAIN logic
btn.MouseButton1Click:Connect(function()
	bg.Visible = false
	if _G.TFS_AUDIO then _G.TFS_AUDIO.stopAnthem() end
	if _G.TFS_HUD then
		_G.TFS_HUD.lives = 3
		_G.TFS_HUD.dead = false
		_G.TFS_HUD.invuln = false
		_G.TFS_HUD.score = 0
		_G.TFS_HUD.combo = 1
		_G.TFS_HUD.wave = 1
		_G.TFS_HUD._anthemPlayed = false
		_G.TFS_HUD.keysCollected = 0
		_G.TFS_HUD.keysNeeded = 3
	end
	-- Reset aspect to genesis
	if _G.TFS_ASPECT then _G.TFS_ASPECT.reset() end
	-- Clear run mods from cards
	if _G.TFS_MODS then
		for k in pairs(_G.TFS_MODS) do _G.TFS_MODS[k] = nil end
	end
	-- Show character select for next run
	if _G.TFS_CHARSELECT then _G.TFS_CHARSELECT.show() end
	-- Clear enemies + boss FIRST so nothing persists on restart
	if _G.TFS_ENEMIES then _G.TFS_ENEMIES.spawnWave(0, 1) end
	-- Destroy any lingering boss
	for _, c in ipairs(workspace:GetChildren()) do
		if c.Name == "TFS_Boss" or c.Name == "BossEye1" or c.Name == "BossEye2" then c:Destroy() end
	end
	-- Spawn invuln
	_G.TFS_HUD.invuln = true
	-- Reset player cube
	local cube = workspace:FindFirstChild("TFS_Cube")
	if cube then
		cube.Color = Color3.fromRGB(122, 230, 255)
		cube.Transparency = 0.15
		cube.Position = Vector3.new(0, 2, 0)
	end
	-- Restart wave 1 properly via KeySystem
	task.wait(0.5)
	if _G.TFS_WAVE and _G.TFS_WAVE.startWave then
		_G.TFS_WAVE.startWave(1)
	else
		if _G.TFS_ENEMIES then _G.TFS_ENEMIES.spawnWave(3, 1) end
	end
	task.delay(1.5, function()
		if _G.TFS_HUD then _G.TFS_HUD.invuln = false end
	end)
end)

-- Watch for death state
Run.RenderStepped:Connect(function()
	if _G.TFS_HUD and _G.TFS_HUD.dead and not bg.Visible then
		waveVal.Text = tostring(_G.TFS_HUD.wave or 1)
		scoreVal.Text = tostring(_G.TFS_HUD.score or 0)
		comboVal.Text = "x" .. tostring(_G.TFS_HUD.combo or 1)
		bg.Visible = true
		-- Save run data to server (Phase 9 + Wave 10 stats for meta unlocks + achievements)
		local saveEvt = game.ReplicatedStorage:FindFirstChild("TFS_Save")
		if saveEvt then
			saveEvt:FireServer({
				wave = _G.TFS_HUD.wave or 1,
				score = _G.TFS_HUD.score or 0,
				maxCombo = _G.TFS_HUD.maxCombo or _G.TFS_HUD.combo or 1,
				bossKills = _G.TFS_HUD.bossKills or 0,
				ascension = _G.TFS_HUD.selectedAsc or 0,
				dashesUsed = _G.TFS_HUD.dashesUsed or 0,
				hitsTaken = _G.TFS_HUD.hitsTaken or 0,
				grazes = _G.TFS_HUD.grazes or 0,
			})
		end
	end
end)

print("[TFS] Death screen ready")
