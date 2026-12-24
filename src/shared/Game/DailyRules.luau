--!strict
-- BLOCK EXPRESS — pure daily login rewards (phase 6, GDD part 2 § 6.9).
-- 7-day cycle, cosmetics/consumables only (never power):
--   D1 10 Prismes + 5 Appâts de Sylve   D2 15 Prismes
--   D3 2 Graines (unlocked biome) + 3 Appâts de Sylve
--   D4 20 Prismes + 1 Appât Royal       D5 15 Prismes + 10 Fibre de Mousse, 10 Bois de Sylve
--   D6 25 Prismes + 3 Appâts Royaux     D7 40 Prismes + Casquette de chef de gare
-- UTC day keys; a claim after 36 h resets the streak to 1. Claims are idempotent per day.
-- The clock is passed as `now` (os.time on Roblox, injectable in tests). No Roblox APIs.

export type DailyClaimResult = {
	ok: boolean,
	reason: string?,
	day: number?,
	streak: number?,
	text: string?,
	granted: { [string]: number }?,
	seeds: { [string]: number }?,
	cosmetic: string?,
	reset: boolean?,
}

local REWARDS: { any } = {
	{
		day = 1,
		label = "10 Prismes + 5 Appâts de Sylve",
		prismes = 10,
		baits = { AppatDeSylve = 5 },
	},
	{
		day = 2,
		label = "15 Prismes",
		prismes = 15,
	},
	{
		day = 3,
		label = "2 Graines + 3 Appâts de Sylve",
		seeds = 2,
		baits = { AppatDeSylve = 3 },
	},
	{
		day = 4,
		label = "20 Prismes + 1 Appât Royal",
		prismes = 20,
		baits = { AppatRoyalDeSylve = 1 },
	},
	{
		day = 5,
		label = "15 Prismes + 10 Fibre de Mousse, 10 Bois de Sylve",
		prismes = 15,
		resources = { FibreDeMousse = 10, BoisDeSylve = 10 },
	},
	{
		day = 6,
		label = "25 Prismes + 3 Appâts Royaux",
		prismes = 25,
		baits = { AppatRoyalDeSylve = 3 },
	},
	{
		day = 7,
		label = "40 Prismes + Casquette de chef de gare",
		prismes = 40,
		cosmetic = { id = "CasquetteDeChefDeGare", name = "Casquette de chef de gare" },
	},
}

local SEED_BY_BIOME: { { biome: string, seed: string } } = {
	{ biome = "Foret", seed = "GraineDeSylve" },
	{ biome = "Desert", seed = "GraineDAmbre" },
	{ biome = "RoyaumeGlace", seed = "GraineDeGivre" },
	{ biome = "IlesCelestes", seed = "GraineDEther" },
	{ biome = "MondeVolcanique", seed = "GraineDeBraise" },
}

local DailyRules: any = {}

DailyRules.REWARDS = REWARDS
DailyRules.CYCLE_DAYS = 7
DailyRules.GRACE_SECONDS = 36 * 3600
DailyRules.DAY_SECONDS = 86400
DailyRules.COSMETIC_HAT = "CasquetteDeChefDeGare"

local REASON_TEXT: { [string]: string } = {
	already_claimed = "Récompense du jour déjà réclamée.",
	invalid_clock = "Horloge indisponible.",
}
DailyRules.REASON_TEXT = table.freeze(REASON_TEXT)

function DailyRules.dayKey(now: number): number
	local value = tonumber(now) or 0
	if value ~= value or value == math.huge or value == -math.huge then
		return 0
	end
	return math.floor(value / DailyRules.DAY_SECONDS)
end

function DailyRules.rewardLabel(day: number): string
	local index = ((math.floor(tonumber(day) or 1) - 1) % DailyRules.CYCLE_DAYS) + 1
	local reward = REWARDS[index]
	return reward.label
end

