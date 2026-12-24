--!strict
-- UI snapshot and request system (phase 8, GDD part 4 § 10): exposes a read-only snapshot of
-- the player's profile for all client screens (inventory, map, shop, settings, departure board,
-- loot), persists UI settings and tracked quest immediately, opens Roblox purchase prompts for
-- cosmetic-only shop items and equips owned cosmetics.
-- Remotes: UiSync (S→C), UiRequest, UiUpdate, ShopRequest, ShopEquip (C→S).

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local SettingsRules = require(ReplicatedStorage.Shared.UI.SettingsRules)
local ShopDefs = require(ReplicatedStorage.Shared.UI.ShopDefs)
local ProgressionRules = require(ReplicatedStorage.Shared.Game.ProgressionRules)
local TrainRules = require(ReplicatedStorage.Shared.Game.TrainRules)
local HarvestRules = require(ReplicatedStorage.Shared.Game.HarvestRules)
local TrainService = require(script.Parent.TrainService)

export type UIApi = {
	getSnapshot: (self: UIApi, player: Player) -> any,
	sync: (self: UIApi, player: Player) -> (),
}

local UIService: Lifecycle.System = {
	name = "UIService",
}

local function copyMap(source: any): { [any]: any }
	local out: { [any]: any } = {}
	if type(source) == "table" then
		for key, value in source do
			out[key] = value
		end
	end
	return out
end

local function copyList(source: any): { any }
	local out: { any } = {}
	if type(source) == "table" then
		for _, value in source do
			table.insert(out, value)
		end
	end
	return out
end

