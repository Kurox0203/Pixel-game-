--!strict
-- BLOCK EXPRESS — pure daily quest selection (phase 6, GDD part 2 § 6.6).
-- 3 of the 8 daily quests are picked deterministically from the UTC day key, so every server
-- and every reconnection sees the same selection for a given day. No Roblox APIs.

local DailyQuestRules: any = {}

DailyQuestRules.DAY_SECONDS = 86400

function DailyQuestRules.dayKey(now: number): number
	local value = tonumber(now) or 0
	if value ~= value or value == math.huge or value == -math.huge then
		return 0
	end
	return math.floor(value / DailyQuestRules.DAY_SECONDS)
end

-- Deterministic hash in [0, 1) from a day number and a salt.
local function unit(dayNumber: number, salt: number): number
	local x = (math.floor(math.abs(dayNumber)) % 4294967296 + salt * 7919 + 1013904223) % 4294967296
	x = (x * 1664525 + 1013904223) % 4294967296
	x = (x + salt * 104729) % 4294967296
	x = (x * 1664525 + 1013904223) % 4294967296
	return x / 4294967296
end

-- Picks DAILY_COUNT (3) quest defs for the given UTC day key. Deterministic, unique and
-- returned in pool order so the screen order stays stable.
function DailyQuestRules.pickForDay(dayNumber: number, pool: { any }, count: number?): { any }
	local want = math.max(1, math.floor(tonumber(count) or 3))
	if type(pool) ~= "table" or #pool == 0 then
		return {}
	end
	want = math.min(want, #pool)
	local scored: { { index: number, score: number } } = {}
	for index in pool do
		table.insert(scored, { index = index, score = unit(dayNumber, index * 131 + 7) })
	end
	table.sort(scored, function(a: any, b: any): boolean
		if a.score ~= b.score then
			return a.score < b.score
		end
		return a.index < b.index
	end)
	local chosen: { number } = {}
	for i = 1, want do
		table.insert(chosen, scored[i].index)
	end
	table.sort(chosen)
	local out: { any } = {}
	for _, index in chosen do
		table.insert(out, pool[index])
	end
	return out
end

-- Ensures the daily entry table matches the current day and has one entry per selected def.
-- On a new day, progress and claims reset. Returns the selected defs.
function DailyQuestRules.normalize(daily: any, key: string, defs: { any }): { any }
	if type(daily) ~= "table" then
		return {}
	end
	if daily.dayKey ~= key then
		daily.dayKey = key
		daily.entries = {}
	end
	if type(daily.entries) ~= "table" then
		daily.entries = {}
	end
	for _, def in defs do
		local entry = daily.entries[def.id]
		if type(entry) ~= "table" then
			entry = { state = "active", progress = 0 }
			daily.entries[def.id] = entry
		end
		if entry.state ~= "complete" and entry.state ~= "claimed" then
			entry.state = "active"
		end
		local total = 0
		for _, objective in def.objectives or {} do
			total += math.max(0, math.floor(tonumber(objective.target) or 0))
		end
		local progress = math.max(0, math.min(total, math.floor(tonumber(entry.progress) or 0)))
		if entry.state == "complete" or entry.state == "claimed" then
			progress = total
		end
		entry.progress = progress
	end
	return defs
end

return table.freeze(DailyQuestRules)
