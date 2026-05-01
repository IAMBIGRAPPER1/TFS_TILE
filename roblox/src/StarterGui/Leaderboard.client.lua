-- TFS_TILE - Leaderboard UI (Wave 13)
-- Toggleable from DeathScreen. ALL TIME / TODAY tabs.
-- Calls TFS_LBQuery RemoteFunction; server returns top-100 + your rank.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "LeaderboardGUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 11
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
title.Text = "LEADERBOARD"
title.TextColor3 = Color3.fromRGB(255, 216, 107)
title.Font = Enum.Font.Code; title.TextSize = 28
title.Parent = overlay

-- Tabs
local tabs = Instance.new("Frame")
tabs.Size = UDim2.new(0, 400, 0, 32)
tabs.Position = UDim2.new(0.5, -200, 0.13, 0)
tabs.BackgroundTransparency = 1
tabs.Parent = overlay
local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
tabLayout.Padding = UDim.new(0, 8)
tabLayout.Parent = tabs

local function makeTab(label, mode)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 140, 0, 30)
	b.BackgroundColor3 = Color3.fromRGB(20, 20, 40)
	b.BackgroundTransparency = 0.2
	b.Text = label
	b.TextColor3 = Color3.fromRGB(180, 180, 200)
	b.Font = Enum.Font.Code; b.TextSize = 14
	b.Parent = tabs
	local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(80, 80, 110); s.Thickness = 1; s.Parent = b
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 4); c.Parent = b
	b:SetAttribute("Mode", mode)
	return b
end
local tabAll = makeTab("ALL TIME", "alltime")
local tabDay = makeTab("TODAY", "daily")

-- Status label (loading / empty)
local status = Instance.new("TextLabel")
status.Size = UDim2.new(0, 400, 0, 18)
status.Position = UDim2.new(0.5, -200, 0.21, 0)
status.BackgroundTransparency = 1
status.Text = "Loading..."
status.TextColor3 = Color3.fromRGB(150, 150, 180)
status.Font = Enum.Font.Code; status.TextSize = 12
status.Parent = overlay

-- Scrolling list of entries
local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(0, 600, 0, 420)
list.Position = UDim2.new(0.5, -300, 0.25, 0)
list.BackgroundColor3 = Color3.fromRGB(10, 10, 22)
list.BackgroundTransparency = 0.2
list.BorderSizePixel = 0
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 6
list.Parent = overlay
local listLayout = Instance.new("UIListLayout")
listLayout.FillDirection = Enum.FillDirection.Vertical
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Padding = UDim.new(0, 2)
listLayout.Parent = list
local listPad = Instance.new("UIPadding")
listPad.PaddingTop = UDim.new(0, 6); listPad.PaddingBottom = UDim.new(0, 6)
listPad.PaddingLeft = UDim.new(0, 8); listPad.PaddingRight = UDim.new(0, 8)
listPad.Parent = list

local backBtn = Instance.new("TextButton")
backBtn.Size = UDim2.new(0, 200, 0, 40)
backBtn.Position = UDim2.new(0.5, -100, 0.92, 0)
backBtn.BackgroundColor3 = Color3.fromRGB(5, 5, 16)
backBtn.BackgroundTransparency = 0.2
backBtn.Text = "BACK"
backBtn.TextColor3 = Color3.fromRGB(122, 230, 255)
backBtn.Font = Enum.Font.Code; backBtn.TextSize = 16
backBtn.Parent = overlay
local bs = Instance.new("UIStroke"); bs.Color = Color3.fromRGB(122, 230, 255); bs.Thickness = 2; bs.Parent = backBtn
local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 4); bc.Parent = backBtn

local currentMode = "alltime"

