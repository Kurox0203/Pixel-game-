-- Open Cloud client used by scripts/cloud. Every endpoint below is documented in the official
-- Roblox Open Cloud OpenAPI specification (see docs/OPEN_CLOUD.md for URLs and scopes).
--
-- The HTTP transport and sleep function are injectable for unit tests.

local serde = require("@lune/serde")
local net = require("@lune/net")
local task = require("@lune/task")
local Http = require("./Http")

local OpenCloud = {}
OpenCloud.__index = OpenCloud

OpenCloud.DEFAULT_BASE_URL = "https://apis.roblox.com"

-- Documented request size limit of the direct place publishing endpoint (10 MiB).
OpenCloud.MAX_PLACE_FILE_BYTES = 10485760

local TERMINAL_STATES = {
	COMPLETE = true,
	FAILED = true,
	CANCELLED = true,
}

local function describeBody(body)
	local text = tostring(body or "")
	if #text > 500 then
		text = string.sub(text, 1, 500) .. "...(truncated)"
	end
	return text
end

local function maskFromFields(fields)
	local keys = {}
	for key in fields do
		table.insert(keys, key)
	end
	table.sort(keys)
	return table.concat(keys, ",")
end

local function normalizeTaskPath(taskPath)
	assert(type(taskPath) == "string" and taskPath ~= "", "Luau task path is required")
	if string.sub(taskPath, 1, 1) == "/" or string.find(taskPath, "://", 1, true) ~= nil then
		error("Unexpected Luau task path: " .. tostring(taskPath), 0)
	end
	return taskPath
end

function OpenCloud.new(config)
	assert(type(config) == "table", "OpenCloud.new expects a config table")
	assert(type(config.apiKey) == "string" and config.apiKey ~= "", "OpenCloud: apiKey is required")
	local baseUrl = config.baseUrl or OpenCloud.DEFAULT_BASE_URL
	baseUrl = string.gsub(baseUrl, "/+$", "")
	return setmetatable({
		_apiKey = config.apiKey,
		_baseUrl = baseUrl,
		_transport = config.transport or Http.request,
		_sleep = config.sleep or task.wait,
	}, OpenCloud)
end

-- Parses durations such as "180s" (the format used by the Luau Execution API).
function OpenCloud.parseDurationSeconds(duration)
	if type(duration) == "number" then
		assert(duration >= 0, "Timeout must be >= 0")
		return duration
	end
	local value = nil
	if type(duration) == "string" then
		value = tonumber(string.match(duration, "^%s*(%d+%.?%d*)%s*s%s*$"))
	end
	assert(value ~= nil, "Invalid timeout duration (expected e.g. '180s'): " .. tostring(duration))
	return value
end

function OpenCloud:_request(method, path, options)
	options = options or {}
	local headers = {
		["x-api-key"] = self._apiKey,
	}
	if options.body ~= nil and options.contentType ~= nil then
		headers["content-type"] = options.contentType
	end
	if options.accept ~= nil then
		headers["accept"] = options.accept
	end
	local response = self._transport({
		url = self._baseUrl .. path,
		method = method,
		headers = headers,
		body = options.body,
	})
	if response == nil then
		return { ok = false, status = 0, body = "transport returned no response" }
	end
	local status = tonumber(response.status) or 0
	return {
		ok = response.ok == true and status >= 200 and status < 300,
		status = status,
		body = tostring(response.body or ""),
	}
end

local function fail(action, response)
	error(string.format("Open Cloud %s failed (HTTP %d): %s", action, response.status, describeBody(response.body)), 0)
end

function OpenCloud:_expectJson(action, method, path, options)
	local response = self:_request(method, path, options)
	if not response.ok then
		fail(action, response)
	end
	local ok, decoded = pcall(serde.decode, "json", response.body)
	if not ok or type(decoded) ~= "table" then
		error(
			string.format(
				"Open Cloud %s returned an invalid JSON response (HTTP %d): %s",
				action,
				response.status,
				describeBody(response.body)
			),
			0
		)
	end
	return decoded, response
end

