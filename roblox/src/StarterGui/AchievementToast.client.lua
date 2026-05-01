-- TFS_TILE - Achievement Toast (Wave 10)
-- Receives TFS_AchUnlocked RemoteEvent from server, queues + animates toasts
-- down the right side of the screen. Plays sfx_achievement on each pop.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "AchievementToasts"
gui.ResetOnSpawn = false
gui.DisplayOrder = 14
gui.Parent = pg

local stack = Instance.new("Frame")
stack.Name = "Stack"
stack.Size = UDim2.new(0, 320, 1, 0)
stack.Position = UDim2.new(1, -340, 0, 80)
stack.BackgroundTransparency = 1
stack.Parent = gui

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Vertical
layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
layout.VerticalAlignment = Enum.VerticalAlignment.Top
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = stack

local toastOrder = 0
local function showToast(ach)
	toastOrder = toastOrder + 1
	local card = Instance.new("Frame")
	card.Name = "Toast"
	card.LayoutOrder = toastOrder
	card.Size = UDim2.new(1, 0, 0, 70)
	card.BackgroundColor3 = Color3.fromRGB(20, 20, 32)
	card.BackgroundTransparency = 0.05
	card.BorderSizePixel = 0
	card.Position = UDim2.new(1.2, 0, 0, 0)  -- start off-screen right
	card.Parent = stack

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 216, 107)  -- gold
	stroke.Thickness = 2
	stroke.Parent = card

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = card

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -16, 0, 14)
	header.Position = UDim2.new(0, 8, 0, 6)
	header.BackgroundTransparency = 1
	header.Text = "ACHIEVEMENT UNLOCKED"
	header.TextColor3 = Color3.fromRGB(255, 216, 107)
	header.Font = Enum.Font.Code
	header.TextSize = 10
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Parent = card

	local name = Instance.new("TextLabel")
	name.Size = UDim2.new(1, -90, 0, 18)
	name.Position = UDim2.new(0, 8, 0, 22)
	name.BackgroundTransparency = 1
	name.Text = ach.name or "?"
	name.TextColor3 = Color3.fromRGB(255, 255, 255)
	name.Font = Enum.Font.Code
	name.TextSize = 16
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Parent = card

	local desc = Instance.new("TextLabel")
	desc.Size = UDim2.new(1, -16, 0, 14)
	desc.Position = UDim2.new(0, 8, 0, 44)
	desc.BackgroundTransparency = 1
	desc.Text = ach.desc or ""
	desc.TextColor3 = Color3.fromRGB(180, 180, 200)
	desc.Font = Enum.Font.Code
	desc.TextSize = 11
	desc.TextXAlignment = Enum.TextXAlignment.Left
	desc.TextWrapped = true
	desc.Parent = card

	local xp = Instance.new("TextLabel")
	xp.Size = UDim2.new(0, 80, 0, 18)
	xp.Position = UDim2.new(1, -88, 0, 22)
	xp.BackgroundTransparency = 1
	xp.Text = "+" .. tostring(ach.xp or 0) .. " XP"
	xp.TextColor3 = Color3.fromRGB(255, 216, 107)
	xp.Font = Enum.Font.Code
	xp.TextSize = 14
	xp.TextXAlignment = Enum.TextXAlignment.Right
	xp.Parent = card

	if _G.TFS_AUDIO then _G.TFS_AUDIO.play("sfx_achievement") end

	-- Slide in
	TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(0, 0, 0, 0),
	}):Play()

	-- Hold then fade
	task.delay(3.2, function()
		if not card.Parent then return end
		TweenService:Create(card, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			BackgroundTransparency = 1,
			Position = UDim2.new(1.2, 0, 0, 0),
		}):Play()
		for _, c in ipairs(card:GetChildren()) do
			if c:IsA("TextLabel") then
				TweenService:Create(c, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
			end
		end
		if stroke then
			TweenService:Create(stroke, TweenInfo.new(0.5), { Transparency = 1 }):Play()
		end
		task.wait(0.6)
		card:Destroy()
	end)
end

-- Wait for the RemoteEvent (created by MetaSave on the server)
task.spawn(function()
	local t = 0
	local evt
	while t < 10 do
		evt = ReplicatedStorage:FindFirstChild("TFS_AchUnlocked")
		if evt then break end
		task.wait(0.2); t = t + 0.2
	end
	if not evt then
		warn("[TFS] TFS_AchUnlocked RemoteEvent not found - toasts disabled")
		return
	end
	evt.OnClientEvent:Connect(function(unlockedList)
		if type(unlockedList) ~= "table" then return end
		for i, ach in ipairs(unlockedList) do
			-- Stagger so a backfill burst doesn't overlap
			task.delay((i - 1) * 0.4, function() showToast(ach) end)
		end
	end)
end)

print("[TFS] Achievement toast ready")
