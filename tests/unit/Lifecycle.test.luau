local Lifecycle = require("../../src/shared/Core/Lifecycle")

return function(t)
	t:test("runs init and start in order and stop in reverse", function()
		local events = {}
		local function system(name)
			return {
				name = name,
				init = function()
					table.insert(events, "init:" .. name)
				end,
				start = function()
					table.insert(events, "start:" .. name)
				end,
				stop = function()
					table.insert(events, "stop:" .. name)
				end,
			}
		end
		local lifecycle = Lifecycle.new({ tag = "ctx" })
		lifecycle:register(system("A")):register(system("B"))
		t:equal(lifecycle:getState(), "idle")
		lifecycle:init()
		t:equal(lifecycle:getState(), "initialized")
		lifecycle:start()
		t:equal(lifecycle:getState(), "started")
		lifecycle:stop()
		t:equal(lifecycle:getState(), "stopped")
		t:deepEqual(events, { "init:A", "init:B", "start:A", "start:B", "stop:B", "stop:A" })
		t:equal(lifecycle.context.tag, "ctx")
	end)

	t:test("passes the shared context and supports optional phases", function()
		local seen = {}
		local lifecycle = Lifecycle.new({ value = 41 })
		lifecycle:register({
			name = "OnlyStart",
			start = function(context)
				seen.value = context.value
			end,
		})
		lifecycle:init()
		lifecycle:start()
		lifecycle:stop()
		t:equal(seen.value, 41)
	end)

	t:test("getSystems returns a copy", function()
		local lifecycle = Lifecycle.new()
		lifecycle:register({ name = "A" })
		local list = lifecycle:getSystems()
		t:equal(#list, 1)
		table.insert(list, { name = "B" })
		t:equal(#lifecycle:getSystems(), 1)
	end)

	t:test("validates systems at registration", function()
		local lifecycle = Lifecycle.new()
		t:throws(function()
			lifecycle:register(false)
		end, "system must be a table")
		t:throws(function()
			lifecycle:register({})
		end, "name must be a non%-empty string")
		t:throws(function()
			lifecycle:register({ name = "" })
		end, "name must be a non%-empty string")
		t:throws(function()
			lifecycle:register({ name = "A", init = "nope" })
		end, "field 'init' must be a function")
		lifecycle:register({ name = "A" })
		t:throws(function()
			lifecycle:register({ name = "A" })
		end, "already registered")
	end)

	t:test("enforces phase order", function()
		local lifecycle = Lifecycle.new()
		lifecycle:register({ name = "A" })
		t:throws(function()
			lifecycle:start()
		end, "start%(%) is not allowed from state 'idle'")
		t:throws(function()
			lifecycle:stop()
		end, "stop%(%) is not allowed from state 'idle'")
		lifecycle:init()
		t:throws(function()
			lifecycle:init()
		end, "init%(%) is not allowed from state 'initialized'")
		t:throws(function()
			lifecycle:register({ name = "B" })
		end, "cannot register 'B' from state 'initialized'")
		lifecycle:start()
		lifecycle:stop()
	end)

	t:test("wraps phase errors with the system name and phase", function()
		local lifecycle = Lifecycle.new()
		lifecycle:register({
			name = "Broken",
			init = function()
				error("boom", 0)
			end,
		})
		local message = t:throws(function()
			lifecycle:init()
		end, "System 'Broken' failed during init: boom")
		t:isTrue(string.find(message, "Broken", 1, true) ~= nil)
	end)

	t:test("stop attempts every system and aggregates failures", function()
		local stopped = {}
		local lifecycle = Lifecycle.new()
		lifecycle:register({
			name = "A",
			start = function() end,
			stop = function()
				table.insert(stopped, "A")
				error("stop-boom", 0)
			end,
		})
		lifecycle:register({
			name = "B",
			start = function() end,
			stop = function()
				table.insert(stopped, "B")
			end,
		})
		lifecycle:init()
		lifecycle:start()
		t:throws(function()
			lifecycle:stop()
		end, "System 'A' failed during stop: stop%-boom")
		t:deepEqual(stopped, { "B", "A" })
		t:equal(lifecycle:getState(), "stopped")
	end)
end
