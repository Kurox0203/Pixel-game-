--!strict
-- CarEffects v0 — steam, rail dust and wheels for the assembled train.
--
-- `CarEffects.computeState(speed, phase)` is pure and testable; `CarEffects.new(train)` decorates the
-- assembled train model with anchored wheel parts and two particle emitters, then `update()` drives
-- them from TrainMotion speed/phase/distance and mirrors WheelDistance / SteamRate / DustRate as
-- attributes on the model (clients can animate wheel spin from WheelDistance). Audio (whistle,
-- bell) has no assets yet and is left for the audio pass.

export type State = {
	steamRate: number,
	dustRate: number,
	wheelsMoving: boolean,
}

export type Effects = {
	model: Model,
	steamEmitter: Part,
	dustEmitter: Part,
	steam: ParticleEmitter,
	dust: ParticleEmitter,
	wheels: { BasePart },
	update: (self: Effects, info: { speed: number?, phase: string?, distance: number? }) -> State,
	getState: (self: Effects) -> State,
	stop: (self: Effects) -> (),
}

local CarEffects = {}

local MAX_STEAM_RATE = 12
local MAX_DUST_RATE = 8
local MIN_MOVING_SPEED = 0.05
local WHEEL_COLOR = Color3.fromRGB(46, 44, 50)

local function isMovingPhase(phase: string?): boolean
	return phase == "Travel" or phase == "Returning"
end

function CarEffects.computeState(speed: number, phase: string?): State
	local safeSpeed = if type(speed) == "number" and speed == speed and speed > 0 then speed else 0
	if not isMovingPhase(phase) or safeSpeed <= MIN_MOVING_SPEED then
		return { steamRate = 0, dustRate = 0, wheelsMoving = false }
	end
	return {
		steamRate = math.clamp(safeSpeed * 0.15, 2, MAX_STEAM_RATE),
		dustRate = math.clamp(safeSpeed * 0.1, 1, MAX_DUST_RATE),
		wheelsMoving = true,
	}
end

local function addWheel(
	wheels: { BasePart },
	parent: Instance,
	name: string,
	size: Vector3,
	offset: CFrame,
	parts: { any }
): Part
	local wheel = Instance.new("Part")
	wheel.Name = name
	wheel.Anchored = true
	wheel.Size = size
	wheel.CFrame = offset
	wheel.Color = WHEEL_COLOR
	wheel.Material = Enum.Material.SmoothPlastic
	wheel.TopSurface = Enum.SurfaceType.Smooth
	wheel.BottomSurface = Enum.SurfaceType.Smooth
	wheel.CanCollide = false
	wheel.CanTouch = false
	wheel.CanQuery = false
	wheel.Parent = parent
	table.insert(parts, { part = wheel, offset = offset })
	table.insert(wheels, wheel)
	return wheel
end

local function addEmitter(parent: Instance, name: string, offset: CFrame, parts: { any }): (Part, ParticleEmitter)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = Vector3.new(1, 1, 1)
	part.CFrame = offset
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Transparency = 1
	part.Parent = parent
	table.insert(parts, { part = part, offset = offset })

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = string.gsub(name, "Emitter$", "")
	emitter.Enabled = false
	emitter.Rate = 0
	emitter.Parent = part
	return part, emitter
end

function CarEffects.new(train: any): Effects
	local model: Model = train.model
	local parts: { any } = train.parts
	local wheels: { BasePart } = {}

	-- Locomotive wheels (two per side) under the loco body.
	for _, side in { -1, 1 } do
		local prefix = if side < 0 then "Left" else "Right"
		local x = side * 3.65
		for _, along in { -1, 1 } do
			local z = -6.5 + along * 3.4
			addWheel(
				wheels,
				model,
				string.format("LocoWheel%s%s", prefix, if along < 0 then "Rear" else "Front"),
				Vector3.new(0.7, 1.8, 3.2),
				CFrame.new(x, 0.9, z),
				parts
			)
		end
	end

	-- Car wheels (two per side per car).
	local carCount = #train.cars
	for index, entry in train.plan do
		local car = train.cars[index]
		local carZ = entry.z
		for _, side in { -1, 1 } do
			local prefix = if side < 0 then "Left" else "Right"
			local x = side * 3.65
			for _, along in { -1, 1 } do
				addWheel(
					wheels,
					car,
					string.format("Wheel%s%s_%d", prefix, if along < 0 then "Rear" else "Front", index),
					Vector3.new(0.7, 1.8, 3.2),
					CFrame.new(x, 0.9, carZ + along * 4),
					parts
				)
			end
		end
	end

	local steamEmitter, steam = addEmitter(model, "SteamEmitter", CFrame.new(0, 10.2, -2.6), parts)
	local rearZ = -19.5
	if carCount > 0 then
		local last = train.plan[carCount]
		rearZ = last.z - last.length / 2 - 1
	end
	local dustEmitter, dust = addEmitter(model, "DustEmitter", CFrame.new(0, 0.2, rearZ), parts)

	local state: State = { steamRate = 0, dustRate = 0, wheelsMoving = false }

	model:SetAttribute("SteamRate", 0)
	model:SetAttribute("DustRate", 0)
	model:SetAttribute("WheelDistance", 0)
	model:SetAttribute("WheelCount", #wheels)
	model:SetAttribute("CarCount", carCount)

	local api: Effects
	api = {
		model = model,
		steamEmitter = steamEmitter,
		dustEmitter = dustEmitter,
		steam = steam,
		dust = dust,
		wheels = wheels,

		update = function(_self: Effects, info: { speed: number?, phase: string?, distance: number? }): State
			local speed = if type(info.speed) == "number" then info.speed else 0
			local phase = if type(info.phase) == "string" then info.phase else "Station"
			state = CarEffects.computeState(speed, phase)
			steam.Enabled = state.wheelsMoving
			steam.Rate = state.steamRate
			dust.Enabled = state.wheelsMoving
			dust.Rate = state.dustRate
			local distance = if type(info.distance) == "number" and info.distance == info.distance
				then info.distance
				else 0
			model:SetAttribute("SteamRate", state.steamRate)
			model:SetAttribute("DustRate", state.dustRate)
			model:SetAttribute("WheelDistance", distance)
			return state
		end,

		getState = function(_self: Effects): State
			return state
		end,

		stop = function(_self: Effects)
			state = { steamRate = 0, dustRate = 0, wheelsMoving = false }
			steam.Enabled = false
			steam.Rate = 0
			dust.Enabled = false
			dust.Rate = 0
			model:SetAttribute("SteamRate", 0)
			model:SetAttribute("DustRate", 0)
		end,
	}
	return api
end

return CarEffects
