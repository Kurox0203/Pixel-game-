--!strict
-- Quest system v0 (phase 3, Forêt line quests 1 to 5). Hooks server events from HarvestService
-- (Harvested, ChestOpened), SecretService (SecretSolved), ExpeditionService (Boarded,
-- ExpeditionCompleted) and exposes onTamed for the future EchoService (phase 4).
-- Progress lives in profile.quests.line; XP is accumulated in profile.quests.xp (placeholder
-- until ProgressionService in phase 5). Claiming is idempotent: a claimed quest pays once.
-- Quest rewards never use the cargo capacity (GDD part 2 § 6.6).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local QuestDefs = require(ReplicatedStorage.Shared.Config.QuestDefs)
local QuestRules = require(ReplicatedStorage.Shared.Game.QuestRules)
local QuestViewModel = require(ReplicatedStorage.Shared.Game.QuestViewModel)
local TrainService = require(script.Parent.TrainService)

local DEFS = QuestDefs.FORET_LINE

export type QuestApi = {
	applyEvent: (Player, QuestRules.QuestEvent) -> { QuestRules.EventResult },
	claim: (Player, string) -> boolean,
	getLine: (Player) -> any,
	sync: (Player) -> (),
	onBoarded: (Player) -> { QuestRules.EventResult },
	onHarvest: (Player, string, number?) -> { QuestRules.EventResult },
	onChestOpened: (Player, string) -> { QuestRules.EventResult },
	onSecretSolved: (Player, string) -> { QuestRules.EventResult },
	onTamed: (Player, string?) -> { QuestRules.EventResult },
	onExpeditionCompleted: (Player) -> { QuestRules.EventResult },
}

local QuestService: Lifecycle.System = {
	name = "QuestService",
}

local RESOURCE_NAMES: { [string]: string } = {
	BoisDeSylve = "Bois de Sylve",
	Sporange = "Sporange",
	FibreDeMousse = "Fibre de Mousse",
	SeveCristalline = "Sève Cristalline",
}

local function rewardText(reward: any): string
	local parts: { string } = {}
	if reward == nil or type(reward) ~= "table" then
		return ""
	end
	if reward.toolName ~= nil then
		table.insert(parts, reward.toolName)
	end
	if type(reward.xp) == "number" and reward.xp > 0 then
		table.insert(parts, string.format("+%d XP", reward.xp))
	end
	if type(reward.resources) == "table" then
		for resourceId, amount in reward.resources do
			local label = RESOURCE_NAMES[resourceId] or resourceId
			table.insert(parts, string.format("%s +%d", label, amount))
		end
	end
	if type(reward.baits) == "table" then
		for _, amount in reward.baits do
			table.insert(parts, string.format("Appât de Sylve ×%d", amount))
		end
	end
	if type(reward.seeds) == "table" then
		for seedId in reward.seeds do
			if seedId == "GraineDeSylve" then
				table.insert(parts, "Graine de Sylve")
			else
				table.insert(parts, seedId)
			end
		end
	end
	if type(reward.blueprints) == "table" then
		for blueprintId in reward.blueprints do
			table.insert(parts, "Plan " .. tostring(blueprintId))
		end
	end
	if type(reward.title) == "string" and reward.title ~= "" then
		table.insert(parts, string.format("Titre « %s »", reward.title))
	end
	return table.concat(parts, ", ")
end

local function applyReward(profile: any, reward: any)
	if type(reward) ~= "table" then
		return
	end
	if type(reward.toolTier) == "number" then
		profile.items.toolTier = math.max(tonumber(profile.items.toolTier) or 0, reward.toolTier)
	end
	if type(reward.xp) == "number" and reward.xp > 0 then
		profile.quests.xp = (tonumber(profile.quests.xp) or 0) + reward.xp
	end
	if type(reward.resources) == "table" then
		for resourceId, amount in reward.resources do
			if profile.resources[resourceId] ~= nil and type(amount) == "number" and amount > 0 then
				profile.resources[resourceId] = (tonumber(profile.resources[resourceId]) or 0) + amount
			end
		end
	end
	if type(reward.baits) == "table" then
		for baitId, amount in reward.baits do
			if type(amount) == "number" and amount > 0 then
				profile.items.baits[baitId] = (tonumber(profile.items.baits[baitId]) or 0) + amount
			end
		end
	end
	if type(reward.seeds) == "table" then
		for seedId, owned in reward.seeds do
			if owned then
				profile.items.seeds[seedId] = true
			end
		end
	end
	if type(reward.blueprints) == "table" then
		for blueprintId, owned in reward.blueprints do
			if owned then
				profile.items.blueprints[blueprintId] = true
			end
		end
	end
	if type(reward.title) == "string" and reward.title ~= "" then
		profile.cosmetics.title = reward.title
	end
end

