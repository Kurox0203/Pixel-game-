--!strict
-- Client entry point. Starts the prototype controllers (train ride lock, HUD) and TrainScreen v0.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logger = require(Shared:WaitForChild("Core"):WaitForChild("Logger"))
local TrainRideController = require(script.Controllers.TrainRideController)
local HarvestHud = require(script.Screens.HarvestHud)
local TrainScreen = require(script.Screens.TrainScreen)

local logger = Logger.new("Client")
logger.info("Client bootstrap started", { placeId = game.PlaceId })

local rideController = TrainRideController.new()
rideController:start()

local hud = HarvestHud.new()
hud:start()

local trainScreen = TrainScreen.new()
trainScreen:start()

logger.info("Client prototype started", { rideController = true, hud = true, trainScreen = true })
