--!strict
-- Expedition system: builds the gray-box world and train, then runs the v0 state machine
--   Station -> Boarding -> Travel -> Exploring -> Returning -> Station
-- and mirrors the public state into ReplicatedStorage.ExpeditionState attributes for the HUD.
-- The server owns the phase, the train position and every teleport; the client only renders.
-- Boarding roster, rights, convoy bonus and emergency returns live in BoardingService, which
-- drives this state machine through the ExpeditionApi below.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local RailPath = require(ReplicatedStorage.Shared.Game.RailPath)
local TrainRules = require(ReplicatedStorage.Shared.Game.TrainRules)
local IslandBuilder = require(script.Parent.Parent.World.IslandBuilder)
local EnvironmentController = require(script.Parent.Parent.World.EnvironmentController)
local RailBuilder = require(script.Parent.Parent.World.RailBuilder)
local TrainAssembler = require(script.Parent.Parent.Train.TrainAssembler)
local TrainMotion = require(script.Parent.Parent.Train.TrainMotion)
local CarEffects = require(script.Parent.Parent.Train.CarEffects)
local TrainService = require(script.Parent.TrainService)
local RemoteGuard = require(script.Parent.Parent.Security.RemoteGuard)
local Validators = require(script.Parent.Parent.Security.Validators)

local PROTOTYPE = GameConfig.Prototype

export type Phase = "Station" | "Boarding" | "Travel" | "Exploring" | "Returning"

export type ExpeditionApi = {
	getPhase: (self: ExpeditionApi) -> Phase,
	setPhase: (self: ExpeditionApi, nextPhase: Phase) -> (),
	setBiome: (self: ExpeditionApi, biomeId: string) -> boolean,
	startTravel: (self: ExpeditionApi) -> (),
	startReturn: (self: ExpeditionApi) -> (),
	abortToStation: (self: ExpeditionApi) -> (),
	rebuildTrainFor: (self: ExpeditionApi, player: Player) -> (),
	seatPlayer: (self: ExpeditionApi, player: Player) -> (),
	isMember: (self: ExpeditionApi, player: Player) -> boolean,
	getChief: (self: ExpeditionApi) -> Player?,
}

export type Runtime = {
	stateFolder: Folder,
	connections: { RBXScriptConnection },
	connection: RBXScriptConnection?,
}

local ExpeditionService: Lifecycle.System = {
	name = "ExpeditionService",
}

local ATTRIBUTE_SYNC_SECONDS = 0.25
local RESEAT_DISTANCE = 30
local RAIL_FALL_TOLERANCE = 4

-- A character is supported when it is not below the track and stays within 30 studs of a RideZone.
local function isSupportedByTrain(trainCFrame: CFrame, train: any, position: Vector3): boolean
	if position.Y < trainCFrame.Position.Y - RAIL_FALL_TOLERANCE then
		return false
	end
	local zones: { BasePart } = train.zones
	if #zones == 0 then
		return true
	end
	for _, zone in zones do
		if zone.Parent ~= nil then
			local localPosition = zone.CFrame:PointToObjectSpace(position)
			local half = zone.Size * 0.5
			if
				math.abs(localPosition.X) <= half.X + RESEAT_DISTANCE
				and math.abs(localPosition.Y) <= half.Y + RESEAT_DISTANCE
				and math.abs(localPosition.Z) <= half.Z + RESEAT_DISTANCE
			then
				return true
			end
		end
	end
	return false
end

