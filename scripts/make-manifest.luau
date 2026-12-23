-- Builds build/manifest.json and build/SHA256SUMS for the given files.
--   lune run scripts/make-manifest.luau --commit <sha> [--version <x.y.z>] --output-dir build build/place.rbxl build/test-place.rbxl

local process = require("@lune/process")
local Files = require("./lib/Files")
local Manifest = require("./lib/Manifest")

local function parse(args)
	local options = {
		files = {},
		outputDir = "build",
	}
	local index = 1
	while index <= #args do
		local token = args[index]
		if token == "--commit" or token == "--version" or token == "--output-dir" then
			local value = args[index + 1]
			if value == nil then
				error("Missing value for " .. token, 0)
			end
			if token == "--commit" then
				options.commit = value
			elseif token == "--version" then
				options.version = value
			else
				options.outputDir = value
			end
			index += 2
		elseif string.sub(token, 1, 2) == "--" then
			error("Unknown option: " .. token, 0)
		else
			table.insert(options.files, token)
			index += 1
		end
	end
	return options
end

local function main(args)
	local options = parse(args)
	if #options.files == 0 then
		error("No input files given", 0)
	end
	if options.commit == nil or options.commit == "" then
		error("--commit <sha> is required", 0)
	end
	local version = options.version or string.gsub(Files.readText("VERSION"), "%s+", "")

	local entries = {}
	for _, path in options.files do
		local contents = Files.readBytes(path)
		table.insert(entries, {
			name = Files.basename(path),
			bytes = #contents,
			sha256 = Files.sha256(contents),
		})
	end

	local manifest = Manifest.build(entries, {
		version = version,
		commit = options.commit,
		builtAt = Files.isoNow(),
	})
	Files.writeText(options.outputDir .. "/manifest.json", Manifest.encode(manifest))
	Files.writeText(options.outputDir .. "/SHA256SUMS", Manifest.sha256Sums(entries))

	print(
		string.format(
			"Manifest written to %s/manifest.json (%d files, version %s)",
			options.outputDir,
			#entries,
			version
		)
	)
	for _, entry in entries do
		print(string.format("  %s  %s (%d bytes)", string.sub(entry.sha256, 1, 12) .. "...", entry.name, entry.bytes))
	end
end

local ok, err = pcall(main, process.args)
if not ok then
	print("ERROR: " .. tostring(err))
	process.exit(1)
end
