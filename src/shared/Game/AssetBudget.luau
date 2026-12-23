--!strict
-- BLOCK EXPRESS asset budget rules: docs/BLOCK_EXPRESS/ANNEXE_BUDGET_POLYGONES.md § 4 (assets)
-- and § 6 (scenes). Pure Luau: no Roblox APIs, shared by scripts/audit-assets.luau, the CI and
-- tests/unit/AssetBudget.test.luau.
--
-- Category ids used by assets/assets-budget.json map to the annex table rows:
--   voxel_unit, island_terrain, biome_dock, giant_tree, giant_mushroom, standard_tree,
--   crystal_arch, ice_stalagmite, cloud_islet, basalt_rock, small_prop, resource_node, rare_node,
--   coop_vein, chest, interactive, station_building, station_module, brio, locomotive_t0, wagon,
--   interior_prop, wagon_topper, train_convoy, echo_common, echo_rare, echo_epic, echo_legendary,
--   vfx_emitter, ui_icon.

export type AssetRow = {
	id: string,
	name: string,
	target: number,
	max: number,
	maxMeshParts: number?,
	hero: boolean?,
}

export type SceneRow = {
	id: string,
	name: string,
	target: number,
	mobileMax: number,
	pcMax: number,
}

export type Validation = {
	errors: { string },
	warnings: { string },
}

export type AssetResult = {
	id: string,
	name: string,
	category: string,
	triangles: number?,
	meshParts: number?,
	target: number?,
	max: number?,
	maxMeshParts: number?,
	status: string,
	errors: { string },
	warnings: { string },
}

export type SceneResult = {
	id: string,
	name: string?,
	total: number,
	target: number?,
	mobileMax: number?,
	pcMax: number?,
	errors: { string },
	warnings: { string },
}

export type ManifestResult = {
	ok: boolean,
	errors: { string },
	warnings: { string },
	assets: { AssetResult },
	scenes: { [string]: SceneResult },
}

type IslandValidation = {
	total: number,
	target: number,
	max: number,
	errors: { string },
	warnings: { string },
}

type Module = {
	avatarTriangles: number,
	ISLAND_TARGET: number,
	ISLAND_MAX: number,
	assets: { [string]: AssetRow },
	scenes: { [string]: SceneRow },
	validateIslandTriangles: (any) -> IslandValidation,
	getAsset: (string) -> AssetRow?,
	getScene: (string) -> SceneRow?,
	checkTones: (string, any, any) -> string?,
	validateAsset: (any, any?) -> Validation,
	validateScene: (string, any) -> SceneResult,
	validateManifest: (any, { [string]: any }?) -> ManifestResult,
}

local AVATAR_TRIANGLES = 2000
-- § 6 / phase 3: a complete island (terrain + props + nodes + interactives + chests + dock)
-- targets 25 000 triangles with a 30 000 hard ceiling.
local ISLAND_TARGET = 25000
local ISLAND_MAX = 30000

