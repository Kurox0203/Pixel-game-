--!strict
-- Event system: one deterministic island event per biome (Forêt Pluie de spores, Désert Tempête
-- de sable, Royaume glacé Aurore boréale, Îles célestes Île au trésor éphémère, Monde volcanique
-- Éruption imminente). Tracks the event on the server while the convoy is Exploring, mirrors
-- Event* attributes on the active island, updates ambience through EnvironmentController and
-- broadcasts milestones. HarvestService asks for the yield multiplier and reports each harvest
-- hit; at the end, 5 cooperative harvests grant the biome reward to every member (cargo cap
-- respected). Forêt keeps its original messages and values.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local HarvestRules = require(ReplicatedStorage.Shared.Game.HarvestRules)
local EventRules = require(ReplicatedStorage.Shared.Game.EventRules)
local ProgressionRules = require(ReplicatedStorage.Shared.Game.ProgressionRules)
local IslandBuilder = require(script.Parent.Parent.World.IslandBuilder)
local EnvironmentController = require(script.Parent.Parent.World.EnvironmentController)
local TrainService = require(script.Parent.TrainService)

export type EventApi = {
	reset: () -> (),
	getState: () -> EventRules.State?,
	getPhase: () -> string,
	getHarvestCount: () -> number,
	harvestMultiplier: (string) -> number,
	onHarvest: (Player, string) -> (),
}

export type Runtime = {
	connections: { RBXScriptConnection },
	connection: RBXScriptConnection?,
}

local EventService: Lifecycle.System = {
	name = "EventService",
}

local REWARD_NAMES: { [string]: string } = {
	SporeRain = "Sève Cristalline",
	Sandstorm = "Cœur de Soleil",
	Aurora = "Éclat d'Aurore",
	GoldenIsland = "Éclat d'Étoile",
	Eruption = "Braise Vive",
}

local WARNING_TEXT: { [string]: string } = {
	SporeRain = "Alerte : une Pluie de spores approche dans 5 s.",
	Sandstorm = "Alerte : une Tempête de sable approche dans 5 s.",
	Aurora = "Alerte : une Aurore boréale approche dans 5 s.",
	GoldenIsland = "Alerte : une Île au trésor éphémère approche dans 5 s.",
	Eruption = "Alerte : une Éruption imminente approche dans 5 s.",
}

local ACTIVE_TEXT: { [string]: string } = {
	SporeRain = "Pluie de spores ! Rendement des Sporange ×2 pendant 60 s.",
	Sandstorm = "Tempête de sable ! Rendement des Éclat de Quartz ×2 pendant 75 s.",
	Aurora = "Aurore boréale ! Rendement des Éclat d'Aurore ×2 pendant 70 s.",
	GoldenIsland = "Île au trésor éphémère ! Rendement des Éther Léger ×2 pendant 90 s.",
	Eruption = "Éruption imminente ! Rendement des Braise Vive ×2 pendant 80 s.",
}

local FINISHED_TEXT: { [string]: string } = {
	SporeRain = "Pluie de spores terminée.",
	Sandstorm = "Tempête de sable terminée.",
	Aurora = "Aurore boréale terminée.",
	GoldenIsland = "Île au trésor éphémère terminée.",
	Eruption = "Éruption imminente terminée.",
}

