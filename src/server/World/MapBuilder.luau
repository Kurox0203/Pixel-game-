--!strict
-- Builds Roblox instances (Parts, SpawnLocations) from MapGen data.
-- Server-side module. Call MapBuilder.build(data, options) from a system or a test.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MapGen = require(ReplicatedStorage.Shared.MapGen)

export type BuildOptions = {
	parent: Instance?,
	origin: Vector3?,
	tileSize: number?,
	floorHeight: number?,
	wallHeight: number?,
	floorColor: Color3?,
	wallColor: Color3?,
	spawnColor: Color3?,
}

type ResolvedOptions = {
	parent: Instance,
	origin: Vector3,
	tileSize: number,
	floorHeight: number,
	wallHeight: number,
	floorColor: Color3,
	wallColor: Color3,
	spawnColor: Color3,
}

local DEFAULTS = table.freeze({
	tileSize = 8,
	floorHeight = 1,
	wallHeight = 8,
	floorColor = Color3.fromRGB(86, 96, 108),
	wallColor = Color3.fromRGB(140, 148, 160),
	spawnColor = Color3.fromRGB(80, 200, 120),
})

local MapBuilder = {}

local function resolveOptions(options: BuildOptions?): ResolvedOptions
	local opts: BuildOptions = options or {}
	local tileSize = opts.tileSize or DEFAULTS.tileSize
	local floorHeight = opts.floorHeight or DEFAULTS.floorHeight
	local wallHeight = opts.wallHeight or DEFAULTS.wallHeight
	if tileSize <= 0 or floorHeight <= 0 or wallHeight <= 0 then
		error("MapBuilder: tileSize, floorHeight and wallHeight must be positive", 3)
	end
	return {
		parent = opts.parent or workspace,
		origin = opts.origin or Vector3.zero,
		tileSize = tileSize,
		floorHeight = floorHeight,
		wallHeight = wallHeight,
		floorColor = opts.floorColor or DEFAULTS.floorColor,
		wallColor = opts.wallColor or DEFAULTS.wallColor,
		spawnColor = opts.spawnColor or DEFAULTS.spawnColor,
	}
end

local function validateData(data: MapGen.MapData)
	if #data.tiles ~= data.height then
		error(string.format("MapBuilder: expected %d tile rows, got %d", data.height, #data.tiles), 3)
	end
	for rowIndex = 1, data.height do
		local row = data.tiles[rowIndex]
		if #row ~= data.width then
			error(string.format("MapBuilder: row %d must have %d tiles, got %d", rowIndex, data.width, #row), 3)
		end
	end
end

local MIN_PART_SIZE = 0.05

local function applyPartLook(part: BasePart, color: Color3)
	part.Anchored = true
	part.Color = color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.SmoothPlastic
end

function MapBuilder.build(data: MapGen.MapData, options: BuildOptions?): Model
	validateData(data)
	local opts = resolveOptions(options)

	local model = Instance.new("Model")
	model.Name = "GeneratedMap"
	model:SetAttribute("Seed", data.seed)
	model:SetAttribute("Width", data.width)
	model:SetAttribute("Height", data.height)
	model:SetAttribute("FloorCount", data.floorCount)

	local floorFolder = Instance.new("Folder")
	floorFolder.Name = "Floor"
	local wallFolder = Instance.new("Folder")
	wallFolder.Name = "Walls"
	local spawnFolder = Instance.new("Folder")
	spawnFolder.Name = "Spawns"

	local halfWidth = data.width / 2
	local halfHeight = data.height / 2
	local floorSize = Vector3.new(opts.tileSize, opts.floorHeight, opts.tileSize)
	local wallSize = Vector3.new(opts.tileSize, math.max(opts.wallHeight, MIN_PART_SIZE), opts.tileSize)

	local function tileCenter(x: number, y: number): Vector3
		return opts.origin
			+ Vector3.new((x + 0.5 - halfWidth) * opts.tileSize, 0, (y + 0.5 - halfHeight) * opts.tileSize)
	end

	for y = 0, data.height - 1 do
		local row = data.tiles[y + 1]
		for x = 0, data.width - 1 do
			local tile = row[x + 1]
			local center = tileCenter(x, y)
			if tile == MapGen.Tiles.Floor then
				local part = Instance.new("Part")
				part.Name = string.format("Floor_%d_%d", x, y)
				part.Size = floorSize
				part.CFrame = CFrame.new(center + Vector3.new(0, -opts.floorHeight / 2, 0))
				applyPartLook(part, opts.floorColor)
				part.Parent = floorFolder
			elseif tile == MapGen.Tiles.Wall then
				local part = Instance.new("Part")
				part.Name = string.format("Wall_%d_%d", x, y)
				part.Size = wallSize
				part.CFrame = CFrame.new(center + Vector3.new(0, wallSize.Y / 2, 0))
				applyPartLook(part, opts.wallColor)
				part.Parent = wallFolder
			else
				error(string.format("MapBuilder: unknown tile value %s at (%d, %d)", tostring(tile), x, y), 2)
			end
		end
	end

	local spawnSize =
		Vector3.new(math.max(opts.tileSize * 0.5, MIN_PART_SIZE), 1, math.max(opts.tileSize * 0.5, MIN_PART_SIZE))
	for index, spawnPoint in data.spawns do
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = string.format("Spawn_%d", index)
		spawn.Size = spawnSize
		spawn.CFrame = CFrame.new(tileCenter(spawnPoint.x, spawnPoint.y) + Vector3.new(0, 0.5, 0))
		spawn.Anchored = true
		spawn.Neutral = true
		spawn.Duration = 0
		spawn.Color = opts.spawnColor
		spawn.TopSurface = Enum.SurfaceType.Smooth
		spawn.BottomSurface = Enum.SurfaceType.Smooth
		spawn.Parent = spawnFolder
	end

	floorFolder.Parent = model
	wallFolder.Parent = model
	spawnFolder.Parent = model
	model.Parent = opts.parent
	return model
end

return MapBuilder
