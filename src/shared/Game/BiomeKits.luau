--!strict
-- BLOCK EXPRESS — procedural decor kit specs for biomes 2 to 5 (Désert, Royaume glacé,
-- Îles célestes, Monde volcanique). Pure data, no Roblox API. Each biome has 8 models made of
-- boxes (1 Part = 12 triangles), 4 tints per face and palette colors. Budget categories reuse
-- AssetBudget rows so scripts/audit-assets.luau and unit tests can validate them. The Forêt kit
-- stays in ProceduralKit.luau.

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

local BiomeKits: any = {}

BiomeKits.TRIANGLES_PER_PART = 12
BiomeKits.TONES_PER_FACE = 4
BiomeKits.MESH_PARTS = 0
BiomeKits.BIOME_IDS = { "Desert", "RoyaumeGlace", "IlesCelestes", "MondeVolcanique" }

local TINT_FACTORS = { 0.78, 0.9, 1.0, 1.12 }

local PALETTES: { [string]: { [string]: { number } } } = {
	Desert = {
		sand = { 236, 206, 140 },
		sandDark = { 196, 154, 92 },
		sandLight = { 250, 228, 174 },
		amber = { 232, 150, 64 },
		gold = { 255, 200, 78 },
		quartz = { 160, 226, 232 },
		quartzLight = { 210, 244, 246 },
		teal = { 74, 176, 178 },
		stone = { 186, 146, 104 },
		stoneDark = { 134, 102, 76 },
		wood = { 142, 108, 76 },
		woodDark = { 102, 78, 56 },
		glow = { 255, 232, 164 },
	},
	RoyaumeGlace = {
		ice = { 132, 206, 244 },
		iceLight = { 206, 236, 252 },
		iceDark = { 86, 146, 204 },
		snow = { 242, 248, 254 },
		snowShade = { 208, 226, 242 },
		rock = { 118, 140, 184 },
		rockDark = { 78, 96, 140 },
		aurora = { 160, 236, 198 },
		auroraViolet = { 186, 154, 240 },
		wood = { 128, 104, 92 },
		woodDark = { 88, 72, 68 },
		gold = { 240, 214, 132 },
		glow = { 220, 246, 255 },
	},
	IlesCelestes = {
		cloud = { 246, 242, 252 },
		cloudShade = { 222, 228, 248 },
		cloudPink = { 250, 224, 236 },
		sky = { 158, 212, 250 },
		skyDark = { 104, 166, 228 },
		wood = { 198, 168, 130 },
		woodDark = { 150, 120, 92 },
		leaf = { 164, 220, 190 },
		leafLight = { 202, 240, 216 },
		gold = { 250, 216, 120 },
		star = { 255, 238, 168 },
		ether = { 178, 164, 248 },
		glow = { 255, 246, 214 },
	},
	MondeVolcanique = {
		basalt = { 74, 68, 82 },
		basaltDark = { 48, 44, 58 },
		basaltLight = { 108, 98, 112 },
		ash = { 128, 110, 126 },
		lava = { 250, 126, 48 },
		lavaLight = { 255, 186, 72 },
		magma = { 232, 74, 44 },
		sulfur = { 232, 214, 86 },
		obsidian = { 46, 40, 64 },
		metal = { 92, 82, 88 },
		glow = { 255, 160, 70 },
	},
}

BiomeKits.PALETTES = PALETTES

local function clampByte(value: number): number
	return math.max(0, math.min(255, math.floor(value + 0.5)))
end

function BiomeKits.color(biomeId: string, key: string): { number }
	local palette = PALETTES[biomeId]
	if palette == nil or palette[key] == nil then
		return { 255, 255, 255 }
	end
	return palette[key]
end

