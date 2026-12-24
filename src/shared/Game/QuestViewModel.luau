--!strict
-- BLOCK EXPRESS — pure view model for the Quests screen (phase 6): 3 tabs (Ligne,
-- Secondaires, Quotidiennes), line XP/rank header and pagination support. No Roblox APIs and no
-- requires. QuestService builds the payload; QuestScreen renders it with fromPayload.

export type QuestView = {
	id: string,
	order: number,
	name: string,
	description: string,
	state: string,
	stateLabel: string,
	progress: number,
	total: number,
	progressText: string,
	claimable: boolean,
	rewardText: string,
}

export type TabView = {
	id: string,
	label: string,
	quests: { QuestView },
	activeCount: number,
	claimableCount: number,
	hint: string,
	empty: boolean,
}

export type View = {
	xp: number,
	xpText: string,
	quests: { QuestView },
	activeCount: number,
	claimableCount: number,
	hint: string,
	empty: boolean,
	sideQuests: { QuestView },
	dailyQuests: { QuestView },
	tabs: { TabView },
	totalClaimableCount: number,
	rank: number,
	rankLabel: string,
	xpIntoRank: number,
	xpForNext: number,
	rankText: string,
	dailyDayKey: string,
}

local QuestViewModel: any = {}

export type Translate = (string, { [string]: any }?) -> string
export type Localize = (string) -> string

local function makeText(translate: Translate?)
	return function(key: string, vars: { [string]: any }?, fallback: string): string
		if type(translate) ~= "function" then
			return fallback
		end
		local ok, value = pcall(translate, key, vars)
		if ok and type(value) == "string" and value ~= key then
			return value
		end
		return fallback
	end
end

local STATE_LABELS: { [string]: string } = {
	locked = "Verrouillée",
	active = "En cours",
	complete = "À réclamer",
	claimed = "Réclamée",
}

local STATE_ORDER: { [string]: number } = {
	active = 1,
	complete = 2,
	locked = 3,
	claimed = 4,
}

local TAB_IDS = { "line", "side", "daily" }
local TAB_LABELS: { [string]: string } = {
	line = "Ligne",
	side = "Secondaires",
	daily = "Quotidiennes",
}
local TAB_EMPTY_HINTS: { [string]: string } = {
	side = "Aucune quête secondaire disponible.",
	daily = "Aucune quête quotidienne aujourd'hui.",
}

local function finiteNumber(value: any, fallback: number): number
	if type(value) ~= "number" then
		return fallback
	end
	if value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return value
end

function QuestViewModel.stateLabel(state: string?, translate: Translate?): string
	local text = makeText(translate)
	local codes = { locked = "locked", active = "active", complete = "complete", claimed = "claimed" }
	local key: string = if type(state) == "string" and codes[state] ~= nil then codes[state] else "locked"
	local fallback = if type(state) == "string" and STATE_LABELS[state] ~= nil
		then STATE_LABELS[state]
		else STATE_LABELS.locked
	return text("legacy.quests.state." .. key, nil, fallback)
end

function QuestViewModel.progressText(progress: number, total: number): string
	local safeTotal = if type(total) == "number" and total > 0 then math.floor(total) else 0
	local safeProgress = if type(progress) == "number" and progress > 0 then math.floor(progress) else 0
	safeProgress = math.max(0, math.min(safeTotal, safeProgress))
	return string.format("%d/%d", safeProgress, safeTotal)
end

