-- TFS_TILE :: ARENA - Enemy System
local Run = game:GetService("RunService")
local CUBE_Y = 2
local BX, BZ = 58, 43
local enemies = {}
local playerCube = nil

-- Enemy config per type
local TYPES = {
	patrol_h = { color = Color3.fromRGB(255,77,77), speed = 30 },
	patrol_v = { color = Color3.fromRGB(255,77,77), speed = 30 },
	chaser   = { color = Color3.fromRGB(255,139,77), speed = 18 },
	bouncer  = { color = Color3.fromRGB(255,77,255), speed = 35 },
	sniper   = { color = Color3.fromRGB(217,127,255), speed = 0 },
	splitter = { color = Color3.fromRGB(255,139,255), speed = 32 },
	teleporter = { color = Color3.fromRGB(201,127,255), speed = 25 },
}

local function makeEnemy(etype, x, z)
	local cfg = TYPES[etype]
	local p = Instance.new("Part")
	p.Name = "Enemy_" .. etype
	p.Size = Vector3.new(2.8, 2.8, 2.8)
	p.Color = cfg.color
	p.Material = Enum.Material.Neon
	p.Transparency = 0.1
	p.Anchored = true
	p.CanCollide = false
	p.Position = Vector3.new(x, CUBE_Y, z)
	p.Parent = workspace

	-- Eyes (Wave 14: bigger + light-emitting so faces read at top-down camera)
	local eye1 = Instance.new("Part")
	eye1.Size = Vector3.new(0.7, 0.7, 0.15)
	eye1.Color = Color3.fromRGB(255,255,255)
	eye1.Material = Enum.Material.Neon
	eye1.Anchored = true
	eye1.CanCollide = false
	eye1.Position = p.Position + Vector3.new(-0.6, 0.5, -1.4)
	eye1.Parent = workspace

	local eye2 = eye1:Clone()
	eye2.Position = p.Position + Vector3.new(0.6, 0.5, -1.4)
	eye2.Parent = workspace

	local dx, dz = 0, 0
	if etype == "patrol_h" then dx = cfg.speed * (math.random() > 0.5 and 1 or -1)
	elseif etype == "patrol_v" then dz = cfg.speed * (math.random() > 0.5 and 1 or -1)
	elseif etype == "bouncer" then
		local ang = math.random() * math.pi * 2
		dx = math.cos(ang) * cfg.speed
		dz = math.sin(ang) * cfg.speed
	end

	table.insert(enemies, {
		part = p, eye1 = eye1, eye2 = eye2,
		etype = etype, cfg = cfg,
		x = x, z = z, dx = dx, dz = dz,
	})
	return p
end

local function spawnWave(count, speedMul)
	-- Clear old enemies
	for _, e in ipairs(enemies) do
		if e.part then e.part:Destroy() end
		if e.eye1 then e.eye1:Destroy() end
		if e.eye2 then e.eye2:Destroy() end
	end
	enemies = {}

	for i = 1, count do
		local x = math.random(-40, 40)
		local z = math.random(-30, 30)
		-- Don't spawn too close to center (player spawn)
		if math.abs(x) < 15 and math.abs(z) < 15 then
			x = x + (x >= 0 and 20 or -20)
		end
			local w = _G.TFS_HUD and _G.TFS_HUD.wave or 1
		local roll = math.random()
		local etype
		local snipeChance = w >= 6 and 0.12 or 0
		local splitChance = w >= 8 and 0.12 or 0
		local teleChance = w >= 12 and 0.10 or 0
		if roll < snipeChance then etype = "sniper"
		elseif roll < snipeChance + splitChance then etype = "splitter"
		elseif roll < snipeChance + splitChance + teleChance then etype = "teleporter"
		elseif roll < 0.4 then etype = "patrol_h"
		elseif roll < 0.7 then etype = "patrol_v"
		elseif roll < 0.9 then etype = "chaser"
		else etype = "bouncer" end
		makeEnemy(etype, x, z)
	end
end

