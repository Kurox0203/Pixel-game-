--!strict
-- Quest system (phase 6): 12-line quest, 5 side quests and 3 daily quests picked from an
-- 8-quest pool (UTC day). Hooks server events from HarvestService, SecretService,
-- ExpeditionService, CreatureService, EventService, CraftingService and GardenService.
-- Progress lives in profile.quests.line / side / daily; XP goes through
-- ProgressionRules.applyXp into profile.quests.xp (single ledger, ranks 1..30).
-- Claiming is idempotent: a claimed quest pays once. Quest rewards bypass cargo capacity.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local QuestDefs = require(ReplicatedStorage.Shared.Config.QuestDefs)
local RecipeDefs = require(ReplicatedStorage.Shared.Config.RecipeDefs)
local QuestRules = require(ReplicatedStorage.Shared.Game.QuestRules)
local QuestViewModel = require(ReplicatedStorage.Shared.Game.QuestViewModel)
local ProgressionRules = require(ReplicatedStorage.Shared.Game.ProgressionRules)
local DailyQuestRules = require(ReplicatedStorage.Shared.Game.DailyQuestRules)
local GardenRules = require(ReplicatedStorage.Shared.Game.GardenRules)
local UnlockRules = require(ReplicatedStorage.Shared.Game.UnlockRules)
local TrainService = require(script.Parent.TrainService)

local LINE = QuestDefs.LINE
local SIDE = QuestDefs.SIDE
local DAILY_POOL = QuestDefs.DAILY_POOL

export type QuestApi = {
	applyEvent: (Player, QuestRules.QuestEvent) -> { QuestRules.EventResult },
	claim: (Player, string) -> boolean,
	getLine: (Player) -> any,
	getView: (self: QuestApi, Player) -> any,
	sync: (Player) -> (),
	onBoarded: (Player) -> { QuestRules.EventResult },
	onHarvest: (Player, string, number?) -> { QuestRules.EventResult },
	onChestOpened: (Player, string) -> { QuestRules.EventResult },
	onSecretSolved: (Player, string) -> { QuestRules.EventResult },
	onTamed: (Player, string?) -> { QuestRules.EventResult },
	onExpeditionCompleted: (Player) -> { QuestRules.EventResult },
	onCrafted: (Player, string, string?) -> { QuestRules.EventResult },
	onWagonBuilt: (Player, string) -> { QuestRules.EventResult },
	onTierUp: (Player, number) -> { QuestRules.EventResult },
	onUnlock: (Player, string) -> { QuestRules.EventResult },
	onBaitPlaced: (Player) -> { QuestRules.EventResult },
	onRareHarvest: (Player) -> { QuestRules.EventResult },
	onGardenHarvest: (Player, number?) -> { QuestRules.EventResult },
	onEventSuccess: (Player) -> { QuestRules.EventResult },
	onDiscovered: (Player, string, boolean?) -> { QuestRules.EventResult },
	onChromaTamed: (Player) -> { QuestRules.EventResult },
	onHeart: (Player) -> { QuestRules.EventResult },
}

local QuestService: Lifecycle.System = {
	name = "QuestService",
}

local RESOURCE_NAMES: { [string]: string } = {
	BoisDeSylve = "Bois de Sylve",
	Sporange = "Sporange",
	FibreDeMousse = "Fibre de Mousse",
	SeveCristalline = "Sève Cristalline",
	SableDeVerre = "Sable de Verre",
	EclatDAmbre = "Éclat d'Ambre",
	EclatDeQuartz = "Éclat de Quartz",
	CoeurDeSoleil = "Cœur de Soleil",
	GlaceBleue = "Glace Bleue",
	NeigeTassee = "Neige Tassée",
	MineraiDeGivre = "Minerai de Givre",
	EclatDAurore = "Éclat d'Aurore",
	BoisFlottant = "Bois Flottant",
	PlumeDeNuage = "Plume de Nuage",
	EtherLeger = "Éther Léger",
	EclatDEtoile = "Éclat d'Étoile",
	Basalte = "Basalte",
	Soufre = "Soufre",
	BraiseVive = "Braise Vive",
	CoeurDeMagma = "Cœur de Magma",
}

