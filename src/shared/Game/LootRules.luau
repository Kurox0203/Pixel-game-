--!strict
-- BLOCK EXPRESS — pure chest loot rules (GDD part 1 § 3, one table per biome). Deterministic
-- for tests: the same chest kind, seed, ownership flags and biome always give the same loot.
-- No Roblox APIs.
--
-- Every biome standard loot: 25–35 common resources (biome-specific split), 1 rare resource with
-- a 75 % chance, 1–2 biome bait. Blueprint / seed chest sides follow the GDD:
--   Forêt: path -> Plan Stockage, hidden -> Graine de Sylve
--   Désert: path -> Graine d'Ambre, hidden -> Plan Laboratoire
--   Royaume glacé: path -> Graine de Givre, hidden -> Plan Exposition
--   Îles célestes: path -> Plan Jardin, hidden -> Graine d'Éther
--   Monde volcanique: path -> Graine de Braise, hidden -> Plan Exposition
-- The Forêt table and constants keep their original values.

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

type BiomeLoot = {
	common: { string },
	ratios: { number },
	rare: string,
	baitId: string,
	baitName: string,
	pathBlueprint: string?,
	pathSeed: string?,
	hiddenBlueprint: string?,
	hiddenSeed: string?,
}

local RESOURCE_NAMES: { [string]: string } = {
	BoisDeSylve = "Bois de Sylve",
	Sporange = "Sporange",
	FibreDeMousse = "Fibre de Mousse",
	SeveCristalline = "Sève Cristalline",
	SableDeVerre = "Sable de Verre",
	EclatDAmbre = "Éclat d'Ambre",
	EclatDeQuartz = "Éclat de Quartz",
	CoeurDeSoleil = "Cœur de Soleil",
	GlaceBleue = "Glace Bleue",
	NeigeTassee = "Neige Tassée",
	MineraiDeGivre = "Minerai de Givre",
	EclatDAurore = "Éclat d'Aurore",
	BoisFlottant = "Bois Flottant",
	PlumeDeNuage = "Plume de Nuage",
	EtherLeger = "Éther Léger",
	EclatDEtoile = "Éclat d'Étoile",
	Basalte = "Basalte",
	Soufre = "Soufre",
	BraiseVive = "Braise Vive",
	CoeurDeMagma = "Cœur de Magma",
}

local BLUEPRINT_NAMES: { [string]: string } = {
	Stockage = "Plan du Wagon Stockage",
	Laboratoire = "Plan du Wagon Laboratoire",
	Jardin = "Plan du Wagon Jardin",
	Exposition = "Plan du Wagon Exposition",
}

local SEED_NAMES: { [string]: string } = {
	GraineDeSylve = "Graine de Sylve",
	GraineDAmbre = "Graine d'Ambre",
	GraineDeGivre = "Graine de Givre",
	GraineDEther = "Graine d'Éther",
	GraineDeBraise = "Graine de Braise",
}

