--!strict
-- BLOCK EXPRESS — biome definitions (phase 3). Pure Luau: no Roblox APIs, so it loads under Lune
-- (unit tests) and Roblox (shared module). The Forêt island is a hand-designed 160 x 160 stud
-- plan: a 20 x 20 grid of 8-stud voxel columns, a flat central clearing for gameplay props, a
-- raised rocky rim and four corner peaks. Levels: '.' = 0, '1' = +4 studs, '2' = +8 studs.

export type Point = { x: number, y: number, z: number }

export type IslandPlan = {
	width: number,
	depth: number,
	cell: number,
	grid: number,
	center: Point,
	levelHeight: number,
	heightPlan: { string },
}

export type ResourceDef = {
	id: string,
	name: string,
	rare: boolean,
	color: { number },
	nodeName: string,
	position: Point,
}

export type CoopVeinDef = {
	partName: string,
	name: string,
	resourceId: string,
	resourceName: string,
	position: Point,
}

export type ChestDef = {
	id: string,
	kind: string,
	name: string,
	hidden: boolean,
	position: Point,
}

export type TotemDef = {
	index: number,
	partName: string,
	position: Point,
}

export type ExtraMechanismDef = {
	kind: string,
	count: number,
	partNames: { string },
	positions: { Point },
	promptName: string,
}

export type BiomeDef = {
	id: string,
	name: string,
	island: IslandPlan,
	resources: { ResourceDef },
	coopVein: CoopVeinDef,
	chests: { ChestDef },
	totems: { TotemDef },
	vault: Point,
	moussarbre: Point,
	returnBoard: Point,
	dock: Point,
	clearing: { x: number, z: number, radius: number },
	hiddenClearing: { x: number, z: number, radius: number },
	stream: { from: Point, to: Point },
	waterfall: Point,
	extraMechanism: ExtraMechanismDef?,
}

local ISLAND_WIDTH = 160
local ISLAND_DEPTH = 160
local ISLAND_CELL = 8
local ISLAND_GRID = 20
local ISLAND_LEVEL_HEIGHT = 4

-- 20 rows (z, north to south) of 20 characters (x, west to east).
-- Row 0 is all rim, rows 1 and 18 keep the west/east rim, rows 2..17 are the flat clearing.
local HEIGHT_PLAN = {
	"22111111111111111122",
	"21111111111111111112",
	"1..................1",
	"1..................1",
	"1..................1",
	"1..................1",
	"1..................1",
	"1..................1",
	"1..................1",
	"1..................1",
	"1..................1",
	"1..................1",
	"1..................1",
	"1..................1",
	"1..................1",
	"1..................1",
	"1..................1",
	"1..................1",
	"21111111111111111112",
	"22111111111111111122",
}

local CENTER = { x = 44, y = 5, z = 600 }

local FOREST: BiomeDef = {
	id = "Foret",
	name = "Forêt de Sylve",
	island = {
		width = ISLAND_WIDTH,
		depth = ISLAND_DEPTH,
		cell = ISLAND_CELL,
		grid = ISLAND_GRID,
		center = CENTER,
		levelHeight = ISLAND_LEVEL_HEIGHT,
		heightPlan = HEIGHT_PLAN,
	},
	resources = {
		{
			id = "BoisDeSylve",
			name = "Bois de Sylve",
			rare = false,
			color = { 150, 108, 66 },
			nodeName = "Node_BoisDeSylve",
			position = { x = 28, y = 7, z = 584 },
		},
		{
			id = "Sporange",
			name = "Sporange",
			rare = false,
			color = { 235, 140, 72 },
			nodeName = "Node_Sporange",
			position = { x = 36, y = 7, z = 616 },
		},
		{
			id = "FibreDeMousse",
			name = "Fibre de Mousse",
			rare = false,
			color = { 104, 160, 96 },
			nodeName = "Node_FibreDeMousse",
			position = { x = 56, y = 7, z = 584 },
		},
		{
			id = "SeveCristalline",
			name = "Sève Cristalline",
			rare = true,
			color = { 110, 220, 210 },
			nodeName = "Node_SeveCristalline",
			position = { x = 66, y = 7, z = 612 },
		},
	},
	coopVein = {
		partName = "CoopVein",
		name = "Grande veine",
		resourceId = "SeveCristalline",
		resourceName = "Sève Cristalline",
		position = { x = 48, y = 7, z = 600 },
	},
	chests = {
		{
			id = "Chest",
			kind = "path",
			name = "Coffre du chemin",
			hidden = false,
			position = { x = 38, y = 6.5, z = 592 },
		},
		{
			id = "ChestHidden",
			kind = "hidden",
			name = "Coffre caché",
			hidden = true,
			position = { x = 70, y = 6.5, z = 630 },
		},
	},
	-- Secret de la Sylve: 3 totems in the hidden clearing cost 1 Sève Cristalline each and open
	-- the Vault, which wakes Moussarbre and awards the Noyau de Sylve.
	totems = {
		{ index = 1, partName = "Totem_1", position = { x = 70, y = 7, z = 618 } },
		{ index = 2, partName = "Totem_2", position = { x = 80, y = 7, z = 616 } },
		{ index = 3, partName = "Totem_3", position = { x = 90, y = 7, z = 618 } },
	},
	vault = { x = 80, y = 7, z = 634 },
	moussarbre = { x = 80, y = 8, z = 640 },
	returnBoard = { x = 18, y = 7, z = 600 },
	dock = { x = 8, y = 3, z = 580 },
	clearing = { x = 44, z = 600, radius = 34 },
	hiddenClearing = { x = 80, z = 628, radius = 16 },
	stream = { from = { x = 92, y = 5, z = 560 }, to = { x = 92, y = 5, z = 648 } },
	waterfall = { x = 98, y = 7, z = 628 },
}

