--!strict
-- BLOCK EXPRESS — Echo definitions (phase 5): 5 Forêt Echoes (spawned on the Forêt island) and
-- 5 Désert Echoes (rigs ready for the Désert biome). Pure data: no Roblox APIs.
-- Each rig lists 12–18 boxes (Parts); CreatureBuilder adds rarity VFX (0–2 parts) and 3 chroma
-- trail parts, so every rig stays at 15–23 parts, 0 MeshParts and ≤ 4 tints per face.
-- Values from GDD part 1 § 5: rarity weights 60/27/10/3, first-discovery XP 20/50/100/250,
-- chroma 1/64 (1/100 legendary), 10 active creatures max, party animation and chroma trail.

export type RigBox = {
	name: string,
	size: { number },
	pos: { number },
	color: { number },
	vfx: boolean?,
}

export type CreatureDef = {
	id: string,
	name: string,
	biome: string,
	zone: string?,
	rarity: string,
	bait: string,
	anecdote: string,
	spawn: { x: number, y: number, z: number }?,
	rig: { boxes: { RigBox } },
	parts: number,
	triangles: number,
	meshParts: number,
	tonesPerFace: number,
}

local function box(
	name: string,
	sx: number,
	sy: number,
	sz: number,
	x: number,
	y: number,
	z: number,
	color: { number }
): RigBox
	return { name = name, size = { sx, sy, sz }, pos = { x, y, z }, color = color }
end

local function vfxBox(
	name: string,
	sx: number,
	sy: number,
	sz: number,
	x: number,
	y: number,
	z: number,
	color: { number }
): RigBox
	return { name = name, size = { sx, sy, sz }, pos = { x, y, z }, color = color, vfx = true }
end

local function baseRig(bodyColor: { number }, accentColor: { number }, eyeColor: { number }): { RigBox }
	return {
		box("Body", 2.2, 1.4, 3.0, 0, 1.5, 0, bodyColor),
		box("Head", 1.5, 1.3, 1.5, 0, 2.6, 1.7, bodyColor),
		box("Snout", 0.8, 0.6, 0.7, 0, 2.4, 2.6, accentColor),
		box("EyeLeft", 0.25, 0.25, 0.2, 0.45, 2.85, 2.35, eyeColor),
		box("EyeRight", 0.25, 0.25, 0.2, -0.45, 2.85, 2.35, eyeColor),
		box("EarLeft", 0.35, 0.7, 0.3, 0.55, 3.4, 1.5, accentColor),
		box("EarRight", 0.35, 0.7, 0.3, -0.55, 3.4, 1.5, accentColor),
		box("LegFrontLeft", 0.45, 1.0, 0.45, 0.65, 0.5, 1.0, accentColor),
		box("LegFrontRight", 0.45, 1.0, 0.45, -0.65, 0.5, 1.0, accentColor),
		box("LegBackLeft", 0.45, 1.0, 0.45, 0.65, 0.5, -1.0, accentColor),
		box("LegBackRight", 0.45, 1.0, 0.45, -0.65, 0.5, -1.0, accentColor),
		box("Tail", 0.6, 0.6, 1.2, 0, 1.8, -2.0, accentColor),
	}
end

local function append(base: { RigBox }, extra: { RigBox }): { RigBox }
	local out: { RigBox } = {}
	for _, item in base do
		table.insert(out, item)
	end
	for _, item in extra do
		table.insert(out, item)
	end
	return out
end

