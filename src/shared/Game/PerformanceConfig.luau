--!strict
-- BLOCK EXPRESS phase 9 performance contract (docs/BLOCK_EXPRESS/ANNEXE_BUDGET_POLYGONES.md § 6-7
-- and GDD part 3 performance budgets). Pure data + validators shared by the asset audit, the
-- project verifier, CI and unit tests. No Roblox APIs.
--
-- Covers:
--   * Workspace streaming tuning (enabled, min radius, target radius).
--   * Scene ceilings mirrored from AssetBudget (§ 6): station 100k mobile, exploration 120k,
--     travel 90k, and server CPU < 8 ms, island construction < 2 s, mobile memory < 1200 MB.
--   * Texture budget (§ 7): five biome colour atlases 64x64, common atlas 128x128, hero atlas
--     128x128, four optional normal maps 64x64, UI atlas 512x512, no 3D texture over 128 px,
--     Pixelated mandatory, one texture set per mesh.

export type StreamingSettings = {
	enabled: boolean,
	minRadius: number,
	targetRadius: number,
}

export type TextureRole = {
	id: string,
	width: number,
	height: number,
	count: number,
	maxDim: number,
	maxBytesEach: number,
	maxTotalBytes: number,
}

export type TextureEntry = {
	id: string,
	role: string,
	path: string,
	format: string,
	width: number,
	height: number,
	bytes: number,
	pixelated: boolean,
	meshTextureSets: number?,
	mesh: string?,
}

export type TextureMeasured = {
	width: number,
	height: number,
	bytes: number,
}

export type TextureValidation = {
	ok: boolean,
	errors: { string },
	warnings: { string },
	textures: { TextureResult },
}

export type TextureResult = {
	id: string,
	role: string,
	path: string?,
	width: number?,
	height: number?,
	bytes: number?,
	status: string,
	errors: { string },
	warnings: { string },
}

export type Metrics = {
	serverCpuAvgMs: number?,
	serverCpuPeakMs: number?,
	islandBuildSeconds: number?,
	mobileMemoryMB: number?,
	scenes: { [string]: { total: number? } }?,
}

export type MetricsValidation = {
	ok: boolean,
	errors: { string },
	warnings: { string },
}

local STREAMING: StreamingSettings = {
	enabled = true,
	minRadius = 256,
	targetRadius = 1024,
}

local LIMITS = {
	serverCpuAvgMs = 8,
	islandBuildSeconds = 2,
	mobileMemoryMB = 1200,
	minStreamingRadius = 64,
	maxStreamingRadius = 2048,
}

-- Mirrors AssetBudget.SCENES mobile ceilings (§ 6).
local SCENE_MOBILE_LIMITS: { [string]: number } = {
	station = 100000,
	exploration = 120000,
	travel = 90000,
}

-- § 7 texture rows. Byte ceilings use uncompressed RGBA (width * height * 4) or the annex cap.
local TEXTURE_ROLES: { [string]: TextureRole } = {
	biome = {
		id = "biome",
		width = 64,
		height = 64,
		count = 5,
		maxDim = 128,
		maxBytesEach = 64 * 64 * 4,
		maxTotalBytes = 5 * 64 * 64 * 4,
	},
	common = {
		id = "common",
		width = 128,
		height = 128,
		count = 1,
		maxDim = 128,
		maxBytesEach = 128 * 128 * 4,
		maxTotalBytes = 128 * 128 * 4,
	},
	hero = {
		id = "hero",
		width = 128,
		height = 128,
		count = 1,
		maxDim = 128,
		maxBytesEach = 128 * 128 * 4,
		maxTotalBytes = 128 * 128 * 4,
	},
	normal = {
		id = "normal",
		width = 64,
		height = 64,
		count = 4,
		maxDim = 128,
		maxBytesEach = 64 * 64 * 4,
		maxTotalBytes = 4 * 64 * 64 * 4,
	},
	ui = {
		id = "ui",
		width = 512,
		height = 512,
		count = 1,
		maxDim = 512,
		maxBytesEach = 1024 * 1024,
		maxTotalBytes = 1024 * 1024,
	},
}

local TEXTURE_ROLE_ORDER = { "biome", "common", "hero", "normal", "ui" }

local PerformanceConfig = {}

function PerformanceConfig.workspaceProperties(): { [string]: any }
	return {
		StreamingEnabled = STREAMING.enabled,
		StreamingMinRadius = STREAMING.minRadius,
		StreamingTargetRadius = STREAMING.targetRadius,
	}
end

