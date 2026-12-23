-- Rebuilds a BLOCK EXPRESS voxel asset with GeoMeshy (Rhai source), writes the GLB next to its
-- source file and updates the tracked asset manifest (assets/assets-budget.json). The other
-- GeoMeshy outputs (preview PNG, JSON report, OBJ, STL, HTML) stay in build/asset-build/<name>/
-- (ignored by Git).
--   lune run scripts/build-asset.luau [source.rhai]
-- Default source: assets/BLOCK_EXPRESS/chest/chest.rhai -> assets/BLOCK_EXPRESS/chest/chest.glb
-- See docs/BLOCK_EXPRESS/PIPELINE_ASSETS.md.

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local datetime = require("@lune/datetime")
local Files = require("./lib/Files")
local Glb = require("./lib/Glb")

local DEFAULT_SOURCE = "assets/BLOCK_EXPRESS/chest/chest.rhai"
local MANIFEST_PATH = "assets/assets-budget.json"

-- Local GeoMeshy builds used when GEOMESHY_BIN is unset and geomeshy is not in PATH.
local GEOMESHY_CANDIDATES = {
	"build/asset-compare/GeoMeshy/target/release/geomeshy",
	"build/asset-compare/GeoMeshy/target/debug/geomeshy",
	"build/GeoMeshy/target/release/geomeshy",
	"build/GeoMeshy/target/debug/geomeshy",
}

local USAGE = [[
Usage: lune run scripts/build-asset.luau [source.rhai]

Rebuilds the GLB of a BLOCK EXPRESS asset with GeoMeshy, writes it next to its Rhai
source (same folder, same name, .glb) and updates its entry in
assets/assets-budget.json (triangles, meshParts, colors, sizeStuds, bytes, updated).
Preview, report and other formats stay in build/asset-build/<name>/ (ignored by Git).
The asset must already be declared in the manifest (id = source file name).

Default source: assets/BLOCK_EXPRESS/chest/chest.rhai

GeoMeshy binary lookup order:
  1. GEOMESHY_BIN environment variable (path to the binary)
  2. geomeshy in PATH
  3. build/asset-compare/GeoMeshy/target/{release,debug}/geomeshy
  4. build/GeoMeshy/target/{release,debug}/geomeshy
]]

local function parse(args)
	local options = { source = DEFAULT_SOURCE, sourceSet = false }
	for _, token in args do
		if token == "--help" or token == "-h" then
			options.help = true
		elseif string.sub(token, 1, 2) == "--" then
			error("Unknown option: " .. token, 0)
		elseif options.sourceSet then
			error("Only one source file is accepted: " .. token, 0)
		else
			options.source = token
			options.sourceSet = true
		end
	end
	return options
end

local function dirname(path)
	return string.match(path, "^(.*)/[^/]+$") or "."
end

local function basename(path)
	return string.match(path, "([^/]+)$") or path
end

local function stem(path)
	return (string.gsub(basename(path), "%.[^%.]+$", ""))
end

local function isList(value)
	local count = 0
	for key in value do
		if type(key) ~= "number" then
			return false
		end
		count += 1
	end
	return count == #value
end

-- Pretty JSON with sorted keys so the tracked manifest keeps a stable, readable diff.
local function prettyJson(value, indent)
	indent = indent or ""
	if type(value) ~= "table" then
		if type(value) == "string" or type(value) == "number" or type(value) == "boolean" then
			return serde.encode("json", value)
		end
		return "null"
	end
	local list = isList(value)
	local keys = {}
	for key in value do
		table.insert(keys, key)
	end
	table.sort(keys, function(a, b)
		return tostring(a) < tostring(b)
	end)
	if #keys == 0 then
		return if list then "[]" else "{}"
	end
	local parts = {}
	for _, key in keys do
		local child = prettyJson(value[key], indent .. "  ")
		if list then
			table.insert(parts, indent .. "  " .. child)
		else
			table.insert(parts, indent .. "  " .. serde.encode("json", tostring(key)) .. ": " .. child)
		end
	end
	return (if list then "[" else "{")
		.. "\n"
		.. table.concat(parts, ",\n")
		.. "\n"
		.. indent
		.. (if list then "]" else "}")
end

-- Updates the measured fields of one asset in assets/assets-budget.json. Declared fields
-- (category, tonesPerFace, placeholder, notes) are kept as written by hand.
local function updateManifest(assetId, fields)
	local manifest = { schema = 1, updated = "", assets = {} }
	if fs.isFile(MANIFEST_PATH) then
		local ok, decoded = pcall(serde.decode, "json", fs.readFile(MANIFEST_PATH))
		if not ok or type(decoded) ~= "table" then
			error("Cannot read " .. MANIFEST_PATH .. ": " .. tostring(decoded), 0)
		end
		manifest = decoded
	end
	if type(manifest.assets) ~= "table" then
		manifest.assets = {}
	end
	local entry = nil
	for _, candidate in manifest.assets do
		if type(candidate) == "table" and candidate.id == assetId then
			entry = candidate
			break
		end
	end
	if entry == nil then
		error(
			"Asset '"
				.. assetId
				.. "' is not declared in "
				.. MANIFEST_PATH
				.. " (add its category and tonesPerFace first)",
			0
		)
	end
	for key, value in fields do
		entry[key] = value
	end
	-- Lune 0.11 toIsoDate() returns a full ISO timestamp: keep the YYYY-MM-DD date part.
	manifest.updated = string.sub(datetime.now():toIsoDate(), 1, 10)
	Files.writeText(MANIFEST_PATH, prettyJson(manifest) .. "\n")