-- Adds the rarity VFX and chroma trail parts to a rig and fills the computed fields.
local function makeDef(
	id: string,
	name: string,
	biome: string,
	rarity: string,
	bait: string,
	anecdote: string,
	spawn: { x: number, y: number, z: number }?,
	boxes: { RigBox }
): CreatureDef
	local toned: { RigBox } = {}
	for _, item in boxes do
		if item.vfx ~= true then
			table.insert(toned, item)
		end
	end
	if rarity == "Rare" then
		table.insert(toned, vfxBox("VFX_Spark", 0.25, 0.25, 0.25, 1.5, 3.2, -0.6, { 255, 240, 190 }))
	elseif rarity == "Epic" then
		table.insert(toned, vfxBox("VFX_LightColumn", 1.2, 9.0, 1.2, 0, 4.5, 0, { 196, 160, 255 }))
		table.insert(toned, vfxBox("VFX_ColumnBase", 1.8, 0.2, 1.8, 0, 0.1, 0, { 176, 132, 240 }))
	elseif rarity == "Legendary" then
		table.insert(toned, vfxBox("VFX_Aura", 3.6, 0.2, 3.6, 0, 0.1, 0, { 255, 222, 130 }))
		table.insert(toned, vfxBox("VFX_Crown", 2.6, 0.55, 2.6, 0, 4.3, 1.5, { 252, 232, 156 }))
	end
	-- Chroma trail: always built, shown only on a chromatique spawn (Transparency 0.2 vs 1).
	table.insert(toned, vfxBox("VFX_RainbowTrail1", 0.35, 0.35, 1.4, 0.8, 1.8, -2.6, { 246, 110, 128 }))
	table.insert(toned, vfxBox("VFX_RainbowTrail2", 0.35, 0.35, 1.4, 0, 1.7, -2.9, { 250, 214, 110 }))
	table.insert(toned, vfxBox("VFX_RainbowTrail3", 0.35, 0.35, 1.4, -0.8, 1.8, -2.6, { 116, 214, 246 }))
	local parts = #toned
	return {
		id = id,
		name = name,
		biome = biome,
		rarity = rarity,
		bait = bait,
		anecdote = anecdote,
		spawn = spawn,
		rig = { boxes = toned },
		parts = parts,
		triangles = parts * 12,
		meshParts = 0,
		tonesPerFace = 4,
	}
end

local FOREST_BAIT = "AppatDeSylve"
local DESERT_BAIT = "AppatMineral"
local ICE_BAIT = "AppatDeGivre"
local SKY_BAIT = "AppatDEther"
local VOLCANO_BAIT = "AppatDeBraise"

