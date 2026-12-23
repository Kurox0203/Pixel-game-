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

export type BiomeDef = {
	id: string,
	name: string,
	island: IslandPlan,
	resources: { ResourceDef },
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

local BiomeDefs = { Foret = FOREST }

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
