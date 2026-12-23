-- Open Cloud CLI. main.luau is a thin wrapper around Cli.run so the same code can be tested
-- in-process against a local mock server (tests/run-mock.luau).

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local OpenCloud = require("../lib/OpenCloud")
local Files = require("../lib/Files")

local Cli = {}

local USAGE = [[
Usage: lune run scripts/cloud/main.luau <command> [options]

Commands:
  inspect             Read universe and place metadata
  create-experience   Create a new unpublished experience (requires --confirm-create)
  configure           Update universe/place settings
  publish             Save or publish a place file
  run-tests           Publish the test place build and run cloud tests (test env only)

Options:
  inspect:            (no options)
  create-experience:  --name <name> [--template-place-id <id>] [--group-id <id>] --confirm-create
  configure:          [--display-name <name>] [--description <text>] [--server-size <n>]
                      [--desktop true|false] [--mobile true|false] [--tablet true|false]
                      [--console true|false] [--vr true|false]
  publish:            --file <path.rbxl> [--mode saved|published] [--confirm PUBLISH-TEST|PUBLISH-PRODUCTION]
  run-tests:          --file <path.rbxl> --confirm PUBLISH-TEST [--timeout 180s]
                      [--poll-interval 2] [--report-dir build/reports]

Environment variables:
  ROBLOX_API_KEY        Open Cloud API key (secret; never committed)
  ROBLOX_UNIVERSE_ID    Universe ID
  ROBLOX_PLACE_ID       Place ID
  ROBLOX_ENVIRONMENT    "test" or "production"
  ROBLOX_API_BASE_URL   Override the API base URL (local mock tests only)
]]

Cli.USAGE = USAGE

Cli.CLOUD_TEST_TASK_SCRIPT = [[
local ServerStorage = game:GetService("ServerStorage")
local tests = ServerStorage:WaitForChild("CloudTests")
local run = require(tests:WaitForChild("Run"))
return run()
]]

local function parseArgs(args)
	local command = args[1]
	local flags = {}
	local index = 2
	while index <= #args do
		local token = args[index]
		if string.sub(token, 1, 2) ~= "--" then
			error("Unexpected argument: " .. tostring(token), 0)
		end
		local name = string.sub(token, 3)
		local value
		local equalsAt = string.find(name, "=", 1, true)
		if equalsAt ~= nil then
			value = string.sub(name, equalsAt + 1)
			name = string.sub(name, 1, equalsAt - 1)
		elseif index < #args and string.sub(args[index + 1], 1, 2) ~= "--" then
			value = args[index + 1]
			index += 1
		else
			value = true
		end
		if name == "" then
			error("Invalid option: " .. tostring(token), 0)
		end
		if flags[name] ~= nil then
			error("Duplicate option: --" .. name, 0)
		end
		flags[name] = value
		index += 1
	end
	return command, flags
end

local function stringFlag(flags, name, required)
	local value = flags[name]
	if value == nil then
		if required then
			error("Missing required option --" .. name, 0)
		end
		return nil
	end
	if type(value) ~= "string" or value == "" then
		error("Option --" .. name .. " requires a non-empty value", 0)
	end
	return value
end

local function numberFlag(flags, name, required)
	local value = stringFlag(flags, name, required)
	if value == nil then
		return nil
	end
	if string.match(value, "^-?%d+$") == nil then
		error("Option --" .. name .. " requires an integer, got " .. tostring(value), 0)
	end
	return tonumber(value)
end

local function booleanFlag(flags, name)
	local value = flags[name]
	if value == nil then
		return nil
	end
	if value == "true" then
		return true
	elseif value == "false" then
		return false
	end
	error("Option --" .. name .. " requires true or false", 0)
end

local function requireEnvironment(env, allowed)
	local environment = env.ROBLOX_ENVIRONMENT
	if environment ~= "test" and environment ~= "production" then
		error("ROBLOX_ENVIRONMENT must be 'test' or 'production' (got " .. tostring(environment) .. ")", 0)
	end
	if allowed ~= nil and environment ~= allowed then
		error(string.format("This command only targets the '%s' environment (got '%s')", allowed, environment), 0)
	end
	return environment
end

