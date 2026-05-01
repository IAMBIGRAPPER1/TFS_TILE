-- TFS_TILE - Card Draft System
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

-- Card definitions (matches web version)
local CARDS = {
	{id="swift",r="common",name="SWIFT TILE",desc="+12% move speed",icon="»",
		apply=function(m) m.speedMul=(m.speedMul or 1)*1.12 end},
	{id="sharpeye",r="common",name="SHARP EYE",desc="Graze radius +6",icon="◉",
		apply=function(m) m.grazeBonus=(m.grazeBonus or 0)+6 end},
	{id="reserve",r="common",name="DASH RESERVE",desc="Dash CD -0.3s",icon="⟶",
		apply=function(m) m.dashCd=(m.dashCd or 1.2)-0.3 end},
	{id="patience",r="common",name="PATIENCE",desc="+2s combo timer",icon="◌",
		apply=function(m) m.comboDecay=(m.comboDecay or 4)+2 end},
	{id="hunter",r="common",name="HUNTER",desc="+1 life (cap 6)",icon="♥",
		apply=function(m)
			if _G.TFS_HUD then _G.TFS_HUD.lives=math.min(6,(_G.TFS_HUD.lives or 3)+1) end
		end},
	{id="lucky",r="common",name="LUCKY",desc="+25% score multiplier",icon="✦",
		apply=function(m) m.scoreMul=(m.scoreMul or 1)*1.25 end},
	{id="magnet",r="rare",name="MAGNETISM",desc="Keys attract within 80px",icon="◎",
		apply=function(m) m.magnet=math.min(180,(m.magnet or 0)+80) end},
	{id="slow",r="rare",name="SLOWING AURA",desc="Enemies 15% slower",icon="∿",
		apply=function(m) m.enemySpeedMul=(m.enemySpeedMul or 1)*0.85 end},
	{id="spectral",r="epic",name="SPECTRAL",desc="2s invuln wave start",icon="◈",
		apply=function(m) m.startInvuln=math.max(m.startInvuln or 0,2) end},
	{id="multi",r="epic",name="MULTITILE",desc="x2 score, +2 enemies",icon="▦",
		apply=function(m) m.scoreMul=(m.scoreMul or 1)*2 m.extraEnemies=(m.extraEnemies or 0)+2 end},
	{id="glass",r="curse",name="GLASS CANNON",desc="-1 life, x2 score",icon="▲",
		apply=function(m)
			m.scoreMul=(m.scoreMul or 1)*2
			if _G.TFS_HUD then _G.TFS_HUD.lives=math.max(1,(_G.TFS_HUD.lives or 3)-1) end
		end},
	{id="swarm",r="curse",name="SWARM",desc="+3 enemies, +50% XP",icon="※",
		apply=function(m) m.extraEnemies=(m.extraEnemies or 0)+3 m.xpMul=(m.xpMul or 1)*1.5 end},
	-- Wave 11: 4 rare/epic cards always in pool
	{id="long",r="rare",name="LONG DASH",desc="Dash duration +0.1s",icon="⟹",
		apply=function(m) m.dashDur=(m.dashDur or 0.18)+0.1 end},
	{id="keymaster",r="rare",name="KEYMASTER",desc="-1 key needed/wave",icon="⚷",
		apply=function(m) m.keyReduction=(m.keyReduction or 0)+1 end},
	{id="double",r="rare",name="DOUBLE DRAW",desc="Pick 2 cards next draft",icon="✕",
		apply=function(m) m.extraDraws=(m.extraDraws or 0)+1 end},
	{id="echoCard",r="epic",name="ECHO",desc="Every 5th key: bonus combo",icon="☯",
		apply=function(m) m.echo=true end},
	-- Wave 11: 4 legendary cards (gated by Wave 10 achievements)
	{id="cardParadox",r="legendary",name="PARADOX",desc="Each graze adds +1 to combo",icon="∞",
		unlock="grazer",
		apply=function(m) m.paradox=true end},
	{id="cardSeer",r="legendary",name="THE SEER",desc="Draft 4 cards next time",icon="⚝",
		unlock="daily3",
		apply=function(m) m.seerNext=true end},
	{id="cardAnthem",r="legendary",name="ANTHEM",desc="x3 score. Bosses every 5 waves",icon="♪",
		unlock="anthem",
		apply=function(m) m.scoreMul=(m.scoreMul or 1)*3 m.bossFreq=math.min(m.bossFreq or 10,5) end},
	{id="cardEventHorizon",r="legendary",name="EVENT HORIZON",desc="Every 10 keys: scoreMul +5%",icon="●",
		unlock="singularity",
		apply=function(m) m.eventHorizon=true end},
}

local RARITY_COLORS = {
	common=Color3.fromRGB(136,136,136),
	rare=Color3.fromRGB(122,230,255),
	epic=Color3.fromRGB(255,216,107),
	curse=Color3.fromRGB(255,107,212),
	legendary=Color3.fromRGB(255,180,60),
}
local RARITY_W = {common=55,rare=26,epic=8,curse=3,legendary=4}

-- Run mods (cards apply here)
if not _G.TFS_MODS then _G.TFS_MODS = {} end

local gui = Instance.new("ScreenGui")
gui.Name="CardDraftGUI" gui.ResetOnSpawn=false gui.DisplayOrder=8 gui.Parent=pg

