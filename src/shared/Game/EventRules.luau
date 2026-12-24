--!strict
-- BLOCK EXPRESS — pure event rules for the five biomes (GDD part 1 § 3).
-- Deterministic state machine: Idle -> Warning (5 s) -> Active (biome duration) -> Ending (3 s)
-- -> Idle. The trigger delay is 90-150 s after arrival, derived from the expedition seed.
-- During Active, one resource yields ×2 and cooperative harvests give a bonus resource to every
-- player at the end. Forêt keeps its original Pluie de spores values and messages. No Roblox API.

export type Phase = "Idle" | "Warning" | "Active" | "Ending"

export type Config = {
	id: string,
	biomeId: string,
	name: string,
	shortName: string,
	warningSeconds: number,
	activeSeconds: number,
	endingSeconds: number,
	minDelaySeconds: number,
	maxDelaySeconds: number,
	multiplier: number,
	multiplierResource: string,
	rewardThreshold: number,
	rewardResource: string,
	rewardAmount: number,
}

export type State = {
	eventId: string,
	phase: Phase,
	remaining: number,
	triggerDelay: number,
	elapsed: number,
	finished: boolean,
}

local SPORE_RAIN: Config = {
	id = "SporeRain",
	biomeId = "Foret",
	name = "Pluie de spores",
	shortName = "Pluie de spores",
	warningSeconds = 5,
	activeSeconds = 60,
	endingSeconds = 3,
	minDelaySeconds = 90,
	maxDelaySeconds = 150,
	multiplier = 2,
	multiplierResource = "Sporange",
	rewardThreshold = 5,
	rewardResource = "SeveCristalline",
	rewardAmount = 1,
}

local SANDSTORM: Config = {
	id = "Sandstorm",
	biomeId = "Desert",
	name = "Tempête de sable",
	shortName = "Tempête de sable",
	warningSeconds = 5,
	activeSeconds = 75,
	endingSeconds = 3,
	minDelaySeconds = 90,
	maxDelaySeconds = 150,
	multiplier = 2,
	multiplierResource = "EclatDeQuartz",
	rewardThreshold = 5,
	rewardResource = "CoeurDeSoleil",
	rewardAmount = 1,
}

local AURORA: Config = {
	id = "Aurora",
	biomeId = "RoyaumeGlace",
	name = "Aurore boréale",
	shortName = "Aurore boréale",
	warningSeconds = 5,
	activeSeconds = 70,
	endingSeconds = 3,
	minDelaySeconds = 90,
	maxDelaySeconds = 150,
	multiplier = 2,
	multiplierResource = "EclatDAurore",
	rewardThreshold = 5,
	rewardResource = "EclatDAurore",
	rewardAmount = 1,
}

local GOLDEN_ISLAND: Config = {
	id = "GoldenIsland",
	biomeId = "IlesCelestes",
	name = "Île au trésor éphémère",
	shortName = "Île au trésor",
	warningSeconds = 5,
	activeSeconds = 90,
	endingSeconds = 3,
	minDelaySeconds = 90,
	maxDelaySeconds = 150,
	multiplier = 2,
	multiplierResource = "EtherLeger",
	rewardThreshold = 5,
	rewardResource = "EclatDEtoile",
	rewardAmount = 1,
}

local ERUPTION: Config = {
	id = "Eruption",
	biomeId = "MondeVolcanique",
	name = "Éruption imminente",
	shortName = "Éruption",
	warningSeconds = 5,
	activeSeconds = 80,
	endingSeconds = 3,
	minDelaySeconds = 90,
	maxDelaySeconds = 150,
	multiplier = 2,
	multiplierResource = "BraiseVive",
	rewardThreshold = 5,
	rewardResource = "BraiseVive",
	rewardAmount = 2,
}

local EVENTS: { [string]: Config } = {
	SporeRain = SPORE_RAIN,
	Sandstorm = SANDSTORM,
	Aurora = AURORA,
	GoldenIsland = GOLDEN_ISLAND,
	Eruption = ERUPTION,
}

local BY_BIOME: { [string]: string } = {
	Foret = "SporeRain",
	Desert = "Sandstorm",
	RoyaumeGlace = "Aurora",
	IlesCelestes = "GoldenIsland",
	MondeVolcanique = "Eruption",
}

local EventRules: any = {}

