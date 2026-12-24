// Builds the voxel model manifest and the static gallery from game definitions,
// the GeoMeshy build reports and the actual GLB files.
//
//   node scripts/build-voxel-catalog.mjs
//
// Outputs:
//   assets/BLOCK_EXPRESS/models/models-manifest.json
//   docs/BLOCK_EXPRESS/MODELES_VOXEL.html

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const MODELS_DIR = "assets/BLOCK_EXPRESS/models";
const PREVIEWS_DIR = `${MODELS_DIR}/previews`;
const MANIFEST_PATH = `${MODELS_DIR}/models-manifest.json`;
const DEFS_PATH = "src/shared/Game/VoxelModelDefs.luau";
const GALLERY_PATH = "docs/BLOCK_EXPRESS/MODELES_VOXEL.html";
const BUILD_DIR = "build/geo-models";

const BIOMES = [
	{ key: "Foret", slug: "foret", label: "Forêt", emoji: "🌲" },
	{ key: "Desert", slug: "desert", label: "Désert", emoji: "🏜️" },
	{ key: "RoyaumeGlace", slug: "royaume_glace", label: "Royaume glacé", emoji: "❄️" },
	{ key: "IlesCelestes", slug: "iles_celestes", label: "Îles célestes", emoji: "☁️" },
	{ key: "MondeVolcanique", slug: "monde_volcanique", label: "Monde volcanique", emoji: "🌋" },
];
const BIOME_BY_KEY = Object.fromEntries(BIOMES.map((biome) => [biome.key, biome]));
const BIOME_BY_SLUG = Object.fromEntries(BIOMES.map((biome) => [biome.slug, biome]));

const GROUP_META = [
	{ slug: "foret", title: "Forêt — kit de décor", emoji: "🌲", blurb: "Arbres géants, champignons, rochers, coffres et quai du biome Forêt." },
	{ slug: "desert", title: "Désert — kit de décor", emoji: "🏜️", blurb: "Cristaux, arches de grès, cactus, palmiers et lanternes des dunes." },
	{ slug: "royaume_glace", title: "Royaume glacé — kit de décor", emoji: "❄️", blurb: "Pics de glacier, arche de givre, sapin de neige et cristaux d'aurore." },
	{ slug: "iles_celestes", title: "Îles célestes — kit de décor", emoji: "☁️", blurb: "Îlots de nuage, arches du ciel, cascade, cloche et arbre flottant." },
	{ slug: "monde_volcanique", title: "Monde volcanique — kit de décor", emoji: "🌋", blurb: "Basalte, geyser de cendres, obsidienne, soufre et lave." },
	{ slug: "echos", title: "Échos — 25 créatures", emoji: "🐾", blurb: "Les 25 Échos des cinq biomes, du Commun au Légendaire." },
	{ slug: "train", title: "Train — locomotive et 6 wagons", emoji: "🚂", blurb: "Locomotive T0 Vapeur de Bois et les six wagons thématiques." },
	{ slug: "gare", title: "Gare et quai", emoji: "🚉", blurb: "Hall de gare complet et module de quai." },
	{ slug: "territoires", title: "Territoires — 5 îles", emoji: "🗺️", blurb: "Terrains voxel des cinq biomes, fidèles au heightPlan du jeu." },
	{ slug: "ressources", title: "Ressources — 20 nœuds et 5 veines", emoji: "⛏️", blurb: "Nœuds communs, nœuds rares et grandes veines co-op." },
	{ slug: "secrets", title: "Secrets et interactifs", emoji: "🗿", blurb: "Totems, voûtes, gardiens de biome et cloche de vent." },
];
const GROUP_BY_SLUG = Object.fromEntries(GROUP_META.map((group) => [group.slug, group]));

const RARITY_LABELS = { Common: "Commun", Rare: "Rare", Epic: "Épique", Legendary: "Légendaire" };
const RARITY_ORDER = { Common: 0, Rare: 1, Epic: 2, Legendary: 3 };

function read(relativePath) {
	return fs.readFileSync(path.join(ROOT, relativePath), "utf8");
}

function slugify(value) {
	return value
		.normalize("NFD")
		.replace(/[\u0300-\u036f]/g, "")
		.toLowerCase()
		.replace(/[^a-z0-9]+/g, "_")
		.replace(/^_+|_+$/g, "");
}

