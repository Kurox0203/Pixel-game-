--!strict
-- BLOCK EXPRESS — pure train rules (GDD part 1 § 4.1–4.3): tiers, loadout, stats, colors and
-- car plan. No Roblox APIs, so it loads under Lune (unit tests) and Roblox (shared module).
-- Colors are plain { r, g, b } tables in 0..255; TrainAssembler converts them to Color3.

export type RGB = { r: number, g: number, b: number }
export type Palette = { primary: RGB, secondary: RGB, accent: RGB }

export type TierDef = {
	tier: number,
	name: string,
	maxWagons: number,
	cargoBonus: number,
	yieldBonusPercent: number,
	travelFactor: number,
	color: RGB,
	accent: RGB,
}

export type WagonDef = { id: string, name: string, palette: Palette }

export type LoadoutEntry = { id: string, name: string, level: number }

export type CarPlanEntry = {
	index: number,
	wagonId: string,
	name: string,
	level: number,
	z: number,
	length: number,
	palette: Palette,
}

export type Stats = {
	tier: number,
	tierName: string,
	maxWagons: number,
	wagonCount: number,
	cargoBonus: number,
	cargoCapacity: number,
	yieldBonusPercent: number,
	travelFactor: number,
}

local function rgb(r: number, g: number, b: number): RGB
	return { r = r, g = g, b = b }
end

local function copyRgb(color: RGB): RGB
	return { r = color.r, g = color.g, b = color.b }
end

local function copyPalette(palette: Palette): Palette
	return {
		primary = copyRgb(palette.primary),
		secondary = copyRgb(palette.secondary),
		accent = copyRgb(palette.accent),
	}
end

local function makePalette(primary: { number }, secondary: { number }, accent: { number }): Palette
	return {
		primary = rgb(primary[1], primary[2], primary[3]),
		secondary = rgb(secondary[1], secondary[2], secondary[3]),
		accent = rgb(accent[1], accent[2], accent[3]),
	}
end

local BASE_CARGO = 150
local MAX_CARGO = 550 -- 150 + 200 (T5) + 200 (Stockage N3), GDD part 1 § 4.3.
local CAR_LENGTH = 13
local FIRST_CAR_Z = -19.5 -- first car centre; the locomotive spans z = -13..0.
local CAR_STEP = 13 -- one loco + 6 cars = 7 vehicles, contiguous like the phase 1 prototype.
local MAX_WAGONS = 6

local STOCKAGE_BONUS: { [number]: number } = { [0] = 0, [1] = 80, [2] = 140, [3] = 200 }

-- Tier 0..5, GDD part 1 § 4.3. travelFactor = 1 - trajet reduction.
local TIERS: { TierDef } = {
	{
		tier = 0,
		name = "Vapeur de Bois",
		maxWagons = 3,
		cargoBonus = 0,
		yieldBonusPercent = 0,
		travelFactor = 1,
		color = rgb(58, 72, 94),
		accent = rgb(196, 142, 74),
	},
	{
		tier = 1,
		name = "Charbon Vif",
		maxWagons = 4,
		cargoBonus = 40,
		yieldBonusPercent = 10,
		travelFactor = 0.9,
		color = rgb(74, 66, 62),
		accent = rgb(224, 96, 48),
	},
	{
		tier = 2,
		name = "Éclat d'Ambre",
		maxWagons = 5,
		cargoBonus = 80,
		yieldBonusPercent = 20,
		travelFactor = 0.85,
		color = rgb(176, 112, 42),
		accent = rgb(250, 206, 110),
	},
	{
		tier = 3,
		name = "Souffle de Givre",
		maxWagons = 6,
		cargoBonus = 120,
		yieldBonusPercent = 30,
		travelFactor = 0.8,
		color = rgb(86, 142, 186),
		accent = rgb(196, 236, 250),
	},
	{
		tier = 4,
		name = "Aile d'Éther",
		maxWagons = 6,
		cargoBonus = 160,
		yieldBonusPercent = 40,
		travelFactor = 0.65,
		color = rgb(142, 118, 214),
		accent = rgb(228, 214, 255),
	},
	{
		tier = 5,
		name = "Block Express Originel",
		maxWagons = 6,
		cargoBonus = 200,
		yieldBonusPercent = 50,
		travelFactor = 0.6,
		color = rgb(186, 148, 46),
		accent = rgb(244, 214, 104),
	},
}