-- Validates Workspace properties (Roblox instance properties or default.project.json $properties).
function PerformanceConfig.validateStreaming(properties: any): { string }
	local errors: { string } = {}
	if type(properties) ~= "table" then
		return { "streaming: Workspace properties are missing" }
	end
	if properties.StreamingEnabled ~= true then
		table.insert(errors, "streaming: StreamingEnabled must be true")
	end
	local minRadius = properties.StreamingMinRadius
	local targetRadius = properties.StreamingTargetRadius
	if type(minRadius) ~= "number" or minRadius ~= math.floor(minRadius) or minRadius < LIMITS.minStreamingRadius then
		table.insert(errors, "streaming: StreamingMinRadius must be an integer >= 64")
		minRadius = nil
	end
	if
		type(targetRadius) ~= "number"
		or targetRadius ~= math.floor(targetRadius)
		or targetRadius > LIMITS.maxStreamingRadius
	then
		table.insert(errors, "streaming: StreamingTargetRadius must be an integer <= 2048")
		targetRadius = nil
	end
	if type(minRadius) == "number" and type(targetRadius) == "number" and targetRadius < minRadius * 2 then
		table.insert(errors, "streaming: StreamingTargetRadius must be at least twice StreamingMinRadius")
	end
	if
		type(minRadius) == "number"
		and type(targetRadius) == "number"
		and (minRadius ~= STREAMING.minRadius or targetRadius ~= STREAMING.targetRadius)
	then
		table.insert(
			errors,
			string.format(
				"streaming: expected min %d / target %d, got %d / %d",
				STREAMING.minRadius,
				STREAMING.targetRadius,
				minRadius,
				targetRadius
			)
		)
	end
	return errors
end

local function isNonNegativeInteger(value: any): boolean
	return type(value) == "number" and value == math.floor(value) and value >= 0
end

