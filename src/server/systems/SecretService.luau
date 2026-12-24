--!strict
-- Secret system (phase 3, Forêt): 3 totems in the hidden clearing. Activating a totem costs
-- 1 Sève Cristalline from the player's cargo. Lighting all three opens the Vault, wakes up
-- Moussarbre and grants the Noyau de Sylve (profile.secrets.Foret + items.cores.NoyauDeSylve).
-- Progress is per player and resets on each new expedition; a solved secret persists.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local SecretRules = require(ReplicatedStorage.Shared.Game.SecretRules)
local ProgressionRules = require(ReplicatedStorage.Shared.Game.ProgressionRules)
local IslandBuilder = require(script.Parent.Parent.World.IslandBuilder)
local Validators = require(script.Parent.Parent.Security.Validators)
local TrainService = require(script.Parent.TrainService)

local PROTOTYPE = GameConfig.Prototype

export type SecretApi = {
	reset: () -> (),
	getState: (Player) -> SecretRules.State,
}

local SecretService: Lifecycle.System = {
	name = "SecretService",
}

local function color(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

SecretService.init = function(context)
	local world = context.world :: IslandBuilder.World
	local guard = context.guard :: any
	local logger: any = context.logger.child("Secret")
	local connections: { RBXScriptConnection } = {}
	local states: { [Player]: SecretRules.State } = {}

	local idleColor = color(96, 124, 104)
	local activeColor = color(120, 230, 200)
	local vaultClosedColor = color(72, 84, 78)
	local vaultOpenColor = color(240, 200, 90)

	local function isExploring(): boolean
		local expedition = context.expedition
		if expedition == nil then
			return false
		end
		return expedition:getPhase() == "Exploring"
	end

	local function getState(player: Player): SecretRules.State
		local state = states[player]
		if state == nil then
			state = SecretRules.new()
			states[player] = state
		end
		return state
	end

	local function setTotemVisual(index: number, active: boolean)
		local totem = world.totems[index]
		if totem == nil then
			return
		end
		totem.part:SetAttribute("Activated", active)
		totem.part.Color = if active then activeColor else idleColor
	end

	local function reset()
		table.clear(states)
		for index in world.totems do
			setTotemVisual(index, false)
		end
		world.vault:SetAttribute("Open", false)
		world.vault.Color = vaultClosedColor
		world.moussarbre:SetAttribute("Awake", false)
		world.moussarbre.Transparency = 1
		world.moussarbre.CanCollide = false
	end

	local function applySolvedVisuals()
		for index in world.totems do
			setTotemVisual(index, true)
		end
		world.vault:SetAttribute("Open", true)
		world.vault.Color = vaultOpenColor
		world.moussarbre:SetAttribute("Awake", true)
		world.moussarbre.Transparency = 0
		world.moussarbre.CanCollide = true
	end

	local function mutateProfile(player: Player, mutate: (any) -> ()): boolean
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return false
		end
		return runtime:updateProfile(TrainService.playerKey(player), mutate) == true
	end

	local function onTotemTriggered(index: number, player: Player)
		local totem = world.totems[index]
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
			logger.warn("Rejected totem trigger: player too far", { player = player.Name, totem = index })
			return
		end
		local state = getState(player)
		if state.solved then
			guard:notify(player, { text = "Le secret de la Sylve est déjà résolu.", kind = "info" })
			return
		end

		local outcome: string = "error"
		local progression: any = nil
		mutateProfile(player, function(profile)
			if profile.secrets.Foret == true then
				outcome = "solved_already"
				return
			end
			local seveCount = tonumber(profile.resources.SeveCristalline) or 0
			local hasSeve = seveCount >= SecretRules.TOTEM_COST
			local result = SecretRules.activate(state, index, hasSeve)
			outcome = result
			if result == "activated" or result == "solved" then
				profile.resources.SeveCristalline = seveCount - SecretRules.TOTEM_COST
			end
			if result == "solved" then
				profile.secrets.Foret = true
				profile.items.cores[SecretRules.REWARD_CORE] = true
				progression = ProgressionRules.applyXp(profile, 200, "secret")
			end
		end)

		if outcome == "missing_seve" then
			guard:notify(player, { text = "Il faut 1 Sève Cristalline pour activer ce totem.", kind = "warn" })
			return
		end
		if outcome == "already" then
			guard:notify(player, { text = "Ce totem est déjà activé.", kind = "info" })
			return
		end
		if outcome == "solved_already" then
			guard:notify(player, { text = "Le secret de la Sylve est déjà résolu.", kind = "info" })
			return
		end
		if outcome == "solved" then
			applySolvedVisuals()
			local audio: any = context.audio
			if audio ~= nil then
				audio:play("secret_solved")
			end
			local count = SecretRules.count(state)
			guard:notify(player, {
				text = string.format(
					"Totem %d/%d activé — la voûte s'ouvre et Moussarbre se réveille ! Noyau de Sylve obtenu.",
					count,
					SecretRules.TOTEM_COUNT
				),
				kind = "gain",
			})
			for _, other in Players:GetPlayers() do
				if other ~= player then
					guard:notify(other, { text = "La voûte de la Sylve s'est ouverte !", kind = "info" })
				end
			end
			if progression ~= nil and context.progression ~= nil then
				context.progression:announce(player, progression)
			end
			local quest: any = context.quest
			if quest ~= nil then
				quest.onSecretSolved(player, SecretRules.REWARD_SECRET)
			end
			local boarding: any = context.boarding
			if boarding ~= nil then
				boarding:count("secrets")
			end
			logger.info("Forêt secret solved", { player = player.Name })
			return
		end
		if outcome == "activated" then
			setTotemVisual(index, true)
			local audio: any = context.audio
			if audio ~= nil then
				audio:playFor(player, "totem")
			end
			local count = SecretRules.count(state)
			guard:notify(player, {
				text = string.format(
					"Totem %d/%d activé — Sève Cristalline -%d.",
					count,
					SecretRules.TOTEM_COUNT,
					SecretRules.TOTEM_COST
				),
				kind = "gain",
			})
			logger.info("Totem activated", { player = player.Name, totem = index, count = count })
		end
	end

	for index, totem in world.totems do
		totem.part:SetAttribute("Activated", false)
		totem.part.Color = idleColor
		table.insert(
			connections,
			totem.prompt.Triggered:Connect(function(player: Player)
				onTotemTriggered(index, player)
			end)
		)
	end
	world.vault:SetAttribute("Open", false)
	world.moussarbre:SetAttribute("Awake", false)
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
	logger.info("Secret system initialized", { totems = #world.totems })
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