-- Wagon types, GDD part 1 § 4.2. Loadout order defines the car order behind the locomotive.
local WAGONS: { WagonDef } = {
	{
		id = "maison",
		name = "Maison",
		palette = makePalette({ 166, 128, 88 }, { 212, 122, 92 }, { 240, 196, 110 }),
	},
	{
		id = "atelier",
		name = "Atelier",
		palette = makePalette({ 150, 112, 84 }, { 190, 112, 86 }, { 230, 180, 96 }),
	},
	{
		id = "stockage",
		name = "Stockage",
		palette = makePalette({ 140, 120, 96 }, { 150, 130, 104 }, { 200, 170, 110 }),
	},
	{
		id = "laboratoire",
		name = "Laboratoire",
		palette = makePalette({ 120, 130, 150 }, { 110, 140, 160 }, { 140, 200, 210 }),
	},
	{
		id = "jardin",
		name = "Jardin",
		palette = makePalette({ 120, 130, 84 }, { 120, 150, 96 }, { 180, 210, 120 }),
	},
	{
		id = "exposition",
		name = "Exposition",
		palette = makePalette({ 140, 120, 130 }, { 150, 120, 140 }, { 220, 190, 160 }),
	},
}

local WAGON_BY_ID: { [string]: WagonDef } = {}
local WAGON_BY_NAME: { [string]: WagonDef } = {}
for _, def in WAGONS do
	WAGON_BY_ID[def.id] = def
	WAGON_BY_NAME[def.name] = def
end

local DEFAULT_LOADOUT = { "Maison", "Atelier" }

local function defaultTrain(): any
	return {
		tier = 0,
		loadout = { "Maison", "Atelier" },
		wagons = {
			maison = { owned = true, level = 1 },
			atelier = { owned = true, level = 1 },
			stockage = { owned = false, level = 0 },
			laboratoire = { owned = false, level = 0 },
			jardin = { owned = false, level = 0 },
			exposition = { owned = false, level = 0 },
		},
		appearance = { palettes = {} },
	}
end