-- § 4 Budget par asset. Rows with "—" in the annex MeshParts column have maxMeshParts = nil.
-- The "variante chroma" row (+0 triangle) reuses its base Écho mesh and is not a separate asset.
local ASSETS: { [string]: AssetRow } = {
	voxel_unit = { id = "voxel_unit", name = "Voxel unité (Part cube, 4 studs)", target = 12, max = 12 },
	island_terrain = {
		id = "island_terrain",
		name = "Terrain d'île (sol, falaises, strates)",
		target = 8000,
		max = 12000,
		maxMeshParts = 2,
	},
	biome_dock = { id = "biome_dock", name = "Quai de biome", target = 400, max = 800, maxMeshParts = 2 },
	giant_tree = { id = "giant_tree", name = "Grand prop : arbre géant", target = 350, max = 500, maxMeshParts = 2 },
	giant_mushroom = {
		id = "giant_mushroom",
		name = "Grand prop : champignon géant",
		target = 250,
		max = 350,
		maxMeshParts = 1,
	},
	standard_tree = {
		id = "standard_tree",
		name = "Arbre / buisson standard",
		target = 60,
		max = 120,
		maxMeshParts = 1,
	},
	crystal_arch = { id = "crystal_arch", name = "Cristal / flèche / arche", target = 60, max = 200, maxMeshParts = 1 },
	ice_stalagmite = {
		id = "ice_stalagmite",
		name = "Bloc de glace / stalagmite",
		target = 100,
		max = 250,
		maxMeshParts = 1,
	},
	cloud_islet = { id = "cloud_islet", name = "Nuage / îlot décoratif", target = 80, max = 200, maxMeshParts = 1 },
	basalt_rock = { id = "basalt_rock", name = "Roche / colonne de basalte", target = 60, max = 200, maxMeshParts = 1 },
	small_prop = {
		id = "small_prop",
		name = "Petit prop (fleur, lanterne, panneau, banc, clôture)",
		target = 30,
		max = 80,
		maxMeshParts = 1,
	},
	resource_node = {
		id = "resource_node",
		name = "Nœud de ressource commun",
		target = 60,
		max = 150,
		maxMeshParts = 1,
	},
	rare_node = { id = "rare_node", name = "Nœud rare", target = 150, max = 300, maxMeshParts = 1 },
	coop_vein = { id = "coop_vein", name = "Grande veine co-op", target = 300, max = 500, maxMeshParts = 1 },
	chest = { id = "chest", name = "Coffre (asset héros)", target = 150, max = 350, maxMeshParts = 2, hero = true },
	interactive = {
		id = "interactive",
		name = "Interactif (totem, cloche, socle, vanne, autel, girouette)",
		target = 100,
		max = 300,
		maxMeshParts = 2,
	},
	station_building = {
		id = "station_building",
		name = "Gare : bâtiment principal",
		target = 4000,
		max = 6000,
		maxMeshParts = 4,
	},
	station_module = {
		id = "station_module",
		name = "Gare : module (quai, tableau, horloge, lampadaire, banc, panneau, clôture)",
		target = 150,
		max = 400,
		maxMeshParts = 2,
	},
	brio = { id = "brio", name = "Brio (PNJ, asset héros)", target = 800, max = 1500, maxMeshParts = 4, hero = true },
	locomotive_t0 = {
		id = "locomotive_t0",
		name = "Locomotive T0 (asset héros)",
		target = 1800,
		max = 2500,
		maxMeshParts = 6,
		hero = true,
	},
	wagon = { id = "wagon", name = "Wagon (coque + intérieur fixe)", target = 1100, max = 1600, maxMeshParts = 5 },
	interior_prop = {
		id = "interior_prop",
		name = "Objet d'intérieur interactif (établi, lit, coffre, cheminée, parcelle, socle, siège)",
		target = 60,
		max = 250,
		maxMeshParts = 2,
	},
	wagon_topper = {
		id = "wagon_topper",
		name = "Topper / décoration de wagon",
		target = 40,
		max = 150,
		maxMeshParts = 1,
	},
	train_convoy = {
		id = "train_convoy",
		name = "Convoi complet (7 voitures)",
		target = 9500,
		max = 12000,
		maxMeshParts = 30,
	},
	echo_common = { id = "echo_common", name = "Écho commun", target = 300, max = 450, maxMeshParts = 4 },
	echo_rare = { id = "echo_rare", name = "Écho rare", target = 500, max = 650, maxMeshParts = 4 },
	echo_epic = { id = "echo_epic", name = "Écho épique", target = 750, max = 1000, maxMeshParts = 4 },
	echo_legendary = {
		id = "echo_legendary",
		name = "Écho légendaire (asset héros)",
		target = 1100,
		max = 1500,
		maxMeshParts = 4,
		hero = true,
	},
	vfx_emitter = { id = "vfx_emitter", name = "VFX (mesh d'émetteur)", target = 20, max = 60 },
	ui_icon = { id = "ui_icon", name = "UI (icônes, illustrations)", target = 0, max = 0 },
}

