-- Audits the BLOCK EXPRESS asset manifest against the polygon budget annex
-- (docs/BLOCK_EXPRESS/ANNEXE_BUDGET_POLYGONES.md § 4 assets, § 6 scenes).
--
--   lune run scripts/audit-assets.luau [--manifest assets/assets-budget.json]
--
-- For every declared asset: checks the source and GLB files exist, measures the GLB
-- (triangles, primitives = MeshParts), checks the manifest matches the GLB, then applies
-- the annex budget: over max = error, above target = warning, tone rule = error.
-- Also checks declared scenes when the manifest has a "scenes" table.
-- Exit code 1 on any error, 0 when only warnings or nothing to report.

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local AssetBudget = require("../src/shared/Game/AssetBudget")
local PerformanceConfig = require("../src/shared/Game/PerformanceConfig")
local Glb = require("./lib/Glb")
local Png = require("./lib/Png")

local DEFAULT_MANIFEST = "assets/assets-budget.json"
local DEFAULT_PROJECT = "default.project.json"

local USAGE = [[
Usage: lune run scripts/audit-assets.luau [options]

Options:
  --manifest <path>   Asset manifest to audit (default: assets/assets-budget.json)
  -h, --help         Show this help
]]

local function fail(message: string): never
	print("Asset audit error: " .. message)
	process.exit(1)
	error(message, 0)
end

local function parseArgs(args: { string })
	local options = { manifest = DEFAULT_MANIFEST, help = false }
	local index = 1
	while index <= #args do
		local arg = args[index]
		if arg == "--manifest" then
			index += 1
			if args[index] == nil then
				fail("--manifest requires a path")
			end
			options.manifest = args[index]
		elseif arg == "--help" or arg == "-h" then
			options.help = true
		else
			fail("unknown argument '" .. arg .. "'\n" .. USAGE)
		end
		index += 1
	end
	return options
end

