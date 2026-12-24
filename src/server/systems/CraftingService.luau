--!strict
-- Crafting & unlocks system (phase 6, GDD part 2 § 6.3–6.4, part 1 § 3).
-- Handles CraftRequest, UnlockRequest and CraftSync. Instant recipes (appâts, billets,
-- décorations) apply immediately; wagons, tools, locomotive and wagon upgrades take 3 s tracked
-- by Heartbeat. The station is required (phase == "Station"). Every mutation is atomic and
-- idempotent per requestId; one job at a time per player. First craft of a recipe grants 100 XP
-- and a biome unlock grants 150 XP, both through ProgressionRules.applyXp.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local RecipeDefs = require(ReplicatedStorage.Shared.Config.RecipeDefs)
local CraftRules = require(ReplicatedStorage.Shared.Game.CraftRules)
local UnlockRules = require(ReplicatedStorage.Shared.Game.UnlockRules)
local ProgressionRules = require(ReplicatedStorage.Shared.Game.ProgressionRules)
local TrainRules = require(ReplicatedStorage.Shared.Game.TrainRules)
local TrainService = require(script.Parent.TrainService)

type PendingJob = {
	recipeId: string,
	requestId: string,
	finishAt: number,
}

export type CraftingApi = {
	requestCraft: (Player, string, string) -> any,
	requestUnlock: (Player, string) -> any,
	sync: (Player) -> (),
	getPending: (Player) -> any,
}

local CraftingService: Lifecycle.System = {
	name = "CraftingService",
}

local RECEIPT_LIMIT = 32
local PENDING_POLL_SECONDS = 0.05

