--!strict
-- Sequential profile migrations (schema v1 → v2 → …) and default filling for BLOCK EXPRESS.
-- Pure Luau: no Roblox APIs and no sibling requires (the template is passed in).
--
--   local profile = Migrations.migrate(raw, ProfileTemplate.new())
--
-- Rules:
--   * nil data → fresh template copy; non-table data → error (never silently wipe a profile).
--   * a schema newer than the supported target → error (never downgrade).
--   * missing fields take the template defaults; unknown extra keys are kept.
--   * wrong types and invalid numbers fall back to safe defaults (non-negative integers,
--     toolTier 0..2, locomotive tier 0..5, wagon levels 0..3, level 0 when not owned).
--   * `options.steps[version]` upgrades a profile from `version` to `version + 1`;
--     `options.targetVersion` defaults to the template schema (1). With schema 1 current,
--     `steps` is empty and exists so future versions only add a function per step.

export type MigrationStep = (any) -> any

export type Options = {
	steps: { [number]: MigrationStep }?,
	targetVersion: number?,
}

type Module = {
	CURRENT_VERSION: number,
	reconcile: (any, any) -> any,
	migrate: (any, any, Options?) -> any,
}

local function deepCopy(value: any, seen: { [any]: any }?): any
	if type(value) ~= "table" then
		return value
	end
	local memo = seen or {}
	local existing = memo[value]
	if existing ~= nil then
		return existing
	end
	local copy = {}
	memo[value] = copy
	for key, item in value :: { [any]: any } do
		copy[key] = deepCopy(item, memo)
	end
	return copy
end

local function isList(value: any): boolean
	if type(value) ~= "table" then
		return false
	end
	local count = 0
	for key in value :: { [any]: any } do
		if type(key) ~= "number" then
			return false
		end
		count += 1
	end
	return count == #value
end

-- Rebuilds `source` on the shape of `template`:
--   * scalars: keep the source value when the type matches (numbers are floored and >= 0),
--     otherwise take the template default;
--   * non-empty template lists: reconcile each source entry against the template entry shape
--     (extra entries reuse the last template entry; an empty or invalid list takes the default);
--   * template maps: fill every template key and keep extra source keys;
--   * empty template tables ({}) are open maps/lists and copy the source table.
local function reconcile(template: any, source: any): any
	local templateType = type(template)
	if templateType ~= "table" then
		if templateType == "number" then
			if type(source) == "number" and source == source and source ~= math.huge and source ~= -math.huge then
				return math.max(0, math.floor(source))
			end
			return template
		elseif templateType == "string" then
			return if type(source) == "string" then source else template
		elseif templateType == "boolean" then
			return if type(source) == "boolean" then source else template
		end
		return template
	end

	if type(source) ~= "table" then
		return deepCopy(template)
	end

	if isList(template) then
		local templateList = template :: { any }
		if #templateList == 0 then
			return deepCopy(source)
		end
		local sourceList = source :: { any }
		if not isList(source) or #sourceList == 0 then
			return deepCopy(template)
		end
		local result: { any } = {}
		for index = 1, #sourceList do
			local itemTemplate = templateList[math.min(index, #templateList)]
			table.insert(result, reconcile(itemTemplate, sourceList[index]))
		end
		return result
	end

	if isList(source) and #source > 0 then
		return deepCopy(template)
	end

	local templateMap = template :: { [any]: any }
	local sourceMap = source :: { [any]: any }
	local result: { [any]: any } = {}
	for key, defaultItem in templateMap do
		result[key] = reconcile(defaultItem, sourceMap[key])
	end
	for key, extraItem in sourceMap do
		if templateMap[key] == nil then
			result[key] = deepCopy(extraItem)
		end
	end
	return result
end

local function clampInt(value: any, minimum: number, maximum: number): number
	if type(value) ~= "number" or value ~= value then
		return minimum
	end
	return math.max(minimum, math.min(maximum, math.floor(value)))
end

local function clampNonNegative(value: any): number
	if type(value) ~= "number" or value ~= value then
		return 0
	end
	return math.max(0, math.floor(value))
end

local function sanitize(profile: any)
	if type(profile) ~= "table" then
		return
	end
	if type(profile.items) == "table" then
		profile.items.toolTier = clampInt(profile.items.toolTier, 0, 2)
	end
	if type(profile.locomotive) == "table" then
		profile.locomotive.tier = clampInt(profile.locomotive.tier, 0, 5)
	end
	if type(profile.wagons) == "table" then
		for key, wagon in profile.wagons do
			if key ~= "loadout" and type(wagon) == "table" then
				local owned = wagon.owned == true
				wagon.owned = owned
				if owned then
					wagon.level = clampInt(wagon.level, 1, 3)
				else
					wagon.level = 0
				end
			end
		end
	end
	if type(profile.cosmetics) == "table" then
		profile.cosmetics.prismes = clampNonNegative(profile.cosmetics.prismes)
	end
	if type(profile.daily) == "table" then
		profile.daily.streak = clampNonNegative(profile.daily.streak)
	end
end

local function migrate(raw: any, template: any, options: Options?): any
	if type(template) ~= "table" then
		error("Migrations.migrate: template must be a table", 2)
	end
	local opts: Options = options or {}
	local target = opts.targetVersion
	if target == nil then
		local schema = template.schema
		target = if type(schema) == "number" and schema >= 1 then math.floor(schema) else 1
	end
	local targetVersion = target :: number
	if targetVersion < 1 or targetVersion ~= math.floor(targetVersion) then
		error("Migrations.migrate: targetVersion must be a positive integer", 2)
	end

	if raw == nil then
		local profile = reconcile(template, template)
		profile.schema = targetVersion
		sanitize(profile)
		return profile
	end
	if type(raw) ~= "table" then
		error("Migrations.migrate: profile data must be a table or nil", 2)
	end

	local fromVersion = 1
	local rawSchema = raw.schema
	if type(rawSchema) == "number" and rawSchema == math.floor(rawSchema) and rawSchema >= 1 then
		fromVersion = rawSchema
	end
	if fromVersion > targetVersion then
		error(
			string.format(
				"Migrations.migrate: profile schema %d is newer than supported schema %d",
				fromVersion,
				targetVersion
			),
			2
		)
	end

	local profile = reconcile(template, raw)
	profile.schema = fromVersion
	local steps: { [number]: MigrationStep } = opts.steps or {}
	for version = fromVersion, targetVersion - 1 do
		local step = steps[version]
		if type(step) ~= "function" then
			error(
				string.format("Migrations.migrate: missing migration step from schema %d to %d", version, version + 1),
				2
			)
		end
		local result = step(profile)
		if type(result) == "table" then
			profile = result
		end
		profile.schema = version + 1
	end
	profile.schema = targetVersion
	sanitize(profile)
	return profile
end

local Migrations: Module = {
	CURRENT_VERSION = 1,
	reconcile = reconcile,
	migrate = migrate,
}

return Migrations
