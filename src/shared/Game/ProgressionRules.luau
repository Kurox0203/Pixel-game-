--!strict
-- BLOCK EXPRESS — pure progression rules (phase 6, GDD part 2 § 6.5).
-- Player rank (1..30): XP needed to go from rank N to N+1 is 80 + 20 × N (100 at rank 1, 660 at
-- rank 29, 11 020 total). Each rank gives 5 Prismes; titles at ranks 5, 10, 20 and 30; one extra
-- decoration slot per wagon at ranks 10, 20 and 30. The rank never gates gameplay.
-- Total XP lives in profile.quests.xp (historical v0 location) and stays the single ledger.
-- No Roblox APIs.

export type RankInfo = {
	rank: number,
	xp: number,
	xpIntoRank: number,
	xpForNext: number,
	maxed: boolean,
	label: string,
}

export type XpSummary = {
	amount: number,
	source: string?,
	xp: number,
	oldRank: number,
	newRank: number,
	ranksGained: number,
	prismes: number,
	titles: { string },
	newTitles: { string },
}

local ProgressionRules: any = {}

ProgressionRules.MAX_RANK = 30
ProgressionRules.PRISMES_PER_RANK = 5
ProgressionRules.TITLES = table.freeze({
	[5] = "Chef de convoi",
	[10] = "Mécanicien éclair",
	[20] = "Gardien du convoi",
	[30] = "Mémoire du rail",
})
ProgressionRules.DECOR_SLOT_RANKS = table.freeze({ 10, 20, 30 })

local function finiteInt(value: any, fallback: number): number
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return math.max(0, math.floor(value))
end

function ProgressionRules.xpForNext(rank: number): number
	local safeRank = math.clamp(math.floor(tonumber(rank) or 1), 1, ProgressionRules.MAX_RANK)
	if safeRank >= ProgressionRules.MAX_RANK then
		return 0
	end
	return 80 + 20 * safeRank
end

function ProgressionRules.totalXpForRank(rank: number): number
	local target = math.clamp(math.floor(tonumber(rank) or 1), 1, ProgressionRules.MAX_RANK)
	local total = 0
	for current = 1, target - 1 do
		total += 80 + 20 * current
	end
	return total
end

function ProgressionRules.decorSlotsForRank(rank: number): number
	local safeRank = math.max(1, math.floor(tonumber(rank) or 1))
	local slots = 0
	for _, threshold in ProgressionRules.DECOR_SLOT_RANKS do
		if safeRank >= threshold then
			slots += 1
		end
	end
	return slots
end

function ProgressionRules.rankFromXp(totalXp: any): RankInfo
	local xp = finiteInt(totalXp, 0)
	local rank = 1
	local remaining = xp
	while rank < ProgressionRules.MAX_RANK do
		local needed = 80 + 20 * rank
		if remaining < needed then
			break
		end
		remaining -= needed
		rank += 1
	end
	local maxed = rank >= ProgressionRules.MAX_RANK
	return {
		rank = rank,
		xp = xp,
		xpIntoRank = remaining,
		xpForNext = if maxed then 0 else 80 + 20 * rank,
		maxed = maxed,
		label = string.format("Rang %d", rank),
	}
end

-- Ensures profile.progression and numeric XP exist without granting rank-up rewards.
function ProgressionRules.ensure(profile: any): any
	if type(profile) ~= "table" then
		return nil
	end
	if type(profile.quests) ~= "table" then
		profile.quests = { line = {}, side = {}, daily = { dayKey = "", entries = {} } }
	end
	profile.quests.xp = finiteInt(profile.quests.xp, 0)
	if type(profile.progression) ~= "table" then
		profile.progression = {}
	end
	local progression = profile.progression
	if type(progression.titles) ~= "table" then
		progression.titles = {}
	end
	local info = ProgressionRules.rankFromXp(profile.quests.xp)
	progression.rank = info.rank
	progression.decorSlots = ProgressionRules.decorSlotsForRank(info.rank)
	for threshold, title in ProgressionRules.TITLES do
		if info.rank >= threshold then
			progression.titles[title] = true
		end
	end
	return progression
end

function ProgressionRules.rankInfo(profile: any): RankInfo
	local xp = 0
	if type(profile) == "table" and type(profile.quests) == "table" then
		xp = profile.quests.xp
	end
	return ProgressionRules.rankFromXp(xp)
end

-- Adds XP to a profile in place and grants rank rewards crossed by this gain. Returns a summary
-- used by ProgressionService.announce for notifications.
function ProgressionRules.applyXp(profile: any, amount: number, source: string?): XpSummary
	local safeAmount = finiteInt(amount, 0)
	local progression = ProgressionRules.ensure(profile)
	local oldXp = profile.quests.xp
	local oldRank = ProgressionRules.rankFromXp(oldXp).rank
	local newXp = oldXp + safeAmount
	profile.quests.xp = newXp
	local newRank = ProgressionRules.rankFromXp(newXp).rank
	local ranksGained = newRank - oldRank
	local prismes = ranksGained * ProgressionRules.PRISMES_PER_RANK
	if prismes > 0 then
		if type(profile.cosmetics) ~= "table" then
			profile.cosmetics = { prismes = 0, owned = {}, title = "" }
		end
		profile.cosmetics.prismes = finiteInt(profile.cosmetics.prismes, 0) + prismes
	end
	local newTitles: { string } = {}
	for threshold = oldRank + 1, newRank do
		local title = ProgressionRules.TITLES[threshold]
		if title ~= nil and progression.titles[title] ~= true then
			progression.titles[title] = true
			table.insert(newTitles, title)
		end
	end
	progression.rank = newRank
	progression.decorSlots = ProgressionRules.decorSlotsForRank(newRank)
	local titles: { string } = {}
	for threshold = 5, ProgressionRules.MAX_RANK, 5 do
		local title = ProgressionRules.TITLES[threshold]
		if title ~= nil and progression.titles[title] == true then
			table.insert(titles, title)
		end
	end
	return {
		amount = safeAmount,
		source = source,
		xp = newXp,
		oldRank = oldRank,
		newRank = newRank,
		ranksGained = ranksGained,
		prismes = prismes,
		titles = titles,
		newTitles = newTitles,
	}
end

return table.freeze(ProgressionRules)
