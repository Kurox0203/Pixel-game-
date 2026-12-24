--!strict
-- BLOCK EXPRESS — pure crafting rules (phase 6, GDD part 2 § 6.3). Validation, atomic apply,
-- recipe views and unlock views. No Roblox APIs and no requires: the caller passes RecipeDefs,
-- the recipe list and an environment ({ stationOpen = boolean, loadoutLimit = number? }).
-- Output mutations are applied only after every check passes (atomicity).

export type IngredientView = {
	id: string,
	source: string,
	label: string,
	need: number,
	have: number,
	ok: boolean,
}

export type RecipeView = {
	id: string,
	tab: string,
	category: string,
	order: number,
	name: string,
	description: string,
	ingredients: { IngredientView },
	ok: boolean,
	reason: string?,
	reasonText: string?,
	owned: boolean,
	duration: number,
	buttonText: string,
	requiresText: string,
}

local CraftRules: any = {}

local REASON_TEXT: { [string]: string } = {
	missing_items = "Ingrédients manquants",
	missing_blueprint = "Plan requis",
	missing_core = "Noyau requis",
	missing_wagon = "Wagon requis",
	missing_wagon_level = "Niveau de wagon requis",
	wrong_station = "Atelier accessible à quai uniquement",
	already_owned = "Déjà possédé",
	needs_previous = "Palier précédent requis",
	tier_too_low = "Palier de locomotive insuffisant",
	tool_too_low = "Maillet précédent requis",
	unknown_recipe = "Recette inconnue",
}

CraftRules.REASON_TEXT = table.freeze(REASON_TEXT)

local WAGON_NAMES: { [string]: string } = {
	stockage = "Stockage",
	laboratoire = "Laboratoire",
	jardin = "Jardin",
	exposition = "Exposition",
	atelier = "Atelier",
	maison = "Maison",
}

CraftRules.WAGON_NAMES = table.freeze(WAGON_NAMES)

function CraftRules.reasonText(reason: string?): string
	if reason == nil then
		return ""
	end
	return REASON_TEXT[reason] or "Indisponible"
end

local function seedCount(value: any): number
	if value == true then
		return 1
	end
	if type(value) == "number" and value == value then
		return math.max(0, math.floor(value))
	end
	return 0
end

function CraftRules.haveIngredient(profile: any, ingredient: any): number
	if type(profile) ~= "table" or type(ingredient) ~= "table" then
		return 0
	end
	local source = ingredient.source or "resource"
	if source == "bait" then
		return math.max(
			0,
			math.floor(tonumber(profile.items and profile.items.baits and profile.items.baits[ingredient.id]) or 0)
		)
	elseif source == "seed" then
		return seedCount(profile.items and profile.items.seeds and profile.items.seeds[ingredient.id])
	end
	return math.max(0, math.floor(tonumber(profile.resources and profile.resources[ingredient.id]) or 0))
end

local function consumeIngredient(profile: any, ingredient: any): boolean
	local source = ingredient.source or "resource"
	local amount = math.max(0, math.floor(tonumber(ingredient.amount) or 0))
	if source == "bait" then
		if type(profile.items) ~= "table" or type(profile.items.baits) ~= "table" then
			return false
		end
		local have = math.floor(tonumber(profile.items.baits[ingredient.id]) or 0)
		if have < amount then
			return false
		end
		profile.items.baits[ingredient.id] = have - amount
		return true
	elseif source == "seed" then
		if type(profile.items) ~= "table" or type(profile.items.seeds) ~= "table" then
			return false
		end
		local have = seedCount(profile.items.seeds[ingredient.id])
		if have < amount then
			return false
		end
		local left = have - amount
		if left <= 0 then
			profile.items.seeds[ingredient.id] = nil
		else
			profile.items.seeds[ingredient.id] = left
		end
		return true
	end
	if type(profile.resources) ~= "table" then
		return false
	end
	local have = math.floor(tonumber(profile.resources[ingredient.id]) or 0)
	if have < amount then
		return false
	end
	profile.resources[ingredient.id] = have - amount
	return true
end

local function ensureCrafting(profile: any)
	if type(profile.crafting) ~= "table" then
		profile.crafting = {}
	end
	if type(profile.crafting.crafted) ~= "table" then
		profile.crafting.crafted = {}
	end
