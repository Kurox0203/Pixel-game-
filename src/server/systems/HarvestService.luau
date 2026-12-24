--!strict
-- Harvest system: leaderstats (Éclats, Coffres), resource nodes with a hit budget and the two
-- chests of each biome island (path + hidden), each opening once per player per expedition with
-- LootRules loot selected by biome. Every trigger is validated on the server and only the active
-- island responds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local HarvestRules = require(ReplicatedStorage.Shared.Game.HarvestRules)
local LootRules = require(ReplicatedStorage.Shared.Game.LootRules)
local ProgressionRules = require(ReplicatedStorage.Shared.Game.ProgressionRules)
local IslandBuilder = require(script.Parent.Parent.World.IslandBuilder)
local Validators = require(script.Parent.Parent.Security.Validators)
local TrainService = require(script.Parent.TrainService)

local PROTOTYPE = GameConfig.Prototype
local STAT_ECLATS = "Éclats"
local STAT_COFFRES = "Coffres"

export type HarvestApi = {
	reset: () -> (),
}

local HarvestService: Lifecycle.System = {
	name = "HarvestService",
}

local function ensureLeaderstats(player: Player): Folder
	local existing = player:FindFirstChild("leaderstats")
	local folder: Folder
	if existing ~= nil and existing:IsA("Folder") then
		folder = existing
	else
		if existing ~= nil then
			existing:Destroy()
		end
		folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = player
	end
	for _, statName in { STAT_ECLATS, STAT_COFFRES } do
		if folder:FindFirstChild(statName) == nil then
			local value = Instance.new("IntValue")
			value.Name = statName
			value.Value = 0
			value.Parent = folder
		end
	end
	return folder
end

local function addStat(player: Player, statName: string, amount: number)
	local folder = player:FindFirstChild("leaderstats")
	if folder == nil then
		return
	end
	local value = folder:FindFirstChild(statName)
	if value ~= nil and value:IsA("IntValue") then
		value.Value += amount
	end
end