EventService.init = function(context)
	local world = context.world :: IslandBuilder.World
	local guard = context.guard :: any
	local logger: any = context.logger.child("Event")
	local connections: { RBXScriptConnection } = {}
	local state: EventRules.State? = nil
	local harvestCount = 0
	local eventBiomeId = "Foret"

	local function broadcast(text: string, kind: string)
		for _, player in Players:GetPlayers() do
			guard:notify(player, { text = text, kind = kind })
		end
	end

	local function cargoCapacity(): number
		local train: any = context.train
		if train ~= nil and type(train.stats) == "table" and type(train.stats.cargoCapacity) == "number" then
			return train.stats.cargoCapacity
		end
		return 150
	end

	local function currentPhase(): string
		if state == nil then
			return "Idle"
		end
		return state.phase
	end

	local function currentConfig(): EventRules.Config
		local biomeId = if state ~= nil then eventBiomeId else (world.activeBiomeId or "Foret")
		return EventRules.forBiome(biomeId)
	end

	local function syncAttributes()
		local biomeId = if state ~= nil then eventBiomeId else (world.activeBiomeId or "Foret")
		local config = EventRules.forBiome(biomeId)
		local island = world.island
		local phase = currentPhase()
		local remaining = if state ~= nil and not state.finished then math.max(0, state.remaining) else 0
		island:SetAttribute("EventId", config.id)
		island:SetAttribute("EventName", config.name)
		island:SetAttribute("EventPhase", phase)
		island:SetAttribute("EventRemaining", remaining)
		island:SetAttribute("EventTriggerDelay", if state ~= nil then state.triggerDelay else 0)
		island:SetAttribute("EventMultiplier", if phase == "Active" then config.multiplier else 1)
		island:SetAttribute("EventHarvestCount", harvestCount)
		island:SetAttribute("EventRewardThreshold", config.rewardThreshold)
		island:SetAttribute("EventBiomeId", biomeId)
		EnvironmentController.apply(island, phase, biomeId)
	end

	local function mutateProfile(player: Player, mutate: (any) -> ())
		local runtime: any = context.trainRuntime
		if runtime ~= nil then
			runtime:updateProfile(TrainService.playerKey(player), mutate)
		end
	end

	local function convoyPlayers(): { Player }
		local boarding: any = context.boarding
		if boarding ~= nil then
			return boarding:getMembers()
		end
		return Players:GetPlayers()
	end

	local function grantReward()
		local config = currentConfig()
		local amount = EventRules.rewardAmount(harvestCount, config.id)
		local rewardName = REWARD_NAMES[config.id] or config.rewardResource
		local finishedText = FINISHED_TEXT[config.id] or (config.name .. " terminée.")
		if amount <= 0 then
			broadcast(finishedText, "info")
			return
		end
		local capacity = cargoCapacity()
		local recipients = convoyPlayers()
		local outcome: { [Player]: { added: number, lost: number } } = {}
		local progressions: { [Player]: any } = {}
		for _, player in recipients do
			local result = { added = 0, lost = 0 }
			local progression: any = nil
			mutateProfile(player, function(profile)
				local cargo = HarvestRules.addToCargo(profile, config.rewardResource, amount, capacity)
				result.added = cargo.added
				result.lost = cargo.lost
				progression = ProgressionRules.applyXp(profile, 60, "event")
			end)
			outcome[player] = result
			progressions[player] = progression
		end
		local quest: any = context.quest
		local progressionApi: any = context.progression
		local finishedLabel = string.gsub(finishedText, "%.$", "")
		for _, player in recipients do
			local result = outcome[player]
			if result ~= nil and result.added > 0 then
				guard:notify(player, {
					text = string.format("%s : +%d %s.", finishedLabel, result.added, rewardName),
					kind = "gain",
				})
			else
				guard:notify(player, {
					text = string.format("%s : soute pleine, récompense perdue.", finishedLabel),
					kind = "warn",
				})
			end
		end
		for _, player in recipients do
			if progressions[player] ~= nil and progressionApi ~= nil then
				progressionApi:announce(player, progressions[player])
			end
			if quest ~= nil then
				quest.onEventSuccess(player)
			end
		end
		logger.info("Island event reward granted", {
			eventId = config.id,
			harvestCount = harvestCount,
			amount = amount,
		})
	end

	local function handleTransition(phase: string)
		local config = currentConfig()
		syncAttributes()
		local audio: any = context.audio
		if phase == "Warning" then
			broadcast(WARNING_TEXT[config.id] or string.format("Alerte : %s approche dans 5 s.", config.name), "info")
			if audio ~= nil then
				audio:play("event_warning")
			end
			logger.info("Island event warning", { eventId = config.id })
		elseif phase == "Active" then
			broadcast(
				ACTIVE_TEXT[config.id]
					or string.format("%s ! Rendement ×2 pendant %d s.", config.name, config.activeSeconds),
				"gain"
			)
			if audio ~= nil then
				audio:play("event_active")
			end
			logger.info("Island event active", { eventId = config.id })
		elseif phase == "Ending" then
			if audio ~= nil then
				audio:play("event_ending")
			end
			grantReward()
			logger.info("Island event ending", { eventId = config.id, harvestCount = harvestCount })
		end
	end

	local function startExpedition(seed: number)
		eventBiomeId = world.activeBiomeId or "Foret"
		local config = EventRules.forBiome(eventBiomeId)
		state = EventRules.new(seed, eventBiomeId)
		harvestCount = 0
		syncAttributes()
		logger.info("Island event scheduled", {
			eventId = config.id,
			biome = eventBiomeId,
			seed = seed,
			delay = state.triggerDelay,
		})
	end

	local function finishExpedition()
		state = nil
		harvestCount = 0
		syncAttributes()
	end

	local function onHarvest(_player: Player, resourceId: string)
		if state == nil or state.phase ~= "Active" or type(resourceId) ~= "string" then
			return
		end
		harvestCount += 1
		world.island:SetAttribute("EventHarvestCount", harvestCount)
	end

	local function reset()
		finishExpedition()
	end

	local api: EventApi = {
		reset = reset,
		getState = function(): EventRules.State?
			return state
		end,
		getPhase = currentPhase,
		getHarvestCount = function(): number
			return harvestCount
		end,
		harvestMultiplier = function(resourceId: string): number
			return EventRules.harvestMultiplier(state, resourceId)
		end,
		onHarvest = onHarvest,
	}
	context.event = api
	context.eventConnections = connections
	context.eventStart = startExpedition
	context.eventHandleTransition = handleTransition
	syncAttributes()
	logger.info("Event system initialized", { events = #EventRules.EVENTS })
end

EventService.start = function(context)
	local logger: any = context.logger.child("Event")
	local world = context.world :: IslandBuilder.World
	local runtime: Runtime = {
		connections = context.eventConnections :: { RBXScriptConnection },
		connection = nil,
	}
	context.eventRuntime = runtime
	local startExpedition = context.eventStart :: (number) -> ()
	local handleTransition = context.eventHandleTransition :: (string) -> ()
	local tracking = false
	local backend = context.event :: any

	runtime.connection = RunService.Heartbeat:Connect(function(dt: number)
		local expedition: any = context.expedition
		local exploring = expedition ~= nil and expedition:getPhase() == "Exploring"
		local stepDt = math.min(math.max(dt, 0), 0.1)
		if exploring and not tracking then
			tracking = true
			local expeditionNumber = tonumber(context.expeditionCount) or 1
			startExpedition(expeditionNumber * 7919 + 17)
		elseif not exploring and tracking then
			tracking = false
			if backend ~= nil then
				backend.reset()
			end
		end
		if exploring and backend ~= nil then
			local state: EventRules.State? = backend.getState()
			if state ~= nil then
				local transition = EventRules.step(state, stepDt)
				if transition ~= nil then
					handleTransition(transition)
				end
				world.island:SetAttribute(
					"EventRemaining",
					if not state.finished then math.max(0, state.remaining) else 0
				)
			end
		end
	end)
	logger.info("Event system started")
end

EventService.stop = function(context)
	local runtime: Runtime? = context.eventRuntime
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
	context.eventRuntime = nil
	context.event = nil
	context.eventStart = nil
	context.eventHandleTransition = nil
	context.logger.child("Event").info("Event system stopped")
end

return EventService
