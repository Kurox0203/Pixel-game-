-- Runs every cloud integration suite inside the test place (Luau Execution).
-- Required by the Open Cloud task script. Returns a JSON-serializable summary table.
-- This file is only present in the test place (test.project.json), never in production builds.

local ServerStorage = game:GetService("ServerStorage")
local Test = require(ServerStorage.TestFramework.Test)

local summary = {
	total = 0,
	passed = 0,
	failed = 0,
	suites = {},
}

local function sortedModuleScripts(parent)
	local children = {}
	for _, child in parent:GetChildren() do
		if child:IsA("ModuleScript") then
			table.insert(children, child)
		end
	end
	table.sort(children, function(a, b)
		return a.Name < b.Name
	end)
	return children
end

local suitesFolder = script.Parent:WaitForChild("suites")
local suites = sortedModuleScripts(suitesFolder)
if #suites == 0 then
	error("Cloud tests: no suites found under CloudTests.suites")
end

for _, suiteModule in suites do
	local register = require(suiteModule)
	local t = Test.new(suiteModule.Name)
	register(t)
	local result = t:run()

	print(string.format("[cloud] %s: %d passed, %d failed", result.suite, result.passed, result.failed))
	for _, case in result.cases do
		if case.passed then
			print("  PASS  " .. case.name)
		else
			print("  FAIL  " .. case.name .. " :: " .. tostring(case.message))
		end
	end

	summary.total += result.passed + result.failed
	summary.passed += result.passed
	summary.failed += result.failed
	table.insert(summary.suites, {
		suite = result.suite,
		passed = result.passed,
		failed = result.failed,
	})
end

print(string.format("[cloud] total: %d passed, %d failed", summary.passed, summary.failed))
return summary
