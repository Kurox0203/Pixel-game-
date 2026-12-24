--!strict
-- BLOCK EXPRESS — pure quest rules (phase 3, Forêt line quests 1 to 5).
-- State per quest: locked -> active -> complete -> claimed. Quests unlock in order when the
-- previous quest is claimed. Progress is updated by typed server events:
--   { kind = "board" }
--   { kind = "harvest", resourceId, amount }
--   { kind = "tame" }
--   { kind = "chest", chestId }
--   { kind = "secret", biomeId }
--   { kind = "expedition" }
-- v0 supports one objective per quest (progress is a single counter capped at the objective total).
-- Claiming is idempotent: a claimed quest never gives its reward twice.

export type QuestState = "locked" | "active" | "complete" | "claimed"

export type Entry = {
	state: QuestState,
	progress: number,
}

export type Line = { [string]: Entry }

export type QuestEvent = {
	kind: string,
	resourceId: string?,
	chestId: string?,
	biomeId: string?,
	wagonId: string?,
	recipeId: string?,
	amount: number?,
}

export type EventResult = {
	questId: string,
	name: string,
	from: number,
	to: number,
	completedNow: boolean,
}

export type ClaimResult = {
	ok: boolean,
	reason: string?,
	questId: string?,
	name: string?,
	reward: any?,
	nextUnlocked: any?,
}

local QuestRules: any = {}

local STATES: { [string]: boolean } = { locked = true, active = true, complete = true, claimed = true }
QuestRules.STATES = STATES

function QuestRules.objectiveTotal(def: any): number
	local total = 0
	for _, objective in def.objectives do
		total += math.max(0, math.floor(tonumber(objective.target) or 0))
	end
	return total
end

local function findDef(defs: { any }, questId: string): (any?, number?)
	for index, def in defs do
		if def.id == questId then
			return def, index
		end
	end
	return nil, nil
end

-- Fills missing entries, clamps progress, repairs states and activates the first quest when no
-- quest has started yet. Mutates and returns the line table.
function QuestRules.normalize(line: Line, defs: { any }): Line
	for _, def in defs do
		local total = QuestRules.objectiveTotal(def)
		local entry: any = line[def.id]
		if type(entry) ~= "table" then
			entry = { state = "locked", progress = 0 }
			line[def.id] = entry
		end
		if STATES[entry.state] ~= true then
			entry.state = "locked"
		end
		local progress = tonumber(entry.progress) or 0
		if progress ~= progress then
			progress = 0
		end
		progress = math.max(0, math.min(total, math.floor(progress)))
		if entry.state == "complete" and progress < total then
			progress = total
		end
		entry.progress = progress
	end

	local started = false
	for _, def in defs do
		if line[def.id].state ~= "locked" then
			started = true
			break
		end
	end
	if not started and #defs > 0 then
		line[defs[1].id].state = "active"
		line[defs[1].id].progress = 0
	end

	-- Repair sequential unlocks (previous quest claimed, next quest still locked).
	for index = 2, #defs do
		local previous = line[defs[index - 1].id]
		local current = line[defs[index].id]
		if current.state == "locked" and previous.state == "claimed" then
			current.state = "active"
			current.progress = 0
		end
	end
	return line
end

-- Normalises independent quests (side quests, daily quests): every quest is active unless it is
-- already complete or claimed. Mutates and returns the table.
function QuestRules.normalizeIndependent(line: Line, defs: { any }): Line
	for _, def in defs do
		local total = QuestRules.objectiveTotal(def)
		local entry: any = line[def.id]
		if type(entry) ~= "table" then
			entry = { state = "active", progress = 0 }
			line[def.id] = entry
		end
		if entry.state ~= "complete" and entry.state ~= "claimed" then
			entry.state = "active"
		end
		local progress = tonumber(entry.progress) or 0
		if progress ~= progress then
			progress = 0
		end
		progress = math.max(0, math.min(total, math.floor(progress)))
		if entry.state == "complete" or entry.state == "claimed" then
			progress = total
		end
		entry.progress = progress
	end
	return line
