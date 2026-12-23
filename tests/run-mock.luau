-- End-to-end test of the Open Cloud CLI against a local fake Open Cloud HTTP server.
-- No connection to Roblox is made. This verifies request formats, polling, log pagination,
-- report writing and safety guards only. Live Roblox behaviour must be checked separately.
--
--   lune run tests/run-mock.luau

local net = require("@lune/net")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Test = require("./framework/Test")
local Cli = require("../scripts/cloud/Cli")

local PORT = 38412
local BASE_URL = string.format("http://127.0.0.1:%d", PORT)
local PLACE_FILE = "build/mock/test-place.rbxl"
local PLACE_BYTES = "MOCK-PLACE-BINARY\0\1\2"

local state = {
	requests = {},
	successPolls = 0,
}

local function header(headers, name)
	local wanted = string.lower(name)
	for key, value in headers or {} do
		if string.lower(key) == wanted then
			return value
		end
	end
	return nil
end

local function json(value, status)
	return {
		status = status or 200,
		headers = { ["content-type"] = "application/json" },
		body = serde.encode("json", value),
	}
end

local function taskPath(placeId, versionId, taskId)
	return string.format(
		"universes/111/places/%s/versions/%s/luau-execution-sessions/session-1/tasks/%s",
		placeId,
		versionId,
		taskId
	)
end

local SUCCESS_TASK = taskPath("222", "7", "task-1")
local FAILING_TASK = taskPath("999", "8", "task-fail")

local function handler(request)
	local method = request.method
	local path = request.path
	local query = request.query or {}

	table.insert(state.requests, {
		method = method,
		path = path,
		query = query,
		headers = request.headers,
		body = request.body,
	})

	if method == "GET" and path == "/cloud/v2/universes/111" then
		return json({ path = "universes/111", displayName = "Mock Test Universe", visibility = "PRIVATE" })
	elseif method == "GET" and path == "/cloud/v2/universes/333" then
		return json({ path = "universes/333", displayName = "Mock Public Universe", visibility = "PUBLIC" })
	elseif
		method == "GET"
		and (path == "/cloud/v2/universes/111/places/222" or path == "/cloud/v2/universes/333/places/444")
	then
		return json({ displayName = "Mock Place", description = "Mock description", serverSize = 10 })
	elseif method == "PATCH" and path == "/cloud/v2/universes/111/places/222" then
		local fields = serde.decode("json", request.body)
		return json({
			displayName = fields.displayName or "Mock Place",
			description = fields.description or "",
			serverSize = fields.serverSize or 10,
		})
	elseif method == "PATCH" and path == "/cloud/v2/universes/111" then
		local fields = serde.decode("json", request.body)
		return json({
			displayName = "Mock Test Universe",
			desktopEnabled = fields.desktopEnabled,
			mobileEnabled = fields.mobileEnabled,
			tabletEnabled = fields.tabletEnabled,
			consoleEnabled = fields.consoleEnabled,
			vrEnabled = fields.vrEnabled,
		})
	elseif
		method == "POST"
		and (path == "/universes/v1/111/places/222/versions" or path == "/universes/v1/111/places/999/versions")
	then
		if header(request.headers, "x-api-key") ~= "mock-api-key" then
			return json({ code = "UNAUTHENTICATED", message = "unknown API key" }, 401)
		end
		local placeId = string.match(path, "/places/(%d+)/versions")
		local version = if placeId == "999" then 8 else 7
		return {
			status = 200,
			headers = { ["content-type"] = "text/plain" },
			body = string.format('{"versionNumber":%d}', version),
		}
	elseif
		method == "POST" and path == "/cloud/v2/universes/111/places/222/versions/7/luau-execution-session-tasks"
	then
		return json({ path = SUCCESS_TASK, state = "QUEUED" })
	elseif
		method == "POST" and path == "/cloud/v2/universes/111/places/999/versions/8/luau-execution-session-tasks"
	then
		return json({ path = FAILING_TASK, state = "QUEUED" })
	elseif method == "GET" and path == "/cloud/v2/" .. SUCCESS_TASK then
		state.successPolls += 1
		if state.successPolls < 2 then
			return json({ path = SUCCESS_TASK, state = "PROCESSING" })
		end
		return json({
			path = SUCCESS_TASK,
			state = "COMPLETE",
			output = {
				results = {
					{ total = 3, passed = 3, failed = 0, suites = { { suite = "MockSuite", passed = 3, failed = 0 } } },
				},
			},
		})
	elseif method == "GET" and path == "/cloud/v2/" .. FAILING_TASK then
		return json({
			path = FAILING_TASK,
			state = "COMPLETE",
			output = {
				results = {
					{
						total = 2,
						passed = 1,
						failed = 1,
						suites = { { suite = "FailingSuite", passed = 1, failed = 1 } },
					},
				},
			},
		})
	elseif method == "GET" and path == "/cloud/v2/" .. SUCCESS_TASK .. "/logs" then
		if query.pageToken == "page-2" then
			return json({ luauExecutionSessionTaskLogs = { { messages = { "[cloud] total: 3 passed, 0 failed" } } } })
		end
		return json({
			luauExecutionSessionTaskLogs = { { messages = { "[cloud] MockSuite: 3 passed, 0 failed" } } },
			nextPageToken = "page-2",
		})
	elseif method == "GET" and path == "/cloud/v2/" .. FAILING_TASK .. "/logs" then
		return json({ luauExecutionSessionTaskLogs = { { messages = { "FAIL mock failing case" } } } })
	end

	return json({ code = "NOT_FOUND", message = "unhandled mock route " .. method .. " " .. path }, 404)
