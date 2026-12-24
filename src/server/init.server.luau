--!strict
-- Server entry point. Registers infrastructure and prototype systems and runs their lifecycle.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Logger = require(ReplicatedStorage.Shared.Core.Logger)
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local Diagnostics = require(script.systems.Diagnostics)
local TrainService = require(script.systems.TrainService)
local ExpeditionService = require(script.systems.ExpeditionService)
local AudioService = require(script.systems.AudioService)
local ProgressionService = require(script.systems.ProgressionService)
local CraftingService = require(script.systems.CraftingService)
local GardenService = require(script.systems.GardenService)
local DailyRewardService = require(script.systems.DailyRewardService)
local HarvestService = require(script.systems.HarvestService)
local SecretService = require(script.systems.SecretService)
local EventService = require(script.systems.EventService)
local QuestService = require(script.systems.QuestService)
local CreatureService = require(script.systems.CreatureService)
local BoardingService = require(script.systems.BoardingService)
local SocialService = require(script.systems.SocialService)
local UIService = require(script.systems.UIService)

local logger = Logger.new("Server")
local lifecycle = Lifecycle.new({
	logger = logger,
	placeId = game.PlaceId,
})

-- Order matters: TrainService loads player profiles first, ExpeditionService builds the world
-- and the remote guard, then Progression/Crafting/Garden/Daily register their remotes and
-- HarvestService binds its prompts to that world. SecretService, EventService, QuestService and
-- CreatureService read context.* and are reset by ExpeditionService via context.
lifecycle:register(Diagnostics)
lifecycle:register(TrainService)
lifecycle:register(ExpeditionService)
lifecycle:register(AudioService)
lifecycle:register(ProgressionService)
lifecycle:register(CraftingService)
lifecycle:register(GardenService)
lifecycle:register(DailyRewardService)
lifecycle:register(HarvestService)
lifecycle:register(SecretService)
lifecycle:register(EventService)
lifecycle:register(QuestService)
lifecycle:register(CreatureService)
lifecycle:register(BoardingService)
lifecycle:register(SocialService)
lifecycle:register(UIService)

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

-- Returned for the headless harness (a Roblox Script ignores its return value).
return lifecycle.context
