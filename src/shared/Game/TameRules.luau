--!strict
-- BLOCK EXPRESS — pure Echo rules (phase 5, Forêt and Désert): weighted spawns, chroma roll,
-- baits, bestiary and taming, respawn delay and celebration/chroma animation. No Roblox APIs,
-- so it loads under Lune (unit tests) and Roblox (shared module).
--
-- Rarity weights are per spawn (GDD part 1 § 5): Commun 60 %, Rare 27 %, Épique 10 %, Légendaire
-- 3 %. Legendaries only spawn after the biome secret is solved; without it the weights are
-- renormalised over the remaining 97 %. Chroma is cosmetic: 1/64 for C/R/É, 1/100 for L.
-- Bestiary entry: { discovered, tamed, chroma, chromaTamed, count, chromaCount }.
-- A player tames each species once, chroma separately; the spawn then leaves and comes back
-- after 60–90 s for the other players.

export type Rarity = {
	id: string,
	label: string,
	weight: number,
	xp: number,
	chromaDenominator: number,
	maxTriangles: number,
}

export type BestiaryEntry = {
	discovered: boolean,
	tamed: boolean,
	chroma: boolean,
	chromaTamed: boolean,
	count: number,
	chromaCount: number,
}

export type Bestiary = { [string]: BestiaryEntry }

local TameRules: any = {}

TameRules.RARITIES = table.freeze({
	Common = { id = "Common", label = "Commun", weight = 60, xp = 20, chromaDenominator = 64, maxTriangles = 450 },
	Rare = { id = "Rare", label = "Rare", weight = 27, xp = 50, chromaDenominator = 64, maxTriangles = 650 },
	Epic = { id = "Epic", label = "Épique", weight = 10, xp = 100, chromaDenominator = 64, maxTriangles = 1000 },
	Legendary = {
		id = "Legendary",
		label = "Légendaire",
		weight = 3,
		xp = 250,
		chromaDenominator = 100,
		maxTriangles = 1500,
	},
})

TameRules.RARITY_ORDER = { "Common", "Rare", "Epic", "Legendary" }
TameRules.RARITY_COLORS = {
	Common = { 176, 204, 160 },
	Rare = { 92, 180, 232 },
	Epic = { 176, 132, 240 },
	Legendary = { 246, 200, 84 },
}

TameRules.DISCOVERY_RADIUS = 15
TameRules.BAIT_RADIUS = 12
TameRules.BAIT_CURIOUS_SECONDS = 10
TameRules.BAD_BAIT_LEAVE_SECONDS = 30
TameRules.RESPAWN_MIN = 60
TameRules.RESPAWN_MAX = 90
TameRules.ACTIVE_LIMIT = 10
TameRules.CHROMA_DISCOVERY_XP = 100

-- Deterministic 32-bit LCG, two rounds with a salt. Returns a number in [0, 1).
function TameRules.unit(seed: number, salt: number?): number
	local base = math.floor(math.abs(tonumber(seed) or 0)) % 4294967296
	local s = math.floor(math.abs(tonumber(salt) or 0)) % 4294967296
	local x = (base + s * 7919 + 1013904223) % 4294967296
	x = (x * 1664525 + 1013904223) % 4294967296
	x = (x + s * 104729) % 4294967296
	x = (x * 1664525 + 1013904223) % 4294967296
	return x / 4294967296
end