local BAIT_NAMES: { [string]: string } = {
	AppatDeSylve = "Appât de Sylve",
	AppatMineral = "Appât Minéral",
	AppatDeGivre = "Appât Givré",
	AppatDEther = "Appât d'Éther",
	AppatDeBraise = "Appât de Braise",
	AppatRoyalDeSylve = "Appât Royal de Sylve",
	AppatRoyalMineral = "Appât Royal Minéral",
}

local BLUEPRINT_NAMES: { [string]: string } = {
	Stockage = "Plan Stockage",
	Laboratoire = "Plan Laboratoire",
	Jardin = "Plan Jardin",
	Exposition = "Plan Exposition",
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
	if type(reward.prismes) == "number" and reward.prismes > 0 then
		table.insert(parts, string.format("+%d Prismes", reward.prismes))
	end
	if type(reward.resources) == "table" then
		for resourceId, amount in reward.resources do
			local label = RESOURCE_NAMES[resourceId] or resourceId
			table.insert(parts, string.format("%s +%d", label, amount))
		end
	end
	if type(reward.baits) == "table" then
		for baitId, amount in reward.baits do
			local label = BAIT_NAMES[baitId] or "Appât"
			table.insert(parts, string.format("%s ×%d", label, amount))
		end
	end
	if type(reward.seeds) == "table" then
		for seedId in reward.seeds do
			table.insert(parts, RecipeDefs.itemName(seedId))
		end
	end
	if type(reward.blueprints) == "table" then
		for blueprintId in reward.blueprints do
			table.insert(parts, BLUEPRINT_NAMES[blueprintId] or ("Plan " .. tostring(blueprintId)))
		end
	end
	if type(reward.decor) == "string" and reward.decor ~= "" then
		table.insert(parts, "Décor " .. RecipeDefs.itemName(reward.decor))
	end
	if type(reward.skin) == "string" and reward.skin ~= "" then
		table.insert(parts, "Skin " .. tostring(reward.skin))
	end
	if type(reward.consumable) == "table" then
		local c = reward.consumable
		local label = BAIT_NAMES[c.id] or RecipeDefs.itemName(tostring(c.id))
		table.insert(parts, string.format("%s ×%d", label, tonumber(c.amount) or 1))
	end
	if type(reward.title) == "string" and reward.title ~= "" then
		table.insert(parts, string.format("Titre « %s »", reward.title))
	end
	return table.concat(parts, ", ")
end

local function ensureCosmetics(profile: any)
	if type(profile.cosmetics) ~= "table" then
		profile.cosmetics = { prismes = 0, owned = {}, title = "" }
	end
	if type(profile.cosmetics.owned) ~= "table" then
		profile.cosmetics.owned = {}
	end
	if type(profile.cosmetics.prismes) ~= "number" then
		profile.cosmetics.prismes = 0
	end
end

-- Applies a quest reward to the profile (inside a mutation). XP goes through
-- ProgressionRules.applyXp; returns the XP summary for ProgressionService.announce.
local function applyReward(profile: any, reward: any): any
	if type(reward) ~= "table" then
		return nil
	end
	ensureCosmetics(profile)
	if type(profile.items) ~= "table" then
		profile.items = { toolTier = 0, baits = {}, seeds = {}, blueprints = {}, cores = {} }
	end
	if type(profile.items.baits) ~= "table" then
		profile.items.baits = {}
	end
	if type(profile.items.seeds) ~= "table" then
		profile.items.seeds = {}
	end
	if type(profile.items.blueprints) ~= "table" then
		profile.items.blueprints = {}
	end
	if type(profile.resources) ~= "table" then
		profile.resources = {}
	end
	if type(profile.appearance) ~= "table" then
		profile.appearance = { palettes = {}, patterns = {}, toppers = {}, decor = {} }
	end
	if type(profile.appearance.decor) ~= "table" then
		profile.appearance.decor = {}
	end
	ProgressionRules.ensure(profile)
	if type(reward.toolTier) == "number" then
		profile.items.toolTier = math.max(tonumber(profile.items.toolTier) or 0, reward.toolTier)
	end
	if type(reward.resources) == "table" then
		for resourceId, amount in reward.resources do
			if type(amount) == "number" and amount > 0 then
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
				GardenRules.addSeeds(profile, seedId, 1)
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
	if type(reward.decor) == "string" and reward.decor ~= "" then
		profile.cosmetics.owned[reward.decor] = true
		profile.appearance.decor[reward.decor] = true
	end
	if type(reward.skin) == "string" and reward.skin ~= "" then
		profile.cosmetics.owned[reward.skin] = true
		if type(profile.locomotive) == "table" then
			profile.locomotive.skin = reward.skin
		end
	end
	if type(reward.consumable) == "table" then
		local c = reward.consumable
		local amount = math.max(1, math.floor(tonumber(c.amount) or 1))
		if c.kind == "bait" and type(c.id) == "string" then
			profile.items.baits[c.id] = (tonumber(profile.items.baits[c.id]) or 0) + amount
		elseif c.kind == "seed" and type(c.id) == "string" then
			GardenRules.addSeeds(profile, c.id, amount)
		end
	end
	if type(reward.prismes) == "number" and reward.prismes > 0 then
		profile.cosmetics.prismes = (tonumber(profile.cosmetics.prismes) or 0) + reward.prismes
	end
	if type(reward.title) == "string" and reward.title ~= "" then
		profile.cosmetics.title = reward.title
		if type(profile.progression) == "table" and type(profile.progression.titles) == "table" then
			profile.progression.titles[reward.title] = true
		end
	end
	if type(reward.xp) == "number" and reward.xp > 0 then
		return ProgressionRules.applyXp(profile, reward.xp, "quest")
	end
	return nil
end

QuestService.init = function(context)
	local guard = context.guard :: any
	local logger: any = context.logger.child("Quest")
	local audio: any = context.audio

	local function nowSeconds(): number
		if type(context.clock) == "function" then
			local ok, value = pcall(context.clock)
			if ok and type(value) == "number" then
				return value
			end
		end
		return os.time()
	end

	local function mutateProfile(player: Player, mutate: (any) -> ()): boolean
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return false
		end
		return runtime:updateProfile(TrainService.playerKey(player), mutate) == true
	end

	local function ensureQuests(profile: any): { any }
		if type(profile.quests) ~= "table" then
			profile.quests = { line = {}, side = {}, daily = { dayKey = "", entries = {} }, xp = 0 }
		end
		if type(profile.quests.line) ~= "table" then
			profile.quests.line = {}
		end
		if type(profile.quests.side) ~= "table" then
			profile.quests.side = {}
		end
		if type(profile.quests.daily) ~= "table" then
			profile.quests.daily = { dayKey = "", entries = {} }
		end
		if type(profile.quests.daily.entries) ~= "table" then
			profile.quests.daily.entries = {}
		end
		ProgressionRules.ensure(profile)
		QuestRules.normalize(profile.quests.line, LINE)
		QuestRules.normalizeIndependent(profile.quests.side, SIDE)
		local dayNumber = DailyQuestRules.dayKey(nowSeconds())
		local dayKey = string.format("D%d", dayNumber)
		local dailyDefs = DailyQuestRules.pickForDay(dayNumber, DAILY_POOL)
		DailyQuestRules.normalize(profile.quests.daily, dayKey, dailyDefs)
		return dailyDefs
	end

	local function progressionSummary(profile: any): any
		local progression = ProgressionRules.ensure(profile)
		local info = ProgressionRules.rankInfo(profile)
		return {
			rank = info.rank,
			rankLabel = info.label,
			xp = info.xp,
			xpIntoRank = info.xpIntoRank,
			xpForNext = info.xpForNext,
			progress = if info.maxed then 1 else (if info.xpForNext > 0 then info.xpIntoRank / info.xpForNext else 0),
			maxed = info.maxed,
			titles = if progression ~= nil then progression.titles else {},
			decorSlots = if progression ~= nil then progression.decorSlots else 0,
			prismes = if type(profile.cosmetics) == "table"
				then math.max(0, tonumber(profile.cosmetics.prismes) or 0)
				else 0,
		}
	end

	local syncEvent: RemoteEvent = guard:createEvent("QuestSync")
	local syncPlayer: (Player) -> ()

	local function buildPayload(player: Player): any
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return QuestViewModel.buildPayload({}, LINE, 0, rewardText)
		end
		local profile = runtime:getProfile(TrainService.playerKey(player))
		if profile == nil then
			return QuestViewModel.buildPayload({}, LINE, 0, rewardText)
		end
		local dailyDefs = ensureQuests(profile)
		local xp = math.max(0, tonumber(profile.quests.xp) or 0)
		local payload = QuestViewModel.buildPayload(profile.quests.line, LINE, xp, rewardText)
		local sidePayload = QuestViewModel.buildPayload(profile.quests.side, SIDE, 0, rewardText)
		local dailyPayload = QuestViewModel.buildPayload(profile.quests.daily.entries, dailyDefs, 0, rewardText)
		payload.side = sidePayload.quests
		payload.daily = dailyPayload.quests
		payload.dailyDayKey = tostring(profile.quests.daily.dayKey or "")
		local progression = progressionSummary(profile)
		payload.rank = progression.rank
		payload.rankLabel = progression.rankLabel
		payload.rankProgress = progression.progress
		payload.xpIntoRank = progression.xpIntoRank
		payload.xpForNext = progression.xpForNext
		payload.prismes = progression.prismes
		payload.titles = progression.titles
		payload.decorSlots = progression.decorSlots
		return payload
	end

	syncPlayer = function(player: Player)
		syncEvent:FireClient(player, buildPayload(player))
	end

	guard:createEvent("QuestRequest", function(player: Player)
		syncPlayer(player)
	end)

	local function applyEventInternal(player: Player, event: QuestRules.QuestEvent): { QuestRules.EventResult }
		local lineResults: { QuestRules.EventResult } = {}
		local allResults: { QuestRules.EventResult } = {}
		mutateProfile(player, function(profile)
			local dailyDefs = ensureQuests(profile)
			lineResults = QuestRules.applyEvent(profile.quests.line, LINE, event)
			local sideResults = QuestRules.applyEvent(profile.quests.side, SIDE, event)
			local dailyResults = QuestRules.applyEvent(profile.quests.daily.entries, dailyDefs, event)
			for _, result in lineResults do
				table.insert(allResults, result)
			end
			for _, result in sideResults do
				table.insert(allResults, result)
			end
			for _, result in dailyResults do
				table.insert(allResults, result)
			end
		end)
		for _, result in allResults do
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
		if #allResults > 0 then
			syncPlayer(player)
		end
		return lineResults
	end

	local function applyEvent(player: Player, event: QuestRules.QuestEvent): { QuestRules.EventResult }
		return applyEventInternal(player, event)
	end

	local reconcileState: (Player) -> ()

	local function claim(player: Player, questId: string): boolean
		local claimResult: QuestRules.ClaimResult? = nil
		local progression: any = nil
		local claimedKind = "line"
		mutateProfile(player, function(profile)
			local dailyDefs = ensureQuests(profile)
			local result = QuestRules.claim(profile.quests.line, LINE, questId)
			if not result.ok and result.reason == "unknown" then
				result = QuestRules.claim(profile.quests.side, SIDE, questId)
				claimedKind = "side"
			end
			if not result.ok and result.reason == "unknown" then
				result = QuestRules.claim(profile.quests.daily.entries, dailyDefs, questId)
				claimedKind = "daily"
			end
			claimResult = result
			if result.ok then
				progression = applyReward(profile, result.reward)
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
		if progression ~= nil and context.progression ~= nil then
			context.progression:announce(player, progression)
		end
		logger.info("Quest claimed", { player = player.Name, quest = result.questId, kind = claimedKind })
		if claimedKind == "line" then
			reconcileState(player)
		end
		syncPlayer(player)
		return true
	end

	-- Re-applies state-based objectives (tier, wagons, unlocked biomes) to active line quests so a
	-- newly unlocked quest cannot be stuck when its condition was already met before it unlocked.
	reconcileState = function(player: Player)
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return
		end
		local profile = runtime:getProfile(TrainService.playerKey(player))
		if profile == nil then
			return
		end
		ensureQuests(profile)
		local tier = if type(profile.locomotive) == "table"
			then math.floor(tonumber(profile.locomotive.tier) or 0)
			else 0
		if tier > 0 then
			applyEventInternal(player, { kind = "tier", amount = tier })
		end
		for _, wagonId in { "stockage", "laboratoire", "jardin", "exposition" } do
			local wagon = profile.wagons and profile.wagons[wagonId]
			if type(wagon) == "table" and wagon.owned == true then
				applyEventInternal(player, { kind = "wagon", wagonId = wagonId, amount = 1 })
			end
		end
		for _, def in UnlockRules.BIOMES do
			if UnlockRules.isUnlocked(profile, def.id) then
				applyEventInternal(player, { kind = "unlock", biomeId = def.id, amount = 1 })
			end
		end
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
		getView = function(_self: QuestApi, player: Player): any
			return buildPayload(player)
		end,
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
			local results = applyEvent(player, { kind = "expedition", amount = 1 })
			local progression: any = context.progression
			if progression ~= nil then
				progression:addXp(player, 40, "expedition")
			end
			return results
		end,
		onCrafted = function(player: Player, recipeId: string, _category: string?): { QuestRules.EventResult }
			return applyEvent(player, { kind = "craft", recipeId = recipeId, amount = 1 })
		end,
		onWagonBuilt = function(player: Player, wagonId: string): { QuestRules.EventResult }
			return applyEvent(player, { kind = "wagon", wagonId = wagonId, amount = 1 })
		end,
		onTierUp = function(player: Player, tier: number): { QuestRules.EventResult }
			return applyEvent(player, { kind = "tier", amount = tier })
		end,
		onUnlock = function(player: Player, biomeId: string): { QuestRules.EventResult }
			return applyEvent(player, { kind = "unlock", biomeId = biomeId, amount = 1 })
		end,
		onBaitPlaced = function(player: Player): { QuestRules.EventResult }
			return applyEvent(player, { kind = "bait", amount = 1 })
		end,
		onRareHarvest = function(player: Player): { QuestRules.EventResult }
			return applyEvent(player, { kind = "rare_harvest", amount = 1 })
		end,
		onGardenHarvest = function(player: Player, amount: number?): { QuestRules.EventResult }
			return applyEvent(player, { kind = "garden", amount = amount or 1 })
		end,
		onEventSuccess = function(player: Player): { QuestRules.EventResult }
			return applyEvent(player, { kind = "event", amount = 1 })
		end,
		onDiscovered = function(player: Player, _speciesId: string, _chroma: boolean?): { QuestRules.EventResult }
			return applyEvent(player, { kind = "discover", amount = 1 })
		end,
		onChromaTamed = function(player: Player): { QuestRules.EventResult }
			return applyEvent(player, { kind = "chroma_tame", amount = 1 })
		end,
		onHeart = function(player: Player): { QuestRules.EventResult }
			return applyEvent(player, { kind = "heart", amount = 1 })
		end,
	}
	context.quest = api
	context.questConnections = {}

	-- Normalize every player already in game once the runtime is populated.
	for _, player in Players:GetPlayers() do
		mutateProfile(player, function(profile)
			ensureQuests(profile)
		end)
	end
	logger.info("Quest system initialized", { line = #LINE, side = #SIDE, dailyPool = #DAILY_POOL })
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
