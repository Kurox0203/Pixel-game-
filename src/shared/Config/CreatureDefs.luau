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
		nil,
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
		nil,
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
		nil,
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
		nil,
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
		nil,
		append(baseRig({ 244, 196, 84 }, { 255, 236, 180 }, { 255, 248, 220 }), {
			box("Spike1", 0.4, 1.6, 0.4, 0.8, 3.8, 0.6, { 255, 226, 140 }),
			box("Spike2", 0.4, 1.2, 0.4, -0.8, 3.6, 0.6, { 255, 226, 140 }),
			box("Spike3", 0.4, 1.0, 0.4, 0.6, 3.5, -0.8, { 255, 226, 140 }),
			box("Spike4", 0.4, 1.4, 0.4, -0.6, 3.7, -0.8, { 255, 226, 140 }),
			box("Halo", 3.0, 0.18, 3.0, 0, 5.4, 0, { 255, 240, 190 }),
			box("SunCrown", 1.2, 0.5, 0.25, 0, 3.6, 1.7, { 255, 236, 180 }),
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