local function normalizeTier(value: any): number
	if type(value) ~= "number" or value ~= value then
		return 0
	end
	return math.clamp(math.floor(value), 0, #TIERS - 1)
end

local function getTier(tier: any): TierDef
	return TIERS[normalizeTier(tier) + 1]
end

-- Effective train speed: travelFactor = 1 - travel time reduction (1 at T0, 0.6 at T5), so the
-- train covers the same rail faster by dividing the base speed by the factor.
local function effectiveSpeed(baseSpeed: number, travelFactor: number?): number
	if type(baseSpeed) ~= "number" or baseSpeed ~= baseSpeed or baseSpeed <= 0 or baseSpeed == math.huge then
		return 0
	end
	local factor = 1
	if type(travelFactor) == "number" and travelFactor == travelFactor and travelFactor > 0 then
		factor = math.clamp(travelFactor, 0.1, 1)
	end
	return baseSpeed / factor
end

local function sanitizeRgb(value: any, fallback: RGB): RGB
	if type(value) == "table" then
		local r, g, b = value.r, value.g, value.b
		if type(r) == "number" and type(g) == "number" and type(b) == "number" then
			if r == r and g == g and b == b then
				return rgb(
					math.clamp(math.floor(r + 0.5), 0, 255),
					math.clamp(math.floor(g + 0.5), 0, 255),
					math.clamp(math.floor(b + 0.5), 0, 255)
				)
			end
		end
	end
	return copyRgb(fallback)
end

local function resolveLoadout(train: any): { LoadoutEntry }
	local data: any = if type(train) == "table" then train else defaultTrain()
	local tier = normalizeTier(data.tier)
	local limit = TIERS[tier + 1].maxWagons
	local wagons: any = if type(data.wagons) == "table" then data.wagons else {}
	local result: { LoadoutEntry } = {}
	local seen: { [string]: boolean } = {}

	local function tryAdd(raw: any)
		if type(raw) ~= "string" or #result >= limit then
			return
		end
		local def = WAGON_BY_NAME[raw] or WAGON_BY_ID[string.lower(raw)]
		if def == nil or seen[def.id] then
			return
		end
		local entry = wagons[def.id]
		if type(entry) ~= "table" or entry.owned ~= true then
			return
		end
		local level = 1
		if type(entry.level) == "number" and entry.level == entry.level then
			level = math.clamp(math.floor(entry.level), 1, 3)
		end
		seen[def.id] = true
		table.insert(result, { id = def.id, name = def.name, level = level })
	end

	if type(data.loadout) == "table" then
		for _, raw in data.loadout do
			if #result >= limit then
				break
			end
			tryAdd(raw)
		end
	end
	if #result == 0 then
		for _, def in WAGONS do
			if #result >= limit then
				break
			end
			tryAdd(def.name)
		end
	end
	if #result == 0 then
		table.insert(result, { id = "maison", name = "Maison", level = 1 })
	end
	return result
end

local function resolvePalette(train: any, wagonId: string): Palette
	local def = WAGON_BY_ID[wagonId]
	if def == nil then
		return makePalette({ 166, 128, 88 }, { 212, 122, 92 }, { 240, 196, 110 })
	end
	local base = def.palette
	local override: any = nil
	if type(train) == "table" and type(train.appearance) == "table" and type(train.appearance.palettes) == "table" then
		local palettes = train.appearance.palettes
		local candidate = palettes[def.name]
		if type(candidate) ~= "table" then
			candidate = palettes[def.id]
		end
		if type(candidate) == "table" then
			override = candidate
		end
	end
	if override == nil then
		return copyPalette(base)
	end
	return {
		primary = sanitizeRgb(override.primary, base.primary),
		secondary = sanitizeRgb(override.secondary, base.secondary),
		accent = sanitizeRgb(override.accent, base.accent),
	}
end

local function computeStats(train: any): Stats
	local data: any = if type(train) == "table" then train else defaultTrain()
	local tier = normalizeTier(data.tier)
	local def = TIERS[tier + 1]
	local loadout = resolveLoadout(data)
	local stockageLevel = 0
	local wagons: any = if type(data.wagons) == "table" then data.wagons else {}
	local stockage = wagons.stockage
	if type(stockage) == "table" and stockage.owned == true then
		local rawLevel = stockage.level
		if type(rawLevel) == "number" and rawLevel == rawLevel then
			stockageLevel = math.clamp(math.floor(rawLevel), 0, 3)
		end
	end
	local storageBonus = STOCKAGE_BONUS[stockageLevel] or 0
	local cargoBonus = def.cargoBonus + storageBonus
	return {
		tier = tier,
		tierName = def.name,
		maxWagons = def.maxWagons,
		wagonCount = #loadout,
		cargoBonus = cargoBonus,
		cargoCapacity = math.min(MAX_CARGO, BASE_CARGO + cargoBonus),
		yieldBonusPercent = def.yieldBonusPercent,
		travelFactor = def.travelFactor,
	}
end

local function carPlan(train: any): { CarPlanEntry }
	local data: any = if type(train) == "table" then train else defaultTrain()
	local plan: { CarPlanEntry } = {}
	for index, entry in resolveLoadout(data) do
		table.insert(plan, {
			index = index,
			wagonId = entry.id,
			name = entry.name,
			level = entry.level,
			z = FIRST_CAR_Z - (index - 1) * CAR_STEP,
			length = CAR_LENGTH,
			palette = resolvePalette(data, entry.id),
		})
	end
	return plan
end

local TrainRules = {
	BASE_CARGO = BASE_CARGO,
	MAX_CARGO = MAX_CARGO,
	CAR_LENGTH = CAR_LENGTH,
	FIRST_CAR_Z = FIRST_CAR_Z,
	CAR_STEP = CAR_STEP,
	MAX_WAGONS = MAX_WAGONS,
	DEFAULT_LOADOUT = DEFAULT_LOADOUT,
	TIERS = TIERS,
	WAGONS = WAGONS,
	normalizeTier = normalizeTier,
	getTier = getTier,
	effectiveSpeed = effectiveSpeed,
	defaultTrain = defaultTrain,
	resolveLoadout = resolveLoadout,
	resolvePalette = resolvePalette,
	computeStats = computeStats,
	carPlan = carPlan,
}

return TrainRules