-- Update enemies every frame
Run.RenderStepped:Connect(function(dt)
	-- Find player cube
	if not playerCube or not playerCube.Parent then
		playerCube = workspace:FindFirstChild("TFS_Cube")
		if not playerCube then return end
	end

	-- Freeze during card draft or death
	if _G.TFS_HUD and (_G.TFS_HUD.drafting or _G.TFS_HUD.dead) then return end

	local pp = playerCube.Position

	for _, e in ipairs(enemies) do
		-- Chaser AI
		if e.etype == "chaser" then
			local toP = Vector3.new(pp.X - e.x, 0, pp.Z - e.z)
			if toP.Magnitude > 1 then
				local dir = toP.Unit
				e.dx = dir.X * e.cfg.speed
				e.dz = dir.Z * e.cfg.speed
			end
		end

		-- Sniper AI: stationary, fires projectile at player periodically
		if e.etype == "sniper" then
			e.dx = 0; e.dz = 0
			e.chargeTime = (e.chargeTime or 3) - dt
			-- Warning line when charging
			if e.chargeTime < 1.2 and e.chargeTime > 0 then
				e.part.Color = Color3.fromRGB(255, 200, 255)
			else
				e.part.Color = e.cfg.color
			end
			if e.chargeTime <= 0 then
				e.chargeTime = 2.5 + math.random() * 1.5
				-- Fire projectile
				local toP = Vector3.new(pp.X - e.x, 0, pp.Z - e.z)
				if toP.Magnitude > 1 then
					local dir = toP.Unit
					local proj = Instance.new("Part")
					proj.Name = "Projectile"
					proj.Size = Vector3.new(1, 1, 1)
					proj.Color = Color3.fromRGB(255, 139, 255)
					proj.Material = Enum.Material.Neon
					proj.Anchored = true
					proj.CanCollide = false
					proj.Position = Vector3.new(e.x, CUBE_Y, e.z)
					proj.Parent = workspace
					-- Projectile flies in a straight line
					local pdx, pdz = dir.X * 45, dir.Z * 45
					local px, pz = e.x, e.z
					local life = 3
					task.spawn(function()
						while life > 0 and proj.Parent do
							local d = task.wait()
							if _G.TFS_HUD and (_G.TFS_HUD.drafting or _G.TFS_HUD.dead) then continue end
							life = life - d
							px = px + pdx * d
							pz = pz + pdz * d
							proj.Position = Vector3.new(px, CUBE_Y, pz)
							-- Hit wall = destroy
							if math.abs(px) > BX or math.abs(pz) > BZ then proj:Destroy() return end
							-- Hit player
							local pp2 = playerCube and playerCube.Position
							if pp2 and math.sqrt((pp2.X-px)^2+(pp2.Z-pz)^2) < 2.2 then
								if _G.TFS_HUD and not _G.TFS_HUD.invuln and not _G.TFS_HUD.dead and not _G.TFS_HUD.dashing then
									-- Wave 12: GRIT skill / HEAVY shield absorbs first hit
									if _G.TFS_MODS and _G.TFS_MODS.shield then
										_G.TFS_MODS.shield = false
										_G.TFS_HUD.invuln = true
										task.delay(1.4, function() if _G.TFS_HUD then _G.TFS_HUD.invuln = false end end)
									else
										_G.TFS_HUD.lives = math.max(0, (_G.TFS_HUD.lives or 3) - 1)
										_G.TFS_HUD.hitsTaken = (_G.TFS_HUD.hitsTaken or 0) + 1
										_G.TFS_HUD.invuln = true
										task.delay(1.4, function() if _G.TFS_HUD then _G.TFS_HUD.invuln = false end end)
										if _G.TFS_HUD.lives <= 0 then _G.TFS_HUD.dead = true end
									end
								end
								proj:Destroy()
								return
							end
						end
					end)
				end
			end
		end

		-- Teleporter AI: blinks to new position every 3-5s
		if e.etype == "teleporter" then
			e.teleTimer = (e.teleTimer or (3 + math.random() * 2)) - dt
			if e.teleTimer <= 0 then
				e.teleTimer = 3 + math.random() * 2
				e.x = math.random(-40, 40)
				e.z = math.random(-30, 30)
				e.part.Transparency = 0.8
				task.delay(0.3, function()
					if e.part then e.part.Transparency = 0.1 end
				end)
			end
		end

		-- Move (Phase 9: enemySpeedMul from ascension/cards/aspect)
		local em = (_G.TFS_MODS and _G.TFS_MODS.enemySpeedMul) or 1
		e.x = e.x + e.dx * dt * em
		e.z = e.z + e.dz * dt * em

		-- Wall bounce
		if e.x < -BX then e.x = -BX; e.dx = -e.dx end
		if e.x > BX then e.x = BX; e.dx = -e.dx end
		if e.z < -BZ then e.z = -BZ; e.dz = -e.dz end
		if e.z > BZ then e.z = BZ; e.dz = -e.dz end

		-- Apply position
		e.part.Position = Vector3.new(e.x, CUBE_Y, e.z)
		-- Wave 14: eyes track the bigger position offset
		e.eye1.Position = Vector3.new(e.x - 0.6, CUBE_Y + 0.5, e.z - 1.4)
		e.eye2.Position = Vector3.new(e.x + 0.6, CUBE_Y + 0.5, e.z - 1.4)

		-- Collision with player (distance check)
		local dist = math.sqrt((pp.X - e.x)^2 + (pp.Z - e.z)^2)
		-- Dash-kill: snipers and splitters can be destroyed by dashing through them
		if dist < 2.8 and _G.TFS_HUD and _G.TFS_HUD.dashing and not e._dashKilled then
			if e.etype == "sniper" then
				e._dashKilled = true
				e.part.Color = Color3.fromRGB(255,255,255)
				if _G.TFS_AUDIO then _G.TFS_AUDIO.play("sfx_bossHit") end
				local sc = 300 * (_G.TFS_HUD.combo or 1)
				_G.TFS_HUD.score = (_G.TFS_HUD.score or 0) + sc
				task.delay(0.15, function()
					if e.part then e.part:Destroy() end
					if e.eye1 then e.eye1:Destroy() end
					if e.eye2 then e.eye2:Destroy() end
				end)
			elseif e.etype == "splitter" and (e.generation or 0) == 0 then
				e._dashKilled = true
				if _G.TFS_AUDIO then _G.TFS_AUDIO.play("sfx_bossHit") end
				_G.TFS_HUD.score = (_G.TFS_HUD.score or 0) + 150 * (_G.TFS_HUD.combo or 1)
				-- Split into 2 smaller bouncers
				local spd = 40
				for _, ang in ipairs({0.7, -0.7}) do
					local a = math.atan2(e.dz, e.dx) + ang
					local ne = makeEnemy("bouncer", e.x, e.z)
					-- Make it smaller
					for _, en in ipairs(enemies) do
						if en.part == ne then
							en.part.Size = Vector3.new(1.8,1.8,1.8)
							en.part.Color = Color3.fromRGB(255,139,255)
							en.dx = math.cos(a) * spd
							en.dz = math.sin(a) * spd
							break
						end
					end
				end
				task.delay(0.1, function()
					if e.part then e.part:Destroy() end
					if e.eye1 then e.eye1:Destroy() end
					if e.eye2 then e.eye2:Destroy() end
				end)
			end
		end
		if dist < 2.8 then
			if _G.TFS_HUD and not _G.TFS_HUD.invuln and not _G.TFS_HUD.dead and not _G.TFS_HUD.dashing then
				-- Wave 12: GRIT skill / HEAVY shield absorbs first hit
				if _G.TFS_MODS and _G.TFS_MODS.shield then
					_G.TFS_MODS.shield = false
					_G.TFS_HUD.invuln = true
					if _G.TFS_AUDIO then _G.TFS_AUDIO.play("sfx_graze") end
					task.delay(1.4, function() if _G.TFS_HUD then _G.TFS_HUD.invuln = false end end)
				else
					_G.TFS_HUD.lives = math.max(0, (_G.TFS_HUD.lives or 3) - 1)
					_G.TFS_HUD.hitsTaken = (_G.TFS_HUD.hitsTaken or 0) + 1
					_G.TFS_HUD.invuln = true
					if _G.TFS_AUDIO then _G.TFS_AUDIO.play("sfx_hit") end
					if playerCube then
						playerCube.Color = Color3.fromRGB(255, 80, 80)
					end
					-- 1.4s invuln (matches web version)
					task.delay(1.4, function()
						if _G.TFS_HUD then _G.TFS_HUD.invuln = false end
						if playerCube and not (_G.TFS_HUD and _G.TFS_HUD.dead) then
							playerCube.Color = Color3.fromRGB(122, 230, 255)
						end
					end)
					-- Death check
					if _G.TFS_HUD.lives <= 0 then
						_G.TFS_HUD.dead = true
						if _G.TFS_AUDIO then _G.TFS_AUDIO.play("sfx_die") end
						if playerCube then
							playerCube.Color = Color3.fromRGB(255, 40, 40)
							playerCube.Transparency = 0.6
						end
					end
				end
			end
		end
	end
end)

-- Expose for other scripts
_G.TFS_ENEMIES = {
	spawnWave = spawnWave,
	enemies = enemies,
}

-- Initial enemy spawn deferred — KeySystem.startWave invokes _G.TFS_ENEMIES.spawnWave
-- after CharSelect picks a character (prevents auto-death while player is choosing).
task.wait(1)
print("[TFS] Enemy system ready")
