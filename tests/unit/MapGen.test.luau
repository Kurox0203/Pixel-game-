local MapGen = require("../../src/shared/MapGen")

local function countFloors(data)
	local count = 0
	for y = 0, data.height - 1 do
		for x = 0, data.width - 1 do
			if data.tiles[y + 1][x + 1] == MapGen.Tiles.Floor then
				count += 1
			end
		end
	end
	return count
end

local function reachableFloorCount(data)
	local visited = {}
	local function key(x, y)
		return y * data.width + x
	end
	local start = data.spawns[1]
	local stack = { start }
	visited[key(start.x, start.y)] = true
	local count = 0
	while #stack > 0 do
		local point = table.remove(stack)
		count += 1
		local neighbours = {
			{ point.x + 1, point.y },
			{ point.x - 1, point.y },
			{ point.x, point.y + 1 },
			{ point.x, point.y - 1 },
		}
		for _, neighbour in neighbours do
			local nx, ny = neighbour[1], neighbour[2]
			if nx >= 0 and ny >= 0 and nx < data.width and ny < data.height and not visited[key(nx, ny)] then
				if data.tiles[ny + 1][nx + 1] == MapGen.Tiles.Floor then
					visited[key(nx, ny)] = true
					table.insert(stack, { x = nx, y = ny })
				end
			end
		end
	end
	return count
end

local function mapChecksum(data)
	local checksum = 0
	for y = 0, data.height - 1 do
		for x = 0, data.width - 1 do
			if data.tiles[y + 1][x + 1] == MapGen.Tiles.Floor then
				checksum = (checksum * 31 + x * 131 + y * 17 + 1) % 1000000007
			end
		end
	end
	return checksum
end

