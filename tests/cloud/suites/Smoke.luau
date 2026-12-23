-- Cloud integration suite: verifies the built test place and the shared core in a real DataModel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

return function(t)
	t:test("shared modules load from the built place", function()
		local Shared = require(ReplicatedStorage.Shared)
		t:isTrue(type(Shared.Core.Logger.new) == "function")
		t:isTrue(type(Shared.Core.Signal.new) == "function")
		t:isTrue(type(Shared.Core.Lifecycle.new) == "function")
		t:isTrue(type(Shared.MapGen.generate) == "function")
	end)

	t:test("Logger, Signal and Lifecycle work inside the DataModel", function()
		local Shared = require(ReplicatedStorage.Shared)

		local entries = {}
		local logger = Shared.Core.Logger.new("CloudSmoke", {
			sink = function(entry)
				table.insert(entries, entry)
			end,
			minLevel = "DEBUG",
		})
		logger.child("child").info("hello", { value = 1 })
		t:equal(#entries, 1)
		t:equal(entries[1].scope, "CloudSmoke.child")
		t:equal(entries[1].fields.value, 1)

		local signal = Shared.Core.Signal.new()
		local calls = 0
		signal:Connect(function(amount)
			calls += amount
		end)
		signal:Fire(2)
		signal:Fire(3)
		t:equal(calls, 5)

		local order = {}
		local lifecycle = Shared.Core.Lifecycle.new({ logger = logger })
		lifecycle:register({
			name = "A",
			init = function()
				table.insert(order, "init:A")
			end,
			start = function()
				table.insert(order, "start:A")
			end,
		})
		lifecycle:register({
			name = "B",
			start = function()
				table.insert(order, "start:B")
			end,
		})
		lifecycle:init()
		lifecycle:start()
		t:deepEqual(order, { "init:A", "start:A", "start:B" })
		t:equal(lifecycle:getState(), "started")
	end)

	t:test("server modules exist in the place", function()
		local server = ServerScriptService:FindFirstChild("Server")
		t:isTrue(server ~= nil)
		t:isTrue(server:FindFirstChild("World") ~= nil)
		t:isTrue(server.World:FindFirstChild("MapBuilder") ~= nil)
		t:isTrue(server:FindFirstChild("systems") ~= nil)
	end)
end
