-- TFS_TILE — Arena Builder (Roblox Wave 14)
-- Server script that augments the static Workspace.Arena Floor + perimeter walls
-- with the visual elements that make the web version feel like a *place*:
--   - 4 interior wall pillars (matches web GENESIS layout)
--   - Floor grid via SurfaceGui line frames (matches web's faint blue grid)
--
-- Idempotent: re-running this is safe; existing pillars/grid are reused.
-- Runs at server startup before any player joins, so the arena is composed
-- the first time a client renders it.

local Workspace = game:GetService("Workspace")

local PILLAR_POSITIONS = {
	{ -30, -22 }, { -30, 22 },
	{  30, -22 }, {  30, 22 },
}
local PILLAR_SIZE = Vector3.new(4, 8, 18)
local PILLAR_COLOR = Color3.fromRGB(75, 90, 165)
local PILLAR_TRANSPARENCY = 0.45

local GRID_SPACING = 10  -- studs
local GRID_COLOR = Color3.fromRGB(120, 150, 210)
local GRID_TRANSPARENCY = 0.55  -- 0=opaque, 1=invisible
local FLOOR_SIZE_X = 120
local FLOOR_SIZE_Z = 90

local function buildPillars(arena)
	for i, p in ipairs(PILLAR_POSITIONS) do
		local name = "Pillar" .. i
		local existing = arena:FindFirstChild(name)
		if existing then existing:Destroy() end
		local pillar = Instance.new("Part")
		pillar.Name = name
		pillar.Size = PILLAR_SIZE
		pillar.Position = Vector3.new(p[1], 4, p[2])
		pillar.Anchored = true
		pillar.CanCollide = false
		pillar.Material = Enum.Material.Neon
		pillar.Color = PILLAR_COLOR
		pillar.Transparency = PILLAR_TRANSPARENCY
		pillar.Parent = arena
	end
end

local function buildFloorGrid(floor)
	local existing = floor:FindFirstChild("FloorGrid")
	if existing then existing:Destroy() end

	local sg = Instance.new("SurfaceGui")
	sg.Name = "FloorGrid"
	sg.Face = Enum.NormalId.Top
	sg.LightInfluence = 0
	sg.AlwaysOnTop = false
	sg.PixelsPerStud = 8
	sg.Parent = floor

	local container = Instance.new("Frame")
	container.Size = UDim2.new(1, 0, 1, 0)
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.Parent = sg

	-- Horizontal lines (along arena Z axis)
	local zLines = math.floor(FLOOR_SIZE_Z / GRID_SPACING)
	for i = 1, zLines do
		local line = Instance.new("Frame")
		line.Size = UDim2.new(1, 0, 0, 1)
		line.Position = UDim2.new(0, 0, i / zLines, 0)
		line.BackgroundColor3 = GRID_COLOR
		line.BackgroundTransparency = GRID_TRANSPARENCY
		line.BorderSizePixel = 0
		line.Parent = container
	end
	-- Vertical lines (along arena X axis)
	local xLines = math.floor(FLOOR_SIZE_X / GRID_SPACING)
	for i = 1, xLines do
		local line = Instance.new("Frame")
		line.Size = UDim2.new(0, 1, 1, 0)
		line.Position = UDim2.new(i / xLines, 0, 0, 0)
		line.BackgroundColor3 = GRID_COLOR
		line.BackgroundTransparency = GRID_TRANSPARENCY
		line.BorderSizePixel = 0
		line.Parent = container
	end
end

local function build()
	local arena = Workspace:WaitForChild("Arena", 10)
	if not arena then warn("[ArenaBuilder] no Arena in workspace"); return end
	buildPillars(arena)
	local floor = arena:FindFirstChild("Floor")
	if floor then buildFloorGrid(floor) end
	print("[TFS_TILE] Arena builder: 4 pillars + floor grid composed")
end

build()
