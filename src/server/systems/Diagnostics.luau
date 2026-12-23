--!strict
-- Infrastructure system: logs startup context. Add gameplay systems next to this file
-- and register them in src/server/init.server.luau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)

local Diagnostics: Lifecycle.System = {
	name = "Diagnostics",

	init = function(context)
		context.logger.info("Diagnostics system initialized", {
			placeId = game.PlaceId,
			jobId = game.JobId,
			studio = RunService:IsStudio(),
		})
	end,

	start = function(context)
		context.logger.info("Diagnostics system started")
	end,

	stop = function(context)
		context.logger.info("Diagnostics system stopped")
	end,
}

return Diagnostics