-- Validates the texture manifest against § 7 and the measured PNG headers.
-- measuredById carries { width, height, bytes } read from each file, when available.
function PerformanceConfig.validateTextures(
	entries: any,
	measuredById: { [string]: TextureMeasured }?
): TextureValidation
	local errors: { string } = {}
	local warnings: { string } = {}
	local results: { TextureResult } = {}

	if type(entries) ~= "table" or #entries == 0 then
		local validation = {
			ok = false,
			errors = { "textures: manifest must declare a non-empty textures array" },
			warnings = {},
			textures = {},
		}
		return validation
	end

	local seen: { [string]: boolean } = {}
	local roleCounts: { [string]: number } = {}
	local roleBytes: { [string]: number } = {}
	local meshTextureSets: { [string]: number } = {}

	for _, entry in entries do
		local id = if type(entry) == "table" and type(entry.id) == "string" and entry.id ~= "" then entry.id else "?"
		local rowErrors: { string } = {}
		local rowWarnings: { string } = {}
		local function fail(message: string)
			table.insert(rowErrors, id .. ": " .. message)
		end
		if type(entry) ~= "table" then
			fail("texture entry must be an object")
		else
			if id == "?" then
				fail("missing id")
			elseif seen[id] == true then
				fail("duplicate texture id")
			else
				seen[id] = true
			end
			local roleId = if type(entry.role) == "string" then entry.role else ""
			local role: TextureRole? = if roleId ~= "" then TEXTURE_ROLES[roleId] else nil
			if role == nil then
				fail("unknown role '" .. roleId .. "'")
			else
				roleCounts[roleId] = (roleCounts[roleId] or 0) + 1
			end
			if type(entry.path) ~= "string" or entry.path == "" then
				fail("missing path")
			end
			local format = if type(entry.format) == "string" then string.lower(entry.format) else ""
			if format ~= "png" then
				fail("format must be png")
			end
			if entry.pixelated ~= true then
				fail("Pixelated is mandatory")
			end
			local maxDim = if role ~= nil then role.maxDim else 128
			local width = entry.width
			local height = entry.height
			local bytes = entry.bytes
			if not isNonNegativeInteger(width) or width == 0 then
				fail("width must be a positive integer")
				width = nil
			end
			if not isNonNegativeInteger(height) or height == 0 then
				fail("height must be a positive integer")
				height = nil
			end
			if not isNonNegativeInteger(bytes) or bytes == 0 then
				fail("bytes must be a positive integer")
				bytes = nil
			end
			if type(width) == "number" and width > maxDim then
				fail(string.format("%d px wide exceeds the %d px limit", width, maxDim))
			end
			if type(height) == "number" and height > maxDim then
				fail(string.format("%d px tall exceeds the %d px limit", height, maxDim))
			end
			if role ~= nil then
				if type(width) == "number" and width ~= role.width then
					fail(string.format("declared width %d differs from § 7 (%d)", width, role.width))
				end
				if type(height) == "number" and height ~= role.height then
					fail(string.format("declared height %d differs from § 7 (%d)", height, role.height))
				end
				if roleId ~= "ui" and (role.width > 128 or role.height > 128) then
					fail("3D textures cannot exceed 128 x 128 px")
				end
				if type(bytes) == "number" and bytes > role.maxBytesEach then
					fail(string.format("%d bytes exceed the %d-byte texture ceiling", bytes, role.maxBytesEach))
				end
				if type(bytes) == "number" then
					roleBytes[roleId] = (roleBytes[roleId] or 0) + bytes
				end
			end
			-- One texture set per mesh: a mesh cannot bind several texture entries.
			if type(entry.mesh) == "string" and entry.mesh ~= "" then
				meshTextureSets[entry.mesh] = (meshTextureSets[entry.mesh] or 0) + 1
				if meshTextureSets[entry.mesh] > 1 then
					fail("mesh '" .. entry.mesh .. "' binds more than one texture set")
				end
			end
			if entry.meshTextureSets ~= nil and entry.meshTextureSets ~= 1 then
				fail("meshTextureSets must be 1 (one texture set per mesh)")
			end

			local measured = if measuredById ~= nil and type(entry.id) == "string" then measuredById[entry.id] else nil
			if measured ~= nil then
				if type(width) == "number" and measured.width ~= width then
					fail(string.format("declared width %d differs from the PNG (%d)", width, measured.width))
				end
				if type(height) == "number" and measured.height ~= height then
					fail(string.format("declared height %d differs from the PNG (%d)", height, measured.height))
				end
				if type(bytes) == "number" and measured.bytes ~= bytes then
					fail(string.format("declared bytes %d differ from the file (%d)", bytes, measured.bytes))
				end
			end
		end

		for _, message in rowErrors do
			table.insert(errors, message)
		end
		for _, message in rowWarnings do
			table.insert(warnings, message)
		end
		table.insert(results, {
			id = id,
			role = if type(entry) == "table" and type(entry.role) == "string" then entry.role else "?",
			path = if type(entry) == "table" and type(entry.path) == "string" then entry.path else nil,
			width = if type(entry) == "table" and type(entry.width) == "number" then entry.width else nil,
			height = if type(entry) == "table" and type(entry.height) == "number" then entry.height else nil,
			bytes = if type(entry) == "table" and type(entry.bytes) == "number" then entry.bytes else nil,
			status = if #rowErrors > 0 then "error" elseif #rowWarnings > 0 then "warn" else "ok",
			errors = rowErrors,
			warnings = rowWarnings,
		})
	end

	for _, roleId in TEXTURE_ROLE_ORDER do
		local role = TEXTURE_ROLES[roleId]
		local count = roleCounts[roleId] or 0
		if count ~= role.count then
			table.insert(
				errors,
				string.format("textures: role '%s' expects %d file(s), got %d", roleId, role.count, count)
			)
		end
		local total = roleBytes[roleId] or 0
		if total > role.maxTotalBytes then
			table.insert(
				errors,
				string.format(
					"textures: role '%s' uses %d bytes, over the %d-byte budget",
					roleId,
					total,
					role.maxTotalBytes
				)
			)
		end
	end
	for roleId in roleCounts do
		if TEXTURE_ROLES[roleId] == nil then
			table.insert(errors, "textures: role '" .. tostring(roleId) .. "' is not part of § 7")
		end
	end

	return { ok = #errors == 0, errors = errors, warnings = warnings, textures = results }
end

function PerformanceConfig.validateMetrics(metrics: any): MetricsValidation
	local errors: { string } = {}
	local warnings: { string } = {}
	if type(metrics) ~= "table" then
		return { ok = false, errors = { "metrics: table expected" }, warnings = {} }
	end
	local cpu = metrics.serverCpuAvgMs
	if type(cpu) == "number" and cpu == cpu then
		if cpu > LIMITS.serverCpuAvgMs then
			table.insert(errors, string.format("server CPU average %.2f ms exceeds 8 ms", cpu))
		end
	end
	local peak = metrics.serverCpuPeakMs
	if type(peak) == "number" and peak == peak and peak > LIMITS.serverCpuAvgMs * 2 then
		table.insert(warnings, string.format("server CPU peak %.2f ms is above 16 ms", peak))
	end
	local build = metrics.islandBuildSeconds
	if type(build) == "number" and build == build then
		if build > LIMITS.islandBuildSeconds then
			table.insert(errors, string.format("island build %.2f s exceeds 2 s", build))
		end
	end
	local memory = metrics.mobileMemoryMB
	if type(memory) == "number" and memory == memory then
		if memory > LIMITS.mobileMemoryMB then
			table.insert(errors, string.format("mobile memory %.0f MB exceeds 1200 MB", memory))
		end
	end
	local scenes = metrics.scenes
	if type(scenes) == "table" then
		for sceneId, ceiling in SCENE_MOBILE_LIMITS do
			local scene = scenes[sceneId]
			if type(scene) == "table" and type(scene.total) == "number" then
				if scene.total > ceiling then
					table.insert(
						errors,
						string.format(
							"scene %s: %d triangles exceed the mobile ceiling of %d",
							sceneId,
							scene.total,
							ceiling
						)
					)
				end
			end
		end
	end
	return { ok = #errors == 0, errors = errors, warnings = warnings }
end

PerformanceConfig.STREAMING = table.freeze(STREAMING)
PerformanceConfig.LIMITS = table.freeze(LIMITS)
PerformanceConfig.SCENE_MOBILE_LIMITS = table.freeze(SCENE_MOBILE_LIMITS)
PerformanceConfig.TEXTURE_ROLES = table.freeze(TEXTURE_ROLES)

return table.freeze(PerformanceConfig)
