local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local CAS = game:GetService("ContextActionService")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local cam = workspace.CurrentCamera

local SPD,DSPD,DDUR,DCD,CAMH,CY = 46,144,0.18,1.2,130,2
local BX,BZ = 58,43
local cube,px,pz = nil,0,0
local dashing,ddx,ddz,dtimer,dcd = false,0,0,0,0
local mv = {w=false,s=false,a=false,d=false}

local function bind(n,k,s)
	CAS:BindAction(n,function(_,st)
		mv[s]=(st==Enum.UserInputState.Begin)
		return Enum.ContextActionResult.Sink
	end,false,k)
end
bind("W",Enum.KeyCode.W,"w") bind("S",Enum.KeyCode.S,"s")
bind("A",Enum.KeyCode.A,"a") bind("D",Enum.KeyCode.D,"d")
bind("Up",Enum.KeyCode.Up,"w") bind("Dn",Enum.KeyCode.Down,"s")
bind("Lt",Enum.KeyCode.Left,"a") bind("Rt",Enum.KeyCode.Right,"d")

local function dir()
	local x,z=0,0
	if mv.w then z=z-1 end
	if mv.s then z=z+1 end
	if mv.a then x=x-1 end
	if mv.d then x=x+1 end
	local m=math.sqrt(x*x+z*z)
	if m>0 then x=x/m z=z/m end
	return x,z,m
end

CAS:BindAction("Dash",function(_,st)
	if st~=Enum.UserInputState.Begin then return end
	if not dashing and dcd<=0 then
		local x,z,m=dir()
		if m>0 then
			-- Wave 11: dashDur (LONG DASH) and dashCd (DASH RESERVE/skill DASH MASTERY) from mods
			local dur = (_G.TFS_MODS and _G.TFS_MODS.dashDur) or DDUR
			local cd  = (_G.TFS_MODS and _G.TFS_MODS.dashCd)  or DCD
			dashing=true dtimer=dur dcd=cd ddx=x ddz=z
			if cube then cube.Color=Color3.fromRGB(182,255,107) end
			if _G.TFS_AUDIO then _G.TFS_AUDIO.play("sfx_dash") end
			-- Wave 10: per-run dash counter for GROUNDED achievement
			if _G.TFS_HUD then _G.TFS_HUD.dashesUsed = (_G.TFS_HUD.dashesUsed or 0) + 1 end
		end
	end
	return Enum.ContextActionResult.Sink
end,false,Enum.KeyCode.Space)

local function hideChar(c)
	if not c then return end
	task.wait(0.2)
	for _,d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") then d.Transparency=1 d.CanCollide=false d.CastShadow=false end
	end
	for _,a in ipairs(c:GetChildren()) do if a:IsA("Accessory") then a:Destroy() end end
	local h=c:FindFirstChildOfClass("Humanoid")
	if h then h.WalkSpeed=0 h.JumpPower=0 h.JumpHeight=0 end
	local r=c:FindFirstChild("HumanoidRootPart")
	if r then r.Anchored=true r.CFrame=CFrame.new(0,-10,0) end
end

Run.RenderStepped:Connect(function(dt)
	if not cube then return end
	if _G.TFS_HUD and (_G.TFS_HUD.dead or _G.TFS_HUD.drafting) then return end
	if dcd>0 then dcd=dcd-dt end
	local sMul = (_G.TFS_MODS and _G.TFS_MODS.speedMul) or 1
	local s=SPD*sMul
	local x,z,m=dir()
	if dashing then
		dtimer=dtimer-dt s=DSPD x=ddx z=ddz m=1
		if dtimer<=0 then
			dashing=false
			cube.Color=Color3.fromRGB(122,230,255)
		end
	end
	if m>0 then
		px=math.clamp(px+x*s*dt,-BX,BX)
		pz=math.clamp(pz+z*s*dt,-BZ,BZ)
	end
	cube.Position=Vector3.new(px,CY,pz)
	cam.CameraType=Enum.CameraType.Scriptable
	-- Camera FIXED on arena center (not following player) so cube visibly moves
	cam.CFrame=CFrame.lookAt(Vector3.new(0,CY+CAMH,18),Vector3.new(0,CY,0))
	if _G.TFS_HUD then
		_G.TFS_HUD.dashCooldown=math.max(0,dcd)
		_G.TFS_HUD.dashMaxCooldown=DCD
		_G.TFS_HUD.dashing=dashing
	end
end)

player.CharacterAdded:Connect(hideChar)
if player.Character then hideChar(player.Character) end

workspace:WaitForChild("Arena",30)
cube=Instance.new("Part")
cube.Name="TFS_Cube" cube.Size=Vector3.new(3,3,3)
cube.Color=Color3.fromRGB(122,230,255) cube.Material=Enum.Material.Neon
cube.Transparency=0.15 cube.Anchored=true cube.CanCollide=false
local gl=Instance.new("PointLight") gl.Color=Color3.fromRGB(122,230,255) gl.Range=16 gl.Brightness=1.2 gl.Parent=cube
-- TFS_TILE decals on all 6 faces
local IMG="IMAGEID_f3084e87-8d52-4895-a796-ec53fb6329a8"
for _,face in ipairs({Enum.NormalId.Front,Enum.NormalId.Back,Enum.NormalId.Left,Enum.NormalId.Right,Enum.NormalId.Top,Enum.NormalId.Bottom}) do
	local d=Instance.new("Decal") d.Texture=IMG d.Face=face d.Parent=cube
end
cube.CFrame=CFrame.new(0,CY,0)
cube.Parent=workspace
print("[TFS] READY")