return function(t)
	t:test("random generator has a stable golden sequence", function()
		local rng = MapGen.newRandom(12345)
		local values = {}
		for index = 1, 5 do
			values[index] = rng.nextNumber()
		end
		local expected = { 0.634904056089, 0.910029513761, 0.112461669138, 0.495889405254, 0.548348844284 }
		for index = 1, 5 do
			t:isTrue(math.abs(values[index] - expected[index]) < 1e-12, "index " .. index)
		end
		local again = MapGen.newRandom(12345)
		for index = 1, 5 do
			t:isTrue(again.nextNumber() == values[index], "repeat index " .. index)
		end
	end)

	t:test("random integer sequence is stable for a seed", function()
		local rng = MapGen.newRandom(42)
		local values = {}
		for index = 1, 8 do
			values[index] = rng.nextInteger(1, 100)
		end
		t:deepEqual(values, { 23, 38, 3, 45, 12, 88, 100, 86 })
	end)

	t:test("random bounds and helpers", function()
		local rng = MapGen.newRandom(7)
		for _ = 1, 500 do
			local value = rng.nextInteger(-3, 4)
			t:isTrue(value >= -3 and value <= 4)
			t:equal(value, math.floor(value))
		end
		t:isFalse(rng.nextBoolean(0))
		t:isTrue(rng.nextBoolean(1))
		local shuffled = rng.shuffle({ "a", "b", "c", "d", "e" })
		t:equal(#shuffled, 5)
		local seen = {}
		for _, item in shuffled do
			seen[item] = true
		end
		for _, item in { "a", "b", "c", "d", "e" } do
			t:isTrue(seen[item] == true)
		end
		t:throws(function()
			rng.nextInteger(5, 1)
		end, "min <= max")
		t:throws(function()
			rng.nextInteger(1.5, 3)
		end, "integer bounds")
		t:throws(function()
			rng.nextBoolean(1.5)
		end, "probability must be in")
	end)

	t:test("map generation is deterministic and matches the golden snapshot", function()
		local first = MapGen.generate({ seed = 42, width = 32, height = 32 })
		local second = MapGen.generate({ seed = 42, width = 32, height = 32 })
		t:deepEqual(first, second)
		t:equal(#first.rooms, 8)
		t:equal(#first.spawns, 2)
		t:equal(first.floorCount, 413)
		t:equal(mapChecksum(first), 671159794)
		local different = MapGen.generate({ seed = 43, width = 32, height = 32 })
		t:isFalse(mapChecksum(different) == mapChecksum(first) and #different.rooms == #first.rooms)
	end)

	t:test("generated maps respect bounds, tiles and rooms", function()
		for _, seed in { 1, 7, 42, 1337, 999999 } do
			local data = MapGen.generate({ seed = seed, width = 40, height = 28 })
			t:equal(#data.tiles, 28)
			for _, row in data.tiles do
				t:equal(#row, 40)
			end
			for x = 0, data.width - 1 do
				t:equal(data.tiles[1][x + 1], MapGen.Tiles.Wall)
				t:equal(data.tiles[data.height][x + 1], MapGen.Tiles.Wall)
			end
			for y = 0, data.height - 1 do
				t:equal(data.tiles[y + 1][1], MapGen.Tiles.Wall)
				t:equal(data.tiles[y + 1][data.width], MapGen.Tiles.Wall)
			end
			t:isTrue(#data.rooms >= 1 and #data.rooms <= 8)
			t:equal(data.floorCount, countFloors(data))
			t:isTrue(#data.spawns >= 1 and #data.spawns <= 2)
			for _, spawn in data.spawns do
				t:equal(data.tiles[spawn.y + 1][spawn.x + 1], MapGen.Tiles.Floor)
			end
			for index, room in data.rooms do
				t:isTrue(room.x >= 1 and room.y >= 1)
				t:isTrue(room.x + room.width <= data.width - 1)
				t:isTrue(room.y + room.height <= data.height - 1)
				t:isTrue(room.centerX >= room.x and room.centerX < room.x + room.width)
				t:isTrue(room.centerY >= room.y and room.centerY < room.y + room.height)
				for otherIndex = index + 1, #data.rooms do
					local other = data.rooms[otherIndex]
					local separated = room.x + room.width + 1 <= other.x
						or other.x + other.width + 1 <= room.x
						or room.y + room.height + 1 <= other.y
						or other.y + other.height + 1 <= room.y
					t:isTrue(separated, string.format("rooms %d and %d overlap for seed %d", index, otherIndex, seed))
				end
			end
		end
	end)

	t:test("every floor tile is reachable from the first spawn", function()
		for _, seed in { 1, 7, 42, 1337, 999999 } do
			local data = MapGen.generate({ seed = seed, width = 40, height = 28 })
			t:equal(reachableFloorCount(data), data.floorCount, "seed " .. seed)
		end
	end)

	t:test("single-room maps have one spawn", function()
		local data = MapGen.generate({
			seed = 5,
			width = 12,
			height = 12,
			minRoomSize = 3,
			maxRoomSize = 4,
			maxRooms = 1,
			roomAttempts = 5,
		})
		t:equal(#data.rooms, 1)
		t:equal(#data.spawns, 1)
		t:equal(reachableFloorCount(data), data.floorCount)
	end)

	t:test("invalid configurations raise clear errors", function()
		t:throws(function()
			MapGen.generate({ width = 11 })
		end, "width must be >= 12")
		t:throws(function()
			MapGen.generate({ height = 11 })
		end, "height must be >= 12")
		t:throws(function()
			MapGen.generate({ width = 20.5 })
		end, "width must be an integer")
		t:throws(function()
			MapGen.generate({ maxRooms = 0 })
		end, "maxRooms must be >= 1")
		t:throws(function()
			MapGen.generate({ roomAttempts = 2, maxRooms = 3 })
		end, "roomAttempts must be >= 3")
		t:throws(function()
			MapGen.generate({ minRoomSize = 9, maxRoomSize = 8 })
		end, "maxRoomSize must be >= 9")
		t:throws(function()
			MapGen.generate({ width = 12, height = 12, minRoomSize = 11, maxRoomSize = 11 })
		end, "does not fit")
		t:throws(function()
			MapGen.newRandom(0 / 0)
		end, "seed must be a finite number")
	end)
end
