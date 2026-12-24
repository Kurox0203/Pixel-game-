--!strict
-- BLOCK EXPRESS — TrainScreen v0 view model (pure, loads under Lune and Roblox).
-- Builds the display strings for the train panel from the assembled train attributes and phase.
-- The screen never decides rules: it formats the attributes published by the server.

export type WagonInput = { name: string?, level: number? }

export type Snapshot = {
	tier: number?,
	tierName: string?,
	maxWagons: number?,
	wagonCount: number?,
	cargoCapacity: number?,
	yieldBonusPercent: number?,
	travelFactor: number?,
	wagons: { WagonInput }?,
	phase: string?,
}

export type WagonLine = { index: number, name: string, level: number, text: string }

export type View = {
	title: string,
	subtitle: string,
	status: string,
	stats: { string },
	wagonLines: { WagonLine },
	hint: string,
}

local TrainViewModel = {}

local MAX_WAGONS = 6

-- Fallback display values if an attribute is missing (kept in sync with TrainRules tiers, GDD 1 § 4.3).
local TIER_FALLBACK = {
	{ name = "Vapeur de Bois", maxWagons = 3, cargo = 0, yield = 0, travel = 1 },
	{ name = "Charbon Vif", maxWagons = 4, cargo = 40, yield = 10, travel = 0.9 },
	{ name = "Éclat d'Ambre", maxWagons = 5, cargo = 80, yield = 20, travel = 0.85 },
	{ name = "Souffle de Givre", maxWagons = 6, cargo = 120, yield = 30, travel = 0.8 },
	{ name = "Aile d'Éther", maxWagons = 6, cargo = 160, yield = 40, travel = 0.65 },
	{ name = "Block Express Originel", maxWagons = 6, cargo = 200, yield = 50, travel = 0.6 },
}

local WAGON_KEYS: { [string]: string } = {
	Maison = "legacy.train.wagon.house",
	Atelier = "legacy.train.wagon.workshop",
	Stockage = "legacy.train.wagon.storage",
	Laboratoire = "legacy.train.wagon.laboratory",
	Jardin = "legacy.train.wagon.garden",
	Exposition = "legacy.train.wagon.exhibition",
}

local function toString(value: any, fallback: string): string
	if type(value) == "string" and value ~= "" then
		return value
	end
	return fallback
end

local function toNumber(value: any, fallback: number): number
	if type(value) == "number" and value == value then
		return value
	end
	return fallback
end

local function toInt(value: any, fallback: number): number
	if type(value) == "number" and value == value then
		return math.floor(value + 0.5)
	end
	return fallback
end

export type Translate = (string, { [string]: any }?) -> string

local function makeText(translate: Translate?)
	return function(key: string, vars: { [string]: any }?, fallback: string): string
		if type(translate) ~= "function" then
			return fallback
		end
		local ok, value = pcall(translate, key, vars)
		if ok and type(value) == "string" and value ~= key then
			return value
		end
		return fallback
	end
end

local function travelText(factor: number, text: (string, { [string]: any }?, string) -> string): string
	if factor >= 1 then
		return text("legacy.train.travelBase", nil, "base")
	end
	local percent = math.clamp(math.floor((1 - factor) * 100 + 0.5), 0, 100)
	return text("legacy.train.travelReduction", { percent = percent }, string.format("−%d %%", percent))
end

local function phaseStatus(phase: string?, text: (string, { [string]: any }?, string) -> string): string
	if phase == "Travel" then
		return text("legacy.train.phase.travel", nil, "En route — actions bloquées")
	elseif phase == "Returning" then
		return text("legacy.train.phase.returning", nil, "Retour vers la gare — actions bloquées")
	elseif phase == "Exploring" then
		return text("legacy.train.phase.exploring", nil, "À l'arrêt sur l'île")
	elseif phase == "Boarding" then
		return text("legacy.train.phase.boarding", nil, "Embarquement en cours")
	end
	return text("legacy.train.phase.station", nil, "À quai — prêt au départ")
end

function TrainViewModel.fromSnapshot(snapshot: Snapshot?, translate: Translate?): View
	local text = makeText(translate)
	local data: Snapshot = if type(snapshot) == "table" then snapshot else {}
	local tierIndex = math.clamp(math.floor(toNumber(data.tier, 0)), 0, #TIER_FALLBACK - 1)
	local fallback = TIER_FALLBACK[tierIndex + 1]
	local rawTierName = toString(data.tierName, fallback.name)
	-- Server attributes publish French tier names; localize the default tier names.
	local tierName = if rawTierName == fallback.name
		then text("legacy.train.tier." .. tostring(tierIndex), nil, fallback.name)
		else rawTierName
	local maxWagons = math.clamp(math.floor(toNumber(data.maxWagons, fallback.maxWagons)), 0, MAX_WAGONS)
	local cargo = math.max(0, math.floor(toNumber(data.cargoCapacity, 150 + fallback.cargo) + 0.5))
	local yieldBonus = toInt(data.yieldBonusPercent, fallback.yield)
	local travelFactor = toNumber(data.travelFactor, fallback.travel)

	local wagons: { WagonInput } = if type(data.wagons) == "table" then data.wagons else {}
	local wagonLines: { WagonLine } = {}
	for _, wagon in wagons do
		if type(wagon) == "table" then
			local rawName = toString(wagon.name, "Wagon")
			local wagonKey = WAGON_KEYS[rawName]
			local name = if wagonKey ~= nil
				then text(wagonKey, nil, rawName)
				else if rawName == "Wagon" then text("legacy.train.wagonFallback", nil, rawName) else rawName
			local level = math.clamp(math.floor(toNumber(wagon.level, 1)), 1, 3)
			local index = #wagonLines + 1
			table.insert(wagonLines, {
				index = index,
				name = name,
				level = level,
				text = text(
					"legacy.train.wagonLine",
					{ index = index, name = name, level = level },
					string.format("%d. %s — N%d", index, name, level)
				),
			})
		end
	end
	local wagonCount = #wagonLines
	if wagonCount == 0 then
		wagonCount = math.max(0, math.floor(toNumber(data.wagonCount, 0) + 0.5))
	end

	local stats: { string } = {
		text(
			"legacy.train.stat.tier",
			{ tier = tierIndex, name = tierName },
			string.format("Palier T%d · %s", tierIndex, tierName)
		),
		text("legacy.train.stat.cargo", { cargo = cargo }, string.format("Soute : %d", cargo)),
		text("legacy.train.stat.yield", { yield = yieldBonus }, string.format("Rendement : +%d %%", yieldBonus)),
		text(
			"legacy.train.stat.travel",
			{ travel = travelText(travelFactor, text) },
			string.format("Trajet : %s", travelText(travelFactor, text))
		),
		text(
			"legacy.train.stat.wagons",
			{ count = wagonCount, max = maxWagons },
			string.format("Wagons : %d / %d", wagonCount, maxWagons)
		),
	}

	return {
		title = text("legacy.train.title", nil, "Mon train"),
		subtitle = text(
			"legacy.train.subtitle",
			{ tier = tierIndex, name = tierName },
			string.format("Palier T%d — %s", tierIndex, tierName)
		),
		status = phaseStatus(data.phase, text),
		stats = stats,
		wagonLines = wagonLines,
		hint = text("legacy.train.hint", nil, "T ou bouton Train pour fermer"),
	}
end

return TrainViewModel
