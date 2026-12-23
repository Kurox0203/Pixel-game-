local serde = require("@lune/serde")
local OpenCloud = require("../../scripts/lib/OpenCloud")

local BASE_URL = "https://mock.invalid"

local function jsonBody(value)
	return { ok = true, status = 200, body = serde.encode("json", value) }
end

local function makeClient(responses)
	local requests = {}
	local sleeps = {}
	local transport = function(request)
		table.insert(requests, request)
		local nextResponse = table.remove(responses, 1)
		if nextResponse == nil then
			error("Unexpected request: " .. tostring(request.method) .. " " .. tostring(request.url))
		end
		if type(nextResponse) == "function" then
			return nextResponse(request)
		end
		return nextResponse
	end
	local client = OpenCloud.new({
		apiKey = "unit-test-key",
		baseUrl = BASE_URL .. "/",
		transport = transport,
		sleep = function(seconds)
			table.insert(sleeps, seconds)
		end,
	})
	return client, requests, sleeps
end

local function taskPath()
	return "universes/1/places/2/versions/3/luau-execution-sessions/session-1/tasks/task-1"
end

return function(t)
	t:test("publishPlace sends a documented Published request and parses the version", function()
		local client, requests = makeClient({ jsonBody({ versionNumber = 7 }) })
		local result = client:publishPlace("111", "222", "\0binary\255", {
			versionType = "Published",
			fileName = "build/place.rbxl",
		})
		t:equal(result.versionNumber, 7)
		t:equal(result.versionType, "Published")
		t:equal(#requests, 1)
		local request = requests[1]
		t:equal(request.method, "POST")
		t:equal(request.url, BASE_URL .. "/universes/v1/111/places/222/versions?versionType=Published")
		t:equal(request.headers["x-api-key"], "unit-test-key")
		t:equal(request.headers["content-type"], "application/octet-stream")
		t:equal(request.body, "\0binary\255")
	end)

	t:test("publishPlace supports Saved, rbxlx and text responses", function()
		local client, requests = makeClient({ { ok = true, status = 200, body = "12\n" } })
		local result = client:publishPlace("1", "2", "<roblox/>", {
			versionType = "Saved",
			fileName = "test-place.rbxlx",
		})
		t:equal(result.versionNumber, 12)
		t:equal(requests[1].url, BASE_URL .. "/universes/v1/1/places/2/versions?versionType=Saved")
		t:equal(requests[1].headers["content-type"], "application/xml")
	end)

	t:test("publishPlace defaults to Saved", function()
		local client, requests = makeClient({ jsonBody({ versionNumber = 3 }) })
		client:publishPlace("1", "2", "data", { fileName = "place.rbxl" })
		t:isTrue(string.find(requests[1].url, "versionType=Saved", 1, true) ~= nil)
	end)

	t:test("publishPlace reports HTTP errors without leaking the API key", function()
		local client = makeClient({
			{ ok = false, status = 403, body = '{"code":"UNAUTHORIZED","message":"Invalid API key"}' },
		})
		local ok, message = pcall(function()
			client:publishPlace("1", "2", "data", { versionType = "Saved", fileName = "place.rbxl" })
		end)
		t:isFalse(ok)
		t:isTrue(string.find(tostring(message), "HTTP 403", 1, true) ~= nil)
		t:isTrue(string.find(tostring(message), "UNAUTHORIZED", 1, true) ~= nil)
		t:isNil(string.find(tostring(message), "unit-test-key", 1, true))
	end)

	t:test("publishPlace validates input locally", function()
		local client = makeClient({})
		t:throws(function()
			client:publishPlace("1", "2", "", { versionType = "Saved", fileName = "place.rbxl" })
		end, "missing or empty")
		t:throws(function()
			client:publishPlace("1", "2", "data", { versionType = "Saved", fileName = "notes.txt" })
		end, "expected a %.rbxl or %.rbxlx file")
		t:throws(function()
			local huge = string.rep("a", OpenCloud.MAX_PLACE_FILE_BYTES + 1)
			client:publishPlace("1", "2", huge, { versionType = "Saved", fileName = "place.rbxl" })
		end, "above the documented")
		t:throws(function()
			client:publishPlace("1", "2", "data", { versionType = "Other", fileName = "place.rbxl" })
		end, "versionType must be")
	end)

	t:test("publishPlace rejects an unexpected response body", function()
		local client = makeClient({ { ok = true, status = 200, body = "not-a-version" } })
		t:throws(function()
			client:publishPlace("1", "2", "data", { versionType = "Saved", fileName = "place.rbxl" })
		end, "unexpected response")
	end)

	t:test("createExperience sends the documented request shape", function()
		local client, requests = makeClient({ jsonBody({ universeId = 9001, rootPlaceId = 9002 }) })
		local result = client:createExperience({ groupId = 555 })
		t:equal(result.universeId, 9001)
		t:equal(result.rootPlaceId, 9002)
		local request = requests[1]
		t:equal(request.method, "POST")
		t:equal(request.url, BASE_URL .. "/universes/v1/universes/create?groupId=555")
		t:equal(request.headers["content-type"], "application/json")
		t:deepEqual(serde.decode("json", request.body), { templatePlaceId = 0, isPublish = false })
	end)

	t:test("createExperience fails when IDs are missing from the response", function()
		local client = makeClient({ jsonBody({ universeId = 1 }) })
		t:throws(function()
			client:createExperience()
		end, "no universeId/rootPlaceId")
	end)

	t:test("patchPlace and patchUniverse build update masks and JSON bodies", function()
		local client, requests = makeClient({
			jsonBody({ displayName = "Test", description = "Desc" }),
			jsonBody({ desktopEnabled = true, mobileEnabled = false }),
		})
		client:patchPlace("1", "2", { displayName = "Test", description = "Desc" })
		client:patchUniverse("1", { mobileEnabled = false, desktopEnabled = true })

		t:equal(requests[1].method, "PATCH")
		t:equal(requests[1].url, BASE_URL .. "/cloud/v2/universes/1/places/2?updateMask=description,displayName")
		t:deepEqual(serde.decode("json", requests[1].body), { displayName = "Test", description = "Desc" })
		t:equal(requests[1].headers["content-type"], "application/json")

		t:equal(requests[2].method, "PATCH")
		t:equal(requests[2].url, BASE_URL .. "/cloud/v2/universes/1?updateMask=desktopEnabled,mobileEnabled")
		t:deepEqual(serde.decode("json", requests[2].body), { desktopEnabled = true, mobileEnabled = false })
	end)

	t:test("getUniverse and getPlace use the documented paths", function()
		local client, requests = makeClient({
			jsonBody({ displayName = "Universe" }),
			jsonBody({ displayName = "Place" }),
		})
		client:getUniverse("10")
		client:getPlace("10", "20")
		t:equal(requests[1].method, "GET")
		t:equal(requests[1].url, BASE_URL .. "/cloud/v2/universes/10")
		t:equal(requests[2].url, BASE_URL .. "/cloud/v2/universes/10/places/20")
		t:isNil(requests[1].body)
	end)

	t:test("runLuauTask polls, collects paginated logs and decodes the result", function()
		local client, requests, sleeps = makeClient({
			jsonBody({ path = taskPath(), state = "QUEUED" }),
			jsonBody({ path = taskPath(), state = "PROCESSING" }),
			jsonBody({
				path = taskPath(),
				state = "COMPLETE",
				output = {
					results = {
						{
							total = 3,
							passed = 3,
							failed = 0,
							suites = { { suite = "MockSuite", passed = 3, failed = 0 } },
						},
					},
				},
			}),
			jsonBody({
				luauExecutionSessionTaskLogs = { { messages = { "line 1", "line 2" } } },
				nextPageToken = "next-page",
			}),
			jsonBody({
				luauExecutionSessionTaskLogs = { { messages = { "line 3" } } },
			}),
		})
		local result = client:runLuauTask({
			universeId = "1",
			placeId = "2",
			versionId = "3",
			script = "return 1",
			timeout = "90s",
			pollInterval = 2,
		})
		t:equal(result.state, "COMPLETE")
		t:equal(result.polls, 2)
		t:deepEqual(sleeps, { 2, 2 })
		t:deepEqual(result.logs, { "line 1", "line 2", "line 3" })
		t:isNil(result.error)
		t:equal(result.result.passed, 3)
		t:equal(result.result.suites[1].suite, "MockSuite")

		t:equal(#requests, 5)
		t:equal(requests[1].method, "POST")
		t:equal(requests[1].url, BASE_URL .. "/cloud/v2/universes/1/places/2/versions/3/luau-execution-session-tasks")
		t:equal(requests[1].headers["content-type"], "application/json")
		t:deepEqual(serde.decode("json", requests[1].body), { script = "return 1", timeout = "90s" })
		t:equal(requests[2].method, "GET")
		t:equal(requests[2].url, BASE_URL .. "/cloud/v2/" .. taskPath())
		t:equal(requests[4].url, BASE_URL .. "/cloud/v2/" .. taskPath() .. "/logs")
		t:equal(requests[5].url, BASE_URL .. "/cloud/v2/" .. taskPath() .. "/logs?pageToken=next-page")
	end)

	t:test("runLuauTask returns failure details and logs for a FAILED task", function()
		local client = makeClient({
			jsonBody({ path = taskPath(), state = "QUEUED" }),
			jsonBody({
				path = taskPath(),
				state = "FAILED",
				error = { code = "SCRIPT_ERROR", message = "boom" },
			}),
			jsonBody({ luauExecutionSessionTaskLogs = { { messages = { "traceback" } } } }),
		})
		local result = client:runLuauTask({
			universeId = "1",
			placeId = "2",
			versionId = "3",
			script = "error('boom')",
			pollInterval = 0,
		})
		t:equal(result.state, "FAILED")
		t:equal(result.error.code, "SCRIPT_ERROR")
		t:equal(result.error.message, "boom")
		t:isNil(result.result)
		t:deepEqual(result.logs, { "traceback" })
	end)

	t:test("runLuauTask times out when the task never completes", function()
		local responses = { jsonBody({ path = taskPath(), state = "QUEUED" }) }
		for _ = 1, 10 do
			table.insert(responses, jsonBody({ path = taskPath(), state = "PROCESSING" }))
		end
		local client = makeClient(responses)
		t:throws(function()
			client:runLuauTask({
				universeId = "1",
				placeId = "2",
				versionId = "3",
				script = "while true do end",
				timeout = "3s",
				pollInterval = 1,
				maxWaitSeconds = 2,
			})
		end, "Timed out waiting for Luau execution task")
	end)

	t:test("runLuauTask surfaces HTTP errors while polling", function()
		local client = makeClient({
			jsonBody({ path = taskPath(), state = "QUEUED" }),
			{ ok = false, status = 500, body = "internal error" },
		})
		t:throws(function()
			client:runLuauTask({
				universeId = "1",
				placeId = "2",
				versionId = "3",
				script = "return 1",
				pollInterval = 0,
			})
		end, "get Luau execution task failed %(HTTP 500%)")
	end)

	t:test("Luau task helpers validate paths and responses", function()
		local client = makeClient({
			jsonBody({ state = "QUEUED" }),
			jsonBody({ state = "QUEUED" }),
		})
		t:throws(function()
			client:createLuauTask("1", "2", "3", "return 1")
		end, "no task path")
		t:throws(function()
			client:getLuauTask("/cloud/v2/universes/1")
		end, "Unexpected Luau task path")
		t:throws(function()
			client:getLuauTask("https://evil.example/task")
		end, "Unexpected Luau task path")
		t:throws(function()
			client:createLuauTask("1", "2", "3", "")
		end, "script is required")
	end)

	t:test("parseDurationSeconds accepts documented duration strings", function()
		t:equal(OpenCloud.parseDurationSeconds("180s"), 180)
		t:equal(OpenCloud.parseDurationSeconds("0.5s"), 0.5)
		t:equal(OpenCloud.parseDurationSeconds(" 45s "), 45)
		t:equal(OpenCloud.parseDurationSeconds(30), 30)
		t:throws(function()
			OpenCloud.parseDurationSeconds("2m")
		end, "Invalid timeout duration")
		t:throws(function()
			OpenCloud.parseDurationSeconds(nil)
		end, "Invalid timeout duration")
	end)

	t:test("new validates the API key", function()
		t:throws(function()
			OpenCloud.new({ apiKey = "" })
		end, "apiKey is required")
		t:throws(function()
			OpenCloud.new({})
		end, "apiKey is required")
	end)
end
