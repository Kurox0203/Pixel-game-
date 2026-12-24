--!strict
-- BLOCK EXPRESS — inventory view model (phase 8, GDD part 4 § 10 Inventaire): 3 tabs
-- (Ressources / Objets / Plans), 4 columns on desktop and 3 on mobile, cargo gauge, sorting,
-- detail entry. Pure Luau over the sanitized UI snapshot.

export type Entry = {
	id: string,
	tab: string,
	nameKey: string,
	iconId: string,
	count: number,
	categoryKey: string,
	usageKey: string,
	placeable: boolean,
	descriptionKey: string?,
}

local RESOURCE_IDS = {
	"BoisDeSylve",
	"Sporange",
	"FibreDeMousse",
	"SeveCristalline",
	"SableDeVerre",
	"EclatDAmbre",
	"EclatDeQuartz",
	"CoeurDeSoleil",
	"GlaceBleue",
	"NeigeTassee",
	"MineraiDeGivre",
	"EclatDAurore",
	"BoisFlottant",
	"PlumeDeNuage",
	"EtherLeger",
	"EclatDEtoile",
	"Basalte",
	"Soufre",
	"BraiseVive",
	"CoeurDeMagma",
}

local BAITS = {
	"AppatDeSylve",
	"AppatRoyalDeSylve",
	"AppatMineral",
	"AppatRoyalMineral",
	"AppatDeGivre",
	"AppatRoyalDeGivre",
	"AppatDEther",
	"AppatRoyalDEther",
	"AppatDeBraise",
	"AppatRoyalDeBraise",
}

local SEEDS = { "GraineDeSylve", "GraineDAmbre", "GraineDeGivre", "GraineDEther", "GraineDeBraise" }
local CORES = { "NoyauDeSylve", "NoyauDAmbre", "NoyauDeGivre", "NoyauDEther", "NoyauDeBraise" }
local BLUEPRINTS = { "Stockage", "Laboratoire", "Jardin", "Exposition" }

local InventoryView: any = {}

InventoryView.TABS = { "resources", "items", "blueprints" }
InventoryView.RESOURCE_IDS = RESOURCE_IDS

local function countOf(bucket: any, id: string): number
	if type(bucket) ~= "table" then
		return 0
	end
	local value = bucket[id]
	if type(value) == "number" and value == value then
		return math.max(0, math.floor(value))
	end
	if value == true then
		return 1
	end
	return 0
end

local function resourceEntry(id: string, count: number): Entry
	return {
		id = id,
		tab = "resources",
		nameKey = "res." .. id,
		iconId = id,
		count = count,
		categoryKey = "inventory.categoryResource",
		usageKey = "inventory.usageResource",
		placeable = false,
	}
end

local function itemEntry(id: string, count: number, kind: string): Entry
	if kind == "tool" then
		local tier = math.clamp(math.floor(count), 0, 3)
		local tierId = "tool" .. tostring(tier)
		return {
			id = tierId,
			tab = "items",
			nameKey = "item." .. tierId,
			iconId = "item_hammer",
			count = 1,
			categoryKey = "inventory.categoryTool",
			usageKey = "inventory.usageTool",
			placeable = false,
		}
	end
	if kind == "bait" then
		return {
			id = id,
			tab = "items",
			nameKey = "item." .. id,
			iconId = "item_bait",
			count = count,
			categoryKey = "inventory.categoryBait",
			usageKey = "inventory.usageBait",
			placeable = true,
		}
	end
	if kind == "seed" then
		return {
			id = id,
			tab = "items",
			nameKey = "item." .. id,
			iconId = "item_seed",
			count = count,
			categoryKey = "inventory.categorySeed",
			usageKey = "inventory.usageSeed",
			placeable = true,
		}
	end
	if kind == "blueprint" then
		return {
			id = id,
			tab = "blueprints",
			nameKey = "item." .. id,
			iconId = "nav_inventory",
			count = count,
			categoryKey = "inventory.categoryBlueprint",
			usageKey = "inventory.usageBlueprint",
			placeable = false,
		}
	end
	return {
		id = id,
		tab = "items",
		nameKey = "item." .. id,
		iconId = "rarity_legendary",
		count = count,
		categoryKey = "inventory.categoryCore",
		usageKey = "inventory.usageCore",
		placeable = false,
	}
end

function InventoryView.cargo(snapshot: any): { used: number, capacity: number }
	local cargo = if type(snapshot) == "table" then snapshot.cargo else nil
	if type(cargo) ~= "table" then
		return { used = 0, capacity = 150 }
	end
	local used = if type(cargo.used) == "number" then cargo.used else 0
	local capacity = if type(cargo.capacity) == "number" and cargo.capacity > 0 then cargo.capacity else 150
	return { used = math.max(0, used), capacity = capacity }
end

function InventoryView.entries(snapshot: any, tab: string, sortMode: string?): { Entry }
	local list: { Entry } = {}
	if type(snapshot) ~= "table" then
		return list
	end
	if tab == "items" then
		local items = if type(snapshot.items) == "table" then snapshot.items else {}
		table.insert(list, itemEntry("tool", countOf(items, "toolTier"), "tool"))
		local baits = if type(items.baits) == "table" then items.baits else {}
		for _, id in BAITS do
			local count = countOf(baits, id)
			if count > 0 then
				table.insert(list, itemEntry(id, count, "bait"))
			end
		end
		local seeds = if type(items.seeds) == "table" then items.seeds else {}
		for _, id in SEEDS do
			local count = countOf(seeds, id)
			if count > 0 then
				table.insert(list, itemEntry(id, count, "seed"))
			end
		end
		local cores = if type(items.cores) == "table" then items.cores else {}
		for _, id in CORES do
			local count = countOf(cores, id)
			if count > 0 then
				table.insert(list, itemEntry(id, count, "core"))
			end
		end
	elseif tab == "blueprints" then
		local items = if type(snapshot.items) == "table" then snapshot.items else {}
		local blueprints = if type(items.blueprints) == "table" then items.blueprints else {}
		for _, id in BLUEPRINTS do
			local owned = blueprints[id] == true or blueprints[id] == 1
			if owned then
				table.insert(list, itemEntry(id, 1, "blueprint"))
			end
		end
		for id, owned in blueprints do
			if table.find(BLUEPRINTS, id) == nil and (owned == true or owned == 1) then
				table.insert(list, itemEntry(id, 1, "blueprint"))
			end
		end
	else
		local resources = if type(snapshot.resources) == "table" then snapshot.resources else {}
		for _, id in RESOURCE_IDS do
			table.insert(list, resourceEntry(id, countOf(resources, id)))
		end
	end
	if sortMode == "count" then
		table.sort(list, function(a: Entry, b: Entry): boolean
			if a.count == b.count then
				return a.id < b.id
			end
			return a.count > b.count
		end)
	else
		table.sort(list, function(a: Entry, b: Entry): boolean
			return a.id < b.id
		end)
	end
	return list
end

function InventoryView.pageCount(entries: { Entry }, pageSize: number): number
	local size = math.max(1, math.floor(pageSize or 1))
	return math.max(1, math.ceil(#entries / size))
end

function InventoryView.page(entries: { Entry }, page: number, pageSize: number): { Entry }
	local size = math.max(1, math.floor(pageSize or 1))
	local current = math.max(1, math.floor(page or 1))
	local start = (current - 1) * size + 1
	local result: { Entry } = {}
	for index = start, math.min(#entries, start + size - 1) do
		table.insert(result, entries[index])
	end
	return result
end

return table.freeze(InventoryView)