local DESERT: BiomeDef = {
	id = "Desert",
	name = "Désert de cristal",
	island = {
		width = ISLAND_WIDTH,
		depth = ISLAND_DEPTH,
		cell = ISLAND_CELL,
		grid = ISLAND_GRID,
		center = CENTER,
		levelHeight = ISLAND_LEVEL_HEIGHT,
		heightPlan = {
			"22111111111111111122",
			"21111111111111111112",
			"1..12221...112221..1",
			"1..12221...112221..1",
			"1..11111...111111..1",
			"1..................1",
			"1..................1",
			"1..................1",
			"1................111",
			"1................111",
			"1111.............111",
			"1111...............1",
			"1111...............1",
			"1111...............1",
			"1..................1",
			"1..................1",
			"1..11111....11111..1",
			"1..11111....11111..1",
			"21111111111111111112",
			"22111111111111111122",
		},
	},
	resources = {
		{
			id = "SableDeVerre",
			name = "Sable de Verre",
			rare = false,
			color = { 236, 206, 140 },
			nodeName = "Node_SableDeVerre",
			position = { x = 28, y = 7, z = 584 },
		},
		{
			id = "EclatDAmbre",
			name = "Éclat d'Ambre",
			rare = false,
			color = { 232, 154, 68 },
			nodeName = "Node_EclatDAmbre",
			position = { x = 36, y = 7, z = 616 },
		},
		{
			id = "EclatDeQuartz",
			name = "Éclat de Quartz",
			rare = false,
			color = { 160, 226, 232 },
			nodeName = "Node_EclatDeQuartz",
			position = { x = 56, y = 7, z = 584 },
		},
		{
			id = "CoeurDeSoleil",
			name = "Cœur de Soleil",
			rare = true,
			color = { 255, 198, 72 },
			nodeName = "Node_CoeurDeSoleil",
			position = { x = 66, y = 7, z = 612 },
		},
	},
	coopVein = {
		partName = "CoopVein",
		name = "Grande veine",
		resourceId = "CoeurDeSoleil",
		resourceName = "Cœur de Soleil",
		position = { x = 48, y = 7, z = 600 },
	},
	chests = {
		{
			id = "Chest",
			kind = "path",
			name = "Coffre de la caravane",
			hidden = false,
			position = { x = 38, y = 6.5, z = 592 },
		},
		{
			id = "ChestHidden",
			kind = "hidden",
			name = "Coffre de la grotte",
			hidden = true,
			position = { x = 70, y = 6.5, z = 630 },
		},
	},
	totems = {
		{ index = 1, partName = "Cristal_1", position = { x = 56, y = 7, z = 620 } },
		{ index = 2, partName = "Cristal_2", position = { x = 64, y = 7, z = 618 } },
		{ index = 3, partName = "Cristal_3", position = { x = 72, y = 7, z = 620 } },
	},
	vault = { x = 64, y = 7, z = 632 },
	moussarbre = { x = 64, y = 8, z = 638 },
	returnBoard = { x = 18, y = 7, z = 600 },
	dock = { x = 8, y = 3, z = 580 },
	clearing = { x = 44, z = 600, radius = 34 },
	hiddenClearing = { x = 64, z = 628, radius = 16 },
	stream = { from = { x = 88, y = 5, z = 576 }, to = { x = 88, y = 5, z = 640 } },
	waterfall = { x = 88, y = 7, z = 632 },
}