function parseSpecs(source) {
	const specs = [];
	const pattern = /spec\(\s*"([^"]+)",\s*"([^"]+)",\s*"([^"]+)",\s*"([^"]*)"/g;
	let match;
	while ((match = pattern.exec(source)) !== null) {
		const id = match[1];
		specs.push({
			id,
			fileId: slugify(id),
			name: match[2],
			category: match[3],
			description: match[4],
		});
	}
	return specs;
}

function inspectGlb(relativePath) {
	const buffer = fs.readFileSync(path.join(ROOT, relativePath));
	if (buffer.toString("utf8", 0, 4) !== "glTF") throw new Error(`${relativePath}: not a GLB`);
	const jsonLength = buffer.readUInt32LE(12);
	const json = JSON.parse(buffer.toString("utf8", 20, 20 + jsonLength));
	const accessors = json.accessors ?? [];
	const meshes = json.meshes ?? [];
	let triangles = 0;
	let primitives = 0;
	const attributeSet = new Set();
	for (const mesh of meshes) {
		for (const primitive of mesh.primitives ?? []) {
			primitives += 1;
			for (const name of Object.keys(primitive.attributes ?? {})) attributeSet.add(name);
			if (primitive.indices !== undefined) {
				triangles += accessors[primitive.indices].count / 3;
			} else {
				triangles += accessors[primitive.attributes.POSITION].count / 3;
			}
		}
	}
	return {
		triangles: Math.round(triangles),
		meshParts: primitives,
		bytes: buffer.length,
		attributes: [...attributeSet].sort(),
	};
}

function baseEntry({ id, name, group, category, notes, ...extra }) {
	const source = `${MODELS_DIR}/${group}/${id}.rhai`;
	const glb = `${MODELS_DIR}/${group}/${id}.glb`;
	const preview = `${PREVIEWS_DIR}/${group}/${id}.png`;
	const zoomPath = `${PREVIEWS_DIR}/${group}/${id}_zoom.png`;
	const zoomPreview = fs.existsSync(path.join(ROOT, zoomPath)) ? zoomPath : null;
	for (const required of [source, glb, preview]) {
		if (!fs.existsSync(path.join(ROOT, required))) throw new Error(`missing file: ${required}`);
	}
	const glbInfo = inspectGlb(glb);
	const reportPath = path.join(BUILD_DIR, group, id, `${id}.json`);
	let report = {};
	if (fs.existsSync(path.join(ROOT, reportPath))) {
		report = JSON.parse(read(reportPath));
		if (typeof report.triangles === "number" && report.triangles !== glbInfo.triangles) {
			throw new Error(`${id}: GeoMeshy report says ${report.triangles} tris but GLB has ${glbInfo.triangles}`);
		}
	}
	const size = report.size_m ?? {};
	return {
		id,
		name,
		group,
		category,
		...extra,
		source,
		glb,
		preview,
		...(zoomPreview ? { zoomPreview } : {}),
		triangles: glbInfo.triangles,
		meshParts: glbInfo.meshParts,
		bytes: glbInfo.bytes,
		colors: report.colors ?? null,
		tonesPerFace: 4,
		placeholder: false,
		sizeStuds: {
			width: Number((size.width ?? 0).toFixed(2)),
			height: Number((size.height ?? 0).toFixed(2)),
			depth: Number((size.depth ?? 0).toFixed(2)),
		},
		notes,
	};
}

function buildEntries() {
	const entries = {};

	// Forêt kit (ProceduralKit)
	const forestSpecs = parseSpecs(read("src/shared/Game/ProceduralKit.luau"));
	if (forestSpecs.length !== 15) throw new Error(`expected 15 Forêt specs, got ${forestSpecs.length}`);
	entries.foret = forestSpecs.map((spec) =>
		baseEntry({
			id: spec.id === "moussarbre" ? "moussarbre_kit" : spec.fileId,
			gameId: spec.id,
			name: spec.name,
			group: "foret",
			category: spec.category,
			biome: "Forêt",
			notes: `${spec.description} — source GeoMeshy Rhai, 1 MeshPart.`,
		}),
	);

	// Biome kits (BiomeKits, 8 per biome in source order)
	const biomeSpecs = parseSpecs(read("src/shared/Game/BiomeKits.luau"));
	if (biomeSpecs.length !== 32) throw new Error(`expected 32 biome specs, got ${biomeSpecs.length}`);
	for (let index = 0; index < BIOMES.length - 1; index += 1) {
		const biome = BIOMES[index + 1];
		const chunk = biomeSpecs.slice(index * 8, index * 8 + 8);
		for (const spec of chunk) {
			if (!spec.id.startsWith(biome.slug.split("_")[0].slice(0, 4)) && biome.slug !== "royaume_glace" && biome.slug !== "iles_celestes" && biome.slug !== "monde_volcanique") {
				throw new Error(`unexpected biome spec ${spec.id}`);
			}
		}
		const fileIdOverrides = { "glace_stèle_runique": "glace_stelle_runique", "volcan_stèle_magma": "volcan_stelle_magma" };
		entries[biome.slug] = chunk.map((spec) =>
			baseEntry({
				id: fileIdOverrides[spec.id] ?? spec.fileId,
				gameId: spec.id,
				name: spec.name,
				group: biome.slug,
				category: spec.category,
				biome: biome.label,
				notes: `${spec.description} — source GeoMeshy Rhai, 1 MeshPart.`,
			}),
		);
	}

	// Échos (CreatureDefs)
	const creatureSource = read("src/shared/Config/CreatureDefs.luau");
	const creaturePattern = /makeDef\(\s*"([^"]+)",\s*"([^"]+)",\s*"([^"]+)",\s*"([^"]+)"/g;
	const echos = [];
	let creatureMatch;
	while ((creatureMatch = creaturePattern.exec(creatureSource)) !== null) {
		const [, gameId, name, biomeKey, rarity] = creatureMatch;
		const biome = BIOME_BY_KEY[biomeKey];
		if (!biome) throw new Error(`unknown creature biome ${biomeKey}`);
		echos.push(
			baseEntry({
				id: slugify(gameId),
				gameId,
				name,
				group: "echos",
				category: `echo_${rarity.toLowerCase()}`,
				biome: biome.label,
				biomeSlug: biome.slug,
				rarity,
				rarityLabel: RARITY_LABELS[rarity] ?? rarity,
				notes: `Écho ${RARITY_LABELS[rarity] ?? rarity} — ${biome.label} · source GeoMeshy Rhai, 1 MeshPart.`,
			}),
		);
	}
	if (echos.length !== 25) throw new Error(`expected 25 Échos, got ${echos.length}`);
	const biomeIndex = Object.fromEntries(BIOMES.map((biome, index) => [biome.label, index]));
	echos.sort((a, b) => biomeIndex[a.biome] - biomeIndex[b.biome] || RARITY_ORDER[a.rarity] - RARITY_ORDER[b.rarity] || a.name.localeCompare(b.name, "fr"));
	entries.echos = echos;

	// Train
	const wagonNames = { maison: "Maison", atelier: "Atelier", stockage: "Stockage", laboratoire: "Laboratoire", jardin: "Jardin", exposition: "Exposition" };
	entries.train = [
		baseEntry({
			id: "locomotive_t0",
			name: "Locomotive Vapeur de Bois (T0)",
			group: "train",
			category: "locomotive_t0",
			biome: "Gare",
			notes: "Locomotive à vapeur T0 bleu nuit et laiton : roues voxel, bielles, chaudière à bandes, abri vitré, cheminée et phare.",
		}),
		...Object.entries(wagonNames).map(([wagonId, label]) =>
			baseEntry({
				id: `wagon_${wagonId}`,
				name: `Wagon — ${label}`,
				group: "train",
				category: "wagon",
				biome: "Gare",
				notes: `Wagon ${label} autonome : coque, toit, fenêtres, portes et aménagement intérieur spécifique.`,
			}),
		),
	];

	// Gare et quai
	entries.gare = [
		baseEntry({
			id: "gare_station",
			name: "Gare — Hall, quais et auvent",
			group: "gare",
			category: "station_building",
			biome: "Gare",
			notes: "Gare complète : quai en pierre et bois, hall à colombages, toit étagé, horloge, auvent, tableau des départs, lampadaires, bancs et dalle de spawn.",
		}),
		baseEntry({
			id: "quai_gare",
			name: "Quai — Élément de gare",
			group: "gare",
			category: "station_module",
			biome: "Gare",
			notes: "Module de quai 9 × 70 : tablier, bord corail, mât et fanion, panneau, deux lampadaires, banc et bollards.",
		}),
	];

	// Territoires
	const islandNames = {
		foret: "Île — Forêt",
		desert: "Île — Désert",
		royaume_glace: "Île — Royaume glacé",
		iles_celestes: "Île — Îles célestes",
		monde_volcanique: "Île — Monde volcanique",
	};
	entries.territoires = BIOMES.map((biome) =>
		baseEntry({
			id: `ile_${biome.slug}`,
			name: islandNames[biome.slug],
			group: "territoires",
			category: "island_terrain",
			biome: biome.label,
			biomeSlug: biome.slug,
			notes: `Terrain voxel 20 × 20 du biome ${biome.label}, fidèle au heightPlan du jeu, avec dock, ruisseau, cascade et accents propres au biome.`,
		}),
	);

	// Ressources et veines
	const resourceSource = read("src/shared/Config/BiomeDefs.luau");
	const blockPattern = /^local (FOREST|DESERT|ROYAUMEGLACE|ILESCELESTES|MONDEVOLCANIQUE): BiomeDef = \{/gm;
	const starts = [];
	let blockMatch;
	while ((blockMatch = blockPattern.exec(resourceSource)) !== null) starts.push({ key: blockMatch[1], index: blockMatch.index });
	const blockKeyToBiome = {
		FOREST: "Foret",
		DESERT: "Desert",
		ROYAUMEGLACE: "RoyaumeGlace",
		ILESCELESTES: "IlesCelestes",
		MONDEVOLCANIQUE: "MondeVolcanique",
	};
	const resourceFileIds = {
		BoisDeSylve: "node_bois_de_sylve",
		Sporange: "node_sporange",
		FibreDeMousse: "node_fibre_de_mousse",
		SeveCristalline: "node_seve_cristalline",
		SableDeVerre: "node_sable_de_verre",
		EclatDAmbre: "node_eclat_d_ambre",
		EclatDeQuartz: "node_eclat_de_quartz",
		CoeurDeSoleil: "node_coeur_de_soleil",
		GlaceBleue: "node_glace_bleue",
		NeigeTassee: "node_neige_tassee",
		MineraiDeGivre: "node_minerai_de_givre",
		EclatDAurore: "node_eclat_d_aurore",
		BoisFlottant: "node_bois_flottant",
		PlumeDeNuage: "node_plume_de_nuage",
		EtherLeger: "node_ether_leger",
		EclatDEtoile: "node_eclat_d_etoile",
		Basalte: "node_basalte",
		Soufre: "node_soufre",
		BraiseVive: "node_braise_vive",
		CoeurDeMagma: "node_coeur_de_magma",
	};
	const resourceEntries = [];
	for (let index = 0; index < starts.length; index += 1) {
		const current = starts[index];
		const nextIndex = index + 1 < starts.length ? starts[index + 1].index : resourceSource.length;
		const chunk = resourceSource.slice(current.index, nextIndex);
		const biome = BIOME_BY_KEY[blockKeyToBiome[current.key]];
		const resourcesSection = chunk.match(/resources = \{(.*?)\n\t\},\n\tcoopVein = \{/s);
		if (!resourcesSection) throw new Error(`resources block not found for ${current.key}`);
		const resourcePattern = /id = "([^"]+)",\s*name = "([^"]+)",\s*rare = (true|false)/g;
		let resourceMatch;
		while ((resourceMatch = resourcePattern.exec(resourcesSection[1])) !== null) {
			const [, gameId, name, rareText] = resourceMatch;
			const rare = rareText === "true";
			const fileId = resourceFileIds[gameId];
			if (!fileId) throw new Error(`no file id mapping for resource ${gameId}`);
			resourceEntries.push(
				baseEntry({
					id: fileId,
					gameId,
					name,
					group: "ressources",
					category: rare ? "rare_node" : "resource_node",
					biome: biome.label,
					biomeSlug: biome.slug,
					rare,
					notes: `Nœud ${rare ? "rare" : "commun"} de ${biome.label} — ${name}, source GeoMeshy Rhai, 1 MeshPart.`,
				}),
			);
		}
		const vein = chunk.match(/coopVein = \{[\s\S]*?resourceName = "([^"]+)"/);
		const veinName = vein ? vein[1] : biome.label;
		resourceEntries.push(
			baseEntry({
				id: `veine_${biome.slug}`,
				name: `Grande veine — ${veinName}`,
				group: "ressources",
				category: "coop_vein",
				biome: biome.label,
				biomeSlug: biome.slug,
				notes: `Grande veine co-op de ${biome.label} (${veinName}) : gros amas voxel et éclats rares.`,
			}),
		);
	}
	if (resourceEntries.length !== 25) throw new Error(`expected 25 resource models, got ${resourceEntries.length}`);
	entries.ressources = resourceEntries;

	// Secrets et interactifs
	const guardianNames = {
		foret: "Moussarbre",
		desert: "Solarion",
		royaume_glace: "Stellacorne",
		iles_celestes: "Éthérion",
		monde_volcanique: "Volkanos",
	};
	const secretEntries = [];
	for (const biome of BIOMES) {
		secretEntries.push(
			baseEntry({
				id: `totem_${biome.slug}`,
				name: `Totem — ${biome.label}`,
				group: "secrets",
				category: "interactive",
				biome: biome.label,
				biomeSlug: biome.slug,
				notes: `Totem activateur du biome ${biome.label}, voxel sculpté et accents lumineux.`,
			}),
			baseEntry({
				id: `voute_${biome.slug}`,
				name: `Voûte — ${biome.label}`,
				group: "secrets",
				category: "interactive",
				biome: biome.label,
				biomeSlug: biome.slug,
				notes: `Voûte de récompense du biome ${biome.label}, cadre et porte ornementés.`,
			}),
			baseEntry({
				id: `gardien_${biome.slug}`,
				name: `Gardien — ${guardianNames[biome.slug]}`,
				group: "secrets",
				category: "interactive",
				biome: biome.label,
				biomeSlug: biome.slug,
				notes: `Gardien ${guardianNames[biome.slug]} du biome ${biome.label}, version voxel détaillée.`,
			}),
		);
	}
	secretEntries.push(
		baseEntry({
			id: "cloche_vent",
			name: "Cloche de vent — Îles célestes",
			group: "secrets",
			category: "interactive",
			biome: "Îles célestes",
			biomeSlug: "iles_celestes",
			notes: "Cloche de vent du biome Îles célestes : poteau, cloche et ruban voxel.",
		}),
	);
	if (secretEntries.length !== 16) throw new Error(`expected 16 secret models, got ${secretEntries.length}`);
	entries.secrets = secretEntries;

	return entries;
}

function writeManifest(entries) {
	const all = GROUP_META.flatMap((group) => entries[group.slug] ?? []);
	const manifest = {
		schema: 1,
		updated: new Date().toISOString().slice(0, 10),
		tool: "GeoMeshy",
		pipeline: "Rhai source -> build/asset-compare/GeoMeshy/target/debug/geomeshy build -> GLB + PNG preview",
		sourceRoot: MODELS_DIR,
		notes: [
			"Modeles voxel refaits avec GeoMeshy (Rhai -> GLB) ; a importer en MeshParts dans ReplicatedStorage.Assets.VoxelModels pour que le jeu les charge (sinon repli procedural).",
			"Chaque GLB contient 1 mesh / 1 primitive avec COLOR_0 + NORMAL + POSITION ; apercus 4 vues dans previews/.",
			"Les budgets sont ceux de src/shared/Game/AssetBudget.luau ; les avertissements au-dessus de la cible sont admis, aucun max n'est depasse.",
		],
		textures: JSON.parse(read("assets/assets-budget.json")).textures,
		assets: all,
	};
	fs.writeFileSync(path.join(ROOT, MANIFEST_PATH), `${JSON.stringify(manifest, null, 2)}\n`);
	return manifest;
}

function escapeHtml(value) {
	return String(value)
		.replace(/&/g, "&amp;")
		.replace(/</g, "&lt;")
		.replace(/>/g, "&gt;")
		.replace(/"/g, "&quot;");
}

// Generates the runtime lookup module read by src/server/World/VoxelModels.luau. Rows stay on one
// line so the generated file is stable under StyLua (column_width = 120).
function writeModelDefs(manifest) {
	const rows = manifest.assets
		.map((entry) => {
			const size = entry.sizeStuds ?? {};
			const values = [
				entry.id,
				entry.gameId ?? entry.id,
				entry.group,
				entry.category,
				entry.triangles,
				Number(size.width ?? 0),
				Number(size.height ?? 0),
				Number(size.depth ?? 0),
			];
			const line = `\t{ ${values.map((value) => (typeof value === "number" ? value : JSON.stringify(value))).join(", ")} },`;
			if (line.length > 120) throw new Error(`VoxelModelDefs row too long (${line.length}): ${line}`);
			return line;
		})
		.join("\n");

	const content = `--!strict
-- AUTO-GENERATED by scripts/build-voxel-catalog.mjs from assets/BLOCK_EXPRESS/models/models-manifest.json.
-- Do not edit by hand: run \`node scripts/build-voxel-catalog.mjs\` after a GeoMeshy rebuild.
-- Voxel models available to the game (GeoMeshy Rhai -> GLB, 1 MeshPart each). \`id\` is the GLB and
-- Studio template name; \`gameId\` is the id used by game definitions when it differs.
-- Pure data + lookups: no Roblox API, so it loads under Lune (unit tests) and Roblox.

export type VoxelModelDef = {
	id: string,
	gameId: string,
	group: string,
	category: string,
	triangles: number,
	size: { x: number, y: number, z: number },
}

-- id, gameId, group, category, triangles, width, height, depth (studs)
local ROWS: { { any } } = {
${rows}
}

local VoxelModelDefs: any = {}

local BIOME_SLUG: { [string]: string } = {
	Foret = "foret",
	Desert = "desert",
	RoyaumeGlace = "royaume_glace",
	IlesCelestes = "iles_celestes",
	MondeVolcanique = "monde_volcanique",
}
local KIT_GROUPS: { [string]: boolean } = {
	foret = true,
	desert = true,
	royaume_glace = true,
	iles_celestes = true,
	monde_volcanique = true,
}

local MODELS: { VoxelModelDef } = {}
local BY_ID: { [string]: VoxelModelDef } = {}
local NODE_BY_GAME_ID: { [string]: VoxelModelDef } = {}
local KIT_BY_GAME_ID: { [string]: VoxelModelDef } = {}
for _, row in ROWS do
	local def: VoxelModelDef = {
		id = row[1],
		gameId = row[2],
		group = row[3],
		category = row[4],
		triangles = row[5],
		size = { x = row[6], y = row[7], z = row[8] },
	}
	table.insert(MODELS, def)
	BY_ID[def.id] = def
	if def.group == "ressources" and string.sub(def.id, 1, 5) == "node_" then
		NODE_BY_GAME_ID[def.gameId] = def
	elseif KIT_GROUPS[def.group] == true then
		KIT_BY_GAME_ID[def.group .. ":" .. def.gameId] = def
	end
end

VoxelModelDefs.MODELS = MODELS
VoxelModelDefs.BY_ID = BY_ID
VoxelModelDefs.BIOME_SLUG = BIOME_SLUG
VoxelModelDefs.STATION_BUILDING = "gare_station"
VoxelModelDefs.STATION_QUAY = "quai_gare"

function VoxelModelDefs.get(id: string): VoxelModelDef?
	if type(id) ~= "string" then
		return nil
	end
	return BY_ID[id]
end

function VoxelModelDefs.all(): { VoxelModelDef }
	return MODELS
end

function VoxelModelDefs.count(): number
	return #MODELS
end

function VoxelModelDefs.forKit(biomeId: string, kitId: string): VoxelModelDef?
	local group = BIOME_SLUG[biomeId]
	if group == nil or type(kitId) ~= "string" then
		return nil
	end
	return KIT_BY_GAME_ID[group .. ":" .. kitId]
end

function VoxelModelDefs.forEcho(speciesId: string): VoxelModelDef?
	if type(speciesId) ~= "string" then
		return nil
	end
	local def = BY_ID[string.lower(speciesId)]
	if def == nil or def.group ~= "echos" then
		return nil
	end
	return def
end

function VoxelModelDefs.forResource(resourceId: string): VoxelModelDef?
	if type(resourceId) ~= "string" then
		return nil
	end
	return NODE_BY_GAME_ID[resourceId]
end

function VoxelModelDefs.forVein(biomeId: string): VoxelModelDef?
	local slug = BIOME_SLUG[biomeId]
	return if slug ~= nil then BY_ID["veine_" .. slug] else nil
end

function VoxelModelDefs.forTerritory(biomeId: string): VoxelModelDef?
	local slug = BIOME_SLUG[biomeId]
	return if slug ~= nil then BY_ID["ile_" .. slug] else nil
end

function VoxelModelDefs.forSecret(biomeId: string, kind: string): VoxelModelDef?
	local slug = BIOME_SLUG[biomeId]
	if slug == nil or (kind ~= "totem" and kind ~= "voute" and kind ~= "gardien") then
		return nil
	end
	return BY_ID[kind .. "_" .. slug]
end

function VoxelModelDefs.windBell(): VoxelModelDef?
	return BY_ID["cloche_vent"]
end

function VoxelModelDefs.chest(hidden: boolean): VoxelModelDef?
	return BY_ID[if hidden then "coffre_cache" else "coffre_chemin"]
end

function VoxelModelDefs.forWagon(wagonId: string): VoxelModelDef?
	if type(wagonId) ~= "string" then
		return nil
	end
	local def = BY_ID["wagon_" .. wagonId]
	if def == nil or def.group ~= "train" then
		return nil
	end
	return def
end

function VoxelModelDefs.forLocomotive(tier: number): VoxelModelDef?
	if tier == 0 then
		return BY_ID["locomotive_t0"]
	end
	return nil
end

return table.freeze(VoxelModelDefs)
`;
	fs.writeFileSync(path.join(ROOT, DEFS_PATH), content);
}

function writeGallery(manifest) {
	const budgetRows = {};
	for (const entry of manifest.assets) {
		const key = entry.category;
		if (!budgetRows[key]) budgetRows[key] = { count: 0, triangles: 0 };
		budgetRows[key].count += 1;
		budgetRows[key].triangles += entry.triangles;
	}
	const totalTriangles = manifest.assets.reduce((sum, entry) => sum + entry.triangles, 0);
	const totalBytes = manifest.assets.reduce((sum, entry) => sum + entry.bytes, 0);
	const groups = GROUP_META.map((group) => ({ ...group, items: manifest.assets.filter((entry) => entry.group === group.slug) }));
	const nav = groups.map((group) => `<a href="#${group.slug}">${group.emoji} ${escapeHtml(group.title.split(" — ")[0])} <span>${group.items.length}</span></a>`).join("\n      ");

	const sections = groups
		.map((group) => {
			const cards = group.items
				.map((entry) => {
					const glbHref = `../../${entry.glb}`;
					const previewHref = `../../${entry.preview}`;
					const zoomHref = entry.zoomPreview ? `../../${entry.zoomPreview}` : null;
					const displayPreview = zoomHref ?? previewHref;
					const sourceHref = `../../${entry.source}`;
					const badges = [
						`<span class="badge badge-cat">${escapeHtml(entry.category)}</span>`,
						`<span class="badge badge-tri">${entry.triangles} tris</span>`,
					];
					if (entry.rarityLabel) badges.push(`<span class="badge badge-rarity rarity-${entry.rarity.toLowerCase()}">${escapeHtml(entry.rarityLabel)}</span>`);
					if (entry.biome && ["echos", "ressources", "territoires", "secrets"].includes(entry.group)) {
						badges.push(`<span class="badge badge-biome">${escapeHtml(entry.biome)}</span>`);
					}
					const size = entry.sizeStuds ?? {};
					const sizeText = size.width ? `${size.width} × ${size.height} × ${size.depth} studs` : "";
					return `<article class="card" id="${escapeHtml(entry.id)}">
          <a class="preview${zoomHref ? " preview-zoom" : ""}" href="${escapeHtml(glbHref)}" title="Ouvrir le GLB ${escapeHtml(entry.id)}">
            <img loading="lazy" src="${escapeHtml(displayPreview)}" alt="Aperçu de ${escapeHtml(entry.name)}">
          </a>
          <div class="card-body">
            <div class="card-head">
              <h3>${escapeHtml(entry.name)}</h3>
              <code>${escapeHtml(entry.id)}</code>
            </div>
            <div class="badges">${badges.join(" ")}</div>
            <p class="notes">${escapeHtml(entry.notes ?? "")}</p>
            <p class="meta">${escapeHtml(sizeText)}${sizeText ? " · " : ""}${entry.colors ? `${entry.colors} couleurs · ` : ""}${(entry.bytes / 1024).toFixed(1)} Ko · ${entry.meshParts} MeshPart</p>
            <p class="links">
              <a href="${escapeHtml(glbHref)}" download>⬇ GLB</a>
              ${zoomHref ? `<a href="${escapeHtml(previewHref)}">4 vues</a>` : ""}
              <a href="${escapeHtml(sourceHref)}">Rhai</a>
              <a href="#${escapeHtml(entry.id)}">#</a>
            </p>
          </div>
        </article>`;
				})
				.join("\n        ");
			return `<section class="group" id="${group.slug}">
      <div class="group-head">
        <h2>${group.emoji} ${escapeHtml(group.title)} <span class="count">${group.items.length}</span></h2>
        <p>${escapeHtml(group.blurb)}</p>
      </div>
      <div class="grid">
        ${cards}
      </div>
    </section>`;
		})
		.join("\n    ");

	const budgetTable = Object.entries(budgetRows)
		.sort((a, b) => b[1].count - a[1].count || a[0].localeCompare(b[0]))
		.map(([category, row]) => `<tr><td><code>${escapeHtml(category)}</code></td><td>${row.count}</td><td>${row.triangles.toLocaleString("fr-FR")}</td></tr>`)
		.join("\n          ");

	const html = `<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>BLOCK EXPRESS — Modèles voxel GeoMeshy</title>
<style>
  :root {
    color-scheme: dark;
    --bg: #101720;
    --panel: #18222e;
    --panel-2: #1f2c3a;
    --line: #2f4152;
    --text: #eef4f8;
    --muted: #a7b8c6;
    --teal: #58d6c2;
    --coral: #ff8a6b;
    --gold: #ffd166;
  }
  * { box-sizing: border-box; }
  html { scroll-behavior: smooth; }
  body { margin: 0; background: var(--bg); color: var(--text); font: 16px/1.55 system-ui, -apple-system, "Segoe UI", sans-serif; }
  a { color: var(--teal); }
  header.hero { padding: 28px 24px 20px; background: linear-gradient(135deg, #13212c, #172a36 55%, #1c2433); border-bottom: 1px solid var(--line); }
  .wrap { max-width: 1500px; margin: 0 auto; }
  .eyebrow { margin: 0 0 4px; color: var(--coral); font-weight: 700; letter-spacing: .1em; text-transform: uppercase; font-size: .78rem; }
  h1 { margin: 0 0 8px; font-size: clamp(1.6rem, 3vw, 2.4rem); line-height: 1.15; }
  .lead { margin: 0 0 16px; max-width: 980px; color: var(--muted); font-size: 1.02rem; }
  .stats { display: flex; flex-wrap: wrap; gap: 10px; margin: 0 0 16px; padding: 0; list-style: none; }
  .stats li { background: var(--panel); border: 1px solid var(--line); border-radius: 10px; padding: 8px 14px; font-size: .9rem; }
  .stats strong { color: var(--teal); font-size: 1.1rem; }
  .callout { background: #24221b; border: 1px solid #66562c; border-left: 4px solid var(--gold); border-radius: 8px; padding: 10px 14px; margin: 0 0 16px; color: #f3e6c4; max-width: 1100px; font-size: .93rem; }
  nav.toc { display: flex; flex-wrap: wrap; gap: 8px; }
  nav.toc a { display: inline-flex; align-items: center; gap: 6px; text-decoration: none; color: var(--text); background: var(--panel); border: 1px solid var(--line); border-radius: 999px; padding: 6px 12px; font-size: .88rem; }
  nav.toc a:hover, nav.toc a:focus-visible { border-color: var(--teal); color: var(--teal); }
  nav.toc span { color: var(--muted); font-size: .78rem; }
  main { padding: 8px 24px 56px; }
  .group { padding-top: 28px; scroll-margin-top: 12px; }
  .group-head { display: flex; flex-wrap: wrap; align-items: baseline; gap: 6px 16px; margin-bottom: 14px; border-bottom: 1px solid var(--line); padding-bottom: 8px; }
  .group-head h2 { margin: 0; font-size: 1.35rem; }
  .group-head p { margin: 0; color: var(--muted); font-size: .93rem; }
  .count { display: inline-block; margin-left: 6px; padding: 1px 9px; border-radius: 999px; background: var(--panel-2); color: var(--teal); font-size: .82rem; vertical-align: middle; }
  .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(min(100%, 440px), 1fr)); gap: 16px; }
  .card { background: var(--panel); border: 1px solid var(--line); border-radius: 12px; overflow: hidden; scroll-margin-top: 12px; display: flex; flex-direction: column; }
  .card:target { border-color: var(--teal); box-shadow: 0 0 0 2px rgba(88, 214, 194, .3); }
  .preview { display: block; background: #0c1219; line-height: 0; }
  .preview img { width: 100%; height: auto; aspect-ratio: 1680 / 484; object-fit: contain; display: block; }
  .preview-zoom img { aspect-ratio: 10 / 7; }
  .card-body { padding: 12px 14px 14px; display: flex; flex-direction: column; gap: 6px; }
  .card-head { display: flex; flex-wrap: wrap; gap: 4px 10px; align-items: baseline; justify-content: space-between; }
  .card-head h3 { margin: 0; font-size: 1.04rem; }
  .card-head code { color: var(--muted); font-size: .78rem; }
  .badges { display: flex; flex-wrap: wrap; gap: 6px; }
  .badge { border: 1px solid var(--line); border-radius: 999px; padding: 1px 8px; font-size: .74rem; background: var(--panel-2); color: var(--muted); }
  .badge-cat { color: var(--teal); border-color: #2c5d5a; }
  .badge-tri { color: #d7e5ef; }
  .rarity-common { color: #c8d5df; }
  .rarity-rare { color: #6db7ff; border-color: #2b4f70; }
  .rarity-epic { color: #d3a0ff; border-color: #573a70; }
  .rarity-legendary { color: var(--gold); border-color: #6f5a24; }
  .badge-biome { color: #ffb69e; border-color: #6a4437; }
  .notes { margin: 0; color: var(--muted); font-size: .86rem; }
  .meta { margin: 0; color: #7f95a6; font-size: .78rem; }
  .links { margin: 4px 0 0; display: flex; flex-wrap: wrap; gap: 12px; font-size: .86rem; font-weight: 600; }
  .links a { text-decoration: none; border-bottom: 1px solid transparent; }
  .links a:hover, .links a:focus-visible { border-bottom-color: currentColor; }
  footer { border-top: 1px solid var(--line); padding: 22px 24px 40px; color: var(--muted); font-size: .88rem; }
  footer h2 { color: var(--text); font-size: 1.05rem; margin: 0 0 10px; }
  table.budget { border-collapse: collapse; margin: 8px 0 16px; font-size: .84rem; }
  table.budget th, table.budget td { border: 1px solid var(--line); padding: 4px 10px; text-align: left; }
  table.budget th { background: var(--panel-2); }
  footer code { color: var(--teal); }
  @media print {
    header.hero { background: #fff; color: #000; }
    .card, .stats li, nav.toc a { break-inside: avoid; }
  }
</style>
</head>
<body>
<header class="hero">
  <div class="wrap">
    <p class="eyebrow">BLOCK EXPRESS · revue visuelle</p>
    <h1>Modèles voxel refaits avec GeoMeshy</h1>
    <p class="lead">Tous les modèles 3D du jeu passent en voxel GeoMeshy : sources Rhai, GLB et aperçus 4 vues. Ouvre un aperçu ou le lien GLB pour regarder le modèle hors de Roblox Studio, puis envoie tes retours (silhouette, couleurs, proportions, détails).</p>
    <ul class="stats">
      <li><strong>${manifest.assets.length}</strong> modèles GLB</li>
      <li><strong>${groups.length}</strong> familles</li>
      <li><strong>${totalTriangles.toLocaleString("fr-FR")}</strong> triangles au total</li>
      <li><strong>${(totalBytes / 1024 / 1024).toFixed(1)} Mo</strong> de GLB</li>
      <li><strong>0</strong> dépassement de budget max</li>
    </ul>
    <p class="callout">⚠️ <strong>Import Roblox Studio à faire.</strong> Le jeu charge ces modèles dès qu’ils sont importés en MeshParts dans <code>ReplicatedStorage.Assets.VoxelModels</code> (un MeshPart nommé comme l’id du fichier, couleur blanche) ; sans import, il garde ses formes procédurales de secours. Voir <code>GUIDE_TEST_STUDIO.md</code> § 1.2.</p>
    <nav class="toc" aria-label="Familles de modèles">
      ${nav}
      <a href="#budgets">Budgets</a>
    </nav>
  </div>
</header>
<main class="wrap">
    ${sections}
    <section class="group" id="budgets">
      <div class="group-head">
        <h2>📊 Récapitulatif par catégorie</h2>
        <p>Triangles mesurés dans les GLB. Les budgets cibles/max sont ceux de <code>src/shared/Game/AssetBudget.luau</code>.</p>
      </div>
      <table class="budget">
        <thead><tr><th>Catégorie</th><th>Modèles</th><th>Triangles</th></tr></thead>
        <tbody>
          ${budgetTable}
        </tbody>
      </table>
      <p class="meta">Manifeste complet : <a href="../../${MANIFEST_PATH}">models-manifest.json</a> · Guide : <a href="MODELES_VOXEL.md">MODELES_VOXEL.md</a> · Commande d’audit : <code>lune run scripts/audit-assets.luau --manifest ${MANIFEST_PATH}</code></p>
    </section>
</main>
<footer>
  <div class="wrap">
    <h2>Comment relire un modèle</h2>
    <p>Chaque carte donne un aperçu GeoMeshy 4 vues, le GLB (à ouvrir dans un visualiseur glTF ou Blender) et la source <code>.rhai</code>. Les sources sont dans <code>${MODELS_DIR}/&lt;famille&gt;/</code>, les aperçus dans <code>${PREVIEWS_DIR}/&lt;famille&gt;/</code>.</p>
  </div>
</footer>
</body>
</html>
`;
	fs.writeFileSync(path.join(ROOT, GALLERY_PATH), html);
}

const entries = buildEntries();
const manifest = writeManifest(entries);
writeModelDefs(manifest);
writeGallery(manifest);

const summary = GROUP_META.map((group) => `${group.slug}: ${manifest.assets.filter((entry) => entry.group === group.slug).length}`).join(", ");
console.log(`Manifest: ${manifest.assets.length} assets (${summary})`);
console.log(`Model defs: ${DEFS_PATH}`);
console.log(`Gallery: ${GALLERY_PATH}`);
