--!strict
-- Server entry point. Registers infrastructure systems and runs their lifecycle.
-- Add systems under src/server/systems and register them in the list below.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Logger = require(ReplicatedStorage.Shared.Core.Logger)
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local Diagnostics = require(script.systems.Diagnostics)

local logger = Logger.new("Server")
local lifecycle = Lifecycle.new({
	logger = logger,
	placeId = game.PlaceId,
})

lifecycle:register(Diagnostics)

local ok, err = pcall(function()
	lifecycle:init()
	lifecycle:start()
end)

if not ok then
	local message = tostring(err)
	logger.error("Server bootstrap failed", { error = message })
	error(string.format("Server bootstrap failed: %s", message), 0)
end

logger.info("Server bootstrap complete", { systems = #lifecycle:getSystems() })