-- Picks the seed granted on day 3 among unlocked biomes (Foret is always unlocked).
function DailyRules.seedForDay(profile: any, dayKey: number): string
	local pool: { string } = {}
	local biomes = if type(profile) == "table"
			and type(profile.unlocks) == "table"
			and type(profile.unlocks.biomes) == "table"
		then profile.unlocks.biomes
		else {}
	for _, entry in SEED_BY_BIOME do
		if entry.biome == "Foret" or biomes[entry.biome] == true then
			table.insert(pool, entry.seed)
		end
	end
	if #pool == 0 then
		return "GraineDeSylve"
	end
	local index = (math.abs(math.floor(tonumber(dayKey) or 0)) % #pool) + 1
	return pool[index]
end

local function seedCount(value: any): number
	if value == true then
		return 1
	end
	if type(value) == "number" and value == value then
		return math.max(0, math.floor(value))
	end
	return 0
end

local function ensureDaily(profile: any): any
	if type(profile) ~= "table" then
		return nil
	end
	if type(profile.daily) ~= "table" then
		profile.daily = {}
	end
	local daily = profile.daily
	if type(daily.lastClaimKey) ~= "number" then
		daily.lastClaimKey = 0
	end
	if type(daily.streak) ~= "number" or daily.streak ~= daily.streak then
		daily.streak = 0
	end
	daily.streak = math.max(0, math.min(DailyRules.CYCLE_DAYS, math.floor(daily.streak)))
	if type(daily.lastClaimAt) ~= "number" or daily.lastClaimAt ~= daily.lastClaimAt then
		daily.lastClaimAt = 0
	end
	return daily
end

-- Returns the view for the daily rewards panel: 7 days, current position, canClaim.
function DailyRules.view(profile: any, now: number): any
	local today = DailyRules.dayKey(now)
	local daily = ensureDaily(profile) or { lastClaimKey = 0, streak = 0, lastClaimAt = 0 }
	local claimedToday = today > 0 and daily.lastClaimKey == today
	local nextDay = 1
	local reset = false
	if daily.streak > 0 and daily.lastClaimAt > 0 and (now - daily.lastClaimAt) > DailyRules.GRACE_SECONDS then
		reset = true
		nextDay = 1
	elseif daily.streak > 0 then
		nextDay = (daily.streak % DailyRules.CYCLE_DAYS) + 1
	end
	if claimedToday then
		nextDay = ((daily.streak - 1) % DailyRules.CYCLE_DAYS) + 1
	end
	local days: { any } = {}
	for index, reward in REWARDS do
		local state = "upcoming"
		if claimedToday then
			if index == nextDay then
				state = "claimed"
			elseif index < nextDay then
				state = "done"
			end
		elseif index == nextDay then
			state = "today"
		elseif index < nextDay then
			state = "done"
		end
		table.insert(days, {
			day = index,
			label = reward.label,
			state = state,
			claimed = state == "claimed" or state == "done",
		})
	end
	local streak = if claimedToday then daily.streak else if reset then 0 else daily.streak
	return {
		today = today,
		lastClaimKey = daily.lastClaimKey,
		streak = streak,
		claimedToday = claimedToday,
		canClaim = today > 0 and not claimedToday,
		nextDay = nextDay,
		nextLabel = REWARDS[nextDay].label,
		reset = reset,
		days = days,
		streakText = string.format("Série : %d/%d jours", streak, DailyRules.CYCLE_DAYS),
	}
end

-- Claims today's reward. Mutates the profile only when the claim succeeds. Consecutive day keys
-- continue the streak; a gap of more than 36 h resets to day 1. Returns a result table.
function DailyRules.claim(profile: any, now: number): DailyClaimResult
	local daily = ensureDaily(profile)
	if daily == nil then
		return { ok = false, reason = "invalid_clock" }
	end
	local value = tonumber(now)
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge or value <= 0 then
		return { ok = false, reason = "invalid_clock" }
	end
	local today = DailyRules.dayKey(value)
	if today <= 0 then
		return { ok = false, reason = "invalid_clock" }
	end
	if daily.lastClaimKey == today then
		return { ok = false, reason = "already_claimed" }
	end
	local reset = false
	local nextStreak: number
	local elapsed = value - daily.lastClaimAt
	if daily.streak > 0 and daily.lastClaimAt > 0 and elapsed > DailyRules.GRACE_SECONDS then
		reset = true
		nextStreak = 1
	elseif daily.streak > 0 and daily.lastClaimKey == today - 1 then
		nextStreak = (daily.streak % DailyRules.CYCLE_DAYS) + 1
	elseif daily.streak > 0 then
		-- Missed at least one day without exceeding the 36 h grace window (clock jump edge case):
		-- keep the cycle going only for consecutive days, otherwise restart.
		nextStreak = 1
		reset = true
	else
		nextStreak = 1
	end
	local reward = REWARDS[nextStreak]
	if type(profile.resources) ~= "table" then
		profile.resources = {}
	end
	local granted: { [string]: number } = {}
	for resourceId, amount in reward.resources or {} do
		profile.resources[resourceId] = math.max(0, math.floor(tonumber(profile.resources[resourceId]) or 0)) + amount
		granted[resourceId] = (granted[resourceId] or 0) + amount
	end
	if type(profile.items) ~= "table" then
		profile.items = {}
	end
	if type(profile.items.baits) ~= "table" then
		profile.items.baits = {}
	end
	for baitId, amount in reward.baits or {} do
		profile.items.baits[baitId] = math.max(0, math.floor(tonumber(profile.items.baits[baitId]) or 0)) + amount
		granted[baitId] = (granted[baitId] or 0) + amount
	end
	local seedsGranted: { [string]: number } = {}
	if reward.seeds ~= nil then
		if type(profile.items.seeds) ~= "table" then
			profile.items.seeds = {}
		end
		local seedId = DailyRules.seedForDay(profile, today)
		local count = math.max(0, math.floor(tonumber(reward.seeds) or 0))
		profile.items.seeds[seedId] = seedCount(profile.items.seeds[seedId]) + count
		seedsGranted[seedId] = count
	end
	local cosmeticGranted: string? = nil
	if type(profile.cosmetics) ~= "table" then
		profile.cosmetics = { prismes = 0, owned = {}, title = "" }
	end
	if reward.prismes ~= nil then
		profile.cosmetics.prismes = math.max(0, math.floor(tonumber(profile.cosmetics.prismes) or 0)) + reward.prismes
		granted.Prismes = reward.prismes
	end
	if type(reward.cosmetic) == "table" and type(reward.cosmetic.id) == "string" then
		if type(profile.cosmetics.owned) ~= "table" then
			profile.cosmetics.owned = {}
		end
		profile.cosmetics.owned[reward.cosmetic.id] = true
		cosmeticGranted = tostring(reward.cosmetic.name or reward.cosmetic.id)
	end
	daily.lastClaimKey = today
	daily.streak = nextStreak
	daily.lastClaimAt = value
	local text = string.format("Jour %d réclamé : %s", nextStreak, reward.label)
	if reset then
		text = "Série réinitialisée (plus de 36 h). " .. text
	end
	return {
		ok = true,
		reason = nil,
		day = nextStreak,
		streak = nextStreak,
		text = text,
		granted = granted,
		seeds = seedsGranted,
		cosmetic = cosmeticGranted,
		reset = reset,
	}
end

return table.freeze(DailyRules)