QuestService.init = function(context)
	local guard = context.guard :: any
	local logger: any = context.logger.child("Quest")
	local connections: { RBXScriptConnection } = {}

	local function mutateProfile(player: Player, mutate: (any) -> ()): boolean
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return false
		end
		return runtime:updateProfile(TrainService.playerKey(player), mutate) == true
	end

	local function ensureQuests(profile: any)
		if type(profile.quests) ~= "table" then
			profile.quests = { line = {}, side = {}, daily = { dayKey = "", entries = {} } }
		end
		if type(profile.quests.line) ~= "table" then
			profile.quests.line = {}
		end
		QuestRules.normalize(profile.quests.line, DEFS)
	end

	local audio: any = context.audio
	local syncEvent: RemoteEvent = guard:createEvent("QuestSync")
	local syncPlayer: (Player) -> ()

	local function buildPayload(player: Player): any
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return QuestViewModel.buildPayload({}, DEFS, 0, rewardText)
		end
		local profile = runtime:getProfile(TrainService.playerKey(player))
		if profile == nil then
			return QuestViewModel.buildPayload({}, DEFS, 0, rewardText)
		end
		ensureQuests(profile)
		return QuestViewModel.buildPayload(
			profile.quests.line,
			DEFS,
			math.max(0, tonumber(profile.quests.xp) or 0),
			rewardText
		)
	end

	syncPlayer = function(player: Player)
		if syncEvent ~= nil then
			syncEvent:FireClient(player, buildPayload(player))
		end
	end

	guard:createEvent("QuestRequest", function(player: Player)
		syncPlayer(player)
	end)

	local function applyEvent(player: Player, event: QuestRules.QuestEvent): { QuestRules.EventResult }
		local results: { QuestRules.EventResult } = {}
		mutateProfile(player, function(profile)
			ensureQuests(profile)
			results = QuestRules.applyEvent(profile.quests.line, DEFS, event)
		end)
		for _, result in results do
			if result.completedNow then
				guard:notify(player, {
					text = string.format("Quête terminée : %s — à réclamer !", result.name),
					kind = "gain",
				})
				if audio ~= nil then
					audio:playFor(player, "quest_complete")
				end
				logger.info("Quest completed", { player = player.Name, quest = result.questId })
			end
		end
		if #results > 0 then
			syncPlayer(player)
		end
		return results
	end

	local function claim(player: Player, questId: string): boolean
		local claimResult: QuestRules.ClaimResult? = nil
		mutateProfile(player, function(profile)
			ensureQuests(profile)
			local result = QuestRules.claim(profile.quests.line, DEFS, questId)
			claimResult = result
			if result.ok then
				applyReward(profile, result.reward)
			end
		end)
		local result = claimResult
		if result == nil then
			guard:notify(player, { text = "Profil indisponible.", kind = "warn" })
			return false
		end
		if not result.ok then
			local reason = result.reason or "unknown"
			if reason == "already_claimed" then
				guard:notify(player, { text = "Quête déjà réclamée.", kind = "info" })
			elseif reason == "not_complete" then
				guard:notify(player, { text = "Quête pas encore terminée.", kind = "warn" })
			elseif reason == "locked" then
				guard:notify(player, { text = "Quête verrouillée.", kind = "info" })
			else
				guard:notify(player, { text = "Quête inconnue.", kind = "warn" })
			end
			syncPlayer(player)
			return false
		end
		local text = string.format("Quête réclamée : %s — %s.", tostring(result.name), rewardText(result.reward))
		local nextQuest: any = result.nextUnlocked
		if nextQuest ~= nil then
			local nextName = tostring(nextQuest.name)
			text ..= string.format(" Nouvelle quête : %s.", nextName)
		end
		guard:notify(player, { text = text, kind = "gain" })
		if audio ~= nil then
			audio:playFor(player, "quest_claim")
		end
		logger.info("Quest claimed", { player = player.Name, quest = result.questId })
		syncPlayer(player)
		return true
	end

	guard:createEvent("QuestClaim", function(player: Player, questId: any)
		if type(questId) ~= "string" or questId == "" or #questId > 64 then
			guard:notify(player, { text = "Quête inconnue.", kind = "warn" })
			return
		end
		claim(player, questId)
	end)

	local function getLine(player: Player): any
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return nil
		end
		local profile = runtime:getProfile(TrainService.playerKey(player))
		if profile == nil then
			return nil
		end
		ensureQuests(profile)
		return profile.quests.line
	end

	local api: QuestApi = {
		applyEvent = applyEvent,
		claim = claim,
		getLine = getLine,
		sync = syncPlayer,
		onBoarded = function(player: Player): { QuestRules.EventResult }
			return applyEvent(player, { kind = "board", amount = 1 })
		end,
		onHarvest = function(player: Player, resourceId: string, amount: number?): { QuestRules.EventResult }
			return applyEvent(player, { kind = "harvest", resourceId = resourceId, amount = amount or 1 })
		end,
		onChestOpened = function(player: Player, chestId: string): { QuestRules.EventResult }
			return applyEvent(player, { kind = "chest", chestId = chestId, amount = 1 })
		end,
		onSecretSolved = function(player: Player, biomeId: string): { QuestRules.EventResult }
			return applyEvent(player, { kind = "secret", biomeId = biomeId, amount = 1 })
		end,
		onTamed = function(player: Player, _echoId: string?): { QuestRules.EventResult }
			return applyEvent(player, { kind = "tame", amount = 1 })
		end,
		onExpeditionCompleted = function(player: Player): { QuestRules.EventResult }
			return applyEvent(player, { kind = "expedition", amount = 1 })
		end,
	}
	context.quest = api
	context.questConnections = connections

	-- Normalize the line of every player already in game (players joining later get normalized on
	-- their first event or claim, since getLine/applyEvent/claim call ensureQuests).
	for _, player in Players:GetPlayers() do
		mutateProfile(player, ensureQuests)
	end
	logger.info("Quest system initialized", { quests = #DEFS })
end

QuestService.stop = function(context)
	local connections: { RBXScriptConnection }? = context.questConnections
	if connections ~= nil then
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end
	context.questConnections = nil
	context.quest = nil
end

return QuestService