local ROYAUMEGLACE: BiomeDef = {
	id = "RoyaumeGlace",
	name = "Royaume glacé",
	island = {
		width = ISLAND_WIDTH,
		depth = ISLAND_DEPTH,
		cell = ISLAND_CELL,
		grid = ISLAND_GRID,
		center = CENTER,
		levelHeight = ISLAND_LEVEL_HEIGHT,
		heightPlan = {
			"22111111111111111122",
			"21111111111111111112",
			"112221........111111",
			"112221........122211",
			"112221........122211",
			"111111........122211",
			"1..................1",
			"111................1",
			"111................1",
			"111...............21",
			"111...............21",
			"111...............21",
			"1.................21",
			"1.................21",
			"1.................21",
			"1..................1",
			"1.1111.......12221.1",
			"1.1111.......11111.1",
			"21111111111111111112",
			"22111111111111111122",
		},
	},
	resources = {
		{
			id = "GlaceBleue",
			name = "Glace Bleue",
			rare = false,
			color = { 132, 206, 244 },
			nodeName = "Node_GlaceBleue",
			position = { x = 28, y = 7, z = 584 },
		},
		{
			id = "NeigeTassee",
			name = "Neige Tassée",
			rare = false,
			color = { 240, 246, 252 },
			nodeName = "Node_NeigeTassee",
			position = { x = 36, y = 7, z = 616 },
		},
		{
			id = "MineraiDeGivre",
			name = "Minerai de Givre",
			rare = false,
			color = { 118, 140, 184 },
			nodeName = "Node_MineraiDeGivre",
			position = { x = 56, y = 7, z = 584 },
		},
		{
			id = "EclatDAurore",
			name = "Éclat d'Aurore",
			rare = true,
			color = { 160, 236, 190 },
			nodeName = "Node_EclatDAurore",
			position = { x = 66, y = 7, z = 612 },
		},
	},
	coopVein = {
		partName = "CoopVein",
		name = "Grande veine",
		resourceId = "EclatDAurore",
		resourceName = "Éclat d'Aurore",
		position = { x = 48, y = 7, z = 600 },
	},
	chests = {
		{
			id = "Chest",
			kind = "path",
			name = "Coffre du sentier",
			hidden = false,
			position = { x = 38, y = 6.5, z = 592 },
		},
		{
			id = "ChestHidden",
			kind = "hidden",
			name = "Coffre de la grotte de glace",
			hidden = true,
			position = { x = 70, y = 6.5, z = 630 },
		},
	},
	totems = {
		{ index = 1, partName = "Socle_1", position = { x = 56, y = 7, z = 620 } },
		{ index = 2, partName = "Socle_2", position = { x = 64, y = 7, z = 618 } },
		{ index = 3, partName = "Socle_3", position = { x = 72, y = 7, z = 620 } },
	},
	vault = { x = 64, y = 7, z = 632 },
	moussarbre = { x = 64, y = 8, z = 638 },
	returnBoard = { x = 18, y = 7, z = 600 },
	dock = { x = 8, y = 3, z = 580 },
	clearing = { x = 44, z = 600, radius = 34 },
	hiddenClearing = { x = 64, z = 628, radius = 16 },
	stream = { from = { x = 88, y = 5, z = 576 }, to = { x = 88, y = 5, z = 640 } },
	waterfall = { x = 88, y = 7, z = 632 },
}