-- § 6 Budget par scène. A scene lists its triangle parts plus a number of avatars (2000 each).
local SCENES: { [string]: SceneRow } = {
	station = { id = "station", name = "Gare", target = 47000, mobileMax = 100000, pcMax = 200000 },
	exploration = {
		id = "exploration",
		name = "Exploration d'île",
		target = 55000,
		mobileMax = 120000,
		pcMax = 250000,
	},
	travel = { id = "travel", name = "Voyage", target = 45000, mobileMax = 90000, pcMax = 180000 },
}

local function getAsset(categoryId: string): AssetRow?
	return ASSETS[categoryId]
end

local function getScene(sceneId: string): SceneRow?
	return SCENES[sceneId]
end

-- Island budget (phase 3): over the ceiling is an error, over the target is a warning.
local function validateIslandTriangles(total: any): IslandValidation
	local errors: { string } = {}
	local warnings: { string } = {}
	local value = 0
	if type(total) ~= "number" or total ~= total or total < 0 or total == math.huge then
		table.insert(errors, "island: triangles must be a non-negative number")
	else
		value = math.floor(total)
		if value > ISLAND_MAX then
			table.insert(
				errors,
				string.format(
					"island: %d triangles exceed the ceiling of %d (target %d)",
					value,
					ISLAND_MAX,
					ISLAND_TARGET
				)
			)
		elseif value > ISLAND_TARGET then
			table.insert(
				warnings,
				string.format(
					"island: %d triangles are above the target of %d (ceiling %d)",
					value,
					ISLAND_TARGET,
					ISLAND_MAX
				)
			)
		end
	end
	return {
		total = value,
		target = ISLAND_TARGET,
		max = ISLAND_MAX,
		errors = errors,
		warnings = warnings,
	}
end

-- Tone rule: 4 tones per face by default; 16 only for the closed hero list; 2 only for small
-- decor (max <= 80 triangles); 1 only for development placeholders.
local function checkTones(categoryId: string, tonesPerFace: any, placeholder: any): string?
	local row = ASSETS[categoryId]
	if row == nil then
		return "unknown category '" .. categoryId .. "'"
	end
	if type(tonesPerFace) ~= "number" or tonesPerFace ~= math.floor(tonesPerFace) or tonesPerFace < 1 then
		return "tonesPerFace must be a positive integer"
	end
	local tones = tonesPerFace :: number
	if tones == 1 then
		if placeholder ~= true then
			return "1 tone per face is reserved for placeholders (set placeholder: true)"
		end
		return nil
	end
	if tones == 2 then
		if row.max > 80 then
			return "2 tones per face are only allowed for small decor (max <= 80 triangles)"
		end
		return nil
	end
	if tones == 4 then
		return nil
	end
	if tones == 16 then
		if row.hero ~= true then
			return "16 tones per face are reserved for the closed hero asset list"
		end
		return nil
	end
	return "tonesPerFace must be 1, 2, 4 or 16"
end

local function isNonNegativeInteger(value: any): boolean
	return type(value) == "number" and value == math.floor(value) and value >= 0
end

