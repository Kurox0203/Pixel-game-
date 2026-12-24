--!strict
-- BLOCK EXPRESS — pure garden rules (phase 6, GDD part 2 § 6.3).
-- The Jardin wagon (blueprint from "La Serre du convoi") gives 4 plots, 5 at N2, 6 at N3.
-- Plant one owned seed per plot; a planted plot becomes ready after the next completed
-- expedition (profile.stats.expeditions >= plantedExpedition + 1). Harvest grants
-- [resourceId ×6] plus GraineDeSylve ×2 and frees the plot. Seeds are stored as booleans
-- (legacy v1) or counts.
-- No Roblox APIs.

export type SeedDef = {
	id: string,
	name: string,
	resourceId: string,
	resourceName: string,
	seedName: string,
}

local SEEDS: { SeedDef } = {
	{
		id = "GraineDeSylve",
		name = "Graine de Sylve",
		resourceId = "BoisDeSylve",
		resourceName = "Bois de Sylve",
		seedName = "Graine de Sylve",
	},
	{
		id = "GraineDAmbre",
		name = "Graine d'Ambre",
		resourceId = "EclatDAmbre",
		resourceName = "Éclat d'Ambre",
		seedName = "Graine d'Ambre",
	},
	{
		id = "GraineDeGivre",
		name = "Graine de Givre",
		resourceId = "GlaceBleue",
		resourceName = "Glace Bleue",
		seedName = "Graine de Givre",
	},
	{
		id = "GraineDEther",
		name = "Graine d'Éther",
		resourceId = "EtherLeger",
		resourceName = "Éther Léger",
		seedName = "Graine d'Éther",
	},
	{
		id = "GraineDeBraise",
		name = "Graine de Braise",
		resourceId = "BraiseVive",
		resourceName = "Braise Vive",
		seedName = "Graine de Braise",
	},
}

local GardenRules: any = {}

GardenRules.SEEDS = SEEDS
GardenRules.SEED_BY_ID = {}
for _, def in SEEDS do
	GardenRules.SEED_BY_ID[def.id] = def
end
GardenRules.HARVEST_RESOURCE = "BoisDeSylve"
GardenRules.HARVEST_AMOUNT = 6
GardenRules.HARVEST_SEED_ID = "GraineDeSylve"
GardenRules.HARVEST_SEED_AMOUNT = 2
GardenRules.MAX_PLOTS = 6

function GardenRules.seedCount(raw: any): number
	if raw == true then
		return 1
	end
	if type(raw) == "number" and raw == raw and raw > 0 then
		return math.floor(raw)
	end
	return 0
end

function GardenRules.seedDef(seedId: string): SeedDef?
	if type(seedId) ~= "string" then
		return nil
	end
	return GardenRules.SEED_BY_ID[seedId]
end

function GardenRules.seedsView(profile: any): { any }
	local out: { any } = {}
	if type(profile) ~= "table" or type(profile.items) ~= "table" or type(profile.items.seeds) ~= "table" then
		return out
	end
	for _, def in SEEDS do
		local count = GardenRules.seedCount(profile.items.seeds[def.id])
		if count > 0 then
			table.insert(out, {
				id = def.id,
				name = def.name,
				count = count,
				resourceId = def.resourceId,
				resourceName = def.resourceName,
			})
		end
	end
	return out
end

function GardenRules.addSeeds(profile: any, seedId: string, amount: number): boolean
	if type(profile) ~= "table" then
		return false
	end
	if type(profile.items) ~= "table" then
		profile.items = {}
	end
	if type(profile.items.seeds) ~= "table" then
		profile.items.seeds = {}
	end
	local add = math.max(0, math.floor(tonumber(amount) or 0))
	if add <= 0 then
		return false
	end
	local existing = profile.items.seeds[seedId]
	if existing == true then
		profile.items.seeds[seedId] = 1 + add
	else
		profile.items.seeds[seedId] = math.max(0, math.floor(tonumber(existing) or 0)) + add
	end
	return true
end

local function consumeSeed(profile: any, seedId: string): boolean
	if type(profile.items.seeds) ~= "table" then
		return false
	end
	local raw = profile.items.seeds[seedId]
	local count = GardenRules.seedCount(raw)
	if count <= 0 then
		return false
	end
	local left = count - 1
	if left <= 0 then
		profile.items.seeds[seedId] = nil
	else
		profile.items.seeds[seedId] = left
	end
	return true