end

local function ingredientViews(profile: any, recipe: any, itemName: (string) -> string): { IngredientView }
	local list: { IngredientView } = {}
	for _, ingredient in recipe.ingredients do
		local need = math.max(0, math.floor(tonumber(ingredient.amount) or 0))
		local have = CraftRules.haveIngredient(profile, ingredient)
		local source = ingredient.source or "resource"
		table.insert(list, {
			id = ingredient.id,
			source = source,
			label = itemName(ingredient.id),
			need = need,
			have = have,
			ok = have >= need,
		})
	end
	return list
end

-- Checks whether a recipe can be crafted right now without mutating the profile.
-- Returns { ok, reason?, ingredients, missing }.
function CraftRules.check(profile: any, recipe: any, env: any?, itemName: ((string) -> string)?): any
	if type(profile) ~= "table" or type(recipe) ~= "table" then
		return { ok = false, reason = "unknown_recipe", ingredients = {}, missing = {} }
	end
	local nameOf: (string) -> string = if type(itemName) == "function"
		then itemName
		else function(id: string)
			return id
		end
	local ingredients = ingredientViews(profile, recipe, nameOf)
	local missing: { string } = {}
	for _, view in ingredients do
		if not view.ok then
			table.insert(missing, view.label)
		end
	end
	local function fail(reason: string)
		return { ok = false, reason = reason, ingredients = ingredients, missing = missing }
	end
	if type(env) == "table" and env.stationOpen == false then
		return fail("wrong_station")
	end
	if recipe.blueprint ~= nil then
		local owned = profile.items and profile.items.blueprints and profile.items.blueprints[recipe.blueprint] == true
		if not owned then
			return fail("missing_blueprint")
		end
	end
	if recipe.requiresCore ~= nil then
		if not (profile.items and profile.items.cores and profile.items.cores[recipe.requiresCore] == true) then
			return fail("missing_core")
		end
	end
	if recipe.requiresCores ~= nil then
		for _, coreId in recipe.requiresCores do
			if not (profile.items and profile.items.cores and profile.items.cores[coreId] == true) then
				return fail("missing_core")
			end
		end
	end
	if recipe.requiresWagon ~= nil then
		local wagon = profile.wagons and profile.wagons[recipe.requiresWagon]
		if type(wagon) ~= "table" or wagon.owned ~= true then
			return fail("missing_wagon")
		end
	end
	if recipe.requiresWagonLevel ~= nil then
		local req = recipe.requiresWagonLevel
		local wagon = profile.wagons and profile.wagons[req.id]
		if type(wagon) ~= "table" or wagon.owned ~= true then
			return fail("missing_wagon")
		end
		if (math.floor(tonumber(wagon.level) or 1)) < req.level then
			return fail("missing_wagon_level")
		end
	end
	if recipe.requiresToolTier ~= nil then
		local toolTier = math.floor(tonumber(profile.items and profile.items.toolTier) or 0)
		if toolTier < recipe.requiresToolTier then
			return fail("tool_too_low")
		end
	end
	if recipe.requiresTier ~= nil then
		local tier = math.floor(tonumber(profile.locomotive and profile.locomotive.tier) or 0)
		if tier < recipe.requiresTier then
			return fail("tier_too_low")
		end
	end

	local output = recipe.output or {}
	if output.kind == "wagon" then
		local wagon = profile.wagons and profile.wagons[output.id]
		if type(wagon) == "table" and wagon.owned == true then
			return fail("already_owned")
		end
	elseif output.kind == "wagonLevel" then
		local wagon = profile.wagons and profile.wagons[output.id]
		if type(wagon) ~= "table" or wagon.owned ~= true then
			return fail("missing_wagon")
		end
		local level = math.floor(tonumber(wagon.level) or 1)
		if level >= output.level then
			return fail("already_owned")
		end
		if level < output.level - 1 then
			return fail("needs_previous")
		end
	elseif output.kind == "locomotive" then
		local tier = math.floor(tonumber(profile.locomotive and profile.locomotive.tier) or 0)
		if tier >= output.tier then
			return fail("already_owned")
		end
		if tier < output.tier - 1 then
			return fail("needs_previous")
		end
	elseif output.kind == "toolTier" then
		local toolTier = math.floor(tonumber(profile.items and profile.items.toolTier) or 0)
		if toolTier >= output.tier then
			return fail("already_owned")
		end
		if toolTier < output.tier - 1 then
			return fail("needs_previous")
		end
	elseif output.kind == "ticket" then
		if profile.unlocks and profile.unlocks.tickets and profile.unlocks.tickets[output.id] == true then
			return fail("already_owned")
		end
	elseif output.kind == "decoration" then
		if profile.cosmetics and profile.cosmetics.owned and profile.cosmetics.owned[output.id] == true then
			return fail("already_owned")
		end
	end
	if #missing > 0 then
		return fail("missing_items")
	end
	return { ok = true, reason = nil, ingredients = ingredients, missing = missing }
