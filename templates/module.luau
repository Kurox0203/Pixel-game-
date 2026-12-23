--!strict
-- Template: pure shared module. Keep modules in src/shared free of Roblox APIs when possible so
-- they can be unit tested under Lune (see tests/unit/). Copy to src/shared/<Name>.luau.

export type Result = {
	ok: boolean,
	value: number?,
	reason: string?,
}

local ExampleModule = {}

function ExampleModule.clamp(value: number, minimum: number, maximum: number): number
	if minimum > maximum then
		error("ExampleModule.clamp: minimum must be <= maximum", 2)
	end
	return math.clamp(value, minimum, maximum)
end

function ExampleModule.describe(value: number): Result
	if value ~= value then
		return { ok = false, reason = "value is NaN" }
	end
	return { ok = true, value = value }
end

return ExampleModule
