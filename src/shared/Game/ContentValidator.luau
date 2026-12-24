--!strict
-- BLOCK EXPRESS phase 9 content validator (pure Luau, no Roblox APIs). Cross-checks every
-- content table and manifest so no dangling reference reaches the game:
--   * quests: unique ids, objectives, rewards, FR/EN names and descriptions;
--   * Echoes: unique ids, biomes, rarities, rig budgets, FR/EN name/zone/anecdote;
--   * recipes: unique ids, ingredients/outputs, cores, FR/EN name/description;
--   * biomes: island plan integrity, resource nodes and chests, FR/EN biome and resource names;
--   * strings: FR/EN parity and every questDef.*, recipe.*, creature.*, res.*, item.*, biome.*;
--   * UI: IconDefs matches ui-manifest.json; audio: AudioDefs matches audio-manifest.json.
-- File existence (SVG, WAV, texture PNG) is checked by scripts/validate-content.luau.

export type Bundle = {
	biomes: { [string]: any }?,
	questDefs: any?,
	recipes: any?,
	creatures: any?,
	icons: any?,
	audioDefs: any?,
	strings: any?,
	uiManifest: any?,
	audioManifest: any?,
	assetBudget: any?,
}

export type Result = {
	ok: boolean,
	errors: { string },
	warnings: { string },
	stats: { [string]: number },
}

local BIOME_IDS = { "Foret", "Desert", "RoyaumeGlace", "IlesCelestes", "MondeVolcanique" }
local BIOME_SET: { [string]: boolean } = {}
for _, id in BIOME_IDS do
	BIOME_SET[id] = true
end

local RARITIES: { [string]: boolean } = { Common = true, Rare = true, Epic = true, Legendary = true }
local OUTPUT_KINDS: { [string]: boolean } = {
	wagon = true,
	wagonLevel = true,
	locomotive = true,
	toolTier = true,
	ticket = true,
	bait = true,
	decoration = true,
	seed = true,
}

local function nonEmptyString(value: any): boolean
	return type(value) == "string" and value ~= ""
end

local function positiveNumber(value: any): boolean
	return type(value) == "number" and value == value and value > 0
end

local function positiveInt(value: any): boolean
	return positiveNumber(value) and value == math.floor(value)
end

