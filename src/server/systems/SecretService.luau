--!strict
-- Secret system for the five biomes: 3 activators per biome in the hidden clearing. Activating
-- one costs 1 biome resource (Sève Cristalline, Cœur de Soleil, Éclat d'Aurore, Éclat d'Étoile,
-- Glace Bleue). Activating all three opens the Vault, wakes the guardian and grants the biome
-- Core (profile.secrets[biomeId] + items.cores[coreId]). Progress is per player and per biome,
-- resets on each new expedition; a solved secret persists. The Îles célestes also expose 3
-- wind bells (Cloche_1..3) that reveal the cloud bridges when all three ring.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local SecretRules = require(ReplicatedStorage.Shared.Game.SecretRules)
local BiomeSecrets = require(ReplicatedStorage.Shared.Game.BiomeSecrets)
local ProgressionRules = require(ReplicatedStorage.Shared.Game.ProgressionRules)
local IslandBuilder = require(script.Parent.Parent.World.IslandBuilder)
local Validators = require(script.Parent.Parent.Security.Validators)
local TrainService = require(script.Parent.TrainService)

local PROTOTYPE = GameConfig.Prototype

export type SecretApi = {
	reset: () -> (),
	getState: (Player, string?) -> SecretRules.State,
}

local SecretService: Lifecycle.System = {
	name = "SecretService",
}

