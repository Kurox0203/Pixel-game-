--!strict
-- BLOCK EXPRESS — pure view model for the dedicated Bestiary screen (phase 6).
-- Shows every Echo species by biome with states: Inconnu (undiscovered), Découvert (seen, not
-- tamed), Apprivoisé (normal tame), Chroma (chroma discovered/tamed). No Roblox APIs.

export type SpeciesView = {
	id: string,
	name: string,
	biome: string,
	biomeName: string,
	rarity: string,
	rarityLabel: string,
	zone: string,
	anecdote: string,
	state: string,
	stateLabel: string,
	discovered: boolean,
	tamed: boolean,
	chroma: boolean,
	chromaDiscovered: boolean,
	chromaTamed: boolean,
	chromaCount: number,
	count: number,
	hidden: boolean,
	displayName: string,
}

export type View = {
	species: { SpeciesView },
	total: number,
	discoveredCount: number,
	tamedCount: number,
	chromaCount: number,
	countsText: string,
	biomeCounts: { { biome: string, name: string, discovered: number, total: number, text: string } },
	completionText: string,
}

local BestiaryViewModel: any = {}

local BIOME_NAMES: { [string]: string } = {
	Foret = "Forêt de Sylve",
	Desert = "Désert de cristal",
}
local BIOME_ORDER = { "Foret", "Desert" }
local RARITY_LABELS: { [string]: string } = {
	Common = "Commun",
	Rare = "Rare",
	Epic = "Épique",
	Legendary = "Légendaire",
}
local STATE_LABELS: { [string]: string } = {
	unknown = "Inconnu",
	discovered = "Découvert",
	tamed = "Apprivoisé",
	chroma = "Chroma",
}
local STATE_ORDER: { [string]: number } = { unknown = 1, discovered = 2, tamed = 3, chroma = 4 }

BestiaryViewModel.BIOME_NAMES = table.freeze(BIOME_NAMES)
BestiaryViewModel.STATE_LABELS = table.freeze(STATE_LABELS)

function BestiaryViewModel.rarityLabel(rarity: string?): string
	if type(rarity) == "string" and RARITY_LABELS[rarity] ~= nil then
		return RARITY_LABELS[rarity]
	end
	return tostring(rarity or "")
end

-- Builds the payload for BestiarySync from the profile bestiary and CreatureDefs.ALL.
function BestiaryViewModel.buildPayload(bestiary: any, defs: { any }): any
	local species: { any } = {}
	local total = 0
	local discoveredCount = 0
	local tamedCount = 0
	local chromaCount = 0
	local biomeCounts: { [string]: { [string]: any } } = {}
	for _, def in defs do
		if type(def) == "table" and type(def.id) == "string" then
			total += 1
			local entry: any = if type(bestiary) == "table" then bestiary[def.id] else nil
			local discovered = type(entry) == "table" and entry.discovered == true
			local tamed = type(entry) == "table" and entry.tamed == true
			local chroma = type(entry) == "table" and (entry.chroma == true or entry.chromaTamed == true)
			local chromaTamed = type(entry) == "table" and entry.chromaTamed == true
			local chromaDiscovered = type(entry) == "table" and entry.chroma == true
			local count = if type(entry) == "table" then math.max(0, math.floor(tonumber(entry.count) or 0)) else 0
			local chromaCountValue = if type(entry) == "table"
				then math.max(0, math.floor(tonumber(entry.chromaCount) or 0))
				else 0
			local state = "unknown"
			if chromaTamed or chroma then
				state = "chroma"
			elseif tamed then
				state = "tamed"
			elseif discovered then
				state = "discovered"
			end
			if discovered then
				discoveredCount += 1
			end
			if tamed then
				tamedCount += 1
			end
			if chroma then
				chromaCount += 1
			end
			local biome = tostring(def.biome or "Foret")
			if biomeCounts[biome] == nil then
				biomeCounts[biome] = { biome = biome, name = BIOME_NAMES[biome] or biome, discovered = 0, total = 0 }
			end
			biomeCounts[biome].total += 1
			if discovered then
				biomeCounts[biome].discovered += 1
			end
			table.insert(species, {
				id = def.id,
				name = tostring(def.name or def.id),
				biome = biome,
				biomeName = BIOME_NAMES[biome] or biome,
				rarity = tostring(def.rarity or "Common"),
				rarityLabel = BestiaryViewModel.rarityLabel(def.rarity),
				zone = tostring(def.zone or biome),
				anecdote = tostring(def.anecdote or ""),
				state = state,
				discovered = discovered,
				tamed = tamed,
				chroma = chroma,
				chromaDiscovered = chromaDiscovered,
				chromaTamed = chromaTamed,
				chromaCount = chromaCountValue,
				count = count,
			})
		end
	end
	table.sort(species, function(a: any, b: any): boolean
		local orderA = table.find(BIOME_ORDER, a.biome) or 99
		local orderB = table.find(BIOME_ORDER, b.biome) or 99
		if orderA ~= orderB then
			return orderA < orderB
		end
		return a.id < b.id
	end)
	local biomeList: { any } = {}
	for _, biome in BIOME_ORDER do
		local info = biomeCounts[biome]
		if info ~= nil then
			info.text = string.format("%s : %d/%d", info.name, info.discovered, info.total)
			table.insert(biomeList, info)
		end
	end
	for biome, info in biomeCounts do
		if table.find(BIOME_ORDER, biome) == nil then
			info.text = string.format("%s : %d/%d", info.name, info.discovered, info.total)
			table.insert(biomeList, info)
		end
	end
	return {
		species = species,
		total = total,
		discoveredCount = discoveredCount,
		tamedCount = tamedCount,
		chromaCount = chromaCount,
		biomeCounts = biomeList,
	}