local CREATURES: { CreatureDef } = {
	-- Forêt de Sylve (5) — spawned on the Forêt island.
	makeDef(
		"Sporrin",
		"Sporrin",
		"Foret",
		"Common",
		FOREST_BAIT,
		"Un petit champignon à pattes qui applaudit quand la pluie arrive.",
		{ x = 28, y = 5, z = 642 },
		append(baseRig({ 232, 214, 188 }, { 235, 140, 72 }, { 70, 48, 36 }), {
			box("Cap", 3.2, 0.7, 3.2, 0, 3.7, 0.4, { 235, 140, 72 }),
			box("CapSpot1", 0.5, 0.2, 0.5, 0.7, 4.1, 0.7, { 255, 236, 210 }),
			box("CapSpot2", 0.45, 0.2, 0.45, -0.6, 4.1, 0.2, { 255, 236, 210 }),
			box("CapStem", 1.0, 0.7, 1.0, 0, 3.1, 0.4, { 240, 222, 196 }),
		})
	),
	makeDef(
		"Brindille",
		"Brindille",
		"Foret",
		"Common",
		FOREST_BAIT,
		"Un faon de bois curieux qui suit les éclats de lumière.",
		{ x = 62, y = 5, z = 554 },
		append(baseRig({ 168, 128, 88 }, { 216, 184, 132 }, { 90, 60, 30 }), {
			box("AntlerLeft1", 0.22, 0.9, 0.22, 0.45, 4.1, 1.5, { 216, 184, 132 }),
			box("AntlerLeft2", 0.22, 0.7, 0.22, 0.9, 4.6, 1.5, { 216, 184, 132 }),
			box("AntlerRight1", 0.22, 0.9, 0.22, -0.45, 4.1, 1.5, { 216, 184, 132 }),
			box("AntlerRight2", 0.22, 0.7, 0.22, -0.9, 4.6, 1.5, { 216, 184, 132 }),
		})
	),
	makeDef(
		"Chantelune",
		"Chantelune",
		"Foret",
		"Rare",
		FOREST_BAIT,
		"Une chouette-champignon qui chante seulement les nuits de spores.",
		{ x = 44, y = 5, z = 654 },
		append(baseRig({ 188, 176, 232 }, { 238, 232, 250 }, { 246, 214, 120 }), {
			box("WingLeft", 0.35, 1.6, 2.2, 1.5, 2.4, 0, { 216, 206, 244 }),
			box("WingRight", 0.35, 1.6, 2.2, -1.5, 2.4, 0, { 216, 206, 244 }),
			box("MoonCrest", 1.0, 0.4, 0.25, 0, 3.6, 1.7, { 246, 232, 168 }),
			box("MoonGem", 0.3, 0.3, 0.2, 0, 3.35, 2.1, { 160, 230, 236 }),
		})
	),
	makeDef(
		"Sylvocorne",
		"Sylvocorne",
		"Foret",
		"Epic",
		FOREST_BAIT,
		"Un grand cerf végétal dont les bois portent de jeunes pousses.",
		{ x = 100, y = 5, z = 596 },
		append(baseRig({ 92, 150, 104 }, { 144, 196, 120 }, { 246, 206, 112 }), {
			box("AntlerLeft1", 0.25, 1.1, 0.25, 0.5, 4.2, 1.5, { 190, 156, 106 }),
			box("AntlerLeft2", 0.25, 1.0, 0.25, 1.1, 4.8, 1.5, { 190, 156, 106 }),
			box("AntlerLeft3", 0.25, 0.8, 0.25, 1.6, 5.3, 1.5, { 190, 156, 106 }),
			box("AntlerRight1", 0.25, 1.1, 0.25, -0.5, 4.2, 1.5, { 190, 156, 106 }),
			box("AntlerRight2", 0.25, 1.0, 0.25, -1.1, 4.8, 1.5, { 190, 156, 106 }),
			box("AntlerRight3", 0.25, 0.8, 0.25, -1.6, 5.3, 1.5, { 190, 156, 106 }),
		})
	),
	makeDef(
		"Moussarbre",
		"Moussarbre",
		"Foret",
		"Legendary",
		FOREST_BAIT,
		"L'esprit-arbre endormi de la clairière cachée, éveillé par les trois totems.",
		{ x = 80, y = 5, z = 662 },
		append(baseRig({ 112, 92, 72 }, { 112, 176, 104 }, { 120, 230, 200 }), {
			box("Canopy1", 3.2, 0.9, 3.2, 0, 4.2, 0.2, { 104, 168, 98 }),
			box("Canopy2", 2.6, 0.8, 2.6, 0, 4.9, 0.2, { 120, 190, 112 }),
			box("Canopy3", 1.8, 0.7, 1.8, 0, 5.5, 0.2, { 140, 206, 124 }),
			box("RootLeft", 1.4, 0.4, 0.5, 1.3, 0.3, -0.8, { 96, 78, 60 }),
			box("RootRight", 1.4, 0.4, 0.5, -1.3, 0.3, -0.8, { 96, 78, 60 }),
			box("Blossom", 0.5, 0.5, 0.5, 0, 5.95, 0.2, { 248, 216, 144 }),
		})
	),

	-- Désert de cristal (5) — rigs ready for the future biome, not spawned on the Forêt island.
	makeDef(
		"Sablix",
		"Sablix",
		"Desert",
		"Common",
		DESERT_BAIT,
		"Un lézard des dunes qui se chauffe au soleil en clignant des yeux.",
		{ x = 28, y = 5, z = 584 },
		append(baseRig({ 226, 196, 138 }, { 196, 140, 84 }, { 84, 64, 40 }), {
			box("TailTip", 0.4, 0.4, 0.9, 0, 1.8, -2.9, { 196, 140, 84 }),
			box("Crest1", 0.25, 0.5, 0.8, 0, 2.45, 0.4, { 196, 140, 84 }),
			box("Crest2", 0.25, 0.4, 0.6, 0, 2.4, -0.6, { 196, 140, 84 }),
		})
	),
	makeDef(
		"Cristou",
		"Cristou",
		"Desert",
		"Common",
		DESERT_BAIT,
		"Un scarabée qui pousse une bille de verre plus grosse que lui.",
		{ x = 36, y = 5, z = 616 },
		append(baseRig({ 72, 168, 168 }, { 150, 230, 230 }, { 246, 214, 120 }), {
			box("Shell", 2.6, 0.9, 2.8, 0, 2.45, -0.2, { 58, 140, 146 }),
			box("GlassBall", 1.1, 1.1, 1.1, 0, 1.4, 2.6, { 190, 240, 244 }),
			box("LegSpikeLeft", 0.3, 0.6, 0.3, 1.25, 1.2, 0, { 150, 230, 230 }),
			box("LegSpikeRight", 0.3, 0.6, 0.3, -1.25, 1.2, 0, { 150, 230, 230 }),
		})
	),
	makeDef(
		"Miragelle",
		"Miragelle",
		"Desert",
		"Rare",
		DESERT_BAIT,
		"Un renard-fennec dont les oreilles de quartz chantent dans le vent.",
		{ x = 56, y = 5, z = 584 },
		append(baseRig({ 232, 184, 150 }, { 212, 232, 250 }, { 246, 190, 96 }), {
			box("EarTipLeft", 0.3, 0.6, 0.2, 0.55, 4.0, 1.5, { 190, 228, 248 }),
			box("EarTipRight", 0.3, 0.6, 0.2, -0.55, 4.0, 1.5, { 190, 228, 248 }),
			box("TailTip", 0.55, 0.55, 1.0, 0, 1.9, -2.7, { 246, 236, 224 }),
			box("QuartzTuft", 0.7, 0.7, 0.3, 0, 3.3, 1.35, { 212, 232, 250 }),
		})
	),
	makeDef(
		"Dunodon",
		"Dunodon",
		"Desert",
		"Epic",
		DESERT_BAIT,
		"Une tortue-dune qui porte une véritable crête de cristaux.",
		{ x = 70, y = 5, z = 606 },
		append(baseRig({ 148, 148, 96 }, { 224, 196, 136 }, { 120, 196, 120 }), {
			box("Shell1", 2.8, 0.7, 3.0, 0, 2.5, -0.2, { 128, 124, 80 }),
			box("Shell2", 2.0, 0.5, 2.2, 0, 2.95, -0.2, { 164, 160, 104 }),
			box("Crystal1", 0.35, 1.2, 0.35, 0.8, 3.6, 0.4, { 246, 206, 130 }),
			box("Crystal2", 0.35, 0.9, 0.35, -0.6, 3.5, -0.6, { 246, 206, 130 }),
			box("Crystal3", 0.3, 0.7, 0.3, 0.2, 3.4, 1.2, { 246, 206, 130 }),
		})
	),
	makeDef(
		"Solarion",
		"Solarion",
		"Desert",
		"Legendary",
		DESERT_BAIT,
		"Le colosse de quartz solaire, gardien du secret des Dunes.",
		{ x = 66, y = 5, z = 630 },
		append(baseRig({ 244, 196, 84 }, { 255, 236, 180 }, { 255, 248, 220 }), {
			box("Spike1", 0.4, 1.6, 0.4, 0.8, 3.8, 0.6, { 255, 226, 140 }),
			box("Spike2", 0.4, 1.2, 0.4, -0.8, 3.6, 0.6, { 255, 226, 140 }),
			box("Spike3", 0.4, 1.0, 0.4, 0.6, 3.5, -0.8, { 255, 226, 140 }),
			box("Spike4", 0.4, 1.4, 0.4, -0.6, 3.7, -0.8, { 255, 226, 140 }),
			box("Halo", 3.0, 0.18, 3.0, 0, 5.4, 0, { 255, 240, 190 }),
			box("SunCrown", 1.2, 0.5, 0.25, 0, 3.6, 1.7, { 255, 236, 180 }),
		})
	),

	-- Royaume glacé (5) — spawned on the RoyaumeGlace island.
	makeDef(
		"Floconne",
		"Floconne",
		"RoyaumeGlace",
		"Common",
		ICE_BAIT,
		"Un petit renne de neige qui laisse une traînée de givre derrière lui.",
		{ x = 28, y = 5, z = 584 },
		append(baseRig({ 236, 244, 252 }, { 168, 214, 240 }, { 64, 104, 150 }), {
			box("AntlerLeft", 0.22, 0.8, 0.22, 0.45, 4.0, 1.5, { 196, 226, 246 }),
			box("AntlerRight", 0.22, 0.8, 0.22, -0.45, 4.0, 1.5, { 196, 226, 246 }),
			box("FrostTail", 0.5, 0.5, 0.9, 0, 1.9, -2.6, { 196, 232, 250 }),
			box("SnowCrest", 0.7, 0.3, 0.3, 0, 3.2, 1.3, { 255, 255, 255 }),
		})
	),
	makeDef(
		"Givri",
		"Givri",
		"RoyaumeGlace",
		"Common",
		ICE_BAIT,
		"Un oiseau de glace qui siffle quand le vent tourne.",
		{ x = 36, y = 5, z = 616 },
		append(baseRig({ 196, 226, 246 }, { 120, 178, 228 }, { 52, 84, 128 }), {
			box("WingLeft", 0.3, 1.1, 1.8, 1.25, 2.4, 0, { 228, 244, 255 }),
			box("WingRight", 0.3, 1.1, 1.8, -1.25, 2.4, 0, { 228, 244, 255 }),
			box("Beak", 0.4, 0.3, 0.5, 0, 2.5, 2.9, { 250, 210, 120 }),
			box("IceCrest", 0.3, 0.6, 0.3, 0, 3.6, 1.4, { 160, 236, 250 }),
		})
	),
	makeDef(
		"Givrelin",
		"Givrelin",
		"RoyaumeGlace",
		"Rare",
		ICE_BAIT,
		"Un renard argenté dont la queue brille comme une aurore.",
		{ x = 56, y = 5, z = 584 },
		append(baseRig({ 220, 232, 246 }, { 150, 192, 236 }, { 90, 116, 196 }), {
			box("TailGlow", 0.6, 0.6, 1.2, 0, 2.0, -2.8, { 160, 236, 214 }),
			box("EarLeftCrystal", 0.26, 0.5, 0.22, 0.55, 3.95, 1.5, { 190, 244, 228 }),
			box("EarRightCrystal", 0.26, 0.5, 0.22, -0.55, 3.95, 1.5, { 190, 244, 228 }),
			box("AuroraTuft", 0.8, 0.4, 0.3, 0, 3.15, 1.3, { 150, 226, 208 }),
		})
	),
	makeDef(
		"Yetika",
		"Yetika",
		"RoyaumeGlace",
		"Epic",
		ICE_BAIT,
		"Un yéti curieux qui adore les éclats d'aurore.",
		{ x = 70, y = 5, z = 606 },
		append(baseRig({ 232, 242, 250 }, { 160, 212, 242 }, { 82, 122, 186 }), {
			box("HornLeft", 0.3, 0.8, 0.3, 0.5, 3.8, 1.5, { 150, 226, 214 }),
			box("HornRight", 0.3, 0.8, 0.3, -0.5, 3.8, 1.5, { 150, 226, 214 }),
			box("FurMantle", 2.6, 0.6, 2.0, 0, 2.35, 0, { 246, 250, 255 }),
			box("IceShard1", 0.3, 0.9, 0.3, 0.9, 3.2, -0.8, { 170, 236, 246 }),
			box("IceShard2", 0.3, 0.7, 0.3, -0.9, 3.1, -0.8, { 170, 236, 246 }),
		})
	),
	makeDef(
		"Stellacorne",
		"Stellacorne",
		"RoyaumeGlace",
		"Legendary",
		ICE_BAIT,
		"Le cerf légendaire des Cimes, gardien du Noyau de Givre.",
		{ x = 66, y = 5, z = 624 },
		append(baseRig({ 228, 244, 252 }, { 148, 226, 212 }, { 120, 108, 218 }), {
			box("AntlerLeft1", 0.26, 1.1, 0.26, 0.5, 4.2, 1.5, { 190, 238, 228 }),
			box("AntlerLeft2", 0.26, 1.0, 0.26, 1.1, 4.8, 1.5, { 190, 238, 228 }),
			box("AntlerRight1", 0.26, 1.1, 0.26, -0.5, 4.2, 1.5, { 190, 238, 228 }),
			box("AntlerRight2", 0.26, 1.0, 0.26, -1.1, 4.8, 1.5, { 190, 238, 228 }),
			box("StarGem", 0.55, 0.55, 0.3, 0, 3.3, 2.15, { 250, 240, 170 }),
			box("FrostMane", 1.8, 0.5, 0.6, 0, 3.0, 1.1, { 208, 240, 250 }),
		})
	),

	-- Îles célestes (5) — spawned on the IlesCelestes island.
	makeDef(
		"Nuagibus",
		"Nuagibus",
		"IlesCelestes",
		"Common",
		SKY_BAIT,
		"Un mouton-nuage qui flotte sans jamais toucher le sol.",
		{ x = 28, y = 5, z = 584 },
		append(baseRig({ 250, 244, 252 }, { 206, 228, 250 }, { 92, 110, 158 }), {
			box("Wool1", 2.6, 0.8, 2.4, 0, 2.75, -0.1, { 255, 250, 255 }),
			box("Wool2", 1.6, 0.6, 1.4, 0.5, 3.25, 0.2, { 244, 238, 252 }),
			box("CloudTail", 0.7, 0.7, 0.7, 0, 2.1, -2.5, { 236, 244, 255 }),
			box("GoldBell", 0.35, 0.35, 0.35, 0, 2.0, 2.5, { 248, 214, 122 }),
		})
	),
	makeDef(
		"Zephirin",
		"Zephirin",
		"IlesCelestes",
		"Common",
		SKY_BAIT,
		"Un esprit du vent joueur qui tourbillonne autour des girouettes.",
		{ x = 36, y = 5, z = 616 },
		append(baseRig({ 214, 236, 252 }, { 172, 224, 246 }, { 94, 140, 180 }), {
			box("WingLeft", 0.25, 1.4, 1.6, 1.35, 2.5, 0, { 226, 244, 255 }),
			box("WingRight", 0.25, 1.4, 1.6, -1.35, 2.5, 0, { 226, 244, 255 }),
			box("SwirlRing", 2.6, 0.18, 2.6, 0, 1.1, 0, { 184, 230, 250 }),
			box("WindTuft", 0.6, 0.6, 0.3, 0, 3.35, 1.3, { 250, 236, 250 }),
		})
	),
	makeDef(
		"Astroblou",
		"Astroblou",
		"IlesCelestes",
		"Rare",
		SKY_BAIT,
		"Une petite créature étoilée qui clignote au rythme des cloches.",
		{ x = 56, y = 5, z = 584 },
		append(baseRig({ 176, 196, 248 }, { 250, 232, 160 }, { 70, 76, 140 }), {
			box("StarTip1", 0.35, 0.35, 0.35, 0.55, 3.9, 1.5, { 255, 238, 164 }),
			box("StarTip2", 0.35, 0.35, 0.35, -0.55, 3.9, 1.5, { 255, 238, 164 }),
			box("Halo", 2.0, 0.16, 2.0, 0, 3.3, 0, { 255, 240, 190 }),
			box("Stardust", 0.6, 0.5, 1.0, 0, 1.9, -2.6, { 214, 208, 250 }),
		})
	),
	makeDef(
		"Aerocerf",
		"Aerocerf",
		"IlesCelestes",
		"Epic",
		SKY_BAIT,
		"Un cerf ailé dont les bois captent la lumière des nuages.",
		{ x = 70, y = 5, z = 606 },
		append(baseRig({ 246, 236, 244 }, { 214, 224, 250 }, { 160, 110, 206 }), {
			box("AntlerLeft1", 0.25, 1.0, 0.25, 0.5, 4.2, 1.5, { 250, 228, 160 }),
			box("AntlerLeft2", 0.25, 0.9, 0.25, 1.0, 4.8, 1.5, { 250, 228, 160 }),
			box("AntlerRight1", 0.25, 1.0, 0.25, -0.5, 4.2, 1.5, { 250, 228, 160 }),
			box("AntlerRight2", 0.25, 0.9, 0.25, -1.0, 4.8, 1.5, { 250, 228, 160 }),
			box("FeatherWingLeft", 0.28, 1.3, 2.0, 1.5, 2.7, -0.1, { 230, 236, 255 }),
			box("FeatherWingRight", 0.28, 1.3, 2.0, -1.5, 2.7, -0.1, { 230, 236, 255 }),
		})
	),
	makeDef(
		"Etherion",
		"Etherion",
		"IlesCelestes",
		"Legendary",
		SKY_BAIT,
		"L'oiseau légendaire du Nid, gardien du Noyau d'Éther.",
		{ x = 74, y = 5, z = 632 },
		append(baseRig({ 250, 242, 226 }, { 250, 220, 138 }, { 150, 104, 204 }), {
			box("WingLeft1", 0.3, 1.7, 2.4, 1.55, 2.8, 0, { 255, 246, 224 }),
			box("WingLeft2", 0.3, 1.3, 1.8, 2.2, 2.4, -0.2, { 238, 244, 255 }),
			box("WingRight1", 0.3, 1.7, 2.4, -1.55, 2.8, 0, { 255, 246, 224 }),
			box("WingRight2", 0.3, 1.3, 1.8, -2.2, 2.4, -0.2, { 238, 244, 255 }),
			box("SkyCrown", 1.2, 0.45, 0.3, 0, 3.75, 1.6, { 250, 232, 160 }),
			box("StarPlume", 0.35, 1.2, 0.35, 0, 3.9, -2.2, { 190, 224, 255 }),
		})
	),

	-- Monde volcanique (5) — spawned on the MondeVolcanique island.
	makeDef(
		"Brasix",
		"Brasix",
		"MondeVolcanique",
		"Common",
		VOLCANO_BAIT,
		"Un lézard de braise qui danse sur les pierres chaudes.",
		{ x = 28, y = 5, z = 584 },
		append(baseRig({ 88, 74, 78 }, { 250, 132, 62 }, { 255, 214, 112 }), {
			box("EmberTail", 0.5, 0.5, 1.0, 0, 1.9, -2.8, { 252, 120, 54 }),
			box("BackFin1", 0.3, 0.5, 0.7, 0, 2.45, 0.4, { 250, 150, 70 }),
			box("BackFin2", 0.3, 0.4, 0.5, 0, 2.4, -0.6, { 250, 150, 70 }),
			box("MagmaSpot", 0.45, 0.3, 0.45, 0.6, 2.25, 0.2, { 255, 190, 80 }),
		})
	),
	makeDef(
		"Brasio",
		"Brasio",
		"MondeVolcanique",
		"Common",
		VOLCANO_BAIT,
		"Un petit phénix qui renaît à chaque geyser de cendres.",
		{ x = 36, y = 5, z = 616 },
		append(baseRig({ 214, 94, 58 }, { 255, 178, 72 }, { 255, 232, 150 }), {
			box("WingLeft", 0.28, 1.3, 1.8, 1.3, 2.7, 0, { 252, 144, 64 }),
			box("WingRight", 0.28, 1.3, 1.8, -1.3, 2.7, 0, { 252, 144, 64 }),
			box("FlameCrest", 0.45, 0.9, 0.3, 0, 3.7, 1.2, { 255, 196, 84 }),
			box("Beak", 0.4, 0.3, 0.5, 0, 2.6, 2.9, { 255, 222, 132 }),
		})
	),
	makeDef(
		"Pyrofee",
		"Pyrofee",
		"MondeVolcanique",
		"Rare",
		VOLCANO_BAIT,
		"Une salamandre de lave dont le corps crépite doucement.",
		{ x = 56, y = 5, z = 584 },
		append(baseRig({ 132, 66, 62 }, { 252, 136, 64 }, { 255, 226, 120 }), {
			box("FlameTail", 0.55, 0.55, 1.0, 0, 2.0, -2.8, { 255, 164, 64 }),
			box("CinderHornLeft", 0.25, 0.6, 0.25, 0.45, 3.8, 1.5, { 255, 190, 90 }),
			box("CinderHornRight", 0.25, 0.6, 0.25, -0.45, 3.8, 1.5, { 255, 190, 90 }),
			box("LavaVein", 0.7, 0.16, 2.0, 0, 2.24, 0, { 255, 126, 58 }),
		})
	),
	makeDef(
		"Magmarok",
		"Magmarok",
		"MondeVolcanique",
		"Epic",
		VOLCANO_BAIT,
		"Un golem de basalte qui porte des veines de magma incandescent.",
		{ x = 70, y = 5, z = 606 },
		append(baseRig({ 78, 70, 80 }, { 250, 118, 54 }, { 255, 206, 98 }), {
			box("ShoulderLeft", 0.9, 0.8, 0.9, 1.5, 2.6, 0.3, { 96, 86, 94 }),
			box("ShoulderRight", 0.9, 0.8, 0.9, -1.5, 2.6, 0.3, { 96, 86, 94 }),
			box("MagmaCore", 0.6, 0.6, 0.25, 0, 2.4, 1.52, { 255, 140, 58 }),
			box("CrackShoulder", 0.25, 0.5, 0.7, 1.55, 2.9, 0.2, { 255, 160, 70 }),
			box("CrackBack", 0.5, 0.5, 0.25, 0, 2.0, -1.55, { 255, 140, 58 }),
		})
	),
	makeDef(
		"Volkanos",
		"Volkanos",
		"MondeVolcanique",
		"Legendary",
		VOLCANO_BAIT,
		"Le colosse volcanique du Cratère battant, gardien du Noyau de Magma.",
		{ x = 66, y = 5, z = 630 },
		append(baseRig({ 62, 54, 66 }, { 250, 108, 48 }, { 255, 224, 112 }), {
			box("HornLeft", 0.35, 1.3, 0.35, 0.6, 4.1, 1.5, { 84, 74, 84 }),
			box("HornRight", 0.35, 1.3, 0.35, -0.6, 4.1, 1.5, { 84, 74, 84 }),
			box("MagmaCrown", 1.6, 0.4, 0.35, 0, 3.65, 1.5, { 255, 160, 64 }),
			box("ChestCore", 0.8, 0.8, 0.3, 0, 2.1, 1.58, { 255, 118, 48 }),
			box("EmberWingLeft", 0.3, 1.2, 1.8, 1.5, 2.7, -0.1, { 176, 58, 44 }),
			box("EmberWingRight", 0.3, 1.2, 1.8, -1.5, 2.7, -0.1, { 176, 58, 44 }),
		})
	),
}

