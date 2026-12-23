-- Template: unit test. Copy to tests/unit/<Name>.test.luau. The runner discovers every
-- *.test.luau file under tests/unit. Keep tested modules free of Roblox APIs.

local ExampleModule = require("../../src/shared/ExampleModule")

return function(t)
	t:test("clamp keeps values inside the range", function()
		t:equal(ExampleModule.clamp(5, 1, 10), 5)
		t:equal(ExampleModule.clamp(-3, 1, 10), 1)
		t:equal(ExampleModule.clamp(42, 1, 10), 10)
	end)

	t:test("clamp rejects inverted bounds", function()
		t:throws(function()
			ExampleModule.clamp(5, 10, 1)
		end, "minimum must be <= maximum")
	end)

	t:test("describe reports NaN clearly", function()
		t:deepEqual(ExampleModule.describe(3), { ok = true, value = 3 })
		local result = ExampleModule.describe(0 / 0)
		t:isFalse(result.ok)
		t:equal(result.reason, "value is NaN")
	end)
end
