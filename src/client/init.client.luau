--!strict
-- Client entry point. Starts the prototype controllers (train ride lock, HUD) and the screens
-- (Train, Quêtes, Atelier/Améliorations/Voyages/Jardin, Bestiaire, audio).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logger = require(Shared:WaitForChild("Core"):WaitForChild("Logger"))
local TrainRideController = require(script.Controllers.TrainRideController)
local AudioController = require(script.Controllers.AudioController)
local EmoteController = require(script.Controllers.EmoteController)
local HarvestHud = require(script.Screens.HarvestHud)
local TrainScreen = require(script.Screens.TrainScreen)
local QuestScreen = require(script.Screens.QuestScreen)
local UpgradeScreen = require(script.Screens.UpgradeScreen)
local BestiaryScreen = require(script.Screens.BestiaryScreen)

local logger = Logger.new("Client")
logger.info("Client bootstrap started", { placeId = game.PlaceId })

local rideController = TrainRideController.new()
rideController:start()

local hud = HarvestHud.new()
hud:start()

local trainScreen = TrainScreen.new()
trainScreen:start()

local audio = AudioController.new()
audio:start()

local questScreen = QuestScreen.new(audio)
questScreen:start()

local upgradeScreen = UpgradeScreen.new(audio)
upgradeScreen:start()

local bestiaryScreen = BestiaryScreen.new(audio)
bestiaryScreen:start()

local emoteController = EmoteController.new(audio)
emoteController:start()

logger.info("Client prototype started", {
	rideController = true,
	hud = true,
	trainScreen = true,
	questScreen = true,
	upgradeScreen = true,
	bestiaryScreen = true,
	emoteController = true,
	audio = true,
})
