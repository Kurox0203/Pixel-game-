local RailPath = require("../../src/shared/Game/RailPath")

local function expectNear(t, actual: number, expected: number, tolerance: number, label: string)
	if math.abs(actual - expected) > tolerance then
		t:isTrue(false, string.format("%s: expected %.4f +/- %.4f, got %.4f", label, expected, tolerance, actual))
	end
end

local function distanceBetween(a, b): number
	local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function tangentLength(tangent): number
	return math.sqrt(tangent.x * tangent.x + tangent.y * tangent.y + tangent.z * tangent.z)
end

return function(t)
	t:test("straight line: length, endpoints and midpoint are exact", function()
		local path = RailPath.new({ { x = 0, y = 0, z = 0 }, { x = 0, y = 0, z = 600 } })
		expectNear(t, path:getLength(), 600, 1e-3, "length")

		local start = path:sample(0)
		expectNear(t, start.position.x, 0, 1e-6, "start.x")
		expectNear(t, start.position.y, 0, 1e-6, "start.y")
		expectNear(t, start.position.z, 0, 1e-6, "start.z")
		expectNear(t, start.distance, 0, 1e-9, "start.distance")

		local endSample = path:sample(600)
		expectNear(t, endSample.position.z, 600, 1e-3, "end.z")
		expectNear(t, endSample.distance, 600, 1e-9, "end.distance")

		local middle = path:sample(300)
		expectNear(t, middle.position.x, 0, 1e-3, "middle.x")
		expectNear(t, middle.position.y, 0, 1e-3, "middle.y")
		expectNear(t, middle.position.z, 300, 1e-3, "middle.z")
		expectNear(t, middle.tangent.z, 1, 1e-6, "middle.tangent.z")
		expectNear(t, middle.yaw, 0, 1e-6, "middle.yaw")
	end)

	t:test("yaw follows the horizontal tangent", function()
		local east = RailPath.new({ { x = 0, y = 0, z = 0 }, { x = 50, y = 0, z = 0 } })
		expectNear(t, east:sample(10).yaw, math.pi / 2, 1e-6, "east yaw")

		local south = RailPath.new({ { x = 0, y = 0, z = 0 }, { x = 0, y = 0, z = -50 } })
		expectNear(t, math.abs(south:sample(10).yaw), math.pi, 1e-6, "south yaw")

		local diagonal = RailPath.new({ { x = 0, y = 0, z = 0 }, { x = 30, y = 0, z = 30 } })
		expectNear(t, diagonal:sample(10).yaw, math.pi / 4, 1e-6, "diagonal yaw")
	end)

	t:test("distances are clamped to the path", function()
		local path = RailPath.new({ { x = 0, y = 5, z = 0 }, { x = 0, y = 5, z = 100 } })
		local before = path:sample(-25)
		expectNear(t, before.distance, 0, 1e-9, "clamped low")
		expectNear(t, before.position.z, 0, 1e-6, "start z")

		local length = path:getLength()
		local after = path:sample(1000)
		expectNear(t, after.distance, length, 1e-9, "clamped high")
		expectNear(t, after.position.z, 100, 1e-6, "end z")
	end)

	t:test("sloped line keeps its vertical component", function()
		local path = RailPath.new({ { x = 0, y = 0, z = 0 }, { x = 0, y = 10, z = 100 } })
		local expected = math.sqrt(100 * 100 + 10 * 10)
		expectNear(t, path:getLength(), expected, 0.01, "sloped length")

		local middle = path:sample(expected / 2)
		expectNear(t, middle.position.y, 5, 1e-3, "middle.y")
		expectNear(t, middle.position.z, 50, 1e-3, "middle.z")
		expectNear(t, tangentLength(middle.tangent), 1, 1e-6, "unit tangent")
	end)

	t:test("curved path is continuous, arc-length parameterized and longer than its chord", function()
		local path = RailPath.new({
			{ x = 0, y = 0, z = 0 },
			{ x = 0, y = 0, z = 50 },
			{ x = 30, y = 0, z = 100 },
			{ x = 0, y = 0, z = 150 },
		})
		local length = path:getLength()
		t:isTrue(length > 150, "curved length must exceed the straight chord of 150")

		local previous = path:sample(0).position
		local distance = 1
		while distance <= length do
			local sample = path:sample(distance)
			local step = distanceBetween(previous, sample.position)
			expectNear(t, step, 1, 0.01, string.format("step at %.0f", distance))
			expectNear(t, sample.distance, distance, 1e-9, "sample.distance")
			expectNear(t, tangentLength(sample.tangent), 1, 1e-6, "unit tangent")
			expectNear(t, sample.yaw, math.atan2(sample.tangent.x, sample.tangent.z), 1e-9, "yaw")
			previous = sample.position
			distance += 1
		end
		local lastWhole = math.floor(length)
		expectNear(
			t,
			distanceBetween(previous, path:sample(length).position),
			length - lastWhole,
			0.01,
			"last partial step"
		)
	end)

	t:test("same control points give the same samples", function()
		local points = {
			{ x = 0, y = 0, z = 0 },
			{ x = 10, y = 0, z = 40 },
			{ x = -5, y = 2, z = 90 },
		}
		local first = RailPath.new(points)
		local second = RailPath.new(points)
		t:equal(first:getLength(), second:getLength())
		for _, distance in { 0, 7.5, 33, 61.25 } do
			local a = first:sample(distance)
			local b = second:sample(distance)
			t:deepEqual(a, b)
		end
	end)

	t:test("invalid control points are rejected", function()
		t:throws(function()
			RailPath.new({})
		end, "at least 2 control points")
		t:throws(function()
			RailPath.new({ { x = 0, y = 0, z = 0 } })
		end, "at least 2 control points")
		t:throws(function()
			RailPath.new({ { x = 0, y = 0, z = 0 }, { x = 0, y = 0, z = 0 } })
		end, "must be distinct")
		t:throws(function()
			RailPath.new({ { x = 0, y = 0 }, { x = 0, y = 0, z = 10 } })
		end, "finite numeric z")
		t:throws(function()
			RailPath.new({ { x = 0, y = 0, z = 0 }, "nope" })
		end, "control point 2")
		t:throws(function()
			RailPath.new({ { x = 0, y = 0, z = 0 }, { x = 0, y = 0, z = math.huge } })
		end, "finite numeric z")
	end)

	t:test("sample rejects non-finite distances", function()
		local path = RailPath.new({ { x = 0, y = 0, z = 0 }, { x = 0, y = 0, z = 10 } })
		t:throws(function()
			path:sample(0 / 0)
		end, "finite number")
		t:throws(function()
			path:sample(math.huge)
		end, "finite number")
	end)
end
