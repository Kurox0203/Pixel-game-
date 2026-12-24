--!strict
-- BLOCK EXPRESS — illustrated biome map view model (phase 8, GDD part 4 § 10 Carte des biomes):
-- 5 nodes linked by the main rail, locked/unlocked state, resource and Echo previews, access
-- conditions and the currently chosen destination. Pure Luau.

export type MapNode = {
	id: string,
	nameKey: string,
	x: number,
	y: number,
	tone: string,
	unlocked: boolean,
	playable: boolean,
	resources: { string },
	echoes: { string },
	coreId: string?,
	ticketId: string?,
	conditionKey: string,
}

export type Segment = { from: string, to: string, fromX: number, fromY: number, toX: number, toY: number }

local NODE_DEFS: { any } = {
	{
		id = "Foret",
		nameKey = "biome.Foret",
		x = 0.16,
		y = 0.62,
		tone = "nature",
		resources = { "BoisDeSylve", "Sporange", "FibreDeMousse", "SeveCristalline" },
		echoes = { "Sporrin", "Brindille", "Chantelune", "Sylvocorne", "Moussarbre" },
		conditionKey = "map.conditionOpen",
	},
	{
		id = "Desert",
		nameKey = "biome.Desert",
		x = 0.34,
		y = 0.3,
		tone = "crystal",
		resources = { "SableDeVerre", "EclatDAmbre", "EclatDeQuartz", "CoeurDeSoleil" },
		echoes = { "Sablix", "Cristou", "Miragelle", "Dunodon", "Solarion" },
		coreId = "NoyauDeSylve",
		ticketId = "BilletDesDunes",
		conditionKey = "map.conditionCoreTicket",
	},
	{
		id = "RoyaumeGlace",
		nameKey = "biome.RoyaumeGlace",
		x = 0.53,
		y = 0.58,
		tone = "ice",
		resources = { "GlaceBleue", "NeigeTassee", "MineraiDeGivre", "EclatDAurore" },
		echoes = { "Floconne", "Givri", "Givrelin", "Yétika", "Stellacorne" },
		coreId = "NoyauDAmbre",
		ticketId = "BilletDeGivre",
		conditionKey = "map.conditionCoreTicket",
	},
	{
		id = "IlesCelestes",
		nameKey = "biome.IlesCelestes",
		x = 0.72,
		y = 0.28,
		tone = "sky",
		resources = { "BoisFlottant", "PlumeDeNuage", "EtherLeger", "EclatDEtoile" },
		echoes = { "Nuagibus", "Zéphyrin", "Astroblou", "Aérocerf", "Éthérion" },
		coreId = "NoyauDeGivre",
		ticketId = "BilletDesNuages",
		conditionKey = "map.conditionCoreTicket",
	},
	{
		id = "MondeVolcanique",
		nameKey = "biome.MondeVolcanique",
		x = 0.86,
		y = 0.66,
		tone = "fire",
		resources = { "Basalte", "Soufre", "BraiseVive", "CoeurDeMagma" },
		echoes = { "Brasix", "Brasio", "Pyrofée", "Magmarok", "Volkanos" },
		coreId = "NoyauDEther",
		ticketId = "BilletDeBraise",
		conditionKey = "map.conditionCoreTicket",
	},
}

local BiomeMapView: any = {}

function BiomeMapView.nodes(snapshot: any): { MapNode }
	local unlocks = if type(snapshot) == "table" and type(snapshot.unlocks) == "table"
		then snapshot.unlocks.biomes
		else nil
	local nodes: { MapNode } = {}
	for _, def in NODE_DEFS do
		local unlocked = def.id == "Foret" or (type(unlocks) == "table" and unlocks[def.id] == true)
		local playable = true
		local conditionKey = def.conditionKey
		if unlocked then
			conditionKey = "map.conditionOpen"
		end
		table.insert(nodes, {
			id = def.id,
			nameKey = def.nameKey,
			x = def.x,
			y = def.y,
			tone = def.tone,
			unlocked = unlocked,
			playable = playable,
			resources = table.clone(def.resources),
			echoes = if #def.echoes > 0 then table.clone(def.echoes) else { "5 Échos" },
			coreId = def.coreId,
			ticketId = def.ticketId,
			conditionKey = conditionKey,
		})
	end
	return nodes
end

function BiomeMapView.segments(nodes: { MapNode }): { Segment }
	local segments: { Segment } = {}
	for index = 1, #nodes - 1 do
		local a = nodes[index]
		local b = nodes[index + 1]
		table.insert(segments, {
			from = a.id,
			to = b.id,
			fromX = a.x,
			fromY = a.y,
			toX = b.x,
			toY = b.y,
		})
	end
	return segments
end

function BiomeMapView.get(nodes: { MapNode }, id: string): MapNode?
	for _, node in nodes do
		if node.id == id then
			return node
		end
	end
	return nil
end

function BiomeMapView.canChoose(node: MapNode?, isChief: boolean): (boolean, string?)
	if node == nil then
		return false, "unknown_biome"
	end
	if not node.unlocked then
		return false, "locked"
	end
	if not isChief then
		return false, "chief_only"
	end
	return true, nil
end

return table.freeze(BiomeMapView)
