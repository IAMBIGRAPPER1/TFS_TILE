-- TFS_TILE - Skill Tree UI (Wave 12)
-- 8 skills in a 4x2 grid. Click UPGRADE → fires TFS_SkillUp to server,
-- server validates cost and deducts xp. Re-renders on _G.TFS_META_READY.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local SKILLS_API = nil
do
	local t = 0
	while t < 5 do
		if _G.TFS_SKILLS then SKILLS_API = _G.TFS_SKILLS; break end
		task.wait(0.1); t = t + 0.1
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "SkillTreeGUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 13
gui.Parent = pg

local overlay = Instance.new("Frame")
overlay.Size = UDim2.new(1, 0, 1, 0)
overlay.BackgroundColor3 = Color3.fromRGB(5, 5, 16)
overlay.BackgroundTransparency = 0.04
overlay.BorderSizePixel = 0
overlay.Visible = false
overlay.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 400, 0, 40)
title.Position = UDim2.new(0.5, -200, 0.05, 0)
title.BackgroundTransparency = 1
title.Text = "SKILLS"
title.TextColor3 = Color3.fromRGB(255, 216, 107)
title.Font = Enum.Font.Code; title.TextSize = 32
title.Parent = overlay

local sp = Instance.new("TextLabel")
sp.Name = "SP"
sp.Size = UDim2.new(0, 300, 0, 18)
sp.Position = UDim2.new(0.5, -150, 0.05, 42)
sp.BackgroundTransparency = 1
sp.Text = "0 SP available"
sp.TextColor3 = Color3.fromRGB(180, 180, 200)
sp.Font = Enum.Font.Code; sp.TextSize = 14
sp.Parent = overlay

local grid = Instance.new("Frame")
grid.Size = UDim2.new(0, 720, 0, 380)
grid.Position = UDim2.new(0.5, -360, 0.18, 0)
grid.BackgroundTransparency = 1
grid.Parent = overlay

local layout = Instance.new("UIGridLayout")
layout.CellSize = UDim2.new(0, 170, 0, 170)
layout.CellPadding = UDim2.new(0, 14, 0, 14)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = grid

local backBtn = Instance.new("TextButton")
backBtn.Size = UDim2.new(0, 200, 0, 40)
backBtn.Position = UDim2.new(0.5, -100, 0.86, 0)
backBtn.BackgroundColor3 = Color3.fromRGB(5, 5, 16)
backBtn.BackgroundTransparency = 0.2
backBtn.Text = "BACK"
backBtn.TextColor3 = Color3.fromRGB(122, 230, 255)
backBtn.Font = Enum.Font.Code; backBtn.TextSize = 16
backBtn.Parent = overlay
local backStroke = Instance.new("UIStroke")
backStroke.Color = Color3.fromRGB(122, 230, 255); backStroke.Thickness = 2
backStroke.Parent = backBtn
local backCorner = Instance.new("UICorner")
backCorner.CornerRadius = UDim.new(0, 4); backCorner.Parent = backBtn

local function getSkillUpRemote()
	return ReplicatedStorage:FindFirstChild("TFS_SkillUp")
end

local function rebuild()
	for _, c in ipairs(grid:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	if not SKILLS_API then return end

	local meta = _G.TFS_META or {}
	local availSP = meta.xp or 0
	sp.Text = string.format("%d SP available", availSP)

	for i, s in ipairs(SKILLS_API.LIST) do
		local rank = SKILLS_API.getRank(meta, s.id)
		local cost = SKILLS_API.nextCost(meta, s.id)
		local maxed = (rank >= s.max)
		local affordable = cost and (availSP >= cost)

		local cell = Instance.new("Frame")
		cell.LayoutOrder = i
		cell.BackgroundColor3 = Color3.fromRGB(20, 20, 40)
		cell.BackgroundTransparency = 0.1
		cell.Parent = grid

		local stroke = Instance.new("UIStroke")
		stroke.Color = maxed and Color3.fromRGB(255, 216, 107) or Color3.fromRGB(80, 80, 110)
		stroke.Thickness = maxed and 3 or 1
		stroke.Parent = cell
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6); corner.Parent = cell

		local nm = Instance.new("TextLabel")
		nm.Size = UDim2.new(1, -10, 0, 18)
		nm.Position = UDim2.new(0, 5, 0, 8)
		nm.BackgroundTransparency = 1
		nm.Text = s.name
		nm.TextColor3 = Color3.fromRGB(255, 255, 255)
		nm.Font = Enum.Font.Code; nm.TextSize = 14
		nm.Parent = cell

		local rankLbl = Instance.new("TextLabel")
		rankLbl.Size = UDim2.new(1, -10, 0, 14)
		rankLbl.Position = UDim2.new(0, 5, 0, 28)
		rankLbl.BackgroundTransparency = 1
		rankLbl.Text = string.format("RANK %d / %d", rank, s.max)
		rankLbl.TextColor3 = Color3.fromRGB(180, 180, 200)
		rankLbl.Font = Enum.Font.Code; rankLbl.TextSize = 11
		rankLbl.Parent = cell

		local desc = Instance.new("TextLabel")
		desc.Size = UDim2.new(1, -10, 0, 60)
		desc.Position = UDim2.new(0, 5, 0, 46)
		desc.BackgroundTransparency = 1
		desc.Text = s.desc
		desc.TextColor3 = Color3.fromRGB(150, 150, 180)
		desc.Font = Enum.Font.Code; desc.TextSize = 10
		desc.TextWrapped = true
		desc.TextXAlignment = Enum.TextXAlignment.Left
		desc.TextYAlignment = Enum.TextYAlignment.Top
		desc.Parent = cell

		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -10, 0, 28)
		btn.Position = UDim2.new(0, 5, 1, -36)
		btn.BackgroundTransparency = 0.2
		btn.Font = Enum.Font.Code; btn.TextSize = 12
		btn.Parent = cell
		local btnCorner = Instance.new("UICorner")
		btnCorner.CornerRadius = UDim.new(0, 4); btnCorner.Parent = btn

		if maxed then
			btn.Text = "MAX"
			btn.TextColor3 = Color3.fromRGB(255, 216, 107)
			btn.BackgroundColor3 = Color3.fromRGB(40, 35, 10)
			btn.AutoButtonColor = false
		elseif affordable then
			btn.Text = string.format("UPGRADE (%d SP)", cost)
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			btn.BackgroundColor3 = Color3.fromRGB(40, 80, 60)
			btn.AutoButtonColor = true
			btn.MouseButton1Click:Connect(function()
				local r = getSkillUpRemote()
				if r then r:FireServer(s.id) end
			end)
		else
			btn.Text = string.format("NEED %d SP", cost or 0)
			btn.TextColor3 = Color3.fromRGB(120, 120, 140)
			btn.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
			btn.AutoButtonColor = false
		end
	end
end

backBtn.MouseButton1Click:Connect(function()
	overlay.Visible = false
	if _G.TFS_CHARSELECT then _G.TFS_CHARSELECT.show() end
end)

_G.TFS_SKILLTREE = {
	show = function()
		rebuild()
		overlay.Visible = true
	end,
}

-- Re-render when meta updates (after server skill-up)
if _G.TFS_META_READY then
	_G.TFS_META_READY.Event:Connect(function()
		if overlay.Visible then rebuild() end
	end)
end

print("[TFS] Skill tree ready")
