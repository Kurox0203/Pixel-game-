--!strict
-- BLOCK EXPRESS — pure harvest and cargo rules (GDD part 2 § 6.2 and § 6.4, TrainRules stats).
-- No Roblox APIs, so it loads under Lune (unit tests) and Roblox (shared module).
--
-- Harvest yield = base yield × (1 + train yield bonus / 100) × event multiplier, rounded.
-- Cargo (soute) holds every resource of profile.resources up to the train cargo capacity
-- (150 + tier bonus + Stockage bonus, max 550); the surplus is lost with a clear message.

export type CargoResult = {
	added: number,
	lost: number,
	total: number,
	full: boolean,
}

local HarvestRules: any = {}

HarvestRules.BASE_RESOURCE_YIELD = 10
HarvestRules.MAILLET_BONUS_INTERVAL = 3
HarvestRules.COOP_VEIN_MULTIPLIER = 3
HarvestRules.COOP_VEIN_MIN_PLAYERS = 2
HarvestRules.COOP_VEIN_RADIUS = 8

local TOOL_HOLD_SECONDS = { 1.2, 0.9, 0.7 }

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Maillet hold time: T0 1.2 s, T1 0.9 s, T2 0.7 s. Invalid tiers fall back to T0.
function HarvestRules.toolHoldSeconds(toolTier: number?): number
	local tier = if isFinite(toolTier) then math.clamp(math.floor(toolTier :: number), 0, 2) else 0
	return TOOL_HOLD_SECONDS[tier + 1]
end

-- T2 (Maillet Prismatique) adds +1 resource every 3 successful harvests.
function HarvestRules.mailletBonus(toolTier: number?, harvests: number?): number
	local tier = if isFinite(toolTier) then math.floor(toolTier :: number) else 0
	local count = if isFinite(harvests) and (harvests :: number) > 0 then math.floor(harvests :: number) else 0
	if tier >= 2 and count > 0 and count % HarvestRules.MAILLET_BONUS_INTERVAL == 0 then
		return 1
	end
	return 0
end

function HarvestRules.computeYield(baseAmount: number, yieldBonusPercent: number?, eventMultiplier: number?): number
	local base = if isFinite(baseAmount) and baseAmount > 0 then baseAmount else 0
	if base <= 0 then
		return 0
	end
	local bonus = if isFinite(yieldBonusPercent) and (yieldBonusPercent :: number) > 0
		then yieldBonusPercent :: number
		else 0
	local multiplier = if isFinite(eventMultiplier) and (eventMultiplier :: number) > 0
		then eventMultiplier :: number
		else 1
	return math.floor(base * (1 + bonus / 100) * multiplier + 0.5)
end

function HarvestRules.totalCargo(profile: any): number
	if type(profile) ~= "table" or type(profile.resources) ~= "table" then
		return 0
	end
	local total = 0
	for _, value in profile.resources do
		if isFinite(value) and value > 0 then
			total += math.floor(value)
		end
	end
	return total
end

function HarvestRules.addToCargo(profile: any, resourceId: string, amount: number, capacity: number): CargoResult
	local safeCapacity = if isFinite(capacity) and capacity > 0 then math.floor(capacity) else 0
	if type(profile) ~= "table" or type(profile.resources) ~= "table" then
		return {
			added = 0,
			lost = if isFinite(amount) and amount > 0 then math.floor(amount) else 0,
			total = 0,
			full = false,
		}
	end
	local safeAmount = if isFinite(amount) and amount > 0 then math.floor(amount) else 0
	if safeAmount <= 0 then
		return { added = 0, lost = 0, total = HarvestRules.totalCargo(profile), full = false }
	end
	local total = HarvestRules.totalCargo(profile)
	if profile.resources[resourceId] == nil then
		return { added = 0, lost = safeAmount, total = total, full = false }
	end
	local available = math.max(0, safeCapacity - total)
	local added = math.min(safeAmount, available)
	local lost = safeAmount - added
	if added > 0 then
		profile.resources[resourceId] = (tonumber(profile.resources[resourceId]) or 0) + added
	end
	return {
		added = added,
		lost = lost,
		total = total + added,
		full = lost > 0,
	}
end

return table.freeze(HarvestRules)
