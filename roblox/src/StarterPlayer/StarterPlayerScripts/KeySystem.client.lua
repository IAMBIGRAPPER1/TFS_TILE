-- TFS_TILE :: ARENA - Key Collection + Wave Progression
local Run = game:GetService("RunService")
local CUBE_Y = 2
local BX, BZ = 50, 35
local keys = {}
local wave = 1
local keysNeeded = 3
local keysCollected = 0
local combo = 1
local comboTimer = 0
local COMBO_DECAY = 4.0
local score = 0
local playerCube = nil
local runGen = 0
local maxComboThisRun = 1
local bossKillsThisRun = 0
local keysTotal = 0  -- Wave 11: total keys this run for EVENT HORIZON compounding

local function spawnKey(x, z)
	local p = Instance.new("Part")
	p.Name = "TFS_Key"
	-- Wave 14: bigger + brighter to match web's gold-tile presence
	p.Size = Vector3.new(2.6, 2.6, 2.6)
	p.Color = Color3.fromRGB(255, 216, 107)
	p.Material = Enum.Material.Neon
	p.Transparency = 0.05
	p.Anchored = true
	p.CanCollide = false
	p.Shape = Enum.PartType.Block
	p.Position = Vector3.new(x, CUBE_Y, z)
	p.Parent = workspace

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 216, 107)
	light.Range = 14
	light.Brightness = 1.6
	light.Parent = p

	table.insert(keys, { part = p, x = x, z = z, pulse = math.random() * 6, taken = false })
end

local function clearKeys()
	for _, k in ipairs(keys) do
		if k.part then k.part:Destroy() end
	end
	keys = {}
end

local function spawnWaveKeys(count)
	clearKeys()
	for i = 1, count do
		local x = math.random(-BX, BX)
		local z = math.random(-BZ, BZ)
		spawnKey(x, z)
	end
	keysCollected = 0
	keysNeeded = count
end

-- Boss names (matching web version)
local BOSS_NAMES = {
	"THE FIRST HUNGER", "SILENT MASS", "VOID PILGRIM", "APEX MIRROR",
	"THE UNNAMED", "ECHO SOVEREIGN", "DECAY WARDEN", "GENESIS REVENANT",
	"SEVENTH SHAPE", "THE LAST",
}
local bossCount = 0
local bossActive = false
local boss = nil
local bossHP = 0
local bossMaxHP = 0
local bossX, bossZ = 0, 0
local bossDx, bossDz = 12, 9

