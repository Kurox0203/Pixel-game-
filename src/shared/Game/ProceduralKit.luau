--!strict
-- BLOCK EXPRESS — procedural Forêt kit (phase 3, ~15 models) and shared mesh / 4-tint rules.
-- Pure data and helpers: no Roblox API, so it loads under Lune (unit tests) and Roblox.
-- Each model is a list of boxes (1 Part = 12 triangles) with a 4-tint face palette. The tint
-- values are derived from the base color (4 levels per face: 78 %, 90 %, 100 %, 112 %); the
-- procedural Parts carry the 4 tint attributes until the 8x8 px texture atlas lands in phase 8.

export type RGB = { r: number, g: number, b: number }
export type Box = {
	name: string,
	size: { number },
	position: { x: number, y: number, z: number },
	color: string,
}
export type ModelSpec = {
	id: string,
	name: string,
	category: string,
	parts: number,
	triangles: number,
	meshParts: number,
	tonesPerFace: number,
	description: string,
	boxes: { Box },
}
export type Validation = { errors: { string }, warnings: { string }, ok: boolean }

-- Validation takes the AssetBudget module as a parameter so this pure module has no require.
local ProceduralKit: any = {}

ProceduralKit.TRIANGLES_PER_PART = 12
ProceduralKit.TONES_PER_FACE = 4
ProceduralKit.MESH_PARTS = 0

local PALETTE: { [string]: { number } } = {
	trunk = { 118, 82, 54 },
	trunkDark = { 92, 62, 42 },
	leaf = { 84, 152, 88 },
	leafLight = { 112, 184, 104 },
	leafDark = { 62, 120, 72 },
	moss = { 104, 160, 96 },
	mushroom = { 235, 140, 72 },
	mushroomLight = { 252, 196, 122 },
	mushroomStem = { 236, 222, 196 },
	gill = { 206, 158, 116 },
	stone = { 140, 148, 132 },
	stoneDark = { 102, 110, 102 },
	water = { 88, 190, 200 },
	wood = { 156, 118, 82 },
	woodDark = { 124, 88, 58 },
	woodLight = { 184, 148, 102 },
	gold = { 235, 190, 70 },
	cream = { 246, 236, 210 },
	totem = { 96, 124, 104 },
	totemDark = { 72, 94, 80 },
	teal = { 110, 220, 210 },
	glow = { 150, 245, 225 },
	violet = { 184, 150, 232 },
	soil = { 92, 66, 48 },
	sprout = { 124, 196, 98 },
}
ProceduralKit.PALETTE = PALETTE

local TINT_FACTORS = { 0.78, 0.9, 1.0, 1.12 }

local function clampByte(value: number): number
	return math.max(0, math.min(255, math.floor(value + 0.5)))
end