local BIOME_LOOT: { [string]: BiomeLoot } = {
	Foret = {
		common = { "BoisDeSylve", "Sporange", "FibreDeMousse" },
		ratios = { 0.4, 0.35 },
		rare = "SeveCristalline",
		baitId = "AppatDeSylve",
		baitName = "Appât de Sylve",
		pathBlueprint = "Stockage",
		hiddenSeed = "GraineDeSylve",
	},
	Desert = {
		common = { "SableDeVerre", "EclatDAmbre", "EclatDeQuartz" },
		ratios = { 0.4, 0.35 },
		rare = "CoeurDeSoleil",
		baitId = "AppatMineral",
		baitName = "Appât Minéral",
		hiddenBlueprint = "Laboratoire",
		pathSeed = "GraineDAmbre",
	},
	RoyaumeGlace = {
		common = { "GlaceBleue", "NeigeTassee", "MineraiDeGivre" },
		ratios = { 0.4, 0.35 },
		rare = "EclatDAurore",
		baitId = "AppatDeGivre",
		baitName = "Appât Givré",
		hiddenBlueprint = "Exposition",
		pathSeed = "GraineDeGivre",
	},
	IlesCelestes = {
		common = { "BoisFlottant", "PlumeDeNuage", "EtherLeger" },
		ratios = { 0.4, 0.35 },
		rare = "EclatDEtoile",
		baitId = "AppatDEther",
		baitName = "Appât d'Éther",
		pathBlueprint = "Jardin",
		hiddenSeed = "GraineDEther",
	},
	MondeVolcanique = {
		common = { "Basalte", "Soufre", "BraiseVive" },
		ratios = { 0.4, 0.35 },
		rare = "CoeurDeMagma",
		baitId = "AppatDeBraise",
		baitName = "Appât de Braise",
		hiddenBlueprint = "Exposition",
		pathSeed = "GraineDeBraise",
	},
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
	BLUEPRINT_NAMES = BLUEPRINT_NAMES,
	SEED_NAMES = SEED_NAMES,
	BIOMES = BIOME_LOOT,
	FOREST_COMMON_TOTAL_MIN = 25,
	FOREST_COMMON_TOTAL_MAX = 35,
	FOREST_RARE_CHANCE_PERCENT = 75,
	FOREST_BAIT_MIN = 1,
	FOREST_BAIT_MAX = 2,
	FOREST_BLUEPRINT = "Stockage",
	FOREST_SEED = "GraineDeSylve",
	FOREST_BAIT_ID = "AppatDeSylve",
}

function LootRules.config(biomeId: string?): BiomeLoot
	if type(biomeId) == "string" and BIOME_LOOT[biomeId] ~= nil then
		return BIOME_LOOT[biomeId]
	end
	return BIOME_LOOT.Foret
end

function LootRules.roll(chestKind: string, seed: number, options: LootOptions?, biomeId: string?): Loot
	local config = LootRules.config(biomeId)
	local kind = if chestKind == "hidden" then "hidden" elseif chestKind == "path" then "path" else "path"
	local opts: LootOptions = options or {}
	local state = normalizeSeed(seed)

	local total: number
	state, total = randomInt(state, LootRules.FOREST_COMMON_TOTAL_MIN, LootRules.FOREST_COMMON_TOTAL_MAX)
	local amounts: { number } = {}
	local allocated = 0
	for index = 1, #config.common - 1 do
		local amount = math.floor(total * config.ratios[index])
		amounts[index] = amount
		allocated += amount
	end
	amounts[#config.common] = total - allocated

	local rollValue: number
	state, rollValue = randomInt(state, 1, 100)
	local rare = rollValue <= LootRules.FOREST_RARE_CHANCE_PERCENT
	local baits: number
	state, baits = randomInt(state, LootRules.FOREST_BAIT_MIN, LootRules.FOREST_BAIT_MAX)

	local resources: { [string]: number } = {}
	local parts: { string } = {}
	for index, resourceId in config.common do
		local amount = amounts[index] or 0
		resources[resourceId] = amount
		table.insert(parts, string.format("%s +%d", RESOURCE_NAMES[resourceId] or resourceId, amount))
	end
	if rare then
		resources[config.rare] = 1
		table.insert(parts, string.format("%s +1", RESOURCE_NAMES[config.rare] or config.rare))
	end

	local blueprintId: string? = nil
	local seedItem: string? = nil
	local blueprintKey = if kind == "path" then config.pathBlueprint else config.hiddenBlueprint
	local seedKey = if kind == "path" then config.pathSeed else config.hiddenSeed
	if blueprintKey ~= nil and opts.hasBlueprint ~= true then
		blueprintId = blueprintKey
	end
	if seedKey ~= nil and opts.hasSeed ~= true then
		seedItem = seedKey
	end

	table.insert(parts, string.format("%s ×%d", config.baitName, baits))
	if blueprintId ~= nil then
		table.insert(parts, BLUEPRINT_NAMES[blueprintId] or ("Plan " .. blueprintId))
	end
	if seedItem ~= nil then
		table.insert(parts, SEED_NAMES[seedItem] or seedItem)
	end

	return {
		kind = kind,
		seed = normalizeSeed(seed),
		resources = resources,
		commonTotal = total,
		rare = rare,
		baits = baits,
		blueprint = blueprintId,
		seedItem = seedItem,
		summary = table.concat(parts, ", "),
	}
end

return table.freeze(LootRules)
