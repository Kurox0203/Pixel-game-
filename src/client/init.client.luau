--!strict
-- Client entry point. Starts the prototype controllers (train ride lock, audio, emotes), the
-- legacy screens (Train, Quêtes, Atelier/Améliorations, Bestiaire) and the phase 8 UI layer:
-- UIStateController, UILocalizationController, NotificationController, ScreenManager, the final
-- HUD and the new final screens (Menu, Inventaire, Carte, Boutique, Paramètres, Départs, Butin).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logger = require(Shared:WaitForChild("Core"):WaitForChild("Logger"))
local TrainRideController = require(script.Controllers.TrainRideController)
local AudioController = require(script.Controllers.AudioController)
local EmoteController = require(script.Controllers.EmoteController)
local UIStateController = require(script.Controllers.UIStateController)
local UILocalizationController = require(script.Controllers.UILocalizationController)
local NotificationController = require(script.Controllers.NotificationController)
local ScreenManager = require(script.Controllers.ScreenManager)
local HarvestHud = require(script.Screens.HarvestHud)
local TrainScreen = require(script.Screens.TrainScreen)
local QuestScreen = require(script.Screens.QuestScreen)
local UpgradeScreen = require(script.Screens.UpgradeScreen)
local BestiaryScreen = require(script.Screens.BestiaryScreen)

local logger = Logger.new("Client")
logger.info("Client bootstrap started", { placeId = game.PlaceId })

local rideController = TrainRideController.new()
rideController:start()

local audio = AudioController.new()
audio:start()

-- Phase 8 UI layer. Localization starts before the historical screens so they can follow
-- FR/EN switches and persist the language chosen in Settings.
local loc = UILocalizationController.new("fr")
local state = UIStateController.new()

local trainScreen = TrainScreen.new(loc)
trainScreen:start()

local questScreen = QuestScreen.new(audio, loc)
questScreen:start()

local upgradeScreen = UpgradeScreen.new(audio, loc)
upgradeScreen:start()

local bestiaryScreen = BestiaryScreen.new(audio, loc)
bestiaryScreen:start()

local emoteController = EmoteController.new(audio, loc)
emoteController:start()

local ctx: any = {
	loc = loc,
	state = state,
	audio = audio,
}
local notifications = NotificationController.new(ctx)
ctx.notifications = notifications
ctx.notify = function(text: string, kind: string?)
	notifications:push({ text = text, kind = kind or "info" })
end
state:start()
notifications:start()
local manager = ScreenManager.new(ctx, {
	legacy = {
		train = trainScreen,
		quests = questScreen,
		upgrades = upgradeScreen,
		bestiary = bestiaryScreen,
		emotes = emoteController,
	},
})
manager:start()
local hud = HarvestHud.new(ctx)
hud:start()

logger.info("Client prototype started", {
	rideController = true,
	hud = true,
	trainScreen = true,
	questScreen = true,
	upgradeScreen = true,
	bestiaryScreen = true,
	emoteController = true,
	audio = true,
	uiState = true,
	localization = state.settings.language,
	screens = 7,
})

return {
	ctx = ctx,
	manager = manager,
	state = state,
	loc = loc,
	notifications = notifications,
	hud = hud,
	audio = audio,
	trainScreen = trainScreen,
	questScreen = questScreen,
	upgradeScreen = upgradeScreen,
	bestiaryScreen = bestiaryScreen,
	emoteController = emoteController,
	rideController = rideController,
}
