-- Loads the real src/ modules into a FakeRoblox host with a Rojo-like instance tree.
-- Each module runs with its own `script`, `require`, `game`, `workspace` and engine globals.

local fs = require("@lune/fs")
local luau = require("@lune/luau")

local ModuleLoader = {}
ModuleLoader.__index = ModuleLoader

local INIT_FILES = { "init.luau", "init.server.luau", "init.client.luau" }

local function findInitFile(directory)
	for _, name in INIT_FILES do
		if fs.isFile(directory .. "/" .. name) then
			return name
		end
	end
	return nil
end

local function classForInitFile(fileName)
	if fileName == "init.server.luau" then
		return "Script"
	elseif fileName == "init.client.luau" then
		return "LocalScript"
	end
	return "ModuleScript"
end

function ModuleLoader.new(host)
	return setmetatable({
		host = host,
		sources = {},
		cache = {},
	}, ModuleLoader)
end

function ModuleLoader:mount(parentInstance, directory, name)
	local initFile = findInitFile(directory)
	local instance
	if initFile ~= nil then
		instance = self.host:newInstance(classForInitFile(initFile))
		instance.Name = name
		instance.Parent = parentInstance
		self.sources[instance] = directory .. "/" .. initFile
	else
		instance = self.host:newInstance("Folder")
		instance.Name = name
		instance.Parent = parentInstance
	end

	local entries = fs.readDir(directory)
	table.sort(entries)
	for _, entry in entries do
		local path = directory .. "/" .. entry
		if fs.isDir(path) then
			self:mount(instance, path, entry)
		elseif entry ~= initFile and string.sub(entry, -5) == ".luau" then
			local child = self.host:newInstance("ModuleScript")
			child.Name = string.sub(entry, 1, #entry - 5)
			child.Parent = instance
			self.sources[child] = path
		end
	end
	return instance
end

function ModuleLoader:require(target)
	local path = self.sources[target]
	if path == nil then
		error("headless loader: unknown module " .. tostring(target and target.Name), 2)
	end
	local cached = self.cache[path]
	if cached ~= nil then
		return cached
	end
	local source = fs.readFile(path)
	local environment = self.host:moduleEnvironment(target, self)
	local chunk = luau.load(source, {
		debugName = path,
		environment = environment,
	})
	local result = chunk()
	self.cache[path] = result
	return result
end

return ModuleLoader
