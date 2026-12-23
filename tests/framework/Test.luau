--!strict
-- Minimal test framework. Works under Lune (unit tests) and inside Roblox (cloud integration tests).
--
-- Usage:
--   local Test = require("../framework/Test")
--   return function(t)
--       t:test("name", function()
--           t:equal(actual, expected)
--       end)
--   end

export type Case = { name: string, fn: () -> () }
export type CaseResult = { name: string, passed: boolean, message: string? }
export type SuiteResult = { suite: string, passed: number, failed: number, cases: { CaseResult } }

export type Test = {
	suiteName: string,
	test: (self: Test, name: string, fn: () -> ()) -> (),
	equal: (self: Test, actual: any, expected: any, message: string?) -> (),
	notEqual: (self: Test, actual: any, unexpected: any, message: string?) -> (),
	isTrue: (self: Test, value: any, message: string?) -> (),
	isFalse: (self: Test, value: any, message: string?) -> (),
	isNil: (self: Test, value: any, message: string?) -> (),
	deepEqual: (self: Test, actual: any, expected: any, message: string?) -> (),
	throws: (self: Test, fn: () -> (), pattern: string?, message: string?) -> string,
	run: (self: Test) -> SuiteResult,
}

type InternalTest = {
	suiteName: string,
	_cases: { Case },
}

local Test = {}
Test.__index = Test

local function describe(value: any): string
	local kind = type(value)
	if kind == "string" then
		return string.format("%q", value)
	elseif kind == "table" then
		return "<table>"
	end
	return tostring(value)
end

local function childPath(path: string, key: any): string
	if type(key) == "number" then
		return string.format("%s[%d]", path, key)
	end
	return string.format("%s.%s", path, tostring(key))
end

local function findDifference(actual: any, expected: any, path: string, seen: { [any]: { [any]: boolean } }): string?
	if actual == expected then
		return nil
	end
	local actualType = type(actual)
	local expectedType = type(expected)
	if actualType ~= expectedType then
		return string.format(
			"%s: expected %s (%s), got %s (%s)",
			path,
			describe(expected),
			expectedType,
			describe(actual),
			actualType
		)
	end
	if actualType ~= "table" then
		return string.format("%s: expected %s, got %s", path, describe(expected), describe(actual))
	end
	local seenForActual = seen[actual]
	if seenForActual == nil then
		seenForActual = {}
		seen[actual] = seenForActual
	end
	if seenForActual[expected] then
		return nil
	end
	seenForActual[expected] = true
	for key, expectedValue in expected :: { [any]: any } do
		local keyPath = childPath(path, key)
		local actualValue = (actual :: { [any]: any })[key]
		if actualValue == nil then
			return string.format("%s: missing key (expected %s)", keyPath, describe(expectedValue))
		end
		local difference = findDifference(actualValue, expectedValue, keyPath, seen)
		if difference ~= nil then
			return difference
		end
	end
	for key, actualValue in actual :: { [any]: any } do
		if (expected :: { [any]: any })[key] == nil then
			return string.format("%s: unexpected key (got %s)", childPath(path, key), describe(actualValue))
		end
	end
	return nil
end

local function fail(message: string?, detail: string): never
	if message ~= nil and message ~= "" then
		error(message .. ": " .. detail, 0)
	end
	error(detail, 0)
end

function Test.new(suiteName: string): Test
	return setmetatable({
		suiteName = suiteName,
		_cases = {},
	}, Test) :: any
end

function Test:test(name: string, fn: () -> ())
	assert(type(name) == "string" and name ~= "", "test name must be a non-empty string")
	assert(type(fn) == "function", "test body must be a function")
	table.insert((self :: any)._cases, { name = name, fn = fn })
end

function Test:equal(actual: any, expected: any, message: string?)
	if actual ~= expected then
		fail(message, string.format("expected %s, got %s", describe(expected), describe(actual)))
	end
end

function Test:notEqual(actual: any, unexpected: any, message: string?)
	if actual == unexpected then
		fail(message, string.format("did not expect %s", describe(unexpected)))
	end
end

function Test:isTrue(value: any, message: string?)
	if value ~= true then
		fail(message, string.format("expected true, got %s", describe(value)))
	end
end

function Test:isFalse(value: any, message: string?)
	if value ~= false then
		fail(message, string.format("expected false, got %s", describe(value)))
	end
end

function Test:isNil(value: any, message: string?)
	if value ~= nil then
		fail(message, string.format("expected nil, got %s", describe(value)))
	end
end

function Test:deepEqual(actual: any, expected: any, message: string?)
	local difference = findDifference(actual, expected, "value", {})
	if difference ~= nil then
		fail(message, difference)
	end
end

function Test:throws(fn: () -> (), pattern: string?, message: string?): string
	assert(type(fn) == "function", "throws expects a function")
	local ok, err = pcall(fn)
	if ok then
		fail(message, "expected the function to throw, but it returned normally")
	end
	local errText = tostring(err)
	if pattern ~= nil and string.find(errText, pattern) == nil then
		fail(message, string.format("expected error matching %q, got %q", pattern, errText))
	end
	return errText
end

function Test:run(): SuiteResult
	local results: { CaseResult } = {}
	local passed = 0
	local failed = 0
	for _, case in (self :: any)._cases :: { Case } do
		local ok, err = xpcall(case.fn, function(message: any): string
			return debug.traceback(tostring(message), 2)
		end)
		if ok then
			passed += 1
			table.insert(results, { name = case.name, passed = true })
		else
			failed += 1
			table.insert(results, { name = case.name, passed = false, message = tostring(err) })
		end
	end
	return {
		suite = self.suiteName,
		passed = passed,
		failed = failed,
		cases = results,
	}
end

return Test