function OpenCloud:getUniverse(universeId)
	return self:_expectJson("get universe", "GET", string.format("/cloud/v2/universes/%s", tostring(universeId)))
end

function OpenCloud:getPlace(universeId, placeId)
	return self:_expectJson(
		"get place",
		"GET",
		string.format("/cloud/v2/universes/%s/places/%s", tostring(universeId), tostring(placeId))
	)
end

-- Creates an unpublished experience owned by the API key's user (or a group with groupId).
-- Documented as EXPERIMENTAL in the official OpenAPI specification.
function OpenCloud:createExperience(options)
	options = options or {}
	local query = ""
	if options.groupId ~= nil then
		query = "?groupId=" .. tostring(options.groupId)
	end
	local body = serde.encode("json", {
		templatePlaceId = options.templatePlaceId or 0,
		isPublish = false,
	})
	local result = self:_expectJson("create experience", "POST", "/universes/v1/universes/create" .. query, {
		body = body,
		contentType = "application/json",
	})
	if result.universeId == nil or result.rootPlaceId == nil then
		error("Open Cloud create experience returned no universeId/rootPlaceId", 0)
	end
	return result
end

function OpenCloud:patchPlace(universeId, placeId, fields)
	assert(type(fields) == "table" and next(fields) ~= nil, "patchPlace: fields must be a non-empty table")
	local path = string.format(
		"/cloud/v2/universes/%s/places/%s?updateMask=%s",
		tostring(universeId),
		tostring(placeId),
		maskFromFields(fields)
	)
	return self:_expectJson("update place", "PATCH", path, {
		body = serde.encode("json", fields),
		contentType = "application/json",
	})
end

function OpenCloud:patchUniverse(universeId, fields)
	assert(type(fields) == "table" and next(fields) ~= nil, "patchUniverse: fields must be a non-empty table")
	local path = string.format("/cloud/v2/universes/%s?updateMask=%s", tostring(universeId), maskFromFields(fields))
	return self:_expectJson("update universe", "PATCH", path, {
		body = serde.encode("json", fields),
		contentType = "application/json",
	})
end