local function requireId(env, name)
	local value = env[name]
	if type(value) ~= "string" or string.match(value, "^%d+$") == nil then
		error(
			string.format("%s is missing or invalid (expected a numeric ID from GitHub environment variables)", name),
			0
		)
	end
	return value
end

local function buildClient(env, options)
	local apiKey = env.ROBLOX_API_KEY
	if type(apiKey) ~= "string" or apiKey == "" then
		error("ROBLOX_API_KEY is missing. Store it as a secret in the GitHub environment, never in code.", 0)
	end
	local baseUrl = env.ROBLOX_API_BASE_URL
	if type(baseUrl) == "string" and baseUrl ~= "" then
		options.stderr("WARNING: using non-default Open Cloud base URL (tests only): " .. baseUrl)
	else
		baseUrl = nil
	end
	return OpenCloud.new({
		apiKey = apiKey,
		baseUrl = baseUrl,
		transport = options.transport,
		sleep = options.sleep,
	})
end

local function commandInspect(_flags, env, options)
	requireEnvironment(env)
	local universeId = requireId(env, "ROBLOX_UNIVERSE_ID")
	local placeId = requireId(env, "ROBLOX_PLACE_ID")
	local client = buildClient(env, options)
	local universe = client:getUniverse(universeId)
	local place = client:getPlace(universeId, placeId)
	options.stdout(string.format("Environment: %s", env.ROBLOX_ENVIRONMENT))
	options.stdout(
		string.format(
			"Universe: %s | displayName=%s | visibility=%s",
			tostring(universeId),
			tostring(universe.displayName),
			tostring(universe.visibility)
		)
	)
	options.stdout(
		string.format(
			"Place: %s | displayName=%s | serverSize=%s",
			tostring(placeId),
			tostring(place.displayName),
			tostring(place.serverSize)
		)
	)
	if env.ROBLOX_ENVIRONMENT == "test" and universe.visibility ~= "PRIVATE" then
		options.stderr(
			string.format(
				"WARNING: test universe visibility is %s. Set the test experience to private in Creator Dashboard.",
				tostring(universe.visibility)
			)
		)
	end
	return 0
end

local function commandCreateExperience(flags, env, options)
	local name = stringFlag(flags, "name", true)
	if flags["confirm-create"] == nil then
		error(
			"create-experience needs --confirm-create. It creates a new unpublished experience owned by the API key's user.",
			0
		)
	end
	if type(flags["confirm-create"]) ~= "boolean" then
		error("--confirm-create is a flag and takes no value", 0)
	end
	local templatePlaceId = numberFlag(flags, "template-place-id", false) or 0
	local groupId = numberFlag(flags, "group-id", false)
	local client = buildClient(env, options)
	local result = client:createExperience({
		templatePlaceId = templatePlaceId,
		groupId = groupId,
	})
	options.stdout(string.format("Created unpublished experience: %s", name))
	options.stdout(string.format("ROBLOX_UNIVERSE_ID=%s", tostring(result.universeId)))
	options.stdout(string.format("ROBLOX_PLACE_ID=%s", tostring(result.rootPlaceId)))
	options.stdout(
		"Next steps: store both IDs as environment variables, create a matching API key, then run inspect and configure."
	)
	return 0
end

local function commandConfigure(flags, env, options)
	requireEnvironment(env)
	local universeId = requireId(env, "ROBLOX_UNIVERSE_ID")
	local placeId = requireId(env, "ROBLOX_PLACE_ID")

	local placeFields = {}
	local displayName = stringFlag(flags, "display-name", false)
	if displayName ~= nil then
		placeFields.displayName = displayName
	end
	local description = stringFlag(flags, "description", false)
	if description ~= nil then
		placeFields.description = description
	end
	local serverSize = numberFlag(flags, "server-size", false)
	if serverSize ~= nil then
		if serverSize < 1 then
			error("--server-size must be >= 1", 0)
		end
		placeFields.serverSize = serverSize
	end

	local universeFields = {}
	for _, key in { "desktop", "mobile", "tablet", "console", "vr" } do
		local value = booleanFlag(flags, key)
		if value ~= nil then
			universeFields[key .. "Enabled"] = value
		end
	end

	if next(placeFields) == nil and next(universeFields) == nil then
		error(
			"Nothing to configure. Use --display-name, --description, --server-size, --desktop, --mobile, --tablet, --console or --vr.",
			0
		)
	end

	local client = buildClient(env, options)
	if next(placeFields) ~= nil then
		local updated = client:patchPlace(universeId, placeId, placeFields)
		options.stdout(
			string.format("Updated place %s: displayName=%s", tostring(placeId), tostring(updated.displayName))
		)
	end
	if next(universeFields) ~= nil then
		local updated = client:patchUniverse(universeId, universeFields)
		options.stdout(
			string.format(
				"Updated universe %s: desktop=%s mobile=%s tablet=%s console=%s vr=%s",
				tostring(universeId),
				tostring(updated.desktopEnabled),
				tostring(updated.mobileEnabled),
				tostring(updated.tabletEnabled),
				tostring(updated.consoleEnabled),
				tostring(updated.vrEnabled)
			)
		)
	end
	return 0
