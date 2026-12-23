-- Deterministic procedural map generator (JSON data + optional ASCII preview).
--   lune run scripts/mapgen.luau --seed 42 --width 48 --height 48 --output build/maps/arena.json --ascii
-- In game, MapBuilder.build(data) turns the same data into Parts and SpawnLocations.

local process = require("@lune/process")
local serde = require("@lune/serde")
local MapGen = require("../src/shared/MapGen")
local Files = require("./lib/Files")

local USAGE = [[
Usage: lune run scripts/mapgen.luau [options]

Options:
  --seed <n>             Deterministic seed (default 1)
  --width <n>            Map width, >= 12 (default 48)
  --height <n>           Map height, >= 12 (default 48)
  --max-rooms <n>        Maximum number of rooms (default 8)
  --room-attempts <n>    Room placement attempts (default 80)
  --min-room-size <n>    Minimum room side (default 5)
  --max-room-size <n>    Maximum room side (default 9)
  --output <path>        Write the generated data as JSON to this path
  --ascii                Print an ASCII preview (# wall, . floor, digits = spawns)
]]

-- Marker key for spawn positions (maps are smaller than 100000 tiles per axis).
local SPAWN_KEY_STRIDE = 100000

local function parse(args)
	local options = {}
	local index = 1
	while index <= #args do
		local token = args[index]
		if token == "--help" or token == "-h" then
			return { help = true }
		elseif token == "--ascii" then
			options.ascii = true
			index += 1
		elseif
			token == "--seed"
			or token == "--width"
			or token == "--height"
			or token == "--max-rooms"
			or token == "--room-attempts"
			or token == "--min-room-size"
			or token == "--max-room-size"
			or token == "--output"
		then
			local value = args[index + 1]
			if value == nil then
				error("Missing value for " .. token, 0)
			end
			local key = string.gsub(string.sub(token, 3), "%-", "_")
			if token == "--output" then
				options.output = value
			else
				if string.match(value, "^-?%d+$") == nil then
					error(token .. " expects an integer, got " .. tostring(value), 0)
				end
				options[key] = tonumber(value)
			end
			index += 2
		else
			error("Unknown argument: " .. tostring(token), 0)
		end
	end
	return options
end

local function renderAscii(data)
	local spawnMarkers = {}
	for index, spawn in data.spawns do
		spawnMarkers[spawn.y * SPAWN_KEY_STRIDE + spawn.x] = tostring(index)
	end
	local rows = {}
	for y = 0, data.height - 1 do
		local cells = {}
		for x = 0, data.width - 1 do
			local marker = spawnMarkers[y * SPAWN_KEY_STRIDE + x]
			if marker ~= nil then
				cells[x + 1] = marker
			elseif data.tiles[y + 1][x + 1] == MapGen.Tiles.Floor then
				cells[x + 1] = "."
			else
				cells[x + 1] = "#"
			end
		end
		rows[y + 1] = table.concat(cells)
	end
	return table.concat(rows, "\n")
end

local function main(args)
	local options = parse(args)
	if options.help then
		print(USAGE)
		return
	end
	local data = MapGen.generate({
		seed = options.seed,
		width = options.width,
		height = options.height,
		maxRooms = options.max_rooms,
		roomAttempts = options.room_attempts,
		minRoomSize = options.min_room_size,
		maxRoomSize = options.max_room_size,
	})
	if options.output ~= nil then
		Files.writeText(options.output, serde.encode("json", data) .. "\n")
	end
	print(
		string.format(
			"Map generated: seed=%s size=%dx%d rooms=%d spawns=%d floorTiles=%d",
			tostring(data.seed),
			data.width,
			data.height,
			#data.rooms,
			#data.spawns,
			data.floorCount
		)
	)
	if options.output ~= nil then
		print("JSON written to " .. options.output)
	end
	if options.ascii then
		print(renderAscii(data))
	end
end

local ok, err = pcall(main, process.args)
if not ok then
	print("ERROR: " .. tostring(err))
	print(USAGE)
	process.exit(1)
end