HarvestService.init = function(context)
	local world = context.world :: IslandBuilder.World
	local guard = context.guard :: any
	local logger: any = context.logger.child("Harvest")
	local connections: { RBXScriptConnection } = {}

	for _, player in Players:GetPlayers() do
		ensureLeaderstats(player)
	end
	table.insert(
		connections,
		Players.PlayerAdded:Connect(function(player: Player)
			ensureLeaderstats(player)
		end)
	)

	local remainingHits: { [string]: { number } } = {}
	local veinHits: { [string]: number } = {}
	local chestOpenedBy: { [string]: { [Player]: boolean } } = {}
	local lastHarvestAt: { [Player]: number } = {}
	local depletedColor = Color3.fromRGB(96, 96, 96)

	local function isActiveBiome(biomeId: string): boolean
		return world.activeBiomeId == biomeId
	end

	for biomeId, record in world.islands do
		remainingHits[biomeId] = {}
		for index, node in record.nodes do
			remainingHits[biomeId][index] = node.maxHits
		end
		veinHits[biomeId] = record.coopVein.maxHits
		for _, chest in record.chests do
			chestOpenedBy[biomeId .. ":" .. chest.id] = {}
		end
	end

	local function isExploring(): boolean
		local expedition = context.expedition
		if expedition == nil then
			return false
		end
		return expedition:getPhase() == "Exploring"
	end

	local function isConvoyMember(player: Player): boolean
		local expedition: any = context.expedition
		if expedition == nil then
			return true
		end
		return expedition:isMember(player) == true
	end

	local function convoyBonusPercent(): number
		local boarding: any = context.boarding
		if boarding == nil then
			return 0
		end
		return tonumber(boarding:getBonusPercent()) or 0
	end

	local function countCoop(name: string)
		local boarding: any = context.boarding
		if boarding ~= nil then
			boarding:count(name)
		end
	end

	local function resetNodes()
		for biomeId, record in world.islands do
			local hits = remainingHits[biomeId]
			for index, node in record.nodes do
				hits[index] = node.maxHits
				node.part.Color = node.color
				node.part:SetAttribute("HitsLeft", node.maxHits)
				node.prompt.Enabled = isActiveBiome(biomeId)
			end
			local vein = record.coopVein
			veinHits[biomeId] = vein.maxHits
			vein.part.Color = vein.color
			vein.part:SetAttribute("HitsLeft", vein.maxHits)
			vein.prompt.Enabled = isActiveBiome(biomeId)
		end
	end

	local function reset()
		resetNodes()
		table.clear(lastHarvestAt)
		for biomeId, record in world.islands do
			for _, chest in record.chests do
				chestOpenedBy[biomeId .. ":" .. chest.id] = {}
			end
		end
	end

	-- Train stats of the active convoy (the chief's train): yield bonus and cargo capacity.
	local function activeTrainStats(): any
		local train: any = context.train
		if train ~= nil and type(train.stats) == "table" then
			return train.stats
		end
		return { cargoCapacity = 150, yieldBonusPercent = 0, travelFactor = 1 }
	end

	local function mutateProfile(player: Player, mutate: (any) -> ())
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return false
		end
		local ok = runtime:updateProfile(TrainService.playerKey(player), mutate)
		return ok == true
	end

	local function currentToolTier(player: Player): number
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return 0
		end
		local profile = runtime:getProfile(TrainService.playerKey(player))
		local items = if type(profile) == "table" then profile.items else nil
		local tier = if type(items) == "table" then tonumber(items.toolTier) else nil
		if tier == nil or tier ~= tier then
			return 0
		end
		return math.clamp(math.floor(tier), 0, 2)
	end

	-- Server-side tool timing: consecutive swings by one player must respect the maillet hold.
	local function allowHarvestSwing(player: Player, kind: string): boolean
		local now = os.clock()
		local tier = currentToolTier(player)
		local last = lastHarvestAt[player]
		if last ~= nil then
			local hold = HarvestRules.toolHoldSeconds(tier)
			if now - last + 0.05 < hold then
				logger.warn(
					"Rejected " .. kind .. " trigger: too fast",
					{ player = player.Name, toolTier = tier, elapsed = now - last, hold = hold }
				)
				guard:notify(player, { text = "Trop rapide ! Attends la fin du coup de maillet.", kind = "warn" })
				return false
			end
		end
		lastHarvestAt[player] = now
		return true
	end

	local function countNearbyMembers(origin: Vector3): number
		local count = 0
		for _, other in Players:GetPlayers() do
			if isConvoyMember(other) and Validators.isNear(other, origin, HarvestRules.COOP_VEIN_RADIUS) then
				count += 1
			end
		end
		return count
	end

	local function completeHarvest(
		player: Player,
		resourceId: string,
		resourceName: string,
		prefix: string,
		baseYield: number,
		rare: boolean
	): number
		addStat(player, STAT_ECLATS, 1)
		local audio: any = context.audio
		if audio ~= nil then
			audio:playFor(player, "harvest")
		end

		-- Yield scales with the train tier bonus; the resource goes into the profile cargo
		-- (soute) up to the active train capacity, and the surplus is lost with a warning.
		local stats = activeTrainStats()
		local event: any = context.event
		local eventMultiplier = 1
		if event ~= nil then
			eventMultiplier = event.harvestMultiplier(resourceId)
		end
		local totalBonus = (tonumber(stats.yieldBonusPercent) or 0) + convoyBonusPercent()
		local yield = HarvestRules.computeYield(baseYield, totalBonus, eventMultiplier)
		local cargoResult: any = { added = 0, lost = 0, total = 0, full = false }
		local mailletBonus = 0
		mutateProfile(player, function(profile)
			local harvests = (tonumber(profile.stats.harvests) or 0) + 1
			profile.stats.harvests = harvests
			local toolTier = math.max(0, math.floor(tonumber(profile.items.toolTier) or 0))
			mailletBonus = HarvestRules.mailletBonus(toolTier, harvests)
			cargoResult = HarvestRules.addToCargo(profile, resourceId, yield + mailletBonus, stats.cargoCapacity)
		end)
		local finalYield = yield + mailletBonus
		countCoop("harvests")
		if event ~= nil then
			event.onHarvest(player, resourceId)
		end

		local text = string.format("%s (+1 %s)", prefix, STAT_ECLATS)
		if cargoResult.added > 0 then
			text ..= string.format(" — +%d %s", cargoResult.added, resourceName)
		end
		if cargoResult.lost > 0 then
			text ..= string.format(
				" — Soute pleine, %d perdu%s",
				cargoResult.lost,
				if cargoResult.lost > 1 then "s" else ""
			)
		end
		guard:notify(player, {
			text = text,
			kind = if cargoResult.lost > 0 then "warn" else "gain",
		})
		local quest: any = context.quest
		if quest ~= nil then
			quest.onHarvest(player, resourceId, finalYield)
			if rare then
				quest.onRareHarvest(player)
			end
		end
		return finalYield
	end

	local function onNodeTriggered(biomeId: string, index: number, player: Player)
		if not isActiveBiome(biomeId) then
			return
		end
		local record = world.islands[biomeId]
		local node = if record ~= nil then record.nodes[index] else nil
		if node == nil then
			return
		end
		if not isExploring() then
			guard:notify(player, { text = "Le convoi n'est pas encore arrivé sur l'île.", kind = "info" })
			return
		end
		if not isConvoyMember(player) then
			guard:notify(player, { text = "Tu ne fais pas partie de ce convoi.", kind = "warn" })
			return
		end
		if not Validators.isNear(player, node.part.Position, PROTOTYPE.InteractionDistance + 4) then
			logger.warn("Rejected node trigger: player too far", { player = player.Name, node = node.part.Name })
			return
		end
		local hits = remainingHits[biomeId]
		local remaining = hits[index] or 0
		if remaining <= 0 then
			return
		end
		if not allowHarvestSwing(player, "node") then
			return
		end
		remaining -= 1
		hits[index] = remaining
		node.part:SetAttribute("HitsLeft", remaining)
		local progress = 1 - remaining / node.maxHits
		node.part.Color = node.color:Lerp(depletedColor, progress)
		if remaining == 0 then
			node.prompt.Enabled = false
		end
		completeHarvest(
			player,
			node.resourceId,
			node.resourceName,
			string.format("%s : %d/%d", node.resourceName, node.maxHits - remaining, node.maxHits),
			HarvestRules.BASE_RESOURCE_YIELD,
			node.rare == true
		)
	end

	local function onCoopVeinTriggered(biomeId: string, player: Player)
		if not isActiveBiome(biomeId) then
			return
		end
		local record = world.islands[biomeId]
		local vein = if record ~= nil then record.coopVein else nil
		if vein == nil then
			return
		end
		if not isExploring() then
			guard:notify(player, { text = "Le convoi n'est pas encore arrivé sur l'île.", kind = "info" })
			return
		end
		if not isConvoyMember(player) then
			guard:notify(player, { text = "Tu ne fais pas partie de ce convoi.", kind = "warn" })
			return
		end
		if not Validators.isNear(player, vein.part.Position, PROTOTYPE.InteractionDistance + 4) then
			logger.warn("Rejected vein trigger: player too far", { player = player.Name, vein = vein.part.Name })
			return
		end
		local remaining = veinHits[biomeId] or 0
		if remaining <= 0 then
			return
		end
		local nearby = countNearbyMembers(vein.part.Position)
		if nearby < HarvestRules.COOP_VEIN_MIN_PLAYERS then
			guard:notify(player, {
				text = string.format(
					"Il faut %d joueurs près de la grande veine pour la récolter.",
					HarvestRules.COOP_VEIN_MIN_PLAYERS
				),
				kind = "warn",
			})
			return
		end
		if not allowHarvestSwing(player, "vein") then
			return
		end
		remaining -= 1
		veinHits[biomeId] = remaining
		vein.part:SetAttribute("HitsLeft", remaining)
		local progress = 1 - remaining / vein.maxHits
		vein.part.Color = vein.color:Lerp(depletedColor, progress)
		if remaining == 0 then
			vein.prompt.Enabled = false
		end
		completeHarvest(
			player,
			vein.resourceId,
			vein.resourceName,
			string.format("%s : %d/%d", vein.name, vein.maxHits - remaining, vein.maxHits),
			HarvestRules.BASE_RESOURCE_YIELD * HarvestRules.COOP_VEIN_MULTIPLIER,
			true
		)
	end

	local function onChestTriggered(biomeId: string, chestIndex: number, player: Player)
		if not isActiveBiome(biomeId) then
			return
		end
		local record = world.islands[biomeId]
		local chest = if record ~= nil then record.chests[chestIndex] else nil
		if chest == nil then
			return
		end
		if not isExploring() then
			guard:notify(player, { text = "Le convoi n'est pas encore arrivé sur l'île.", kind = "info" })
			return
		end
		if not isConvoyMember(player) then
			guard:notify(player, { text = "Tu ne fais pas partie de ce convoi.", kind = "warn" })
			return
		end
		if not Validators.isNear(player, chest.part.Position, PROTOTYPE.InteractionDistance + 4) then
			logger.warn("Rejected chest trigger: player too far", { player = player.Name, chest = chest.id })
			return
		end
		local openedKey = biomeId .. ":" .. chest.id
		local opened = chestOpenedBy[openedKey]
		if opened == nil then
			opened = {}
			chestOpenedBy[openedKey] = opened
		end
		if opened[player] then
			guard:notify(player, { text = "Coffre déjà ouvert pour cette expédition.", kind = "warn" })
			return
		end
		opened[player] = true
		addStat(player, STAT_COFFRES, 1)
		countCoop("chests")
		local audio: any = context.audio
		if audio ~= nil then
			audio:playFor(player, "chest")
		end

		local config = LootRules.config(biomeId)
		local stats = activeTrainStats()
		local lootResult: any = nil
		local chestProgression: any = nil
		mutateProfile(player, function(profile)
			local chestCount = tonumber(profile.stats.chests) or 0
			local seed = player.UserId * 31 + chestIndex * 977 + chestCount * 13
			local blueprintKey = if chest.kind == "hidden"
				then (config.hiddenBlueprint or config.pathBlueprint)
				else (config.pathBlueprint or config.hiddenBlueprint)
			local seedKey = if chest.kind == "hidden"
				then (config.hiddenSeed or config.pathSeed)
				else (config.pathSeed or config.hiddenSeed)
			local hasBlueprint = blueprintKey ~= nil
				and type(profile.items.blueprints) == "table"
				and profile.items.blueprints[blueprintKey] == true
			local hasSeed = seedKey ~= nil
				and type(profile.items.seeds) == "table"
				and profile.items.seeds[seedKey] == true
			local loot = LootRules.roll(chest.kind, seed, {
				hasBlueprint = hasBlueprint,
				hasSeed = hasSeed,
			}, biomeId)
			local parts: { string } = {}
			local lostTotal = 0
			for _, resourceId in config.common do
				local amount = loot.resources[resourceId]
				if type(amount) == "number" and amount > 0 then
					local cargo = HarvestRules.addToCargo(profile, resourceId, amount, stats.cargoCapacity)
					if cargo.added > 0 then
						table.insert(
							parts,
							string.format("%s +%d", LootRules.RESOURCE_NAMES[resourceId] or resourceId, cargo.added)
						)
					end
					lostTotal += cargo.lost
				end
			end
			local rareAmount = loot.resources[config.rare]
			if type(rareAmount) == "number" and rareAmount > 0 then
				local cargo = HarvestRules.addToCargo(profile, config.rare, rareAmount, stats.cargoCapacity)
				if cargo.added > 0 then
					table.insert(
						parts,
						string.format("%s +%d", LootRules.RESOURCE_NAMES[config.rare] or config.rare, cargo.added)
					)
				end
				lostTotal += cargo.lost
			end
			if loot.blueprint ~= nil then
				profile.items.blueprints[loot.blueprint] = true
				table.insert(parts, LootRules.BLUEPRINT_NAMES[loot.blueprint] or ("Plan " .. loot.blueprint))
			end
			if loot.seedItem ~= nil then
				profile.items.seeds[loot.seedItem] = true
				table.insert(parts, LootRules.SEED_NAMES[loot.seedItem] or loot.seedItem)
			end
			if loot.baits > 0 then
				profile.items.baits[config.baitId] = (tonumber(profile.items.baits[config.baitId]) or 0) + loot.baits
				table.insert(parts, string.format("%s ×%d", config.baitName, loot.baits))
			end
			profile.stats.chests = chestCount + 1
			chestProgression = ProgressionRules.applyXp(profile, 30, "chest")
			local summary = if #parts > 0 then table.concat(parts, ", ") else "rien à prendre"
			if lostTotal > 0 then
				summary ..= string.format(" — Soute pleine, %d perdu%s", lostTotal, if lostTotal > 1 then "s" else "")
			end
			lootResult = { text = summary, lost = lostTotal }
		end)

		if chestProgression ~= nil and context.progression ~= nil then
			context.progression:announce(player, chestProgression)
		end
		local text = "Coffre ouvert ! +1 Coffre (+30 XP)"
		if lootResult ~= nil then
			text ..= " — " .. lootResult.text
		end
		guard:notify(
			player,
			{ text = text, kind = if lootResult ~= nil and lootResult.lost > 0 then "warn" else "gain" }
		)
		local quest: any = context.quest
		if quest ~= nil then
			quest.onChestOpened(player, chest.id)
		end
		logger.info("Chest opened", {
			player = player.Name,
			biome = biomeId,
			chest = chest.id,
			hidden = chest.hidden,
		})
	end

	for biomeId, record in world.islands do
		for index, node in record.nodes do
			table.insert(
				connections,
				node.prompt.Triggered:Connect(function(player: Player)
					onNodeTriggered(biomeId, index, player)
				end)
			)
		end
		table.insert(
			connections,
			record.coopVein.prompt.Triggered:Connect(function(player: Player)
				onCoopVeinTriggered(biomeId, player)
			end)
		)
		for index, chest in record.chests do
			table.insert(
				connections,
				chest.prompt.Triggered:Connect(function(player: Player)
					onChestTriggered(biomeId, index, player)
				end)
			)
		end
	end

	reset()

	local api: HarvestApi = { reset = reset }
	context.harvest = api

	context.harvestConnections = connections
	local biomeCount = 0
	for _ in world.islands do
		biomeCount += 1
	end
	logger.info("Harvest system initialized", { biomes = biomeCount, chestsPerBiome = 2, veinsPerBiome = 1 })
end

HarvestService.stop = function(context)
	local connections: { RBXScriptConnection }? = context.harvestConnections
	if connections ~= nil then
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end
	context.harvestConnections = nil
	context.harvest = nil
end

return HarvestService