end

local function commandPublish(flags, env, options)
	local environment = requireEnvironment(env)
	local universeId = requireId(env, "ROBLOX_UNIVERSE_ID")
	local placeId = requireId(env, "ROBLOX_PLACE_ID")
	local file = stringFlag(flags, "file", true)
	local mode = stringFlag(flags, "mode", false) or "saved"
	if mode ~= "saved" and mode ~= "published" then
		error("--mode must be 'saved' or 'published'", 0)
	end
	local versionType = if mode == "published" then "Published" else "Saved"
	if mode == "published" then
		local expected = "PUBLISH-" .. string.upper(environment)
		local confirmation = stringFlag(flags, "confirm", false)
		if confirmation ~= expected then
			error(
				string.format(
					"Refusing to publish to %s without explicit confirmation. Pass --confirm %s",
					environment,
					expected
				),
				0
			)
		end
	end
	if not fs.isFile(file) then
		error("Place file not found: " .. file, 0)
	end
	local contents = Files.readBytes(file)
	local client = buildClient(env, options)
	local result = client:publishPlace(universeId, placeId, contents, {
		versionType = versionType,
		fileName = file,
	})
	options.stdout(
		string.format(
			"%s place %s (universe %s, environment %s): version %d (%d bytes)",
			if versionType == "Published" then "Published" else "Saved",
			placeId,
			universeId,
			environment,
			result.versionNumber,
			#contents
		)
	)
	return 0
end

local function writeReports(reportDir, report, logs)
	Files.ensureDir(reportDir)
	local logLines = {
		"# Cloud test logs",
		"environment="
			.. tostring(report.environment)
			.. " universeId="
			.. tostring(report.universeId)
			.. " placeId="
			.. tostring(report.placeId),
		"placeVersion="
			.. tostring(report.placeVersion)
			.. " taskPath="
			.. tostring(report.taskPath)
			.. " state="
			.. tostring(report.state),
	}
	if type(report.error) == "table" and (report.error.code ~= nil or report.error.message ~= nil) then
		table.insert(logLines, "error=" .. tostring(report.error.code) .. " message=" .. tostring(report.error.message))
	end
	if type(report.summary) == "table" then
		table.insert(
			logLines,
			string.format(
				"summary=passed:%s failed:%s total:%s",
				tostring(report.summary.passed),
				tostring(report.summary.failed),
				tostring(report.summary.total)
			)
		)
	end
	table.insert(logLines, "")
	for _, line in logs do
		table.insert(logLines, line)
	end
	Files.writeText(reportDir .. "/cloud-tests.log", table.concat(logLines, "\n") .. "\n")
	Files.writeText(reportDir .. "/cloud-test-report.json", serde.encode("json", report) .. "\n")
end