end

function QuestRules.getState(line: Line, questId: string): QuestState?
	local entry = line[questId]
	if type(entry) ~= "table" then
		return nil
	end
	return entry.state
end

function QuestRules.getProgress(line: Line, questId: string): number
	local entry = line[questId]
	if type(entry) ~= "table" then
		return 0
	end
	return tonumber(entry.progress) or 0
end

function QuestRules.claimable(line: Line, defs: { any }): { string }
	local result: { string } = {}
	for _, def in defs do
		local entry = line[def.id]
		if type(entry) == "table" and entry.state == "complete" then
			table.insert(result, def.id)
		end
	end
	return result
end

local function matches(objective: any, event: QuestEvent): boolean
	if objective.kind ~= event.kind then
		return false
	end
	if objective.resourceId ~= nil and objective.resourceId ~= event.resourceId then
		return false
	end
	if objective.chestId ~= nil and objective.chestId ~= event.chestId then
		return false
	end
	if objective.biomeId ~= nil and objective.biomeId ~= event.biomeId then
		return false
	end
	if objective.wagonId ~= nil and objective.wagonId ~= event.wagonId then
		return false
	end
	if objective.recipeId ~= nil and objective.recipeId ~= event.recipeId then
		return false
	end
	return true
end

-- Applies one server event to every active quest. Returns the list of progressed quests.
function QuestRules.applyEvent(line: Line, defs: { any }, event: QuestEvent): { EventResult }
	local results: { EventResult } = {}
	if type(event) ~= "table" or type(event.kind) ~= "string" then
		return results
	end
	local rawAmount = tonumber(event.amount) or 1
	local amount = math.max(0, math.floor(rawAmount))
	if amount <= 0 then
		return results
	end
	for _, def in defs do
		local entry = line[def.id]
		if type(entry) == "table" and entry.state == "active" then
			local total = QuestRules.objectiveTotal(def)
			local matched = false
			for _, objective in def.objectives do
				if matches(objective, event) then
					matched = true
					break
				end
			end
			if matched and total > 0 then
				local from = math.max(0, math.min(total, math.floor(tonumber(entry.progress) or 0)))
				local progressTo = math.min(total, from + amount)
				if progressTo > from then
					entry.progress = progressTo
					local completedNow = progressTo >= total
					if completedNow then
						entry.state = "complete"
					end
					table.insert(results, {
						questId = def.id,
						name = def.name,
						from = from,
						to = progressTo,
						completedNow = completedNow,
					})
				end
			end
		end
	end
	return results
end

-- Claims a completed quest. Returns ok=false with a reason when the claim is invalid or already
-- done; claiming never mutates a claimed quest. On success, the next locked quest becomes active.
function QuestRules.claim(line: Line, defs: { any }, questId: string): ClaimResult
	local def, index = findDef(defs, questId)
	if def == nil or index == nil then
		return { ok = false, reason = "unknown" }
	end
	local entry = line[def.id]
	if type(entry) ~= "table" or entry.state == "locked" then
		return { ok = false, reason = "locked" }
	end
	if entry.state == "claimed" then
		return { ok = false, reason = "already_claimed" }
	end
	if entry.state ~= "complete" then
		return { ok = false, reason = "not_complete" }
	end
	local total = QuestRules.objectiveTotal(def)
	if total > 0 then
		entry.progress = total
	end
	entry.state = "claimed"

	local nextUnlocked: any? = nil
	local nextDef = defs[index + 1]
	if nextDef ~= nil then
		local nextEntry = line[nextDef.id]
		if nextEntry ~= nil and nextEntry.state == "locked" then
			nextEntry.state = "active"
			nextEntry.progress = 0
			nextUnlocked = nextDef
		end
	end
	return {
		ok = true,
		questId = def.id,
		name = def.name,
		reward = def.reward,
		nextUnlocked = nextUnlocked,
	}
end

return table.freeze(QuestRules)