CraftingService.init = function(context)
	local guard = context.guard :: any
	local logger: any = context.logger.child("Crafting")
	local connections: { RBXScriptConnection } = {}
	local audio: any = context.audio
	local pending: { [Player]: PendingJob } = {}
	local receipts: { [Player]: { [string]: any } } = {}
	local lastResults: { [Player]: any } = {}

	local function getProfile(player: Player): any
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return nil
		end
		return runtime:getProfile(TrainService.playerKey(player))
	end

	local function mutateProfile(player: Player, mutate: (any) -> ()): boolean
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return false
		end
		return runtime:updateProfile(TrainService.playerKey(player), mutate) == true
	end

	local function isAtStation(): boolean
		local expedition: any = context.expedition
		if expedition == nil then
			return false
		end
		return expedition:getPhase() == "Station"
	end

	local function loadoutLimitFor(profile: any): number
		local tier = if type(profile.locomotive) == "table" then tonumber(profile.locomotive.tier) or 0 else 0
		local ok, def = pcall(TrainRules.getTier, tier)
		if ok and type(def) == "table" and type(def.maxWagons) == "number" then
			return def.maxWagons
		end
		return TrainRules.MAX_WAGONS
	end

	local function recipeEnv(profile: any): any
		return { stationOpen = isAtStation(), loadoutLimit = loadoutLimitFor(profile) }
	end

	local function progressionSummary(profile: any): any
		local info = ProgressionRules.rankFromXp(profile.quests and profile.quests.xp or 0)
		return {
			rank = info.rank,
			rankLabel = info.label,
			xp = info.xp,
			xpIntoRank = info.xpIntoRank,
			xpForNext = info.xpForNext,
			progress = if info.maxed then 1 else (if info.xpForNext > 0 then info.xpIntoRank / info.xpForNext else 0),
			maxed = info.maxed,
			titles = if type(profile.progression) == "table" and type(profile.progression.titles) == "table"
				then profile.progression.titles
				else {},
			decorSlots = if type(profile.progression) == "table"
				then tonumber(profile.progression.decorSlots) or 0
				else 0,
			prismes = if type(profile.cosmetics) == "table"
				then math.max(0, tonumber(profile.cosmetics.prismes) or 0)
				else 0,
		}
	end

	local function buildPayload(player: Player): any
		local profile = getProfile(player)
		if profile == nil then
			return {
				stationOpen = false,
				busy = false,
				pending = nil,
				recipes = {},
				unlocks = {},
				progression = nil,
				lastResult = nil,
			}
		end
		if type(profile.progression) ~= "table" then
			ProgressionRules.ensure(profile)
		end
		local job = pending[player]
		local stationOpen = isAtStation()
		return {
			stationOpen = stationOpen,
			busy = job ~= nil,
			pending = if job ~= nil
				then {
					recipeId = job.recipeId,
					requestId = job.requestId,
					remaining = math.max(0, job.finishAt - os.clock()),
				}
				else nil,
			recipes = CraftRules.view(profile, RecipeDefs.ALL, recipeEnv(profile), RecipeDefs.itemName),
			unlocks = UnlockRules.view(profile),
			progression = progressionSummary(profile),
			lastResult = lastResults[player],
		}
	end

	local syncEvent: RemoteEvent = guard:createEvent("CraftSync")
	local syncPlayer: (Player) -> ()

	syncPlayer = function(player: Player)
		syncEvent:FireClient(player, buildPayload(player))
	end

	guard:createEvent("CraftRefresh", function(player: Player)
		local api: CraftingApi = context.crafting
		api.sync(player)
	end)

	guard:createEvent("CraftRequest", function(player: Player, recipeId: any, requestId: any)
		if type(recipeId) ~= "string" or recipeId == "" or #recipeId > 64 then
			guard:notify(player, { text = "Recette inconnue.", kind = "warn" })
			return
		end
		if type(requestId) ~= "string" or requestId == "" or #requestId > 64 then
			guard:notify(player, { text = "Requête invalide.", kind = "warn" })
			return
		end
		local api: CraftingApi = context.crafting
		api.requestCraft(player, recipeId, requestId)
	end)

	guard:createEvent("UnlockRequest", function(player: Player, biomeId: any)
		if type(biomeId) ~= "string" or biomeId == "" or #biomeId > 64 then
			guard:notify(player, { text = "Destination inconnue.", kind = "warn" })
			return
		end
		local api: CraftingApi = context.crafting
		api.requestUnlock(player, biomeId)
	end)

	local function remember(player: Player, requestId: string, result: any)
		local map = receipts[player]
		if map == nil then
			map = {}
			receipts[player] = map
		end
		map[requestId] = result
		lastResults[player] = result
		local count = 0
		for _ in map do
			count += 1
		end
		if count > RECEIPT_LIMIT then
			table.clear(map)
			map[requestId] = result
		end
	end

	local function notifyResult(player: Player, result: any)
		if result.ok then
			guard:notify(player, { text = result.message or "Fabrication réussie !", kind = "gain" })
		else
			guard:notify(player, {
				text = result.reasonText or CraftRules.reasonText(result.reason),
				kind = "warn",
			})
		end
	end

	local function finishRecipeHooks(player: Player, recipe: any)
		local output = recipe.output or {}
		if audio ~= nil then
			audio:playFor(player, "quest_claim")
		end
		local quest: any = context.quest
		if quest ~= nil then
			quest.onCrafted(player, recipe.id, recipe.category)
			if output.kind == "wagon" then
				quest.onWagonBuilt(player, output.id)
			elseif output.kind == "locomotive" then
				quest.onTierUp(player, output.tier)
			end
		end
	end

	local function applyRecipeNow(player: Player, recipe: any, requestId: string): any
		local result: any = nil
		local progression: any = nil
		mutateProfile(player, function(profile)
			if type(profile.progression) ~= "table" then
				ProgressionRules.ensure(profile)
			end
			if type(profile.crafting) ~= "table" then
				profile.crafting = {}
			end
			if type(profile.crafting.crafted) ~= "table" then
				profile.crafting.crafted = {}
			end
			local applyResult = CraftRules.apply(profile, recipe, recipeEnv(profile), RecipeDefs.itemName)
			result = applyResult
			if applyResult.ok and applyResult.firstCraft then
				progression = ProgressionRules.applyXp(profile, 100, "craft")
			end
		end)
		if result == nil then
			result = { ok = false, reason = "not_ready" }
		elseif result.ok then
			local message = string.format("Fabrication : %s", result.outputText)
			if result.firstCraft then
				message ..= " (+100 XP)"
			end
			result.message = message
		else
			result.reasonText = CraftRules.reasonText(result.reason)
		end
		result.recipeId = recipe.id
		result.requestId = requestId
		remember(player, requestId, result)
		notifyResult(player, result)
		if result.ok then
			if progression ~= nil and context.progression ~= nil then
				context.progression:announce(player, progression)
			end
			finishRecipeHooks(player, recipe)
			logger.info("Recipe crafted", { player = player.Name, recipe = recipe.id, firstCraft = result.firstCraft })
		end
		local quest: any = context.quest
		if quest ~= nil then
			quest.sync(player)
		end
		syncPlayer(player)
		return result
	end

	local function completePending(player: Player)
		local job = pending[player]
		if job == nil then
			return
		end
		pending[player] = nil
		local recipe = RecipeDefs.get(job.recipeId)
		if recipe == nil then
			local result = { ok = false, reason = "unknown_recipe", recipeId = job.recipeId, requestId = job.requestId }
			result.reasonText = CraftRules.reasonText("unknown_recipe")
			remember(player, job.requestId, result)
			notifyResult(player, result)
			syncPlayer(player)
			return
		end
		applyRecipeNow(player, recipe, job.requestId)
	end

	local api: CraftingApi = {
		requestCraft = function(player: Player, recipeId: string, requestId: string): any
			local map = receipts[player]
			if map ~= nil and map[requestId] ~= nil then
				syncPlayer(player)
				return map[requestId]
			end
			local profile = getProfile(player)
			if profile == nil then
				local result = { ok = false, reason = "not_ready", recipeId = recipeId, requestId = requestId }
				result.reasonText = "Profil indisponible."
				notifyResult(player, result)
				syncPlayer(player)
				return result
			end
			local existingJob = pending[player]
			if existingJob ~= nil then
				local result = {
					ok = false,
					busy = true,
					reason = "busy",
					reasonText = "Fabrication déjà en cours.",
					recipeId = recipeId,
					requestId = requestId,
				}
				remember(player, requestId, result)
				notifyResult(player, result)
				syncPlayer(player)
				return result
			end
			local recipe = RecipeDefs.get(recipeId)
			if recipe == nil then
				local result = { ok = false, reason = "unknown_recipe", recipeId = recipeId, requestId = requestId }
				result.reasonText = CraftRules.reasonText("unknown_recipe")
				remember(player, requestId, result)
				notifyResult(player, result)
				syncPlayer(player)
				return result
			end
			local check = CraftRules.check(profile, recipe, recipeEnv(profile), RecipeDefs.itemName)
			if not check.ok then
				local result = {
					ok = false,
					reason = check.reason,
					reasonText = CraftRules.reasonText(check.reason),
					recipeId = recipeId,
					requestId = requestId,
				}
				remember(player, requestId, result)
				notifyResult(player, result)
				syncPlayer(player)
				return result
			end
			if (recipe.duration or 0) > 0 then
				pending[player] = {
					recipeId = recipe.id,
					requestId = requestId,
					finishAt = os.clock() + recipe.duration,
				}
				guard:notify(player, {
					text = string.format("Fabrication en cours : %s (%d s).", recipe.name, recipe.duration),
					kind = "info",
				})
				syncPlayer(player)
				return { ok = true, pending = true, recipeId = recipe.id, requestId = requestId }
			end
			return applyRecipeNow(player, recipe, requestId)
		end,
		requestUnlock = function(player: Player, biomeId: string): any
			local result: any = nil
			local progression: any = nil
			local def = UnlockRules.getDef(biomeId)
			if def == nil then
				result = { ok = false, reason = "unknown_biome", reasonText = UnlockRules.REASON_TEXT.unknown_biome }
			elseif not isAtStation() then
				result = { ok = false, reason = "wrong_station", reasonText = CraftRules.reasonText("wrong_station") }
			else
				mutateProfile(player, function(profile)
					if type(profile.progression) ~= "table" then
						ProgressionRules.ensure(profile)
					end
					local unlockResult = UnlockRules.unlock(profile, biomeId)
					result = unlockResult
					if unlockResult.ok then
						progression = ProgressionRules.applyXp(profile, UnlockRules.UNLOCK_XP, "unlock")
					end
				end)
				if result == nil then
					result = { ok = false, reason = "not_ready", reasonText = "Profil indisponible." }
				elseif result.ok then
					result.message =
						string.format("Région débloquée : %s ! (+%d XP)", def.name, UnlockRules.UNLOCK_XP)
				else
					result.reasonText = UnlockRules.REASON_TEXT[result.reason] or "Déblocage impossible."
				end
			end
			logger.info("Biome unlock request", { player = player.Name, biome = biomeId, ok = result.ok })
			if result.ok then
				guard:notify(player, { text = result.message, kind = "gain" })
				if progression ~= nil and context.progression ~= nil then
					context.progression:announce(player, progression)
				end
				if audio ~= nil then
					audio:playFor(player, "quest_claim")
				end
				local quest: any = context.quest
				if quest ~= nil then
					quest.onUnlock(player, biomeId)
				end
			else
				guard:notify(player, { text = result.reasonText or "Déblocage impossible.", kind = "warn" })
			end
			syncPlayer(player)
			return result
		end,
		sync = syncPlayer,
		getPending = function(player: Player): any
			return pending[player]
		end,
	}
	context.crafting = api
	context.craftingConnections = connections

	local lastStationOpen = isAtStation()
	local pollElapsed = 0

	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt: number)
			local stepDt = math.max(0, dt)
			pollElapsed += stepDt
			if pollElapsed >= PENDING_POLL_SECONDS then
				pollElapsed = 0
				local now = os.clock()
				for player, job in pending do
					if now >= job.finishAt then
						completePending(player)
					end
				end
				local stationOpen = isAtStation()
				if stationOpen ~= lastStationOpen then
					lastStationOpen = stationOpen
					for _, player in Players:GetPlayers() do
						syncPlayer(player)
					end
				end
			end
		end)
	)

	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player: Player)
			pending[player] = nil
			receipts[player] = nil
			lastResults[player] = nil
		end)
	)

	logger.info("Crafting system initialized", { recipes = #RecipeDefs.ALL })
end

CraftingService.stop = function(context)
	local connections: { RBXScriptConnection }? = context.craftingConnections
	if connections ~= nil then
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end
	context.craftingConnections = nil
	context.crafting = nil
end

return CraftingService