UIService.init = function(context)
	local guard: any = context.guard
	local logger: any = context.logger.child("UI")
	local connections: { RBXScriptConnection } = {}
	local joinedAt: { [Player]: number } = {}

	local function nowSeconds(): number
		if type(context.clock) == "function" then
			local ok, value = pcall(context.clock)
			if ok and type(value) == "number" then
				return value
			end
		end
		return os.time()
	end

	local function getProfile(player: Player): any
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return nil
		end
		return runtime:getProfile(TrainService.playerKey(player))
	end

	local function updateProfile(player: Player, mutate: (any) -> ()): boolean
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return false
		end
		return runtime:updateProfile(TrainService.playerKey(player), mutate) == true
	end

	local function convoySnapshot(player: Player): any
		local expedition: any = context.expedition
		local boarding: any = context.boarding
		local stateFolder: any = context.stateFolder
		local phase = "Station"
		if expedition ~= nil then
			phase = expedition:getPhase()
		end
		local names: { string } = {}
		local status: any = nil
		if boarding ~= nil then
			status = boarding:getStatus()
			for _, member in boarding:getMembers() do
				table.insert(names, member.Name)
			end
		end
		local countdown = 0
		local returnEta = 0
		local emergencyCountdown = 0
		if stateFolder ~= nil then
			countdown = tonumber(stateFolder:GetAttribute("Countdown")) or 0
			returnEta = tonumber(stateFolder:GetAttribute("ReturnEta")) or 0
			emergencyCountdown = tonumber(stateFolder:GetAttribute("EmergencyCountdown")) or 0
		end
		local isChief = false
		if boarding ~= nil then
			isChief = boarding:isChief(player) == true
		end
		return {
			phase = phase,
			biomeId = if status ~= nil then status.biomeId else "Foret",
			biomeName = if status ~= nil then status.biomeName else "Forêt de Sylve",
			chiefName = if status ~= nil then status.chiefName else "",
			members = if status ~= nil then status.members else 0,
			passengers = if status ~= nil then status.passengers else 0,
			bonusPercent = if status ~= nil then status.bonusPercent else 0,
			countdown = math.max(0, countdown),
			returnEta = math.max(0, returnEta),
			emergencyCountdown = math.max(0, emergencyCountdown),
			memberList = names,
			isChief = isChief,
			isMember = if boarding ~= nil then boarding:isMember(player) == true else false,
		}
	end

	local function buildSnapshot(player: Player): any
		local profile = getProfile(player)
		if type(profile) ~= "table" then
			return {
				loaded = false,
				profile = { name = player.Name, userId = player.UserId, playtime = 0 },
				convoy = convoySnapshot(player),
			}
		end
		local ui = SettingsRules.ensure(profile)
		local runtime: any = context.trainRuntime
		local trainData = if runtime ~= nil then runtime:getTrain(TrainService.playerKey(player)) else nil
		local stats = TrainRules.computeStats(trainData)
		local progression = ProgressionRules.rankInfo(profile)
		local cosmetics = if type(profile.cosmetics) == "table" then profile.cosmetics else {}
		local equipped = copyMap(cosmetics.equipped)
		if type(equipped.title) ~= "string" or equipped.title == "" then
			equipped.title = if type(cosmetics.title) == "string" then cosmetics.title else ""
		end
		local items = if type(profile.items) == "table" then profile.items else {}
		local resources = copyMap(profile.resources)
		local questView: any = nil
		local quest: any = context.quest
		if quest ~= nil then
			local getView = quest.getView
			if type(getView) == "function" then
				local ok, view = pcall(getView, quest, player)
				if ok then
					questView = view
				end
			end
		end
		local joined = joinedAt[player] or nowSeconds()
		local playtime = math.max(0, math.floor(nowSeconds() - joined))
		return {
			loaded = true,
			profile = {
				name = if type(player.DisplayName) == "string" and player.DisplayName ~= ""
					then player.DisplayName
					else player.Name,
				userId = player.UserId,
				playtime = playtime,
				rank = progression.rank,
				rankLabel = progression.label,
			},
			cargo = {
				used = HarvestRules.totalCargo(profile),
				capacity = stats.cargoCapacity,
			},
			resources = resources,
			items = {
				toolTier = math.max(0, math.floor(tonumber(items.toolTier) or 0)),
				baits = copyMap(items.baits),
				seeds = copyMap(items.seeds),
				blueprints = copyMap(items.blueprints),
				cores = copyMap(items.cores),
			},
			cosmetics = {
				prismes = math.max(0, math.floor(tonumber(cosmetics.prismes) or 0)),
				owned = copyMap(cosmetics.owned),
				title = if type(cosmetics.title) == "string" then cosmetics.title else "",
				equipped = equipped,
			},
			progression = {
				rank = progression.rank,
				rankLabel = progression.label,
				xp = progression.xp,
				xpIntoRank = progression.xpIntoRank,
				xpForNext = progression.xpForNext,
				maxed = progression.maxed,
				progress = if progression.maxed
					then 1
					elseif progression.xpForNext > 0 then progression.xpIntoRank / progression.xpForNext
					else 0,
				titles = copyMap(if type(profile.progression) == "table" then profile.progression.titles else nil),
				decorSlots = if type(profile.progression) == "table"
					then math.max(0, math.floor(tonumber(profile.progression.decorSlots) or 0))
					else 0,
			},
			unlocks = {
				biomes = copyMap(if type(profile.unlocks) == "table" then profile.unlocks.biomes else nil),
				tickets = copyMap(if type(profile.unlocks) == "table" then profile.unlocks.tickets else nil),
			},
			train = {
				tier = stats.tier,
				tierName = stats.tierName,
				maxWagons = stats.maxWagons,
				wagonCount = stats.wagonCount,
				cargoCapacity = stats.cargoCapacity,
				yieldBonusPercent = stats.yieldBonusPercent,
				travelFactor = stats.travelFactor,
				loadout = copyList(if type(trainData) == "table" then trainData.loadout else nil),
			},
			stats = copyMap(profile.stats),
			settings = SettingsRules.publicSettings(ui),
			trackedQuest = ui.trackedQuestId,
			quests = questView,
			convoy = convoySnapshot(player),
		}
	end

	local syncEvent: RemoteEvent = guard:createEvent("UiSync")

	local syncPlayer: (Player) -> ()
	syncPlayer = function(player: Player)
		syncEvent:FireClient(player, buildSnapshot(player))
	end

	guard:createEvent("UiRequest", function(player: Player)
		syncPlayer(player)
	end)

	guard:createEvent("UiUpdate", function(player: Player, patch: any)
		if type(patch) ~= "table" then
			return
		end
		local changed = false
		local ok = updateProfile(player, function(profile)
			SettingsRules.apply(profile, patch)
			changed = true
		end)
		if not ok or not changed then
			guard:notify(player, { text = "Profil indisponible.", kind = "warn" })
			return
		end
		local settingsChanged = false
		for key in patch do
			if key ~= "trackedQuestId" then
				settingsChanged = true
				break
			end
		end
		if settingsChanged then
			guard:notify(player, { text = "Paramètres enregistrés.", kind = "info" })
		end
		syncPlayer(player)
	end)

	guard:createEvent("ShopRequest", function(player: Player, itemId: any)
		local item = ShopDefs.get(itemId)
		if item == nil then
			guard:notify(player, { text = "Objet inconnu.", kind = "warn" })
			return
		end
		local profile = getProfile(player)
		if profile == nil then
			guard:notify(player, { text = "Profil indisponible.", kind = "warn" })
			return
		end
		if ShopDefs.isOwned(profile, item) then
			guard:notify(player, { text = "Déjà possédé.", kind = "info" })
			syncPlayer(player)
			return
		end
		local prompted = false
		local ok = pcall(function()
			(MarketplaceService :: any):PromptProductPurchase(player, item.productId)
			prompted = true
		end)
		if ok and prompted then
			guard:notify(player, { text = "Achat Roblox ouvert pour " .. item.id .. ".", kind = "info" })
			logger.info("Shop purchase prompted", { player = player.Name, item = item.id, productId = item.productId })
		else
			guard:notify(player, { text = "Achat indisponible pour le moment.", kind = "warn" })
			logger.warn("Shop purchase prompt unavailable", { player = player.Name, item = item.id })
		end
		syncPlayer(player)
	end)

	guard:createEvent("ShopEquip", function(player: Player, itemId: any)
		local item = ShopDefs.get(itemId)
		if item == nil then
			guard:notify(player, { text = "Objet inconnu.", kind = "warn" })
			return
		end
		local equipped = false
		local owned = false
		updateProfile(player, function(profile)
			if not ShopDefs.isOwned(profile, item) then
				return
			end
			owned = true
			if type(profile.cosmetics) ~= "table" then
				profile.cosmetics = { prismes = 0, owned = {}, title = "" }
			end
			if type(profile.cosmetics.equipped) ~= "table" then
				profile.cosmetics.equipped = {}
			end
			profile.cosmetics.equipped[item.equipSlot] = item.id
			if item.equipSlot == "title" then
				profile.cosmetics.title = item.id
			end
			equipped = true
		end)
		if equipped then
			guard:notify(player, { text = "Cosmétique équipé.", kind = "gain" })
			logger.info("Cosmetic equipped", { player = player.Name, item = item.id, slot = item.equipSlot })
		elseif not owned then
			guard:notify(player, { text = "Achète d'abord cet objet.", kind = "warn" })
		else
			guard:notify(player, { text = "Profil indisponible.", kind = "warn" })
		end
		syncPlayer(player)
	end)

	for _, player in Players:GetPlayers() do
		joinedAt[player] = nowSeconds()
	end
	table.insert(
		connections,
		Players.PlayerAdded:Connect(function(player: Player)
			joinedAt[player] = nowSeconds()
		end)
	)
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player: Player)
			joinedAt[player] = nil
		end)
	)

	local api: UIApi = {
		getSnapshot = function(_self: UIApi, player: Player): any
			return buildSnapshot(player)
		end,
		sync = function(_self: UIApi, player: Player)
			syncPlayer(player)
		end,
	}
	context.ui = api
	context.uiConnections = connections
	logger.info("UI system initialized", { shopItems = #ShopDefs.ITEMS })
end

UIService.stop = function(context)
	local connections: { RBXScriptConnection }? = context.uiConnections
	if connections ~= nil then
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end
	context.uiConnections = nil
	context.ui = nil
end

return UIService
