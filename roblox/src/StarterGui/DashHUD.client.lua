-- ============================================================
-- TFS_TILE :: ARENA — Dash Cooldown HUD
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Create the ScreenGui
local gui = Instance.new("ScreenGui")
gui.Name = "DashHUD"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

-- Dash label
local dashLabel = Instance.new("TextLabel")
dashLabel.Name = "DashLabel"
dashLabel.Size = UDim2.new(0, 160, 0, 18)
dashLabel.Position = UDim2.new(0.5, -80, 1, -70)
dashLabel.BackgroundTransparency = 1
dashLabel.Text = "DASH [SPACE]"
dashLabel.TextColor3 = Color3.fromRGB(136, 136, 136)
dashLabel.Font = Enum.Font.Code
dashLabel.TextSize = 12
dashLabel.Parent = gui

-- Dash bar background
local barBg = Instance.new("Frame")
barBg.Name = "DashBarBg"
barBg.Size = UDim2.new(0, 160, 0, 10)
barBg.Position = UDim2.new(0.5, -80, 1, -50)
barBg.BackgroundColor3 = Color3.fromRGB(60, 60, 100)
barBg.BorderSizePixel = 1
barBg.BorderColor3 = Color3.fromRGB(74, 74, 122)
barBg.Parent = gui

local barCorner = Instance.new("UICorner")
barCorner.CornerRadius = UDim.new(0, 2)
barCorner.Parent = barBg

-- Dash bar fill
local barFill = Instance.new("Frame")
barFill.Name = "DashFill"
barFill.Size = UDim2.new(1, 0, 1, 0)
barFill.BackgroundColor3 = Color3.fromRGB(122, 230, 255)
barFill.BorderSizePixel = 0
barFill.Parent = barBg

local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(0, 2)
fillCorner.Parent = barFill

local fillGradient = Instance.new("UIGradient")
fillGradient.Color = ColorSequence.new(Color3.fromRGB(122, 230, 255), Color3.fromRGB(182, 255, 107))
fillGradient.Parent = barFill

-- Wave / Score / Lives HUD
local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(1, 0, 0, 40)
topBar.Position = UDim2.new(0, 0, 0, 0)
topBar.BackgroundTransparency = 1
topBar.Parent = gui

local function makeLabel(name, text, posX, anchorX, color)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = UDim2.new(0, 200, 0, 20)
	label.Position = UDim2.new(posX, 0, 0, 8)
	label.AnchorPoint = Vector2.new(anchorX, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = color or Color3.fromRGB(232, 232, 240)
	label.Font = Enum.Font.Code
	label.TextSize = 18
	label.Parent = topBar
	return label
end

local livesLabel = makeLabel("Lives", "LIVES: 3", 0.02, 0, Color3.fromRGB(232, 232, 240))
livesLabel.TextXAlignment = Enum.TextXAlignment.Left

local waveLabel = makeLabel("Wave", "WAVE 1", 0.5, 0.5, Color3.fromRGB(122, 230, 255))
waveLabel.TextXAlignment = Enum.TextXAlignment.Center
waveLabel.TextSize = 22

local scoreLabel = makeLabel("Score", "0", 0.98, 1, Color3.fromRGB(232, 232, 240))
scoreLabel.TextXAlignment = Enum.TextXAlignment.Right

-- Small labels above main stats
local function makeSmallLabel(name, text, posX, anchorX)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = UDim2.new(0, 100, 0, 12)
	label.Position = UDim2.new(posX, 0, 0, 0)
	label.AnchorPoint = Vector2.new(anchorX, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(136, 136, 136)
	label.Font = Enum.Font.Code
	label.TextSize = 10
	label.Parent = topBar
	return label
end

makeSmallLabel("LivesHeader", "LIVES", 0.02, 0).TextXAlignment = Enum.TextXAlignment.Left
makeSmallLabel("WaveHeader", "WAVE", 0.5, 0.5).TextXAlignment = Enum.TextXAlignment.Center
makeSmallLabel("ScoreHeader", "SCORE", 0.98, 1).TextXAlignment = Enum.TextXAlignment.Right

-- Combo display (right side, below score)
local comboLabel = Instance.new("TextLabel")
comboLabel.Name = "Combo"
comboLabel.Size = UDim2.new(0, 100, 0, 18)
comboLabel.Position = UDim2.new(0.98, 0, 0, 30)
comboLabel.AnchorPoint = Vector2.new(1, 0)
comboLabel.BackgroundTransparency = 1
comboLabel.Text = "x1"
comboLabel.TextColor3 = Color3.fromRGB(255, 216, 107)
comboLabel.Font = Enum.Font.Code
comboLabel.TextSize = 16
comboLabel.TextXAlignment = Enum.TextXAlignment.Right
comboLabel.Parent = gui

-- Aspect pill (below wave label)
local aspectLabel = Instance.new("TextLabel")
aspectLabel.Name = "Aspect"
aspectLabel.Size = UDim2.new(0, 200, 0, 14)
aspectLabel.Position = UDim2.new(0.5, -100, 0, 34)
aspectLabel.BackgroundTransparency = 1
aspectLabel.Text = "GENESIS"
aspectLabel.TextColor3 = Color3.fromRGB(150, 180, 220)
aspectLabel.Font = Enum.Font.Code
aspectLabel.TextSize = 10
aspectLabel.Parent = gui

-- ============================================================
-- UPDATE LOOP — reads shared state from _G (set by game logic)
-- ============================================================
_G.TFS_HUD = {
	lives = 3,
	wave = 1,
	score = 0,
	combo = 1,
	dashCooldown = 0,
	dashMaxCooldown = 1.2,
	aspect = "GENESIS",
}

RunService.RenderStepped:Connect(function()
	local hud = _G.TFS_HUD
	if not hud then return end

	-- Dash bar
	local pct = 1 - math.clamp(hud.dashCooldown / hud.dashMaxCooldown, 0, 1)
	barFill.Size = UDim2.new(pct, 0, 1, 0)
	if pct >= 1 then
		barFill.BackgroundColor3 = Color3.fromRGB(122, 230, 255)
		fillGradient.Enabled = true
	else
		barFill.BackgroundColor3 = Color3.fromRGB(85, 85, 119)
		fillGradient.Enabled = false
	end

	-- Stats
	livesLabel.Text = tostring(hud.lives)
	waveLabel.Text = tostring(hud.wave)
	scoreLabel.Text = tostring(hud.score)
	comboLabel.Text = "x" .. tostring(hud.combo)
	aspectLabel.Text = hud.aspect or "GENESIS"

	-- Combo color scaling
	if hud.combo >= 8 then
		comboLabel.TextSize = 26
	elseif hud.combo >= 4 then
		comboLabel.TextSize = 20
	else
		comboLabel.TextSize = 16
	end
end)
