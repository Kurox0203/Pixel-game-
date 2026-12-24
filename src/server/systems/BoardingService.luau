--!strict
-- Boarding system (phase 7, GDD part 2 § 7): departure board, roster and rights, 30 s boarding
-- (or immediate departure), convoy bonus (+5 % per passenger, cap +25 %), shared cooperative
-- counters, emergency return 8 s when the chief leaves, late-joiner handling and the
-- "Convoi en voyage — retour dans X s" board status. Drives ExpeditionService through its API.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local ConvoyRules = require(ReplicatedStorage.Shared.Game.ConvoyRules)
local TrainRules = require(ReplicatedStorage.Shared.Game.TrainRules)
local TrainService = require(script.Parent.TrainService)
local Validators = require(script.Parent.Parent.Security.Validators)

local PROTOTYPE = GameConfig.Prototype
local DEFAULT_BIOME = "Foret"
local SUPPORTED_BIOMES: { [string]: string } = {
	Foret = PROTOTYPE.BiomeName,
	Desert = "Désert de cristal",
	RoyaumeGlace = "Royaume glacé",
	IlesCelestes = "Îles célestes",
	MondeVolcanique = "Monde volcanique",
}

local COUNTER_ATTRS: { [string]: string } = {
	harvests = "CoopHarvests",
	chests = "CoopChests",
	secrets = "CoopSecrets",
	tames = "CoopTames",
	hearts = "CoopHearts",
}

local ATTRIBUTE_SYNC_SECONDS = 0.25
local RETURN_ETA_SYNC_SECONDS = 0.25

export type Member = { role: string, joinedAt: number }

export type BoardingApi = {
	getMembers: (self: BoardingApi) -> { Player },
	getMemberIndex: (self: BoardingApi, player: Player) -> number,
	isMember: (self: BoardingApi, player: Player) -> boolean,
	isChief: (self: BoardingApi, player: Player) -> boolean,
	canModifyTrain: (self: BoardingApi, player: Player) -> boolean,
	getChief: (self: BoardingApi) -> Player?,
	getChiefKey: (self: BoardingApi) -> string?,
	getPassengerCount: (self: BoardingApi) -> number,
	getBonusPercent: (self: BoardingApi) -> number,
	getBiomeId: (self: BoardingApi) -> string,
	getBiomeName: (self: BoardingApi) -> string,
	getBoardingSeconds: (self: BoardingApi) -> number,
	getStatus: (self: BoardingApi) -> any,
	requestDeparture: (self: BoardingApi, player: Player, options: any?) -> (boolean, string?),
	joinConvoy: (self: BoardingApi, player: Player) -> (boolean, string?),
	count: (self: BoardingApi, name: string, amount: number?) -> number,
	getCounters: (self: BoardingApi) -> { [string]: number },
	getParticipantKeys: (self: BoardingApi) -> { string },
	getParticipantPlayers: (self: BoardingApi) -> { Player },
	onTravelStarted: (self: BoardingApi) -> (),
	onReturningStarted: (self: BoardingApi) -> (),
	onStationReached: (self: BoardingApi) -> (),
}

export type Runtime = {
	connections: { RBXScriptConnection },
	heartbeat: RBXScriptConnection?,
}

local BoardingService: Lifecycle.System = {
	name = "BoardingService",
}