local overlay = Instance.new("Frame")
overlay.Name="Overlay" overlay.Size=UDim2.new(1,0,1,0)
overlay.BackgroundColor3=Color3.fromRGB(5,5,16)
overlay.BackgroundTransparency=0.06 overlay.BorderSizePixel=0
overlay.Visible=false overlay.Parent=gui

local title = Instance.new("TextLabel")
title.Size=UDim2.new(0,400,0,36) title.Position=UDim2.new(0.5,-200,0.12,0)
title.BackgroundTransparency=1 title.Text="CHOOSE YOUR EDGE"
title.TextColor3=Color3.fromRGB(255,216,107) title.Font=Enum.Font.Code
title.TextSize=28 title.Parent=overlay

local cardRow = Instance.new("Frame")
-- Wave 11: widen to fit up to 4 cards (190px each + 16px padding * 3 = 808)
cardRow.Name="CardRow" cardRow.Size=UDim2.new(0,820,0,260)
cardRow.Position=UDim2.new(0.5,-410,0.28,0)
cardRow.BackgroundTransparency=1 cardRow.Parent=overlay

local layout = Instance.new("UIListLayout")
layout.FillDirection=Enum.FillDirection.Horizontal
layout.HorizontalAlignment=Enum.HorizontalAlignment.Center
layout.Padding=UDim.new(0,16) layout.Parent=cardRow

local function drawCards(n)
	local pool={}
	-- Wave 11: filter legendary cards by achievement unlock state
	for _,c in ipairs(CARDS) do
		if not c.unlock or (_G.TFS_ACH and _G.TFS_ACH.isUnlocked(c.unlock, _G.TFS_META)) then
			table.insert(pool,c)
		end
	end
	local picks={}
	for i=1,n do
		if #pool==0 then break end
		local tots={}
		local sum=0
		for j,c in ipairs(pool) do tots[j]=RARITY_W[c.r] or 10; sum=sum+tots[j] end
		local roll=math.random()*sum
		local pick=1
		for j,w in ipairs(tots) do roll=roll-w; if roll<=0 then pick=j break end end
		table.insert(picks,pool[pick])
		table.remove(pool,pick)
	end
	return picks
end

local function showDraft()
	-- Clear old cards
	for _,c in ipairs(cardRow:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end

	-- Wave 11: extraDraws (DOUBLE DRAW) adds, seerNext (THE SEER) overrides to 4 once
	local n = 3 + ((_G.TFS_MODS and _G.TFS_MODS.extraDraws) or 0)
	if _G.TFS_MODS and _G.TFS_MODS.seerNext then
		n = math.max(n, 4)
		_G.TFS_MODS.seerNext = false  -- consume one-shot
	end
	local picks = drawCards(n)
	for i,card in ipairs(picks) do
		local btn = Instance.new("TextButton")
		btn.Size=UDim2.new(0,190,0,260)
		btn.BackgroundColor3=Color3.fromRGB(20,20,40)
		btn.BackgroundTransparency=0.1
		btn.Text=""
		btn.AutoButtonColor=true
		btn.Parent=cardRow

		local stroke=Instance.new("UIStroke")
		stroke.Color=RARITY_COLORS[card.r] or Color3.fromRGB(136,136,136)
		stroke.Thickness=2 stroke.Parent=btn

		local corner=Instance.new("UICorner")
		corner.CornerRadius=UDim.new(0,6) corner.Parent=btn

		local rar=Instance.new("TextLabel")
		rar.Size=UDim2.new(1,0,0,14) rar.Position=UDim2.new(0,0,0,10)
		rar.BackgroundTransparency=1 rar.Text=string.upper(card.r)
		rar.TextColor3=RARITY_COLORS[card.r] rar.Font=Enum.Font.Code
		rar.TextSize=10 rar.Parent=btn

		local nm=Instance.new("TextLabel")
		nm.Size=UDim2.new(1,-20,0,20) nm.Position=UDim2.new(0,10,0,30)
		nm.BackgroundTransparency=1 nm.Text=card.name
		nm.TextColor3=Color3.fromRGB(255,255,255) nm.Font=Enum.Font.Code
		nm.TextSize=15 nm.Parent=btn

		local ico=Instance.new("TextLabel")
		ico.Size=UDim2.new(1,0,0,50) ico.Position=UDim2.new(0,0,0,70)
		ico.BackgroundTransparency=1 ico.Text=card.icon
		ico.TextColor3=Color3.fromRGB(255,255,255) ico.Font=Enum.Font.Code
		ico.TextSize=40 ico.Parent=btn

		local desc=Instance.new("TextLabel")
		desc.Size=UDim2.new(1,-20,0,60) desc.Position=UDim2.new(0,10,0,140)
		desc.BackgroundTransparency=1 desc.Text=card.desc
		desc.TextColor3=Color3.fromRGB(200,200,200) desc.Font=Enum.Font.Code
		desc.TextSize=12 desc.TextWrapped=true desc.Parent=btn

		btn.MouseButton1Click:Connect(function()
			-- Apply card
			card.apply(_G.TFS_MODS)
			if _G.TFS_AUDIO then _G.TFS_AUDIO.play("sfx_card") end
			overlay.Visible=false
			_G.TFS_HUD.drafting=false
		end)
	end

	overlay.Visible=true
	if _G.TFS_HUD then _G.TFS_HUD.drafting=true end
end

-- Expose globally so KeySystem can trigger drafts
_G.TFS_DRAFT = { show = showDraft }

print("[TFS] Card draft ready")
