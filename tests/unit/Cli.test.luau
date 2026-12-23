local serde = require("@lune/serde")
local fs = require("@lune/fs")
local Cli = require("../../scripts/cloud/Cli")
local Files = require("../../scripts/lib/Files")

local function runCli(args, env, transport)
	local stdout = {}
	local stderr = {}
	local code = Cli.run(args, env, {
		stdout = function(line)
			table.insert(stdout, tostring(line))
		end,
		stderr = function(line)
			table.insert(stderr, tostring(line))
		end,
		transport = transport,
		sleep = function() end,
	})
	return code, table.concat(stdout, "\n"), table.concat(stderr, "\n")
end

local function testEnv(overrides)
	local env = {
		ROBLOX_API_KEY = "unit-test-key",
		ROBLOX_UNIVERSE_ID = "111",
		ROBLOX_PLACE_ID = "222",
		ROBLOX_ENVIRONMENT = "test",
	}
	for key, value in overrides or {} do
		env[key] = value
	end
	return env
end

local PLACE_FILE = "build/tmp-unit/cli-place.rbxl"

local function forbiddenTransport()
	error("transport must not be called")
end

return function(t)
	fs.writeDir("build/tmp-unit")
	fs.writeFile(PLACE_FILE, "fake-place-bytes")

	t:test("help and unknown commands", function()
		local code, stdout = runCli({ "help" }, {}, forbiddenTransport)
		t:equal(code, 0)
		t:isTrue(string.find(stdout, "run-tests", 1, true) ~= nil)
		local badCode, _, stderr = runCli({ "nope" }, {}, forbiddenTransport)
		t:equal(badCode, 1)
		t:isTrue(string.find(stderr, "Unknown command: nope", 1, true) ~= nil)
	end)

	t:test("missing API key is reported without calling the transport", function()
		local code, _, stderr = runCli({ "inspect" }, testEnv({ ROBLOX_API_KEY = "" }), forbiddenTransport)
		t:equal(code, 1)
		t:isTrue(string.find(stderr, "ROBLOX_API_KEY is missing", 1, true) ~= nil)
	end)

	t:test("invalid environment and IDs are rejected", function()
		local code, _, stderr = runCli({ "inspect" }, testEnv({ ROBLOX_ENVIRONMENT = "staging" }), forbiddenTransport)
		t:equal(code, 1)
		t:isTrue(string.find(stderr, "ROBLOX_ENVIRONMENT must be 'test' or 'production'", 1, true) ~= nil)
		local idCode, _, idStderr = runCli({ "inspect" }, testEnv({ ROBLOX_PLACE_ID = "abc" }), forbiddenTransport)
		t:equal(idCode, 1)
		t:isTrue(string.find(idStderr, "ROBLOX_PLACE_ID is missing or invalid", 1, true) ~= nil)
	end)

	t:test("published mode requires the environment-specific confirmation", function()
		local productionRequests = 0
		local transport = function()
			productionRequests += 1
			return { ok = true, status = 200, body = '{"versionNumber": 5}' }
		end
		local env = testEnv({ ROBLOX_ENVIRONMENT = "production" })

		local missingCode, _, missingErr =
			runCli({ "publish", "--file", PLACE_FILE, "--mode", "published" }, env, transport)
		t:equal(missingCode, 1)
		t:isTrue(string.find(missingErr, "PUBLISH-PRODUCTION", 1, true) ~= nil)
		t:equal(productionRequests, 0)

		local wrongCode, _, wrongErr = runCli(
			{ "publish", "--file", PLACE_FILE, "--mode", "published", "--confirm", "PUBLISH-TEST" },
			env,
			transport
		)
		t:equal(wrongCode, 1)
		t:isTrue(string.find(wrongErr, "PUBLISH-PRODUCTION", 1, true) ~= nil)
		t:equal(productionRequests, 0)

		local sent = {}
		local okTransport = function(request)
			table.insert(sent, request)
			return { ok = true, status = 200, body = '{"versionNumber": 9}' }
		end
		local okCode, stdout = runCli(
			{ "publish", "--file", PLACE_FILE, "--mode", "published", "--confirm", "PUBLISH-PRODUCTION" },
			env,
			okTransport
		)
		t:equal(okCode, 0)
		t:equal(#sent, 1)
		t:isTrue(string.find(sent[1].url, "versionType=Published", 1, true) ~= nil)
		t:isTrue(string.find(stdout, "Published place 222", 1, true) ~= nil)
		t:isTrue(string.find(stdout, "version 9", 1, true) ~= nil)
	end)

	t:test("saved mode needs no confirmation and never publishes", function()
		local sent = {}
		local transport = function(request)
			table.insert(sent, request)
			return { ok = true, status = 200, body = '{"versionNumber": 4}' }
		end
		local code, stdout = runCli({ "publish", "--file", PLACE_FILE }, testEnv(), transport)
		t:equal(code, 0)
		t:equal(#sent, 1)
		t:isTrue(string.find(sent[1].url, "versionType=Saved", 1, true) ~= nil)
		t:isTrue(string.find(stdout, "Saved place 222", 1, true) ~= nil)
	end)

	t:test("run-tests refuses any environment other than test before any request", function()
		local code, _, stderr = runCli({
			"run-tests",
			"--file",
			PLACE_FILE,
			"--confirm",
			"PUBLISH-TEST",
		}, testEnv({ ROBLOX_ENVIRONMENT = "production" }), forbiddenTransport)
		t:equal(code, 1)
		t:isTrue(string.find(stderr, "only targets the 'test' environment", 1, true) ~= nil)
	end)

	t:test("run-tests requires PUBLISH-TEST before any request", function()
		local code, _, stderr = runCli({
			"run-tests",
			"--file",
			PLACE_FILE,
			"--confirm",
			"PUBLISH-PRODUCTION",
		}, testEnv(), forbiddenTransport)
		t:equal(code, 1)
		t:isTrue(string.find(stderr, "Pass --confirm PUBLISH-TEST", 1, true) ~= nil)
	end)

	t:test("configure validates options and patches only provided fields", function()
		local noFieldsCode, _, noFieldsErr = runCli({ "configure" }, testEnv(), forbiddenTransport)
		t:equal(noFieldsCode, 1)
		t:isTrue(string.find(noFieldsErr, "Nothing to configure", 1, true) ~= nil)

		local badBooleanCode, _, badBooleanErr =
			runCli({ "configure", "--desktop", "yes" }, testEnv(), forbiddenTransport)
		t:equal(badBooleanCode, 1)
		t:isTrue(string.find(badBooleanErr, "requires true or false", 1, true) ~= nil)

		local sent = {}
		local transport = function(request)
			table.insert(sent, request)
			if request.method == "PATCH" and string.find(request.url, "/places/", 1, true) then
				return { ok = true, status = 200, body = '{"displayName":"Renamed"}' }
			end
			return { ok = true, status = 200, body = '{"desktopEnabled":true}' }
		end
		local code = runCli({ "configure", "--display-name", "Renamed", "--desktop", "true" }, testEnv(), transport)
		t:equal(code, 0)
		t:equal(#sent, 2)
		t:isTrue(string.find(sent[1].url, "updateMask=displayName", 1, true) ~= nil)
		t:deepEqual(serde.decode("json", sent[1].body), { displayName = "Renamed" })
		t:isTrue(string.find(sent[2].url, "updateMask=desktopEnabled", 1, true) ~= nil)
		t:deepEqual(serde.decode("json", sent[2].body), { desktopEnabled = true })
	end)

	t:test("create-experience requires an explicit confirmation flag", function()
		local code, _, stderr = runCli({ "create-experience", "--name", "My Game" }, {}, forbiddenTransport)
		t:equal(code, 1)
		t:isTrue(string.find(stderr, "--confirm-create", 1, true) ~= nil)

		local sent = {}
		local transport = function(request)
			table.insert(sent, request)
			return { ok = true, status = 200, body = '{"universeId": 9001, "rootPlaceId": 9002}' }
		end
		local okCode, stdout = runCli(
			{ "create-experience", "--name", "My Game", "--confirm-create" },
			{ ROBLOX_API_KEY = "unit-test-key" },
			transport
		)
		t:equal(okCode, 0)
		t:isTrue(string.find(stdout, "ROBLOX_UNIVERSE_ID=9001", 1, true) ~= nil)
		t:isTrue(string.find(stdout, "ROBLOX_PLACE_ID=9002", 1, true) ~= nil)
		t:deepEqual(serde.decode("json", sent[1].body), { templatePlaceId = 0, isPublish = false })
	end)

	t:test("inspect warns when the test universe is not private", function()
		local transport = function(request)
			if string.find(request.url, "/places/", 1, true) then
				return { ok = true, status = 200, body = '{"displayName":"Place","serverSize":10}' }
			end
			return { ok = true, status = 200, body = '{"displayName":"Universe","visibility":"PUBLIC"}' }
		end
		local code, stdout, stderr = runCli({ "inspect" }, testEnv(), transport)
		t:equal(code, 0)
		t:isTrue(string.find(stdout, "visibility=PUBLIC", 1, true) ~= nil)
		t:isTrue(string.find(stderr, "test universe visibility is PUBLIC", 1, true) ~= nil)

		local privateTransport = function(request)
			if string.find(request.url, "/places/", 1, true) then
				return { ok = true, status = 200, body = '{"displayName":"Place","serverSize":10}' }
			end
			return { ok = true, status = 200, body = '{"displayName":"Universe","visibility":"PRIVATE"}' }
		end
		local privateCode, _, privateErr = runCli({ "inspect" }, testEnv(), privateTransport)
		t:equal(privateCode, 0)
		t:equal(privateErr, "")
	end)

	t:test("base URL override prints a warning and uses the override", function()
		local sent = {}
		local transport = function(request)
			table.insert(sent, request)
			return { ok = true, status = 200, body = '{"versionNumber": 1}' }
		end
		local _, _, stderr = runCli(
			{ "publish", "--file", PLACE_FILE },
			testEnv({ ROBLOX_API_BASE_URL = "http://127.0.0.1:9999" }),
			transport
		)
		t:isTrue(string.find(stderr, "non-default Open Cloud base URL", 1, true) ~= nil)
		t:isTrue(string.find(sent[1].url, "http://127.0.0.1:9999/universes/v1/111", 1, true) ~= nil)
	end)

	t:test("run-tests writes an error report when publishing fails", function()
		local reportDir = "build/tmp-unit/reports-error"
		pcall(fs.removeDir, reportDir)
		local transport = function()
			return {
				ok = false,
				status = 403,
				body = '{"code":"UNAUTHORIZED","message":"Publish not allowed on place"}',
			}
		end
		local code, _, stderr = runCli({
			"run-tests",
			"--file",
			PLACE_FILE,
			"--confirm",
			"PUBLISH-TEST",
			"--report-dir",
			reportDir,
		}, testEnv(), transport)
		t:equal(code, 1)
		t:isTrue(string.find(stderr, "HTTP 403", 1, true) ~= nil)
		local report = serde.decode("json", fs.readFile(reportDir .. "/cloud-test-report.json"))
		t:equal(report.state, "ERROR")
		t:isTrue(string.find(report.error.message, "HTTP 403", 1, true) ~= nil)
		local logs = fs.readFile(reportDir .. "/cloud-tests.log")
		t:isTrue(string.find(logs, "Publish not allowed on place", 1, true) ~= nil)
	end)

	t:test("Files helper used by the CLI reads the fixture", function()
		t:equal(Files.readText(PLACE_FILE), "fake-place-bytes")
	end)
end