EventRules.SPORE_RAIN = SPORE_RAIN
EventRules.SANDSTORM = SANDSTORM
EventRules.AURORA = AURORA
EventRules.GOLDEN_ISLAND = GOLDEN_ISLAND
EventRules.ERUPTION = ERUPTION
EventRules.EVENTS = EVENTS
EventRules.BY_BIOME = BY_BIOME

function EventRules.forBiome(biomeId: string?): Config
	local eventId = if type(biomeId) == "string" then BY_BIOME[biomeId] else nil
	return EVENTS[eventId or ""] or SPORE_RAIN
end

function EventRules.get(eventId: string?): Config
	if type(eventId) ~= "string" then
		return SPORE_RAIN
	end
	return EVENTS[eventId] or SPORE_RAIN
end

local function finiteNumber(value: any): number
	local numberValue = tonumber(value) or 0
	if numberValue ~= numberValue or numberValue == math.huge or numberValue == -math.huge then
		return 0
	end
	return numberValue
end

function EventRules.triggerDelay(seed: number, biomeId: string?): number
	local config = EventRules.forBiome(biomeId)
	if seed ~= seed or seed == math.huge or seed == -math.huge then
		seed = 0
	end
	local normalized = math.abs(math.floor(finiteNumber(seed)))
	local span = config.maxDelaySeconds - config.minDelaySeconds + 1
	local delay = config.minDelaySeconds + (normalized % span)
	if delay ~= delay then
		return config.minDelaySeconds
	end
	return delay
end

function EventRules.new(seed: number, biomeId: string?): State
	local config = EventRules.forBiome(biomeId)
	local delay = EventRules.triggerDelay(seed, biomeId)
	return {
		eventId = config.id,
		phase = "Idle",
		remaining = delay,
		triggerDelay = delay,
		elapsed = 0,
		finished = false,
	}
end

-- Advances the state machine by dt seconds. Returns the phase reached by a transition (the
-- last one when a single call crosses several phases), or nil when no transition happened.
function EventRules.step(state: State, dt: number): Phase?
	local config = EventRules.get(state.eventId)
	local remainingDt = math.max(tonumber(dt) or 0, 0)
	local transition: Phase? = nil
	local guard = 0
	while remainingDt > 0 and guard < 8 do
		guard += 1
		if state.phase == "Idle" then
			if state.finished then
				break
			end
			if remainingDt < state.remaining then
				state.remaining -= remainingDt
				state.elapsed += remainingDt
				remainingDt = 0
			else
				remainingDt -= state.remaining
				state.elapsed += state.remaining
				state.phase = "Warning"
				state.remaining = config.warningSeconds
				transition = "Warning"
			end
		elseif state.phase == "Warning" then
			if remainingDt < state.remaining then
				state.remaining -= remainingDt
				state.elapsed += remainingDt
				remainingDt = 0
			else
				remainingDt -= state.remaining
				state.elapsed += state.remaining
				state.phase = "Active"
				state.remaining = config.activeSeconds
				transition = "Active"
			end
		elseif state.phase == "Active" then
			if remainingDt < state.remaining then
				state.remaining -= remainingDt
				state.elapsed += remainingDt
				remainingDt = 0
			else
				remainingDt -= state.remaining
				state.elapsed += state.remaining
				state.phase = "Ending"
				state.remaining = config.endingSeconds
				transition = "Ending"
			end
		else
			if remainingDt < state.remaining then
				state.remaining -= remainingDt
				state.elapsed += remainingDt
				remainingDt = 0
			else
				remainingDt -= state.remaining
				state.elapsed += state.remaining
				state.phase = "Idle"
				state.remaining = 0
				state.finished = true
				transition = "Idle"
			end
		end
	end
	return transition
end

function EventRules.harvestMultiplier(state: State?, resourceId: string): number
	if state == nil or state.phase ~= "Active" then
		return 1
	end
	local config = EventRules.get(state.eventId)
	if resourceId == config.multiplierResource then
		return config.multiplier
	end
	return 1
end

function EventRules.rewardAmount(harvestCount: number, eventOrBiomeId: string?): number
	local config: Config
	if eventOrBiomeId ~= nil and EVENTS[eventOrBiomeId] ~= nil then
		config = EVENTS[eventOrBiomeId]
	elseif eventOrBiomeId ~= nil and BY_BIOME[eventOrBiomeId] ~= nil then
		config = EventRules.forBiome(eventOrBiomeId)
	else
		config = SPORE_RAIN
	end
	if (tonumber(harvestCount) or 0) >= config.rewardThreshold then
		return config.rewardAmount
	end
	return 0
end

return table.freeze(EventRules)
