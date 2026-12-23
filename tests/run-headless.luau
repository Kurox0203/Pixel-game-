-- Runs every tests/headless/*.test.luau suite under Lune. These suites boot the real server code
-- inside a fake engine (tests/headless/FakeRoblox.luau) and simulate the full prototype loop
-- without Roblox Studio. Run from the repository root:
--   lune run tests/run-headless.luau

local fs = require("@lune/fs")
local process = require("@lune/process")
local Test = require("./framework/Test")

local HEADLESS_DIR = "tests/headless"
local TEST_SUFFIX = ".test.luau"

local files = {}
for _, name in fs.readDir(HEADLESS_DIR) do
	if string.sub(name, -#TEST_SUFFIX) == TEST_SUFFIX then
		table.insert(files, name)
	end
end
table.sort(files)

if #files == 0 then
	print("No headless test files found in " .. HEADLESS_DIR)
	process.exit(1)
end

local totalPassed = 0
local totalFailed = 0

for _, fileName in files do
	local moduleName = string.sub(fileName, 1, #fileName - 5) -- strip ".luau"
	local register = require("./headless/" .. moduleName)
	local t = Test.new(moduleName)
	register(t)
	local result = t:run()

	totalPassed += result.passed
	totalFailed += result.failed

	print(string.format("\n== %s == (headless server, fake engine)", result.suite))
	for _, case in result.cases do
		if case.passed then
			print("  PASS  " .. case.name)
		else
			print("  FAIL  " .. case.name)
			print("        " .. string.gsub(tostring(case.message), "\n", "\n        "))
		end
	end
end

print(string.format("\nHeadless tests: %d passed, %d failed, %d suites", totalPassed, totalFailed, #files))
process.exit(if totalFailed > 0 then 1 else 0)
