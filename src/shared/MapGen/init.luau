--!strict
-- Procedural map generation: deterministic data only, no Roblox APIs.
-- Self-contained so the same file runs in Roblox (ModuleScript) and under Lune (unit tests, CLI).
--
-- Coordinates are 0-based. The outer ring of the grid is always wall.
-- tiles[y + 1][x + 1] is Tiles.Floor or Tiles.Wall.

local MapGen = {}

export type Tile = number
export type Point = { x: number, y: number }
export type Room = {
	x: number,
	y: number,
	width: number,
	height: number,
	centerX: number,
	centerY: number,
}
export type MapData = {
	seed: number,
	width: number,
	height: number,
	tiles: { { number } },
	rooms: { Room },
	spawns: { Point },
	floorCount: number,
}
export type Config = {
	seed: number?,
	width: number?,
	height: number?,
	maxRooms: number?,
	roomAttempts: number?,
	minRoomSize: number?,
	maxRoomSize: number?,
}

export type Random = {
	nextNumber: () -> number,
	nextInteger: (min: number, max: number) -> number,
	nextBoolean: (probability: number?) -> boolean,
	shuffle: <T>(list: { T }) -> { T },
}

local Tiles = table.freeze({
	Wall = 0,
	Floor = 1,
})
MapGen.Tiles = Tiles

local MODULUS = 4294967296
local MULTIPLIER = 1664525
local INCREMENT = 1013904223

local DEFAULTS = table.freeze({
	seed = 1,
	width = 48,
	height = 48,
	maxRooms = 8,
	roomAttempts = 80,
	minRoomSize = 5,
	maxRoomSize = 9,
})

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function requireInteger(value: any, name: string, minimum: number): number
	if not isFiniteNumber(value) or value ~= math.floor(value) then
		error(string.format("MapGen: %s must be an integer, got %s", name, tostring(value)), 3)
	end
	if value < minimum then
		error(string.format("MapGen: %s must be >= %d, got %d", name, minimum, value), 3)
	end
	return value :: number
end

-- Deterministic 32-bit LCG (Numerical Recipes constants). All intermediate integers stay below 2^53.
function MapGen.newRandom(seed: number): Random
	if not isFiniteNumber(seed) then
		error("MapGen: seed must be a finite number", 2)
	end
	local state = seed % MODULUS
	local function nextState(): number
		state = (MULTIPLIER * state + INCREMENT) % MODULUS
		return state
	end
	-- Discard the first values so neighboring seeds diverge quickly.
	nextState()
	nextState()
	nextState()

	local function nextUnit(): number
		return nextState() / MODULUS
	end

	return {
		nextNumber = function(): number
			return nextUnit()
		end,
		nextInteger = function(minimum: number, maximum: number): number
			if
				not (isFiniteNumber(minimum) and isFiniteNumber(maximum))
				or minimum ~= math.floor(minimum)
				or maximum ~= math.floor(maximum)
			then
				error("MapGen: nextInteger expects integer bounds", 2)
			end
			if minimum > maximum then
				error(string.format("MapGen: nextInteger expects min <= max, got %d > %d", minimum, maximum), 2)
			end
			return minimum + math.floor(nextUnit() * (maximum - minimum + 1))
		end,
		nextBoolean = function(probability: number?): boolean
			local chance = probability or 0.5
			if not isFiniteNumber(chance) or chance < 0 or chance > 1 then
				error("MapGen: probability must be in [0, 1]", 2)
			end
			return nextUnit() < chance
		end,
		shuffle = function<T>(list: { T }): { T }
			local copy = table.clone(list)
			for index = #copy, 2, -1 do
				local other = 1 + math.floor(nextUnit() * index)
				copy[index], copy[other] = copy[other], copy[index]
			end
			return copy
		end,
	}
end