end

local function runCli(args, env)
	local stdout = {}
	local stderr = {}
	local code = Cli.run(args, env, {
		stdout = function(line)
			table.insert(stdout, tostring(line))
		end,
		stderr = function(line)
			table.insert(stderr, tostring(line))
		end,
	})
	return code, table.concat(stdout, "\n"), table.concat(stderr, "\n")
end

local function envFor(universeId, placeId, environmentName)
	return {
		ROBLOX_API_KEY = "mock-api-key",
		ROBLOX_UNIVERSE_ID = universeId,
		ROBLOX_PLACE_ID = placeId,
		ROBLOX_ENVIRONMENT = environmentName or "test",
		ROBLOX_API_BASE_URL = BASE_URL,
	}
end

local function lastRequests(count)
	local result = {}
	for index = #state.requests - count + 1, #state.requests do
		table.insert(result, state.requests[index])
	end
	return result
end

pcall(fs.removeDir, "build/mock")
fs.writeDir("build/mock")
fs.writeFile(PLACE_FILE, PLACE_BYTES)

local server = net.serve(PORT, handler)

local suite = Test.new("MockOpenCloud")
local register = function(t)
	t:test("inspect reads universe and place and stays silent about private visibility", function()
		local code, stdout, stderr = runCli({ "inspect" }, envFor("111", "222"))
		t:equal(code, 0)
		t:isTrue(string.find(stdout, "Mock Test Universe", 1, true) ~= nil)
		t:isTrue(string.find(stdout, "visibility=PRIVATE", 1, true) ~= nil)
		t:isTrue(string.find(stdout, "Mock Place", 1, true) ~= nil)
		t:isNil(string.find(stderr, "test universe visibility is", 1, true))
	end)

	t:test("inspect warns when the test universe is public", function()
		local code, _, stderr = runCli({ "inspect" }, envFor("333", "444"))
		t:equal(code, 0)
		t:isTrue(string.find(stderr, "test universe visibility is PUBLIC", 1, true) ~= nil)
	end)

	t:test("configure sends documented PATCH requests with update masks", function()
		local before = #state.requests
		local code = runCli({
			"configure",
			"--display-name",
			"Renamed Place",
			"--server-size",
			"20",
			"--desktop",
			"true",
			"--mobile",
			"false",
		}, envFor("111", "222"))
		t:equal(code, 0)
		t:equal(#state.requests - before, 2)
		local requests = lastRequests(2)
		local placePatch = requests[1]
		t:equal(placePatch.method, "PATCH")
		t:equal(placePatch.path, "/cloud/v2/universes/111/places/222")
		t:equal(placePatch.query.updateMask, "displayName,serverSize")
		t:deepEqual(serde.decode("json", placePatch.body), { displayName = "Renamed Place", serverSize = 20 })
		local universePatch = requests[2]
		t:equal(universePatch.method, "PATCH")
		t:equal(universePatch.path, "/cloud/v2/universes/111")
		t:equal(universePatch.query.updateMask, "desktopEnabled,mobileEnabled")
		t:deepEqual(serde.decode("json", universePatch.body), { desktopEnabled = true, mobileEnabled = false })
		t:equal(header(placePatch.headers, "x-api-key"), "mock-api-key")
	end)

	t:test("publish --mode saved uploads raw bytes and does not publish", function()
		local before = #state.requests
		local code, stdout = runCli({ "publish", "--file", PLACE_FILE }, envFor("111", "222"))
		t:equal(code, 0)
		t:isTrue(string.find(stdout, "Saved place 222", 1, true) ~= nil)
		t:isTrue(string.find(stdout, "version 7", 1, true) ~= nil)
		t:equal(#state.requests - before, 1)
		local request = state.requests[#state.requests]
		t:equal(request.method, "POST")
		t:equal(request.path, "/universes/v1/111/places/222/versions")
		t:equal(request.query.versionType, "Saved")
		t:equal(header(request.headers, "content-type"), "application/octet-stream")
		t:equal(header(request.headers, "x-api-key"), "mock-api-key")
		t:equal(request.body, PLACE_BYTES)
	end)

	t:test("publish --mode published refuses to run without confirmation", function()
		local before = #state.requests
		local code, _, stderr = runCli({ "publish", "--file", PLACE_FILE, "--mode", "published" }, envFor("111", "222"))
		t:equal(code, 1)
		t:isTrue(string.find(stderr, "PUBLISH-TEST", 1, true) ~= nil)
		t:equal(#state.requests, before)
	end)

	t:test("publish rejects a wrong API key with a clear HTTP error", function()
		local env = envFor("111", "222")
		env.ROBLOX_API_KEY = "totally-wrong-key"
		local code, _, stderr = runCli({ "publish", "--file", PLACE_FILE }, env)
		t:equal(code, 1)
		t:isTrue(string.find(stderr, "HTTP 401", 1, true) ~= nil)
		t:isTrue(string.find(stderr, "UNAUTHENTICATED", 1, true) ~= nil)
		t:isNil(string.find(stderr, "totally-wrong-key", 1, true))
	end)

	t:test("run-tests publishes the test place, polls, paginates logs and writes reports", function()
		local before = #state.requests
		local reportDir = "build/mock/reports"
		local code, stdout, stderr = runCli({
			"run-tests",
			"--file",
			PLACE_FILE,
			"--confirm",
			"PUBLISH-TEST",
			"--timeout",
			"120s",
			"--poll-interval",
			"0",
			"--report-dir",
			reportDir,
		}, envFor("111", "222"))
		t:equal(code, 0, stderr)
		t:isTrue(string.find(stdout, "Test place version: 7", 1, true) ~= nil)
		t:isTrue(string.find(stdout, "[cloud] MockSuite: 3 passed, 0 failed", 1, true) ~= nil)
		t:isTrue(string.find(stdout, "[cloud] total: 3 passed, 0 failed", 1, true) ~= nil)
		t:isTrue(string.find(stdout, "Cloud tests passed: 3 passed, 0 failed (1 suites)", 1, true) ~= nil)

		-- publish + create task + 2 polls + 2 log pages = 6 requests
		t:equal(#state.requests - before, 6)
		local requests = lastRequests(6)
		t:equal(requests[1].query.versionType, "Published")
		local createTask = requests[2]
		t:equal(createTask.method, "POST")
		t:equal(createTask.path, "/cloud/v2/universes/111/places/222/versions/7/luau-execution-session-tasks")
		local createBody = serde.decode("json", createTask.body)
		t:equal(createBody.timeout, "120s")
		t:isTrue(string.find(createBody.script, "CloudTests", 1, true) ~= nil)
		t:isTrue(string.find(createBody.script, 'WaitForChild("Run")', 1, true) ~= nil)
		t:equal(requests[3].path, "/cloud/v2/" .. SUCCESS_TASK)
		t:equal(requests[4].path, "/cloud/v2/" .. SUCCESS_TASK)
		t:equal(requests[5].path, "/cloud/v2/" .. SUCCESS_TASK .. "/logs")
		t:isNil(requests[5].query.pageToken)
		t:equal(requests[6].path, "/cloud/v2/" .. SUCCESS_TASK .. "/logs")
		t:equal(requests[6].query.pageToken, "page-2")

		t:isTrue(fs.isFile(reportDir .. "/cloud-tests.log"))
		t:isTrue(fs.isFile(reportDir .. "/cloud-test-report.json"))
		local report = serde.decode("json", fs.readFile(reportDir .. "/cloud-test-report.json"))
		t:equal(report.environment, "test")
		t:equal(report.universeId, 111)
		t:equal(report.placeId, 222)
		t:equal(report.placeVersion, 7)
		t:equal(report.state, "COMPLETE")
		t:equal(report.summary.passed, 3)
		t:equal(report.summary.failed, 0)
		t:deepEqual(report.logs, { "[cloud] MockSuite: 3 passed, 0 failed", "[cloud] total: 3 passed, 0 failed" })
		local logFile = fs.readFile(reportDir .. "/cloud-tests.log")
		t:isTrue(string.find(logFile, "[cloud] total: 3 passed, 0 failed", 1, true) ~= nil)
	end)

	t:test("run-tests exits non-zero when cloud tests report failures and keeps the report", function()
		local reportDir = "build/mock/reports-fail"
		local code, stdout, stderr = runCli({
			"run-tests",
			"--file",
			PLACE_FILE,
			"--confirm",
			"PUBLISH-TEST",
			"--poll-interval",
			"0",
			"--report-dir",
			reportDir,
		}, envFor("111", "999"))
		t:equal(code, 1)
		t:isTrue(string.find(stdout, "FAIL mock failing case", 1, true) ~= nil)
		t:isTrue(string.find(stderr, "Cloud tests failed: 1 passed, 1 failed", 1, true) ~= nil)
		local report = serde.decode("json", fs.readFile(reportDir .. "/cloud-test-report.json"))
		t:equal(report.placeId, 999)
		t:equal(report.placeVersion, 8)
		t:equal(report.summary.failed, 1)
		t:isTrue(string.find(fs.readFile(reportDir .. "/cloud-tests.log"), "FAIL mock failing case", 1, true) ~= nil)
	end)

	t:test("run-tests refuses the production environment without sending requests", function()
		local before = #state.requests
		local code, _, stderr = runCli({
			"run-tests",
			"--file",
			PLACE_FILE,
			"--confirm",
			"PUBLISH-TEST",
			"--poll-interval",
			"0",
		}, envFor("111", "222", "production"))
		t:equal(code, 1)
		t:isTrue(string.find(stderr, "only targets the 'test' environment", 1, true) ~= nil)
		t:equal(#state.requests, before)
	end)
end

register(suite)
local result = suite:run()
server:stop()

print("\n== MockOpenCloud (local fake Open Cloud server) ==")
for _, case in result.cases do
	if case.passed then
		print("  PASS  " .. case.name)
	else
		print("  FAIL  " .. case.name)
		print("        " .. string.gsub(tostring(case.message), "\n", "\n        "))
	end
end
print(string.format("\nMock tests: %d passed, %d failed", result.passed, result.failed))
process.exit(if result.failed > 0 then 1 else 0)