-- Returns one of the 4 tints of a base RGB color (tone 1 = darkest, 4 = lightest).
function ProceduralKit.tint(rgb: { number }, tone: number): RGB
	local index = tonumber(tone) or 3
	if index ~= index then
		index = 3
	end
	index = math.max(1, math.min(#TINT_FACTORS, math.floor(index)))
	local factor = TINT_FACTORS[index]
	local r = tonumber(rgb[1]) or 0
	local g = tonumber(rgb[2]) or 0
	local b = tonumber(rgb[3]) or 0
	return { r = clampByte(r * factor), g = clampByte(g * factor), b = clampByte(b * factor) }
end

-- Returns the 4 tints (darkest to lightest) for a base RGB color.
function ProceduralKit.tones(rgb: { number }): { RGB }
	return {
		ProceduralKit.tint(rgb, 1),
		ProceduralKit.tint(rgb, 2),
		ProceduralKit.tint(rgb, 3),
		ProceduralKit.tint(rgb, 4),
	}
end

function ProceduralKit.color(key: string): { number }
	local rgb = PALETTE[key]
	if rgb == nil then
		return { 255, 255, 255 }
	end
	return rgb
end

local function b(name: string, sx: number, sy: number, sz: number, x: number, y: number, z: number, color: string): Box
	return { name = name, size = { sx, sy, sz }, position = { x = x, y = y, z = z }, color = color }
end

local function giantTree(prefix: string, variant: number): { Box }
	local out: { Box } = {}
	-- 4 trunk sections, tapering toward the crown.
	table.insert(out, b(prefix .. "Trunk1", 4.4, 6, 4.4, 0, 3, 0, "trunk"))
	table.insert(out, b(prefix .. "Trunk2", 3.8, 6, 3.8, 0, 9, 0, "trunk"))
	table.insert(out, b(prefix .. "Trunk3", 3.2, 5, 3.2, 0, 14.5, 0, "trunkDark"))
	table.insert(out, b(prefix .. "Trunk4", 2.6, 4, 2.6, 0, 19, 0, "trunk"))
	-- 4 buttress roots.
	table.insert(out, b(prefix .. "RootN", 1.6, 1.5, 3.2, 0, 0.75, 3.1, "trunkDark"))
	table.insert(out, b(prefix .. "RootS", 1.6, 1.5, 3.2, 0, 0.75, -3.1, "trunkDark"))
	table.insert(out, b(prefix .. "RootE", 3.2, 1.5, 1.6, 3.1, 0.75, 0, "trunkDark"))
	table.insert(out, b(prefix .. "RootW", 3.2, 1.5, 1.6, -3.1, 0.75, 0, "trunkDark"))
	-- Branches.
	table.insert(out, b(prefix .. "BranchE", 4.4, 0.9, 0.9, 2.4, 13, 0.6, "trunk"))
	table.insert(out, b(prefix .. "BranchW", 4.2, 0.9, 0.9, -2.3, 15, -0.6, "trunk"))
	if variant == 1 then
		table.insert(out, b(prefix .. "BranchN", 0.9, 0.9, 4.2, 0.5, 12, 2.2, "trunk"))
		table.insert(out, b(prefix .. "BranchS", 0.9, 0.8, 4, -0.6, 16, -2.1, "trunk"))
	else
		table.insert(out, b(prefix .. "BranchN", 0.9, 0.9, 4.2, -0.5, 14, 2.2, "trunk"))
	end
	-- 10 canopy clusters (leaf, leafLight, leafDark).
	local canopy: { { any } } = {
		{ "Canopy1", 7, 3.4, 7, 0, 22, 0, "leaf" },
		{ "Canopy2", 5.4, 3, 5.4, -3.4, 20.6, 1.6, "leafDark" },
		{ "Canopy3", 5.4, 3, 5.4, 3.4, 20.6, -1.6, "leafLight" },
		{ "Canopy4", 4.8, 2.6, 4.8, 0, 24.6, 1.2, "leafLight" },
		{ "Canopy5", 4.6, 2.6, 4.6, 1.4, 21.6, 3.8, "leaf" },
		{ "Canopy6", 4.6, 2.6, 4.6, -1.4, 22.8, -3.8, "leafDark" },
		{ "Canopy7", 4, 2.2, 4, -3.8, 23.4, -1.2, "leaf" },
		{ "Canopy8", 4, 2.2, 4, 3.8, 23.2, 1.8, "leafLight" },
		{ "Canopy9", 3.2, 2, 3.2, 0.6, 26.2, -0.6, "leaf" },
		{ "Canopy10", 3.2, 1.8, 3.2, -2.2, 19, 3.2, "leafDark" },
	}
	for _, item in canopy do
		table.insert(out, b(prefix .. item[1], item[2], item[3], item[4], item[5], item[6], item[7], item[8]))
	end
	-- Moss patches on the trunk.
	table.insert(out, b(prefix .. "Moss1", 3.6, 1.2, 0.4, 0, 6.2, 2.1, "moss"))
	table.insert(out, b(prefix .. "Moss2", 0.4, 1.4, 3.4, 2, 11, 0, "moss"))
	table.insert(out, b(prefix .. "Moss3", 3.2, 1, 0.4, 0, 16, -1.8, "moss"))
	-- Hanging leaves under the crown.
	if variant == 1 then
		table.insert(out, b(prefix .. "Hang1", 0.9, 3, 0.9, -3.6, 17, 2.4, "leafLight"))
		table.insert(out, b(prefix .. "Hang2", 0.8, 2.6, 0.8, 3.4, 16.4, 2.2, "leaf"))
		table.insert(out, b(prefix .. "Hang3", 0.9, 2.8, 0.9, 1.2, 17.2, -3.4, "leafDark"))
	else
		table.insert(out, b(prefix .. "Hang1", 0.9, 2.8, 0.9, 3.2, 17.4, 2.2, "leaf"))
		table.insert(out, b(prefix .. "Hang2", 0.8, 2.6, 0.8, -2.6, 17, -3, "leafLight"))
	end
	return out
end

local function giantMushroom(prefix: string, variant: number): { Box }
	local out: { Box } = {}
	-- Stem.
	table.insert(out, b(prefix .. "StemBase", 2.6, 2.4, 2.6, 0, 1.2, 0, "mushroomStem"))
	table.insert(out, b(prefix .. "Stem", 2, 3.4, 2, 0, 4, 0, "mushroomStem"))
	table.insert(out, b(prefix .. "StemTop", 1.4, 1.4, 1.4, 0, 6.4, 0, "gill"))
	-- Cap (5 boxes).
	table.insert(out, b(prefix .. "Cap1", 8, 1.6, 8, 0, 8, 0, "mushroom"))
	table.insert(out, b(prefix .. "Cap2", 6, 1.8, 6, 0, 9.4, 0, "mushroom"))
	table.insert(out, b(prefix .. "Cap3", 4, 1.4, 4, 0, 10.6, 0, "mushroomLight"))
	table.insert(out, b(prefix .. "Cap4", 2.4, 1, 2.4, 0, 11.6, 0, "mushroom"))
	table.insert(out, b(prefix .. "CapRim", 8.6, 0.4, 8.6, 0, 7.3, 0, "mushroomLight"))
	-- Spots on the cap (6 or 5).
	table.insert(out, b(prefix .. "Spot1", 1.2, 0.3, 1.2, -2.2, 8.8, 2.2, "cream"))
	table.insert(out, b(prefix .. "Spot2", 1, 0.3, 1, 2.4, 8.8, 1.8, "cream"))
	table.insert(out, b(prefix .. "Spot3", 1.1, 0.3, 1.1, 1.8, 8.8, -2.4, "cream"))
	table.insert(out, b(prefix .. "Spot4", 0.9, 0.3, 0.9, -2, 10.2, -1.6, "cream"))
	table.insert(out, b(prefix .. "Spot5", 0.8, 0.3, 0.8, 0.6, 11.2, 1, "cream"))
	if variant == 1 then
		table.insert(out, b(prefix .. "Spot6", 0.7, 0.3, 0.7, -1.2, 9.2, 3.2, "cream"))
	end
	-- Gills and roots (2 + 2).
	table.insert(out, b(prefix .. "Gill1", 6.4, 0.4, 0.8, 0, 7.1, 2, "gill"))
	table.insert(out, b(prefix .. "Gill2", 6.4, 0.4, 0.8, 0, 7.1, -2, "gill"))
	table.insert(out, b(prefix .. "Root1", 1.6, 0.6, 1.2, 1.6, 0.3, 0.4, "mushroomStem"))
	table.insert(out, b(prefix .. "Root2", 1.2, 0.6, 1.4, -1.6, 0.3, -0.4, "mushroomStem"))
	-- Glow spots (2 or 1).
	table.insert(out, b(prefix .. "Glow1", 0.8, 0.4, 0.8, 3, 6.4, 2.6, "glow"))
	if variant == 1 then
		table.insert(out, b(prefix .. "Glow2", 0.7, 0.4, 0.7, -3.2, 6.4, -2, "glow"))
	end
	return out
end

local function standardTree(): { Box }
	return {
		b("StdTrunk1", 1.1, 3, 1.1, 0, 1.5, 0, "trunk"),
		b("StdTrunk2", 0.8, 2.2, 0.8, 0, 4.1, 0, "trunkDark"),
		b("StdCanopy1", 3.2, 2.2, 3.2, 0, 6, 0, "leaf"),
		b("StdCanopy2", 2.4, 1.8, 2.4, 0.4, 7.7, -0.3, "leafLight"),
		b("StdCanopy3", 1.6, 1.4, 1.6, -0.3, 9, 0.4, "leafDark"),
	}
end

local function bush(): { Box }
	return {
		b("Bush1", 2.8, 1.6, 2.8, 0, 0.8, 0, "leafDark"),
		b("Bush2", 2.2, 1.4, 2.2, 1, 1.5, 0.4, "leaf"),
		b("Bush3", 2, 1.2, 2, -1.1, 1.7, -0.3, "leafLight"),
		b("BushMoss", 2.4, 0.5, 2.4, 0, 2.2, 0, "moss"),
	}
end

local function rock(): { Box }
	return {
		b("Rock1", 3.4, 1.8, 2.8, 0, 0.9, 0, "stone"),
		b("Rock2", 2.4, 1.4, 2.2, 0.7, 2.1, 0.2, "stoneDark"),
		b("Rock3", 2, 1.2, 1.8, -0.9, 1.4, 0.6, "stone"),
		b("Rock4", 1.4, 1, 1.2, 0.2, 2.9, -0.4, "stone"),
		b("RockMoss", 2.6, 0.4, 2, 0, 1.8, 0, "moss"),
	}
end

local function flower(): { Box }
	return {
		b("FlowerStem", 0.2, 1.3, 0.2, 0, 0.65, 0, "sprout"),
		b("FlowerBloom", 0.9, 0.5, 0.9, 0, 1.5, 0, "glow"),
	}
end

local function sign(): { Box }
	return {
		b("SignPost", 0.3, 2.4, 0.3, 0, 1.2, 0, "woodDark"),
		b("SignBoard", 2.2, 1.1, 0.2, 0, 2.3, 0, "woodLight"),
	}
end

local function totem(): { Box }
	return {
		b("TotemBase", 1.8, 0.6, 1.8, 0, 0.3, 0, "stone"),
		b("TotemFoot", 1.2, 2, 1.2, 0, 1.6, 0, "woodDark"),
		b("TotemBody", 1.1, 2, 1.1, 0, 3.6, 0, "totem"),
		b("TotemHead", 1.6, 1.4, 1.6, 0, 5.3, 0, "totem"),
		b("TotemEye1", 0.25, 0.25, 0.25, -0.35, 5.4, -0.85, "glow"),
		b("TotemEye2", 0.25, 0.25, 0.25, 0.35, 5.4, -0.85, "glow"),
		b("TotemTop", 1.2, 0.5, 1.2, 0, 6.25, 0, "gold"),
	}
end

local function vault(): { Box }
	return {
		b("VaultFrameL", 0.8, 3.6, 0.9, -2, 1.8, 0, "stoneDark"),
		b("VaultFrameR", 0.8, 3.6, 0.9, 2, 1.8, 0, "stoneDark"),
		b("VaultTop", 4.8, 0.8, 0.9, 0, 3.8, 0, "stoneDark"),
		b("VaultDoor", 3.2, 2.8, 0.4, 0, 1.7, 0, "stone"),
		b("VaultRing", 0.9, 0.9, 0.2, 0, 1.7, -0.3, "gold"),
		b("VaultBar", 2.2, 0.25, 0.2, 0, 1.7, -0.35, "gold"),
		b("VaultLock", 0.35, 0.45, 0.25, 0, 2.5, -0.35, "gold"),
		b("VaultStep", 5, 0.3, 1.8, 0, 0.15, -0.2, "stoneDark"),
	}
end

local function moussarbre(): { Box }
	return {
		b("MoussarbreRoots", 3.2, 0.4, 3.2, 0, 0.2, 0, "trunkDark"),
		b("MoussarbreTrunk", 2.6, 5, 2.6, 0, 2.9, 0, "trunkDark"),
		b("MoussarbreCrown1", 3.8, 2, 3.8, 0, 6.4, 0, "moss"),
		b("MoussarbreCrown2", 3, 1.6, 3, 0, 8.1, 0, "leaf"),
		b("MoussarbreEye1", 0.3, 0.3, 0.3, -0.65, 4.2, -1.35, "glow"),
		b("MoussarbreEye2", 0.3, 0.3, 0.3, 0.65, 4.2, -1.35, "glow"),
		b("MoussarbreArmL", 0.8, 3, 0.8, -1.9, 3.6, 0, "trunkDark"),
		b("MoussarbreArmR", 0.8, 3, 0.8, 1.9, 3.6, 0, "trunkDark"),
	}
end

local function chest(prefix: string, hidden: boolean): { Box }
	local bodyColor = if hidden then "violet" else "wood"
	local bandColor = if hidden then "totemDark" else "gold"
	local out: { Box } = {
		b(prefix .. "Base", 2.8, 1.4, 1.8, 0, 0.7, 0, bodyColor),
		b(prefix .. "Lid", 3, 0.7, 1.9, 0, 1.75, 0, bodyColor),
		b(prefix .. "Band1", 0.25, 1.8, 1.9, -0.8, 0.95, 0, bandColor),
		b(prefix .. "Band2", 0.25, 1.8, 1.9, 0.8, 0.95, 0, bandColor),
		b(prefix .. "CornerL", 0.3, 1.55, 1.9, -1.35, 0.8, 0, bandColor),
		b(prefix .. "CornerR", 0.3, 1.55, 1.9, 1.35, 0.8, 0, bandColor),
		b(prefix .. "Lock", 0.5, 0.6, 0.2, 0, 1.15, -0.95, bandColor),
		b(prefix .. "Ridge", 2.6, 0.2, 0.3, 0, 2.1, -0.7, bandColor),
		b(prefix .. "Foot1", 0.5, 0.3, 1.9, -1.1, -0.15, 0, "woodDark"),
	}
	if hidden then
		table.insert(out, b(prefix .. "Moss1", 2.2, 0.25, 1.5, 0, 2.15, 0.3, "moss"))
		table.insert(out, b(prefix .. "Moss2", 0.5, 1, 0.4, 1.1, 1.2, 0.9, "moss"))
	else
		table.insert(out, b(prefix .. "Foot2", 0.5, 0.3, 1.9, 1.1, -0.15, 0, "woodDark"))
		table.insert(out, b(prefix .. "Latch", 0.3, 0.35, 0.15, 0, 1.3, -1.05, "cream"))
	end
	return out
end

local function biomeDock(): { Box }
	local out: { Box } = {
		b("DockDeck", 8, 0.6, 20, 0, 0.3, 0, "wood"),
		b("DockEdge", 8, 0.25, 0.4, 0, 0.72, -9.8, "moss"),
	}
	for index = 1, 6 do
		local z = -8 + (index - 1) * 3.2
		table.insert(out, b("DockPlank" .. index, 8, 0.12, 0.8, 0, 0.66, z, "woodLight"))
	end
	for _, x in { -3.6, 3.6 } do
		for _, z in { -8.8, 8.8 } do
			local suffix = string.format("%s%s", if x < 0 then "W" else "E", if z < 0 then "N" else "S")
			table.insert(out, b("DockPost" .. suffix, 0.6, 3.2, 0.6, x, -1, z, "woodDark"))
		end
	end
	table.insert(out, b("DockLampPost1", 0.35, 3.6, 0.35, 3.4, 2.1, -7.5, "woodDark"))
	table.insert(out, b("DockLampGlow1", 0.8, 0.6, 0.8, 3.4, 4.1, -7.5, "glow"))
	table.insert(out, b("DockLampPost2", 0.35, 3.6, 0.35, 3.4, 2.1, 7.5, "woodDark"))
	table.insert(out, b("DockLampGlow2", 0.8, 0.6, 0.8, 3.4, 4.1, 7.5, "glow"))
	table.insert(out, b("DockFlagPole", 0.3, 4.4, 0.3, -3.4, 2.8, -8.2, "woodDark"))
	table.insert(out, b("DockFlag", 1.6, 1.2, 0.15, -2.5, 4.4, -8.2, "moss"))
	table.insert(out, b("DockBoard", 2.2, 1.3, 0.2, 0, 2, -9.5, "cream"))
	table.insert(out, b("DockBenchSeat", 1.8, 0.3, 2.4, -2.6, 1.25, 2, "woodLight"))
	table.insert(out, b("DockBenchBack", 0.25, 1.4, 2.4, -3.4, 1.95, 2, "woodLight"))
	table.insert(out, b("DockBenchLeg1", 1.4, 0.6, 0.3, -2.6, 0.9, 1, "woodDark"))
	table.insert(out, b("DockBenchLeg2", 1.4, 0.6, 0.3, -2.6, 0.9, 3, "woodDark"))
	table.insert(out, b("DockRailL", 0.15, 0.6, 16, -3.9, 1.2, 0, "moss"))
	table.insert(out, b("DockRailR", 0.15, 0.6, 16, 3.9, 1.2, 0, "moss"))
	table.insert(out, b("DockSign", 1.4, 0.7, 0.2, 0, 1.1, -4, "woodLight"))
	return out
end

local function spec(id: string, name: string, category: string, description: string, boxes: { Box }): ModelSpec
	return {
		id = id,
		name = name,
		category = category,
		parts = #boxes,
		triangles = #boxes * ProceduralKit.TRIANGLES_PER_PART,
		meshParts = ProceduralKit.MESH_PARTS,
		tonesPerFace = ProceduralKit.TONES_PER_FACE,
		description = description,
		boxes = boxes,
	}
end

local FORET_MODELS: { ModelSpec } = {
	spec(
		"arbre_geant_sylve",
		"Arbre géant de Sylve",
		"giant_tree",
		"Tronc en 4 sections, 4 racines, branches, canopée 10 blocs, mousse et feuilles pendantes.",
		giantTree("GiantA_", 1)
	),
	spec(
		"arbre_geant_ancien",
		"Arbre géant ancien",
		"giant_tree",
		"Variante ancienne : 3 branches, 10 blocs de canopée, mousse et 2 suspensions.",
		giantTree("GiantB_", 2)
	),
	spec(
		"champignon_geant_sporange",
		"Champignon géant Sporange",
		"giant_mushroom",
		"Chapeau orange à 6 taches, lames et lueur de spores.",
		giantMushroom("ShroomA_", 1)
	),
	spec(
		"champignon_geant_bois",
		"Champignon géant de bois",
		"giant_mushroom",
		"Variante à 5 taches, chapeau clair et une lueur.",
		giantMushroom("ShroomB_", 2)
	),
	spec(
		"arbre_standard_sylve",
		"Arbre standard de Sylve",
		"standard_tree",
		"Petit arbre à 3 étages.",
		standardTree()
	),
	spec("buisson_mousse", "Buisson de mousse", "standard_tree", "Buisson 3 blocs et mousse.", bush()),
	spec("rocher_mousse", "Rocher moussu", "basalt_rock", "Rocher 4 blocs et plaque de mousse.", rock()),
	spec("fleur_lumen", "Fleur lumen", "small_prop", "Tige et corolle lumineuse.", flower()),
	spec("panneau_sylve", "Panneau de la Sylve", "small_prop", "Poteau et panneau peint.", sign()),
	spec("totem_sylve", "Totem de la Sylve", "interactive", "Totem décoratif à tête et yeux lumineux.", totem()),
	spec("voute_sylve", "Voûte de la Sylve", "interactive", "Cadre, porte, anneau et barre dorés.", vault()),
	spec("moussarbre", "Moussarbre", "interactive", "Tronc, couronne, bras et yeux de Moussarbre.", moussarbre()),
	spec(
		"coffre_chemin",
		"Coffre du chemin (kit)",
		"chest",
		"Coffre bois et or à 2 pieds.",
		chest("KitChestA_", false)
	),
	spec("coffre_cache", "Coffre caché (kit)", "chest", "Coffre violet et mousse.", chest("KitChestB_", true)),
	spec(
		"quai_biome_foret",
		"Quai de biome Forêt",
		"biome_dock",
		"Tablier, planches, poteaux, 2 lampes, fanion, panneau, banc et rambardes.",
		biomeDock()
	),
}

local BY_ID: { [string]: ModelSpec } = {}
for _, model in FORET_MODELS do
	BY_ID[model.id] = model
end
ProceduralKit.FORET_MODELS = FORET_MODELS
ProceduralKit.BY_ID = BY_ID

function ProceduralKit.get(id: string): ModelSpec?
	return BY_ID[id]
end

function ProceduralKit.forCategory(category: string): { ModelSpec }
	local result: { ModelSpec } = {}
	for _, model in FORET_MODELS do
		if model.category == category then
			table.insert(result, model)
		end
	end
	return result
end

function ProceduralKit.validateModel(model: ModelSpec, assetBudget: any): Validation
	local errors: { string } = {}
	local warnings: { string } = {}
	local row = if assetBudget ~= nil then assetBudget.getAsset(model.category) else nil
	if row == nil then
		table.insert(errors, string.format("%s: unknown budget category %s", model.id, tostring(model.category)))
	else
		local toneError = assetBudget.checkTones(model.category, model.tonesPerFace, false)
		if toneError ~= nil then
			table.insert(errors, string.format("%s: %s", model.id, tostring(toneError)))
		end
		if model.triangles > row.max then
			table.insert(
				errors,
				string.format("%s: %d triangles exceed the max of %d", model.id, model.triangles, row.max)
			)
		elseif model.triangles > row.target then
			table.insert(
				warnings,
				string.format("%s: %d triangles above the target of %d", model.id, model.triangles, row.target)
			)
		end
		if row.maxMeshParts ~= nil and model.meshParts > row.maxMeshParts then
			table.insert(
				errors,
				string.format("%s: %d MeshParts exceed the max of %d", model.id, model.meshParts, row.maxMeshParts)
			)
		end
	end
	if model.parts ~= #model.boxes then
		table.insert(errors, string.format("%s: parts=%d but %d boxes", model.id, model.parts, #model.boxes))
	end
	if model.triangles ~= model.parts * ProceduralKit.TRIANGLES_PER_PART then
		table.insert(errors, string.format("%s: triangles must be parts x 12", model.id))
	end
	if model.tonesPerFace ~= ProceduralKit.TONES_PER_FACE then
		table.insert(errors, string.format("%s: tonesPerFace must be 4", model.id))
	end
	for _, box in model.boxes do
		if PALETTE[box.color] == nil then
			table.insert(
				errors,
				string.format("%s/%s: unknown palette color %s", model.id, box.name, tostring(box.color))
			)
		end
	end
	return { errors = errors, warnings = warnings, ok = #errors == 0 and #warnings == 0 }
end

function ProceduralKit.validateAll(assetBudget: any): Validation
	local errors: { string } = {}
	local warnings: { string } = {}
	for _, model in FORET_MODELS do
		local result = ProceduralKit.validateModel(model, assetBudget)
		for _, message in result.errors do
			table.insert(errors, message)
		end
		for _, message in result.warnings do
			table.insert(warnings, message)
		end
	end
	return { errors = errors, warnings = warnings, ok = #errors == 0 and #warnings == 0 }
end

return table.freeze(ProceduralKit)
