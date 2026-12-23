--!strict
-- BLOCK EXPRESS — pure event rules (phase 3, Forêt: Pluie de spores).
-- Deterministic state machine: Idle -> Warning (5 s) -> Active (60 s) -> Ending (3 s) -> Idle.
-- The trigger delay is 90-150 s after arrival, derived from the expedition seed so tests are
-- deterministic. During Active, Sporange yield is doubled and 5 harvests (cooperative) give
-- 1 Sève Cristalline to every player at the end. No Roblox API.

export type Phase = "Idle" | "Warning" | "Active" | "Ending"

export type Config = {
	id: string,
	name: string,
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
	name = "Pluie de spores",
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

local EventRules = {}

EventRules.SPORE_RAIN = SPORE_RAIN

local function finiteNumber(value: any): number
	local numberValue = tonumber(value) or 0
	if numberValue ~= numberValue or numberValue == math.huge or numberValue == -math.huge then
		return 0
	end
	return numberValue
end

function EventRules.triggerDelay(seed: number): number
	if seed ~= seed or seed == math.huge or seed == -math.huge then
		seed = 0
	end
	local normalized = math.abs(math.floor(finiteNumber(seed)))
	local span = SPORE_RAIN.maxDelaySeconds - SPORE_RAIN.minDelaySeconds + 1
	local delay = SPORE_RAIN.minDelaySeconds + (normalized % span)
	if delay ~= delay then
		return SPORE_RAIN.minDelaySeconds
	end
	return delay
end

function EventRules.new(seed: number): State
	local delay = EventRules.triggerDelay(seed)
	return {
		eventId = SPORE_RAIN.id,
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
				state.remaining = SPORE_RAIN.warningSeconds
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
				state.remaining = SPORE_RAIN.activeSeconds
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
				state.remaining = SPORE_RAIN.endingSeconds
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
	if resourceId == SPORE_RAIN.multiplierResource then
		return SPORE_RAIN.multiplier
	end
	return 1
end

function EventRules.rewardAmount(harvestCount: number): number
	if (tonumber(harvestCount) or 0) >= SPORE_RAIN.rewardThreshold then
		return SPORE_RAIN.rewardAmount
	end
	return 0
end

return table.freeze(EventRules)