local function main()
	local options = parseArgs(process.args)
	if options.help then
		print(USAGE)
		return
	end

	local manifestPath = options.manifest
	if not fs.isFile(manifestPath) then
		fail("manifest not found: " .. manifestPath)
	end
	local decoded, manifest = pcall(serde.decode, "json", fs.readFile(manifestPath))
	if not decoded or type(manifest) ~= "table" then
		fail("invalid JSON in " .. manifestPath .. ": " .. tostring(manifest))
	end

	-- Read every declared GLB and remember file-level problems per asset id.
	local measured: { [string]: any } = {}
	local fileProblems: { [string]: { string } } = {}
	if type(manifest.assets) == "table" then
		for _, entry in manifest.assets do
			if type(entry) == "table" and type(entry.id) == "string" then
				local problems: { string } = {}
				if entry.source ~= nil then
					if type(entry.source) ~= "string" or not fs.isFile(entry.source) then
						table.insert(problems, "source file not found: " .. tostring(entry.source))
					end
				end
				if entry.glb == nil then
					table.insert(problems, "missing glb field")
				elseif type(entry.glb) ~= "string" or not fs.isFile(entry.glb) then
					table.insert(problems, "GLB file not found: " .. tostring(entry.glb))
				else
					local ok, info = pcall(Glb.inspect, fs.readFile(entry.glb))
					if ok then
						measured[entry.id] = info
					else
						table.insert(problems, "invalid GLB " .. entry.glb .. ": " .. tostring(info))
					end
				end
				fileProblems[entry.id] = problems
			end
		end
	end

	local result = AssetBudget.validateManifest(manifest, measured)

	local printedErrors: { [string]: boolean } = {}
	print(string.format("Asset audit: %s", manifestPath))
	for _, asset in result.assets do
		for _, problem in fileProblems[asset.id] or {} do
			table.insert(asset.errors, asset.id .. ": " .. problem)
		end
		if #asset.errors > 0 then
			asset.status = "error"
		elseif #asset.warnings > 0 then
			asset.status = "warn"
		end
		for _, message in asset.errors do
			if printedErrors[message] ~= true then
				printedErrors[message] = true
				table.insert(result.errors, message)
			end
		end

		local label = if asset.status == "ok" then "OK  " elseif asset.status == "warn" then "WARN" else "FAIL"
		local budget = if asset.target ~= nil and asset.triangles ~= nil
			then string.format("%d/%d tris (max %d)", asset.triangles, asset.target, asset.max)
			else "no budget"
		local parts = if asset.meshParts ~= nil and asset.maxMeshParts ~= nil
			then string.format("%d/%d MeshParts", asset.meshParts, asset.maxMeshParts)
			elseif asset.meshParts ~= nil then string.format("%d MeshParts", asset.meshParts)
			else ""
		local info = measured[asset.id]
		local glbText = if info ~= nil
			then string.format(
				"GLB %d o, %d primitive(s), %s",
				info.bytes,
				info.primitives,
				table.concat(info.attributes, "+")
			)
			else "no GLB measured"
		print(
			string.format(
				"  %s %-16s %-26s %s | %s | %s",
				label,
				asset.id,
				tostring(asset.category) .. " / " .. asset.name,
				budget,
				parts,
				glbText
			)
		)
		for _, message in asset.warnings do
			print("       warning: " .. message)
		end
		for _, message in asset.errors do
			print("       error:   " .. message)
		end
	end

	-- Errors that are not attached to one asset row (schema, duplicates, scenes).
	for _, message in result.errors do
		if printedErrors[message] ~= true then
			printedErrors[message] = true
			print("  error: " .. message)
		end
	end

	local sceneCount = 0
	for _, scene in result.scenes do
		sceneCount += 1
		local label = if #scene.errors > 0 then "FAIL" elseif #scene.warnings > 0 then "WARN" else "OK  "
		local budget = if scene.target ~= nil
			then string.format(
				"%d/%d tris (mobile max %d, PC max %d)",
				scene.total,
				scene.target,
				scene.mobileMax,
				scene.pcMax
			)
			else string.format("%d tris, no budget", scene.total)
		print(string.format("  %s scene %-12s %s", label, scene.id, budget))
		for _, message in scene.warnings do
			print("       warning: " .. message)
		end
		for _, message in scene.errors do
			print("       error:   " .. message)
		end
	end
	if sceneCount == 0 then
		print("  Scenes: none declared in the manifest (scene budgets apply once map generation exists)")
	end

	-- § 7 textures: measure PNG headers, apply size/count/Pixelated/one-set rules.
	local measuredTextures: { [string]: any } = {}
	local textureFileProblems: { [string]: { string } } = {}
	if type(manifest.textures) == "table" then
		for _, entry in manifest.textures do
			if type(entry) == "table" and type(entry.id) == "string" then
				local problems: { string } = {}
				if type(entry.path) ~= "string" or not fs.isFile(entry.path) then
					table.insert(problems, "file not found: " .. tostring(entry.path))
				else
					local ok, info = pcall(Png.inspect, fs.readFile(entry.path))
					if ok then
						measuredTextures[entry.id] = info
					else
						table.insert(problems, "invalid PNG " .. entry.path .. ": " .. tostring(info))
					end
				end
				textureFileProblems[entry.id] = problems
			end
		end
	end
	local textureResult = PerformanceConfig.validateTextures(manifest.textures, measuredTextures)
	local printedTextureErrors: { [string]: boolean } = {}
	print("  Textures (§ 7):")
	for _, texture in textureResult.textures do
		for _, problem in textureFileProblems[texture.id] or {} do
			table.insert(texture.errors, texture.id .. ": " .. problem)
		end
		if #texture.errors > 0 then
			texture.status = "error"
		elseif #texture.warnings > 0 then
			texture.status = "warn"
		end
		for _, message in texture.errors do
			if printedTextureErrors[message] ~= true then
				printedTextureErrors[message] = true
				table.insert(result.errors, message)
			end
		end
		local label = if texture.status == "ok" then "OK  " elseif texture.status == "warn" then "WARN" else "FAIL"
		local size = if texture.width ~= nil and texture.height ~= nil
			then string.format("%dx%d px", texture.width, texture.height)
			else "? px"
		local bytes = if texture.bytes ~= nil then string.format("%d o", texture.bytes) else "? o"
		print(string.format("    %s %-16s %-7s %-10s %s", label, texture.id, texture.role, size, bytes))
		for _, message in texture.errors do
			print("         error:   " .. message)
		end
	end
	for _, message in textureResult.errors do
		if printedTextureErrors[message] ~= true then
			printedTextureErrors[message] = true
			table.insert(result.errors, message)
			print("    error: " .. message)
		end
	end

	-- Workspace streaming tuning in default.project.json.
	if fs.isFile(DEFAULT_PROJECT) then
		local ok, project = pcall(function()
			local raw = fs.readFile(DEFAULT_PROJECT)
			return (serde.decode("json", raw))
		end)
		local properties = if ok
				and type(project) == "table"
				and type(project.tree) == "table"
				and type(project.tree.Workspace) == "table"
			then project.tree.Workspace["$properties"]
			else nil
		local streamingErrors = PerformanceConfig.validateStreaming(properties)
		for _, message in streamingErrors do
			table.insert(result.errors, message)
		end
		local label = if #streamingErrors == 0 then "OK  " else "FAIL"
		local summary = if type(properties) == "table"
			then string.format(
				"enabled=%s min=%s target=%s",
				tostring(properties.StreamingEnabled),
				tostring(properties.StreamingMinRadius),
				tostring(properties.StreamingTargetRadius)
			)
			else "missing Workspace.$properties"
		print(string.format("  %s streaming %s: %s", label, DEFAULT_PROJECT, summary))
		for _, message in streamingErrors do
			print("       error: " .. message)
		end
	else
		table.insert(result.errors, "streaming: default.project.json not found")
	end

	-- File-level problems were merged into result.errors above: recompute the verdict.
	local passed = #result.errors == 0
	local textureCount = #textureResult.textures
	print(
		string.format(
			"Asset audit %s: %d asset(s), %d scene(s), %d texture(s), %d error(s), %d warning(s)",
			if passed then "passed" else "FAILED",
			#result.assets,
			sceneCount,
			textureCount,
			#result.errors,
			#result.warnings
		)
	)
	if not passed then
		process.exit(1)
	end
end

main()
