--!strict
-- Moves the anchored train along a RailPath. The server owns the distance and applies every part
-- CFrame; clients replicate the result and lock the local character inside the car.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RailPath = require(ReplicatedStorage.Shared.Game.RailPath)

export type PartOffset = { part: BasePart, offset: CFrame }

export type Motion = {
	snapTo: (self: Motion, distance: number) -> (),
	moveTo: (self: Motion, targetDistance: number, speed: number) -> (),
	stop: (self: Motion) -> (),
	step: (self: Motion, dt: number) -> boolean,
	getDistance: (self: Motion) -> number,
	getSpeed: (self: Motion) -> number,
	isMoving: (self: Motion) -> boolean,
	getCFrame: (self: Motion) -> CFrame,
}

local TrainMotion = {}

local MAX_STEP_DT = 0.1

function TrainMotion.new(path: RailPath.Path, parts: { PartOffset }): Motion
	local totalLength = path:getLength()
	local distance = 0
	local target: number? = nil
	local speed = 0

	local function frameAt(value: number): CFrame
		local sample = path:sample(value)
		return CFrame.new(sample.position.x, sample.position.y, sample.position.z) * CFrame.Angles(0, sample.yaw, 0)
	end

	local function apply(value: number)
		local frame = frameAt(value)
		for _, entry in parts do
			entry.part.CFrame = frame * entry.offset
		end
	end

	local api: Motion
	api = {
		snapTo = function(_self: Motion, value: number)
			distance = math.clamp(value, 0, totalLength)
			target = nil
			apply(distance)
		end,

		moveTo = function(_self: Motion, targetDistance: number, moveSpeed: number)
			target = math.clamp(targetDistance, 0, totalLength)
			speed = math.max(moveSpeed, 0)
		end,

		stop = function(_self: Motion)
			target = nil
			speed = 0
		end,

		step = function(_self: Motion, dt: number): boolean
			local destination: number? = target
			if destination == nil then
				return true
			end
			local remaining = destination - distance
			if remaining == 0 then
				target = nil
				apply(distance)
				return true
			end
			local maxStep = speed * math.clamp(dt, 0, MAX_STEP_DT)
			if maxStep <= 0 then
				return false
			end
			if math.abs(remaining) <= maxStep then
				distance = destination
				target = nil
				apply(distance)
				return true
			end
			distance += if remaining > 0 then maxStep else -maxStep
			apply(distance)
			return false
		end,

		getDistance = function(_self: Motion): number
			return distance
		end,

		getSpeed = function(_self: Motion): number
			return if target ~= nil then speed else 0
		end,

		isMoving = function(_self: Motion): boolean
			return target ~= nil
		end,

		getCFrame = function(_self: Motion): CFrame
			return frameAt(distance)
		end,
	}

	apply(0)
	return api
end

return TrainMotion