local ZONES: { [string]: string } = {
	Sporrin = "Clairière sud",
	Brindille = "Lisière ouest",
	Chantelune = "Clairière nord",
	Sylvocorne = "Lisière est",
	Moussarbre = "Cœur de la Sylve",
	Sablix = "Dunes",
	Cristou = "Champ de cristal",
	Miragelle = "Oasis",
	Dunodon = "Arche de sable",
	Solarion = "Cratère solaire",
	Floconne = "Terrasses de neige",
	Givri = "Lac gelé",
	Givrelin = "Arches de glace",
	Yetika = "Sentier de montagne",
	Stellacorne = "Sommet de la Montagne de Givre",
	Nuagibus = "Île principale",
	Zephirin = "Ponts de nuages",
	Astroblou = "Îlot des étoiles",
	Aerocerf = "Courants ascendants",
	Etherion = "Nid de l'Éthérion",
	Brasix = "Falaises de basalte",
	Brasio = "Geysers de cendres",
	Pyrofee = "Rivières de lave",
	Magmarok = "Cratère central",
	Volkanos = "Cratère battant",
}

local BY_ID: { [string]: CreatureDef } = {}
for _, def in CREATURES do
	def.zone = ZONES[def.id] or def.biome
	BY_ID[def.id] = def
end

local CreatureDefs: any = {
	ALL = CREATURES,
	BY_ID = BY_ID,
	FORET = { "Sporrin", "Brindille", "Chantelune", "Sylvocorne", "Moussarbre" },
	DESERT = { "Sablix", "Cristou", "Miragelle", "Dunodon", "Solarion" },
	ROYAUMEGLACE = { "Floconne", "Givri", "Givrelin", "Yetika", "Stellacorne" },
	ILESCELESTES = { "Nuagibus", "Zephirin", "Astroblou", "Aerocerf", "Etherion" },
	MONDEVOLCANIQUE = { "Brasix", "Brasio", "Pyrofee", "Magmarok", "Volkanos" },
	ACTIVE_BUDGET = 9000,
}

function CreatureDefs.get(id: string): CreatureDef?
	return BY_ID[id]
end

function CreatureDefs.forBiome(biomeId: string): { CreatureDef }
	local out: { CreatureDef } = {}
	for _, def in CREATURES do
		if def.biome == biomeId then
			table.insert(out, def)
		end
	end
	return out
end

return table.freeze(CreatureDefs)