-- Rolls a rarity (weighted 60/27/10/3 among the allowed rarities) then a species uniformly
-- inside that rarity. `defs` is a list of creature defs with field `rarity` (and `biome` when
-- biomeId is given). Returns the chosen def or nil.
function TameRules.rollSpawn(seed: number, defs: { any }, biomeId: string?, secretSolved: boolean?): any?
	if type(defs) ~= "table" or #defs == 0 then
		return nil
	end
	local allowed: { [string]: boolean } = { Common = true, Rare = true, Epic = true }
	if secretSolved == true then
		allowed.Legendary = true
	end
	local pools: { [string]: { any } } = {}
	for key in allowed do
		pools[key] = {}
	end
	for _, def in defs do
		if type(def) == "table" and type(def.rarity) == "string" and allowed[def.rarity] == true then
			if biomeId == nil or def.biome == biomeId then
				table.insert(pools[def.rarity], def)
			end
		end
	end
	local totalWeight = 0
	for _, key in TameRules.RARITY_ORDER do
		local pool = pools[key]
		if pool ~= nil and #pool > 0 then
			totalWeight += TameRules.RARITIES[key].weight
		end
	end
	if totalWeight <= 0 then
		return nil
	end
	local roll = TameRules.unit(seed, 11) * totalWeight
	local chosen = "Common"
	local cumulative = 0
	local previous = 0
	for _, key in TameRules.RARITY_ORDER do
		local pool = pools[key]
		if pool ~= nil and #pool > 0 then
			local weight = TameRules.RARITIES[key].weight
			cumulative += weight
			if roll < cumulative then
				chosen = key
				break
			end
			previous = cumulative
		end
	end
	local pool = pools[chosen]
	local weight = TameRules.RARITIES[chosen].weight
	local within = math.clamp((roll - previous) / weight, 0, 0.999999)
	local index = math.floor(within * #pool) + 1
	if index < 1 then
		index = 1
	elseif index > #pool then
		index = #pool
	end
	return pool[index]
end

function TameRules.rollChroma(seed: number, rarity: string): boolean
	local info = TameRules.RARITIES[rarity]
	if info == nil then
		return false
	end
	local value = math.floor(TameRules.unit(seed, 37) * info.chromaDenominator)
	return value == 0
end

function TameRules.rollRespawn(seed: number): number
	local value = TameRules.RESPAWN_MIN
		+ math.floor(TameRules.unit(seed, 53) * (TameRules.RESPAWN_MAX - TameRules.RESPAWN_MIN + 1))
	return math.max(TameRules.RESPAWN_MIN, math.min(TameRules.RESPAWN_MAX, value))
end

function TameRules.ensureEntry(bestiary: Bestiary, speciesId: string): BestiaryEntry
	local raw: any = bestiary[speciesId]
	if type(raw) ~= "table" then
		raw = {}
		bestiary[speciesId] = raw
	end
	raw.discovered = raw.discovered == true
	raw.tamed = raw.tamed == true
	raw.chroma = raw.chroma == true
	raw.chromaTamed = raw.chromaTamed == true
	raw.count = math.max(0, math.floor(tonumber(raw.count) or 0))
	raw.chromaCount = math.max(0, math.floor(tonumber(raw.chromaCount) or 0))
	return raw
end

function TameRules.isDiscovered(bestiary: Bestiary, speciesId: string): boolean
	local entry: any = bestiary[speciesId]
	return type(entry) == "table" and entry.discovered == true
end

function TameRules.isTamed(bestiary: Bestiary, speciesId: string, chroma: boolean?): boolean
	local entry: any = bestiary[speciesId]
	if type(entry) ~= "table" then
		return false
	end
	if chroma == true then
		return entry.chromaTamed == true
	end
	return entry.tamed == true
end

-- Marks an Echo as discovered (species and/or chroma). Returns the XP awarded once per first
-- discovery: 20/50/100/250 for the species, +100 for the first chroma.
function TameRules.discover(bestiary: Bestiary, def: any, chroma: boolean?): any
	local entry = TameRules.ensureEntry(bestiary, def.id)
	local xp = 0
	local first = false
	local chromaFirst = false
	if not entry.discovered then
		local info = TameRules.RARITIES[def.rarity]
		entry.discovered = true
		xp += if info ~= nil then info.xp else 0
		first = true
	end
	if chroma == true and not entry.chroma then
		entry.chroma = true
		xp += TameRules.CHROMA_DISCOVERY_XP
		chromaFirst = true
	end
	return { first = first, chromaFirst = chromaFirst, xp = xp, speciesId = def.id }
end

function TameRules.canTame(bestiary: Bestiary, def: any, chroma: boolean?): (boolean, string?)
	local entry: any = bestiary[def.id]
	if chroma == true then
		if type(entry) == "table" and entry.chromaTamed == true then
			return false, "already_tamed_chroma"
		end
		return true, nil
	end
	if type(entry) == "table" and entry.tamed == true then
		return false, "already_tamed"
	end
	return true, nil
end

-- Tames a species (or its chroma variant) for this player. Returns ok/reason and the XP gained
-- from any first discovery. A normal tame and a chroma tame are tracked separately.
function TameRules.tame(bestiary: Bestiary, def: any, chroma: boolean?): any
	local ok, reason = TameRules.canTame(bestiary, def, chroma)
	if not ok then
		return { ok = false, reason = reason, xp = 0, firstDiscovery = false, firstChroma = false }
	end
	local found = TameRules.discover(bestiary, def, chroma == true)
	local entry = TameRules.ensureEntry(bestiary, def.id)
	if chroma == true then
		entry.chromaTamed = true
		entry.chromaCount += 1
	else
		entry.tamed = true
		entry.count += 1
	end
	return {
		ok = true,
		reason = nil,
		xp = found.xp,
		firstDiscovery = found.first,
		firstChroma = found.chromaFirst,
		speciesId = def.id,
	}
end

-- Consumes one bait: the preferred bait gives a curious Echo (10 s); any other bait is a bad
-- bait (it leaves for 30 s); no bait at all leaves the inventory untouched.
function TameRules.consumeBait(baits: any, preferredBait: string): (string, string?)
	if type(baits) ~= "table" then
		return "none", nil
	end
	local preferred = tonumber(baits[preferredBait]) or 0
	if preferred > 0 then
		baits[preferredBait] = preferred - 1
		return "good", preferredBait
	end
	local firstId: string? = nil
	for baitId, count in baits do
		if type(baitId) == "string" and type(count) == "number" and count > 0 then
			firstId = baitId
			break
		end
	end
	if firstId == nil then
		return "none", nil
	end
	baits[firstId] = (tonumber(baits[firstId]) or 0) - 1
	return "bad", firstId
end

function TameRules.baitOutcome(result: string): (string, number)
	if result == "good" then
		return "curious", TameRules.BAIT_CURIOUS_SECONDS
	elseif result == "bad" then
		return "leaving", TameRules.BAD_BAIT_LEAVE_SECONDS
	end
	return "idle", 0
end

-- Pure animation pose for a creature at time t: rest, curious, leaving or party (taming).
-- Chroma adds a hue rotation used by the client/builder rainbow trail.
function TameRules.animPose(state: string, t: number, chroma: boolean?): any
	local time = tonumber(t) or 0
	if time ~= time or time == math.huge or time == -math.huge then
		time = 0
	end
	local bob = 0
	local hop = 0
	local yaw = 0
	local tilt = 0
	if state == "curious" then
		bob = math.sin(time * 5) * 0.2
		hop = math.max(0, math.sin(time * 5)) * 0.35
		yaw = math.sin(time * 3.5) * 0.25
	elseif state == "leaving" then
		bob = 0
		yaw = math.sin(time * 7) * 0.4
		tilt = math.sin(time * 7) * 0.12
	elseif state == "party" then
		hop = math.abs(math.sin(time * 9)) * 1.3
		bob = math.sin(time * 9) * 0.2
		yaw = math.sin(time * 7) * 0.6
		tilt = math.sin(time * 12) * 0.2
	else
		bob = math.sin(time * 2.2) * 0.1
	end
	return {
		bob = bob,
		hop = hop,
		yaw = yaw,
		tilt = tilt,
		hue = if chroma == true then (time * 120) % 360 else 0,
		trail = chroma == true,
		celebrating = state == "party",
	}
end

return table.freeze(TameRules)