local function commandRunTests(flags, env, options)
	local environment = requireEnvironment(env, "test")
	local universeId = requireId(env, "ROBLOX_UNIVERSE_ID")
	local placeId = requireId(env, "ROBLOX_PLACE_ID")
	local file = stringFlag(flags, "file", true)
	if not fs.isFile(file) then
		error("Test place file not found: " .. file, 0)
	end
	local timeout = stringFlag(flags, "timeout", false) or "180s"
	local pollInterval = numberFlag(flags, "poll-interval", false) or 2
	if pollInterval < 0 then
		error("--poll-interval must be >= 0", 0)
	end
	local reportDir = stringFlag(flags, "report-dir", false) or "build/reports"
	-- Validate the duration before publishing anything.
	local timeoutSeconds = OpenCloud.parseDurationSeconds(timeout)
	local confirmation = stringFlag(flags, "confirm", false)
	if confirmation ~= "PUBLISH-TEST" then
		error("Refusing to update the test place without explicit confirmation. Pass --confirm PUBLISH-TEST", 0)
	end

	local report = {
		environment = environment,
		universeId = tonumber(universeId),
		placeId = tonumber(placeId),
		placeVersion = nil,
		taskPath = nil,
		state = "ERROR",
		error = nil,
		summary = nil,
		logs = {},
		generatedAt = Files.isoNow(),
	}
	local persisted = false
	local function persistReport()
		report.generatedAt = Files.isoNow()
		writeReports(reportDir, report, report.logs or {})
		persisted = true
	end

	local ok, failure = pcall(function()
		local client = buildClient(env, options)
		local contents = Files.readBytes(file)

		options.stdout(string.format("Publishing test build to test place %s (universe %s)...", placeId, universeId))
		local published = client:publishPlace(universeId, placeId, contents, {
			versionType = "Published",
			fileName = file,
		})
		report.placeVersion = published.versionNumber
		options.stdout(string.format("Test place version: %d", published.versionNumber))

		local taskResult = client:runLuauTask({
			universeId = universeId,
			placeId = placeId,
			versionId = tostring(published.versionNumber),
			script = Cli.CLOUD_TEST_TASK_SCRIPT,
			timeout = timeout,
			pollInterval = pollInterval,
			maxWaitSeconds = timeoutSeconds + 60,
		})

		local logs = taskResult.logs or {}
		for _, line in logs do
			options.stdout(line)
		end

		report.taskPath = taskResult.path
		report.state = taskResult.state
		report.error = taskResult.error
		report.summary = taskResult.result
		report.logs = logs
		persistReport()

		if taskResult.state ~= "COMPLETE" then
			local errorInfo = taskResult.error or {}
			error(
				string.format(
					"Luau execution task finished with state %s (%s: %s). Logs were written to %s/cloud-tests.log",
					tostring(taskResult.state),
					tostring(errorInfo.code),
					tostring(errorInfo.message),
					reportDir
				),
				0
			)
		end
		local summary = report.summary
		if type(summary) ~= "table" or type(summary.failed) ~= "number" or type(summary.passed) ~= "number" then
			error(
				"Luau execution task completed but returned no test summary. Check the return value of CloudTests.Run and the logs in "
					.. reportDir,
				0
			)
		end
		if summary.failed > 0 then
			error(
				string.format(
					"Cloud tests failed: %d passed, %d failed. Report: %s/cloud-test-report.json",
					summary.passed,
					summary.failed,
					reportDir
				),
				0
			)
		end
	end)

	if not ok then
		if not persisted then
			report.error = { code = "CLI_ERROR", message = tostring(failure) }
			persistReport()
		end
		error(failure, 0)
	end

	local summary = report.summary
	options.stdout(
		string.format(
			"Cloud tests passed: %d passed, %d failed (%d suites). Report: %s/cloud-test-report.json",
			summary.passed,
			summary.failed,
			#(if type(summary.suites) == "table" then summary.suites else {}),
			reportDir
		)
	)
	return 0
end

local COMMANDS = {
	inspect = commandInspect,
	["create-experience"] = commandCreateExperience,
	configure = commandConfigure,
	publish = commandPublish,
	["run-tests"] = commandRunTests,
}

-- Runs a command and returns an exit code (0 = success, 1 = error). Never calls process.exit.
function Cli.run(args, env, options)
	options = options or {}
	local stdout = options.stdout or print
	local stderr = options.stderr or function(message)
		print(message)
	end
	local ioOptions = {
		stdout = stdout,
		stderr = stderr,
		transport = options.transport,
		sleep = options.sleep,
	}
	local ok, result = pcall(function()
		local command, flags = parseArgs(args)
		if command == nil or command == "help" or command == "--help" then
			stdout(USAGE)
			return 0
		end
		local handler = COMMANDS[command]
		if handler == nil then
			error("Unknown command: " .. tostring(command) .. "\n\n" .. USAGE, 0)
		end
		return handler(flags, env or {}, ioOptions)
	end)
	if not ok then
		stderr("ERROR: " .. tostring(result))
		return 1
	end
	return result or 0
end

return Cli