end

-- Sanitises a network payload into the render model. Undiscovered species hide their anecdote
-- and show "???" as name; discovered ones show their real name.
function BestiaryViewModel.fromPayload(payload: any): View
	local rawSpecies: { any } = {}
	if type(payload) == "table" and type(payload.species) == "table" then
		for _, entry in payload.species do
			if type(entry) == "table" and type(entry.id) == "string" then
				table.insert(rawSpecies, entry)
			end
		end
	end
	local species: { SpeciesView } = {}
	local discoveredCount = 0
	local tamedCount = 0
	local chromaCount = 0
	for _, entry in rawSpecies do
		local state = if type(entry.state) == "string" and STATE_LABELS[entry.state] ~= nil
			then entry.state
			else "unknown"
		local discovered = entry.discovered == true or state ~= "unknown"
		local tamed = entry.tamed == true or state == "tamed"
		local chroma = entry.chroma == true or state == "chroma"
		local chromaTamed = entry.chromaTamed == true
		if chroma then
			state = "chroma"
			discovered = true
			tamed = tamed or chromaTamed
		elseif tamed then
			state = "tamed"
			discovered = true
		elseif discovered then
			state = "discovered"
		else
			state = "unknown"
		end
		if discovered then
			discoveredCount += 1
		end
		if tamed then
			tamedCount += 1
		end
		if chroma then
			chromaCount += 1
		end
		local realName = if type(entry.name) == "string" and entry.name ~= "" then entry.name else entry.id
		table.insert(species, {
			id = entry.id,
			name = realName,
			biome = tostring(entry.biome or "Foret"),
			biomeName = if type(entry.biomeName) == "string"
				then entry.biomeName
				else (BIOME_NAMES[entry.biome] or tostring(entry.biome or "")),
			rarity = tostring(entry.rarity or "Common"),
			rarityLabel = if type(entry.rarityLabel) == "string"
				then entry.rarityLabel
				else BestiaryViewModel.rarityLabel(entry.rarity),
			zone = if type(entry.zone) == "string" then entry.zone else "",
			anecdote = if discovered and type(entry.anecdote) == "string" then entry.anecdote else "",
			state = state,
			stateLabel = STATE_LABELS[state],
			discovered = discovered,
			tamed = tamed,
			chroma = chroma,
			chromaDiscovered = entry.chromaDiscovered == true or chroma,
			chromaTamed = chromaTamed,
			chromaCount = math.max(0, math.floor(tonumber(entry.chromaCount) or 0)),
			count = math.max(0, math.floor(tonumber(entry.count) or 0)),
			hidden = not discovered,
			displayName = if discovered then realName else "???",
		})
	end
	table.sort(species, function(a: any, b: any): boolean
		local orderA = table.find(BIOME_ORDER, a.biome) or 99
		local orderB = table.find(BIOME_ORDER, b.biome) or 99
		if orderA ~= orderB then
			return orderA < orderB
		end
		return a.id < b.id
	end)
	local biomeCounts: { any } = {}
	if type(payload) == "table" and type(payload.biomeCounts) == "table" then
		for _, info in payload.biomeCounts do
			if type(info) == "table" and type(info.biome) == "string" then
				local discovered = math.max(0, math.floor(tonumber(info.discovered) or 0))
				local total = math.max(0, math.floor(tonumber(info.total) or 0))
				local name = if type(info.name) == "string" then info.name else (BIOME_NAMES[info.biome] or info.biome)
				table.insert(biomeCounts, {
					biome = info.biome,
					name = name,
					discovered = discovered,
					total = total,
					text = string.format("%s : %d/%d", name, discovered, total),
				})
			end
		end
	end
	local total = #species
	local completionText = string.format("%d/%d espèces découvertes", discoveredCount, total)
	return {
		species = species,
		total = total,
		discoveredCount = discoveredCount,
		tamedCount = tamedCount,
		chromaCount = chromaCount,
		countsText = string.format(
			"Découverts %d/%d · Apprivoisés %d · Chroma %d",
			discoveredCount,
			total,
			tamedCount,
			chromaCount
		),
		biomeCounts = biomeCounts,
		completionText = completionText,
	}
end

function BestiaryViewModel.stateLabel(state: string?): string
	if type(state) == "string" and STATE_LABELS[state] ~= nil then
		return STATE_LABELS[state]
	end
	return STATE_LABELS.unknown
end

function BestiaryViewModel.sortKey(state: string): number
	return STATE_ORDER[state] or 99
end

return table.freeze(BestiaryViewModel)