local function spawnBoss(w)
	bossCount = bossCount + 1
	local hp = 3 + math.floor(w / 10)
	bossHP = hp
	bossMaxHP = hp
	bossActive = true
	bossX, bossZ = 0, -30

	boss = Instance.new("Part")
	boss.Name = "TFS_Boss"
	boss.Size = Vector3.new(8, 8, 8)
	boss.Color = Color3.fromRGB(255, 107, 212)
	boss.Material = Enum.Material.Neon
	boss.Transparency = 0.1
	boss.Anchored = true
	boss.CanCollide = false
	boss.Position = Vector3.new(bossX, CUBE_Y + 1, bossZ)
	boss.Parent = workspace

	-- Boss eyes
	local e1 = Instance.new("Part")
	e1.Name = "BossEye1"
	e1.Size = Vector3.new(1.2, 1.2, 0.2)
	e1.Color = Color3.fromRGB(255, 255, 255)
	e1.Material = Enum.Material.Neon
	e1.Anchored = true
	e1.CanCollide = false
	e1.Parent = workspace

	local e2 = e1:Clone()
	e2.Name = "BossEye2"
	e2.Parent = workspace

	-- HP bar (BillboardGui)
	local bbg = Instance.new("BillboardGui")
	bbg.Size = UDim2.new(0, 100, 0, 12)
	bbg.StudsOffset = Vector3.new(0, 5.5, 0)
	bbg.Adornee = boss
	bbg.Parent = boss

	local bgBar = Instance.new("Frame")
	bgBar.Size = UDim2.new(1, 0, 1, 0)
	bgBar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	bgBar.BorderSizePixel = 0
	bgBar.Parent = bbg

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(255, 107, 212)
	fill.BorderSizePixel = 0
	fill.Parent = bgBar

	local bname = BOSS_NAMES[math.min(bossCount, #BOSS_NAMES)]
	if _G.TFS_AUDIO then
		_G.TFS_AUDIO.play("sfx_boss")
		_G.TFS_AUDIO.setAmbient("confrontation")
	end
	print("[TFS] BOSS:", bname)
end

local function destroyBoss()
	if boss then boss:Destroy() end
	for _, c in ipairs(workspace:GetChildren()) do
		if c.Name == "BossEye1" or c.Name == "BossEye2" then c:Destroy() end
	end
	boss = nil
	bossActive = false
end

local function startWave(w)
	runGen = runGen + 1
	if w == 1 then
		score = 0
		combo = 1
		comboTimer = 0
		bossCount = 0
		maxComboThisRun = 1
		bossKillsThisRun = 0
		keysTotal = 0
		if _G.TFS_HUD then
			_G.TFS_HUD.score = 0
			_G.TFS_HUD.combo = 1
			_G.TFS_HUD.maxCombo = 1
			_G.TFS_HUD.bossKills = 0
			-- Wave 10: per-run stat counters for achievement checks
			_G.TFS_HUD.dashesUsed = 0
			_G.TFS_HUD.hitsTaken = 0
			_G.TFS_HUD.grazes = 0
		end
	end
	wave = w
	-- Wave 12: SURVIVOR skill grants +1 life every 5 waves cleared (cap 5)
	if w > 1 and (_G.TFS_MODS and _G.TFS_MODS.survivor) and ((w - 1) % 5) == 0 then
		if _G.TFS_HUD then
			_G.TFS_HUD.lives = math.min((_G.TFS_HUD.lives or 3) + 1, 5)
		end
	end
	-- Phase 9: ascension can change boss frequency
	local bossFreq = (_G.TFS_MODS and _G.TFS_MODS.bossFreq) or 10
	local isBoss = (w % bossFreq == 0) and w > 0
	-- Phase 9: extraEnemies (cards/ascension), keyReduction (cards/ascension/echo)
	local extraE = (_G.TFS_MODS and _G.TFS_MODS.extraEnemies) or 0
	local keyDelta = (_G.TFS_MODS and _G.TFS_MODS.keyReduction) or 0
	local enemyCount = math.min(20, 2 + math.floor(w * 0.6) + extraE)
	local keyCount = math.max(1, math.min(10, 3 + math.floor(w / 2.5) - keyDelta))

	-- Clean up old boss
	destroyBoss()

	if isBoss then
		-- Boss wave: fewer regular enemies, no keys (defeat boss to clear)
		if _G.TFS_ENEMIES and _G.TFS_ENEMIES.spawnWave then
			_G.TFS_ENEMIES.spawnWave(2 + math.floor(w / 10), 1 + (w - 1) * 0.07)
		end
		clearKeys()
		keysCollected = 0
		keysNeeded = 0
		spawnBoss(w)
	else
		if _G.TFS_ENEMIES and _G.TFS_ENEMIES.spawnWave then
			_G.TFS_ENEMIES.spawnWave(enemyCount, 1 + (w - 1) * 0.07)
		end
		spawnWaveKeys(keyCount)
	end

	-- Update HUD + reset aspect
	if _G.TFS_HUD then
		_G.TFS_HUD.wave = w
		_G.TFS_HUD.lives = _G.TFS_HUD.lives or 3
		_G.TFS_HUD.keysCollected = 0
		_G.TFS_HUD.keysNeeded = keyCount
	end
	if _G.TFS_ASPECT then _G.TFS_ASPECT.reset() end

	print("[TFS] Wave", w, ":", enemyCount, "enemies", isBoss and "+ BOSS" or "", keyCount, "keys")
end

-- Expose startWave globally for restart
_G.TFS_WAVE = { startWave = startWave }

Run.RenderStepped:Connect(function(dt)
	if not playerCube or not playerCube.Parent then
		playerCube = workspace:FindFirstChild("TFS_Cube")
		if not playerCube then return end
	end

	local pp = playerCube.Position

	-- Boss update (frozen during draft/death)
	if bossActive and boss and boss.Parent and not (_G.TFS_HUD and (_G.TFS_HUD.drafting or _G.TFS_HUD.dead)) then
		-- Gentle homing toward player
		local toP = Vector3.new(pp.X - bossX, 0, pp.Z - bossZ)
		if toP.Magnitude > 1 then
			local d = toP.Unit
			local bossSpd = 14 + wave * 0.6
			bossDx = bossDx * 0.98 + d.X * bossSpd * 0.02
			bossDz = bossDz * 0.98 + d.Z * bossSpd * 0.02
		end
		bossX = math.clamp(bossX + bossDx * dt, -BX, BX)
		bossZ = math.clamp(bossZ + bossDz * dt, -BZ, BZ)
		if bossX <= -BX or bossX >= BX then bossDx = -bossDx end
		if bossZ <= -BZ or bossZ >= BZ then bossDz = -bossDz end
		boss.Position = Vector3.new(bossX, CUBE_Y + 1, bossZ)
		-- Eyes
		local e1 = workspace:FindFirstChild("BossEye1")
		local e2 = workspace:FindFirstChild("BossEye2")
		if e1 then e1.Position = Vector3.new(bossX - 1.5, CUBE_Y + 1.5, bossZ - 4) end
		if e2 then e2.Position = Vector3.new(bossX + 1.5, CUBE_Y + 1.5, bossZ - 4) end

		-- Dash-hit detection (player dashing + overlapping boss)
		local bDist = math.sqrt((pp.X - bossX)^2 + (pp.Z - bossZ)^2)
		if bDist < 5.5 and _G.TFS_HUD and _G.TFS_HUD.dashing then
			if not _G.TFS_HUD.bossHitThisDash then
				_G.TFS_HUD.bossHitThisDash = true
				bossHP = bossHP - 1
				if _G.TFS_AUDIO then _G.TFS_AUDIO.play("sfx_bossHit") end
				boss.Color = Color3.fromRGB(255, 255, 255)
				task.delay(0.2, function()
					if boss then boss.Color = Color3.fromRGB(255, 107, 212) end
				end)
				-- Update HP bar
				local fill = boss:FindFirstChild("Fill", true)
				if fill then fill.Size = UDim2.new(bossHP / bossMaxHP, 0, 1, 0) end
				local sMul = (_G.TFS_MODS and _G.TFS_MODS.scoreMul) or 1
				score = score + math.floor(500 * combo * sMul)
				if _G.TFS_HUD then _G.TFS_HUD.score = score end
				-- Boss defeated?
				if bossHP <= 0 then
					if _G.TFS_AUDIO then _G.TFS_AUDIO.play("sfx_bossDie") end
					destroyBoss()
					score = score + math.floor(3000 * wave * sMul)
					bossKillsThisRun = bossKillsThisRun + 1
					if _G.TFS_HUD then
						_G.TFS_HUD.score = score
						_G.TFS_HUD.bossKills = bossKillsThisRun
						-- Phase 9: noHeals from ascension blocks the +1 life on boss kill
						if not (_G.TFS_MODS and _G.TFS_MODS.noHeals) then
							_G.TFS_HUD.lives = math.min((_G.TFS_HUD.lives or 3) + 1, 5)
						end
					end
					local thisGen = runGen
					local nextWave = wave + 1
					task.delay(1.2, function()
						if thisGen ~= runGen then return end
						if _G.TFS_DRAFT then _G.TFS_DRAFT.show() end
						task.spawn(function()
							while _G.TFS_HUD and _G.TFS_HUD.drafting do task.wait(0.1) end
							if thisGen ~= runGen then return end
							startWave(nextWave)
						end)
					end)
				end
			end
		elseif bDist < 5.5 and _G.TFS_HUD and not _G.TFS_HUD.dashing then
			-- Body contact hurts player (not during dash)
			if not _G.TFS_HUD.invuln and not _G.TFS_HUD.dead and not _G.TFS_HUD.dashing then
				-- Wave 12: GRIT skill / HEAVY shield absorbs first hit
				if _G.TFS_MODS and _G.TFS_MODS.shield then
					_G.TFS_MODS.shield = false
					_G.TFS_HUD.invuln = true
					task.delay(1.4, function() if _G.TFS_HUD then _G.TFS_HUD.invuln = false end end)
				else
					_G.TFS_HUD.lives = math.max(0, (_G.TFS_HUD.lives or 3) - 1)
					_G.TFS_HUD.hitsTaken = (_G.TFS_HUD.hitsTaken or 0) + 1
					_G.TFS_HUD.invuln = true
					task.delay(1.4, function()
						if _G.TFS_HUD then _G.TFS_HUD.invuln = false end
					end)
					if _G.TFS_HUD.lives <= 0 then _G.TFS_HUD.dead = true end
				end
			end
		end
		-- Reset dash-hit flag when not dashing
		if _G.TFS_HUD and not _G.TFS_HUD.dashing then
			_G.TFS_HUD.bossHitThisDash = false
		end
	end

	-- Combo decay
	if comboTimer > 0 then
		comboTimer = comboTimer - dt
		if comboTimer <= 0 and combo > 1 then
			combo = 1
		end
	end

	-- Check key proximity
	for _, k in ipairs(keys) do
		if not k.taken then
			-- Spin + bob
			k.pulse = k.pulse + dt * 3
			local bob = math.sin(k.pulse) * 0.3

			-- Magnetism: pull keys toward player
			local mag = _G.TFS_MODS and _G.TFS_MODS.magnet or 0
			if mag > 0 then
				local kd = math.sqrt((pp.X - k.x)^2 + (pp.Z - k.z)^2)
				if kd < mag/2 and kd > 0.5 then
					local pull = 28 * dt
					k.x = k.x + (pp.X - k.x) / kd * pull
					k.z = k.z + (pp.Z - k.z) / kd * pull
				end
			end

			k.part.Position = Vector3.new(k.x, CUBE_Y + bob, k.z)
			k.part.Orientation = Vector3.new(0, k.pulse * 40, 0)

			-- Collection check
			local dist = math.sqrt((pp.X - k.x)^2 + (pp.Z - k.z)^2)
			if dist < 2.5 then
				k.taken = true
				k.part:Destroy()
				keysCollected = keysCollected + 1
				if _G.TFS_AUDIO then _G.TFS_AUDIO.play(combo >= 16 and "sfx_pickup_max" or "sfx_pickup") end

				-- Combo
				combo = math.min(combo + 1, 16)
				comboTimer = (_G.TFS_MODS and _G.TFS_MODS.comboDecay) or COMBO_DECAY
				-- Wave 11: ECHO card grants bonus combo every 5th key
				if _G.TFS_MODS and _G.TFS_MODS.echo and (keysCollected % 5) == 0 then
					combo = math.min(combo + 1, 16)
				end
				-- Wave 11: EVENT HORIZON compounds scoreMul every 10 total keys
				keysTotal = keysTotal + 1
				if _G.TFS_MODS and _G.TFS_MODS.eventHorizon and (keysTotal % 10) == 0 then
					_G.TFS_MODS.scoreMul = (_G.TFS_MODS.scoreMul or 1) * 1.05
				end
				if combo > maxComboThisRun then maxComboThisRun = combo end

				-- Score (Phase 9: scoreMul from chars/cards/ascension)
				local sMul = (_G.TFS_MODS and _G.TFS_MODS.scoreMul) or 1
				local gain = math.floor(100 * combo * sMul)
				score = score + gain

				-- Update HUD
				if _G.TFS_HUD then
					_G.TFS_HUD.score = score
					_G.TFS_HUD.combo = combo
					_G.TFS_HUD.maxCombo = maxComboThisRun
					_G.TFS_HUD.keysCollected = keysCollected
					_G.TFS_HUD.keysNeeded = keysNeeded
				end

				-- Wave clear?
				if keysCollected >= keysNeeded then
					if _G.TFS_AUDIO then _G.TFS_AUDIO.play("sfx_wave") end
					score = score + math.floor(500 * wave * sMul)
					if _G.TFS_HUD then _G.TFS_HUD.score = score end
					local thisGen = runGen
					local nextWave = wave + 1
					task.delay(0.8, function()
						if thisGen ~= runGen then return end
						if _G.TFS_DRAFT then _G.TFS_DRAFT.show() end
						task.spawn(function()
							while _G.TFS_HUD and _G.TFS_HUD.drafting do task.wait(0.1) end
							if thisGen ~= runGen then return end
							startWave(nextWave)
						end)
					end)
				end
			end
		end
	end
end)

-- Init: do NOT auto-start. CharSelect.applyAndStart calls _G.TFS_WAVE.startWave(1)
-- when the player clicks START. If CharSelect is missing, the game will sit idle
-- with no enemies/keys spawned — that's correct behavior, not a stuck state.
print("[TFS] Key system ready (waiting for CharSelect)")
