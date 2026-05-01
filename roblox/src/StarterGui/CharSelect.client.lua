-- TFS_TILE - Character Selection
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local CHARS = {
	{id="tfs",name="TFS_TILE",desc="Balanced. The standard.",color=Color3.fromRGB(122,230,255)},
	{id="swift",name="SWIFT",desc="+25% speed. -1 life.",color=Color3.fromRGB(180,255,120)},
	{id="heavy",name="HEAVY",desc="+2 lives. -15% speed.",color=Color3.fromRGB(100,180,255)},
	{id="echo",name="ECHO",desc="Keys x1.5. +1 key needed.",color=Color3.fromRGB(200,180,255)},
}

if not _G.TFS_HUD then _G.TFS_HUD = {} end
_G.TFS_HUD.selectedChar = "tfs"

local gui = Instance.new("ScreenGui")
gui.Name="CharSelectGUI" gui.ResetOnSpawn=false gui.DisplayOrder=12 gui.Parent=pg

local overlay = Instance.new("Frame")
overlay.Size=UDim2.new(1,0,1,0)
overlay.BackgroundColor3=Color3.fromRGB(5,5,16)
overlay.BackgroundTransparency=0.04
overlay.BorderSizePixel=0
overlay.Visible=true
overlay.Parent=gui

local title = Instance.new("TextLabel")
title.Size=UDim2.new(0,400,0,50)
title.Position=UDim2.new(0.5,-200,0.08,0)
title.BackgroundTransparency=1
title.Text="TFS_TILE"
title.TextColor3=Color3.fromRGB(122,230,255)
title.Font=Enum.Font.Code
title.TextSize=44
title.Parent=overlay

local sub = Instance.new("TextLabel")
sub.Size=UDim2.new(0,300,0,20)
sub.Position=UDim2.new(0.5,-150,0.08,55)
sub.BackgroundTransparency=1
sub.Text="SELECT YOUR TILE"
sub.TextColor3=Color3.fromRGB(136,136,136)
sub.Font=Enum.Font.Code
sub.TextSize=14
sub.Parent=overlay

local row = Instance.new("Frame")
row.Size=UDim2.new(0,560,0,180)
row.Position=UDim2.new(0.5,-280,0.3,0)
row.BackgroundTransparency=1
row.Parent=overlay

local layout = Instance.new("UIListLayout")
layout.FillDirection=Enum.FillDirection.Horizontal
layout.HorizontalAlignment=Enum.HorizontalAlignment.Center
layout.Padding=UDim.new(0,14)
layout.Parent=row

local function selectChar(id)
	_G.TFS_HUD.selectedChar = id
	-- Apply character passive to mods
	if not _G.TFS_MODS then _G.TFS_MODS = {} end
	for k in pairs(_G.TFS_MODS) do _G.TFS_MODS[k] = nil end
	local c = nil
	for _, ch in ipairs(CHARS) do if ch.id == id then c = ch break end end
	if id == "swift" then
		_G.TFS_MODS.speedMul = 1.25
		if _G.TFS_HUD then _G.TFS_HUD.lives = math.max(1, (_G.TFS_HUD.lives or 3) - 1) end
	elseif id == "heavy" then
		_G.TFS_MODS.speedMul = 0.85
		if _G.TFS_HUD then _G.TFS_HUD.lives = (_G.TFS_HUD.lives or 3) + 2 end
	elseif id == "echo" then
		_G.TFS_MODS.scoreMul = 1.5
	end
	-- Set cube color to character color
	local cube = workspace:FindFirstChild("TFS_Cube")
	if cube and c then cube.Color = c.color end
	-- Hide selection, start game
	overlay.Visible = false
	if _G.TFS_AUDIO then _G.TFS_AUDIO.play("sfx_card") end
	-- Trigger wave 1 start now that the player has chosen
	_G.TFS_HUD._waveStarted = true
	_G.TFS_HUD.invuln = true
	if _G.TFS_WAVE and _G.TFS_WAVE.startWave then
		_G.TFS_WAVE.startWave(1)
	end
	task.delay(1.5, function()
		if _G.TFS_HUD then _G.TFS_HUD.invuln = false end
	end)
end

for _, ch in ipairs(CHARS) do
	local btn = Instance.new("TextButton")
	btn.Size=UDim2.new(0,125,0,170)
	btn.BackgroundColor3=Color3.fromRGB(20,20,40)
	btn.BackgroundTransparency=0.1
	btn.Text=""
	btn.Parent=row

	local stroke=Instance.new("UIStroke")
	stroke.Color=ch.color
	stroke.Thickness=2
	stroke.Parent=btn

	local corner=Instance.new("UICorner")
	corner.CornerRadius=UDim.new(0,6)
	corner.Parent=btn

	local icon=Instance.new("Frame")
	icon.Size=UDim2.new(0,40,0,40)
	icon.Position=UDim2.new(0.5,-20,0,20)
	icon.BackgroundColor3=ch.color
	icon.Parent=btn
	local ic=Instance.new("UICorner")
	ic.CornerRadius=UDim.new(0,4)
	ic.Parent=icon

	local nm=Instance.new("TextLabel")
	nm.Size=UDim2.new(1,-10,0,18)
	nm.Position=UDim2.new(0,5,0,70)
	nm.BackgroundTransparency=1
	nm.Text=ch.name
	nm.TextColor3=Color3.fromRGB(255,255,255)
	nm.Font=Enum.Font.Code
	nm.TextSize=14
	nm.Parent=btn

	local desc=Instance.new("TextLabel")
	desc.Size=UDim2.new(1,-10,0,50)
	desc.Position=UDim2.new(0,5,0,95)
	desc.BackgroundTransparency=1
	desc.Text=ch.desc
	desc.TextColor3=Color3.fromRGB(180,180,180)
	desc.Font=Enum.Font.Code
	desc.TextSize=11
	desc.TextWrapped=true
	desc.Parent=btn

	btn.MouseButton1Click:Connect(function()
		selectChar(ch.id)
	end)
end

-- Show on restart too
_G.TFS_CHARSELECT = {
	show = function()
		overlay.Visible = true
	end
}

print("[TFS] Character select ready")
