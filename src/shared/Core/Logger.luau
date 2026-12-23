--!strict
-- Structured logger with pluggable sinks.
-- Pure Luau: no Roblox APIs, so it is testable under Lune.

export type LogLevel = "DEBUG" | "INFO" | "WARN" | "ERROR"

export type LogEntry = {
	level: LogLevel,
	scope: string,
	message: string,
	fields: { [string]: any }?,
}

export type Sink = (entry: LogEntry) -> ()

export type LoggerOptions = {
	sink: Sink?,
	minLevel: LogLevel?,
}

export type Logger = {
	scope: string,
	debug: (message: string, fields: { [string]: any }?) -> (),
	info: (message: string, fields: { [string]: any }?) -> (),
	warn: (message: string, fields: { [string]: any }?) -> (),
	error: (message: string, fields: { [string]: any }?) -> (),
	child: (scope: string) -> Logger,
}

local LEVEL_ORDER: { [LogLevel]: number } = {
	DEBUG = 10,
	INFO = 20,
	WARN = 30,
	ERROR = 40,
}

local MAX_DEPTH = 3
local MAX_ENTRIES = 12

local Logger = {}

local formatValue: (value: any, seen: { [any]: boolean? }?, depth: number?) -> string

local function formatKey(key: any, depth: number): string
	if type(key) == "string" and string.match(key, "^[%a_][%w_]*$") ~= nil then
		return key
	end
	return formatValue(key, nil, depth)
end

formatValue = function(value: any, seen: { [any]: boolean? }?, depth: number?): string
	local kind = type(value)
	if kind == "string" then
		return string.format("%q", value)
	elseif kind == "number" or kind == "boolean" or kind == "nil" then
		return tostring(value)
	elseif kind == "table" then
		local currentDepth = depth or 0
		if currentDepth >= MAX_DEPTH then
			return "{...}"
		end
		local visited: { [any]: boolean? } = seen or {}
		if visited[value] then
			return "<cycle>"
		end
		visited[value] = true
		local keys: { any } = {}
		for key in value :: { [any]: any } do
			table.insert(keys, key)
		end
		table.sort(keys, function(left: any, right: any): boolean
			return formatKey(left, currentDepth + 1) < formatKey(right, currentDepth + 1)
		end)
		local parts: { string } = {}
		for index, key in keys do
			if index > MAX_ENTRIES then
				table.insert(parts, "...")
				break
			end
			local item = (value :: { [any]: any })[key]
			table.insert(parts, formatKey(key, currentDepth + 1) .. "=" .. formatValue(item, visited, currentDepth + 1))
		end
		visited[value] = nil
		return "{" .. table.concat(parts, ", ") .. "}"
	end
	return "<" .. kind .. ">"
end

local function formatFields(fields: { [string]: any }): string
	local keys: { string } = {}
	for key in fields do
		table.insert(keys, key)
	end
	table.sort(keys)
	local parts: { string } = {}
	for _, key in keys do
		table.insert(parts, key .. "=" .. formatValue(fields[key], nil, 0))
	end
	return table.concat(parts, " ")
end

local function defaultSink(entry: LogEntry)
	local line = string.format("[%s] %s: %s", entry.level, entry.scope, entry.message)
	if entry.fields ~= nil then
		local rendered = formatFields(entry.fields)
		if rendered ~= "" then
			line ..= " " .. rendered
		end
	end
	print(line)
end

function Logger.formatEntry(entry: LogEntry): string
	return string.format("[%s] %s: %s", entry.level, entry.scope, entry.message)
end

function Logger.formatFields(fields: { [string]: any }): string
	return formatFields(fields)
end

local function createLogger(scope: string, minLevel: LogLevel, sink: Sink): Logger
	local function log(level: LogLevel, message: string, fields: { [string]: any }?)
		if LEVEL_ORDER[level] < LEVEL_ORDER[minLevel] then
			return
		end
		sink({
			level = level,
			scope = scope,
			message = message,
			fields = fields,
		})
	end

	return {
		scope = scope,
		debug = function(message: string, fields: { [string]: any }?)
			log("DEBUG", message, fields)
		end,
		info = function(message: string, fields: { [string]: any }?)
			log("INFO", message, fields)
		end,
		warn = function(message: string, fields: { [string]: any }?)
			log("WARN", message, fields)
		end,
		error = function(message: string, fields: { [string]: any }?)
			log("ERROR", message, fields)
		end,
		child = function(childScope: string): Logger
			local fullScope = if scope == "" then childScope else scope .. "." .. childScope
			return createLogger(fullScope, minLevel, sink)
		end,
	}
end

function Logger.new(scope: string?, options: LoggerOptions?): Logger
	local opts: LoggerOptions = options or {}
	return createLogger(scope or "", opts.minLevel or "INFO", opts.sink or defaultSink)
end

return Logger
