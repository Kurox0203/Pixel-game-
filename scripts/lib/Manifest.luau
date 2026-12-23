-- Build manifest and SHA-256 checksum helpers.

local serde = require("@lune/serde")

local Manifest = {}

function Manifest.build(entries, options)
	options = options or {}
	return {
		name = options.name or "roblox-cloud-infra",
		version = options.version,
		commit = options.commit,
		builtAt = options.builtAt,
		files = entries,
	}
end

function Manifest.encode(manifest)
	return serde.encode("json", manifest) .. "\n"
end

function Manifest.sha256Sums(entries)
	local lines = {}
	for _, entry in entries do
		table.insert(lines, string.format("%s  %s", entry.sha256, entry.name))
	end
	return table.concat(lines, "\n") .. "\n"
end

return Manifest
