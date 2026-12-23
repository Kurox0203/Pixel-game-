--!strict
-- Client entry point. Add client systems and UI modules as children of this LocalScript
-- (src/client/...) and register them from here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logger = require(Shared:WaitForChild("Core"):WaitForChild("Logger"))

local logger = Logger.new("Client")
logger.info("Client bootstrap started", { placeId = game.PlaceId })