-- Validates one manifest entry. "measured" carries the values read from the GLB (triangles,
-- meshParts); when present, the declared values must match it.
local function validateAsset(entry: any, measured: any?): Validation
	local errors: { string } = {}
	local warnings: { string } = {}
	local entryId: string = if type(entry) == "table"
			and type(entry.id) == "string"
			and entry.id ~= ""
		then entry.id
		else "?"
	local function fail(message: string)
		table.insert(errors, entryId .. ": " .. message)
	end
	local function warn(message: string)
		table.insert(warnings, entryId .. ": " .. message)
	end

	if type(entry) ~= "table" then
		return { errors = { "manifest: asset entry must be an object" }, warnings = {} }
	end
	if type(entry.id) ~= "string" or entry.id == "" then
		fail("missing id")
	end

	local category: any = entry.category
	local row: AssetRow? = nil
	if type(category) ~= "string" or category == "" then
		fail("missing category")
	else
		row = ASSETS[category :: string]
		if row == nil then
			fail("unknown category '" .. (category :: string) .. "'")
		end
	end

	local triangles: any = entry.triangles
	if not isNonNegativeInteger(triangles) then
		fail("triangles must be a non-negative integer")
		triangles = nil
	end
	local meshParts: any = entry.meshParts
	if not isNonNegativeInteger(meshParts) then
		fail("meshParts must be a non-negative integer")
		meshParts = nil
	end

	local measuredTriangles: any = nil
	local measuredParts: any = nil
	if type(measured) == "table" then
		measuredTriangles = measured.triangles
		measuredParts = measured.meshParts
		if triangles ~= nil and type(measuredTriangles) == "number" and measuredTriangles ~= triangles then
			fail(
				string.format(
					"declared triangles %d differ from the GLB (%d)",
					triangles :: number,
					measuredTriangles :: number
				)
			)
		end
		if meshParts ~= nil and type(measuredParts) == "number" and measuredParts ~= meshParts then
			fail(
				string.format(
					"declared meshParts %d differ from the GLB (%d)",
					meshParts :: number,
					measuredParts :: number
				)
			)
		end
	end

	local checkedTriangles: any = if triangles ~= nil then triangles else measuredTriangles
	local checkedParts: any = if meshParts ~= nil then meshParts else measuredParts

	if row ~= nil then
		if type(checkedTriangles) == "number" then
			if checkedTriangles > row.max then
				fail(
					string.format("%d triangles exceed the max budget of %d (%s)", checkedTriangles, row.max, row.name)
				)
			elseif checkedTriangles > row.target then
				warn(
					string.format(
						"%d triangles are above the target of %d (max %d)",
						checkedTriangles,
						row.target,
						row.max
					)
				)
			end
		end
		if type(checkedParts) == "number" and row.maxMeshParts ~= nil and checkedParts > row.maxMeshParts then
			fail(
				string.format(
					"%d MeshParts exceed the max of %d (%s)",
					checkedParts,
					row.maxMeshParts :: number,
					row.name
				)
			)
		end
		local toneError = checkTones(category :: string, entry.tonesPerFace, entry.placeholder)
		if toneError ~= nil then
			fail(toneError)
		end
	end

	return { errors = errors, warnings = warnings }
end

-- Scene budgets: total = sum(parts[].triangles) + avatars * 2000. The mobile ceiling is the
-- strictest gate, so going over it is an error; going over the target is a warning.
local function validateScene(sceneId: string, scene: any): SceneResult
	local row = SCENES[sceneId]
	local errors: { string } = {}
	local warnings: { string } = {}
	local total = 0

	if type(scene) ~= "table" then
		return {
			id = sceneId,
			name = if row ~= nil then row.name else nil,
			total = 0,
			target = if row ~= nil then row.target else nil,
			mobileMax = if row ~= nil then row.mobileMax else nil,
			pcMax = if row ~= nil then row.pcMax else nil,
			errors = { sceneId .. ": scene must be an object with parts and avatars" },
			warnings = {},
		}
	end

	local parts: any = scene.parts
	if type(parts) ~= "table" then
		table.insert(errors, sceneId .. ": parts must be an array of { name, triangles }")
		parts = {}
	end
	for index, part in parts :: { any } do
		local tris: any = if type(part) == "table" then part.triangles else nil
		if not isNonNegativeInteger(tris) then
			table.insert(errors, string.format("%s: part #%d has no valid triangles", sceneId, index))
		else
			total += tris :: number
		end
	end
	local avatars: any = if scene.avatars ~= nil then scene.avatars else 0
	if not isNonNegativeInteger(avatars) then
		table.insert(errors, sceneId .. ": avatars must be a non-negative integer")
		avatars = 0
	end
	total += (avatars :: number) * AVATAR_TRIANGLES

	local result: SceneResult = {
		id = sceneId,
		name = if row ~= nil then row.name else nil,
		total = total,
		target = if row ~= nil then row.target else nil,
		mobileMax = if row ~= nil then row.mobileMax else nil,
		pcMax = if row ~= nil then row.pcMax else nil,
		errors = errors,
		warnings = warnings,
	}
	if row == nil then
		table.insert(errors, sceneId .. ": unknown scene")
		return result
	end
	if total > row.mobileMax then
		table.insert(
			errors,
			string.format(
				"%s: %d triangles exceed the mobile ceiling of %d (target %d, PC ceiling %d)",
				sceneId,
				total,
				row.mobileMax,
				row.target,
				row.pcMax
			)
		)
	elseif total > row.target then
		table.insert(
			warnings,
			string.format(
				"%s: %d triangles are above the target of %d (mobile ceiling %d)",
				sceneId,
				total,
				row.target,
				row.mobileMax
			)
		)
	end
	return result
