-- TFS_TILE - Audio System
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Run = game:GetService("RunService")

-- Asset IDs (uploaded WAVs)
local IDS = {
	-- Ambient pads (TFS_FRANCHISE uploads)
	ambient_apex = "rbxassetid://124420932168679",
	ambient_confrontation = "rbxassetid://82747023822409",
	ambient_decay = "rbxassetid://97727550357192",
	ambient_genesis = "rbxassetid://123901141312308",
	ambient_growth = "rbxassetid://90675570443669",
	ambient_void = "rbxassetid://116081000822569",
	-- Anthem phases
	anthem_ascent = "rbxassetid://123033102645025",
	anthem_dirge = "rbxassetid://87704990402878",
	anthem_apotheosis = "rbxassetid://115823308048832",
	anthem_full = "rbxassetid://135481909493712",
	anthem_reflection = "rbxassetid://97158118301343",
	-- Aspect chimes
	chime_apex = "rbxassetid://110873476874897",
	chime_decay = "rbxassetid://80577433936887",
	chime_genesis = "rbxassetid://84579150414311",
	chime_growth = "rbxassetid://121884883224996",
	chime_void = "rbxassetid://120321903930201",
	-- SFX
	sfx_achievement = "rbxassetid://105139652742759",
	sfx_boss = "rbxassetid://127505406537912",
	sfx_bossDie = "rbxassetid://115950896969601",
	sfx_bossHit = "rbxassetid://124393743724935",
	sfx_card = "rbxassetid://74097954091774",
	sfx_dash = "rbxassetid://125306952197425",
	sfx_die = "rbxassetid://126231394791800",
	sfx_graze = "rbxassetid://89241212789953",
	sfx_hit = "rbxassetid://133355485905829",
	sfx_levelup = "rbxassetid://89960231529804",
	sfx_pickup = "rbxassetid://127221231861966",
	sfx_pickup_max = "rbxassetid://112397526039749",
	sfx_streak = "rbxassetid://125564842852537",
	sfx_wave = "rbxassetid://115787329392091",
}

-- Create sound objects
local sounds = {}
local function makeSound(name, id, vol, looping)
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = id
	s.Volume = vol or 0.5
	s.Looped = looping or false
	s.Parent = SoundService
	sounds[name] = s
	return s
end

-- Ambient pads (looping)
local ambients = {}
for _, asp in ipairs({"genesis","growth","apex","decay","void","confrontation"}) do
	local s = makeSound("ambient_"..asp, IDS["ambient_"..asp], 0, true)
	ambients[asp] = s
end
local currentAmbient = nil

-- Chimes
for _, asp in ipairs({"genesis","growth","apex","decay","void"}) do
	makeSound("chime_"..asp, IDS["chime_"..asp], 0.6, false)
end

-- SFX
for name, id in pairs(IDS) do
	if name:sub(1,4) == "sfx_" and not sounds[name] then
		makeSound(name, id, 0.7, false)
	end
end

-- Anthem
makeSound("anthem", IDS.anthem_full, 0.7, false)

-- API
local function playsfx(name)
	local s = sounds[name]
	if s then s:Play() end
end

local function setAmbient(aspect)
	if currentAmbient == aspect then return end
	-- Fade out old
	if currentAmbient and ambients[currentAmbient] then
		local old = ambients[currentAmbient]
		TweenService:Create(old, TweenInfo.new(1.5), {Volume = 0}):Play()
		task.delay(1.6, function() old:Stop() end)
	end
	-- Fade in new
	currentAmbient = aspect
	local new = ambients[aspect]
	if new then
		new.Volume = 0
		new:Play()
		TweenService:Create(new, TweenInfo.new(1.5), {Volume = 0.35}):Play()
	end
end

local function playChime(aspect)
	local s = sounds["chime_"..aspect]
	if s then s:Play() end
end

local function playAnthem()
	local s = sounds["anthem"]
	if s then s:Play() end
end

local function stopAnthem()
	local s = sounds["anthem"]
	if s then s:Stop() end
end

local function silenceAll()
	for _, s in pairs(sounds) do
		if s.IsPlaying then s:Stop() end
	end
	currentAmbient = nil
end

-- Expose globally
_G.TFS_AUDIO = {
	play = playsfx,
	setAmbient = setAmbient,
	playChime = playChime,
	playAnthem = playAnthem,
	stopAnthem = stopAnthem,
	silenceAll = silenceAll,
}

-- Watch aspect changes and auto-switch ambient
local ASPECT_MAP = {"genesis","growth","apex","decay","void"}
local lastAspect = ""
Run.RenderStepped:Connect(function()
	if not _G.TFS_HUD then return end
	local asp = (_G.TFS_HUD.aspect or "GENESIS"):lower()
	if asp ~= lastAspect then
		lastAspect = asp
		setAmbient(asp)
		playChime(asp)
	end
	-- Play anthem on death
	if _G.TFS_HUD.dead and not _G.TFS_HUD._anthemPlayed then
		_G.TFS_HUD._anthemPlayed = true
		silenceAll()
		playAnthem()
	end
end)

-- Start with genesis ambient
task.wait(2)
setAmbient("genesis")
print("[TFS] Audio system ready - 30 assets loaded")