end

function GardenRules.maxPlots(profile: any): number
	if type(profile) ~= "table" then
		return 0
	end
	local wagon = profile.wagons and profile.wagons.jardin
	if type(wagon) ~= "table" or wagon.owned ~= true then
		return 0
	end
	local level = math.floor(tonumber(wagon.level) or 1)
	if level >= 3 then
		return 6
	elseif level >= 2 then
		return 5
	end
	return 4
end

function GardenRules.expeditionCount(profile: any): number
	if type(profile) ~= "table" or type(profile.stats) ~= "table" then
		return 0
	end
	return math.max(0, math.floor(tonumber(profile.stats.expeditions) or 0))
end

function GardenRules.ensurePlots(profile: any): { any }
	if type(profile.garden) ~= "table" then
		profile.garden = {}
	end
	if type(profile.garden.plots) ~= "table" then
		profile.garden.plots = {}
	end
	local plots = profile.garden.plots
	for index = 1, GardenRules.MAX_PLOTS do
		local raw = plots[index]
		if type(raw) ~= "table" then
			raw = { seedId = "", readyExpedition = 0 }
			plots[index] = raw
		end
		if type(raw.seedId) ~= "string" or GardenRules.seedDef(raw.seedId) == nil then
			raw.seedId = ""
			raw.readyExpedition = 0
		else
			raw.readyExpedition = math.max(0, math.floor(tonumber(raw.readyExpedition) or 0))
		end
	end
	return plots
end

local function plotView(profile: any, index: number, raw: any, atStation: boolean): any
	local owned = GardenRules.maxPlots(profile)
	if index > owned then
		return {
			index = index,
			seedId = nil,
			seedName = "",
			resourceId = nil,
			status = "locked",
			readyExpedition = 0,
			label = string.format("Parcelle %d — verrouillée", index),
			canPlant = false,
			canHarvest = false,
		}
	end
	if raw.seedId == nil or raw.seedId == "" then
		return {
			index = index,
			seedId = nil,
			seedName = "",
			resourceId = nil,
			status = "empty",
			readyExpedition = 0,
			label = string.format("Parcelle %d — vide", index),
			canPlant = atStation,
			canHarvest = false,
		}
	end
	local def = GardenRules.seedDef(raw.seedId)
	local readyAt = raw.readyExpedition
	local ready = GardenRules.expeditionCount(profile) >= readyAt and readyAt > 0
	return {
		index = index,
		seedId = raw.seedId,
		seedName = if def ~= nil then def.name else raw.seedId,
		resourceId = if def ~= nil then def.resourceId else nil,
		status = if ready then "ready" else "growing",
		readyExpedition = readyAt,
		label = if ready
			then string.format("%s — prête à récolter", if def ~= nil then def.name else raw.seedId)
			else string.format("%s — pousse (expédition suivante)", if def ~= nil then def.name else raw.seedId),
		canPlant = false,
		canHarvest = ready and atStation,
	}
end

-- Checks whether a seed can be planted in a plot. Returns (ok, reason).
function GardenRules.canPlant(profile: any, plotIndex: number, seedId: string, atStation: boolean): (boolean, string?)
	if type(profile) ~= "table" then
		return false, "not_ready"
	end
	local owned = GardenRules.maxPlots(profile)
	if owned <= 0 then
		return false, "no_wagon"
	end
	if not atStation then
		return false, "wrong_station"
	end
	if type(plotIndex) ~= "number" or plotIndex ~= math.floor(plotIndex) or plotIndex < 1 or plotIndex > owned then
		return false, "invalid_plot"
	end
	local plots = GardenRules.ensurePlots(profile)
	local plot = plots[plotIndex]
	if plot.seedId ~= nil and plot.seedId ~= "" then
		return false, "plot_occupied"
	end
	if GardenRules.seedDef(seedId) == nil then
		return false, "unknown_seed"
	end
	if GardenRules.seedCount(profile.items and profile.items.seeds and profile.items.seeds[seedId]) <= 0 then
		return false, "missing_seed"
	end
	return true, nil
end