end

local function validateManifest(manifest: any, measuredById: { [string]: any }?): ManifestResult
	local errors: { string } = {}
	local warnings: { string } = {}
	local results: { AssetResult } = {}
	local scenes: { [string]: SceneResult } = {}

	if type(manifest) ~= "table" then
		return { ok = false, errors = { "manifest must be a JSON object" }, warnings = {}, assets = {}, scenes = {} }
	end
	if manifest.schema ~= 1 then
		table.insert(errors, "manifest: schema must be 1")
	end
	local assets: any = manifest.assets
	if type(assets) ~= "table" or #assets == 0 then
		table.insert(errors, "manifest: assets must be a non-empty array")
		assets = {}
	end

	local seen: { [string]: boolean } = {}
	for index, entry in assets :: { any } do
		if type(entry) ~= "table" then
			table.insert(errors, string.format("manifest: asset #%d must be an object", index))
		else
			local id: any = entry.id
			if type(id) == "string" and id ~= "" then
				if seen[id] == true then
					table.insert(errors, "manifest: duplicate asset id '" .. id .. "'")
				end
				seen[id] = true
			end
			local measured: any = if measuredById ~= nil and type(id) == "string" then measuredById[id] else nil
			local validation = validateAsset(entry, measured)
			for _, message in validation.errors do
				table.insert(errors, message)
			end
			for _, message in validation.warnings do
				table.insert(warnings, message)
			end

			local category: any = entry.category
			local row: AssetRow? = if type(category) == "string" then ASSETS[category :: string] else nil
			local status = "ok"
			if #validation.errors > 0 then
				status = "error"
			elseif #validation.warnings > 0 then
				status = "warn"
			end
			table.insert(results, {
				id = if type(id) == "string" then id else "?",
				name = if type(entry.name) == "string" then entry.name else tostring(id),
				category = if type(category) == "string" then category else "?",
				triangles = if type(entry.triangles) == "number" then entry.triangles else nil,
				meshParts = if type(entry.meshParts) == "number" then entry.meshParts else nil,
				target = if row ~= nil then row.target else nil,
				max = if row ~= nil then row.max else nil,
				maxMeshParts = if row ~= nil then row.maxMeshParts else nil,
				status = status,
				errors = validation.errors,
				warnings = validation.warnings,
			})
		end
	end

	local declaredScenes: any = manifest.scenes
	if type(declaredScenes) == "table" then
		local sceneIds: { string } = {}
		for sceneId in declaredScenes :: { [string]: any } do
			if type(sceneId) == "string" then
				table.insert(sceneIds, sceneId)
			end
		end
		table.sort(sceneIds)
		for _, sceneId in sceneIds do
			local sceneResult = validateScene(sceneId, (declaredScenes :: any)[sceneId])
			scenes[sceneId] = sceneResult
			for _, message in sceneResult.errors do
				table.insert(errors, message)
			end
			for _, message in sceneResult.warnings do
				table.insert(warnings, message)
			end
		end
	end

	return { ok = #errors == 0, errors = errors, warnings = warnings, assets = results, scenes = scenes }
end

local AssetBudget: Module = {
	avatarTriangles = AVATAR_TRIANGLES,
	ISLAND_TARGET = ISLAND_TARGET,
	ISLAND_MAX = ISLAND_MAX,
	assets = ASSETS,
	scenes = SCENES,
	validateIslandTriangles = validateIslandTriangles,
	getAsset = getAsset,
	getScene = getScene,
	checkTones = checkTones,
	validateAsset = validateAsset,
	validateScene = validateScene,
	validateManifest = validateManifest,
}

return AssetBudget