local ILESCELESTES: BiomeDef = {
	id = "IlesCelestes",
	name = "Îles célestes",
	island = {
		width = ISLAND_WIDTH,
		depth = ISLAND_DEPTH,
		cell = ISLAND_CELL,
		grid = ISLAND_GRID,
		center = CENTER,
		levelHeight = ISLAND_LEVEL_HEIGHT,
		heightPlan = {
			"22111111111111111122",
			"21111111111111111112",
			"1.2222........1221.1",
			"1.2222........1221.1",
			"1.............1221.1",
			"1.............1111.1",
			"1..................1",
			"1111...............1",
			"1111...............1",
			"1111...............1",
			"1..................1",
			"1................221",
			"1................221",
			"1................221",
			"1................221",
			"1..................1",
			"1..22222....11111..1",
			"1..22222....11111..1",
			"21111111111111111112",
			"22111111111111111122",
		},
	},
	resources = {
		{
			id = "BoisFlottant",
			name = "Bois Flottant",
			rare = false,
			color = { 198, 170, 132 },
			nodeName = "Node_BoisFlottant",
			position = { x = 28, y = 7, z = 584 },
		},
		{
			id = "PlumeDeNuage",
			name = "Plume de Nuage",
			rare = false,
			color = { 248, 236, 248 },
			nodeName = "Node_PlumeDeNuage",
			position = { x = 36, y = 7, z = 616 },
		},
		{
			id = "EtherLeger",
			name = "Éther Léger",
			rare = false,
			color = { 170, 224, 255 },
			nodeName = "Node_EtherLeger",
			position = { x = 56, y = 7, z = 584 },
		},
		{
			id = "EclatDEtoile",
			name = "Éclat d'Étoile",
			rare = true,
			color = { 255, 236, 150 },
			nodeName = "Node_EclatDEtoile",
			position = { x = 66, y = 7, z = 612 },
		},
	},
	coopVein = {
		partName = "CoopVein",
		name = "Grande veine",
		resourceId = "EclatDEtoile",
		resourceName = "Éclat d'Étoile",
		position = { x = 48, y = 7, z = 600 },
	},
	chests = {
		{
			id = "Chest",
			kind = "path",
			name = "Coffre des nuages",
			hidden = false,
			position = { x = 38, y = 6.5, z = 592 },
		},
		{
			id = "ChestHidden",
			kind = "hidden",
			name = "Coffre du nid",
			hidden = true,
			position = { x = 70, y = 6.5, z = 630 },
		},
	},
	totems = {
		{ index = 1, partName = "Girouette_1", position = { x = 56, y = 7, z = 620 } },
		{ index = 2, partName = "Girouette_2", position = { x = 64, y = 7, z = 618 } },
		{ index = 3, partName = "Girouette_3", position = { x = 72, y = 7, z = 620 } },
	},
	vault = { x = 64, y = 7, z = 632 },
	moussarbre = { x = 64, y = 8, z = 638 },
	returnBoard = { x = 18, y = 7, z = 600 },
	dock = { x = 8, y = 3, z = 580 },
	clearing = { x = 44, z = 600, radius = 34 },
	hiddenClearing = { x = 64, z = 628, radius = 16 },
	stream = { from = { x = 88, y = 5, z = 576 }, to = { x = 88, y = 5, z = 640 } },
	waterfall = { x = 88, y = 7, z = 632 },
	extraMechanism = {
		kind = "Cloche",
		count = 3,
		partNames = { "Cloche_1", "Cloche_2", "Cloche_3" },
		positions = { { x = 50, y = 7, z = 620 }, { x = 50, y = 7, z = 630 }, { x = 50, y = 7, z = 638 } },
		promptName = "Cloche de vent",
	},
}