ExpeditionService.init = function(context)
	local logger: any = context.logger.child("Expedition")

	local world = IslandBuilder.build()
	local railPath = RailPath.new({ PROTOTYPE.RailStart, PROTOTYPE.RailEnd })
	RailBuilder.build(railPath, { parent = world.model })
	local train = TrainAssembler.build()
	local effects = CarEffects.new(train)
	local motion = TrainMotion.new(railPath, train.parts)
	local guard = RemoteGuard.new()
	local railLength = railPath:getLength()

	local existingState = ReplicatedStorage:FindFirstChild("ExpeditionState")
	if existingState ~= nil then
		existingState:Destroy()
	end
	local stateFolder = Instance.new("Folder")
	stateFolder.Name = "ExpeditionState"
	stateFolder.Parent = ReplicatedStorage
	stateFolder:SetAttribute("Phase", "Station")
	stateFolder:SetAttribute("BiomeId", PROTOTYPE.BiomeId)
	stateFolder:SetAttribute("BiomeName", PROTOTYPE.BiomeName)
	stateFolder:SetAttribute("RailLength", railLength)
	stateFolder:SetAttribute("Countdown", 0)
	stateFolder:SetAttribute("TrainDistance", 0)
	stateFolder:SetAttribute("TrainTier", train.stats.tier)
	stateFolder:SetAttribute("TrainWagons", #train.cars)
	stateFolder:SetAttribute("ChiefName", "")
	stateFolder:SetAttribute("ConvoyMembers", 0)
	stateFolder:SetAttribute("ConvoyPassengers", 0)
	stateFolder:SetAttribute("ConvoyBonusPercent", 0)
	stateFolder:SetAttribute("EmergencyCountdown", 0)
	stateFolder:SetAttribute("ReturnEta", 0)

	context.world = world
	context.railPath = railPath
	context.train = train
	context.effects = effects
	context.motion = motion
	context.guard = guard
	context.stateFolder = stateFolder

	local phase: Phase = "Station"
	local countdown = 0
	local connections: { RBXScriptConnection } = {}
	local api: ExpeditionApi
	local setPhase: (Phase) -> ()
	local setBiome: (string) -> boolean
	local startTravel: () -> ()
	local startReturn: () -> ()
	local abortToStation: () -> ()
	local rebuildTrainFor: (Player) -> ()
	local seatPlayer: (Player) -> ()

	setBiome = function(biomeId: string): boolean
		if not world:setBiome(biomeId) then
			return false
		end
		local def = world.biome
		EnvironmentController.reset(world.island, biomeId)
		stateFolder:SetAttribute("BiomeId", biomeId)
		stateFolder:SetAttribute("BiomeName", def.name)
		logger.info("Active island switched", { biome = biomeId })
		return true
	end

	api = {
		getPhase = function(_self: ExpeditionApi): Phase
			return phase
		end,
		setPhase = function(_self: ExpeditionApi, nextPhase: Phase)
			setPhase(nextPhase)
		end,
		setBiome = function(_self: ExpeditionApi, biomeId: string): boolean
			return setBiome(biomeId)
		end,
		startTravel = function(_self: ExpeditionApi)
			startTravel()
		end,
		startReturn = function(_self: ExpeditionApi)
			startReturn()
		end,
		abortToStation = function(_self: ExpeditionApi)
			abortToStation()
		end,
		rebuildTrainFor = function(_self: ExpeditionApi, player: Player)
			rebuildTrainFor(player)
		end,
		seatPlayer = function(_self: ExpeditionApi, player: Player)
			seatPlayer(player)
		end,
		isMember = function(_self: ExpeditionApi, player: Player): boolean
			local boarding: any = context.boarding
			if boarding == nil then
				return true
			end
			return boarding:isMember(player) == true
		end,
		getChief = function(_self: ExpeditionApi): Player?
			local boarding: any = context.boarding
			if boarding == nil then
				return nil
			end
			return boarding:getChief()
		end,
	}
	context.expedition = api

	local function broadcast(text: string, kind: string)
		for _, player in Players:GetPlayers() do
			guard:notify(player, { text = text, kind = kind })
		end
	end

	local function convoyMembers(): { Player }
		local boarding: any = context.boarding
		if boarding ~= nil then
			return boarding:getMembers()
		end
		return Players:GetPlayers()
	end

	local function memberSlotIndex(player: Player, members: { Player }): number
		for index, member in members do
			if member == player then
				return index
			end
		end
		return 1
	end

	local function placePlayer(player: Player, trainCFrame: CFrame, index: number)
		local character = player.Character
		local slots: { CFrame } = train.slots
		if character == nil or #slots == 0 then
			return
		end
		local slot = slots[(index - 1) % #slots + 1]
		character:PivotTo(trainCFrame * slot)
		local root = Validators.getRoot(player)
		if root ~= nil then
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end
	end

	local function boardMembers(trainCFrame: CFrame)
		for index, player in convoyMembers() do
			placePlayer(player, trainCFrame, index)
		end
	end

	-- Rebuild the station train from the chief's profile (tier colors, loadout limited by tier).
	rebuildTrainFor = function(player: Player)
		local trainRuntime: any = context.trainRuntime
		if trainRuntime == nil then
			return
		end
		local data = trainRuntime:getTrain(TrainService.playerKey(player))
		if data == nil then
			return
		end
		local nextTrain = TrainAssembler.build(nil, data)
		local nextEffects = CarEffects.new(nextTrain)
		train = nextTrain
		effects = nextEffects
		motion = TrainMotion.new(railPath, nextTrain.parts)
		context.train = nextTrain
		context.effects = nextEffects
		context.motion = motion
		stateFolder:SetAttribute("TrainTier", nextTrain.stats.tier)
		stateFolder:SetAttribute("TrainWagons", #nextTrain.cars)
		stateFolder:SetAttribute("TrainDistance", 0)
		logger.info("Train rebuilt from profile", { tier = nextTrain.stats.tier, wagons = #nextTrain.cars })
	end

	local function resetWorldHooks()
		local harvest: any = context.harvest
		if harvest ~= nil then
			harvest.reset()
		end
		local secret: any = context.secret
		if secret ~= nil then
			secret.reset()
		end
		local event: any = context.event
		if event ~= nil then
			event.reset()
		end
		local creatures: any = context.creatures
		if creatures ~= nil then
			creatures.reset()
		end
	end

	setPhase = function(nextPhase: Phase)
		phase = nextPhase
		stateFolder:SetAttribute("Phase", nextPhase)
		logger.info("Phase changed", { phase = nextPhase, trainDistance = math.floor(motion:getDistance()) })

		if nextPhase == "Boarding" then
			local boarding: any = context.boarding
			local seconds = if boarding ~= nil then boarding:getBoardingSeconds() else PROTOTYPE.BoardingSeconds
			countdown = seconds
			stateFolder:SetAttribute("Countdown", countdown)
			context.expeditionCount = (tonumber(context.expeditionCount) or 0) + 1
			resetWorldHooks()
			boardMembers(motion:getCFrame())
			if seconds > 0 then
				broadcast(string.format("Embarquement ! Départ dans %d s.", seconds), "info")
			end
			local quest: any = context.quest
			if quest ~= nil then
				for _, player in convoyMembers() do
					quest.onBoarded(player)
				end
			end
		elseif nextPhase == "Travel" then
			stateFolder:SetAttribute("Countdown", 0)
			local boarding: any = context.boarding
			if boarding ~= nil then
				boarding:onTravelStarted()
			end
			motion:moveTo(railLength, TrainRules.effectiveSpeed(PROTOTYPE.TrainSpeed, train.stats.travelFactor))
			local audio: any = context.audio
			if audio ~= nil then
				audio:play("train_whistle")
			end
			local biomeName = if boarding ~= nil then boarding:getBiomeName() else PROTOTYPE.BiomeName
			broadcast(string.format("Le convoi part vers %s.", biomeName), "info")
		elseif nextPhase == "Exploring" then
			local activeBiome = world.activeBiomeId
			EnvironmentController.reset(world.island, activeBiome)
			local audio: any = context.audio
			if audio ~= nil then
				local cue = if activeBiome == "Foret"
					then "ambience_foret"
					else EnvironmentController.ambienceCue(activeBiome)
				audio:play(cue)
			end
			broadcast("Arrivée sur l'île ! Récoltez les nœuds et ouvrez le coffre.", "gain")
		elseif nextPhase == "Returning" then
			local boarding: any = context.boarding
			if boarding ~= nil then
				boarding:onReturningStarted()
			end
			local secret: any = context.secret
			if secret ~= nil then
				secret.reset()
			end
			broadcast("Retour vers la gare…", "info")
			boardMembers(motion:getCFrame())
			motion:moveTo(0, TrainRules.effectiveSpeed(PROTOTYPE.TrainSpeed, train.stats.travelFactor))
		elseif nextPhase == "Station" then
			stateFolder:SetAttribute("Countdown", 0)
			local boarding: any = context.boarding
			local runtime: any = context.trainRuntime
			if runtime ~= nil then
				if boarding ~= nil then
					for _, key in boarding:getParticipantKeys() do
						runtime:updateProfile(key, function(profile)
							if type(profile.stats) == "table" then
								profile.stats.expeditions = (tonumber(profile.stats.expeditions) or 0) + 1
							end
						end)
					end
				else
					for _, player in Players:GetPlayers() do
						runtime:updateProfile(TrainService.playerKey(player), function(profile)
							if type(profile.stats) == "table" then
								profile.stats.expeditions = (tonumber(profile.stats.expeditions) or 0) + 1
							end
						end)
					end
				end
			end
			broadcast("Retour à la gare. Prêt pour un nouveau départ.", "gain")
			local quest: any = context.quest
			if quest ~= nil then
				local finished = if boarding ~= nil then boarding:getParticipantPlayers() else Players:GetPlayers()
				for _, player in finished do
					quest.onExpeditionCompleted(player)
				end
			end
			if boarding ~= nil then
				boarding:onStationReached()
			end
		end
	end

	startTravel = function()
		if phase == "Boarding" then
			setPhase("Travel")
		end
	end

	startReturn = function()
		if phase == "Travel" or phase == "Exploring" then
			setPhase("Returning")
		end
	end

	abortToStation = function()
		resetWorldHooks()
		motion:snapTo(0)
		stateFolder:SetAttribute("TrainDistance", 0)
		setPhase("Station")
	end

	seatPlayer = function(player: Player)
		local members = convoyMembers()
		for index, member in members do
			if member == player then
				placePlayer(player, motion:getCFrame(), index)
				return
			end
		end
		placePlayer(player, motion:getCFrame(), memberSlotIndex(player, members))
	end

	context.expeditionConnections = connections
	context.setPhase = setPhase
	logger.info("Expedition system initialized", {
		railLength = railLength,
		slots = #train.slots,
	})
end

ExpeditionService.start = function(context)
	local logger: any = context.logger.child("Expedition")
	local runtime: Runtime = {
		stateFolder = context.stateFolder :: Folder,
		connections = context.expeditionConnections :: { RBXScriptConnection },
		connection = nil,
	}
	context.expeditionRuntime = runtime

	local stateFolder = runtime.stateFolder
	local setPhase = context.setPhase :: (Phase) -> ()
	local syncElapsed = 0

	runtime.connection = RunService.Heartbeat:Connect(function(dt: number)
		-- Resolve each tick: a departure rebuilds the train and its motion object.
		local motion: any = context.motion
		local train: any = context.train
		local stepDt = math.min(math.max(dt, 0), 0.1)
		local phase: Phase = (context.expedition :: ExpeditionApi):getPhase()

		if phase == "Travel" then
			if motion:step(stepDt) then
				setPhase("Exploring")
			end
		elseif phase == "Returning" then
			if motion:step(stepDt) then
				motion:snapTo(0)
				setPhase("Station")
			end
		end

		-- Server safety net: during a trip, a convoy member under the track or more than 30 studs
		-- from every RideZone is put back into a car slot (GDD part 1 § 4.4). Players who stayed
		-- at the station (late joiners) are never moved.
		local livePhase: Phase = (context.expedition :: ExpeditionApi):getPhase()
		if (livePhase == "Travel" or livePhase == "Returning") and train ~= nil and #train.slots > 0 then
			local trainCFrame = motion:getCFrame()
			local boarding: any = context.boarding
			for index, player in Players:GetPlayers() do
				if boarding == nil or boarding:isMember(player) then
					local character = player.Character
					local root = Validators.getRoot(player)
					if
						character ~= nil
						and root ~= nil
						and not isSupportedByTrain(trainCFrame, train, root.Position)
					then
						local slotIndex = index
						if boarding ~= nil then
							slotIndex = boarding:getMemberIndex(player)
						end
						local slot = train.slots[(slotIndex - 1) % #train.slots + 1]
						character:PivotTo(trainCFrame * slot)
						root.AssemblyLinearVelocity = Vector3.zero
						root.AssemblyAngularVelocity = Vector3.zero
						local guard: any = context.guard
						if guard ~= nil then
							guard:notify(player, { text = "Replacé dans le train.", kind = "warn" })
						end
					end
				end
			end
		end

		local effects: any = context.effects
		if effects ~= nil then
			effects:update({
				speed = motion:getSpeed(),
				phase = livePhase,
				distance = motion:getDistance(),
			})
		end

		syncElapsed += stepDt
		if syncElapsed >= ATTRIBUTE_SYNC_SECONDS then
			syncElapsed = 0
			stateFolder:SetAttribute("TrainDistance", motion:getDistance())
		end
	end)

	logger.info("Expedition system started")
end

ExpeditionService.stop = function(context)
	local runtime: Runtime? = context.expeditionRuntime
	if runtime ~= nil then
		if runtime.connection ~= nil then
			runtime.connection:Disconnect()
			runtime.connection = nil
		end
		for _, connection in runtime.connections do
			connection:Disconnect()
		end
		table.clear(runtime.connections)
	end
	context.expeditionRuntime = nil

	local guard: any = context.guard
	if guard ~= nil then
		guard:destroy()
	end
	local motion: any = context.motion
	if motion ~= nil then
		motion:stop()
	end
	local effects: any = context.effects
	if effects ~= nil then
		effects:stop()
	end
	context.logger.child("Expedition").info("Expedition system stopped")
end

return ExpeditionService