-- Plants a seed: consumes one seed, records the current expedition count. Atomic.
function GardenRules.plant(profile: any, plotIndex: number, seedId: string, atStation: boolean): any
	local ok, reason = GardenRules.canPlant(profile, plotIndex, seedId, atStation)
	if not ok then
		return { ok = false, reason = reason }
	end
	if not consumeSeed(profile, seedId) then
		return { ok = false, reason = "missing_seed" }
	end
	local plots = GardenRules.ensurePlots(profile)
	local plot = plots[plotIndex]
	plot.seedId = seedId
	plot.readyExpedition = GardenRules.expeditionCount(profile) + 1
	local def = GardenRules.seedDef(seedId)
	return {
		ok = true,
		reason = nil,
		plotIndex = plotIndex,
		seedId = seedId,
		seedName = if def ~= nil then def.name else seedId,
		readyExpedition = plot.readyExpedition,
	}
end

function GardenRules.canHarvest(profile: any, plotIndex: number, atStation: boolean): (boolean, string?)
	if type(profile) ~= "table" then
		return false, "not_ready"
	end
	local owned = GardenRules.maxPlots(profile)
	if owned <= 0 then
		return false, "no_wagon"
	end
	if not atStation then
		return false, "wrong_station"
	end
	if type(plotIndex) ~= "number" or plotIndex ~= math.floor(plotIndex) or plotIndex < 1 or plotIndex > owned then
		return false, "invalid_plot"
	end
	local plots = GardenRules.ensurePlots(profile)
	local plot = plots[plotIndex]
	if plot.seedId == nil or plot.seedId == "" then
		return false, "empty"
	end
	local readyAt = plot.readyExpedition
	if readyAt <= 0 or GardenRules.expeditionCount(profile) < readyAt then
		return false, "not_ready"
	end
	return true, nil
end

-- Harvests a ready plot: clears it, adds seeds [resourceId ×6] and GraineDeSylve ×2. Atomic.
function GardenRules.harvest(profile: any, plotIndex: number, atStation: boolean): any
	local ok, reason = GardenRules.canHarvest(profile, plotIndex, atStation)
	if not ok then
		return { ok = false, reason = reason }
	end
	local plots = GardenRules.ensurePlots(profile)
	local plot = plots[plotIndex]
	local seedId = plot.seedId
	local def = GardenRules.seedDef(seedId)
	local resourceId = if def ~= nil then def.resourceId else "BoisDeSylve"
	plot.seedId = ""
	plot.readyExpedition = 0
	if type(profile.resources) ~= "table" then
		profile.resources = {}
	end
	profile.resources[resourceId] = math.max(0, math.floor(tonumber(profile.resources[resourceId]) or 0))
		+ GardenRules.HARVEST_AMOUNT
	GardenRules.addSeeds(profile, GardenRules.HARVEST_SEED_ID, GardenRules.HARVEST_SEED_AMOUNT)
	return {
		ok = true,
		reason = nil,
		plotIndex = plotIndex,
		seedId = seedId,
		seedName = if def ~= nil then def.name else tostring(seedId),
		resourceId = resourceId,
		resourceName = if def ~= nil then def.resourceName else resourceId,
		amount = GardenRules.HARVEST_AMOUNT,
		seedRewardId = GardenRules.HARVEST_SEED_ID,
		seedRewardAmount = GardenRules.HARVEST_SEED_AMOUNT,
	}
end

function GardenRules.view(profile: any, atStation: boolean): any
	local owned = GardenRules.maxPlots(profile)
	local plots = GardenRules.ensurePlots(profile)
	local views: { any } = {}
	for index = 1, GardenRules.MAX_PLOTS do
		table.insert(views, plotView(profile, index, plots[index], atStation))
	end
	return {
		hasWagon = owned > 0,
		wagonLevel = if type(profile) == "table"
				and type(profile.wagons) == "table"
				and type(profile.wagons.jardin) == "table"
			then math.max(1, math.floor(tonumber(profile.wagons.jardin.level) or 1))
			else 0,
		maxPlots = owned,
		phase = if atStation then "Station" else "Travel",
		atStation = atStation,
		expeditions = GardenRules.expeditionCount(profile),
		seeds = GardenRules.seedsView(profile),
		plots = views,
	}
end

return table.freeze(GardenRules)
