-- File and hashing helpers built on Lune standard libraries.

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local datetime = require("@lune/datetime")

local Files = {}

function Files.exists(path)
	return fs.isFile(path) or fs.isDir(path)
end

function Files.readText(path)
	assert(fs.isFile(path), "File not found: " .. tostring(path))
	return fs.readFile(path)
end

function Files.readBytes(path)
	assert(fs.isFile(path), "File not found: " .. tostring(path))
	return fs.readFile(path)
end

function Files.ensureDir(dir)
	if dir == nil or dir == "" or dir == "." or fs.isDir(dir) then
		return
	end
	local current = ""
	for part in string.gmatch(dir, "[^/]+") do
		current = if current == "" then part else current .. "/" .. part
		if not fs.isDir(current) then
			fs.writeDir(current)
		end
	end
end

function Files.ensureParentDir(path)
	local parent = string.match(path, "^(.*)/[^/]+$")
	if parent ~= nil and parent ~= "" then
		Files.ensureDir(parent)
	end
end

function Files.writeText(path, contents)
	Files.ensureParentDir(path)
	fs.writeFile(path, contents)
end

function Files.sha256(contents)
	return serde.hash("sha256", contents)
end

function Files.basename(path)
	return string.match(path, "([^/]+)$") or path
end

function Files.isoNow()
	return datetime.now():toIsoDate()
end

return Files