local function keySetFromPrefix(strings: any, language: string, prefix: string): { [string]: boolean }
	local out: { [string]: boolean } = {}
	if strings == nil then
		return out
	end
	local keysFn: any = strings.keys
	if keysFn == nil then
		return out
	end
	local ok, keys = pcall(keysFn, language)
	if not ok or type(keys) ~= "table" then
		return out
	end
	for _, key in keys do
		if type(key) == "string" and string.sub(key, 1, #prefix) == prefix then
			out[key] = true
		end
	end
	return out
end

local ContentValidator = {}

function ContentValidator.validate(bundle: Bundle?): Result
	local errors: { string } = {}
	local warnings: { string } = {}
	local stats: { [string]: number } = {
		biomes = 0,
		quests = 0,
		creatures = 0,
		recipes = 0,
		icons = 0,
		audioCues = 0,
		stringsChecked = 0,
	}
	local function fail(message: string)
		table.insert(errors, message)
	end
	local function warn(message: string)
		table.insert(warnings, message)
	end
	if type(bundle) ~= "table" then
		return { ok = false, errors = { "content: bundle table expected" }, warnings = {}, stats = stats }
	end

	local strings: any = bundle.strings
	local hasKeyFn: any = if type(strings) == "table" then strings.hasKey else nil
	local keysFn: any = if type(strings) == "table" then strings.keys else nil
	local hasStrings = type(hasKeyFn) == "function" and type(keysFn) == "function"
	if not hasStrings then
		fail("strings: Strings module with hasKey/keys is required")
	end

	local function hasKey(language: string, key: string): boolean
		if not hasStrings then
			return false
		end
		local ok, value = pcall(hasKeyFn, language, key)
		return ok and value == true
	end
	local function requireKey(key: string, context: string)
		stats.stringsChecked += 1
		if not hasKey("fr", key) then
			fail(context .. ": missing FR string " .. key)
		end
		if not hasKey("en", key) then
			fail(context .. ": missing EN string " .. key)
		end
	end

	-- Known item and resource ids come from the FR/EN string dictionaries.
	local knownItems: { [string]: boolean } = {}
	if hasStrings then
		for _, language in { "fr", "en" } do
			for _, key in strings.keys(language) do
				if type(key) == "string" then
					if string.sub(key, 1, 5) == "item." then
						knownItems[string.sub(key, 6)] = true
					elseif string.sub(key, 1, 4) == "res." then
						knownItems[string.sub(key, 5)] = true
					end
				end
			end
		end
	end
	local function knownItem(id: any): boolean
		return type(id) == "string" and knownItems[id] == true
	end

	-- 1. FR/EN parity on all content namespaces.
	if hasStrings then
		local frKeys = keySetFromPrefix(strings, "fr", "")
		local enKeys = keySetFromPrefix(strings, "en", "")
		for _, prefix in { "questDef.", "recipe.", "creature.", "item.", "res.", "biome." } do
			for key in frKeys do
				if string.sub(key, 1, #prefix) == prefix and enKeys[key] ~= true then
					fail("strings: EN is missing " .. key)
				end
			end
			for key in enKeys do
				if string.sub(key, 1, #prefix) == prefix and frKeys[key] ~= true then
					fail("strings: FR is missing " .. key)
				end
			end
		end
		for _, biomeId in BIOME_IDS do
			requireKey("biome." .. biomeId, "biome " .. biomeId)
		end
	end

	-- 2. Quests.
	local questDefs = bundle.questDefs
	if type(questDefs) ~= "table" then
		fail("quests: QuestDefs module required")
	else
		local seen: { [string]: boolean } = {}
		for _, listName in { "LINE", "SIDE", "DAILY_POOL" } do
			local list = questDefs[listName]
			if type(list) ~= "table" or #list == 0 then
				fail("quests: " .. listName .. " must be a non-empty list")
			else
				for _, def in list do
					if type(def) ~= "table" then
						fail("quests: " .. listName .. " contains a non-table entry")
					else
						local id = def.id
						if not nonEmptyString(id) then
							fail("quests: " .. listName .. " entry without id")
						elseif seen[id] then
							fail("quests: duplicate id " .. id)
						else
							seen[id] = true
							stats.quests += 1
							if not nonEmptyString(def.name) or not nonEmptyString(def.description) then
								fail("quest " .. id .. ": name and description are required")
							end
							requireKey("questDef." .. id .. ".name", "quest " .. id)
							requireKey("questDef." .. id .. ".desc", "quest " .. id)
							if type(def.objectives) ~= "table" or #def.objectives == 0 then
								fail("quest " .. id .. ": at least one objective is required")
							else
								for index, objective in def.objectives do
									if type(objective) ~= "table" or not nonEmptyString(objective.kind) then
										fail(string.format("quest %s: objective #%d has no kind", id, index))
									elseif not positiveInt(objective.target) then
										fail(
											string.format(
												"quest %s: objective #%d target must be a positive integer",
												id,
												index
											)
										)
									end
								end
							end
							if type(def.reward) ~= "table" then
								fail("quest " .. id .. ": reward table is required")
							else
								local reward = def.reward
								if reward.consumable ~= nil then
									if
										type(reward.consumable) ~= "table"
										or not knownItem(reward.consumable.id)
										or not positiveInt(reward.consumable.amount)
									then
										fail("quest " .. id .. ": reward consumable references an unknown item")
									end
								end
								if type(reward.resources) == "table" then
									for resourceId, amount in reward.resources do
										if not knownItem(resourceId) then
											fail(
												"quest "
													.. id
													.. ": reward resource "
													.. tostring(resourceId)
													.. " is unknown"
											)
										end
										if not positiveInt(amount) then
											fail("quest " .. id .. ": reward resource amount must be positive")
										end
									end
								end
								if type(reward.baits) == "table" then
									for baitId, amount in reward.baits do
										if not knownItem(baitId) then
											fail(
												"quest " .. id .. ": reward bait " .. tostring(baitId) .. " is unknown"
											)
										end
										if not positiveInt(amount) then
											fail("quest " .. id .. ": reward bait amount must be positive")
										end
									end
								end
								if type(reward.seeds) == "table" then
									for seedId in reward.seeds do
										if not knownItem(seedId) then
											fail(
												"quest " .. id .. ": reward seed " .. tostring(seedId) .. " is unknown"
											)
										end
									end
								end
							end
						end
					end
				end
			end
		end
		if type(questDefs.BY_ID) ~= "table" then
			fail("quests: BY_ID index missing")
		else
			for id in seen do
				if questDefs.BY_ID[id] == nil then
					fail("quests: BY_ID is missing " .. id)
				end
			end
			for id in questDefs.BY_ID do
				if seen[id] ~= true then
					fail("quests: BY_ID contains unknown id " .. tostring(id))
				end
			end
		end
	end

	-- 3. Echoes (bestiary).
	local creatures = bundle.creatures
	if type(creatures) ~= "table" or type(creatures.ALL) ~= "table" then
		fail("creatures: CreatureDefs.ALL required")
	else
		local seen: { [string]: boolean } = {}
		local AssetBudget = bundle.assetBudget
		for _, def in creatures.ALL do
			if type(def) ~= "table" then
				fail("creatures: non-table entry")
			else
				local id = def.id
				if not nonEmptyString(id) then
					fail("creatures: entry without id")
				elseif seen[id] then
					fail("creatures: duplicate id " .. id)
				else
					seen[id] = true
					stats.creatures += 1
					if not nonEmptyString(def.name) then
						fail("creature " .. id .. ": name is required")
					end
					if BIOME_SET[tostring(def.biome)] ~= true then
						fail("creature " .. id .. ": unknown biome " .. tostring(def.biome))
					end
					if type(def.rarity) ~= "string" or RARITIES[def.rarity] ~= true then
						fail("creature " .. id .. ": unknown rarity " .. tostring(def.rarity))
					end
					if not knownItem(def.bait) then
						fail("creature " .. id .. ": unknown bait " .. tostring(def.bait))
					end
					requireKey("creature." .. id .. ".name", "creature " .. id)
					requireKey("creature." .. id .. ".zone", "creature " .. id)
					requireKey("creature." .. id .. ".anecdote", "creature " .. id)
					if type(def.rig) ~= "table" or type(def.rig.boxes) ~= "table" or #def.rig.boxes == 0 then
						fail("creature " .. id .. ": rig must contain boxes")
					end
					if not positiveInt(def.parts) or not positiveInt(def.triangles) then
						fail("creature " .. id .. ": parts and triangles must be positive integers")
					end
					if AssetBudget ~= nil and type(def.rarity) == "string" then
						local row = AssetBudget.getAsset("echo_" .. string.lower(def.rarity))
						if row ~= nil then
							if type(def.triangles) == "number" and def.triangles > row.max then
								fail(
									string.format(
										"creature %s: %d triangles exceed the %d max (%s)",
										id,
										def.triangles,
										row.max,
										def.rarity
									)
								)
							end
							if
								row.maxMeshParts ~= nil
								and type(def.meshParts) == "number"
								and def.meshParts > row.maxMeshParts
							then
								fail(
									string.format(
										"creature %s: %d MeshParts exceed the max of %d",
										id,
										def.meshParts,
										row.maxMeshParts
									)
								)
							end
						end
					end
				end
			end
		end
		for _, biomeId in BIOME_IDS do
			local list = creatures[string.upper(biomeId)]
			if type(list) ~= "table" or #list == 0 then
				warn("creatures: biome " .. biomeId .. " has no Echo list yet")
			else
				for _, id in list do
					if seen[id] ~= true then
						fail("creatures: biome list " .. biomeId .. " references unknown Echo " .. tostring(id))
					end
				end
			end
		end
	end

	-- 4. Recipes.
	local recipes = bundle.recipes
	if type(recipes) ~= "table" or type(recipes.ALL) ~= "table" then
		fail("recipes: RecipeDefs.ALL required")
	else
		local seen: { [string]: boolean } = {}
		for _, def in recipes.ALL do
			if type(def) ~= "table" then
				fail("recipes: non-table entry")
			else
				local id = def.id
				if not nonEmptyString(id) then
					fail("recipes: entry without id")
				elseif seen[id] then
					fail("recipes: duplicate id " .. id)
				else
					seen[id] = true
					stats.recipes += 1
					requireKey("recipe." .. id .. ".name", "recipe " .. id)
					requireKey("recipe." .. id .. ".desc", "recipe " .. id)
					if def.tab ~= "atelier" and def.tab ~= "upgrades" then
						fail("recipe " .. id .. ": tab must be atelier or upgrades")
					end
					if type(def.ingredients) ~= "table" or #def.ingredients == 0 then
						fail("recipe " .. id .. ": ingredients must be a non-empty list")
					else
						for index, ingredient in def.ingredients do
							if type(ingredient) ~= "table" or not nonEmptyString(ingredient.id) then
								fail(string.format("recipe %s: ingredient #%d has no id", id, index))
							else
								if not knownItem(ingredient.id) then
									fail("recipe " .. id .. ": unknown ingredient " .. ingredient.id)
								end
								if not positiveInt(ingredient.amount) then
									fail(string.format("recipe %s: ingredient #%d amount must be positive", id, index))
								end
							end
						end
					end
					if def.requiresCore ~= nil and not knownItem(def.requiresCore) then
						fail("recipe " .. id .. ": unknown core " .. tostring(def.requiresCore))
					end
					if def.requiresCores ~= nil and type(def.requiresCores) ~= "table" then
						fail("recipe " .. id .. ": requiresCores must be a list")
					end
					if type(def.output) ~= "table" or OUTPUT_KINDS[tostring(def.output.kind)] ~= true then
						fail(
							"recipe "
								.. id
								.. ": unknown output kind "
								.. tostring(type(def.output) == "table" and def.output.kind or nil)
						)
					else
						local output = def.output
						if output.kind == "ticket" or output.kind == "bait" or output.kind == "seed" then
							if not knownItem(output.id) then
								fail("recipe " .. id .. ": output item " .. tostring(output.id) .. " is unknown")
							end
						end
						if output.id == nil and output.tier == nil then
							fail("recipe " .. id .. ": output needs an id or tier")
						end
					end
					if def.blueprint ~= nil and not nonEmptyString(def.blueprint) then
						fail("recipe " .. id .. ": blueprint must be a non-empty string")
					end
				end
			end
		end
		if type(recipes.BY_ID) ~= "table" then
			fail("recipes: BY_ID index missing")
		else
			for id in seen do
				if recipes.BY_ID[id] == nil then
					fail("recipes: BY_ID is missing " .. id)
				end
			end
			for id in recipes.BY_ID do
				if seen[id] ~= true then
					fail("recipes: BY_ID contains unknown id " .. tostring(id))
				end
			end
		end
	end

	-- 5. Biome plans (Foret today, the next four biomes are tracked as warnings until built).
	local biomes = bundle.biomes
	if type(biomes) ~= "table" then
		fail("biomes: BiomeDefs module required")
	else
		for _, biomeId in BIOME_IDS do
			local plan = biomes[biomeId]
			if plan == nil then
				warn("biomes: plan not defined yet for " .. biomeId)
			elseif type(plan) ~= "table" then
				fail("biome " .. biomeId .. ": plan must be a table")
			else
				stats.biomes += 1
				if plan.id ~= biomeId then
					fail("biome " .. biomeId .. ": plan id mismatch (" .. tostring(plan.id) .. ")")
				end
				if not nonEmptyString(plan.name) then
					fail("biome " .. biomeId .. ": name is required")
				end
				requireKey("biome." .. biomeId, "biome " .. biomeId)
				local island = plan.island
				if type(island) ~= "table" then
					fail("biome " .. biomeId .. ": island plan missing")
				else
					local grid = island.grid
					if not positiveInt(grid) or not positiveInt(island.cell) then
						fail("biome " .. biomeId .. ": island grid and cell must be positive integers")
					else
						if type(island.heightPlan) ~= "table" or #island.heightPlan ~= grid then
							fail("biome " .. biomeId .. ": heightPlan must have " .. tostring(grid) .. " rows")
						else
							for rowIndex, row in island.heightPlan do
								if type(row) ~= "string" or #row ~= grid then
									fail(
										string.format(
											"biome %s: heightPlan row %d must be a %d-char string",
											biomeId,
											rowIndex,
											grid
										)
									)
								elseif string.find(row, "[^%.12]") ~= nil then
									fail(
										"biome " .. biomeId .. ": heightPlan row " .. rowIndex .. " has invalid levels"
									)
								end
							end
						end
						local terrainTriangles = grid * grid * 12
						if terrainTriangles > 30000 then
							fail(
								string.format(
									"biome %s: terrain %d triangles exceed the island ceiling of 30000",
									biomeId,
									terrainTriangles
								)
							)
						end
					end
				end
				local resourceNames: { [string]: boolean } = {}
				if type(plan.resources) ~= "table" or #plan.resources == 0 then
					fail("biome " .. biomeId .. ": resources must be a non-empty list")
				else
					for index, resource in plan.resources do
						if type(resource) ~= "table" or not nonEmptyString(resource.id) then
							fail(string.format("biome %s: resource #%d has no id", biomeId, index))
						else
							if not knownItem(resource.id) then
								fail("biome " .. biomeId .. ": unknown resource " .. resource.id)
							end
							requireKey("res." .. resource.id, "biome " .. biomeId)
							if resourceNames[tostring(resource.nodeName)] then
								fail("biome " .. biomeId .. ": duplicate nodeName " .. tostring(resource.nodeName))
							end
							resourceNames[tostring(resource.nodeName)] = true
						end
					end
				end
				if type(plan.chests) == "table" then
					local chestIds: { [string]: boolean } = {}
					for _, chest in plan.chests do
						if type(chest) ~= "table" or not nonEmptyString(chest.id) then
							fail("biome " .. biomeId .. ": chest without id")
						elseif chestIds[chest.id] then
							fail("biome " .. biomeId .. ": duplicate chest id " .. chest.id)
						else
							chestIds[chest.id] = true
						end
					end
				end
				if type(plan.dock) ~= "table" then
					fail("biome " .. biomeId .. ": dock position missing")
				end
				if type(plan.totems) == "table" then
					local totemIndexes: { [number]: boolean } = {}
					for _, totem in plan.totems do
						if
							type(totem) ~= "table"
							or not positiveInt(totem.index)
							or not nonEmptyString(totem.partName)
						then
							fail("biome " .. biomeId .. ": invalid totem definition")
						elseif totemIndexes[totem.index] then
							fail("biome " .. biomeId .. ": duplicate totem index " .. tostring(totem.index))
						else
							totemIndexes[totem.index] = true
						end
					end
				end
			end
		end
	end

	-- 6. UI icons manifest.
	local icons = bundle.icons
	local uiManifest = bundle.uiManifest
	if type(icons) ~= "table" or type(icons.ALL) ~= "table" then
		fail("icons: IconDefs module required")
	else
		local manifestIcons: { [string]: any } = {}
		if type(uiManifest) ~= "table" or type(uiManifest.icons) ~= "table" then
			fail("ui-manifest: icons array required")
		else
			for _, icon in uiManifest.icons do
				if type(icon) ~= "table" or not nonEmptyString(icon.id) then
					fail("ui-manifest: icon entry without id")
				elseif manifestIcons[icon.id] ~= nil then
					fail("ui-manifest: duplicate icon " .. icon.id)
				else
					manifestIcons[icon.id] = icon
					if not nonEmptyString(icon.file) then
						fail("ui-manifest: icon " .. icon.id .. " has no file")
					end
				end
			end
			if type(uiManifest.counts) ~= "table" or uiManifest.counts.icons ~= #icons.ALL then
				fail("ui-manifest: counts.icons does not match IconDefs")
			end
		end
		local seen: { [string]: boolean } = {}
		for _, def in icons.ALL do
			if type(def) ~= "table" or not nonEmptyString(def.id) then
				fail("icons: entry without id")
			elseif seen[def.id] then
				fail("icons: duplicate id " .. def.id)
			else
				seen[def.id] = true
				stats.icons += 1
				if def.category == "resource" then
					requireKey("res." .. def.id, "icon " .. def.id)
				end
				local manifestIcon = manifestIcons[def.id]
				if manifestIcon == nil then
					fail("ui-manifest: missing icon " .. def.id)
				else
					if manifestIcon.category ~= def.category then
						fail("icon " .. def.id .. ": category differs from ui-manifest")
					end
					if manifestIcon.tone ~= def.tone then
						fail("icon " .. def.id .. ": tone differs from ui-manifest")
					end
					if manifestIcon.glyph ~= def.glyph then
						fail("icon " .. def.id .. ": glyph differs from ui-manifest")
					end
				end
			end
		end
		for id in manifestIcons do
			if seen[id] ~= true then
				fail("ui-manifest: icon " .. tostring(id) .. " is not declared in IconDefs")
			end
		end
		if type(uiManifest) == "table" and type(uiManifest.illustrations) == "table" then
			for _, illustration in uiManifest.illustrations do
				if
					type(illustration) ~= "table"
					or not nonEmptyString(illustration.id)
					or not nonEmptyString(illustration.file)
				then
					fail("ui-manifest: invalid illustration entry")
				end
			end
		else
			fail("ui-manifest: illustrations array required")
		end
	end

	-- 7. Audio cues manifest.
	local audioDefs = bundle.audioDefs
	local audioManifest = bundle.audioManifest
	if type(audioDefs) ~= "table" or type(audioDefs.ALL) ~= "table" then
		fail("audio: AudioDefs.ALL required")
	else
		local manifestCues: { [string]: any } = {}
		if type(audioManifest) ~= "table" or type(audioManifest.cues) ~= "table" then
			fail("audio-manifest: cues array required")
		else
			for _, cue in audioManifest.cues do
				if type(cue) ~= "table" or not nonEmptyString(cue.cue) then
					fail("audio-manifest: cue without id")
				elseif manifestCues[cue.cue] ~= nil then
					fail("audio-manifest: duplicate cue " .. cue.cue)
				else
					manifestCues[cue.cue] = cue
					if not nonEmptyString(cue.file) then
						fail("audio-manifest: cue " .. cue.cue .. " has no file")
					end
				end
			end
		end
		local seen: { [string]: boolean } = {}
		for _, cue in audioDefs.ALL do
			if type(cue) ~= "table" or not nonEmptyString(cue.id) then
				fail("audio: cue without id")
			elseif seen[cue.id] then
				fail("audio: duplicate cue id " .. cue.id)
			else
				seen[cue.id] = true
				stats.audioCues += 1
				local manifestCue = manifestCues[cue.id]
				if manifestCue == nil then
					fail("audio-manifest: missing cue " .. cue.id)
				elseif type(manifestCue.duration) ~= "number" or manifestCue.duration <= 0 then
					fail("audio-manifest: cue " .. cue.id .. " has an invalid duration")
				end
			end
		end
		for id in manifestCues do
			if seen[id] ~= true then
				fail("audio-manifest: cue " .. tostring(id) .. " is not declared in AudioDefs")
			end
		end
	end

	return { ok = #errors == 0, errors = errors, warnings = warnings, stats = stats }
end

return table.freeze(ContentValidator)