end

local function round2(value)
	return math.floor(value * 100 + 0.5) / 100
end

local function findGeoMeshy()
	local configured = process.env.GEOMESHY_BIN
	if configured ~= nil and configured ~= "" then
		if fs.isFile(configured) then
			return configured
		end
		error("GEOMESHY_BIN points to a missing file: " .. configured, 0)
	end
	for dir in string.gmatch(process.env.PATH or "", "[^:]+") do
		local candidate = dir .. "/geomeshy"
		if fs.isFile(candidate) then
			return candidate
		end
	end
	for _, candidate in GEOMESHY_CANDIDATES do
		if fs.isFile(candidate) then
			return candidate
		end
	end
	return nil
end

local function main(args)
	local options = parse(args)
	if options.help then
		print(USAGE)
		return
	end
	local source = options.source
	if not fs.isFile(source) then
		error("Source file not found: " .. source, 0)
	end
	if string.match(source, "%.rhai$") == nil then
		error("Source must be a .rhai file: " .. source, 0)
	end
	local geomeshy = findGeoMeshy()
	if geomeshy == nil then
		error(
			"GeoMeshy binary not found. Set GEOMESHY_BIN or build GeoMeshy (see docs/BLOCK_EXPRESS/PIPELINE_ASSETS.md).",
			0
		)
	end

	local name = stem(source)
	local outputDir = dirname(source)
	local outputPath = outputDir .. "/" .. name .. ".glb"
	local workDir = "build/asset-build/" .. name
	if fs.isDir(workDir) then
		fs.removeDir(workDir)
	end
	Files.ensureDir(workDir)

	local startedAt = datetime.now().unixTimestampMillis
	local result = process.exec(geomeshy, { "build", source, "--out", workDir })
	local elapsedMs = datetime.now().unixTimestampMillis - startedAt
	if not result.ok then
		error(string.format("GeoMeshy failed (exit %d).\n%s%s", result.code, result.stdout, result.stderr), 0)
	end

	local builtGlb = workDir .. "/" .. name .. ".glb"
	if not fs.isFile(builtGlb) then
		error("GeoMeshy did not produce " .. builtGlb, 0)
	end
	Files.ensureDir(outputDir)
	if fs.isFile(outputPath) then
		fs.removeFile(outputPath)
	end
	fs.copy(builtGlb, outputPath)

	local report = {}
	local reportPath = workDir .. "/" .. name .. ".json"
	if fs.isFile(reportPath) then
		local ok, decoded = pcall(serde.decode, "json", fs.readFile(reportPath))
		if ok and type(decoded) == "table" then
			report = decoded
		end
	end

	local bytes = #fs.readFile(outputPath)
	local glbInfo = Glb.inspect(fs.readFile(outputPath))
	local size = if type(report.size_m) == "table" then report.size_m else {}
	local sizeStuds = nil
	if size.width ~= nil and size.height ~= nil and size.depth ~= nil then
		sizeStuds = { width = round2(size.width), height = round2(size.height), depth = round2(size.depth) }
	end
	updateManifest(name, {
		source = source,
		glb = outputPath,
		triangles = glbInfo.triangles,
		meshParts = glbInfo.meshParts,
		colors = report.colors,
		bytes = bytes,
		sizeStuds = sizeStuds,
	})

	print(string.format("Asset built: %s (%d bytes) in %d ms", outputPath, bytes, elapsedMs))
	print(
		string.format(
			"  GLB: triangles=%d primitives=%d attributes=%s generator=%s",
			glbInfo.triangles,
			glbInfo.primitives,
			table.concat(glbInfo.attributes, "+"),
			tostring(glbInfo.generator)
		)
	)
	if report.triangles ~= nil then
		print(
			string.format(
				"  triangles=%s parts=%s colors=%s open_edges=%s nonmanifold_edges=%s",
				tostring(report.triangles),
				tostring(report.parts),
				tostring(report.colors),
				tostring(report.open_edges),
				tostring(report.nonmanifold_edges)
			)
		)
	end
	if size.width ~= nil then
		print(string.format("  size=%.2f x %.2f x %.2f (W x H x D studs)", size.width, size.height, size.depth))
	end
	print("  manifest: " .. MANIFEST_PATH .. " (" .. name .. " updated)")
	print("  work dir: " .. workDir .. " (preview, report, OBJ, STL, HTML; ignored by Git)")
end

local ok, err = pcall(main, process.args)
if not ok then
	print("ERROR: " .. tostring(err))
	print(USAGE)
	process.exit(1)
end
