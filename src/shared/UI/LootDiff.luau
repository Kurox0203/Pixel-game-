--!strict
-- BLOCK EXPRESS — loot summary diff for the phase 8 Écran de butin. Compares the UI snapshot
-- saved before an expedition with the snapshot received back at the station: resources gained,
-- XP, expeditions, chests, tames, new blueprints/cores. Pure Luau.

export type Entry = { kind: string, id: string, amount: number }

export type Summary = {
	resources: { Entry },
	items: { Entry },
	xp: number,
	expeditions: number,
	chests: number,
	tames: number,
	hasLoot: boolean,
}

local LootDiff: any = {}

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

local function numberAt(tbl: any, key: string): number
	if type(tbl) ~= "table" then
		return 0
	end
	local value = tbl[key]
	if type(value) == "number" and value == value then
		return value
	end
	return 0
end

local function addItemDelta(entries: { Entry }, before: any, after: any, kind: string)
	if type(after) ~= "table" then
		return
	end
	for id, value in after do
		local countAfter = if type(value) == "number" then value elseif value == true then 1 else 0
		local countBefore = 0
		if type(before) == "table" then
			local previous = before[id]
			countBefore = if type(previous) == "number" then previous elseif previous == true then 1 else 0
		end
		local delta = countAfter - countBefore
		if delta > 0 then
			table.insert(entries, { kind = kind, id = id, amount = delta })
		end
	end
end

function LootDiff.summary(before: any, after: any): Summary
	local summary: Summary = {
		resources = {},
		items = {},
		xp = 0,
		expeditions = 0,
		chests = 0,
		tames = 0,
		hasLoot = false,
	}
	if type(after) ~= "table" then
		return summary
	end
	local beforeResources = if type(before) == "table" then before.resources else nil
	local afterResources = if type(after) == "table" then after.resources else nil
	for _, id in RESOURCE_IDS do
		local delta = numberAt(afterResources, id) - numberAt(beforeResources, id)
		if delta > 0 then
			table.insert(summary.resources, { kind = "resource", id = id, amount = delta })
		end
	end
	local beforeItems = if type(before) == "table" then before.items else nil
	local afterItems = if type(after) == "table" then after.items else nil
	for _, key in { "baits", "seeds", "cores" } do
		local beforeBucket = if type(beforeItems) == "table" then beforeItems[key] else nil
		local afterBucket = if type(afterItems) == "table" then afterItems[key] else nil
		addItemDelta(summary.items, beforeBucket, afterBucket, key)
	end
	if type(afterItems) == "table" and type(afterItems.blueprints) == "table" then
		local beforeBlueprints = if type(beforeItems) == "table" and type(beforeItems.blueprints) == "table"
			then beforeItems.blueprints
			else {}
		for id, owned in afterItems.blueprints do
			if owned == true and beforeBlueprints[id] ~= true then
				table.insert(summary.items, { kind = "blueprint", id = id, amount = 1 })
			end
		end
	end
	local afterStats = if type(after) == "table" then after.stats else nil
	local beforeStats = if type(before) == "table" then before.stats else nil
	summary.expeditions = math.max(0, numberAt(afterStats, "expeditions") - numberAt(beforeStats, "expeditions"))
	summary.chests = math.max(0, numberAt(afterStats, "chests") - numberAt(beforeStats, "chests"))
	summary.tames = math.max(0, numberAt(afterStats, "tames") - numberAt(beforeStats, "tames"))
	summary.xp = math.max(0, numberAt(after.progression, "xp") - numberAt(before.progression, "xp"))
	summary.hasLoot = #summary.resources > 0
		or #summary.items > 0
		or summary.xp > 0
		or summary.chests > 0
		or summary.tames > 0
	return summary
end

return table.freeze(LootDiff)