-- Builds the network payload from the player's quest line and definitions. rewardFormatter is
-- QuestService.rewardText (returns a short human summary such as "+50 XP, Appât de Sylve ×3").
function QuestViewModel.buildPayload(line: any, defs: { any }, xp: number, rewardFormatter: ((any) -> string)?): any
	local quests: { any } = {}
	for index, def in defs do
		local entry: any = if type(line) == "table" then line[def.id] else nil
		local state = if type(entry) == "table" and type(entry.state) == "string" then entry.state else "locked"
		local total = 0
		for _, objective in def.objectives or {} do
			total += math.max(0, math.floor(finiteNumber(objective.target, 0)))
		end
		local progress = if type(entry) == "table" then math.floor(finiteNumber(entry.progress, 0)) else 0
		if state == "complete" or state == "claimed" then
			progress = total
		end
		progress = math.max(0, math.min(total, progress))
		local rewardText = ""
		local formatter: any = rewardFormatter
		if type(formatter) == "function" then
			local ok, text = pcall(formatter, def.reward)
			if ok and type(text) == "string" then
				rewardText = text
			end
		end
		table.insert(quests, {
			id = def.id,
			order = finiteNumber(def.order, index),
			name = tostring(def.name or def.id),
			description = tostring(def.description or ""),
			state = state,
			progress = progress,
			total = total,
			rewardText = rewardText,
		})
	end
	table.sort(quests, function(a: any, b: any): boolean
		local orderA = finiteNumber(a.order, 0)
		local orderB = finiteNumber(b.order, 0)
		if orderA ~= orderB then
			return orderA < orderB
		end
		return tostring(a.id) < tostring(b.id)
	end)
	return {
		xp = math.max(0, math.floor(finiteNumber(xp, 0))),
		quests = quests,
	}
end

local function parseQuests(
	source: any,
	text: (string, { [string]: any }?, string) -> string,
	localize: Localize?
): ({ QuestView }, number, number)
	local sourceQuests: { any } = {}
	if type(source) == "table" then
		for _, entry in source do
			if type(entry) == "table" and type(entry.id) == "string" then
				table.insert(sourceQuests, entry)
			end
		end
	end
	table.sort(sourceQuests, function(a: any, b: any): boolean
		local orderA = finiteNumber(a.order, 0)
		local orderB = finiteNumber(b.order, 0)
		if orderA ~= orderB then
			return orderA < orderB
		end
		return tostring(a.id) < tostring(b.id)
	end)
	local quests: { QuestView } = {}
	local activeCount = 0
	local claimableCount = 0
	for index, entry in sourceQuests do
		local state = if type(entry.state) == "string" and STATE_LABELS[entry.state] ~= nil
			then entry.state
			else "locked"
		local total = math.max(0, math.floor(finiteNumber(entry.total, 0)))
		local progress = math.max(0, math.min(total, math.floor(finiteNumber(entry.progress, 0))))
		if state == "complete" or state == "claimed" then
			progress = total
		end
		if state == "active" then
			activeCount += 1
		elseif state == "complete" then
			claimableCount += 1
		end
		local baseName = if type(entry.name) == "string" and entry.name ~= "" then entry.name else entry.id
		local baseDesc = if type(entry.description) == "string" then entry.description else ""
		local rewardText = if type(entry.rewardText) == "string" then entry.rewardText else ""
		local localizeFn: any = localize
		if type(localizeFn) == "function" and rewardText ~= "" then
			local ok, localized = pcall(localizeFn, rewardText)
			if ok and type(localized) == "string" then
				rewardText = localized
			end
		end
		table.insert(quests, {
			id = entry.id,
			order = finiteNumber(entry.order, index),
			name = text("questDef." .. entry.id .. ".name", nil, baseName),
			description = text("questDef." .. entry.id .. ".desc", nil, baseDesc),
			state = state,
			stateLabel = QuestViewModel.stateLabel(state, function(key, vars)
				return text(key, vars, key)
			end),
			progress = progress,
			total = total,
			progressText = QuestViewModel.progressText(progress, total),
			claimable = state == "complete",
			rewardText = rewardText,
		})
	end
	return quests, activeCount, claimableCount
end

