-- TFS_TILE - Aspect Mythology System
-- Arena shifts through 5 aspects as keys are collected each wave:
-- GENESIS → GROWTH → APEX → DECAY → VOID
local Run = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local ASPECTS = {
	{ name="GENESIS",  ambient=Color3.fromRGB(15,18,45),   wallColor=Color3.fromRGB(42,42,74),   floorColor=Color3.fromRGB(8,8,20) },
	{ name="GROWTH",   ambient=Color3.fromRGB(15,52,28),   wallColor=Color3.fromRGB(45,95,55),   floorColor=Color3.fromRGB(6,26,14) },
	{ name="APEX",     ambient=Color3.fromRGB(64,52,12),   wallColor=Color3.fromRGB(140,110,40), floorColor=Color3.fromRGB(32,26,6) },
	{ name="DECAY",    ambient=Color3.fromRGB(64,20,16),   wallColor=Color3.fromRGB(110,50,50),  floorColor=Color3.fromRGB(32,10,8) },
	{ name="VOID",     ambient=Color3.fromRGB(16,4,32),    wallColor=Color3.fromRGB(40,30,70),   floorColor=Color3.fromRGB(8,2,16) },
}

local currentAspect = 1
local tweenDur = 0.6

local function applyAspect(idx)
	if idx == currentAspect then return end
	currentAspect = idx
	local a = ASPECTS[idx]
	if not a then return end

	-- Tween lighting
	TweenService:Create(Lighting, TweenInfo.new(tweenDur), {
		Ambient = a.ambient,
		OutdoorAmbient = a.ambient,
	}):Play()

	-- Tween arena floor
	local arena = workspace:FindFirstChild("Arena")
	if arena then
		local floor = arena:FindFirstChild("Floor")
		if floor then
			TweenService:Create(floor, TweenInfo.new(tweenDur), { Color = a.floorColor }):Play()
		end
		-- Tween walls
		for _, child in ipairs(arena:GetChildren()) do
			if child.Name:find("Wall") then
				TweenService:Create(child, TweenInfo.new(tweenDur), { Color = a.wallColor }):Play()
			end
		end
	end

	-- Update HUD aspect label
	if _G.TFS_HUD then
		_G.TFS_HUD.aspect = a.name
	end
end

-- Watch keys collected ratio and shift aspect
Run.RenderStepped:Connect(function()
	if not _G.TFS_HUD then return end
	local hud = _G.TFS_HUD
	local collected = hud.keysCollected or 0
	local needed = hud.keysNeeded or 3
	if needed <= 0 then return end

	local progress = collected / needed
	local idx = math.min(#ASPECTS, 1 + math.floor(progress * #ASPECTS))
	applyAspect(idx)
end)

-- Reset to GENESIS on wave start
_G.TFS_ASPECT = {
	reset = function()
		applyAspect(1)
	end
}

print("[TFS] Aspect system ready")
