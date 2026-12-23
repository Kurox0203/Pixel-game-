--!strict
-- BLOCK EXPRESS — pure view model for the Quests screen (phase 6 écran Quêtes, Forêt line).
-- No Roblox APIs and no requires. QuestService builds the payload with buildPayload; the client
-- renders it with fromPayload. The server stays authoritative: the screen only shows states and
-- sends claim requests, then re-renders the payload pushed by QuestSync.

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

export type View = {
	xp: number,
	xpText: string,
	quests: { QuestView },
	activeCount: number,
	claimableCount: number,
	hint: string,
	empty: boolean,
}

local QuestViewModel: any = {}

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

local function finiteNumber(value: any, fallback: number): number
	if type(value) ~= "number" then
		return fallback
	end
	if value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return value
end

function QuestViewModel.stateLabel(state: string?): string
	if type(state) == "string" and STATE_LABELS[state] ~= nil then
		return STATE_LABELS[state]
	end
	return STATE_LABELS.locked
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
		if type(rewardFormatter) == "function" then
			local ok, text = pcall(rewardFormatter, def.reward)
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

-- Sanitises a payload (server or fake) into the render model used by QuestScreen.
function QuestViewModel.fromPayload(payload: any): View
	local sourceQuests: { any } = {}
	if type(payload) == "table" and type(payload.quests) == "table" then
		for _, entry in payload.quests do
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
		table.insert(quests, {
			id = entry.id,
			order = finiteNumber(entry.order, index),
			name = if type(entry.name) == "string" and entry.name ~= "" then entry.name else entry.id,
			description = if type(entry.description) == "string" then entry.description else "",
			state = state,
			stateLabel = QuestViewModel.stateLabel(state),
			progress = progress,
			total = total,
			progressText = QuestViewModel.progressText(progress, total),
			claimable = state == "complete",
			rewardText = if type(entry.rewardText) == "string" then entry.rewardText else "",
		})
	end

	local xp = math.max(0, math.floor(finiteNumber(payload and payload.xp, 0)))
	local hint = "Toutes les quêtes sont réclamées."
	if #quests == 0 then
		hint = "Aucune quête disponible."
	elseif claimableCount > 0 then
		hint = "Réclamez vos quêtes terminées."
	elseif activeCount > 0 then
		hint = "Continuez la quête en cours."
	end
	return {
		xp = xp,
		xpText = string.format("%d XP", xp),
		quests = quests,
		activeCount = activeCount,
		claimableCount = claimableCount,
		hint = hint,
		empty = #quests == 0,
	}
end

function QuestViewModel.sortKey(state: string): number
	return STATE_ORDER[state] or 99
end

return table.freeze(QuestViewModel)