local function refreshTabs()
	for _, b in ipairs(tabs:GetChildren()) do
		if b:IsA("TextButton") then
			local s = b:FindFirstChildOfClass("UIStroke")
			local active = (b:GetAttribute("Mode") == currentMode)
			if active then
				if s then s.Color = Color3.fromRGB(255, 216, 107); s.Thickness = 2 end
				b.TextColor3 = Color3.fromRGB(255, 216, 107)
				b.BackgroundColor3 = Color3.fromRGB(40, 35, 10)
			else
				if s then s.Color = Color3.fromRGB(80, 80, 110); s.Thickness = 1 end
				b.TextColor3 = Color3.fromRGB(180, 180, 200)
				b.BackgroundColor3 = Color3.fromRGB(20, 20, 40)
			end
		end
	end
end

local function clearList()
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
end

local function makeRow(rank, name, score, isYou)
	local row = Instance.new("Frame")
	row.LayoutOrder = rank
	row.Size = UDim2.new(1, -16, 0, 28)
	row.BackgroundColor3 = isYou and Color3.fromRGB(40, 60, 80) or Color3.fromRGB(20, 20, 40)
	row.BackgroundTransparency = isYou and 0.1 or 0.3
	row.Parent = list
	local rowCorner = Instance.new("UICorner"); rowCorner.CornerRadius = UDim.new(0, 3); rowCorner.Parent = row

	local rk = Instance.new("TextLabel")
	rk.Size = UDim2.new(0, 50, 1, 0); rk.Position = UDim2.new(0, 6, 0, 0)
	rk.BackgroundTransparency = 1
	rk.Text = "#" .. rank
	rk.TextColor3 = (rank <= 3) and Color3.fromRGB(255, 216, 107) or Color3.fromRGB(180, 180, 200)
	rk.Font = Enum.Font.Code; rk.TextSize = 14
	rk.TextXAlignment = Enum.TextXAlignment.Left
	rk.Parent = row

	local nm = Instance.new("TextLabel")
	nm.Size = UDim2.new(0.55, -60, 1, 0); nm.Position = UDim2.new(0, 60, 0, 0)
	nm.BackgroundTransparency = 1
	nm.Text = name
	nm.TextColor3 = isYou and Color3.fromRGB(122, 230, 255) or Color3.fromRGB(232, 232, 240)
	nm.Font = Enum.Font.Code; nm.TextSize = 13
	nm.TextXAlignment = Enum.TextXAlignment.Left
	nm.TextTruncate = Enum.TextTruncate.AtEnd
	nm.Parent = row

	local sc = Instance.new("TextLabel")
	sc.Size = UDim2.new(0.45, -10, 1, 0); sc.Position = UDim2.new(0.55, 0, 0, 0)
	sc.BackgroundTransparency = 1
	sc.Text = tostring(score)
	sc.TextColor3 = Color3.fromRGB(255, 216, 107)
	sc.Font = Enum.Font.Code; sc.TextSize = 14
	sc.TextXAlignment = Enum.TextXAlignment.Right
	sc.Parent = row
end

local function fetch(mode)
	currentMode = mode
	refreshTabs()
	clearList()
	status.Text = "Loading..."
	task.spawn(function()
		local q = ReplicatedStorage:FindFirstChild("TFS_LBQuery")
		if not q then status.Text = "leaderboard service not available"; return end
		local ok, result = pcall(function() return q:InvokeServer(mode) end)
		if not ok or type(result) ~= "table" then
			status.Text = "fetch failed"
			return
		end
		clearList()
		if #result.entries == 0 then
			status.Text = (mode == "daily") and "No runs today yet — be the first." or "No runs yet — be the first."
			return
		end
		status.Text = string.format("%d entries%s", #result.entries,
			result.yourRank and (" — you are #" .. result.yourRank) or "")
		for _, e in ipairs(result.entries) do
			makeRow(e.rank, e.name, e.score, e.userId == result.yourUserId)
		end
	end)
end

tabAll.MouseButton1Click:Connect(function() fetch("alltime") end)
tabDay.MouseButton1Click:Connect(function() fetch("daily") end)
backBtn.MouseButton1Click:Connect(function() overlay.Visible = false end)

_G.TFS_LEADERBOARD = {
	show = function(mode)
		overlay.Visible = true
		fetch(mode or "alltime")
	end,
}

print("[TFS] Leaderboard ready")
