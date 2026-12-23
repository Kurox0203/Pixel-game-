-- Rebuilds a BLOCK EXPRESS voxel asset with GeoMeshy (Rhai source) and writes the GLB next to
-- its source file. The other GeoMeshy outputs (preview PNG, JSON report, OBJ, STL, HTML) stay in
-- build/asset-build/<name>/ (ignored by Git).
--   lune run scripts/build-asset.luau [source.rhai]
-- Default source: assets/BLOCK_EXPRESS/chest/chest.rhai -> assets/BLOCK_EXPRESS/chest/chest.glb
-- See docs/BLOCK_EXPRESS/PIPELINE_ASSETS.md.

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local datetime = require("@lune/datetime")
local Files = require("./lib/Files")

local DEFAULT_SOURCE = "assets/BLOCK_EXPRESS/chest/chest.rhai"

-- Local GeoMeshy builds used when GEOMESHY_BIN is unset and geomeshy is not in PATH.
local GEOMESHY_CANDIDATES = {
	"build/asset-compare/GeoMeshy/target/release/geomeshy",
	"build/asset-compare/GeoMeshy/target/debug/geomeshy",
	"build/GeoMeshy/target/release/geomeshy",
	"build/GeoMeshy/target/debug/geomeshy",
}

local USAGE = [[
Usage: lune run scripts/build-asset.luau [source.rhai]

Rebuilds the GLB of a BLOCK EXPRESS asset with GeoMeshy and writes it next to its
Rhai source (same folder, same name, .glb). Preview, report and other formats stay
in build/asset-build/<name>/ (ignored by Git).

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
	print(string.format("Asset built: %s (%d bytes) in %d ms", outputPath, bytes, elapsedMs))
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
	local size = if type(report.size_m) == "table" then report.size_m else {}
	if size.width ~= nil then
		print(string.format("  size=%.2f x %.2f x %.2f (W x H x D studs)", size.width, size.height, size.depth))
	end
	print("  work dir: " .. workDir .. " (preview, report, OBJ, STL, HTML; ignored by Git)")
end

local ok, err = pcall(main, process.args)
if not ok then
	print("ERROR: " .. tostring(err))
	print(USAGE)
	process.exit(1)
end