SecretService.init = function(context)
	local world = context.world :: IslandBuilder.World
	local guard = context.guard :: any
	local logger: any = context.logger.child("Secret")
	local connections: { RBXScriptConnection } = {}
	local states: { [Player]: { [string]: SecretRules.State } } = {}
	local WHITE = Color3.new(1, 1, 1)

	-- Imported voxel MeshParts carry vertex colors: white keeps them intact between states.
	local function isVoxelPart(part: BasePart): boolean
		return part:GetAttribute("VoxelModelId") ~= nil
	end

	local function paletteFor(biomeId: string): any
		return IslandBuilder.PALETTES[biomeId] or IslandBuilder.PALETTES.Foret
	end

	local function isExploring(): boolean
		local expedition = context.expedition
		if expedition == nil then
			return false
		end
		return expedition:getPhase() == "Exploring"
	end

	local function getState(player: Player, biomeId: string?): SecretRules.State
		local resolved = if type(biomeId) == "string" then biomeId else world.activeBiomeId
		local perPlayer = states[player]
		if perPlayer == nil then
			perPlayer = {}
			states[player] = perPlayer
		end
		local state = perPlayer[resolved]
		if state == nil then
			state = SecretRules.new()
			perPlayer[resolved] = state
		end
		return state
	end

	local function setTotemVisual(biomeId: string, index: number, active: boolean)
		local record = if type(biomeId) == "string" then world.islands[biomeId] else nil
		if record == nil then
			return
		end
		local totem = record.totems[index]
		if totem == nil then
			return
		end
		local palette = paletteFor(biomeId)
		totem.part:SetAttribute("Activated", active)
		if active then
			totem.part.Color = palette.totemActive
		else
			totem.part.Color = if isVoxelPart(totem.part) then WHITE else palette.totemIdle
		end
	end

	local function resetExtras(biomeId: string, record: IslandBuilder.IslandRecord)
		local palette = paletteFor(biomeId)
		for _, extra in record.extras do
			extra.part:SetAttribute("Activated", false)
			extra.part.Color = if isVoxelPart(extra.part) then WHITE else palette.totemIdle
		end
		for _, bridge in record.cloudBridges do
			bridge.Transparency = 1
			bridge.CanCollide = false
			bridge.CanQuery = false
			bridge:SetAttribute("Appeared", false)
		end
		record.island:SetAttribute("CloudBellsRung", false)
	end

	local function reset()
		table.clear(states)
		for biomeId, record in world.islands do
			local palette = paletteFor(biomeId)
			for index in record.totems do
				setTotemVisual(biomeId, index, false)
			end
			record.vault:SetAttribute("Open", false)
			record.vault.Color = if isVoxelPart(record.vault) then WHITE else palette.vaultClosed
			record.guardian:SetAttribute("Awake", false)
			record.guardian.Transparency = 1
			record.guardian.CanCollide = false
			resetExtras(biomeId, record)
		end
	end

	local function applySolvedVisuals(biomeId: string)
		local record = world.islands[biomeId]
		if record == nil then
			return
		end
		local palette = paletteFor(biomeId)
		for index in record.totems do
			setTotemVisual(biomeId, index, true)
		end
		record.vault:SetAttribute("Open", true)
		record.vault.Color = palette.vaultOpen
		record.guardian:SetAttribute("Awake", true)
		record.guardian.Transparency = 0
		record.guardian.CanCollide = true
	end

	local function mutateProfile(player: Player, mutate: (any) -> ()): boolean
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return false
		end
		return runtime:updateProfile(TrainService.playerKey(player), mutate) == true
	end

	local function onTotemTriggered(biomeId: string, index: number, player: Player)
		if world.activeBiomeId ~= biomeId then
			return
		end
		local record = world.islands[biomeId]
		local secretDef = BiomeSecrets.get(biomeId)
		if record == nil or secretDef == nil then
			return
		end
		local totem = record.totems[index]
		if totem == nil then
			return
		end
		if not isExploring() then
			guard:notify(player, { text = "Le convoi n'est pas encore arrivé sur l'île.", kind = "info" })
			return
		end
		local expedition: any = context.expedition
		if expedition ~= nil and not expedition:isMember(player) then
			guard:notify(player, { text = "Tu ne fais pas partie de ce convoi.", kind = "warn" })
			return
		end
		if not Validators.isNear(player, totem.part.Position, PROTOTYPE.InteractionDistance + 4) then
			logger.warn("Rejected activator trigger: player too far", {
				player = player.Name,
				biome = biomeId,
				index = index,
			})
			return
		end
		local state = getState(player, biomeId)
		if state.solved then
			guard:notify(player, { text = secretDef.solvedAlreadyText, kind = "info" })
			return
		end

		local outcome: string = "error"
		local progression: any = nil
		mutateProfile(player, function(profile)
			if type(profile.secrets) ~= "table" then
				profile.secrets = {}
			end
			if profile.secrets[biomeId] == true then
				outcome = "solved_already"
				return
			end
			if type(profile.resources) ~= "table" then
				profile.resources = {}
			end
			local have = tonumber(profile.resources[secretDef.resourceId]) or 0
			local hasResource = have >= secretDef.cost
			local result = SecretRules.activate(state, index, hasResource)
			outcome = result
			if result == "activated" or result == "solved" then
				profile.resources[secretDef.resourceId] = have - secretDef.cost
			end
			if result == "solved" then
				profile.secrets[biomeId] = true
				if type(profile.items) ~= "table" then
					profile.items = {}
				end
				if type(profile.items.cores) ~= "table" then
					profile.items.cores = {}
				end
				profile.items.cores[secretDef.coreId] = true
				progression = ProgressionRules.applyXp(profile, 200, "secret")
			end
		end)

		if outcome == "missing_seve" then
			guard:notify(player, { text = secretDef.missingText, kind = "warn" })
			return
		end
		if outcome == "already" then
			guard:notify(player, { text = secretDef.alreadyText, kind = "info" })
			return
		end
		if outcome == "solved_already" then
			guard:notify(player, { text = secretDef.solvedAlreadyText, kind = "info" })
			return
		end
		if outcome == "solved" then
			applySolvedVisuals(biomeId)
			local audio: any = context.audio
			if audio ~= nil then
				audio:play("secret_solved")
			end
			local count = SecretRules.count(state)
			guard:notify(player, {
				text = string.format(secretDef.solvedText, count, SecretRules.TOTEM_COUNT),
				kind = "gain",
			})
			for _, other in Players:GetPlayers() do
				if other ~= player then
					guard:notify(other, { text = secretDef.otherSolvedText, kind = "info" })
				end
			end
			if progression ~= nil and context.progression ~= nil then
				context.progression:announce(player, progression)
			end
			local quest: any = context.quest
			if quest ~= nil then
				quest.onSecretSolved(player, biomeId)
			end
			local boarding: any = context.boarding
			if boarding ~= nil then
				boarding:count("secrets")
			end
			logger.info("Biome secret solved", { player = player.Name, biome = biomeId })
			return
		end
		if outcome == "activated" then
			setTotemVisual(biomeId, index, true)
			local audio: any = context.audio
			if audio ~= nil then
				audio:playFor(player, "totem")
			end
			local count = SecretRules.count(state)
			guard:notify(player, {
				text = string.format(secretDef.activatedText, count, SecretRules.TOTEM_COUNT, secretDef.cost),
				kind = "gain",
			})
			logger.info("Activator activated", {
				player = player.Name,
				biome = biomeId,
				index = index,
				count = count,
			})
		end
	end

	local function onExtraTriggered(biomeId: string, index: number, player: Player)
		if world.activeBiomeId ~= biomeId then
			return
		end
		local record = world.islands[biomeId]
		if record == nil then
			return
		end
		local extra = record.extras[index]
		if extra == nil then
			return
		end
		if not isExploring() then
			guard:notify(player, { text = "Le convoi n'est pas encore arrivé sur l'île.", kind = "info" })
			return
		end
		local expedition: any = context.expedition
		if expedition ~= nil and not expedition:isMember(player) then
			guard:notify(player, { text = "Tu ne fais pas partie de ce convoi.", kind = "warn" })
			return
		end
		if not Validators.isNear(player, extra.part.Position, PROTOTYPE.InteractionDistance + 4) then
			return
		end
		if extra.part:GetAttribute("Activated") == true then
			guard:notify(player, {
				text = if extra.kind == "Cloche"
					then "Cette cloche a déjà sonné."
					else "Cet élément est déjà activé.",
				kind = "info",
			})
			return
		end
		local palette = paletteFor(biomeId)
		extra.part:SetAttribute("Activated", true)
		extra.part.Color = palette.totemActive
		local count = 0
		for _, item in record.extras do
			if item.part:GetAttribute("Activated") == true then
				count += 1
			end
		end
		local audio: any = context.audio
		if audio ~= nil then
			audio:playFor(player, "totem")
		end
		if extra.kind == "Cloche" then
			if count >= #record.extras then
				record.island:SetAttribute("CloudBellsRung", true)
				for _, bridge in record.cloudBridges do
					bridge.Transparency = 0.35
					bridge.CanCollide = true
					bridge.CanQuery = true
					bridge:SetAttribute("Appeared", true)
				end
				guard:notify(player, {
					text = "Les 3 cloches de vent résonnent : les ponts de nuages apparaissent !",
					kind = "gain",
				})
				logger.info("Cloud bells rung", { player = player.Name })
			else
				guard:notify(player, {
					text = string.format("Cloche de vent %d/%d sonne dans le vent.", count, #record.extras),
					kind = "gain",
				})
			end
		else
			guard:notify(player, {
				text = string.format("%s %d/%d activé.", extra.kind, count, #record.extras),
				kind = "gain",
			})
		end
	end

	for biomeId, record in world.islands do
		for index, totem in record.totems do
			totem.part:SetAttribute("Activated", false)
			table.insert(
				connections,
				totem.prompt.Triggered:Connect(function(player: Player)
					onTotemTriggered(biomeId, index, player)
				end)
			)
		end
		for index, extra in record.extras do
			table.insert(
				connections,
				extra.prompt.Triggered:Connect(function(player: Player)
					onExtraTriggered(biomeId, index, player)
				end)
			)
		end
	end
	reset()

	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player: Player)
			states[player] = nil
		end)
	)

	local api: SecretApi = {
		reset = reset,
		getState = getState,
	}
	context.secret = api
	context.secretConnections = connections
	local biomeCount = 0
	for _ in world.islands do
		biomeCount += 1
	end
	logger.info("Secret system initialized", { biomes = biomeCount })
end

SecretService.stop = function(context)
	local connections: { RBXScriptConnection }? = context.secretConnections
	if connections ~= nil then
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end
	context.secretConnections = nil
	context.secret = nil
end

return SecretService
