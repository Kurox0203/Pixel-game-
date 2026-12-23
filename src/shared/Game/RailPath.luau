--!strict
-- Deterministic rail path: a Catmull-Rom curve through control points, sampled by arc length.
-- Pure Luau: no Roblox APIs, so it is testable under Lune. Server and client code convert
-- samples to CFrames (position + yaw, where yaw = atan2(tangent.x, tangent.z)).
--
-- Usage:
--   local RailPath = require(ReplicatedStorage.Shared.Game.RailPath)
--   local path = RailPath.new({ { x = 0, y = 5, z = 0 }, { x = 0, y = 5, z = 600 } })
--   local sample = path:sample(120) -- { position, tangent, yaw, distance }

export type Vec3 = { x: number, y: number, z: number }

export type Sample = {
	position: Vec3,
	tangent: Vec3,
	yaw: number,
	distance: number,
}

export type Path = {
	getLength: (self: Path) -> number,
	sample: (self: Path, distance: number) -> Sample,
}

local RailPath = {}

local SAMPLES_PER_SEGMENT = 64
local EPSILON = 1e-6

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function vectorLength(x: number, y: number, z: number): number
	return math.sqrt(x * x + y * y + z * z)
end

local function normalize(vector: Vec3): Vec3
	local length = vectorLength(vector.x, vector.y, vector.z)
	if length < EPSILON then
		return { x = 0, y = 0, z = 0 }
	end
	return { x = vector.x / length, y = vector.y / length, z = vector.z / length }
end

function RailPath.new(controlPoints: { Vec3 }): Path
	if type(controlPoints) ~= "table" then
		error("RailPath: controlPoints must be an array of at least 2 points", 2)
	end
	local count = #controlPoints
	if count < 2 then
		error("RailPath: at least 2 control points are required", 2)
	end

	for index = 1, count do
		local point: any = controlPoints[index]
		if type(point) ~= "table" then
			error(string.format("RailPath: control point %d must be a table with x, y and z", index), 2)
		end
		for _, axis in { "x", "y", "z" } do
			if not isFiniteNumber(point[axis]) then
				error(string.format("RailPath: control point %d must have a finite numeric %s", index, axis), 2)
			end
		end
		if index > 1 then
			local previous = controlPoints[index - 1]
			if vectorLength(point.x - previous.x, point.y - previous.y, point.z - previous.z) < EPSILON then
				error(
					string.format("RailPath: consecutive control points %d and %d must be distinct", index - 1, index),
					2
				)
			end
		end
	end

	local function control(index: number): Vec3
		return controlPoints[math.clamp(index, 1, count)]
	end

	-- Uniform Catmull-Rom: position and derivative on the segment between points i and i + 1.
	local function positionAt(segmentIndex: number, t: number): Vec3
		local p0 = control(segmentIndex - 1)
		local p1 = control(segmentIndex)
		local p2 = control(segmentIndex + 1)
		local p3 = control(segmentIndex + 2)
		local t2 = t * t
		local t3 = t2 * t
		return {
			x = 0.5
				* (
					2 * p1.x
					+ (-p0.x + p2.x) * t
					+ (2 * p0.x - 5 * p1.x + 4 * p2.x - p3.x) * t2
					+ (-p0.x + 3 * p1.x - 3 * p2.x + p3.x) * t3
				),
			y = 0.5
				* (
					2 * p1.y
					+ (-p0.y + p2.y) * t
					+ (2 * p0.y - 5 * p1.y + 4 * p2.y - p3.y) * t2
					+ (-p0.y + 3 * p1.y - 3 * p2.y + p3.y) * t3
				),
			z = 0.5
				* (
					2 * p1.z
					+ (-p0.z + p2.z) * t
					+ (2 * p0.z - 5 * p1.z + 4 * p2.z - p3.z) * t2
					+ (-p0.z + 3 * p1.z - 3 * p2.z + p3.z) * t3
				),
		}
	end

	local function derivativeAt(segmentIndex: number, t: number): Vec3
		local p0 = control(segmentIndex - 1)
		local p1 = control(segmentIndex)
		local p2 = control(segmentIndex + 1)
		local p3 = control(segmentIndex + 2)
		return {
			x = 0.5
				* (
					(p2.x - p0.x)
					+ 2 * (2 * p0.x - 5 * p1.x + 4 * p2.x - p3.x) * t
					+ 3 * (-p0.x + 3 * p1.x - 3 * p2.x + p3.x) * t * t
				),
			y = 0.5
				* (
					(p2.y - p0.y)
					+ 2 * (2 * p0.y - 5 * p1.y + 4 * p2.y - p3.y) * t
					+ 3 * (-p0.y + 3 * p1.y - 3 * p2.y + p3.y) * t * t
				),
			z = 0.5
				* (
					(p2.z - p0.z)
					+ 2 * (2 * p0.z - 5 * p1.z + 4 * p2.z - p3.z) * t
					+ 3 * (-p0.z + 3 * p1.z - 3 * p2.z + p3.z) * t * t
				),
		}
	end

	local positions: { Vec3 } = {}
	local tangents: { Vec3 } = {}
	local cumulative: { number } = {}
	local total = 0

	for segmentIndex = 1, count - 1 do
		local firstStep = if segmentIndex == 1 then 0 else 1
		for step = firstStep, SAMPLES_PER_SEGMENT do
			local t = step / SAMPLES_PER_SEGMENT
			local position = positionAt(segmentIndex, t)
			if #positions > 0 then
				local previous = positions[#positions]
				total += vectorLength(position.x - previous.x, position.y - previous.y, position.z - previous.z)
			end
			table.insert(positions, position)
			table.insert(tangents, normalize(derivativeAt(segmentIndex, t)))
			table.insert(cumulative, total)
		end
	end

	local length = total

	local function sampleAt(distance: number): Sample
		local clamped = math.clamp(distance, 0, length)
		local low = 1
		local high = #cumulative
		while low + 1 < high do
			local middle = (low + high) // 2
			if cumulative[middle] <= clamped then
				low = middle
			else
				high = middle
			end
		end
		local startDistance = cumulative[low]
		local span = cumulative[high] - startDistance
		local alpha = if span > EPSILON then (clamped - startDistance) / span else 0
		local firstPosition = positions[low]
		local secondPosition = positions[high]
		local firstTangent = tangents[low]
		local secondTangent = tangents[high]
		local position: Vec3 = {
			x = firstPosition.x + (secondPosition.x - firstPosition.x) * alpha,
			y = firstPosition.y + (secondPosition.y - firstPosition.y) * alpha,
			z = firstPosition.z + (secondPosition.z - firstPosition.z) * alpha,
		}
		local tangent = normalize({
			x = firstTangent.x + (secondTangent.x - firstTangent.x) * alpha,
			y = firstTangent.y + (secondTangent.y - firstTangent.y) * alpha,
			z = firstTangent.z + (secondTangent.z - firstTangent.z) * alpha,
		})
		return {
			position = position,
			tangent = tangent,
			yaw = math.atan2(tangent.x, tangent.z),
			distance = clamped,
		}
	end

	local api: Path = {
		getLength = function(_self: Path): number
			return length
		end,
		sample = function(_self: Path, distance: number): Sample
			if not isFiniteNumber(distance) then
				error("RailPath: distance must be a finite number", 2)
			end
			return sampleAt(distance)
		end,
	}

	return api
end

return RailPath
