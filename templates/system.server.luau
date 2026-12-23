--!strict
-- Template: server system. Copy to src/server/systems/<Name>.luau and register it in
-- src/server/init.server.luau with lifecycle:register(require(script.systems.<Name>)).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)

local ExampleSystem: Lifecycle.System = {
	name = "ExampleSystem",

	init = function(context)
		-- One-time setup. Store shared references on context (e.g. context.exampleSystem = self).
		context.logger.info("ExampleSystem initialized")
	end,

	start = function(context)
		-- Start gameplay loops, connections or services here.
		context.logger.info("ExampleSystem started")
	end,

	stop = function(context)
		-- Disconnect events and release resources here.
		context.logger.info("ExampleSystem stopped")
	end,
}

return ExampleSystem
