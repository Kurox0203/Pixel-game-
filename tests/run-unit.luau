-- Runs every tests/unit/*.test.luau file under Lune. Run from the repository root:
--   lune run tests/run-unit.luau

local fs = require("@lune/fs")
local process = require("@lune/process")
local Test = require("./framework/Test")

local UNIT_DIR = "tests/unit"
local TEST_SUFFIX = ".test.luau"

local files = {}
for _, name in fs.readDir(UNIT_DIR) do
	if string.sub(name, -#TEST_SUFFIX) == TEST_SUFFIX then
		table.insert(files, name)
	end
end
table.sort(files)

if #files == 0 then
	print("No unit test files found in " .. UNIT_DIR)
	process.exit(1)
end

local totalPassed = 0
local totalFailed = 0

for _, fileName in files do
	local moduleName = string.sub(fileName, 1, #fileName - 5) -- strip ".luau"
	local register = require("./unit/" .. moduleName)
	local t = Test.new(moduleName)
	register(t)
	local result = t:run()

	totalPassed += result.passed
	totalFailed += result.failed

	print(string.format("\n== %s ==", result.suite))
	for _, case in result.cases do
		if case.passed then
			print("  PASS  " .. case.name)
		else
			print("  FAIL  " .. case.name)
			print("        " .. string.gsub(tostring(case.message), "\n", "\n        "))
		end
	end
end

print(string.format("\nUnit tests: %d passed, %d failed, %d suites", totalPassed, totalFailed, #files))
process.exit(if totalFailed > 0 then 1 else 0)
