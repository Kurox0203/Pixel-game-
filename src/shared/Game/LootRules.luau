--!strict
-- BLOCK EXPRESS — pure chest loot rules (GDD part 2 § 6.7, Forêt table). Deterministic for tests:
-- the same chest kind, seed and ownership flags always give the same loot. No Roblox APIs.
--
-- Forêt standard loot: 25–35 common resources (Bois de Sylve, Sporange, Fibre de Mousse),
-- 1 Sève Cristalline with a 75 % chance, 1–2 Appât de Sylve.
-- Coffre du chemin (kind "path"): Plan du Wagon Stockage guaranteed the first time.
-- Coffre caché (kind "hidden"): Graine de Sylve guaranteed the first time.

export type LootOptions = {
	hasBlueprint: boolean?,
	hasSeed: boolean?,
}

export type Loot = {
	kind: string,
	seed: number,
	resources: { [string]: number },
	commonTotal: number,
	rare: boolean,
	baits: number,
	blueprint: string?,
	seedItem: string?,
	summary: string,
}

local RESOURCE_NAMES: { [string]: string } = {
	BoisDeSylve = "Bois de Sylve",
	Sporange = "Sporange",
	FibreDeMousse = "Fibre de Mousse",
	SeveCristalline = "Sève Cristalline",
}

local MODULUS = 65536

local function normalizeSeed(seed: any): number
	if type(seed) ~= "number" or seed ~= seed or seed == math.huge or seed == -math.huge then
		return 1
	end
	return math.floor(math.abs(seed)) % MODULUS
end

local function nextRandom(state: number): (number, number)
	local nextState = (state * 25173 + 13849) % MODULUS
	local value = math.floor(nextState * 32768 / MODULUS)
	return nextState, value
end

local function randomInt(state: number, minimum: number, maximum: number): (number, number)
	local nextState, value = nextRandom(state)
	local span = maximum - minimum + 1
	return nextState, minimum + (value % span)
end

local LootRules: any = {
	RESOURCE_NAMES = RESOURCE_NAMES,
	FOREST_COMMON_TOTAL_MIN = 25,
	FOREST_COMMON_TOTAL_MAX = 35,
	FOREST_RARE_CHANCE_PERCENT = 75,
	FOREST_BAIT_MIN = 1,
	FOREST_BAIT_MAX = 2,
	FOREST_BLUEPRINT = "Stockage",
	FOREST_SEED = "GraineDeSylve",
	FOREST_BAIT_ID = "AppatDeSylve",
}

function LootRules.roll(chestKind: string, seed: number, options: LootOptions?): Loot
	local kind = if chestKind == "hidden" then "hidden" elseif chestKind == "path" then "path" else "path"
	local opts: LootOptions = options or {}
	local state = normalizeSeed(seed)

	local total: number
	state, total = randomInt(state, LootRules.FOREST_COMMON_TOTAL_MIN, LootRules.FOREST_COMMON_TOTAL_MAX)
	local bois = math.floor(total * 0.4)
	local sporange = math.floor(total * 0.35)
	local fibre = total - bois - sporange

	local rollValue: number
	state, rollValue = randomInt(state, 1, 100)
	local rare = rollValue <= LootRules.FOREST_RARE_CHANCE_PERCENT
	local baits: number
	state, baits = randomInt(state, LootRules.FOREST_BAIT_MIN, LootRules.FOREST_BAIT_MAX)

	local resources: { [string]: number } = {
		BoisDeSylve = bois,
		Sporange = sporange,
		FibreDeMousse = fibre,
	}
	if rare then
		resources.SeveCristalline = 1
	end

	local blueprint: string? = nil
	local seedItem: string? = nil
	if kind == "path" and opts.hasBlueprint ~= true then
		blueprint = LootRules.FOREST_BLUEPRINT
	elseif kind == "hidden" and opts.hasSeed ~= true then
		seedItem = LootRules.FOREST_SEED
	end

	local parts: { string } = {
		string.format("Bois de Sylve +%d", bois),
		string.format("Sporange +%d", sporange),
		string.format("Fibre de Mousse +%d", fibre),
	}
	if rare then
		table.insert(parts, "Sève Cristalline +1")
	end
	table.insert(parts, string.format("Appât de Sylve ×%d", baits))
	if blueprint ~= nil then
		table.insert(parts, "Plan du Wagon Stockage")
	end
	if seedItem ~= nil then
		table.insert(parts, "Graine de Sylve")
	end

	return {
		kind = kind,
		seed = normalizeSeed(seed),
		resources = resources,
		commonTotal = total,
		rare = rare,
		baits = baits,
		blueprint = blueprint,
		seedItem = seedItem,
		summary = table.concat(parts, ", "),
	}
end

return table.freeze(LootRules)