end

-- Adds the output to the profile (after ingredients are consumed). Returns the output text.
local function applyOutput(profile: any, recipe: any, env: any?): string
	local output = recipe.output or {}
	if type(profile.wagons) ~= "table" then
		profile.wagons = {}
	end
	if type(profile.items) ~= "table" then
		profile.items = {}
	end
	if output.kind == "wagon" then
		local existing = profile.wagons[output.id]
		if type(existing) ~= "table" then
			existing = {}
			profile.wagons[output.id] = existing
		end
		existing.owned = true
		existing.level = math.max(1, math.floor(tonumber(existing.level) or 1))
		if type(profile.wagons.loadout) ~= "table" then
			profile.wagons.loadout = {}
		end
		local displayName = WAGON_NAMES[output.id] or output.id
		local limit = tonumber(env and env.loadoutLimit) or 99
		local present = false
		for _, entry in profile.wagons.loadout do
			if entry == displayName then
				present = true
				break
			end
		end
		if not present and #profile.wagons.loadout < limit then
			table.insert(profile.wagons.loadout, displayName)
		end
		return string.format("%s construit !", recipe.name)
	elseif output.kind == "wagonLevel" then
		local wagon = profile.wagons[output.id]
		if type(wagon) == "table" then
			wagon.level = output.level
		end
		return string.format("%s : niveau %d !", recipe.name, output.level)
	elseif output.kind == "locomotive" then
		if type(profile.locomotive) ~= "table" then
			profile.locomotive = { tier = 0, skin = "default" }
		end
		profile.locomotive.tier = output.tier
		return string.format("%s : palier T%d !", recipe.name, output.tier)
	elseif output.kind == "toolTier" then
		profile.items.toolTier = output.tier
		return string.format("%s équipé !", recipe.name)
	elseif output.kind == "bait" then
		if type(profile.items.baits) ~= "table" then
			profile.items.baits = {}
		end
		local amount = math.max(1, math.floor(tonumber(output.amount) or 1))
		profile.items.baits[output.id] = math.max(0, math.floor(tonumber(profile.items.baits[output.id]) or 0)) + amount
		return string.format("%s ×%d préparé !", recipe.name, amount)
	elseif output.kind == "ticket" then
		if type(profile.unlocks) ~= "table" then
			profile.unlocks = { biomes = {}, tickets = {} }
		end
		if type(profile.unlocks.tickets) ~= "table" then
			profile.unlocks.tickets = {}
		end
		profile.unlocks.tickets[output.id] = true
		return string.format("%s obtenu !", recipe.name)
	elseif output.kind == "decoration" then
		if type(profile.cosmetics) ~= "table" then
			profile.cosmetics = { prismes = 0, owned = {}, title = "" }
		end
		if type(profile.cosmetics.owned) ~= "table" then
			profile.cosmetics.owned = {}
		end
		profile.cosmetics.owned[output.id] = true
		if type(profile.appearance) == "table" then
			if type(profile.appearance.decor) ~= "table" then
				profile.appearance.decor = {}
			end
			profile.appearance.decor[output.id] = true
		end
		return string.format("%s obtenu !", recipe.name)
	elseif output.kind == "seed" then
		if type(profile.items.seeds) ~= "table" then
			profile.items.seeds = {}
		end
		local amount = math.max(1, math.floor(tonumber(output.amount) or 1))
		local current = profile.items.seeds[output.id]
		if current == true then
			profile.items.seeds[output.id] = 1 + amount
		else
			profile.items.seeds[output.id] = math.max(0, math.floor(tonumber(current) or 0)) + amount
		end
		return string.format("%s ×%d obtenu !", recipe.name, amount)
	end
	return string.format("%s fabriqué !", recipe.name)
