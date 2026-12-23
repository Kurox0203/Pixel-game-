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

local function travelText(factor: number): string
	if factor >= 1 then
		return "base"
	end
	local percent = math.clamp(math.floor((1 - factor) * 100 + 0.5), 0, 100)
	return string.format("−%d %%", percent)
end

local function phaseStatus(phase: string?): string
	if phase == "Travel" then
		return "En route — actions bloquées"
	elseif phase == "Returning" then
		return "Retour vers la gare — actions bloquées"
	elseif phase == "Exploring" then
		return "À l'arrêt sur l'île"
	elseif phase == "Boarding" then
		return "Embarquement en cours"
	end
	return "À quai — prêt au départ"
end

function TrainViewModel.fromSnapshot(snapshot: Snapshot?): View
	local data: Snapshot = if type(snapshot) == "table" then snapshot else {}
	local tierIndex = math.clamp(math.floor(toNumber(data.tier, 0)), 0, #TIER_FALLBACK - 1)
	local fallback = TIER_FALLBACK[tierIndex + 1]
	local tierName = toString(data.tierName, fallback.name)
	local maxWagons = math.clamp(math.floor(toNumber(data.maxWagons, fallback.maxWagons)), 0, MAX_WAGONS)
	local cargo = math.max(0, math.floor(toNumber(data.cargoCapacity, 150 + fallback.cargo) + 0.5))
	local yieldBonus = toInt(data.yieldBonusPercent, fallback.yield)
	local travelFactor = toNumber(data.travelFactor, fallback.travel)

	local wagons: { WagonInput } = if type(data.wagons) == "table" then data.wagons else {}
	local wagonLines: { WagonLine } = {}
	for _, wagon in wagons do
		if type(wagon) == "table" then
			local name = toString(wagon.name, "Wagon")
			local level = math.clamp(math.floor(toNumber(wagon.level, 1)), 1, 3)
			local index = #wagonLines + 1
			table.insert(wagonLines, {
				index = index,
				name = name,
				level = level,
				text = string.format("%d. %s — N%d", index, name, level),
			})
		end
	end
	local wagonCount = #wagonLines
	if wagonCount == 0 then
		wagonCount = math.max(0, math.floor(toNumber(data.wagonCount, 0) + 0.5))
	end

	local stats: { string } = {
		string.format("Palier T%d · %s", tierIndex, tierName),
		string.format("Soute : %d", cargo),
		string.format("Rendement : +%d %%", yieldBonus),
		string.format("Trajet : %s", travelText(travelFactor)),
		string.format("Wagons : %d / %d", wagonCount, maxWagons),
	}

	return {
		title = "Mon train",
		subtitle = string.format("Palier T%d — %s", tierIndex, tierName),
		status = phaseStatus(data.phase),
		stats = stats,
		wagonLines = wagonLines,
		hint = "T ou bouton Train pour fermer",
	}
end

return TrainViewModel
