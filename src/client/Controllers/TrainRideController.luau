--!strict
-- Client-only train ride: while the train moves, the local character inside a RideZone is
-- locked to the train frame (so nobody falls through or lags off the train). The server owns the
-- train position and all rules; this controller only changes the local character presentation.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

export type Controller = {
	start: (self: Controller) -> (),
	stop: (self: Controller) -> (),
	isLocked: (self: Controller) -> boolean,
}

local TrainRideController = {}

local STOP_SECONDS_TO_RELEASE = 0.25
local MAX_DISTANCE_FROM_TRAIN = 45
local MOVE_EPSILON = 0.002
local ZONE_TOLERANCE = 0.5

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

local function findHumanoid(): Humanoid?
	local character = player.Character
	if character == nil then
		return nil
	end
	return character:FindFirstChildOfClass("Humanoid")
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

function TrainRideController.new(): Controller
	local connection: RBXScriptConnection? = nil
	local locked = false
	local lockedCharacter: Model? = nil
	local offset = CFrame.identity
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
		local humanoid = findHumanoid()
		if humanoid ~= nil then
			humanoid.PlatformStand = false
		end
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
			-- Release when the train has stopped (arrival) or when the character was teleported away.
			local tooFar = (characterRoot.Position - trainCFrame.Position).Magnitude > MAX_DISTANCE_FROM_TRAIN
			local characterChanged = player.Character ~= lockedCharacter
			local arrived = stopSeconds >= STOP_SECONDS_TO_RELEASE and not isTrainTraveling()
			if arrived or tooFar or characterChanged then
				release()
				return
			end
			characterRoot.CFrame = trainCFrame * offset
			characterRoot.AssemblyLinearVelocity = Vector3.zero
			characterRoot.AssemblyAngularVelocity = Vector3.zero
			local humanoid = findHumanoid()
			if humanoid ~= nil and not humanoid.PlatformStand then
				humanoid.PlatformStand = true
			end
			return
		end

		if not moved then
			return
		end

		for _, zone in zones do
			if zone.Parent ~= nil and isInsideZone(zone, characterRoot.Position) then
				offset = trainCFrame:ToObjectSpace(characterRoot.CFrame)
				locked = true
				lockedCharacter = player.Character
				stopSeconds = 0
				local humanoid = findHumanoid()
				if humanoid ~= nil then
					humanoid.PlatformStand = true
				end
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
	}

	return api
end

return TrainRideController