function MapGen.generate(config: Config?): MapData
	local cfg: Config = config or {}
	local seed = cfg.seed or DEFAULTS.seed
	if not isFiniteNumber(seed) then
		error("MapGen: seed must be a finite number", 2)
	end

	local width = requireInteger(cfg.width or DEFAULTS.width, "width", 12)
	local height = requireInteger(cfg.height or DEFAULTS.height, "height", 12)
	local maxRooms = requireInteger(cfg.maxRooms or DEFAULTS.maxRooms, "maxRooms", 1)
	local roomAttempts = requireInteger(cfg.roomAttempts or DEFAULTS.roomAttempts, "roomAttempts", maxRooms)
	local minRoomSize = requireInteger(cfg.minRoomSize or DEFAULTS.minRoomSize, "minRoomSize", 3)
	local maxRoomSize = requireInteger(cfg.maxRoomSize or DEFAULTS.maxRoomSize, "maxRoomSize", minRoomSize)

	local maxRoomWidth = math.min(maxRoomSize, width - 2)
	local maxRoomHeight = math.min(maxRoomSize, height - 2)
	if maxRoomWidth < minRoomSize or maxRoomHeight < minRoomSize then
		error(
			string.format(
				"MapGen: minRoomSize %d does not fit in a %dx%d map (interior is %dx%d)",
				minRoomSize,
				width,
				height,
				width - 2,
				height - 2
			),
			2
		)
	end

	local rng = MapGen.newRandom(seed)
	local tiles: { { number } } = {}
	for row = 1, height do
		local line: { number } = {}
		for column = 1, width do
			line[column] = Tiles.Wall
		end
		tiles[row] = line
	end

	local floorCount = 0
	local function carve(x: number, y: number)
		local row = tiles[y + 1]
		if row[x + 1] ~= Tiles.Floor then
			row[x + 1] = Tiles.Floor
			floorCount += 1
		end
	end

	-- Place non-overlapping rooms with at least one wall tile between them.
	local rooms: { Room } = {}
	for _ = 1, roomAttempts do
		if #rooms >= maxRooms then
			break
		end
		local roomWidth = rng.nextInteger(minRoomSize, maxRoomWidth)
		local roomHeight = rng.nextInteger(minRoomSize, maxRoomHeight)
		local x = rng.nextInteger(1, width - 1 - roomWidth)
		local y = rng.nextInteger(1, height - 1 - roomHeight)

		local fits = true
		for _, existing in rooms do
			local separated = x + roomWidth + 1 <= existing.x
				or existing.x + existing.width + 1 <= x
				or y + roomHeight + 1 <= existing.y
				or existing.y + existing.height + 1 <= y
			if not separated then
				fits = false
				break
			end
		end

		if fits then
			table.insert(rooms, {
				x = x,
				y = y,
				width = roomWidth,
				height = roomHeight,
				centerX = x + math.floor((roomWidth - 1) / 2),
				centerY = y + math.floor((roomHeight - 1) / 2),
			})
		end
	end

	if #rooms == 0 then
		error("MapGen: could not place any room; check room sizes and map dimensions", 2)
	end

	for _, room in rooms do
		for y = room.y, room.y + room.height - 1 do
			for x = room.x, room.x + room.width - 1 do
				carve(x, y)
			end
		end
	end

	-- Connect consecutive rooms with L-shaped corridors. The first room always fits, so the
	-- corridor network makes every floor tile reachable from the first room.
	local function carveCorridor(fromRoom: Room, toRoom: Room)
		local ax, ay = fromRoom.centerX, fromRoom.centerY
		local bx, by = toRoom.centerX, toRoom.centerY
		if rng.nextBoolean() then
			for x = math.min(ax, bx), math.max(ax, bx) do
				carve(x, ay)
			end
			for y = math.min(ay, by), math.max(ay, by) do
				carve(bx, y)
			end
		else
			for y = math.min(ay, by), math.max(ay, by) do
				carve(ax, y)
			end
			for x = math.min(ax, bx), math.max(ax, bx) do
				carve(x, by)
			end
		end
	end

	for index = 2, #rooms do
		carveCorridor(rooms[index - 1], rooms[index])
	end

	local spawns: { Point } = {
		{ x = rooms[1].centerX, y = rooms[1].centerY },
	}
	local lastRoom = rooms[#rooms]
	if lastRoom ~= rooms[1] then
		table.insert(spawns, { x = lastRoom.centerX, y = lastRoom.centerY })
	end

	return {
		seed = seed,
		width = width,
		height = height,
		tiles = tiles,
		rooms = rooms,
		spawns = spawns,
		floorCount = floorCount,
	}
end

return MapGen
