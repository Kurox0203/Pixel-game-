--!strict
-- Client-only train ride (7 vehicles): while the train moves, every character inside a RideZone
-- is carried by the train's frame delta, so players can walk freely inside and between the up to
-- 6 cars (locomotive + 6 cars = 24 ride slots). The server owns the train position and rules;
-- this controller only changes the local character presentation.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

export type Controller = {
	start: (self: Controller) -> (),
	stop: (self: Controller) -> (),
	isLocked: (self: Controller) -> boolean,
	getLockedZoneName: (self: Controller) -> string?,
}

local TrainRideController = {}

local STOP_SECONDS_TO_RELEASE = 0.25
local MOVE_EPSILON = 0.002
local ZONE_TOLERANCE = 0.5

-- Bounds of the full 7-vehicle train in train-local space (root at z = 0, 6 cars down to z = -91).
local TRAIN_MIN_Z = -96
local TRAIN_MAX_Z = 6
local TRAIN_HALF_WIDTH = 12
local TRAIN_MIN_Y = -8
local TRAIN_MAX_Y = 30

local function findCharacterRoot(): BasePart?
	local character = player.Character
	if character == nil then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root ~= nil and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- The server mirrors the expedition phase; while it says Travel or Returning the train is moving
-- and a replication stall must never release the character.
local function isTrainTraveling(): boolean
	local stateFolder = ReplicatedStorage:FindFirstChild("ExpeditionState")
	if stateFolder == nil then
		return false
	end
	local phase = stateFolder:GetAttribute("Phase")
	return phase == "Travel" or phase == "Returning"
end

local function collectZones(trainModel: Instance): { BasePart }
	local zones: { BasePart } = {}
	for _, descendant in trainModel:GetDescendants() do
		if descendant:IsA("BasePart") and string.match(descendant.Name, "^RideZone_") ~= nil then
			table.insert(zones, descendant)
		end
	end
	return zones
end

local function isInsideZone(zone: BasePart, position: Vector3): boolean
	local localPosition = zone.CFrame:PointToObjectSpace(position)
	local half = zone.Size * 0.5
	return math.abs(localPosition.X) <= half.X + ZONE_TOLERANCE
		and math.abs(localPosition.Y) <= half.Y + ZONE_TOLERANCE
		and math.abs(localPosition.Z) <= half.Z + ZONE_TOLERANCE
end

-- True when the position is still within the train volume (any car), not just near the front root.
local function isInsideTrain(trainCFrame: CFrame, position: Vector3): boolean
	local localPosition = trainCFrame:PointToObjectSpace(position)
	return math.abs(localPosition.X) <= TRAIN_HALF_WIDTH
		and localPosition.Z >= TRAIN_MIN_Z
		and localPosition.Z <= TRAIN_MAX_Z
		and localPosition.Y >= TRAIN_MIN_Y
		and localPosition.Y <= TRAIN_MAX_Y
end

function TrainRideController.new(): Controller
	local connection: RBXScriptConnection? = nil
	local locked = false
	local lockedCharacter: Model? = nil
	local lockedZoneName: string? = nil
	local stopSeconds = 0
	local lastTrainCFrame: CFrame? = nil
	local trackedTrain: Instance? = nil
	local zones: { BasePart } = {}

	local function release()
		if not locked then
			return
		end
		locked = false
		lockedCharacter = nil
		lockedZoneName = nil
	end

	local function step(dt: number)
		local stepDt = math.min(math.max(dt, 0), 0.1)
		local trainModel = workspace:FindFirstChild("ActiveTrain")
		if trainModel == nil then
			release()
			lastTrainCFrame = nil
			trackedTrain = nil
			table.clear(zones)
			return
		end
		if trackedTrain ~= trainModel then
			trackedTrain = trainModel
			zones = collectZones(trainModel)
			lastTrainCFrame = nil
			release()
		end

		local rootPart = trainModel:FindFirstChild("Root")
		if rootPart == nil or not rootPart:IsA("BasePart") then
			return
		end
		local trainCFrame = rootPart.CFrame
		local previousCFrame = lastTrainCFrame
		local moved = previousCFrame == nil or (trainCFrame.Position - previousCFrame.Position).Magnitude > MOVE_EPSILON
		local delta: CFrame? = nil
		if previousCFrame ~= nil and moved then
			delta = trainCFrame * previousCFrame:Inverse()
		end
		lastTrainCFrame = trainCFrame

		if moved then
			stopSeconds = 0
		else
			stopSeconds += stepDt
		end

		local characterRoot = findCharacterRoot()
		if characterRoot == nil then
			release()
			return
		end

		if locked then
			-- Release when the train has stopped (arrival), the character left the train volume, or
			-- the character respawned.
			local tooFar = not isInsideTrain(trainCFrame, characterRoot.Position)
			local characterChanged = player.Character ~= lockedCharacter
			local arrived = stopSeconds >= STOP_SECONDS_TO_RELEASE and not isTrainTraveling()
			if arrived or tooFar or characterChanged then
				release()
				return
			end
			-- Delta carry: characters keep walking freely inside and between the 7 vehicles.
			if delta ~= nil then
				characterRoot.CFrame = delta * characterRoot.CFrame
			end
			return
		end

		if not moved then
			return
		end

		for _, zone in zones do
			if zone.Parent ~= nil and isInsideZone(zone, characterRoot.Position) then
				locked = true
				lockedCharacter = player.Character
				lockedZoneName = zone.Name
				stopSeconds = 0
				break
			end
		end
	end

	local api: Controller = {
		start = function(_self: Controller)
			if connection ~= nil then
				return
			end
			connection = RunService.RenderStepped:Connect(function(dt: number)
				step(dt)
			end)
		end,

		stop = function(_self: Controller)
			if connection ~= nil then
				connection:Disconnect()
				connection = nil
			end
			release()
			lastTrainCFrame = nil
		end,

		isLocked = function(_self: Controller): boolean
			return locked
		end,

		getLockedZoneName = function(_self: Controller): string?
			return lockedZoneName
		end,
	}

	return api
end

return TrainRideController