function BiomeKits.tint(rgb: { number }, tone: number): { r: number, g: number, b: number }
	local index = tonumber(tone) or 3
	if index ~= index then
		index = 3
	end
	index = math.max(1, math.min(#TINT_FACTORS, math.floor(index)))
	local factor = TINT_FACTORS[index]
	return {
		r = clampByte((tonumber(rgb[1]) or 0) * factor),
		g = clampByte((tonumber(rgb[2]) or 0) * factor),
		b = clampByte((tonumber(rgb[3]) or 0) * factor),
	}
end

function BiomeKits.tones(rgb: { number }): { { r: number, g: number, b: number } }
	return {
		BiomeKits.tint(rgb, 1),
		BiomeKits.tint(rgb, 2),
		BiomeKits.tint(rgb, 3),
		BiomeKits.tint(rgb, 4),
	}
end

local function b(name: string, sx: number, sy: number, sz: number, x: number, y: number, z: number, color: string): Box
	return { name = name, size = { sx, sy, sz }, position = { x = x, y = y, z = z }, color = color }
end

local function spec(id: string, name: string, category: string, description: string, boxes: { Box }): ModelSpec
	return {
		id = id,
		name = name,
		category = category,
		parts = #boxes,
		triangles = #boxes * 12,
		meshParts = 0,
		tonesPerFace = 4,
		description = description,
		boxes = boxes,
	}
end

local function crystalSpire(prefix: string, main: string, light: string, dark: string): { Box }
	return {
		b(prefix .. "Base", 4.2, 0.8, 4.2, 0, 0.4, 0, dark),
		b(prefix .. "Shaft", 2.4, 3.4, 2.4, 0, 2.4, 0, main),
		b(prefix .. "Tip", 1.5, 2.2, 1.5, 0, 5.1, 0, light),
		b(prefix .. "ShardL", 0.7, 1.6, 0.7, 1.9, 1.8, 0.7, main),
		b(prefix .. "ShardR", 0.6, 1.2, 0.6, -1.8, 1.6, -0.6, light),
	}
end

local function stoneArch(prefix: string, main: string, dark: string, accent: string): { Box }
	return {
		b(prefix .. "PillarL", 1.1, 4.2, 1.1, -2.1, 2.1, 0, main),
		b(prefix .. "PillarR", 1.1, 4.2, 1.1, 2.1, 2.1, 0, main),
		b(prefix .. "Lintel", 5.2, 1.0, 1.2, 0, 4.6, 0, dark),
		b(prefix .. "Cap", 3.2, 0.6, 1.5, 0, 5.4, 0, accent),
		b(prefix .. "Keystone", 0.8, 0.8, 1.3, 0, 4.1, 0.6, accent),
	}
end

local function column(prefix: string, main: string, dark: string, accent: string, load: string?): { Box }
	local out: { Box } = {
		b(prefix .. "Base", 2.8, 0.6, 2.8, 0, 0.3, 0, dark),
		b(prefix .. "Shaft", 2.0, 4.2, 2.0, 0, 2.7, 0, main),
		b(prefix .. "Band", 2.2, 0.35, 2.2, 0, 4.0, 0, accent),
		b(prefix .. "Top", 2.6, 0.6, 2.6, 0, 5.0, 0, dark),
	}
	if load ~= nil then
		table.insert(out, b(prefix .. "Crystal", 0.9, 1.2, 0.9, 0, 5.9, 0, load))
	else
		table.insert(out, b(prefix .. "Diamond", 0.7, 0.7, 0.7, 0, 5.55, 0, accent))
	end
	return out
end

local function smallCactus(prefix: string, main: string, light: string): { Box }
	return {
		b(prefix .. "Body", 1.0, 3.2, 1.0, 0, 1.6, 0, main),
		b(prefix .. "Crown", 0.6, 0.6, 0.6, 0, 3.5, 0, light),
	}
end

local function desertDune(prefix: string, main: string, light: string, dark: string): { Box }
	return {
		b(prefix .. "Base", 4.2, 0.7, 3.2, 0, 0.35, 0, dark),
		b(prefix .. "Slope", 3.4, 0.6, 2.4, 0.2, 1.0, 0, main),
		b(prefix .. "Crest", 2.2, 0.5, 1.6, 0.4, 1.55, 0, light),
		b(prefix .. "Crystal", 0.45, 1.1, 0.45, -1.2, 1.5, 0.6, light),
	}
end

local function desertPalm(prefix: string, trunk: string, trunkDark: string, leaf: string, leafLight: string): { Box }
	return {
		b(prefix .. "Base", 1.5, 0.5, 1.5, 0, 0.25, 0, trunkDark),
		b(prefix .. "Trunk1", 0.6, 2.2, 0.6, 0, 1.55, 0, trunk),
		b(prefix .. "Trunk2", 0.5, 1.8, 0.5, 0.25, 3.5, 0, trunkDark),
		b(prefix .. "Frond", 3.0, 0.35, 1.1, 0, 4.5, 0, leaf),
		b(prefix .. "FrondTop", 1.2, 0.3, 2.6, 0.2, 4.75, 0, leafLight),
	}
end

local function iceCluster(prefix: string, main: string, light: string, dark: string, tall: boolean): { Box }
	local out: { Box } = {
		b(prefix .. "Base", 3.8, 0.8, 3.8, 0, 0.4, 0, dark),
		b(prefix .. "Spike1", 1.8, 4.2, 1.8, 0, 2.7, 0, main),
		b(prefix .. "Spike2", 1.3, 2.8, 1.3, 1.5, 2.0, 0.5, light),
		b(prefix .. "Spike3", 1.1, 2.0, 1.1, -1.4, 1.6, -0.4, main),
		b(prefix .. "Tip", 0.8, if tall then 1.6 else 1.0, 0.8, 0, if tall then 5.4 else 4.8, 0, light),
	}
	if tall then
		table.insert(out, b(prefix .. "Ridge", 2.4, 0.4, 2.4, 0, 1.0, 0, dark))
	end
	return out
end

local function iceArch(prefix: string, main: string, light: string, dark: string): { Box }
	return {
		b(prefix .. "PillarL", 1.2, 4.0, 1.4, -2.2, 2.0, 0, main),
		b(prefix .. "PillarR", 1.2, 4.0, 1.4, 2.2, 2.0, 0, main),
		b(prefix .. "ArchTop", 5.4, 1.1, 1.4, 0, 4.5, 0, light),
		b(prefix .. "ArchCap", 3.2, 0.6, 1.6, 0, 5.3, 0, main),
		b(prefix .. "IcicleL", 0.4, 1.1, 0.4, -1.5, 3.7, 0.4, light),
		b(prefix .. "IcicleR", 0.4, 0.9, 0.4, 1.5, 3.8, 0.4, dark),
	}
end

local function icePine(prefix: string, trunk: string, leaf: string, snow: string): { Box }
	return {
		b(prefix .. "Trunk", 0.7, 1.6, 0.7, 0, 0.8, 0, trunk),
		b(prefix .. "Tier1", 2.6, 1.1, 2.6, 0, 2.1, 0, leaf),
		b(prefix .. "Tier2", 2.0, 1.0, 2.0, 0, 3.2, 0, leaf),
		b(prefix .. "Tier3", 1.3, 0.9, 1.3, 0, 4.2, 0, leaf),
		b(prefix .. "SnowCap", 1.7, 0.45, 1.7, 0, 3.75, 0, snow),
	}
end

local function iceBridgeBlock(prefix: string, main: string, light: string, dark: string): { Box }
	return {
		b(prefix .. "Block1", 3.2, 0.8, 2.4, 0, 0.4, 0, main),
		b(prefix .. "Block2", 2.6, 0.7, 2.0, 0, 1.1, 0, light),
		b(prefix .. "Block3", 1.8, 0.6, 1.5, 0, 1.75, 0, dark),
		b(prefix .. "Spark1", 0.4, 0.9, 0.4, 1.0, 2.4, 0.5, light),
		b(prefix .. "Spark2", 0.35, 0.7, 0.35, -0.9, 2.3, -0.4, light),
	}
end

local function cloudIslet(prefix: string, main: string, shade: string, pink: string): { Box }
	return {
		b(prefix .. "Core", 4.4, 1.3, 3.8, 0, 1.1, 0, main),
		b(prefix .. "PuffL", 2.4, 1.2, 2.6, -1.9, 1.9, 0.4, pink),
		b(prefix .. "PuffR", 2.2, 1.1, 2.4, 1.8, 1.7, -0.3, main),
		b(prefix .. "Top", 2.6, 1.0, 2.2, 0, 2.4, 0.2, main),
		b(prefix .. "Underside", 3.2, 0.6, 2.8, 0, 0.3, 0, shade),
	}
end

local function cloudArch(prefix: string, main: string, shade: string, gold: string): { Box }
	return {
		b(prefix .. "PillarL", 1.5, 3.4, 1.6, -2.0, 1.9, 0, main),
		b(prefix .. "PillarR", 1.5, 3.4, 1.6, 2.0, 1.9, 0, main),
		b(prefix .. "Top", 4.8, 1.2, 1.8, 0, 4.1, 0, main),
		b(prefix .. "Shade", 3.0, 0.6, 1.4, 0, 3.4, 0, shade),
		b(prefix .. "Star", 0.7, 0.7, 0.7, 0, 5.0, 0, gold),
	}
end

local function cloudTree(prefix: string, trunk: string, trunkDark: string, leaf: string, leafLight: string): { Box }
	return {
		b(prefix .. "Root", 1.5, 0.4, 1.5, 0, 0.2, 0, trunkDark),
		b(prefix .. "Trunk", 0.7, 2.4, 0.7, 0, 1.6, 0, trunk),
		b(prefix .. "Canopy1", 2.8, 1.2, 2.8, 0, 3.3, 0, leaf),
		b(prefix .. "Canopy2", 2.0, 1.0, 2.0, 0.2, 4.2, 0.1, leafLight),
		b(prefix .. "Star", 0.55, 0.55, 0.55, 0, 4.9, 0, leafLight),
	}
end

local function basaltSpire(prefix: string, main: string, dark: string, light: string, glow: string?): { Box }
	local out: { Box } = {
		b(prefix .. "Base", 3.8, 0.8, 3.8, 0, 0.4, 0, dark),
		b(prefix .. "Column1", 1.8, 3.8, 1.8, 0, 2.6, 0, main),
		b(prefix .. "Column2", 1.2, 2.6, 1.2, 1.4, 2.0, 0.6, light),
		b(prefix .. "Column3", 1.0, 1.8, 1.0, -1.3, 1.6, -0.5, main),
	}
	if glow ~= nil then
		table.insert(out, b(prefix .. "Glow", 0.7, 0.7, 0.7, 0, 4.75, 0, glow))
	end
	return out
end

local function basaltArch(prefix: string, main: string, dark: string, accent: string): { Box }
	return {
		b(prefix .. "PillarL", 1.2, 4.2, 1.2, -2.1, 2.1, 0, main),
		b(prefix .. "PillarR", 1.2, 4.2, 1.2, 2.1, 2.1, 0, main),
		b(prefix .. "Lintel", 5.4, 1.0, 1.3, 0, 4.6, 0, dark),
		b(prefix .. "Vein", 3.4, 0.3, 1.4, 0, 4.15, 0.1, accent),
		b(prefix .. "Cap", 2.6, 0.6, 1.5, 0, 5.3, 0, main),
	}
end

local function geyser(prefix: string, main: string, dark: string, accent: string): { Box }
	return {
		b(prefix .. "Vent", 2.6, 1.0, 2.6, 0, 0.5, 0, dark),
		b(prefix .. "Cone", 1.6, 1.4, 1.6, 0, 1.6, 0, main),
		b(prefix .. "Plume", 0.9, 2.2, 0.9, 0, 3.4, 0, accent),
		b(prefix .. "AshTop", 1.4, 0.5, 1.4, 0, 4.7, 0, accent),
	}
end

local function lantern(prefix: string, post: string, glow: string): { Box }
	return {
		b(prefix .. "Post", 0.4, 2.6, 0.4, 0, 1.3, 0, post),
		b(prefix .. "Glow", 0.9, 0.8, 0.9, 0, 2.9, 0, glow),
	}
end

local function stela(prefix: string, main: string, accent: string): { Box }
	return {
		b(prefix .. "Base", 1.6, 0.4, 1.1, 0, 0.2, 0, main),
		b(prefix .. "Glyph", 0.8, 0.8, 0.25, 0, 1.3, 0.45, accent),
	}
end

local function bellProp(prefix: string, frame: string, gold: string): { Box }
	return {
		b(prefix .. "Frame", 0.4, 2.8, 0.4, 0, 1.4, 0, frame),
		b(prefix .. "Bell", 1.0, 0.9, 1.0, 0, 3.0, 0, gold),
	}
end

local MODELS: { [string]: { ModelSpec } } = {
	Desert = {
		spec(
			"desert_cristal_spire",
			"Flèche de cristal",
			"crystal_arch",
			"Flèche de quartz à 5 blocs.",
			crystalSpire("Spire_", "quartz", "quartzLight", "stoneDark")
		),
		spec(
			"desert_arche_gres",
			"Arche de grès",
			"crystal_arch",
			"Arche de grès à 5 blocs.",
			stoneArch("Arch_", "stone", "stoneDark", "amber")
		),
		spec(
			"desert_cactus_verre",
			"Cactus de verre",
			"small_prop",
			"Cactus à 2 blocs.",
			smallCactus("Cactus_", "teal", "quartzLight")
		),
		spec(
			"desert_pilier_soleil",
			"Pilier du soleil",
			"crystal_arch",
			"Pilier à 5 blocs coiffé d'un cristal.",
			column("Pillar_", "sand", "stoneDark", "amber", "gold")
		),
		spec(
			"desert_dune_doree",
			"Dune dorée",
			"standard_tree",
			"Dune sculptée à 4 blocs.",
			desertDune("Dune_", "sand", "sandLight", "sandDark")
		),
		spec(
			"desert_lanterne_caravane",
			"Lanterne de caravane",
			"small_prop",
			"Lanterne à 2 blocs.",
			lantern("Lantern_", "woodDark", "glow")
		),
		spec(
			"desert_obelise_quartz",
			"Obélisque de quartz",
			"crystal_arch",
			"Obélisque à 5 blocs.",
			column("Obelisk_", "sandLight", "stone", "quartz", "quartzLight")
		),
		spec(
			"desert_palmier_verre",
			"Palmier de verre",
			"standard_tree",
			"Palmier à 5 blocs.",
			desertPalm("Palm_", "wood", "woodDark", "teal", "quartzLight")
		),
	},
	RoyaumeGlace = {
		spec(
			"glace_pic_glacier",
			"Pic de glacier",
			"ice_stalagmite",
			"Pic de glace à 6 blocs.",
			iceCluster("Pic_", "ice", "iceLight", "iceDark", true)
		),
		spec(
			"glace_arche_givre",
			"Arche de givre",
			"ice_stalagmite",
			"Arche de glace à 6 blocs.",
			iceArch("Arch_", "ice", "iceLight", "iceDark")
		),
		spec(
			"glace_sapin_neige",
			"Sapin de neige",
			"standard_tree",
			"Sapin à 5 blocs.",
			icePine("Pine_", "woodDark", "iceDark", "snow")
		),
		spec(
			"glace_cristal_aurore",
			"Cristal d'aurore",
			"ice_stalagmite",
			"Grappe de glace à 5 blocs.",
			iceCluster("Aurora_", "aurora", "iceLight", "iceDark", false)
		),
		spec(
			"glace_bloc_gele",
			"Bloc gelé",
			"ice_stalagmite",
			"Bloc de glace à 5 blocs.",
			iceBridgeBlock("Block_", "ice", "iceLight", "iceDark")
		),
		spec(
			"glace_lanterne",
			"Lanterne des Cimes",
			"small_prop",
			"Lanterne à 2 blocs.",
			lantern("Lantern_", "rockDark", "glow")
		),
		spec(
			"glace_pont_givre",
			"Pont de givre",
			"ice_stalagmite",
			"Bloc de pont à 5 blocs.",
			iceBridgeBlock("Bridge_", "iceLight", "snow", "ice")
		),
		spec(
			"glace_stèle_runique",
			"Stèle runique",
			"small_prop",
			"Stèle à 2 blocs.",
			stela("Stela_", "rockDark", "auroraViolet")
		),
	},
	IlesCelestes = {
		spec(
			"celestes_ilot_nuage",
			"Îlot de nuage",
			"cloud_islet",
			"Îlot flottant à 5 blocs.",
			cloudIslet("Islet_", "cloud", "cloudShade", "cloudPink")
		),
		spec(
			"celestes_arche_ciel",
			"Arche du ciel",
			"cloud_islet",
			"Arche de nuage à 5 blocs.",
			cloudArch("Arch_", "cloud", "cloudShade", "gold")
		),
		spec(
			"celestes_cascade_nuage",
			"Cascade de nuage",
			"cloud_islet",
			"Cascade à 5 blocs.",
			cloudIslet("Fall_", "cloudPink", "cloudShade", "cloud")
		),
		spec(
			"celestes_lanterne_etoile",
			"Lanterne étoilée",
			"small_prop",
			"Lanterne à 2 blocs.",
			lantern("Lantern_", "woodDark", "glow")
		),
		spec(
			"celestes_cloche_decor",
			"Cloche de vent (décor)",
			"small_prop",
			"Cloche décorative à 2 blocs.",
			bellProp("Bell_", "woodDark", "gold")
		),
		spec(
			"celestes_arbre_flottant",
			"Arbre flottant",
			"standard_tree",
			"Arbre à 5 blocs.",
			cloudTree("Tree_", "wood", "woodDark", "leaf", "leafLight")
		),
		spec(
			"celestes_pont_nuage",
			"Pont de nuage",
			"cloud_islet",
			"Îlot-pont à 5 blocs.",
			cloudIslet("Bridge_", "cloud", "sky", "cloudPink")
		),
		spec(
			"celestes_borne_vent",
			"Borne de vent",
			"small_prop",
			"Borne à 2 blocs.",
			stela("Marker_", "woodDark", "sky")
		),
	},
	MondeVolcanique = {
		spec(
			"volcan_pic_basalte",
			"Pic de basalte",
			"basalt_rock",
			"Pic de basalte à 5 blocs.",
			basaltSpire("Spire_", "basalt", "basaltDark", "basaltLight", "glow")
		),
		spec(
			"volcan_geyser_cendre",
			"Geyser de cendres",
			"basalt_rock",
			"Geyser à 4 blocs.",
			geyser("Geyser_", "basalt", "basaltDark", "ash")
		),
		spec(
			"volcan_arche_obsidienne",
			"Arche d'obsidienne",
			"basalt_rock",
			"Arche à 5 blocs.",
			basaltArch("Arch_", "obsidian", "basaltDark", "lava")
		),
		spec(
			"volcan_cristal_soufre",
			"Cristal de soufre",
			"crystal_arch",
			"Cristal à 5 blocs.",
			crystalSpire("Sulfur_", "sulfur", "lavaLight", "basaltDark")
		),
		spec(
			"volcan_stèle_magma",
			"Stèle de magma",
			"small_prop",
			"Stèle à 2 blocs.",
			stela("Stela_", "basaltDark", "lava")
		),
		spec(
			"volcan_lanterne_forge",
			"Lanterne de forge",
			"small_prop",
			"Lanterne à 2 blocs.",
			lantern("Lantern_", "metal", "glow")
		),
		spec(
			"volcan_bloc_lave",
			"Bloc de lave",
			"basalt_rock",
			"Bloc refroidi à 4 blocs.",
			basaltSpire("Lava_", "basaltLight", "basaltDark", "basalt", nil)
		),
		spec(
			"volcan_cheminee",
			"Cheminée de lave",
			"basalt_rock",
			"Cheminée à 4 blocs.",
			geyser("Chimney_", "basaltLight", "obsidian", "magma")
		),
	},
}

local BY_BIOME: { [string]: { [string]: ModelSpec } } = {}
for biomeId, list in MODELS do
	local index: { [string]: ModelSpec } = {}
	for _, model in list do
		index[model.id] = model
	end
	BY_BIOME[biomeId] = index
end

BiomeKits.MODELS = MODELS
BiomeKits.BY_BIOME = BY_BIOME

function BiomeKits.modelsFor(biomeId: string): { ModelSpec }
	if type(biomeId) ~= "string" or MODELS[biomeId] == nil then
		return {}
	end
	return MODELS[biomeId]
end

function BiomeKits.get(biomeId: string, id: string): ModelSpec?
	if type(biomeId) ~= "string" or type(id) ~= "string" then
		return nil
	end
	local index = BY_BIOME[biomeId]
	if index == nil then
		return nil
	end
	return index[id]
end

function BiomeKits.validateModel(biomeId: string, model: ModelSpec, assetBudget: any): Validation
	local errors: { string } = {}
	local warnings: { string } = {}
	local label = biomeId .. "/" .. tostring(model.id)
	local palette = PALETTES[biomeId]
	if palette == nil then
		table.insert(errors, label .. ": unknown biome palette")
	end
	local row = if assetBudget ~= nil then assetBudget.getAsset(model.category) else nil
	if row == nil then
		table.insert(errors, string.format("%s: unknown budget category %s", label, tostring(model.category)))
	else
		local toneError = assetBudget.checkTones(model.category, model.tonesPerFace, false)
		if toneError ~= nil then
			table.insert(errors, string.format("%s: %s", label, tostring(toneError)))
		end
		if model.triangles > row.max then
			table.insert(
				errors,
				string.format("%s: %d triangles exceed the max of %d", label, model.triangles, row.max)
			)
		elseif model.triangles > row.target then
			table.insert(
				warnings,
				string.format("%s: %d triangles above the target of %d", label, model.triangles, row.target)
			)
		end
		if row.maxMeshParts ~= nil and model.meshParts > row.maxMeshParts then
			table.insert(
				errors,
				string.format("%s: %d MeshParts exceed the max of %d", label, model.meshParts, row.maxMeshParts)
			)
		end
	end
	if model.parts ~= #model.boxes then
		table.insert(errors, string.format("%s: parts=%d but %d boxes", label, model.parts, #model.boxes))
	end
	if model.triangles ~= model.parts * 12 then
		table.insert(errors, string.format("%s: triangles must be parts x 12", label))
	end
	if model.tonesPerFace ~= 4 then
		table.insert(errors, string.format("%s: tonesPerFace must be 4", label))
	end
	for _, box in model.boxes do
		if palette ~= nil and palette[box.color] == nil then
			table.insert(errors, string.format("%s/%s: unknown palette color %s", label, box.name, tostring(box.color)))
		end
	end
	return { errors = errors, warnings = warnings, ok = #errors == 0 and #warnings == 0 }
end

function BiomeKits.validateAll(assetBudget: any): Validation
	local errors: { string } = {}
	local warnings: { string } = {}
	for _, biomeId in BiomeKits.BIOME_IDS do
		for _, model in BiomeKits.modelsFor(biomeId) do
			local result = BiomeKits.validateModel(biomeId, model, assetBudget)
			for _, message in result.errors do
				table.insert(errors, message)
			end
			for _, message in result.warnings do
				table.insert(warnings, message)
			end
		end
	end
	return { errors = errors, warnings = warnings, ok = #errors == 0 and #warnings == 0 }
end

return table.freeze(BiomeKits)