BoardingService.init = function(context)
	local world: any = context.world
	local guard: any = context.guard
	local stateFolder: Folder = context.stateFolder
	local expedition: any = context.expedition
	local logger: any = context.logger.child("Boarding")
	local connections: { RBXScriptConnection } = {}

	local members: { [Player]: Member } = {}
	local memberOrder: { Player } = {}
	local participants: { [string]: boolean } = {}
	local chief: Player? = nil
	local chiefKey: string? = nil
	local biomeId = DEFAULT_BIOME
	local biomeName = SUPPORTED_BIOMES[DEFAULT_BIOME]
	local boardingRemaining: number? = nil
	local emergencyRemaining: number? = nil
	local counters: { [string]: number } = { harvests = 0, chests = 0, secrets = 0, tames = 0, hearts = 0 }
	local etaElapsed = 0
	local finishEmergency: () -> ()

	local api: any

	local function notify(player: Player, text: string, kind: string?)
		guard:notify(player, { text = text, kind = kind or "info" })
	end

	local function notifyAll(text: string, kind: string?)
		for _, player in Players:GetPlayers() do
			guard:notify(player, { text = text, kind = kind or "info" })
		end
	end

	local function getMembers(): { Player }
		return table.clone(memberOrder)
	end

	local function hasMember(player: Player): boolean
		return members[player] ~= nil
	end

	local function getMemberIndex(player: Player): number
		for index, member in memberOrder do
			if member == player then
				return index
			end
		end
		return 1
	end

	local function passengerCount(): number
		local count = #memberOrder
		if count == 0 then
			return 0
		end
		if chief == nil then
			return math.min(ConvoyRules.MAX_PASSENGERS, count)
		end
		return math.max(0, count - 1)
	end

	local function bonusPercent(): number
		local count = #memberOrder
		if count == 0 then
			return 0
		end
		local totalWithChief = if chief ~= nil then count else count + 1
		return ConvoyRules.convoyBonusPercent(totalWithChief)
	end

	local function syncRosterAttributes()
		local count = #memberOrder
		stateFolder:SetAttribute("ConvoyMembers", count)
		stateFolder:SetAttribute("ConvoyPassengers", passengerCount())
		stateFolder:SetAttribute("ConvoyBonusPercent", bonusPercent())
		stateFolder:SetAttribute("ChiefName", if chief ~= nil then chief.Name else "")
		-- Phase 8: names of the convoy members for the departure board UI.
		local names: { string } = {}
		for _, member in memberOrder do
			table.insert(names, member.Name)
		end
		stateFolder:SetAttribute("ConvoyMemberList", table.concat(names, ", "))
	end

	local function resetCounters()
		for name in counters do
			counters[name] = 0
			local attr = COUNTER_ATTRS[name]
			if attr ~= nil then
				stateFolder:SetAttribute(attr, 0)
			end
		end
	end

	local function addMember(player: Player, role: string)
		if members[player] ~= nil then
			return
		end
		members[player] = { role = role, joinedAt = os.time() }
		table.insert(memberOrder, player)
	end

	local function removeMember(player: Player)
		if members[player] == nil then
			return
		end
		members[player] = nil
		for index, member in memberOrder do
			if member == player then
				table.remove(memberOrder, index)
				break
			end
		end
	end

	local function clearRoster()
		table.clear(members)
		table.clear(memberOrder)
	end

	local function remainingTravelSeconds(kind: string): number
		local motion: any = context.motion
		local train: any = context.train
		local railPath: any = context.railPath
		if motion == nil or train == nil or railPath == nil then
			return 0
		end
		local speed = TrainRules.effectiveSpeed(PROTOTYPE.TrainSpeed, train.stats.travelFactor)
		if speed <= 0 then
			return 0
		end
		local railLength = railPath:getLength()
		if kind == "Travel" then
			return math.max(0, (railLength - motion:getDistance()) / speed)
		end
		return math.max(0, motion:getDistance() / speed)
	end

	local function estimateEta(): number
		local phase: string = expedition:getPhase()
		if phase == "Station" then
			return 0
		end
		local outbound = remainingTravelSeconds("Travel")
		local inbound = remainingTravelSeconds("Returning")
		if emergencyRemaining ~= nil then
			return emergencyRemaining + inbound
		end
		if phase == "Boarding" then
			return (boardingRemaining or 0) + outbound + ConvoyRules.EXPLORING_ESTIMATE_SECONDS + inbound
		elseif phase == "Travel" then
			return outbound + ConvoyRules.EXPLORING_ESTIMATE_SECONDS + inbound
		elseif phase == "Exploring" then
			return ConvoyRules.EXPLORING_ESTIMATE_SECONDS + inbound
		elseif phase == "Returning" then
			return inbound
		end
		return 0
	end

	local function syncPrompts()
		local departPrompt: ProximityPrompt? = world.departPrompt
		if departPrompt ~= nil then
			local phase: string = expedition:getPhase()
			if phase == "Station" then
				departPrompt.Enabled = true
				departPrompt.ActionText = "Lancer le convoi"
				departPrompt.ObjectText = "Tableau des départs"
			else
				departPrompt.Enabled = false
				departPrompt.ActionText = "Convoi en voyage"
				departPrompt.ObjectText =
					string.format("Convoi en voyage — retour dans %s", ConvoyRules.formatEta(estimateEta()))
			end
		end
		local joinPrompt: ProximityPrompt? = world.joinPrompt
		if joinPrompt ~= nil then
			local phase: string = expedition:getPhase()
			if phase == "Boarding" and emergencyRemaining == nil then
				joinPrompt.Enabled = true
				joinPrompt.ActionText = "Rejoindre le convoi"
				joinPrompt.ObjectText = string.format("Convoi vers %s", biomeName)
			else
				joinPrompt.Enabled = false
				joinPrompt.ActionText = "Rejoindre le convoi"
				joinPrompt.ObjectText = if phase == "Station" then "Aucun convoi à quai" else "Convoi en voyage"
			end
		end
	end

	local function syncEta()
		local eta = estimateEta()
		stateFolder:SetAttribute("ReturnEta", if eta > 0 then math.ceil(eta) else 0)
		syncPrompts()
	end

	local function isBiomeUnlocked(player: Player, targetBiome: string): boolean
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return false
		end
		local profile = runtime:getProfile(TrainService.playerKey(player))
		if type(profile) ~= "table" or type(profile.unlocks) ~= "table" or type(profile.unlocks.biomes) ~= "table" then
			return false
		end
		return profile.unlocks.biomes[targetBiome] == true
	end

	finishEmergency = function()
		if emergencyRemaining == nil then
			return
		end
		emergencyRemaining = nil
		stateFolder:SetAttribute("EmergencyCountdown", 0)
		local phase: string = expedition:getPhase()
		logger.info("Emergency return countdown finished", { phase = phase })
		if phase == "Boarding" then
			notifyAll("Retour d'urgence : départ annulé, tout le monde rentre à la gare.", "warn")
			expedition:abortToStation()
		elseif phase == "Travel" or phase == "Exploring" then
			notifyAll("Retour d'urgence : le convoi rentre à la gare avec son butin.", "warn")
			expedition:startReturn()
		end
		syncEta()
	end

	local function startEmergency(seconds: number)
		if emergencyRemaining ~= nil then
			return
		end
		emergencyRemaining = seconds
		stateFolder:SetAttribute("EmergencyCountdown", math.ceil(seconds))
		notifyAll(string.format("Le chef de convoi est parti. Retour d'urgence dans %d s.", math.ceil(seconds)), "warn")
		logger.warn("Emergency return started", { phase = expedition:getPhase(), seconds = seconds })
		syncPrompts()
	end

	local function finishBoardingImmediate()
		boardingRemaining = nil
		stateFolder:SetAttribute("Countdown", 0)
		expedition:startTravel()
	end

	local function requestDeparture(player: Player, rawOptions: any?): (boolean, string?)
		local phase: string = expedition:getPhase()
		if phase ~= "Station" then
			logger.warn("Rejected depart: expedition in progress", { player = player.Name, phase = phase })
			notify(player, "EXPEDITION_IN_PROGRESS : le convoi est déjà en voyage.", "warn")
			return false, ConvoyRules.ERROR_IN_PROGRESS
		end
		if not Validators.isNear(player, world.departPart.Position, PROTOTYPE.InteractionDistance) then
			logger.warn("Rejected depart trigger: player too far", { player = player.Name })
			return false, "TOO_FAR"
		end
		local requested = ConvoyRules.sanitizeOptions(rawOptions, DEFAULT_BIOME)
		if SUPPORTED_BIOMES[requested.biomeId] == nil then
			if not isBiomeUnlocked(player, requested.biomeId) then
				notify(player, "Région verrouillée : débloque d'abord ce biome.", "warn")
				return false, ConvoyRules.ERROR_BIOME_LOCKED
			end
			notify(player, "Ce biome n'est pas encore accessible en expédition.", "warn")
			return false, ConvoyRules.ERROR_BIOME_UNAVAILABLE
		end
		if not isBiomeUnlocked(player, requested.biomeId) then
			notify(player, "Région verrouillée : débloque d'abord ce biome.", "warn")
			return false, ConvoyRules.ERROR_BIOME_LOCKED
		end

		if expedition:setBiome(requested.biomeId) == false then
			notify(player, "Ce biome n'est pas encore accessible en expédition.", "warn")
			return false, ConvoyRules.ERROR_BIOME_UNAVAILABLE
		end
		emergencyRemaining = nil
		stateFolder:SetAttribute("EmergencyCountdown", 0)
		biomeId = requested.biomeId
		biomeName = SUPPORTED_BIOMES[requested.biomeId]
		clearRoster()
		table.clear(participants)
		resetCounters()
		chief = player
		chiefKey = TrainService.playerKey(player)
		addMember(player, "Chief")
		participants[chiefKey] = true
		if requested.openToAll then
			for _, other in Players:GetPlayers() do
				if other ~= player then
					addMember(other, "Passenger")
					participants[TrainService.playerKey(other)] = true
				end
			end
		end

		boardingRemaining = if requested.immediate then 0 else ConvoyRules.BOARDING_SECONDS
		stateFolder:SetAttribute("BiomeId", biomeId)
		stateFolder:SetAttribute("BiomeName", biomeName)
		stateFolder:SetAttribute("TargetBiomeId", biomeId)
		stateFolder:SetAttribute("EmergencyCountdown", 0)
		syncRosterAttributes()
		expedition:rebuildTrainFor(player)
		expedition:setPhase("Boarding")
		if requested.immediate then
			finishBoardingImmediate()
		end
		syncEta()
		logger.info("Departure started", {
			chief = player.Name,
			biome = biomeId,
			openToAll = requested.openToAll,
			immediate = requested.immediate,
			members = #memberOrder,
			bonus = bonusPercent(),
		})
		return true, nil
	end

	local function joinConvoy(player: Player): (boolean, string?)
		local phase: string = expedition:getPhase()
		if emergencyRemaining ~= nil then
			notify(player, "Retour d'urgence en cours, impossible de monter à bord.", "warn")
			return false, "EMERGENCY_RETURN"
		end
		if phase == "Station" then
			notify(player, "Aucun embarquement en cours.", "info")
			return false, "NOT_BOARDING"
		end
		if phase ~= "Boarding" then
			notify(player, "EXPEDITION_IN_PROGRESS : le convoi est déjà en voyage.", "warn")
			return false, ConvoyRules.ERROR_IN_PROGRESS
		end
		if members[player] ~= nil then
			return true, nil
		end
		if #memberOrder >= ConvoyRules.MAX_MEMBERS then
			notify(player, "Le convoi est complet (8 joueurs).", "warn")
			return false, "CONVOY_FULL"
		end
		addMember(player, "Passenger")
		participants[TrainService.playerKey(player)] = true
		syncRosterAttributes()
		expedition:seatPlayer(player)
		notify(player, string.format("Tu as rejoint le convoi ! Bonus de convoi : +%d %%.", bonusPercent()), "gain")
		notifyAll(string.format("%s a rejoint le convoi (bonus +%d %%).", player.Name, bonusPercent()), "info")
		logger.info("Passenger joined", { player = player.Name, members = #memberOrder, bonus = bonusPercent() })
		return true, nil
	end

	local function onReturnTriggered(player: Player)
		local phase: string = expedition:getPhase()
		if phase ~= "Exploring" then
			notify(player, "Le retour n'est possible que depuis l'île.", "warn")
			return
		end
		if not hasMember(player) then
			notify(player, "Tu ne fais pas partie de ce convoi.", "warn")
			return
		end
		if chief == nil or player ~= chief then
			logger.warn("Rejected return trigger: passenger is not chief", { player = player.Name })
			notify(player, "Seul le chef de convoi peut déclencher le retour.", "warn")
			return
		end
		if emergencyRemaining ~= nil then
			notify(player, "Retour d'urgence déjà en cours.", "info")
			return
		end
		if not Validators.isNear(player, world.returnPart.Position, PROTOTYPE.InteractionDistance) then
			logger.warn("Rejected return trigger: player too far", { player = player.Name })
			return
		end
		expedition:startReturn()
	end

	-- Departure board prompts: default departure (Forêt, open to all, 30 s boarding).
	local departPrompt = world.departPrompt :: ProximityPrompt
	local departConnection = departPrompt.Triggered:Connect(function(player: Player)
		api:requestDeparture(player, nil)
	end)
	table.insert(connections, departConnection)
	local joinPrompt = world.joinPrompt :: ProximityPrompt?
	if joinPrompt ~= nil then
		local joinConnection = joinPrompt.Triggered:Connect(function(player: Player)
			api:joinConvoy(player)
		end)
		table.insert(connections, joinConnection)
	end
	-- Every island has its own ReturnBoard prompt; only the active island is visible/clickable.
	if type(world.islands) == "table" then
		for _, record in world.islands do
			local returnConnection = record.returnPrompt.Triggered:Connect(function(player: Player)
				onReturnTriggered(player)
			end)
			table.insert(connections, returnConnection)
		end
	else
		local returnConnection = (world.returnPrompt :: ProximityPrompt).Triggered:Connect(function(player: Player)
			onReturnTriggered(player)
		end)
		table.insert(connections, returnConnection)
	end

	table.insert(
		connections,
		Players.PlayerAdded:Connect(function(player: Player)
			local phase: string = expedition:getPhase()
			if phase == "Station" then
				return
			end
			-- A late joiner stays at the station; never teleport them into the moving train.
			local root = Validators.getRoot(player)
			if root ~= nil then
				local spawn = world.spawn
				root.CFrame = CFrame.new(spawn.Position.X, spawn.Position.Y + 4, spawn.Position.Z - 4)
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
			end
			local eta = estimateEta()
			notify(player, string.format("Convoi en voyage — retour dans %s.", ConvoyRules.formatEta(eta)), "info")
			logger.info("Late joiner at station during expedition", { player = player.Name, phase = phase })
		end)
	)

	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player: Player)
			local info = members[player]
			if info == nil then
				return
			end
			local wasChief = info.role == "Chief" or player == chief
			removeMember(player)
			local phase: string = expedition:getPhase()
			if phase == "Station" then
				syncRosterAttributes()
				return
			end
			if #memberOrder == 0 then
				emergencyRemaining = nil
				stateFolder:SetAttribute("EmergencyCountdown", 0)
				logger.warn("All convoy members left, expedition ends", { phase = phase })
				expedition:abortToStation()
				return
			end
			if wasChief then
				chief = nil
				chiefKey = nil
				syncRosterAttributes()
				if phase == "Returning" then
					notifyAll("Le chef de convoi est parti. Le convoi termine son retour.", "warn")
				else
					startEmergency(ConvoyRules.EMERGENCY_RETURN_SECONDS)
				end
			else
				syncRosterAttributes()
				notifyAll(
					string.format("%s a quitté le convoi. Bonus de convoi : +%d %%.", player.Name, bonusPercent()),
					"info"
				)
			end
			syncEta()
		end)
	)

	local apiImpl: BoardingApi
	apiImpl = {
		getMembers = function(_self: BoardingApi): { Player }
			return getMembers()
		end,
		getMemberIndex = function(_self: BoardingApi, player: Player): number
			return getMemberIndex(player)
		end,
		isMember = function(_self: BoardingApi, player: Player): boolean
			return hasMember(player)
		end,
		isChief = function(_self: BoardingApi, player: Player): boolean
			return chief ~= nil and chief == player
		end,
		canModifyTrain = function(_self: BoardingApi, player: Player): boolean
			local phase: string = expedition:getPhase()
			if phase == "Station" then
				return true
			end
			return chief ~= nil and chief == player
		end,
		getChief = function(_self: BoardingApi): Player?
			return chief
		end,
		getChiefKey = function(_self: BoardingApi): string?
			return chiefKey
		end,
		getPassengerCount = function(_self: BoardingApi): number
			return passengerCount()
		end,
		getBonusPercent = function(_self: BoardingApi): number
			return bonusPercent()
		end,
		getBiomeId = function(_self: BoardingApi): string
			return biomeId
		end,
		getBiomeName = function(_self: BoardingApi): string
			return biomeName
		end,
		getBoardingSeconds = function(_self: BoardingApi): number
			return boardingRemaining or 0
		end,
		getStatus = function(_self: BoardingApi): any
			local statusCounters: { [string]: number } = table.clone(counters)
			return {
				phase = expedition:getPhase(),
				biomeId = biomeId,
				biomeName = biomeName,
				chiefName = if chief ~= nil then chief.Name else "",
				members = #memberOrder,
				passengers = passengerCount(),
				bonusPercent = bonusPercent(),
				emergencyCountdown = emergencyRemaining or 0,
				returnEta = math.ceil(estimateEta()),
				counters = statusCounters,
			}
		end,
		requestDeparture = function(_self: BoardingApi, player: Player, rawOptions: any?): (boolean, string?)
			return requestDeparture(player, rawOptions)
		end,
		joinConvoy = function(_self: BoardingApi, player: Player): (boolean, string?)
			return joinConvoy(player)
		end,
		count = function(_self: BoardingApi, name: string, amount: number?): number
			local attr = COUNTER_ATTRS[name]
			if attr == nil then
				return 0
			end
			local add = if type(amount) == "number" and amount > 0 then math.floor(amount) else 1
			counters[name] = (counters[name] or 0) + add
			stateFolder:SetAttribute(attr, counters[name])
			return counters[name]
		end,
		getCounters = function(_self: BoardingApi): { [string]: number }
			return table.clone(counters)
		end,
		getParticipantKeys = function(_self: BoardingApi): { string }
			local keys: { string } = {}
			for key in participants do
				table.insert(keys, key)
			end
			table.sort(keys)
			return keys
		end,
		getParticipantPlayers = function(_self: BoardingApi): { Player }
			local result: { Player } = {}
			for _, player in Players:GetPlayers() do
				if participants[TrainService.playerKey(player)] == true then
					table.insert(result, player)
				end
			end
			return result
		end,
		onTravelStarted = function(_self: BoardingApi)
			boardingRemaining = nil
			stateFolder:SetAttribute("Countdown", 0)
			syncPrompts()
		end,
		onReturningStarted = function(_self: BoardingApi)
			boardingRemaining = nil
			syncPrompts()
		end,
		onStationReached = function(_self: BoardingApi)
			clearRoster()
			table.clear(participants)
			chief = nil
			chiefKey = nil
			biomeId = DEFAULT_BIOME
			biomeName = SUPPORTED_BIOMES[DEFAULT_BIOME]
			expedition:setBiome(DEFAULT_BIOME)
			boardingRemaining = nil
			emergencyRemaining = nil
			stateFolder:SetAttribute("EmergencyCountdown", 0)
			stateFolder:SetAttribute("ReturnEta", 0)
			stateFolder:SetAttribute("Countdown", 0)
			stateFolder:SetAttribute("BiomeId", biomeId)
			stateFolder:SetAttribute("BiomeName", biomeName)
			stateFolder:SetAttribute("TargetBiomeId", biomeId)
			syncRosterAttributes()
			syncPrompts()
		end,
	}
	api = apiImpl
	context.boarding = api
	context.boardingRuntime = { connections = connections, heartbeat = nil }

	-- Client remotes (validated and rate-limited by RemoteGuard).
	guard:createEvent("DepartRequest", function(player: Player, rawOptions: any)
		local _ = api:requestDeparture(player, rawOptions)
	end)
	guard:createEvent("ConvoyJoin", function(player: Player)
		local _ = api:joinConvoy(player)
	end)

	-- Initial state.
	resetCounters()
	stateFolder:SetAttribute("TargetBiomeId", biomeId)
	stateFolder:SetAttribute("EmergencyCountdown", 0)
	stateFolder:SetAttribute("ReturnEta", 0)
	syncRosterAttributes()
	syncPrompts()

	local runtime: Runtime = { connections = connections, heartbeat = nil }
	context.boardingRuntime = runtime
	local syncElapsed = 0

	runtime.heartbeat = RunService.Heartbeat:Connect(function(dt: number)
		local stepDt = math.min(math.max(dt, 0), 0.1)
		local phase: string = expedition:getPhase()
		if phase == "Boarding" and emergencyRemaining == nil and boardingRemaining ~= nil then
			boardingRemaining = math.max(0, (boardingRemaining or 0) - stepDt)
			stateFolder:SetAttribute("Countdown", math.ceil(boardingRemaining - 1e-4))
			if boardingRemaining <= 0 then
				boardingRemaining = nil
				stateFolder:SetAttribute("Countdown", 0)
				expedition:startTravel()
			end
		end
		if emergencyRemaining ~= nil then
			emergencyRemaining = math.max(0, emergencyRemaining - stepDt)
			stateFolder:SetAttribute("EmergencyCountdown", math.ceil(emergencyRemaining - 1e-4))
			if emergencyRemaining <= 0 then
				finishEmergency()
			end
		end
		syncElapsed += stepDt
		if syncElapsed >= ATTRIBUTE_SYNC_SECONDS then
			syncElapsed = 0
			etaElapsed += ATTRIBUTE_SYNC_SECONDS
			if etaElapsed >= RETURN_ETA_SYNC_SECONDS then
				etaElapsed = 0
				syncEta()
			end
		end
	end)

	logger.info("Boarding system initialized", { boardingSeconds = ConvoyRules.BOARDING_SECONDS })
end

BoardingService.stop = function(context)
	local runtime: Runtime? = context.boardingRuntime
	if runtime ~= nil then
		if runtime.heartbeat ~= nil then
			runtime.heartbeat:Disconnect()
			runtime.heartbeat = nil
		end
		for _, connection in runtime.connections do
			connection:Disconnect()
		end
		table.clear(runtime.connections)
	end
	context.boardingRuntime = nil
	context.boarding = nil
end

return BoardingService