-- Uploads a place file. versionType = "Saved" saves without publishing; "Published" publishes.
function OpenCloud:publishPlace(universeId, placeId, contents, options)
	options = options or {}
	local versionType = options.versionType or "Saved"
	assert(
		versionType == "Published" or versionType == "Saved",
		"publishPlace: versionType must be 'Published' or 'Saved'"
	)
	assert(type(contents) == "string" and #contents > 0, "publishPlace: place file is missing or empty")
	if #contents > OpenCloud.MAX_PLACE_FILE_BYTES then
		error(
			string.format(
				"publishPlace: place file is %d bytes, above the documented %d-byte limit of the publish endpoint",
				#contents,
				OpenCloud.MAX_PLACE_FILE_BYTES
			),
			0
		)
	end
	local contentType = "application/octet-stream"
	if options.fileName ~= nil then
		local extension = string.lower(string.match(options.fileName, "%.([%w]+)$") or "")
		if extension == "rbxlx" then
			contentType = "application/xml"
		elseif extension ~= "rbxl" then
			error("publishPlace: expected a .rbxl or .rbxlx file, got " .. tostring(options.fileName), 0)
		end
	end
	local path = string.format(
		"/universes/v1/%s/places/%s/versions?versionType=%s",
		tostring(universeId),
		tostring(placeId),
		versionType
	)
	local response = self:_request("POST", path, { body = contents, contentType = contentType })
	if not response.ok then
		fail("publish place", response)
	end

	-- The reference documentation shows a JSON body ({"versionNumber": N}) while the v1 OpenAPI
	-- declares a text/plain response. Accept both forms.
	local versionNumber = nil
	local decoded, parsed = pcall(serde.decode, "json", response.body)
	if parsed and type(decoded) == "table" and decoded.versionNumber ~= nil then
		versionNumber = tonumber(decoded.versionNumber)
	else
		versionNumber = tonumber(string.match(response.body, "%d+") or "")
	end
	if versionNumber == nil then
		error(
			string.format(
				"Open Cloud publish place returned an unexpected response (HTTP %d): %s",
				response.status,
				describeBody(response.body)
			),
			0
		)
	end
	return {
		versionNumber = versionNumber,
		versionType = versionType,
		rawBody = response.body,
	}
end

function OpenCloud:createLuauTask(universeId, placeId, versionId, script, timeout)
	assert(type(script) == "string" and script ~= "", "createLuauTask: script is required")
	local path = string.format(
		"/cloud/v2/universes/%s/places/%s/versions/%s/luau-execution-session-tasks",
		tostring(universeId),
		tostring(placeId),
		tostring(versionId)
	)
	local taskResource = self:_expectJson("create Luau execution task", "POST", path, {
		body = serde.encode("json", {
			script = script,
			timeout = timeout or "180s",
		}),
		contentType = "application/json",
	})
	if type(taskResource.path) ~= "string" or taskResource.path == "" then
		error("Open Cloud create Luau execution task returned no task path", 0)
	end
	return taskResource
end

function OpenCloud:getLuauTask(taskPath)
	taskPath = normalizeTaskPath(taskPath)
	return self:_expectJson("get Luau execution task", "GET", "/cloud/v2/" .. taskPath)
end

function OpenCloud:getLuauLogs(taskPath, pageToken)
	taskPath = normalizeTaskPath(taskPath)
	local query = ""
	if pageToken ~= nil and pageToken ~= "" then
		query = "?pageToken=" .. net.urlEncode(pageToken)
	end
	return self:_expectJson("get Luau execution task logs", "GET", "/cloud/v2/" .. taskPath .. "/logs" .. query)
end

-- Creates a task, polls it until it reaches a terminal state, collects all log pages and returns
-- the decoded first result (return value of the executed script).
function OpenCloud:runLuauTask(options)
	assert(type(options) == "table", "runLuauTask expects an options table")
	local timeout = options.timeout or "180s"
	local timeoutSeconds = OpenCloud.parseDurationSeconds(timeout)
	local pollInterval = options.pollInterval or 2
	assert(type(pollInterval) == "number" and pollInterval >= 0, "runLuauTask: pollInterval must be >= 0")

	local created = self:createLuauTask(options.universeId, options.placeId, options.versionId, options.script, timeout)
	local taskPath = created.path
	local current = created
	local state = current.state
	local maxWaitSeconds = options.maxWaitSeconds or (timeoutSeconds + 60)
	local maxPolls = math.max(1, math.ceil(maxWaitSeconds / math.max(pollInterval, 0.001)) + 1)
	local polls = 0

	while not TERMINAL_STATES[state or ""] do
		if polls >= maxPolls then
			error(
				string.format(
					"Timed out waiting for Luau execution task %s (last state: %s). The task may still run on Roblox.",
					taskPath,
					tostring(state)
				),
				0
			)
		end
		polls += 1
		if pollInterval > 0 then
			self._sleep(pollInterval)
		end
		current = self:getLuauTask(taskPath)
		state = current.state
		if type(state) ~= "string" then
			error("Open Cloud get Luau execution task returned no state for " .. taskPath, 0)
		end
	end

	local messages = {}
	local pageToken = nil
	local pages = 0
	repeat
		pages += 1
		local page = self:getLuauLogs(taskPath, pageToken)
		local chunks = page.luauExecutionSessionTaskLogs
		if type(chunks) == "table" then
			for _, chunk in chunks do
				if type(chunk) == "table" and type(chunk.messages) == "table" then
					for _, message in chunk.messages do
						table.insert(messages, tostring(message))
					end
				end
			end
		end
		pageToken = if type(page.nextPageToken) == "string" and page.nextPageToken ~= ""
			then page.nextPageToken
			else nil
	until pageToken == nil or pages >= 50

	local results = nil
	if type(current.output) == "table" and type(current.output.results) == "table" then
		results = current.output.results
	end

	return {
		path = taskPath,
		state = state,
		error = current.error,
		output = current.output,
		results = results,
		result = if results ~= nil then results[1] else nil,
		logs = messages,
		polls = polls,
	}
end

return OpenCloud