end

-- Validates then atomically applies a recipe. Returns { ok, reason?, outputText?, firstCraft? }.
-- No mutation happens when the check fails.
function CraftRules.apply(profile: any, recipe: any, env: any?, itemName: ((string) -> string)?): any
	local check = CraftRules.check(profile, recipe, env, itemName)
	if not check.ok then
		return { ok = false, reason = check.reason, ingredients = check.ingredients, missing = check.missing }
	end
	for _, ingredient in recipe.ingredients do
		if not consumeIngredient(profile, ingredient) then
			return { ok = false, reason = "missing_items", ingredients = check.ingredients, missing = check.missing }
		end
	end
	ensureCrafting(profile)
	local firstCraft = profile.crafting.crafted[recipe.id] ~= true
	profile.crafting.crafted[recipe.id] = true
	local outputText = applyOutput(profile, recipe, env)
	return {
		ok = true,
		reason = nil,
		outputText = outputText,
		firstCraft = firstCraft,
		ingredients = check.ingredients,
	}
end

local function describeRequirements(recipe: any, itemName: (string) -> string): string
	local parts: { string } = {}
	if recipe.blueprint ~= nil then
		table.insert(parts, "Plan " .. itemName(recipe.blueprint))
	end
	if recipe.requiresCore ~= nil then
		table.insert(parts, "Noyau " .. itemName(recipe.requiresCore))
	end
	if recipe.requiresCores ~= nil then
		table.insert(parts, "Tous les Noyaux précédents")
	end
	if recipe.requiresWagon ~= nil then
		table.insert(parts, "Wagon " .. (WAGON_NAMES[recipe.requiresWagon] or recipe.requiresWagon))
	end
	if recipe.requiresWagonLevel ~= nil then
		table.insert(
			parts,
			string.format(
				"%s N%d",
				WAGON_NAMES[recipe.requiresWagonLevel.id] or recipe.requiresWagonLevel.id,
				recipe.requiresWagonLevel.level
			)
		)
	end
	if recipe.requiresTier ~= nil then
		table.insert(parts, string.format("Locomotive T%d", recipe.requiresTier))
	end
	if recipe.requiresToolTier ~= nil then
		table.insert(parts, string.format("Maillet T%d", recipe.requiresToolTier))
	end
	if recipe.duration > 0 then
		table.insert(parts, string.format("%d s", recipe.duration))
	end
	return table.concat(parts, " · ")
end

-- Builds the display model for a list of recipes under a tab ("atelier" or "upgrades").
function CraftRules.view(profile: any, recipes: { any }, env: any?, itemName: ((string) -> string)?): { RecipeView }
	local nameOf: (string) -> string = if type(itemName) == "function"
		then itemName
		else function(id: string)
			return id
		end
	local out: { RecipeView } = {}
	if type(recipes) ~= "table" then
		return out
	end
	for _, recipe in recipes do
		local check = CraftRules.check(profile, recipe, env, nameOf)
		table.insert(out, {
			id = recipe.id,
			tab = recipe.tab or "atelier",
			category = recipe.category or "misc",
			order = recipe.order or 0,
			name = recipe.name,
			description = recipe.description or "",
			ingredients = check.ingredients,
			ok = check.ok,
			reason = check.reason,
			reasonText = if check.ok then "" else CraftRules.reasonText(check.reason),
			owned = check.reason == "already_owned",
			duration = recipe.duration or 0,
			buttonText = if recipe.category == "upgrade" then "Améliorer" else "Fabriquer",
			requiresText = describeRequirements(recipe, nameOf),
		})
	end
	table.sort(out, function(a: any, b: any): boolean
		if a.tab ~= b.tab then
			return a.tab == "atelier"
		end
		if a.order ~= b.order then
			return a.order < b.order
		end
		return a.id < b.id
	end)
	return out
end

return table.freeze(CraftRules)