local function hintFor(
	tabId: string,
	count: number,
	activeCount: number,
	claimableCount: number,
	text: (string, { [string]: any }?, string) -> string
): string
	if count == 0 then
		return text("legacy.quests.empty." .. tabId, nil, TAB_EMPTY_HINTS[tabId] or "Aucune quête disponible.")
	elseif claimableCount > 0 then
		return text("legacy.quests.hint.claim", nil, "Réclamez vos quêtes terminées.")
	elseif activeCount > 0 then
		return text("legacy.quests.hint.active", nil, "Continuez la quête en cours.")
	end
	return text("legacy.quests.hint.done", nil, "Toutes les quêtes sont réclamées.")
end

-- Sanitises a payload (server or fake) into the render model used by QuestScreen.
function QuestViewModel.fromPayload(payload: any, translate: Translate?, localize: Localize?): View
	local text = makeText(translate)
	local lineQuests, lineActive, lineClaimable =
		parseQuests(if type(payload) == "table" then payload.quests else nil, text, localize)
	local sideSource = if type(payload) == "table" then payload.side else nil
	local dailySource = if type(payload) == "table" then payload.daily else nil
	local sideQuests, sideActive, sideClaimable = parseQuests(sideSource, text, localize)
	local dailyQuests, dailyActive, dailyClaimable = parseQuests(dailySource, text, localize)

	local lists: { [string]: { QuestView } } = { line = lineQuests, side = sideQuests, daily = dailyQuests }
	local actives: { [string]: number } = { line = lineActive, side = sideActive, daily = dailyActive }
	local claimables: { [string]: number } = { line = lineClaimable, side = sideClaimable, daily = dailyClaimable }
	local tabs: { TabView } = {}
	for _, tabId in TAB_IDS do
		local quests = lists[tabId]
		local active = actives[tabId]
		local claimable = claimables[tabId]
		table.insert(tabs, {
			id = tabId,
			label = text("legacy.quests.tab." .. tabId, nil, TAB_LABELS[tabId]),
			quests = quests,
			activeCount = active,
			claimableCount = claimable,
			hint = hintFor(tabId, #quests, active, claimable, text),
			empty = #quests == 0,
		})
	end

	local xp = math.max(0, math.floor(finiteNumber(payload and payload.xp, 0)))
	local rank = math.clamp(math.floor(finiteNumber(payload and payload.rank, 1)), 1, 30)
	local maxed = rank >= 30
	local xpForNext = if maxed then 0 else math.max(0, math.floor(finiteNumber(payload and payload.xpForNext, 0)))
	local xpIntoRank = math.max(0, math.floor(finiteNumber(payload and payload.xpIntoRank, 0)))
	local rankLabel = text("legacy.quests.rank", { rank = rank }, string.format("Rang %d", rank))
	local rankText = if maxed
		then text("legacy.quests.rankMax", { label = rankLabel }, string.format("%s · rang max", rankLabel))
		else text(
			"legacy.quests.rankProgress",
			{ label = rankLabel, current = xpIntoRank, total = if xpForNext > 0 then xpForNext else 1 },
			string.format("%s · %d/%d XP", rankLabel, xpIntoRank, if xpForNext > 0 then xpForNext else 1)
		)

	return {
		xp = xp,
		xpText = string.format("%d XP", xp),
		quests = lineQuests,
		activeCount = lineActive,
		claimableCount = lineClaimable,
		hint = hintFor("line", #lineQuests, lineActive, lineClaimable, text),
		empty = #lineQuests == 0,
		sideQuests = sideQuests,
		dailyQuests = dailyQuests,
		tabs = tabs,
		totalClaimableCount = lineClaimable + sideClaimable + dailyClaimable,
		rank = rank,
		rankLabel = rankLabel,
		xpIntoRank = xpIntoRank,
		xpForNext = xpForNext,
		rankText = rankText,
		dailyDayKey = if type(payload) == "table" and type(payload.dailyDayKey) == "string"
			then payload.dailyDayKey
			else "",
	}
end

function QuestViewModel.sortKey(state: string): number
	return STATE_ORDER[state] or 99
end

return table.freeze(QuestViewModel)
