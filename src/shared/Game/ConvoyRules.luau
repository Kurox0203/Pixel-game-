--!strict
-- BLOCK EXPRESS — pure convoy rules (GDD part 2 § 6.10 and § 7): party size, convoy yield bonus,
-- boarding/emergency timers, departure options and return ETA formatting. No Roblox APIs.

export type DepartOptions = {
	biomeId: string,
	openToAll: boolean,
	immediate: boolean,
}

local ConvoyRules: any = {}

ConvoyRules.MAX_MEMBERS = 8
ConvoyRules.MAX_PASSENGERS = 7
ConvoyRules.BONUS_PER_PASSENGER = 5
ConvoyRules.BONUS_CAP_PERCENT = 25
ConvoyRules.BOARDING_SECONDS = 30
ConvoyRules.EMERGENCY_RETURN_SECONDS = 8
ConvoyRules.EXPLORING_ESTIMATE_SECONDS = 90
ConvoyRules.DEFAULT_BIOME = "Foret"
ConvoyRules.ERROR_IN_PROGRESS = "EXPEDITION_IN_PROGRESS"
ConvoyRules.ERROR_BIOME_LOCKED = "BIOME_LOCKED"
ConvoyRules.ERROR_BIOME_UNAVAILABLE = "BIOME_UNAVAILABLE"

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Passengers are every member except the chief (1 chief + N passengers).
function ConvoyRules.passengerCount(memberCount: any): number
	local count = if isFinite(memberCount) then math.floor(memberCount) else 0
	return math.clamp(count - 1, 0, ConvoyRules.MAX_PASSENGERS)
end

-- +5 % yield per passenger aboard, capped at +25 % for everyone (solo keeps +0 %).
function ConvoyRules.convoyBonusPercent(memberCount: any): number
	return math.min(
		ConvoyRules.BONUS_CAP_PERCENT,
		ConvoyRules.passengerCount(memberCount) * ConvoyRules.BONUS_PER_PASSENGER
	)
end

-- Train yield bonus and convoy bonus stack additively before rounding.
function ConvoyRules.totalYieldBonus(baseBonusPercent: any, memberCount: any): number
	local base = if isFinite(baseBonusPercent) and baseBonusPercent > 0 then baseBonusPercent else 0
	return base + ConvoyRules.convoyBonusPercent(memberCount)
end

function ConvoyRules.clampMembers(memberCount: any): number
	local count = if isFinite(memberCount) then math.floor(memberCount) else 0
	return math.clamp(count, 1, ConvoyRules.MAX_MEMBERS)
end

function ConvoyRules.sanitizeOptions(options: any, fallbackBiome: string?): DepartOptions
	local source = if type(options) == "table" then options else {}
	local biomeId = source.biomeId
	if type(biomeId) ~= "string" or biomeId == "" or #biomeId > 32 then
		biomeId = fallbackBiome or ConvoyRules.DEFAULT_BIOME
	end
	local openToAll = true
	if type(source.openToAll) == "boolean" then
		openToAll = source.openToAll
	end
	local immediate = source.immediate == true
	return {
		biomeId = biomeId,
		openToAll = openToAll,
		immediate = immediate,
	}
end

function ConvoyRules.formatEta(seconds: any): string
	local rounded = if isFinite(seconds) then math.max(0, math.ceil(seconds)) else 0
	return string.format("%d s", rounded)
end

return table.freeze(ConvoyRules)