local MONDEVOLCANIQUE: BiomeDef = {
	id = "MondeVolcanique",
	name = "Monde volcanique",
	island = {
		width = ISLAND_WIDTH,
		depth = ISLAND_DEPTH,
		cell = ISLAND_CELL,
		grid = ISLAND_GRID,
		center = CENTER,
		levelHeight = ISLAND_LEVEL_HEIGHT,
		heightPlan = {
			"22111111111111111122",
			"21111111111111111112",
			"1.....112211.2222..1",
			"1.....112211.2222..1",
			"1.....111111.......1",
			"1..................1",
			"1..................1",
			"122................1",
			"122..............111",
			"122..............111",
			"122..............111",
			"122..............111",
			"1................111",
			"1................111",
			"1..................1",
			"1..................1",
			"1..1111221.........1",
			"1..1111111.........1",
			"21111111111111111112",
			"22111111111111111122",
		},
	},
	resources = {
		{
			id = "Basalte",
			name = "Basalte",
			rare = false,
			color = { 74, 70, 82 },
			nodeName = "Node_Basalte",
			position = { x = 28, y = 7, z = 584 },
		},
		{
			id = "Soufre",
			name = "Soufre",
			rare = false,
			color = { 236, 220, 92 },
			nodeName = "Node_Soufre",
			position = { x = 36, y = 7, z = 616 },
		},
		{
			id = "BraiseVive",
			name = "Braise Vive",
			rare = false,
			color = { 250, 130, 58 },
			nodeName = "Node_BraiseVive",
			position = { x = 56, y = 7, z = 584 },
		},
		{
			id = "CoeurDeMagma",
			name = "Cœur de Magma",
			rare = true,
			color = { 255, 92, 48 },
			nodeName = "Node_CoeurDeMagma",
			position = { x = 66, y = 7, z = 612 },
		},
	},
	coopVein = {
		partName = "CoopVein",
		name = "Grande veine",
		resourceId = "CoeurDeMagma",
		resourceName = "Cœur de Magma",
		position = { x = 48, y = 7, z = 600 },
	},
	chests = {
		{
			id = "Chest",
			kind = "path",
			name = "Coffre de la forge",
			hidden = false,
			position = { x = 38, y = 6.5, z = 592 },
		},
		{
			id = "ChestHidden",
			kind = "hidden",
			name = "Coffre du cratère",
			hidden = true,
			position = { x = 70, y = 6.5, z = 630 },
		},
	},
	totems = {
		{ index = 1, partName = "Vanne_1", position = { x = 56, y = 7, z = 620 } },
		{ index = 2, partName = "Vanne_2", position = { x = 64, y = 7, z = 618 } },
		{ index = 3, partName = "Vanne_3", position = { x = 72, y = 7, z = 620 } },
	},
	vault = { x = 64, y = 7, z = 632 },
	moussarbre = { x = 64, y = 8, z = 638 },
	returnBoard = { x = 18, y = 7, z = 600 },
	dock = { x = 8, y = 3, z = 580 },
	clearing = { x = 44, z = 600, radius = 34 },
	hiddenClearing = { x = 64, z = 628, radius = 16 },
	stream = { from = { x = 88, y = 5, z = 576 }, to = { x = 88, y = 5, z = 640 } },
	waterfall = { x = 88, y = 7, z = 632 },
}

local BiomeDefs = {
	Foret = FOREST,
	Desert = DESERT,
	RoyaumeGlace = ROYAUMEGLACE,
	IlesCelestes = ILESCELESTES,
	MondeVolcanique = MONDEVOLCANIQUE,
}
BiomeDefs.ALL = { FOREST, DESERT, ROYAUMEGLACE, ILESCELESTES, MONDEVOLCANIQUE }
BiomeDefs.IDS = { "Foret", "Desert", "RoyaumeGlace", "IlesCelestes", "MondeVolcanique" }

function BiomeDefs.get(id: string): BiomeDef?
	return (BiomeDefs :: any)[id]
end

local LEVEL_BY_CHAR: { [string]: number } = { ["."] = 0, ["1"] = 1, ["2"] = 2 }

-- Returns the 1-based (column, row) grid cell containing a world x/z point, or nil outside.
function BiomeDefs.cellAt(island: IslandPlan, x: number, z: number): (number?, number?)
	local originX = island.center.x - island.width / 2
	local originZ = island.center.z - island.depth / 2
	local column = math.floor((x - originX) / island.cell) + 1
	local row = math.floor((z - originZ) / island.cell) + 1
	if column < 1 or column > island.grid or row < 1 or row > island.grid then
		return nil, nil
	end
	return column, row
end

function BiomeDefs.levelAt(island: IslandPlan, x: number, z: number): number?
	local column, row = BiomeDefs.cellAt(island, x, z)
	if column == nil or row == nil then
		return nil
	end
	local line = island.heightPlan[row]
	if type(line) ~= "string" or #line < island.grid then
		return nil
	end
	return LEVEL_BY_CHAR[string.sub(line, column, column)]
end

function BiomeDefs.surfaceY(island: IslandPlan, x: number, z: number): number?
	local level = BiomeDefs.levelAt(island, x, z)
	if level == nil then
		return nil
	end
	return island.center.y + level * island.levelHeight
end

function BiomeDefs.terrainTriangles(island: IslandPlan): number
	return island.grid * island.grid * 12
end

return table.freeze(BiomeDefs)
